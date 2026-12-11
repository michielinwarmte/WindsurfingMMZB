"""Checks of lifting_line.py against theory, before it is trusted with any sail.
Run: python -I Documentation/reports/sail_strips/model/check_solver.py

1. Sign and the two-dimensional limit: a very long straight wing gives cl = 2 pi alpha.
2. An elliptic wing: the lift slope against the lifting-surface value for its aspect ratio
   (Helmbold: 2 pi AR / (2 + sqrt(AR^2 + 4))) and the induced drag CL^2 / (pi AR).
   Helmbold's formula is itself an approximation (a few per cent high at low aspect ratio), so
   5 % is allowed there; check 3 is the sharper one.
3. Rectangular wings of aspect ratio 1 to 6 against the classic lifting-surface values, within 3 %.
4. Sweep: an infinite swept wing's lift falls as the cosine of the sweep.
5. A wall: a wing standing on a solid floor is half of a wing of twice the span.
6. A tunnel's image rows settle as more rounds are kept.
7. The count of strips: how the answer moves from 6 to 48 strips.
"""
import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import lifting_line as ll  # noqa: E402

ALPHA = math.radians(5.0)
FAILED = []


def report(name: str, value: float, expected: float, tolerance: float, unit: str = "") -> None:
    ok = abs(value - expected) <= tolerance
    if not ok:
        FAILED.append(name)
    print(f"  {'ok  ' if ok else 'FAIL'} {name}: {value:.4f}{unit}, expected {expected:.4f} +- {tolerance:.4f}")


def wing(aspect: float, shape, n: int, rake: float = 0.0, spacing: str = "cosine", images=None, tack_height: float = 0.0):
    luff = aspect  # mean chord 1
    sail = ll.make_sail(luff, luff * 1.0, shape, n, rake, ALPHA, tack_height=tack_height, spacing=spacing)
    return ll.LiftingLine(sail, images=images)


def rectangle(_eta):
    return 1.0


def ellipse(eta):
    return (4.0 / math.pi) * math.sqrt(max(1.0 - (2.0 * eta - 1.0) ** 2, 0.0))


def slope_of(line) -> tuple[float, float]:
    flow = line.solve_linear()
    return flow.lift_coefficient / ALPHA, flow.drag_coefficient


def main() -> None:
    print("1. The two-dimensional limit (aspect ratio 400, the middle strip)")
    line = wing(400.0, rectangle, 41, spacing="equal")
    flow = line.solve_linear()
    report("section cl / alpha at mid-span", flow.cl[20] / ALPHA, 2.0 * math.pi, 0.02 * 2.0 * math.pi)
    report("lift is toward +y (the sign)", float(np.sign(flow.force[1])), 1.0, 0.0)

    print("2. Elliptic wings: the slope against lifting-surface theory (Helmbold), the induced drag against CL^2 / (pi AR)")
    for aspect in (3.4, 6.0, 12.0):
        slope, cd = slope_of(wing(aspect, ellipse, 40))
        helmbold = 2.0 * math.pi * aspect / (2.0 + math.sqrt(aspect * aspect + 4.0))
        prandtl = 2.0 * math.pi * aspect / (aspect + 2.0)
        cl = slope * ALPHA
        print(f"   AR {aspect}: Prandtl's classic line would give {prandtl:.3f} per rad")
        report(f"AR {aspect} slope per rad", slope, helmbold, 0.05 * helmbold)
        report(f"AR {aspect} induced drag x pi AR / CL^2", cd * math.pi * aspect / (cl * cl), 1.0, 0.03)

    print("3. Rectangular wings against the classic lifting-surface values (the sail's own aspect ratio is about 3; twice that on a sealed deck)")
    # Lift slopes per radian of flat rectangular wings from lifting-surface theory, as tabulated
    # in the textbooks (e.g. Katz and Plotkin, Low-Speed Aerodynamics, the vortex-lattice
    # chapter; Schlichting and Truckenbrodt): AR 1: 1.46, AR 2: 2.47, AR 4: 3.61, AR 6: 4.2.
    for aspect, classic in ((1.0, 1.46), (2.0, 2.47), (4.0, 3.61), (6.0, 4.20)):
        slope, _ = slope_of(wing(aspect, rectangle, 96))
        report(f"AR {aspect} rectangular slope per rad (96 strips)", slope, classic, 0.03 * classic)

    print("4. Sweep: a long wing raked 0, 16.5 and 26.5 degrees; the lift per unit of luff falls as the cosine")
    base = None
    for rake_deg in (0.0, 16.5, 26.5):
        line = wing(200.0, rectangle, 41, rake=math.radians(rake_deg), spacing="equal")
        flow = line.solve_linear()
        lift_mid = flow.strip_force[20, 1]
        if base is None:
            base = lift_mid
        report(f"rake {rake_deg}: mid-strip lift ratio", lift_mid / base, math.cos(math.radians(rake_deg)), 0.01)

    print("5. A wing of AR 3.4 standing on a solid floor is half of a wing of AR 6.8")
    on_floor, _ = slope_of(wing(3.4, rectangle, 30, images=ll.deck_image(0.0)))
    doubled, _ = slope_of(wing(6.8, rectangle, 60, tack_height=-3.4))
    free, _ = slope_of(wing(3.4, rectangle, 30))
    print(f"   in free air {free:.3f}, on the floor {on_floor:.3f}, the doubled wing {doubled:.3f}")
    report("floor against the doubled wing", on_floor, doubled, 0.005 * doubled)
    half_mirror, _ = slope_of(wing(3.4, rectangle, 30, images=ll.deck_image(0.0, 0.5)))
    print(f"   a half-strength mirror gives {half_mirror:.3f} (between the two, as it should)")

    print("6. A tunnel 2.5 wide and 2 high round a wing of span 1.38 standing 0.33 off the floor: rounds of images kept")
    previous = None
    for rounds in (2, 4, 8, 12, 16):
        images = ll.tunnel_images(0.0, 2.0, -1.25, 1.25, rounds)
        sail = ll.make_sail(1.38, 0.56, rectangle, 20, 0.0, ALPHA, tack_height=0.33)
        slope = ll.LiftingLine(sail, images=images).solve_linear().lift_coefficient / ALPHA
        print(f"   {rounds:2d} rounds: slope {slope:.4f} per rad" + (f" (change {slope - previous:+.4f})" if previous else ""))
        previous_change = abs(slope - previous) if previous else 1.0
        previous = slope
    report("change from 12 to 16 rounds", previous_change, 0.0, 0.003)

    print("7. The count of strips (rectangular AR 3.4, equal and cosine spacing)")
    reference, _ = slope_of(wing(3.4, rectangle, 96))
    for n in (6, 8, 10, 12, 16, 24, 48):
        equal, _ = slope_of(wing(3.4, rectangle, n, spacing="equal"))
        cosine, _ = slope_of(wing(3.4, rectangle, n))
        print(f"   {n:2d} strips: equal {equal:.4f} ({(equal / reference - 1) * 100:+.1f} %), cosine {cosine:.4f} ({(cosine / reference - 1) * 100:+.1f} %)")

    print("\nFAILED: " + ", ".join(FAILED) if FAILED else "\nAll checks passed.")
    sys.exit(1 if FAILED else 0)


if __name__ == "__main__":
    main()
