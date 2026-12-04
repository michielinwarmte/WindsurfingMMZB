"""Which signals flip from frame to frame? (the tail fix, phase 1: looking for a force that overshoots)

    python -I tools/tail_fix/chatter.py <trace at the coarse step.csv> <trace at a fine step.csv> <from s> <to s> [top=14]

Both traces are the probe's --trace with --trace_every=1 (one row per 1/60 s). For every number in the telemetry it
works out how much the signal zigzags between one frame and the next over the window (the mean size of its second
difference) against how much it moves at all (its spread), in each trace, and lists the signals that zigzag most in
the coarse trace compared with the fine one. A force that overshoots shows up as a signal that flips every frame.
"""
import csv, math, sys

def read(path, t0, t1):
    rows = [r for r in csv.DictReader(open(path)) if t0 <= float(r["time_s"]) <= t1]
    return rows

def zigzag(rows, col):
    try:
        v = [float(r[col]) for r in rows]
    except (ValueError, KeyError):
        return None
    if len(v) < 5:
        return None
    second = sum(abs(v[i + 1] - 2 * v[i] + v[i - 1]) for i in range(1, len(v) - 1)) / (len(v) - 2)
    mean = sum(v) / len(v)
    spread = math.sqrt(sum((x - mean) ** 2 for x in v) / len(v))
    return second, spread, mean

coarse = read(sys.argv[1], float(sys.argv[3]), float(sys.argv[4]))
fine = read(sys.argv[2], float(sys.argv[3]), float(sys.argv[4]))
top = int(sys.argv[5]) if len(sys.argv) > 5 else 14
out = []
for col in coarse[0].keys():
    a = zigzag(coarse, col)
    b = zigzag(fine, col)
    if a is None or b is None:
        continue
    scale = max(abs(a[2]), abs(b[2]), a[1], b[1], 1e-9)
    out.append((a[0] / scale, b[0] / scale, col, a, b))
out.sort(key=lambda x: -(x[0] - x[1]))
print("%-28s %10s %10s   %14s %14s" % ("signal", "zigzag", "(fine)", "mean coarse", "mean fine"))
for za, zb, col, a, b in out[:top]:
    print("%-28s %10.3f %10.3f   %14.3f %14.3f" % (col, za, zb, a[2], b[2]))
