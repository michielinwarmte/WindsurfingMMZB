"""The realism suite: how the board acts in the game, set beside what the videos measured.

    tools/realism.sh [--run=<name>] [--only=<ride or row id>[,...]] [--starts=0,1,2] [--jobs=6]
                     [--compare=<earlier run>] [--skip-runs] [--extra="--sailor.<field>=<value> ..."]

Michiel, 5 December 2026: "It should not only be about falls, but about realism how the board acts. Really try
to get this correct by comparing the video analysis to the game. Setup a proper test suite for this."

What it does:
  1. sails every ride of tools/realism/cases.json headless, the way the game sails it (Game/dev/realism_run.gd:
     the player's own controller with a gamepad's triggers held by the script), each ride from several starts
     (--starts: other parts of the same sea and gusts), every tick written down;
  2. measures every row's quantity on those ticks the way the videos were measured (the statistics below);
  3. prints the table: what is real (with its tolerance and its source), what the game does, pass or FAIL, and
     with --compare the same rows of an earlier run beside it;
  4. writes report.md, report.json and one line per ride and start (rides.csv) in .sim_output/realism/<run>/.
Exit code 1 when a strict row fails. --extra hands options to every ride (to try a change before it is built in).

A row's statistic ("stat"), over the ticks of its "window" (all | before | during | after: the ride's "press"
seconds split them; default all) on which the board is planing with the sailor up (not while fallen or
getting going again):
  median, mean, min, max   of a column of the trace
  fast_spread              the spread (standard deviation) of the changes faster than 1 s: the value minus its
                           1 s moving average (the videos' measure, tools/video/reality_check.py)
  fast_mid90               half the width of the middle 90 % of those fast changes
  rhythm_hz                how often a second the fast changes swing up through their middle
  share                    the share of the ticks on which a "condition" holds, in percent:
                             tail_out   the bottom at the tail is clear of the water while the hull still touches it
                             nose_wet   the bottom at the nose is in the water
                             airborne   no part of the hull touches the water
  events_per_min           how often a minute a condition starts
  pivot_m                  where along the board the fast pitching turns about, metres from the tail: the point
                           that keeps its height above the water (0: the tail, 1.1: the middle of the board)
  falls                    the falls in the window, all starts added (every tick counts here, not only planing)
  planing_share            the share of the window's ticks on which the board planes with the sailor up, percent
A row may take another statistic off its own ("minus": {"stat":..., "column":..., "window":...}): the change a
press makes. "kind": "about" (default: within tol of real), "max" (at most real + tol), "min" (at least real - tol).
"""

import argparse
import csv
import datetime
import json
import os
import shlex
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
CASES = os.path.join(HERE, "cases.json")
OUT = os.path.join(REPO, ".sim_output", "realism")
# The tick of the game's physics (the trace has every tick).
DT = 1.0 / 60.0
# Planing with the sailor up: the hull carried mostly by the planing lift, at a planing speed.
PLANING_RATIO = 0.5
PLANING_SPEED_MS = 6.0
# The tail's bottom this far clear of the water counts as out (below it: the surface's own ripple).
TAIL_OUT_M = 0.005


# --- Sailing the rides -----------------------------------------------------------------------------------

def trace_path(run_dir, ride_id, start):
    return os.path.join(run_dir, "traces", "%s_s%d.csv" % (ride_id, start))


def sail(godot, run_dir, ride_id, ride, start, extra):
    """One ride from one start; returns the runner's line."""
    path = trace_path(run_dir, ride_id, start)
    args = [godot, "--headless", "--no-header", "--path", os.path.join(REPO, "Game"), "-s", "res://dev/realism_run.gd", "--"]
    args += ride["args"] + extra + ["--seed_offset=%d" % start, "--trace=" + path.replace("\\", "/"), "--tag=%s_s%d" % (ride_id, start)]
    done = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace", cwd=REPO)
    lines = [line for line in done.stdout.splitlines() if "falls" in line]
    errors = [line for line in (done.stdout + done.stderr).splitlines() if "SCRIPT ERROR" in line or line.startswith("ERROR")]
    if errors or not os.path.exists(path):
        return "%s_s%d FAILED: %s" % (ride_id, start, "; ".join(errors[:3]) or "no trace written")
    return lines[-1] if lines else "%s_s%d: no summary line" % (ride_id, start)


