"""Max's chart at a fine step (tools/tail_fix/make_tech_jobs.py chart): per arm and water, how many cases fell at their
own sheet, how many fell somewhere in the sheet-in sweep, how many held full sheet (the last step without a fall), the
highest sheet reached without a fall, and the own-sheet speed, wet length and pitch (means over the cases that sailed).
    python -I tools/tail_fix/chart_table.py <run folder> [--rows]
"""
import csv, glob, os, re, sys
from collections import defaultdict
folder = sys.argv[1]
by_row = "--rows" in sys.argv
groups = defaultdict(list)
for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
    m = re.match(r"(chart[a-z]+_s\d+)_autopilot-auto_chart(\d+)_(flat|sea)(\d)_w\d+_t(\d+)", os.path.basename(path)[:-4])
    if not m:
        continue
    with open(path) as f:
        rows = list(csv.DictReader(f))
    key = (m.group(1), m.group(3)) + ((m.group(2),) if by_row else ())
    groups[key].append(rows)
print("%-16s %-5s %s   n ownfall sweepfall fullheld  reach  speed   wet  pitch  p_sd" % ("arm", "water", "wind" if by_row else ""))
for key in sorted(groups):
    cases = groups[key]
    n = len(cases); ownfall = sweepfall = fullheld = 0
    reach = []; speed = []; wet = []; pitch = []; psd = []
    for rows in cases:
        own = [r for r in rows if r["level"] == "own"]
        sweep = [r for r in rows if r["level"] != "own"]
        if not own or own[0]["fell"] == "1" or own[0].get("nan") == "1":
            ownfall += 1
            continue
        o = own[0]
        speed.append(float(o["speed"])); wet.append(float(o["wet_len"])); pitch.append(float(o["pitch"])); psd.append(float(o["pitch_sd"]))
        best = float(o["sheet"])
        fell = False
        for r in sweep:
            if r["fell"] == "1" or r.get("nan") == "1":
                fell = True
                break
            best = float(r["level"])
        sweepfall += 1 if fell else 0
        fullheld += 0 if fell else 1
        reach.append(best)
    mean = lambda v: sum(v) / len(v) if v else float("nan")
    print("%-16s %-5s %-4s %3d %7d %9d %8d %6.2f %6.2f %5.2f %6.2f %5.2f" % (key[0], key[1], key[2] if by_row else "", n, ownfall, sweepfall, fullheld,
        mean(reach), mean(speed), mean(wet), mean(pitch), mean(psd)))
