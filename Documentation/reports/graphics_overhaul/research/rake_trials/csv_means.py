import csv, sys, statistics as st
cols = ["speed_ms","rake","rig_lean_deg","rig_tilt","lean","back_foot_push","back_foot_yaw_nm","sheet","heel_deg","wetted_length_m","yaw_fin_nm","yaw_rig_nm","yaw_sailor_nm","yaw_water_nm"]
for path in sys.argv[1:]:
    rows = list(csv.DictReader(open(path)))
    t_end = float(rows[-1]["time_s"])
    win = [r for r in rows if float(r["time_s"]) >= t_end - 15.0]
    out = {c: st.mean(float(r[c]) for r in win) for c in cols}
    print(path.split("/")[-2] + "/" + path.split("/")[-1], " ".join("%s=%.3f" % (c, v) for c, v in out.items()), "rake_deg=%.2f" % (out["rake"] * 25.0))
