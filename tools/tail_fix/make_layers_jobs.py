"""Max's chart with the three layers together, a first look (4 December 2026): 12 substeps; the night's sail change
(no give-back near full sheet: twist_peak_share 1.0, candidate B's sail, the fin left as it is); the front foot at
150 N (today), 250 N and 350 N with the trim aim at 3 degrees.
    python tools/tail_fix/make_layers_jobs.py <tools/fin_tail folder>
"""
import sys
sys.path.insert(0, sys.argv[1])
import make_jobs as mj
sail_b = ["--sail.twist_peak_share=1.0"]
fine = ["--sim.substeps=12"]
def stance(aim, pull):
    return ["--sailor.running_trim_deg=%g" % aim, "--sailor.running_trim_fast_deg=%g" % aim, "--sailor.front_foot_pull_held_n=%d" % pull]
arms = {"chartsailb_s12": fine + sail_b, "chartmidsailb_s12": fine + sail_b + stance(3, 250), "chartstrongsailb_s12": fine + sail_b + stance(3, 350)}
for name, extra in arms.items():
    for line in mj.chart_lines(name, extra):
        print(line)
