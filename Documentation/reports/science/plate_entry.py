"""A flat plate skimming onto still water while it sinks: the theory's extra push, beside the game's.

For the science plan's Phase 4c (Documentation/reports/science/hull.md). It changes nothing in
the game. Run:  python -I Documentation/reports/science/plate_entry.py

Reinhard, Korobkin and Cooker (2013), "Water entry of a flat elastic plate at high horizontal
speed", J. Fluid Mech. 724, 123, section 5: a rigid plate at a small angle alpha to the water,
moving forward at U and sinking at V, both constant, touches down at its trailing edge. Two-
dimensional (the plate is endlessly wide), no gravity, no viscosity. Everything depends on one
number,

    chi = V / (U alpha):   how fast the plate sinks, against how fast it would have to sink
                           for the still water's edge to run up the plate at the forward speed.

Their equations (read off the page image, p. 136 and 137):
    (5.1)  c_dot = 1 / q^2           the wet length grows at c_dot x U (the "turnover point")
    (5.2)  log(q + sqrt(q^2 + 1)) = q sqrt(q^2 + 1) (chi + 3 - 2 chi q^2) / (chi - 1 + 2 (2 chi + 1) q^2)
    (5.3)  p_star = 2 chi + 1 + (chi - 1) / (2 q^2)
    (5.4)  F = (pi / 2) t p_star c_dot        (in units of rho U^2 alpha L per metre of width)
The still water's edge runs up the plate at chi x U, so c_dot / chi is how much further the
water really reaches than the still surface's cut (their Fig. 2a), and since a plate planing
steadily on a wet length c is pushed up by (pi / 2) c in the same units, p_star is the push
against steady planing on the same wet length.

The game (HullModel._apply_planing_lift, step 3): the spray root's push is the forward speed
times the bottom's speed into the water times the "root advance factor" 1 + chi, which is held at
BoardConfig.spray_root_factor_max = 2. The bottom's speed into the water is U alpha + V, which is
1 + chi times the steady one. So against steady planing on the same wet length the game's push is
(1 + chi) x min(1 + chi, 2). The game's wet length is the still surface's cut.

Read with care (rule 5 of the plan): the theory's plate is endlessly wide, the game's strips are
the other limit (a wet part much longer than it is wide), and a board's wet part is neither.
"""
import math


def q_of(chi: float) -> float:
    """Solves (5.2) for q by halving; the left side less the right side changes sign once on q > 0."""
    def miss(q: float) -> float:
        root = math.sqrt(q * q + 1.0)
        return math.log(q + root) - q * root * (chi + 3.0 - 2.0 * chi * q * q) / (chi - 1.0 + 2.0 * (2.0 * chi + 1.0) * q * q)

    # Scan for the sign change (the right side has a pole where its bottom is zero, for chi < 1).
    previous_q = 1e-3
    previous = miss(previous_q)
    best = None
    q = previous_q
    while q < 200.0:
        q *= 1.01
        now = miss(q)
        if previous * now < 0.0 and abs(now - previous) < 5.0:
            low, high = previous_q, q
            for _ in range(80):
                middle = 0.5 * (low + high)
                if miss(low) * miss(middle) <= 0.0:
                    high = middle
                else:
                    low = middle
            best = 0.5 * (low + high)
            break
        previous_q, previous = q, now
    if best is None:
        raise ValueError(f"no root for chi = {chi}")
    return best


def main() -> None:
    print("The paper's own checks: c_dot/chi tends to 4/3 for a fast sink (p. 137); Fig. 2a reads about 2.4, 3.3, 4.0, 4.65 at 1/chi = 5, 10, 15, 20;")
    print("Fig. 2b (c_dot p_star / (2 chi), eq. 5.5) reads about 1.4 at its lowest (1/chi near 4) and 2.3 at 1/chi = 20.")
    for inverse in (0.01, 1.0, 2.0, 4.0, 5.0, 10.0, 15.0, 20.0):
        chi = 1.0 / inverse
        q = q_of(chi)
        c_dot = 1.0 / (q * q)
        p_star = 2.0 * chi + 1.0 + (chi - 1.0) / (2.0 * q * q)
        print(f"   1/chi {inverse:5.2f}: c_dot/chi {c_dot / chi:5.2f}   Fig. 2b's force {c_dot * p_star / (2.0 * chi):5.2f}")
    print()
    print("The push against steady planing on the same wet length, and how much further the water reaches than the still surface's cut:")
    print("chi    | theory: push  reach | the game: push (factor held at 2)  the same without the hold | a board at 12 m/s and 3 degrees sinks at")
    for chi in (0.05, 0.1, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0, 3.0, 5.0):
        q = q_of(chi)
        c_dot = 1.0 / (q * q)
        p_star = 2.0 * chi + 1.0 + (chi - 1.0) / (2.0 * q * q)
        held = (1.0 + chi) * min(1.0 + chi, 2.0)
        free = (1.0 + chi) ** 2
        sink = chi * 12.0 * math.tan(math.radians(3.0))
        print(f"{chi:5.2f}  | {p_star:6.2f}        {c_dot / chi:4.2f}  | {held:5.2f}                               {free:5.2f}                     | {sink:4.2f} m/s")


if __name__ == "__main__":
    main()
