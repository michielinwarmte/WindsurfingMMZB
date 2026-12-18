"""What the network sees: `observation-v1`, 89 numbers (SPEC.md section 6).

Two steps in both worlds (SPEC 6.1): each world first gathers a SITUATION (a record of plain numbers in the spec frame,
SPEC 6.2), then the same function turns it into the 89 numbers. This file is that function for the fork:
`observe(situation)`. The game's `TacticsObservation.build()` (session 6) must give the same numbers from the same
record; parity test 1 (session 7) feeds the game's records to this function.

The situation record (one board; arrays are jnp or numpy; angles in degrees, positions (e, n) metres):

    t_s                       race clock (negative before the gun)
    self.{p (2,), heading_deg, speed_ms, planing, sailing, in_manoeuvre, since_manoeuvre_s, started, ocs, penalties, tack}
    driver.{wanted_off_deg, gybe_pending, holding, may_gybe}
    wind_ref.{from_deg, speed_ms}       R of SPEC 1.4
    wind_here.{from_deg, speed_ms}      L at the board (without the shadows)
    wind_ahead_speed_ms                 S_L at p + 150 x dir(W_R)
    course_axis_deg                     the judge's "windward" direction
    line.{boat (2,), pin (2,), in_dir (2,)}
    marks (K, 2), mark_sides (K,), n_marks, next_mark, finish (2, 2)   (K >= n_marks; unused rows are ignored)
    others.{p (M, 2), heading_deg, speed_ms, sailing, tack, next_mark, present}   (every other board; present 0 pads)
    shore.{lake, ahead_m, left_m, right_m}   the lookout's distances (SPEC 6.4); lake false on open water
    card.{twa_grid (18,), polar_fast5 (5, 18), k_v, delta_deg, gybe_cost_s, t90_s, gybe_radius_m, gybe_fall_share,
          replane_s, gybe_duration_s}       the board's card at S_R after the draw factors (game: factors 1)

Numbers that SPEC 6.2 lists but this version does not use (persona, pressure) are not in the record: inputs 70 to 76
are 0.
"""

import jax.numpy as jnp

from sail_env.windsurf import card as cardlib
from sail_env.windsurf.geo import bearing, dir_of, dot, norm, twa, unit, wrap180, on_tack_angle

KNOT_MS = 1852.0 / 3600.0  # SimMath.KNOT_MS (also in game_numbers.json)
N_NEIGHBOURS = 5
OBS_DIM = 89
LN10 = 2.302585092994046

# SPEC 4.7 and 5.6's numbers (game_numbers.json); passed in as `n` so nothing is typed twice.
OBS_NAMES = (
    "speed_share", "twa_sin", "twa_cos", "planing", "in_manoeuvre", "since_manoeuvre", "countdown", "line_margin_s",
    "over_line", "line_place", "line_bias", "started", "ocs", "next_time_s", "next_bearing_sin", "next_bearing_cos",
    "next_side", "next_out_twa", "after_time_s", "marks_left", "in_zone", "shift_sin", "shift_cos", "wind_share",
    "gust_ahead", "dirty_air", "card_gybe_cost_s", "card_t90_s", "card_radius", "card_fall_share",
    *[f"nb{k}_{name}" for k in range(1, N_NEIGHBOURS + 1)
      for name in ("present", "forward", "right", "heading_sin", "heading_cos", "speed_share", "right_of_way", "shadows_me")],
    "persona_nerve", "persona_aggression", "persona_start_spot", "persona_pressure_response",
    "pressure_place", "pressure_gap_s", "pressure_race_left",
    "polar_up_5", "polar_up_15", "polar_down_5", "polar_down_15",
    "shore_ahead", "shore_left", "shore_right",
    "penalty_owed", "penalty_turning", "wanted_off", "holding", "may_gybe",
)
assert len(OBS_NAMES) == OBS_DIM

