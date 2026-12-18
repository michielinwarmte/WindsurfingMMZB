"""The rule sailor's slalom start in the fork (SPEC.md section 11): a port of the game's timed run
(`Skipper._slalom_run_heading()`, `SkipperConfig.slalom_timed_run`), turned into the 8 intents.

**A simplified port, in plain Python** (one board at a time, on numbers copied out of the jitted environment). It is the
check that the fork behaves like the game (session 5's stop); for the kickstart teacher of session 8 it would have to
become JAX (or its intents be recorded). What it keeps of the game's skipper, and what it leaves out:

- kept: its spot on the line (the slot of its start-spot share, `RaceCourses.slalom_slot()`, and where its dive meets the
  line); the run through that spot toward mark 1 (75 to 125 deg off the wind); JOIN (to the run, 30 m behind the spot),
  AWAY (out on the reciprocal, timed by the speed it sailed out, easing when the far end would come early), TURN (a gybe
  back), IN (the reach in, easing early on a long way in, the last 8 s at full speed, aimed 2 s after the gun plus its
  0.5 s timing error); the loop through the line when there are 32 s or more to spare; after the gun, on to mark 1.
- left out: the clean-wind gap along the line (`_slalom_pick_gap()`), the keep-clear steering (`_keep_clear_deg()`),
  the wall of the line's extension, the round-the-end after an OCS (here: straight back behind the line), the gust lead,
  and every persona's noise. A tack is never sailed: the intents cannot tack (SPEC 7.1), so where the game's skipper
  would tack onto the other tack, this one gybes.

Its wishes become intents in SPEC 11's order: a gybe it asks for and may_gybe -> 5; a hold speed wanted and not holding
-> 6 (none wanted and holding -> 7); else the step toward its wanted angle a_rule from wanted_off: >= 10 deg -> 15 deg,
>= 2.5 -> 5 deg, else hold.
"""

import math
from dataclasses import dataclass

import numpy as np

# The game's constants (Game/race/skipper.gd, skipper_config.gd defaults), read 18 December 2026.
RUN_CLOSEST_TWA_DEG = 75.0      # SLALOM_RUN_CLOSEST_TWA_DEG
RUN_DEEPEST_TWA_DEG = 125.0     # SLALOM_RUN_DEEPEST_TWA_DEG
RUN_JOIN_M = 30.0               # SLALOM_RUN_JOIN_M
RUN_REACHED_M = 20.0            # SLALOM_RUN_REACHED_M
RUN_LONGEST_M = 300.0           # SLALOM_RUN_LONGEST_M
RUN_SHORTEST_LEG_S = 4.0        # SLALOM_RUN_SHORTEST_LEG_S
RUN_COURSE_SIDE_M = 150.0       # SLALOM_RUN_COURSE_SIDE_M
RUN_SLOWEST_MS = 3.0            # SLALOM_RUN_SLOWEST_MS
RUN_FULL_SPEED_S = 8.0          # SLALOM_RUN_FULL_SPEED_S
RUN_SPEED_S = 3.0               # SLALOM_RUN_SPEED_S
GO_SPARE_S = 1.0                # SLALOM_GO_SPARE_S
THINK_S = 0.5                   # THINK_INTERVAL_S
DIVE_CLOSEST_TWA_DEG = 60.0     # SLALOM_DIVE_CLOSEST_TWA_DEG
DIVE_DEEPEST_TWA_DEG = 148.0    # SLALOM_DIVE_DEEPEST_TWA_DEG
LOOP_AWAY_SPEED_MS = 5.0        # LOOP_AWAY_SPEED_MS
HOLD_LUFF_TWA_DEG = 45.0        # HOLD_LUFF_TWA_DEG
START_GUARD_S = 6.0             # START_GUARD_S
START_GUARD_MARGIN_S = 0.5      # START_GUARD_MARGIN_S
TURN_S = 12.0                   # SkipperConfig.slalom_run_turn_s
AIM_LATE_S = 2.0                # SkipperConfig.slalom_run_aim_late_s
TIMING_ERROR_S = 0.5            # SkipperConfig.start_timing_error_s
SLOWEST_HOLD_MS = 1.5           # PlayerController.hold_back_steerage_ms (hold_floor_ms 0)

JOIN, AWAY, TURN, IN = 0, 1, 2, 3


def wrap180(a):
    return (a + 180.0) % 360.0 - 180.0


def dir_of(b):
    r = math.radians(b)
    return np.array([math.sin(r), math.cos(r)])


def bearing_of(v):
    return math.degrees(math.atan2(v[0], v[1])) % 360.0


@dataclass
class Memory:
    """What the skipper remembers between its decisions (the game's _run_leg, _run_out_ms, ...)."""
    leg: int = JOIN
    after_turn: int = IN
    run_out_ms: float = 0.0
    run_through: bool = False
    easing: bool = False


