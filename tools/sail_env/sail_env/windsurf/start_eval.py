"""The fork's own judgement of a start policy (plan 9.2, SPEC 9.2, 9.3), and the rule sailor's starts recorded as a teacher.

    judge = StartJudge(hidden=64, batch=48)
    result = judge.compare(actor_params, first_seed=1_000_000, races=48)      # the policy and the rule sailor, same draws
    print(result["table"])

The draws are `start_env.SUITE_LIKE` (three boards a race, 80 % lake, the whole countdown, the card as measured, the
suite's line lengths): the nearest the fork has to the game's phase S3. A race is drawn from its seed, so the policy and
the rule sailor sail exactly the same races (the same course, wind, drops and the same random numbers for falls).
The policy plays the highest of its 8 outputs, as the game does (SPEC 7.1), not a draw from them.

The measures are those of `check_rule_sailor.py` (the suite's way): on time, speed over the line (share of top), score_m,
not over early, no fall, no penalty. Seeds: training never uses these keys; the periodic evaluations use fresh seeds from
EVAL_SEED_BASE on, each time a new block; the hold-out seeds (SPEC 9.3) start at HOLDOUT_SEED and are for the final
evaluation only.

The second half of the file records what the rule sailor does on the TRAINING draws (obs, intent, reward), so that the
policy can first learn to copy it (behaviour cloning, `train_start.py --teacher rule`): ppo.py's own kickstarting needs a
teacher that runs inside jit, and the rule sailor is plain Python.
"""

import math
import time

import jax
import jax.numpy as jnp
import numpy as np

from sail_env.train.ppo import Actor
from sail_env.windsurf import board as boardlib
from sail_env.windsurf.check_rule_sailor import BASELINE, make_views, measure, summary, view_of
from sail_env.windsurf.rule_sailor import RuleSailor
from sail_env.windsurf.start_env import DT, GAMMA, N_MAX, SUITE_LIKE, DrawConfig, SlalomStartEnv

HOLDOUT_SEED = 700001        # the fork's hold-out (SPEC 9.3): final evaluation only
EVAL_SEED_BASE = 1_000_000   # periodic evaluations: block k uses seeds EVAL_SEED_BASE + k x EVAL_SEED_STEP + 0, 1, ...
EVAL_SEED_STEP = 10_000
MAX_COUNTDOWN_S = 300.0


def sign_test_p(wins: int, losses: int) -> float:
    """Two-sided sign test: how likely a split this uneven is when both are equally good (ties left out)."""
    n = wins + losses
    if n == 0:
        return 1.0
    k = min(wins, losses)
    tail = sum(math.comb(n, i) for i in range(k + 1)) / 2.0 ** n
    return min(1.0, 2.0 * tail)


def race_scores(final) -> np.ndarray:
    """The mean score_m of the present boards of each race (the pairs of the sign test)."""
    score = np.where(np.asarray(final.present), np.asarray(final.score), np.nan)
    return np.nanmean(score, axis=1)


