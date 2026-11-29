#!/usr/bin/env python3
"""The Sotavento suite (Max, 28 November 2026: "do the ai training on sotavento with 8 ai's and the waves";
"no one trick pony's!!!"): event heats of eight AI sailors on the spot's sea, every run in its own conditions.

    python -I tools/heads/sota_suite.py --run=<name> --count=40 [--seed=1] [--set=tune|holdout]
        [--arms="base=;wide=--skipper.some_switch=1"] [--jobs=12] [--cpu_mask=0x55FF] [--heats=2]
        [--project=<a frozen copy>/Game] [--summary]

Each run (job) is one game, headless, on the full sailing scene (the TV director and the commentary
without the voice, as the live week), sailing --heats heats of the event week in a row with the same
skipper objects (the second heat is the game's R: change_skippers() and restart()). What a job draws
(the same for every arm, so the arms are paired job by job):
  wind        20 to 30 kt (Max, 28 November 2026: "20-30 knots for now 1-1,4 waves. high tide only")
              from the spot's 025 deg turned up to 20 deg either way (the waves grow with it)
  gusts       on in half the runs (intensity 0.1 to 0.3); shifts on in a third (up to 5 to 15 deg)
  sea         the spot's waves times 1.0 to 1.4 (--lake_wave_scale)
  tide        high water only: 0.9 to 1.25 m above mean sea level (mean high water about 0.86, springs 1.25;
              the spot's own 1.1)
  countdown   60, 90, 120 or 180 s (the live week's 60 twice as often)
  sailors     the heat of round 1 the week starts at (--event_skip 0 to 15): another eight each time
  dice        the race's --seed (start spots, the skippers' day)
The tune and the hold-out sets draw from different streams; a switch counts only when it wins on both
and the lake's random suite is no worse with it (Documentation/AI_TRAINING_METHOD.md).

Per arm the results are in .sim_output/sota/<run>/<arm>/ (a log and a results line per job); the
summary at the end (and with --summary alone) compares every arm with the first, job by job.
"""
import json
import os
import random
import statistics
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from math import comb

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = "C:/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"
SAILORS = "persona:mara,persona:hana,persona:kofi,persona:liv,persona:noor,persona:tobias,persona:lena,persona:sven"
JOB_LIMIT_S = 2400
# A board "lost a mark" when one of its legs took this much longer than the heat's middle board's.
LOST_LEG_S = 30.0


def options():
    opts = {"run": "", "count": "40", "seed": "1", "set": "tune", "arms": "base=", "jobs": "12",
            "cpu_mask": "0x55FF", "heats": "2", "project": os.path.join(REPO, "Game"), "summary": ""}
    for arg in sys.argv[1:]:
        key, _, value = arg.lstrip("-").partition("=")
        opts[key] = value if value else "1"
    arms = []
    for part in opts["arms"].split(";"):
        name, _, extra = part.partition("=")
        arms.append((name.strip(), extra.split()))
    return opts, arms


def draw(set_name, seed, index):
    """One job's conditions (the same for every arm)."""
    rng = random.Random("%s-%s-%d" % (set_name, seed, index))
    c = {"wind_kt": round(rng.uniform(20.0, 30.0), 1), "wind_from": round(25.0 + rng.uniform(-20.0, 20.0)) % 360,
         "gusts": rng.random() < 0.5, "gust_intensity": round(rng.uniform(0.1, 0.3), 2),
         "shifts": rng.random() < 1.0 / 3.0, "max_shift_deg": round(rng.uniform(5.0, 15.0)),
         "wave_scale": round(rng.uniform(1.0, 1.4), 2), "water_level": round(rng.uniform(0.9, 1.25), 2),
         "countdown": rng.choice([60, 60, 90, 120, 180]), "skip": rng.randint(0, 15),
         "dice": rng.randint(1, 999999)}
    return c


