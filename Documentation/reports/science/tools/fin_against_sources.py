"""The game's fin against the open sources on windsurf fins (science plan, Phase 5; fin.md).

    python -I Documentation/reports/science/tools/fin_against_sources.py

Prints, with no input files:
  1. the lift of the F-Hot 37 cm fin in Cardoso de Brito 2021's CFD (its Appendix B, tables B.1 to
     B.5) as coefficients, slopes per degree and the tip's movement per newton;
  2. the same fin's lift in Saldanha 2019 (its figure 9, read by eye);
  3. the lift slope three ways for each fin: the game's formula, and Helmbold's formula for the
     fin alone and for the fin with a full mirror at its root;
  4. the tank test of Sutherland 1993 (MSc thesis; Sutherland and Wilson 1994 is its summary):
     figures 8.11, 8.13 and 8.14, read by eye;
  5. the game's own lift and drag curve at the angles of the tank test, with the hull's mirror
     at four strengths and the flat-plate drag at every slip or only past the stall;
  6. the drag at the same lift: the tank's blade fin against the game's fin.

Every "read by eye" number is from a printed graph: good to about 0.02 in a lift coefficient,
0.002 in a drag coefficient, 15 N in a force.
"""
import math

KNOT = 0.514444
RHO_BRITO = 1024.9  # kg/m3, Brito's table 4.1

# The F-Hot 37 cm slalom fin (Brito section 3.1; Nascimento 2017): span 0.37 m, area 300 cm2.
FHOT_SPAN = 0.37
FHOT_AREA = 0.0300

# Brito 2021, Appendix B: lift (N) of the fin as built ("1-way", the unbent shape) and after the
# bend and the flow have settled together ("2-way"), and the tip's movement (mm, 2-way).
BRITO_SPEEDS_KN = [10, 15, 20, 25, 30, 35]
BRITO_LIFT_1WAY = {2: [69.7, 152.7, 273.5, 426.9, 614.0, 792.4],
                   4: [130.9, 280.2, 506.3, 789.4, 1116.7, 1560.8],
                   6: [185.6, 431.0, 766.3, 1193.7, 1721.7, 2364.7]}
BRITO_LIFT_2WAY = {2: [72.6, 167.6, 315.1, 520.8, 774.8, 1053.9],
                   4: [135.7, 317.7, 593.8, 975.7, 1459.0, 2012.2],
                   6: [196.9, 457.1, 859.8, 1428.4, 2175.6, 2994.2]}
BRITO_TIP_MM_2WAY = {2: [7.85, 17.59, 32.36, 52.11, 74.79, 97.11],
                     4: [14.45, 33.29, 61.06, 97.69, 141.05, 186.01]}

# Saldanha 2019, figure 9, read by eye: lift (N) at 20 and 25 kn, unbent ("No FSI") and bent ("FSI").
SALDANHA_NO_FSI = {2: {20: 295, 25: 450}, 4: {20: 550, 25: 845}, 6: {20: 745, 25: 1150}}
SALDANHA_FSI = {2: {20: 250, 25: 373}, 4: {20: 500, 25: 818}, 6: {20: 715, 25: 1210}}

# Sutherland and Wilson 1994: length and root chord of the fins (their section 4), and the
# measured lift coefficient against yaw (figure 7, read by eye).
TANK_FINS = {"Blade 1": (0.262, 0.081), "Blade 2": (0.295, 0.061), "Blade 3": (0.280, 0.089),
             "Speed": (0.228, 0.113), "Course": (0.405, 0.108)}
# The thesis's figure 8.13 (Blade 1 at the three tank speeds) and 8.11 (the speed fin at 2.2 m/s).
TANK_LIFT = {"Blade 1, 2.2 m/s": [(2, 0.155), (4, 0.285), (6, 0.42), (8, 0.53), (10, 0.62), (12, 0.68), (15, 0.62)],
             "Blade 1, 3.2 m/s": [(1, 0.055), (2, 0.115), (3, 0.16), (4, 0.23), (5, 0.295), (6, 0.355)],
             "Blade 1, 4.1 m/s": [(1, 0.04), (2, 0.095), (3, 0.148), (4, 0.205), (5, 0.25)],
             "Speed, 2.2 m/s": [(5.5, 0.30), (8, 0.45), (10, 0.58), (13, 0.72), (15, 0.80)]}
