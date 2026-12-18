"""The gybe's outcome depends on the angle it starts at (card.gybe_by_entry), 18 December 2026."""

import copy

import jax.numpy as jnp
import numpy as np

from sail_env.windsurf import board as boardlib
from sail_env.windsurf import card as cardlib
from ws_helpers import hand_board_card


def _card_with_entries():
    card = copy.deepcopy(cardlib.load_card())
    for b in card["blocks"]:
        b["gybe_by_entry"] = {
            "entries_deg": [105.0, 135.0, 165.0],
            "fall_share": [1.0, 0.5, 0.0], "off_plane_share": [0.0, 0.0, 0.0], "kept_share": [0.1, 0.5, 0.9],
            "kept_share_planing": [None, 0.5, 0.9], "kept_share_off_plane": [0.1, None, None],
            "slowest_ms": [1.0, 2.0, 3.0],
        }
    return card


def test_old_card_has_one_entry():
    table, _, _ = cardlib.load_table()
    assert table.gybe_entry_deg.shape[0] >= 1
    assert table.gybe_entry["fall_share"].shape[:2] == (3, 5)


def test_gybe_outcome_follows_the_entry_angle():
    card = _card_with_entries()
    table = cardlib.card_table(cardlib.fill_card(card)[0])
    f = {k: jnp.float32(v) for k, v in boardlib.unit_factors(1).items()}
    bc = boardlib.board_card(table, 0, 18.0 * 0.514444, f, 0.514444)
    b = boardlib.new_board(jnp.zeros(2), 0.0, 10.0, True, 1.0, 120.0)
    for a_deg, expected in ((105.0, 1.0), (120.0, 0.75), (135.0, 0.5), (150.0, 0.25), (165.0, 0.0), (180.0, 0.0)):
        low = boardlib.start_gybe(bc, b, a_deg, jnp.float32(expected - 0.01), jnp.float32(0.99))
        high = boardlib.start_gybe(bc, b, a_deg, jnp.float32(expected + 0.01), jnp.float32(0.99))
        assert int(low.g_outcome) == boardlib.GYBE_FALL or expected <= 0.0, a_deg
        assert int(high.g_outcome) != boardlib.GYBE_FALL, a_deg


def test_null_entry_numbers_are_filled():
    card = cardlib.fill_card(_card_with_entries())[0]
    for b in card["blocks"]:
        for name in cardlib.GYBE_ENTRY_NAMES:
            assert all(v is not None for v in b["gybe_by_entry"][name]), name
        assert b["gybe_by_entry"]["kept_share_planing"][0] == 0.1