def settings_file(base_cfg, path, c):
    """The live week's settings with this job's gusts and shifts."""
    lines = []
    for line in open(base_cfg, encoding="utf-8").read().splitlines():
        key = line.split("=")[0]
        if key == "gusts_enabled":
            line = "gusts_enabled=%s" % ("true" if c["gusts"] else "false")
        elif key == "gust_intensity":
            line = "gust_intensity=%s" % c["gust_intensity"]
        elif key == "shifts_enabled":
            line = "shifts_enabled=%s" % ("true" if c["shifts"] else "false")
        elif key == "max_shift_deg":
            line = "max_shift_deg=%s.0" % c["max_shift_deg"]
        lines.append(line)
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def parse_heats(log_text):
    """Every "EVENT elimination ..." line: the boards with their state and splits."""
    import re
    heats = []
    for line in log_text.splitlines():
        m = re.match(r"EVENT elimination (\d+), ([^:]+): (.*)", line)
        if not m:
            continue
        boards = []
        for part in m.group(3).split("; "):
            b = re.match(r"(\d+) (.+?) \(seed (\d+), (.+?), falls (\d+), splits ?([\d. ]*)\)", part.strip())
            if b:
                state = b.group(4)
                boards.append({"place": int(b.group(1)), "time": float(state.split()[0]) if state.endswith(" s") else None,
                               "gave_up": state.startswith("gave up"), "falls": int(b.group(5)),
                               "splits": [float(x) for x in b.group(6).split()]})
        if boards:
            heats.append(boards)
    return heats


def run_job(opts, run_dir, arm, extra, index, conditions):
    out = os.path.join(run_dir, arm)
    log_path = os.path.join(out, "job_%03d.log" % index)
    cfg_path = os.path.join(out, "job_%03d.cfg" % index)
    settings_file(os.path.join(REPO, "tools", "heads", "sota_live.cfg"), cfg_path, conditions)
    c = conditions
    args = [GODOT, "--headless", "--no-header", "--fixed-fps", "60", "--audio-driver", "Dummy", "--path", opts["project"], "--",
            "--spot=sotavento", "--course=pwa_slalom_x", "--skippers=" + SAILORS, "--spectate=1", "--tv=1",
            "--wind=%s" % c["wind_kt"], "--wind_from=%s" % c["wind_from"], "--lake_wave_scale=%s" % c["wave_scale"],
            "--water_level=%s" % c["water_level"], "--seed=%d" % c["dice"],
            "--event=sotavento_2026", "--event_new=1", "--event_skip=%d" % c["skip"], "--event_heats=%s" % opts["heats"],
            "--event_countdown=%d" % c["countdown"], "--event_save=sota_%s_%s_%03d" % (opts["run"], arm, index),
            "--commentary_voice=0", "--settings=" + cfg_path.replace("\\", "/")] + extra
    started = time.time()
    with open(log_path, "w", encoding="utf-8", errors="replace") as log:
        try:
            code = subprocess.run(args, stdout=log, stderr=subprocess.STDOUT, timeout=JOB_LIMIT_S).returncode
        except subprocess.TimeoutExpired:
            code = "timeout"
    text = open(log_path, encoding="utf-8", errors="replace").read()
    errors = sum(1 for l in text.splitlines() if l.startswith("SCRIPT ERROR") or
                 (l.startswith("ERROR") and "still in use at exit" not in l and "leaked at exit" not in l))
    result = {"job": index, "arm": arm, "code": code, "wall_s": round(time.time() - started), "conditions": c,
              "errors": errors, "mended": text.count("left the numbers at race time"),
              "crests_cm": _crests(text), "heats": parse_heats(text)}
    with open(os.path.join(out, "results.jsonl"), "a", encoding="utf-8") as f:
        f.write(json.dumps(result) + "\n")
    return result


def _crests(text):
    import re
    m = re.search(r"crests up to (\d+) cm", text)
    return int(m.group(1)) if m else None


def done_jobs(path):
    if not os.path.exists(path):
        return {}
    rows = {}
    for line in open(path, encoding="utf-8"):
        if line.strip():
            row = json.loads(line)
            rows[row["job"]] = row
    return rows