# The thesis's own numbers for Blade 1 at 2 m/s (its section 8.3.3): measured 0.065 per degree,
# classical aerofoil theory with the mirror 0.090, its panel program 0.080.
THESIS_SLOPES = {"tank": 0.065, "aerofoil theory, mirrored": 0.090, "panel program": 0.080}
# Figure 8.14 (Blade 1), read by eye: drag coefficient against yaw at the three speeds.
TANK_DRAG = {"4.1 m/s": [(0, 0.009), (1, 0.010), (2, 0.011), (3, 0.016), (4, 0.019), (5, 0.022)],
             "3.2 m/s": [(0, 0.009), (1, 0.008), (2, 0.013), (3, 0.019), (4, 0.022), (5, 0.021), (6, 0.025)],
             "2.2 m/s": [(0, 0.027), (2, 0.027), (4, 0.036), (6, 0.050), (8, 0.061), (10, 0.078), (12, 0.113)]}
# The mean chord as a share of the root chord is not in the paper. Two planforms bracket it:
# the game's own chord law (0.685) and the real F-Hot 37 (300 cm2 / 37 cm / 10 cm root = 0.81).
MEAN_TO_ROOT = (0.685, 0.81)

# The game's fin (Game/sim/config/fin_config.gd, the defaults).
GAME = dict(span=0.38, area=0.0365, linear_end=8.0, peak=12.0, bump=0.15, drop_end=16.0, post=0.7,
            cd_profile=0.008, oswald=0.9, viscous=0.5, cd_plate=1.2, plate_blend=6.0)


def game_slope_per_rad(aspect, end_plate):
    are = aspect * end_plate
    return 2.0 * math.pi * are / (are + 2.0)


def helmbold_per_rad(aspect):
    return 2.0 * math.pi * aspect / (2.0 + math.sqrt(aspect * aspect + 4.0))


def game_cl(slip_deg, end_plate):
    g = GAME
    slope = game_slope_per_rad(g["span"] ** 2 / g["area"], end_plate)
    cl_end = slope * math.radians(g["linear_end"])
    cl_max = cl_end + g["bump"]
    if slip_deg < g["linear_end"]:
        return slope * math.radians(slip_deg)
    if slip_deg < g["peak"]:
        return cl_end + g["bump"] * (slip_deg - g["linear_end"]) / (g["peak"] - g["linear_end"])
    share = (slip_deg - g["peak"]) / (g["drop_end"] - g["peak"])
    return cl_max + (g["post"] * cl_max - cl_max) * min(share, 1.0)


def game_cd(slip_deg, end_plate, plate_post_stall):
    g = GAME
    cl = game_cl(slip_deg, end_plate)
    induced = cl * cl / (math.pi * g["span"] ** 2 / g["area"] * end_plate * g["oswald"])
    plate = g["cd_plate"] * math.sin(math.radians(slip_deg)) ** 2
    if plate_post_stall:
        x = min(max((slip_deg - g["peak"]) / g["plate_blend"], 0.0), 1.0)
        plate *= x * x * (3.0 - 2.0 * x)
    return g["cd_profile"] + induced + g["cd_profile"] * cl * g["viscous"] + plate


