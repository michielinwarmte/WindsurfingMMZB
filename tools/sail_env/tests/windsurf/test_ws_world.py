"""SPEC.md 12.1, items 5 to 8: the start's rules, the score and the reward, the 89 inputs, random starts. Also the
course's geometry, the shore lookout and the wind shadow."""

import math

import jax
import jax.numpy as jnp
import numpy as np
import pytest

from sail_env.windsurf import course as courselib
from sail_env.windsurf import obs as obslib
from sail_env.windsurf import rules as ruleslib
from sail_env.windsurf.geo import dir_of
from sail_env.windsurf.start_env import GAMMA, N_MAX, DrawConfig, SlalomStartEnv

from ws_helpers import NUMBERS, simple_course

C = simple_course()  # W0 = 0, line on the north axis from (0, -50) to (0, 50), course side east: over(p) = p.e


def move(p0, p1, t0, t1, started=False, ocs=False, v1=10.0):
    out = ruleslib.start_move(C, jnp.bool_(started), jnp.bool_(ocs), jnp.float32(jnp.nan), jnp.float32(0.0),
                              jnp.array(p0, jnp.float32), jnp.array(p1, jnp.float32), t0, t1, v1)
    return [x.item() if hasattr(x, "item") else x for x in out]


# ------------------------------------------------------------------------------------------------ 5. the start's rules

def test_over_at_the_gun_is_ocs_and_clears_only_behind_the_line():
    started, ocs, _, _ = move([-1.0, 0.0], [1.0, 0.0], -0.05, 0.05)   # over at the gun (the move's middle)
    assert ocs and not started
    started, ocs, _, _ = move([5.0, 0.0], [3.0, 0.0], 1.0, 1.1, ocs=True)   # still over
    assert ocs and not started
    started, ocs, _, _ = move([3.0, 0.0], [-1.0, 0.0], 1.1, 1.2, ocs=True)  # back behind: cleared, not started
    assert not ocs and not started
    started, ocs, t_s, _ = move([-1.0, 0.0], [1.0, 0.0], 1.2, 1.3)          # then it starts
    assert started and not ocs and t_s == pytest.approx(1.25)


def test_a_crossing_before_the_gun_or_beyond_the_ends_is_no_start():
    started, ocs, _, _ = move([-1.0, 0.0], [1.0, 0.0], -2.0, -1.9)
    assert not started and ocs                          # over now, before the gun
    started, ocs, _, _ = move([1.0, 0.0], [-1.0, 0.0], -1.9, -1.8, ocs=True)
    assert not started and not ocs                      # back before the gun
    started, ocs, _, _ = move([-1.0, 60.0], [1.0, 60.0], 3.0, 3.1)
    assert not started and not ocs                      # beyond the boat end


def test_the_start_time_is_interpolated():
    started, ocs, t_s, v_s = move([-2.0, 10.0], [2.0, 10.0], 1.0, 1.1, v1=12.5)
    assert started and not ocs
    assert t_s == pytest.approx(1.05) and v_s == pytest.approx(12.5)


# ------------------------------------------------------------------------------------------------ 6. the score and the reward

def test_score_m_on_hand_made_boards():
    m1 = np.asarray(C.marks[0])
    middle = np.zeros(2)
    p = np.array([200.0, -30.0])
    expected = np.linalg.norm(m1 - middle) - np.linalg.norm(m1 - p)
    assert float(ruleslib.score_m(C, jnp.bool_(True), jnp.asarray(p))) == pytest.approx(expected, rel=1e-5)
    assert float(ruleslib.score_m(C, jnp.bool_(False), jnp.array([-40.0, 0.0]))) == pytest.approx(-40.0)
    assert float(ruleslib.score_m(C, jnp.bool_(False), jnp.array([25.0, 0.0]))) == pytest.approx(-25.0)  # over, not back


@pytest.fixture(scope="module")
def env():
    return SlalomStartEnv(DrawConfig(full_countdown_share=0.0))


