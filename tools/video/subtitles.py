"""Fetch the subtitles (captions) of every YouTube video the project uses, as text, without the videos.

  python -I tools/video/subtitles.py [--only=13,15] [--force] [--raw_dir=<folder>] [--show]

Which videos: every numbered row of Documentation/reports/video/INDEX.md (01, 02, ...), plus
every other YouTube link in Documentation/ (named src_<id>, with the file that cites it).

What it writes, in git, per video into Documentation/reports/video/subtitles/<nn>_<id>/:
  info.json        what YouTube says about the video: title, channel, date, length, chapters,
                   description, tags and which caption tracks exist (no stream addresses)
  <id>.<lang>.txt  what is SAID, one line per caption, "m:ss text": the English track and the
                   original language's own track
and Documentation/reports/video/subtitles/summary.json for all of them.

Only speech is stored. Auto captions also turn the music under a video into text (song
lyrics): those carry nothing for the game and may not be published in this public repository.
Which stretches of a video are speech is set by hand in tools/video/subtitle_speech.json, after
reading the captions once (--show prints them all; nothing is stored for a video until its
stretches are set). The facts the speech gives, with their times, are in
Documentation/reports/video/SUBTITLES.md.

--raw_dir keeps the fetched caption files (.vtt) in that folder and reuses them on the next run
(a throw-away folder for the session that reads them; the default is a temporary folder that is
deleted). --force fetches again.

Needs yt-dlp (pip install --user yt-dlp). It is run as `python -m yt_dlp` without -I, because
yt-dlp lives in the user's site-packages. YouTube's auto captions are speech recognition: names
and numbers can be misheard, so a fact is checked by ear or against the pictures before use.
"""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
INDEX = os.path.join(REPO, "Documentation", "reports", "video", "INDEX.md")
OUT = os.path.join(REPO, "Documentation", "reports", "video", "subtitles")
DOCS = os.path.join(REPO, "Documentation")
SPEECH = os.path.join(REPO, "tools", "video", "subtitle_speech.json")

# A YouTube link: watch?v=<id>, shorts/<id> or youtu.be/<id>; an id is 11 characters.
YOUTUBE_ID = re.compile(r"(?:youtube\.com/(?:watch\?v=|shorts/)|youtu\.be/)([A-Za-z0-9_-]{11})")
# A numbered row of the index's table: "| 07 | [UE9JXU4x1b4](https://...) | ..."
INDEX_ROW = re.compile(r"^\| (\d\d) \| \[([A-Za-z0-9_-]{11})\]")

# The caption tracks to fetch: English (YouTube's speech recognition, or translated to English
# when the video speaks another language) and the video's own language's track, which yt-dlp
# names "<language>-orig". Not every "-orig" track: a video with dubbed sound tracks lists
# twenty of them, and asking for all makes YouTube refuse ("too many requests").
PAUSE_S = 4  # between videos; YouTube answers "too many requests" when asked too fast
# Caption lines that only mark a sound, not words.
SOUND_MARK = re.compile(r"^\[(music|applause|laughter|foreign|__)\]$", re.IGNORECASE)


def videos_to_fetch():
    """[(name, id, where it is cited)]: the index's numbered videos first, then the others."""
    videos, seen = [], set()
    with open(INDEX, encoding="utf-8") as f:
        for line in f:
            m = INDEX_ROW.match(line)
            if m and m.group(2) not in seen:
                seen.add(m.group(2))
                videos.append((f"{m.group(1)}_{m.group(2)}", m.group(2), "Documentation/reports/video/INDEX.md"))
    for folder, _dirs, files in os.walk(DOCS):
        if os.path.abspath(folder).startswith(os.path.abspath(OUT)):
            continue
        for name in sorted(files):
            if not name.endswith(".md"):
                continue
            path = os.path.join(folder, name)
            with open(path, encoding="utf-8", errors="replace") as f:
                for vid in YOUTUBE_ID.findall(f.read()):
                    if vid not in seen:
                        seen.add(vid)
                        videos.append((f"src_{vid}", vid, os.path.relpath(path, REPO).replace("\\", "/")))
    return videos


