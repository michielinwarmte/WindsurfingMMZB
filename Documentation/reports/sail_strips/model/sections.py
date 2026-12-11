"""The fit backwards: Hou et al.'s six parts turned into section curves (PLAN.md 3.5, step S1).

Hou et al. (2024, Fig. 11) give the lift and drag of six equal slices of the rigid sail's height in
open air, at 14 angles of attack. Each slice's numbers still hold the downwash the whole sail
makes on it. The strips need the curve of the section alone: lift and profile drag against the
angle the section really meets (alpha_eff, the geometric angle less the downwash).

The section curve (the same form at every height; Kirchhoff's separated-flow blend, the usual
way to write an airfoil's stall in a few numbers):

    attached(alpha) = slope x (alpha - zero)          the thin-airfoil line
    stalled(geo)    = plateau x plate(geo) x cos(geo)         a stalled plate: a force square to it,
                                                              across and along the wind as it comes
    f(alpha)        = 1 / (1 + exp((alpha - stall) / width))     1 = attached, 0 = let go
    cl              = f x attached + (1 - f) x stalled
    cd              = f x (cd0 + drag_rise x attached^2) + (1 - f) x plate_drag x plate(geo) x sin(geo)

alpha is the angle the section really meets (the geometric angle less the downwash). geo is the
strip's GEOMETRIC angle, the angle between the wind and its cloth, without the downwash: the
stalled part is a plate in the wind it gets. (Until 11 December 2026 the stalled part took alpha
too. A plate's lift falls as its angle grows past 40 degrees or so, and a lift that falls with
the angle, fed back through the neighbours' downwash, has no single steady answer: past 50
degrees the strips settled in a sawtooth, one strip square to the wind and the next at 60
degrees, and the game's one-step solve met equations with no usable answer. The downwash is an
attached-flow idea in the first place: it says how the trailing vortices turn the flow a wing
section then follows; a separated flow follows nothing. With the plate on the geometric angle
the strips' equations are straight lines in the circulation once the stall states are known,
with one answer at every angle. Measured in model/game_model.py's history: PLAN.md log.)

Per height three numbers shape the lift: `zero` (the zero-lift angle: the section's camber and
the rigged shape's own twist), `stall` (the angle where half the flow has let go) and `width`
(how sudden the stall is). They are given at six heights ("nodes", the middles of six equal
shares of the luff); a strip takes its numbers between the nodes by its height. `slope` is 2 pi
per radian, thin-airfoil theory, not fitted: the data cannot tell it (with strips much narrower
than their chord a strip's load is set by the downwash, hardly by its own slope; left free the
fit runs to 1.15 to 1.4 x 2 pi for a gain of 0.001 in the miss; one slope for the whole sail
left free runs to 1.6 x 2 pi with every height stalling early and slowly instead, and the
rig-back check B4 gets worse: the fit trades slope against stall, so it stays at theory's). `plateau` and `plate_drag` are
one number each for the whole sail.

The fit: the strip model (lifting_line.py) is run forwards at the paper's 14 angles, from the
smallest up, each starting from the one before (so the answer is always the branch reached from
attached flow), and the 19 lift numbers are adjusted by least squares (Levenberg-Marquardt) until
the model's six part lifts are as close to the paper's 84 as they get. Then the drag: with the
lift fixed, the six cd0 and plate_drag follow from the 84 part drags by linear least squares
(the model's own induced drag taken out first).

Why not read each part's curve off point by point: tried, and it does not hold. While a section
is attached its load hardly depends on its own curve, so the data say nothing there and an exact
fit runs away; and near the stall the strip model has more than one answer, between which
point-by-point curves make it jump. A smooth curve with few numbers has neither problem, and
its misses are an honest measure of what the strips cannot do.

The paper's six parts are level slices of the sail as it stood (rig-back 16.5 degrees); the strips
are square to the line from the mast base to the head. So each strip's force is shared over the
parts by how much of the strip's area lies in each level slice (part_matrix()).

Run: python -I Documentation/reports/sail_strips/model/sections.py [strips]   (writes section_model_<strips>.json)
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
import evidence  # noqa: E402
import lifting_line as ll  # noqa: E402
from outline import Planform  # noqa: E402

PARTS = ("part1_foot", "part2", "part3", "part4", "part5", "part6_head")
NODE_ETA = (np.arange(6) + 0.5) / 6.0
HOU_ANGLES = (3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 20.0, 23.0, 24.0, 26.0, 28.0, 38.0, 53.0, 83.0)
# How much each angle counts in the fit: the lifting line is at home below and through the
# stall; far past it (53 degrees and up) the sail is a bluff body and the strips only need the
# right level, so those angles count for less.
ANGLE_WEIGHT = (1.0,) * 12 + (0.5, 0.25)
SECTION_SLOPE_PER_RAD = 2.0 * math.pi   # thin-airfoil theory; not fitted (see the header)
DEFAULT_STRIPS = 12

# The tunnel model: the 9.0 at a quarter scale (Mok et al. 2023, 3.1; Hou et al. 2024, 2.1). The
# traced 8.0's outline, scaled to the model's 0.56 m2, gives 1.36 m from the mast base to the head
# (the paper: 1.38 m) and a largest chord of 0.569 m (its drawing: 0.57 m): the same shape.
PLANFORM = Planform("base_to_head")
MODEL_AREA = 0.56
MODEL_SCALE = math.sqrt(MODEL_AREA / PLANFORM.area)
MODEL_LUFF = PLANFORM.length * MODEL_SCALE
MODEL_BASE_TO_TACK = PLANFORM.base_to_tack * MODEL_SCALE
MODEL_RIG_BACK_DEG = 16.5      # the shape as captured and as the CFD ran it
# The tunnel (Mok et al. 2023): 2.5 m wide, 2 m high; the model hangs from the ceiling, head and
# foot at least 0.3 m from the walls at every angle. With the head 0.3 m off at rig-back 6.5 the
# mast base is 0.35 m from its wall. (Turned over here: the base's wall is the floor.)
TUNNEL_HEIGHT = 2.0
TUNNEL_HALF_WIDTH = 1.25
MODEL_BASE_HEIGHT = TUNNEL_HEIGHT - 0.30 - (MODEL_LUFF + MODEL_BASE_TO_TACK) * math.cos(math.radians(6.5))


# The camber moment: the moment a bellied section carries about its quarter chord whatever its
# angle (below the stall), as a coefficient over pressure x chord. It puts the attached flow's
# force behind the quarter chord by moment / normal-force coefficient (lifting_line._finish()).
# Hou et al. 2024, Fig. 12 gives the pressure round one section, the middle of Part 2 (section
# ii, the fullest: camber 0.11 of the chord), at 6, 12 and 18 degrees: the load sits at 0.381,
# 0.314 and 0.313 of the chord, which is 0.052, 0.048 and 0.063 behind the quarter chord times
# the normal-force coefficient: one number within its scatter, 0.054 (load_centre.py; the curves
# in data/hou2024_fig12_pressure_part2.csv). Thin-aerofoil theory for a plain arc of that depth
# says pi x 0.11 = 0.35: the real section, with its mast and a flow that has partly let go at
# the leech, carries a sixth of it. So the number is the CFD's, not theory's.
# The other five heights have no pressure curves below the stall (Fig. 13 shows them at 28
# degrees only): they take the moment in proportion to their camber (the paper's Table 1, at
# exactly the six node heights), as theory has it for sections of one family. An estimate.
# The paper's coefficients are over the whole wind's pressure; the strips work with the wind
# square to the mast (at the CFD's rig-back of 16.5 degrees and these angles 0.923 of it), so
# the strips' number is 0.054 / 0.923.
# CAMBER_MOMENT=<number> in the environment: another value for section ii (0: the model as it
# was until 11 December 2026, every attached strip's force at the quarter chord).
HOU_CAMBER = (0.085, 0.11, 0.10, 0.065, 0.047, 0.047)
CAMBER_MOMENT_SECTION_II = float(__import__("os").environ.get("CAMBER_MOMENT", "0.054"))


def camber_moments() -> list[float]:
    """The camber moment at the six node heights, over the pressure of the wind square to the mast."""
    square_share = 1.0 - (math.sin(math.radians(MODEL_RIG_BACK_DEG)) * math.cos(math.radians(12.0))) ** 2
    return [CAMBER_MOMENT_SECTION_II / square_share * camber / HOU_CAMBER[1] for camber in HOU_CAMBER]


# How strongly neighbouring heights are held to stall alike (per radian of kink in the stall
# angle or width up the luff, in the fit's units of lift coefficient). 0 = not at all.
STALL_ALIKE = float(__import__("os").environ.get("STALL_ALIKE", "0.4"))


# The same rule for the zero-lift angles, OFF (0). Tried at 0.15 on 12 strips (11 December 2026):
# the foot's zigzag (-0.5 then -12.8 degrees) smooths to -3.2, -8.9 and the rig-back check B4
# moves a little the right way (0.879 -> 0.872 at 6 degrees, 0.829 measured), but part 2's stall
# then comes 4 degrees late (B2 allows 3). The 24-strip fit needs no such rule (-7.0, -9.7).
ZERO_ALIKE = float(__import__("os").environ.get("ZERO_ALIKE", "0.0"))


def model_file(n: int) -> Path:
    return HERE / f"section_model_{n}.json"


def model_sail(n: int, aoa_deg: float, rig_back_deg: float = MODEL_RIG_BACK_DEG, in_tunnel: bool = False,
               spacing: str = "equal") -> ll.LiftingLine:
    """The quarter-scale rigid model as n strips, in open air or in its tunnel."""
    sail = ll.make_sail(
        MODEL_LUFF, MODEL_AREA, PLANFORM.chord_shape, n, math.radians(rig_back_deg), math.radians(aoa_deg),
        tack_height=MODEL_BASE_HEIGHT if in_tunnel else 0.0, joint_below_tack=MODEL_BASE_TO_TACK, spacing=spacing,
        bend_aft=lambda eta: PLANFORM.luff_offset_shape(eta) * MODEL_LUFF)
    images = ll.tunnel_images(0.0, TUNNEL_HEIGHT, -TUNNEL_HALF_WIDTH, TUNNEL_HALF_WIDTH) if in_tunnel else []
    return ll.LiftingLine(sail, images=images)


def node_weights(eta: np.ndarray) -> np.ndarray:
    """(n, 6): each strip's value as a mix of the six nodes' by its height; below the first node
    and above the last, that node's value."""
    weights = np.zeros((len(eta), 6))
    for i, e in enumerate(eta):
        x = min(max(e * 6.0 - 0.5, 0.0), 5.0)
        k = min(int(math.floor(x)), 4)
        weights[i, k] = 1.0 - (x - k)
        weights[i, k + 1] = x - k
    return weights