def test_reward_telescopes_to_the_score(env):
    """Over one episode sum_k gamma^k r_k = -Phi(s_0) + gamma^(K-1) x score / (v_ref x 30) - the discounted contact and
    shore costs (SPEC 8.1, 8.2): the shaping changes no best policy."""
    reset, step = jax.jit(env.reset), jax.jit(env.step_env)
    for seed in range(3):
        obs, s = reset(jax.random.PRNGKey(100 + seed))
        phi0 = np.asarray(s.phi)
        key = jax.random.PRNGKey(seed)
        total, costs, k = np.zeros(N_MAX), np.zeros(N_MAX), 0
        while True:
            key, k1, k2 = jax.random.split(key, 3)
            intents = jax.random.randint(k1, (N_MAX,), 0, 8)
            obs, s, r, done, info = step(k2, s, intents)
            total += (GAMMA ** k) * np.asarray(r)
            costs += (GAMMA ** k) * np.asarray(info["costs"])
            k += 1
            if bool(done):
                break
        sits = env.situations(s)
        vr = np.asarray(jax.vmap(obslib.v_ref)(sits))
        score = np.asarray(s.score)
        present = np.asarray(s.present)
        expected = -phi0 + GAMMA ** (k - 1) * score / (vr * 30.0) - costs
        assert np.abs(total - expected)[present].max() < 1e-3
        assert np.isfinite(score[present]).all()
        assert float(info["terminal"][present] @ np.ones(present.sum())) == pytest.approx(
            float((score / (vr * 30.0))[present].sum()), rel=1e-4)


# ------------------------------------------------------------------------------------------------ 7. the 89 inputs

def test_names():
    assert len(obslib.OBS_NAMES) == 89 and len(set(obslib.OBS_NAMES)) == 89
    assert obslib.OBS_NAMES[:3] == ("speed_share", "twa_sin", "twa_cos")
    assert obslib.OBS_NAMES[30:38] == tuple("nb1_" + x for x in ("present", "forward", "right", "heading_sin",
                                                                  "heading_cos", "speed_share", "right_of_way", "shadows_me"))
    assert obslib.OBS_NAMES[70] == "persona_nerve" and obslib.OBS_NAMES[88] == "may_gybe"
    # The file the game's test reads (SPEC 12.2) is up to date: `python -I -m sail_env.windsurf.obs` writes it.
    import json
    from pathlib import Path
    names = json.loads((Path(obslib.__file__).parent / "obs_names.json").read_text(encoding="utf-8"))
    assert tuple(names["obs_names"]) == obslib.OBS_NAMES and names["spec"] == "slalom-spec-1"
    assert len(names["action_names"]) == 8


def test_inputs_finite_and_inside_their_clips(env):
    """10,000 or more board states from random races and random intents: every number finite and inside its clip; the
    n/a values (absent boards all zeros, the line's inputs 0 after the start, persona and pressure 0)."""
    reset = jax.jit(jax.vmap(env.reset))
    step = jax.jit(jax.vmap(env.step))
    n_races = 64
    obs, s = reset(jax.random.split(jax.random.PRNGKey(7), n_races))
    key = jax.random.PRNGKey(8)
    seen = 0
    lo = np.array([obslib.OBS_CLIP.get(n, (-np.inf, np.inf))[0] for n in obslib.OBS_NAMES])
    hi = np.array([obslib.OBS_CLIP.get(n, (-np.inf, np.inf))[1] for n in obslib.OBS_NAMES])
    lo[obslib.OBS_NAMES.index("dirty_air")] = 0.5
    for _ in range(60):
        key, k1, k2 = jax.random.split(key, 3)
        intents = jax.random.randint(k1, (n_races, N_MAX), 0, 8)
        obs, s, r, done, info = step(jax.random.split(k2, n_races), s, intents)
        o = np.asarray(obs)
        present = np.asarray(s.present)
        assert np.isfinite(o).all() and np.isfinite(np.asarray(r)).all()
        live = o[present]
        assert (live >= lo - 1e-5).all() and (live <= hi + 1e-5).all()
        assert (o[~present] == 0.0).all()
        assert (live[:, 70:77] == 0.0).all() and (live[:, 85] == 0.0).all()
        started = live[:, obslib.OBS_NAMES.index("started")] > 0.5
        assert (live[started][:, 7:11] == 0.0).all()
        seen += int(present.sum())
    assert seen >= 10_000


def test_neighbour_inputs_hand_made():
    """Board 0 heading north at (0, 0); board 1 20 m ahead and 10 m to the right; board 2 absent."""
    sit = _hand_situation()
    o = np.asarray(obslib.observe(sit, NUMBERS))
    vr = float(obslib.v_ref(sit))
    nb = o[30:38]
    assert nb[0] == 1.0
    assert nb[1] == pytest.approx(20.0 / vr / 10.0, rel=1e-5) and nb[2] == pytest.approx(10.0 / vr / 10.0, rel=1e-5)
    assert nb[3] == pytest.approx(math.sin(math.radians(90.0)), abs=1e-6)   # it heads east: 90 deg to the right
    assert (o[38:70] == 0.0).all()                                           # fewer than 2 others: zeros


