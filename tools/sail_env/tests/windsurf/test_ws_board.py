"""SPEC.md 12.1, items 1 to 4: the frame's conventions, the two speeds, the timings, the gybe."""

import math

import jax
import jax.numpy as jnp
import numpy as np
import pytest

from sail_env.windsurf import board as boardlib
from sail_env.windsurf import card as cardlib
from sail_env.windsurf.geo import bearing, dir_of, on_tack_angle, tack_of, twa, wrap180

from ws_helpers import FAST, SLOW, TWA, hand_board_card, hand_card, sail_alone

W = 0.0  # the wind from the north in these tests


# ------------------------------------------------------------------------------------------------ 1. the conventions

@pytest.mark.parametrize("h, wind, expected_twa", [
    (0.0, 90.0, 90.0),      # heading north, wind from the east: from starboard, +90 (SPEC 1.1)
    (0.0, 270.0, -90.0),    # wind from the west: port
    (90.0, 0.0, -90.0),     # heading east, wind from the north: on the left, port
    (270.0, 0.0, 90.0),     # heading west, wind from the north: starboard
    (180.0, 0.0, -180.0),   # dead downwind: wrap180 gives -180 (the judge calls it port)
    (45.0, 0.0, -45.0),
    (315.0, 0.0, 45.0),
    (10.0, 350.0, -20.0),
])
def test_twa_sign(h, wind, expected_twa):
    assert float(twa(wind, h)) == pytest.approx(expected_twa)


def test_bearing_dir_right_and_game_frame():
    for b in (0.0, 45.0, 90.0, 135.0, 200.0, 359.0):
        assert float(bearing(dir_of(b))) == pytest.approx(b, abs=1e-3)
    # the right vector r = dir(h + 90) = (cos h, -sin h)
    h = 30.0
    r = np.asarray(dir_of(h + 90.0))
    assert r == pytest.approx([math.cos(math.radians(h)), -math.sin(math.radians(h))], abs=1e-6)
    # the game: Course.direction_of(b) = (sin b, -cos b) in (X, Z); e = X, n = -Z gives dir(b)
    x, z = math.sin(math.radians(h)), -math.cos(math.radians(h))
    assert np.asarray(dir_of(h)) == pytest.approx([x, -z], abs=1e-6)
    assert float(wrap180(190.0)) == pytest.approx(-170.0)
    assert float(tack_of(jnp.float32(0.0))) == 1.0 and float(tack_of(jnp.float32(-1.0))) == -1.0
    assert float(on_tack_angle(jnp.float32(-170.0), 1.0)) == pytest.approx(190.0)  # by the lee


# ------------------------------------------------------------------------------------------------ the card

def test_real_card_loads_and_fills():
    table, notes, sha = cardlib.load_table()
    assert len(sha) == 64 and table.polar_fast.shape == (3, 5, 18)
    for name, values in table.scalars.items():
        assert bool(jnp.isfinite(values).all()), name
    assert any("median" in n for n in notes)


def test_card_reading_rules():
    card = hand_card()
    bc = hand_board_card(card)
    polar = lambda a: float(boardlib.polar(bc, False, a, 14.0 * 0.514444, 0.514444))  # noqa: E731
    assert polar(25.0) == 0.0                                       # nothing below 30 deg
    assert polar(35.0) == pytest.approx(0.5 * SLOW[0], rel=1e-4)     # half way up from 30 to 40
    assert polar(100.0) == pytest.approx(SLOW[TWA.index(100)], rel=1e-4)
    assert polar(175.0) == pytest.approx(SLOW[-1], rel=1e-4)         # the 165 value beyond 165
    assert polar(127.5) == pytest.approx(0.5 * (SLOW[TWA.index(125)] + SLOW[TWA.index(130)]), rel=1e-4)
    # turn rates below 2 m/s scale with the speed
    assert float(cardlib.turn_rate_at_speed(bc.speed_grid, bc.turn_up, 1.0)) == pytest.approx(5.0)
    with pytest.raises(cardlib.CardError):
        bad = hand_card()
        bad["blocks"][0]["polar_fast_ms"] = [1.0] * 17
        cardlib.check_card(bad)


# ------------------------------------------------------------------------------------------------ 2. the two speeds

def _board_at(a_deg, v=0.0, planing=False, tack=1.0):
    h = W - tack * a_deg
    return boardlib.new_board(jnp.zeros(2), h, v, planing, tack, a_deg)


def test_slow_board_stays_slow_at_130():
    bc = hand_board_card()
    b, hist = sail_alone(bc, _board_at(130.0), 150.0)
    assert float(b.v) == pytest.approx(SLOW[TWA.index(130)], rel=0.02)
    assert not any(bool(x.planing) for x in hist)