def part_matrix(sail: ll.Sail, rig_back_deg: float = MODEL_RIG_BACK_DEG, parts: int = 6,
                load: str = "attached") -> np.ndarray:
    """(parts, n): the share of each strip's force that lands in each of the paper's level slices
    (equal shares of the sail's height as it stands at this rig-back, the foot's lowest point to
    the head). With the rig raked back a strip's mast side stands higher than its leech side (a
    quarter of a slice at the widest chord), so where along the chord the force sits matters:
      "attached": the pressure difference is largest at the mast and fades to nothing at the
                  leech (it must be nothing there), as (1 - t)^2 with t the share of the chord
                  from the luff: the pull's centre at a quarter of the chord, where thin-aerofoil
                  theory has it and where the rigid model's measured yawing moment puts it
                  (check B6; a straight fade, centre at a third, was 20 % too far aft);
      "stalled":  spread evenly along the chord (a stalled plate's centre is near the middle)."""
    rake = math.radians(rig_back_deg)
    edges = np.concatenate([sail.eta - 0.5 * sail.width / sail.luff, [1.0]])
    heights = []      # per strip: sample heights and their weights
    for i in range(sail.n):
        zs, ws = [], []
        for e in np.linspace(edges[i], edges[i + 1], 13)[1::2]:
            chord = PLANFORM.chord_shape(e) * sail.area / sail.luff
            offset = PLANFORM.luff_offset_shape(e) * sail.luff
            for t in (np.arange(20) + 0.5) / 20.0:
                along_chord = offset + t * chord
                zs.append(e * sail.luff * math.cos(rake) - along_chord * math.sin(rake))
                ws.append(chord * (3.0 * (1.0 - t) ** 2 if load == "attached" else 1.0))
        heights.append((np.array(zs), np.array(ws)))
    low = min(z.min() for z, _ in heights)
    high = max(z.max() for z, _ in heights)
    matrix = np.zeros((parts, sail.n))
    for i, (zs, ws) in enumerate(heights):
        band = np.clip(((zs - low) / (high - low) * parts).astype(int), 0, parts - 1)
        for k in range(parts):
            matrix[k, i] = ws[band == k].sum() / ws.sum()
    return matrix


