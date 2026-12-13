#!/usr/bin/env python3
"""A skipper's polar (SkipperPolar, Game/config/skipper_polar.tres) from a push_check.sh run, so that the polar is the
board's measurement and not a hand edit (NEXT_PLAN.md step 3b, 13 December 2026: the physics changed under the old
polar). Reads .sim_output/push/<run>/results.csv (the pilot's own margin, no --sweep), writes a .tres:

    python -I tools/polar_from_push.py <run> <out.tres> [--keep_runs=<old.tres>]

speed_ms: speed_sailing_ms at each wind and angle. best_upwind_twa_deg: the angle with the most VMG toward the wind;
best_downwind_twa_deg: the most VMG away from it. With --keep_runs the old polar's run angle is kept for a wind where
it is within 15 degrees of the new steady best (the 18 and 24 kt run angles were
chosen by racing, skipper_speed.md section 3) and still within 5 % of the new best VMG; else the new steady best.
push_level: all 0 (the pilot's own margin), as in the polar of today.
"""
import csv, os, re, sys


def main(argv):
    opts = [a for a in argv if a.startswith('--')]
    args = [a for a in argv if not a.startswith('--')]
    run, out = args[0], args[1]
    keep = next((o.split('=', 1)[1] for o in opts if o.startswith('--keep_runs=')), '')
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(root, '.sim_output', 'push', run, 'results.csv')
    cells = {}
    for r in csv.DictReader(open(path, encoding='utf-8')):
        cells[(float(r['wind_kt']), float(r['twa_deg']))] = (float(r['speed_sailing_ms']), float(r['vmg_ms']), int(r['falls']))
    winds = sorted({w for w, _ in cells})
    twas = sorted({a for _, a in cells})
    old_runs = {}
    if keep:
        text = open(keep, encoding='utf-8').read()
        ow = [float(x) for x in re.search(r'winds_kt = PackedFloat32Array\(([^)]*)\)', text).group(1).split(',')]
        od = [float(x) for x in re.search(r'best_downwind_twa_deg = PackedFloat32Array\(([^)]*)\)', text).group(1).split(',')]
        old_runs = dict(zip(ow, od))
    speeds, ups, downs, report = [], [], [], []
    for w in winds:
        row = [cells[(w, a)] for a in twas]
        speeds += ['%.2f' % c[0] for c in row]
        up = max((a for a in twas if a <= 90), key=lambda a: cells[(w, a)][1])
        down_best = max((a for a in twas if a >= 90), key=lambda a: -cells[(w, a)][1])
        down = down_best
        old = old_runs.get(w)
        if old is not None and old in twas:
            near = abs(old - down_best) <= 15.0
            good = -cells[(w, old)][1] >= 0.95 * -cells[(w, down_best)][1]
            if near and good:
                down = old
        ups.append(up)
        downs.append(down)
        report.append('%2.0f kt: best upwind %3.0f (VMG %.2f, speed %.2f), best downwind %3.0f (VMG %.2f, speed %.2f)%s; falls %d' % (
            w, up, cells[(w, up)][1], cells[(w, up)][0], down_best, -cells[(w, down_best)][1], cells[(w, down_best)][0],
            '' if down == down_best else ', kept the raced %.0f (VMG %.2f)' % (down, -cells[(w, down)][1]),
            sum(cells[(w, a)][2] for a in twas)))
    fmt = lambda xs: ', '.join(('%g' % x) if isinstance(x, float) else x for x in xs)
    tres = ('[gd_resource type="Resource" script_class="SkipperPolar" load_steps=2 format=3]\n\n'
            '[ext_resource type="Script" path="res://race/skipper_polar.gd" id="1"]\n\n'
            '[resource]\nscript = ExtResource("1")\n'
            'winds_kt = PackedFloat32Array(%s)\n' % fmt(winds) +
            'twa_deg = PackedFloat32Array(%s)\n' % fmt(twas) +
            'speed_ms = PackedFloat32Array(%s)\n' % ', '.join(speeds) +
            'push_level = PackedFloat32Array(%s)\n' % ', '.join(['0'] * len(speeds)) +
            'best_upwind_twa_deg = PackedFloat32Array(%s)\n' % fmt(ups) +
            'best_downwind_twa_deg = PackedFloat32Array(%s)\n' % fmt(downs))
    open(out, 'w', encoding='utf-8', newline='\n').write(tres)
    print('\n'.join(report))
    print('wrote', out)


if __name__ == '__main__':
    main(sys.argv[1:])
