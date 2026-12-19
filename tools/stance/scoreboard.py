#!/usr/bin/env python3
"""The stance plan's scoreboard (Documentation/reports/stance/PLAN.md, section 6, P0 step 5).

Plain Python, no installs. Run it as:   python -I tools/stance/scoreboard.py [options]

It runs, for every case of rule 5 (12, 18 and 24 kt; the autopilot, the player's controller and the fleet's (a board built and steered as RaceRunner builds the AI boards: a PlayerController with AiHands) -
controller hands-off; three gear sets), the stance probe (tools/graphics/stance_probe.gd --score=1: the median of
each number over 15 s to 40 s of sailing from rest, beam reach, starboard tack, open water, no gusts), and then
tools/push_check.sh (falls and speed made good in gusts, 18 and 24 kt). It writes one CSV and one Markdown table.

Options:
  --switches="<overrides>"  a candidate: every tool run gets them, e.g. --switches="--stance.player_rake_first=1
                            --sail.max_rake_deg=40" (a word without leading -- gets one)
  --jobs=12                 Godot processes at once (one per case, separate output; 12 is about 80 % of this PC's 16)
  --label=baseline          names the output folder .sim_output/stance/scoreboard_<label>/ and is in the table's title
  --out=<folder>            another output folder
  --winds=12,18,24          --controllers=autopilot,player,fleet        --gears=default,117_7.4,97_5.7
  --until=40 --from=15      the probe's window (s)
  --no-push                 skip the push_check rows
  --push-seconds=150        the push_check cases' length (its own default)
  --also-md=<file> --also-csv=<file>   copy the finished table (and CSV) there too (the baseline in git)
It prints how long the full run took.

The arm gap is defined in tools/graphics/stance_probe.gd (_arm_gap) and in Documentation/reports/stance/baseline.md.
Godot: $GODOT, or the 4.7.2 console build in the user's Programs folder.
"""
import concurrent.futures
import csv
import os
import shlex
import shutil
import subprocess
import sys
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
GAME = os.path.join(ROOT, "Game")
PROBE = os.path.join(ROOT, "tools", "graphics", "stance_probe.gd")
DEFAULT_GODOT = os.path.join(os.path.expanduser("~"), "AppData", "Local", "Programs", "Godot", "4.7.2-stable",
                             "Godot_v4.7.2-stable_win64_console.exe")

# The three gear sets of rule 5 (the ids the rake study used).
GEARS = {
    "default": [],
    "117_7.4": ["--gear_board=pj_new_sealand_slalom_117", "--gear_sail=nielstrots_slalom_7_4"],
    "97_5.7": ["--gear_board=pj_new_sealand_slalom_97", "--gear_sail=gg_sails_slalom_5_7"],
}

