"""The strip sail's aerodynamic core, offline (step S1 of PLAN.md): a sail cut into strips up the
luff that share their downwash.

What it is, in plain words. Each strip carries a "horseshoe" vortex: a bound piece along the
strip's quarter-chord line and two trailing legs that leave downwind from its two ends. Every
horseshoe blows a little on every other strip (the downwash); a strip therefore meets the wind at
a smaller angle than its own geometry says. That shared downwash is what makes eight strips one
sail instead of eight separate wings.

The method (named so it can be looked up): a numerical lifting line with the downwash taken at
three quarters of each strip's chord (Weissinger's L-method; Phillips and Snyder 2000 for the
horseshoe formula), made non-linear so that every strip can follow its own measured section curve
through the stall:

    alpha_eff_i = alpha_geo_i + (w_i + Gamma_i / (pi c_i)) / V_i
    Gamma_i     = 1/2 V_i c_i cl_i(alpha_eff_i)

w_i is the velocity all horseshoes (and their mirror images) induce at strip i's three-quarter
point, along the strip's normal (negative = downwash); Gamma_i / (pi c_i) takes out what the
strip's own bound vortex would induce there if it were infinitely long (its two-dimensional part,
already inside the section curve). With thin-airfoil sections (cl = 2 pi alpha) this is exactly
Weissinger's flow-tangency condition, which gives the right lift slope for low aspect ratios
where Prandtl's classic lifting line is 10 % high (check_solver.py).

Sweep (rig-back): only the wind square to the mast makes lift. V_i is that part, and alpha_geo_i
is measured in the plane square to the mast. That is all the "rake acts as a cosine" physics.

Walls and the deck are mirror images of the whole vortex system (method of images); a partial
mirror (strength g < 1) stands for a deck that does not seal the foot.

Axes here: x downwind, y across (the lift's side), z up. Units: SI, angles in radians inside.
Nothing in this file is fitted. Run check_solver.py for the checks against theory.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

import numpy as np

FOUR_PI = 4.0 * math.pi


# ---------------------------------------------------------------------------------------------
# Geometry
# ---------------------------------------------------------------------------------------------

# The furthest aft an attached strip's force is placed, as a share of its chord from the luff
# (_finish()): the middle of the cloth. A bound, not a fitted number: with the camber moment the
# force's place is 0.25 + moment / load, which runs off the sail as the load goes to nothing.
CENTRE_ATTACHED_MAX = float(__import__("os").environ.get("CENTRE_ATTACHED_MAX", "0.5"))   # (the environment: a what-if)


@dataclass
class Sail:
    """A sail as strips. Built by make_sail(); all arrays have one row per strip."""
    upper: np.ndarray        # (n, 3) the bound vortex's upper end (the strip's quarter chord at its top edge)
    lower: np.ndarray        # (n, 3) its lower end
    control: np.ndarray      # (n, 3) the three-quarter-chord point at the strip's middle
    upper_turn: np.ndarray   # (n, 3) where the upper trailing leg turns downwind (behind the leech)
    lower_turn: np.ndarray   # (n, 3) the same for the lower leg
    mid: np.ndarray          # (n, 3) the bound vortex's middle
    normal: np.ndarray       # (n, 3) unit normal of the strip (the lift's side)
    chord_dir: np.ndarray    # (n, 3) unit vector along the strip's chord, luff to leech
    mast: np.ndarray         # (3,)   unit vector up the mast
    chord: np.ndarray        # (n,)   chord at the strip's middle (m)
    width: np.ndarray        # (n,)   strip width along the mast (m)
    eta: np.ndarray          # (n,)   the strip's middle as a share of the luff, 0 at the tack
    area: float              # the sail's area (m2): sum of chord x width
    luff: float
    foot: np.ndarray         # (3,) the tack: where the luff starts on the mast
    joint: np.ndarray        # (3,) the mast foot (the moments' reference point)
    # With a deck under the foot (make_sail's leg_floor): where each trailing leg reaches the
    # deck and runs on level, along the sail's foot, to its turn point. Without a deck: None.
    upper_floor: np.ndarray | None = None   # (n, 3)
    lower_floor: np.ndarray | None = None   # (n, 3)

    @property
    def n(self) -> int:
        return len(self.chord)


def strip_edges(n: int, spacing: str = "equal") -> np.ndarray:
    """Strip edges as shares of the luff, 0 to 1. "cosine" puts narrower strips at the foot and
    the head, where the load changes fastest."""
    if spacing == "equal":
        return np.linspace(0.0, 1.0, n + 1)
    if spacing == "cosine":
        return 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, n + 1)))
    raise ValueError(spacing)


def rotation_z(angle: float) -> np.ndarray:
    c, s = math.cos(angle), math.sin(angle)
    return np.array([[c, -s, 0.0], [s, c, 0.0], [0.0, 0.0, 1.0]])


def rotation_about(axis: np.ndarray, angle: float) -> np.ndarray:
    """Rodrigues' rotation matrix about a unit axis."""
    a = axis / np.linalg.norm(axis)
    k = np.array([[0.0, -a[2], a[1]], [a[2], 0.0, -a[0]], [-a[1], a[0], 0.0]])
    return np.eye(3) + math.sin(angle) * k + (1.0 - math.cos(angle)) * (k @ k)


