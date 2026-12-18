"""The slalom start world (SPEC.md): a fleet of windsurf boards from the board card, one decision every 0.5 s, from
the drop in the countdown until 30 s after the gun (training 1).

    env = SlalomStartEnv()                    # the training draws of SPEC 9; SlalomStartEnv(SUITE_LIKE) for the check
    obs, state = env.reset(key)               # obs (N_MAX, 89)
    obs, state, reward, done, info = env.step(key, state, intents)   # intents (N_MAX,) in 0..7; auto-reset on done

All boards act at once (self-play: SPEC 8.3). Boards beyond the race's fleet size are absent: they never move, cast no
shadow, are not judged, their inputs are zeros and their reward is 0 (`state.present`).

Functional and jit-able, in sail-env's gymnax style. The environment's configuration (`DrawConfig`) is fixed when the
environment is made.
"""

import dataclasses

import jax
import jax.numpy as jnp
from flax import struct

from sail_env.config import EnvParams
from sail_env.weather import Weather, sample_weather, water_wind, wind_at_point
from sail_env.wind import Wind
from sail_env.windsurf import board as boardlib
from sail_env.windsurf import card as cardlib
from sail_env.windsurf import course as courselib
from sail_env.windsurf import game_numbers
from sail_env.windsurf import obs as obslib
from sail_env.windsurf import rules as ruleslib
from sail_env.windsurf.geo import dir_of, on_tack_angle, tack_of, twa

N_MAX = 12          # the most boards in a training race (SPEC 9.1; 13 to 16 kept back)
DT = 0.5            # s per decision (SPEC 1.3)
SUBSTEPS = 5        # of 0.1 s
GAMMA = 0.998       # the discount per decision (SPEC 8.3); the shaping uses the same
SEA_INDEX = {name: i for i, name in enumerate(cardlib.SEAS)}

# The board's range around the card (SPEC 9.4), also written into the brain file as `card_range`.
CARD_RANGE = {"speed": (0.7, 1.3), "angle_shift_deg": (-10.0, 10.0), "gybe_cost": (0.5, 2.0), "t90": (0.6, 1.6),
              "radius": (0.7, 1.5), "fall_share": (0.0, 3.0)}


@dataclasses.dataclass(frozen=True)
class DrawConfig:
    """What is drawn for each race (SPEC 9.1 and 5). Every value is a *default taken in the night, to confirm* of SPEC
    section 13 unless it says otherwise."""
    fleet: tuple = ((1, 1, 0.2), (2, 4, 0.5), (5, 12, 0.3))   # (from, to, share): uniform within
    lake_share: float = 0.5                                   # lake-shaped water
    open_seas: tuple = (("chop", 0.7), ("flat", 0.3))
    lake_seas: tuple = (("lake", 0.75), ("chop", 0.25))
    wind_kt: tuple = (14.0, 26.0)
    steady_share: float = 0.3                                 # races without sail-env's shifts and puffs
    line_m: tuple = (40.0, 170.0)
    line_choices: tuple | None = None                         # instead of line_m: one of these lengths
    bias_deg: tuple = (-20.0, 20.0)
    mark1_m: tuple = (300.0, 650.0)
    drops: tuple = (0.4, 0.3, 0.3)                            # start box, behind the line, anywhere (the suite's)
    moving_share: float = 0.3                                 # races whose boards are dropped moving
    full_countdown_share: float = 0.3                         # races dropped with the whole countdown left
    card_range: tuple | None = tuple(CARD_RANGE.items())      # None: the card as measured (factors 1)
    area_across_m: float = 150.0                              # the sailing area (game_numbers area.*): set in __post_init__
    area_downwind_m: float = 100.0
    area_upwind_m: float = 120.0
    t_end_s: float = 30.0                                     # the episode ends here (the score's moment, SPEC 5.4)
    c_shape: float = 1.0                                      # SPEC 8.1


