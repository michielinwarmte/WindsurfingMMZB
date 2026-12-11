"""The sail's outline cut into strips square to a chosen axis.

planform.py gives the traced HGO 8.0's chord at each height of a straight mast. The rigged mast is
not straight: from the boom up it bends aft (0.85 m at the top in the game's drawing, a bow of
about 0.3 m between the mast base and the head, which is what the tunnel model's drawing shows
too: Mok et al. 2023, Fig. 6). The papers measure the rig-back angle along the straight line from
the mast base to the head (Mok et al. 2023, Fig. 7a), so this module cuts the outline square to
that line and returns, per station along it, the luff's offset from the line and the chord.

Axis choices:
  "base_to_head": the line from the mast base to the head (the papers' rig-back axis).
  "lower_mast":   the straight lower mast (the game's mast direction today).

Everything is returned as shares, so one traced shape serves every sail: the station as a share
of the axis' length from the tack's station to the head, the luff's offset and the chord over the
mean chord (area / luff length along the axis).
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import planform as pf  # noqa: E402


def outline_polygon(samples: int = 600) -> tuple[np.ndarray, np.ndarray]:
    """The rigged outline as two curves in the sail's plane, x aft and y up the straight lower
    mast, from the mast base: the luff (on the bent mast) and the leech side, both by height."""
    ys = np.linspace(pf.TACK_Y, pf.TOP_Y, samples)
    luff = np.array([[pf.mast_bend(y), y] for y in ys])
    leech = np.array([[pf.mast_bend(y) + pf.chord(y), y] for y in ys])
    return luff, leech


class Planform:
    """The traced shape cut square to an axis through the mast base."""

    def __init__(self, axis: str = "base_to_head", samples: int = 600):
        luff, leech = outline_polygon(samples)
        if axis == "base_to_head":
            self.axis_tilt = math.atan2(pf.mast_bend(pf.TOP_Y), pf.TOP_Y)   # aft of the lower mast
        elif axis == "lower_mast":
            self.axis_tilt = 0.0
        else:
            raise ValueError(axis)
        c, s = math.cos(self.axis_tilt), math.sin(self.axis_tilt)
        # Coordinates along the axis (station) and square to it, aft positive (offset).
        def turn(points: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
            return points[:, 0] * s + points[:, 1] * c, points[:, 0] * c - points[:, 1] * s
        luff_station, luff_offset = turn(luff)
        leech_station, leech_offset = turn(leech)
        self.station_tack = float(luff_station[0])
        self.station_head = float(max(luff_station[-1], leech_station[-1]))
        self.length = self.station_head - self.station_tack      # the luff along the axis (m, traced sail)
        self.base_to_tack = self.station_tack                    # the mast base sits this far below the tack
        # The cut at a station: the luff's offset there and the leech's (the curves are single
        # valued in the station except near the foot's aft corner, where the largest offset counts).
        self._luff_station, self._luff_offset = luff_station, luff_offset
        order = np.argsort(leech_station)
        self._leech_station, self._leech_offset = leech_station[order], leech_offset[order]
        etas = np.linspace(0.0, 1.0, 2001)
        chords = np.array([self._chord_m(e) for e in etas])
        self.area = float(np.trapezoid(chords, etas) * self.length)   # m2, traced sail
        self.mean_chord = self.area / self.length

    def _luff_m(self, eta: float) -> float:
        return float(np.interp(self.station_tack + eta * self.length, self._luff_station, self._luff_offset))

    def _chord_m(self, eta: float) -> float:
        station = self.station_tack + eta * self.length
        if station <= self._leech_station[0] or station >= self._leech_station[-1]:
            # Below the leech's lowest point the foot closes the sail: straight from the tack.
            if station < self._leech_station[0]:
                share = (station - self.station_tack) / max(self._leech_station[0] - self.station_tack, 1e-9)
                return max(share, 0.0) * (self._leech_offset[0] - self._luff_m(eta))
            return 0.0
        return max(float(np.interp(station, self._leech_station, self._leech_offset)) - self._luff_m(eta), 0.0)

    def chord_shape(self, eta: float) -> float:
        """Chord over the mean chord at a share eta of the luff (0 at the tack, 1 at the head)."""
        return self._chord_m(eta) / self.mean_chord

    def luff_offset_shape(self, eta: float) -> float:
        """The luff's offset aft of the axis, over the luff's length (negative: forward)."""
        return self._luff_m(eta) / self.length

    def describe(self) -> str:
        etas = np.linspace(0.0, 1.0, 2001)
        chords = np.array([self.chord_shape(e) for e in etas])
        centre = float(np.trapezoid(chords * etas, etas) / np.trapezoid(chords, etas))
        offsets = np.array([self.luff_offset_shape(e) for e in etas])
        return (f"axis tilted {math.degrees(self.axis_tilt):.1f} deg aft of the lower mast; luff {self.length:.2f} m along it, "
                f"area {self.area:.2f} m2, aspect ratio {self.length ** 2 / self.area:.2f}, largest chord {chords.max():.2f} x mean, "
                f"area centre at {centre:.3f} of the luff, the luff bows {-offsets.min() * self.length:.2f} m forward of the axis "
                f"and ends {offsets[-1] * self.length:+.2f} m from it")


if __name__ == "__main__":
    for axis in ("base_to_head", "lower_mast"):
        print(axis + ": " + Planform(axis).describe())
    p = Planform("base_to_head")
    scale = math.sqrt(0.56 / p.area)
    print(f"As the 1:4 model of the 9.0 (area 0.56 m2): luff {p.length * scale:.3f} m, mast base to head "
          f"{(p.length + p.base_to_tack) * scale:.3f} m (the paper: 1.38 m), largest chord "
          f"{max(p.chord_shape(e) for e in np.linspace(0, 1, 400)) * p.mean_chord * scale:.3f} m (the drawing: 0.57 m at the foot)")
