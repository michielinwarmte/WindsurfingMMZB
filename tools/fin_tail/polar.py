"""The polar A against B from block 14 (tail_budget.gd with no sweep: the own row only), 4 December 2026.

    python -I tools/fin_tail/polar.py <folder>

Per wind and true wind angle: A's and B's speed (m/s, the mean over the flat and sea starts that did not fall), the
difference, and the falls at the own sheet.
"""
import csv
import glob
import os
import sys
from collections import defaultdict


def main():
    folder = sys.argv[1]
    speeds = defaultdict(list)
    falls = defaultdict(int)
    for path in glob.glob(os.path.join(folder, "*.csv")):
        name = os.path.basename(path)[:-4]
        arm = name.split("_")[0]
        with open(path, encoding="utf-8") as handle:
            rows = list(csv.DictReader(handle))
        if not rows:
            continue
        r = rows[0]
        key = (arm, int(float(r["wind_kt"])), int(float(r["twa_deg"])))
        if r["fell"] == "1" or r["nan"] == "1":
            falls[key] += 1
        else:
            speeds[key].append(float(r["speed"]))
    print("wind  TWA |  A m/s   B m/s   B-A  | falls A B")
    winds = sorted({k[1] for k in speeds} | {k[1] for k in falls})
    twas = sorted({k[2] for k in speeds} | {k[2] for k in falls})
    for w in winds:
        for t in twas:
            a = speeds.get(("pA", w, t), [])
            b = speeds.get(("pB", w, t), [])
            ma = sum(a) / len(a) if a else float("nan")
            mb = sum(b) / len(b) if b else float("nan")
            print("%4d %4d | %6.2f  %6.2f  %+5.2f | %d %d" % (w, t, ma, mb, mb - ma, falls[("pA", w, t)], falls[("pB", w, t)]))


if __name__ == "__main__":
    main()
