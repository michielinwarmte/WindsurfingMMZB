"""The tail fix's yardstick (Documentation/reports/tail_fix/FIX_PLAN.md, section 5): one fixed list of cases, one table.

    python tools/tail_fix/yardstick.py jobs tune|holdout [probe options ...]   > jobs.txt   (for tools/heads/pool.py)
    python -I tools/tail_fix/yardstick.py table <run folder> [<baseline run folder>]
    python -I tools/tail_fix/yardstick.py compare <run folder> <finer run folder>           (the step: row 1)

Every case is one run of the probe Game/dev/tail_budget.gd: the autopilot sails a reach in a steady wind for 60 s, then
the sheet is swept from its own sheet to fully in, in 4 steps. The wind is the wind at 10 m, as the game's settings and a
forecast have it (the sail meets about 0.87 of it), and Max's chart is sailed by a rider of 90 kg. (The runs of
4 December before the fin's correction had the wind at the sail and 25 s of settling: their folders say so.) Two lists that never share a case:
  tune     Max's chart (5 gears at their wind) and the three test gears at 12, 18, 24 and 30 kt, at 90, 110 and 130
           degrees, on flat water and from three starts in the open sea (the night's lists: 204 cases)
  holdout  the same gears and winds at 100 and 120 degrees, flat water and two other sea starts (136 cases): only run
           when a phase ends
The table's columns, per group of cases:
  n        the cases
  ownfall  fell before the sweep, at the autopilot's own sheet
  held     sailed the whole sweep to fully in without a fall (row 5 of the plan)
  nan      runs whose numbers blew up (row 9)
  wet      the wet length at the own sheet, m (row 2)          speed  m/s (row 8)
  pitch    degrees at the own sheet                            p_sd   the pitch's swing, degrees (row 7)
  faster   the share of sweep steps (before any fall) at which the board was faster than the step before (row 4)
  minpit   the lowest pitch over the sweep's steps before any fall, the mean over the cases (row 4)
"""
import csv
import glob
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), "fin_tail"))

GEAR = {
    "default": [],
    "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
    "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"],
}
# The wind as the game applies it (--gradient=1: --wind is the wind at 10 m, the sail meets about 0.87 of it), and a
# settle of 60 s: the rider's weight creeps aft slowly, and at 25 s the board had not reached its trim (4 December 2026:
# Max's 20 kt row rode on 0.91 to 0.97 m at 25 s and on 0.84 m from 70 s on, whichever way it got there).
COMMON = ["--mode=autopilot", "--body=auto", "--settle=60", "--hold=10", "--measure=5", "--steps=4", "--gradient=1"]
# Max's chart is for a rider of 90 kg with his kit.
CHART_RIDER = ["--sailor.mass_kg=90"]
SETS = {
    "tune": {"twas": (90, 110, 130), "sea_starts": (0, 37, 91)},
    "holdout": {"twas": (100, 120), "sea_starts": (53, 71)},
}


def job_lines(set_name, extra):
    import make_jobs as night
    chosen = SETS[set_name]
    waters = [("flat", ["--water=flat"])] + [("sea%d" % t, ["--water=sea", "--wave_time_s=%d" % t]) for t in chosen["sea_starts"]]
    lines = []
    for wind, board, sail, fin in night.MAX_CHART:
        gear = ["--gear_board=" + board, "--gear_sail=" + sail, "--gear_fin=" + fin]
        for twa in chosen["twas"]:
            for water, water_args in waters:
                label = "chart_c%d_%s_w%d_t%d" % (wind, water, wind, twa)
                lines.append(label + " " + " ".join(COMMON + CHART_RIDER + ["--wind=%d" % wind, "--twa=%d" % twa, "--tag=chart"] + gear + water_args + extra + ["--out=@OUT@/%s.csv" % label]))
    for gear_name, gear in GEAR.items():
        for wind in (12, 18, 24, 30):
            for twa in chosen["twas"]:
                for water, water_args in waters:
                    label = "gear_%s_%s_w%d_t%d" % (gear_name, water, wind, twa)
                    lines.append(label + " " + " ".join(COMMON + ["--wind=%d" % wind, "--twa=%d" % twa, "--tag=gear"] + gear + water_args + extra + ["--out=@OUT@/%s.csv" % label]))
    return lines