def heat_measures(boards):
    """One heat: the boards that lost a mark (a leg 30 s over the middle board's, or gave up), and times."""
    legs_by_k = {}
    for b in boards:
        s = b["splits"]
        for k in range(1, len(s)):
            legs_by_k.setdefault(k, []).append(s[k] - s[k - 1])
    middle = {k: statistics.median(v) for k, v in legs_by_k.items()}
    lost, lost_at = 0, {}
    for b in boards:
        s = b["splits"]
        bad = [k for k in range(1, len(s)) if s[k] - s[k - 1] > middle[k] + LOST_LEG_S]
        if b["gave_up"] and not bad:
            bad = [len(s)]
        if bad:
            lost += 1
            lost_at[bad[0]] = lost_at.get(bad[0], 0) + 1
    times = sorted(b["time"] for b in boards if b["time"] is not None)
    starts = [b["splits"][0] for b in boards if b["splits"]]
    return {"lost": lost, "lost_at": lost_at, "gave_up": sum(b["gave_up"] for b in boards),
            "falls": sum(b["falls"] for b in boards), "boards": len(boards),
            "winner": times[0] if times else None, "fourth": times[3] if len(times) >= 4 else None,
            "gap4": times[3] - times[0] if len(times) >= 4 else None,
            "home": len(times), "start": statistics.median(starts) if starts else None}


def job_score(row):
    """A job's numbers over its heats: lost marks, falls, and the fourth board's mean time (the cut)."""
    ms = [heat_measures(h) for h in row["heats"]]
    fourths = [m["fourth"] for m in ms if m["fourth"] is not None]
    gaps = [m["gap4"] for m in ms if m["gap4"] is not None]
    return {"lost": sum(m["lost"] for m in ms), "falls": sum(m["falls"] for m in ms),
            "fourth": statistics.mean(fourths) if fourths else None, "heats": len(ms),
            "gap4": statistics.mean(gaps) if gaps else None, "home": sum(m["home"] for m in ms)}


def sign_p(better, worse):
    n = better + worse
    if n == 0:
        return 1.0
    k = min(better, worse)
    return min(1.0, 2.0 * sum(comb(n, i) for i in range(k + 1)) / 2.0 ** n)


