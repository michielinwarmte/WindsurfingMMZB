"""The rounding drill's score change (B - A) by water and kind, with a sign test per group.
Usage: python -I drill_groups.py <suite A> <suite B> [<suite B2> ...]"""
import json, math, statistics, sys
from collections import defaultdict


def res(run):
    out = {}
    for line in open(run + "/results.jsonl", encoding="utf-8"):
        d = json.loads(line)
        for b in d["boards"]:
            if "drill" in b:
                out[(d["label"], b["board"])] = (d["drawn"]["water"], b["drill"]["kind"], b["drill"]["score_m"], b["drill"].get("rounded_s"))
    return out


def sign_p(worse, better):
    n = worse + better
    if n == 0:
        return 1.0
    k = max(worse, better)
    return min(1.0, 2.0 * sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n)


A = res(sys.argv[1])
for bdir in sys.argv[2:]:
    B = res(bdir)
    groups = defaultdict(list)
    for k in set(A) & set(B):
        g = (A[k][0], A[k][1])
        groups[g].append(B[k][2] - A[k][2])
    print(f"== {bdir} against {sys.argv[1]}")
    for g in sorted(groups):
        d = groups[g]
        w, bt = sum(1 for x in d if x < -5), sum(1 for x in d if x > 5)
        print(f"  {g[0]:5} {g[1]:5} n {len(d):3d}  worse {w:2d} better {bt:2d}  two-sided p {sign_p(w, bt):.3f}  median {statistics.median(d):+6.1f}  mean {statistics.mean(d):+6.1f}")