# Each input's clip (lo, hi), or None (SPEC 6.3). Used by the tests to check every number stays inside.
OBS_CLIP = {
    "speed_share": (0, 2), "since_manoeuvre": (0, 2), "countdown": (-1, 2), "line_margin_s": (-2, 2), "over_line": (-2, 2),
    "line_place": (-1, 2), "line_bias": (-2, 2), "next_time_s": (0, 2), "after_time_s": (0, 2), "marks_left": (0, 1),
    "wind_share": (0, 2), "gust_ahead": (0, 2), "dirty_air": (0.5, 1), "card_gybe_cost_s": (0, 2), "card_t90_s": (0, 2),
    "card_radius": (0, 2), "card_fall_share": (0, 2),
    **{f"nb{k}_{name}": rng for k in range(1, N_NEIGHBOURS + 1)
       for name, rng in (("forward", (-2, 2)), ("right", (-2, 2)), ("speed_share", (0, 2)), ("shadows_me", (0, 1)))},
    "polar_up_5": (0, 2), "polar_up_15": (0, 2), "polar_down_5": (0, 2), "polar_down_15": (0, 2),
    "shore_ahead": (0, 1), "shore_left": (0, 1), "shore_right": (0, 1), "wanted_off": (-2, 2),
}


def polar_fast(card, a_deg, wind_ms):
    """The board's planing-first polar at angle a_deg and wind wind_ms, after its draw factors (SPEC 3.3, 9.4)."""
    values = cardlib.at_wind(card["polar_fast5"], wind_ms / KNOT_MS)
    a = jnp.clip(jnp.abs(a_deg) - card["delta_deg"], 0.0, 180.0)
    return card["k_v"] * cardlib.polar_at_angle(card["twa_grid"], values, a)


def next_target(sit):
    """(m, q, has_mark, has_after): the next mark (or, after the last, the finish line's middle) and the target of the
    step after it (SPEC 6.3 inputs 13 to 18)."""
    k, count = sit["next_mark"], sit["n_marks"]
    marks = sit["marks"]
    fin_mid = 0.5 * (sit["finish"][0] + sit["finish"][1])
    has_mark = k < count
    m = jnp.where(has_mark, marks[jnp.minimum(k, marks.shape[0] - 1)], fin_mid)
    q = jnp.where(k + 1 < count, marks[jnp.minimum(k + 1, marks.shape[0] - 1)], fin_mid)
    return m, q, has_mark


def v_ref(sit):
    """The yardstick speed (SPEC 3.3): polar_fast(a_leg, S_R), at least 3 m/s; the leg is from the line's middle to
    mark 1 before mark 1 is rounded, then from the last rounded mark to the next target."""
    k = sit["next_mark"]
    middle = 0.5 * (sit["line"]["boat"] + sit["line"]["pin"])
    marks = sit["marks"]
    frm = jnp.where(k == 0, middle, marks[jnp.maximum(k - 1, 0)])
    to, _, _ = next_target(sit)
    w_r, s_r = sit["wind_ref"]["from_deg"], sit["wind_ref"]["speed_ms"]
    a_leg = jnp.abs(wrap180(w_r - bearing(to - frm)))
    return jnp.maximum(polar_fast(sit["card"], a_leg, s_r), 3.0)


def line_frame(line):
    """(d_hat, length, n_hat) of the start line (SPEC 6.4): d_hat pin -> boat, n_hat toward the course side."""
    d = line["boat"] - line["pin"]
    length = jnp.maximum(norm(d), 1e-6)
    d_hat = d / length
    n0 = dir_of(bearing(d_hat) + 90.0)
    n_hat = jnp.where(dot(n0, line["in_dir"]) >= 0.0, 1.0, -1.0) * n0
    return d_hat, length, n_hat


def t_line_s(sit, vr):
    """The time to the line (SPEC 6.4), an estimate whose only duty is to be the same in both worlds and in the reward."""
    me, line, card = sit["self"], sit["line"], sit["card"]
    d_hat, length, n_hat = line_frame(line)
    rel = me["p"] - line["pin"]
    over = dot(rel, n_hat)
    s = dot(rel, d_hat)
    d_out = jnp.maximum(jnp.maximum(0.0, -s), s - length)
    lag = (card["t90_s"] / LN10) * (1.0 - jnp.clip(me["speed_ms"] / vr, 0.0, 1.0))
    behind = jnp.sqrt(over * over + d_out * d_out) / vr + lag
    over_t = (2.0 * over + d_out) / vr + 2.0 * card["gybe_duration_s"] + lag
    return jnp.where(me["started"], 0.0, jnp.where(over < 0.0, behind, over_t))


