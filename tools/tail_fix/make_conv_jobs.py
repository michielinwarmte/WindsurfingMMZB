"""Job list: does the physics converge as the time step gets finer? (lead's check, 4 Dec 2026)
Arms: the game as it is (base) and riding on the tail (ride), at 2..24 substeps per 1/60 s tick; flat water and the sea;
each case then sweeps the sheet to fully in (4 steps), as the night's probe did."""
ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
arms = {"base": [], "ride": ride}
gear = {"default": [], "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
        "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"]}
cases = [("default", 18), ("default", 24), ("mid", 18), ("mid", 24), ("race", 24)]
waters = [("flat", ["--water=flat"]), ("sea0", ["--water=sea", "--wave_time_s=0"]), ("sea37", ["--water=sea", "--wave_time_s=37"])]
for sub in (2, 3, 4, 6, 8, 12, 16, 24):
    for name, extra in arms.items():
        for g, wind in cases:
            for wname, wargs in waters:
                if wname != "flat" and sub not in (3, 8, 16):
                    continue
                label = "%s_s%02d_%s_w%d_%s" % (name, sub, g, wind, wname)
                args = ["--mode=autopilot", "--wind=%d" % wind, "--twa=100", "--settle=45", "--measure=15", "--steps=4",
                        "--hold=10", "--sim.substeps=%d" % sub, "--tag=%s_s%02d" % (name, sub)] + wargs + gear[g] + extra
                print(label + " " + " ".join(args) + " --out=@OUT@/%s.csv" % label)
