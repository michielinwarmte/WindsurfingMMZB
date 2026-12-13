"""The flat plate's own porpoising limit from hull_tow_waves.gd --calm=1 tables (hull.md section 12; NEXT_PLAN.md
step 4.1): per speed, the last steady trim and the first bouncing trim (from the braked start, the 'steady' rows),
the load number x = sqrt(C_L / 2), and the fit 7.3 times (x / 0.32)^1.75 degrees beside them.

    python -I bounce_limit_table.py <table.txt> [<more tables> ...]     (lines 'at | kt Fn | start | trim ... | verdict')
"""
import math, sys

RHO = 1025.0
BEAM = 0.60
LOAD = 1003.0
KN = 0.514444


def rows(paths):
    """The merged table's lines ('at | kt Fn | start | ...') or one tow's own output (the place read from its first
    line, 'resting 0.80 m ahead of the tail', and lines 'kt Fn | start | trim ... | verdict')."""
    for p in paths:
        here = None
        for line in open(p, encoding='utf-8', errors='replace'):
            if here is None and 'm ahead of the tail' in line:
                try:
                    here = float(line.split('m ahead of the tail')[0].split()[-1])
                except ValueError:
                    here = None
            parts = [c.strip() for c in line.split('|')]
            if len(parts) == 6 and here is not None:
                parts = [str(here)] + parts
            if len(parts) < 7:
                continue
            try:
                at = float(parts[0]); kt = float(parts[1].split()[0]); trim = float(parts[3].split()[0])
            except (ValueError, IndexError):
                continue
            yield at, kt, parts[2], trim, float(parts[3].split()[1]), parts[-1]


def x_of(kt):
    v = kt * KN
    return math.sqrt(LOAD / (0.5 * RHO * v * v * BEAM * BEAM) / 2.0)


def fit(x):
    return 7.3 * (x / 0.32) ** 1.75


def main(paths):
    by_kt = {}
    for at, kt, start, trim, pitch, verdict in rows(paths):
        if start != 'steady':
            continue
        by_kt.setdefault(kt, []).append((trim, verdict, at, pitch))
    print("speed kn | x = sqrt(C_L/2) | last steady trim (at m) | first bouncing trim (at m) | the fit of 12 Dec | the middle against the fit")
    for kt in sorted(by_kt):
        cases = sorted(by_kt[kt])
        bouncing = [c for c in cases if c[1] != 'steady']
        first_b = bouncing[0] if bouncing else None
        steady = [c for c in cases if c[1] == 'steady' and (first_b is None or c[0] < first_b[0])]
        last_s = steady[-1] if steady else None
        x = x_of(kt)
        mid = None
        if last_s and first_b:
            mid = 0.5 * (last_s[0] + first_b[0])
        print("%5.0f | %.3f | %s | %s | %.2f | %s" % (
            kt, x,
            "%.2f (%.2f)" % (last_s[0], last_s[2]) if last_s else "-",
            "%.2f (%.2f)" % (first_b[0], first_b[2]) if first_b else "none",
            fit(x),
            "%+.2f deg" % (mid - fit(x)) if mid is not None else "-"))


if __name__ == '__main__':
    main(sys.argv[1:])
