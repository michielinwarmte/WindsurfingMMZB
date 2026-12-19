"""Parity test 3 (SPEC.md 12.3): the same scripted string of intents sailed from the same drop in the game (Game/dev/
parity_behaviour.gd, the real board with the intent driver) and in the fork's board (board.py with the card in
Game/config/board_card.json). Open water, a steady wind from 270 deg, flat sea, no gusts; the drop: the origin, at rest,
100 deg off the wind on starboard tack. One intent every 0.5 s for 60 s. Positions after 30 s within 10 m is green.

    python -I tools/parity/parity_behaviour.py make <folder>      writes script_1..3.json
    (Godot, for each script and wind: tools/godot.sh --headless --path Game -s res://dev/parity_behaviour.gd --
            --script=<folder>/script_1.json --wind_kt=18 --out=<folder>/game_s1_w18.csv)
    python -I tools/parity/parity_behaviour.py compare <folder>   sails the fork and prints the table

The line crossing (the time the start line is crossed) is not compared: this test has no start line.
"""

import json
import os
import sys

import jax
import jax.numpy as jnp
import numpy as np

from sail_env.windsurf import board as boardlib
from sail_env.windsurf import card as cardlib

KNOT = 1852.0 / 3600.0
WIND_FROM = 270.0
HEADING_OFF = 100.0
DECISIONS = 120   # 60 s
NAMES = {"hold": 0, "head_up_5": 1, "head_up_15": 2, "bear_away_5": 3, "bear_away_15": 4, "gybe_now": 5, "hold_back": 6, "full_power": 7}
# (second, intent) events; every other decision is "hold".
SCRIPTS = {
    1: [(0, "full_power"), (8, "bear_away_15"), (8.5, "bear_away_15"), (16, "hold_back"), (22, "full_power"), (28, "head_up_5"),
        (34, "gybe_now"), (50, "bear_away_5")],
    2: [(0, "full_power"), (5, "head_up_15"), (12, "head_up_15"), (20, "bear_away_15"), (20.5, "bear_away_15"),
        (21, "bear_away_15"), (28, "hold_back"), (34, "full_power"), (38, "bear_away_15"), (44, "gybe_now")],
    3: [(0, "bear_away_15"), (6, "bear_away_15"), (12, "bear_away_15"), (18, "gybe_now"), (28, "head_up_15"), (40, "hold_back"),
        (46, "full_power"), (52, "gybe_now")],
}
WINDS = (14, 18, 24)


def script_intents(events):
    intents = [NAMES["hold"]] * DECISIONS
    for second, name in events:
        intents[int(round(second / 0.5))] = NAMES[name]
    return intents


def make(folder):
    os.makedirs(folder, exist_ok=True)
    for k, events in SCRIPTS.items():
        with open(os.path.join(folder, "script_%d.json" % k), "w", encoding="utf-8") as f:
            json.dump({"intents": script_intents(events), "events": [[s, n] for s, n in events]}, f)
    print("wrote %d scripts to %s" % (len(SCRIPTS), folder))


def fork_run(intents, wind_kt, u_off=0.99):
    """The fork's board sailed through the intents: rows of (t, e, n, heading, speed, planing, wanted_off)."""
    table, _, _ = cardlib.load_table()
    f = {k: jnp.float32(v) for k, v in (("k_v", 1), ("delta", 0), ("g", 1), ("k_t", 1), ("k_r", 1), ("k_f", 1))}
    s_ms = wind_kt * KNOT
    bc = boardlib.board_card(table, cardlib.SEAS.index("flat"), s_ms, f, KNOT)
    h0 = (WIND_FROM - HEADING_OFF) % 360.0
    b = boardlib.new_board([0.0, 0.0], h0, 0.0, False, 1.0, HEADING_OFF)
    step = jax.jit(lambda bb, uo: boardlib.substep(bc, bb, WIND_FROM, WIND_FROM, s_ms, jnp.float32(0.99), uo, KNOT))
    apply = jax.jit(lambda bb, i: boardlib.apply_intent(bb, i, WIND_FROM))
    rows = []
    for k, intent in enumerate(intents + [0]):
        rows.append((k * 0.5, float(b.p[0]), float(b.p[1]), float(b.h), float(b.v), float(b.planing), float(b.wanted_off), float(b.gybing)))
        if k == len(intents):
            break
        b = apply(b, intent)
        for _ in range(5):
            b = step(b, jnp.float32(u_off))
    return np.asarray(rows)


