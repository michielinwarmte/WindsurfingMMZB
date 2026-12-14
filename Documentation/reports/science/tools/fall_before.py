"""What the board did in the seconds before each fall of one kind, in realism-suite traces.

Usage: python -I fall_before.py <realism run folder> [--kind=catapult] [--before=2.0]

For every fall of that kind in <run>/traces/*.csv it prints one line: the ride and start, the
time, and over the seconds before the fall the lowest and highest pitch (nose up positive),
the highest heel to leeward of the sail, the speed, the sail's side force and the rig's lean.
Then the counts: how many falls came after the nose went under (pitch below -3 degrees),
after it rose over 10, or neither. Written 14 Dec 2026 (NEXT_PLAN.md step 3e) to see why a
rig held upright by the arms catapults more on the waves.
"""
import csv
import glob
import os
import sys


def number(row, head, name):
    try:
        return float(row[head[name]])
    except (KeyError, ValueError):
        return float('nan')


def falls_in(path, kind, before_s):
    with open(path, encoding='utf-8') as handle:
        reader = csv.reader(handle)
        names = next(reader)
        head = {name: i for i, name in enumerate(names)}
        rows = list(reader)
    found = []
    # A fall is the sailor's state going from sailing (0) to fallen; fall_kind keeps the last
    # fall's kind while sailing, so its changes would miss a second fall of the same kind. A
    # sailor already down on the first row fell in the warm-up, before the trace's window.
    for i in range(1, len(rows)):
        if rows[i - 1][head['sailor_state']] == '0' and rows[i][head['sailor_state']] != '0' and rows[i][head['fall_kind']] == kind:
            t_fall = number(rows[i], head, 'time_s')
            window = [r for r in rows[max(0, i - 400):i + 1] if t_fall - before_s <= number(r, head, 'time_s') <= t_fall]
            found.append(summary(window, head, t_fall))
    return found


def summary(window, head, t_fall):
    pitch = [number(r, head, 'pitch_deg') for r in window]
    heel = [number(r, head, 'heel_deg') for r in window]
    side = [abs(number(r, head, 'side_force_n')) for r in window]
    lean = [number(r, head, 'rig_lean_deg') for r in window]
    first = window[0]
    return {
        't': t_fall,
        'pitch_min': min(pitch), 'pitch_max': max(pitch),
        'heel_abs_max': max(abs(h) for h in heel),
        'speed_kn': number(first, head, 'speed_ms') * 1.943844,
        'speed_end_kn': number(window[-1], head, 'speed_ms') * 1.943844,
        'side_max_n': max(side),
        'rig_lean_min': min(lean), 'rig_lean_max': max(lean),
        'twa': number(first, head, 'twa_deg'),
    }


def main():
    run = sys.argv[1]
    kind = 'catapult'
    before_s = 2.0
    for arg in sys.argv[2:]:
        if arg.startswith('--kind='):
            kind = arg.split('=', 1)[1]
        elif arg.startswith('--before='):
            before_s = float(arg.split('=', 1)[1])
    dived = rose = neither = 0
    print(f'{run}: "{kind}" falls, the {before_s:g} s before each')
    print('ride/start                  t s   pitch min..max   heel max  speed kn start->end  side max N  rig lean min..max  twa')
    for path in sorted(glob.glob(os.path.join(run, 'traces', '*.csv'))):
        name = os.path.splitext(os.path.basename(path))[0]
        for f in falls_in(path, kind, before_s):
            print(f"{name:24s} {f['t']:6.1f}  {f['pitch_min']:6.1f} ..{f['pitch_max']:6.1f}   {f['heel_abs_max']:6.1f}"
                  f"   {f['speed_kn']:5.1f} -> {f['speed_end_kn']:5.1f}      {f['side_max_n']:6.0f}"
                  f"     {f['rig_lean_min']:6.1f} ..{f['rig_lean_max']:6.1f}  {f['twa']:6.0f}")
            if f['pitch_min'] < -3.0:
                dived += 1
            elif f['pitch_max'] > 10.0:
                rose += 1
            else:
                neither += 1
    print(f'nose under -3 degrees before the fall: {dived}; nose over 10: {rose}; neither: {neither}')


if __name__ == '__main__':
    main()