# (CSV column, table heading, format); the table shows these in this order after the case columns.
COLUMNS = [
    ("rake_deg", "rake", "%.1f"), ("sim_rake_deg", "rake sim", "%.1f"),
    ("lean_deg", "lean", "%.1f"), ("sim_rig_lean_deg", "lean sim", "%.1f"),
    ("boom_m", "boom m", "%.2f"),
    ("body_out_m", "body out m", "%.2f"), ("body_up_m", "body up m", "%.2f"),
    ("hang_deg", "hang deg", "%.0f"), ("p_hang_com_deg", "hang deg (square)", "%.0f"),
    ("shoulder_hand_m", "shoulder-hand m", "%.2f"), ("arm_gap_m", "arm gap m", "%+.2f"),
    ("lean_share", "lean share", "%.2f"), ("speed_kt", "speed kt", "%.1f"), ("wet_len_m", "wet len m", "%.2f"),
    ("heel_deg", "heel deg", "%.1f"),
    ("p_hand_over_eyes_m", "hands over eyes m", "%+.2f"),
    ("p_hands_over_eyes_deck_cm", "hands over eyes square to deck cm", "%+.0f"), ("p_hands_over_eyes_body_cm", "hands over eyes along trunk cm", "%+.0f"), ("p_arm_to_trunk_deg", "arm to trunk deg", "%.0f"),
    ("p_hands_over_shoulders_torso", "hands over shoulders (torso)", "%+.2f"),
    ("p_elbow_f", "elbow f", "%.0f"), ("p_elbow_b", "elbow b", "%.0f"),
    ("p_hips_up_leg", "hips up (leg)", "%.2f"), ("p_hips_out_leg", "hips out (leg)", "%.2f"), ("p_trunk", "trunk deg", "%.0f"),
    ("p_hip_f", "hip f", "%.0f"), ("p_hip_b", "hip b", "%.0f"), ("p_knee_f", "knee f", "%.0f"), ("p_knee_b", "knee b", "%.0f"),
    ("p_hang_com_deg_cam50", "hang cam50", "%.0f"), ("p_trunk_cam50", "trunk cam50", "%.0f"), ("p_hips_up_leg_cam50", "hips up cam50", "%.2f"), ("p_hips_out_leg_cam50", "hips out cam50", "%.2f"),
    ("hips_off_com_m", "hips off body m", "%.2f"), ("hooked", "hooked", "%.2f"),
]
# The videos' own camera angles (degrees off square toward the bow, windward side; Documentation/reports/stance/videos_stance.md,
# "The side frames' camera angle": lower bounds) and each rider's ranges from its table of targets ("Per rider"). The probe gives
# every number in a picture at that angle (--view_yaw, keys with _y<deg>); the game is compared with each video in ITS camera.
# (key, heading, low, high, format). Boom share = the boom's metres / 1.75 m. The hips' "out" appears twice: the probe's
# definition (both ankles' middle; the back ankle is an estimate in the video) and the videos' own (front ankle).
VIEW_KEYS = ["p_hang_com_deg", "p_trunk", "p_hip_f", "p_hip_b", "p_knee_f", "p_knee_b", "p_hips_up_leg", "p_hips_out_leg", "p_hips_out_front",
             "p_elbow_f", "p_elbow_b", "p_arm_to_trunk_deg", "p_hands_over_eyes_deck_cm", "p_hands_over_eyes_body_cm",
             "p_hands_over_shoulders_torso", "p_boom_share"]
VIDEOS = {
    "08": (40.0, [
        ("p_hang_com_deg", "hang (front ankle to the body's centre of mass, deg)", 62, 70, "%.0f"),
        ("p_trunk", "trunk (deg from the deck's normal)", 0, 12, "%.0f"),
        ("p_hip_f", "hip angle (front)", 83, 107, "%.0f"),
        ("p_knee_f", "front knee", 157, 166, "%.0f"),
        ("p_hips_up_leg", "hips up (leg)", 0.09, 0.25, "%.2f"),
        ("p_hips_out_leg", "hips out (leg), the probe's definition", 0.71, 0.76, "%.2f"),
        ("p_hips_out_front", "hips out (leg), from the front ankle", 0.95, 0.97, "%.2f"),
        ("p_elbow_f", "front elbow, picture angle", 167, 175, "%.0f"),
        ("p_arm_to_trunk_deg", "arm to trunk, picture angle", 98, 128, "%.0f"),
        ("p_hands_over_eyes_deck_cm", "hands over the eyes, square to the deck (cm)", 0, 19, "%+.0f"),
        ("p_hands_over_eyes_body_cm", "hands over the eyes, along the trunk (cm)", -10, 18, "%+.0f"),
        ("p_hands_over_shoulders_torso", "hands over the shoulders (torso)", 0.47, 0.81, "%+.2f"),
        ("p_boom_share", "boom as a share of the height", 0.81 / 1.75, 0.90 / 1.75, "%.2f"),
    ]),
    "05": (55.0, [
        ("p_hang_com_deg", "hang (front ankle to the body's centre of mass, deg)", 55, 62, "%.0f"),
        ("p_trunk", "trunk (deg from the deck's normal)", -4, 2, "%.0f"),
        ("p_hip_f", "hip angle (front)", 104, 107, "%.0f"),
        ("p_knee_f", "front knee", 167, 176, "%.0f"),
        ("p_hips_up_leg", "hips up (leg)", 0.22, 0.35, "%.2f"),
        ("p_hips_out_leg", "hips out (leg), the probe's definition", 0.76, 0.80, "%.2f"),
        ("p_hips_out_front", "hips out (leg), from the front ankle", 0.94, 0.97, "%.2f"),
        ("p_elbow_f", "front elbow, picture angle", 143, 165, "%.0f"),
        ("p_arm_to_trunk_deg", "arm to trunk, picture angle", 103, 117, "%.0f"),
        ("p_hands_over_eyes_deck_cm", "hands over the eyes, square to the deck (cm)", -5, 5, "%+.0f"),
        ("p_hands_over_eyes_body_cm", "hands over the eyes, along the trunk (cm)", -2, 16, "%+.0f"),
        ("p_hands_over_shoulders_torso", "hands over the shoulders (torso)", 0.17, 0.50, "%+.2f"),
        ("p_boom_share", "boom as a share of the height", 0.88 / 1.75, 0.95 / 1.75, "%.2f"),
    ]),
}


