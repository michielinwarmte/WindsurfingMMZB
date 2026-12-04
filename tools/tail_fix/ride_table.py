"""One table of the 'own' rows of a tail-riding run folder: arm x case."""
import csv, glob, os, sys
folder = sys.argv[1]
cols = ["speed", "pitch", "pitch_sd", "wet_len", "x_push", "fin_up", "sail_fwd", "friction", "x_sailor", "feet_pitch", "feet_excess", "planing_lift", "sail_up", "rake"]
rows = {}
for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
    label = os.path.basename(path)[:-4]
    with open(path) as f:
        r = list(csv.DictReader(f))
    own = [x for x in r if x["level"] == "own"]
    if not own:
        continue
    rows[label] = own[0]
print("%-34s fell %s" % ("case", " ".join("%8s" % c[:8] for c in cols)))
for label, x in rows.items():
    fell = (x["fall_kind"] or "-")[:6] if x["fell"] == "1" else "-"
    if x.get("nan") == "1":
        fell = "NaN"
    print("%-34s %-5s %s" % (label, fell, " ".join("%8.2f" % float(x[c]) for c in cols)))
