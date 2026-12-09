"""A quick check, not the model: Prandtl's lifting line (Glauert's series) on the default sail's
planform (planform.py, scaled to the config), untwisted, thin sections (2 pi per radian). It answers
two questions the plan leans on:

1. What slope and force height does plain theory give for this sail in open air, and with the deck
   as a perfect mirror under its foot (the foot sealed on the board)? The papers sit between and
   around these (DATA.md): open-air CFD 0.061 per degree, the tunnel model 0.078, the full-size sail
   0.069 at 4 m/s.
2. Does a mirror bring the force's height down to where the tunnel measured it (Zr about 2.0 m
   above the board at 12 to 17 degrees, 0.39 to 0.41 of the luff along a mast raked 18 degrees)?

Run: python -I Documentation/reports/sail_strips/llt_quick.py
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import planform as pf  # noqa: E402

LUFF = pf.LUFF_CONFIG
AREA = pf.AREA_CONFIG
_area_out, _ = pf.integrate(pf.TACK_Y, pf.TOP_Y)
SX = AREA / (_area_out * LUFF / pf.LUFF_H)


def chord_at(eta):
    """Chord (m) at a share eta of the luff from the tack, the config's sail."""
    return pf.chord(pf.TACK_Y + eta * pf.LUFF_H) * SX


def solve(mirror, n_terms=40, gap_free=True):
    """Glauert's series for a wing of span b with chord c(y), y measured so that the sail runs from
    the foot (y = 0) to the head (y = LUFF). Open air: the wing is the sail alone, all sine terms.
    Mirror: the sail and its image below the deck make one symmetric wing of span 2 LUFF, odd terms."""
    a0 = 2 * math.pi
    if mirror:
        b = 2 * LUFF
        ns = list(range(1, 2 * n_terms, 2))
        def c_of(y):  # y from -LUFF (the image's head) to +LUFF
            return chord_at(abs(y) / LUFF)
        def y_of(theta):
            return -0.5 * b * math.cos(theta)
    else:
        b = LUFF
        ns = list(range(1, n_terms + 1))
        def c_of(y):
            return chord_at(y / LUFF)
        def y_of(theta):
            return 0.5 * b * (1 - math.cos(theta))
    m = len(ns)
    thetas = [math.pi * (i + 0.5) / m for i in range(m)]
    # Matrix: sum_n A_n sin(n th) (4 b / (a0 c) + n / sin th) = alpha (per radian; alpha = 1)
    mat = []
    rhs = []
    for th in thetas:
        c = max(c_of(y_of(th)), 1e-4)
        mat.append([math.sin(n * th) * (4 * b / (a0 * c) + n / math.sin(th)) for n in ns])
        rhs.append(1.0)
    coeffs = _gauss(mat, rhs)
    # Lift slope per radian over the sail's own area: Gamma = 2 b V sum A_n sin n th; L' = rho V Gamma.
    def gamma(th):
        return 2 * b * sum(a * math.sin(n * th) for a, n in zip(coeffs, ns))
    # Integrate the sail's own half (y from 0 to LUFF): lift and its moment about the foot.
    steps = 4000
    lift = mom = 0.0
    for i in range(steps):
        y = LUFF * (i + 0.5) / steps
        if mirror:
            th = math.acos(max(min(-2 * y / b, 1.0), -1.0))
        else:
            th = math.acos(max(min(1 - 2 * y / b, 1.0), -1.0))
        g = gamma(th)
        lift += g * LUFF / steps
        mom += g * y * LUFF / steps
    cl_alpha = 2 * lift / AREA   # L = rho V^2 * integral Gamma/V ... with V = 1: CL = 2 integral(Gamma) / S
    return cl_alpha * math.pi / 180, mom / lift / LUFF


def _gauss(a, b):
    n = len(b)
    m = [row[:] + [b[i]] for i, row in enumerate(a)]
    for col in range(n):
        piv = max(range(col, n), key=lambda r: abs(m[r][col]))
        m[col], m[piv] = m[piv], m[col]
        for r in range(n):
            if r != col:
                f = m[r][col] / m[col][col]
                for k in range(col, n + 1):
                    m[r][k] -= f * m[col][k]
    return [m[i][n] / m[i][i] for i in range(n)]


def main():
    ar = LUFF * LUFF / AREA
    print(f"Sail: luff {LUFF} m, area {AREA} m2, aspect ratio {ar:.2f}; area centre at "
          f"{sum(chord_at((i + 0.5) / 1000) * (i + 0.5) / 1000 for i in range(1000)) / sum(chord_at((i + 0.5) / 1000) for i in range(1000)):.3f} of the luff")
    print(f"Formula 2 pi AR / (AR + 2): {2 * math.pi * ar / (ar + 2) * math.pi / 180:.4f} per degree")
    for mirror in (False, True):
        slope, ce = solve(mirror)
        print(f"{'Deck as a perfect mirror' if mirror else 'Open air'}: lift slope {slope:.4f} per degree, force height {ce:.3f} of the luff "
              f"({ce * LUFF:.2f} m along the mast, {ce * LUFF * math.cos(math.radians(18)):.2f} m above the foot at 18 deg rake)")


if __name__ == "__main__":
    main()
