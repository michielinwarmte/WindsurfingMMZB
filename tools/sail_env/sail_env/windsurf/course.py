"""The start world's course, water and drops (SPEC.md sections 5.1 to 5.4, 9.1), drawn inside JAX.

- The course (5.1): a slalom start line along the wind with the committee boat at its upwind end, mark 1 square to the
  wind from the pin, and after mark 1 either the sprint slalom's shape (PD3/SD3) or the plan's slalom (2.2).
- The water (5.2): open, or lake-shaped (1 to 4 straight edges, land 40 m beyond each).
- The sailing area round the start (5.3) and the three kinds of drop: start box, behind the line, anywhere.
- The countdown (5.4).
"""

import jax
import jax.numpy as jnp
from flax import struct

from sail_env.windsurf.geo import bearing, dir_of, dot, norm, twa, unit, wrap180

MAX_MARKS = 6     # rounding marks (the plan's slalom has 3 to 6; 7 is kept back as unseen)
MAX_PLANES = 4    # straight edges of lake-shaped water
NAUTICAL_MILE_M = 1852.0


@struct.dataclass
class Course:
    """One race's course and water. Positions in the spec frame, the start line's middle at the origin."""
    w0_deg: jnp.ndarray        # the course's wind axis (the judge's "windward" direction, 5.6)
    sigma: jnp.ndarray         # +1: mark 1 to the right looking upwind (PD3), -1 (SD3)
    bias_deg: jnp.ndarray      # the drawn line bias beta
    boat: jnp.ndarray          # (2,) the committee boat, the line's upwind end
    pin: jnp.ndarray           # (2,)
    in_dir: jnp.ndarray        # (2,) the direction the line is crossed (toward mark 1)
    n_hat: jnp.ndarray         # (2,) square to the line, toward the course side
    d_hat: jnp.ndarray         # (2,) along the line, pin -> boat
    line_m: jnp.ndarray        # the line's length
    marks: jnp.ndarray         # (MAX_MARKS, 2) the rounding marks in order
    sides: jnp.ndarray         # (MAX_MARKS,) +1 left to starboard, -1 to port
    n_marks: jnp.ndarray       # int: how many of `marks` are used
    finish: jnp.ndarray        # (2, 2) the finish line's two ends
    sprint: jnp.ndarray        # bool: the sprint slalom's shape after mark 1 (else the plan's)
    lake: jnp.ndarray          # bool: lake-shaped water
    plane_u: jnp.ndarray       # (MAX_PLANES, 2) outward directions of the water's edges
    plane_c: jnp.ndarray       # (MAX_PLANES,) open water where p . u <= c
    plane_on: jnp.ndarray      # (MAX_PLANES,) bool
    area_lo: jnp.ndarray       # (2,) the sailing area round the start in (across, upwind) metres of the W0 frame
    area_hi: jnp.ndarray       # (2,)


# ------------------------------------------------------------------------------------------------ the line (5.5)

def over_line(course: Course, p):
    """Metres on the course side of the start line (negative behind it), the line extended both ways (SPEC 5.5)."""
    return dot(p - course.pin, course.n_hat)


def along_line(course: Course, p):
    """Metres along the line from the pin toward the boat."""
    return dot(p - course.pin, course.d_hat)


def line_middle(course: Course):
    return 0.5 * (course.boat + course.pin)


# ------------------------------------------------------------------------------------------------ the area (5.3)

def area_frame(w0_deg, p):
    """(across, upwind) coordinates of p in the frame of the course's wind axis: upwind along dir(W0), across along
    dir(W0 + 90) (to the right looking upwind)."""
    return jnp.stack([dot(p, dir_of(w0_deg + 90.0)), dot(p, dir_of(w0_deg))], axis=-1)


def from_area_frame(w0_deg, q):
    return q[..., 0:1] * dir_of(w0_deg + 90.0) + q[..., 1:2] * dir_of(w0_deg)


