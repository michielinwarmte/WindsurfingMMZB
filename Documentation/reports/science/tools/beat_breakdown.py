"""Where a race's beats lose time: steady sailing against the turns (the tacks and the roundings).

Reads a race's board CSV (run_race.gd writes <out_dir>/<board>.csv: race_time_s, x_m, z_m, heading_deg,
speed_ms, next_step, doing, ...) and splits each beat (the steps whose rows say "beat": T1's legs 1 and 3)
into rows sailed steadily on a tack and rows turning. The upwind direction is taken from the race itself:
from where the board is at the gun to where it rounds mark 1 (T1's mark 1 lies straight upwind of the start).

  steady: the heading within STEADY_DEG of that tack's median heading on that beat
  turning: every other row of the beat (tacks, bearing off round a mark, big course changes)

For each beat: its time, the steady rows' time, mean speed and VMG (metres a second made upwind along the
axis), the turning rows' time and what they made upwind, the number of tacks, and the time the turns cost
against sailing the same upwind distance at the steady VMG.

Usage: python -I beat_breakdown.py <race folder or CSV> [<more> ...] [--board=all-rounder]
"""
import csv
import math
import os
import sys

STEADY_DEG = 12.0
# A tack is counted when the heading has stayed on the new side of the wind this long (s), so a wobble
# through the wind is not a tack.
TACK_HOLD_S = 3.0


def read_rows(path):
    with open(path, newline="") as f:
        return [r for r in csv.DictReader(f)]


def signed_diff_deg(a, b):
    """a - b, wrapped to -180..180."""
    return (a - b + 180.0) % 360.0 - 180.0


def median(values):
    v = sorted(values)
    n = len(v)
    if n == 0:
        return float("nan")
    return v[n // 2] if n % 2 else 0.5 * (v[n // 2 - 1] + v[n // 2])


def upwind_axis(rows):
    """Unit vector (x, z) from the board at the gun to the board where it rounds mark 1."""
    at_gun = next(r for r in rows if float(r["race_time_s"]) >= 0.0)
    at_mark = next(r for r in rows if r["next_step"] == "2")
    dx = float(at_mark["x_m"]) - float(at_gun["x_m"])
    dz = float(at_mark["z_m"]) - float(at_gun["z_m"])
    length = math.hypot(dx, dz)
    return dx / length, dz / length


def bearing_of(ux, uz):
    """The compass bearing of a direction in game axes (north is -Z, east is +X)."""
    return math.degrees(math.atan2(ux, -uz)) % 360.0


def beat_steps(rows):
    """The steps (legs) most of whose rows after the gun say "beat"."""
    count = {}
    beat = {}
    for r in rows:
        if float(r["race_time_s"]) < 0.0:
            continue
        s = r["next_step"]
        count[s] = count.get(s, 0) + 1
        beat[s] = beat.get(s, 0) + (1 if r["doing"].startswith("beat") else 0)
    return [s for s in count if beat[s] > count[s] / 2]


def analyse_beat(rows, step, axis):
    leg = [r for r in rows if r["next_step"] == step and float(r["race_time_s"]) >= 0.0]
    axis_bearing = bearing_of(*axis)
    rel = [signed_diff_deg(float(r["heading_deg"]), axis_bearing) for r in leg]
    port = median([a for a in rel if a > 0.0])
    starboard = median([a for a in rel if a < 0.0])
    out = {"time": 0.0, "steady_t": 0.0, "steady_up": 0.0, "steady_speed_t": 0.0, "turn_t": 0.0,
           "turn_up": 0.0, "tacks": 0}
    side = 0
    side_since = None
    pending = 0
    for i in range(1, len(leg)):
        a, b = leg[i - 1], leg[i]
        dt = float(b["race_time_s"]) - float(a["race_time_s"])
        up = (float(b["x_m"]) - float(a["x_m"])) * axis[0] + (float(b["z_m"]) - float(a["z_m"])) * axis[1]
        out["time"] += dt
        middle = port if rel[i] > 0.0 else starboard
        if abs(rel[i] - middle) <= STEADY_DEG:
            out["steady_t"] += dt
            out["steady_up"] += up
            out["steady_speed_t"] += float(b["speed_ms"]) * dt
        else:
            out["turn_t"] += dt
            out["turn_up"] += up
        # Tacks: the side of the wind the heading is on, held for TACK_HOLD_S.
        now = 1 if rel[i] > 0.0 else -1
        if now != pending:
            pending = now
            side_since = float(b["race_time_s"])
        elif side != pending and float(b["race_time_s"]) - side_since >= TACK_HOLD_S:
            if side != 0:
                out["tacks"] += 1
            side = pending
    vmg = out["steady_up"] / out["steady_t"] if out["steady_t"] > 0 else float("nan")
    out["steady_vmg"] = vmg
    out["steady_speed"] = out["steady_speed_t"] / out["steady_t"] if out["steady_t"] > 0 else float("nan")
    out["turn_cost"] = out["turn_t"] - (out["turn_up"] / vmg if vmg > 0 else 0.0)
    out["half_angle"] = 0.5 * (port - starboard)
    return out


def main(argv):
    board = "all-rounder"
    paths = []
    for a in argv:
        if a.startswith("--board="):
            board = a.split("=", 1)[1]
        else:
            paths.append(a)
    print("race | beat | time s | steady s, speed m/s, VMG m/s, half the tacking angle deg (heading) | turning s, "
          "made up m | tacks | turns cost s")
    for p in paths:
        path = os.path.join(p, board + ".csv") if os.path.isdir(p) else p
        rows = read_rows(path)
        axis = upwind_axis(rows)
        name = os.path.basename(os.path.dirname(path)) if os.path.isdir(p) else path
        for step in beat_steps(rows):
            o = analyse_beat(rows, step, axis)
            print("%s | %s | %.1f | %.1f, %.2f, %.3f, %.1f | %.1f, %.0f | %d | %.1f" % (
                name, step, o["time"], o["steady_t"], o["steady_speed"], o["steady_vmg"], o["half_angle"],
                o["turn_t"], o["turn_up"], o["tacks"], o["turn_cost"]))


if __name__ == "__main__":
    main(sys.argv[1:])
