"""Two arms' board telemetry side by side, averaged over windows.
Usage: python -I drill_tele.py <trace A.csv> <trace B.csv> <t0> <t1> [window_s]
"""
import csv, sys

COLS = ["speed_ms", "tws_at_sail_kt", "twa_deg", "pitch_deg", "trim_deg", "heel_deg", "sheet", "rake",
        "rig_tilt", "rig_lean_deg", "planing_ratio", "drive_n", "sail_lift_n", "stance", "hang_back_m", "wetted_length_m"]


def load(p):
    rows = []
    with open(p, encoding="utf-8") as f:
        for r in csv.DictReader(f):
            rows.append(r)
    return rows


def window_means(rows, t0, t1, w):
    out = []
    t = t0
    while t < t1:
        sel = [r for r in rows if t <= float(r["time_s"]) < t + w]
        if sel:
            m = {}
            for c in COLS:
                try:
                    m[c] = sum(float(r[c]) for r in sel) / len(sel)
                except (KeyError, ValueError):
                    m[c] = float("nan")
            out.append((t, m))
        t += w
    return out


def main():
    a, b = load(sys.argv[1]), load(sys.argv[2])
    t0, t1 = float(sys.argv[3]), float(sys.argv[4])
    w = float(sys.argv[5]) if len(sys.argv) > 5 else 2.5
    wa, wb = dict(window_means(a, t0, t1, w)), dict(window_means(b, t0, t1, w))
    short = ["v", "tws", "twa", "pitch", "trim", "heel", "sheet", "rake", "tilt", "lean", "plane", "drive", "lift", "stance", "hang", "wetL"]
    print("t     arm " + " ".join(f"{s:>6}" for s in short))
    for t in sorted(set(wa) & set(wb)):
        for arm, m in (("A", wa[t]), ("B", wb[t])):
            print(f"{t:5.1f} {arm}   " + " ".join(f"{m[c]:6.2f}" if abs(m[c]) < 100 else f"{m[c]:6.0f}" for c in COLS))


main()
