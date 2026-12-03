"""Job lists for the tail-lift research's night blocks (3-4 December 2026), for tools/heads/pool.py.

    python -I tools/fin_tail/make_jobs.py <block> <out jobs file>

Each line: "<label> <tail_budget.gd arguments>"; the result lands in @OUT@/<label>.csv (pool.py fills in
@OUT@). The blocks are described in Documentation/reports/fin_tail/PROGRESS.md.
"""
import itertools
import sys

GEAR = {
    "default": [],
    "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
    "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"],
}
# The open sea is chaotic: three start times put the board on three parts of it.
WATER = {"flat": [["--water=flat"]], "sea": [["--water=sea", "--wave_time_s=%d" % t] for t in (0, 37, 91)]}
COMMON = ["--settle=25", "--hold=10", "--measure=5", "--steps=4"]


def case_lines(prefix, modes, winds, twas, gears, waters, extra=None):
    lines = []
    extra = extra or []
    for (mode, body), wind, twa, gear, water in itertools.product(modes, winds, twas, gears, waters):
        for i, water_args in enumerate(WATER[water]):
            label = "%s_%s-%s_%s_%s%d_w%d_t%d" % (prefix, mode, body, gear, water, i, wind, twa)
            args = ["--mode=" + mode, "--body=" + body, "--wind=%d" % wind, "--twa=%d" % twa,
                    "--tag=" + prefix] + GEAR[gear] + water_args + COMMON + extra
            args.append("--out=@OUT@/%s.csv" % label)
            lines.append(label + " " + " ".join(args))
    return lines


