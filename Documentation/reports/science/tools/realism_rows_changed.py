"""NEXT_PLAN.md step 3e: the realism suite's rows whose verdict changed between two runs, the report.md tables
joined by row and ride (the same listing as data/realism_on/rig025/realism_rows_changed_on_vs_q025.txt, which was
made by hand on 14 December 2026; this is that join kept as a tool).

    python -I realism_rows_changed.py <run folder A> <run folder B> [<label for B>]

A row's verdict is the table's last column (pass, FAIL, and the not-strict rows' pass / off). Prints the strict and
the all-rows counts of both reports, then every row and ride whose verdict changed, A's game value -> B's.
"""
import os
import re
import sys


def read_report(folder):
    """The report's table rows as {(row, ride): (game value, verdict)} and its two headline counts."""
    path = os.path.join(folder, "report.md")
    rows = {}
    strict = all_rows = ""
    for line in open(path, encoding="utf-8"):
        m = re.search(r"Strict rows passing: (\d+ of \d+)\.\*\* All rows within their tolerance: (\d+ of \d+)", line)
        if m:
            strict, all_rows = m.group(1), m.group(2)
        if not line.startswith("| ") or line.startswith("| Row |"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) != 5:
            continue
        row, ride, _real, game, verdict = cells
        rows[(row, ride)] = (game, verdict)
    return rows, strict, all_rows


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 1
    a_dir, b_dir = argv[1], argv[2]
    label = (", " + argv[3]) if len(argv) > 3 else ""
    a, a_strict, a_all = read_report(a_dir)
    b, b_strict, b_all = read_report(b_dir)
    print("Rows whose verdict changed: %s (A) -> %s (B%s); the report.md tables joined by row and ride." % (a_dir, b_dir, label))
    print("A: strict %s, all %s. B: strict %s, all %s." % (a_strict, a_all, b_strict, b_all))
    print()
    changed = []
    for key in sorted(set(a) & set(b)):
        if a[key][1] != b[key][1]:
            changed.append("%s -> %s | %s @ %s | %s -> %s" % (a[key][1], b[key][1], key[0], key[1], a[key][0], b[key][0]))
    # Strict changes first (their verdicts are pass / FAIL), then the rest.
    changed.sort(key=lambda s: (0 if "FAIL" in s.split("|")[0] else 1, s))
    for line in changed:
        print(line)
    only = len(set(a) ^ set(b))
    if only:
        print()
        print("%d rows are in only one of the two reports." % only)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