# The check against session 4's baseline in the game (phase S3, --kind=slalom): three boards, 80 % on the lake, the
# whole countdown, the card as measured, the suite's line lengths. Not a training set.
SUITE_LIKE = DrawConfig(fleet=((3, 3, 1.0),), lake_share=0.8, open_seas=(("chop", 1.0),), lake_seas=(("lake", 1.0),),
                        line_choices=(40.0, 84.0, 84.0, 168.0), bias_deg=(-10.0, 10.0), mark1_m=(300.0, 600.0),
                        moving_share=0.0, full_countdown_share=1.0, card_range=None, t_end_s=60.0)


@struct.dataclass
class State:
    course: courselib.Course
    wind: Wind
    weather: Weather
    sea: jnp.ndarray            # index into card.SEAS
    present: jnp.ndarray        # (N,) bool
    bc: boardlib.BoardCard      # (N, ...)
    boards: boardlib.Board      # (N, ...)
    n_sub: jnp.ndarray          # sub-steps since the drop
    n_gun: jnp.ndarray          # the sub-step of the gun (10 x T0)
    countdown_s: jnp.ndarray
    last_pair_t: jnp.ndarray    # (N, N) the judge's clock per pair
    phi: jnp.ndarray            # (N,) the potential now (SPEC 8.2)
    score: jnp.ndarray          # (N,) the start's score at +30 s (nan before)
    falls: jnp.ndarray          # (N,) falls so far
    spot: jnp.ndarray           # (N,) each board's start spot share (the rule sailor's; the suite draws one per board)
    drop_kind: jnp.ndarray      # 0 start box, 1 behind the line, 2 anywhere

    @property
    def t(self):
        return (self.n_sub - self.n_gun).astype(jnp.float32) * (DT / SUBSTEPS)


def _choose(key, pairs):
    """An index into `pairs` ((value, share), ...) by share."""
    shares = jnp.asarray([s for _, s in pairs])
    return jax.random.choice(key, len(pairs), p=shares / shares.sum())