def inside_area(course: Course, p, margin_m=10.0):
    """A point moved inside the sailing area, at least margin_m from its sides (the rule skipper's _inside_area())."""
    q = area_frame(course.w0_deg, p)
    q = jnp.clip(q, course.area_lo + margin_m, course.area_hi - margin_m)
    return from_area_frame(course.w0_deg, q)


# ------------------------------------------------------------------------------------------------ the water (5.2)

def is_open(course: Course, p):
    """Open water (ShoreLookout.is_open(): deep enough and 40 m from land): inside every edge. Always on open water."""
    inside = (dot(p[..., None, :], course.plane_u) <= course.plane_c) | ~course.plane_on
    return inside.all(-1) | ~course.lake


def on_land(course: Course, p, room_m):
    """On land: more than room_m (40 m) beyond an edge of the open water (SPEC 5.6, aground)."""
    beyond = (dot(p[..., None, :], course.plane_u) > course.plane_c + room_m) & course.plane_on
    return beyond.any(-1) & course.lake


def land_distance(course: Course, p, room_m):
    """How far p is from land along the edges' normals (inf on open water): land begins room_m beyond each edge."""
    gap = course.plane_c + room_m - dot(p[..., None, :], course.plane_u)
    gap = jnp.where(course.plane_on, gap, jnp.inf)
    return jnp.where(course.lake, gap.min(-1), jnp.inf)


def water_ahead(course: Course, p, b_deg, look_m, step_m=10.0):
    """ShoreLookout.water_ahead_m() exactly, without its loop (SPEC 6.4): the game steps d = 10, 20, ... up to look_m
    and returns d - 10 at the first point that is not open, else look_m. The open part of the ray is the interval
    [d_in, d_out] where it is inside every edge; we find the first step outside that interval."""
    d = dir_of(b_deg)
    pu = dot(p[..., None, :], course.plane_u)           # (P,)
    du = dot(d[..., None, :], course.plane_u)           # (P,) how fast the ray goes out through each edge
    gap = course.plane_c - pu                           # >= 0 inside that edge
    safe = jnp.where(jnp.abs(du) < 1e-9, 1e-9, du)
    cross = gap / safe                                  # where the ray meets each edge's line
    exit_d = jnp.where(du > 1e-9, cross, jnp.inf)       # leaving through the edge
    enter_d = jnp.where(du < -1e-9, cross, jnp.where(gap >= 0.0, -jnp.inf, jnp.inf))  # entering (parallel: never, if outside)
    exit_d = jnp.where(course.plane_on, exit_d, jnp.inf).min(-1)
    enter_d = jnp.where(course.plane_on, enter_d, -jnp.inf).max(-1)
    # The first sampled d = k x step (k >= 1) that is not open: below enter_d, or above exit_d.
    first_out = jnp.where(enter_d > step_m, step_m, (jnp.floor(exit_d / step_m) + 1.0) * step_m)
    first_out = jnp.where(exit_d < enter_d, step_m, first_out)  # the ray never inside: the first step is out
    ahead = jnp.minimum(first_out - step_m, look_m)
    ahead = jnp.where(first_out > look_m, look_m, ahead)
    return jnp.where(course.lake, jnp.maximum(ahead, 0.0), look_m)


# ------------------------------------------------------------------------------------------------ drawing a course

