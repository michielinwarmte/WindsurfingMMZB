"""The falls of a suite run by kind and by the board's highest pitch in the 2 s before (NEXT_PLAN.md step 3e).

Reads the FALL_DETAIL lines (Game/dev/fall_log.gd's HEADER) in <suite run>/logs/*.log and counts the falls by kind
and by pitch_max2 (the highest pitch, bow up, in the 2 s before the fall): under 12 degrees, 12 to 25, over 25 (a
board standing up on its tail). Also the board's speed at the fall.

    python -I fall_pitch_before.py .sim_output/suite/<run> [<run2> ...]
"""
import collections
import glob
import os
import statistics
import sys

HEADER = ("harness,case,clock,wind,kind,time_s,lee_fall_heel_deg,lee_board_heel_deg,windward_tip_deg,deliberate_deg,"
          "pull_n,pull_share,side_n,hand_roll_nm,tip_share,tipping_s,feet_excess_nm,feet_pitch_excess_nm,pitch_deg,"
          "pitch_rate_dps,sheet,alpha_deg,speed_kt,twa_deg,tws_sail_kt,support_share,yaw_rate_dps,lean,lee_max2,tip_max2,"
          "tip_share_max2,pitch_min2,pitch_max2,support_min2,air_share2,sheet_m2,sheet_m1,sheet_m05,side_max2,"
          "pull_share_max2,yaw_abs_max2,lee_over15_s,windward_over19_s").split(",")
KIND = HEADER.index("kind")
PITCH_MAX2 = HEADER.index("pitch_max2")
SPEED = HEADER.index("speed_kt")


def band(pitch_deg: float) -> str:
    if pitch_deg > 25.0:
        return "over 25"
    if pitch_deg >= 12.0:
        return "12 to 25"
    return "under 12"


def read(run: str) -> list:
    falls = []
    for path in sorted(glob.glob(os.path.join(run, "logs", "*.log"))):
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                if not line.startswith("FALL_DETAIL,"):
                    continue
                cells = line.rstrip("\n").split(",")[1:]
                if len(cells) <= PITCH_MAX2:
                    continue
                falls.append((cells[KIND], float(cells[PITCH_MAX2]), float(cells[SPEED])))
    return falls


def main() -> None:
    for run in sys.argv[1:]:
        falls = read(run)
        kinds = collections.Counter(kind for kind, _, _ in falls)
        bands = collections.Counter((kind, band(pitch)) for kind, pitch, _ in falls)
        print(f"{run}: {len(falls)} falls, {dict(kinds)}")
        for kind in sorted(kinds):
            line = ", ".join(f"{name} {bands[(kind, name)]}" for name in ("under 12", "12 to 25", "over 25"))
            speeds = [speed for k, _, speed in falls if k == kind]
            print(f"  {kind}: pitch in the 2 s before: {line}; speed at the fall median {statistics.median(speeds):.1f} kt")


if __name__ == "__main__":
    main()
