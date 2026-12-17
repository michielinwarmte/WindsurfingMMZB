#!/usr/bin/env python3
"""What the slalom AI work is doing, what is planned, and what it uses (tactics_sim_plan.md).

    python -I tools/slalom_status.py watch    keep the page on this PC fresh, until you close the window
                                              (or double-click tools/slalom_status.bat, which opens the page too)
    python -I tools/slalom_status.py once     make the page once and print the numbers
    python -I tools/slalom_status.py setup    once per PC: every commit on a tactics/ branch then carries the usage
                                              and a fresh tactics_sim_STATUS.md for GitHub

Where the numbers come from:
- tokens per model and what is going on: Claude Code's own logs on this PC (~/.claude/projects), read only;
- the plan's limits: Claude Code's own /usage command, which uses no tokens;
- the tasks and the sessions: Documentation/reports/racing/tactics_sim_tasks.json, kept by /slalom.

The page is .sim_output/slalom_status/index.html. It stays on this PC. GitHub gets only the tasks, the plan and the
usage, never what was said in a chat. Standard library only.
"""
import collections
import datetime as dt
import glob
import html
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPORTS = os.path.join(ROOT, "Documentation", "reports", "racing")
TASKS = os.path.join(REPORTS, "tactics_sim_tasks.json")
PLAN = os.path.join(REPORTS, "tactics_sim_plan.md")
STATUS = os.path.join(REPORTS, "tactics_sim_STATUS.md")
OUT = os.path.join(ROOT, ".sim_output", "slalom_status")
PAGE = os.path.join(OUT, "index.html")
LIMITS = os.path.join(OUT, "limits.json")
START = dt.datetime(2026, 12, 17, tzinfo=dt.timezone.utc)  # the work began this day
MODELS = ["Opus 5.5", "Sonnet 5.5", "Haiku 5.5"]
REFRESH_S = 20
LIMITS_EVERY_S = 300
QUIET = {"creationflags": 0x08000000} if os.name == "nt" else {}  # no flashing windows


# ---------------------------------------------------------------- reading

def model_name(model_id):
    for name in MODELS:
        if name.lower().replace(" ", "-").replace(".", "-") in model_id:
            return name
    return model_id


def log_files():
    """The chats of this repository and of the folder it is in (a chat may have started there)."""
    base = os.path.join(os.path.expanduser("~"), ".claude", "projects")
    wanted = {re.sub(r"[^a-z0-9]", "-", p.lower()) for p in (ROOT, os.path.dirname(ROOT))}
    for folder in glob.glob(os.path.join(base, "*")):
        if os.path.basename(folder).lower() in wanted:
            yield from glob.glob(os.path.join(folder, "**", "*.jsonl"), recursive=True)


def read_logs():
    """calls: one per answer of a model (time, model, new input, input read from the cache, output).
    events: what was done (time, model, text)."""
    calls, events = {}, {}
    for path in log_files():
        if os.path.getmtime(path) < START.timestamp():
            continue
        with open(path, encoding="utf-8", errors="replace") as handle:
            for line in handle:
                if '"assistant"' not in line:
                    continue
                try:
                    entry = json.loads(line)
                    when = dt.datetime.fromisoformat(entry["timestamp"].replace("Z", "+00:00"))
                    message = entry["message"]
                    usage = message["usage"]
                except (ValueError, KeyError, TypeError):
                    continue  # a half-written last line, or another kind of entry
                if entry.get("type") != "assistant" or when < START or "claude" not in str(message.get("model")):
                    continue
                name = model_name(message["model"])
                # One answer is logged in several lines with the same id; the last has the full count.
                calls[message["id"]] = (when, name, usage.get("input_tokens", 0) + usage.get("cache_creation_input_tokens", 0),
                                        usage.get("cache_read_input_tokens", 0), usage.get("output_tokens", 0))
                for part in message.get("content") or []:
                    if not isinstance(part, dict):
                        continue
                    if part.get("type") == "tool_use":
                        given = part.get("input") or {}
                        text = given.get("description") or os.path.basename(str(given.get("file_path", ""))) or ""
                        text = "%s: %s" % (part.get("name", "tool"), text) if text else part.get("name", "tool")
                        events[part.get("id")] = (when, name, text)
                    elif part.get("type") == "text" and part.get("text", "").strip():
                        first = part["text"].strip().splitlines()[0]
                        events[message["id"] + "t"] = (when, name, "Says: " + first)
    return sorted(calls.values()), sorted(events.values())