def draw_course(key, wind_kt, cfg) -> Course:
    """One race's course and water (SPEC 5.1, 5.2). `cfg` is a DrawConfig (start_env.py)."""
    ks = jax.random.split(key, 16)
    u = jax.random.uniform
    w0 = u(ks[0], minval=0.0, maxval=360.0)
    sigma = jnp.where(u(ks[1]) < 0.5, 1.0, -1.0)
    if cfg.line_choices is not None:  # static: the suite's lines (40, 84, 168 m)
        choices = jnp.asarray(cfg.line_choices, jnp.float32)
        line_m = choices[jax.random.randint(ks[2], (), 0, len(cfg.line_choices))]
    else:
        line_m = u(ks[2], minval=cfg.line_m[0], maxval=cfg.line_m[1])
    beta = u(ks[3], minval=cfg.bias_deg[0], maxval=cfg.bias_deg[1])
    d1 = u(ks[4], minval=cfg.mark1_m[0], maxval=cfg.mark1_m[1])
    eps = u(ks[5], minval=-10.0, maxval=10.0)

    d_hat = dir_of(w0 + sigma * beta)                 # pin -> boat, pointing upwind
    boat, pin = 0.5 * line_m * d_hat, -0.5 * line_m * d_hat
    m1 = pin + d1 * dir_of(w0 + sigma * (90.0 + eps))
    middle = 0.5 * (boat + pin)
    in_dir = unit(m1 - middle)
    n0 = dir_of(bearing(d_hat) + 90.0)
    n_hat = jnp.where(dot(n0, in_dir) >= 0.0, 1.0, -1.0) * n0

    sprint = u(ks[6]) < 0.5
    marks_s, sides_s, n_s, fin_s = _sprint_after(m1, w0, sigma, d1)
    marks_p, sides_p, n_p, fin_p = _plan_after(ks[7], middle, m1, w0, wind_kt)
    pick = lambda a, b: jnp.where(sprint, a, b)  # noqa: E731
    marks, sides, n_marks, finish = pick(marks_s, marks_p), pick(sides_s, sides_p), pick(n_s, n_p), pick(fin_s, fin_p)

    # The sailing area round the start (5.3): from the line's ends 150 m beyond each side across the wind, 100 m down
    # the wind and 120 m up it.
    ends = area_frame(w0, jnp.stack([boat, pin]))
    area_lo = ends.min(0) - jnp.array([cfg.area_across_m, cfg.area_downwind_m])
    area_hi = ends.max(0) + jnp.array([cfg.area_across_m, cfg.area_upwind_m])

    lake = u(ks[8]) < cfg.lake_share
    plane_u, plane_c, plane_on = _draw_water(ks[9], w0, area_lo, area_hi, middle, m1)
    return Course(w0_deg=w0, sigma=sigma, bias_deg=beta, boat=boat, pin=pin, in_dir=in_dir, n_hat=n_hat, d_hat=d_hat,
                  line_m=line_m, marks=marks, sides=sides, n_marks=n_marks, finish=finish, sprint=sprint, lake=lake,
                  plane_u=plane_u, plane_c=plane_c, plane_on=plane_on, area_lo=area_lo, area_hi=area_hi)


def _finish_line(middle, leg_bearing, length_m=35.0):
    """A finish line square to the last leg (two ends)."""
    across = dir_of(leg_bearing + 90.0) * 0.5 * length_m
    return jnp.stack([middle - across, middle + across])


def _sprint_after(m1, w0, sigma, d1):
    """The sprint slalom's shape after mark 1 (PD3/SD3; SPEC 5.1): mark 2 straight downwind, mark 3 and the finish on
    broad reaches."""
    k = d1 / 600.0
    m2 = m1 + 0.45 * NAUTICAL_MILE_M * k * dir_of(w0 + 180.0)
    m3 = m2 + 400.0 * k * dir_of(w0 + sigma * 102.5)
    fin_bearing = w0 - sigma * 102.5
    fin_mid = m3 + 400.0 * k * dir_of(fin_bearing)
    marks = jnp.zeros((MAX_MARKS, 2)).at[0].set(m1).at[1].set(m2).at[2].set(m3)
    sides = jnp.zeros((MAX_MARKS,)).at[0].set(sigma).at[1].set(-sigma).at[2].set(sigma)
    return marks, sides, jnp.int32(3), _finish_line(fin_mid, fin_bearing)


