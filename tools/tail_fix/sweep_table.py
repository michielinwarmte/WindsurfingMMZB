"""The sheet-in sweep of a yardstick run, case by case (tools/tail_fix/yardstick.sh): at the autopilot's own sheet (*) and
at each step toward fully in: the sail's total force as a share of the rider's weight, the heel to leeward (degrees),
the pitch (degrees), the wet length (m) and the speed (m/s); F = fell at that step.
    python3 tools/tail_fix/sweep_table.py <run folder> [<label filter, e.g. chart_c.*_flat>] [rider kg = 85]
"""
import csv, glob, math, os, re, sys
folder = sys.argv[1]
pattern = re.compile(sys.argv[2]) if len(sys.argv) > 2 else re.compile("chart_c.*_flat")
weight_n = (float(sys.argv[3]) if len(sys.argv) > 3 else 85.0) * 9.81
print("%-24s | sheet: force/weight heel pitch wet speed" % "case")
for p in sorted(glob.glob(os.path.join(folder, "*.csv"))):
    label = os.path.basename(p)[:-4]
    if not pattern.search(label):
        continue
    cells = []
    for r in csv.DictReader(open(p)):
        f = math.sqrt(float(r["sail_side"]) ** 2 + float(r["sail_fwd"]) ** 2 + float(r["sail_up"]) ** 2)
        sheet = "%.2f*" % float(r["sheet"]) if r["level"] == "own" else r["level"] + " "
        cells.append("%s %.2f %+5.1f %+4.1f %.2f %4.1f%s" % (sheet, f / weight_n, float(r["heel_lee"]), float(r["pitch"]), float(r["wet_len"]), float(r["speed"]), "F" if r["fell"] == "1" else " "))
    print("%-24s | %s" % (label.replace("chart_", "").replace("gear_", ""), " | ".join(cells)))
