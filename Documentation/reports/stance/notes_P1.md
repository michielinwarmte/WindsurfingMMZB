# Package P1: the builder's notes

The plan: [PLAN.md](PLAN.md), section 6, package P1 (steps 1, 2, 3 and 5; step 4, the handling runs, and step 6,
the play folder, are other agents'). Branch `physics/stance-p1` (from `stance/candidate` at `fa54a89`), folder
`WindsurfingMMZB-graphics-figure`. Builder: Claude Opus 5.5 (the plan's "A"), 19 December 2026, unattended.

## Step 0: the "all off is 0906d09" guard, extended before any code

P0's physics reviewer named its limit: the six runs miss the race fleet's steering, the port tack and other gear.
`test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09` (`Game/tests/unit/test_stance_candidate.gd`)
now sails four more runs, recorded at `fa54a89` (its `Game/` sails as `0906d09`), the same fingerprint (20 numbers
as the exact bits of their 64-bit floats), 8 s from rest, beam reach:

| Case | what | speed (m/s) | heading | rig lean (deg) |
|---|---|---|---|---|
| 18 kt fleet | a board built as `RaceRunner` builds an AI board (own config copies, stepped by the runner, `PlayerController` with `AiHands`, the hands holding TWA 90 by `LearnedSkipper.steer_toward_twa`, push 0.75) | 9.441 | 177.60 | 16.78 |
| 18 kt player port | the player's controller hands-off, port tack (heading 0) | 9.935 | 7.27 | -9.97 |
| 24 kt player 97_5.7 | the player's controller on `pj_new_sealand_slalom_97` + `gg_sails_slalom_5_7` | 11.488 | 173.07 | 9.53 |
| 24 kt fleet 97_5.7 port | the fleet's steering on that gear, port tack | 10.781 | 2.26 | -8.46 |

Recorded with `tools/test.sh unit -gselect=test_stance_candidate` (the table empty, the printed lines copied in by
a script), then run again with the table filled: 4 of 4 tests pass (two runs, identical bits).

## Step 1: the switch, the player's helm split into the slow trim and the quick correction

`StanceCandidate.player_rake_first` (bool, off) and `player_rake_first_share` (0 to 1, 1.0; no effect with the
switch off), read through `StanceCandidate.rake_first_share()` (a method, so no engine lock on a worker thread).
`PlayerController._steer_at_rate` (the course hold, the key turns, a tack's carve): with the switch on the trim may
run to 2 (the rake's range, then the tilt's), `head_up` = trim + quick part, and `_hold_rake_first()` hands it to
`Helm.hold_rake_first` with the quick part (plus (1 - share) of the steady part) as the correction: the steady helm
goes into the rake up to its stop, the quick part and the rest into the tilt. While pivoting, `Helm.steer` as
before; in the air both parts held as `helm_right` was; the rail and the legs unchanged. Off: the old code in the
`else` branch, untouched. The full description: PHYSICS_SPEC.md section 17.21 and the tuning log's row.

Choices:

- **The switch reaches the race fleet's boards too** (the lead's word; architecture rule 7): they steer through a
  `PlayerController` with `AiHands`. Said in the field's doc comment and in the spec. The autopilot is left alone.
- **No change to `Game/sim/helm.gd`**: the split and the share are made in the controller and handed to the
  existing `Helm.hold_rake_first`; share 0 gives `Helm.steer`'s rake and tilt by the same formula.
- **The old patch** (`head_up_by_rake.patch`) overwrote the tilt after `Helm.steer` with its own state; this keeps
  the autopilot's function instead, so the rake and the tilt come from one rule.
- **The switch is read from the controller's own copy**, so `--stance.player_rake_first=1` on the command line is
  the way to switch it (the `--stance.` group of `PhysicsOverrides` sets the simulation's copy only).

New test (`test_stance_candidate.gd`, 20 s from rest, 18 kt, default gear): rake / tilt / the rig's lean, off -> on:

| Case | off | on |
|---|---|---|
| player, starboard | 0.39 / -0.39 / 10.7 | 0.73 / -0.02 / 21.4 |
| fleet (AiHands), starboard | 0.40 / -0.40 / 10.5 | 0.71 / 0.01 / 21.7 |
| player, port | 0.41 / 0.41 / 9.8 | 0.68 / -0.02 / 21.8 |
| player, share 0.5 | | 0.53 / -0.27 / 14.3 |

`tools/test.sh unit -gselect=test_stance_candidate`: 5 of 5 pass (the ten bit-for-bit runs too);
`tools/check.sh`: 655 files, 0 failed.

**The validation suite after step 1** (switch off; `tools/test_parallel.sh validation --jobs=10`, the same tests as
`tools/test.sh validation`, 4.1 minutes): **Tests 50, passing 40, failing 8**, the same 8 as P0's before and after
(`test_waves.gd` broad reach on waves; `test_push_warning.gd`; `test_polar_sweep.gd` onset, real-world range,
settle, top speed; `test_skipper.gd` the all-rounder on T1; `test_living_skipper_fleet.gd` the fleet on the lake).
No red that was green.

## Step 2: the scoreboard with the switch on

`python -I tools/stance/scoreboard.py --label=p1_on --jobs=12 --switches="--stance.player_rake_first=1"` (72 s; 27
probe cases + 4 push_check rows). The table: [p1_on.md](p1_on.md), [p1_on.csv](p1_on.csv). Off is
[baseline.csv](baseline.csv) (the same command without the switch). The physics' own rake and lean (`sim`), the
median of t = 15 to 40 s, beam reach, open water, no gusts; off -> on:

| gear | kt | controller | rake | lean | boom m | arm gap m | speed kt | wet len m | lean share | lean >= 20 | gap <= 0.1 | speed >= off |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| default | 18 | player | 10.9 -> 18.8 | 9.3 -> 21.7 | 1.37 -> 1.13 | +0.53 -> +0.12 | 22.2 -> 23.0 | 1.32 -> 1.30 | 0.90 -> 0.86 | met | not (0.02) | met |
| default | 18 | fleet | 10.7 -> 19.1 | 9.5 -> 21.6 | 1.37 -> 1.12 | +0.52 -> +0.11 | 22.2 -> 22.7 | 1.29 -> 1.31 | 0.89 -> 0.86 | met | not (0.01) | met |
| default | 24 | player | 10.4 -> 18.6 | 9.3 -> 20.5 | 1.38 -> 1.17 | +0.58 -> +0.17 | 24.9 -> 25.4 | 1.28 -> 1.30 | 0.88 -> 0.82 | met | not (0.07) | met |
| default | 24 | fleet | 10.2 -> 18.2 | 9.4 -> 20.4 | 1.39 -> 1.18 | +0.57 -> +0.17 | 24.5 -> 25.0 | 1.31 -> 1.30 | 0.87 -> 0.82 | met | not (0.07) | met |
| 117_7.4 | 18 | player | 12.5 -> 20.6 | 7.8 -> 21.7 | 1.36 -> 1.09 | +0.53 -> +0.09 | 22.8 -> 23.4 | 1.31 -> 1.28 | 0.92 -> 0.87 | met | met | met |
| 117_7.4 | 18 | fleet | 12.5 -> 21.0 | 7.7 -> 21.6 | 1.36 -> 1.09 | +0.54 -> +0.09 | 22.9 -> 23.5 | 1.29 -> 1.30 | 0.91 -> 0.86 | met | met | met |
| 117_7.4 | 24 | player | 11.9 -> 21.0 | 7.3 -> 20.4 | 1.37 -> 1.13 | +0.57 -> +0.13 | 25.5 -> 26.2 | 1.29 -> 1.28 | 0.87 -> 0.82 | met | not (0.03) | met |
| 117_7.4 | 24 | fleet | 11.9 -> 21.1 | 7.4 -> 20.0 | 1.37 -> 1.13 | +0.57 -> +0.14 | 25.6 -> 25.6 | 1.28 -> 1.30 | 0.88 -> 0.81 | met (19.96) | not (0.04) | met (25.58 -> 25.64) |
| 97_5.7 | 18 | player | 8.7 -> 19.9 | 4.4 -> 16.9 | 1.34 -> 1.07 | +0.28 -> +0.03 | 15.7 -> 20.7 | 1.66 -> 1.43 | 0.57 -> 0.71 | not | met | met |
| 97_5.7 | 18 | fleet | 3.3 -> 18.2 | 5.8 -> 16.0 | 1.42 -> 1.14 | +0.00 -> +0.02 | 11.7 -> 19.5 | 1.90 -> 1.45 | 0.35 -> 0.66 | not | met | met |
| 97_5.7 | 24 | player | 15.9 -> 25.0 | 3.7 -> 14.1 | 1.23 -> 1.04 | +0.59 -> +0.20 | 28.4 -> 23.1 | 1.27 -> 1.32 | 0.92 -> 0.66 | not | not | **not (-5.3)** |
| 97_5.7 | 24 | fleet | 15.2 -> 23.6 | 3.9 -> 17.0 | 1.23 -> 1.02 | +0.55 -> +0.10 | 27.5 -> 25.1 | 1.33 -> 1.29 | 0.91 -> 0.74 | not | met | **not (-2.4)** |

- **The autopilot's rows are identical** off and on (it does not read the switch), as are the 12 kt rows of the two
  light-air sets (not planing). The default gear at 12 kt (not in the done-when lines): the player 12.4 -> 10.5 kn
  (lean share 0.61 -> 0.41), the fleet 10.1 -> 10.3: **a finding at 12 kt for the player**.
- **The arm gap** comes down from +0.52..+0.59 m to +0.09..+0.20 m: about the autopilot's own (+0.11..+0.28 on the same
  cases); 0.1 m or less on 117_7.4 at 18 kt and the 97_5.7 rows at 18 kt only. The ruler reads to about 5 cm
  (baseline.md, "Known bias"). Below 0.1 everywhere needs more than the helm: the plan's P3 (arm's reach, the harness
  line).
- **push_check** (the player, gusts and waves, 150 s): 0 falls on and off; speed made good at TWA 100: 18 kt
  12.36 -> 12.92 m/s, 24 kt 13.83 -> 14.48 m/s; at TWA 135: 18 kt 8.37 -> 8.37, 24 kt 15.04 -> 14.93 m/s (-0.7 %).
- **Against the videos, each at its own camera angle** (the blocks at the end of p1_on.md; 18 kt player, off -> on,
  the target): video 08 at 40 degrees: hang 53 -> 56 (62 to 70, nearer), boom share 0.77 -> 0.65 (0.46 to 0.51,
  nearer), front elbow 75 -> 95 (167 to 175, nearer); **the trunk 8 -> 36 (0 to 12, was in, now out)**, the hip
  137 -> 150 (83 to 107, further), the hands over the eyes along the trunk -10 -> -25 cm (-10 to +18, further).
  Video 05 at 55 degrees: hang 55 -> 57 (55 to 62: now in), boom 0.77 -> 0.63, elbow 86 -> 109 nearer; trunk
  14 -> 42, hip 144 -> 157, hands -15 -> -35 further. **The player's figure now draws as the autopilot's does**
  (its rows: trunk 33/38, hip 151/157): the rig came down and over, and the figure's seat leans the trunk back to
  reach it. The trunk, the hip and the hands are the picture's (V2, "the seat that draws the physics' body").

## Step 3: the 97 l board with the 5.7 sail, flat and in waves, and the term that moves

**Flat, 18 kt:** better in every number: 15.7 -> 20.7 kn (player), 11.7 -> 19.5 (fleet), the wet length
1.66 -> 1.43 m and 1.90 -> 1.45 m, the hang share 0.57 -> 0.71. The 25 November trial's warning (wet length up, speed
down) is not seen at 18 kt.