def test_rule_18_in_the_right_of_way_input():
    """Overlapped on the same tack within 15 m of mark 1 that both sail to: the board further from it keeps clear (the
    game's TacticsObservation.must_keep_clear()); before the other has started (next_mark -1), rule 11 instead."""
    sit = _hand_situation()
    mark = jnp.array([0.0, 30.0])
    sit["marks"] = sit["marks"].at[0].set(mark)
    sit["self"].update({"p": jnp.array([0.0, 20.0]), "heading_deg": 0.0, "started": True, "tack": 1.0})
    # the other: 2 m to windward (west, the wind from 270) and 2 m ahead (overlapped: less than the 2.4 m hull), so
    # nearer the mark; same heading and tack
    sit["others"] = {**sit["others"], "p": jnp.array([[-2.0, 22.0], [0.0, 0.0]]), "heading_deg": jnp.array([0.0, 0.0]),
                     "tack": jnp.array([1.0, 1.0]), "next_mark": jnp.array([0, -1], jnp.int32)}
    o = np.asarray(obslib.observe(sit, NUMBERS))
    assert o[36] == 1.0                      # further from the mark: it keeps clear (rule 18), though to leeward
    sit["others"]["next_mark"] = jnp.array([-1, -1], jnp.int32)
    o = np.asarray(obslib.observe(sit, NUMBERS))
    assert o[36] == 0.0                      # the other not started: rule 11, the leeward board has right of way


def _hand_situation():
    m = jnp.zeros((6, 2)).at[0].set(jnp.array([300.0, -50.0]))
    card = {"twa_grid": jnp.asarray([40.0, 45, 50, 60, 70, 80, 90, 100, 105, 110, 115, 120, 125, 130, 135, 140, 150, 165]),
            "polar_fast5": jnp.full((5, 18), 10.0), "k_v": 1.0, "delta_deg": 0.0, "gybe_cost_s": 6.0, "t90_s": 7.0,
            "gybe_radius_m": 25.0, "gybe_fall_share": 0.0, "replane_s": 2.0, "gybe_duration_s": 6.0}
    return {
        "t_s": jnp.float32(-30.0),
        "self": {"p": jnp.zeros(2), "heading_deg": 0.0, "speed_ms": 5.0, "planing": False, "sailing": True,
                 "in_manoeuvre": False, "since_manoeuvre_s": 60.0, "started": False, "ocs": False, "penalties": 0,
                 "tack": -1.0},
        "driver": {"wanted_off_deg": 90.0, "gybe_pending": False, "holding": False, "may_gybe": True},
        "wind_ref": {"from_deg": 270.0, "speed_ms": 9.0}, "wind_here": {"from_deg": 270.0, "speed_ms": 9.0},
        "wind_ahead_speed_ms": 9.0, "course_axis_deg": 270.0,
        "line": {"boat": jnp.array([-60.0, 0.0]), "pin": jnp.array([-100.0, 0.0]), "in_dir": jnp.array([0.0, 1.0])},
        "marks": m, "mark_sides": jnp.zeros(6).at[0].set(1.0), "n_marks": jnp.int32(3), "next_mark": jnp.int32(0),
        "finish": jnp.array([[0.0, 900.0], [35.0, 900.0]]),
        "others": {"p": jnp.array([[10.0, 20.0], [0.0, 0.0]]), "heading_deg": jnp.array([90.0, 0.0]),
                   "speed_ms": jnp.array([8.0, 0.0]), "sailing": jnp.array([True, True]), "tack": jnp.array([1.0, 1.0]),
                   "next_mark": jnp.zeros(2, jnp.int32), "present": jnp.array([True, False])},
        "shore": {"lake": False, "ahead_m": 0.0, "left_m": 0.0, "right_m": 0.0},
        "card": card,
    }


# ------------------------------------------------------------------------------------------------ the course and the shore