class StartJudge:
    """Sails batches of SUITE_LIKE races for a policy and for the rule sailor and measures both. One batch size, so every
    function is compiled once for the whole run."""

    def __init__(self, hidden=64, batch=48):
        self.batch = batch
        self.env = SlalomStartEnv(SUITE_LIKE)
        self.actor = Actor(boardlib.N_ACTIONS, hidden)
        self.reset = jax.jit(jax.vmap(self.env.reset))
        self.step = jax.jit(jax.vmap(self.env.step_env))
        self.views = make_views(self.env)
        self.n_dec = int(round((MAX_COUNTDOWN_S + SUITE_LIKE.t_end_s) / DT)) + 1
        self.policy_episode = self._make_policy_episode()
        self.rule_cache = {}   # first seed -> (rows, race scores) of the rule sailor: several seeds share its races

    def _keys(self, first_seed):
        return jax.vmap(jax.random.PRNGKey)(first_seed + jnp.arange(self.batch))

    # ------------------------------------------------------------------------------------------- the policy's races

    def _make_policy_episode(self):
        env, actor, batch = self.env, self.actor, self.batch
        reset, step = jax.vmap(env.reset), jax.vmap(env.step_env)
        t_end = SUITE_LIKE.t_end_s

        @jax.jit
        def episode(actor_params, reset_keys, key):
            obs, state = reset(reset_keys)

            def body(carry, _):
                obs, state, key = carry
                finished = state.t >= t_end - 1e-4
                intents = jnp.argmax(actor.apply(actor_params, obs), axis=-1)   # the highest output (SPEC 7.1)
                key, k = jax.random.split(key)
                b = state.boards
                seen = {"t": state.t, "p": b.p, "v": b.v, "h": b.h, "ocs": b.ocs}
                obs2, state2, _, _, _ = step(jax.random.split(k, batch), state, intents)
                # Finished races stay as they are (no auto-reset here).
                state = jax.tree.map(lambda new, old: jnp.where(finished.reshape((-1,) + (1,) * (new.ndim - 1)), old, new),
                                     state2, state)
                obs = jnp.where(finished[:, None, None], obs, obs2)
                return (obs, state, key), seen

            (_, state, _), seen = jax.lax.scan(body, (obs, state, key), None, length=self.n_dec)
            return state, seen

        return episode

    def sail_policy(self, actor_params, first_seed):
        key = jax.random.PRNGKey(first_seed + 10 ** 6)
        final, seen = self.policy_episode(actor_params, self._keys(first_seed), key)
        final, seen = jax.device_get((final, seen))
        track = [{k: v[i] for k, v in seen.items()} for i in range(self.n_dec)]
        return final, track

    # ------------------------------------------------------------------------------------------- the rule sailor's races

    def sail_rule(self, first_seed):
        """The rule sailor on every board, as check_rule_sailor.run() does it, with this judge's compiled functions."""
        count = self.batch
        _, state = self.reset(self._keys(first_seed))
        sailors = [[RuleSailor() for _ in range(N_MAX)] for _ in range(count)]
        track = []
        key = jax.random.PRNGKey(first_seed + 10 ** 6)
        for _ in range(self.n_dec):
            x = jax.device_get(self.views(state))
            done_now = x["t"] >= SUITE_LIKE.t_end_s - 1e-4
            intents = np.zeros((count, N_MAX), np.int32)
            for r in range(count):
                if done_now[r]:
                    continue
                for i in range(N_MAX):
                    if x["present"][r, i]:
                        intents[r, i] = sailors[r][i].act(view_of(x, r, i))
            track.append({"t": x["t"].copy(), "p": x["p"].copy(), "v": x["v"].copy(), "h": x["h"].copy(),
                          "ocs": x["ocs"].copy()})
            if done_now.all():
                break
            key, k = jax.random.split(key)
            _, new_state, _, _, _ = self.step(jax.random.split(k, count), state, jnp.asarray(intents))
            state = jax.tree.map(lambda a, b: jnp.where(jnp.asarray(done_now).reshape((-1,) + (1,) * (a.ndim - 1)), b, a),
                                 new_state, state)
        return jax.device_get(state), track

    # ------------------------------------------------------------------------------------------- the comparison

    def compare(self, actor_params, first_seed, races, with_rule=True, label="policy"):
        """The policy (and the rule sailor) on `races` races from `first_seed` on (rounded up to whole batches).
        Returns {"policy": summary, "rule": summary, "pairs": (wins, losses, ties, p), "table": text, "score": mean score_m
        of the policy's boards}."""
        rows = {"policy": [], "rule": []}
        scores = {"policy": [], "rule": []}
        for first in range(first_seed, first_seed + races, self.batch):
            final, track = self.sail_policy(actor_params, first)
            rows["policy"] += measure(final, track, self.batch)
            scores["policy"].append(race_scores(final))
            if with_rule:
                if first not in self.rule_cache:
                    final, track = self.sail_rule(first)
                    self.rule_cache = {**{k: v for k, v in self.rule_cache.items() if k > first - 10 * EVAL_SEED_STEP},
                                       first: (measure(final, track, self.batch), race_scores(final))}
                rule_rows, rule_scores = self.rule_cache[first]
                rows["rule"] += rule_rows
                scores["rule"].append(rule_scores)
        out = {"races": len(np.concatenate(scores["policy"])), "first_seed": first_seed}
        out["policy"] = _summary_with_mean(rows["policy"])
        out["score"] = out["policy"]["score_m (mean)"]
        if with_rule:
            out["rule"] = _summary_with_mean(rows["rule"])
            a, b = np.concatenate(scores["policy"]), np.concatenate(scores["rule"])
            wins, losses, ties = int((a > b + 1e-6).sum()), int((a < b - 1e-6).sum()), int((np.abs(a - b) <= 1e-6).sum())
            out["pairs"] = (wins, losses, ties, sign_test_p(wins, losses))
        out["table"] = format_table(out, label)
        return out


def _summary_with_mean(rows):
    s = summary(rows)
    scores = np.array([r["score_m"] for r in rows], float)
    s["score_m (mean)"] = float(np.nanmean(scores))
    return s


