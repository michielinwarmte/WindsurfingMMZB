"""The wave drag of a moving oval pressure patch, against the game's hump (science plan, Phase 4a).

    python -I Documentation/reports/science/wave_drag_patch.py [<a table printed by Game/dev/hull_tow.gd> ...]

With one or more of the towing tool's tables (saved as text) it also sets the patch's wave drag
beside the game's own hull at each towed speed, on the game's own wet length and width there.

Benzaquen, Darmon and Raphael (2014), "Wake pattern and wave resistance for anisotropic moving
disturbances", Physics of Fluids 26, 092106 (arXiv:1404.1699), equations 2.14, 3.4 and 3.5: a
pressure patch of total force f0 with a Gaussian shape, L long in the direction of motion and
l = W x L wide, moving at speed U over deep water makes waves that cost

    R = f0^2 / (2 pi rho g L^3) x f(V, W),      V = Fr sqrt(W),   Fr = U / sqrt(g L),
    f(V, W) = W^3 / V^6 x integral over theta from 0 to pi/2 of
              exp(-W^2 (1 + W^2 tan^2 theta) / (2 pi^2 V^4 cos^2 theta)) / cos^5 theta.

The patch is p(x, y) = f0 pi / (W L^2) x exp(-pi^2 (x^2 / L^2 + y^2 / (W L)^2)): at x = +-L/2 the
pressure is 8.5 % of the middle's, so L is the patch's whole length, as a hull's waterline is.
Theory (linear waves, a smooth patch, no hull), so by the plan's rules a trend and a size to
compare with, not a number to put in the game.

The game's hump (HullModel, BoardConfig.residuary_*): R = 0.09 x exp(-((Fr - 0.55) / 0.25)^2) x
the weight the buoyancy carries, Fr on the wet length.
"""
from __future__ import annotations

import math
import re
import sys

import numpy as np

RHO = 1025.0
G = 9.81
KNOT = 0.514444


def patch_f(v: float, w: float, steps: int = 20000) -> float:
    """f(V, W) of equation 3.5, by the midpoint rule in t = tan(theta) (the integrand dies off fast)."""
    # With t = tan(theta): 1 / cos^2 = 1 + t^2, d theta = dt / (1 + t^2), 1 / cos^5 = (1 + t^2)^2.5.
    t_max = 60.0 / max(w, 0.02)
    t = (np.arange(steps) + 0.5) * (t_max / steps)
    one = 1.0 + t * t
    integrand = one ** 1.5 * np.exp(-w * w * (1.0 + w * w * t * t) * one / (2.0 * math.pi ** 2 * v ** 4))
    return w ** 3 / v ** 6 * float(integrand.sum()) * (t_max / steps)


def patch_drag_over_weight(froude: float, w: float, weight_n: float, length_m: float) -> float:
    return weight_n / (2.0 * math.pi * RHO * G * length_m ** 3) * patch_f(froude * math.sqrt(w), w)


def game_hump(froude: float) -> float:
    return 0.09 * math.exp(-((froude - 0.55) / 0.25) ** 2)


def main() -> None:
    weight = 100.0 * G
    print("1. Where the patch's wave drag peaks, by its width over length W (the Froude number on the patch's length):")
    for w in (0.1, 0.2, 0.25, 0.3, 0.35, 0.4, 0.5, 1.0):
        froudes = np.arange(0.2, 2.5, 0.005)
        values = [patch_f(fr * math.sqrt(w), w) for fr in froudes]
        k = int(np.argmax(values))
        print(f"   W {w:4.2f}: peak at Fr {froudes[k]:.2f} (V = Fr sqrt(W) = {froudes[k] * math.sqrt(w):.3f})")
    print("\n2. Drag over weight for 100 kg on a patch as long and wide as the default board's waterline, beside the game's hump")
    print("   (the game's Froude number is on the wet length; in displacement that is the waterline, so the same axis)")
    for length, width in ((2.2, 0.60), (2.0, 0.60), (2.2, 0.50), (1.8, 0.60)):
        w = width / length
        print(f"   patch {length:.1f} m x {width:.2f} m (W {w:.2f}):   Fr | knots | patch R/weight | game's hump")
        for fr in (0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.60, 0.70, 0.80, 0.90, 1.00, 1.20, 1.50, 2.00):
            speed = fr * math.sqrt(G * length)
            print(f"      {fr:4.2f} | {speed / KNOT:5.1f} | {patch_drag_over_weight(fr, w, weight, length):.4f} | {game_hump(fr):.4f}")


def tow_rows(path: str) -> tuple[str, float, list[dict]]:
    """The towing tool's table: its first line, the load (N) and one row per speed that found a balance."""
    title = ""
    load_n = 0.0
    rows = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            if line.startswith("Hull tow:"):
                title = line.strip()
                load_n = float(re.search(r"Hull tow: (\d+) N", line).group(1))
            parts = line.split("|")
            if len(parts) < 5 or "balance" in line or line.startswith("kt"):
                continue
            speed = [float(x) for x in parts[0].split()]
            shape = [float(x) for x in parts[1].split()]
            drag = [float(x) for x in re.findall(r"-?\d+\.\d+", parts[3])]
            rows.append({"kt": speed[0], "ms": speed[1], "trim": shape[0], "wet_length": shape[1], "beam": shape[2],
                         "drag": drag[0], "friction": drag[1], "pressure": drag[2], "wave": drag[3]})
    return title, load_n, rows


def compare_with_tow(path: str) -> None:
    title, load_n, rows = tow_rows(path)
    print(f"\n3. {title}")
    print("   the patch carries the whole load on the game's wet length and width at that speed")
    print("   kt   | Fr(wet) | the game: wave + pressure = both (N) | the patch's wave drag (N) | the game's whole drag (N)")
    for row in rows:
        length = row["wet_length"]
        froude = row["ms"] / math.sqrt(G * length)
        patch_n = patch_drag_over_weight(froude, row["beam"] / length, load_n, length) * load_n
        both = row["wave"] + row["pressure"]
        print(f"   {row['kt']:4.1f} | {froude:5.2f}   | {row['wave']:5.1f} + {row['pressure']:5.1f} = {both:5.1f}"
              f"                 | {patch_n:5.1f}                     | {row['drag']:5.1f}")


if __name__ == "__main__":
    main()
    for tow_file in sys.argv[1:]:
        compare_with_tow(tow_file)
