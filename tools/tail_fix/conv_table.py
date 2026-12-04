"""Convergence table: for each arm/case/water, one line per substep count: the own-sheet state and how the
sheet-in sweep went (the highest sheet reached without a fall; pitch at each sweep step)."""
import csv, glob, os, re, sys
folder = sys.argv[1]
only = sys.argv[2] if len(sys.argv) > 2 else ""
data = {}
for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
    label = os.path.basename(path)[:-4]
    m = re.match(r"(base|ride)_s(\d+)_(.*)", label)
    if not m:
        continue
    arm, sub, case = m.group(1), int(m.group(2)), m.group(3)
    with open(path) as f:
        rows = list(csv.DictReader(f))
    data.setdefault((arm, case), {})[sub] = rows
for (arm, case), by_sub in sorted(data.items()):
    if only and only not in "%s_%s" % (arm, case):
        continue
    print("\n%s %s" % (arm, case))
    print("  sub | own: speed pitch  p_sd   wet  push fin_up drive frict x_sail | sweep: sheet:pitch/wet (F = fell)")
    for sub in sorted(by_sub):
        rows = by_sub[sub]
        own = [r for r in rows if r["level"] == "own"]
        if not own:
            print("  %3d | no own row" % sub)
            continue
        o = own[0]
        f = lambda k: float(o[k])
        sweep = []
        for r in rows:
            if r["level"] == "own":
                continue
            mark = "F" if r["fell"] == "1" else ("N" if r.get("nan") == "1" else "")
            sweep.append("%s:%+.1f/%.2f%s" % (r["level"], float(r["pitch"]), float(r["wet_len"]), mark))
        ownfell = "F" if o["fell"] == "1" else " "
        print("  %3d |%s %6.2f %5.2f %5.2f %5.2f %5.2f %6.0f %5.0f %5.0f %6.2f | %s" % (
            sub, ownfell, f("speed"), f("pitch"), f("pitch_sd"), f("wet_len"), f("x_push"), f("fin_up"), f("sail_fwd"), f("friction"), f("x_sailor"), "  ".join(sweep)))
