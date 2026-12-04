"""The small-motion test of the time step: does one step of the game's arithmetic make a small bounce grow or die?

    tools/godot.sh --path Game --headless -s res://dev/step_stability.gd -- <case options> | python3 tools/tail_fix/step_stability.py

Game/dev/step_stability.gd prints, for a steady state, the water's stiffness and damping on the hull in heave and
pitch, the hull's mass with the water it takes along, and the legs' spring and damper. This script builds the small
model those numbers describe (three things that move: the hull up and down, the hull's pitch, the sailor up and
down on the legs) and steps it the way the game does (the speeds first, from the forces at the old place and the old
speeds; then the places with the new speeds). For each number of substeps it prints the growth per step of the worst
motion: above 1 a bounce grows (the calculation is unstable), below 1 it dies.

Two variants show where the trouble is: "damping at the new speed" works the water's and the legs' damping out from the
speed the hull will have (an implicit step for the damping only), and "all at the new place" does the same for the
stiffness too. If the first is steady at 3 substeps, the damping's overshoot is the cause.
Needs numpy (the system's python3 has it; not python -I if numpy is in the user's site-packages).
"""
import json
import sys

import numpy as np

SUBSTEPS = (2, 3, 4, 6, 8, 12, 16, 24)


def matrices(case):
    """Mass, stiffness and damping of (hull heave, hull pitch, sailor height)."""
    m = np.diag([case["mass_kg"], case["inertia_kgm2"], case["sailor_kg"]])
    k = np.zeros((3, 3))
    c = np.zeros((3, 3))
    k[:2, :2] = np.array(case["k"])
    c[:2, :2] = np.array(case["c"])
    # The legs: a spring and a damper between the deck under the feet (hull heave + lever x pitch) and the sailor.
    lever = case["feet_lever_m"]
    link = np.array([1.0, lever, -1.0])
    k += case["leg_k"] * np.outer(link, link)
    c += case["leg_c"] * np.outer(link, link)
    return m, k, c


def growth(m, k, c, dt, scheme):
    """The largest growth per step of the stepping scheme, and the motion that grows (heave, pitch, sailor)."""
    n = m.shape[0]
    eye = np.eye(n)
    mi = np.linalg.inv(m)
    if scheme == "game":
        # v' = v + dt M^-1 (-K x - C v);  x' = x + dt v'
        vv = eye - dt * mi @ c
        vx = -dt * mi @ k
    elif scheme == "damping at the new speed":
        # (M + dt C) v' = M v - dt K x
        s = np.linalg.inv(m + dt * c)
        vv = s @ m
        vx = -dt * s @ k
    else:
        # (M + dt C + dt^2 K) v' = M v - dt K x
        s = np.linalg.inv(m + dt * c + dt * dt * k)
        vv = s @ m
        vx = -dt * s @ k
    a = np.block([[eye + dt * vx, dt * vv], [vx, vv]])
    values, vectors = np.linalg.eig(a)
    worst = int(np.argmax(np.abs(values)))
    shape = np.abs(vectors[:n, worst])
    shape = shape / max(shape.max(), 1e-12)
    return abs(values[worst]), values[worst], shape


def main():
    cases = [json.loads(line.split(" ", 1)[1]) for line in sys.stdin if line.startswith("STABILITY ")]
    if not cases:
        print("No STABILITY lines on the input.")
        return
    for case in cases:
        m, k, c = matrices(case)
        print("\nHull lifted %.0f mm: speed %.1f m/s, pitch %.2f deg, wet %.2f m, planing lift %.0f N, the push %.2f m from the tail"
              % (case["lift_mm"], case["speed_ms"], case["pitch_deg"], case["wet_m"], case["planing_lift_n"], case["push_from_tail_m"]))
        print("  the hull %.1f kg and %.1f kg m2; with the water it takes along %.1f kg and %.1f kg m2; a push at the feet meets %.1f kg"
              % (case["hull_kg"], case["hull_inertia_kgm2"], case["mass_kg"], case["inertia_kgm2"], case["mass_at_feet_kg"]))
        if "roll_inertia_kgm2" in case:
            print("  in roll: the hull %.2f kg m2, with its water %.2f kg m2; the feet's 600 N m s/rad damper x a step of 1/180 s / that = %.1f (it overshoots above 2)"
                  % (case["hull_roll_inertia_kgm2"], case["roll_inertia_kgm2"], 600.0 / 180.0 / case["roll_inertia_kgm2"]))
        kw = np.array(case["k"])
        cw = np.array(case["c"])
        print("  the water's stiffness: heave %.0f N/m, pitch %.0f N m/rad (cross %.0f N/rad, %.0f N m/m)" % (kw[0, 0], kw[1, 1], kw[0, 1], kw[1, 0]))
        print("  the water's damping:   heave %.0f N s/m, pitch %.0f N m s/rad (cross %.0f, %.0f)" % (cw[0, 0], cw[1, 1], cw[0, 1], cw[1, 0]))
        print("  the legs: %.0f N/m and %.0f N s/m, %.2f m from the hull's centre" % (case["leg_k"], case["leg_c"], -case["feet_lever_m"]))
        # The plain rule of thumb: a damper stepped this way overshoots when damping x step / mass passes 2.
        mi = np.linalg.inv(m[:2, :2])
        rate = np.max(np.abs(np.linalg.eigvals(mi @ cw)))
        print("  the fastest damping rate of the hull on the water: %.0f per second (a step of 1/180 s holds up to %d; steady from %.1f substeps)"
              % (rate, 2 * 180, rate / 120.0))
        print("  %-9s %-26s %-26s %-22s" % ("substeps", "the game's step", "damping at the new speed", "all at the new place"))
        for sub in SUBSTEPS:
            dt = 1.0 / (60.0 * sub)
            cells = []
            for scheme in ("game", "damping at the new speed", "all at the new place"):
                size, _value, shape = growth(m, k, c, dt, scheme)
                mark = "GROWS" if size > 1.0005 else "dies"
                cells.append("%.3f %-5s (%s)" % (size, mark, "/".join("%.1f" % s for s in shape)))
            print("  %-9d %-26s %-26s %-22s" % (sub, cells[0], cells[1], cells[2]))
    print("\n(growth per step; in brackets the growing motion's shape: hull heave / hull pitch / sailor, the largest = 1)")


if __name__ == "__main__":
    main()