def make_sail(luff: float, area: float, chord_shape, n: int, rake: float, aoa: float,
              tack_height: float = 0.0, joint_below_tack: float = 0.0, spacing: str = "equal",
              twist: np.ndarray | None = None, edges: np.ndarray | None = None,
              bend_aft=None, leg_floor: float | None = None) -> Sail:
    """A sail standing over the point (0, 0, tack_height + ...) with its mast raked back by `rake`
    in the sail's own plane and the whole sail turned about the vertical so that its boom meets
    the wind (which blows along +x) at `aoa`. This is the wind tunnels' definition of both angles
    (Mok et al. 2023, Fig. 7; Hou et al. 2024: "rotated along the z-axis").

    chord_shape(eta) is the chord over the mean chord at a share eta of the luff; the mean chord is
    area / luff. The boom, and every strip's chord, is square to the mast.
    twist: per strip, radians, positive = the strip's leech falls off to leeward (washout).
    bend_aft(eta): the mast's bend, metres aft along the chord, if the physics is to use it.
    joint_below_tack: the mast foot sits this far below the tack along the mast.
    leg_floor: the height of a deck or floor right under the foot, if there is one. The trailing
    legs run along the raked sail, so aft of the foot they sink; a leg that reached the deck
    would cross its own mirror image there (the answer then blows up). Such a leg stops sinking
    2 cm above the deck and runs on level, still in the sail's own plane (along the sail's foot,
    which lies on the deck there), to the same line behind the leech as the others, and only
    there turns downwind: the wake leaves a sail at its leech. (Until 11 December 2026 it turned
    downwind at once, which at an angle of attack put it beside the lower sail, on the lee side
    of the cloth; with the sea as a mirror that made the lower strips' drag fall twice as much
    as in the edge-on stance the game's table is made in.)
    """
    if edges is None:
        edges = strip_edges(n, spacing)
    n = len(edges) - 1
    mean_chord = area / luff
    # Before the turn about z: the sail in the x-z plane, the leech downwind.
    mast0 = np.array([math.sin(rake), 0.0, math.cos(rake)])
    chord0 = np.array([math.cos(rake), 0.0, -math.sin(rake)])
    normal0 = np.array([0.0, 1.0, 0.0])
    turn = rotation_z(-aoa)
    mast, chord_dir0, normal_flat = turn @ mast0, turn @ chord0, turn @ normal0

    def chord_at(e: float) -> float:
        return float(chord_shape(e)) * mean_chord

    def bend_at(e: float) -> float:
        return float(bend_aft(e)) if bend_aft is not None else 0.0

    joint = np.array([0.0, 0.0, tack_height - joint_below_tack * math.cos(rake)])
    foot = joint + mast * joint_below_tack
    upper = np.zeros((n, 3)); lower = np.zeros((n, 3)); control = np.zeros((n, 3))
    upper_turn = np.zeros((n, 3)); lower_turn = np.zeros((n, 3))
    upper_floor = np.zeros((n, 3)); lower_floor = np.zeros((n, 3))
    level_dir = turn @ np.array([1.0, 0.0, 0.0])     # level and in the sail's own plane
    # Every trailing leg first runs along the sail, square to the mast, to one line behind the
    # whole leech, and only there turns downwind. Legs that left level straight from the quarter
    # chord of a raked sail would cut across the strips above them and pass next to their
    # three-quarter points, which wrecks the downwash (the swept-wing trap of vortex methods).
    fine = np.linspace(0.0, 1.0, 201)
    turn_line = 1.05 * max(bend_at(e) + chord_at(e) for e in fine)
    normal = np.zeros((n, 3)); chord_dir = np.zeros((n, 3))
    chord = np.zeros(n); width = np.zeros(n); eta = np.zeros(n)
    for i in range(n):
        e0, e1 = edges[i], edges[i + 1]
        em = 0.5 * (e0 + e1)
        # The strip's chord is the mean over the strip, so that chord x width is its true area.
        samples = np.linspace(e0, e1, 9)
        c_mid = float(np.mean([chord_at(e) for e in 0.5 * (samples[:-1] + samples[1:])]))
        theta = float(twist[i]) if twist is not None else 0.0
        # Washout: the chord swings toward the lift's side (the leech goes to leeward), which
        # lowers the angle of attack.
        c_dir = math.cos(theta) * chord_dir0 + math.sin(theta) * normal_flat
        n_dir = math.cos(theta) * normal_flat - math.sin(theta) * chord_dir0
        # Each strip is a small rectangular wing: its bound vortex runs parallel to the mast at
        # the strip's own quarter chord. Neighbouring strips' bound pieces are therefore staggered
        # (a staircase up the luff); each one's trailing legs start at its own ends. That keeps
        # every strip's own two-dimensional part exact (the three-quarter point is half a chord
        # square behind its bound piece), however fast the chord changes at the foot and the head.
        luff_point = foot + mast * (em * luff) + chord_dir0 * bend_at(em)
        quarter = luff_point + c_dir * (0.25 * c_mid)
        half_width = 0.5 * (e1 - e0) * luff
        lower[i] = quarter - mast * half_width
        upper[i] = quarter + mast * half_width
        control[i] = luff_point + c_dir * (0.75 * c_mid)
        for turn_point, floor_point, e_edge, bound_end in ((lower_turn, lower_floor, e0, lower[i]),
                                                            (upper_turn, upper_floor, e1, upper[i])):
            start = foot + mast * (e_edge * luff)
            run = turn_line
            level_run = 0.0
            if leg_floor is not None and chord_dir0[2] < 0.0:
                reach = (start[2] - (leg_floor + 0.02)) / -chord_dir0[2]     # how far aft before the deck
                behind_bound = float((bound_end - start) @ chord_dir0)        # the leg starts here
                sinking = min(run, max(reach, behind_bound + 1e-3))
                # The rest of the way to the turn line level: as far aft as the sinking leg
                # would have come.
                level_run = (run - sinking) * math.cos(rake)
                run = sinking
            floor_point[i] = start + chord_dir0 * run
            turn_point[i] = floor_point[i] + level_dir * level_run
        normal[i], chord_dir[i] = n_dir, c_dir
        chord[i], width[i], eta[i] = c_mid, (e1 - e0) * luff, em
    mid = 0.5 * (upper + lower)
    floored = leg_floor is not None
    return Sail(upper, lower, control, upper_turn, lower_turn, mid, normal, chord_dir, mast, chord, width, eta,
                float(np.sum(chord * width)), luff, foot, joint,
                upper_floor if floored else None, lower_floor if floored else None)


