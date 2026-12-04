"""Job list: what makes the board bounce when it rides short on its tail (lead's quick look, 4 Dec 2026)."""
import sys
ride = ["--sailor.running_trim_deg=4", "--sailor.running_trim_fast_deg=4", "--sailor.front_foot_pull_held_n=450"]
arms = {
    "base": [],
    "ride": ride,
    "ride_finstiff": ride + ["--fin.bends=0"],
    "ride_legs04": ride + ["--sailor.leg_natural_frequency_hz=0.4"],
    "ride_legs20": ride + ["--sailor.leg_natural_frequency_hz=2.0"],
    "ride_legs40": ride + ["--sailor.leg_natural_frequency_hz=4.0"],
    "ride_damp03": ride + ["--sailor.leg_damping_ratio=0.3"],
    "ride_damp20": ride + ["--sailor.leg_damping_ratio=2.0"],
    "ride_noreflex": ride + ["--sailor.pitch_reflex_m_per_rad_s=0"],
    "ride_reflex2": ride + ["--sailor.pitch_reflex_m_per_rad_s=2.0"],
    "ride_noreact": ride + ["--sailor.front_foot_react_dps=0"],
    "ride_root1": ride + ["--board.spray_root_factor_max=1"],
    "ride_noair": ride + ["--board.air_lift=0"],
    "ride_nolaunch": ride + ["--sailor.launch_carry_share=0"],
    "ride_nobounce": ride + ["--sailor.bounce_tolerance_dps=100"],
    "ride_sub8": ride + ["--sim.substeps=8"],
    "ride_stiff_noreflex": ride + ["--fin.bends=0", "--sailor.pitch_reflex_m_per_rad_s=0"],
    "ride_stiff_legs20": ride + ["--fin.bends=0", "--sailor.leg_natural_frequency_hz=2.0"],
}
gear = {"default": [], "race": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"]}
cases = [("default", 18), ("default", 24), ("race", 24), ("race", 30)]
for name, extra in arms.items():
    for g, wind in cases:
        label = "%s_%s_w%d" % (name, g, wind)
        args = ["--mode=autopilot", "--wind=%d" % wind, "--twa=100", "--water=flat", "--settle=60", "--measure=20",
                "--steps=1", "--hold=1", "--tag=" + name] + gear[g] + extra + ["--out=@OUT@/%s.csv" % label]
        print(label + " " + " ".join(args))