def hou_parts() -> tuple[np.ndarray, np.ndarray, dict]:
    """The paper's part lifts and drags at HOU_ANGLES (14, 6), over the whole sail's area.
    The drag chart lacks the foot's points below 12 degrees and at 28, and part 5's below 12 (the
    markers hide each other). The six drags add up to about 0.03 less than the whole sail's (Fig.
    9b) at EVERY angle (0.026 at 12, 0.034 at 24, 0.031 at 53, 0.032 at 83 degrees), while the six
    lifts add up to the whole: a fixed drag that is not the sail's, most likely the support under
    the foot. So the missing points are filled as: part 5 in proportion to its neighbours, the
    foot as the whole less that fixed part less the others. They are marked as estimates and
    count for nothing in the drag's fit (the returned mask)."""
    lift = evidence.load("hou_fig11a_part_lift")
    drag = evidence.load("hou_fig11b_part_drag")
    whole_drag = evidence.load("hou_fig9b_drag_open_air")["whole_sail_open_air"]
    cl = np.array([[evidence.interp(lift[p], a) for p in PARTS] for a in HOU_ANGLES])
    cd = np.array([[evidence.interp(drag[p], a) for p in PARTS] for a in HOU_ANGLES])
    measured_drag = ~np.isnan(cd)
    estimated = []
    # The lift chart lacks parts 2 and 3 at 83 degrees (hidden markers). The six lifts add up to
    # the whole sail's (Fig. 9a) within 0.01 everywhere else, so the two share what is left, in
    # the proportion they have at 53 degrees.
    whole_lift = evidence.load("hou_fig9a_lift_open_air")["whole_sail_open_air"]
    for r, a in enumerate(HOU_ANGLES):
        missing = np.isnan(cl[r])
        if missing.any():
            left = evidence.interp(whole_lift, a) - float(np.nansum(cl[r]))
            cl[r, missing] = left * cl[r - 1, missing] / float(np.sum(cl[r - 1, missing]))
            estimated += [(a, PARTS[k] + " lift") for k in np.flatnonzero(missing)]
    assert not np.isnan(cl).any()
    row12 = HOU_ANGLES.index(12.0)
    fixed = evidence.interp(whole_drag, 12.0) - float(np.nansum(cd[row12]))
    # Part 2 has no drag point at 3 degrees: it follows part 3, its neighbour, from 6 degrees.
    if math.isnan(cd[0, 1]):
        cd[0, 1] = cd[1, 1] * cd[0, 2] / cd[1, 2]
        estimated.append((HOU_ANGLES[0], "part2 drag"))
    for r, a in enumerate(HOU_ANGLES):
        if math.isnan(cd[r, 4]):
            cd[r, 4] = cd[row12, 4] * (cd[r, 3] + cd[r, 5]) / (cd[row12, 3] + cd[row12, 5])
            estimated.append((a, "part5 drag"))
        if math.isnan(cd[r, 0]):
            cd[r, 0] = evidence.interp(whole_drag, a) - fixed - float(np.sum(cd[r, 1:]))
            estimated.append((a, "part1_foot drag"))
    assert not np.isnan(cd).any()
    return cl, cd, {"fixed_drag_not_the_sails": fixed, "estimated_points": estimated, "measured_drag": measured_drag}


