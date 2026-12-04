"""Job lists at a fine time step (12 substeps), the lead's checks of 4 December 2026.
  tech:  the rider's nose-up technique swept: the trim aimed for (2, 3, 4 deg) x the front foot's held pull
         (150, 250, 350, 450 N; Max confirmed 150-250 N held, about 400 N briefly), flat water.
  chart: Max's gear chart (the night's block 9 real-world test: on his gear at its wind a real sailor holds the sail
         fully sheeted) for the game as it is at 3 and 12 substeps, and two rider settings at 12 substeps.
    python tools/tail_fix/make_tech_jobs.py <tools/fin_tail folder> tech|chart
"""
import sys
sys.path.insert(0, sys.argv[1])
import make_jobs as mj

def stance(aim, pull):
    return ["--sailor.running_trim_deg=%g" % aim, "--sailor.running_trim_fast_deg=%g" % aim, "--sailor.front_foot_pull_held_n=%d" % pull]

if sys.argv[2] == "tech":
    gear = {"default": [], "mid": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
            "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"]}
    cases = [("default", 18), ("mid", 18), ("mid", 22), ("race", 24), ("race", 28)]
    for aim in (2, 3, 4):
        for pull in (150, 250, 350, 450):
            for g, wind in cases:
                label = "tech_a%d_p%d_%s_w%d" % (aim, pull, g, wind)
                args = ["--mode=autopilot", "--wind=%d" % wind, "--twa=100", "--water=flat", "--settle=45", "--measure=15",
                        "--steps=4", "--hold=10", "--sim.substeps=12", "--tag=a%d_p%d" % (aim, pull)] + gear[g] + stance(aim, pull)
                print(label + " " + " ".join(args) + " --out=@OUT@/%s.csv" % label)
else:
    arms = {"chartbase_s03": ["--sim.substeps=3"], "chartbase_s12": ["--sim.substeps=12"],
            "chartride_s12": ["--sim.substeps=12"] + stance(4, 450), "chartmid_s12": ["--sim.substeps=12"] + stance(3, 250)}
    for name, extra in arms.items():
        for line in mj.chart_lines(name, extra):
            print(line)
