"""One line per case of a tail-lift block: the sweep's pitch, wet length and falls step by step.

    python -I tools/fin_tail/cases.py <out folder> [--tag=base] [--mode=autopilot] [--body=auto] [--water=flat]

For each case: the gear, wind and angle, then per step (own, then the sheet going in) "sheet:pitch/wet" and
the fall's kind where the sailor fell. Read it to see where the tail lifts and what kind of fall follows.
"""
import csv
import glob
import os
import sys


def main():
    folder = [a for a in sys.argv[1:] if not a.startswith("--")][0]
    want = {"tag": "base", "mode": "autopilot", "body": "auto", "water": "flat"}
    for a in sys.argv[1:]:
        if a.startswith("--") and "=" in a:
            key, value = a[2:].split("=", 1)
            want[key] = value
    lines = []
    for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
        with open(path, encoding="utf-8") as handle:
            rows = list(csv.DictReader(handle))
        if not rows or any(rows[0].get(k) != v for k, v in want.items() if k in rows[0]):
            continue
        if want.get("water") == "flat" and "sea" in os.path.basename(path):
            continue
        r0 = rows[0]
        head = "%-10s w%-3s t%-4s" % (r0["gear"][-10:], r0["wind_kt"], r0["twa_deg"])
        steps = []
        for r in rows:
            if r["fell"] == "1":
                steps.append("%s:FELL(%s)" % (r["level"][:4], r.get("fall_kind", "")[:9]))
                break
            steps.append("%.2f:%+.1f/%.2f" % (float(r["sheet"]), float(r["pitch"]), float(r["wet_len"])))
        lines.append((r0["gear"], int(r0["wind_kt"]), int(r0["twa_deg"]), head + "  " + "  ".join(steps)))
    for line in sorted(lines):
        print(line[3])
    print("%d cases (sheet:pitch deg/wet length m; FELL = the sailor fell at that step)" % len(lines))


if __name__ == "__main__":
    main()
