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


BLOCKS = {"block1": block1, "block2": block2}

if __name__ == "__main__":
    block, out = sys.argv[1], sys.argv[2]
    lines = BLOCKS[block]()
    with open(out, "w", encoding="utf-8", newline="\n") as handle:
        handle.write("\n".join(lines) + "\n")
    print("%d jobs -> %s" % (len(lines), out))
