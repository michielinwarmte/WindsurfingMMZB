"""Session 5's stop, part 1: a random agent sails 10,000 starts without an error (SPEC.md 12.1 item 8).

    python -I -m sail_env.windsurf.random_starts [--races=10000] [--batch=1000] [--seed=0]      (from tools/sail_env)

Every board of every race picks one of the 8 intents at random every 0.5 s, from the drop to 30 s after the gun, with
the training draws (SPEC 9). An "error" is a race in which any present board's input or reward is not a finite number,
an input leaves its clip (SPEC 6.3), a position or speed is not finite, or a speed is below 0 or above 40 m/s.
"""

import argparse
import sys
import time

import jax
import jax.numpy as jnp
import numpy as np

from sail_env.windsurf import obs as obslib
from sail_env.windsurf.start_env import DT, N_MAX, DrawConfig, SlalomStartEnv

MAX_DECISIONS = int((300.0 + 30.0) / DT) + 1  # the longest countdown and 30 s after the gun


def _clips():
    lo = np.array([obslib.OBS_CLIP.get(n, (-np.inf, np.inf))[0] for n in obslib.OBS_NAMES], np.float32)
    hi = np.array([obslib.OBS_CLIP.get(n, (-np.inf, np.inf))[1] for n in obslib.OBS_NAMES], np.float32)
    lo[obslib.OBS_NAMES.index("dirty_air")] = 0.5
    lo[np.isinf(lo)] = -1.0  # the unclipped inputs are sines, cosines, flags and sides: all within -1..1
    hi[np.isinf(hi)] = 1.0
    return jnp.asarray(lo), jnp.asarray(hi)


def make_episode(env: SlalomStartEnv, batch: int):
    reset = jax.vmap(env.reset)
    step = jax.vmap(env.step_env)
    lo, hi = _clips()

    def check(obs, reward, s):
        """Per race: True when something is wrong (module doc)."""
        present = s.present
        b = s.boards
        bad_obs = ~jnp.isfinite(obs) | (obs < lo - 1e-4) | (obs > hi + 1e-4)
        bad = (bad_obs.any(-1) | ~jnp.isfinite(reward) | ~jnp.isfinite(b.p).all(-1) | ~jnp.isfinite(b.v)
               | (b.v < -1e-4) | (b.v > 40.0)) & present
        return bad.any(-1)

    @jax.jit
    def episode(key):
        k_reset, k_run = jax.random.split(key)
        obs, s = reset(jax.random.split(k_reset, batch))
        bad0 = check(obs, jnp.zeros((batch, N_MAX)), s)

        def body(carry, k):
            s, done, bad, n_dec = carry
            k1, k2 = jax.random.split(k)
            intents = jax.random.randint(k1, (batch, N_MAX), 0, 8)
            obs2, s2, r, d, info = step(jax.random.split(k2, batch), s, intents)
            live = ~done
            bad = bad | (check(obs2, r, s2) & live)
            s = jax.tree.map(lambda new, old: jnp.where(live.reshape((-1,) + (1,) * (new.ndim - 1)), new, old), s2, s)
            n_dec = n_dec + live.astype(jnp.int32)
            return (s, done | d, bad, n_dec), None

        init = (s, jnp.zeros(batch, bool), bad0, jnp.zeros(batch, jnp.int32))
        (s, done, bad, n_dec), _ = jax.lax.scan(body, init, jax.random.split(k_run, MAX_DECISIONS))
        return s, done, bad, n_dec

    return episode


def run(n_races=10_000, batch=1000, seed=0, verbose=True, cfg: DrawConfig = DrawConfig()):
    env = SlalomStartEnv(cfg)
    episode = make_episode(env, batch)
    t0 = time.time()
    totals = {"races": 0, "errors": 0, "done": 0, "boards": 0, "decisions": 0, "started": 0, "on_time": 0, "ocs_end": 0,
              "penalised": 0, "aground": 0, "fell": 0, "score_sum": 0.0, "lake": 0}
    for first in range(0, n_races, batch):
        s, done, bad, n_dec = jax.device_get(episode(jax.random.PRNGKey(seed + first)))
        count = min(batch, n_races - first)
        present = s.present[:count]
        b = s.boards
        totals["races"] += count
        totals["errors"] += int(bad[:count].sum())
        totals["done"] += int(done[:count].sum())
        totals["boards"] += int(present.sum())
        totals["decisions"] += int((n_dec[:count, None] * present).sum())
        started = b.started[:count] & present
        totals["started"] += int(started.sum())
        totals["on_time"] += int((started & (b.start_t[:count] <= 20.0)).sum())
        totals["ocs_end"] += int((b.ocs[:count] & present).sum())
        totals["penalised"] += int(((b.penalties[:count] > 0) & present).sum())
        totals["aground"] += int((b.aground[:count] & present).sum())
        totals["fell"] += int(((s.falls[:count] > 0) & present).sum())
        totals["score_sum"] += float(np.nansum(np.where(present, s.score[:count], 0.0)))
        totals["lake"] += int(s.course.lake[:count].sum())
        if verbose:
            print("  %d races, %d errors, %.0f s" % (totals["races"], totals["errors"], time.time() - t0), flush=True)
    totals["seconds"] = time.time() - t0
    return totals


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--races", type=int, default=10_000)
    ap.add_argument("--batch", type=int, default=1000)
    ap.add_argument("--seed", type=int, default=0)
    a = ap.parse_args(argv)
    t = run(a.races, a.batch, a.seed)
    boards = max(t["boards"], 1)
    print("\n%d races (%d on lake-shaped water), %d boards, %d board-decisions, in %.0f s (%.0f board-decisions a second)" % (
        t["races"], t["lake"], t["boards"], t["decisions"], t["seconds"], t["decisions"] / max(t["seconds"], 1e-9)))
    print("errors: %d; races finished: %d" % (t["errors"], t["done"]))
    shares = tuple(100.0 * t[k] / boards for k in ("started", "on_time", "ocs_end", "penalised", "aground", "fell"))
    print("random intents: started %.1f %%, on time %.1f %%, OCS at the end %.1f %%, penalised %.1f %%, aground %.1f %%, "
          "fell %.1f %%, mean score_m %.0f" % (shares + (t["score_sum"] / boards,)))
    return 0 if t["errors"] == 0 and t["done"] == t["races"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
