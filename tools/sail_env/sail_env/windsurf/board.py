"""The windsurf board in the fork (SPEC.md sections 4 and 7): its card after the race's draws, its state, the intent
driver, and one 0.1 s sub-step of its physics.

Every function here is for ONE board; the environment runs them for the whole fleet with jax.vmap.

A first-order picture of the game's board, fed from the board card:
- the target speed is the card's polar at the angle and the wind the board feels: the planing-first polar while it
  planes, the slow one while it does not (SPEC 4.2, 4.3);
- it gets there with a time constant: tau_1 before planing, tau_2 planing, tau_dec slowing down (SPEC 4.3);
- it turns toward the driver's wanted angle at the card's turn rates (SPEC 4.4);
- a gybe is a scripted turn at the card's rate, with the card's speed loss and its chances of dropping off the plane
  or falling (SPEC 4.5).
"""

import jax
import jax.numpy as jnp
from flax import struct

from sail_env.windsurf import card as cardlib
from sail_env.windsurf.geo import dir_of, on_tack_angle, twa, wrap180

DT_SUB = 0.1        # s, one physics sub-step (SPEC 1.3: 5 of them per 0.5 s decision)
HOLD_SPEED_MS = 3.0  # hands.hold_speed_ms while holding back (SPEC 7.1, default taken in the night)
WANTED_MIN_DEG, WANTED_MAX_DEG = 40.0, 165.0  # the driver's wanted angle off the wind (SPEC 7.1)
GYBE_BEAR_AWAY_DEG = 105.0   # "gybe now" bears away to this first (SPEC 7.1)
GYBE_ASK_ABOVE_DEG = 102.0   # ... and asks for the gybe once the angle is above this
GYBE_EXIT_DEG = 120.0        # the gybe ends 120 deg off the wind on the new tack (controller.gybe_ends_below_deg)
PENDING_DROP_S = 10.0        # a pending gybe not started within this is dropped (SPEC 7.2, default taken in the night)
SINCE_NEVER_S = 60.0         # the clocks' value before any manoeuvre or request (SPEC 6.2)

# The intents (SPEC 7.1), in the brain's output order.
HOLD, HEAD_UP_5, HEAD_UP_15, BEAR_AWAY_5, BEAR_AWAY_15, GYBE_NOW, HOLD_BACK, FULL_POWER = range(8)
ACTION_NAMES = ("hold", "head_up_5", "head_up_15", "bear_away_5", "bear_away_15", "gybe_now", "hold_back", "full_power")
N_ACTIONS = 8
_STEP_DEG = jnp.array([0.0, -5.0, -15.0, 5.0, 15.0, 0.0, 0.0, 0.0])  # what intents 1 to 4 add to the wanted angle

# Gybe outcomes (drawn when the gybe starts, SPEC 4.5).
GYBE_PLANING, GYBE_OFF_PLANE, GYBE_FALL = 0, 1, 2


# ------------------------------------------------------------------------------------------------ the card of a board

@struct.dataclass
class BoardCard:
    """One board's card in one race: the block of its sea at the race's base wind S_R, after the draw factors of
    SPEC 9.4 (all factors 1 reproduces the card as measured, as the game uses it)."""
    twa_grid: jnp.ndarray      # (18,) the card's angles
    speed_grid: jnp.ndarray    # (8,) the turn rates' speeds
    polar_fast5: jnp.ndarray   # (5, 18) the sea's planing-first polar at each of the card's winds (raw)
    polar_slow5: jnp.ndarray   # (5, 18)
    k_v: jnp.ndarray           # speed factor (both polars, onset, off-plane speed, the gybe's slowest)
    delta_deg: jnp.ndarray     # angle shift of both polars
    onset_ms: jnp.ndarray      # planing_onset_ms x k_v
    off_ms: jnp.ndarray        # off_plane_speed_ms x k_v (below the onset by 0.5 at least, SPEC 4.2.7)
    t_onset_s: jnp.ndarray     # x k_t
    t90_s: jnp.ndarray         # x k_t
    t_hold_down_s: jnp.ndarray
    replane_s: jnp.ndarray
    turn_up: jnp.ndarray       # (8,) deg/s at S_R
    turn_down: jnp.ndarray     # (8,)
    gybe_duration_s: jnp.ndarray
    gybe_omega_dps: jnp.ndarray  # swept_deg / duration_s / k_r
    gybe_radius_m: jnp.ndarray   # x k_r
    kept_planing: jnp.ndarray    # after the gybe-cost factor g
    kept_off_plane: jnp.ndarray
    gybe_slowest_ms: jnp.ndarray  # x k_v
    gybe_off_share: jnp.ndarray
    gybe_fall_share: jnp.ndarray  # x k_f, at most 1
    gybe_cost_s: jnp.ndarray      # x g
    # The gybe's outcome numbers at each entry angle (card.GYBE_ENTRY_NAMES), after the same factors; start_gybe reads
    # them at the angle the gybe starts at (the scalars above are the block's own, measured at 135 deg).
    ge_deg: jnp.ndarray           # (E,)
    ge_fall: jnp.ndarray          # (E,) x k_f, at most 1
    ge_off: jnp.ndarray           # (E,)
    ge_kept_planing: jnp.ndarray  # (E,) after the gybe-cost factor g
    ge_kept_off_plane: jnp.ndarray  # (E,)
    ge_slowest_ms: jnp.ndarray    # (E,) x k_v
    fall_down_s: jnp.ndarray
    tau_1: jnp.ndarray            # s, speeding up before planing (SPEC 4.3)
    tau_2: jnp.ndarray            # s, speeding up planing
    tau_dec: jnp.ndarray          # s, slowing down


