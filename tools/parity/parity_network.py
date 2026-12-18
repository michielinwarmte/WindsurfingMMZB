"""Parity test 2 (SPEC.md 12.3): one brain file, two readers. `make` writes a random brain (two hidden layers of 64, the
exporter's file layout) and 20 random inputs of 89 numbers; Game/dev/parity_network.gd runs them through the game's
`neural_net.gd` (through the strict BrainLoader) and writes the 8 outputs of each; `compare` runs the same inputs through
the Python reader (NumPy, float64, as the exporter's `forward()`) and through the fork's own network (flax, float32, with
the brain's weights put into the actor's Dense layers: the way the trainer's network computes), and prints the largest
difference of the 8 outputs. Within 1e-5 is green.

    python -I tools/parity/parity_network.py make <folder>
    (Godot: tools/godot.sh --headless --path Game -s res://dev/parity_network.gd -- --brain=<folder>/brain_net.json
            --inputs=<folder>/net_inputs.json --out=<folder>/net_game.json)
    python -I tools/parity/parity_network.py compare <folder>
"""

import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import parity_brain  # noqa: E402


def make(folder):
    os.makedirs(folder, exist_ok=True)
    brain = parity_brain.random_brain(seed=7, hidden=64, depth=2)
    parity_brain.save_brain(brain, os.path.join(folder, "brain_net.json"))
    rng = np.random.default_rng(11)
    inputs = rng.uniform(-2.0, 2.0, size=(20, 89)).astype(np.float32)
    with open(os.path.join(folder, "net_inputs.json"), "w", encoding="utf-8") as f:
        json.dump({"inputs": inputs.tolist()}, f)
    print("wrote the brain and 20 inputs to", folder)


def flax_forward(brain, inputs):
    """The brain's weights in the fork's own network (flax Dense layers, tanh, float32), as the trainer's actor computes."""
    import jax.numpy as jnp
    from flax import linen as nn

    class Actor(nn.Module):
        @nn.compact
        def __call__(self, x):
            for k, layer in enumerate(brain["layers"]):
                x = nn.Dense(len(layer["b"]))(x)
                if layer["act"] == "tanh":
                    x = jnp.tanh(x)
            return x

    params = {"params": {"Dense_%d" % k: {"kernel": jnp.asarray(np.asarray(l["w"], np.float32).T),
                                          "bias": jnp.asarray(np.asarray(l["b"], np.float32))}
                         for k, l in enumerate(brain["layers"])}}
    return np.asarray(Actor().apply(params, jnp.asarray(inputs, jnp.float32)))


def compare(folder):
    brain = json.load(open(os.path.join(folder, "brain_net.json"), encoding="utf-8"))
    inputs = np.asarray(json.load(open(os.path.join(folder, "net_inputs.json")))["inputs"], np.float32)
    game = np.asarray(json.load(open(os.path.join(folder, "net_game.json")))["outputs"], np.float64)
    numpy_out = parity_brain.forward(brain, inputs)
    flax_out = flax_forward(brain, inputs)
    d_np = np.abs(game - numpy_out)
    d_fx = np.abs(game - flax_out)
    d_pf = np.abs(numpy_out - flax_out)
    print("Parity test 2 (network): 20 inputs of 89 numbers, brain of layers %s, 8 outputs each" % [len(l["b"]) for l in brain["layers"]])
    print("  game (neural_net.gd) against NumPy float64: largest difference %.3e" % d_np.max())
    print("  game (neural_net.gd) against flax float32:  largest difference %.3e" % d_fx.max())
    print("  NumPy against flax (the two Python readers): largest difference %.3e" % d_pf.max())
    for k, name in enumerate(brain["action_names"]):
        print("    output %d %-12s game-vs-NumPy %.3e   game-vs-flax %.3e" % (k, name, d_np[:, k].max(), d_fx[:, k].max()))
    same_intent = int((game.argmax(axis=1) == numpy_out.argmax(axis=1)).sum())
    print("  the highest output (the intent chosen) is the same in the game and NumPy for %d of 20 inputs" % same_intent)
    worst = max(d_np.max(), d_fx.max())
    verdict = "GREEN" if worst <= 1e-5 else "RED"
    print("verdict (1e-5): %s" % verdict)
    return 0 if verdict == "GREEN" else 1


if __name__ == "__main__":
    sys.exit(make(sys.argv[2]) if sys.argv[1] == "make" else compare(sys.argv[2]))