def summary(run_dir, arm_names):
    print("\nThe Sotavento suite: %s" % os.path.basename(run_dir))
    tables = {arm: done_jobs(os.path.join(run_dir, arm, "results.jsonl")) for arm in arm_names}
    for arm in arm_names:
        rows = list(tables[arm].values())
        ms = [heat_measures(h) for r in rows for h in r["heats"]]
        if not ms:
            print("  %-10s no heats yet" % arm)
            continue
        boards = sum(m["boards"] for m in ms)
        lost_at = {}
        for m in ms:
            for k, v in m["lost_at"].items():
                lost_at[k] = lost_at.get(k, 0) + v
        med = lambda xs: statistics.median(xs) if xs else float("nan")
        print("  %-10s jobs %d, heats %d, boards %d | lost a mark %d (%.1f %%: by leg %s) | gave up %d | falls/board %.2f"
              % (arm, len(rows), len(ms), boards, sum(m["lost"] for m in ms), 100.0 * sum(m["lost"] for m in ms) / boards,
                 " ".join("%d:%d" % (k, lost_at[k]) for k in sorted(lost_at)), sum(m["gave_up"] for m in ms),
                 sum(m["falls"] for m in ms) / boards))
        print("  %-10s the field: winner to 4th %.1f s (middle), home when decided %.2f of 8" % ("",
              med([m["gap4"] for m in ms if m["gap4"] is not None]), statistics.mean(m["home"] for m in ms)))
        print("  %-10s winner %.0f s, 4th %.0f s, home when decided %.1f, start +%.1f s | script/engine errors %d, mended %d, hung %d, short %d"
              % ("", med([m["winner"] for m in ms if m["winner"]]), med([m["fourth"] for m in ms if m["fourth"]]),
                 statistics.mean(m["home"] for m in ms), med([m["start"] for m in ms if m["start"] is not None]),
                 sum(r["errors"] for r in rows), sum(r["mended"] for r in rows),
                 sum(1 for r in rows if r["code"] == "timeout"), sum(1 for r in rows if len(r["heats"]) < 1)))
    base = arm_names[0]
    for arm in arm_names[1:]:
        pairs = [(job_score(tables[base][j]), job_score(tables[arm][j])) for j in tables[arm] if j in tables[base]]
        if not pairs:
            continue
        lb = sum(1 for a, b in pairs if b["lost"] < a["lost"]); lw = sum(1 for a, b in pairs if b["lost"] > a["lost"])
        fb = sum(1 for a, b in pairs if b["falls"] < a["falls"]); fw = sum(1 for a, b in pairs if b["falls"] > a["falls"])
        cut = [b["fourth"] - a["fourth"] for a, b in pairs if a["fourth"] and b["fourth"]]
        cb = sum(1 for d in cut if d < 0); cw = sum(1 for d in cut if d > 0)
        gap = [b["gap4"] - a["gap4"] for a, b in pairs if a["gap4"] is not None and b["gap4"] is not None]
        gb = sum(1 for d in gap if d < 0); gw = sum(1 for d in gap if d > 0)
        hb = sum(1 for a, b in pairs if b["home"] > a["home"]); hw = sum(1 for a, b in pairs if b["home"] < a["home"])
        print("  %s vs %s (%d jobs): lost marks better %d / worse %d (p %.3f); falls %d / %d (p %.3f); "
              "the cut %d / %d (p %.3f, middle %+.1f s); closer field (winner to 4th) %d / %d (p %.3f, middle %+.1f s); "
              "more home %d / %d (p %.3f)"
              % (arm, base, len(pairs), lb, lw, sign_p(lb, lw), fb, fw, sign_p(fb, fw), cb, cw, sign_p(cb, cw),
                 statistics.median(cut) if cut else float("nan"), gb, gw, sign_p(gb, gw),
                 statistics.median(gap) if gap else float("nan"), hb, hw, sign_p(hb, hw)))


def main():
    opts, arms = options()
    if not opts["run"]:
        sys.exit("--run=<name> is needed")
    run_dir = os.path.join(REPO, ".sim_output", "sota", opts["run"])
    names = [a for a, _ in arms]
    if opts["summary"]:
        summary(run_dir, names)
        return
    for arm, _ in arms:
        os.makedirs(os.path.join(run_dir, arm), exist_ok=True)
    work = []
    for index in range(1, int(opts["count"]) + 1):
        c = draw(opts["set"], opts["seed"], index)
        for arm, extra in arms:
            if index not in done_jobs(os.path.join(run_dir, arm, "results.jsonl")):
                work.append((arm, extra, index, c))
    # The pool's children should inherit this process's processor mask; on Max's PC it did not take (28 November
    # 2026: every game on all 16 threads), and Max let this run use the whole PC.
    try:
        import ctypes
        ctypes.windll.kernel32.SetProcessAffinityMask(ctypes.windll.kernel32.GetCurrentProcess(), int(opts["cpu_mask"], 16))
    except Exception as e:
        print("no processor mask: %s" % e)
    print("%s: %d jobs to sail on %s workers (%s)" % (opts["run"], len(work), opts["jobs"], time.strftime("%H:%M")), flush=True)
    with ThreadPoolExecutor(max_workers=int(opts["jobs"])) as pool:
        for r in pool.map(lambda w: run_job(opts, run_dir, *w), work):
            print("  %s job %d: %d heats, %s s, errors %d" % (r["arm"], r["job"], len(r["heats"]), r["wall_s"], r["errors"]), flush=True)
    summary(run_dir, names)
    print("finished %s" % time.strftime("%H:%M"))


if __name__ == "__main__":
    main()