def find_claude():
    found = shutil.which("claude")
    if found:
        return found
    pattern = os.path.join(os.path.expanduser("~"), ".vscode", "extensions", "anthropic.claude-code-*", "resources", "native-binary", "claude*")
    return max(glob.glob(pattern), key=os.path.getmtime, default=None)


def read_limits(max_age_s=LIMITS_EVERY_S):
    """The plan's limits as Claude Code's /usage gives them; kept for a few minutes. {} when they cannot be read."""
    old = load(LIMITS, {})
    if time.time() - old.get("at", 0) < max_age_s:
        return old
    claude = find_claude()
    if not claude:
        return old
    os.makedirs(OUT, exist_ok=True)
    env = {k: v for k, v in os.environ.items() if not k.startswith("CLAUDE")}
    try:
        answer = subprocess.run([claude, "-p", "/usage", "--output-format", "json", "--no-session-persistence"], cwd=ROOT, env=env,
                                stdin=subprocess.DEVNULL, capture_output=True, text=True, encoding="utf-8", timeout=60, **QUIET)
        text = json.loads(answer.stdout)["result"]
    except (OSError, ValueError, KeyError, subprocess.SubprocessError):
        return old  # the page shows how old the numbers are
    found = re.findall(r"Current (session|week[^:]*): (\d+)% used(.*)", text)
    if not found:
        return old
    new = {"at": time.time(), "limits": []}
    for which, used, rest in found:
        resets = re.search(r"resets ([^(\n]+)", rest)
        label = "5-hour window" if which == "session" else "Week" + which[4:].replace(" (all models)", "")
        new["limits"].append({"label": label, "used": int(used), "resets": resets.group(1).strip() if resets else "?"})
    save(LIMITS, json.dumps(new))
    return new


def running():
    """Trainings and Godot races going on now on this PC (Windows only)."""
    if os.name != "nt":
        return []
    ask = ("Get-CimInstance Win32_Process -Filter \"Name like 'python%' or Name like 'Godot%'\" | "
           "ForEach-Object { $_.CommandLine }")
    try:
        lines = subprocess.run(["powershell", "-NoProfile", "-Command", ask], capture_output=True, text=True, timeout=30,
                               encoding="utf-8", errors="replace", **QUIET).stdout.splitlines()
    except (OSError, subprocess.SubprocessError):
        return []
    found = collections.Counter()
    for line in lines:
        if "sail_env.train.run" in line:
            found["Training the network"] += 1
        elif "run_race.gd" in line:
            found["Test races in the game"] += 1
        elif "run_push.gd" in line:
            found["Measuring the board"] += 1
        elif "pytest" in line or "gut_cmdln" in line:
            found["Tests"] += 1
    return sorted(found)


def load(path, default):
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return default


