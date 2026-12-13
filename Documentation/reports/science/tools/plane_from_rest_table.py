"""NEXT_PLAN.md step 3b: the time to get planing from rest at each wind angle, from run_push.gd traces (--trace,
every 0.5 s): python -I plane_from_rest_table.py <trace_off.csv> [<trace_on.csv>]."""
import csv, sys
def load(p):
    rows = {}
    for r in csv.DictReader(open(p, encoding='utf-8')):
        rows.setdefault(float(r['twa_deg']), []).append(r)
    return rows
def summary(rows):
    out = {}
    for twa, rs in sorted(rows.items()):
        t = [float(r['time_s']) for r in rs]; v = [float(r['speed_ms']) for r in rs]; p = [float(r['planing_ratio']) for r in rs]
        on = -1.0
        for i in range(len(t)):
            j = i
            while j < len(t) and t[j] < t[i] + 3.0: j += 1
            if j <= len(t) and all(x >= 0.5 for x in p[i:j]) and j > i:
                on = t[i]; break
        def at(s):
            k = min(range(len(t)), key=lambda k: abs(t[k] - s)); return v[k]
        out[twa] = (on, at(20), at(40), at(59.5), max(p))
    return out
a = summary(load(sys.argv[1])); b = summary(load(sys.argv[2])) if len(sys.argv) > 2 else {}
print("12 kt from rest, the race's open water (waves, steady wind), the case's angle held from the start (run_push.gd --point_from_ms=0)")
print("TWA | planing from s (off -> on) | speed m/s at 20 s | at 40 s | at 60 s | most planing share")
for twa in sorted(a):
    o = b.get(twa)
    if o:
        print("%5.0f | %5.1f -> %5.1f | %4.1f -> %4.1f | %4.1f -> %4.1f | %4.1f -> %4.1f | %.2f -> %.2f" % (twa, a[twa][0], o[0], a[twa][1], o[1], a[twa][2], o[2], a[twa][3], o[3], a[twa][4], o[4]))
    else:
        print("%5.0f | %5.1f | %4.1f | %4.1f | %4.1f | %.2f" % ((twa,) + a[twa]))
