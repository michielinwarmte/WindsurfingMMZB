import csv, sys, statistics
for path in sys.argv[1:]:
    rows = list(csv.DictReader(open(path, encoding="utf-8")))
    print(path)
    for t0 in range(0, 40, 4):
        w = [r for r in rows if t0 <= float(r["time_s"]) < t0 + 4]
        if not w: continue
        m = lambda k: statistics.fmean(float(r[k]) for r in w)
        print(f"  t {t0:2d}-{t0+4:2d}: {m('speed_ms')/0.514444:5.1f} kn heel {m('heel_deg'):5.2f} pitch {m('pitch_deg'):5.2f} wetL {m('wetted_length_m'):4.2f} area {m('friction_area_m2'):5.3f} fric {m('hull_friction_n'):6.1f}")