def _plan_after(key, middle, m1, w0, wind_kt):
    """The plan's slalom (2.2) after mark 1 (SPEC 5.1): 3 to 6 marks in all, legs of 150 to 500 m at a wind angle from
    90 deg to the plan's limit (120 below 20 kt, 125 from 20, 130 from 22), each leg on the other tack (a gybe at every
    mark, so each mark's side is the side a gybe turns to), the finish 100 to 300 m after the last mark."""
    ks = jax.random.split(key, 4)
    n_marks = jax.random.randint(ks[0], (), 3, MAX_MARKS + 1)
    limit = jnp.where(wind_kt >= 22.0, 130.0, jnp.where(wind_kt >= 20.0, 125.0, 120.0))
    lengths = jax.random.uniform(ks[1], (MAX_MARKS,), minval=150.0, maxval=500.0)
    angles = jax.random.uniform(ks[2], (MAX_MARKS,), minval=90.0, maxval=limit)
    leg1_tack = jnp.where(twa(w0, bearing(m1 - middle)) >= 0.0, 1.0, -1.0)

    def body(carry, i):
        at, tack_in = carry
        tack_out = -tack_in
        leg = dir_of(w0 - tack_out * angles[i])
        nxt = at + lengths[i] * leg
        side = -tack_in  # a gybe from port (tack -1) turns right: the mark is left to starboard (+1)
        return (nxt, tack_out), (at, side, nxt, w0 - tack_out * angles[i])

    _, (marks, sides, nexts, bearings) = jax.lax.scan(body, (m1, leg1_tack), jnp.arange(MAX_MARKS))
    used = jnp.arange(MAX_MARKS) < n_marks
    marks = jnp.where(used[:, None], marks, 0.0)
    sides = jnp.where(used, sides, 0.0)
    last = n_marks - 1
    fin_bearing = bearings[last]
    fin_len = jax.random.uniform(ks[3], minval=100.0, maxval=300.0)
    fin_mid = marks[last] + fin_len * dir_of(fin_bearing)
    return marks, sides, n_marks.astype(jnp.int32), _finish_line(fin_mid, fin_bearing)


def _draw_water(key, w0, area_lo, area_hi, middle, m1):
    """Lake-shaped water (SPEC 5.2): 1 to 4 straight edges, each with a random outward direction and its edge 60 to
    400 m beyond the farthest point, in that direction, of the water the start needs (the sailing area's corners, mark 1
    and the line's middle; the segment between them lies inside their hull)."""
    ks = jax.random.split(key, 3)
    count = jax.random.randint(ks[0], (), 1, MAX_PLANES + 1)
    out_deg = jax.random.uniform(ks[1], (MAX_PLANES,), minval=0.0, maxval=360.0)
    beyond = jax.random.uniform(ks[2], (MAX_PLANES,), minval=60.0, maxval=400.0)
    corners_q = jnp.array([[area_lo[0], area_lo[1]], [area_lo[0], area_hi[1]],
                           [area_hi[0], area_lo[1]], [area_hi[0], area_hi[1]]])
    corners = from_area_frame(w0, corners_q)
    needed = jnp.concatenate([corners, m1[None], middle[None]], axis=0)  # (6, 2)
    plane_u = dir_of(out_deg)                                           # (P, 2)
    farthest = (needed @ plane_u.T).max(0)                              # (P,)
    return plane_u, farthest + beyond, jnp.arange(MAX_PLANES) < count


# ------------------------------------------------------------------------------------------------ the countdown (5.4)

def draw_countdown(key, full_share=0.3):
    """(countdown C, time left at the drop T0) of SPEC 5.4: C in 120, 180, 300 s; T0 = C in full_share of the races,
    else 20 + (C - 20) u^2, rounded to 0.5 s (the gun on a decision boundary)."""
    k1, k2, k3 = jax.random.split(key, 3)
    c = jnp.array([120.0, 180.0, 300.0])[jax.random.randint(k1, (), 0, 3)]
    u = jax.random.uniform(k2)
    short = 20.0 + (c - 20.0) * u * u
    t0 = jnp.where(jax.random.uniform(k3) < full_share, c, short)
    return c, jnp.round(t0 * 2.0) / 2.0


