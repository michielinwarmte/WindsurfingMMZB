# Track F notes: the sailor figure shows the physics' body

Graphics overhaul, wave 1 and wave 2, 18 December 2026; wave 3, 19 December 2026. Branch
`graphics/sailor-figure`, folder `WindsurfingMMZB-graphics-figure`. The briefs: `briefs/wave1_F.md`,
`briefs/wave2_F.md` and `briefs/wave3_F_stance.md` in the lead's folder. Updated at every commit, so a
stopped run can be picked up.

## Wave 3, repair round 2 (19 December 2026, after the re-check)

The re-check passed round 1 and named a stiff tall plank with bent arms (elbows 101 to 117), 24 kt
flatter than 18 kt. Round 2 (`_seated_neck`, `power`): how powered the rig is = the force the apparent
wind could put on the sail (0.5 rho aws^2 x area) against the sailor's weight, smoothstep 1.0 to 1.6,
eased at SEAT_OMEGA. Arms first: the shoulders out at a 150-degree elbow's reach, lowered (the hands rising)
before the elbows close past 135; the hands rise with the power from the chin (0.10 m) toward the top of the
head (0.28 m + the sink), the eyebrows at most lightly powered; the body's reach in one line (0.965 ->
0.925) and the legs' reach (front 0.993 -> 0.97, back 0.976 -> 0.95) shrink with the power; the lines
give way to the seat at full power. Stance tool, medians, starboard / port (round 1 in brackets):

| | 18 kt | 24 kt |
|---|---|---|
| Hands above the shoulders (m) | 0.21 / 0.22 (0.13) | 0.29 / 0.31 (0.13 to 0.14) |
| Elbows front | 123 / 127 (107) | 124 / 149 (98 to 114) |
| Hip's angle front | 140 / 143 (166 to 171) | 122 / 121 (167 to 171) |
| Hips above the ankles (legs) | 0.57 (0.73) | 0.45 (0.77) |
| Trunk from the vertical | 27 / 29 (41 to 42) | 19 / 21 (42 to 43) |
| Hook to the lines (m) | 0.63 to 0.64 (0.48) | 0.74 to 0.76 (0.47 to 0.52) |

12 kt: elbows 78 to 84 (63 to 68), hands 0.18 to 0.19 m above the shoulders: not the asked 110 and
chest to chin. The gybe (probe, 18 kt): worst knee 4.0 to 4.4 cm, elbow 7.2 to 8.9 cm, hips 0.44 m from
the centre of mass. Not done in the time: the pictures of round 2, the shake run.

## Wave 3, repair round 1 (19 December 2026, after the independent look)