def polar(bc: BoardCard, fast, a_deg, wind_ms, knot_ms):
    """The board's polar (fast: planing first; else slow) at the unsigned angle a_deg and wind speed wind_ms, after the
    draw's speed factor and angle shift (SPEC 9.4: polar'(a) = polar(clamp(a - delta, 0, 180)))."""
    table = jnp.where(fast, bc.polar_fast5, bc.polar_slow5)
    values = cardlib.at_wind(table, wind_ms / knot_ms)
    a = jnp.clip(jnp.abs(a_deg) - bc.delta_deg, 0.0, 180.0)
    return bc.k_v * cardlib.polar_at_angle(bc.twa_grid, values, a)


def draw_factors(key, n, ranges):
    """The board around the card (SPEC 9.4), one draw per board: a dict of (n,) arrays."""
    ks = jax.random.split(key, 6)
    u = jax.random.uniform
    return {
        "k_v": u(ks[0], (n,), minval=ranges["speed"][0], maxval=ranges["speed"][1]),
        "delta": u(ks[1], (n,), minval=ranges["angle_shift_deg"][0], maxval=ranges["angle_shift_deg"][1]),
        "g": u(ks[2], (n,), minval=ranges["gybe_cost"][0], maxval=ranges["gybe_cost"][1]),
        "k_t": u(ks[3], (n,), minval=ranges["t90"][0], maxval=ranges["t90"][1]),
        "k_r": u(ks[4], (n,), minval=ranges["radius"][0], maxval=ranges["radius"][1]),
        "k_f": u(ks[5], (n,), minval=ranges["fall_share"][0], maxval=ranges["fall_share"][1]),
    }


def unit_factors(n):
    """All factors 1 (and no shift): the card as measured, as the game uses it."""
    one, zero = jnp.ones((n,)), jnp.zeros((n,))
    return {"k_v": one, "delta": zero, "g": one, "k_t": one, "k_r": one, "k_f": one}


