"""The start's rules, the judge, the wind shadow and the start's score (SPEC.md sections 4.7, 5.5, 5.6, 5.7).

Ports of the game's `RaceSim._check_start()` / `RoundingCheck`, `RaceRules` (rules 10, 11, 12; rule 18 waits for the
marks of session 12) and `WindShadows.factor_at()` with a straight cone along each sail's apparent wind.
"""

import jax.numpy as jnp

from sail_env.windsurf.course import Course, along_line, line_middle, over_line
from sail_env.windsurf.geo import bearing, dir_of, dot, norm, wrap180


# ------------------------------------------------------------------------------------------------ the start (5.5)

def start_move(course: Course, started, ocs, start_t, start_v, p0, p1, t0, t1, v1):
    """One board's move from p0 at t0 to p1 at t1 against the start line (SPEC 5.5). Returns the new
    (started, ocs, start_t, start_v). Only boards not yet started change."""
    over0, over1 = over_line(course, p0), over_line(course, p1)
    t0, t1 = jnp.asarray(t0, jnp.float32), jnp.asarray(t1, jnp.float32)
    before_gun = t1 < 0.0
    g = jnp.where(t0 < 0.0, -t0 / jnp.maximum(t1 - t0, 1e-9), 0.0)  # the share of the move before the gun
    at_gun = p0 + jnp.clip(g, 0.0, 1.0) * (p1 - p0)
    # 1. Before the gun: over now (it may still go back). 2. The move with the gun in it: over at the gun.
    ocs_now = jnp.where(before_gun, over1 >= 0.0, jnp.where(t0 < 0.0, over_line(course, at_gun) >= 0.0, ocs))
    # 3. Over: it clears once behind the line again; nothing else this move.
    clears = ~before_gun & ocs_now & (over1 < 0.0)
    ocs_new = jnp.where(clears, False, ocs_now)
    # 4. Not over (after the gun): the move starts it when it crosses from behind to over between the ends, at a share
    # k >= g of the move.
    k = over0 / jnp.where(jnp.abs(over0 - over1) < 1e-9, 1e-9, over0 - over1)  # where over() is 0 along the move
    cross = p0 + jnp.clip(k, 0.0, 1.0) * (p1 - p0)
    s = along_line(course, cross)
    crossing = (over0 < 0.0) & (over1 >= 0.0) & (s >= 0.0) & (s <= course.line_m) & (k >= g)
    starts = ~before_gun & ~ocs_now & crossing
    keep = started
    started_new = keep | starts
    start_t_new = jnp.where(starts & ~keep, t0 + k * (t1 - t0), start_t)
    start_v_new = jnp.where(starts & ~keep, v1, start_v)
    return started_new, jnp.where(keep, ocs, ocs_new), start_t_new, start_v_new


def score_m(course: Course, started, p):
    """The start's score (SPEC 5.7, run_race.gd start_score_m()): started, how much nearer mark 1 it is than the line's
    middle; not started (late, or over early and not back), minus its distance from the line."""
    m1 = course.marks[0]
    gained = norm(m1 - line_middle(course)) - norm(m1 - p)
    return jnp.where(started, gained, -jnp.abs(over_line(course, p)))


# ------------------------------------------------------------------------------------------------ the shadow (4.7)

def shadow_deficits(p_targets, p_casters, h_casters, v_casters, casting, w_ref_deg, s_ref_ms, n):
    """deficit_j(p) for every target point and caster (SPEC 4.7): (T, J). A caster is sailing and is not the target
    itself (the caller masks the diagonal)."""
    air = s_ref_ms * dir_of(w_ref_deg + 180.0)                      # the air's velocity
    u_j = v_casters[:, None] * dir_of(h_casters)                    # (J, 2) the boards' velocities
    a_j = air[None, :] - u_j                                        # the apparent wind each sail feels
    has_wind = norm(a_j) >= 0.1
    b_app = bearing(a_j)
    alpha = wrap180(bearing(-dir_of(h_casters)) - b_app)            # toward the stern
    axis = b_app + jnp.sign(alpha) * jnp.minimum(n["shadow.stern_bend_deg"], jnp.abs(alpha))
    rel = p_targets[:, None, :] - p_casters[None, :, :]            # (T, J, 2)
    x = dot(rel, dir_of(axis)[None])                                # downwind of the sail
    y = jnp.abs(dot(rel, dir_of(axis + 90.0)[None]))                # to the side
    length = n["shadow.length_m"]
    width = n["shadow.half_width_m"] + x * jnp.tan(jnp.deg2rad(n["shadow.spread_deg"]))
    full = n["shadow.full_until_m"]
    strength = jnp.where(x <= full, 1.0, 1.0 - (x - full) / (length - full))
    inside = (x > 0.0) & (x < length) & (y < width) & has_wind[None, :] & casting[None, :]
    return jnp.where(inside, n["shadow.deficit"] * strength * (1.0 - (y / jnp.maximum(width, 1e-6)) ** 2), 0.0)