def test_planing_board_bears_away_and_stays_fast_at_130():
    bc = hand_board_card()
    b, _ = sail_alone(bc, _board_at(100.0), 40.0)
    assert bool(b.planing)
    b = b.replace(wanted_off=jnp.float32(130.0))
    b, hist = sail_alone(bc, b, 110.0)
    # It stops turning 2 deg short (the controller's dead band, SPEC 4.4): the speed of the planing-first polar there.
    a = float(on_tack_angle(twa(W, b.h), b.tack))
    assert a == pytest.approx(130.0, abs=2.0)
    assert float(b.v) == pytest.approx(float(np.interp(a, TWA, FAST)), rel=0.02)
    assert float(b.v) > 1.5 * float(np.interp(a, TWA, SLOW))     # far faster than the board that got there slowly
    assert bool(b.planing)


# ------------------------------------------------------------------------------------------------ 3. the timings

def _first_time(hist, test):
    for k, b in enumerate(hist):
        if test(b):
            return (k + 1) * boardlib.DT_SUB
    return None


def test_hold_back_and_release_timings():
    card = hand_card()
    blk = card["blocks"][0]
    bc = hand_board_card(card)
    v_full = FAST[TWA.index(100)]
    b = _board_at(100.0, v=v_full, planing=True).replace(holding=jnp.bool_(True))
    b, hist = sail_alone(bc, b, 40.0)
    assert _first_time(hist, lambda x: float(x.v) <= 4.0) == pytest.approx(blk["t_hold_down_s"], abs=0.3)
    # settled at the hold speed: release
    assert float(b.v) == pytest.approx(3.0, abs=0.05) and not bool(b.planing)
    b = b.replace(holding=jnp.bool_(False))
    _, hist = sail_alone(bc, b, 30.0)
    assert _first_time(hist, lambda x: bool(x.planing)) == pytest.approx(blk["t_onset_s"], abs=0.3)
    assert _first_time(hist, lambda x: float(x.v) >= 0.9 * v_full) == pytest.approx(blk["t90_from_slow_s"], abs=0.3)


# ------------------------------------------------------------------------------------------------ 4. the gybe

@pytest.mark.parametrize("seed", range(6))
def test_gybe_now_from_a_beam_reach(seed):
    bc = hand_board_card()
    b = _board_at(90.0, v=10.0, planing=True, tack=1.0)
    assert bool(boardlib.may_gybe(b))
    b = boardlib.apply_intent(b, boardlib.GYBE_NOW, W)
    assert float(b.wanted_off) == 105.0 and float(b.after_off) == 90.0 and bool(b.pending)
    b, hist = sail_alone(bc, b, 40.0, seed=seed)
    twas = [float(twa(W, x.h)) for x in hist]
    assert min(abs(a) for a in twas) > 85.0                  # never toward the wind: no tack
    assert any(abs(a) > 170.0 for a in twas)                 # through dead downwind
    assert float(b.tack) == -1.0                             # on the other tack
    assert float(on_tack_angle(twa(W, b.h), b.tack)) == pytest.approx(90.0, abs=2.5)
    assert not bool(b.gybing) and not bool(b.pending)


def test_no_intent_sequence_goes_through_the_wind():
    bc = hand_board_card()
    n_boards, n_dec = 64, 120
    key = jax.random.PRNGKey(3)
    intents = jax.random.randint(key, (n_dec, n_boards), 0, 8)
    tacks = jnp.where(jnp.arange(n_boards) % 2 == 0, 1.0, -1.0)
    boards = jax.vmap(lambda t: _board_at(90.0, 8.0, True, t))(tacks)
    s = 18.0 * 0.514444

    def decision(carry, xs):
        b, k = carry
        it = xs
        b = jax.vmap(boardlib.apply_intent, in_axes=(0, 0, None))(b, it, W)
        worst = jnp.full((n_boards,), 999.0)
        for _ in range(5):
            k, k1, k2 = jax.random.split(k, 3)
            u1, u2 = jax.random.uniform(k1, (n_boards,)), jax.random.uniform(k2, (n_boards,))
            b = jax.vmap(boardlib.substep, in_axes=(None, 0, None, None, None, 0, 0, None))(bc, b, W, W, s, u1, u2, 0.514444)
            worst = jnp.minimum(worst, jnp.abs(twa(W, b.h)))
        return (b, k), (worst, b.wanted_off, b.after_off)

    (_, _), (worst, wanted, after) = jax.lax.scan(decision, (boards, key), intents)
    assert float(worst.min()) >= 38.0           # the wanted angle >= 40, the controller's dead band 2 deg
    assert float(wanted.min()) >= 40.0 and float(wanted.max()) <= 165.0
    assert float(after.min()) >= 40.0 and float(after.max()) <= 165.0
