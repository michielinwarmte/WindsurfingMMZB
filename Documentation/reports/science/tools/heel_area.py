# The friction area as the game counts it against the rolled-plate trapezoid (NACA TN 4187 eq. 2,
# the same formula HullModel._rolled_plate_lambda uses for the lift option), from reach-check CSVs.
import csv, math, statistics, sys
for path in sys.argv[1:]:
    rows = list(csv.DictReader(open(path, encoding="utf-8")))
    t_end = float(rows[-1]["time_s"])
    last = [r for r in rows if float(r["time_s"]) >= t_end - 15.0]
    counted, trapezoid, friction, corrected, speeds, heels, trims, lengths = [], [], [], [], [], [], [], []
    for r in last:
        length = float(r["wetted_length_m"]); area = float(r["friction_area_m2"])
        if length < 0.05 or area <= 0.0:
            continue
        beam = area / length          # close to the mean outline width (the vee's dry part is small)
        heel = abs(math.radians(float(r["heel_deg"])))
        trim = max(math.radians(float(r["pitch_deg"])), math.radians(1.0))
        dry = 2.0 * beam * math.tan(heel) / (math.pi * math.tan(trim))
        mean_length = length - 0.5 * dry if dry < length else 0.5 * length * length / dry
        counted.append(area); trapezoid.append(mean_length * beam)
        friction.append(float(r["hull_friction_n"])); corrected.append(float(r["hull_friction_n"]) * mean_length / length)
        speeds.append(float(r["speed_ms"])); heels.append(float(r["heel_deg"])); trims.append(float(r["pitch_deg"])); lengths.append(length)
    m = statistics.fmean
    print(f"{path.split('/')[-2] + '/' + path.split('/')[-1]:28s} {m(speeds)/0.514444:5.1f} kn  heel {m(heels):5.1f}  pitch {m(trims):4.1f}  wet L {m(lengths):4.2f} | area counted {m(counted):5.3f} m2, trapezoid {m(trapezoid):5.3f} ({100*m(trapezoid)/m(counted):3.0f} %) | friction {m(friction):5.1f} N -> {m(corrected):5.1f} N")