# ---------------------------------------------------------------------------------------------
# Mirror images: the deck, a tunnel's floor, ceiling and side walls
# ---------------------------------------------------------------------------------------------

@dataclass
class Image:
    """One mirror image of the whole vortex system. A point x of the real world corresponds to
    the point flip * (x - shift) of the system that is mirrored; the velocity found there is
    turned back with the same flips and scaled by `strength` (1 = a solid wall)."""
    flip: np.ndarray       # (3,) of +1 / -1
    shift: np.ndarray      # (3,)
    strength: float = 1.0


def deck_image(z_plane: float, strength: float = 1.0) -> list[Image]:
    """The water or the deck at height z_plane as a (partial) mirror."""
    return [Image(np.array([1.0, 1.0, -1.0]), np.array([0.0, 0.0, 2.0 * z_plane]), strength)]


def tunnel_images(z_floor: float, z_ceiling: float, y_left: float | None = None,
                  y_right: float | None = None, rounds: int = 12) -> list[Image]:
    """A closed wind tunnel as mirror images: the floor and the ceiling, and the two side walls
    if given. Two facing walls make an endless row of images; `rounds` is how many are kept each
    way (the far ones cancel in pairs, so the sum settles quickly: check_solver.py)."""
    def row(lo: float, hi: float) -> list[tuple[float, float]]:
        span = hi - lo
        out = []
        for k in range(-rounds, rounds + 1):
            out.append((1.0, 2.0 * k * span))            # shifted copy
            out.append((-1.0, 2.0 * lo + 2.0 * k * span))  # mirrored copy
        return out
    z_row = row(z_floor, z_ceiling)
    y_row = row(y_left, y_right) if y_left is not None else [(1.0, 0.0)]
    images = []
    for fz, sz in z_row:
        for fy, sy in y_row:
            if fz == 1.0 and sz == 0.0 and fy == 1.0 and sy == 0.0:
                continue   # the sail itself
            images.append(Image(np.array([1.0, fy, fz]), np.array([0.0, sy, sz])))
    return images


