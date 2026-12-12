"""Two runs of the realism suite side by side: the falls per ride and per start, and how the board
sails between the falls.

Usage (from the repo root):
    python -I Documentation/reports/science/tools/compare_realism_runs.py <run folder A> <run folder B> [first fresh start]

A run folder is what `tools/realism.sh --run=<name>` writes: .sim_output/realism/<name>/ with rides.csv
and traces/. The optional third argument is the first start number that was not in an earlier, smaller
run: when rides were picked for a second look because their counts moved in that earlier run, only the
starts from there on are a fair test (the earlier ones are the same rides again).

Table 1, per ride: the falls of every start in a row (one digit per start), the sum, the mean speed and
the share of the time on the plane, A then B. Then the paired difference over all starts with a sign test.
Table 2, per ride, from the traces (10 rows a second), only while the sailor is sailing and after the
first 15 s: seconds sailed, the share of that in the air (no wet length), the speed, the speed while on
the plane, the share on the plane, the spread of heel and of pitch, the friction and its area.
"""
import collections
import csv
import glob
import math
import os
import sys

KNOT_MS = 0.514444


def load_rides(folder):
    rides = collections.OrderedDict()
    with open(os.path.join(folder, "rides.csv"), newline="") as handle:
        for row in csv.DictReader(handle):
            rides.setdefault(row["ride"], []).append(row)
    return rides


def sailing_stats(folder, ride):
    count = 0
    in_air = 0
    planing = 0
    speed_sum = 0.0
    speed_planing_sum = 0.0
    friction_sum = 0.0
    area_sum = 0.0
    heels = []
    pitches = []
    for path in sorted(glob.glob(os.path.join(folder, "traces", ride + "_s*.csv"))):
        with open(path, newline="") as handle:
            rows = list(csv.DictReader(handle))
        if not rows:
            continue
        sailing = rows[0]["sailor_state"]
        for row in rows:
            if row["sailor_state"] != sailing or float(row["time_s"]) < 15.0:
                continue
            count += 1
            speed = float(row["speed_ms"]) / KNOT_MS
            speed_sum += speed
            if float(row["wetted_length_m"]) <= 0.001:
                in_air += 1
            if float(row["planing_ratio"]) > 0.5:
                planing += 1
                speed_planing_sum += speed
            friction_sum += float(row["hull_friction_n"])
            area_sum += float(row["friction_area_m2"])
            heels.append(float(row["heel_deg"]))
            pitches.append(float(row["pitch_deg"]))
    if count == 0:
        return None

    def spread(values):
        mean = sum(values) / len(values)
        return math.sqrt(sum((v - mean) ** 2 for v in values) / len(values))

    return (count / 10.0, 100.0 * in_air / count, speed_sum / count, speed_planing_sum / max(planing, 1),
            100.0 * planing / count, spread(heels), spread(pitches), friction_sum / count, area_sum / count)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 1
    folder_a, folder_b = sys.argv[1], sys.argv[2]
    fresh_from = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    a, b = load_rides(folder_a), load_rides(folder_b)
    print("A = %s\nB = %s" % (folder_a, folder_b))
    print("")
    print("Table 1: falls per start (one digit each), the sum, the mean speed (kn) and the time on the plane (%)")
    print("%-22s %-12s %4s | %-12s %4s | fresh A  B | speed A -> B  | planing A -> B" % ("ride", "A per start", "sum", "B per start", "sum"))
    pairs = []
    fresh_pairs = []
    for ride in a:
        if ride not in b:
            continue
        falls_a = [int(r["falls"]) for r in a[ride]]
        falls_b = [int(r["falls"]) for r in b[ride]]
        starts = [int(r["start"]) for r in a[ride]]
        speed_a = sum(float(r["speed_kn"]) for r in a[ride]) / len(falls_a)
        speed_b = sum(float(r["speed_kn"]) for r in b[ride]) / len(falls_b)
        plane_a = sum(float(r["planing_share_pct"]) for r in a[ride]) / len(falls_a)
        plane_b = sum(float(r["planing_share_pct"]) for r in b[ride]) / len(falls_b)
        fresh_a = sum(f for f, s in zip(falls_a, starts) if s >= fresh_from)
        fresh_b = sum(f for f, s in zip(falls_b, starts) if s >= fresh_from)
        pairs += list(zip(falls_a, falls_b))
        fresh_pairs += [(x, y) for x, y, s in zip(falls_a, falls_b, starts) if s >= fresh_from]
        print("%-22s %-12s %4d | %-12s %4d |   %3d %3d | %5.1f -> %5.1f | %3.0f -> %3.0f" % (
            ride, "".join(str(min(f, 9)) for f in falls_a), sum(falls_a), "".join(str(min(f, 9)) for f in falls_b), sum(falls_b),
            fresh_a, fresh_b, speed_a, speed_b, plane_a, plane_b))
    for name, chosen in (("all starts", pairs), ("starts from %d on" % fresh_from, fresh_pairs)):
        if not chosen:
            continue
        diffs = [y - x for x, y in chosen]
        n = len(diffs)
        mean = sum(diffs) / n
        sd = math.sqrt(sum((d - mean) ** 2 for d in diffs) / max(n - 1, 1))
        more = sum(1 for d in diffs if d > 0)
        fewer = sum(1 for d in diffs if d < 0)
        tied = more + fewer
        p = 1.0
        if tied > 0:
            p = min(1.0, 2.0 * sum(math.comb(tied, i) for i in range(0, min(more, fewer) + 1)) / 2 ** tied)
        print("%s: falls %d -> %d over %d rides; rides with a fall %d -> %d; B minus A per ride %.2f (standard error %.2f); more falls in B %d, fewer %d, the same %d; sign test p = %.2f" % (
            name, sum(x for x, _ in chosen), sum(y for _, y in chosen), n, sum(1 for x, _ in chosen if x), sum(1 for _, y in chosen if y),
            mean, sd / math.sqrt(n), more, fewer, n - tied, p))
    print("")
    print("Table 2: between the falls (sailing, after 15 s)")
    print("%-22s run | sailed s | in the air %% | speed kn | speed on the plane | on the plane %% | heel spread | pitch spread | friction N | area m2" % "ride")
    for ride in a:
        for name, folder in (("A", folder_a), ("B", folder_b)):
            stats = sailing_stats(folder, ride)
            if stats is None:
                continue
            print("%-22s  %s  |  %6.0f  |    %4.1f     |  %5.1f   |       %5.1f        |      %3.0f       |    %4.1f     |     %4.1f     |   %4.0f     | %.2f" % ((ride, name) + stats))
    return 0


if __name__ == "__main__":
    sys.exit(main())
