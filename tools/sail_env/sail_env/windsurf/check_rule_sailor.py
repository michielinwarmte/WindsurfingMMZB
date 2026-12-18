"""Session 5's stop: the rule sailor's starts in the fork against session 4's baseline from the game.

    python -I -m sail_env.windsurf.check_rule_sailor [--races=200] [--seed=700001]      (from tools/sail_env)

Races drawn like the suite's phase S3 slaloms (start_env.SUITE_LIKE: three boards, 80 % lake, the whole countdown, the
card as measured), sailed by the rule sailor (rule_sailor.py) on every board, measured the suite's way:

- on time (`start %`): a start that counts within 20 s of the gun (random_suite.py: START_SPARE_S 20, the drops are
  reachable);
- speed over the line, share of top (`ai_suite_measure.py --what=starts`): the first crossing of the line (extended)
  toward the course from 30 s before the gun on, heading within 60 deg of the way to mark 1; its speed over the board's
  top speed in the 30 s after (sampled every 0.5 s here);
- `score_m` at +30 s, not over early at the gun, no fall, no penalty, the start's median seconds after the gun.

Session 4's baseline (tactics_sim_PROGRESS.md, `s4_rule_holdout_g0`): on time 75.3 %, share of top median 0.57
(middle half 0.45 to 0.75), score_m median 237.6, not over early 87.0 %, no fall 95.0 %, no penalty 97.3 %, start
3.8 s after the gun. The stop (SPEC 11): on time within 10 points, share of top within 0.1.
"""

import argparse
import math
import sys
import time

import jax
import jax.numpy as jnp
import numpy as np

from sail_env.windsurf import board as boardlib
from sail_env.windsurf import course as courselib
from sail_env.windsurf.rule_sailor import RuleSailor, View
from sail_env.windsurf.start_env import N_MAX, SUITE_LIKE, SlalomStartEnv

BASELINE = {"on time %": 75.3, "share of top (median)": 0.57, "score_m (median)": 237.6, "not over early %": 87.0,
            "no fall %": 95.0, "no penalty %": 97.3, "start s after gun (median)": 3.8}


def make_views(env: SlalomStartEnv):
    """A jitted function: everything the rule sailors read, for a batch of races."""
    angles = jnp.arange(0.0, 181.0, 1.0)

    def one(state):
        t = state.t
        w_r, s_r = env.ref_wind(state, t)
        b = state.boards
        may = jax.vmap(boardlib.may_gybe)(b)
        polar = jax.vmap(lambda c: jax.vmap(lambda a: boardlib.polar(c, True, a, s_r, env.knot))(angles))(state.bc)
        spots = jax.vmap(lambda s: courselib.slalom_spot(state.course, s, env.n))(state.spot)
        c = state.course
        return {"t": t, "w_r": w_r, "p": b.p, "h": b.h, "v": b.v, "tack": b.tack, "sailing": b.sailing,
                "gybing": b.gybing, "pending": b.pending, "holding": b.holding, "wanted_off": b.wanted_off, "may": may,
                "started": b.started, "ocs": b.ocs, "boat": c.boat, "pin": c.pin, "in_dir": c.in_dir, "n_hat": c.n_hat,
                "mark1": c.marks[0], "w0": c.w0_deg, "area_lo": c.area_lo, "area_hi": c.area_hi, "spot": state.spot,
                "polar": polar, "spots": spots, "present": state.present}

    return jax.jit(jax.vmap(one))


def view_of(x, r, i):
    table = x["polar"][r, i]
    return View(t=float(x["t"][r]), w_ref=float(x["w_r"][r]), p=x["p"][r, i], h=float(x["h"][r, i]), v=float(x["v"][r, i]),
                tack=float(x["tack"][r, i]), sailing=bool(x["sailing"][r, i]), gybing=bool(x["gybing"][r, i]),
                pending=bool(x["pending"][r, i]), holding=bool(x["holding"][r, i]), wanted_off=float(x["wanted_off"][r, i]),
                may_gybe=bool(x["may"][r, i]), started=bool(x["started"][r, i]), ocs=bool(x["ocs"][r, i]),
                boat=x["boat"][r], pin=x["pin"][r], in_dir=x["in_dir"][r], n_hat=x["n_hat"][r], mark1=x["mark1"][r],
                w0=float(x["w0"][r]), area_lo=x["area_lo"][r], area_hi=x["area_hi"][r], spot_share=float(x["spot"][r, i]),
                polar=lambda a, tb=table: float(np.interp(min(max(abs(a), 0.0), 180.0), np.arange(181.0), tb)),
                slot_spot=x["spots"][r, i])


def run(races=200, seed=700001, batch=100, verbose=True):
    env = SlalomStartEnv(SUITE_LIKE)
    reset = jax.jit(jax.vmap(env.reset))
    step = jax.jit(jax.vmap(env.step_env))
    views = make_views(env)
    rows = []
    t_start = time.time()
    for first in range(0, races, batch):
        count = min(batch, races - first)
        keys = jnp.stack([jax.random.PRNGKey(seed + first + r) for r in range(count)])
        _, state = reset(keys)
        sailors = [[RuleSailor() for _ in range(N_MAX)] for _ in range(count)]
        track = []
        key = jax.random.PRNGKey(seed + 10**6 + first)
        cd = np.asarray(state.countdown_s)
        n_dec = int(round((cd.max() + SUITE_LIKE.t_end_s) / 0.5)) + 1
        for _ in range(n_dec):
            x = jax.device_get(views(state))
            intents = np.zeros((count, N_MAX), np.int32)
            for r in range(count):
                if x["t"][r] >= SUITE_LIKE.t_end_s - 1e-4:
                    continue
                for i in range(N_MAX):
                    if x["present"][r, i]:
                        intents[r, i] = sailors[r][i].act(view_of(x, r, i))
            track.append({"t": x["t"].copy(), "p": x["p"].copy(), "v": x["v"].copy(), "h": x["h"].copy(), "ocs": x["ocs"].copy()})
            key, k = jax.random.split(key)
            done_now = x["t"] >= SUITE_LIKE.t_end_s - 1e-4
            if done_now.all():
                break
            _, new_state, _, _, info = step(jax.random.split(k, count), state, jnp.asarray(intents))
            # Finished races stay as they are (no auto-reset here).
            state = jax.tree.map(lambda a, b: jnp.where(jnp.asarray(done_now).reshape((-1,) + (1,) * (a.ndim - 1)), b, a),
                                 new_state, state)
        final = jax.device_get(state)
        rows += measure(final, track, count)
        if verbose:
            print("  %d races in %.0f s" % (first + count, time.time() - t_start), flush=True)
    return rows