def board_card(table: cardlib.CardTable, sea, s_ref_ms, f, knot_ms) -> BoardCard:
    """One board's card: the block of sea `sea` (index into card.SEAS) at the base wind s_ref_ms, after the factors f
    (a dict of scalars: k_v, delta, g, k_t, k_r, k_f)."""
    s_kt = s_ref_ms / knot_ms

    def sc(name):
        return cardlib.at_wind(table.scalars[name][sea], s_kt)

    def gy(name):
        return cardlib.at_wind(table.gybe[name][sea], s_kt)

    k_v, g = f["k_v"], f["g"]
    onset = sc("planing_onset_ms") * k_v
    off = sc("off_plane_speed_ms") * k_v
    off = jnp.where(off >= onset, onset - 0.5, off)  # SPEC 4.2.7

    def kept(share):  # SPEC 9.4: kept' = clamp(1 - g (1 - kept), 0.05, 1.3)
        return jnp.clip(1.0 - g * (1.0 - share), 0.05, 1.3)

    def gye(name):
        return cardlib.at_wind(table.gybe_entry[name][sea], s_kt)

    duration = jnp.maximum(gy("duration_s"), 0.5)
    bc = BoardCard(
        twa_grid=table.twa_deg, speed_grid=table.turn_speeds_ms,
        polar_fast5=table.polar_fast[sea], polar_slow5=table.polar_slow[sea],
        k_v=k_v, delta_deg=f["delta"], onset_ms=onset, off_ms=off,
        t_onset_s=sc("t_onset_s") * f["k_t"], t90_s=sc("t90_from_slow_s") * f["k_t"],
        t_hold_down_s=sc("t_hold_down_s"), replane_s=sc("replane_s"),
        turn_up=cardlib.at_wind(table.turn_up[sea], s_kt), turn_down=cardlib.at_wind(table.turn_down[sea], s_kt),
        gybe_duration_s=duration, gybe_omega_dps=gy("swept_deg") / duration / f["k_r"],
        gybe_radius_m=gy("radius_m") * f["k_r"],
        kept_planing=kept(gy("kept_share_planing")), kept_off_plane=kept(gy("kept_share_off_plane")),
        gybe_slowest_ms=gy("slowest_ms") * k_v, gybe_off_share=gy("off_plane_share"),
        gybe_fall_share=jnp.minimum(gy("fall_share") * f["k_f"], 1.0), gybe_cost_s=gy("cost_s") * g,
        ge_deg=table.gybe_entry_deg, ge_fall=jnp.minimum(gye("fall_share") * f["k_f"], 1.0), ge_off=gye("off_plane_share"),
        ge_kept_planing=kept(gye("kept_share_planing")), ge_kept_off_plane=kept(gye("kept_share_off_plane")),
        ge_slowest_ms=gye("slowest_ms") * k_v,
        fall_down_s=sc("fall_down_s"),
        tau_1=jnp.float32(1.0), tau_2=jnp.float32(1.0), tau_dec=jnp.float32(1.0),
    )
    return bc.replace(**time_constants(bc, sc("accel_twa_deg"), sc("accel_from_ms"), s_ref_ms, knot_ms))


def time_constants(bc: BoardCard, accel_twa_deg, accel_from_ms, s_ref_ms, knot_ms):
    """tau_1, tau_2, tau_dec of SPEC 4.3: they reproduce the card's own timings (from the hold at 3 m/s to the onset in
    t_onset_s, on to 0.9 of the planing speed by t90_from_slow_s, and from full speed down to 4 m/s in t_hold_down_s)."""
    v_s = polar(bc, False, accel_twa_deg, s_ref_ms, knot_ms)
    v_f = polar(bc, True, accel_twa_deg, s_ref_ms, knot_ms)
    v_h, v_on = accel_from_ms, bc.onset_ms
    ok_1 = (v_s > v_on + 0.1) & (v_h < v_on)
    tau_1 = jnp.where(ok_1, bc.t_onset_s / jnp.log(jnp.maximum((v_s - v_h) / jnp.maximum(v_s - v_on, 1e-3), 1.0001)),
                      bc.t_onset_s)
    rest = jnp.maximum(bc.t90_s - bc.t_onset_s, 0.5)
    ok_2 = v_f - v_on > 0.1 * v_f
    tau_2 = jnp.where(ok_2, rest / jnp.log(jnp.maximum((v_f - v_on) / jnp.maximum(0.1 * v_f, 1e-3), 1.0001)), rest)
    tau_dec = jnp.where(v_f > 4.0, bc.t_hold_down_s / jnp.log(jnp.maximum(v_f - 3.0, 1.0001)), bc.t_hold_down_s)
    floor = 0.2  # s: never a jump in one sub-step (a guard against a card value near 0)
    return {"tau_1": jnp.maximum(tau_1, floor), "tau_2": jnp.maximum(tau_2, floor), "tau_dec": jnp.maximum(tau_dec, floor)}


# ------------------------------------------------------------------------------------------------ the board's state

