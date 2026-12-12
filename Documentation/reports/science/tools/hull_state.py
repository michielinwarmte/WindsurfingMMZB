# The hull's state in the game's own sailing: means over the last 15 s of a reach-check CSV.
import csv, sys, statistics
for path in sys.argv[1:]:
    rows = list(csv.DictReader(open(path, encoding="utf-8")))
    t_end = float(rows[-1]["time_s"]) if "time_s" in rows[-1] else None
    last = [r for r in rows if t_end is None or float(r["time_s"]) >= t_end - 15.0]
    def m(k):
        return statistics.fmean(float(r[k]) for r in last)
    L = 2.28
    cop_from_tail = 0.5 * L - m("planing_cop_z_m")
    print(f"{path.split('/')[-1]:22s} speed {m('speed_ms')/0.514444:5.1f} kn | pitch {m('pitch_deg'):5.2f} trim {m('trim_deg'):5.2f} | wet L {m('wetted_length_m'):4.2f} aft {m('wetted_aft_m'):4.2f} A {m('friction_area_m2'):5.3f} | "
          f"lift {m('planing_lift_n'):5.0f} buoy {m('buoyancy_n'):4.0f} | resistance {m('hull_resistance_n'):5.1f} friction {m('hull_friction_n'):5.1f} wave {m('hull_residuary_n'):4.1f} | push at {cop_from_tail:4.2f} m from the tail")
