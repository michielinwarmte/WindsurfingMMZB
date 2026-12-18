"""Shared helpers for the start world's tests: a hand-made board card, a hand-made course, a board sailed alone."""

import copy

import jax
import jax.numpy as jnp

from sail_env.windsurf import board as boardlib
from sail_env.windsurf import card as cardlib
from sail_env.windsurf import game_numbers
from sail_env.windsurf.course import Course, MAX_MARKS, MAX_PLANES
from sail_env.windsurf.geo import dir_of

KNOT = 1852.0 / 3600.0
NUMBERS = game_numbers.load()

# A 14 kt chop block like the preparation's measurements (tactics_sim_PROGRESS.md, 17 December 2026): 10.2 m/s at
# 100 deg; at 130 deg 7.8 planing first and 4.6 got there slowly.
TWA = [40, 45, 50, 60, 70, 80, 90, 100, 105, 110, 115, 120, 125, 130, 135, 140, 150, 165]
SLOW = [4.2, 4.3, 4.8, 6.5, 7.9, 9.3, 10.0, 10.2, 9.5, 8.2, 7.5, 6.9, 5.6, 4.6, 4.3, 4.1, 4.0, 3.6]
FAST = [4.2, 4.3, 4.8, 6.5, 7.9, 9.3, 10.0, 10.2, 9.8, 9.4, 9.0, 8.6, 8.2, 7.8, 7.4, 7.0, 6.5, 6.0]


def block(wind_kt, sea):
    return {
        "wind_kt": wind_kt, "sea": sea, "polar_fast_ms": list(FAST), "polar_slow_ms": list(SLOW),
        "planing_share_fast": [0.0] * 18, "planing_share_slow": [0.0] * 18, "best_reach_twa_deg": 120.0,
        "planing_onset_ms": 7.0, "off_plane_speed_ms": 6.0, "accel_twa_deg": 100.0, "accel_from_ms": 3.0,
        "t_onset_s": 3.0, "t90_from_slow_s": 7.0, "t_hold_down_s": 6.0, "replane_s": 2.0,
        "turn_up_dps": [10.0, 15.0, 15.0, 12.0, 10.0, 10.0, 10.0, 10.0],
        "turn_down_dps": [12.0, 18.0, 20.0, 20.0, 20.0, 20.0, 20.0, 20.0],
        "gybe": {"entry_twa_deg": 115.0, "count": 8, "duration_s": 6.0, "swept_deg": 126.0, "radius_m": 25.0,
                 "kept_share": 0.5, "kept_share_planing": 0.6, "kept_share_off_plane": 0.3, "slowest_ms": 3.0,
                 "off_plane_share": 0.25, "fall_share": 0.0, "cost_s": 6.0},
        "fall_down_s": 4.0,
    }


def hand_card():
    """A complete card (every block the same 14 kt chop block above)."""
    return {"format": "windsurfing-board-card-1", "spec": "slalom-spec-1", "twa_deg": list(map(float, TWA)),
            "turn_speeds_ms": [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0],
            "blocks": [block(w, s) for w in cardlib.WINDS_KT for s in cardlib.SEAS]}


def hand_board_card(card=None, wind_kt=14.0, sea="chop", factors=None):
    card = card or hand_card()
    filled, _ = cardlib.fill_card(copy.deepcopy(card))
    table = cardlib.card_table(filled)
    f = factors or {k: jnp.float32(v) for k, v in boardlib.unit_factors(1).items()}
    f = {k: jnp.asarray(v).reshape(()) for k, v in f.items()}
    return boardlib.board_card(table, cardlib.SEAS.index(sea), wind_kt * KNOT, f, KNOT)


def sail_alone(bc, b, seconds, wind_kt=14.0, w_deg=0.0, on_substep=None, seed=0):
    """A board sailed alone in a steady wind from w_deg; returns the board and the list of boards at every sub-step."""
    s = wind_kt * KNOT
    key = jax.random.PRNGKey(seed)
    step = jax.jit(lambda bb, u1, u2: boardlib.substep(bc, bb, w_deg, w_deg, s, u1, u2, KNOT))
    history = []
    for _ in range(int(round(seconds / boardlib.DT_SUB))):
        key, k1, k2 = jax.random.split(key, 3)
        b = step(b, jax.random.uniform(k1), jax.random.uniform(k2))
        if on_substep is not None:
            b = on_substep(b)
        history.append(b)
    return b, history


def simple_course(line_m=100.0, mark_m=400.0, lake=False):
    """W0 = 0 (wind from the north), the line along the wind on the north axis (boat north, pin south), mark 1 400 m
    east of the pin: the course side is east, over(p) = p.e."""
    boat, pin = jnp.array([0.0, line_m / 2]), jnp.array([0.0, -line_m / 2])
    m1 = pin + mark_m * dir_of(90.0)
    marks = jnp.zeros((MAX_MARKS, 2)).at[0].set(m1).at[1].set(m1 + jnp.array([0.0, -800.0]))
    in_dir = m1 / jnp.linalg.norm(m1)
    return Course(w0_deg=jnp.float32(0.0), sigma=jnp.float32(1.0), bias_deg=jnp.float32(0.0), boat=boat, pin=pin,
                  in_dir=in_dir, n_hat=jnp.array([1.0, 0.0]), d_hat=jnp.array([0.0, 1.0]), line_m=jnp.float32(line_m),
                  marks=marks, sides=jnp.zeros(MAX_MARKS).at[0].set(1.0).at[1].set(-1.0), n_marks=jnp.int32(2),
                  finish=jnp.array([[0.0, -900.0], [35.0, -900.0]]), sprint=jnp.bool_(True), lake=jnp.bool_(lake),
                  plane_u=jnp.zeros((MAX_PLANES, 2)).at[0].set(jnp.array([1.0, 0.0])),
                  plane_c=jnp.zeros(MAX_PLANES).at[0].set(200.0), plane_on=jnp.arange(MAX_PLANES) < 1,
                  area_lo=jnp.array([-150.0, -150.0]), area_hi=jnp.array([150.0, 170.0]))