def shadow_factor(deficits, n):
    """F(p) = 1 - min(sum of deficits, 0.5) (SPEC 4.7)."""
    return 1.0 - jnp.minimum(deficits.sum(-1), n["shadow.most_deficit"])


# ------------------------------------------------------------------------------------------------ the judge (5.6)

def keep_clear_matrix(p, h, tack, axis_deg, n):
    """K[i, j] = True when board i must keep clear of board j by rules 10, 11 and 12 (RaceRules.who_keeps_clear() with
    i as the first board), at any distance. tack: the judge's sign of TWA_R. Rule 18 (mark room) is not in this version:
    it needs the marks of session 12, and never applies at the start."""
    hull = n["rules.hull_m"]
    rel = p[:, None, :] - p[None, :, :]                              # rel[i, j] = p_i - p_j
    fwd_j = dir_of(h)[None, :, :]                                    # board j's forward
    astern = dot(rel, fwd_j) < -hull                                 # astern[i, j]: i clear astern of j
    overlapped = ~astern & ~astern.T
    windward = dot(rel, dir_of(axis_deg)) > 0.0                      # windward[i, j]: i nearer the wind than j
    same_tack = tack[:, None] == tack[None, :]
    i_port = (tack < 0.0)[:, None] & ~same_tack                      # rule 10: port keeps clear
    same = jnp.where(overlapped, windward, astern)                   # rule 11 overlapped, rule 12 clear astern
    k = jnp.where(same_tack, same, i_port)
    return k & ~jnp.eye(p.shape[0], dtype=bool)


def judge_substep(p_old, p_new, h, tack, sailing, after_gun, dt, axis_deg, n):
    """One sub-step of the judge (SPEC 5.6, RaceRules.step()): breach[i, j] when boards i and j are both sailing,
    within contact_m (2 m), i must keep clear of j, and i's own motion closes on j at closing_ms (1 m/s) or more; only
    after the gun (before it the judge gives no penalties). apply_breaches() then applies the game's limits."""
    k = keep_clear_matrix(p_new, h, tack, axis_deg, n)
    both = sailing[:, None] & sailing[None, :] & ~jnp.eye(p_new.shape[0], dtype=bool)
    apart = p_new[None, :, :] - p_new[:, None, :]                    # apart[i, j] = p_j - p_i
    dist = norm(apart)
    motion = (p_new - p_old) / dt                                    # each board's own motion
    toward = apart / jnp.maximum(dist, 1e-3)[..., None]
    closing = dot(motion[:, None, :], toward) >= n["rules.closing_ms"]
    closing = jnp.where(dist < 1e-3, norm(motion)[:, None] >= n["rules.closing_ms"], closing)
    return both & k & (dist <= n["rules.contact_m"]) & closing & after_gun   # breach[i, j]: i at fault against j


def apply_breaches(breach, t, last_pair_t, last_board_t, n):
    """Turn the breaches of one sub-step into penalties with the game's limits (RaceRules._breach()): a pair at most once
    per incident_s, a board at most once per board_incident_s. breach[i, j]: i at fault against j.
    Returns (penalised (N,), right-of-way boards breached against (N,), new last_pair_t (N, N), new last_board_t (N,))."""
    pair_ok = (t - last_pair_t) >= n["rules.incident_s"]
    board_ok = (t - last_board_t) >= n["rules.board_incident_s"]
    b = breach & pair_ok & board_ok[:, None]
    # One penalty per board per sub-step at most (the board clock blocks the rest anyway).
    first = jnp.argmax(b, axis=1)
    has = b.any(1)
    one = (jnp.arange(b.shape[1])[None, :] == first[:, None]) & has[:, None]
    penalised = has
    row_hit = one.any(0)                                             # the other board in each penalised breach
    touched = one | one.T
    last_pair_t = jnp.where(touched, t, last_pair_t)
    last_board_t = jnp.where(penalised, t, last_board_t)
    return penalised, row_hit, last_pair_t, last_board_t


__all__ = ["start_move", "score_m", "shadow_deficits", "shadow_factor", "keep_clear_matrix", "judge_substep",
           "apply_breaches", "line_middle", "over_line"]