def save(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".tmp", "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    os.replace(path + ".tmp", path)


def read_sessions(tasks):
    """The plan's sessions (section 8) with their state from the task file."""
    done, now, rows = set(tasks.get("sessions_done", [])), tasks.get("session"), []
    with open(PLAN, encoding="utf-8") as handle:
        text = handle.read()
    part = text[text.index("## 8. The sessions"):text.index("### 8.1")]
    for number, title, model in re.findall(r"^\| (\d+) \| \*\*(.+?)\*\*.*?\| ((?:Opus|Sonnet)[^|]*) \|", part, re.M):
        state = "done" if int(number) in done else "doing" if int(number) == now else "open"
        rows.append((int(number), title, model.strip(), state))
    return rows


# ---------------------------------------------------------------- adding up

def add_up(calls, since=None):
    total = {}
    for when, name, new, cached, out in calls:
        if since is None or when > since:
            old = total.get(name, (0, 0, 0, 0))
            total[name] = (old[0] + 1, old[1] + new, old[2] + cached, old[3] + out)
    return {name: total[name] for name in MODELS + sorted(set(total) - set(MODELS)) if name in total}


def short(number):
    return "%.1fM" % (number / 1e6) if number >= 999500 else "%.0fk" % (number / 1e3) if number >= 1000 else str(number)


def usage_lines(total):
    return ["%s: %s written, %s read new, %s read again" % (n, short(t[3]), short(t[1]), short(t[2])) for n, t in total.items()]


def limits_text(limits):
    return ", ".join("%s %d%% (resets %s)" % (x["label"], x["used"], x["resets"]) for x in limits.get("limits", [])) or "not known"


def last_commit_time():
    answer = subprocess.run(["git", "log", "-1", "--format=%ct"], cwd=ROOT, capture_output=True, text=True, **QUIET).stdout.strip()
    return dt.datetime.fromtimestamp(int(answer), dt.timezone.utc) if answer else START


# ---------------------------------------------------------------- for GitHub

MARK = {"done": "✅", "doing": "🔵", "open": "⚪", "blocked": "⛔"}


def status_markdown(calls, limits, tasks):
    now = dt.datetime.now().astimezone()
    out = ["# The slalom AI: status", "", "Made by `tools/slalom_status.py` at every commit; do not edit. **%s**" % now.strftime("%d %B %Y, %H:%M"), ""]
    out += ["**Now:** " + tasks.get("goal", "?"), ""]
    if tasks.get("waiting_for"):
        out += ["**Waiting for you:**", ""] + ["- " + x for x in tasks["waiting_for"]] + [""]
    out += ["## Tasks", "", "| | Task | Who |", "|---|---|---|"]
    out += ["| %s | %s | %s |" % (MARK.get(t.get("state"), "⚪"), t.get("text", "?").replace("|", "/"), t.get("who", "")) for t in tasks.get("tasks", [])]
    out += ["", "## Usage", "", "Plan limits: **%s**" % limits_text(limits), ""]
    for title, since in (("Last 24 hours", now - dt.timedelta(hours=24)), ("Since 17 December 2026", None)):
        out += ["**%s**" % title, "", "| Model | Answers | Written | Read new | Read again (cache) |", "|---|--:|--:|--:|--:|"]
        out += ["| %s | %d | %s | %s | %s |" % (n, t[0], short(t[3]), short(t[1]), short(t[2])) for n, t in add_up(calls, since).items()] + [""]
    out += ["Tokens, from the chats on the PC that made the commit.", "", "## The plan", "", "| | Session | Main work |", "|---|---|---|"]
    out += ["| %s | %d. %s | %s |" % (MARK[s], n, t, m) for n, t, m, s in read_sessions(tasks)]
    out += ["", "✅ done · 🔵 busy · ⚪ open · ⛔ blocked. Details: [tactics_sim_PROGRESS.md](tactics_sim_PROGRESS.md)", ""]
    return "\n".join(out)


def on_work_branch():
    branch = subprocess.run(["git", "branch", "--show-current"], cwd=ROOT, capture_output=True, text=True, **QUIET).stdout.strip()
    return branch.startswith("tactics/")


def before_commit():
    if on_work_branch():
        calls, _ = read_logs()
        save(STATUS, status_markdown(calls, read_limits(), load(TASKS, {})))
        subprocess.run(["git", "add", STATUS], cwd=ROOT, check=False, **QUIET)


def commit_message(path):
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    if not on_work_branch() or "\nUsage since the last commit" in text:
        return
    calls, _ = read_logs()
    lines = usage_lines(add_up(calls, last_commit_time())) or ["no model on this PC"]
    block = "Usage since the last commit (tokens):\n" + "\n".join("- " + x for x in lines) + "\nPlan limits used: " + limits_text(read_limits())
    # Git wants trailers such as Co-Authored-By in the last paragraph.
    body, found, trailers = text.rstrip("\n").rpartition("\n\nCo-Authored-By:")
    save(path, (body + "\n\n" + block + found + trailers if found else text.rstrip("\n") + "\n\n" + block) + "\n")


HOOK = """#!/bin/sh
# Written by tools/slalom_status.py setup: the usage in the commits of the tactics/ branches. Never stops a commit.
[ -f "{script}" ] && "{python}" -I "{script}" {command} "$1" >/dev/null 2>&1
exit 0
"""


def setup():
    folder = subprocess.run(["git", "rev-parse", "--git-path", "hooks"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
    for name, command in (("pre-commit", "before-commit"), ("commit-msg", "commit-message")):
        path = os.path.join(ROOT, folder, name)
        if os.path.exists(path) and "slalom_status.py" not in open(path, encoding="utf-8").read():
            print("There is another %s hook already; left alone: %s" % (name, path))
            continue
        save(path, HOOK.format(python=sys.executable.replace("\\", "/"), script=os.path.abspath(__file__).replace("\\", "/"), command=command))
        os.chmod(path, 0o755)
        print("made", path)


# ---------------------------------------------------------------- the page

STYLE = """
:root{color-scheme:light dark;--page:#f6f6f4;--card:#fff;--ink:#191919;--dim:#666;--line:#e2e2de;--opus:#257de0;--sonnet:#f47230;--haiku:#00b894;--track:#ececE8}
@media(prefers-color-scheme:dark){:root{--page:#111;--card:#191919;--ink:#efefef;--dim:#9c9c9c;--line:#303030;--opus:#338ced;--sonnet:#e76624;--haiku:#00a888;--track:#2a2a2a}}
*{box-sizing:border-box}body{margin:0;background:var(--page);color:var(--ink);font:15px/1.45 system-ui,Segoe UI,sans-serif}
main{max-width:1180px;margin:auto;padding:20px 16px 40px;display:grid;gap:14px;grid-template-columns:repeat(12,minmax(0,1fr))}
header{grid-column:1/-1}h1{font-size:22px;margin:0}h2{font-size:15px;margin:0 0 10px}.dim{color:var(--dim);font-size:13px}
section{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px 16px;min-width:0}
.w12{grid-column:span 12}.w8{grid-column:span 8}.w6{grid-column:span 6}.w4{grid-column:span 4}
@media(max-width:820px){.w8,.w6,.w4{grid-column:1/-1}}
.big{font-size:30px;font-weight:650;line-height:1.1}.meter{height:8px;border-radius:4px;background:var(--track);margin:8px 0 6px;overflow:hidden}
.meter i{display:block;height:100%;background:var(--ink);border-radius:4px}
ul{list-style:none;margin:0;padding:0}li{padding:6px 0;border-top:1px solid var(--line);display:flex;gap:10px;align-items:baseline;overflow-wrap:anywhere}li:first-child{border:0}
li>span:nth-child(3){margin-left:auto;white-space:nowrap}li>span:first-child{flex:none}li>span:nth-child(2){min-width:0}.doing{font-weight:650}.done{color:var(--dim)}
table{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums}th{font-weight:500;color:var(--dim);font-size:13px}th,td{text-align:right;padding:5px 0 5px 10px;border-top:1px solid var(--line)}tr:first-child th{border:0}th:first-child,td:first-child{text-align:left;padding-left:0}
.key{display:inline-block;width:10px;height:10px;border-radius:3px;margin-right:6px}svg{display:block;width:100%;height:auto}svg text{fill:var(--dim);font-size:11px}
.wait{border-left:4px solid var(--ink)}.scroll{overflow-x:auto}
"""
COLOUR = {"Opus 5.5": "var(--opus)", "Sonnet 5.5": "var(--sonnet)", "Haiku 5.5": "var(--haiku)"}


def ago(when):
    minutes = int((dt.datetime.now(dt.timezone.utc) - when).total_seconds() // 60)
    return "just now" if minutes < 1 else "%d min ago" % minutes if minutes < 60 else "%d h %d min ago" % divmod(minutes, 60)


def key(name):
    return '<i class="key" style="background:%s"></i>' % COLOUR.get(name, "var(--dim)")


def hours_chart(calls):
    """What each model wrote per hour over the last 24 hours, stacked."""
    end = dt.datetime.now().astimezone().replace(minute=0, second=0, microsecond=0)
    hours = [end - dt.timedelta(hours=23 - i) for i in range(24)]
    sums = [collections.Counter() for _ in hours]
    for when, name, _, _, out in calls:
        i = 23 - int((end + dt.timedelta(hours=1) - when).total_seconds() // 3600)
        if 0 <= i < 24:
            sums[i][name] += out
    top = max([sum(s.values()) for s in sums] + [1])
    parts, width, height = [], 40, 150
    for i, (hour, total) in enumerate(zip(hours, sums)):
        x, y = 8 + i * width, 20 + height
        for name in MODELS:
            if total[name]:
                tall = max(total[name] / top * height, 2)
                y -= tall
                parts.append('<rect x="%d" y="%.1f" width="24" height="%.1f" rx="3" fill="%s"><title>%s, %s: %s tokens written</title></rect>'
                             % (x, y, max(tall - 2, 1), COLOUR[name], hour.strftime("%H:00"), name, format(total[name], ",")))
        if total and sum(total.values()) == top:
            parts.append('<text x="%d" y="%.1f" text-anchor="middle">%s</text>' % (x + 12, y - 5, short(top)))
        if i % 3 == 2:
            parts.append('<text x="%d" y="190" text-anchor="middle">%s</text>' % (x + 12, hour.strftime("%H:00")))
    return ('<svg viewBox="0 0 968 196" role="img" aria-label="Tokens written per hour and model"><line x1="0" x2="968" y1="170" y2="170" stroke="var(--line)"/>%s</svg>'
            % "".join(parts))


def page(calls, events, limits, tasks, jobs):
    e, now = html.escape, dt.datetime.now().astimezone()
    last = events[-1][0] if events else START
    busy = (now - last).total_seconds() < 240 or bool(jobs)
    cards = ['<header><h1>The slalom AI: %s</h1><div class="dim">%s Page made %s; it refreshes itself.</div></header>'
             % ("working" if busy else "quiet", ("Running: " + e(", ".join(jobs)) + ". ") if jobs else "Last action %s. " % ago(last), now.strftime("%H:%M:%S"))]
    cards.append('<section class="w12"><h2>Now</h2><div style="font-size:18px">%s</div></section>' % e(tasks.get("goal", "Nothing written down yet")))
    if tasks.get("waiting_for"):
        cards.append('<section class="w12 wait"><h2>Waiting for you</h2><ul>%s</ul></section>' % "".join("<li>%s</li>" % e(x) for x in tasks["waiting_for"]))
    items = "".join('<li class="%s"><span>%s</span><span>%s</span><span class="dim">%s</span></li>'
                    % (e(t.get("state", "open")), MARK.get(t.get("state"), "⚪"), e(t.get("text", "?")), e(t.get("who", ""))) for t in tasks.get("tasks", []))
    cards.append('<section class="w8"><h2>Tasks of this session</h2><ul>%s</ul></section>' % (items or "<li>None yet</li>"))
    meters = "".join('<div style="margin-bottom:14px"><div class="dim">%s</div><div class="big">%d%%</div><div class="meter"><i style="width:%d%%"></i></div><div class="dim">resets %s</div></div>'
                     % (e(x["label"]), x["used"], min(x["used"], 100), e(x["resets"])) for x in limits.get("limits", []))
    age = " Read at %s." % dt.datetime.fromtimestamp(limits["at"]).strftime("%H:%M") if limits.get("at") else ""
    cards.append('<section class="w4"><h2>Your plan\'s limits used</h2>%s<div class="dim">From Claude Code\'s /usage.%s</div></section>' % (meters or "Not known", age))
    legend = " &nbsp; ".join(key(n) + n for n in MODELS)
    cards.append('<section class="w12"><h2>Written per hour, last 24 hours (tokens)</h2><div class="dim" style="margin-bottom:6px">%s</div>%s</section>' % (legend, hours_chart(calls)))
    for title, since in (("Usage, last 24 hours", now - dt.timedelta(hours=24)), ("Usage since 17 December", None)):
        rows = "".join("<tr><td>%s%s</td><td>%d</td><td>%s</td><td>%s</td><td>%s</td></tr>" % (key(n), e(n), t[0], short(t[3]), short(t[1]), short(t[2])) for n, t in add_up(calls, since).items())
        cards.append('<section class="w6"><h2>%s</h2><div class="scroll"><table><tr><th>Model</th><th>Answers</th><th>Written</th><th>Read new</th><th>Read again</th></tr>%s</table></div></section>' % (title, rows))
    feed = "".join('<li><span class="dim">%s</span><span>%s%s</span></li>' % (w.astimezone().strftime("%H:%M"), key(n), e(t[:170])) for w, n, t in reversed(events[-14:]))
    cards.append('<section class="w6"><h2>Last actions</h2><ul>%s</ul></section>' % feed)
    plan = "".join('<li class="%s"><span>%s</span><span>%d. %s</span><span class="dim">%s</span></li>' % (s, MARK[s], n, e(t), e(m)) for n, t, m, s in read_sessions(tasks))
    cards.append('<section class="w6"><h2>The plan</h2><ul>%s</ul></section>' % plan)
    return ('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><meta http-equiv="refresh" content="%d">'
            '<title>Slalom AI status</title><style>%s</style><main>%s</main></html>' % (REFRESH_S, STYLE, "".join(cards)))


def make_page():
    calls, events = read_logs()
    limits, tasks = read_limits(), load(TASKS, {})
    save(PAGE, page(calls, events, limits, tasks, running()))
    return calls, limits


def main(argv):
    command = argv[0] if argv else "once"
    if command == "once":
        calls, limits = make_page()
        print("Since 17 December 2026:\n  " + "\n  ".join(usage_lines(add_up(calls))))
        print("Plan limits used: " + limits_text(limits) + "\nPage: " + PAGE)
    elif command == "watch":
        if os.path.exists(PAGE) and time.time() - os.path.getmtime(PAGE) < REFRESH_S * 2:
            print("The page is kept fresh already.")
            return
        print("Keeping the page fresh: %s\nClose this window to stop." % PAGE, flush=True)
        while True:
            try:
                make_page()
            except (OSError, ValueError) as problem:  # a file being written: the next round has it
                print(time.strftime("%H:%M:%S"), problem, flush=True)
            time.sleep(REFRESH_S)
    elif command == "setup":
        setup()
    elif command == "before-commit":
        before_commit()
    elif command == "commit-message":
        commit_message(argv[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
