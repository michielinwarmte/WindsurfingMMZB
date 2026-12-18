"""The board card (SPEC.md section 3): read `Game/config/board_card.json`, check it, fill its gaps, and turn it into
arrays the board (board.py) can look up inside JAX.

Nothing of the card is typed into the code: `load_card()` reads the JSON at start-up.

**The card of 18 December 2026 is provisional** (tactics_sim_PROGRESS.md): its 5 flat blocks are well measured, its 10
chop and lake blocks are noisy in the timing numbers. So `fill_card()` does two things, both printed by `card_notes()`:

1. A `null` field (not measured in that block) takes the median of the same field over the other winds of the same sea
   (SPEC 3.4 says this for `fall_down_s`; we do it for every null scalar). Exception, as SPEC 3.1 says: a null
   `gybe.kept_share_planing` / `_off_plane` takes the block's pooled `gybe.kept_share`.
2. In the seas listed in NOISY_SEAS, the fields in NOISY_FIELDS are replaced by their median over the five winds of that
   sea (element by element for the turn-rate arrays): *default taken in session 5, to confirm* (the lead's instruction).
"""

import json
from pathlib import Path

import jax.numpy as jnp
import numpy as np
from flax import struct

REPO = Path(__file__).resolve().parents[4]
CARD_PATH = REPO / "Game" / "config" / "board_card.json"

SEAS = ("flat", "chop", "lake")
WINDS_KT = (14.0, 18.0, 22.0, 26.0, 30.0)
N_TWA, N_SPEEDS = 18, 8

# The timing numbers that are noisy in the provisional card's chop and lake blocks (median over the winds of the sea).
NOISY_SEAS = ("chop", "lake")
NOISY_FIELDS = ("t_onset_s", "replane_s", "planing_onset_ms", "turn_up_dps", "turn_down_dps")

SCALARS = ("best_reach_twa_deg", "planing_onset_ms", "off_plane_speed_ms", "accel_twa_deg", "accel_from_ms", "t_onset_s",
           "t90_from_slow_s", "t_hold_down_s", "replane_s", "fall_down_s")
TWA_ARRAYS = ("polar_fast_ms", "polar_slow_ms")
SPEED_ARRAYS = ("turn_up_dps", "turn_down_dps")
# The gybe's outcome numbers per entry angle (18 December 2026, session 7's parity test: the card's gybes entered at 115 deg
# fall at 22 kt and more where the gybes of a slalom start, at 125 to 150 deg, do not). `gybe_by_entry` of a block holds
# them at the angles `entries_deg`; board.py reads them at the angle the gybe starts at. A card without `gybe_by_entry`
# gives one entry, the block's own `gybe` numbers, at any angle.
GYBE_ENTRY_NAMES = ("fall_share", "off_plane_share", "kept_share", "kept_share_planing", "kept_share_off_plane", "slowest_ms")
GYBE_SCALARS = ("duration_s", "swept_deg", "radius_m", "kept_share", "kept_share_planing", "kept_share_off_plane",
                "slowest_ms", "off_plane_share", "fall_share", "cost_s")


class CardError(ValueError):
    """The card breaks SPEC 3.1 (both loaders refuse such a file)."""


def load_card(path=CARD_PATH) -> dict:
    """The card as written (a dict), after the checks of SPEC 3.1."""
    card = json.loads(Path(path).read_text(encoding="utf-8"))
    check_card(card)
    return card


def check_card(card: dict) -> None:
    """Raise CardError when the card does not have the shape SPEC 3.1 asks for."""
    if card.get("format") != "windsurfing-board-card-1":
        raise CardError("format is %r, not windsurfing-board-card-1" % card.get("format"))
    if len(card.get("twa_deg", [])) != N_TWA or len(card.get("turn_speeds_ms", [])) != N_SPEEDS:
        raise CardError("twa_deg must have %d angles and turn_speeds_ms %d speeds" % (N_TWA, N_SPEEDS))
    found = {(float(b["wind_kt"]), b["sea"]) for b in card.get("blocks", [])}
    wanted = {(w, s) for w in WINDS_KT for s in SEAS}
    if found != wanted:
        raise CardError("blocks missing: %s; extra: %s" % (sorted(wanted - found), sorted(found - wanted)))
    for b in card["blocks"]:
        for name in TWA_ARRAYS:
            if len(b[name]) != N_TWA or any(v is None for v in b[name]):
                raise CardError("%s %s: %s needs %d numbers" % (b["wind_kt"], b["sea"], name, N_TWA))
        for name in SPEED_ARRAYS:
            if len(b[name]) != N_SPEEDS:
                raise CardError("%s %s: %s needs %d numbers" % (b["wind_kt"], b["sea"], name, N_SPEEDS))
        for name in SCALARS:
            if name not in b:
                raise CardError("%s %s: %s missing" % (b["wind_kt"], b["sea"], name))
        for name in GYBE_SCALARS:
            if name not in b["gybe"]:
                raise CardError("%s %s: gybe.%s missing" % (b["wind_kt"], b["sea"], name))
    entries = _entries(card)
    if entries is not None:
        if list(entries) != sorted(entries) or len(entries) < 1:
            raise CardError("gybe_by_entry.entries_deg must rise")
        for b in card["blocks"]:
            for name in GYBE_ENTRY_NAMES:
                if len(b["gybe_by_entry"].get(name, [])) != len(entries):
                    raise CardError("%s %s: gybe_by_entry.%s needs %d numbers" % (b["wind_kt"], b["sea"], name, len(entries)))


