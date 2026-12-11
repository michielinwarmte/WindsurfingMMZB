"""The default sail's planform (the Severne HGO 8.0, the game's sail_default.tres) as strips up the
luff: height, chord, area. The outline is the one tools/blender/build_rig_models.py builds the 3D
sail from (traced from Severne's flat drawing; that script needs Blender, so its outline code is
repeated here with the same constants and the same mast bend; keep them in step).

Run: python -I Documentation/reports/sail_strips/planform.py [strips]
Prints the chord by height, the area against the config's, and the six equal-height parts' shares
of the area (to turn Hou et al.'s part coefficients, which are over the whole sail's area, into
each part's own section coefficient).

Coordinates: x back from the mast along the boom's direction, y up the mast from the mast foot,
in the plane of the flat sail. The rigged sail's mast bends back by MAST_BEND_AFT_M x s^2 from the
boom up (s from 0 at the boom to 1 at the masthead, RigVisuals and mast_bend.gdshaderinc); the
chord at a height is the flat cloth's, the same rigged or flat.
"""
import math
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
TRES = REPO / "Game" / "config" / "sail_default.tres"
RIG_VISUALS = REPO / "Game" / "windsurfer" / "rig_visuals.gd"


def tres_value(name):
    m = re.search(rf"^{name} = (.+)$", TRES.read_text(), re.M)
    return float(m.group(1))


MAST_M = tres_value("mast_m")
BOOM_M = tres_value("boom_m")
BOOM_H = tres_value("boom_height_m")
AREA_CONFIG = tres_value("area_m2")
LUFF_CONFIG = tres_value("luff_m")
MAST_BEND_AFT_M = float(re.search(r"const MAST_BEND_AFT_M: float = ([0-9.]+)", RIG_VISUALS.read_text()).group(1))

# build_rig_models.py, "The sail" (the drawing's numbers as fractions of its luff and clew chord).
TACK_Y = 0.19
TOP_Y = MAST_M - 0.02
LUFF_H = TOP_Y - TACK_Y
CHORD_PER_DRAWING = BOOM_M / 0.963
HEAD_Y = TACK_Y + 0.952 * LUFF_H
HEAD_X = 0.384 * CHORD_PER_DRAWING
FOOT_AFT_X = 0.865 * CHORD_PER_DRAWING
FOOT_AFT_Y = TACK_Y + 0.21
LOWER_LEECH_BULGE = 0.05
ROACH_M = 0.03


def mast_bend(y):
    s = min(max((y - BOOM_H) / (MAST_M - BOOM_H), 0.0), 1.0)
    return MAST_BEND_AFT_M * s * s


def bezier2(p0, p1, p2, t):
    return tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c for a, b, c in zip(p0, p1, p2))


def _lower_leech():
    aft, clew = (FOOT_AFT_X, FOOT_AFT_Y), (BOOM_M, BOOM_H)
    d = (clew[0] - aft[0], clew[1] - aft[1])
    n = math.hypot(*d)
    out = (d[1] / n, -d[0] / n)
    mid = (0.5 * (aft[0] + clew[0]) + 2 * LOWER_LEECH_BULGE * out[0], 0.5 * (aft[1] + clew[1]) + 2 * LOWER_LEECH_BULGE * out[1])
    return [bezier2(aft, mid, clew, i / 400) for i in range(401)]


LOWER = _lower_leech()


def chord(y):
    """The sail's chord at height y above the mast foot (0 outside the sail)."""
    if y <= TACK_Y or y >= TOP_Y:
        return 0.0
    if y < FOOT_AFT_Y:   # the foot runs from the tack to its aft corner (its sag left out: 3 cm)
        return FOOT_AFT_X * (y - TACK_Y) / (FOOT_AFT_Y - TACK_Y)
    if y <= BOOM_H:
        for (x0, y0), (x1, y1) in zip(LOWER, LOWER[1:]):
            if y0 <= y <= y1:
                return x0 + (x1 - x0) * (y - y0) / (y1 - y0) if y1 > y0 else x0
        return BOOM_M
    if y <= HEAD_Y:
        f = (y - BOOM_H) / (HEAD_Y - BOOM_H)
        head_rigged_x = HEAD_X + mast_bend(HEAD_Y)
        rigged_x = BOOM_M + f * (head_rigged_x - BOOM_M) + ROACH_M * math.sin(math.pi * f)
        return rigged_x - mast_bend(y)
    return HEAD_X * (TOP_Y - y) / (TOP_Y - HEAD_Y)   # the head closes to the masthead


def integrate(y0, y1, n=2000):
    h = (y1 - y0) / n
    area = moment = 0.0
    for i in range(n):
        y = y0 + (i + 0.5) * h
        c = chord(y)
        area += c * h
        moment += c * y * h
    return area, moment


def main():
    strips = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    area, moment = integrate(TACK_Y, TOP_Y)
    print(f"Sail from the tack {TACK_Y:.2f} m to the head {TOP_Y:.2f} m above the mast foot (luff {LUFF_H:.2f} m along the mast; config luff_m {LUFF_CONFIG}).")
    print(f"Area {area:.2f} m2 (config {AREA_CONFIG}); area centre {moment / area:.2f} m up the mast ({moment / area / LUFF_CONFIG:.3f} of luff_m; "
          f"ce_height_fraction is 0.41); geometric aspect ratio luff^2/area {LUFF_H ** 2 / area:.2f} (config {LUFF_CONFIG ** 2 / AREA_CONFIG:.2f}).")
    print(f"\n{strips} equal strips up the luff: height of the strip's middle (m), its chord at the middle (m), its area (m2), the share of the area")
    h = LUFF_H / strips
    for i in range(strips):
        y0 = TACK_Y + i * h
        a, mo = integrate(y0, y0 + h, 400)
        print(f"  {i + 1:2d}  y {y0 + h / 2:5.2f}  chord {chord(y0 + h / 2):5.2f}  area {a:5.3f}  share {a / area:5.3f}  mast bend there {mast_bend(y0 + h / 2):4.2f}")
    # The physics' sail: the traced shape scaled to the config's luff (along the mast) and area.
    sy = LUFF_CONFIG / LUFF_H
    sx = AREA_CONFIG / (area * sy)
    c_max = max(chord(TACK_Y + LUFF_H * i / 1000) for i in range(1001))
    print(f"\nScaled to the config (luff {LUFF_CONFIG} m, area {AREA_CONFIG} m2): heights x {sy:.3f}, chords x {sx:.3f}; the largest chord "
          f"{c_max * sx:.2f} m (Zhang et al.: 'maximum chord 2.0 m', on a 2.3 m wishbone; boom_m {BOOM_M}).")
    print("  eta = share of the luff from the tack; chord in m; local chord / mean chord")
    mean_c = AREA_CONFIG / LUFF_CONFIG
    for i in range(strips):
        eta = (i + 0.5) / strips
        c = chord(TACK_Y + eta * LUFF_H) * sx
        print(f"  eta {eta:4.2f}  {eta * LUFF_CONFIG:4.2f} m up  chord {c:4.2f}  c/c_mean {c / mean_c:4.2f}")
    print("\nSix equal-height parts (Hou et al. 2024's division; the shares turn a part's coefficient over the whole area into its own):")
    h6 = LUFF_H / 6
    for i in range(6):
        a, _ = integrate(TACK_Y + i * h6, TACK_Y + (i + 1) * h6, 400)
        print(f"  part {i + 1}: share {a / area:.3f}, mean chord {a / h6:.2f} m")


if __name__ == "__main__":
    main()
