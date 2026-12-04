"""Job list: does the physics give the same answer as the time step gets finer? (the tail fix, 4 December 2026)

    python tools/tail_fix/make_conv_jobs.py [--substeps=2,3,4,6,8,12,16,24] [--sea=1] [probe options ...] > jobs.txt
    python -I tools/tail_fix/conv_table.py <run folder> [flat|sea]

Two riders: the game as it is (base) and riding on the tail (ride: trim aim 4 degrees, front foot 450 N), on five
gear and wind cases, flat water (and with --sea=1 two starts in the open sea at 3, 8 and 16 substeps); each case then
sweeps the sheet to fully in (4 steps). Extra probe options (for example --sim.implicit_damping=1) go to every job.
"""
import sys

substeps = (2, 3, 4, 6, 8, 12, 16, 24)
sea = False
extra = []
for arg in sys.argv[1:]:
    if arg.startswith("--substeps="):
        substeps = tuple(int(x) for x in arg.split("=", 1)[1].split(","))
    elif arg == "--sea=1":
        sea = True
    else:
        extra.append(arg)
ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
arms = {"base": [], "ride": ride}
gear = {"default": [], "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
        "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"]}
cases = [("default", 18), ("default", 24), ("mid", 18), ("mid", 24), ("race", 24)]
waters = [("flat", ["--water=flat"])]
if sea:
    waters += [("sea0", ["--water=sea", "--wave_time_s=0"]), ("sea37", ["--water=sea", "--wave_time_s=37"])]
for sub in substeps:
    for name, stance in arms.items():
        for g, wind in cases:
            for wname, wargs in waters:
                if wname != "flat" and sub not in (3, 8, 16):
                    continue
                label = "%s_s%02d_%s_w%d_%s" % (name, sub, g, wind, wname)
                args = ["--mode=autopilot", "--wind=%d" % wind, "--twa=100", "--settle=45", "--measure=15", "--steps=4",
                        "--hold=10", "--sim.substeps=%d" % sub, "--tag=%s_s%02d" % (name, sub)] + wargs + gear[g] + stance + extra
                print(label + " " + " ".join(args) + " --out=@OUT@/%s.csv" % label)