def _entries(card):
    """The entry angles of the card's gybe_by_entry (the same in every block), or None when it has none."""
    found = {tuple(b["gybe_by_entry"]["entries_deg"]) if "gybe_by_entry" in b else None for b in card["blocks"]}
    if len(found) != 1:
        raise CardError("gybe_by_entry: every block needs it, with the same entries_deg")
    return next(iter(found))


def _block(card, wind_kt, sea):
    return next(b for b in card["blocks"] if float(b["wind_kt"]) == wind_kt and b["sea"] == sea)


def _median(values):
    values = [v for v in values if v is not None]
    return float(np.median(values)) if values else None


def fill_card(card: dict):
    """A copy of the card with its gaps filled and the noisy numbers smoothed (module doc), and the list of what changed."""
    card = json.loads(json.dumps(card))  # a deep copy
    notes = []
    for sea in SEAS:
        blocks = [_block(card, w, sea) for w in WINDS_KT]
        # 2. Noisy timing numbers: the sea's median over its winds.
        if sea in NOISY_SEAS:
            for name in NOISY_FIELDS:
                if name in SPEED_ARRAYS:
                    med = [_median([b[name][k] for b in blocks]) for k in range(N_SPEEDS)]
                    for b in blocks:
                        b[name] = list(med)
                else:
                    med = _median([b[name] for b in blocks])
                    for b in blocks:
                        b[name] = med
                notes.append("%s: %s = median over its winds (%s)" % (sea, name, "per speed" if name in SPEED_ARRAYS else "%.3g" % med))
        # 1. Nulls: the median over the other winds of the same sea, else over every block.
        for name in SCALARS:
            for b in blocks:
                if b[name] is None:
                    med = _median([o[name] for o in blocks]) or _median([o[name] for o in card["blocks"]])
                    b[name] = med
                    notes.append("%s %g kt: %s null -> median %.3g" % (sea, b["wind_kt"], name, med))
        for name in ("duration_s", "swept_deg", "radius_m", "kept_share", "slowest_ms", "off_plane_share", "fall_share", "cost_s"):
            for b in blocks:
                if b["gybe"][name] is None:
                    med = _median([o["gybe"][name] for o in blocks])
                    b["gybe"][name] = med
                    notes.append("%s %g kt: gybe.%s null -> median %.3g" % (sea, b["wind_kt"], name, med))
        for b in blocks:
            for name in ("kept_share_planing", "kept_share_off_plane"):
                if b["gybe"][name] is None:
                    b["gybe"][name] = b["gybe"]["kept_share"]  # SPEC 3.1: the pooled value
        if _entries(card) is not None:
            for name in GYBE_ENTRY_NAMES:
                for k in range(len(_entries(card))):
                    for b in blocks:
                        if b["gybe_by_entry"][name][k] is None:
                            if name.startswith("kept_share_"):  # the pooled value of the same entry (SPEC 3.1)
                                b["gybe_by_entry"][name][k] = b["gybe_by_entry"]["kept_share"][k]
                            else:
                                b["gybe_by_entry"][name][k] = _median([o["gybe_by_entry"][name][k] for o in blocks])
                            if b["gybe_by_entry"][name][k] is None:  # no gybe of that entry kept anything: the block's own
                                b["gybe_by_entry"][name][k] = b["gybe"][name]
    return card, notes


@struct.dataclass
class CardTable:
    """The whole card as arrays, indexed [sea, wind] (sea as in SEAS, wind as in WINDS_KT)."""
    twa_deg: jnp.ndarray          # (18,)
    turn_speeds_ms: jnp.ndarray   # (8,)
    winds_kt: jnp.ndarray         # (5,)
    polar_fast: jnp.ndarray       # (3, 5, 18) m/s
    polar_slow: jnp.ndarray       # (3, 5, 18) m/s
    turn_up: jnp.ndarray          # (3, 5, 8) deg/s
    turn_down: jnp.ndarray        # (3, 5, 8) deg/s
    scalars: dict                 # name -> (3, 5): every name of SCALARS
    gybe: dict                    # name -> (3, 5): every name of GYBE_SCALARS
    gybe_entry_deg: jnp.ndarray   # (E,) the entry angles of the gybe's outcome numbers
    gybe_entry: dict              # name -> (3, 5, E): every name of GYBE_ENTRY_NAMES, at each entry angle


