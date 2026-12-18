"""Training 1: the slalom start (plan session 8, SPEC.md 8 and 9). PPO on `SlalomStartEnv`'s training draws.

README (commands run from tools/sail_env, with the venv's Python)
------------------------------------------------------------------
A short trial (a few minutes; shows that everything works):

    C:/Source/venv-sail/Scripts/python.exe -I -m sail_env.windsurf.train_start --out trial --hours 0.05 \\
        --num-envs 16 --num-steps 32 --eval-every 10 --eval-races 16 --eval-batch 16 --final-races 16

A real run (about 20 million env steps; the hours cap stops it earlier and keeps the best):

    C:/Source/venv-sail/Scripts/python.exe -I -m sail_env.windsurf.train_start --out start_run1 --hours 12 \\
        --total-steps 20000000 --num-envs 64 --num-steps 64 --teacher rule --seeds 1

Continue a stopped run (its folder, same options; the learning rate and the clock carry on):

    ... -m sail_env.windsurf.train_start --out start_run1 --resume --hours 12 --total-steps 20000000

Look at a run: `runs/slalom_start/<out>/` holds (written all the time, so a stopped run keeps what it had)

    metrics.jsonl    one line per chunk of updates (return, entropy, steps a second, ...)
    eval.jsonl, eval_tables.txt   every `--eval-every` updates the policy and the rule sailor sail the same fresh
                     SUITE_LIKE races (start_eval.py): score_m, on time, speed over the line, early starts
    params.msgpack   the latest parameters (all seeds), state.msgpack what --resume needs
    best.msgpack, best.json, brain_best.json   the best by score_m on those evaluation races (never by training
                     reward); brain_best.json is the game's `windsurfing-brain-2` file (export_brain.py)
    final_table.txt  the best policy on the hold-out seeds (SPEC 9.3, 700001 on), once, at the end

Stop it with Ctrl-C at any time: it saves, exports the best and does the final evaluation. To use the brain in the game
copy brain_best.json to Game/race/brains/slalom_<name>_best.json (plan 4.9).

What it does, and the choices (all written in config.json too)
---------------------------------------------------------------
* The environment is SlalomStartEnv with its training draws (DrawConfig, SPEC 9): fleets of 1 to 12 sailed by copies of
  the learning policy (self-play, SPEC 8.3), 12 boards always simulated, the boards not in the race (`present` false) stay
  out of the loss (ppo.py: a boat flagged `present` in the env's info is a learner; one small change there).
* PPO settings: gamma 0.998 (SPEC 8.3), lambda 0.95, clip 0.2, entropy 0.01, lr 3e-4 falling to 0 over --total-steps,
  4 epochs x 4 minibatches, actor and critic 2 x 64 tanh (ppo.py's, so the brain has the shape SPEC 10.1 describes).
  A "step" is one decision of every board of one race (ppo.py's count); one step carries about 4 boards' experience.
* Kickstarting (`--teacher rule`): ppo.py's own kickstart needs a teacher that runs inside jit, and the rule sailor is
  plain Python (rule_sailor.py). So instead the rule sailor sails --teacher-races TRAINING draws first (all boards rule
  sailors), its (input, intent) pairs and its returns are recorded, and the actor is trained on them (copying the
  intent) and the critic too (predicting the return) before PPO starts. After that PPO is free to improve on it: there is
  no pull back towards the teacher. Without --teacher, the network starts at random as sail-env's runs do.
* `best` is chosen only by the mean score_m on the evaluation races: fresh seeds every time (EVAL_SEED_BASE + k x 10000),
  the same races for the rule sailor. The policy plays the highest output (as the game does). The hold-out seeds are
  used once, in the final evaluation. The best of many noisy evaluations is a little optimistic: the final table, on seeds
  it never saw, is the honest number.
"""

import argparse
import dataclasses
import json
import sys
import time
from pathlib import Path

import jax
import jax.numpy as jnp
import numpy as np
import optax
from flax import serialization

from sail_env.train.ppo import Actor, Critic, PPOConfig, categorical_log_prob, make_train
from sail_env.windsurf import export_brain
from sail_env.windsurf.start_env import GAMMA, N_MAX, DrawConfig, SlalomStartEnv
from sail_env.windsurf.start_eval import EVAL_SEED_BASE, EVAL_SEED_STEP, HOLDOUT_SEED, StartJudge, record_rule_sailor
from sail_env.wrappers import LogWrapper

RUNS = Path("runs") / "slalom_start"   # relative to tools/sail_env, where the command is run
CHUNK_METRICS = ["episode_return", "entropy", "approx_kl", "clip_frac", "explained_variance", "policy_loss", "value_loss"]


