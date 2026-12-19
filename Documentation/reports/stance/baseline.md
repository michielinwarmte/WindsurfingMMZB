# The baseline: the scoreboard with nothing on

Taken 19 December 2026 at the head of branch `physics/stance-p0` (every `StanceCandidate` switch off = the game as at
`0906d09`). Reproduce: `python -I tools/stance/scoreboard.py --label=baseline --jobs=12` (about 80 s on this PC; 27
probe cases and 4 push_check rows; the CSV is [baseline.csv](baseline.csv)); a candidate: add
`--switches="--stance.<field>=1 --sail.<field>=<n>"`. The runs are deterministic.

## Three controllers

- **autopilot**: `Autopilot` holds TWA 90 (how the dev tools sail a board; not how the race's AI boards steer).
- **player**: Max's `PlayerController` hands-off, beginner mode, auto-sheet, push 0.75.
- **fleet**: a board built as `RaceRunner` builds an AI board (own config copies, `PlayerController` with `AiHands`
  holding TWA 90 through `LearnedSkipper.steer_toward_twa`, the sheet from the controller's auto-sheet, push 0.75). It has
  no skipper: a real skipper's sheet and push vary (estimate: the push of 0.75). At 18 kt the fleet's stance is **the
  player's, not the autopilot's** (rake 12.0 against 12.1 and 18.4, boom 1.37 against 1.37 and 1.17, hang 36 against 36
  and 41); it is a PlayerController with another pair of hands, and the autopilot sails with a different rule.

## Which columns are compared with the videos

The old picture is **square to the board**: each skeleton point is projected orthographically along the board's own sideways
axis, the deck line the board's fore-and-aft axis. **It is no longer compared with the videos** (their side frames were filmed 40 and
55 degrees or more off square: see "Against the videos: each in its own camera" below). The square columns (`hang deg (square)`,
`trunk deg`, `hips up/out (leg)`, `hip f/b`, `knee f/b`, `hands over eyes ...`, `hands over shoulders`) stay for the other tests and for
reference; `elbow f` and `arm to trunk deg` are the skeleton's true 3D angles. The columns ending `cam50` are the old side camera (50
degrees off the bow; at 18 kt autopilot its hang read 57 and its trunk 33 against 41 and 5 square). The comparison with the videos is
the `_y40` and `_y55` columns at the end of `baseline.csv`. `rake` and `lean` (the rig as drawn) are not compared at the videos' angle:
the yaw mixes the lean into the rake (`videos_stance.md`).

## The arm gap (defined once; the code is `_arm_gap()` in `tools/graphics/stance_probe.gd`)

- **Shoulders' middle:** the feet's middle (`sim.feet_body`) plus the unit vector to the physics' body point (the
  centre of mass) times 0.818 x stature (1.75 m, `SailorConfig.height_m`) = 1.43 m.