class SlalomStartEnv:
    def __init__(self, cfg: DrawConfig = DrawConfig(), card_path=cardlib.CARD_PATH, numbers_path=game_numbers.JSON_PATH):
        self.n = game_numbers.load(numbers_path)
        self.cfg = dataclasses.replace(cfg, area_across_m=self.n["area.across_m"],
                                       area_downwind_m=self.n["area.downwind_m"], area_upwind_m=self.n["area.slalom_upwind_m"])
        self.table, self.card_notes, self.card_sha256 = cardlib.load_table(card_path)
        self.knot = self.n["knot_ms"]
        # sail-env's weather: shifts and puffs on (a steady race zeroes their sizes); R without the puffs (SPEC 1.4).
        self.wparams = EnvParams(weather_shifts=True, weather_pressure=True)
        self.rparams = EnvParams(weather_shifts=True, weather_pressure=False)

    num_actions = boardlib.N_ACTIONS
    obs_dim = obslib.OBS_DIM

    # ------------------------------------------------------------------------------------------- the winds (SPEC 1.4)

    def ref_wind(self, s: State, t):
        """R(t): (W_R degrees, S_R m/s), the same everywhere."""
        d, sp = wind_at_point(s.wind, s.weather, t, jnp.float32(0.0), jnp.float32(0.0), self.rparams)
        return jnp.mod(jnp.rad2deg(d), 360.0), sp

    def local_wind(self, s: State, t, p):
        """L(p, t) at points p (..., 2): (W_L degrees, S_L m/s), without the shadows."""
        d, sp = water_wind(s.wind, s.weather, t, p[..., 0], p[..., 1], self.wparams)
        return jnp.mod(jnp.rad2deg(d), 360.0), sp

    # ------------------------------------------------------------------------------------------- reset

    def reset(self, key):
        cfg, n = self.cfg, self.n
        ks = jax.random.split(key, 16)
        u = jax.random.uniform
        wind_kt = u(ks[0], minval=cfg.wind_kt[0], maxval=cfg.wind_kt[1])
        course = courselib.draw_course(ks[1], wind_kt, cfg)
        # The sea (SPEC 9.1)
        open_sea = jnp.asarray([SEA_INDEX[s] for s, _ in cfg.open_seas])[_choose(ks[2], cfg.open_seas)]
        lake_sea = jnp.asarray([SEA_INDEX[s] for s, _ in cfg.lake_seas])[_choose(ks[3], cfg.lake_seas)]
        sea = jnp.where(course.lake, lake_sea, open_sea)
        # The fleet
        band = _choose(ks[4], [((a, b), s) for a, b, s in cfg.fleet])
        lo = jnp.asarray([a for a, _, _ in cfg.fleet])[band]
        hi = jnp.asarray([b for _, b, _ in cfg.fleet])[band]
        n_boards = jax.random.randint(ks[5], (), lo, hi + 1)
        present = jnp.arange(N_MAX) < n_boards
        # The wind: sail-env's base wind from W0, with its moving shifts and puffs in 70 % of the races.
        s_ref = wind_kt * self.knot
        base = jnp.deg2rad(course.w0_deg)
        wind = Wind(base_dir=base, tws=s_ref, shift_amp=jnp.float32(0.0), shift_period=jnp.float32(120.0),
                    shift_phase=jnp.float32(0.0))
        weather = sample_weather(ks[6], base, self.wparams, s_ref)
        steady = u(ks[7]) < cfg.steady_share
        calm = lambda x: jnp.where(steady, jnp.zeros_like(x), x)  # noqa: E731
        weather = weather.replace(drift=calm(weather.drift), shift_amp=calm(weather.shift_amp), bend=calm(weather.bend),
                                  grad=calm(weather.grad), puff_amp=calm(weather.puff_amp), puff_dir=calm(weather.puff_dir))
        # The boards around the card (SPEC 9.4)
        if cfg.card_range is None:
            factors = boardlib.unit_factors(N_MAX)
        else:
            factors = boardlib.draw_factors(ks[8], N_MAX, dict(cfg.card_range))
        bc = jax.vmap(lambda f: boardlib.board_card(self.table, sea, s_ref, f, self.knot))(factors)
        # The countdown and the drops (SPEC 5.3, 5.4)
        countdown, t0 = courselib.draw_countdown(ks[9], cfg.full_countdown_share)
        state0 = State(course=course, wind=wind, weather=weather, sea=sea, present=present, bc=bc, boards=None,
                       n_sub=jnp.int32(0), n_gun=jnp.round(t0 * 10.0).astype(jnp.int32), countdown_s=countdown,
                       last_pair_t=jnp.full((N_MAX, N_MAX), -jnp.inf), phi=jnp.zeros(N_MAX),
                       score=jnp.full((N_MAX,), jnp.nan), falls=jnp.zeros(N_MAX, jnp.int32),
                       spot=u(ks[10], (N_MAX,)), drop_kind=jnp.int32(0))
        t_drop = -t0
        w_r, _ = self.ref_wind(state0, t_drop)
        kind = jax.random.choice(ks[11], 3, p=jnp.asarray(cfg.drops) / sum(cfg.drops))
        leg = course.marks[0] - courselib.line_middle(course)
        a_leg = jnp.abs(twa(w_r, jnp.rad2deg(jnp.arctan2(leg[0], leg[1]))))
        v_ref = jax.vmap(lambda c: jnp.maximum(boardlib.polar(c, True, a_leg, s_ref, self.knot), 3.0))(bc)
        pos, head = courselib.place_fleet(ks[12], course, kind, n_boards, N_MAX, v_ref, t0, n)
        # Moving or at rest (SPEC 5.3)
        tw = twa(w_r, head)
        tack = tack_of(tw)
        target = jax.vmap(lambda c, a: boardlib.polar(c, True, a, s_ref, self.knot))(bc, jnp.abs(tw))
        moving = u(ks[13]) < cfg.moving_share
        v = jnp.where(moving, u(ks[14], (N_MAX,)) * target, 0.0)
        planing = v >= bc.onset_ms
        wanted = jnp.clip(on_tack_angle(tw, tack), boardlib.WANTED_MIN_DEG, boardlib.WANTED_MAX_DEG)
        boards = jax.vmap(boardlib.new_board)(pos, head, v, planing, tack, wanted)
        # Absent boards: never sail, never move (they are kept "aground" so the physics leaves them alone).
        boards = boards.replace(sailing=boards.sailing & present, aground=boards.aground | ~present)
        state = state0.replace(boards=boards, drop_kind=kind)
        sits = self.situations(state)
        state = state.replace(phi=self.potential(state, sits))
        return self.observe_all(sits, present), state

    # ------------------------------------------------------------------------------------------- step

    def step_env(self, key, state: State, intents):
        """One decision of every board (SPEC 7, 4.2, 5.5, 5.6, 8). Returns obs, state, reward, done, info."""
        n = self.n
        intents = jnp.asarray(intents, jnp.int32)
        w_r, _ = self.ref_wind(state, state.t)
        boards = jax.vmap(boardlib.apply_intent, in_axes=(0, 0, None))(state.boards, intents, w_r)
        state = state.replace(boards=boards)
        faults = jnp.zeros(N_MAX, jnp.int32)
        row_hits = jnp.zeros(N_MAX, jnp.int32)
        was_aground = state.boards.aground
        keys = jax.random.split(key, SUBSTEPS)
        for i in range(SUBSTEPS):
            state, f, r = self.substep(keys[i], state)
            faults, row_hits = faults + f, row_hits + r
        newly_aground = state.boards.aground & ~was_aground & state.present

        # The score at the first moment t >= 30 s (SPEC 5.7)
        t = state.t
        at_score = (t >= n["score.at_s"] - 1e-4) & jnp.isnan(state.score)
        score_now = ruleslib.score_m(state.course, state.boards.started, state.boards.p)
        state = state.replace(score=jnp.where(at_score, score_now, state.score))

        sits = self.situations(state)
        done = t >= self.cfg.t_end_s - 1e-4
        phi_new = self.potential(state, sits)
        v_ref = jax.vmap(obslib.v_ref)(sits)
        last = at_score  # the decision at +30 s ends training 1's episode (with t_end_s 30)
        terminal = jnp.where(last, score_now / (v_ref * 30.0), 0.0)
        shaping = self.cfg.c_shape * (GAMMA * jnp.where(last, 0.0, phi_new) - state.phi)
        shaping = jnp.where(t > n["score.at_s"] + 1e-4, 0.0, shaping)  # after +30 s (only when t_end_s > 30): nothing
        costs = 2.0 * faults + 0.5 * row_hits + 1.0 * newly_aground   # SPEC 8.1: contacts after the gun, aground
        reward = shaping - costs + terminal
        reward = jnp.where(state.present, reward, 0.0)
        state = state.replace(phi=phi_new)
        b = state.boards
        info = {"started": b.started, "ocs": b.ocs, "start_t": b.start_t, "start_v": b.start_v, "score": state.score,
                "penalties": b.penalties, "aground": b.aground & state.present, "falls": state.falls,
                "present": state.present, "t": t, "costs": jnp.where(state.present, costs, 0.0),
                "terminal": jnp.where(state.present, terminal, 0.0)}
        return self.observe_all(sits, state.present), state, reward.astype(jnp.float32), done, info

    def step(self, key, state: State, intents):
        """step_env, and a fresh race when the episode ends (gymnax convention)."""
        k_step, k_reset = jax.random.split(key)
        obs, state, reward, done, info = self.step_env(k_step, state, intents)
        obs_re, state_re = self.reset(k_reset)
        state = jax.tree.map(lambda a, b: jnp.where(done, a, b), state_re, state)
        obs = jnp.where(done, obs_re, obs)
        return obs, state, reward, done, info

    def substep(self, key, state: State):
        """One 0.1 s sub-step of the fleet: winds and shadows, every board's physics, the start's rules, the judge, the
        shore. Returns (state, faults (N,), right-of-way breaches (N,))."""
        n = self.n
        t0 = state.t
        t1 = t0 + DT / SUBSTEPS
        b = state.boards
        w_r, s_r = self.ref_wind(state, t0)
        w_l, s_l = self.local_wind(state, t0, b.p)
        casting = b.sailing & state.present
        deficits = ruleslib.shadow_deficits(b.p, b.p, b.h, b.v, casting, w_r, s_r, n)
        deficits = jnp.where(jnp.eye(N_MAX, dtype=bool), 0.0, deficits)
        s_eff = s_l * ruleslib.shadow_factor(deficits, n)
        k1, k2 = jax.random.split(key)
        u_fall, u_off = jax.random.uniform(k1, (N_MAX,)), jax.random.uniform(k2, (N_MAX,))
        new = jax.vmap(boardlib.substep, in_axes=(0, 0, None, 0, 0, 0, 0, None))(
            state.bc, b, w_r, w_l, s_eff, u_fall, u_off, self.knot)
        fell = b.sailing & ~new.sailing & ~new.aground & state.present
        # The start's rules on each move
        started, ocs, start_t, start_v = jax.vmap(ruleslib.start_move, in_axes=(None, 0, 0, 0, 0, 0, 0, None, None, 0))(
            state.course, new.started, new.ocs, new.start_t, new.start_v, b.p, new.p, t0, t1, new.v)
        new = new.replace(started=started & state.present, ocs=ocs & state.present, start_t=start_t, start_v=start_v)
        # The judge: penalties only after the gun
        judge_tack = tack_of(twa(w_r, new.h))
        sailing = new.sailing & state.present
        breach = ruleslib.judge_substep(b.p, new.p, new.h, judge_tack, sailing, t1 > 0.0, DT / SUBSTEPS,
                                        state.course.w0_deg, n)
        penalised, row_hit, last_pair_t, last_board_t = ruleslib.apply_breaches(
            breach, t1, state.last_pair_t, new.last_breach_t, n)
        new = new.replace(penalties=new.penalties + penalised, last_breach_t=last_board_t)
        # The shore: a board on land stops for the rest of the episode (SPEC 5.6)
        land = courselib.on_land(state.course, new.p, n["shore.room_m"]) & state.present & ~new.aground
        new = new.replace(aground=new.aground | land, sailing=new.sailing & ~land, v=jnp.where(land, 0.0, new.v),
                          gybing=new.gybing & ~land, planing=new.planing & ~land)
        state = state.replace(boards=new, n_sub=state.n_sub + 1, last_pair_t=last_pair_t,
                              falls=state.falls + fell.astype(jnp.int32))
        return state, penalised.astype(jnp.int32), row_hit.astype(jnp.int32)

    # ------------------------------------------------------------------------------------------- inputs and reward

    def situations(self, state: State):
        """Every board's situation record (obs.py's docstring), batched over the fleet."""
        n = self.n
        t = state.t
        b, c, bc = state.boards, state.course, state.bc
        w_r, s_r = self.ref_wind(state, t)
        w_l, s_l = self.local_wind(state, t, b.p)
        _, s_ahead = self.local_wind(state, t, b.p + 150.0 * dir_of(w_r))
        idx = jnp.arange(N_MAX)
        judge_tack = tack_of(twa(w_r, b.h))
        may = jax.vmap(boardlib.may_gybe)(b) & state.present

        def one(i):
            sit = {
                "t_s": t,
                "self": {"p": b.p[i], "heading_deg": b.h[i], "speed_ms": b.v[i], "planing": b.planing[i],
                         "sailing": b.sailing[i], "in_manoeuvre": b.gybing[i], "since_manoeuvre_s": b.since_man_s[i],
                         "started": b.started[i], "ocs": b.ocs[i], "penalties": b.penalties[i], "tack": judge_tack[i]},
                "driver": {"wanted_off_deg": b.wanted_off[i], "gybe_pending": b.pending[i] & ~b.gybing[i],
                           "holding": b.holding[i], "may_gybe": may[i]},
                "wind_ref": {"from_deg": w_r, "speed_ms": s_r},
                "wind_here": {"from_deg": w_l[i], "speed_ms": s_l[i]},
                "wind_ahead_speed_ms": s_ahead[i],
                "course_axis_deg": c.w0_deg,
                "line": {"boat": c.boat, "pin": c.pin, "in_dir": c.in_dir},
                "marks": c.marks, "mark_sides": c.sides, "n_marks": c.n_marks, "next_mark": jnp.int32(0),
                "finish": c.finish,
                "others": {"p": b.p, "heading_deg": b.h, "speed_ms": b.v, "sailing": b.sailing, "tack": judge_tack,
                           # (the game's convention: -1 for a board that has not started yet)
                           "next_mark": jnp.where(b.started, 0, -1).astype(jnp.int32),
                           "present": state.present & (idx != i)},
                "card": {"twa_grid": bc.twa_grid[i], "polar_fast5": bc.polar_fast5[i], "k_v": bc.k_v[i],
                         "delta_deg": bc.delta_deg[i], "gybe_cost_s": bc.gybe_cost_s[i], "t90_s": bc.t90_s[i],
                         "gybe_radius_m": bc.gybe_radius_m[i], "gybe_fall_share": bc.gybe_fall_share[i],
                         "replane_s": bc.replane_s[i], "gybe_duration_s": bc.gybe_duration_s[i]},
                "shore": {"lake": c.lake, "ahead_m": 0.0, "left_m": 0.0, "right_m": 0.0},
            }
            look = 30.0 * obslib.v_ref(sit)
            sit["shore"] = {"lake": c.lake,
                            "ahead_m": courselib.water_ahead(c, b.p[i], b.h[i], look, n["shore.step_m"]),
                            "left_m": courselib.water_ahead(c, b.p[i], b.h[i] - 90.0, look, n["shore.step_m"]),
                            "right_m": courselib.water_ahead(c, b.p[i], b.h[i] + 90.0, look, n["shore.step_m"])}
            return sit

        return jax.vmap(one)(idx)

    def observe_all(self, sits, present):
        """The 89 inputs of every board (zeros for absent boards)."""
        obs = jax.vmap(lambda s: obslib.observe(s, self.n))(sits)
        return jnp.where(present[:, None], obs, 0.0)

    def potential(self, state: State, sits):
        """Phi of SPEC 8.2 for every board (0 for absent boards)."""
        t = state.t
        vr = jax.vmap(obslib.v_ref)(sits)
        t_line = jax.vmap(obslib.t_line_s)(sits, vr)
        m1 = state.course.marks[0]
        o = courselib.line_middle(state.course)
        gained = jnp.linalg.norm(m1 - o) - jnp.linalg.norm(m1[None, :] - state.boards.p, axis=-1)
        started = (gained / (vr * 30.0)) + (30.0 - t) / 30.0
        not_started = (30.0 - jnp.maximum(t + t_line, 0.0)) / 30.0
        phi = jnp.where(state.boards.started, started, not_started)
        return jnp.where(state.present, phi, 0.0)


__all__ = ["SlalomStartEnv", "DrawConfig", "SUITE_LIKE", "State", "N_MAX", "GAMMA", "CARD_RANGE"]