def main():
    print("1. The F-Hot 37 cm fin in Brito 2021's CFD (Appendix B): lift as a coefficient")
    print("   (lift / (0.5 x 1024.9 x speed^2 x 0.0300 m2)), and per degree")
    print("   speed_kn  angle  lift_unbent_N  CL_unbent  per_deg  lift_bent_N  bent/unbent  tip_mm  tip_mm_per_N")
    slopes = []
    for angle in (2, 4, 6):
        for i, knots in enumerate(BRITO_SPEEDS_KN):
            q_area = 0.5 * RHO_BRITO * (knots * KNOT) ** 2 * FHOT_AREA
            one = BRITO_LIFT_1WAY[angle][i]
            two = BRITO_LIFT_2WAY[angle][i]
            tip = BRITO_TIP_MM_2WAY.get(angle, [None] * 6)[i]
            slopes.append(one / q_area / angle)
            tip_text = "%6.1f  %6.3f" % (tip, tip / two) if tip is not None else "     -       -"
            print("   %6d  %5d  %11.1f  %9.3f  %7.4f  %11.1f  %9.2f  %s" % (
                knots, angle, one, one / q_area, one / q_area / angle, two, two / one, tip_text))
    print("   unbent fin, lift per degree: %.4f to %.4f, mean %.4f" % (min(slopes), max(slopes), sum(slopes) / len(slopes)))
    print()

    print("2. The same fin in Saldanha 2019 (figure 9, read by eye; 1025 kg/m3 taken)")
    print("   speed_kn  angle  lift_unbent_N  CL_unbent  per_deg  lift_bent_N  bent/unbent")
    for angle in (2, 4, 6):
        for knots in (20, 25):
            q_area = 0.5 * 1025.0 * (knots * KNOT) ** 2 * FHOT_AREA
            one = SALDANHA_NO_FSI[angle][knots]
            two = SALDANHA_FSI[angle][knots]
            print("   %6d  %5d  %11.0f  %9.3f  %7.4f  %11.0f  %9.2f" % (knots, angle, one, one / q_area, one / q_area / angle, two, two / one))
    print()

    print("3. The lift slope three ways (per degree)")
    print("   fin                              aspect  game(2.0)  game(1.5) game(1.25)  game(1.0)  Helmbold mirror  Helmbold alone")
    fins = [("the game's fin 38 cm", GAME["span"] ** 2 / GAME["area"]), ("F-Hot 37 cm, 300 cm2", FHOT_SPAN ** 2 / FHOT_AREA)]
    for name, (length, root) in TANK_FINS.items():
        for share in MEAN_TO_ROOT:
            fins.append(("tank %s (mean/root %.3f)" % (name, share), length / (root * share)))
    for name, aspect in fins:
        d = math.pi / 180.0
        print("   %-32s %5.2f   %8.4f   %8.4f   %8.4f   %8.4f   %12.4f   %12.4f" % (
            name, aspect, game_slope_per_rad(aspect, 2.0) * d, game_slope_per_rad(aspect, 1.5) * d,
            game_slope_per_rad(aspect, 1.25) * d, game_slope_per_rad(aspect, 1.0) * d, helmbold_per_rad(2.0 * aspect) * d, helmbold_per_rad(aspect) * d))
    print()

    print("4. The tank test (Sutherland 1993, figures 8.11 and 8.13, read by eye): lift coefficient against yaw")
    for name, points in TANK_LIFT.items():
        print("   %-17s " % name + "  ".join("%g deg: %.3f (%.3f/deg)" % (a, c, c / a) for a, c in points))
        low = [(a, c) for a, c in points if a <= 6.0]
        if len(low) >= 2:
            fit = sum(a * c for a, c in low) / sum(a * a for a, c in low)
            print("   %-17s  straight line through zero up to 6 deg: %.4f per degree" % ("", fit))
    print("   the thesis's own numbers for Blade 1 at 2 m/s: " + ", ".join("%s %.3f" % kv for kv in THESIS_SLOPES.items()))
    print("   drag coefficient against yaw (figure 8.14, Blade 1, read by eye):")
    for name, points in TANK_DRAG.items():
        print("   %-8s " % name + "  ".join("%g deg: %.3f" % (a, c) for a, c in points))
    print()

    print("5. The game's fin at the tank's angles")
    print("   mirror  plate drag        " + "  ".join("%7s" % ("%d deg" % a) for a in (0, 2, 4, 6, 8, 10, 12, 14, 16)))
    for end_plate in (2.0, 1.5, 1.25, 1.0):
        print("   %4.2f   lift coefficient  " % end_plate + "  ".join("%7.3f" % game_cl(a, end_plate) for a in (0, 2, 4, 6, 8, 10, 12, 14, 16)))
        for post, label in ((False, "every slip (today)"), (True, "past the stall   ")):
            print("   %4.2f   %s" % (end_plate, label) + "  ".join("%7.4f" % game_cd(a, end_plate, post) for a in (0, 2, 4, 6, 8, 10, 12, 14, 16)))
    print("   tank, 3.2 to 4.1 m/s        " + "  ".join("%7s" % t for t in ("0.009", "0.011-0.013", "0.019-0.022", "0.025", "-", "-", "-", "-", "-")))
    print()

    print("6. The drag at the same lift: the tank's Blade 1 (lift and drag at the same speed and yaw) against the game's fin")
    print("   speed    yaw  CL_tank  CD_tank  L/D_tank   game today: slip  CD     L/D    game, mirror 1.0, plate past the stall: slip  CD     L/D")
    for speed in ("3.2 m/s", "4.1 m/s"):
        lift = dict(TANK_LIFT["Blade 1, " + speed])
        for yaw, cd in TANK_DRAG[speed]:
            if yaw < 3 or yaw not in lift:
                continue
            cl = lift[yaw]
            cells = []
            for end_plate, post in ((2.0, False), (1.0, True)):
                slip = math.degrees(cl / game_slope_per_rad(GAME["span"] ** 2 / GAME["area"], end_plate))
                game = game_cd(slip, end_plate, post)
                cells.append("%5.2f  %6.4f  %4.1f" % (slip, game, cl / game))
            print("   %s  %3d  %7.3f  %7.3f  %8.1f   %s%s   %s%s" % (speed, yaw, cl, cd, cl / cd, " " * 12, cells[0], " " * 40, cells[1]))


if __name__ == "__main__":
    main()