TABLE_ROWS = ["score_m (mean)", "score_m (median)", "on time %", "share of top (median)", "not over early %", "no fall %",
              "no penalty %", "start s after gun (median)"]


def format_table(result, label="policy") -> str:
    """The evaluation table of 9.2: the policy next to the rule sailor on the same races, and session 4's baseline."""
    has_rule = "rule" in result
    head = "%-28s %12s %12s %12s" % ("measure (SUITE_LIKE draws)", label, "rule sailor" if has_rule else "", "game (s4)")
    lines = [head]
    for name in TABLE_ROWS:
        p = result["policy"][name]
        r = result["rule"][name] if has_rule else ""
        base = BASELINE.get(name, "")
        lines.append("%-28s %12s %12s %12s" % (name, _fmt(p), _fmt(r), _fmt(base)))
    lines.append("%d races (seeds from %d), %d boards" % (result["races"], result["first_seed"], result["policy"]["boards"]))
    if has_rule:
        w, l, t, p = result["pairs"]
        lines.append("mean score_m per race, %s against the rule sailor: better in %d, worse in %d, equal in %d races "
                     "(sign test p = %.3f)" % (label, w, l, t, p))
    return "\n".join(lines)


def _fmt(x):
    return ("%.2f" % x) if isinstance(x, float) else str(x)


# =================================================================================================== the teacher's data

def record_rule_sailor(races, seed, cfg: DrawConfig = DrawConfig(), batch=25, verbose=True):
    """The rule sailor on every board of `races` TRAINING draws (self-play: all boards are rule sailors). Returns what a
    policy needs to copy it and what the critic needs to value it, for every board at every decision before the end:

        obs (n, 89) float32, intent (n,) int, ret (n,) the discounted return (gamma 0.998) of the rewards that followed.
    """
    env = SlalomStartEnv(cfg)
    reset, step = jax.jit(jax.vmap(env.reset)), jax.jit(jax.vmap(env.step_env))
    views = make_views(env)
    all_obs, all_intent, all_ret = [], [], []
    t0 = time.time()
    for first in range(0, races, batch):
        count = min(batch, races - first)
        keys = jax.vmap(jax.random.PRNGKey)(seed + first + jnp.arange(batch))
        obs, state = reset(keys)
        present = np.asarray(state.present)
        sailors = [[RuleSailor() for _ in range(N_MAX)] for _ in range(batch)]
        key = jax.random.PRNGKey(seed + 10 ** 6 + first)
        history = []   # per decision: obs (B, N, 89), intents (B, N), reward (B, N), live (B,)
        n_dec = int(round((MAX_COUNTDOWN_S + cfg.t_end_s) / DT)) + 1
        for _ in range(n_dec):
            x = jax.device_get(views(state))
            live = x["t"] < cfg.t_end_s - 1e-4
            if not live[:count].any():
                break
            intents = np.zeros((batch, N_MAX), np.int32)
            for r in range(count):
                if live[r]:
                    for i in range(N_MAX):
                        if present[r, i]:
                            intents[r, i] = sailors[r][i].act(view_of(x, r, i))
            key, k = jax.random.split(key)
            obs2, state2, reward, _, _ = step(jax.random.split(k, batch), state, jnp.asarray(intents))
            history.append((np.asarray(obs), intents, np.asarray(reward), live))
            keep = jnp.asarray(live).reshape((-1,) + (1,) * 0)
            state = jax.tree.map(lambda new, old: jnp.where(keep.reshape((-1,) + (1,) * (new.ndim - 1)), new, old),
                                 state2, state)
            obs = jnp.where(keep[:, None, None], obs2, obs)
        # discounted returns, backwards in time (every episode ends at +30 s: nothing to bootstrap)
        ret = np.zeros((batch, N_MAX), np.float32)
        returns = []
        for o, a, r, live in reversed(history):
            ret = np.where(live[:, None], r + GAMMA * ret, 0.0).astype(np.float32)
            returns.append(ret)
        returns.reverse()
        for (o, a, r, live), g in zip(history, returns):
            mask = live[:count, None] & present[:count]
            all_obs.append(o[:count][mask])
            all_intent.append(a[:count][mask])
            all_ret.append(g[:count][mask])
        if verbose:
            print("  rule sailor recorded: %d races, %d samples, %.0f s" % (
                first + count, sum(len(x) for x in all_intent), time.time() - t0), flush=True)
    return (np.concatenate(all_obs).astype(np.float32), np.concatenate(all_intent).astype(np.int32),
            np.concatenate(all_ret).astype(np.float32))