def sail_all(godot, run_dir, rides, starts, jobs, extra):
    os.makedirs(os.path.join(run_dir, "traces"), exist_ok=True)
    todo = [(ride_id, ride, start) for ride_id, ride in rides.items() for start in starts]
    print("sailing %d rides from %d starts each, %d at a time ..." % (len(rides), len(starts), jobs), flush=True)
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        lines = list(pool.map(lambda job: sail(godot, run_dir, job[0], job[1], job[2], extra), todo))
    with open(os.path.join(run_dir, "rides.log"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    failed = [line for line in lines if "FAILED" in line]
    for line in failed:
        print(line)
    return not failed


# --- Reading a trace --------------------------------------------------------------------------------------

class Trace:
    """One ride's ticks: columns as arrays, and which ticks count."""

    def __init__(self, path, press):
        with open(path, encoding="utf-8") as fh:
            reader = csv.reader(fh)
            header = next(reader)
            rows = [row for row in reader if len(row) == len(header)]
        self.header = header
        self._text = {}
        self._cols = {}
        keep = {"fall_kind"}
        columns = list(zip(*rows)) if rows else [[] for _ in header]
        for name, values in zip(header, columns):
            if name in keep:
                self._text[name] = values
                continue
            try:
                self._cols[name] = np.array(values, dtype=float)
            except ValueError:
                self._text[name] = values
        self.n = len(rows)
        self.job_s = self.col("job_s")
        self.press = press
        state = self.col("sailor_state")
        self.sailing = state == 0
        self.planing = self.sailing & (self.col("planing_ratio") >= PLANING_RATIO) & (self.col("speed_ms") >= PLANING_SPEED_MS)
        # A fall: the tick the sailor goes from up to fallen.
        self.fall_ticks = np.nonzero(self.sailing[:-1] & ~self.sailing[1:])[0] + 1 if self.n > 1 else np.array([], dtype=int)

    def col(self, name):
        if name not in self._cols:
            if name in ("rig_carries_pct", "com_out_m"):
                self._cols[name] = self._worked_out(name)
            else:
                raise KeyError("the trace has no column '%s'" % name)
        return self._cols[name]

    def _worked_out(self, name):
        """Columns worked out from the trace's own: what the videos' statics give (tools/video/sailor_forces.py)."""
        if name == "com_out_m":
            # The centre of mass out from the feet, across the board (both in the board's frame, metres).
            return np.abs(self.col("sailor_x_m") - self.col("feet_x_m"))
        # The share of the rider's weight the hands and the harness carry: the up force at the hands over the
        # weight. The rider's mass is read from the harness line's two columns (N and N per kg).
        tension = self.col("harness_tension_n")
        per_kg = self.col("harness_n_per_kg")
        loaded = (tension > 50.0) & (per_kg > 0.0)
        if not np.any(loaded):
            return np.full(self.n, np.nan)
        mass_kg = float(np.median(tension[loaded] / per_kg[loaded]))
        return 100.0 * self.col("hand_force_up_n") / (mass_kg * 9.81)

    def window(self, name):
        """The ticks of a window: all, or before / during / after the ride's press."""
        if name in (None, "all"):
            return np.ones(self.n, dtype=bool)
        if self.press is None:
            raise ValueError("the row has a window '%s' but its ride has no press" % name)
        t0, t1 = self.press
        if name == "before":
            return self.job_s < t0
        if name == "during":
            return (self.job_s >= t0) & (self.job_s <= t1)
        if name == "after":
            return self.job_s > t1
        if name == "during+after":
            return self.job_s >= t0
        raise ValueError("unknown window '%s'" % name)

    def condition(self, name):
        if name == "tail_out":
            return (self.col("tail_depth_m") < -TAIL_OUT_M) & (self.col("wet_area_m2") > 0.0)
        if name == "nose_wet":
            return self.col("nose_depth_m") > 0.0
        if name == "airborne":
            return self.col("wet_area_m2") <= 0.0
        raise ValueError("unknown condition '%s'" % name)


def moving_average(v, n):
    pad = np.pad(v, (n // 2, n - 1 - n // 2), mode="edge")
    return np.convolve(pad, np.ones(n) / n, mode="valid")


def fast_part(trace, values, ticks):
    """The changes faster than 1 s on the chosen ticks: the value minus its own 1 s moving average. The average is
    taken over each stretch the rider is up (not over the chosen ticks alone: a board that bounces off the plane for
    a moment would otherwise lose its numbers exactly when it misbehaves); a stretch shorter than 2 s is left out."""
    n = int(round(1.0 / DT))
    fast = np.full(trace.n, np.nan)
    index = np.nonzero(trace.sailing)[0]
    if len(index) == 0:
        return np.array([])
    breaks = np.nonzero(np.diff(index) > 1)[0]
    starts = np.concatenate(([0], breaks + 1))
    ends = np.concatenate((breaks + 1, [len(index)]))
    for a, b in zip(starts, ends):
        stretch = index[a:b]
        if len(stretch) < 2 * n:
            continue
        fast[stretch] = values[stretch] - moving_average(values[stretch], n)
    return fast[ticks & ~np.isnan(fast)]


def statistic(trace, spec):
    """One statistic of one trace (nan when the window has no ticks to measure)."""
    stat = spec["stat"]
    in_window = trace.window(spec.get("window"))
    ticks = in_window & trace.planing
    scale = spec.get("scale", 1.0)
    if stat == "falls":
        return float(np.sum(in_window[trace.fall_ticks])) if len(trace.fall_ticks) else 0.0
    if stat == "planing_share":
        return 100.0 * float(np.sum(ticks)) / max(float(np.sum(in_window)), 1.0)
    if not np.any(ticks):
        return float("nan")
    if stat in ("median", "mean", "min", "max"):
        values = trace.col(spec["column"])[ticks]
        return float(getattr(np, "nan" + stat)(values)) * scale
    if stat == "p95":
        return float(np.nanpercentile(trace.col(spec["column"])[ticks], 95)) * scale
    if stat in ("fast_spread", "fast_mid90", "rhythm_hz"):
        fast = fast_part(trace, trace.col(spec["column"]), ticks)
        if len(fast) == 0:
            return float("nan")
        if stat == "fast_spread":
            return float(fast.std()) * scale
        if stat == "fast_mid90":
            return 0.5 * float(np.percentile(fast, 95) - np.percentile(fast, 5)) * scale
        ups = np.sum((fast[:-1] < 0.0) & (fast[1:] >= 0.0))
        return float(ups) / (len(fast) * DT)
    if stat == "share":
        return 100.0 * float(np.sum(trace.condition(spec["condition"])[ticks])) / float(np.sum(ticks))
    if stat == "events_per_min":
        holds = trace.condition(spec["condition"]) & ticks
        starts = np.sum(~holds[:-1] & holds[1:])
        return 60.0 * float(starts) / (float(np.sum(ticks)) * DT)
    if stat == "pivot_m":
        # Heights above the water of the bottom at the tail and at the nose; their fast changes. A board turning
        # nose-up by a small angle about a point s from the tail lowers the tail by s x angle and lifts the nose by
        # (L - s) x angle, so the tail's change against the angle's (nose minus tail, over L) gives s.
        length = float(trace.col("board_length_m")[0])
        touching = ticks & (trace.col("wet_area_m2") > 0.0)
        tail = fast_part(trace, -trace.col("tail_depth_m"), touching)
        nose = fast_part(trace, -trace.col("nose_depth_m"), touching)
        if len(tail) < 10:
            return float("nan")
        angle = (nose - tail) / length
        if float(angle.var()) <= 0.0:
            return float("nan")
        return -float(np.mean((tail - tail.mean()) * (angle - angle.mean()))) / float(angle.var())
    raise ValueError("unknown stat '%s'" % stat)


def row_value(trace, row):
    value = statistic(trace, row)
    if "minus" in row:
        value -= statistic(trace, row["minus"])
    return value


# --- The table ----------------------------------------------------------------------------------------------

def verdict(row, value):
    if value != value:
        return "no data"
    kind = row.get("kind", "about")
    real, tol = row["real"], row.get("tol", 0.0)
    if kind == "about":
        ok = abs(value - real) <= tol
    elif kind == "max":
        ok = value <= real + tol
    elif kind == "min":
        ok = value >= real - tol
    else:
        raise ValueError("unknown kind '%s'" % kind)
    if ok:
        return "pass"
    return "FAIL" if row.get("strict", False) else "off"


def real_text(row):
    kind = row.get("kind", "about")
    tol = row.get("tol", 0.0)
    if kind == "max":
        return "at most %g" % (row["real"] + tol)
    if kind == "min":
        return "at least %g" % (row["real"] - tol)
    return "%g +- %g" % (row["real"], tol)


def measure_rows(run_dir, cases, rides, starts):
    """Every row on every one of its rides: the mean over the starts (falls: the sum), and each start's value."""
    traces = {}
    results = []
    for row in cases["rows"]:
        for ride_id in row["rides"]:
            if ride_id not in rides:
                continue
            values = []
            for start in starts:
                key = (ride_id, start)
                if key not in traces:
                    path = trace_path(run_dir, ride_id, start)
                    traces[key] = Trace(path, rides[ride_id].get("press")) if os.path.exists(path) else None
                if traces[key] is not None and traces[key].n > 0:
                    values.append(row_value(traces[key], row))
            known = [v for v in values if v == v]
            if row["stat"] == "falls":
                value = float(sum(known)) if known else float("nan")
            else:
                value = float(np.mean(known)) if known else float("nan")
            results.append({"row": row["id"], "ride": ride_id, "value": value, "starts": values,
                            "verdict": verdict(row, value)})
    return results, traces


def ride_lines(rides, starts, traces):
    """One line per ride and start: what the sea and the ride were, for the eye (rides.csv)."""
    header = ["ride", "start", "planing_share_pct", "falls", "speed_kn", "pitch_deg", "wet_length_m", "sea_height_m", "chop_height_m"]
    lines = [header]
    for ride_id in rides:
        for start in starts:
            trace = traces.get((ride_id, start))
            if trace is None or trace.n == 0:
                continue
            water = trace.col("water_height_m")
            # Four times the spread: the usual "significant" height; the chop is the part faster than 1 s.
            chop = fast_part(trace, water, np.ones(trace.n, dtype=bool))
            lines.append([ride_id, start,
                          "%.0f" % statistic(trace, {"stat": "planing_share"}),
                          "%d" % len(trace.fall_ticks),
                          "%.1f" % statistic(trace, {"stat": "median", "column": "speed_ms", "scale": 1.943844}),
                          "%+.2f" % statistic(trace, {"stat": "mean", "column": "pitch_deg"}),
                          "%.2f" % statistic(trace, {"stat": "median", "column": "wetted_length_m"}),
                          "%.2f" % (4.0 * float(water.std())),
                          "%.2f" % (4.0 * float(chop.std()) if len(chop) else float("nan"))])
    return lines


def write_report(run_dir, cases, rides, results, compare, starts, extra):
    by_row = {row["id"]: row for row in cases["rows"]}
    earlier = {}
    if compare:
        with open(os.path.join(OUT, compare, "report.json"), encoding="utf-8") as fh:
            earlier = {(r["row"], r["ride"]): r for r in json.load(fh)["results"]}
    lines = []
    lines.append("# The realism suite: %s" % os.path.basename(run_dir))
    lines.append("")
    lines.append("%s; starts %s%s%s" % (datetime.datetime.now().strftime("%d %B %Y, %H:%M"), ",".join(str(s) for s in starts),
                                        "; extra options: " + " ".join(extra) if extra else "",
                                        "; beside the run '%s'" % compare if compare else ""))
    lines.append("")
    strict = [r for r in results if by_row[r["row"]].get("strict", False)]
    lines.append("**Strict rows passing: %d of %d.** All rows within their tolerance: %d of %d." % (
        sum(1 for r in strict if r["verdict"] == "pass"), len(strict),
        sum(1 for r in results if r["verdict"] == "pass"), len(results)))
    group = None
    for result in results:
        row = by_row[result["row"]]
        if row.get("group") != group:
            group = row.get("group")
            lines.append("")
            lines.append("## %s" % cases["groups"].get(group, group))
            lines.append("")
            lines.append("| Row | Ride | Real | Game |%s Verdict |" % (" Earlier |" if compare else ""))
            lines.append("|---|---|---|---|%s---|" % ("---|" if compare else ""))
        unit = row.get("unit", "")
        game = "no data" if result["value"] != result["value"] else "%.3g %s" % (result["value"], unit)
        before = ""
        if compare:
            old = earlier.get((result["row"], result["ride"]))
            before = " %s |" % ("-" if old is None or old["value"] != old["value"] else "%.3g (%s)" % (old["value"], old["verdict"]))
        lines.append("| %s | %s | %s %s | %s |%s %s%s |" % (
            row["what"], result["ride"], real_text(row), unit, game, before, result["verdict"],
            "" if row.get("strict", False) else " (not strict)"))
    lines.append("")
    lines.append("## Where each real number comes from")
    lines.append("")
    for row in cases["rows"]:
        lines.append("- **%s** (`%s`): %s%s" % (row["what"], row["id"], row["source"], " Note: " + row["note"] if "note" in row else ""))
    lines.append("")
    lines.append("## The rides")
    lines.append("")
    for ride_id, ride in rides.items():
        lines.append("- `%s`: %s (`%s`)" % (ride_id, ride["what"], " ".join(ride["args"])))
    text = "\n".join(lines) + "\n"
    with open(os.path.join(run_dir, "report.md"), "w", encoding="utf-8") as fh:
        fh.write(text)
    with open(os.path.join(run_dir, "report.json"), "w", encoding="utf-8") as fh:
        json.dump({"starts": starts, "extra": extra, "results": results}, fh, indent=1)
    return text


def print_table(cases, results, compare_results):
    by_row = {row["id"]: row for row in cases["rows"]}
    group = None
    for result in results:
        row = by_row[result["row"]]
        if row.get("group") != group:
            group = row.get("group")
            print("\n== %s" % cases["groups"].get(group, group))
        value = result["value"]
        game = "no data" if value != value else "%8.3g" % value
        old = compare_results.get((result["row"], result["ride"]))
        before = "" if old is None else "  (earlier %s)" % ("-" if old["value"] != old["value"] else "%.3g" % old["value"])
        print("  %-7s %-34s %-24s real %-14s game %s %s%s" % (
            result["verdict"], result["row"], result["ride"], real_text(row), game, row.get("unit", ""), before))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--run", default=datetime.datetime.now().strftime("%Y%m%d_%H%M%S"))
    parser.add_argument("--only", default="", help="ride ids or row ids, comma separated")
    parser.add_argument("--starts", default="0,1,2")
    parser.add_argument("--jobs", type=int, default=6)
    parser.add_argument("--compare", default="")
    parser.add_argument("--skip-runs", action="store_true", help="measure the traces the run already has")
    parser.add_argument("--extra", default="", help="options handed to every ride")
    parser.add_argument("--cases", default=CASES)
    options = parser.parse_args()

    with open(options.cases, encoding="utf-8") as fh:
        cases = json.load(fh)
    # A ride names its gear (the file's "gear" lists); a row may name a list of rides ("@straight_rides").
    for ride in cases["rides"].values():
        ride["args"] = [arg.replace("@REPO@", REPO.replace("\\", "/")) for arg in ride["args"]] + cases.get("gear", {}).get(ride.get("gear", ""), [])
    for row in cases["rows"]:
        if isinstance(row["rides"], str):
            row["rides"] = cases[row["rides"].lstrip("@")]
    rides = cases["rides"]
    only = [item for item in options.only.split(",") if item]
    if only:
        row_ids = {row["id"] for row in cases["rows"]}
        wanted_rows = [item for item in only if item in row_ids]
        wanted_rides = [item for item in only if item in rides]
        unknown = [item for item in only if item not in row_ids and item not in rides]
        if unknown:
            sys.exit("--only: no ride or row called %s" % ", ".join(unknown))
        if wanted_rows:
            cases["rows"] = [row for row in cases["rows"] if row["id"] in wanted_rows]
        if wanted_rides:
            rides = {ride_id: ride for ride_id, ride in rides.items() if ride_id in wanted_rides}
        else:
            used = {ride_id for row in cases["rows"] for ride_id in row["rides"]}
            rides = {ride_id: ride for ride_id, ride in rides.items() if ride_id in used}
    starts = [int(s) for s in options.starts.split(",")]
    extra = shlex.split(options.extra)
    run_dir = os.path.join(OUT, options.run)
    os.makedirs(run_dir, exist_ok=True)

    if not options.skip_runs:
        godot = os.environ.get("REALISM_GODOT") or os.environ.get("GODOT")
        if not godot:
            sys.exit("Run this through tools/realism.sh (it finds the project's Godot), or set GODOT.")
        if not sail_all(godot, run_dir, rides, starts, options.jobs, extra):
            sys.exit("some rides did not run: see %s" % os.path.join(run_dir, "rides.log"))

    results, traces = measure_rows(run_dir, cases, rides, starts)
    with open(os.path.join(run_dir, "rides.csv"), "w", encoding="utf-8", newline="") as fh:
        csv.writer(fh).writerows(ride_lines(rides, starts, traces))
    compare_results = {}
    if options.compare:
        with open(os.path.join(OUT, options.compare, "report.json"), encoding="utf-8") as fh:
            compare_results = {(r["row"], r["ride"]): r for r in json.load(fh)["results"]}
    write_report(run_dir, cases, rides, results, options.compare, starts, extra)
    print_table(cases, results, compare_results)
    by_row = {row["id"]: row for row in cases["rows"]}
    strict = [r for r in results if by_row[r["row"]].get("strict", False)]
    passed = sum(1 for r in strict if r["verdict"] == "pass")
    print("\nStrict rows passing: %d of %d. All rows within tolerance: %d of %d." % (
        passed, len(strict), sum(1 for r in results if r["verdict"] == "pass"), len(results)))
    print("The report: %s" % os.path.join(run_dir, "report.md"))
    sys.exit(0 if passed == len(strict) else 1)


if __name__ == "__main__":
    main()