@struct.dataclass
class Board:
    """One board's state (SPEC 4.1). In the environment every field has a leading fleet axis."""
    p: jnp.ndarray            # (2,) position (e, n), m
    h: jnp.ndarray            # heading, deg
    v: jnp.ndarray            # speed along the heading, m/s
    planing: jnp.ndarray      # bool
    tack: jnp.ndarray         # +1 starboard, -1 port (the board's own; it flips at the end of a gybe)
    sailing: jnp.ndarray      # bool: false while fallen or aground
    fallen_left_s: jnp.ndarray
    aground: jnp.ndarray      # bool
    # The gybe under way (SPEC 4.5)
    gybing: jnp.ndarray       # bool
    g_t: jnp.ndarray          # s since it started
    g_theta: jnp.ndarray      # deg to turn in all
    g_h0: jnp.ndarray         # heading at the start
    g_tack0: jnp.ndarray      # tack at the start
    g_v_in: jnp.ndarray
    g_v_min: jnp.ndarray
    g_v_out: jnp.ndarray
    g_outcome: jnp.ndarray    # GYBE_PLANING, GYBE_OFF_PLANE or GYBE_FALL
    since_man_s: jnp.ndarray  # since the last manoeuvre ended (60 before any)
    # The intent driver (SPEC 7.2)
    wanted_off: jnp.ndarray   # deg, 40..165
    after_off: jnp.ndarray    # the wanted angle after the gybe
    pending: jnp.ndarray      # bool: a gybe asked for, not started yet
    pending_s: jnp.ndarray
    holding: jnp.ndarray      # bool
    since_req_s: jnp.ndarray  # since the last gybe request to the controller
    # The start (SPEC 5.5) and the judge (5.6)
    started: jnp.ndarray      # bool
    ocs: jnp.ndarray          # bool
    start_t: jnp.ndarray      # the start's time (nan before)
    start_v: jnp.ndarray      # the speed then
    penalties: jnp.ndarray    # int
    last_breach_t: jnp.ndarray  # race time of its last penalty (-inf: none)


def new_board(p, h, v, planing, tack, wanted_off) -> Board:
    """A board dropped at p with heading h, speed v (SPEC 5.3)."""
    f0, b0 = jnp.float32(0.0), jnp.bool_(False)
    return Board(
        p=jnp.asarray(p, jnp.float32), h=jnp.float32(h), v=jnp.float32(v), planing=jnp.bool_(planing),
        tack=jnp.float32(tack), sailing=jnp.bool_(True), fallen_left_s=f0, aground=b0,
        gybing=b0, g_t=f0, g_theta=f0, g_h0=f0, g_tack0=jnp.float32(1.0), g_v_in=f0, g_v_min=f0, g_v_out=f0,
        g_outcome=jnp.int32(0), since_man_s=jnp.float32(SINCE_NEVER_S),
        wanted_off=jnp.float32(wanted_off), after_off=jnp.float32(wanted_off), pending=b0, pending_s=f0, holding=b0,
        since_req_s=jnp.float32(SINCE_NEVER_S),
        started=b0, ocs=b0, start_t=jnp.float32(jnp.nan), start_v=f0,
        penalties=jnp.int32(0), last_breach_t=jnp.float32(-jnp.inf),
    )


# ------------------------------------------------------------------------------------------------ the intent driver

def may_gybe(b: Board, gap_s=6.0, request_every_s=3.0):
    """Whether "gybe now" would be taken now (SPEC 7.3)."""
    return b.sailing & ~b.gybing & ~b.pending & (b.since_man_s >= gap_s) & (b.since_req_s >= request_every_s)


def apply_intent(b: Board, intent, w_ref_deg) -> Board:
    """One decision's intent (SPEC 7.1), only while sailing. In the water nothing, and a pending gybe is dropped.

    During a gybe, or with one pending, intents 1 to 4 change the angle after the gybe (`after_off`), so the bear-away
    to 105 deg is not undone (*default taken in session 5, to confirm*: SPEC says "during a gybe")."""
    in_sequence = b.gybing | b.pending
    step = _STEP_DEG[intent]
    wanted = jnp.where(in_sequence, b.wanted_off, jnp.clip(b.wanted_off + step, WANTED_MIN_DEG, WANTED_MAX_DEG))
    after = jnp.where(in_sequence, jnp.clip(b.after_off + step, WANTED_MIN_DEG, WANTED_MAX_DEG), b.after_off)
    # 5: gybe now (when the guards allow it)
    a = on_tack_angle(twa(w_ref_deg, b.h), b.tack)
    take = (intent == GYBE_NOW) & may_gybe(b)
    after = jnp.where(take, wanted, after)
    wanted = jnp.where(take & (a < GYBE_BEAR_AWAY_DEG), GYBE_BEAR_AWAY_DEG, wanted)
    pending = b.pending | take
    pending_s = jnp.where(take, 0.0, b.pending_s)
    # 6 and 7: hold back, full power
    holding = jnp.where(intent == HOLD_BACK, True, jnp.where(intent == FULL_POWER, False, b.holding))
    sailing = b.sailing
    out = b.replace(wanted_off=wanted, after_off=after, pending=pending, pending_s=pending_s, holding=holding)
    # Not sailing: nothing, and a pending gybe is dropped.
    dropped = b.replace(pending=jnp.bool_(False), wanted_off=jnp.where(b.pending, b.after_off, b.wanted_off))
    return jax.tree.map(lambda x, y: jnp.where(sailing, x, y), out, dropped)


