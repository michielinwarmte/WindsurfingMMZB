"""Write a trained actor into the game's brain file, `windsurfing-brain-2` (SPEC.md section 10.1).

    python -I -m sail_env.windsurf.export_brain <run folder or params file> [--seed N] -o brain.json   (from tools/sail_env)
    python -I -m sail_env.windsurf.export_brain --random -o brain.json [--intent N] [--part start]       (a tiny hand-made brain)

What goes into the file (SPEC 10.1):

- `format` "windsurfing-brain-2" and a `meta` note: the action mode "intent", the spec version, which part the brain sails
  ("start": until +30 s, then it hands over to `after_start`, SPEC 10.3), the decision interval (30 ticks = 0.5 s), the
  gap between manoeuvres (6 s) and the hold-back speed (3 m/s), the board card it was trained against (file, sha256,
  physics commit), the range of boards and winds it was trained on, and which run and commit made it.
- `action_names` (the 8 intents) and `obs_names` (the 89 inputs), from the fork's own `board.ACTION_NAMES` and
  `obs.OBS_NAMES`; `obs_scale` (89 ones).
- `layers`: for each of the actor's three Dense layers the activation ("tanh", "tanh", "linear"), the biases `b` and the
  weights `w`, ONE ROW PER NEURON: `w[o][i]` is the weight from input `i` to neuron `o`. sail-env's flax kernels are
  (inputs x outputs), so `w` is the kernel transposed. Numbers are written with 9 significant digits (a float32 survives
  the round trip).

The Godot side (`Game/race/brain_loader.gd`, `neural_net.gd`) refuses a file whose names, order, version or sizes differ
from its own, so a mistake here shows at once and is never sailed.
"""

import argparse
import hashlib
import json
import subprocess
import sys
import time
from pathlib import Path

import numpy as np

from sail_env.windsurf import SPEC_VERSION
from sail_env.windsurf import card as cardlib
from sail_env.windsurf.board import ACTION_NAMES
from sail_env.windsurf.obs import OBS_DIM, OBS_NAMES
from sail_env.windsurf.start_env import CARD_RANGE, DrawConfig

FORMAT = "windsurfing-brain-2"
DECISION_TICKS = 30          # 0.5 s at the game's 60 Hz (SPEC 1.3)
MANOEUVRE_GAP_S = 6.0        # SPEC 7.3
HOLD_SPEED_MS = 3.0          # SPEC 7.1
AFTER_START = "rule:allrounder"   # SPEC 10.3
GAMMA = 0.998                # SPEC 8.3
REPO = Path(__file__).resolve().parents[4]


# ------------------------------------------------------------------------------------------------ the layers

def _number(x) -> float:
    """A float32 as a number with 9 significant digits (it reads back as the same float32)."""
    value = float(np.float32(x))
    if not np.isfinite(value):
        raise ValueError("a weight is not a finite number")
    return float("%.9g" % value)


def actor_dense_layers(actor_params) -> list:
    """The actor's Dense layers in order, as (kernel (in, out), bias (out,)) float32 arrays. `actor_params` is the flax
    variables dict {"params": {"Dense_0": {...}, ...}} (or its inner dict) of ONE actor (no seed axis)."""
    tree = actor_params["params"] if "params" in actor_params else actor_params
    names = sorted(tree, key=lambda name: int(name.split("_")[1]))
    layers = []
    for name in names:
        kernel = np.asarray(tree[name]["kernel"], np.float32)
        bias = np.asarray(tree[name]["bias"], np.float32)
        if kernel.ndim != 2:
            raise ValueError("%s's kernel has shape %s: pick one seed first (see pick_seed)" % (name, kernel.shape))
        layers.append((kernel, bias))
    return layers


def brain_layers(dense_layers) -> list:
    """The file's layers: tanh after every hidden layer, linear after the last; weights as one row per neuron."""
    layers = []
    for n, (kernel, bias) in enumerate(dense_layers):
        last = n == len(dense_layers) - 1
        layers.append({"act": "linear" if last else "tanh", "b": [_number(v) for v in bias],
                       "w": [[_number(v) for v in row] for row in kernel.T]})
    return layers


def pick_seed(tree, seed: int):
    """One seed's parameters out of a tree with a leading seed axis (as the PPO run saves them); a tree without the
    axis (kernels of two dimensions) is returned as it is."""
    first = np.asarray(tree["params"]["Dense_0"]["kernel"])
    if first.ndim == 2:
        return tree
    if not 0 <= seed < first.shape[0]:
        raise ValueError("seed %d is not in 0..%d" % (seed, first.shape[0] - 1))
    return _map_leaves(lambda x: np.asarray(x)[seed], tree)


def _map_leaves(fn, tree):
    return {k: _map_leaves(fn, v) if isinstance(v, dict) else fn(v) for k, v in tree.items()}