def read_game(path):
    rows = []
    for line in open(path, encoding="utf-8").read().strip().split("\n")[1:]:
        v = line.split(",")
        rows.append([float(v[0]), float(v[1]), float(v[2]), float(v[3]), float(v[4]), float(v[5]), float(v[7]), float(v[8])])
    return np.asarray(rows)


def wrap(a):
    return (a + 180.0) % 360.0 - 180.0


def compare(folder):
    print("Parity test 3 (behaviour): the same intents from the same drop; game = the real board, fork = board.py")
    worst30 = 0.0
    results = []
    for k in SCRIPTS:
        intents = json.load(open(os.path.join(folder, "script_%d.json" % k)))["intents"]
        for wind in WINDS:
            path = os.path.join(folder, "game_s%d_w%d.csv" % (k, wind))
            if not os.path.exists(path):
                print("  script %d, %d kt: no game run" % (k, wind))
                continue
            game = read_game(path)
            fork = fork_run(intents, wind)
            n = min(len(game), len(fork))
            game, fork = game[:n], fork[:n]
            dist = np.hypot(game[:, 1] - fork[:, 1], game[:, 2] - fork[:, 2])
            at30 = int(round(30.0 / 0.5))
            d_speed = np.abs(game[:, 4] - fork[:, 4])
            d_head = np.abs(wrap(game[:, 3] - fork[:, 3]))
            worst30 = max(worst30, dist[at30])
            results.append((k, wind, dist[at30], dist.max(), d_speed.mean(), d_speed.max(), d_head.mean(), d_head.max(), game, fork, dist))
            print("  script %d, %2d kt: position gap at 30 s %6.1f m (%s), at 60 s %6.1f m | speed gap mean %.2f max %.2f m/s | "
                  "heading gap mean %.1f max %.1f deg | game %s fork %s at 30 s (speed %.1f/%.1f m/s)" % (
                      k, wind, dist[at30], "green" if dist[at30] <= 10 else "RED", dist[-1], d_speed.mean(), d_speed.max(),
                      d_head.mean(), d_head.max(), "planing" if game[at30, 5] > 0.5 else "slow",
                      "planing" if fork[at30, 5] > 0.5 else "slow", game[at30, 4], fork[at30, 4]))
    print("largest position gap at 30 s: %.1f m -> %s (limit 10 m)" % (worst30, "GREEN" if worst30 <= 10 else "RED"))
    # The traces, every 4 s, for the reader who wants to see where they part.
    for k, wind, d30, dmax, sm, sx, hm, hx, game, fork, dist in results:
        print("")
        print("script %d, %d kt   (t: game speed/heading/planing | fork speed/heading/planing | position gap)" % (k, wind))
        for i in range(0, len(game), 8):
            print("  t=%4.0f s: %5.2f %6.1f %d | %5.2f %6.1f %d | %6.1f m   wanted_off game %5.0f fork %5.0f" % (
                game[i, 0], game[i, 4], game[i, 3], game[i, 5], fork[i, 4], fork[i, 3], fork[i, 5], dist[i], game[i, 6], fork[i, 6]))
    return 0 if worst30 <= 10 else 1


if __name__ == "__main__":
    sys.exit(make(sys.argv[2]) if sys.argv[1] == "make" else compare(sys.argv[2]))
