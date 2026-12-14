"""The falls in realism-suite traces by kind (catapult, fell off, tipped over, ...).

Usage: python -I fall_kinds.py <realism run folder> [<more runs>]

A fall is the sailor's state going from sailing (0) to fallen in <run>/traces/*.csv, its kind
the trace's fall_kind on that row. Fixed 14 Dec 2026: the first version counted the changes of
fall_kind, which keeps the last fall's kind while sailing, so it missed a fall of the same kind
as the one before and counted a fall from the warm-up carried into a trace's first row.
"""
import csv, glob, os, sys, collections


def kinds(folder):
    c = collections.Counter()
    for f in glob.glob(os.path.join(folder, 'traces', '*.csv')):
        with open(f, encoding='utf-8') as h:
            r = csv.reader(h)
            head = next(r)
            ik = head.index('fall_kind')
            ist = head.index('sailor_state')
            previous = None
            for row in r:
                if previous == '0' and row[ist] != '0':
                    c[row[ik]] += 1
                previous = row[ist]
    return c


for d in sys.argv[1:]:
    print(d, dict(kinds(d)))