- **Hands' middle:** the physics' grip (`hand_grip_m` along the boom at `boom_height_m`, `sim.hand_grip_body`, on the
  boom's centre line) plus the game's own `RigVisuals.windward_arm_offset()`: the hands hold the wishbone's windward
  arm, 0.285 m out, lean- and sail-side-aware (a straight 0.285 m instead made the gaps 4 cm larger on the autopilot, 2.5 cm on the player).
- **Arm gap** = distance between the two minus an arm's reach, 0.62 m at 1.75 m (scaled with height). Positive: the
  hands are further from the shoulders than the arms reach.
- **Source:** Drillis and Contini 1966, *Biomechanics of human body segments* (segment shares of stature: shoulder
  height 0.818, upper arm 0.186, forearm 0.146, hand 0.108). Arm to the wrist 0.58 m, to the fingertips 0.68 m; the
  0.62 m is the wrist plus 0.04 m of hand (the boom is held at the fingers' base): an estimate inside the table's range.
- **Known bias of the ruler** (R-phys's check): the shoulders on the body-point line are 3 cm off for a straight body
  (too near), 2 cm too far at a 148 degree hip and 6 to 7 cm too far at 137 degrees (an estimate): the gap is biased
  toward "hands too far" for a folded body. Read gaps to about 5 cm.
- It measures how far the physics' body hangs from where its own hands hold the rig, not the drawn arms.

## Against PLAN.md section 3.2 (18 kt, default gear, beam reach)

| | AI boards (autopilot) here / plan | Max's board (player) here / plan |
|---|---|---|
| Rake, the physics' (`rake sim`) | 17.5 / 17.6 | 10.9 / 10.6 |
| Lean, the rig's (`lean sim`) | 21.4 / 21.6 | 9.3 / 9.7 |
| Boom at the hands | 1.17 m / 1.16 m | 1.37 m / 1.38 m |
| Speed | 23.0 kn / 23.2 kn | 22.2 kn / 22.0 kn |
| Arm gap (shoulder-hand distance) | +0.15 m (0.77 m) | +0.53 m (1.15 m) |

All within 0.5 degrees and 2 cm. The plan's rake and lean are the physics' numbers (`sim.telemetry`), not the drawn
ones (the `rake`, `lean` columns). The plan's windows differ a little (it counted only ticks hooked in with feet in the
straps, by `figure_stance.gd`); at 24 kt the player's rake is 10.4 against the plan's 9.5 (0.9 degrees) for that
reason, which is why only the 18 kt rows are held to the 0.5 degrees.

Arm gap check (the brief: player about 1.1 m shoulder to hands, gap about +0.5; AI boards about 0): the player's is met
(1.15 m, +0.53); the autopilot's is +0.15 m, not 0 (the
number is the ruler as defined); the fleet's +0.52 m is the player's.

Reading the table: the `117_7.4` and `97_5.7` gear sets are light-air kit; at 12 kt they do not plane (speed 4 to
5 kn, `hooked` 0): those rows are the board not planing, not a stance. `rake`/`lean`/`boom`: as drawn
(`FigureSkeleton.stance_values()`); `sim`: the physics' own. Body out/up: the physics' body point in board axes (m,
outboard, up). `hang deg`: the angle from the vertical of the line from the feet's middle to the body point;
`hang deg (square)`: the front ankle to the body point in the square picture, from the deck's normal, as the videos
were measured. The hands-over-eyes columns convert the picture's lengths to cm at 1.75 m with the chain share 0.897 =
Drillis and Contini eye height 0.936 minus ankle height 0.039 (the chain taken as straight; the same share as
`tools/stance/video_stance.py`). The window is t = 15 to 40 s from rest, the median.

## Against the videos: each in its own camera

**The square picture is no longer compared with the videos** (changed 19 December 2026, P0-e). The videos' side frames were not filmed
square to the board: video 08 stands about 40 degrees off square toward the bow, video 05 about 55 degrees or more, both on the windward
side (`videos_stance.md`, "The side frames' camera angle"; both lower bounds). So the probe takes `--view_yaw=40,55` (the camera's side
`--view_side=windward`, as the frames show it) and gives every number the videos were measured on in a picture taken from that angle
(orthographic, level; the picture's horizontal is aft x cos(yaw) + windward x sin(yaw)); the scoreboard compares video 08's per-rider ranges
with the game at 40 degrees and video 05's with the game at 55. The old columns (`hang deg (square)`, `trunk deg`, `hips up/out (leg)`, ... and the
`cam50` ones) are unchanged and stay in the full table below for reference and for the other tests, but **they are not a comparison with
the videos**. The new columns end each row of `baseline.csv` (`..._y40`, `..._y55`). In these pictures the elbow and the arm to trunk are
PICTURE angles (the videos' are, of a foreshortened arm); the 3D ones are still `elbow f` and `arm to trunk deg`. The boom is the hands' middle
above the deck line through the front ankle as a share of the sailor's height in the picture (the ankle-knee-hip-shoulder-head path / 0.897);
the video side's share is the boom's metres / 1.75 m. Hips out is given twice: the probe's definition (hips against both ankles' middle, the videos' value is an estimate with the back
ankle 0.59 m aft) and the videos' own (from the front ankle). Default gear, 18 and 24 kt, the medians of t = 15 to 40 s.

## Against video 08, in its camera (40 degrees off square toward the bow, windward side)

The game's median over t = 15 to 40 s, default gear, in a picture taken at the video's own angle (`--view_yaw=40`), against video 08's own ranges (`videos_stance.md`, "Per rider"). Elbow and arm to trunk are PICTURE angles here, as in the videos. in / out(+- distance to the range).

| column | video 08 | 18 kt player | 18 kt fleet | 18 kt autopilot | 24 kt player | 24 kt fleet | 24 kt autopilot |
|---|---|---|---|---|---|---|---|
| hang (front ankle to the body's centre of mass, deg) | 62 to 70 | 53 out (-9) | 53 out (-9) | 55 out (-7) | 55 out (-7) | 54 out (-8) | 60 out (-2) |
| trunk (deg from the deck's normal) | 0 to 12 | 8 in | 9 in | 33 out (21) | 14 out (2) | 13 out (1) | 42 out (30) |
| hip angle (front) | 83 to 107 | 137 out (30) | 139 out (32) | 151 out (44) | 146 out (39) | 145 out (38) | 169 out (62) |
| front knee | 157 to 166 | 159 in | 160 in | 159 in | 161 in | 161 in | 165 in |
| hips up (leg) | 0.09 to 0.25 | 0.89 out (0.64) | 0.90 out (0.65) | 0.79 out (0.54) | 0.90 out (0.65) | 0.90 out (0.65) | 0.83 out (0.58) |
| hips out (leg), the probe's definition | 0.71 to 0.76 | 0.38 out (-0.33) | 0.37 out (-0.34) | 0.55 out (-0.16) | 0.36 out (-0.35) | 0.36 out (-0.35) | 0.48 out (-0.23) |
| hips out (leg), from the front ankle | 0.95 to 0.97 | 0.58 out (-0.37) | 0.57 out (-0.38) | 0.73 out (-0.22) | 0.57 out (-0.38) | 0.56 out (-0.39) | 0.67 out (-0.28) |
| front elbow, picture angle | 167 to 175 | 75 out (-92) | 75 out (-92) | 88 out (-79) | 94 out (-73) | 93 out (-74) | 86 out (-81) |
| arm to trunk, picture angle | 98 to 128 | 107 in | 105 in | 81 out (-17) | 99 in | 100 in | 68 out (-30) |
| hands over the eyes, square to the deck (cm) | +0 to +19 | -6 out (-6) | -6 out (-6) | -5 out (-5) | -5 out (-5) | -4 out (-4) | -6 out (-6) |
| hands over the eyes, along the trunk (cm) | -10 to +18 | -10 out (-0) | -11 out (-1) | -25 out (-15) | -13 out (-3) | -13 out (-3) | -32 out (-22) |
| hands over the shoulders (torso) | +0.47 to +0.81 | +0.13 out (-0.34) | +0.12 out (-0.35) | +0.17 out (-0.30) | +0.17 out (-0.30) | +0.17 out (-0.30) | +0.12 out (-0.35) |
| boom as a share of the height | 0.46 to 0.51 | 0.77 out (0.26) | 0.77 out (0.26) | 0.67 out (0.15) | 0.78 out (0.26) | 0.78 out (0.26) | 0.66 out (0.14) |

## Against video 05, in its camera (55 degrees off square toward the bow, windward side)

The game's median over t = 15 to 40 s, default gear, in a picture taken at the video's own angle (`--view_yaw=55`), against video 05's own ranges (`videos_stance.md`, "Per rider"). Elbow and arm to trunk are PICTURE angles here, as in the videos. in / out(+- distance to the range).

| column | video 05 | 18 kt player | 18 kt fleet | 18 kt autopilot | 24 kt player | 24 kt fleet | 24 kt autopilot |
|---|---|---|---|---|---|---|---|
| hang (front ankle to the body's centre of mass, deg) | 55 to 62 | 55 out (-0) | 55 out (-0) | 56 in | 56 in | 55 out (-0) | 60 in |
| trunk (deg from the deck's normal) | -4 to 2 | 14 out (12) | 14 out (12) | 38 out (36) | 18 out (16) | 18 out (16) | 43 out (41) |
| hip angle (front) | 104 to 107 | 144 out (37) | 145 out (38) | 157 out (50) | 152 out (45) | 152 out (45) | 172 out (65) |
| front knee | 167 to 176 | 157 out (-10) | 159 out (-8) | 158 out (-9) | 159 out (-8) | 159 out (-8) | 164 out (-3) |
| hips up (leg) | 0.22 to 0.35 | 0.88 out (0.53) | 0.88 out (0.53) | 0.76 out (0.41) | 0.89 out (0.54) | 0.89 out (0.54) | 0.80 out (0.45) |
| hips out (leg), the probe's definition | 0.76 to 0.80 | 0.42 out (-0.34) | 0.42 out (-0.34) | 0.61 out (-0.15) | 0.41 out (-0.35) | 0.41 out (-0.35) | 0.54 out (-0.22) |
| hips out (leg), from the front ankle | 0.94 to 0.97 | 0.56 out (-0.38) | 0.55 out (-0.39) | 0.72 out (-0.21) | 0.54 out (-0.40) | 0.54 out (-0.40) | 0.66 out (-0.28) |
| front elbow, picture angle | 143 to 165 | 86 out (-57) | 86 out (-57) | 100 out (-43) | 104 out (-39) | 103 out (-40) | 96 out (-47) |
| arm to trunk, picture angle | 103 to 117 | 97 out (-6) | 96 out (-7) | 70 out (-33) | 91 out (-12) | 92 out (-11) | 64 out (-39) |
| hands over the eyes, square to the deck (cm) | -5 to +5 | -6 out (-1) | -6 out (-1) | -5 in | -5 in | -4 in | -6 out (-1) |
| hands over the eyes, along the trunk (cm) | -2 to +16 | -15 out (-13) | -16 out (-14) | -33 out (-31) | -19 out (-17) | -19 out (-17) | -38 out (-36) |
| hands over the shoulders (torso) | +0.17 to +0.50 | +0.12 out (-0.05) | +0.12 out (-0.05) | +0.16 out (-0.01) | +0.16 out (-0.01) | +0.17 out (-0.00) | +0.12 out (-0.05) |
| boom as a share of the height | 0.50 to 0.54 | 0.77 out (0.22) | 0.77 out (0.23) | 0.65 out (0.11) | 0.77 out (0.23) | 0.78 out (0.23) | 0.65 out (0.11) |

## The full table

Switches: `none (everything off)`

Command: `python -I tools/stance/scoreboard.py --label=baseline --jobs=12`

Probe cases: median over t = 15 s to 40 s from rest, beam reach, starboard tack, open water, no gusts; `sim` columns are the physics' own numbers, the others as drawn / in the side picture (tools/graphics/stance_probe.gd --score=1). Full run took 83 s.

| gear | kt | controller | rake | rake sim | lean | lean sim | boom m | body out m | body up m | hang deg | hang deg (square) | shoulder-hand m | arm gap m | lean share | speed kt | wet len m | heel deg | hands over eyes m | hands over eyes square to deck cm | hands over eyes along trunk cm | arm to trunk deg | hands over shoulders (torso) | elbow f | elbow b | hips up (leg) | hips out (leg) | trunk deg | hip f | hip b | knee f | knee b | hang cam50 | trunk cam50 | hips up cam50 | hips out cam50 | hips off body m | hooked |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| default | 12 | autopilot | 10.4 | 9.0 | 11.0 | 10.8 | 1.41 | 0.54 | 0.79 | 33 | 12 | 0.59 | -0.03 | 0.50 | 12.1 | 1.81 | 0.7 | -0.01 | -3 | -5 | 100 | +0.17 | 69 | 73 | 0.95 | 0.12 | 23 | 120 | 172 | 165 | 173 | 19 | 11 | 0.90 | 0.34 | 0.24 | 1.00 |
| default | 12 | player | 8.1 | 6.5 | 7.2 | 7.1 | 1.45 | 0.65 | 0.75 | 36 | 13 | 0.78 | +0.16 | 0.61 | 12.4 | 1.78 | 0.8 | +0.00 | -2 | -2 | 122 | +0.18 | 56 | 59 | 0.96 | 0.11 | 22 | 122 | 173 | 168 | 174 | 25 | 16 | 0.92 | 0.30 | 0.26 | 1.00 |
| default | 12 | fleet | 5.7 | 3.9 | 6.6 | 6.5 | 1.50 | 0.46 | 0.82 | 30 | 10 | 0.64 | +0.02 | 0.41 | 10.1 | 1.88 | 0.7 | +0.02 | +1 | +0 | 120 | +0.24 | 62 | 65 | 0.96 | 0.11 | 21 | 124 | 170 | 167 | 173 | 15 | 19 | 0.92 | 0.24 | 0.22 | 1.00 |
| default | 18 | autopilot | 18.4 | 17.5 | 22.5 | 21.4 | 1.17 | 0.94 | 0.56 | 59 | 41 | 0.77 | +0.15 | 0.87 | 23.0 | 1.30 | 1.7 | -0.02 | -6 | -6 | 63 | +0.20 | 107 | 112 | 0.93 | 0.17 | 5 | 136 | 158 | 165 | 169 | 57 | 33 | 0.79 | 0.56 | 0.20 | 1.00 |
| default | 18 | player | 12.1 | 10.9 | 9.5 | 9.3 | 1.37 | 0.98 | 0.57 | 59 | 36 | 1.15 | +0.53 | 0.90 | 22.2 | 1.32 | 2.3 | -0.04 | -6 | -6 | 87 | +0.13 | 90 | 93 | 0.95 | 0.12 | 7 | 134 | 171 | 168 | 172 | 55 | 8 | 0.90 | 0.37 | 0.42 | 1.00 |
| default | 18 | fleet | 12.0 | 10.7 | 9.7 | 9.5 | 1.37 | 0.98 | 0.56 | 59 | 36 | 1.14 | +0.52 | 0.90 | 22.2 | 1.29 | 2.1 | -0.04 | -6 | -6 | 87 | +0.13 | 90 | 93 | 0.95 | 0.12 | 6 | 135 | 171 | 169 | 172 | 55 | 9 | 0.90 | 0.37 | 0.42 | 1.00 |
| default | 24 | autopilot | 18.1 | 16.6 | 22.8 | 22.1 | 1.18 | 0.99 | 0.56 | 59 | 50 | 0.90 | +0.28 | 0.91 | 27.2 | 1.17 | 1.7 | -0.04 | -7 | -10 | 66 | +0.15 | 97 | 100 | 0.94 | 0.14 | 26 | 162 | 143 | 171 | 165 | 61 | 41 | 0.83 | 0.49 | 0.35 | 1.00 |
| default | 24 | player | 11.9 | 10.4 | 9.4 | 9.3 | 1.38 | 0.97 | 0.56 | 58 | 40 | 1.20 | +0.58 | 0.88 | 24.9 | 1.29 | 3.2 | -0.04 | -5 | -5 | 84 | +0.17 | 106 | 110 | 0.95 | 0.12 | 3 | 138 | 168 | 169 | 172 | 55 | 12 | 0.91 | 0.35 | 0.42 | 1.00 |
| default | 24 | fleet | 11.6 | 10.2 | 9.5 | 9.4 | 1.39 | 0.96 | 0.57 | 58 | 39 | 1.19 | +0.57 | 0.87 | 24.5 | 1.31 | 3.1 | -0.04 | -5 | -4 | 84 | +0.17 | 105 | 109 | 0.95 | 0.12 | 3 | 138 | 169 | 169 | 172 | 55 | 12 | 0.91 | 0.35 | 0.41 | 1.00 |
| 117_7.4 | 12 | autopilot | -5.8 | -6.0 | 4.1 | 4.0 | 1.57 | 0.18 | 0.92 | 18 | 8 | 0.54 | -0.08 | 0.17 | 5.1 | 2.28 | 0.5 | +0.13 | +12 | +7 | 110 | +0.48 | 97 | 100 | 0.95 | 0.08 | 9 | 155 | 175 | 135 | 161 | 17 | 16 | 0.87 | 0.14 | 0.04 | 0.00 |
| 117_7.4 | 12 | player | -3.1 | -2.4 | 6.9 | 6.9 | 1.54 | 0.17 | 0.92 | 16 | 4 | 0.42 | -0.20 | 0.16 | 5.0 | 2.28 | 0.6 | +0.15 | +14 | +9 | 99 | +0.55 | 93 | 101 | 0.94 | 0.05 | 11 | 159 | 165 | 133 | 162 | 14 | 22 | 0.88 | 0.11 | 0.04 | 0.00 |
| 117_7.4 | 12 | fleet | -3.3 | -2.4 | 6.8 | 6.8 | 1.54 | 0.17 | 0.92 | 16 | 5 | 0.43 | -0.19 | 0.16 | 5.0 | 2.28 | 0.5 | +0.15 | +13 | +8 | 99 | +0.53 | 94 | 100 | 0.95 | 0.05 | 11 | 160 | 166 | 133 | 162 | 14 | 23 | 0.88 | 0.11 | 0.04 | 0.00 |
| 117_7.4 | 18 | autopilot | 20.8 | 20.0 | 23.3 | 22.0 | 1.11 | 0.96 | 0.57 | 59 | 42 | 0.73 | +0.11 | 0.88 | 23.9 | 1.29 | 1.8 | -0.01 | -6 | -6 | 60 | +0.22 | 116 | 122 | 0.92 | 0.18 | 8 | 136 | 155 | 164 | 167 | 58 | 37 | 0.77 | 0.59 | 0.17 | 1.00 |
| 117_7.4 | 18 | player | 13.5 | 12.5 | 8.0 | 7.8 | 1.36 | 0.99 | 0.57 | 59 | 34 | 1.15 | +0.53 | 0.92 | 22.8 | 1.31 | 2.0 | -0.03 | -7 | -7 | 83 | +0.13 | 101 | 104 | 0.95 | 0.13 | 6 | 134 | 170 | 169 | 172 | 54 | 10 | 0.89 | 0.39 | 0.41 | 1.00 |
| 117_7.4 | 18 | fleet | 13.7 | 12.5 | 7.9 | 7.7 | 1.36 | 0.99 | 0.57 | 59 | 34 | 1.16 | +0.54 | 0.91 | 22.9 | 1.29 | 2.2 | -0.03 | -6 | -6 | 83 | +0.14 | 102 | 105 | 0.95 | 0.13 | 7 | 134 | 171 | 168 | 172 | 54 | 10 | 0.89 | 0.39 | 0.41 | 1.00 |
| 117_7.4 | 24 | autopilot | 21.2 | 20.2 | 22.3 | 21.1 | 1.13 | 0.95 | 0.56 | 59 | 47 | 0.82 | +0.20 | 0.87 | 27.3 | 1.24 | 1.9 | -0.03 | -7 | -7 | 61 | +0.22 | 120 | 127 | 0.93 | 0.17 | 19 | 151 | 147 | 169 | 165 | 59 | 40 | 0.79 | 0.56 | 0.23 | 1.00 |
| 117_7.4 | 24 | player | 13.2 | 11.9 | 7.4 | 7.3 | 1.37 | 0.96 | 0.57 | 58 | 37 | 1.19 | +0.57 | 0.88 | 25.5 | 1.29 | 3.0 | -0.04 | -6 | -6 | 81 | +0.16 | 114 | 119 | 0.95 | 0.12 | 4 | 137 | 168 | 169 | 171 | 54 | 12 | 0.90 | 0.35 | 0.40 | 1.00 |
| 117_7.4 | 24 | fleet | 13.1 | 11.9 | 7.6 | 7.4 | 1.37 | 0.97 | 0.56 | 58 | 39 | 1.19 | +0.57 | 0.88 | 25.6 | 1.28 | 3.3 | -0.04 | -5 | -5 | 80 | +0.19 | 120 | 126 | 0.95 | 0.13 | 2 | 138 | 167 | 169 | 171 | 55 | 14 | 0.90 | 0.37 | 0.40 | 1.00 |
| 97_5.7 | 12 | autopilot | -9.0 | -8.3 | 2.3 | 2.3 | 1.49 | 0.11 | 0.96 | 12 | 2 | 0.45 | -0.17 | 0.10 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | -1 | 86 | +0.29 | 90 | 99 | 0.97 | 0.05 | 6 | 163 | 174 | 142 | 167 | 9 | 20 | 0.92 | 0.03 | 0.01 | 0.00 |
| 97_5.7 | 12 | player | -3.5 | -2.8 | 5.6 | 5.6 | 1.45 | 0.10 | 0.96 | 11 | -1 | 0.39 | -0.23 | 0.09 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | -13 | 78 | +0.26 | 87 | 102 | 0.96 | 0.07 | 26 | 132 | 157 | 138 | 169 | 8 | 5 | 0.92 | 0.02 | 0.01 | 0.00 |
| 97_5.7 | 12 | fleet | -3.6 | -3.0 | 5.8 | 5.8 | 1.46 | 0.10 | 0.96 | 11 | -0 | 0.39 | -0.23 | 0.09 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | -12 | 78 | +0.26 | 87 | 102 | 0.96 | 0.07 | 25 | 134 | 158 | 139 | 170 | 7 | 5 | 0.92 | 0.02 | 0.01 | 0.00 |
| 97_5.7 | 18 | autopilot | 16.8 | 15.9 | 10.6 | 10.2 | 1.20 | 0.68 | 0.75 | 37 | 12 | 0.74 | +0.12 | 0.64 | 19.2 | 1.52 | 1.0 | -0.08 | -13 | -17 | 61 | +0.08 | 104 | 113 | 0.94 | 0.12 | 27 | 115 | 164 | 159 | 172 | 28 | 8 | 0.87 | 0.39 | 0.23 | 1.00 |
| 97_5.7 | 18 | player | 10.9 | 8.7 | 4.4 | 4.4 | 1.34 | 0.62 | 0.77 | 34 | 11 | 0.90 | +0.28 | 0.57 | 15.7 | 1.66 | 1.4 | -0.06 | -9 | -13 | 79 | +0.12 | 101 | 106 | 0.95 | 0.11 | 22 | 123 | 168 | 162 | 173 | 29 | 10 | 0.90 | 0.29 | 0.27 | 1.00 |
| 97_5.7 | 18 | fleet | 5.9 | 3.3 | 5.9 | 5.8 | 1.42 | 0.35 | 0.87 | 25 | 14 | 0.62 | +0.00 | 0.35 | 11.7 | 1.90 | 1.1 | -0.03 | -4 | -9 | 89 | +0.17 | 99 | 100 | 0.95 | 0.12 | 21 | 133 | 169 | 160 | 171 | 28 | 11 | 0.90 | 0.27 | 0.17 | 1.00 |
| 97_5.7 | 24 | autopilot | 24.0 | 25.0 | 15.8 | 14.6 | 1.01 | 0.97 | 0.52 | 59 | 42 | 0.90 | +0.28 | 0.88 | 30.5 | 1.30 | 3.5 | -0.06 | -12 | -11 | 44 | +0.23 | 148 | 160 | 0.91 | 0.17 | 11 | 129 | 155 | 153 | 154 | 59 | 45 | 0.78 | 0.46 | 0.30 | 1.00 |
| 97_5.7 | 24 | player | 16.9 | 15.9 | 3.8 | 3.7 | 1.23 | 1.00 | 0.55 | 58 | 33 | 1.21 | +0.59 | 0.92 | 28.4 | 1.27 | 3.1 | -0.12 | -16 | -17 | 63 | +0.04 | 140 | 151 | 0.95 | 0.11 | 6 | 133 | 168 | 166 | 171 | 55 | 16 | 0.89 | 0.38 | 0.45 | 1.00 |
| 97_5.7 | 24 | fleet | 16.4 | 15.2 | 3.7 | 3.9 | 1.23 | 0.98 | 0.59 | 56 | 29 | 1.17 | +0.55 | 0.91 | 27.5 | 1.33 | 3.4 | -0.13 | -16 | -17 | 64 | +0.03 | 130 | 139 | 0.95 | 0.11 | 9 | 131 | 169 | 166 | 172 | 52 | 15 | 0.90 | 0.36 | 0.43 | 1.00 |

## push_check (the player's beginner controller with auto-sheet, open water with waves, gusts on, TWA 100 and 135, 150 s each)

| kt | TWA | falls | speed made good m/s | vmg m/s | sailing share | speed sailing m/s | heel lee max deg | lean mean |
|---|---|---|---|---|---|---|---|---|
| 18.0 | 100.0 | 0 | 12.364 | -2.723 | 1.000 | 12.379 | 4.10 | 0.896 |
| 24.0 | 100.0 | 0 | 13.825 | -2.812 | 1.000 | 13.833 | 4.35 | 0.830 |
| 18.0 | 135.0 | 0 | 8.370 | -6.171 | 1.000 | 8.379 | 2.34 | 0.255 |
| 24.0 | 135.0 | 0 | 15.036 | -10.865 | 1.000 | 15.041 | 3.90 | 0.814 |

Arm gap = |shoulders - hands| - 0.62 m reach; shoulders on the line from the feet through the physics' body point at 0.818 x 1.75 m (Drillis and Contini 1966); hands = the physics' grip + the game's windward_arm_offset() of the wishbone (0.285 m out). Positive: further than the arms reach. The columns compared with the videos are the ones without cam50: the side picture is square to the board (orthographic along its sideways axis), elbows and arm to trunk are true 3D angles; the cam50 columns are the old camera 50 degrees off the bow, kept for reference. See baseline.md.
