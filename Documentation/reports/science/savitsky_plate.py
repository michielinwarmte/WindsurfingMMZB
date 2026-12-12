"""Savitsky's flat planing plate at balance: the trim, wet length and drag by speed.

For the science plan's Phase 4b (Documentation/reports/science/hull.md). It changes nothing in
the game. Run:  python -I Documentation/reports/science/savitsky_plate.py [--load=1080] [--at=0.6]
                [--beam=0.77] [--speeds_kt=8,10,...]

What it is. Savitsky (1964, "Hydrodynamic design of planing hulls", Marine Technology 1) gave
formulas fitted to towing-tank tests of flat and vee-bottomed plates with square corners:

    lift coefficient on the beam  C_L = tau^1.1 (0.0120 sqrt(lambda) + 0.0055 lambda^2.5 / C_V^2)
    centre of pressure            l_p / (lambda b) = 0.75 - 1 / (5.21 C_V^2 / lambda^2 + 2.39)

with tau the trim in degrees, lambda the mean wet length over the beam b, and C_V = V / sqrt(g b).
The first term of the lift is the water's dynamic push, the second is buoyancy. The tests covered
0.60 <= C_V <= 13, 2 <= tau <= 15 degrees and lambda <= 4; rows outside are marked.

The balance here is the simplest one, the same as the towing tool's (Game/dev/hull_tow.gd) and as
Gourlay and Martellotta's (2011, section 7): a weight rests on the plate at a point, the plate's
lift equals the weight, and the lift's centre is under that point. The drag is the weight times
the tangent of the trim (the lift is square to the bottom) plus the skin friction on the wet
bottom (the ITTC 1957 line, at Savitsky's mean speed under the bottom).

It is a flat rectangle. A windsurf board has an outline, a rocker and a narrow tail, so this is a
check of the game's planing lift on a plate (where the game's hull is anchored to these same
formulas), and a guide to the sizes, not a model of a board.
"""
import math
import sys

KNOT_MS = 0.514444
G = 9.81


def centre_of_pressure_m(lam: float, cv: float, beam_m: float) -> float:
    """How far ahead of the plate's aft end the lift acts (m)."""
    return (0.75 - 1.0 / (5.21 * cv * cv / (lam * lam) + 2.39)) * lam * beam_m


def plate_at_balance(speed_ms: float, load_n: float, at_m: float, beam_m: float,
                     rho: float = 1025.0, nu: float = 1.19e-6) -> dict:
    """The plate carrying load_n whose lift acts at_m ahead of its aft end."""
    cv = speed_ms / math.sqrt(G * beam_m)
    # The wet length that puts the centre of pressure under the load (it grows with lambda).
    low, high = 0.02, 12.0
    for _ in range(80):
        middle = 0.5 * (low + high)
        if centre_of_pressure_m(middle, cv, beam_m) < at_m:
            low = middle
        else:
            high = middle
    lam = 0.5 * (low + high)
    q = 0.5 * rho * speed_ms * speed_ms
    lift_coefficient = load_n / (q * beam_m * beam_m)
    dynamic = 0.0120 * math.sqrt(lam)
    static = 0.0055 * lam ** 2.5 / (cv * cv)
    trim_deg = (lift_coefficient / (dynamic + static)) ** (1.0 / 1.1)
    trim = math.radians(trim_deg)
    # Savitsky's mean speed under the bottom (zero deadrise), and the friction on the wet bottom.
    slowed = 1.0 - 0.0120 * trim_deg ** 1.1 / (math.sqrt(lam) * math.cos(trim))
    v1 = speed_ms * math.sqrt(max(slowed, 0.05))
    reynolds = max(v1 * lam * beam_m / nu, 1e5)
    cf = 0.075 / (math.log10(reynolds) - 2.0) ** 2
    friction_n = 0.5 * rho * v1 * v1 * cf * lam * beam_m * beam_m
    pressure_n = load_n * math.tan(trim)
    inside = 0.60 <= cv <= 13.0 and 2.0 <= trim_deg <= 15.0 and lam <= 4.0
    return {
        "cv": cv, "lambda": lam, "wet_length_m": lam * beam_m, "trim_deg": trim_deg,
        "buoyancy_share": static / (dynamic + static), "pressure_n": pressure_n,
        "friction_n": friction_n / math.cos(trim), "drag_n": pressure_n + friction_n / math.cos(trim),
        "inside": inside,
    }


def main() -> None:
    options = {"load": "1080", "at": "0.6", "beam": "0.77", "speeds_kt": "8,10,12,14,16,18,20,22,24", "rho": "1025"}
    for arg in sys.argv[1:]:
        if arg.startswith("--") and "=" in arg:
            key, value = arg[2:].split("=", 1)
            options[key] = value
    load_n = float(options["load"])
    at_m = float(options["at"])
    beam_m = float(options["beam"])
    rho = float(options["rho"])
    print(f"Savitsky's flat plate: {load_n:.0f} N resting {at_m:.2f} m ahead of its aft end, {beam_m:.2f} m wide, water {rho:.0f} kg/m3")
    print("kt    C_V   | trim  wet L  lambda | buoyancy's share | drag  = friction + pressure | drag/load | inside the tests?")
    for text in options["speeds_kt"].split(","):
        speed_kt = float(text)
        r = plate_at_balance(speed_kt * KNOT_MS, load_n, at_m, beam_m, rho)
        print(f"{speed_kt:4.1f}  {r['cv']:4.2f}  | {r['trim_deg']:4.2f}  {r['wet_length_m']:5.2f}  {r['lambda']:5.2f}  | {r['buoyancy_share']:5.2f}            "
              f"| {r['drag_n']:5.1f} = {r['friction_n']:5.1f} + {r['pressure_n']:5.1f}       | {r['drag_n'] / load_n:5.3f}     | {'yes' if r['inside'] else 'no'}")


if __name__ == "__main__":
    main()
