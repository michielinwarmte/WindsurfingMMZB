"""The technique sweep's table (tools/tail_fix/make_tech_jobs.py tech): per case, the trim aimed for x the front foot's pull:
the own-sheet state and the sheet-in sweep (pitch/wet at each step, F = fell).
    python -I tools/tail_fix/tech_table.py <run folder>
"""
import csv, glob, os, re, sys
folder = sys.argv[1]
data = {}
for path in sorted(glob.glob(os.path.join(folder, "tech_*.csv"))):
    m = re.match(r"tech_a(\d+)_p(\d+)_(.*)", os.path.basename(path)[:-4])
    with open(path) as f:
        rows = list(csv.DictReader(f))
    data.setdefault(m.group(3), {})[(int(m.group(1)), int(m.group(2)))] = rows
for case, arms in sorted(data.items()):
    print("\n%s" % case)
    print("  aim pull | own: speed pitch  p_sd   wet  push fin_up drive frict x_sail f_exc | sweep sheet:pitch/wet/speed")
    for (aim, pull), rows in sorted(arms.items()):
        own = [r for r in rows if r["level"] == "own"]
        if not own:
            continue
        o = own[0]
        f = lambda k: float(o[k])
        sweep = ["%s:%+.1f/%.2f/%.1f%s" % (r["level"], float(r["pitch"]), float(r["wet_len"]), float(r["speed"]), "F" if r["fell"] == "1" else "") for r in rows if r["level"] != "own"]
        print("  %3d %4d |%s %6.2f %5.2f %5.2f %5.2f %5.2f %6.0f %5.0f %5.0f %6.2f %5.0f | %s" % (aim, pull, "F" if o["fell"] == "1" else " ",
            f("speed"), f("pitch"), f("pitch_sd"), f("wet_len"), f("x_push"), f("fin_up"), f("sail_fwd"), f("friction"), f("x_sailor"), f("feet_excess"), "  ".join(sweep)))
