"""Parity test 1, the Python half (SPEC.md 12.3): the situations frozen in Godot races (Game/dev/parity_inputs.gd writes
`in_<scenario>.json` files) are given to the fork's obs.py, and each of the 89 numbers is compared with the number the
game made from the same record. Within 1e-4 is green.

    python -I tools/parity/parity_inputs.py <folder with in_*.json> [--tol=1e-4]
"""

import glob
import json
import os
import sys

import jax

jax.config.update("jax_enable_x64", True)
import jax.numpy as jnp  # noqa: E402
import numpy as np  # noqa: E402

from sail_env.windsurf import game_numbers  # noqa: E402
from sail_env.windsurf.geo import wrap180  # noqa: E402
from sail_env.windsurf.obs import OBS_NAMES, observe  # noqa: E402

MAX_MARKS = 12
MAX_OTHERS = 8


def _f(x):
    return jnp.asarray(x, jnp.float64)


def to_sit(rec):
    """The game's situation record (JSON) as the arrays obs.observe() reads (padded to fixed sizes so one jit serves all)."""
    me, drv, others = rec["self"], rec["driver"], rec["others"]
    marks = np.zeros((MAX_MARKS, 2))
    sides = np.zeros(MAX_MARKS)
    for k, (m, s) in enumerate(zip(rec["marks"], rec["mark_sides"])):
        marks[k], sides[k] = m, s
    count = len(others["p"])
    pad = MAX_OTHERS - count
    assert pad >= 0

    def col(name, fill=0.0):
        return _f(list(map(float, others[name])) + [fill] * pad)

    op = np.zeros((MAX_OTHERS, 2))
    for k, p in enumerate(others["p"]):
        op[k] = p
    card = rec["card"]
    return {
        "t_s": _f(rec["t_s"]),
        "self": {"p": _f(me["p"]), "heading_deg": _f(me["heading_deg"]), "speed_ms": _f(me["speed_ms"]),
                 "planing": _f(me["planing"]), "sailing": _f(me["sailing"]), "in_manoeuvre": _f(me["in_manoeuvre"]),
                 "since_manoeuvre_s": _f(me["since_manoeuvre_s"]), "started": _f(me["started"]), "ocs": _f(me["ocs"]),
                 "penalties": _f(me["penalties"]), "tack": _f(me["tack"])},
        "driver": {"wanted_off_deg": _f(drv["wanted_off_deg"]), "gybe_pending": _f(drv["gybe_pending"]),
                   "holding": _f(drv["holding"]), "may_gybe": _f(drv["may_gybe"])},
        "wind_ref": {"from_deg": _f(rec["wind_ref"]["from_deg"]), "speed_ms": _f(rec["wind_ref"]["speed_ms"])},
        "wind_here": {"from_deg": _f(rec["wind_here"]["from_deg"]), "speed_ms": _f(rec["wind_here"]["speed_ms"])},
        "wind_ahead_speed_ms": _f(rec["wind_ahead_speed_ms"]), "course_axis_deg": _f(rec["course_axis_deg"]),
        "line": {k: _f(rec["line"][k]) for k in ("boat", "pin", "in_dir")},
        "marks": _f(marks), "mark_sides": _f(sides), "n_marks": jnp.asarray(rec["n_marks"], jnp.int32),
        "next_mark": jnp.asarray(rec["next_mark"], jnp.int32), "finish": _f(rec["finish"]),
        "others": {"p": _f(op), "heading_deg": col("heading_deg"), "speed_ms": col("speed_ms"), "sailing": col("sailing"),
                   "tack": col("tack", 1.0), "next_mark": jnp.asarray(list(others["next_mark"]) + [-1] * pad, jnp.int32),
                   "present": _f([1.0] * count + [0.0] * pad)},
        "shore": {k: _f(rec["shore"][k]) for k in ("lake", "ahead_m", "left_m", "right_m")},
        "card": {"twa_grid": _f(card["twa_grid"]), "polar_fast5": _f(card["polar_fast5"]), "k_v": _f(card["k_v"]),
                 "delta_deg": _f(card["delta_deg"]), "gybe_cost_s": _f(card["gybe_cost_s"]), "t90_s": _f(card["t90_s"]),
                 "gybe_radius_m": _f(card["gybe_radius_m"]), "gybe_fall_share": _f(card["gybe_fall_share"]),
                 "replane_s": _f(card["replane_s"]), "gybe_duration_s": _f(card["gybe_duration_s"])},
    }