def block1():
    """Block 1: the measurement. The game's own sailing (autopilot) against the feet held (fixed) and the
    whole weight on the back foot (fixed-back), across wind, angle, gear and water; then the first
    one-at-a-time physics arms that exist already as switches (the fin stiff, the rail flat or to
    windward), on the game's own sailing."""
    modes = [("autopilot", "auto"), ("fixed", "auto"), ("fixed", "back")]
    lines = case_lines("base", modes, [12, 18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"])
    arms = {
        "finstiff": ["--fin.bends=0"],
        "bank0": ["--sailor.fin_load_bank_deg=0"],
        "bankwind2": ["--sailor.fin_load_bank_deg=-2"],
    }
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block2():
    """Block 2: the load-driven fin (FinConfig.strip_loads, 1b7c155) on the game's own sailing: no rake, and
    the blade raked 10/15/20 deg with a quarter, half or all of the geometric wash-out, across wind, angle,
    gear and water (the same cases as block 1's arms, so the old fin is block 1's base autopilot rows)."""
    lines = case_lines("strip0", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], ["--fin.strip_loads=1"])
    for rake in (10, 15, 20):
        for share in (0.25, 0.5, 1.0):
            name = "strip%dx%02d" % (rake, int(share * 100))
            extra = ["--fin.strip_loads=1", "--fin.strip_rake_deg=%d" % rake, "--fin.strip_bend_twist_share=%.2f" % share]
            lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block3():
    """Block 3: the roll at full sheet. The feet's largest roll moment (feet_moment_max_nm, 120 N m, an
    estimate) raised to 200/300/500 with the old fin, and 300 with two settings of the load-driven fin
    (rake 15 full wash-out, rake 20 half), on block 2's cases (frozen tail_1b7c155)."""
    arms = {
        "feet200": ["--sailor.feet_moment_max_nm=200"],
        "feet300": ["--sailor.feet_moment_max_nm=300"],
        "feet500": ["--sailor.feet_moment_max_nm=500"],
        "s15x100f300": ["--sailor.feet_moment_max_nm=300", "--fin.strip_loads=1", "--fin.strip_rake_deg=15", "--fin.strip_bend_twist_share=1.0"],
        "s20x50f300": ["--sailor.feet_moment_max_nm=300", "--fin.strip_loads=1", "--fin.strip_rake_deg=20", "--fin.strip_bend_twist_share=0.5"],
    }
    lines = []
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block4():
    """Block 4: the pitch budget's other pieces, one at a time with the old fin, then mixed: the hull's push at
    Savitsky's measured centre (PH28 switch, waiting for Michiel), the strips allowed to pull (A-05), the front
    foot's pull at 300 N (Q54: the front foot lifts the nose; the source's range tops at 250), the air under the
    bottom doubled (a what-if), the sail's centre of effort lower (a what-if), and the mix with the new fin and
    the stronger feet (frozen tail_1b7c155)."""
    arms = {
        "savitsky": ["--board.push_at_savitsky_centre=1"],
        "suction1": ["--board.strip_suction_heads=1"],
        "ffoot300": ["--sailor.front_foot_pull_held_n=300"],
        "air2": ["--board.air_lift_slope_factor=2"],
        "ce35": ["--sail.ce_height_fraction=0.35"],
        "mixA": ["--board.push_at_savitsky_centre=1", "--sailor.feet_moment_max_nm=300", "--fin.strip_loads=1", "--fin.strip_rake_deg=20", "--fin.strip_bend_twist_share=0.5"],
    }
    lines = []
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block5():
    """Block 5: riding on the tail, the real attitude (videos: 0.5-0.7 m wet). The sailor's trim aim raised to 4 deg
    at every speed and the front foot's held pull to 450 N (the 26 Nov test that rode on 0.44 m but porpoised);
    is the hull steady there, and does the fin change it (the stiff fin, the load-driven fin whose bent strips
    damp a heave, a mild rake), or the hull's push at Savitsky's centre? Frozen tail_a41fdf7 (the blow-up guard)."""
    ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
    arms = {
        "ride": ride,
        "ridestiff": ride + ["--fin.bends=0"],
        "ridestrip0": ride + ["--fin.strip_loads=1"],
        "ridestrip10": ride + ["--fin.strip_loads=1", "--fin.strip_rake_deg=10", "--fin.strip_bend_twist_share=0.25"],
        "ridesav": ride + ["--board.push_at_savitsky_centre=1"],
    }
    lines = []
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block7():
    """Block 7: the four pieces the night found, crossed (2 x 2 x 2 x 2): the sail's stall moving up with its twist
    (twist_stall_shift_deg 11, the 26 Nov change, or 0: the old sail that stalls at 18 deg), the legs (0.8 Hz from
    the video, or 1.2 Hz), the fin (bending, or stiff), and the trim (the game's 1.5-2 deg aim, or riding on the
    tail: 4 deg and the front foot 450 N). Frozen tail_a41fdf7."""
    ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
    lines = []
    for sail in ("s11", "s0"):
        for legs in ("l08", "l12"):
            for fin in ("fb", "fs"):
                for trim in ("tn", "tr"):
                    extra = []
                    if sail == "s0":
                        extra.append("--sail.twist_stall_shift_deg=0")
                    if legs == "l12":
                        extra.append("--sailor.leg_natural_frequency_hz=1.2")
                    if fin == "fs":
                        extra.append("--fin.bends=0")
                    if trim == "tr":
                        extra += ride
                    name = "x%s%s%s%s" % (sail, legs, fin, trim)
                    lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


def block8():
    """Block 8: the sail's force at full sheet. SailConfig.twist_peak_share (0.45, read off ONE tunnel point at
    8 m/s = 39 Pa) gives back near the peak most of what the twist takes off the linear part; at 180 Pa that
    multiplies the lift ~1.8x from the linear end to the peak, beyond any measured data. Arms: no recovery
    (1.0: the twist's loss the same at every angle), half (0.75), no recovery and no stall shift, no recovery
    with the strip fin's geometry (rake 0). Frozen tail_a41fdf7."""
    arms = {
        "tps100": ["--sail.twist_peak_share=1.0"],
        "tps75": ["--sail.twist_peak_share=0.75"],
        "tps100s0": ["--sail.twist_peak_share=1.0", "--sail.twist_stall_shift_deg=0"],
        "tps100strip": ["--sail.twist_peak_share=1.0", "--fin.strip_loads=1"],
    }
    lines = []
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
    return lines


## Max's own chart of fin, board and sail by wind (Q56, 27 Nov 2026, 90 kg), as the game's nearest gear: the sail he
## sails fully powered at that wind, so a real sailor holds it at full sheet. (wind kt, board, sail, fin)
MAX_CHART = [
    (18, "pj_new_sealand_slalom_125", "nielstrots_slalom_8_2", "m_fins_slalom_44"),
    (20, "pj_new_sealand_slalom_117", "nielstrots_slalom_7_4", "m_fins_slalom_38"),
    (23, "pj_new_sealand_slalom_117", "gg_sails_slalom_6_7", "m_fins_slalom_36"),
    (25, "pj_new_sealand_slalom_97", "gg_sails_slalom_6_7", "m_fins_slalom_34"),
    (28, "pj_new_sealand_slalom_97", "gg_sails_slalom_5_7", "m_fins_slalom_32"),
]


def block9():
    """Block 9: Max's chart as the real-world test of the sail's force at full sheet. On his chart's gear at its wind a
    real sailor holds the sail fully sheeted, so the full-sheet sweep should not crash. The game now, and the sail's
    peak recovery off / half / off without the stall shift / off with the strip fin. Frozen tail_a41fdf7."""
    arms = {
        "chart": [],
        "charttps100": ["--sail.twist_peak_share=1.0"],
        "charttps75": ["--sail.twist_peak_share=0.75"],
        "charttps100s0": ["--sail.twist_peak_share=1.0", "--sail.twist_stall_shift_deg=0"],
        "charttps100strip": ["--sail.twist_peak_share=1.0", "--fin.strip_loads=1"],
    }
    lines = []
    for name, extra in arms.items():
        for wind, board, sail, fin in MAX_CHART:
            gear = ["--gear_board=" + board, "--gear_sail=" + sail, "--gear_fin=" + fin]
            for twa in (90, 110, 130):
                for water, water_sets in WATER.items():
                    for i, water_args in enumerate(water_sets):
                        label = "%s_autopilot-auto_chart%d_%s%d_w%d_t%d" % (name, wind, water, i, wind, twa)
                        args = ["--mode=autopilot", "--body=auto", "--wind=%d" % wind, "--twa=%d" % twa, "--tag=" + name] + gear + water_args + COMMON + extra
                        args.append("--out=@OUT@/%s.csv" % label)
                        lines.append(label + " " + " ".join(args))
    return lines


def chart_lines(name, extra):
    lines = []
    for wind, board, sail, fin in MAX_CHART:
        gear = ["--gear_board=" + board, "--gear_sail=" + sail, "--gear_fin=" + fin]
        for twa in (90, 110, 130):
            for water, water_sets in WATER.items():
                for i, water_args in enumerate(water_sets):
                    label = "%s_autopilot-auto_chart%d_%s%d_w%d_t%d" % (name, wind, water, i, wind, twa)
                    args = ["--mode=autopilot", "--body=auto", "--wind=%d" % wind, "--twa=%d" % twa, "--tag=" + name] + gear + water_args + COMMON + extra
                    args.append("--out=@OUT@/%s.csv" % label)
                    lines.append(label + " " + " ".join(args))
    return lines


def block10():
    """Block 10: the sourced candidate, the sail's peak recovery held beyond the tunnel (twist_peak_hold_from_pa 39,
    4b3151f), alone and with the strip fin's geometry, on Max's chart and on the base cases (frozen tail_4b3151f)."""
    hold = ["--sail.twist_peak_hold_from_pa=39"]
    strip = ["--fin.strip_loads=1"]
    lines = chart_lines("charthold", hold) + chart_lines("chartholdstrip", hold + strip)
    lines += case_lines("hold", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], hold)
    lines += case_lines("holdstrip", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], hold + strip)
    return lines