The review (`.screenshots/review/sailor_m3/REVIEW.md` in the lead's folder) passed the feet, the hands
and the fleet and failed the stance: on a planing reach the hands were 0.32 m above the shoulder line, at
the top of the head, a pull-up on the boom from windward and behind. The lead's decision: **the stance
follows the boom the physics gives.** Merged first: the joined milestone 3 and the kit's repair round 2
(`0822416`).

1. **The stance from the boom** (`_seated_neck`, `_seated_hips`, `_hips_on_both_legs`,
   `_neck_within_trunk`): the shoulders hang from the boom with the hands 0.10 m above the shoulder line
   (0.15 off the plane), at a long arm's reach out from the boom, brought in level toward it if the straight
   body cannot reach that far; the hips are the joint of a chain from the front ankle to those shoulders:
   standing on both legs (front 0.993, back 0.976 of a leg) when the shoulders are as far as the straight
   body reaches (this high boom: one line from the feet to the shoulders), breaking downward at the hips
   when they are nearer (a lower boom: the low seat, tested with a mast raked as in the videos). The
   knees' give and the drop now sink the whole body (they folded a straight front knee by 10 degrees).
   Hooked in and in the straps (any lean) the body takes this stance, settling over 1.5 s.
2. **The lines**: hooked in and leaning out the hips come in until the hook is within 0.44 m of the
   lines' middle on the boom (`_hips_on_the_lines`); `girth_m` on `Kit_Hook` too and the skeleton's hook
   moved forward by it, so the lines end in the mouth on every build.
3. **The gybe**: the knee's swing round its leg limited (1.8 m/s), the shoulder line turns at 6 rad/s
   instead of snapping when the hands cross, the hips' 0.4 m limit held after the last reach checks too,
   and standing out of a turn the hips stand tall enough for the hands to be no more than 0.15 m above
   the shoulders.
4. **12 kt**: off the plane the hands come up to 0.15 m above the shoulders.
5. No arrays made per tick for the sides in `figure_skeleton.gd`, `figure_hands.gd`, `figure_feet.gd`
   (`stance_values()` and `harness_lines` are read by the tools and the tests only, not per tick).

Also found on the way and mended: the lines' pull dragged the hips past the legs' reach (the legs pulled
them back every tick: a 5 cm shake), a level correction of a steep leg pulled the hips in by 15 cm, the
arm's pull on the hips is capped at 2 cm a tick, the drawn legs and arms are never quite straight (the knee
and the elbow flipped over through a straight limb), the way out from the boom and the body's sink are
eased (the physics' centre of mass and knee give alternate from tick to tick at speed).

Measured (`Game/dev/figure_stance.gd`, open water, medians, starboard / port; before in brackets):

| | 12 kt | 18 kt | 24 kt |
|---|---|---|---|
| Hands above the shoulder line (m) | 0.16 / 0.17 (0.29) | 0.13 / 0.14 (0.28 to 0.29; the review 0.32) | 0.13 / 0.14 (0.28) |
| Hips above the ankles (legs) | 0.87 / 0.88 | 0.73 / 0.74 (0.46) | 0.77 / 0.77 (0.49) |
| Knee front / back | 149 / 160 | 159 to 161 / 155 to 157 (156 / 144) | 164 to 166 / 147 to 152 |
| Hip's angle (front) | 133 | 166 to 171: one line (128 to 130) | 167 to 171 |
| Elbows front / back | 67 to 69 / 70 to 73 | 107 / 112 (146 / 154) | 98 to 114 / 101 to 120 |
| Hook to the lines' middle (m) | 0.58 to 0.60 | 0.48 (0.68 to 0.73) | 0.47 to 0.52 |

The gybe at 18 kt (the reviewer's probe, both tacks): the worst knee tick 4.1 to 4.6 cm (18), the worst
elbow 8.4 to 8.8 cm (12; the hand itself moves 7 to 9 cm in that tick as the rig flips), the hips at most
0.47 to 0.50 m from the physics' centre of mass (0.85). figure_motion (`motion_r1h.csv`): every 99th
percentile within the rule but broad24 (hips 1.23 against 0.58 cm a tick per tick); the gybes and the
pressed cases steadier than before (gybe18 head 3.70 -> 1.13).

Still not right: the arms are bent 100 to 115 degrees planing (the straight body cannot reach further out
under this boom: hands by the face or long arms, not both: the lead's rule puts the hands first); the hook
hangs 0.47 to 0.52 m from the lines (the legs' length stops it at 0.44); at 12 kt the hands are at the nose
with the elbows at about 70 degrees, not at the chest; the lower-boom test shows only a few centimetres and
degrees because the drawn mast alone moves. Sheets: `.screenshots/figure/r1/R1_01_stance_side_ahead_behind.jpg`,
`R1_02_player_camera.jpg`, `R1_03_gybe18_high.jpg`.

## Wave 3 state (the rig measured, the feet in the straps, the seated stance)

Merged at the start: `origin/graphics/overhaul-18dec` (the join of milestone 2) and track B's `74e255c`
(glasses off by default, the helmet, the strap's place on the foot in `kit.strap`, the variety tables).
`tools/check.sh` green after the merges (643 files).

| Section | State |
|---|---|
| 1. The rig measured | done. `Game/dev/figure_stance.gd` (headless) reads the stance and the rig off the skeleton in real sailing (`FigureSkeleton.stance_values()`). The rig stands 15 to 20 degrees more upright than in the videos: rake 18.4 to 18.6 degrees at 18 and 24 kt against 33 to 41, lean 22 to 23 against about 28, the boom at the hands 1.13 to 1.16 m above the deck against about 0.94 m for the videos' stance. Written as FQ9 in `physics_requests_figure.md` |
| 2. The feet in the straps | built: `Game/windsurfer/figure_straps.gd` reads the four straps off the board's `Footstraps` mesh (middle, pad height, the strap's line; checked on `board.glb`); each foot goes under its windward strap, the strap's middle 0.110 m (bare) / 0.120 m (shoes) from the ankle along the foot (track B's `kit.strap`), the front foot turned 15 degrees further toward the bow than square to its strap, the sole tilted down to the rail about the ball (front 19, back 10 degrees), the toes curled onto the pad. Tests: `test_feet_go_under_their_straps`, `test_straps_are_read_from_the_board_model` (test_sailor_figure.gd), the soles' test rewritten (test_skinned_sailor.gd) |
| 3. The seated stance | built: the hips from the hands (`_seated_hips`, `_seated_neck`): the shoulders a comfortable arm's reach from the boom with the hands at the videos' upper end (0.245 m above the shoulder line), the trunk leaning back 22 degrees (10 when the hands work), the front leg kept long, the back leg softer, the legs' reach correcting the hips level; settled into over about 1.5 s in the straps, left at once in a turn. Test: `test_planing_the_sailor_sits_in_the_harness`; wave 1's mapping tests rewritten where they pinned the flat foot (the strap's tilt is the rest now) |
| 4. The elbow, the numbers, the cost | built: the elbow swings round its arm at most 1.8 m/s (`_limit_elbow_swing`); each board's own race number, kit colours, skin, girth and glasses on about one racer in four from its name label or sail colour (`SailorKit.dress_racer`, `WindsurferNode._racer_seed`); a far board sets its bones once a tick and skips `_process`; the bone timers only with `SkinnedSailor.measure_cost`; no new arrays per tick in `_lay_bones` and the harness lines (`harness_points`); one listener for the settings (`WindsurferNode.BOARDS_GROUP`). Test: `test_each_racer_has_a_look_of_its_own` |

Sections 2 and 3 were built together in `figure_skeleton.gd` (the feet in the straps move where the hips
can hang, and the first seated pictures were needed to place the feet's camera): one commit for both.

### The stance measured against the videos (final, `Game/dev/figure_stance.gd`, `.sim_output/stance/final.csv`)

Open water, the autopilot on a beam reach, hooked in with the feet in the straps, medians over 25 s
(18 kt starboard / port, 24 kt starboard / port). Before wave 3 in brackets (18 kt starboard).

| What | Videos | 18 kt | 24 kt | Within? |
|---|---|---|---|---|
| Trunk from the vertical | 5 to 27 | 24.7 / 24.1 (55) | 26.2 / 22.3 | yes |
| Hip's angle, front / back leg | 100 to 125 | 128 / 131, 130 / 127 (136 / 149) | 134 / 123, 129 / 121 | at the top, 3 to 9 above |
| Front knee | 154 to 173 | 156 / 157 (146) | 159 / 158 | yes |
| Back knee | 130 to 155 | 144 / 140 (138) | 126 / 130 | yes, 24 kt at the low end |
| Front elbow | 145 to 169 | 146 / 147 (144) | 143 / 147 | at the low end |
| Back elbow | 115 to 150 | 154 / 157 (159) | 152 / 158 | straighter by 2 to 8 |
| Hips above the ankles (legs) | 0.2 to 0.43 | 0.46 / 0.46 (0.56) | 0.49 / 0.49 | no: 0.03 to 0.06 high (the boom, FQ9) |
| Hips to the feet (legs) | 0.9 to 0.96 | 0.93 / 0.93 (0.91) | 0.91 / 0.91 | yes |
| Leg line above the deck | 12 to 25 | 26.5 / 26.7 (34) | 28.7 / 28.8 | no: 2 to 4 degrees steep |
| Hands above the shoulders (trunks) | 0.03 to 0.49 | 0.56 / 0.57 (0.60) | 0.56 / 0.56 | no: about eye level and a little over (the boom) |
| Harness line (forearms), below level | 1.2, 25 to 30 | 2.7, 54 (2.0, 53) | 2.6 to 2.8, 54 to 59 | no (choice 5 below) |
| Feet apart (legs) | 0 to 0.27 | 0.68 (0.70) | 0.68 | no: the straps are 0.59 m apart |

In the pictures (the research's image-plane measures, `*_angles.txt` beside each game picture): from the
side as video 08, 24 kt port tack, trunk 18 against 27, hip 116 against 120, knees 153 / 120 against 171 /
130, elbows 136 / 149 against 161 / 149, hips 0.48 of a leg over the ankles against 0.26, hands 0.39 of a
trunk above the shoulders against 0.34; from ahead as video 07 (18 kt starboard, t3 run) trunk 21 against
22, hips 0.54 against 0.43, hands 0.42 against 0.22.

### The sheets and what still differs (`.screenshots/figure/real_vs_game/final/`, made by `tools/figure/real_vs_game.sh final`)

- `side_{18,24}kt_{starboard,port}.png` (video 08 at 3.0 s, mirrored for starboard): the game's sailor now
  sits back in the harness with the hip broken, the front leg long and the back knee bent, the arms long
  to a boom by his face. Still different: the hips sit higher and the thighs rise more steeply (the real
  thighs are nearly level), the hands are at eye level rather than the chin, the rig stands much more
  upright (18 against 35 degrees of rake), the real camera is closer (the game's sailor is smaller).
- `ahead_{18,24}kt_*.png` (video 07 at 3.0 s): legs out to the straps, the trunk upright and leaning out,
  the head looking ahead. Still different: the hips higher and less far out, the legs steeper, the boom
  above the head's middle (the real boom is at the chin), the mast leans less (22 against 28 degrees), the
  game's camera is a little higher.
- `feet_ahead_*.png` (video 07's feet sheet) and `feet_side_*.png` (videos 08 and 05): each foot under its
  strap, the toes through, the heel at or over the rail, the sole tilted down to it. Still different: the
  open water wears shoes (the real feet are bare: the warm outfit at Sotavento shows bare feet; not made
  as a sheet), the strap is read against the shoe more than over an instep from these angles, the white
  pads under the feet are the board's (track R).

### The shake (figure_motion, the capsule figure on the same skeleton; wave 1's "after" / wave 3)

`.sim_output/stance/motion_w3d.csv` (the straight cases) and `motion_w3f.csv` (the manoeuvres, after the
reaching hand's limit). "(worse)" is more than 15 % + 0.2 above wave 1.

| case | hips spike max | hips spike p99 | head spike max | head spike p99 | elbow step max L / R |
|---|---|---|---|---|---|
| beam18 | 1.32 / 1.33 | 0.62 / 0.69 | 2.05 / 1.96 | 1.03 / 1.07 | 6.1 / 7.7 |
| beam24 | 1.64 / 1.87 | 0.92 / 1.16 | 2.57 / 2.51 | 1.45 / 1.63 | 9.2 / 9.6 |
| broad18 | 1.87 / 2.51 (worse) | 0.37 / 0.49 | 1.96 / 2.63 (worse) | 0.45 / 0.56 | 5.8 / 2.4 |
| broad24 | 1.11 / 1.58 (worse) | 0.58 / 0.60 | 1.14 / 1.62 (worse) | 0.80 / 0.72 | 8.2 / 3.3 |
| max18 | 4.15 / 4.37 | 2.60 / 2.63 | 4.10 / 4.37 | 2.60 / 2.61 | 7.2 / 3.0 |
| max24 | 5.47 / 5.47 | 2.94 / 2.99 | 5.53 / 5.53 | 3.02 / 3.02 | 8.2 / 4.4 |
| body18 | 1.46 / 2.21 (worse) | 0.88 / 0.88 | 1.45 / 2.19 (worse) | 0.95 / 0.98 | 5.8 / 7.4 |
| tack18 | 2.33 / 2.14 | 0.75 / 0.91 | 3.82 / 3.83 | 1.19 / 1.26 | 6.0 / 7.4 (14.2 before the limit) |
| tack12 | 5.38 / 5.38 | 0.41 / 0.42 | 5.37 / 5.37 | 0.85 / 0.85 | 6.4 / 9.4 |
| gybe18 | 4.41 / 4.41 | 1.36 / 1.52 | 6.54 / 6.54 | 3.70 / 3.70 | 14.3 / 9.6 |
| gybe24 | 4.34 / 4.35 | 1.38 / 1.42 | 6.67 / 6.67 | 2.01 / 2.01 | 8.7 / 8.1 (13.2 before) |

Every 99th percentile is within the rule; four single worst ticks are 0.5 to 0.8 cm above wave 1's (2.2 to
2.6 cm a tick per tick: a smooth movement is 1 to 2, a jump one sees 10 or more), in the slow lake cases
where the feet go in and out of the straps (their places changed). The gybe18 elbow's 14 cm comes at 33.25 s
where the shoulder itself moves 10 cm in a tick as the body turns round: not mended.

### Choices made (wave 3, where I would have asked)

1. **The hands at the top of the videos' range** (0.49 of a trunk above the shoulders, about eye level)
   instead of the median (0.25, between chin and nose): with this rig's boom 0.2 m higher than the videos'
   (FQ9), the median left the hips 0.54 of a leg up with the arms bent to 95 degrees, or (for straight
   arms) the trunk leaning 44 degrees, the plank again. At the top the hips come down to about 0.46 of a
   leg, the trunk 23 to 28 degrees, the arms nearly straight.
2. **The front foot 15 degrees past square to its strap**: the board's front strap is turned only 10
   degrees (track R's builder); the front foot of a slalom sailor points more toward the bow (video 08
   shows it in profile from ahead of the beam; the research's own estimate 30 to 45). 25 degrees in all
   is still well inside the strap's 17 cm span.
3. **Shoes sit 1 cm less deep**: the board's strap is 5.2 cm high inside at its middle; the bare instep
   under it is 5.6 cm (4 mm into the strap's padding), the shoe's 6.7 cm. 1 cm back toward the toes the
   shoe's top is as high as the bare foot's under the strap (track B's `foot_top_behind_ball_m`).
4. **The seat settles over 1.5 s and only in the straps**: a seat share that followed the lean tick by
   tick shook the hips (figure_motion, gybe18 hips' spike p99 1.4 -> 6.5 cm).
5. **The harness lines stay long** (2.6 to 2.8 forearms, 53 to 60 degrees below level; the videos 1.2
   forearms, 25 to 30): the hook rides with the hips, which this boom holds 0.74 m below the hands.
   Shortening them would pull the hips up toward the boom and the hands over the head again.
6. **The feet stay 0.59 m apart** (0.68 of a leg; the videos: close together): the board's straps are that
   far apart (BoardConfig, the builders); the feet are in the straps.
7. **The seated stance only hooked in**: unhooked (the slow lake cases) the body stands as before; blending
   the seat in at small leans shook the gybes (hips' p99 1.4 -> 4.4 to 5.9 cm).
8. **The racer's look from the name label, else the sail's colour** (hash, seeded generator); the player's
   own board at sea, with neither, keeps track B's default look (number 7). The build's height is not
   varied: the skeleton's lengths come from the physics' sailor; only the girth (a shader number) is.
9. **figure_motion measures the capsule figure** (`detailed_sailor = false`): it reads the capsules' parts,
   which are laid on the same skeleton; with the detailed body as the default it had read nothing.

### Left for the next wave

- The hips 0.03 to 0.06 of a leg high, the hands at eye level, the harness lines long: all from the boom's
  height (FQ9). If the physics rakes the rig to the videos' 33 to 41 degrees, lower
  `SEAT_HANDS_ABOVE_SHOULDERS_M` toward the videos' median (0.126 m) and the hips come down by themselves.
- The gybe18 elbow step (14 cm while the shoulder turns 10 cm in a tick), the foot's step heights when the
  feet leave the straps (the strap pads are lower than the physics' feet height at the tail).
- The warm outfit's bare feet in a feet sheet (Sotavento), and a picture sheet of twelve racers' looks.
- The fleet's cost with 21 boards (F3.2) was not measured; a far board now skips its per-frame bones.

Before any change (`.sim_output/stance/before.txt`, the CSV next to it): hips 0.50 to 0.58 of a leg above
the ankles at 18 and 24 kt (target 0.2 to 0.43), the hip's angle 129 to 144 (100 to 125), the trunk 47 to
59 degrees from the vertical (5 to 27), the front knee 142 to 153 (154 to 173), the hands 0.56 to 0.63 of
a trunk above the shoulders (0.03 to 0.49), i.e. 3 to 3.6 times the chin-to-nose span above the chin, the
harness line 1.9 to 2.2 forearms long (about 1.2) and 53 to 63 degrees below level (25 to 30), the feet
0.70 of a leg apart (the straps' own distance, 0.59 m).

## Wave 2 state (F2.1 the skinned sailor, F2.2 the kit)

Merged at the start: `origin/graphics/overhaul-18dec` and track B's wave 1 (8de216e); during the work, on
the lead's word, track B's wave 2 (1c6681d: the hand and toe poses, the tube's place in the hand, the
hook's mouth, the eight kit parts).

| Task | State |
|---|---|
| F2.1 the skinned sailor | done. `Game/windsurfer/skinned_sailor.gd` lays track B's body on `FigureSkeleton`'s joints once a tick and sets the bones every drawn frame between the last two solved poses; `SailorFigure.detailed` (default on) chooses it or the capsules; the fall carries the whole body, the rise unfolds the bones from how they lay. `test_skinned_sailor.gd` 12 tests green (9 for F2.1); `test_sailor_figure.gd` 9 green with both bodies; `figure_interp_check.gd` passes on the bones and fails as it should with `--bones_once_a_tick` |
| F2.2 the kit | done. `Game/windsurfer/sailor_kit.gd`: warm at Sotavento, cold elsewhere, found by walking up to the sailing scene; the wetsuit's numbers and the Kit_* parts per outfit; the lycra in the race's colour; Settings > Graphics > Detailed sailor (on by default, switches the figure live). 3 kit tests in `test_skinned_sailor.gd`, 1 in `test_game_settings.gd` |

F2.1 and F2.2 went into one commit: the kit's lines sit in the same functions of `sailor_figure.gd` and
`windsurfer.gd` as the body's, and F2.2 was written while F2.1's pictures were being taken. F2.1's own
tests were green before any F2.2 code (commit 4851943 was the first F2.1 step).

### F2.1: the done-when, with the numbers

- Each mapped bone's origin on its joint within 1 cm (pelvis, shoulders, elbows, wrists, hips, knees,
  ankles; the spine bones on `spine_point(t)` with their rest offset), on both tacks, at 12 and 18 kt and
  for a 1.9 m sailor (one even scale): green, read back from the `Skeleton3D`.
- No bone scaled or sheared (axes unit long and square within 1e-3, determinant 1, pose scale 1): green.
- The hands: the boom's centre (track B's `tube_centre`) within 2 cm of the boom's windward arm; the
  soles: heel, middle and ball on the foot's plane and on the deck within 1.5 cm; both tacks, planing and
  standing: green.
- A tack, a gybe, a fall and its waterstart (the game's own windsurfer node, 12 to 30 s each): no error,
  every bone a number, no bone moving further in a tick than the old figure's parts (middles and ends of
  the capsules) in their largest tick + 1 cm, no finger + 5 cm. Largest steps: tack bone 0.143 m against
  the old parts' 0.147; gybe 0.166 against 0.163; fall 0.390 against 0.390 (the fall's first tick,
  both). Green.
- `test_sailor_figure.gd` with the detailed body on and off: green (9 tests, each run for both).
- `figure_interp_check.gd` reads the bones (hand, forearm, foot, head, pelvis, a finger, the toes): at 145
  frames a second no bone took one place for a whole tick and at most 2 of 56 ticks had one frame carrying
  over 75 % of the tick's movement; exit 0. With `--bones_once_a_tick` every bone holds one place in
  98 to 100 % of the ticks: exit 1.
- The cost, one board (`figure_interp_check.gd`, headless, the board's own clock): the board's visuals
  0.252 ms a tick with the capsules, 0.277 ms with the detailed body (the bones' laying 0.092 ms of it);
  the bones' drawing 0.019 ms a frame. The sailing scene (`main.tscn --measure=12`, 100 fps cap, the
  defaults, the orbit camera): visuals 0.33 -> 0.34 ms a tick, the frame's scripts 0.34 -> 0.33 ms, the
  graphics card 0.71 -> 1.14 ms a frame (the skinned body with its kit, 27 000 + 9 000 triangles, against
  the capsules). The rig view's own GPU print comes before the scene has settled (5 draw calls) and says
  nothing about the figure, so the main scene's number is the one to read. The fleet's cost is wave 3.

### Choices made (where I would have asked)

1. **The skeleton's hand is as long as the model's grip** for the detailed body: `FigureSkeleton.hand_m`
   = 0.106 m (the wrist to track B's `tube_centre`), not `HAND_RATIO`'s 0.061 m, so the boom runs through
   the fingers and the wrist stays on the skeleton's wrist. The capsule figure keeps 0.061. The arms
   reach 4.5 cm further, so the two bodies' poses differ a little; `test_figure_physics_body.gd` (the
   skeleton's mappings, wave 1) now runs on the capsule figure, the tests' reference: with the longer
   hand, the fully hiked 18 kt drop leaves the knees 0.05 degrees less bent instead of more.
2. **The harness lines end at the model's hook** (`kit.hook.mouth`, through `FigureSkeleton.hook_offset`
   in the pelvis's axes), 3.9 cm in front of the capsule figure's hook, which lies inside this body's
   belly. `HOOK_FORWARD_M` stays 0.13 for the capsules.
3. **The hand's turn**: the tube's centre on the line from the wrist to the skeleton's hand point, the
   tube's axis along what the hand holds; the thumbs toward each other on the boom (both hands overhand,
   palms down: `research/hands_grip.md`), up on the mast, toward the other hand when free; eased to a new
   hold at 20 rad/s (a hand that let go swung round in one tick otherwise).
4. **The knee's and the elbow's hinge** at rest is the lower bone's own x axis (the rig's bending axis),
   not the plane of the rest bend: the knee is bent only 7 degrees at rest and its plane is 16 degrees off.
5. **Where the figure sails**: up the node tree to the sailing scene: a `spot` property holding a `Spot`
   (SpotSailing: its `id`), a script named `SilvaplanaSailing` (the lake), else the open water. AI boards
   are added beside the player's board, LAN puppets to the scene, so all find it.
6. **The setting switches live**: a change of Settings > Graphics > Detailed sailor builds every board's
   figure again (`WindsurferNode._on_settings_changed`).
7. **The manoeuvre test compares with the old figure's largest tick**, not tick by tick: with the longer
   hand an elbow that swings over in a regrip does so a tick or two apart in the two bodies.
8. **The race number** stays track B's default (7 on every lycra): nothing in the figure knows a board's
   number without reading `Game/race/`.

### Found and left (for the lead, track B or wave 3)

- `VisualMath.lay_segment` scales in the parent's axes (`Basis.scaled`), so a tilted piece is skewed: the
  harness lines fanned out from the boom (in the wave 1 pictures too). Fixed for the lines with a new
  `lay_rod`; `lay_segment` itself is left (visual_math.gd is "adding only"), nothing else uses it.
- The skeleton's elbow swings over in a gybe and a tack when a hand lets go or regrips: up to 11 to 17 cm
  in a tick (`FigureHands`/`_place_arms`, both bodies; the forearm turns up to 142 degrees in that tick).
  The bones follow their joints, so the detailed body shows it too. For F3.1 (manoeuvres).
- Kit parts are shown or hidden per outfit; the shoes and the bare feet come out right in the pictures.
  A small patch of vest through the lycra with the arms up is track B's known point.
- Not verified: how it looks in motion on a person's screen (the interpolation check is headless).

### Pictures (`.screenshots/` in this folder; git ignores it)

- Capture set: `.screenshots/overhaul/f2_before/` (the capsule figure) and `f2_final/` (`figure/` sheets
  at 12, 18, 24 kt, tack, gybe, fall; `motion/` sequences, `gybe_close.png`; `sheets/`), side by side in
  `.screenshots/overhaul/compare_f2_before_f2_final/` (`figure_01..09`, `motion_01..06`). `f2_after/` is
  an earlier set taken while F2.2 was being written.
- Close-ups: `.screenshots/f2/try2_close_t014.0.png` (hands on the boom, front hand, feet, front foot,
  shoulders, close), made with `figure_view.gd --views=hands,front_hand,feet,front_foot,shoulders,close`.
- Spots: `.screenshots/f2/spots/sotavento_windward.png` (short suit, bare feet), `lake.png` (full suit,
  shoes).

## State

| Task | State |
|---|---|
| F1.1 the body shows the physics' body | done: a test per field on both tacks (`Game/tests/unit/test_figure_physics_body.gd`, 16 tests, green; `test_sailor_figure.gd` 9 green); shake at the baseline except max24's worst tick (below); sheets at 12, 18, 24 kt |
| F1.2 near falls and air | done: tests for each share, the smooth return and the tuck; sequences of a near catapult, a near fall back and a jump (forced) |

F1.1 and F1.2 went in one code commit: both live in the same reader of the physics' body
(`FigureBodyCues`) and the same hip target, and were built and measured together.

Next: wave 2 (F2.1, F2.2) lays the detailed body on these joints; the list of what the skeleton gives
is near the end.

## Pictures (`.screenshots/overhaul/figure_after/` in this folder; git ignores it)

Made with the dev view (a window opens for seconds), from the repo root with `GODOT` set:
`tools/godot.sh --path Game --resolution 1280x720 --audio-driver Dummy res://dev/figure_view.tscn -- --settings=defaults <options>`,
options per picture: `--wind=12|18|24 --times=6,14,22 --out=<dir>/fig_<kt>kt`;
`--wind=24 --times=14,14.2,14.4,14.6,14.8,15.0 --sequence=close --out=<dir>/chop24`;
`--wind=18 --start=14 --force=lee_fall_share:0.95 --force_from=1 --force_until=2 --times=0.8,1.3,1.8,2.2,2.6,3.2 --sequence=close`
(the same with `windward_fall_share:0.95`, and `launch_coupling:1 --force_until=2.5` for the jump);
`--force=harness_tension_n:0 --force_from=0 --force_until=9 --times=1.5` (unhooked). The "before" sheets
are the lead's capture set, `.screenshots/overhaul/before/figure/` in the lead's folder, with the same
options.

- `fig_12kt_t006.0/014.0/022.0.png`, `fig_18kt_*`, `fig_24kt_*`: six cameras each. At 12 kt the figure
  is not hooked in (396 N, lean 0.27) and its arms carry the pull: elbows bent and out (before: lower
  elbows). At 18 and 24 kt, hooked in and hiked out, the sheets look like before (the arms already
  long, the press 0).
- `fig_18kt_port_t014.0.png`: port tack.
- `chop24_close.png`: 24 kt, 0.2 s apart (the knee give, -0.022 to +0.023 m, in the hips).
- `nearfall_lee_close.png`, `nearfall_windward_close.png`, `jump_close.png`: forced shares (the label on
  each view says what); fully hiked at 18 kt the sink and the tuck are small (the stretched pose).
- `unhooked_t001.5.png`: forced harness tension 0: arms at work (0.82), the loop hanging.
- `toes_t001.5.png`: forced toes press; the camera frames the torso, so the feet's tilt is not seen
  well (numbers and tests only).

## What was built

New `Game/windsurfer/figure_body_cues.gd` (`FigureBodyCues`): reads the physics' body every tick and
eases it in the simulation's time (snaps after a gap over 0.5 s, as the rest of the figure). The
skeleton (`figure_skeleton.gd`) shares it out over the joints; `sailor_figure.gd` draws the feet with
toes and the harness lines as curves; `figure_motion.gd` logs every drawn quantity's range
(`--ranges=<csv>`) and has three gusty cases (`gust12`, `gust18`, `gust24`); `figure_view.gd` can make a
near fall or a jump happen for the picture (`--force=field:value`, `--label`). Mappings and their
sources: `sources_figure.md`. Wishes for the physics: `physics_requests_figure.md`.

- **The trap kept**: `knee_bend_m`, `hang_back_m`, `one_body_drop_m` and `pulled_in_m` already move
  the centre of mass the hips follow. Nothing adds them to the hips again: unhooked and standing the
  hips' target is exactly the old one (`com - 0.06`). They change how the joints share the motion:
  where the minimum height held the hips up (hiked out), the knees' give and a share of the drop now
  reach the hips; the arms' length; the reach the upper body may take when it sinks.
- **Knees**: the give in the hips, hiked out too (it never reached them before when the minimum
  height held). Half hiked out the knees bend for it (test: +5 deg or more for 6 cm); fully hiked on
  flat water the figure is stretched between a straight front leg and long arms, so the hips sink
  round the front foot and the knees hardly change. In the lake's chop at 24 kt the front knee runs
  24 to 84 degrees (p5 to p95) over a case.
- **Arms**: long hiked out (as before), less long when the hands carry the pull instead of the
  harness (the arms at work), less so when the body hangs back on them, bent when the sail pulls the
  body in, locked against a catapult, pulled in against a fall back. The elbows go out with the work.
- **Feet**: pitch, roll and toe bend from the toes-or-heels press (`rail_press` toward leeward,
  `feet_roll_press`), more on the foot with the weight (`Telemetry.back_foot_share`); the ankle rises
  with the tilt; the capsule foot has its toes as a part of their own that bends at the ball.
- **Harness lines**: straight from the boom to the hook under tension, a small sag below 400 N, a
  hanging loop (0.76 m, swinging) when not hooked in, a twitch on a jolt.
- **Near falls (F1.2)**: `lee_fall_share`, `windward_fall_share`, `tipping_share` from half the limit:
  the body sinks 8 cm toward the feet, the head goes back (catapult) or forward (fall back), the arms
  stay long or pull in, the elbows go out (tipped). Up in about a third of a second, back in about
  half a second, without a jump (test: under 1 cm a tick).
- **Air (F1.2)**: the legs tuck (0.15 m toward the feet) once the launch coupling has stayed above 0.7
  for 0.2 s (full at 0.5 s); the landing is the physics' knee give.

## Choices made (where I would have asked)

1. **Arms longer when hanging back, standing: tried and dropped** (`HANG_BACK_ARMS_TRIED`). Making the
   arms long by `hang_back_m` alone (standing at low speed the physics hangs the body back 0.1 to
   0.3 m) made the hips shake between the arms' and the legs' reach: `figure_motion` broad18 hips'
   spike 1.8 -> 7.6 cm, body18 1.4 -> 6.9, max24 4.4 -> 9.9. A cap at 0.4 still shook (broad18 1.9,
   body18 3.0, gybe24 head 6.5 -> 5.7 p99 1.7 -> 3.8). The arms now take their length from the hike as
   before, and the hang-back only eases the work bend (a body hanging back on its arms keeps them
   straighter). Back to the baseline in all five cases.
2. **The air from the coupling's duration, not its value**: in the lake's chop at 24 kt the launch
   coupling is above 0.5 on a third of the ticks (the hull skips from crest to crest); a tuck from the
   value pumped the hips by up to 15 cm at the chop's rhythm.
3. **The line's twitch also from the tension's rise**: `harness_jolt_n` is always 0 in the game (the
   harness rope is off, `harness_line_stiffness_n_m = 0`), so the eased tension rising faster than
   1500 N/s twitches the line too.
4. **The toes' press from `rail_press` and `feet_roll_press`, not `Telemetry.toes_share`**: the
   physics' feet moment swings from -1 to +1 tick by tick (99 % of ticks moving, p5 -1, p95 +1 at
   beam24); eased it is kept in the range table only.
5. **The trunk's lean in a brace through the arms' length, not the torso's pole**: tilting the pole
   toward or away from the sail does not move the neck in the plane of the body (the pole's part along
   the hips-to-hands line drops out), so it was removed.
6. **The knee give in the vertical, the brace and the tuck toward the feet**: the give along the legs
   slid the hips up round a straight front leg when fully hiked; the tuck straight down did not bend
   the knees at all there.

## Shake: figure_motion before and after

`tools/godot.sh --headless --no-header --path Game -s res://dev/figure_motion.gd -- --out=<csv> --ranges=<csv>`,
all cases, on the untouched code first (`before`, 18 December 2026) and on this branch (`after`). In cm per
tick (step) and cm per tick per tick (spike: a smooth movement is 1 to 2, a jump you see 10 or more), the
hips (pelvis) and the head, in the board's axes. "(worse)" marks more than 15 % + 0.2 above the baseline.
The gybes, tack18, broad24 and max24 from the last run after the foot tilt's final easing.

| case | hips step max | hips spike max | hips spike p99 | head step max | head spike max | head spike p99 |
|---|---|---|---|---|---|---|
| beam18 | 2.42 / 2.47 | 1.33 / 1.32 | 0.68 / 0.62 | 4.22 / 4.19 | 2.08 / 2.05 | 1.10 / 1.03 |
| beam24 | 3.97 / 4.03 | 1.59 / 1.64 | 0.91 / 0.92 | 6.70 / 6.74 | 2.52 / 2.57 | 1.46 / 1.45 |
| broad18 | 2.26 / 2.26 | 1.78 / 1.87 | 0.49 / 0.37 | 2.17 / 2.13 | 1.86 / 1.96 | 0.53 / 0.45 |
| broad24 | 2.35 / 2.79 | 1.07 / 1.11 | 0.56 / 0.58 | 3.81 / 3.94 | 1.18 / 1.14 | 0.79 / 0.80 |
| max18 | 3.49 / 3.31 | 5.04 / 4.15 | 3.54 / 2.60 | 3.67 / 3.99 | 5.01 / 4.10 | 3.55 / 2.60 |
| max24 | 3.59 / 4.50 (worse) | 4.43 / 5.47 (worse) | 2.80 / 2.94 | 4.72 / 5.27 | 4.55 / 5.53 (worse) | 2.88 / 3.02 |
| maxmap | 2.92 / 2.81 | 1.88 / 2.31 | 1.17 / 1.17 | 3.84 / 3.67 | 2.03 / 2.25 | 1.18 / 1.18 |
| broadmap | 2.29 / 2.29 | 1.28 / 1.28 | 0.65 / 0.65 | 3.68 / 3.66 | 1.95 / 1.95 | 1.01 / 1.01 |
| beammap | 2.33 / 2.40 | 1.11 / 1.09 | 0.57 / 0.56 | 3.92 / 3.92 | 1.79 / 1.76 | 0.89 / 0.86 |
| body18 | 3.69 / 3.71 | 1.41 / 1.46 | 0.85 / 0.88 | 5.30 / 5.34 | 1.40 / 1.45 | 0.90 / 0.95 |
| body24 | 14.11 / 14.16 | 14.15 / 14.21 | 1.20 / 1.22 | 17.50 / 17.65 | 17.52 / 17.67 | 1.24 / 1.33 |
| tack18 | 4.04 / 2.97 | 4.37 / 2.33 | 0.74 / 0.75 | 6.34 / 4.68 | 4.37 / 3.82 | 1.35 / 1.19 |
| tack12 | 5.14 / 5.13 | 5.38 / 5.38 | 0.42 / 0.41 | 5.48 / 5.48 | 5.36 / 5.37 | 0.81 / 0.85 |
| gybe18 | 4.37 / 4.27 | 4.46 / 4.41 | 1.41 / 1.36 | 9.88 / 9.95 | 6.40 / 6.54 | 3.10 / 3.70 |
| gybe24 | 5.12 / 5.06 | 4.17 / 4.34 | 1.37 / 1.38 | 7.19 / 7.34 | 6.52 / 6.67 | 1.73 / 2.01 |
| water18 | 35.47 / 35.45 | 35.56 / 35.53 | 1.51 / 1.51 | 39.36 / 39.25 | 39.46 / 39.35 | 1.68 / 1.67 |

One case is worse: **max24** (Max's settings: toes and back foot pressed 100 % on a broad reach at 24 kt,
the board stalled and the sailor standing slowly): its single worst tick, 5.5 against 4.4 cm, is the back
leg at its reach limit (the known spot of the sailor polish report, section 5, "standing slowly with the
back foot pressed the hips still move a few centimetres a tick"); its 99th percentile is within 5 %. The
same worst tick came with the old arms (5.6) and without the feet's tilt (5.2, at another moment): any
small change moves where the legs hit their reach in that case. Everywhere else the hips and the head
are at the baseline or steadier (tack18: 4.4 -> 2.3 cm worst spike).

## Range of every drawn quantity in real sailing (rule 12)

The same run, `--ranges`: per case p5 .. p95 (min .. max) and the share of ticks away from rest (0 for the
shares, forces and the feet's and head's angles; the case's median for the joints' angles). Cases: a beam
reach in the lake's own gusts and chop at 12, 18 and 24 kt (`gust12`, `gust18`, `gust24`), the steady
24 kt beam reach (`beam24`), a tack and a gybe at 18 kt, and Max's pressed broad reach at 24 kt (`max24`).
Rows starting `sim.` are the physics' own fields.

| quantity | gust12 | gust18 | gust24 | beam24 | tack18 | gybe18 | max24 |
|---|---|---|---|---|---|---|---|
| sim.knee_bend_m | -0.021..0.029 (-0.032..0.065) 74% | -0.071..0.057 (-0.123..0.092) 94% | -0.068..0.070 (-0.122..0.167) 88% | -0.061..0.073 (-0.114..0.126) 92% | -0.058..0.066 (-0.086..0.109) 91% | -0.036..0.052 (-0.056..0.150) 65% | -0.058..0.067 (-0.172..0.272) 81% |
| sim.leg_sway_m | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.hang_back_m | 0.017..0.225 (-0.149..0.290) 99% | 0.335..0.495 (0.243..0.538) 100% | 0.115..0.535 (-0.019..0.636) 100% | 0.129..0.495 (0.009..0.680) 100% | -0.073..0.453 (-0.181..0.510) 96% | 0.140..0.491 (0.018..0.548) 100% | 0.233..0.592 (0.123..0.763) 100% |
| sim.one_body_drop_m | 0.000..0.000 (0.000..0.000) 0% | 0.022..0.061 (0.000..0.074) 98% | 0.000..0.064 (0.000..0.111) 19% | 0.000..0.000 (0.000..0.127) 2% | 0.000..0.019 (0.000..0.044) 7% | 0.000..0.061 (0.000..0.094) 25% | 0.000..0.085 (0.000..0.257) 32% |
| sim.pulled_in_m | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.007 (0.000..0.011) 10% | 0.000..0.015 (0.000..0.069) 11% | 0.000..0.018 (0.000..0.035) 15% | 0.000..0.001 (0.000..0.001) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.rail_press | -0.235..0.255 (-0.302..0.348) 65% | 0.000..0.000 (-0.075..0.077) 4% | -0.082..0.060 (-0.200..0.212) 27% | -0.073..0.104 (-0.142..0.226) 24% | -0.276..0.263 (-0.312..0.263) 58% | -0.526..0.323 (-0.526..0.526) 63% | -0.414..0.376 (-0.526..0.402) 87% |
| sim.trim_press_m | 0.000..0.026 (0.000..0.044) 13% | -0.225..-0.225 (-0.225..-0.225) 100% | -0.225..-0.199 (-0.225..-0.178) 100% | -0.225..-0.167 (-0.225..-0.152) 100% | -0.225..0.028 (-0.225..0.050) 74% | -0.225..0.000 (-0.225..0.021) 88% | -0.225..-0.053 (-0.225..0.000) 98% |
| sim.feet_roll_press | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.082..0.859 (0.000..1.000) 97% |
| sim.feet_pitch_press | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.138..1.000 (0.000..1.000) 98% |
| sim.back_foot_share | 0.000..0.337 (0.000..0.456) 11% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.044 (0.000..0.080) 27% | 0.000..0.098 (0.000..0.123) 27% | 0.000..0.413 (0.000..0.466) 17% | 0.000..0.294 (0.000..0.416) 18% | 0.134..1.000 (0.000..1.000) 96% |
| sim.toes_share | -0.500..0.416 (-0.739..1.000) 99% | -1.000..1.000 (-1.000..1.000) 100% | -1.000..1.000 (-1.000..1.000) 100% | -1.000..1.000 (-1.000..1.000) 99% | -1.000..0.833 (-1.000..1.000) 99% | -0.571..0.705 (-0.997..0.962) 100% | -0.999..1.000 (-1.000..1.000) 100% |
| sim.harness_tension_n | 189..363 (169..460) 100% | 674..882 (445..1020) 100% | 344..799 (117..1122) 100% | 302..744 (107..909) 100% | 0..756 (0..869) 95% | 153..449 (51..496) 100% | 230..520 (151..713) 100% |
| sim.harness_jolt_n | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.hand_force_n | 221..382 (177..467) 100% | 674..892 (446..1023) 100% | 347..813 (120..1132) 100% | 304..766 (112..939) 100% | 172..766 (20..897) 100% | 170..449 (81..497) 100% | 247..525 (163..721) 100% |
| sim.lee_fall_share | 0.000..0.126 (0.000..0.230) 54% | 0.000..0.154 (0.000..0.274) 60% | 0.000..0.177 (0.000..0.309) 58% | 0.000..0.198 (0.000..0.302) 53% | 0.000..0.126 (0.000..0.312) 62% | 0.000..0.087 (0.000..0.115) 46% | 0.000..0.179 (0.000..0.246) 35% |
| sim.windward_fall_share | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.048) 1% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.125) 1% |
| sim.tipping_share | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.115 (0.000..0.319) 44% | 0.000..0.149 (0.000..0.586) 29% | 0.000..0.142 (0.000..0.597) 27% | 0.000..0.143 (0.000..0.300) 20% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.111 (0.000..0.813) 10% |
| sim.launch_coupling | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.803 (0.000..0.984) 36% | 0.000..0.832 (0.000..0.984) 37% | 0.000..0.881 (0.000..0.991) 35% | 0.000..0.225 (0.000..0.736) 10% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.rider_pitch_rate_rads | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.rider_roll_rate_rads | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| sim.lean | 0.165..0.235 (0.137..0.263) 100% | 0.856..0.939 (0.822..0.965) 100% | 0.375..0.892 (0.237..0.937) 100% | 0.339..0.734 (0.242..0.801) 100% | -0.721..0.923 (-0.787..0.965) 100% | -0.195..0.020 (-0.223..0.115) 97% | -0.160..0.323 (-0.196..0.366) 100% |
| knee_give_m | -0.021..0.029 (-0.032..0.065) 74% | -0.071..0.057 (-0.123..0.092) 94% | -0.068..0.070 (-0.122..0.167) 88% | -0.061..0.073 (-0.114..0.126) 92% | -0.058..0.066 (-0.086..0.109) 91% | -0.036..0.052 (-0.056..0.150) 65% | -0.058..0.067 (-0.172..0.250) 81% |
| knee_front_deg | 19..70 (13..103) 96% | 24.5..40.7 (21.6..53.7) 88% | 22.1..81.3 (18.7..92.2) 99% | 23.5..83.8 (19.8..89.9) 98% | 21..86 (11..104) 97% | 21..100 (2..109) 97% | 30..86 (8..106) 99% |
| knee_back_deg | 35.5..79.8 (17.6..87.1) 93% | 19.5..45.3 (17.2..53.2) 97% | 19.9..66.3 (15.5..77.0) 97% | 20.0..68.2 (16.5..75.3) 98% | 19.2..91.0 (14.5..100.0) 99% | 18.9..81.0 (1.7..91.9) 85% | 11.6..28.8 (1.7..50.9) 80% |
| hang_back_share | 0.076..0.741 (0.000..0.942) 99% | 0.999..1.000 (0.925..1.000) 100% | 0.429..1.000 (0.142..1.000) 100% | 0.494..1.000 (0.213..1.000) 100% | 0.002..1.000 (0.000..1.000) 92% | 0.453..1.000 (0.156..1.000) 100% | 0.781..1.000 (0.448..1.000) 100% |
| drop_m | 0.000..0.000 (0.000..0.000) 0% | 0.025..0.058 (0.005..0.069) 100% | 0.000..0.060 (0.000..0.090) 24% | 0.000..0.001 (0.000..0.088) 3% | 0.000..0.018 (0.000..0.036) 9% | 0.000..0.058 (0.000..0.079) 27% | 0.000..0.078 (0.000..0.196) 40% |
| pulled_in_share | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.028 (0.000..0.039) 33% | 0.000..0.061 (0.000..0.255) 42% | 0.000..0.067 (0.000..0.127) 31% | 0.000..0.002 (0.000..0.003) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| trunk_lean_deg | 3.3..58.6 (0.2..72.3) 98% | 21.8..37.2 (14.1..43.1) 89% | 1.8..32.4 (0.0..52.5) 96% | 1.4..25.6 (0.1..45.5) 96% | 2.5..43.7 (0.3..47.8) 96% | 3.3..39.7 (1.2..41.4) 98% | 7.4..43.8 (0.4..48.6) 93% |
| body_line_deg | 57.7..80.5 (54.0..86.2) 92% | 41.2..53.5 (36.8..57.1) 82% | 46.6..82.7 (37.7..89.6) 98% | 55.0..84.1 (45.2..89.7) 97% | 43.3..82.8 (39.2..88.9) 96% | 58.4..84.4 (56.2..89.6) 91% | 63.4..85.6 (59.3..89.5) 98% |
| arm_extension | 0.145..0.217 (0.106..0.249) 100% | 0.922..1.000 (0.875..1.000) 100% | 0.421..0.978 (0.198..1.000) 100% | 0.359..0.832 (0.221..0.922) 100% | 0.000..0.935 (0.000..0.986) 88% | 0.000..0.157 (0.000..0.181) 83% | 0.020..0.381 (0.006..0.422) 100% |
| arms_work | 0.699..1.000 (0.552..1.000) 100% | 0.000..0.398 (0.000..0.712) 77% | 0.000..0.575 (0.000..1.000) 81% | 0.000..0.604 (0.000..1.000) 83% | 0.000..1.000 (0.000..1.000) 90% | 0.548..1.000 (0.243..1.000) 100% | 0.000..1.000 (0.000..1.000) 94% |
| arms_n | 222..379 (183..454) 100% | 15..144 (6..225) 100% | 22..189 (8..527) 100% | 23..197 (8..463) 100% | 15..592 (5..687) 100% | 183..442 (103..486) 100% | 35..512 (11..600) 100% |
| harness_n | 0.000..0.000 (0.000..0.000) 0% | 703..857 (538..902) 100% | 363..797 (0..873) 99% | 307..724 (0..779) 98% | 0..772 (0..824) 72% | 0.000..0.000 (0.000..0.000) 0% | 0..365 (0..475) 16% |
| elbow_front_deg | 68..103 (31..117) 96% | 2.0..53.9 (2.0..66.7) 95% | 2..91 (2..113) 98% | 2..90 (2..101) 98% | 33..98 (2..114) 98% | 57..126 (2..139) 97% | 75..124 (68..137) 98% |
| elbow_back_deg | 50..90 (2..104) 97% | 2.0..47.4 (2.0..61.3) 96% | 2.0..80.1 (2.0..98.9) 98% | 2.0..78.8 (2.0..88.5) 98% | 2..109 (2..152) 98% | 2..87 (2..130) 99% | 2.0..38.2 (2.0..61.5) 15% |
| elbow_out | 0.974..1.200 (0.864..1.200) 100% | 0.450..0.749 (0.450..0.984) 100% | 0.450..0.881 (0.450..1.200) 100% | 0.450..0.903 (0.450..1.200) 100% | 0.450..1.200 (0.450..1.200) 100% | 0.861..1.200 (0.632..1.200) 100% | 0.450..1.200 (0.450..1.200) 100% |
| toes_press | -0.236..0.231 (-0.340..0.300) 78% | -0.000..0.007 (-0.049..0.060) 8% | -0.042..0.070 (-0.218..0.177) 51% | -0.091..0.065 (-0.221..0.122) 36% | -0.273..0.023 (-0.304..0.067) 73% | -0.211..0.526 (-0.519..0.526) 69% | 0.122..0.877 (0.027..0.963) 100% |
| foot_front_pitch_deg | -0.956..1.547 (-1.429..2.125) 41% | -0.003..0.083 (-0.237..0.531) 0% | -0.257..0.641 (-1.284..1.687) 10% | -0.504..0.596 (-1.298..1.151) 11% | -1.567..0.139 (-1.704..0.620) 29% | -0.8..4.9 (-5.1..5.2) 45% | 0.4..6.2 (0.1..8.1) 94% |
| foot_back_pitch_deg | -1.421..2.464 (-1.960..3.168) 52% | -0.002..0.049 (-0.139..0.312) 0% | -0.151..0.377 (-0.755..0.992) 4% | -0.297..0.365 (-0.763..0.677) 6% | -1.615..0.179 (-2.206..0.365) 30% | -1.5..4.4 (-4.1..6.9) 46% | 0.8..8.7 (0.2..12.2) 98% |
| foot_front_roll_deg | -0.956..1.547 (-1.429..2.125) 41% | -0.003..0.083 (-0.237..0.531) 0% | -0.257..0.641 (-1.284..1.687) 10% | -0.504..0.596 (-1.298..1.151) 11% | -1.567..0.662 (-1.567..1.704) 29% | -2.2..4.9 (-3.4..5.2) 45% | 0.4..6.2 (0.1..8.1) 94% |
| foot_back_roll_deg | -0.355..0.616 (-0.490..0.792) 9% | -0.000..0.012 (-0.035..0.078) 0% | -0.038..0.094 (-0.189..0.248) 0% | -0.074..0.091 (-0.191..0.169) 0% | -0.230..0.246 (-0.529..0.552) 2% | -0.807..1.278 (-4.436..3.047) 26% | 0.203..2.168 (0.054..3.044) 84% |
| toe_bend_back_deg | 0.000..2.464 (0.000..3.168) 31% | 0.000..0.049 (0.000..0.312) 0% | 0.000..0.377 (0.000..0.992) 3% | 0.000..0.365 (0.000..0.677) 3% | 0.000..0.179 (0.000..0.365) 0% | 0.0..4.4 (0.0..6.9) 36% | 0.8..8.7 (0.2..12.2) 98% |
| weight_back_foot | 0.000..1.000 (0.000..1.000) 87% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.044 (0.000..0.080) 27% | 0.000..0.097 (0.000..0.121) 28% | 0.000..1.000 (0.000..1.000) 44% | 0.000..1.000 (0.000..1.000) 36% | 0.000..1.000 (0.000..1.000) 94% |
| toes_moment_eased | -0.469..0.361 (-0.596..0.807) 99% | -0.739..0.485 (-0.935..0.803) 99% | -0.755..0.686 (-0.933..0.877) 100% | -0.772..0.613 (-0.951..0.812) 99% | -0.742..0.574 (-0.923..0.782) 98% | -0.531..0.704 (-0.691..0.754) 99% | -0.733..0.952 (-0.937..0.997) 99% |
| harness_sag_m | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.001 (0.000..0.025) 1% | 0.000..0.004 (0.000..0.025) 2% | 0.000..0.000 (0.000..0.025) 1% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.002 (0.000..0.025) 3% |
| tension_rate_n_s | 0.000..0.000 (0.000..0.000) 0% | -526..543 (-1771..1215) 100% | -1305..999 (-3644..3332) 100% | -1380..899 (-2444..2808) 100% | -439..349 (-2088..2600) 77% | 0.000..0.000 (0.000..0.000) 0% | -179..308 (-2200..2458) 24% |
| line_twitch | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.002 (0.000..0.824) 4% | 0.000..0.003 (0.000..0.535) 4% | 0.000..0.003 (0.000..0.410) 4% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.012 (0.000..0.328) 7% |
| air_time_s | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.067 (0.000..0.233) 8% | 0.000..0.083 (0.000..0.267) 12% | 0.000..0.133 (0.000..0.383) 14% | 0.000..0.000 (0.000..0.033) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| brace_lee | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| brace_windward | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| brace_tip | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.009) 1% | 0.000..0.000 (0.000..0.011) 1% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.010 (0.000..0.164) 7% |
| brace_crouch_m | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.001) 0% | 0.000..0.000 (0.000..0.001) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.001 (0.000..0.013) 2% |
| head_nod_deg | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| airborne | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.003) 0% | 0.000..0.000 (0.000..0.018) 1% | 0.000..0.008 (0.000..0.216) 7% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| air_tuck_m | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.001) 0% | 0.000..0.000 (0.000..0.003) 0% | 0.000..0.001 (0.000..0.032) 2% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% | 0.000..0.000 (0.000..0.000) 0% |
| hooked | 0.000..0.000 (0.000..0.000) 0% | 1.000..1.000 (1.000..1.000) 100% | 1.000..1.000 (0.000..1.000) 98% | 1.000..1.000 (0.000..1.000) 96% | 0.000..1.000 (0.000..1.000) 69% | 0.000..0.000 (0.000..0.000) 0% | 0.000..1.000 (0.000..1.000) 11% |

Quantities that never or hardly leave rest, explained:
- `sim.leg_sway_m`: always 0 in the physics (FQ1).
- `sim.harness_jolt_n`: always 0 (the harness rope is off, FQ in `physics_requests_figure.md`); the
  line's twitch comes from the tension's rise instead (4 to 7 % of the ticks at 24 kt).
- `sim.rider_pitch_rate_rads`, `sim.rider_roll_rate_rads`: always 0 (their switches are off, FQ3).
- `sim.feet_roll_press`, `sim.feet_pitch_press`: only the player's mouse body sets them (max24: 0.1 to
  1); the AI's feet tilt only by `rail_press` (a few degrees, up to 7 in a gybe's carve).
- The braces: `lee_fall_share` stays below 0.31 and `windward_fall_share` below 0.13 in these cases
  (the counter starts at 0.5), `tipping_share` reaches 0.81 once in max24 (brace_tip 0.16). A near fall
  is rare in sailing that does not fall; it is shown by forcing it (pictures) and by the tests.
- The tuck: the launch coupling stays above 0.7 for at most 0.38 s (beam24), so the tuck reaches 3 cm
  at most there; a real jump (seconds in the air) is shown by forcing it.
- `harness_sag_m`: hooked in, the tension stays above 400 N almost always (sag on 1 to 3 % of ticks).

## For next wave's body: what the skeleton gives (FigureSkeleton, after `solve()`)

Everything in the board's own axes (x starboard, y up, z aft; the bow is -z). Arrays are `[LEFT,
RIGHT]`, the sailor's own left and right. The skeleton is solved once a physics tick
(`SailorFigure.pose_sailing`); a skinned body must interpolate between the last two solved poses
itself (F2.1).

- **Bone lengths** (m, from `SailorConfig.height_m`, Winter 2009): `thigh_m`, `shin_m`,
  `ankle_height_m`, `foot_length_m`, `upper_arm_m`, `forearm_m`, `hand_m`, `torso_m`,
  `shoulder_half_m`, `hip_half_m`, `neck_m`; `leg_length_m()`, `arm_length_m()`.
- **Joints**: `pelvis` (between the hip joints), `spine` (the middle of the back), `neck` (between
  the shoulder joints), `head` (the middle of the head); `hips`, `knees`, `ankles`, `shoulders`,
  `elbows`, `wrists`, `hands` (the middle of the fist). The spine as one curve: `spine_point(t)`
  (t 0 pelvis, 0.5 spine, 1 neck) and its turn `spine_basis(t_from, t_to)`.
- **Bases** (x the sailor's right, y up the body, z out of the back: -z is where it faces):
  `pelvis_basis`, `chest_basis`, `head_basis` (with the near-fall nod, `head_nod_rad`, + the chin
  down).
- **Each foot**: `foot_dirs` (horizontal, where the toes point), `foot_pitch_rad` (+ the heel up),
  `foot_roll_rad` (+ its right edge up), `toe_bend_rad` (the toes bent up at the ball, + up; the
  ball is `BALL_AHEAD_SHARE` of the foot ahead of the ankle), `foot_weight` (0 to 1, the two add to
  1), `foot_grounds` (the deck point under the ankle after the tilt) and the whole orientation
  `foot_basis(side)` (x right, y up out of the sole, -z the toes); whether it steps:
  `feet.is_stepping(side)`, `feet.lift` (m off the deck); `in_straps`.
- **Each hand**: `hands` (where it got to), `hand_targets` (where it reaches for), what it holds
  `grips.holds` (`FigureHands.Hold.BOOM`, `MAST`, `FREE`) and where (`grips.along_m`: m from the mast
  along the boom, or below the boom down the mast), `grips.is_reaching(side)` (a regrip under way),
  how open `hand_open` (0 closed round the hold, 1 open), and its orientation `hand_basis(side)`
  (y wrist to fist, x along what it holds: the line the fingers close round; overhand, knuckles up,
  thumb on top, `research/hands_grip.md`). The drawn boom: `grips.boom_root`, `grips.boom_dir`,
  `grips.mast_dir`, the windward arm `grips.arm_offset` and `grips.point_of(...)`.
- **The harness**: `hooked`, `hook` (the hook's point, in front of the pelvis), `harness_line_ends`
  (where the two lines meet the boom), `harness_lines` (each `LINE_POINTS` points from its end on the
  boom to the hook, or to `harness_loop_bottom` when not hooked in), `harness_sag_m`.
- **What the physics' body says** (for the kit and later detail): `cues` (`FigureBodyCues`: the
  knees' give, the loads `pull_n`, `harness_n`, `arms_n`, `arms_work`, the press `toes_press`,
  `back_foot_share`, the braces, `airborne`, the line's `jolt`), `arm_extension`,
  `elbow_out_weight()`, `brace_crouch_m`, `air_tuck_m`; the facing `facing_side` (-1 the sail to port
  ... +1 to starboard, 0 facing the bow); `pelvis_offset_m`.
- **Not given** (left for F2.1): the wrist's own bend (the hand is aimed along the forearm), the
  fingers' joint angles (from `hand_open` and a grip pose), each toe's spread.

## Failed or left

- Fully hiked out on flat water (open water, 18 and 24 kt, lean 0.8) the figure is stretched between
  its straight front leg and its arms: the give, the pull-in and the arms' work cannot bend the
  joints there (the tests check them at 14 kt). In the lake's chop the knees and arms move (range
  table).
- `leg_sway_m` is never set by the physics (always 0): which leg takes the give comes from the
  geometry (FQ1).
- The rider's own pitch and roll rates are 0 in the game (their switches are off, FQ3).
- Near falls happen rarely in real sailing (the range table): in the cases run, `lee_fall_share`
  reached 0.30 at most on reaches, so the brace shows in the catapult cases and when forced.