# ------------------------------------------------------------------------------------------------ the world, for ppo.py

class StartTrainEnv:
    """SlalomStartEnv in the shape ppo.py's fleet code expects: reset(key, params), step(key, state, action, params),
    one entry per board. A race ends for all boards at once; the boards that are not in the race never "end", so the
    episode counters of LogWrapper only count the boards that raced. `info["present"]` flags them for the loss."""

    def __init__(self, env: SlalomStartEnv):
        self.env = env
        self.num_agents = N_MAX
        self.num_actions = env.num_actions
        self.obs_dim = env.obs_dim

    def reset(self, key, params):
        return self.env.reset(key)

    def step(self, key, state, action, params):
        obs, new_state, reward, done, _ = self.env.step(key, state, action)
        present = state.present
        return obs, new_state, reward, jnp.broadcast_to(done, present.shape) & present, {"present": present}


# ------------------------------------------------------------------------------------------------ the teacher (copying)

def behaviour_clone(params, obs, intents, returns, hidden, epochs, key, lr=1e-3, batch=1024):
    """Train one seed's actor to copy the rule sailor's intents (cross-entropy) and its critic to predict the rule sailor's
    returns (squared error). params: {"actor": ..., "critic": ...} of one seed. Returns (params, accuracy, accuracy on the
    samples where the rule sailor does something other than hold)."""
    actor, critic = Actor(8, hidden), Critic(hidden)
    optimizer = optax.adam(lr)

    # Round 2 (Opus's advice after the first trial): "hold" is 76 % of what the rule sailor does, so a plain copy
    # learns to hold nearly always and never switches hold_back / full_power or gybes. Each sample's loss is weighted
    # by sqrt(total / (8 x the count of its intent)): hold counts about 0.4, the rare moves 1.6 to 3.5. The two
    # switches (hold_back 6, full_power 7) count double: repeating one when it is already set costs nothing.
    counts = np.bincount(np.asarray(intents), minlength=8).astype(np.float64)
    per_intent = np.sqrt(len(intents) / (8.0 * np.maximum(counts, 1.0)))
    per_intent[6] *= 2.0
    per_intent[7] *= 2.0
    weight_of = jnp.asarray(per_intent, jnp.float32)

    def loss(p, o, a, g):
        w = weight_of[a]
        ce = -(w * categorical_log_prob(actor.apply(p["actor"], o), a)).sum() / w.sum()
        mse = 0.5 * jnp.square(critic.apply(p["critic"], o) - g).mean()
        return ce + mse

    @jax.jit
    def step(p, opt_state, o, a, g):
        grads = jax.grad(loss)(p, o, a, g)
        updates, opt_state = optimizer.update(grads, opt_state, p)
        return optax.apply_updates(p, updates), opt_state

    opt_state = optimizer.init(params)
    n = len(obs)
    obs, intents, returns = jnp.asarray(obs), jnp.asarray(intents), jnp.asarray(returns)
    for epoch in range(epochs):
        key, k = jax.random.split(key)
        order = jax.random.permutation(k, n)
        for first in range(0, n - batch + 1, batch):
            pick = order[first:first + batch]
            params, opt_state = step(params, opt_state, obs[pick], intents[pick], returns[pick])
    guess = np.asarray(jnp.argmax(actor.apply(params["actor"], obs), -1))
    wanted = np.asarray(intents)
    return params, float((guess == wanted).mean()), float((guess[wanted != 0] == wanted[wanted != 0]).mean())


# ------------------------------------------------------------------------------------------------ files

def write_json_line(path: Path, row: dict) -> None:
    with open(path, "a", encoding="utf-8") as file:
        file.write(json.dumps(row) + "\n")


def save_tree(path: Path, tree) -> None:
    path.write_bytes(serialization.to_bytes(jax.device_get(tree)))


def save_checkpoint(out: Path, runner, batch_size: int) -> None:
    """params.msgpack (what run.py writes: all seeds, a leading seed axis) and state.msgpack (what --resume needs)."""
    save_tree(out / "params.msgpack", runner.params)
    save_tree(out / "state.msgpack", {"params": runner.params, "opt_state": runner.opt_state,
                                      "update_idx": runner.update_idx, "key": runner.key})
    update = int(runner.update_idx[0])
    (out / "checkpoint.txt").write_text("update %d, %s steps per seed\n" % (update, format(update * batch_size, ",")),
                                        encoding="utf-8")


def run_folder(name: str) -> Path:
    path = Path(name)
    return path if len(path.parts) > 1 else RUNS / name