def block11():
    """Block 11: the old game (A) against candidate B (no sail peak recovery + the strip fin) on six NEW sea start times,
    on the base cases and on Max's chart, to firm up the report's numbers (frozen tail_4b3151f)."""
    global WATER
    saved = WATER
    WATER = {"sea": [["--water=sea", "--wave_time_s=%d" % t] for t in (13, 59, 113, 167, 211, 263)]}
    b = ["--sail.twist_peak_share=1.0", "--fin.strip_loads=1"]
    lines = case_lines("rA", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["sea"], [])
    lines += case_lines("rB", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["sea"], b)
    lines += chart_lines("rcA", []) + chart_lines("rcB", b)
    WATER = saved
    return lines


def block12():
    """Block 12 (diagnosis, not a fix): what limits candidate B's remaining full-sheet falls: the feet's sideways hold
    (feet_moment_max_nm 120, an estimate) at 200/300, or the body's reach out (lean_max_m 1.08) at 1.2. Base cases
    and Max's chart, the first three sea starts and flat (frozen tail_4b3151f)."""
    b = ["--sail.twist_peak_share=1.0", "--fin.strip_loads=1"]
    arms = {
        "dB": b,
        "dBfeet200": b + ["--sailor.feet_moment_max_nm=200"],
        "dBfeet300": b + ["--sailor.feet_moment_max_nm=300"],
        "dBlean12": b + ["--sailor.lean_max_m=1.2"],
    }
    lines = []
    for name, extra in arms.items():
        lines += case_lines(name, [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], extra)
        lines += chart_lines("c" + name, extra)
    return lines