def read_run(folder):
    """label -> the case's numbers."""
    cases = {}
    for path in sorted(glob.glob(os.path.join(folder, "*.csv"))):
        label = os.path.basename(path)[:-4]
        match = re.match(r"(chart|gear)_([a-z0-9]+)_(flat|sea\d+)_w(\d+)_t(\d+)$", label)
        if not match:
            continue
        with open(path, encoding="utf-8") as f:
            rows = list(csv.DictReader(f))
        own = [r for r in rows if r["level"] == "own"]
        sweep = [r for r in rows if r["level"] != "own"]
        case = {"kind": match.group(1), "gear": match.group(2), "water": "flat" if match.group(3) == "flat" else "sea",
                "wind": int(match.group(4)), "twa": int(match.group(5)), "ok": False, "ownfall": False, "held": False,
                "nan": any(r.get("nan") == "1" for r in rows)}
        if not own or own[0]["fell"] == "1" or own[0].get("nan") == "1":
            case["ownfall"] = True
            cases[label] = case
            continue
        o = own[0]
        case.update(ok=True, speed=float(o["speed"]), wet=float(o["wet_len"]), pitch=float(o["pitch"]), p_sd=float(o["pitch_sd"]),
                    push=float(o["x_push"]))
        last_speed = case["speed"]
        steps = faster = 0
        min_pitch = case["pitch"]
        fell = False
        for r in sweep:
            if r["fell"] == "1" or r.get("nan") == "1":
                fell = True
                break
            steps += 1
            faster += 1 if float(r["speed"]) > last_speed else 0
            last_speed = float(r["speed"])
            min_pitch = min(min_pitch, float(r["pitch"]))
        case.update(held=not fell, steps=steps, faster=faster, min_pitch=min_pitch)
        cases[label] = case
    return cases


def mean(values):
    return sum(values) / len(values) if values else float("nan")


def group_rows(cases):
    groups = defaultdict(list)
    for case in cases.values():
        planing_wind = "12 kt" if case["wind"] == 12 else "18+ kt"
        key = ("chart", case["water"], "") if case["kind"] == "chart" else ("gear", case["water"], planing_wind)
        groups[key].append(case)
    return groups


def table(folder, baseline=None):
    cases = read_run(folder)
    base = read_run(baseline) if baseline else {}
    print("%-6s %-5s %-7s %4s %7s %5s %4s | %5s %6s %6s %5s %7s %7s%s" % (
        "set", "water", "wind", "n", "ownfall", "held", "nan", "wet", "speed", "pitch", "p_sd", "faster", "minpit",
        "   | baseline: held  wet  speed" if base else ""))
    base_groups = group_rows(base) if base else {}
    for key, group in sorted(group_rows(cases).items()):
        ok = [c for c in group if c["ok"]]
        steps = sum(c["steps"] for c in ok)
        line = "%-6s %-5s %-7s %4d %7d %5d %4d | %5.2f %6.2f %6.2f %5.2f %6.0f%% %7.2f" % (
            key[0], key[1], key[2], len(group), sum(c["ownfall"] for c in group), sum(c["held"] for c in group),
            sum(c["nan"] for c in group), mean([c["wet"] for c in ok]), mean([c["speed"] for c in ok]),
            mean([c["pitch"] for c in ok]), mean([c["p_sd"] for c in ok]),
            100.0 * sum(c["faster"] for c in ok) / steps if steps else float("nan"), mean([c["min_pitch"] for c in ok]))
        if key in base_groups:
            b_ok = [c for c in base_groups[key] if c["ok"]]
            line += "   | %14d %5.2f %6.2f" % (sum(c["held"] for c in base_groups[key]), mean([c["wet"] for c in b_ok]), mean([c["speed"] for c in b_ok]))
        print(line)
    print("%d cases in %s" % (len(cases), folder))


def compare(folder, finer):
    """Row 1: the own-sheet state at this step against a finer one, case by case (only cases that sail in both)."""
    a = read_run(folder)
    b = read_run(finer)
    worst = []
    differ = defaultdict(int)
    count = defaultdict(int)
    for label in sorted(a):
        if label not in b:
            continue
        key = (a[label]["kind"], a[label]["water"])
        count[key] += 1
        if a[label]["ok"] != b[label]["ok"] or a[label]["held"] != b[label]["held"]:
            differ[key] += 1
        if not (a[label]["ok"] and b[label]["ok"]):
            continue
        d_speed = abs(a[label]["speed"] - b[label]["speed"]) / max(b[label]["speed"], 0.1)
        d_wet = abs(a[label]["wet"] - b[label]["wet"]) / max(b[label]["wet"], 0.1)
        worst.append((max(d_speed, d_wet), label, a[label], b[label]))
    print("Outcome (own fall or held full sheet) differs between the two steps:")
    for key in sorted(count):
        print("  %-6s %-5s %3d of %3d cases" % (key[0], key[1], differ[key], count[key]))
    flat = [w for w in worst if w[2]["water"] == "flat"]
    over = [w for w in flat if w[0] > 0.02]
    print("Flat water (the sea is chaotic: single runs differ whatever the step): %d of %d cases differ by more than 2 %% in speed or wet length" % (len(over), len(flat)))
    for diff, label, x, y in sorted(flat, key=lambda w: -w[0])[:12]:
        print("  %-32s %5.1f %%   speed %6.2f / %6.2f   wet %5.2f / %5.2f   p_sd %5.2f / %5.2f" % (
            label, 100.0 * diff, x["speed"], y["speed"], x["wet"], y["wet"], x["p_sd"], y["p_sd"]))


if __name__ == "__main__":
    if len(sys.argv) >= 3 and sys.argv[1] == "jobs":
        print("\n".join(job_lines(sys.argv[2], sys.argv[3:])))
    elif len(sys.argv) >= 3 and sys.argv[1] == "table":
        table(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else None)
    elif len(sys.argv) >= 4 and sys.argv[1] == "compare":
        compare(sys.argv[2], sys.argv[3])
    else:
        print(__doc__)
