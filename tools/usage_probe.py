"""How much of the Claude usage limits is used: the 5-hour window and the week.

A lead session cannot read its own usage meter. This script sends one tiny request to the
cheapest model (Haiku) through the Claude Code program and reads the limits from the reply's
"rate_limit_event" (found 18 December 2026; the graphics overhaul's plan, section "Budget").
One probe costs about a third of a cent.

    python -I tools/usage_probe.py                    one line, and a row in .logs/usage/usage.csv
    python -I tools/usage_probe.py --note="opus A launched"
    python -I tools/usage_probe.py --watch --every=600 --stop-5h=76 --stop-week=78
        probes every 10 minutes and ends (exit code 3) when a limit is reached, so a lead that
        runs it as a background command is woken at that moment. It also ends (exit code 4) when
        the 5-hour window has started anew (--until-reset: the wake-up after a pause).

Exit codes: 0 one probe done, 2 the probe failed (no number: treat the usage as UNKNOWN, not as
safe), 3 a stop limit reached, 4 the window was reset.
"""

import argparse
import csv
import datetime
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOG_FILE = os.path.join(REPO_ROOT, ".logs", "usage", "usage.csv")
PROBE_TIMEOUT_S = 120


def find_claude() -> str:
    """The Claude Code program: on the PATH, or the one inside the VS Code extension (the newest)."""
    on_path = shutil.which("claude")
    if on_path:
        return on_path
    pattern = os.path.join(os.path.expanduser("~"), ".vscode", "extensions",
                           "anthropic.claude-code-*", "resources", "native-binary", "claude*")
    found = sorted(glob.glob(pattern), key=os.path.getmtime)
    if not found:
        raise FileNotFoundError("The Claude Code program was not found (PATH or the VS Code extension).")
    return found[-1]


def probe() -> dict:
    """One tiny Haiku request; returns {'five_hour': %, 'seven_day': %, 'resets_5h': epoch,
    'resets_week': epoch, 'scope': % or None}. Raises when the reply carries no limits."""
    command = [find_claude(), "-p", "Reply with the single word ok", "--model", "haiku",
               "--output-format", "stream-json", "--verbose", "--max-turns", "1",
               "--no-session-persistence"]
    # An empty folder as the working directory, so no project instructions are loaded.
    with tempfile.TemporaryDirectory() as empty:
        done = subprocess.run(command, cwd=empty, capture_output=True, text=True,
                              encoding="utf-8", errors="replace", timeout=PROBE_TIMEOUT_S)
    for line in done.stdout.splitlines():
        try:
            event = json.loads(line)
        except ValueError:
            continue
        if event.get("type") != "rate_limit_event":
            continue
        info = event.get("rate_limit_info", {})
        windows = info.get("unifiedWindows", {})
        if "five_hour" not in windows or "seven_day" not in windows:
            continue
        # The top model's own weekly counter, when the reply names one.
        scope = None
        scopes = info.get("usageScopes") or {}
        claimed = scopes.get("claimed") or {}
        others = scopes.get("others") or {}
        if "utilization" in claimed:
            scope = claimed["utilization"]
        elif others:
            scope = max(entry.get("utilization", 0.0) for entry in others.values())
        return {
            "five_hour": 100.0 * windows["five_hour"]["utilization"],
            "seven_day": 100.0 * windows["seven_day"]["utilization"],
            "resets_5h": windows["five_hour"].get("resetsAt"),
            "resets_week": windows["seven_day"].get("resetsAt"),
            "scope": None if scope is None else 100.0 * scope,
        }
    raise RuntimeError("No usage limits in the reply (exit %d): %s" % (done.returncode, done.stderr[:300]))


def clock(epoch) -> str:
    if not epoch:
        return "?"
    return datetime.datetime.fromtimestamp(epoch).strftime("%a %d %b %H:%M")


def one_line(usage: dict) -> str:
    scope = "" if usage["scope"] is None else " | top model's week %.0f %%" % usage["scope"]
    return "5-hour %.0f %% (resets %s) | week %.0f %% (resets %s)%s" % (
        usage["five_hour"], clock(usage["resets_5h"]), usage["seven_day"], clock(usage["resets_week"]), scope)


def log(usage: dict, note: str) -> None:
    os.makedirs(os.path.dirname(LOG_FILE), exist_ok=True)
    new_file = not os.path.exists(LOG_FILE)
    with open(LOG_FILE, "a", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        if new_file:
            writer.writerow(["time", "five_hour_pct", "week_pct", "top_model_week_pct", "resets_5h", "resets_week", "note"])
        writer.writerow([datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"), "%.1f" % usage["five_hour"],
                         "%.1f" % usage["seven_day"], "" if usage["scope"] is None else "%.1f" % usage["scope"],
                         clock(usage["resets_5h"]), clock(usage["resets_week"]), note])


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--note", default="")
    parser.add_argument("--watch", action="store_true")
    parser.add_argument("--every", type=int, default=600, help="seconds between probes while watching")
    parser.add_argument("--stop-5h", type=float, default=76.0)
    parser.add_argument("--stop-week", type=float, default=78.0)
    parser.add_argument("--stop-top", type=float, default=78.0,
                        help="the top model's own weekly counter, when the reply names one")
    parser.add_argument("--until-reset", action="store_true",
                        help="keep probing and end with exit code 4 as soon as the 5-hour window has started anew")
    args = parser.parse_args()
    # Waiting for the reset is a watch too.
    if args.until_reset:
        args.watch = True

    failures = 0
    first_reset = None
    while True:
        try:
            usage = probe()
            failures = 0
        except Exception as error:  # the probe is a network call: anything can go wrong
            failures += 1
            print("PROBE FAILED (%d): %s" % (failures, error), flush=True)
            if not args.watch or failures >= 3:
                return 2
            time.sleep(60)
            continue
        log(usage, args.note or ("watch" if args.watch else ""))
        print(one_line(usage), flush=True)
        if not args.watch:
            return 0
        if first_reset is None:
            first_reset = usage["resets_5h"]
        if args.until_reset and usage["resets_5h"] != first_reset:
            print("RESET: the 5-hour window started anew.", flush=True)
            return 4
        top_reached = usage["scope"] is not None and usage["scope"] >= args.stop_top
        if not args.until_reset and (usage["five_hour"] >= args.stop_5h or usage["seven_day"] >= args.stop_week or top_reached):
            print("STOP: a limit is reached (5-hour >= %.0f %%, week >= %.0f %% or the top model's week >= %.0f %%)."
                  % (args.stop_5h, args.stop_week, args.stop_top), flush=True)
            return 3
        time.sleep(args.every)


if __name__ == "__main__":
    sys.exit(main())