def block14():
    """Block 14: the polar, A against B: the autopilot's own sailing only (--levels= empty: no sheet sweep), 8-24 kt x TWA
    45-150, the default gear, flat and three sea starts (frozen tail_4b3151f; B by overrides)."""
    b = ["--sail.twist_peak_share=1.0", "--fin.strip_loads=1"]
    lines = []
    for name, extra in (("pA", []), ("pB", b)):
        for wind in (8, 12, 16, 20, 24):
            for twa in (45, 60, 90, 120, 150):
                for water, water_sets in WATER.items():
                    for i, water_args in enumerate(water_sets):
                        label = "%s_autopilot-auto_default_%s%d_w%d_t%d" % (name, water, i, wind, twa)
                        args = ["--mode=autopilot", "--body=auto", "--wind=%d" % wind, "--twa=%d" % twa, "--tag=" + name, "--settle=40", "--measure=10", "--levels="] + water_args + extra
                        args.append("--out=@OUT@/%s.csv" % label)
                        lines.append(label + " " + " ".join(args))
    return lines


C_ARGS = ["--sail.twist_peak_hold_from_pa=39", "--sail.twist_peak_fade_to_pa=100", "--fin.strip_loads=1"]


def block15():
    """Block 15: candidate C (the give-back as measured up to 39 Pa, faded to none by 100 Pa, + the strip fin) on Max's
    chart, the polar and the base cases; compared with A (blocks 9, 14, 1). The working tree's Game (Game unchanged during
    the run)."""
    lines = chart_lines("chartC", C_ARGS)
    lines += case_lines("baseC", [("autopilot", "auto")], [18, 24, 30], [90, 110, 130], ["default", "mid", "race"], ["flat", "sea"], C_ARGS)
    for wind in (8, 12, 16, 20, 24):
        for twa in (45, 60, 90, 120, 150):
            for water, water_sets in WATER.items():
                for i, water_args in enumerate(water_sets):
                    label = "pC_autopilot-auto_default_%s%d_w%d_t%d" % (water, i, wind, twa)
                    args = ["--mode=autopilot", "--body=auto", "--wind=%d" % wind, "--twa=%d" % twa, "--tag=pC", "--settle=40", "--measure=10", "--levels="] + water_args + C_ARGS
                    args.append("--out=@OUT@/%s.csv" % label)
                    lines.append(label + " " + " ".join(args))
    return lines


BLOCKS = {"block1": block1, "block2": block2, "block3": block3, "block4": block4, "block5": block5, "block7": block7, "block8": block8, "block9": block9, "block10": block10, "block11": block11, "block12": block12, "block14": block14, "block15": block15}

if __name__ == "__main__":
    block, out = sys.argv[1], sys.argv[2]
    lines = BLOCKS[block]()
    with open(out, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines) + "\n")
    print("%d jobs -> %s" % (len(lines), out))