# ---------------------------------------------------------------------------------------------
# The horseshoe vortex
# ---------------------------------------------------------------------------------------------

def _segment(r1: np.ndarray, r2: np.ndarray, skip: np.ndarray | None = None) -> np.ndarray:
    """A straight vortex piece of unit strength from point 1 to point 2; r1, r2 (p, h, 3) run from
    its ends to the points. Zero for a point on the piece's own line."""
    n1 = np.linalg.norm(r1, axis=2)
    n2 = np.linalg.norm(r2, axis=2)
    dot = np.einsum("phk,phk->ph", r1, r2)
    denominator = n1 * n2 * (n1 * n2 + dot)
    on_line = np.abs(denominator) < 1e-10 * np.maximum(n1 * n2, 1e-12) ** 2
    if skip is not None:
        on_line = on_line | skip
    out = (n1 + n2)[..., None] * np.cross(r1, r2) / np.where(on_line, 1.0, denominator)[..., None]
    return np.where(on_line[..., None], 0.0, out)


def _leg_out(r: np.ndarray, wake: np.ndarray) -> np.ndarray:
    """A vortex of unit strength leaving a point and running downwind for ever; r (p, h, 3) runs
    from that point to the points."""
    n = np.linalg.norm(r, axis=2)
    return np.cross(wake[None, None, :], r) / np.maximum(n * (n - r @ wake), 1e-12)[..., None]


def horseshoe_velocity(points: np.ndarray, sail: "Sail", wake: np.ndarray,
                       skip_bound: np.ndarray | None = None) -> np.ndarray:
    """Velocity at points (p, 3) induced by every strip's horseshoe at unit strength: (p, n, 3).
    A horseshoe comes in from far downwind to the upper turn point, runs along the sail to the
    upper end of the bound piece, down the bound piece, back along the sail to the lower turn
    point and away downwind. `wake` is the unit vector downwind. With a deck under the foot a
    leg goes by its floor point between the bound piece and the turn point (make_sail).
    skip_bound (p, n) of bool: leave out the bound piece (a point on its own bound line).
    The pieces' formula: Phillips and Snyder (2000), "Modern adaptation of Prandtl's classic
    lifting-line theory", J. Aircraft 37(4), eq. 5; Katz and Plotkin, Low-Speed Aerodynamics."""
    def to(points_from: np.ndarray) -> np.ndarray:
        return points[:, None, :] - points_from[None, :, :]
    r_ut, r_u, r_l, r_lt = to(sail.upper_turn), to(sail.upper), to(sail.lower), to(sail.lower_turn)
    total = _leg_out(r_lt, wake) - _leg_out(r_ut, wake)
    if sail.upper_floor is None:
        total = total + _segment(r_ut, r_u) + _segment(r_u, r_l, skip_bound) + _segment(r_l, r_lt)
    else:
        r_uf, r_lf = to(sail.upper_floor), to(sail.lower_floor)
        total = (total + _segment(r_ut, r_uf) + _segment(r_uf, r_u) + _segment(r_u, r_l, skip_bound)
                 + _segment(r_l, r_lf) + _segment(r_lf, r_lt))
    return total / FOUR_PI