@dataclass
class View:
    """What it reads of the world at a decision (copied out of the environment's state)."""
    t: float
    w_ref: float           # W_R, degrees
    p: np.ndarray
    h: float
    v: float
    tack: float            # the board's own tack
    sailing: bool
    gybing: bool
    pending: bool
    holding: bool
    wanted_off: float
    may_gybe: bool
    started: bool
    ocs: bool
    boat: np.ndarray
    pin: np.ndarray
    in_dir: np.ndarray
    n_hat: np.ndarray
    mark1: np.ndarray
    w0: float
    area_lo: np.ndarray
    area_hi: np.ndarray
    spot_share: float
    polar: object          # polar(angle_deg) -> m/s at S_R (the board's planing-first polar)
    slot_spot: np.ndarray  # where its dive from its slot meets the line (course.slalom_spot of its share)


def _inside_area(view: View, p, margin=10.0):
    across, up = dir_of(view.w0 + 90.0), dir_of(view.w0)
    q = np.array([p @ across, p @ up])
    q = np.clip(q, view.area_lo + margin, view.area_hi - margin)
    return q[0] * across + q[1] * up


def _run_in(view: View):
    """The reach in through its spot toward mark 1, 75 to 125 deg off the wind (_slalom_run_in())."""
    middle = 0.5 * (view.boat + view.pin)
    first_leg = bearing_of(view.mark1 - middle)
    a = wrap180(view.w_ref - first_leg)
    tack = 1.0 if a >= 0.0 else -1.0
    run = dir_of(view.w_ref - tack * min(max(abs(a), RUN_CLOSEST_TWA_DEG), RUN_DEEPEST_TWA_DEG))
    if run @ view.in_dir <= 0.3:  # the slalom's dive direction instead
        one, other = dir_of(view.w0 + 140.0), dir_of(view.w0 - 140.0)
        run = one if one @ view.n_hat >= other @ view.n_hat else other
    return run


class Wish:
    """What the skipper wants this decision: a heading (or a gybe), and a hold speed (0: none)."""

    def __init__(self, heading, hold_ms=0.0, gybe=False):
        self.heading, self.hold_ms, self.gybe = heading, hold_ms, gybe