# ------------------------------------------------------------------------------------------------ the run

def parse(argv=None):
    ap = argparse.ArgumentParser(description="Training 1: the slalom start (see the top of this file).")
    ap.add_argument("--out", default=time.strftime("start_%Y%m%d-%H%M%S"),
                    help="the run's folder: a name (under runs/slalom_start/) or a path")
    ap.add_argument("--hours", type=float, default=1.0, help="wall-clock cap; the best is kept when it is reached")
    ap.add_argument("--total-steps", type=int, default=20_000_000, help="steps per seed the learning rate falls over")
    ap.add_argument("--seeds", type=int, default=1, help="independent agents trained side by side (1 for the trial)")
    ap.add_argument("--seed", type=int, default=0, help="the random seed of the run")
    ap.add_argument("--num-envs", type=int, default=32, help="races sailed side by side")
    ap.add_argument("--num-steps", type=int, default=64, help="decisions per race between two updates")
    ap.add_argument("--chunk", type=int, default=5, help="updates compiled together (a logging point)")
    ap.add_argument("--lr", type=float, default=3e-4)
    ap.add_argument("--gamma", type=float, default=GAMMA)
    ap.add_argument("--ent-coef", type=float, default=0.01)
    ap.add_argument("--hidden", type=int, default=64)
    ap.add_argument("--resume", action="store_true", help="continue the run in --out")
    ap.add_argument("--teacher", choices=["none", "rule"], default="none")
    ap.add_argument("--teacher-races", type=int, default=200, help="training draws the rule sailor sails to be copied")
    ap.add_argument("--teacher-epochs", type=int, default=8)
    ap.add_argument("--checkpoint-every", type=int, default=20, help="updates between checkpoints")
    ap.add_argument("--eval-every", type=int, default=100, help="updates between evaluations on SUITE_LIKE draws")
    ap.add_argument("--eval-races", type=int, default=48, help="races per evaluation (fresh seeds each time)")
    ap.add_argument("--eval-batch", type=int, default=24, help="races sailed side by side in an evaluation")
    ap.add_argument("--final-races", type=int, default=192, help="hold-out races of the final evaluation (0: none)")
    return ap.parse_args(argv)


def main(argv=None) -> int:
    a = parse(argv)
    out = run_folder(a.out)
    out.mkdir(parents=True, exist_ok=True)
    try:   # a compiled-function cache next to the runs: the second start does not compile again
        jax.config.update("jax_compilation_cache_dir", str(RUNS.parent / ".jax_cache"))
        jax.config.update("jax_persistent_cache_min_compile_time_secs", 5.0)
    except Exception:  # an old JAX: no cache, nothing else changes
        pass
    started = time.time()
    deadline = started + 3600.0 * a.hours

    draws = DrawConfig()
    env = LogWrapper(StartTrainEnv(SlalomStartEnv(draws)))
    steps_per_update = a.num_envs * a.num_steps
    cfg = PPOConfig(num_envs=a.num_envs, num_steps=a.num_steps, total_timesteps=a.total_steps, lr=a.lr, anneal_lr=True,
                    gamma=a.gamma, gae_lambda=0.95, clip_eps=0.2, ent_coef=a.ent_coef, hidden=a.hidden,
                    num_seeds=a.seeds, updates_per_chunk=a.chunk)
    config = {"command": "python -I -m sail_env.windsurf.train_start " + " ".join(argv if argv is not None else sys.argv[1:]),
              "args": vars(a), "ppo": dataclasses.asdict(cfg), "draws": dataclasses.asdict(draws),
              "note": "A step is one decision of every board of one race; about 4 boards are present on average."}
    if not a.resume:
        (out / "config.json").write_text(json.dumps(config, indent=1, default=str), encoding="utf-8")
    print("training 1 on %s -> %s: %d seed(s) x %d updates of %d steps = %s steps per seed (cap %.2f h)" % (
        jax.devices()[0], out, cfg.num_seeds, cfg.num_updates, steps_per_update, format(cfg.num_updates * steps_per_update, ","),
        a.hours), flush=True)

    init_fn, chunk_fn = make_train(cfg, env, None)
    keys = jax.random.split(jax.random.PRNGKey(a.seed), cfg.num_seeds)
    runner = jax.jit(jax.vmap(init_fn))(keys)
    if a.resume:
        runner = resume(out, runner)
    elif a.teacher == "rule":
        runner = copy_the_rule_sailor(runner, a, cfg, draws, out)
    chunk = jax.jit(jax.vmap(chunk_fn))
    judge = StartJudge(hidden=a.hidden, batch=a.eval_batch)

    best = load_best(out, cfg.num_seeds, runner)
    update = int(runner.update_idx[0])
    last_eval = update
    n_evals = sum(1 for _ in open(out / "eval.jsonl", encoding="utf-8")) if (out / "eval.jsonl").exists() else 0
    try:
        if a.teacher == "rule" and not a.resume:   # how good is the copy, before any PPO
            n_evals = evaluate(a, cfg, judge, runner, best, out, update, n_evals, started)
        while update < cfg.num_updates and time.time() < deadline:
            t0 = time.time()
            runner, metrics = chunk(runner)
            metrics = jax.tree.map(np.asarray, metrics)
            update = int(runner.update_idx[0])
            log_chunk(out, update, steps_per_update, metrics, cfg.updates_per_chunk, time.time() - t0, time.time() - started)
            if update % a.checkpoint_every < cfg.updates_per_chunk:
                save_checkpoint(out, runner, steps_per_update)
            if update - last_eval >= a.eval_every:
                n_evals = evaluate(a, cfg, judge, runner, best, out, update, n_evals, started)
                last_eval = update
    except KeyboardInterrupt:
        print("stopped by hand: saving what there is", flush=True)
    save_checkpoint(out, runner, steps_per_update)
    if update > last_eval or best["score"].max() == -np.inf:   # the latest policy has not been judged yet
        evaluate(a, cfg, judge, runner, best, out, update, n_evals, started)
    finish(a, out, judge, best, steps_per_update, started)
    return 0


