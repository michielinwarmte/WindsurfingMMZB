"""Job list: the yardstick's cases that still differ between 3 and 12 substeps with the new calculation, scanned over
the step (4 December 2026): systematic (the answer moves steadily with the step) or a coin toss at a fork (a start that
either gets its nose out or ploughs)?
    python tools/tail_fix/make_scan_jobs.py [probe options ...] > jobs.txt
"""
import sys
extra = sys.argv[1:]
mid = ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"]
race = ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"]
c25 = ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_6_7", "--gear_fin=m_fins_slalom_34"]
cases = {"mid_w30_t110": (30, 110, mid), "default_w30_t110": (30, 110, []), "race_w24_t90": (24, 90, race),
         "c25_w25_t90": (25, 90, c25), "race_w30_t90": (30, 90, race), "default_w24_t110": (24, 110, [])}
for name, (wind, twa, gear) in cases.items():
    for sub in (3, 4, 5, 6, 8, 12, 16, 24):
        label = "scan_%s_s%02d" % (name, sub)
        args = ["--mode=autopilot", "--water=flat", "--wind=%d" % wind, "--twa=%d" % twa, "--settle=25", "--measure=5", "--steps=1", "--hold=1",
                "--sim.substeps=%d" % sub, "--tag=s%02d" % sub] + gear + extra
        print(label + " " + " ".join(args) + " --out=@OUT@/%s.csv" % label)