def keep_clear_of(me_p, me_h, me_tack, o_p, o_h, o_tack, axis_deg, hull_m, mark, shared, zone_m):
    """1 where this board must keep clear of each other board by rules 10, 11, 12 (RaceRules.who_keeps_clear(), any
    distance). Rule 18 (overlapped within zone_m of a mark both sail to: the board further from it keeps clear) where
    `shared` is true for that other board, at the point `mark` (SPEC 6.3 input nb_right_of_way; the fork's judge has no
    rule 18 until session 12)."""
    fwd_o, fwd_me = dir_of(o_h), dir_of(me_h)
    me_astern = dot(me_p - o_p, fwd_o) < -hull_m
    o_astern = dot(o_p - me_p, fwd_me[None, :]) < -hull_m
    overlapped = ~me_astern & ~o_astern
    windward = dot(me_p - o_p, dir_of(axis_deg)) > 0.0
    d_me, d_o = norm(me_p - mark), norm(o_p - mark)
    in_zone = shared & (d_me <= zone_m) & (d_o <= zone_m)
    same = jnp.where(overlapped, jnp.where(in_zone, d_me > d_o, windward), me_astern)
    return jnp.where(me_tack == o_tack, same, me_tack < 0.0)


def shared_mark(sit):
    """(mark, shared (M,)): the mark this board sails to, and for each other board whether rule 18 can apply between
    them (the game's TacticsObservation._shared_mark()): this board has started, the other has too (its next_mark is
    not -1), both sail to the same next mark, and it is a mark (side not 0), not a gate or the finish."""
    k, count = sit["next_mark"], sit["n_marks"]
    kk = jnp.minimum(k, sit["marks"].shape[0] - 1)
    mark = sit["marks"][kk]
    theirs = sit["others"]["next_mark"]
    ok = (sit["self"]["started"] > 0) & (k < count) & (sit["mark_sides"][kk] != 0.0)
    return mark, ok & (theirs >= 0) & (theirs == k)


def shadow_on_me(sit, n):
    """deficit_j(p) of every other board on this board (SPEC 4.7), (M,)."""
    from sail_env.windsurf.rules import shadow_deficits

    o = sit["others"]
    casting = (o["present"] > 0) & (o["sailing"] > 0)
    d = shadow_deficits(sit["self"]["p"][None, :], o["p"], o["heading_deg"], o["speed_ms"], casting,
                        sit["wind_ref"]["from_deg"], sit["wind_ref"]["speed_ms"], n)
    return d[0]