# ------------------------------------------------------------------------------------------------ the note

def _git(*args) -> str:
    try:
        out = subprocess.run(["git", *args], capture_output=True, text=True, cwd=REPO, timeout=20)
        return out.stdout.strip() if out.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        return ""


def make_meta(part="start", run="", seed=0, steps=0, config="", hidden=64, after_start=AFTER_START,
              draws: DrawConfig = DrawConfig(), extra=None) -> dict:
    """The brain's note (SPEC 10.1). `draws` gives the wind and sea ranges the brain was trained on."""
    card_path = cardlib.CARD_PATH
    card_json = json.loads(card_path.read_text(encoding="utf-8"))
    seas = sorted({name for name, _ in draws.open_seas + draws.lake_seas})
    card_range = {"speed": list(CARD_RANGE["speed"]), "angle_shift_deg": list(CARD_RANGE["angle_shift_deg"]),
                  "gybe_cost": list(CARD_RANGE["gybe_cost"]), "t90": list(CARD_RANGE["t90"]),
                  "radius": list(CARD_RANGE["radius"]), "fall_share": list(CARD_RANGE["fall_share"]),
                  "wind_kt": list(draws.wind_kt), "seas": seas}
    meta = {
        "actions": "intent", "spec": SPEC_VERSION, "part": part, "after_start": after_start,
        "decision_ticks": DECISION_TICKS, "manoeuvre_gap_s": MANOEUVRE_GAP_S, "hold_speed_ms": HOLD_SPEED_MS,
        "persona_inputs": False, "pressure_inputs": False,
        "card": {"file": "Game/config/board_card.json", "sha256": hashlib.sha256(card_path.read_bytes()).hexdigest(),
                 "physics_commit": card_json.get("physics_commit", "")},
        "card_range": card_range, "gamma": GAMMA, "hidden": hidden,
        "fork_commit": _git("rev-parse", "--short", "HEAD"), "run": run, "seed": seed, "config": config, "steps": steps,
        "trainer": "PPO in the sail-env fork (JAX)", "date": time.strftime("%Y-%m-%d %H:%M"),
        "physics_commit": card_json.get("physics_commit", ""),
    }
    meta.update(extra or {})
    return meta


# ------------------------------------------------------------------------------------------------ the file

def brain_dict(actor_params, meta: dict) -> dict:
    """The brain file's contents for one actor (flax variables, no seed axis)."""
    layers = brain_layers(actor_dense_layers(actor_params))
    check_shape(layers)
    return {"format": FORMAT, "meta": meta, "action_names": list(ACTION_NAMES), "obs_names": list(OBS_NAMES),
            "obs_scale": [1.0] * OBS_DIM, "layers": layers}


def check_shape(layers) -> None:
    """The Godot loader's size rules (SPEC 10.2): 89 numbers in, 8 out, each layer takes what the one before gives."""
    if len(layers[0]["w"][0]) != OBS_DIM:
        raise ValueError("the first layer takes %d numbers, not %d" % (len(layers[0]["w"][0]), OBS_DIM))
    if len(layers[-1]["b"]) != len(ACTION_NAMES):
        raise ValueError("the last layer gives %d numbers, not %d" % (len(layers[-1]["b"]), len(ACTION_NAMES)))
    for before, after in zip(layers[:-1], layers[1:]):
        if len(after["w"][0]) != len(before["b"]):
            raise ValueError("a layer does not take what the one before it gives")