def card_table(card: dict) -> CardTable:
    """The (filled) card as a CardTable of float32 arrays."""
    def grid(fn):
        return jnp.asarray([[fn(_block(card, w, s)) for w in WINDS_KT] for s in SEAS], jnp.float32)

    entries = _entries(card)
    if entries is None:  # an older card: the block's own gybe numbers at any angle
        entry_deg = jnp.asarray([135.0], jnp.float32)
        gybe_entry = {n: grid(lambda b, n=n: [b["gybe"][n]]) for n in GYBE_ENTRY_NAMES}
    else:
        entry_deg = jnp.asarray(entries, jnp.float32)
        gybe_entry = {n: grid(lambda b, n=n: b["gybe_by_entry"][n]) for n in GYBE_ENTRY_NAMES}
    return CardTable(
        twa_deg=jnp.asarray(card["twa_deg"], jnp.float32),
        turn_speeds_ms=jnp.asarray(card["turn_speeds_ms"], jnp.float32),
        winds_kt=jnp.asarray(WINDS_KT, jnp.float32),
        polar_fast=grid(lambda b: b["polar_fast_ms"]),
        polar_slow=grid(lambda b: b["polar_slow_ms"]),
        turn_up=grid(lambda b: b["turn_up_dps"]),
        turn_down=grid(lambda b: b["turn_down_dps"]),
        scalars={n: grid(lambda b, n=n: b[n]) for n in SCALARS},
        gybe={n: grid(lambda b, n=n: b["gybe"][n]) for n in GYBE_SCALARS},
        gybe_entry_deg=entry_deg, gybe_entry=gybe_entry,
    )


def load_table(path=CARD_PATH):
    """Read, check and fill the card; return (CardTable, notes, sha256 of the file)."""
    import hashlib

    raw = Path(path).read_bytes()
    card = json.loads(raw)
    check_card(card)
    filled, notes = fill_card(card)
    return card_table(filled), notes, hashlib.sha256(raw).hexdigest()


# ------------------------------------------------------------------------------------------------ looking things up

def wind_weights(s_kt):
    """(i0, i1, w) for linear interpolation between the card's winds (SPEC 3.2): below 14 kt the 14 kt block, above 30
    the 30 kt block. value = (1 - w) x block[i0] + w x block[i1]."""
    s = jnp.clip(s_kt, WINDS_KT[0], WINDS_KT[-1])
    step = WINDS_KT[1] - WINDS_KT[0]  # the blocks are 4 kt apart
    pos = (s - WINDS_KT[0]) / step
    i0 = jnp.clip(jnp.floor(pos).astype(jnp.int32), 0, len(WINDS_KT) - 2)
    return i0, i0 + 1, pos - i0


def at_wind(values, s_kt):
    """A (5, ...) array of a sea's blocks, interpolated at wind s_kt (knots)."""
    i0, i1, w = wind_weights(s_kt)
    return (1.0 - w) * values[i0] + w * values[i1]


def polar_at_angle(twa_grid, polar, a_deg):
    """A polar (18 values at twa_grid) at the unsigned angle a_deg (SPEC 3.2): 0 below 30 deg, straight up to the value
    at 40 between 30 and 40, linear between the grid angles, the value at 165 beyond 165."""
    a = jnp.abs(a_deg)
    inside = jnp.interp(jnp.clip(a, 40.0, 165.0), twa_grid, polar)
    return inside * jnp.clip((a - 30.0) / 10.0, 0.0, 1.0)


def turn_rate_at_speed(speed_grid, rates, v):
    """A turn-rate array (8 values at speed_grid) at speed v (SPEC 3.2): linear; above 16 m/s the 16 m/s value; below
    2 m/s the 2 m/s value times v / 2."""
    inside = jnp.interp(jnp.clip(v, speed_grid[0], speed_grid[-1]), speed_grid, rates)
    return jnp.where(v < speed_grid[0], rates[0] * jnp.maximum(v, 0.0) / speed_grid[0], inside)


def describe(notes) -> str:
    return "\n".join("  " + n for n in notes)


if __name__ == "__main__":
    _, notes, sha = load_table()
    print("board card %s, sha256 %s" % (CARD_PATH, sha))
    print(describe(notes))
