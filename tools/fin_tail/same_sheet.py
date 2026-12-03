"""Arms compared with a reference at the same sheet (3-4 December 2026): the sweeps' steps read off at common
sheet values, so the autopilot's own choice of sheet (which differs per arm) does not hide the physics.

    python -I tools/fin_tail/same_sheet.py --ref=<folder>:<tag> <folder>[:<tag>] ... [--sheets=0.90,0.95] [--water=flat]

For each case both arms sailed without falling up to a sheet, the wet length, the push's place, the pitch, the
fin's up-push and the water's load (planing lift + buoyancy) are interpolated at that sheet; the table gives
the mean differences, arm minus reference, and how many cases reached each sheet.
"""
import csv
import glob
import os
import sys
from collections import defaultdict

KEYS = ("wet_len", "x_push", "pitch", "fin_up", "speed", "sail_up", "load")


def curve(path):
    with open(path, encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    points = []
    for r in rows:
        if r["fell"] == "1" or r["nan"] == "1":
            break
        values = {k: float(r[k]) for k in KEYS if k in r}
        values["load"] = float(r["planing_lift"]) + float(r["buoyancy"])
        points.append((float(r["sheet"]), values))
    points.sort(key=lambda p: p[0])
    return points


def at(points, sheet):
    for (s0, v0), (s1, v1) in zip(points, points[1:]):
        if s0 <= sheet <= s1 and s1 > s0:
            t = (sheet - s0) / (s1 - s0)
            return {k: v0[k] + t * (v1[k] - v0[k]) for k in v0}
    return None


def load(folder, tag, water):
    cases = {}
    for path in glob.glob(os.path.join(folder, "*.csv")):
        name = os.path.basename(path)[:-4]
        arm, _, rest = name.partition("_")
        mode_body, _, key = rest.partition("_")
        if mode_body != "autopilot-auto" or (tag and arm != tag):
            continue
        if water != "all" and not key.split("_")[1].startswith(water):
            continue
        cases[(arm, key)] = curve(path)
    return cases


def main():
    water = "flat"
    sheets = [0.90, 0.95]
    ref_spec = None
    specs = []
    for a in sys.argv[1:]:
        if a.startswith("--ref="):
            ref_spec = a[6:]
        elif a.startswith("--water="):
            water = a[8:]
        elif a.startswith("--sheets="):
            sheets = [float(x) for x in a[9:].split(",")]
        else:
            specs.append(a)
    folder, _, tag = ref_spec.rpartition(":")
    ref = {key: c for (arm, key), c in load(folder, tag, water).items()}
    arms = defaultdict(dict)
    for spec in specs:
        folder, _, tag = spec.rpartition(":") if ":" in spec[2:] else (spec, "", "")
        for (arm, key), c in load(folder, tag or None, water).items():
            arms[arm][key] = c
    print("%-12s %5s %4s | %6s %6s %6s %7s %7s %7s | ref: %5s %5s %6s" % ("arm", "sheet", "n", "dwet", "dpush", "dpitch", "dfin_up", "dload", "dspeed", "wet", "push", "load"))
    for arm in sorted(arms):
        for sheet in sheets:
            diffs = defaultdict(list)
            refs = defaultdict(list)
            for key, c in arms[arm].items():
                if key not in ref:
                    continue
                a = at(c, sheet)
                r = at(ref[key], sheet)
                if a is None or r is None:
                    continue
                for k in a:
                    diffs[k].append(a[k] - r[k])
                    refs[k].append(r[k])
            n = len(diffs["wet_len"])
            m = lambda d, k: sum(d[k]) / len(d[k]) if d[k] else float("nan")
            print("%-12s %5.2f %4d | %6.2f %6.2f %6.2f %7.1f %7.1f %7.2f | ref: %5.2f %5.2f %6.0f" % (
                arm[-12:], sheet, n, m(diffs, "wet_len"), m(diffs, "x_push"), m(diffs, "pitch"), m(diffs, "fin_up"),
                m(diffs, "load"), m(diffs, "speed"), m(refs, "wet_len"), m(refs, "x_push"), m(refs, "load")))


if __name__ == "__main__":
    main()