def test_slalom_slot_is_35_m_upwind_of_the_boat():
    # Share 0 wants its crossing 100 m down a 100 m line: 6 m beyond the inset end, so it waits 6 m further up its reach
    # (RaceCourses.slalom_slot(): "on a line shorter than the row needs, the far spots further up their reach").
    for share, extra in ((0.0, 6.0), (0.5, 0.0), (1.0, 0.0)):
        slot = courselib.slalom_slot(C, jnp.float32(share), NUMBERS)
        up = float(jnp.dot(slot - C.boat, dir_of(0.0)))
        assert up == pytest.approx(NUMBERS["slalom.wait_upwind_m"] + extra, abs=1e-3)
        assert float(courselib.over_line(C, slot)) < 0.0      # behind the line


def test_water_ahead_matches_the_lookouts_loop():
    c = simple_course(lake=True)  # one edge: open water where e <= 200
    rng = np.random.default_rng(0)
    for _ in range(200):
        p = rng.uniform(-300, 260, 2)
        b = rng.uniform(0, 360)
        look = rng.uniform(50, 500)
        d, want = 10.0, look
        while d <= look:  # ShoreLookout.water_ahead_m()
            q = p + d * np.array([math.sin(math.radians(b)), math.cos(math.radians(b))])
            if q[0] > 200.0:
                want = d - 10.0
                break
            d += 10.0
        got = float(courselib.water_ahead(c, jnp.asarray(p, jnp.float32), b, look))
        assert got == pytest.approx(want, abs=1e-3), (p, b, look)


def test_shadow_cone():
    """A board sailing north at 10 m/s in a 9 m/s easterly: its shadow lies along its apparent wind."""
    n = NUMBERS
    air = 9.0 * np.asarray(dir_of(270.0))
    app = air - 10.0 * np.asarray(dir_of(0.0))
    axis = math.degrees(math.atan2(app[0], app[1]))
    behind = 5.0 * np.array([math.sin(math.radians(axis)), math.cos(math.radians(axis))])
    d = ruleslib.shadow_deficits(jnp.asarray(behind[None], jnp.float32), jnp.zeros((1, 2)), jnp.array([0.0]),
                                 jnp.array([10.0]), jnp.array([True]), 90.0, 9.0, n)
    assert 0.0 < float(d[0, 0]) <= n["shadow.deficit"]
    upwind = ruleslib.shadow_deficits(jnp.asarray(-behind[None], jnp.float32), jnp.zeros((1, 2)), jnp.array([0.0]),
                                      jnp.array([10.0]), jnp.array([True]), 90.0, 9.0, n)
    assert float(upwind[0, 0]) == 0.0


def test_keep_clear_rules():
    n = NUMBERS
    p = jnp.array([[0.0, 0.0], [5.0, 0.0]])
    # rule 10: board 0 on port (tack -1), board 1 starboard
    k = ruleslib.keep_clear_matrix(p, jnp.array([0.0, 0.0]), jnp.array([-1.0, 1.0]), 0.0, n)
    assert bool(k[0, 1]) and not bool(k[1, 0])
    # rule 11: same tack, overlapped side by side across a northerly; board 1 (n = 5) is to windward
    p = jnp.array([[0.0, 0.0], [0.0, 5.0]])
    k = ruleslib.keep_clear_matrix(p, jnp.array([90.0, 90.0]), jnp.array([-1.0, -1.0]), 0.0, n)
    assert bool(k[1, 0]) and not bool(k[0, 1])
    # rule 12: same tack, board 0 clear astern of board 1 (both heading east)
    p = jnp.array([[0.0, 0.0], [10.0, 0.0]])
    k = ruleslib.keep_clear_matrix(p, jnp.array([90.0, 90.0]), jnp.array([-1.0, -1.0]), 0.0, n)
    assert bool(k[0, 1]) and not bool(k[1, 0])


# ------------------------------------------------------------------------------------------------ 8. random starts

def test_random_agent_sails_starts_without_an_error(env):
    """A short version of the 10,000 (random_starts.py): 128 races to the end."""
    from sail_env.windsurf.random_starts import run
    result = run(n_races=128, batch=64, seed=11, verbose=False)
    assert result["errors"] == 0 and result["races"] == 128 and result["done"] == 128


def test_rule_sailor_sails_suite_like_starts():
    """The rule sailor (SPEC 11) sails three suite-like races to the end; most of its boards start."""
    from sail_env.windsurf.check_rule_sailor import run, summary
    rows = run(races=3, seed=5, batch=3, verbose=False)
    assert len(rows) == 9
    assert all(np.isfinite(r["score_m"]) for r in rows)
    assert summary(rows)["on time %"] >= 50.0