**Flat, 24 kt: the loss.** The probe's median falls 28.4 -> 23.1 kn (player). A trace of the run
(`.sim_output/p1/trace.gd`, throw-away, every 0.25 s; `--wind=24 --gear=97 --stance.player_rake_first=1`):
until 20 s the board sails **30.0 kn, faster than off (28.5)**, the rig leaned 13 to 21 degrees; **but the rake is at
its stop the whole time** (`rake` 1.00 = `max_rake_deg` 25, the trim at 1.17 to 1.24: the course needs more heading
up than 25 degrees of rake give), so every quick correction goes into the rig's sideways tilt alone, which swings
-0.05 to -0.55 four times a second (the rig's lean 4 to 21 degrees). At 20.75 s one swing heels the board 28 degrees
to leeward (`lee_fall_share` 0.81), the player's recovery reflex eases the sheet (0.96 -> 0.60, alpha 3 degrees),
the sailor comes in (hang share 0.89 -> 0.28), the trim winds up to 1.5 (the rig held upright, lean -9 to +3) and the
board stays slow (21 to 25 kn) to the end of the window: a stable slow state, not a fall.

**Which term (the yaw budget, `Game/dev/yaw_budget.gd`, 24 kt, TWA 90, 97_5.7, flat):** the budget sails the
autopilot, so the same contrast is taken there with `--pilot.trim_with_rake_first=0` (Helm.steer's rule) against
`=1` (the switch's rule): **the sail's forward part goes from +27 to +113 N m** (the centre of effort 0.08 -> 0.34 m
to windward: the leaned rig's drive bears the board away), and the rake answers it: rake 11.0 -> 16.9 degrees, the
centre of effort 0.21 -> 0.105 m ahead of the fin, the sail's sideways part -488 -> -544 N m; the speed 17.8 -> 18.7
m/s, the wet area 0.18 -> 0.13 m2. So the term is the leaned rig's forward drive, and on this gear in the probe's
run it asks for more rake than the stop allows.

**A rake stop with room** (diagnosis only, P2's lever, not a P1 change): `--sail.max_rake_deg=35`, off and on, the
97_5.7 rows: 24 kt player 28.7 -> 27.0 kn (rake 17.8 -> 25.1, lean 7.0 -> 18.8, gap +0.48 -> +0.07), fleet 26.6 ->
25.8; 18 kt player 20.5 -> 21.7, fleet 18.7 -> 20.4. The rake no longer saturates; the trace shows slow dips of the
hang and the sheet (every 10 to 15 s, 30 -> 24 kn) that remain.

**In waves** (`tools/matrix.sh --only=straight --winds=18,24 --waves=1`, the player's controller on 97_5.7; mean
speed m/s, heading SD, heel, yaw; off -> on): 18 kt 10.84 -> 11.85, heel 3.6 -> 9.6, yaw 6.2 -> 14.7; 24 kt
12.74 -> 15.07, heel 4.3 -> 11.2, yaw 31.6 -> 37.4, the end speed 14.62 -> 11.88. Flat in the matrix: 18 kt 12.72 ->
13.27, 24 kt 16.77 -> 17.65. No falls in any. **Faster on average in waves, with more heel and more yaw.** (The
matrix's own override reader prints "No field 'stance.player_rake_first'" for the `--stance.` word: harmless, the
shared instance reads it from the command line and the runs differ; step 4's agent should know.)

**Decide: a share of rake-first** (`--stance.player_rake_first_share=`; scoreboard `--gears` all, 18 and 24 kt,
player and fleet, `--label=p1_share_<s>`):

| share | lean >= 20 met (of 12) | speed >= off met (of 12) | 97_5.7 24 kt speed player / fleet | default 18 kt lean |
|---|---|---|---|---|
| 1.0 | 7 (8 with 19.96) | 10 | 23.1 / 25.1 | 21.7 |
| 0.75 | 0 | 11 | 29.4 / 26.6 | 17.2 |
| 0.5 | 0 | 10 | 28.7 / 25.7 | 13.8 |

**Chosen: share 1.0** (the field's default). A smaller share mends the 97_5.7 player at 24 kt but gives up 4 to 8
degrees of lean on every gear set and still loses on that gear's fleet board; the loss at 1.0 comes from the rake's
stop on one gear set, which is the plan's next package (P2, "a rake stop that is not in the way"), and the 35-degree
diagnosis shows the stop is the first cause. The share stays as a field for P2 and P6 to use if needed.

## Step 5: against the videos

**Numbers at the videos' own camera angles** (not the square picture): step 2 above and the two blocks at the end of
[p1_on.md](p1_on.md) (video 08 at 40 degrees, video 05 at 55; player, fleet, autopilot; 18 and 24 kt). In short:
the rig's numbers move toward the videos (the boom's share of the height 0.77 -> 0.63 to 0.67 against 0.46 to 0.54;
the hang from the front ankle 53 to 55 -> 54 to 57, now inside video 05's range at 18 kt; the front elbow 75 to 94
-> 93 to 117, nearer 143 to 175); the figure's trunk, hip and hands move away (trunk 8 to 18 -> 36 to 42 against
-4 to 12; hip 137 to 152 -> 148 to 163 against 83 to 107; hands over the eyes along the trunk -10 to -19 -> -24 to
-37 cm against -10 to +18): the figure's seat leans the trunk back to reach the lower, leaned boom, as it already
does on the autopilot's rig. That is V2's work (the seat that draws the physics' body), not a steering matter.

**Pictures** (Godot's own renders, t = 20 s, starboard tack, default gear; JPG, 1920 wide, git-ignored), each with
the real frame on the left:

- `.sim_output/p1/pictures/sheets/side_18kt.jpg`, `side_24kt.jpg`: real video 08 at 3.0 s (mirrored) | player off |
  player on | fleet off | fleet on (`Game/dev/figure_view.gd --single=1 --views=side,ahead --controller=player|fleet`);
- `ahead_18kt.jpg`, `ahead_24kt.jpg`: real video 07 at 3.0 s | the same four;
- `follow_18kt.jpg`, `follow_24kt.jpg`: real video 08 (the nearest real view; no real frame from behind exists) | the
  player's follow camera in `main.tscn` (`tools/screenshot.sh res://main.tscn ... 1200 --settings=<18 or 24 kt>`,
  cropped), off | on. The game's log said "Stance switch (every board): player_rake_first false -> true" for the
  on run.

What they show (opened, by eye): with the switch on the rig leans over the sailor and the boom comes down toward
his chest on both the player's and the fleet's board, at both winds, from the side and from ahead; the arms open a
little. The real riders hang far lower and further out (hips near the deck, the body nearly straight from the
ankles); the game's sailor still stands with the knees under him and the trunk leaned back. From behind the change is
small: the mast top leans over him; the debug text of the screenshot covers the sail's top. The pictures' scripts:
`.sim_output/p1/pictures.sh`, `.sim_output/p1/sheets.py`. `Game/dev/figure_view.gd` got `--controller=fleet` (a board
built and steered as the race builds one, as `stance_probe.gd`'s), for these pictures.

**Suites before the report:** `tools/check.sh` 655 files, 0 failed; `tools/test_parallel.sh unit --jobs=10`: Tests
1525, passing 1523, failing 2: the known red (`test_left_in_the_middle_the_board_sails_exactly_as_before`) and the
stopwatch `test_the_weight_costs_little_per_board` (0.087 ms under the parallel load; alone `tools/test.sh unit
-gselect=test_rig_flex`: 9 of 9 pass), as at P0's and V1's joins.

## The done-when lines (P1), with the switch on (share 1.0)

| Line | Result |
|---|---|
| Lean 20 or more, player's board, 18 and 24 kt, all three gear sets | **met on default and 117_7.4** (20.4 to 21.7); **not met on 97_5.7** (16.9 at 18 kt, 14.1 at 24 kt). The fleet the same (117_7.4 at 24 kt 19.96) |
| Arm gap 0.1 m or less | **met only on 117_7.4 at 18 kt (+0.09) and 97_5.7 at 18 kt (+0.03, +0.02)**; elsewhere +0.10 to +0.20 (was +0.52 to +0.59; the autopilot's own +0.11 to +0.28) |
| Speed not lower than off | **met on default and 117_7.4** (+0.0 to +0.8 kn) and 97_5.7 at 18 kt (+5.0 player, +7.7 fleet); **not met on 97_5.7 at 24 kt** (-5.3 player, -2.4 fleet: the rake at its stop, step 3) |
| No matrix manoeuvre that completed off fails on | step 4 (another agent's) |
| The validation suite as green as before with it off | **met**: 40 of 50, the same 8 reds |

**Not verified:** how it feels to sail (Max's play-test, the launcher is step 6's); manoeuvres (step 4); the 12 kt
row of the default gear for the player (10.5 against 12.4 kn) is outside the done-when lines but is a finding; the
fleet's numbers are from a skipper-less board holding TWA 90 (a real skipper's sheet and push vary); the trace and
the yaw budget are one run each.

**For the next agents:** the switch for the launcher is `--stance.player_rake_first=1` (and, if wanted,
`--stance.player_rake_first_share=<0..1>`); it reaches the player's board and every fleet board through the shared
instance (the command line), not through `PhysicsOverrides`. `tools/matrix.sh` prints "No field
'stance.player_rake_first' to override" from its own reader (harmless; the switch is on). The 97_5.7 loss at 24 kt
points at P2 (the rake's stop).

## Step 4: the handling runs, switch off against on (Claude Sonnet 5.5, "B", 19 December 2026)

Commands: `tools/matrix.sh [--waves=1] [--stance.player_rake_first=1]` (27 cases each, four runs); `tools/push_check.sh
--jobs=6 --winds=18,24 --twas=100,135 --gusts=1 --waves=1 [--stance.player_rake_first=1]` (150 s). Logs and per-case CSVs
(git-ignored): `.sim_output/p1m/{off,on}_{flat,waves}.txt` and `..._csv/`, push: `.sim_output/push/p1m_{off,on}/`.

**The "No field 'stance.player_rake_first'" error** comes from `Game/dev/run_matrix.gd` `_apply_overrides` (line 428): it
knows only the groups pilot, controller, sailor, sail, board, wave1..4. Harmless. Proof that the switch takes effect: the
on runs differ from off in 24 of 27 flat and 22 of 27 wave cases (the controller reads the shared instance from the command
line), e.g. straight 18 kt flat 13.17 -> 13.55 m/s, 24 kt 14.80 -> 15.23. The matrix prints no "Stance switch" line
(push_check does: "stance (every board): player_rake_first false -> true"); no tool change made.

**Matrix, manoeuvres completed (done) and falls**: off 27/27 cases done (24 manoeuvres) in both flat and waves.
Falls: flat off 2 (gybe_broad 24, gybe_beam_key 24), flat on 4 (those two + **gybe_beam 24 at 26.3 s**, **run_left 18 at
38.5 s, after the run was done at 27.0 s**); waves off 0, waves on 0.
**Completes off but not on: gybe_broad 12 kt in waves** (`on_waves_csv/gybe_broad_12.csv`; off done 34.8 s; on: no crossing,
ends at TWA 128). Flat: none.
Time to turn (done, s), off -> on, typical: tacks 31.6-33.5 -> 32.3-34.0 (+0.4 to +1.1); gybes 33-36 -> 34-38
(+0.6 to +3; waves gybe_beam_key 12 kt +6.8); run_left 26.9-28.5 -> 27.0-28.4 (same); irons 3.6-4.9 -> 4.3-4.8.
Settle is later with it on (tack 24 kt flat 33.0 -> 39.8; tack_held 18 flat and waves, gybe_beam_key 24 flat: no settle).
Mean speed over the window lower on gybes at 18/24 kt (gybe_beam 24 flat 11.45 -> 8.78) and run_left 18 (3.20 -> 0.41 flat,
4.33 -> 0.42 waves: the board is slow after the run turn), higher on tacks at 18/24 kt.

**push_check** (player, gusts + waves, 0 falls in all eight): speed made good off -> on, 18 kt TWA 100 12.36 -> 12.92,
TWA 135 8.37 -> 8.37; 24 kt TWA 100 13.82 -> 14.48, TWA 135 15.04 -> 14.93. 24 kt TWA 135: heelMax 3.9 -> 9.4, pitchSD
1.60 -> 1.91.

**"Just go"** (beginner hands off, matrix straight, `hdg` = heading range in the window, off -> on): flat 12/18/24 kt
0.5/0.2/0.1 -> 0.8/0.7/0.2 deg, end TWA 90.0 -> 90.0/90.0/90.1, no fall, speed 7.19/13.55/15.23 m/s. Waves 2.0/2.5/4.0
deg (off 1.7/2.2/2.1), end TWA 89.7/89.9/89.6; waves 24 kt on: yaw 27.7 against 15.7, heel 9.0 against 4.6, sheet reversals
12 (off 0). The course is held, but the 24 kt wave run is less calm.

## Decide round: the handling of step 4 mended inside the switch (Claude Opus 5.5, 19 December 2026)

**The terms found** (traces and six matrix rounds, `.sim_output/p1d/`, git-ignored): (a) rake-first also ran in the
manoeuvres' carve, where the turn needs the rake and the tilt together, and its trim could wind to +-2, so gybes
turned slower and one never crossed; (b) it ran below the plane, where the stall after the turn onto a run came from;
(c) entering a gybe with the hold's rake-first trim (about twice Helm.steer's for the same course) left a head-up helm
in the bear-away.

**The mend** (`player_controller.gd`, only with the switch on; off is the untouched `else` branch):

- `_rake_first_hold_share()`: rake-first's share is the switch's share times `_planing_blend()` in the course hold,
  and **0 in a manoeuvre (tack, gybe) and below the plane** (Helm.steer, the trim within 1, as off). A key's turn
  keeps it: gating on keys took rake-first from the race fleet, whose hands steer with the stick nearly all the time
  (tried: fleet lean 13, speed 0.5 to 3 kn below off).
- At a manoeuvre's start the trim is **bled over 1 s** (`RAKE_FIRST_BLEED_S`, an estimate) to (1 - share / 2) of
  itself, Helm.steer's terms (measured: the steady trim at 18 kt 0.39 off against 0.73 on). Cut at once it made three
  new falls on flat water; kept whole, gybe_beam 24 kt in waves did not cross; scaled on every change of the
  planing blend, two gybes fell flat.

**Matrix after** (`tools/matrix.sh [--waves=1] --stance.player_rake_first=1` against Sonnet's off runs; `cmp6_*.txt`):

1. gybe_broad 12 kt in waves: **fixed** (done 34.8 s, as off). **But gybe_beam 24 kt in waves does not complete
   with it on** (ends at TWA -80, never bears away; off done 33.8 s): **not fixed**, the one case left.
2. New falls on flat water: **fixed** (0 new falls flat and in waves; gybe_beam 24 done 33.8 s as off; run_left 18
   done 26.9, speed 3.20 m/s as off: no stall).
3. Manoeuvre times: **fixed** (done -0.7 to +0.4 s flat, -0.4 to +0.8 s waves; was +0.4 to +3, +6.8). **The 24 kt
   straight run in waves is still less calm**: yaw 29.1 against 15.7, heel 7.9 against 4.6, 10 sheet reversals against
   0 (the course is held, end TWA as off): not fixed; it is the hold itself (rake near its stop in the waves' gusts).

**Scoreboard after, 18 and 24 kt** (`--label=p1_decide6 --winds=18,24 --no-push`; [p1_decide_18_24.csv](p1_decide_18_24.csv)),
off -> on, lean / speed kt: default 18 player 9.3 -> 21.7 / 22.2 -> 23.0, fleet 9.5 -> 21.7 / 22.2 -> 22.8; default 24
player 9.3 -> 21.5 / 24.9 -> 26.1, fleet 9.4 -> 19.7 / 24.5 -> 24.9; 117_7.4 18 player 7.8 -> 21.5 / 22.8 -> 23.7, fleet
7.7 -> 21.5 / 22.9 -> 23.5; 117_7.4 24 player 7.3 -> 21.0 / 25.5 -> 26.6, fleet 7.4 -> 20.4 / 25.6 -> 25.9; 97_5.7 18
player 4.4 -> 9.0 / 15.7 -> 15.8, fleet 5.8 -> 8.4 / 11.7 -> 11.7 (**the board does not reach the plane from rest
there, so rake-first stays off: step 2's 20.7 kn is lost, not below off**); 97_5.7 24 player 3.7 -> 15.6 / 28.4 -> 29.6
(step 2: 23.1), fleet 3.9 -> 17.8 / 27.5 -> 26.7 (-0.8). Arm gap +0.09 to +0.22 (97_5.7 18: 0.00 / +0.03).

`test_stance_candidate`: 5 of 5 (the ten all-off runs bit for bit; on: player lean 21.4, fleet 23.4, port 20.7).

The validation suite after the Decide round (switch off; `tools/test_parallel.sh validation --jobs=10`, 4.2 min): **Tests 50,
passing 40, failing 8**, the same five files as before (waves, push warning, polar sweep 4, skipper, living skipper
fleet). No red that was green.