def yaw_key(key, yaw):
    return "%s_y%s" % (key, ("%.2f" % yaw).rstrip("0").rstrip("."))


PUSH_COLUMNS = [("falls", "falls"), ("made_good_ms", "speed made good m/s"), ("vmg_ms", "vmg m/s"),
                ("sailing_share", "sailing share"), ("speed_sailing_ms", "speed sailing m/s"), ("heel_leeward_max_deg", "heel lee max deg"),
                ("lean_mean", "lean mean")]


def parse_args(argv):
    opts = {"switches": "", "jobs": "12", "label": "run", "winds": "12,18,24", "controllers": "autopilot,player,fleet",
            "gears": ",".join(GEARS), "until": "40", "from": "15", "push-seconds": "", "no-push": "0",
            "out": "", "also-md": "", "also-csv": "", "view-yaw": ",".join(str(int(v[0])) for v in VIDEOS.values())}
    for arg in argv:
        if not arg.startswith("--"):
            sys.exit("unknown argument " + arg)
        key, _, value = arg[2:].partition("=")
        if key not in opts:
            sys.exit("unknown option --" + key)
        opts[key] = value if _ else "1"
    return opts


def switch_args(text):
    out = []
    for word in shlex.split(text):
        out.append(word if word.startswith("--") else "--" + word)
    return out


def run_probe(godot, case, switches, until, from_s, out_dir, view_yaw=""):
    wind, controller, gear = case
    args = [godot, "--headless", "--no-header", "--path", GAME, "-s", PROBE, "--",
            "--wind=%s" % wind, "--controller=%s" % controller, "--times=%s" % until, "--score=1", "--score_from=%s" % from_s]
    if view_yaw:
        args.append("--view_yaw=" + view_yaw)
    args += GEARS[gear] + switches
    name = "probe_%skt_%s_%s" % (wind, controller, gear)
    log = os.path.join(out_dir, name + ".log")
    proc = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", cwd=ROOT)
    with open(log, "w", encoding="utf-8") as f:
        f.write(proc.stdout)
    row = {"wind_kt": wind, "controller": controller, "gear": gear}
    for line in proc.stdout.splitlines():
        if line.startswith("SCORE "):
            for word in line.split()[1:]:
                k, _, v = word.partition("=")
                row[k] = float(v)
    errors = [l for l in proc.stdout.splitlines() if l.startswith(("SCRIPT ERROR", "ERROR"))]
    row["errors"] = len(errors)
    row["ok"] = "ticks" in row
    return row


def run_push(godot, switches, out_dir, seconds, winds_for_push="18,24"):
    bash = shutil.which("bash") or "C:/Program Files/Git/bin/bash.exe"
    run = os.path.basename(out_dir.rstrip("/\\"))
    cmd = [bash, os.path.join(ROOT, "tools", "push_check.sh"), "--jobs=2", "--run=" + run,
           "--winds=" + winds_for_push, "--twas=100,135"]
    if seconds:
        cmd.append("--seconds=" + seconds)
    cmd += switches
    env = dict(os.environ, GODOT=godot)
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", cwd=ROOT, env=env)
    with open(os.path.join(out_dir, "push_check.log"), "w", encoding="utf-8") as f:
        f.write(proc.stdout)
    path = os.path.join(ROOT, ".sim_output", "push", run, "results.csv")
    rows = []
    if os.path.exists(path):
        with open(path, newline="", encoding="utf-8") as f:
            rows = list(csv.DictReader(f))
        shutil.copyfile(path, os.path.join(out_dir, "push_check_results.csv"))
    return rows