def _with_images(function, sail: "Sail", points: np.ndarray, wake: np.ndarray, images: list[Image]) -> np.ndarray:
    """function(points, wake) for the sail itself plus every mirror image of it."""
    total = function(points, wake)
    for image in images:
        mirrored_points = image.flip[None, :] * (points - image.shift[None, :])
        total = total + image.strength * image.flip[None, None, :] * function(mirrored_points, image.flip * wake)
    return total


def influence(sail: Sail, points: np.ndarray, wake: np.ndarray, images: list[Image],
              own_bound_off: bool) -> np.ndarray:
    """Velocity at points (one per strip) per unit circulation of every strip, with the images:
    (n, n, 3). own_bound_off: leave out a strip's own bound piece (for points on the bound line).
    The bound piece runs from the strip's upper end down to its lower end, so that a positive
    circulation lifts toward +normal (checked in check_solver.py)."""
    skip = np.eye(sail.n, dtype=bool) if own_bound_off else None
    own = horseshoe_velocity(points, sail, wake, skip)
    others = _with_images(lambda p, w: horseshoe_velocity(p, sail, w), sail, points, wake, images) - horseshoe_velocity(points, sail, wake)
    return own + others


def far_wake_velocity(points: np.ndarray, sail: "Sail", wake: np.ndarray) -> np.ndarray:
    """Velocity far downwind of the sail (the "Trefftz plane"), where each horseshoe is just its
    two trailing legs, endless both ways: at points (p, 3), per unit strength, (p, n, 3). Only the
    position across the wake matters. Half of this is what the trailing vortices induce at the
    lifting line itself; the induced drag follows from it exactly (Munk's stagger theorem),
    wherever along the chord each strip's bound piece sits."""
    def leg(r: np.ndarray) -> np.ndarray:
        across = r - (r @ wake)[..., None] * wake[None, None, :]
        return np.cross(wake[None, None, :], across) / np.maximum(np.einsum("phk,phk->ph", across, across), 1e-12)[..., None]
    r_upper = points[:, None, :] - sail.upper_turn[None, :, :]
    r_lower = points[:, None, :] - sail.lower_turn[None, :, :]
    return (leg(r_lower) - leg(r_upper)) / (2.0 * math.pi)


def far_wake_influence(sail: Sail, wake: np.ndarray, images: list[Image]) -> np.ndarray:
    """far_wake_velocity at the middle of every strip's own piece of wake, per unit circulation
    of every strip, with the images: (n, n, 3)."""
    points = 0.5 * (sail.upper_turn + sail.lower_turn)
    return _with_images(lambda p, w: far_wake_velocity(p, sail, w), sail, points, wake, images)


# ---------------------------------------------------------------------------------------------
# The solve
# ---------------------------------------------------------------------------------------------

