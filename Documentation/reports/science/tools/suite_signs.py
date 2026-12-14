"""Two suite runs race by race: for each check, the races it fixed and broke, and the sign tests.

tools/heads/suite_summary.py prints the race-by-race sign tests for the start phases (S, S3) but not for
phase A, the full races. This does it for any phase, on the races both runs have, for the first board of
each race (phase A has one): a check "fixed" when it failed in A and passed in B, "broken" the other way.
p(gain) is the one-sided sign test for more fixed than broken, p(loss) for more broken than fixed.
Then the races in B where the board got stuck, ran aground or did not finish, with what A did there.

Usage: python -I suite_signs.py <run A> <run B>   (folders under .sim_output/suite/)
"""
import json
import math
import os
import sys

SUITE = os.path.join(".sim_output", "suite")


def load(run):
    races = {}
    with open(os.path.join(SUITE, run, "results.jsonl"), encoding="utf-8") as fh:
        for line in fh:
            race = json.loads(line)
            races[race["label"]] = race
    return races


def p_at_least(k, n):
    """One-sided sign test: the chance of k or more of n by a coin."""
    if n == 0:
        return 1.0
    return sum(math.comb(n, i) for i in range(k, n + 1)) / 2 ** n


def ok(board, check):
    if check == "pass":
        return board["pass"]
    return board["checks"].get(check, {}).get("ok", True)


def main(run_a, run_b):
    a_races, b_races = load(run_a), load(run_b)
    both = sorted(set(a_races) & set(b_races))
    print("%s (A) against %s (B), the %d races both have, the first board of each" % (run_a, run_b, len(both)))
    checks = sorted({c for label in both for c in a_races[label]["boards"][0]["checks"]})
    for check in checks + ["pass"]:
        fixed, broken = [], []
        for label in both:
            a, b = a_races[label]["boards"][0], b_races[label]["boards"][0]
            if not ok(a, check) and ok(b, check):
                fixed.append(label)
            if ok(a, check) and not ok(b, check):
                broken.append(label)
        n = len(fixed) + len(broken)
        print("%-12s fixed %2d broken %2d   p(gain) %.3f   p(loss) %.3f   fixed: %s   broken: %s" % (
            check, len(fixed), len(broken), p_at_least(len(fixed), n), p_at_least(len(broken), n),
            " ".join(fixed) or "-", " ".join(broken) or "-"))
    print()
    for label in both:
        a, b = a_races[label]["boards"][0], b_races[label]["boards"][0]
        bad_b = [c for c, v in b["checks"].items() if not v["ok"]]
        if any(c in bad_b for c in ("stuck", "aground", "finished")):
            drawn = b_races[label]["drawn"]
            print("%s %s %s %s: B %s | A %s" % (
                label, drawn.get("water"), drawn.get("hour"), drawn.get("course"),
                {c: b["checks"][c]["what"] for c in bad_b},
                {c: v["what"] for c, v in a["checks"].items() if not v["ok"]} or "passed"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