def resume(out: Path, runner):
    """Put a run's saved parameters, optimiser state, step count and random key into a freshly made runner (the races in
    progress are not kept: new ones start)."""
    path = out / "state.msgpack"
    if not path.exists():
        raise SystemExit("--resume: %s has no state.msgpack (it is written at every checkpoint)" % out)
    target = {"params": runner.params, "opt_state": runner.opt_state, "update_idx": runner.update_idx, "key": runner.key}
    saved = serialization.from_bytes(target, path.read_bytes())
    print("resumed from update %d" % int(saved["update_idx"][0]), flush=True)
    return runner._replace(params=saved["params"], opt_state=saved["opt_state"], update_idx=saved["update_idx"],
                           key=saved["key"])


def copy_the_rule_sailor(runner, a, cfg, draws, out: Path):
    """The kickstart of the module's README: record the rule sailor on training draws, train every seed's network on it."""
    print("recording the rule sailor on %d training draws ..." % a.teacher_races, flush=True)
    t0 = time.time()
    obs, intents, returns = record_rule_sailor(a.teacher_races, seed=2_000_000, cfg=draws, batch=min(25, a.teacher_races))
    np.savez_compressed(out / "teacher_data.npz", obs=obs, intents=intents, returns=returns)
    counts = np.bincount(intents, minlength=8)
    print("  %d samples in %.0f s; intents %s" % (len(obs), time.time() - t0, counts.tolist()), flush=True)
    cloned = []
    for s in range(cfg.num_seeds):
        one = jax.tree.map(lambda x: x[s], runner.params)
        one, acc, acc_moves = behaviour_clone(one, obs, intents, returns, a.hidden, a.teacher_epochs,
                                              jax.random.PRNGKey(a.seed + 77 + s))
        print("  seed %d copies the rule sailor's intent in %.0f %% of the samples (%.0f %% where it does not hold)" % (
            s, 100 * acc, 100 * acc_moves), flush=True)
        cloned.append(one)
    params = jax.tree.map(lambda *xs: jnp.stack(xs), *cloned)
    return runner._replace(params=params)


def log_chunk(out, update, steps_per_update, metrics, per_chunk, seconds, wall):
    row = {"update": update, "steps": update * steps_per_update, "wall_s": round(wall, 1),
           "steps_per_s": round(per_chunk * steps_per_update / max(seconds, 1e-9), 1)}
    for name in CHUNK_METRICS:
        if name in metrics:
            values = np.asarray(metrics[name], float)
            row[name] = float(np.nanmean(values)) if not np.all(np.isnan(values)) else None
    write_json_line(out / "metrics.jsonl", row)
    f = lambda x: "  -  " if x is None else "%.3f" % x  # noqa: E731
    print("update %5d  steps %11s  return %s  entropy %s  kl %s  ev %s  %.0f steps/s  [%.0f s]" % (
        update, format(row["steps"], ","), f(row.get("episode_return")), f(row.get("entropy")), f(row.get("approx_kl")),
        f(row.get("explained_variance")), row["steps_per_s"], wall), flush=True)