def yt_dlp(args):
    """Run yt-dlp (from the user's site-packages, so not with -I); return its output."""
    run = subprocess.run([sys.executable, "-m", "yt_dlp", "--no-warnings", *args],
                         capture_output=True, text=True, encoding="utf-8", errors="replace")
    return run.returncode, run.stdout, run.stderr


def vtt_lines(vtt_path):
    """[(seconds, text)], one per caption line. Auto captions repeat each line as they roll on;
    a line already seen is skipped, and so are marks like [Music]."""
    lines, seen, t = [], set(), 0
    with open(vtt_path, encoding="utf-8", errors="replace") as f:
        for raw in f:
            m = re.match(r"(\d\d):(\d\d):(\d\d)\.\d+ -->", raw)
            if m:
                t = int(m.group(1)) * 3600 + int(m.group(2)) * 60 + int(m.group(3))
                continue
            text = re.sub(r"<[^>]+>", "", raw).replace("&gt;", ">").replace("&amp;", "&").strip()
            if (not text or text.startswith(("WEBVTT", "Kind:", "Language:"))
                    or SOUND_MARK.match(text) or text in seen):
                continue
            seen.add(text)
            lines.append((t, text))
    return lines


def stamp(seconds):
    return f"{seconds // 60}:{seconds % 60:02d}"


def in_speech(t, stretches):
    """stretches: "all", or [[from_s, to_s], ...] where people talk."""
    if stretches == "all":
        return True
    return any(a <= t <= b for a, b in stretches)


