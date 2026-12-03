"""Summary of a tail-lift block (3-4 December 2026): one short table instead of a thousand CSVs.

    python -I tools/fin_tail/summary.py <out folder> [<out folder 2> ...] [--wait] [--by=tag,mode,body,gear]

--wait first waits until every pool in the folders has printed POOL_DONE (pool.log), so one background
command wakes the chat once per block.

For each case (one CSV) it reads the autopilot's own sheet ("own") and the steps of the sweep, and works out:
  tail lift   = the pitch drop (deg) from "own" to the first step in (positive = the nose went down)
  wet growth  = the wet length's growth (m) over the same step
  crash sheet = the first sheet at which the sailor fell (or none)
and the "own" state: pitch, wet length, the push's place, the fin's up-push and lever, the sail's and the
fin's nose-down moments. Means per group (--by), counts of falls.
"""
import csv
import glob
import os
import sys
import time
from collections import defaultdict


def wait_for_pools(folders):
    while True:
        done = 0
        for folder in folders:
            log = os.path.join(folder, "pool.log")
            if os.path.exists(log) and "POOL_DONE" in open(log, encoding="utf-8", errors="replace").read():
                done += 1
        if done == len(folders):
            return
        time.sleep(30)


def read_case(path):
    with open(path, encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    if not rows or rows[0]["level"] != "own":
        return None
    own = rows[0]
    steps = rows[1:]
    case = {k: own[k] for k in ("tag", "mode", "body", "water", "wind_kt", "twa_deg", "gear")}
    case["source"] = os.path.basename(os.path.dirname(path))
    f = lambda row, key: float(row[key])
    case["own_fell"] = own["fell"] == "1"
    for key in ("sheet", "speed", "pitch", "wet_len", "x_push", "fin_up", "fin_lever", "m_sail", "m_fin", "m_sailor_w", "x_sailor", "feet_excess", "heel_lee", "legs_down", "mast_down"):
        case["own_" + key] = f(own, key)
    case["crash_sheet"] = None
    for row in steps:
        if row["fell"] == "1":
            case["crash_sheet"] = f(row, "sheet") if f(row, "sheet") > 0 else float(row["level"])
            case["crash_kind"] = row.get("fall_kind", "")
            break
    first = steps[0] if steps else None
    if first is not None and first["fell"] != "1":
        case["tail_lift"] = f(own, "pitch") - f(first, "pitch")
        case["wet_growth"] = f(first, "wet_len") - f(own, "wet_len")
        case["speed_gain"] = f(first, "speed") - f(own, "speed")
    else:
        case["tail_lift"] = None
        case["wet_growth"] = None
        case["speed_gain"] = None
    return case


def mean(values):
    values = [v for v in values if v is not None]
    return sum(values) / len(values) if values else float("nan")


def main():
    folders = [a for a in sys.argv[1:] if not a.startswith("--")]
    by = ["source", "tag", "mode", "body", "gear"]
    for a in sys.argv[1:]:
        if a.startswith("--by="):
            by = a.split("=", 1)[1].split(",")
    if "--wait" in sys.argv:
        wait_for_pools(folders)
    cases = []
    for folder in folders:
        for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
            case = read_case(path)
            if case is not None:
                cases.append(case)
    groups = defaultdict(list)
    for case in cases:
        groups[tuple(case[k] for k in by)].append(case)
    head = ["n", "ownfall", "crash%", "pitch", "wet", "push", "fin_up", "lever", "M_sail", "M_fin", "x_sailr", "heel_l", "liftdeg", "wet+", "speed+"]
    print(" ".join("%-10s" % k for k in by) + " " + " ".join("%7s" % h for h in head))
    for key in sorted(groups):
        g = groups[key]
        n = len(g)
        crashed = sum(1 for c in g if c["crash_sheet"] is not None)
        values = [n, sum(1 for c in g if c["own_fell"]), 100.0 * crashed / n,
                  mean([c["own_pitch"] for c in g]), mean([c["own_wet_len"] for c in g]), mean([c["own_x_push"] for c in g]),
                  mean([c["own_fin_up"] for c in g]), mean([c["own_fin_lever"] for c in g]), mean([c["own_m_sail"] for c in g]),
                  mean([c["own_m_fin"] for c in g]), mean([c["own_x_sailor"] for c in g]), mean([c["own_heel_lee"] for c in g]),
                  mean([c["tail_lift"] for c in g]), mean([c["wet_growth"] for c in g]), mean([c["speed_gain"] for c in g])]
        print(" ".join("%-10s" % str(k)[-10:] for k in key) + " " + " ".join("%7.2f" % v if isinstance(v, float) else "%7d" % v for v in values))
    print("%d cases. liftdeg = pitch drop from the autopilot's own sheet to the first step in (+ = nose down); wet+ = wet length growth (m); crash%% = cases that fell somewhere in the sweep." % len(cases))


if __name__ == "__main__":
    main()
