"""The drag of a planing hull on its way onto the plane, as two series of tank tests measured it, beside
the game's hull towed with the same weight (a table of Game/dev/hull_tow.gd).

  python -I Documentation/reports/science/tools/radojcic_hump.py <tow table> [<tow table> ...] [--rho=1025]

The tank side is the "Simple model" of Radojcic, Zgradic, Kalajdzic and Simic (2014), Resistance Prediction
for Hard Chine Hulls in the Pre-Planing Regime, Polish Maritime Research 21(2), 9-26, Appendix 1 (open
access, doi 10.2478/pomr-2014-0014): the mean drag over weight R/W of the USCG and TUNS model series as a
cubic in the volume Froude number FnV = v / sqrt(g V^(1/3)), its four coefficients fourth-order polynomials
in the slenderness L / V^(1/3) (V = the volume of water the hull's weight displaces). It is given for a
hull of 100000 lb; the same appendix gives the wet area S / V^(2/3) and the wet keel length LK / L, with
which the friction is brought to the board's size here (the ITTC 1957 line, as in the paper).

What the series covers (the paper's Table 1): FnV 0.6 to 3.5 for the Simple model; L / V^(1/3) 3.9 to 6.9;
length over beam 2.5 to 4.6; the weight's place 0.27 to 0.41 of the length ahead of the transom; and a vee
of 12 to 24 degrees. A sailboard is inside all of that except the vee (it is nearly flat), and it has no
spray rails. So this is a band to compare against, not a number to set: the paper itself calls the Simple
model a mean with reduced quality near the edges of the series.

Columns: speed, FnV, the tank's R/W for 100000 lb, the same brought to the board's size, the game's
drag over weight from the tow table, and the game over the tank.
"""
import math
import sys

GRAVITY = 9.81
VISCOSITY = 1.1907e-6  # m2/s, the paper's sea water at 15 C
STANDARD_KG = 45359.0  # 100000 lb
KNOT_MS = 0.514444

R_OVER_W = (
    (-0.0048694, 0.1057838, -0.8432151, 2.8994541, -3.5683179),
    (0.0301221, -0.6562651, 5.2443776, -18.0560600, 22.1656778),
    (-0.0508810, 1.1119496, -8.9006694, 30.6066779, -37.2112557),
    (0.0209140, -0.4573261, 3.6580101, -12.5431467, 15.14353),
)
WET_AREA = (
    (0.0197989, -0.2876721, 1.3944044, -2.1175915),
    (-0.1612880, 2.3295698, -11.3511782, 18.0264798),
    (0.4226973, -6.1030996, 29.8350864, -49.7163001),
    (-0.4432887, 6.7794188, -33.1423777, 58.8177152),
)
WET_KEEL = (
    (0.0010024, -0.0165489, 0.0910387, -0.1630761),
    (-0.0021325, 0.0437025, -0.3171667, 0.7839794),
    (-0.0049667, 0.0482171, 0.0626019, -1.1483516),
    (-0.0086702, 0.1543888, -0.9891214, 3.2719934),
)


def polynomial(coefficients, x):
    value = 0.0
    for coefficient in coefficients:
        value = value * x + coefficient
    return value


def cubic_in_froude(table, slenderness, froude):
    a, b, c, d = (polynomial(row, slenderness) for row in table)
    return ((a * froude + b) * froude + c) * froude + d


def ittc_1957(reynolds):
    return 0.075 / (math.log10(reynolds) - 2.0) ** 2


def tank_drag_over_weight(speed_ms, length_m, weight_n, rho):
    """Returns (FnV, R/W at 100000 lb, R/W at this hull's size, wet area m2, wet keel length m)."""
    mass_kg = weight_n / GRAVITY
    volume = mass_kg / rho
    cube_root = volume ** (1.0 / 3.0)
    slenderness = length_m / cube_root
    froude = speed_ms / math.sqrt(GRAVITY * cube_root)
    standard = cubic_in_froude(R_OVER_W, slenderness, froude)
    area = cubic_in_froude(WET_AREA, slenderness, froude) * volume ** (2.0 / 3.0)
    keel = cubic_in_froude(WET_KEEL, slenderness, froude) * length_m
    scale = (STANDARD_KG / mass_kg) ** (1.0 / 3.0)
    reynolds = max(speed_ms * max(keel, 0.05) / VISCOSITY, 1.0e4)
    friction_gap = ittc_1957(reynolds) - ittc_1957(reynolds * scale ** 1.5)
    own_size = standard + friction_gap * 0.5 * rho * area * speed_ms * speed_ms / weight_n
    return froude, standard, own_size, area, keel, slenderness


def read_tow_table(path):
    """Returns (weight N, board length m, [(speed kt, drag N)])."""
    weight_n = 0.0
    length_m = 0.0
    rows = []
    with open(path, encoding="utf-8") as handle:
        for line in handle:
            if line.startswith("Hull tow:"):
                words = line.replace(";", " ").split()
                weight_n = float(words[2])
                length_m = float(words[words.index("board") + 1])
                continue
            parts = line.split("|")
            if len(parts) < 4 or "=" not in parts[3]:
                continue
            try:
                speed_kt = float(parts[0].split()[0])
                drag_n = float(parts[3].split("=")[0])
            except (ValueError, IndexError):
                continue
            rows.append((speed_kt, drag_n))
    return weight_n, length_m, rows


def main():
    rho = 1025.0
    paths = []
    for arg in sys.argv[1:]:
        if arg.startswith("--rho="):
            rho = float(arg.split("=", 1)[1])
        else:
            paths.append(arg)
    if not paths:
        print(__doc__)
        return 1
    for path in paths:
        weight_n, length_m, rows = read_tow_table(path)
        if not rows:
            print("%s: no tow rows found" % path)
            continue
        first = tank_drag_over_weight(1.0, length_m, weight_n, rho)
        print("%s" % path)
        print("  %.0f N on a hull %.2f m long: L / V^(1/3) = %.2f (the series: 3.9 to 6.9)" % (weight_n, length_m, first[5]))
        print("  kt     FnV   | tank R/W, 100000 lb | tank R/W, this size | tank wet area m2, keel m | game drag/W | game over tank")
        for speed_kt, drag_n in rows:
            froude, standard, own_size, area, keel, _ = tank_drag_over_weight(speed_kt * KNOT_MS, length_m, weight_n, rho)
            if froude < 0.6 or froude > 3.5:
                note = "outside the model's speeds (FnV 0.6 to 3.5)"
                print("  %4.1f  %5.2f  | %s" % (speed_kt, froude, note))
                continue
            game = drag_n / weight_n
            print("  %4.1f  %5.2f  |       %.3f         |       %.3f         |     %.2f      %.2f      |    %.3f    |   %.2f" % (
                speed_kt, froude, standard, own_size, area, keel, game, game / own_size))
        print("")
    return 0


if __name__ == "__main__":
    sys.exit(main())