def fetch(name, vid, cited_in, speech, raw_dir, force, show):
    folder = os.path.join(OUT, name)
    os.makedirs(folder, exist_ok=True)
    info_path = os.path.join(folder, "info.json")
    url = f"https://www.youtube.com/watch?v={vid}"
    row = {"name": name, "id": vid, "url": url, "cited_in": cited_in}

    # 1. What YouTube says about the video (one request), kept without the stream addresses.
    if force or not os.path.exists(info_path):
        code, out, err = yt_dlp(["-J", "--skip-download", url])
        if code != 0:
            row["error"] = err.strip().splitlines()[-1] if err.strip() else f"exit {code}"
            return row
        info = json.loads(out)
        keep = {k: info.get(k) for k in ("id", "title", "channel", "upload_date", "duration",
                                          "language", "chapters", "description", "tags")}
        keep["subtitles"] = sorted(info.get("subtitles") or {})
        keep["automatic_captions_orig"] = sorted(k for k in (info.get("automatic_captions") or {})
                                                 if k.endswith("-orig"))
        with open(info_path, "w", encoding="utf-8") as f:
            json.dump(keep, f, ensure_ascii=False, indent=1)
    with open(info_path, encoding="utf-8") as f:
        info = json.load(f)
    row.update({"title": info.get("title"), "duration_s": info.get("duration"),
                "language": info.get("language"), "manual_tracks": info.get("subtitles"),
                "original_tracks": info.get("automatic_captions_orig"),
                "chapters": [[round(c["start_time"]), c["title"]] for c in info.get("chapters") or []]})
    if not info.get("subtitles") and not info.get("automatic_captions_orig"):
        row["note"] = "no captions on YouTube"
        return row

    # 2. The caption tracks (no video, no sound), into the raw folder.
    raw = os.path.join(raw_dir, name)
    os.makedirs(raw, exist_ok=True)
    # The video's own track ("<language>-orig"), plus English when the video speaks another
    # language. Not the translated "en" track of an English video: it only repeats "en-orig",
    # and YouTube limits translated tracks harder ("too many requests", 14 Dec 2026).
    own = (info.get("language") or "en").split("-")[0]
    origs = info.get("automatic_captions_orig") or []
    wanted = [t for t in (f"{own}-orig", "en-orig") if t in origs] or ["en"]
    if own != "en" and "en-orig" not in wanted:
        wanted.append("en")
    sub_langs = ",".join(dict.fromkeys(wanted + (info.get("subtitles") or [])))
    if force or not any(p.endswith(".vtt") for p in os.listdir(raw)):
        code, _out, err = yt_dlp(["--skip-download", "--write-subs", "--write-auto-subs",
                                  "--sub-langs", sub_langs, "--sub-format", "vtt",
                                  "--sleep-subtitles", "2", "-o", os.path.join(raw, "%(id)s.%(ext)s"),
                                  url])
        if code != 0 and "429" in err:
            if any(p.endswith(".vtt") for p in os.listdir(raw)):
                row["refused"] = "YouTube refused some tracks (too many requests); the others are in"
            else:
                row["error"] = "YouTube said too many requests: run again later with --only=" + vid

    # 3. Each track: print it all with --show; store only the speech.
    stretches = (speech.get(name) or {}).get("speech")
    row["speech"] = stretches
    row["tracks"] = {}
    stored = {}  # the speech already stored, by track: an identical track is not stored twice
    # The original language's track first ("-orig"), then the English one.
    for vtt in sorted((p for p in os.listdir(raw) if p.endswith(".vtt")),
                      key=lambda p: (not p.endswith("-orig.vtt"), p)):
        lang = vtt[len(vid) + 1:-4]
        lines = vtt_lines(os.path.join(raw, vtt))
        if show:
            print(f"--- {name} {lang} ({len(lines)} lines)")
            for t, text in lines:
                print(f"{stamp(t)} {text}")
        kept = [] if stretches is None else [(t, s) for t, s in lines if in_speech(t, stretches)]
        txt = f"{vid}.{lang}.txt"
        path = os.path.join(folder, txt)
        same = next((other for other, words in stored.items() if words == kept), None) if kept else None
        if same:
            if os.path.exists(path):
                os.remove(path)
            row["tracks"][lang] = {"lines": len(lines), "speech_lines": len(kept), "same_as": same}
            continue
        stored[lang] = kept
        if kept:
            with open(path, "w", encoding="utf-8") as f:
                f.write("".join(f"{stamp(t)} {s}\n" for t, s in kept))
        elif os.path.exists(path):
            os.remove(path)  # the stretches changed: no speech left in this track
        row["tracks"][lang] = {"lines": len(lines), "speech_lines": len(kept),
                               "file": f"{name}/{txt}" if kept else None}
    if stretches is None:
        row["note"] = "speech stretches not set yet: read with --show, then add to subtitle_speech.json"
    return row


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--only", default="", help="comma-separated numbers or ids, e.g. 13,15")
    ap.add_argument("--force", action="store_true", help="fetch again even if already there")
    ap.add_argument("--raw_dir", default="", help="keep the fetched .vtt files here and reuse them")
    ap.add_argument("--show", action="store_true", help="print every caption line, to read")
    a = ap.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    with open(SPEECH, encoding="utf-8") as f:
        speech = json.load(f)
    wanted = [w for w in a.only.split(",") if w]
    videos = [v for v in videos_to_fetch()
              if not wanted or any(v[0].startswith(w) or v[1] == w for w in wanted)]
    os.makedirs(OUT, exist_ok=True)
    summary_path = os.path.join(OUT, "summary.json")
    summary = {}
    if os.path.exists(summary_path):
        with open(summary_path, encoding="utf-8") as f:
            summary = {r["name"]: r for r in json.load(f)}
    with tempfile.TemporaryDirectory() as tmp:
        raw_dir = a.raw_dir or tmp
        for i, (name, vid, cited_in) in enumerate(videos):
            if i:
                time.sleep(PAUSE_S)
            row = fetch(name, vid, cited_in, speech, raw_dir, a.force, a.show)
            summary[name] = row
            tracks = ", ".join(f"{k} {v['speech_lines']}/{v['lines']} lines spoken"
                               for k, v in row.get("tracks", {}).items())
            print(f"{name}: {row.get('error') or row.get('note') or tracks or 'no tracks'}")
    with open(summary_path, "w", encoding="utf-8") as f:
        json.dump(sorted(summary.values(), key=lambda r: r["name"]), f, ensure_ascii=False, indent=1)
    print(f"wrote {os.path.relpath(summary_path, REPO)} ({len(summary)} videos)")


if __name__ == "__main__":
    main()