def compare_blocks(rows):
    """One block per video: the game's default-gear numbers at 18 and 24 kt, for each controller, in the picture taken at that
    video's own camera angle, against that rider's ranges. Cell: the median, then in / out (by how much)."""
    out = []
    by = {(r["wind_kt"], r["controller"], r["gear"]): r for r in rows}
    cases = [(w, c) for w in ("18", "24") for c in ("player", "fleet", "autopilot")]
    cases = [(w, c) for w, c in cases if (w, c, "default") in by]
    for vid, (yaw, spec) in VIDEOS.items():
        if not cases or yaw_key("p_trunk", yaw) not in by[(cases[0][0], cases[0][1], "default")]:
            continue
        out += ["", "## Against video %s, in its camera (%g degrees off square toward the bow, windward side)" % (vid, yaw), "",
                "The game's median over t = 15 to 40 s, default gear, in a picture taken at the video's own angle (`--view_yaw=%g`), against video %s's own "
                "ranges (`videos_stance.md`, \"Per rider\"). Elbow and arm to trunk are PICTURE angles here, as in the videos. in / out(+- distance to the range)." % (yaw, vid), "",
                "| column | video %s | " % vid + " | ".join("%s kt %s" % (w, c) for w, c in cases) + " |", "|" + "|".join(["---"] * (len(cases) + 2)) + "|"]
        for key, head, lo, hi, fmt in spec:
            cells = []
            for w, c in cases:
                v = by[(w, c, "default")].get(yaw_key(key, yaw))
                if v is None:
                    cells.append("n/a")
                    continue
                if lo <= v <= hi:
                    verdict = "in"
                else:
                    verdict = "out " + (fmt % (v - hi if v > hi else v - lo)).replace("+", "+")
                    verdict = "out (%s)" % (fmt % (v - hi if v > hi else v - lo))
                cells.append("%s %s" % (fmt % v, verdict))
            out.append("| %s | %s to %s | %s |" % (head, fmt % lo, fmt % hi, " | ".join(cells)))
    return out


