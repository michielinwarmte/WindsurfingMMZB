"""How fast the board gains speed when the skipper goes from its hold, against what the skipper reckons.

Usage: python -I go_gain.py [--wind=mean|felt|felt60] <run> [<run> ...]

--wind picks the wind the boards are grouped by: the race's mean at the gun (gun_mean_kt, the default: the wind the
skipper reckons with), or what the board's own sail felt at the gun (gun_felt_kt) or over the 60 s before (gun_felt_60s_kt).

For every board that went from a hold at 2.5 m/s or slower (no fall, not over early), the time from 2.5 to 6 m/s after
the go, the same span the skipper's gain was measured on (Skipper._acceleration_ms2(): 5.5 s at 12 kt, 2.4 s at 18, 2 s
at 24, on the open water's sea, before 14 December 2026), grouped by the race's mean wind at the gun. Printed per wind
band: the boards, the median time, what the skipper reckons for that wind (3.5 m/s over its gain), and their ratio,
which is the start_accel_share that would make the reckoning match the median. Written 14 December 2026 (NEXT_PLAN.md
step 3e: on the hull's hump drag, H6, the AI's starts came 3 s later).
"""
import csv
import json
import os
import statistics
import sys

SUITE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".sim_output", "suite")
FROM_MS = 2.5
TO_MS = 6.0
BANDS = [(10.0, 14.0), (14.0, 17.0), (17.0, 20.0), (20.0, 23.0), (23.0, 30.0)]


def skipper_gain_ms2(wind_kt):
    """Skipper._acceleration_ms2() at start_accel_share 1 (Godot's lerpf does not clamp; the clampf after it does)."""
    return min(max(0.65 + (1.45 - 0.65) * (wind_kt - 12.0) / 6.0, 0.65), 1.75)


def going(doing):
    return doing.startswith("start: go")


def gain_time(path):
    """Seconds from 2.5 to 6 m/s after the last go from a hold before the gun, or None."""
    rows = []
    with open(path, encoding="utf-8") as f:
        for r in csv.DictReader(f):
            rows.append((float(r["race_time_s"]), r["doing"], float(r["speed_ms"])))
    i_go = None
    for i in range(len(rows) - 1, -1, -1):
        if rows[i][0] > 0.0:
            continue
        if going(rows[i][1]):
            i_go = i
        elif i_go is not None:
            break
    if i_go is None or rows[i_go][2] > FROM_MS:
        return None
    t_from = None
    for t, _d, s in rows[i_go:]:
        if t_from is None and s >= FROM_MS:
            t_from = t
        if t_from is not None and s >= TO_MS:
            return t - t_from
        if t - rows[i_go][0] > 40.0:
            return None
    return None


WIND_KEY = {"mean": "gun_mean_kt", "felt": "gun_felt_kt", "felt60": "gun_felt_60s_kt"}


def board_files(run, wind="mean"):
    for line in open(os.path.join(SUITE, run, "results.jsonl"), encoding="utf-8"):
        if not line.strip():
            continue
        r = json.loads(line)
        for i, b in enumerate(r["boards"]):
            s = b.get("start", {})
            if s.get("ocs") or s.get("ocs_at_gun") or b.get("falls", 0) or s.get("falls_before_gun", 0):
                continue
            path = os.path.join(SUITE, run, r["label"], "hana_%d.csv" % (i + 1))
            if len(r["boards"]) == 1 and not os.path.exists(path):
                path = os.path.join(SUITE, run, r["label"], "hana.csv")
            if os.path.exists(path) and s.get(WIND_KEY[wind]) is not None:
                yield r["drawn"]["water"], float(s[WIND_KEY[wind]]), path


def main(args):
    wind = "mean"
    runs = []
    for a in args:
        if a.startswith("--wind="):
            wind = a.split("=", 1)[1]
        else:
            runs.append(a)
    for run in runs:
        found = []
        for water, wind_kt, path in board_files(run, wind):
            t = gain_time(path)
            if t is not None:
                found.append((water, wind_kt, t))
        print("%s: %d boards went from a hold at %.1f m/s or slower and reached %.1f (grouped by the %s wind)" % (
            run, len(found), FROM_MS, TO_MS, wind))
        print("  wind kt   water  boards  median s  quartiles     skipper reckons s  reckoned / median")
        for water in ("all", "lake", "open"):
            for lo, hi in BANDS:
                ts = [t for w, k, t in found if lo <= k < hi and (water == "all" or w == water)]
                if len(ts) < 3:
                    continue
                ks = [k for w, k, t in found if lo <= k < hi and (water == "all" or w == water)]
                reckoned = (TO_MS - FROM_MS) / skipper_gain_ms2(statistics.median(ks))
                q = statistics.quantiles(ts, n=4) if len(ts) >= 4 else [min(ts), 0, max(ts)]
                print("  %4.0f-%-4.0f %-5s  %5d   %7.1f   %4.1f to %4.1f   %10.1f          %5.2f" % (
                    lo, hi, water, len(ts), statistics.median(ts), q[0], q[-1], reckoned, reckoned / statistics.median(ts)))


if __name__ == "__main__":
    main(sys.argv[1:])