def save_brain(brain: dict, path) -> None:
    """Written the way NeuralNet.save() and tools/train/export.py write it: the note and the names first, then one line
    per neuron, so that a person can open it and see what it is."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("{\n")
        for key in ["format", "meta", "action_names", "obs_names", "obs_scale"]:
            file.write("\t%s: %s,\n" % (json.dumps(key), json.dumps(brain[key])))
        file.write('\t"layers": [\n')
        for n, layer in enumerate(brain["layers"]):
            file.write('\t\t{"act": %s, "b": %s, "w": [\n' % (json.dumps(layer["act"]), json.dumps(layer["b"])))
            rows = layer["w"]
            for o, row in enumerate(rows):
                file.write("\t\t\t" + json.dumps(row) + ("," if o < len(rows) - 1 else "") + "\n")
            file.write("\t\t]}" + ("," if n < len(brain["layers"]) - 1 else "") + "\n")
        file.write("\t]\n}\n")


def load_brain(path) -> dict:
    return json.loads(Path(path).read_text(encoding="utf-8"))


def forward(brain: dict, obs) -> np.ndarray:
    """The brain's 8 outputs for inputs obs (89,) or (B, 89), as the game's NeuralNet computes them (obs / obs_scale,
    then each layer: w x + b, then tanh or nothing)."""
    x = np.asarray(obs, np.float64) / np.asarray(brain["obs_scale"], np.float64)
    for layer in brain["layers"]:
        x = x @ np.asarray(layer["w"], np.float64).T + np.asarray(layer["b"], np.float64)
        if layer["act"] == "tanh":
            x = np.tanh(x)
    return x


def export_actor(actor_params, path, meta: dict) -> dict:
    """Write one actor (no seed axis) to `path`; returns the brain dict."""
    brain = brain_dict(actor_params, meta)
    save_brain(brain, path)
    return brain


# ------------------------------------------------------------------------------------------------ a hand-made brain

def make_handmade_brain(intent=0, hidden=6, seed=None, part="race", run="hand-made for the tests") -> dict:
    """A tiny brain for the game's tests, the same every time.

    seed None: every weight 0 and the output bias 1 on `intent`, so it always picks that intent whatever it sees.
    seed given: small random weights from numpy's generator with that seed (the same numbers every time), so the outputs
    depend on the inputs; for a test that wants a brain that is not constant.
    """
    sizes = [OBS_DIM, hidden, len(ACTION_NAMES)]
    rng = np.random.default_rng(seed) if seed is not None else None
    dense = []
    for n_in, n_out in zip(sizes[:-1], sizes[1:]):
        kernel = np.zeros((n_in, n_out), np.float32) if rng is None else (0.3 * rng.standard_normal((n_in, n_out))).astype(np.float32)
        bias = np.zeros(n_out, np.float32)
        dense.append((kernel, bias))
    if rng is None:
        dense[-1][1][intent] = 1.0
    meta = make_meta(part=part, run=run, seed=-1 if seed is None else seed, hidden=hidden)
    layers = brain_layers(dense)
    check_shape(layers)
    return {"format": FORMAT, "meta": meta, "action_names": list(ACTION_NAMES), "obs_names": list(OBS_NAMES),
            "obs_scale": [1.0] * OBS_DIM, "layers": layers}


# ------------------------------------------------------------------------------------------------ from a run folder

def load_params_tree(path):
    """The saved parameters of a PPO run: a params file (params.msgpack, best.msgpack), or a run folder (best.msgpack
    if it has one, else params.msgpack). The tree is {"actor": ..., "critic": ...}, with a leading seed axis."""
    from flax import serialization

    path = Path(path)
    if path.is_dir():
        path = path / "best.msgpack" if (path / "best.msgpack").exists() else path / "params.msgpack"
    return serialization.msgpack_restore(path.read_bytes()), path


def export_run(source, out, seed=None, part="start", after_start=AFTER_START, run=None, steps=None) -> dict:
    """Export seed `seed` of a run folder or params file to `out`. Without `seed`: the run's best seed (best.json) or 0."""
    tree, path = load_params_tree(source)
    folder = path.parent
    info = {}
    if (folder / "best.json").exists():
        info = json.loads((folder / "best.json").read_text(encoding="utf-8"))
    if seed is None:
        seed = int(info.get("best_seed", 0))
    config = {}
    if (folder / "config.json").exists():
        config = json.loads((folder / "config.json").read_text(encoding="utf-8"))
    hidden = int(np.asarray(tree["actor"]["params"]["Dense_0"]["bias"]).shape[-1])
    meta = make_meta(part=part, after_start=after_start, run=run or folder.name, seed=seed,
                     steps=int(steps if steps is not None else info.get("steps", 0)), hidden=hidden,
                     config=config.get("command", ""))
    return export_actor(pick_seed(tree["actor"], seed), out, meta)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", nargs="?", help="a run folder or a params file (params.msgpack, best.msgpack)")
    ap.add_argument("-o", "--out", type=Path, required=True)
    ap.add_argument("--seed", type=int, help="which seed of the run (default: the run's best, else 0)")
    ap.add_argument("--part", default="start", choices=["start", "race"])
    ap.add_argument("--after-start", default=AFTER_START, help="who takes a start brain's board at +30 s")
    ap.add_argument("--random", action="store_true", help="a tiny hand-made brain with seeded random weights")
    ap.add_argument("--intent", type=int, help="with --random not given: a constant brain that always picks this intent")
    ap.add_argument("--rng-seed", type=int, default=0, help="the seed of --random's weights")
    a = ap.parse_args(argv)
    if a.random or a.intent is not None:
        brain = make_handmade_brain(intent=a.intent or 0, seed=a.rng_seed if a.random else None, part=a.part)
        save_brain(brain, a.out)
    elif a.source:
        brain = export_run(a.source, a.out, a.seed, a.part, a.after_start)
    else:
        ap.error("give a run folder or params file, or --random, or --intent")
    layers = brain["layers"]
    print("wrote %s: %s, %d inputs, layers %s, %d KB" % (
        a.out, brain["format"], len(layers[0]["w"][0]), [len(l["b"]) for l in layers], Path(a.out).stat().st_size / 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