def main():
    opts = parse_args(sys.argv[1:])
    started = time.time()
    godot = os.environ.get("GODOT", DEFAULT_GODOT)
    if not os.path.exists(godot):
        sys.exit("Godot not found: set GODOT")
    switches = switch_args(opts["switches"])
    out_dir = opts["out"] or os.path.join(ROOT, ".sim_output", "stance", "scoreboard_" + opts["label"])
    os.makedirs(out_dir, exist_ok=True)
    cases = [(w, c, g) for g in opts["gears"].split(",") for w in opts["winds"].split(",") for c in opts["controllers"].split(",")]
    for _, _, g in cases:
        if g not in GEARS:
            sys.exit("unknown gear set " + g)
    push_rows = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=int(opts["jobs"]) + 2) as pool:
        push_future = None
        if opts["no-push"] != "1":
            # push_check's own two Godot processes run beside the probes: 12 probes + 2 = about 14, so the probes get
            # --jobs minus 2 slots below.
            push_future = pool.submit(run_push, godot, switches, out_dir, opts["push-seconds"])
        probe_slots = max(1, int(opts["jobs"]) - (2 if push_future else 0))
        with concurrent.futures.ThreadPoolExecutor(max_workers=probe_slots) as probes:
            futures = [probes.submit(run_probe, godot, c, switches, opts["until"], opts["from"], out_dir, opts["view-yaw"]) for c in cases]
            rows = [f.result() for f in futures]
        if push_future:
            push_rows = push_future.result()
    elapsed = time.time() - started

    # CSV
    yaws = [float(y) for y in opts["view-yaw"].split(",") if y]
    view_cols = [yaw_key(k, y) for y in yaws for k in VIEW_KEYS]
    keys = ["wind_kt", "controller", "gear"] + [k for k, _, _ in COLUMNS] + ["ticks", "errors", "ok"] + view_cols
    csv_path = os.path.join(out_dir, "scoreboard.csv")
    with open(csv_path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(keys)
        for r in rows:
            w.writerow([r.get(k, "") for k in keys])
        if push_rows:
            w.writerow([])
            w.writerow(["push_check"] + [k for k, _ in PUSH_COLUMNS] + ["wind_kt", "twa_deg"])
            for r in push_rows:
                w.writerow(["push_check"] + [r.get(k, "") for k, _ in PUSH_COLUMNS] + [r.get("wind_kt", ""), r.get("twa_deg", "")])

    # Markdown
    md = ["# Stance scoreboard: %s" % opts["label"], "",
          "Switches: `%s`" % (opts["switches"] or "none (everything off)"), "",
          "Command: `python -I tools/stance/scoreboard.py %s`" % " ".join(shlex.quote(a) for a in sys.argv[1:]), "",
          "Probe cases: median over t = %s s to %s s from rest, beam reach, starboard tack, open water, no gusts; "
          "`sim` columns are the physics' own numbers, the others as drawn / in the side picture "
          "(tools/graphics/stance_probe.gd --score=1). Full run took %.0f s." % (opts["from"], opts["until"], elapsed), ""]
    head = ["gear", "kt", "controller"] + [h for _, h, _ in COLUMNS]
    md.append("| " + " | ".join(head) + " |")
    md.append("|" + "|".join(["---"] * len(head)) + "|")
    for r in rows:
        cells = [r["gear"], r["wind_kt"], r["controller"]]
        for k, _, fmt in COLUMNS:
            cells.append(fmt % r[k] if k in r else "FAILED")
        md.append("| " + " | ".join(cells) + " |")
    md += compare_blocks(rows)
    bad = [r for r in rows if not r["ok"] or r["errors"]]
    if bad:
        md += ["", "**Cases with a failed run or engine errors:** " + ", ".join("%s kt %s %s (%d errors)" % (r["wind_kt"], r["controller"], r["gear"], r["errors"]) for r in bad)]
    if push_rows:
        md += ["", "## push_check (the player's beginner controller with auto-sheet, open water with waves, gusts on, TWA 100 and 135, 150 s each)", "",
               "| kt | TWA | " + " | ".join(h for _, h in PUSH_COLUMNS) + " |", "|" + "|".join(["---"] * (len(PUSH_COLUMNS) + 2)) + "|"]
        for r in push_rows:
            md.append("| %s | %s | " % (r.get("wind_kt", ""), r.get("twa_deg", "")) + " | ".join(r.get(k, "") for k, _ in PUSH_COLUMNS) + " |")
    elif opts["no-push"] != "1":
        md += ["", "push_check gave no rows (see push_check.log)."]
    md += ["", "Arm gap = |shoulders - hands| - 0.62 m reach; shoulders on the line from the feet through the physics' body point at 0.818 x 1.75 m "
           "(Drillis and Contini 1966); hands = the physics' grip + the game's windward_arm_offset() of the wishbone (0.285 m out). Positive: further than the arms reach. "
           "The columns compared with the videos are the ones without cam50: the side picture is square to the board (orthographic along its sideways "
           "axis), elbows and arm to trunk are true 3D angles; the cam50 columns are the old camera 50 degrees off the bow, kept for reference. See baseline.md.", ""]
    md_path = os.path.join(out_dir, "scoreboard.md")
    with open(md_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(md))
    for key, src in (("also-md", md_path), ("also-csv", csv_path)):
        if opts[key]:
            shutil.copyfile(src, opts[key])
    print("scoreboard: %d probe cases + %d push_check rows in %.0f s (%.1f min); %s, %s" % (len(rows), len(push_rows), elapsed, elapsed / 60.0, csv_path, md_path))
    if bad:
        print("FAILED/ERRORS:", [(r["wind_kt"], r["controller"], r["gear"], r["errors"]) for r in bad])
        sys.exit(1)


if __name__ == "__main__":
    main()
