"""A random brain for the parity tests (SPEC.md 12.3): a `windsurfing-brain-2` file in the exporter's layout (SPEC 10.1),
with two hidden layers of 64 like the real actor and random weights, so that it picks different intents in different
situations. parity_inputs.py, parity_network.py and parity_behaviour.py all use it.

The file is written here in a few lines, in the layout `sail_env.windsurf.export_brain` writes (one row of weights per
neuron, `w[o][i]` = the kernel transposed, 9 significant digits, the note first). The Godot loader (BrainLoader) is the
check that the layout is right: it refuses a file that is not.

    python -I tools/parity/parity_brain.py <out.json> [seed]
"""

import json
import sys
from pathlib import Path

import numpy as np

from sail_env.windsurf import SPEC_VERSION
from sail_env.windsurf.board import ACTION_NAMES
from sail_env.windsurf.obs import OBS_DIM, OBS_NAMES

FORMAT = "windsurfing-brain-2"


def _number(x) -> float:
    """A float32 as a number with 9 significant digits (it reads back as the same float32)."""
    return float("%.9g" % float(np.float32(x)))


def random_brain(seed=0, hidden=64, depth=2, part="race") -> dict:
    """A brain dict with `depth` hidden tanh layers of `hidden` neurons: weights ~ N(0, 1/n_in), biases ~ N(0, 0.5)."""
    rng = np.random.default_rng(seed)
    sizes = [OBS_DIM] + [hidden] * depth + [len(ACTION_NAMES)]
    layers = []
    for n, (n_in, n_out) in enumerate(zip(sizes[:-1], sizes[1:])):
        kernel = (rng.standard_normal((n_in, n_out)) / np.sqrt(n_in)).astype(np.float32)   # inputs x outputs, as flax
        bias = (0.5 * rng.standard_normal(n_out)).astype(np.float32)
        last = n == len(sizes) - 2
        layers.append({"act": "linear" if last else "tanh", "b": [_number(v) for v in bias],
                       "w": [[_number(v) for v in row] for row in kernel.T]})
    meta = {
        "actions": "intent", "spec": SPEC_VERSION, "part": part, "after_start": "rule:allrounder",
        "decision_ticks": 30, "manoeuvre_gap_s": 6.0, "hold_speed_ms": 3.0, "persona_inputs": False,
        "pressure_inputs": False, "gamma": 0.998, "hidden": hidden, "run": "parity test (random weights)",
        "seed": seed, "trainer": "none: random weights for the parity tests",
    }
    return {"format": FORMAT, "meta": meta, "action_names": list(ACTION_NAMES), "obs_names": list(OBS_NAMES),
            "obs_scale": [1.0] * OBS_DIM, "layers": layers}


def save_brain(brain: dict, path) -> None:
    """Written the way the exporter writes it: the note and the names first, then one line per neuron."""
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


def forward(brain: dict, obs) -> np.ndarray:
    """The brain's outputs for inputs obs (89,) or (B, 89) in float64: obs / obs_scale, then each layer w x + b, tanh or not
    (the same arithmetic as the exporter's `forward()` and the game's NeuralNet)."""
    x = np.asarray(obs, np.float64) / np.asarray(brain["obs_scale"], np.float64)
    for layer in brain["layers"]:
        x = x @ np.asarray(layer["w"], np.float64).T + np.asarray(layer["b"], np.float64)
        if layer["act"] == "tanh":
            x = np.tanh(x)
    return x


def main(argv) -> None:
    seed = int(argv[2]) if len(argv) > 2 else 0
    brain = random_brain(seed)
    save_brain(brain, argv[1])
    print("wrote", argv[1], [len(layer["b"]) for layer in brain["layers"]])


if __name__ == "__main__":
    main(sys.argv)
