"""Job list: is the bounce at 3 substeps the feet's roll damper overshooting? (4 December 2026)
Riding on the tail (aim 4, front foot 450 N), flat water, beam reach: the feet's roll damping (600 N m s/rad in the
game) lowered at 3 substeps, and raised at 12 substeps (4 times the damping at a quarter of the step is the same
damping-times-step). If the hypothesis holds, 3 substeps turns steady as the damping falls and 12 substeps turns
unsteady as it rises. Also the roll stiffness (1500 N m/rad) for comparison.
    python tools/tail_fix/make_roll_jobs.py > jobs.txt
"""
ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
gear = {"default": [], "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"]}
cases = [("default", 18), ("mid", 18), ("mid", 24)]
arms = []
for damping in (600, 400, 300, 200, 150, 75, 0):
    arms.append(("s03_d%04d" % damping, 3, ["--sailor.feet_roll_damping_nms_per_rad=%d" % damping]))
for damping in (600, 1200, 2400, 4800):
    arms.append(("s12_d%04d" % damping, 12, ["--sailor.feet_roll_damping_nms_per_rad=%d" % damping]))
for stiffness in (750, 375):
    arms.append(("s03_k%04d" % stiffness, 3, ["--sailor.feet_roll_stiffness_nm_per_rad=%d" % stiffness]))
for name, sub, extra in arms:
    for g, wind in cases:
        label = "roll_%s_%s_w%d" % (name, g, wind)
        args = ["--mode=autopilot", "--wind=%d" % wind, "--twa=100", "--water=flat", "--settle=45", "--measure=15", "--steps=1",
                "--hold=1", "--sim.substeps=%d" % sub, "--tag=" + name] + gear[g] + ride + extra
        print(label + " " + " ".join(args) + " --out=@OUT@/%s.csv" % label)
