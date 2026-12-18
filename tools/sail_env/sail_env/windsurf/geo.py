"""The spec frame of SPEC.md section 1.1, in degrees.

Positions are (e, n) metres: e east, n north. Bearings are degrees from north, clockwise. The wind is described by the
bearing it comes FROM. TWA = wrap180(W - h) is positive when the wind comes from starboard.

The game (X east, Y up, Z south) differs only by the sign of the north axis: e = X, n = -Z. Every distance, dot product,
bearing and wind angle is the same number in both worlds.
"""

import jax.numpy as jnp


def wrap180(a):
    """An angle in degrees mapped to [-180, 180): the game's Course.turn_deg(from, to) = wrap180(to - from)."""
    return jnp.mod(a + 180.0, 360.0) - 180.0


def dir_of(b):
    """The unit vector (e, n) of bearing b (degrees): (sin b, cos b). Works on arrays: the result has a last axis of 2."""
    r = jnp.deg2rad(b)
    return jnp.stack([jnp.sin(r), jnp.cos(r)], axis=-1)


def bearing(v):
    """The bearing of a vector v = (..., 2) in degrees, in [0, 360)."""
    return jnp.mod(jnp.rad2deg(jnp.arctan2(v[..., 0], v[..., 1])), 360.0)


def twa(wind_from_deg, heading_deg):
    """The true wind angle, degrees: positive when the wind comes from starboard (SPEC 1.1)."""
    return wrap180(wind_from_deg - heading_deg)


def tack_of(twa_deg):
    """+1 starboard (TWA >= 0), -1 port: the judge's sign."""
    return jnp.where(twa_deg >= 0.0, 1.0, -1.0)


def dot(a, b):
    return (a * b).sum(-1)


def norm(v):
    return jnp.sqrt((v * v).sum(-1))


def unit(v):
    return v / jnp.maximum(norm(v), 1e-9)[..., None]


def on_tack_angle(twa_deg, tack):
    """The present angle off the wind on the board's own tack (SPEC 4.4): TWA x tack, plus 360 when that is below -90
    (sailing by the lee, past dead downwind, as LearnedSkipper.steer_toward_twa())."""
    a = twa_deg * tack
    return jnp.where(a < -90.0, a + 360.0, a)


def game_to_spec(x, z):
    """A game position (X, Z) in the spec frame (e, n)."""
    return x, -z