@dataclass
class Flow:
    """A solved sail. Forces in newtons for air density rho; coefficients over q x area with q
    from `speed_ref` (the wind's speed the coefficients are referred to)."""
    sail: Sail
    gamma: np.ndarray            # (n,) circulation
    alpha_geo: np.ndarray        # (n,) each strip's geometric angle in the plane square to the mast
    alpha_eff: np.ndarray        # (n,) minus the downwash: what the section curve sees
    v_perp: np.ndarray           # (n,) the wind's speed square to the mast
    cl: np.ndarray               # (n,) section lift coefficient (over v_perp)
    cd: np.ndarray               # (n,) section profile drag coefficient
    strip_force: np.ndarray      # (n, 3) each strip's force
    force: np.ndarray            # (3,)
    moment: np.ndarray           # (3,) about sail.joint
    q_ref: float
    iterations: int = 0
    residual: float = 0.0
    extra: dict = field(default_factory=dict)

    @property
    def lift_coefficient(self) -> float:      # across the wind, level
        return float(self.force[1] / (self.q_ref * self.sail.area))

    @property
    def drag_coefficient(self) -> float:
        return float(self.force[0] / (self.q_ref * self.sail.area))

    @property
    def vertical_coefficient(self) -> float:
        return float(self.force[2] / (self.q_ref * self.sail.area))

    def part_coefficients(self, parts: int = 6) -> tuple[np.ndarray, np.ndarray]:
        """Lift and drag of equal slices of the luff, each over the WHOLE sail's area (as Hou et
        al.'s Fig. 11 turns out to be). A strip that straddles two slices is shared by overlap."""
        lift = np.zeros(parts); drag = np.zeros(parts)
        half = 0.5 * self.sail.width / self.sail.luff
        for i in range(self.sail.n):
            lo, hi = self.sail.eta[i] - half[i], self.sail.eta[i] + half[i]
            for k in range(parts):
                overlap = max(0.0, min(hi, (k + 1) / parts) - max(lo, k / parts)) / (hi - lo)
                lift[k] += overlap * self.strip_force[i, 1]
                drag[k] += overlap * self.strip_force[i, 0]
        scale = self.q_ref * self.sail.area
        return lift / scale, drag / scale

    def roll_moment_height(self) -> float:
        """The force's height as the tunnels report it: the level moment about the mast foot over
        the level force (Zhang's Zr = Mr / Fa; Mok's z_cp), in metres above the joint."""
        level_moment = math.hypot(self.moment[0], self.moment[1])
        level_force = math.hypot(self.force[0], self.force[1])
        return level_moment / level_force if level_force > 0.0 else float("nan")