def main(argv):
    folder = argv[1]
    tol = 1e-4
    for a in argv[2:]:
        if a.startswith("--tol="):
            tol = float(a.split("=")[1])
    n = game_numbers.load()
    run = jax.jit(lambda sit: observe(sit, n))
    rows = []   # (scenario, board, t, intent, diffs (89,), game (89,), fork (89,))
    notes = {"rule18_possible": 0, "twa_near_180": 0, "with_shore": 0, "not_started": 0, "started": 0, "sailing_false": 0,
             "in_manoeuvre": 0, "ocs": 0, "holding": 0, "others_present": 0}
    for path in sorted(glob.glob(os.path.join(folder, "in_*.json"))):
        data = json.load(open(path, encoding="utf-8"))
        for s in data["samples"]:
            rec = s["situation"]
            fork = np.asarray(run(to_sit(rec)))
            game = np.asarray(s["observation"], np.float64)
            rows.append((data["scenario"], s["board"], s["t_s"], s["intent"], np.abs(game - fork), game, fork))
            me = rec["self"]
            twa = float(wrap180(rec["wind_ref"]["from_deg"] - me["heading_deg"]))
            notes["twa_near_180"] += abs(abs(twa) - 180.0) < 1.0
            notes["rule18_possible"] += bool(me["started"]) and any(m >= 0 and m == rec["next_mark"] for m in rec["others"]["next_mark"])
            notes["with_shore"] += bool(rec["shore"]["lake"])
            notes["started" if me["started"] else "not_started"] += 1
            notes["sailing_false"] += not me["sailing"]
            notes["in_manoeuvre"] += bool(me["in_manoeuvre"])
            notes["ocs"] += bool(me["ocs"])
            notes["holding"] += bool(rec["driver"]["holding"])
            notes["others_present"] += len(rec["others"]["p"])
    if not rows:
        print("no situations found in", folder)
        return 2
    diffs = np.stack([r[4] for r in rows])
    worst_per_name = diffs.max(axis=0)
    overall = float(diffs.max())
    out = ["Parity test 1 (inputs): %d situations from %d scenarios, 89 numbers each, tolerance %g" % (
        len(rows), len({r[0] for r in rows}), tol)]
    out.append("largest difference over everything: %.3e -> %s" % (overall, "GREEN" if overall <= tol else "RED"))
    out.append("")
    out.append("Largest difference per input (only those above 1e-9 are listed; the other %d are exactly or nearly equal):" % int((worst_per_name <= 1e-9).sum()))
    for i in np.argsort(-worst_per_name):
        if worst_per_name[i] > 1e-9:
            at = int(np.argmax(diffs[:, i]))
            out.append("  %-24s %.3e   (in %s board %d at t=%.1f s: game %.6f, fork %.6f)" % (
                OBS_NAMES[i], worst_per_name[i], rows[at][0], rows[at][1], rows[at][2], rows[at][5][i], rows[at][6][i]))
    out.append("")
    per_sit = diffs.max(axis=1)
    out.append("Worst situations:")
    for at in np.argsort(-per_sit)[:8]:
        out.append("  %s board %d t=%.1f s intent %d: worst %.3e at %s" % (
            rows[at][0], rows[at][1], rows[at][2], rows[at][3], per_sit[at], OBS_NAMES[int(np.argmax(diffs[at]))]))
    out.append("")
    out.append("Situations above the tolerance: %d of %d" % (int((per_sit > tol).sum()), len(rows)))
    out.append("What the situations covered: %s" % ", ".join("%s %d" % (k, v) for k, v in notes.items()))
    out.append("Rule 18 (both boards sailing to the same next mark): %s. Tack sign at -180 deg (|TWA| within 1 deg of 180): %d situations." % (
        "appears in %d situations" % notes["rule18_possible"] if notes["rule18_possible"] else "did not come up", notes["twa_near_180"]))
    text = "\n".join(out)
    print(text)
    open(os.path.join(folder, "inputs_result.txt"), "w", encoding="utf-8").write(text + "\n")
    return 0 if overall <= tol else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