def observe(sit, n):
    """The 89 numbers of SPEC 6.3 for one board's situation `sit`. `n`: game_numbers.json's numbers."""
    me, drv, card = sit["self"], sit["driver"], sit["card"]
    t = sit["t_s"]
    p, h, v = me["p"], me["heading_deg"], me["speed_ms"]
    w_r, s_r = sit["wind_ref"]["from_deg"], sit["wind_ref"]["speed_ms"]
    w_l, s_l = sit["wind_here"]["from_deg"], sit["wind_here"]["speed_ms"]
    started = me["started"] > 0
    f_dir, r_dir = dir_of(h), dir_of(h + 90.0)
    vr = v_ref(sit)

    # The wind shadow on this board (25 and each neighbour's 7th number) and the wind it feels.
    deficits = shadow_on_me(sit, n)
    dirty = 1.0 - jnp.minimum(deficits.sum(), n["shadow.most_deficit"])
    twa_l = jnp.abs(twa(w_l, h))
    v_here = jnp.maximum(polar_fast(card, twa_l, s_l * dirty), 1.0)
    twa_r = twa(w_r, h)

    # The line (7 to 10).
    d_hat, length, n_hat = line_frame(sit["line"])
    rel = p - sit["line"]["pin"]
    over = dot(rel, n_hat)
    s = dot(rel, d_hat)
    t_line = t_line_s(sit, vr)
    c = dot(f_dir, n_hat)
    crossing = p + (-over / jnp.where(jnp.abs(c) < 1e-6, 1e-6, c)) * f_dir
    place = jnp.where((over < 0.0) & (c > 0.05), dot(crossing - sit["line"]["pin"], d_hat) / length, s / length)
    sigma_r = jnp.where(dot(n_hat, dir_of(w_r + 90.0)) >= 0.0, 1.0, -1.0)
    beta_r = wrap180(bearing(d_hat) - w_r) * sigma_r
    after_start = lambda x: jnp.where(started, 0.0, x)  # noqa: E731

    # The next mark and the leg after it (13 to 20).
    m, q, has_mark = next_target(sit)
    fin = sit["finish"]
    fin_d = fin[1] - fin[0]
    k_f = jnp.clip(dot(p - fin[0], fin_d) / jnp.maximum(dot(fin_d, fin_d), 1e-9), 0.0, 1.0)
    target = jnp.where(has_mark, m, fin[0] + k_f * fin_d)  # after the last mark: the finish line's nearest point
    to_t = target - p
    dist_t = norm(to_t)
    rel_b = wrap180(bearing(to_t) - h)
    k = sit["next_mark"]
    side = jnp.where(has_mark, sit["mark_sides"][jnp.minimum(k, sit["mark_sides"].shape[0] - 1)], 0.0)
    out_twa = jnp.where(has_mark, wrap180(w_r - bearing(q - m)) / 180.0, 0.0)
    after_t = jnp.where(has_mark, jnp.clip(norm(q - m) / vr / 60.0, 0.0, 2.0), 0.0)
    marks_left = jnp.clip((sit["n_marks"] - k) / 7.0, 0.0, 1.0)
    in_zone = jnp.where(has_mark & (dist_t <= n["rules.zone_m"]), 1.0, 0.0)

    # The neighbours (30 to 69): the 5 nearest others, ties by the lower index.
    o = sit["others"]
    present = o["present"] > 0
    gaps = jnp.where(present, norm(o["p"] - p), jnp.inf)
    order = jnp.argsort(gaps, stable=True)[:N_NEIGHBOURS]
    mark, shared = shared_mark(sit)
    must = keep_clear_of(p, h, me["tack"], o["p"], o["heading_deg"], o["tack"], sit["course_axis_deg"], n["rules.hull_m"],
                         mark, shared, n["rules.zone_m"])
    must = must & (o["sailing"] > 0) & (me["sailing"] > 0)
    nb = []
    for slot in range(N_NEIGHBOURS):
        if slot < o["present"].shape[0]:
            j = order[slot]
            ok = jnp.isfinite(gaps[j])
            dp = o["p"][j] - p
            dh = wrap180(o["heading_deg"][j] - h)
            vals = [1.0, jnp.clip(dot(dp, f_dir) / vr / 10.0, -2.0, 2.0), jnp.clip(dot(dp, r_dir) / vr / 10.0, -2.0, 2.0),
                    jnp.sin(jnp.deg2rad(dh)), jnp.cos(jnp.deg2rad(dh)), jnp.clip(o["speed_ms"][j] / vr, 0.0, 2.0),
                    jnp.where(must[j], 1.0, 0.0), jnp.clip(deficits[j] / n["shadow.deficit"], 0.0, 1.0)]
            nb += [jnp.where(ok, x, 0.0) for x in vals]
        else:
            nb += [jnp.float32(0.0)] * 8

    # The polar's shape round the present angle (77 to 80).
    def polar_share(a):
        return jnp.clip(polar_fast(card, a, s_l * dirty) / v_here, 0.0, 2.0)

    # The shore (81 to 83): seconds to it at v_ref over 30, 1 on open water.
    shore = sit["shore"]
    lake = shore["lake"] > 0
    look = lambda d: jnp.where(lake, jnp.clip(d / vr / 30.0, 0.0, 1.0), 1.0)  # noqa: E731

    a_now = on_tack_angle(twa_r, me["tack"])
    sequence = (me["in_manoeuvre"] > 0) | (drv["gybe_pending"] > 0)
    wanted = jnp.where(sequence, 0.0, jnp.clip((drv["wanted_off_deg"] - a_now) / 30.0, -2.0, 2.0))

    f = lambda x: jnp.asarray(x, jnp.result_type(float))  # noqa: E731
    out = [
        jnp.clip(v / v_here, 0.0, 2.0), jnp.sin(jnp.deg2rad(twa_r)), jnp.cos(jnp.deg2rad(twa_r)),
        f(me["planing"] > 0), f(me["in_manoeuvre"] > 0),
        jnp.clip(me["since_manoeuvre_s"] / jnp.maximum(card["replane_s"], 1e-3), 0.0, 2.0),
        jnp.clip(-t / 60.0, -1.0, 2.0),
        after_start(jnp.clip((t_line - jnp.maximum(-t, 0.0)) / 30.0, -2.0, 2.0)),
        after_start(jnp.clip(over / 50.0, -2.0, 2.0)),
        after_start(jnp.clip(place, -1.0, 2.0)),
        after_start(jnp.clip(beta_r / 15.0, -2.0, 2.0)),
        f(started), f(me["ocs"] > 0),
        jnp.clip(dist_t / vr / 60.0, 0.0, 2.0), jnp.sin(jnp.deg2rad(rel_b)), jnp.cos(jnp.deg2rad(rel_b)),
        side, out_twa, after_t, marks_left, in_zone,
        jnp.sin(jnp.deg2rad(wrap180(w_l - w_r))), jnp.cos(jnp.deg2rad(wrap180(w_l - w_r))),
        jnp.clip(s_l / s_r, 0.0, 2.0), jnp.clip(sit["wind_ahead_speed_ms"] / s_r, 0.0, 2.0), dirty,
        jnp.clip(card["gybe_cost_s"] / 10.0, 0.0, 2.0), jnp.clip(card["t90_s"] / 30.0, 0.0, 2.0),
        jnp.clip(card["gybe_radius_m"] / (vr * 5.0), 0.0, 2.0), jnp.clip(card["gybe_fall_share"] * 10.0, 0.0, 2.0),
        *nb,
        *([jnp.float32(0.0)] * 7),
        polar_share(jnp.maximum(twa_l - 5.0, 0.0)), polar_share(jnp.maximum(twa_l - 15.0, 0.0)),
        polar_share(jnp.minimum(twa_l + 5.0, 180.0)), polar_share(jnp.minimum(twa_l + 15.0, 180.0)),
        look(shore["ahead_m"]), look(shore["left_m"]), look(shore["right_m"]),
        f(me["penalties"] > 0), jnp.float32(0.0), wanted, f(drv["holding"] > 0), f(drv["may_gybe"] > 0),
    ]
    dtype = jnp.result_type(float)  # float32, or float64 with jax_enable_x64 (the parity test, SPEC 6.1)
    return jnp.stack([jnp.asarray(x, dtype) for x in out])


def write_names(path=None):
    """Write obs_names.json (the 89 names in order, the spec version and the 8 intents) for the game's test (SPEC 12.2)."""
    import json
    from pathlib import Path

    from sail_env.windsurf import SPEC_VERSION
    from sail_env.windsurf.board import ACTION_NAMES

    path = Path(path) if path else Path(__file__).resolve().parent / "obs_names.json"
    path.write_text(json.dumps({"spec": SPEC_VERSION, "obs_names": list(OBS_NAMES), "action_names": list(ACTION_NAMES)},
                               indent=1) + "\n", encoding="utf-8")
    return path


if __name__ == "__main__":
    print("wrote", write_names())


__all__ = ["OBS_NAMES", "OBS_DIM", "OBS_CLIP", "observe", "v_ref", "t_line_s", "polar_fast", "line_frame", "unit"]