# ------------------------------------------------------------------------------------------------ one physics sub-step

def substep(bc: BoardCard, b: Board, w_ref_deg, w_local_deg, s_eff_ms, u_fall, u_off, knot_ms, dt=DT_SUB) -> Board:
    """One 0.1 s sub-step of one board (SPEC 4.2 steps 2 to 8 and the driver's tick of 7.2).

    w_ref_deg: the reference wind's direction (steering, the gybe); w_local_deg and s_eff_ms: the wind the sail feels
    (direction, and speed after the shadows); u_fall, u_off: two uniform numbers for a gybe that starts now."""
    sailing_before = b.sailing & ~b.aground

    # --- The driver's clocks (they run while sailing) and its gybe request (SPEC 7.2)
    since_req = jnp.where(sailing_before, b.since_req_s + dt, b.since_req_s)
    since_man = jnp.where(b.gybing, 0.0, jnp.where(sailing_before, b.since_man_s + dt, b.since_man_s))
    pending_s = jnp.where(b.pending, b.pending_s + dt, b.pending_s)
    a = on_tack_angle(twa(w_ref_deg, b.h), b.tack)
    ask = sailing_before & ~b.gybing & b.pending & (a > GYBE_ASK_ABOVE_DEG) & (since_req >= 3.0)
    drop = b.pending & ~ask & (pending_s > PENDING_DROP_S)
    b = b.replace(since_req_s=jnp.where(ask, 0.0, since_req), since_man_s=since_man, pending_s=pending_s,
                  pending=b.pending & ~drop, wanted_off=jnp.where(drop, b.after_off, b.wanted_off))
    b = jax.tree.map(lambda x, y: jnp.where(ask, x, y), start_gybe(bc, b, a, u_fall, u_off), b)

    # --- The three ways a sub-step can go: in a gybe, in the water, or sailing (steered by the driver)
    gybed = gybe_step(bc, b, dt)
    sailed = sail_step(bc, b, w_ref_deg, w_local_deg, s_eff_ms, knot_ms, dt)
    fallen = fallen_step(b, dt)
    # (An aground board has sailing false and no gybe: it takes the "in the water" branch, which keeps it still.)
    b = jax.tree.map(lambda g, s, f: jnp.where(b.gybing, g, jnp.where(b.sailing, s, f)), gybed, sailed, fallen)
    # --- Move along the heading (SPEC 4.2.8); aground and fallen boards stand still (v = 0)
    moving = ~b.aground
    p = b.p + jnp.where(moving, b.v, 0.0) * dir_of(b.h) * dt
    return b.replace(p=p)


def start_gybe(bc: BoardCard, b: Board, a_deg, u_fall, u_off) -> Board:
    """The gybe starts (SPEC 4.5): its outcome is drawn now, its turn and speed are fixed."""
    def at_entry(values):  # linear between the card's entry angles, the end values beyond them
        return jnp.interp(jnp.abs(a_deg), bc.ge_deg, values)

    outcome = jnp.where(u_fall < at_entry(bc.ge_fall), GYBE_FALL,
                        jnp.where(u_off < at_entry(bc.ge_off), GYBE_OFF_PLANE, GYBE_PLANING)).astype(jnp.int32)
    kept = jnp.where(outcome == GYBE_PLANING, at_entry(bc.ge_kept_planing), at_entry(bc.ge_kept_off_plane))
    v_out = b.v * kept
    v_min = jnp.minimum(jnp.minimum(at_entry(bc.ge_slowest_ms), b.v), v_out)
    theta = (180.0 - a_deg) + (180.0 - GYBE_EXIT_DEG)  # through dead downwind to 120 deg on the new tack
    return b.replace(gybing=jnp.bool_(True), g_t=jnp.float32(0.0), g_theta=jnp.maximum(theta, 0.0), g_h0=b.h,
                     g_tack0=b.tack, g_v_in=b.v, g_v_min=v_min, g_v_out=v_out, g_outcome=outcome,
                     pending=jnp.bool_(True), since_man_s=jnp.float32(0.0))