# ------------------------------------------------------------------------------------------------ the drops (5.3)

def slalom_dive_direction(course: Course, dive_twa_deg):
    """RaceCourses.slalom_dive_direction(): a broad reach dive_twa_deg (140) from the course's wind, on the side that
    crosses the line toward the course."""
    one, other = dir_of(course.w0_deg + dive_twa_deg), dir_of(course.w0_deg - dive_twa_deg)
    return jnp.where(dot(one, course.n_hat) >= dot(other, course.n_hat), one, other)


def slalom_crossing_m(course: Course, share, inset_m, farthest_m):
    """Where along the line (metres from the boat end toward the pin) the slot of `share` crosses it, and how far its
    wanted crossing lies beyond the pin (RaceCourses.slalom_slot(), first half)."""
    inset = jnp.minimum(inset_m, 0.4 * course.line_m)
    wanted = jnp.maximum(farthest_m, inset) + (inset - jnp.maximum(farthest_m, inset)) * jnp.clip(share, 0.0, 1.0)
    along = jnp.clip(wanted, inset, jnp.maximum(course.line_m - inset, inset))
    return along, wanted


def slalom_slot(course: Course, share, n):
    """RaceCourses.slalom_slot() line by line: the waiting spot of `share` (1 nearest the line) in the row wait_upwind_m
    (35 m) upwind of the committee boat, back up the dive's broad reach from where that reach meets the line."""
    along, wanted = slalom_crossing_m(course, share, n["slalom.line_inset_m"], n["slalom.farthest_crossing_m"])
    crossing = course.boat + (course.pin - course.boat) * (along / jnp.maximum(course.line_m, 0.01))
    up = dir_of(course.w0_deg)
    dive = slalom_dive_direction(course, n["slalom.dive_twa_deg"])
    line_falls = dot(unit(course.pin - course.boat), -up)
    climb = n["slalom.wait_upwind_m"] + dot(course.boat - crossing, up) + (wanted - along) * jnp.maximum(line_falls, 0.0)
    return crossing - dive * (climb / jnp.maximum(-dot(dive, up), 0.2))


def slalom_spot(course: Course, share, n):
    """The point of the line the slot of `share` dives to (RaceCourses.slalom_crossing() of the slot)."""
    along, _ = slalom_crossing_m(course, share, n["slalom.line_inset_m"], n["slalom.farthest_crossing_m"])
    return course.boat + (course.pin - course.boat) * (along / jnp.maximum(course.line_m, 0.01))


def pre_start_heading(course: Course):
    """RaceCourses.pre_start_heading_deg(): the beam reach 90 deg off W0 that heads toward mark 1 (starboard when both
    are as good)."""
    starboard, port = jnp.mod(course.w0_deg - 90.0, 360.0), jnp.mod(course.w0_deg + 90.0, 360.0)
    first = unit(course.marks[0] - line_middle(course))
    return jnp.where(dot(dir_of(port), first) > dot(dir_of(starboard), first) + 0.1, port, starboard)


def segment_distance(p, a, b):
    """Distance from p to the segment a..b."""
    ab = b - a
    k = jnp.clip(dot(p - a, ab) / jnp.maximum(dot(ab, ab), 1e-9), 0.0, 1.0)
    return norm(p - (a + k[..., None] * ab))


def course_points(course: Course):
    """Every point of the course's steps (the line's ends, the marks, the finish's ends), unused marks at mark 1."""
    used = (jnp.arange(MAX_MARKS) < course.n_marks)[:, None]
    marks = jnp.where(used, course.marks, course.marks[0])
    return jnp.concatenate([course.boat[None], course.pin[None], marks, course.finish], axis=0)


