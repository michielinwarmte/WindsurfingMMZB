import csv, glob, os, sys, collections
def kinds(folder):
    c = collections.Counter()
    for f in glob.glob(os.path.join(folder, 'traces', '*.csv')):
        prev = ''
        with open(f, encoding='utf-8') as h:
            r = csv.reader(h); head = next(r)
            ik = head.index('fall_kind'); ist = head.index('sailor_state')
            for row in r:
                k = row[ik]
                if k and k != prev and k not in ('0', '', 'none'):
                    c[k] += 1
                prev = k
    return c
for d in sys.argv[1:]:
    print(d, dict(kinds(d)))