class LiftingLine:
    """The strips' shared downwash for one geometry: build once, solve for any section curves."""

    def __init__(self, sail: Sail, wind: np.ndarray | None = None, images: list[Image] | None = None,
                 rho: float = 1.225):
        self.sail = sail
        self.rho = rho
        self.images = images or []
        n = sail.n
        # The wind at each strip: one vector for all, or (n, 3) for a sheared or moving rig.
        if wind is None:
            wind = np.array([1.0, 0.0, 0.0])
        self.wind = np.broadcast_to(np.asarray(wind, dtype=float), (n, 3)).copy()
        mean_wind = self.wind.mean(axis=0)
        self.speed_ref = float(np.linalg.norm(mean_wind))
        self.wake = mean_wind / self.speed_ref
        # The wind square to the mast, and each strip's geometric angle of attack in that plane.
        along = self.wind @ sail.mast
        perp = self.wind - along[:, None] * sail.mast[None, :]
        self.v_perp = np.linalg.norm(perp, axis=1)
        self.alpha_geo = np.arctan2(np.einsum("ik,ik->i", perp, sail.normal),
                                    np.einsum("ik,ik->i", perp, sail.chord_dir))
        # Downwash at the three-quarter points, along each strip's normal, per unit circulation.
        at_control = influence(sail, sail.control, self.wake, self.images, own_bound_off=False)
        self.w = np.einsum("ijk,ik->ij", at_control, sail.normal)
        # The velocity the trailing vortices induce at each strip's bound piece (for the forces'
        # direction: it tilts the lift back, which is the induced drag): half the far wake's.
        self.at_bound = 0.5 * far_wake_influence(sail, self.wake, self.images)
        self.own_2d = 1.0 / (math.pi * sail.chord)   # the strip's own 2D part at 3/4 chord, per unit circulation

    def effective_angle(self, gamma: np.ndarray) -> np.ndarray:
        return self.alpha_geo + (self.w @ gamma + self.own_2d * gamma) / self.v_perp

    def solve_linear(self, slope: float = 2.0 * math.pi, zero_lift: np.ndarray | float = 0.0) -> Flow:
        """Straight section curves cl = slope x (alpha_eff - zero_lift): one linear solve."""
        s = self.sail
        k = 0.5 * self.v_perp * s.chord * slope
        # gamma = k (alpha_geo - zero_lift + (W gamma + own gamma) / v)
        a = np.eye(s.n) - (k / self.v_perp)[:, None] * (self.w + np.diag(self.own_2d))
        gamma = np.linalg.solve(a, k * (self.alpha_geo - zero_lift))
        alpha_eff = self.effective_angle(gamma)
        return self._finish(gamma, alpha_eff, slope * (alpha_eff - zero_lift), np.zeros(s.n), 1, 0.0)

    def solve(self, section_cl, section_cd=None, start: np.ndarray | None = None,
              max_iterations: int = 60, tolerance: float = 1e-10, coupled: bool = False,
              section_plate=None) -> Flow:
        """Any section curves: section_cl(alpha_eff array) -> cl array (one per strip), the same
        for section_cd. Newton's method from `start` (default: no circulation).
        section_plate(alpha_eff) -> (cl, cd, centre, camber) arrays: the part of each strip's lift
        and drag that is a stalled plate's (already inside section_cl and section_cd), where on
        the chord that part acts (a share of the chord from the luff), and the attached flow's
        camber moment (below). The plate's part acts square to and along the wind as it comes;
        the rest is tilted by the trailing vortices and acts behind the quarter chord by the
        camber moment over its own force (_finish).

        Why not simply repeat "work out the downwash, read the curve, set the circulation"? With
        strips much narrower than their chord, a strip's own trailing legs answer a change of its
        circulation about ten times over, so that plain repetition overshoots and blows up unless
        it is damped to a crawl. Newton's method uses the downwash matrix itself (and each
        curve's slope at the present angle) and settles in a few rounds."""
        s = self.sail
        gamma = np.zeros(s.n) if start is None else start.copy()
        half_vc = 0.5 * self.v_perp * s.chord
        d_alpha = (self.w + np.diag(self.own_2d)) / self.v_perp[:, None]   # d alpha_eff / d gamma
        scale = float(np.max(np.abs(half_vc))) + 1e-12
        delta = 1e-5

        def miss_of(g: np.ndarray) -> np.ndarray:
            return g - half_vc * section_cl(self.effective_angle(g))

        miss = miss_of(gamma)
        iterations = 0
        for iterations in range(1, max_iterations + 1):
            if np.max(np.abs(miss)) / scale < tolerance:
                break
            alpha_eff = self.effective_angle(gamma)
            if coupled:
                # A strip's lift also depends on its neighbours' angles (the stall state spread
                # along the luff): the full table of slopes, one strip's angle nudged at a time.
                slopes = np.zeros((s.n, s.n))
                for j in range(s.n):
                    nudge = np.zeros(s.n); nudge[j] = delta
                    slopes[:, j] = (section_cl(alpha_eff + nudge) - section_cl(alpha_eff - nudge)) / (2.0 * delta)
                jacobian = np.eye(s.n) - half_vc[:, None] * (slopes @ d_alpha)
            else:
                curve_slope = (section_cl(alpha_eff + delta) - section_cl(alpha_eff - delta)) / (2.0 * delta)
                jacobian = np.eye(s.n) - (half_vc * curve_slope)[:, None] * d_alpha
            change = np.linalg.solve(jacobian, -miss)
            factor = 1.0
            while True:
                trial = miss_of(gamma + factor * change)
                if np.max(np.abs(trial)) < np.max(np.abs(miss)) or factor < 1e-3:
                    break
                factor *= 0.5
            gamma, miss = gamma + factor * change, trial
        alpha_eff = self.effective_angle(gamma)
        cl = section_cl(alpha_eff)
        cd = section_cd(alpha_eff) if section_cd is not None else np.zeros(s.n)
        cl_plate, cd_plate, plate_centre, camber = section_plate(alpha_eff) if section_plate is not None else (None, None, None, None)
        if section_cd is None:
            cd_plate = None
        return self._finish(gamma, alpha_eff, cl, cd, iterations, float(np.max(np.abs(miss)) / scale), cl_plate, cd_plate, plate_centre, camber)

    def from_circulation(self, gamma: np.ndarray, cd: np.ndarray | None = None,
                         cl_plate: np.ndarray | None = None, cd_plate: np.ndarray | None = None,
                         plate_centre: np.ndarray | None = None) -> Flow:
        """The flow for a given circulation (the fit backwards): the downwash and the forces
        follow from it; each strip's section lift is whatever that circulation means.
        cl_plate, cd_plate: the stalled plate's part of the lift and of `cd` (see solve())."""
        s = self.sail
        alpha_eff = self.effective_angle(gamma)
        cl = gamma / (0.5 * self.v_perp * s.chord)
        return self._finish(gamma, alpha_eff, cl, cd if cd is not None else np.zeros(s.n), 0, 0.0, cl_plate, cd_plate, plate_centre)

    def _finish(self, gamma, alpha_eff, cl, cd, iterations, residual, cl_plate=None, cd_plate=None, plate_centre=None, camber=None) -> Flow:
        s = self.sail
        half_vc = 0.5 * self.v_perp * s.chord
        gamma_plate = half_vc * cl_plate if cl_plate is not None else np.zeros(s.n)
        cd_plate = cd_plate if cd_plate is not None else np.zeros(s.n)
        # Attached flow: Kutta-Joukowski on each bound piece with the local velocity (the wind
        # plus what the trailing vortices induce there): the lift and the induced drag in one.
        # The stalled plate's part of the lift: square to the wind as it comes. (A separated
        # flow does not follow the turn the trailing vortices give the stream; the measured
        # loads say the same: with the plate's force along and across the plain wind one plate
        # number fits the drag at 38, 53 and 83 degrees within 4 %, with the tilt it cannot.)
        local = self.wind + np.einsum("ijk,j->ik", self.at_bound, gamma)
        bound = s.lower - s.upper
        attached_force = self.rho * (gamma - gamma_plate)[:, None] * np.cross(local, bound)
        plate_force = self.rho * gamma_plate[:, None] * np.cross(self.wind, bound)
        # Profile drag along the local wind square to the mast; the plate's along the plain wind.
        local_perp = local - (local @ s.mast)[:, None] * s.mast[None, :]
        speed = np.linalg.norm(local_perp, axis=1)
        wind_perp = self.wind - (self.wind @ s.mast)[:, None] * s.mast[None, :]
        wind_speed = np.linalg.norm(wind_perp, axis=1)
        pressure = 0.5 * self.rho * self.v_perp ** 2 * s.chord * s.width
        attached_force = attached_force + (pressure * (cd - cd_plate))[:, None] * local_perp / speed[:, None]
        plate_force = plate_force + (pressure * cd_plate)[:, None] * wind_perp / wind_speed[:, None]
        strip_force = attached_force + plate_force
        force = strip_force.sum(axis=0)
        # Where the forces act along the chord. The stalled plate's part: at plate_centre of the
        # chord from the luff. Attached flow's: behind the quarter chord (the bound piece) by the
        # section's camber moment over its own force square to the chord. A bellied section
        # carries a moment of its own that is the same at every angle below its stall (the
        # quarter chord is where a section's force GROWS with the angle, not where it sits), so
        # its force sits at 0.25 + camber moment / normal-force coefficient of the chord:
        # further aft the less the section carries. `camber` is that moment per strip, as a
        # coefficient over the strip's pressure x chord, for the share of the flow that is
        # attached (sections.camber_moments(); Hou et al. 2024, Fig. 12). The force is never
        # placed behind CENTRE_ATTACHED_MAX of the chord: a strip that carries next to nothing
        # (a feathered top, a luffing sail) has no set belly to hold a moment with.
        normal_attached = np.einsum("ik,ik->i", attached_force, s.normal)
        centre_attached = np.full(s.n, 0.25)
        if camber is not None:
            behind = np.asarray(camber, dtype=float) * pressure / np.maximum(np.abs(normal_attached), 1e-12)
            centre_attached = 0.25 + np.minimum(behind, CENTRE_ATTACHED_MAX - 0.25)
        attached_at = s.mid + s.chord_dir * ((centre_attached - 0.25) * s.chord)[:, None]
        plate_at = s.mid if plate_centre is None else s.mid + s.chord_dir * ((plate_centre - 0.25) * s.chord)[:, None]
        moment = (np.cross(attached_at - s.joint[None, :], attached_force) + np.cross(plate_at - s.joint[None, :], plate_force)).sum(axis=0)
        q_ref = 0.5 * self.rho * self.speed_ref ** 2
        return Flow(s, gamma, self.alpha_geo.copy(), alpha_eff, self.v_perp.copy(), cl, cd,
                    strip_force, force, moment, q_ref, iterations, residual,
                    {"cl_plate": gamma_plate / half_vc, "cd_plate": cd_plate, "plate_force": plate_force,
                     "plate_centre": plate_centre if plate_centre is not None else np.full(s.n, 0.25),
                     "centre_attached": centre_attached})
