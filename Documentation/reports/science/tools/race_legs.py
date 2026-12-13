"""NEXT_PLAN.md step 3b: a race tool run's board CSV and trace summarised by what the skipper was doing (each stretch of 4 s
or more): the mean speed, the share planing (planing ratio over 0.5) and the mean true wind angle.

    python -I race_legs.py <out_dir>/all-rounder.csv <out_dir>/trace_all-rounder.csv
(the trace's time is the race time plus the 60 s before the gun)."""
import csv, sys


def main(board_csv, trace_csv):
    rows = list(csv.DictReader(open(board_csv, encoding='utf-8')))
    tr = list(csv.DictReader(open(trace_csv, encoding='utf-8')))
    segs, prev, start = [], None, None
    for r in rows:
        t = float(r['race_time_s'])
        d = r['doing']
        key = d.split(',')[0] + (' +planing first' if 'planing first' in d else '')
        if key != prev:
            if prev is not None:
                segs.append((start, t, prev))
            prev, start = key, t
    segs.append((start, float(rows[-1]['race_time_s']), prev))
    for a, b, k in segs:
        if b - a < 4:
            continue
        sel = [x for x in tr if a <= float(x['time_s']) - 60.0 < b]
        if not sel:
            continue
        n = len(sel)
        sp = sum(float(x['speed_ms']) for x in sel) / n
        pl = 100.0 * sum(1 for x in sel if float(x['planing_ratio']) > 0.5) / n
        tw = sum(abs(float(x['twa_deg'])) for x in sel) / n
        print('%7.1f-%7.1f %-42s speed %.2f planing %3.0f%% twa %.0f' % (a, b, k[:42], sp, pl, tw))


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