# The flow cannot let go over a slice of the sail much narrower than the sail is deep: a stalled
# patch is about a chord wide or wider. Without this a single strip flips to stalled between
# attached neighbours and the answer hops about with the angle and the number of strips. So a
# strip's stall state follows the angle averaged over its neighbours, with a bell-shaped weight
# this many local chords wide (the bell's standard deviation).
STALL_REACH_CHORDS = 0.5


def plate_shape(alpha: np.ndarray) -> np.ndarray:
    """How a stalled flat plate's force (square to the plate) grows with its angle, as a share of
    its value square to the wind: Hoerner's fit of plate measurements (Fluid-Dynamic Drag, 1965,
    ch. 3: Cn = 1 / (0.222 + 0.283 / sin alpha)), here divided by its value at 90 degrees."""
    sine = np.sin(np.clip(alpha, -math.pi / 2.0, math.pi / 2.0))
    return sine / (0.56 + 0.44 * np.abs(sine))


def plate_centre(angle: np.ndarray) -> np.ndarray:
    """Where a stalled flat plate's force acts, as a share of the chord from its leading edge:
    the free-streamline (Kirchhoff, Rayleigh 1876) result, 1/2 - 3/4 cos a / (4 + pi sin a)
    (Lamb, Hydrodynamics, art. 77): 0.31 edge-on, 0.38 at 30 degrees, 0.43 at 50, the middle
    square to the flow. Not fitted. Against the rigid model's measured yawing moment (check B6)
    it is right at 73 degrees and somewhat too far aft from 30 to 53."""
    sine = np.abs(np.sin(angle))
    return 0.5 - 0.75 * np.cos(angle) / (4.0 + math.pi * sine)


def stall_spread(sail: ll.Sail, reach_chords: float) -> np.ndarray:
    """(n, n): row i = how much each strip's angle counts in strip i's stall state."""
    along = sail.eta * sail.luff
    if reach_chords <= 0.0:
        return np.eye(sail.n)
    distance = (along[:, None] - along[None, :]) / (reach_chords * sail.chord[:, None])
    weight = np.exp(-0.5 * distance ** 2) * sail.width[None, :]
    return weight / weight.sum(axis=1, keepdims=True)


