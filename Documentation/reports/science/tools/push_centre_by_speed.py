"""Where the water's push acts along the wet bottom, by speed: the game's hull (a table of
Game/dev/hull_tow.gd) beside Savitsky's plate and Tuck and Dixon's shallow-water theory.

  python -I Documentation/reports/science/tools/push_centre_by_speed.py <tow table> [--rho=1025]

For each speed of the tow table (science plan, Phase 4f; hull.md section 7):
  share   the push's centre as a share of the wet length ahead of the wet part's aft end (the table's column)
  lW/lP   the wet length over that centre's distance from the aft end (Tuck and Dixon's measure) = 1 / share
  Savitsky 0.75 - 1 / (5.21 Cv^2 / lambda^2 + 2.39), with the table's wet length and mean width (Savitsky 1964:
          a flat plate in deep water, measured)
  C_F     the planing lift per metre of width over 1/2 rho u^2 l_P (Tuck and Dixon 1989, eq. 4.12)
  T&D     Tuck and Dixon's lW/lP at that C_F (their Figure 5, from data/tuck_dixon_1989_fig4_fig5.csv;
          theory for a board on 1 to 2 cm of water, no gravity: a direction, never a number)
"""
import csv
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
GRAVITY = 9.81


def tuck_dixon_curve():
    path = os.path.join(HERE, "..", "data", "tuck_dixon_1989_fig4_fig5.csv")
    with open(path, encoding="utf-8") as handle:
        rows = [row for row in csv.reader(handle) if row and not row[0].startswith("#")]
    header = rows[0]
    c_f = header.index("C_F")
    ratio = header.index("lW_lP")
    return sorted((float(row[c_f]), float(row[ratio])) for row in rows[1:])


def interpolate(curve, x):
    if x <= curve[0][0]:
        return curve[0][1]
    for (x0, y0), (x1, y1) in zip(curve, curve[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return curve[-1][1]


def main():
    paths = [arg for arg in sys.argv[1:] if not arg.startswith("--")]
    if not paths:
        sys.exit(__doc__)
    rho = 1025.0
    for arg in sys.argv[1:]:
        if arg.startswith("--rho="):
            rho = float(arg.split("=")[1])
    curve = tuck_dixon_curve()
    print("kt    trim  wet L | share  lW/lP | Savitsky share  lW/lP | C_F    T&D lW/lP")
    for line in open(paths[0], encoding="utf-8"):
        parts = line.split("|")
        if len(parts) < 3:
            continue
        try:
            speed_kt, speed_ms = (float(v) for v in parts[0].split())
            trim, wet_length, beam, _area, share = (float(v) for v in parts[1].split())
            lift = float(parts[2].split()[0])
        except ValueError:
            continue
        cv = speed_ms / math.sqrt(GRAVITY * beam)
        lam = wet_length / beam
        savitsky = 0.75 - 1.0 / (5.21 * cv * cv / (lam * lam) + 2.39)
        l_p = share * wet_length
        c_f = (lift / beam) / (0.5 * rho * speed_ms * speed_ms * l_p)
        print("%4.1f  %5.2f  %4.2f | %4.2f   %4.2f  | %4.2f            %4.2f  | %5.3f  %4.2f" % (
            speed_kt, trim, wet_length, share, 1.0 / share, savitsky, 1.0 / savitsky, c_f, interpolate(curve, c_f)))


if __name__ == "__main__":
    main()
