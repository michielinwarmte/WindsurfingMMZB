"""Short table of tail_budget.gd results (Max's tail-lift research, 3 December 2026).

    python -I tools/fin_tail/show.py <csv file or folder> [--cols=speed,pitch,wet_len,...]

One line per sweep step: the main pitch-moment terms (N m, + lifts the bow) and the numbers behind them.
"""
import csv
import glob
import os
import sys

DEFAULT_COLS = ["speed", "pitch", "wet_len", "x_push", "m_sail", "m_fin", "m_sailor_w", "m_sum",
                "fin_up", "fin_lever", "sail_up", "sail_fwd", "z_ce", "mast_down", "harness",
                "legs_down", "x_sailor", "feet_excess", "heel_lee", "rake"]


def read_rows(path):
    files = sorted(glob.glob(os.path.join(path, "**", "*.csv"), recursive=True)) if os.path.isdir(path) else [path]
    rows = []
    for name in files:
        with open(name, encoding="utf-8") as handle:
            rows.extend(csv.DictReader(handle))
    return rows


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    cols = DEFAULT_COLS
    for a in sys.argv[1:]:
        if a.startswith("--cols="):
            cols = a.split("=", 1)[1].split(",")
    rows = read_rows(args[0])
    case_cols = ["tag", "mode", "body", "water", "wind_kt", "gear", "level", "fell"]
    print(" ".join("%-9s" % c[:9] for c in case_cols + cols))
    for row in rows:
        parts = ["%-9s" % str(row.get(c, ""))[-9:] for c in case_cols]
        for c in cols:
            try:
                parts.append("%9.2f" % float(row[c]))
            except (KeyError, ValueError):
                parts.append("%9s" % "-")
        print(" ".join(parts))


if __name__ == "__main__":
    main()