class SectionModel:
    """The section curves of the header for a set of strips (their heights as shares of the luff)."""

    def __init__(self, numbers: dict, sail: ll.Sail, rig_back_deg: float = MODEL_RIG_BACK_DEG):
        weights = node_weights(sail.eta)
        self.spread = stall_spread(sail, float(numbers.get("stall_reach_chords", STALL_REACH_CHORDS)))
        self.slope = float(numbers["slope_per_rad"])
        self.plateau = float(numbers["plateau"])
        self.zero = weights @ np.radians(numbers["zero_deg"])
        # Rake and twist together. The sail's surface falls away to leeward more and more up the
        # luff (the zero-lift angle rises towards the head: twist, and less belly). With the rig
        # raked back the wind runs partly UP the luff (its share: tan(rake) of the wind square to
        # the mast) and so meets a surface that falls away from it: seen from the section, a
        # smaller angle of attack. At the three-quarter-chord point, where the strip's flow is
        # judged, the surface lies (zero-lift angle) x (3/4 chord) to leeward, so the angle lost
        # is tan(rake) x d(zero)/d(height along the luff) x 3/4 chord. The fitted zero-lift
        # angles already hold this at the rig-back they were fitted at (16.5 degrees); only the
        # difference from there is added. No number is fitted for it; B4 checks it.
        # The cosine of the sweep: the share of the wind (along +x) that blows square to the mast.
        self.at(sail)
        along = sail.eta * sail.luff
        rise = np.gradient(self.zero, along) if sail.n > 1 else np.zeros(1)
        self.zero = self.zero + (math.tan(math.radians(rig_back_deg)) - math.tan(math.radians(MODEL_RIG_BACK_DEG))) * rise * 0.75 * sail.chord
        self.stall = weights @ np.radians(numbers["stall_deg"])
        self.width = weights @ np.radians(numbers["width_deg"])
        self.cd0 = weights @ np.array(numbers.get("cd0", [0.0] * 6))
        self.camber_moment = weights @ np.array(numbers.get("camber_moment", camber_moments()))
        self.plate_drag = float(numbers.get("plate_drag", 0.0))
        self.drag_rise = float(numbers.get("drag_rise", 0.0))

    # The cosine rule (only the wind square to the mast counts) belongs to attached flow. Once the
    # flow has let go, the sail is a plate across the wind: its force depends on the angle
    # between the wind and its surface and on the whole wind speed, however the plate is turned
    # in its own plane (Mok et al. 2023, Fig. 10a: from 33 to 73 degrees the lift is the same
    # within 0.03 at rig-back 6.5, 16.5 and 26.5). So the stall state and the stalled force go by
    # the plate's true angle; the strips' coefficients are over the wind square to the mast,
    # hence the division by cos_sweep squared.
    def at(self, line) -> "SectionModel":
        """Set the stance: the sweep (it changes a little with the angle of attack: the raked
        mast turns with the sail) and each strip's geometric angle, which the stalled part goes
        by. `line` is the LiftingLine of the stance (a bare Sail sets the sweep only; the stalled
        part then goes by the angle the curves are asked at: a section on its own).
        Call before using the curves on another stance."""
        sail = getattr(line, "sail", line)
        self.cos_sweep = math.sqrt(max(1.0 - float(sail.mast[0]) ** 2, 1e-9))
        self.alpha_geo = getattr(line, "alpha_geo", None)
        return self

    # A sail that has twisted open under load (twist.TwistedSections sets these two; here, the
    # rigged shape, both are nothing). `short`: what each strip's own angle is short of the
    # rigged sail's (its twist and the rake-and-twist term): the attached flow and the stall
    # state go by the angle less this. `plate_short`: how far the strip's cloth is turned away
    # (its twist alone): the stalled plate's angle is the geometric angle less this.
    # Every curve below takes the angle as the lifting line gives it and takes these off itself,
    # once. (Until 11 December 2026 TwistedSections took `short` off before calling the curves
    # AND the curves' inner call of attached_share() took it off again: a twisted strip stalled
    # `short` too late. Found when the game's algorithm and this model parted ways past the
    # stall; the twist's fit was redone.)
    short = 0.0
    plate_short = 0.0

    def plate_angle(self, alpha: np.ndarray) -> np.ndarray:
        """The angle between the wind and each strip's cloth, for the stalled part."""
        own = alpha - self.short if self.alpha_geo is None else self.alpha_geo - self.plate_short
        return self.true_angle(own)

    def true_angle(self, alpha: np.ndarray) -> np.ndarray:
        """The angle between the wind and the sail's surface, from the angle in the plane square
        to the mast."""
        return np.arctan(np.tan(np.clip(alpha, -1.55, 1.55)) * self.cos_sweep)

    def attached_share(self, alpha: np.ndarray) -> np.ndarray:
        felt = self.true_angle(self.spread @ (alpha - self.short))        # the angle averaged over the neighbours within reach
        return 1.0 / (1.0 + np.exp(np.clip((felt - self.stall) / self.width, -60.0, 60.0)))

    def lift(self, alpha: np.ndarray) -> np.ndarray:
        f = self.attached_share(alpha)
        plate = self.plate_angle(alpha)
        stalled = self.plateau * plate_shape(plate) * np.cos(plate) / self.cos_sweep ** 2
        return f * self.slope * (alpha - self.short - self.zero) + (1.0 - f) * stalled

    def drag(self, alpha: np.ndarray) -> np.ndarray:
        f = self.attached_share(alpha)
        attached = self.cd0 + self.drag_rise * (self.slope * (alpha - self.short - self.zero)) ** 2
        return f * attached + (1.0 - f) * self.stalled_drag_shape(alpha) * self.plate_drag

    def plate_parts(self, alpha: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
        """The stalled plate's part of each strip's lift and drag, where on the chord it acts,
        and the attached share's camber moment (for LiftingLine.solve())."""
        stalled_share = 1.0 - self.attached_share(alpha)
        plate = self.plate_angle(alpha)
        return (stalled_share * self.plateau * plate_shape(plate) * np.cos(plate) / self.cos_sweep ** 2,
                stalled_share * self.plate_drag * self.stalled_drag_shape(alpha),
                plate_centre(plate),
                (1.0 - stalled_share) * self.camber_moment)

    def stalled_drag_shape(self, alpha: np.ndarray) -> np.ndarray:
        plate = self.plate_angle(alpha)
        return plate_shape(plate) * np.sin(plate) / self.cos_sweep ** 2


def sweep(lines: list[ll.LiftingLine], model: SectionModel, with_drag: bool = False) -> list[ll.Flow]:
    """The strip model at each of `lines` (rising angles of attack), each started from the one
    before: the branch reached from attached flow."""
    flows = []
    gamma = None
    for line in lines:
        model.at(line)
        flow = line.solve(model.lift, model.drag if with_drag else None, start=gamma, coupled=True, section_plate=model.plate_parts)
        gamma = flow.gamma
        flows.append(flow)
    return flows


def parts_of(model: SectionModel, line: ll.LiftingLine, flow: ll.Flow, axis: int, rig_back_deg: float = MODEL_RIG_BACK_DEG) -> np.ndarray:
    """The six level slices' force coefficients (axis 0 = drag, 1 = lift) for one solved flow: each
    strip's force lands in the slices as attached flow's for its attached share, as stalled
    flow's for the rest (part_matrix())."""
    sail = line.sail
    share = model.at(line).attached_share(flow.alpha_eff)
    force = flow.strip_force[:, axis]
    landed = (part_matrix(sail, rig_back_deg, load="attached") @ (share * force)
              + part_matrix(sail, rig_back_deg, load="stalled") @ ((1.0 - share) * force))
    return landed / (flow.q_ref * sail.area)


# The fit's unknowns, in this order: six zero-lift angles, six stall angles, six widths (radians),
# the plateau.
def numbers_from(x: np.ndarray) -> dict:
    return {"slope_per_rad": SECTION_SLOPE_PER_RAD, "zero_deg": np.degrees(x[0:6]).tolist(),
            "stall_reach_chords": STALL_REACH_CHORDS, "stall_deg": np.degrees(x[6:12]).tolist(), "width_deg": np.degrees(np.abs(x[12:18]) + math.radians(0.5)).tolist(),
            "plateau": float(x[18])}


def fit(n: int = DEFAULT_STRIPS, spacing: str = "equal", verbose: bool = False) -> dict:
    part_lift, part_drag, notes = hou_parts()
    lines = [model_sail(n, a, spacing=spacing) for a in HOU_ANGLES]
    sail = lines[0].sail
    shares_attached = part_matrix(sail, load="attached")
    shares_stalled = part_matrix(sail, load="stalled")
    shares = shares_attached      # the drag's sharing, and the start below the stall
    q_area = lines[0].solve_linear().q_ref * sail.area
    weight = np.array(ANGLE_WEIGHT)[:, None]

    def to_parts(model: SectionModel, flows: list[ll.Flow], axis: int) -> np.ndarray:
        # Each strip's force lands in the slices as attached flow's for its attached share, as
        # stalled flow's for the rest.
        rows = []
        for line, f in zip(lines, flows):
            share = model.at(line).attached_share(f.alpha_eff)
            force = f.strip_force[:, axis]
            rows.append((shares_attached @ (share * force) + shares_stalled @ ((1.0 - share) * force)) / q_area)
        return np.array(rows)

    def miss(x: np.ndarray) -> np.ndarray:
        model = SectionModel(numbers_from(x), sail)
        data = (weight * (to_parts(model, sweep(lines, model), 1) - part_lift)).ravel()
        # Neighbouring heights stall alike: where the data never take a height to its stall, its
        # stall angle and width lean on its neighbours' (see STALL_ALIKE).
        alike = np.concatenate([STALL_ALIKE * np.diff(x[6:12], 2), STALL_ALIKE * np.diff(x[12:18], 2),
                                ZERO_ALIKE * np.diff(x[0:6], 2)])
        return np.concatenate([data, alike])

    # Start: the zero-lift angles from the attached angles alone (3 to 12 degrees; there the model
    # is linear in them, so plain least squares), every height stalling at 16 degrees of its own
    # angle over 2.
    attached_rows = [j for j, a in enumerate(HOU_ANGLES) if a <= 12.0]
    base, columns = [], []
    for j in attached_rows:
        base.append(shares @ lines[j].solve_linear(SECTION_SLOPE_PER_RAD, 0.0).strip_force[:, 1] / q_area)
    node_mix = node_weights(sail.eta)
    for k in range(6):
        bump = node_mix[:, k] * 0.01
        columns.append(np.concatenate([
            (shares @ lines[j].solve_linear(SECTION_SLOPE_PER_RAD, bump).strip_force[:, 1] / q_area - base[i]) / 0.01
            for i, j in enumerate(attached_rows)]))
    zero_start = np.linalg.lstsq(np.array(columns).T, (part_lift[attached_rows] - np.array(base)).ravel(), rcond=None)[0]
    if verbose:
        print("  start, zero-lift angles from 3 to 12 degrees: " + " ".join(f"{v:+.2f}" for v in np.degrees(zero_start)))
    # The search can end in a side valley (the miss has several), so it runs from several starting
    # stall angles and widths and the best end counts.
    best_x, best_cost = None, float("inf")
    for stall_start, width_start in ((16.0, 2.0), (20.0, 3.0), (24.0, 4.0), (18.0, 5.0)):
        x = np.concatenate([zero_start, np.full(6, math.radians(stall_start)), np.full(6, math.radians(width_start)), [1.2]])
        step = np.concatenate([np.full(18, 2e-3), [1e-2]])
        damping = 1e-2
        r = miss(x)
        cost = float(r @ r)
        for round_number in range(60):
            jacobian = np.zeros((len(r), len(x)))
            for k in range(len(x)):
                bumped = x.copy(); bumped[k] += step[k]
                jacobian[:, k] = (miss(bumped) - r) / step[k]
            normal = jacobian.T @ jacobian
            gradient = jacobian.T @ r
            improved = False
            for _ in range(12):
                change = np.linalg.solve(normal + damping * np.diag(np.diag(normal) + 1e-12), -gradient)
                trial = miss(x + change)
                trial_cost = float(trial @ trial)
                if trial_cost < cost:
                    gain = cost - trial_cost
                    x, r, cost = x + change, trial, trial_cost
                    damping = max(damping / 3.0, 1e-7)
                    improved = True
                    break
                damping *= 4.0
            if verbose:
                pass
            if not improved or gain < 1e-9:
                break
        # Near the stall the strip model can hop between answers, which spoils the slopes the search
        # above steers by. So it is finished by a search that needs no slopes: each number in turn is
        # tried a step up and a step down and kept when the miss drops; the steps halve when a whole
        # round finds nothing.
        trial_step = np.concatenate([np.full(6, math.radians(1.0)), np.full(6, math.radians(2.0)),
                                     np.full(6, math.radians(1.0)), [0.05]])
        for round_number in range(200):
            found = False
            for k in range(len(x)):
                for sign in (1.0, -1.0):
                    trial_x = x.copy(); trial_x[k] += sign * trial_step[k]
                    trial = miss(trial_x)
                    trial_cost = float(trial @ trial)
                    if trial_cost < cost - 1e-10:
                        x, r, cost, found = trial_x, trial, trial_cost, True
                        break
            if verbose:
                pass
            if not found:
                trial_step = trial_step * 0.5
                if trial_step[0] < math.radians(0.02):
                    break
        if verbose:
            print(f"  from stall {stall_start:.0f}, width {width_start:.0f} deg: rms miss {math.sqrt(cost / 84):.5f}")
        if cost < best_cost:
            best_x, best_cost = x.copy(), cost
    x = best_x
    numbers = numbers_from(x)

    # The drag: linear in its numbers (six cd0, drag_rise, plate_drag) with the lift's flow fixed,
    # so plain least squares on the measured part drags, the model's own induced drag taken out
    # first. A number that comes out below nothing is set to nothing and the rest fitted again.
    # At the angles where a part's point is hidden in the chart (3, 6, 9 and 28 degrees: the
    # foot's, part 5's), the whole sail's measured drag (Fig. 9b, less the fixed part) stands in
    # as one more equation: the six parts' drags must add up to it. Without it nothing holds the
    # foot's drag at the small angles, where the sail sails upwind (the foot's own numbers, from
    # 12 degrees up, then put 0.02 to 0.03 too much drag on the whole sail at 3 to 9 degrees).
    model = SectionModel(numbers, sail)
    flows = sweep(lines, model)
    induced = to_parts(model, flows, 0)
    attached = [model.at(line).attached_share(f.alpha_eff) for line, f in zip(lines, flows)]
    weights = node_weights(sail.eta)
    hidden = ~notes["measured_drag"].all(axis=1)      # the angles with a hidden point: the whole sail's drag stands in
    columns = []
    for k in range(8):
        unit_cd = []
        for j, flow in enumerate(flows):
            if k < 6:
                cd = attached[j] * weights[:, k]
            elif k == 6:
                cd = attached[j] * (model.slope * (flow.alpha_eff - model.zero)) ** 2
            else:
                cd = (1.0 - attached[j]) * model.at(lines[j]).stalled_drag_shape(flow.alpha_eff)
            force = lines[j].from_circulation(flow.gamma, cd=cd, cl_plate=flow.extra["cl_plate"],
                                              cd_plate=cd if k == 7 else None).strip_force[:, 0]     # (the forces only: no centre needed)
            unit_cd.append((shares_attached @ (attached[j] * force) + shares_stalled @ ((1.0 - attached[j]) * force)) / q_area - induced[j])
        unit_cd = np.array(unit_cd)
        columns.append(np.concatenate([(weight * unit_cd * notes["measured_drag"]).ravel(),
                                       (weight[:, 0] * unit_cd.sum(axis=1))[hidden]]))
    target = np.concatenate([(weight * (part_drag - induced) * notes["measured_drag"]).ravel(),
                             (weight[:, 0] * (part_drag - induced).sum(axis=1))[hidden]])
    table = np.array(columns).T
    free = np.ones(8, dtype=bool)
    drag_numbers = np.zeros(8)
    for _ in range(8):
        drag_numbers[:] = 0.0
        drag_numbers[free] = np.linalg.lstsq(table[:, free], target, rcond=None)[0]
        if (drag_numbers >= 0.0).all():
            break
        free &= drag_numbers >= 0.0
    numbers["cd0"] = drag_numbers[:6].tolist()
    numbers["drag_rise"] = float(drag_numbers[6])
    numbers["plate_drag"] = float(drag_numbers[7])

    model = SectionModel(numbers, sail)
    flows = sweep(lines, model, with_drag=True)
    lifts, drags = to_parts(model, flows, 1), to_parts(model, flows, 0)
    return {
        "source": "Hou et al. 2024, Fig. 11 (open air, rig-back 16.5 deg, Re 3.7e5), turned back through lifting_line.py",
        "strips": n, "spacing": spacing, "node_eta": NODE_ETA.tolist(),
        "numbers": numbers,
        "fit": {
            "whole_sail_aoa_deg": list(HOU_ANGLES),
            "lift_rms_miss": math.sqrt(float(np.mean((lifts - part_lift) ** 2))),
            "part_lift_miss": (lifts - part_lift).tolist(),            # (14 angles, 6 parts): model - paper
            "part_drag_miss": (drags - part_drag).tolist(),
            "whole_lift": [f.lift_coefficient for f in flows],
            "whole_drag": [f.drag_coefficient for f in flows],
            "strip_alpha_eff_deg": [np.degrees(f.alpha_eff).tolist() for f in flows],
            "strip_cl": [f.cl.tolist() for f in flows],
        },
        "notes": {"fixed_drag_not_the_sails": notes["fixed_drag_not_the_sails"],
                  "estimated_points": [list(p) for p in notes["estimated_points"]]},
    }


def load_numbers(n: int = DEFAULT_STRIPS) -> dict:
    return json.loads(model_file(n).read_text(encoding="utf-8"))["numbers"]


def main() -> None:
    n = int(sys.argv[1]) if len(sys.argv) > 1 else DEFAULT_STRIPS
    print(f"The tunnel model as strips: luff {MODEL_LUFF:.3f} m, mast base {MODEL_BASE_TO_TACK:.3f} m below the tack, "
          f"{MODEL_BASE_HEIGHT:.3f} m off its wall in the tunnel. {n} strips.")
    result = fit(n, verbose=True)
    model_file(n).write_text(json.dumps(result, indent=1), encoding="utf-8")
    numbers = result["numbers"]
    print(f"Fixed drag in Fig. 9b that is not in the six parts: {result['notes']['fixed_drag_not_the_sails']:.4f}")
    print("\nThe section numbers, foot to head:")
    for name in ("zero_deg", "stall_deg", "width_deg", "cd0"):
        print(f"  {name:10s} " + " ".join(f"{v:+8.3f}" for v in numbers[name]))
    print(f"  slope {numbers['slope_per_rad']:.4f} per rad (not fitted), plateau {numbers['plateau']:.3f}, drag_rise {numbers['drag_rise']:.4f}, plate_drag {numbers['plate_drag']:.3f}")
    eta = np.array(NODE_ETA)
    alone = dict(numbers, stall_reach_chords=0.0)     # each node's curve by itself
    model = SectionModel(alone, model_sail(6, 0.0).sail)
    print("\nEach node's own curve: peak cl and its angle")
    grid = np.radians(np.arange(-5.0, 60.0, 0.25))
    for k in range(6):
        values = np.array([model.lift(np.full(6, a))[k] for a in grid])
        peak = int(np.argmax(values[grid < math.radians(45.0)]))
        print(f"  node {k + 1} (eta {eta[k]:.3f}): peak cl {values[peak]:.2f} at {math.degrees(grid[peak]):.1f} deg; cl at 35 deg {model.lift(np.full(6, math.radians(35.0)))[k]:.2f}")
    fit_record = result["fit"]
    whole_lift = evidence.load("hou_fig9a_lift_open_air")["whole_sail_open_air"]
    whole_drag = evidence.load("hou_fig9b_drag_open_air")["whole_sail_open_air"]
    fixed = result["notes"]["fixed_drag_not_the_sails"]
    print(f"\nLift: rms miss of a part {fit_record['lift_rms_miss']:.4f}")
    print("Angle: the six parts' lift miss (model - paper) | whole CL model / paper | whole CD model / paper less the fixed part")
    for j, a in enumerate(HOU_ANGLES):
        miss = " ".join(f"{m:+.3f}" for m in fit_record["part_lift_miss"][j])
        print(f"  {a:4.0f}: {miss} | {fit_record['whole_lift'][j]:.3f} / {evidence.interp(whole_lift, a):.3f} | "
              f"{fit_record['whole_drag'][j]:.3f} / {evidence.interp(whole_drag, a) - fixed:.3f}")


if __name__ == "__main__":
    main()