# ------------------------------------------------------------------------------------------------ the evaluation and `best`

def load_best(out: Path, seeds: int, runner) -> dict:
    """The best parameters so far per seed (a tree with the seed axis, as params.msgpack) and their scores."""
    best = {"score": np.full(seeds, -np.inf), "update": np.zeros(seeds, int), "tree": jax.tree.map(np.array, jax.device_get(runner.params["actor"]))}
    if (out / "best.json").exists() and (out / "best.msgpack").exists():
        info = json.loads((out / "best.json").read_text(encoding="utf-8"))
        best["score"] = np.array(info["scores"], float)
        best["update"] = np.array(info["updates"], int)
        saved = serialization.msgpack_restore((out / "best.msgpack").read_bytes())
        best["tree"] = jax.tree.map(np.asarray, saved["actor"])
    return best


def evaluate(a, cfg, judge: StartJudge, runner, best, out: Path, update, n_evals, started) -> int:
    """Judge every seed on a fresh block of SUITE_LIKE races, write the table, keep a seed's best by score_m."""
    first_seed = EVAL_SEED_BASE + n_evals * EVAL_SEED_STEP
    t0 = time.time()
    steps = update * a.num_envs * a.num_steps
    for s in range(cfg.num_seeds):
        actor_params = jax.tree.map(lambda x: x[s], runner.params["actor"])
        result = judge.compare(actor_params, first_seed, a.eval_races, label="policy")
        text = "update %d (%s steps), seed %d\n%s\n" % (update, format(steps, ","), s, result["table"])
        print(text, flush=True)
        with open(out / "eval_tables.txt", "a", encoding="utf-8") as file:
            file.write(text + "\n")
        write_json_line(out / "eval.jsonl", {"update": update, "steps": steps, "seed": s, "first_seed": first_seed,
                                             "races": result["races"], "policy": result["policy"], "rule": result["rule"],
                                             "pairs": result["pairs"], "wall_s": round(time.time() - started, 1)})
        if result["score"] > best["score"][s]:
            best["score"][s], best["update"][s] = result["score"], update
            for leaf_best, leaf_now in zip(jax.tree.leaves(best["tree"]), jax.tree.leaves(runner.params["actor"])):
                leaf_best[s] = np.asarray(leaf_now)[s]
            print("  new best for seed %d: score_m %.1f" % (s, result["score"]), flush=True)
            save_best(out, best, steps, a)
    print("evaluation took %.0f s" % (time.time() - t0), flush=True)
    return n_evals + 1


def save_best(out: Path, best, steps, a) -> None:
    """best.msgpack (the actors, seed axis), best.json (which seed and its scores), and the game's brain file of the best."""
    save_tree(out / "best.msgpack", {"actor": best["tree"]})
    seed = int(np.argmax(best["score"]))
    info = {"best_seed": seed, "scores": [float(x) for x in best["score"]], "updates": [int(x) for x in best["update"]],
            "steps": int(steps), "what": "mean score_m of the policy's boards on the evaluation races, higher is better"}
    (out / "best.json").write_text(json.dumps(info, indent=1), encoding="utf-8")
    export_brain.export_run(out, out / "brain_best.json", seed=seed, part="start", run=out.name, steps=steps)


def finish(a, out: Path, judge: StartJudge, best, steps_per_update, started) -> None:
    """The export, and the final evaluation of the best on the hold-out seeds (once)."""
    if not (out / "best.msgpack").exists():
        print("no evaluation finished: nothing to export", flush=True)
        return
    info = json.loads((out / "best.json").read_text(encoding="utf-8"))
    seed = info["best_seed"]
    export_brain.export_run(out, out / "brain_best.json", seed=seed, part="start", run=out.name, steps=info["steps"])
    print("exported %s (seed %d, evaluation score_m %.1f)" % (out / "brain_best.json", seed, info["scores"][seed]), flush=True)
    if a.final_races > 0:
        tree = jax.tree.map(lambda x: np.asarray(x)[seed], best["tree"])
        result = judge.compare(tree, HOLDOUT_SEED, a.final_races, label="best")
        text = "FINAL, hold-out seeds %d on (SPEC 9.3), best of seed %d (update %d)\n%s\n" % (
            HOLDOUT_SEED, seed, info["updates"][seed], result["table"])
        (out / "final_table.txt").write_text(text, encoding="utf-8")
        print(text, flush=True)
    print("done in %.0f s" % (time.time() - started), flush=True)


if __name__ == "__main__":
    sys.exit(main())