def gybe_step(bc: BoardCard, b: Board, dt) -> Board:
    """A sub-step inside a gybe (SPEC 4.5): the heading turns away from the wind at the card's rate; the speed goes
    straight from v_in to v_min at half time and on to v_out at the end."""
    omega = jnp.maximum(bc.gybe_omega_dps, 1.0)
    duration = b.g_theta / omega
    t = b.g_t + dt
    turned = jnp.minimum(omega * t, b.g_theta)
    h = jnp.mod(b.g_h0 - b.g_tack0 * turned, 360.0)
    half = jnp.maximum(0.5 * duration, 1e-3)
    v = jnp.where(t <= half, b.g_v_in + (b.g_v_min - b.g_v_in) * t / half,
                  b.g_v_min + (b.g_v_out - b.g_v_min) * jnp.clip((t - half) / half, 0.0, 1.0))
    during = b.replace(g_t=t, h=h, v=v, since_man_s=jnp.float32(0.0))
    # The end: the new tack, the speed out, planing only if it stayed on the plane; or a fall.
    done = t >= duration
    fell = b.g_outcome == GYBE_FALL
    planing_out = (b.g_outcome == GYBE_PLANING) & (b.g_v_out >= bc.off_ms)
    ended = during.replace(
        gybing=jnp.bool_(False), tack=-b.g_tack0, h=jnp.mod(b.g_h0 - b.g_tack0 * b.g_theta, 360.0),
        v=jnp.where(fell, 0.0, b.g_v_out), planing=planing_out & ~fell,
        sailing=~fell, fallen_left_s=jnp.where(fell, bc.fall_down_s, 0.0),
        wanted_off=b.after_off, pending=jnp.bool_(False), since_man_s=jnp.float32(0.0))
    return jax.tree.map(lambda x, y: jnp.where(done, x, y), ended, during)


def fallen_step(b: Board, dt) -> Board:
    """In the water (SPEC 4.2.2): no speed; at the end of fall_down_s it sails again at rest, not planing."""
    left = b.fallen_left_s - dt
    up = left <= 0.0
    return b.replace(v=jnp.float32(0.0), planing=jnp.bool_(False), fallen_left_s=jnp.maximum(left, 0.0),
                     sailing=up & ~b.aground)


def sail_step(bc: BoardCard, b: Board, w_ref_deg, w_local_deg, s_eff_ms, knot_ms, dt) -> Board:
    """Sailing: the driver steers (SPEC 7.2, 4.4), the speed follows the target (4.2.6), the planing state (4.2.7)."""
    # Turning toward the wanted angle at the card's rates.
    a = on_tack_angle(twa(w_ref_deg, b.h), b.tack)
    e = a - b.wanted_off
    stick = jnp.minimum(jnp.abs(e) / 20.0, 1.0)
    heading_up = e > 0.0
    rate = jnp.where(heading_up, cardlib.turn_rate_at_speed(bc.speed_grid, bc.turn_up, b.v),
                     cardlib.turn_rate_at_speed(bc.speed_grid, bc.turn_down, b.v))
    turn = jnp.minimum(stick * rate * dt, jnp.abs(e))
    a_new = a - jnp.sign(e) * turn
    turning = jnp.abs(e) >= 2.0  # the controller's dead band
    h = jnp.where(turning, jnp.mod(w_ref_deg - b.tack * a_new, 360.0), b.h)

    # Speed toward the target of its planing state, at the wind it feels.
    twa_local = jnp.abs(twa(w_local_deg, h))
    target = jnp.where(b.planing, polar(bc, True, twa_local, s_eff_ms, knot_ms),
                       polar(bc, False, twa_local, s_eff_ms, knot_ms))
    target = jnp.where(b.holding, jnp.minimum(target, HOLD_SPEED_MS), target)
    tau = jnp.where(target > b.v, jnp.where(b.planing, bc.tau_2, bc.tau_1), bc.tau_dec)
    v = b.v + (target - b.v) * (1.0 - jnp.exp(-dt / tau))

    # Planing with a hysteresis: onto the plane at the onset, off it below the off-plane speed.
    planing = jnp.where(b.planing, v >= bc.off_ms, v >= bc.onset_ms)
    return b.replace(h=h, v=v, planing=planing)


__all__ = ["Board", "BoardCard", "new_board", "board_card", "polar", "apply_intent", "substep", "may_gybe",
           "draw_factors", "unit_factors", "ACTION_NAMES", "N_ACTIONS", "wrap180"]
