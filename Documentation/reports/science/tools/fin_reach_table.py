"""The game's fin on the standard reaches, from the reach check's traces.

    tools/reach_check.sh --csv=1 [--fin.end_plate_factor=1.5]
    python -I Documentation/reports/science/tools/fin_reach_table.py <folder with reach_<wind>_<twa>.csv> [more folders]

One line per case: the means over t >= 25 s of the speed, the fin's slip, lift, drag, its lift
and drag coefficients (from the lift, the speed and the fin's area, 0.0365 m2, sea water as the
game has it), the fin's share of the drive (on a steady reach the drive is the total resistance)
and the tip's bend. Used by fin.md (science plan, Phase 5).
"""
import csv
import glob
import os
import sys

AREA_M2 = 0.0365
RHO = 1025.0
FROM_S = 25.0


def mean(rows, name):
    values = [float(r[name]) for r in rows if r.get(name) not in (None, "")]
    return sum(values) / len(values) if values else float("nan")


def table(folder):
    print("folder: %s" % os.path.basename(os.path.normpath(folder)))
    print("wind twa  speed_kn  slip_deg  lift_N  drag_N  CL     CD      L/D   drive_N  fin_share_%  hull_N  bend_tip_deg  tilt_deg  up_N")
    names = sorted(glob.glob(os.path.join(folder, "reach_*_*.csv")), key=lambda n: [int(x) for x in os.path.basename(n)[6:-4].split("_")])
    for name in names:
        wind, twa = os.path.basename(name)[6:-4].split("_")
        with open(name, newline="") as handle:
            rows = [r for r in csv.DictReader(handle) if float(r["time_s"]) >= FROM_S]
        speed = mean(rows, "speed_ms")
        lift = mean(rows, "fin_lift_n")
        drag = mean(rows, "fin_drag_n")
        drive = mean(rows, "drive_n")
        q_area = 0.5 * RHO * speed * speed * AREA_M2
        print("%4s %3s  %7.1f  %8.2f  %6.0f  %6.1f  %5.3f  %6.4f  %4.1f  %7.0f  %10.1f  %6.0f  %11.2f  %8.2f  %4.0f" % (
            wind, twa, speed / 0.5144, mean(rows, "fin_slip_deg"), lift, drag, lift / q_area, drag / q_area,
            lift / drag if drag > 0.0 else float("nan"), drive, 100.0 * drag / drive if drive > 0.0 else float("nan"),
            mean(rows, "hull_resistance_n"), mean(rows, "fin_bend_tip_deg"), mean(rows, "fin_tilt_deg"), mean(rows, "fin_up_n")))
    print()


if __name__ == "__main__":
    for folder in sys.argv[1:]:
        table(folder)
