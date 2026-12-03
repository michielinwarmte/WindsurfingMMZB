"""The porpoise table from pitch_budget.gd logs (3-4 December 2026): per run, the bounce and which force feeds it.

    python -I tools/fin_tail/porpoise.py <folder with pb_*.log> [--wait]

From each log's section 4 (each stage's power into the hull's oscillation, W; + pumps, - damps) and section 5
(the pitch's mean and swing, the bounce's frequency, the wet front's range). Means per arm.
"""
import glob
import os
import re
import sys
import time
from collections import defaultdict

STAGES = ["buoyancy", "hull water", "fin", "mast foot", "feet (force + moment)", "clip withheld"]


def parse(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    if "4. What feeds the bounce" not in text:
        return None
    out = {}
    for stage in STAGES:
        m = re.search(r"^\s+%s\s+pitch\s+(-?[\d.]+)\s+heave\s+(-?[\d.]+)" % re.escape(stage), text, re.M)
        if m:
            out[stage + " P"] = float(m.group(1))
            out[stage + " H"] = float(m.group(2))
    m = re.search(r"mean (-?[\d.]+) deg, SD ([\d.]+) deg, the bounce at ([\d.]+) Hz.*?from (-?[\d.]+) to (-?[\d.]+) m", text)
    if m:
        out["pitch"], out["sd"], out["hz"] = float(m.group(1)), float(m.group(2)), float(m.group(3))
        out["front_swing"] = float(m.group(5)) - float(m.group(4))
    m = re.search(r"^\s+speed m/s\s+(-?[\d.]+)", text, re.M)
    if m:
        out["speed"] = float(m.group(1))
    m = re.search(r"^\s+wet length m\s+(-?[\d.]+)", text, re.M)
    if m:
        out["wet"] = float(m.group(1))
    return out


def main():
    folder = [a for a in sys.argv[1:] if not a.startswith("--")][0]
    if "--wait" in sys.argv:
        log = os.path.join(folder, "pool.log")
        while not (os.path.exists(log) and "POOL_DONE" in open(log, encoding="utf-8", errors="replace").read()):
            time.sleep(20)
    groups = defaultdict(list)
    fell = defaultdict(int)
    for path in sorted(glob.glob(os.path.join(folder, "pb_*.log"))):
        arm = os.path.basename(path).split("_")[1]
        result = parse(path)
        if result is None:
            fell[arm] += 1
            continue
        groups[arm].append(result)
    cols = ["speed", "wet", "pitch", "sd", "hz", "front_swing"] + [s + " P" for s in STAGES] + [s + " H" for s in STAGES[:5]]
    short = {"feet (force + moment) P": "feet P", "feet (force + moment) H": "feet H", "clip withheld P": "clip P"}
    print("%-13s %2s %3s " % ("arm", "n", "out") + " ".join("%8s" % short.get(c, c)[:8] for c in cols))
    for arm in sorted(groups):
        g = groups[arm]
        means = [sum(r.get(c, 0.0) for r in g) / len(g) for c in cols]
        print("%-13s %2d %3d " % (arm, len(g), fell[arm]) + " ".join("%8.2f" % v for v in means))
    print("sd = the pitch's swing (deg), hz = the bounce; P / H = each force's power into the pitch / heave oscillation (W, + pumps, - damps); out = runs that fell (no budget).")


if __name__ == "__main__":
    main()