def candidate_drops(key, course: Course, kind, n_cand, n):
    """n_cand candidate (position, heading) pairs for one board of a drop kind (0 start box, 2 anywhere; 1 behind the
    line has no candidates: it is the slot)."""
    ks = jax.random.split(key, 6)
    u = jax.random.uniform
    # Start box: 20 m inside the sailing area; a reach 70 to 110 deg off W0 on either tack.
    inside = n["area.spawn_inside_m"]
    q = u(ks[0], (n_cand, 2), minval=course.area_lo + inside, maxval=course.area_hi - inside)
    box_p = from_area_frame(course.w0_deg, q)
    off = u(ks[1], (n_cand,), minval=70.0, maxval=110.0)
    side = jnp.where(u(ks[2], (n_cand,)) < 0.5, 1.0, -1.0)
    box_h = jnp.mod(course.w0_deg - side * off, 360.0)
    # Anywhere: uniform in the box round the course's points, anywhere_margin_m wider each way; heading uniform, but
    # within irons_deg (40) of the wind turned to close_deg (55) off it.
    pts = course_points(course)
    margin = n["drops.anywhere_margin_m"]
    lo, hi = pts.min(0) - margin, pts.max(0) + margin
    any_p = u(ks[3], (n_cand, 2), minval=lo, maxval=hi)
    any_h = u(ks[4], (n_cand,), minval=0.0, maxval=360.0)
    a = twa(course.w0_deg, any_h)
    turned = jnp.mod(course.w0_deg - jnp.where(a >= 0.0, 1.0, -1.0) * n["drops.close_deg"], 360.0)
    any_h = jnp.where(jnp.abs(a) < n["drops.irons_deg"], turned, any_h)
    p = jnp.where(kind == 2, any_p, box_p)
    h = jnp.where(kind == 2, any_h, box_h)
    return p, h


def place_fleet(key, course: Course, kind, n_boards, n_max, v_ref, t0, n):
    """Positions and headings of the fleet (SPEC 5.3). For each board in turn: the first of 50 candidates that is
    reachable (distance to the line's segment / v_ref <= T0 - 5 s), open (anywhere: 60 m from land) and 30 m from the
    boards placed before it; failing that the first reachable and open one; failing that its slot behind the line.
    `kind`: 0 start box, 1 behind the line, 2 anywhere. v_ref: (n_max,) each board's yardstick speed."""
    n_cand = 50
    keys = jax.random.split(key, n_max)
    slot_h = pre_start_heading(course)
    apart_m = n["area.spawn_apart_m"]
    room = n["shore.room_m"]

    def place(placed, i):
        positions, count = placed
        share = (i + 1.0) / (n_boards + 1.0)
        slot = slalom_slot(course, share, n)
        p, h = candidate_drops(keys[i], course, kind, n_cand, n)
        reach = segment_distance(p, course.pin, course.boat) / v_ref[i] <= t0 - 5.0
        open_ok = land_distance(course, p, room) >= jnp.where(kind == 2, n["drops.anywhere_open_m"], 0.0)
        others = jnp.arange(n_max) < count
        gaps = norm(p[:, None, :] - positions[None, :, :])               # (n_cand, n_max)
        apart = jnp.where(others[None, :], gaps >= apart_m, True).all(-1)
        best = reach & open_ok & apart
        fair = reach & open_ok
        pick = jnp.where(best.any(), jnp.argmax(best), jnp.argmax(fair))
        use_slot = (kind == 1) | ~fair.any()
        pos = jnp.where(use_slot, slot, p[pick])
        head = jnp.where(use_slot, slot_h, h[pick])
        positions = positions.at[i].set(pos)
        return (positions, count + 1), (pos, head)

    init = (jnp.full((n_max, 2), 1e6), jnp.int32(0))
    _, (pos, head) = jax.lax.scan(place, init, jnp.arange(n_max))
    return pos, head


__all__ = ["Course", "draw_course", "draw_countdown", "place_fleet", "over_line", "along_line", "line_middle",
           "is_open", "on_land", "water_ahead", "inside_area", "slalom_slot", "slalom_spot", "slalom_dive_direction",
           "wrap180"]