def decide(mem: Memory, view: View) -> Wish:
    """The timed run (Skipper._slalom_run_heading(), simplified as the module says)."""
    p, v = view.p, view.v
    before_gun = view.t < 0.0
    behind = -((p - view.pin) @ view.n_hat)
    spot = view.slot_spot
    if view.started:
        return Wish(bearing_of(view.mark1 - p))                  # on to mark 1, full speed
    if view.ocs and not before_gun:
        return Wish(bearing_of(spot - view.n_hat * 30.0 - p))    # back behind the line
    time_left = -view.t + TIMING_ERROR_S + AIM_LATE_S
    run_in = _run_in(view)
    across = max(run_in @ view.in_dir, 0.3)
    way_in = max(behind, 0.0) / across
    if mem.leg == AWAY and behind > 0.0 and not mem.easing:
        share = min(THINK_S / RUN_SPEED_S, 1.0)
        mem.run_out_ms = v if mem.run_out_ms <= 0.0 else mem.run_out_ms + (v - mem.run_out_ms) * share
    in_twa = abs(wrap180(view.w_ref - bearing_of(run_in)))
    ratio = min(max(view.polar(in_twa) / max(view.polar(180.0 - in_twa), 0.5), 0.7), 1.4)
    out_ms = mem.run_out_ms if mem.run_out_ms > 1.0 else max(v, 3.0)
    in_s = way_in / (out_ms * ratio)
    extra = time_left - in_s
    loop_s = 2.0 * TURN_S + 2.0 * RUN_SHORTEST_LEG_S
    far = _inside_area(view, spot - run_in * RUN_LONGEST_M)
    course_end = _inside_area(view, spot + run_in * RUN_COURSE_SIDE_M)
    along = (p - spot) @ run_in
    if not before_gun:
        mem.leg, mem.run_through = IN, False

    if mem.leg == JOIN:
        join = _inside_area(view, spot - run_in * RUN_JOIN_M)
        to_spot_s = np.linalg.norm(spot - p) / max(view.polar(in_twa), 3.0)
        if time_left <= to_spot_s + GO_SPARE_S:
            mem.leg = IN
        elif np.linalg.norm(p - join) <= RUN_REACHED_M:
            room = abs((far - spot) @ run_in)
            run_most = room / RUN_SLOWEST_MS + TURN_S + room / (out_ms * ratio)
            velocity = v * dir_of(view.h)
            if velocity @ run_in < 0.0 and extra >= TURN_S + 2.0 * RUN_SHORTEST_LEG_S and time_left <= run_most:
                mem.leg, mem.run_out_ms = AWAY, 0.0
            else:
                mem.leg = IN
        else:
            return Wish(bearing_of(join - p))

    if mem.leg == AWAY:
        if behind > 0.0:
            mem.run_through = False
        at_far_end = along <= (far - spot) @ run_in + RUN_REACHED_M
        if (time_left <= in_s + TURN_S and behind > 0.0) or at_far_end:
            mem.leg, mem.after_turn = TURN, IN
        else:
            to_far = along - (far - spot) @ run_in
            far_in_s = abs((far - spot) @ run_in) / (out_ms * ratio)
            due = time_left - TURN_S - far_in_s
            mem.easing = due > 0.0 and to_far / max(v, 1.0) < due
            hold = max(to_far / due, RUN_SLOWEST_MS) if mem.easing else 0.0
            return Wish(bearing_of(far - p), hold)

    if mem.leg == TURN:
        mem.easing = False
        after_dir = -run_in if mem.after_turn == AWAY else run_in
        after_tack = 1.0 if wrap180(view.w_ref - bearing_of(after_dir)) >= 0.0 else -1.0
        if view.gybing or view.pending or view.tack != after_tack:
            return Wish(view.h, LOOP_AWAY_SPEED_MS, gybe=not (view.gybing or view.pending))
        mem.leg = mem.after_turn
        if mem.leg == AWAY:
            mem.run_out_ms = 0.0
            return Wish(bearing_of(far - p))

    # IN: the reach through its spot.
    if before_gun and (mem.run_through or extra >= loop_s):
        mem.run_through = True
        room_behind = abs((far - spot) @ run_in)
        behind_run_s = room_behind / out_ms + TURN_S + room_behind / (out_ms * ratio)
        back_s = max(along, 0.0) / max(v, 3.0)
        timed = along >= RUN_REACHED_M and time_left - TURN_S - back_s <= behind_run_s
        if timed or along >= (course_end - spot) @ run_in - RUN_REACHED_M:
            mem.leg, mem.after_turn = TURN, AWAY
            return Wish(view.h, LOOP_AWAY_SPEED_MS, gybe=True)
        return Wish(bearing_of(course_end - p))
    heading = _dive_heading(view, spot)
    hold = 0.0
    if before_gun:
        full_m = RUN_FULL_SPEED_S * out_ms * ratio
        if way_in > full_m and extra > GO_SPARE_S:
            eased = (way_in - full_m) / max(time_left - RUN_FULL_SPEED_S - 2.0, 1.0)
            hold = min(max(eased, RUN_SLOWEST_MS), max(out_ms * ratio, RUN_SLOWEST_MS))
        # _slalom_early_deg(): about to cross before the gun -> held back hard and luffed up.
        toward = v * (dir_of(view.h) @ view.in_dir)
        if toward > 0.3:
            crossing_in = max(behind, 0.0) / toward
            if crossing_in < START_GUARD_S and crossing_in < -view.t + START_GUARD_MARGIN_S:
                return Wish(view.w_ref - view.tack * HOLD_LUFF_TWA_DEG, SLOWEST_HOLD_MS)
        if behind < 0.0:  # over early (and not looping): back behind the line
            return Wish(bearing_of(spot - view.n_hat * 30.0 - p), SLOWEST_HOLD_MS)
    return Wish(heading, hold)


def _dive_heading(view: View, spot):
    """_slalom_dive_deg(): straight through its spot when that is a reach on its tack (60 to 148 deg off the wind),
    the deepest of them when deeper; on the other tack, a gybe onto it."""
    needed = wrap180(view.w_ref - bearing_of(spot - view.p))
    if abs(needed) < DIVE_CLOSEST_TWA_DEG:
        return bearing_of(spot - view.p)
    if abs(needed) > DIVE_DEEPEST_TWA_DEG:
        return view.w_ref - view.tack * DIVE_DEEPEST_TWA_DEG
    return bearing_of(spot - view.p)


def to_intent(wish: Wish, view: View) -> int:
    """SPEC 11's order: a gybe asked for and allowed; then holding back or full power; then the step toward a_rule."""
    want = wrap180(view.w_ref - wish.heading)                     # the wanted TWA
    other_tack = (1.0 if want >= 0.0 else -1.0) != view.tack and abs(want) > 5.0
    gybe = wish.gybe or (other_tack and not view.gybing and not view.pending)
    if gybe and view.may_gybe:
        return 5
    want_hold = wish.hold_ms > 0.0 and view.v > wish.hold_ms
    if want_hold and not view.holding:
        return 6
    if not want_hold and view.holding:
        return 7
    if other_tack:
        return 0  # waiting for the gybe it asked for
    a_rule = min(max(abs(want), 40.0), 165.0)
    step = a_rule - view.wanted_off
    if abs(step) >= 10.0:
        return 4 if step > 0 else 2
    if abs(step) >= 2.5:
        return 3 if step > 0 else 1
    return 0


class RuleSailor:
    """One skipper per board; `act(view)` gives its intent for this decision."""

    def __init__(self):
        self.mem = Memory()

    def act(self, view: View) -> int:
        if not view.sailing:
            return 0
        return to_intent(decide(self.mem, view), view)
