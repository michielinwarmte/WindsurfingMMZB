"""The birth of the bounce (tools/tail_fix: a steady board switched to a coarser step, traced every tick): how the
pitch swings in each second after the switch, its frequency, and what the other signals do with it.
    python -I tools/tail_fix/birth_table.py <trace.csv> [<switch time s>=45] [columns ...]
"""
import csv, math, sys
path = sys.argv[1]
t0 = float(sys.argv[2]) if len(sys.argv) > 2 else 45.0
extra = sys.argv[3:] or ["y", "knee_bend_m", "wetted_length_m", "planing_lift_n", "foot_force_n", "pitch_from_feet_moment_nm", "mast_foot_force_up_n", "spray_root_factor"]
rows = list(csv.DictReader(open(path)))
t = [float(r["time_s"]) for r in rows]
def col(name):
    return [float(r[name]) for r in rows]
pitch = col("pitch_deg")
print("%6s %7s %7s %6s  %s" % ("second", "pitch", "swing", "Hz", "  ".join("%14s" % c[:14] for c in extra)))
second = t0 - 2.0
while second < t[-1]:
    idx = [i for i in range(len(t)) if second <= t[i] < second + 1.0]
    if len(idx) > 10:
        p = [pitch[i] for i in idx]
        mean = sum(p) / len(p)
        sd = math.sqrt(sum((x - mean) ** 2 for x in p) / len(p))
        crossings = sum(1 for a, b in zip(p, p[1:]) if (a - mean) * (b - mean) < 0)
        cells = []
        for c in extra:
            v = [float(rows[i][c]) for i in idx]
            m = sum(v) / len(v)
            cells.append("%7.2f+-%-5.2f" % (m, math.sqrt(sum((x - m) ** 2 for x in v) / len(v))))
        print("%6.0f %7.2f %7.3f %6.1f  %s" % (second - t0, mean, sd, crossings / 2.0, "  ".join(cells)))
    second += 1.0
