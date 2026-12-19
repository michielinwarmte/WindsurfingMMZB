# The baseline: the scoreboard with nothing on

Taken 19 December 2026 at the head of branch `physics/stance-p0` (every `StanceCandidate` switch off = the game as at
`0906d09`). Reproduce: `python -I tools/stance/scoreboard.py --label=baseline --jobs=12` (about 70 s on this PC;
the CSV is [baseline.csv](baseline.csv)); a candidate: add `--switches="--stance.<field>=1 --sail.<field>=<n>"`.
The runs are deterministic (the same table twice, to the last digit shown).

## The arm gap (defined once; the code is `_arm_gap()` in `tools/graphics/stance_probe.gd`)

- **Shoulders' middle:** the feet's middle (`sim.feet_body`) plus the unit vector to the physics' body point (the
  centre of mass) times 0.818 x stature (1.75 m, `SailorConfig.height_m`) = 1.43 m.
- **Hands' middle:** the physics' grip (`hand_grip_m` along the boom at `boom_height_m`, `sim.hand_grip_body`, on the
  boom's centre line) moved 0.285 m to the hanging side: the hands hold the wishbone's windward arm
  (`RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M`). Without that arm the player's gap reads 0.24 m larger.
- **Arm gap** = distance between the two minus an arm's reach, 0.62 m at 1.75 m (scaled with height). Positive: the
  hands are further from the shoulders than the arms reach.
- **Source:** Drillis and Contini 1966, *Biomechanics of human body segments* (segment shares of stature: shoulder
  height 0.818, upper arm 0.186, forearm 0.146, hand 0.108). Arm to the wrist 0.58 m, to the fingertips 0.68 m; the
  0.62 m is the wrist plus 0.04 m of hand (the boom is held at the fingers' base): an estimate inside the table's range.
- It measures how far the physics' body hangs from where its own hands hold the rig, not the drawn arms (the drawn
  shoulders are not on that line; the drawn elbows are 70 to 95 degrees at 18 kt).

## Against PLAN.md section 3.2 (18 kt, default gear, beam reach)

| | AI boards (autopilot) here / plan | Max's board (player) here / plan |
|---|---|---|
| Rake, the physics' (`rake sim`) | 17.5 / 17.6 | 10.9 / 10.6 |
| Lean, the rig's (`lean sim`) | 21.4 / 21.6 | 9.3 / 9.7 |
| Boom at the hands | 1.17 m / 1.16 m | 1.37 m / 1.38 m |
| Speed | 23.0 kn / 23.2 kn | 22.2 kn / 22.0 kn |
| Arm gap (shoulder-hand distance) | +0.19 m (0.81 m) | +0.55 m (1.17 m) |

All within 0.5 degrees and 2 cm. The plan's rake and lean are the physics' numbers (`sim.telemetry`), not the drawn
ones (`rake`, `lean` columns: 18.4 / 12.1 and 22.5 / 9.5, the picture's own). The plan's windows differ a little
(it counted only ticks hooked in with feet in the straps, by `figure_stance.gd`); at 24 kt the player's rake is 10.4
against the plan's 9.5 (0.9 degrees) for that reason, which is why only the 18 kt rows are held to the 0.5 degrees.

The arm gap's check (the brief: the player's board about 1.1 m shoulder to hands, gap about +0.5; the AI boards about
0): the player's is met (1.17 m, +0.55). The AI's is +0.19 m, not 0: the hands are 0.81 m from the shoulders on the
body line, and the AI's drawn arms are bent about 90 degrees; the number is the ruler as defined, and it is what the
next packages move.

Reading the table: the `117_7.4` and `97_5.7` gear sets are light-air kit; at 12 kt they do not plane (speed 4 to
5 kn, `hooked` 0): those rows are the board not planing, not a stance. `rake`/`lean`/`boom`: as drawn (the figure's
rig, `FigureSkeleton.stance_values()`); `sim`: the physics' own. Body out/up: the physics' body point in board axes
(m, outboard, up). Hang: the angle from the vertical of the line from the feet's middle to the body point.
Hands over eyes, hands over shoulders, elbows, hips, trunk: side-picture numbers (`stance_probe.gd`). The window is
Three columns are measured as the videos were (`videos_stance.md`, `tools/stance/video_stance.py`; step 8): `hang deg (side picture)` = the front ankle to the body's centre of mass, from the deck's normal, in the side picture (for the game the centre of mass is the physics' body point `sim.sailor.position`, projected into the picture; for the videos Winter's segments from the marks; the deck's line is the board's aft axis through the front ankle); `arm to trunk deg` = the angle at the shoulders' middle, hips' middle to hands' middle; `hands over eyes along body cm` = the hands' middle minus the head's centre on the trunk's axis (hips to shoulders), scaled to 1.75 m with the picture's height = front leg's ankle-knee-hip + hips-shoulders + shoulders-head path / 0.897. The old `hang deg` (3D) and `hands over eyes m` (square to the deck) stay.

t = 15 to 40 s from rest, the median.

Switches: `none (everything off)`

Command: `python -I tools/stance/scoreboard.py --label=baseline --jobs=12 --also-md=Documentation/reports/stance/baseline_table.md --also-csv=Documentation/reports/stance/baseline.csv`

Probe cases: median over t = 15 s to 40 s from rest, beam reach, starboard tack, open water, no gusts; `sim` columns are the physics' own numbers, the others as drawn / in the side picture (tools/graphics/stance_probe.gd --score=1). Full run took 69 s.

| gear | kt | controller | rake | rake sim | lean | lean sim | boom m | body out m | body up m | hang deg | hang deg (side picture) | shoulder-hand m | arm gap m | lean share | speed kt | wet len m | heel deg | hands over eyes m | hands over eyes along body cm | arm to trunk deg | hands over shoulders (torso) | elbow f | elbow b | hips up (leg) | hips out (leg) | trunk deg | hips off body m | hooked |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| default | 12 | autopilot | 10.4 | 9.0 | 11.0 | 10.8 | 1.41 | 0.54 | 0.79 | 33 | 19 | 0.57 | -0.05 | 0.50 | 12.1 | 1.81 | 0.7 | -0.01 | -7 | 136 | +0.05 | 46 | 34 | 0.90 | 0.34 | 11 | 0.24 | 1.00 |
| default | 12 | player | 8.1 | 6.5 | 7.2 | 7.1 | 1.45 | 0.65 | 0.75 | 36 | 25 | 0.77 | +0.15 | 0.61 | 12.4 | 1.78 | 0.8 | +0.00 | -1 | 144 | +0.10 | 43 | 30 | 0.92 | 0.30 | 16 | 0.26 | 1.00 |
| default | 18 | autopilot | 18.4 | 17.5 | 22.5 | 21.4 | 1.17 | 0.94 | 0.56 | 59 | 57 | 0.81 | +0.19 | 0.87 | 23.0 | 1.30 | 1.7 | -0.02 | -34 | 67 | +0.02 | 91 | 92 | 0.79 | 0.56 | 33 | 0.20 | 1.00 |
| default | 18 | player | 12.1 | 10.9 | 9.5 | 9.3 | 1.37 | 0.98 | 0.57 | 59 | 55 | 1.17 | +0.55 | 0.90 | 22.2 | 1.32 | 2.3 | -0.04 | -18 | 93 | -0.02 | 74 | 70 | 0.90 | 0.37 | 8 | 0.42 | 1.00 |
| default | 24 | autopilot | 18.1 | 16.6 | 22.8 | 22.1 | 1.18 | 0.99 | 0.56 | 59 | 61 | 0.94 | +0.32 | 0.91 | 27.2 | 1.17 | 1.7 | -0.04 | -38 | 59 | +0.02 | 91 | 89 | 0.83 | 0.49 | 41 | 0.35 | 1.00 |
| default | 24 | player | 11.9 | 10.4 | 9.4 | 9.3 | 1.38 | 0.97 | 0.56 | 58 | 55 | 1.22 | +0.60 | 0.88 | 24.9 | 1.29 | 3.2 | -0.04 | -22 | 86 | +0.00 | 95 | 94 | 0.91 | 0.35 | 12 | 0.42 | 1.00 |
| 117_7.4 | 12 | autopilot | -5.8 | -6.0 | 4.1 | 4.0 | 1.57 | 0.18 | 0.92 | 18 | 17 | 0.55 | -0.07 | 0.17 | 5.1 | 2.28 | 0.5 | +0.13 | -3 | 112 | +0.41 | 124 | 127 | 0.87 | 0.14 | 16 | 0.04 | 0.00 |
| 117_7.4 | 12 | player | -3.1 | -2.4 | 6.9 | 6.9 | 1.54 | 0.17 | 0.92 | 16 | 14 | 0.41 | -0.21 | 0.16 | 5.0 | 2.28 | 0.6 | +0.15 | -3 | 110 | +0.42 | 109 | 115 | 0.88 | 0.11 | 22 | 0.04 | 0.00 |
| 117_7.4 | 18 | autopilot | 20.8 | 20.0 | 23.3 | 22.0 | 1.11 | 0.96 | 0.57 | 59 | 58 | 0.77 | +0.15 | 0.88 | 23.9 | 1.29 | 1.8 | -0.01 | -37 | 63 | +0.03 | 98 | 101 | 0.77 | 0.59 | 37 | 0.17 | 1.00 |
| 117_7.4 | 18 | player | 13.5 | 12.5 | 8.0 | 7.8 | 1.36 | 0.99 | 0.57 | 59 | 54 | 1.17 | +0.55 | 0.92 | 22.8 | 1.31 | 2.0 | -0.03 | -21 | 88 | -0.02 | 82 | 79 | 0.89 | 0.39 | 10 | 0.41 | 1.00 |
| 117_7.4 | 24 | autopilot | 21.2 | 20.2 | 22.3 | 21.1 | 1.13 | 0.95 | 0.56 | 59 | 59 | 0.85 | +0.23 | 0.87 | 27.3 | 1.24 | 1.9 | -0.03 | -41 | 58 | +0.03 | 110 | 112 | 0.79 | 0.56 | 40 | 0.23 | 1.00 |
| 117_7.4 | 24 | player | 13.2 | 11.9 | 7.4 | 7.3 | 1.37 | 0.96 | 0.57 | 58 | 54 | 1.21 | +0.59 | 0.88 | 25.5 | 1.29 | 3.0 | -0.04 | -24 | 84 | -0.01 | 100 | 100 | 0.90 | 0.35 | 12 | 0.40 | 1.00 |
| 97_5.7 | 12 | autopilot | -9.0 | -8.3 | 2.3 | 2.3 | 1.49 | 0.11 | 0.96 | 12 | 9 | 0.40 | -0.22 | 0.10 | 4.2 | 2.30 | 0.8 | +0.03 | -17 | 93 | +0.14 | 81 | 86 | 0.92 | 0.03 | 20 | 0.01 | 0.00 |
| 97_5.7 | 12 | player | -3.5 | -2.8 | 5.6 | 5.6 | 1.45 | 0.10 | 0.96 | 11 | 8 | 0.26 | -0.36 | 0.09 | 4.2 | 2.30 | 0.8 | +0.03 | -10 | 145 | +0.08 | 25 | 23 | 0.92 | 0.02 | 5 | 0.01 | 0.00 |
| 97_5.7 | 18 | autopilot | 16.8 | 15.9 | 10.6 | 10.2 | 1.20 | 0.68 | 0.75 | 37 | 28 | 0.70 | +0.08 | 0.64 | 19.2 | 1.52 | 1.0 | -0.08 | -24 | 82 | -0.10 | 59 | 63 | 0.87 | 0.39 | 8 | 0.23 | 1.00 |
| 97_5.7 | 18 | player | 10.9 | 8.7 | 4.4 | 4.4 | 1.34 | 0.62 | 0.77 | 34 | 29 | 0.87 | +0.25 | 0.57 | 15.7 | 1.66 | 1.4 | -0.06 | -18 | 92 | -0.06 | 90 | 92 | 0.90 | 0.29 | 10 | 0.27 | 1.00 |
| 97_5.7 | 24 | autopilot | 24.0 | 25.0 | 15.8 | 14.6 | 1.01 | 0.97 | 0.52 | 59 | 59 | 0.90 | +0.28 | 0.88 | 30.5 | 1.30 | 3.5 | -0.06 | -46 | 45 | -0.05 | 143 | 148 | 0.78 | 0.46 | 45 | 0.30 | 1.00 |
| 97_5.7 | 24 | player | 16.9 | 15.9 | 3.8 | 3.7 | 1.23 | 1.00 | 0.55 | 58 | 55 | 1.21 | +0.59 | 0.92 | 28.4 | 1.27 | 3.1 | -0.12 | -37 | 65 | -0.17 | 131 | 134 | 0.89 | 0.38 | 16 | 0.45 | 1.00 |

## push_check (the player's beginner controller with auto-sheet, open water with waves, gusts on, TWA 100 and 135, 150 s each)

| kt | TWA | falls | speed made good m/s | vmg m/s | sailing share | speed sailing m/s | heel lee max deg | lean mean |
|---|---|---|---|---|---|---|---|---|
| 18.0 | 100.0 | 0 | 12.364 | -2.723 | 1.000 | 12.379 | 4.10 | 0.896 |
| 24.0 | 100.0 | 0 | 13.825 | -2.812 | 1.000 | 13.833 | 4.35 | 0.830 |
| 18.0 | 135.0 | 0 | 8.370 | -6.171 | 1.000 | 8.379 | 2.34 | 0.255 |
| 24.0 | 135.0 | 0 | 15.036 | -10.865 | 1.000 | 15.041 | 3.90 | 0.814 |

Arm gap = |shoulders - hands| - 0.62 m reach; shoulders on the line from the feet through the physics' body point at 0.818 x 1.75 m (Drillis and Contini 1966); hands = the physics' grip + the wishbone's windward arm (0.285 m). Positive: further than the arms reach. The three video columns (hang deg (side picture), hands over eyes along body cm, arm to trunk deg) are measured in the side picture as tools/stance/video_stance.py measures the frames; the game's side-picture hang goes to the physics' body point (its centre of mass), projected into the picture. See baseline.md.

## Against the videos

18 and 24 kt, default gear, this baseline's medians, against the videos' ranges (`videos_stance.md`, "The targets"): lightly powered = 08 (2.6 to 3.2 s), fully powered = 05 (9.5, 10.5, 34.5 s). In = inside the range, out = outside.

| column | video light | video full | 18 kt autopilot | 18 kt player | 24 kt autopilot | 24 kt player |
|---|---|---|---|---|---|---|
| hang, side picture (deg) | 62 to 70 | 58 to 62 | 57 (light out, full out) | 55 (light out, full out) | 61 (light out, full in) | 55 (light out, full out) |
| arm to trunk (deg) | 98 to 121 | 103 to 127 | 67 (light out, full out) | 93 (light out, full out) | 59 (light out, full out) | 86 (light out, full out) |
| hands over eyes along body (cm) | -10 to +7 | -5 to +15 | -34 (light out, full out) | -18 (light out, full out) | -38 (light out, full out) | -22 (light out, full out) |

The side-picture hang's centre of mass is the physics' body point (the videos' is an estimate from the marks, both legs taken as the front leg). The game's picture is the probe's side camera (50 degrees off the bow, level), the videos' frames are near-square side views: the comparison is like with like in method, not in camera.
