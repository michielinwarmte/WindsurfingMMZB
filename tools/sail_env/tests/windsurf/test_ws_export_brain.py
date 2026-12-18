"""SPEC.md 10.1 and 12: the exporter writes a `windsurfing-brain-2` file that the game can read.

The brain file is exported from a flax actor, read back, and gives the same 8 outputs as the actor on random inputs. The
names and their order are the fork's own (and the same as `obs_names.json`, which the game's test reads).
"""

import json

import jax
import jax.numpy as jnp
import numpy as np
import pytest
from flax import serialization

from sail_env.train.ppo import Actor
from sail_env.windsurf import SPEC_VERSION, export_brain
from sail_env.windsurf.board import ACTION_NAMES
from sail_env.windsurf.obs import OBS_DIM, OBS_NAMES


def make_actor(seed=0, hidden=64):
    """A flax actor as PPO makes it, with its last layer scaled up so the outputs are of a trained network's size."""
    actor = Actor(len(ACTION_NAMES), hidden)
    params = actor.init(jax.random.PRNGKey(seed), jnp.zeros((OBS_DIM,)))
    last = params["params"]["Dense_2"]
    params["params"]["Dense_2"] = {"kernel": last["kernel"] * 100.0, "bias": last["bias"] + 0.25}
    return actor, params


def test_round_trip_gives_the_same_outputs_as_the_actor(tmp_path):
    actor, params = make_actor()
    path = tmp_path / "brain.json"
    export_brain.export_actor(params, path, export_brain.make_meta(run="test"))
    brain = export_brain.load_brain(path)  # read back from the file, not from memory
    rng = np.random.default_rng(1)
    obs = rng.uniform(-1.0, 2.0, size=(100, OBS_DIM)).astype(np.float32)
    expected = np.asarray(actor.apply(params, jnp.asarray(obs)))
    got = export_brain.forward(brain, obs)
    assert np.abs(expected).max() > 0.01  # not a test of an all-zero network
    np.testing.assert_allclose(got, expected, atol=1e-5, rtol=1e-5)
    assert (got.argmax(-1) == expected.argmax(-1)).all()  # the game plays the highest output


def test_the_file_follows_spec_10_1(tmp_path):
    _, params = make_actor()
    path = tmp_path / "brain.json"
    export_brain.export_actor(params, path, export_brain.make_meta(part="start", run="r1", seed=2, steps=123))
    brain = json.loads(path.read_text(encoding="utf-8"))
    assert brain["format"] == "windsurfing-brain-2"
    assert brain["action_names"] == list(ACTION_NAMES) and len(ACTION_NAMES) == 8
    assert brain["obs_names"] == list(OBS_NAMES) and len(OBS_NAMES) == 89
    assert brain["obs_scale"] == [1.0] * 89
    meta = brain["meta"]
    assert meta["actions"] == "intent" and meta["spec"] == SPEC_VERSION and meta["part"] == "start"
    assert meta["after_start"] == "rule:allrounder" and meta["decision_ticks"] == 30
    assert meta["manoeuvre_gap_s"] == 6.0 and meta["hold_speed_ms"] == 3.0 and meta["gamma"] == 0.998
    assert meta["run"] == "r1" and meta["seed"] == 2 and meta["steps"] == 123
    assert len(meta["card"]["sha256"]) == 64 and "wind_kt" in meta["card_range"]
    acts = [layer["act"] for layer in brain["layers"]]
    assert acts == ["tanh", "tanh", "linear"]
    # w is one row per neuron: (neurons, inputs)
    assert [(len(l["w"]), len(l["w"][0]), len(l["b"])) for l in brain["layers"]] == [(64, 89, 64), (64, 64, 64), (8, 64, 8)]


def test_w_is_the_transposed_kernel(tmp_path):
    _, params = make_actor()
    brain = export_brain.brain_dict(params, export_brain.make_meta())
    kernel = np.asarray(params["params"]["Dense_0"]["kernel"])  # (89, 64): inputs x neurons
    w = np.asarray(brain["layers"][0]["w"])                      # (64, 89): neurons x inputs
    np.testing.assert_allclose(w, kernel.T, rtol=1e-7)
    assert w[5][17] == pytest.approx(float(kernel[17][5]), rel=1e-7)


def test_the_names_are_the_ones_the_game_test_reads(tmp_path):
    """obs_names.json is what the game's GUT test compares with TacticsObservation.names() (SPEC 12.2)."""
    from pathlib import Path

    import sail_env.windsurf as package

    names = json.loads((Path(package.__file__).parent / "obs_names.json").read_text(encoding="utf-8"))
    brain = export_brain.make_handmade_brain()
    assert brain["obs_names"] == names["obs_names"]
    assert brain["action_names"] == names["action_names"]
    assert brain["meta"]["spec"] == names["spec"]


def test_a_run_folder_with_several_seeds_exports_the_chosen_seed(tmp_path):
    actor, p0 = make_actor(0)
    _, p1 = make_actor(1)
    both = jax.tree.map(lambda a, b: np.stack([np.asarray(a), np.asarray(b)]), p0, p1)  # a leading seed axis
    (tmp_path / "params.msgpack").write_bytes(serialization.to_bytes({"actor": both, "critic": {}}))
    obs = np.random.default_rng(2).uniform(-1, 1, size=(5, OBS_DIM)).astype(np.float32)
    for seed, params in ((0, p0), (1, p1)):
        out = tmp_path / ("seed%d.json" % seed)
        export_brain.export_run(tmp_path, out, seed=seed)
        np.testing.assert_allclose(export_brain.forward(export_brain.load_brain(out), obs),
                                   np.asarray(actor.apply(params, jnp.asarray(obs))), atol=1e-5, rtol=1e-5)
    with pytest.raises(ValueError):
        export_brain.export_run(tmp_path, tmp_path / "x.json", seed=2)


def test_the_handmade_brain_is_deterministic_and_does_what_it_says():
    constant = export_brain.make_handmade_brain(intent=5)
    obs = np.random.default_rng(3).uniform(-1, 1, size=(10, OBS_DIM))
    out = export_brain.forward(constant, obs)
    assert (out.argmax(-1) == 5).all()
    again = export_brain.make_handmade_brain(intent=5)
    again["meta"]["date"] = constant["meta"]["date"]
    assert again == constant
    a = export_brain.make_handmade_brain(seed=7)
    b = export_brain.make_handmade_brain(seed=7)
    assert a["layers"] == b["layers"] and a["layers"] != export_brain.make_handmade_brain(seed=8)["layers"]
    assert len({int(i) for i in export_brain.forward(a, obs).argmax(-1)}) >= 1


def test_a_brain_with_wrong_sizes_is_not_written():
    actor = Actor(8, 16)
    params = actor.init(jax.random.PRNGKey(0), jnp.zeros((60,)))  # a start brain of the old 60 inputs
    with pytest.raises(ValueError):
        export_brain.brain_dict(params, export_brain.make_meta())
