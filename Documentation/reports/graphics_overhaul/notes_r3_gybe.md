# Round 3, track G (the gybe, then the tack): notes

Branch `graphics/r3-gybe`, folder `WindsurfingMMZB-graphics-figure`. Brief: `briefs/r3_G.md`.

## G0 The gate (done)

- `tools/graphics/clash_probe.gd`: the round 2 reviewer's probe, measuring unchanged, tidied: a header
  that says how to run it, a "deepest <part>" line per body part and a "gate 0.03 PASS|FAIL" line.
- `tools/graphics/clash_gate.sh <label>`: the gate's eight cases (gybe 12/18/24 kt both tacks, tack 18 kt
  both tacks), measured every second tick (0.0333 s) from 25 to 37 s (tack 25 to 36 s); about a minute.
- Choice: every second tick, not every tick (half the time; a clash lasts several ticks).

### Before (5a45657), deepest clash per body part, m (what through it, when)

| Case | head | torso | upper arm L/R | forearm L/R | thigh L/R | shin L/R | gate |
|---|---|---|---|---|---|---|---|
| gybe 12 stb | 0.087 cloth | 0.132 cloth 32.6 | 0.075 / 0.048 mast | 0.065 / 0.059 mast | 0.103 / 0.109 mast | 0.073 / 0.063 mast | FAIL 0.132 |
| gybe 12 port | 0.090 cloth | 0.141 cloth 32.5 | 0.057 / 0.076 mast | 0.065 / 0.060 mast | 0.105 / 0.097 mast | 0.082 / 0.083 mast | FAIL 0.141 |
| gybe 18 stb | 0.027 boom | - | 0.046 / 0.046 cloth | 0.036 cloth / 0.055 mast | - / 0.076 cloth | 0.059 mast 34.8 / 0.051 cloth | FAIL 0.076 |
| gybe 18 port | - | - | 0.049 / 0.044 cloth | 0.056 mast / 0.036 cloth | 0.076 / 0.080 cloth | 0.049 cloth / 0.063 mast 34.0 | FAIL 0.080 |
| gybe 24 stb | - | - | 0.039 / 0.042 cloth | 0.033 cloth / 0.058 mast | 0.086 mast / 0.041 cloth | 0.061 mast / - | FAIL 0.086 |
| gybe 24 port | - | - | 0.044 / 0.047 cloth | 0.045 mast / 0.037 cloth | 0.041 cloth / 0.098 mast | - / 0.073 mast | FAIL 0.098 |
| tack 18 stb | 0.109 cloth | 0.178 mast 33.1 | 0.066 / 0.078 mast | 0.039 cloth / 0.060 mast | 0.078 cloth / 0.087 mast | 0.065 / 0.062 mast | FAIL 0.178 |
| tack 18 port | 0.110 cloth | 0.180 mast 34.0 | 0.075 / 0.065 mast | 0.061 mast / 0.038 cloth | 0.090 mast / 0.080 cloth | 0.055 cloth / 0.066 mast | FAIL 0.180 |

Traces: `.sim_output/r3_gybe/before/` (not in git).