def measure(final, track, count):
    """The suite's measures for every board of a batch of finished races."""
    rows = []
    ts = np.stack([s["t"] for s in track], 1)       # (R, T)
    ps = np.stack([s["p"] for s in track], 1)       # (R, T, N, 2)
    vs = np.stack([s["v"] for s in track], 1)       # (R, T, N)
    hs = np.stack([s["h"] for s in track], 1)
    ocs = np.stack([s["ocs"] for s in track], 1)
    b, c = final.boards, final.course
    for r in range(count):
        boat, pin, m1 = c.boat[r], c.pin[r], c.marks[r, 0]
        mid = 0.5 * (boat + pin)
        toward = math.degrees(math.atan2(*(m1 - mid))) % 360.0
        nvec = np.array([math.sin(math.radians(toward)), math.cos(math.radians(toward))])

        def side(q):
            return (boat[0] - pin[0]) * (q[1] - pin[1]) - (boat[1] - pin[1]) * (q[0] - pin[0])

        for i in range(N_MAX):
            if not final.present[r, i]:
                continue
            share = float("nan")
            for k in range(1, ts.shape[1]):
                if ts[r, k] < -30.0 or ts[r, k] > SUITE_LIKE.t_end_s:
                    continue
                a, q = ps[r, k - 1, i], ps[r, k, i]
                turn = abs((hs[r, k, i] - toward + 180.0) % 360.0 - 180.0)
                if side(a) * side(q) < 0 and turn < 60.0 and (q - mid) @ nvec > (a - mid) @ nvec:
                    after = (ts[r] >= ts[r, k]) & (ts[r] <= ts[r, k] + 30.0)
                    top = vs[r, after, i].max()
                    share = vs[r, k, i] / top if top > 0 else float("nan")
                    break
            start_t = float(b.start_t[r, i])
            rows.append({"started": bool(b.started[r, i]), "start_t": start_t,
                         "on_time": bool(b.started[r, i]) and start_t <= 20.0, "share_of_top": share,
                         "score_m": float(final.score[r, i]), "falls": int(final.falls[r, i]),
                         "penalties": int(b.penalties[r, i]),
                         "ocs_at_gun": bool(ocs[r, np.argmin(np.abs(ts[r])), i]),
                         "lake": bool(c.lake[r]), "countdown": float(final.countdown_s[r]),
                         "kind": int(final.drop_kind[r])})
    return rows


def summary(rows):
    on_time = 100.0 * np.mean([r["on_time"] for r in rows])
    shares = np.array([r["share_of_top"] for r in rows if not math.isnan(r["share_of_top"])])
    starts = np.array([r["start_t"] for r in rows if r["started"]])
    out = {
        "on time %": on_time,
        "share of top (median)": float(np.median(shares)) if len(shares) else float("nan"),
        "share of top (middle half)": "%.2f to %.2f" % tuple(np.percentile(shares, [25, 75])) if len(shares) else "-",
        "score_m (median)": float(np.median([r["score_m"] for r in rows])),
        "not over early %": 100.0 * np.mean([not r["ocs_at_gun"] for r in rows]),
        "no fall %": 100.0 * np.mean([r["falls"] == 0 for r in rows]),
        "no penalty %": 100.0 * np.mean([r["penalties"] == 0 for r in rows]),
        "start s after gun (median)": float(np.median(starts)) if len(starts) else float("nan"),
        "boards": len(rows), "crossings measured": len(shares),
    }
    return out


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--races", type=int, default=200)
    ap.add_argument("--seed", type=int, default=700001)
    ap.add_argument("--batch", type=int, default=100)
    a = ap.parse_args(argv)
    t0 = time.time()
    rows = run(a.races, a.seed, a.batch)
    s = summary(rows)
    print("\n%-30s %12s %12s" % ("measure", "fork", "game (s4)"))
    for k, v in s.items():
        base = BASELINE.get(k, "")
        print("%-30s %12s %12s" % (k, ("%.2f" % v) if isinstance(v, float) else v, base))
    for name, sel in (("lake", lambda r: r["lake"]), ("open", lambda r: not r["lake"])):
        sub = [r for r in rows if sel(r)]
        if sub:
            ss = summary(sub)
            print("  %s: on time %.1f %%, share of top %.2f, score_m %.0f (%d boards)" % (
                name, ss["on time %"], ss["share of top (median)"], ss["score_m (median)"], len(sub)))
    for kind, name in enumerate(("start box", "behind the line", "anywhere")):
        sub = [r for r in rows if r["kind"] == kind]
        if sub:
            ss = summary(sub)
            print("  %s: on time %.1f %%, share of top %.2f, score_m %.0f (%d boards)" % (
                name, ss["on time %"], ss["share of top (median)"], ss["score_m (median)"], len(sub)))
    print("%.0f s" % (time.time() - t0))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
