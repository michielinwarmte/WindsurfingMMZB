# Package P0: the builders' notes

The plan: [PLAN.md](PLAN.md), section 6, package P0. Branch `physics/stance-p0` (from `stance/candidate`),
folder `WindsurfingMMZB-graphics-figure`. Each agent of P0 adds its own section below.

## P0-a (steps 1 to 3; Claude Opus 5.5, the plan's "A" model; 19 December 2026)

### Step 1: the suite before anything changed

The game in this folder is identical to commit `0906d09` (nothing under `Game/` or `tools/` changed since).

- `tools/check.sh`: **Checked 652 files: 0 failed.**
- `tools/test_parallel.sh unit --jobs=8`: **Tests 1520, passing 1519, failing 1** (2.5 minutes, 152 files over
  8 processes). The one red is the known one, `test_left_in_the_middle_the_board_sails_exactly_as_before`
  (`Game/tests/unit/test_feet_press.gd`, in part 3), as the plan says.

### The six runs recorded at `0906d09` (before any code of step 2)

The new test `Game/tests/unit/test_stance_candidate.gd`,
`test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09`, sails six runs and compares them with
numbers recorded **before `StanceCandidate` existed**, at this branch's game = `0906d09`:

- 12, 18 and 24 kt; each once by the autopilot (`use_autopilot = true`, TWA 90, the AI boards' steering) and
  once by the player's controller hands-off (beginner mode, auto-sheet on, no keys pressed);
- the windsurfer node made the way the game makes it (`windsurfer.tscn` instantiated, its `_ready()` builds the
  simulation and the controller), stepped as the game steps it (`sail()`, `step_physics()`, `after_step()`
  every 1/60 s), from rest, heading 180 (starboard tack, wind from the West), on the game's open water (its
  waves), the capsule figure, no effects; 8 s each (481 ticks);
- each run gives 20 numbers: the final time, position, speed, heading, heel, pitch, rake, tilt, the rig's
  lean, sheet, lean, harness tension, sailor state, the sailor's position, and the sums of speed and heel
  over every tick. They are compared **as the exact bits of their 64-bit floats** (hex), not within a
  tolerance.

Recorded with `tools/test.sh unit -gselect=test_stance_candidate` (the test prints the hex lines when its
table is empty), twice: both recordings were identical (the runs are deterministic). With the numbers filled
in, the test passes at the untouched game (committed in the same commit as these notes, before step 2's code).

The six runs' final values, readable (from the recording):

| Case | speed (m/s) | heading (deg) | rake | rig lean (deg) | lean | harness (N) |
|---|---|---|---|---|---|---|
| 12 kt autopilot | 2.773 | 180.004 | -0.333 | 5.574 | 0.214 | 352.7 |
| 12 kt player | 2.881 | 177.988 | -0.077 | 7.165 | 0.194 | 360.4 |
| 18 kt autopilot | 10.002 | 171.494 | 0.242 | 12.669 | 0.869 | 706.2 |
| 18 kt player | 9.801 | 174.663 | 0.271 | 11.695 | 0.797 | 710.3 |
| 24 kt autopilot | 12.790 | 171.051 | 0.252 | 11.696 | 0.856 | 700.4 |
| 24 kt player | 12.204 | 174.776 | 0.245 | 12.693 | 0.806 | 665.8 |

(8 s from rest is the getting-going phase, not the settled reach of section 3.2: this is a fingerprint of the
code path, not a scoreboard row.)

### Step 2: the switches' home

**What was made** (PHYSICS_SPEC.md section 17.20 and the tuning log's row of 19 December):

- the config class **`StanceCandidate`**, `Game/sim/config/stance_candidate.gd` (a `Resource` beside the other
  configs), its numbers in **`Game/config/stance_candidate.tres`**; one field, **`player_rake_first`** (bool,
  false), "used from P1, no effect yet": nothing reads it;
- **one shared instance**, `StanceCandidate.active()` (a static): made the first time it is asked for from the
  `.tres` file, then the command line's **`--stance.<field>=<n>`** (`OS.get_cmdline_user_args()`; a bool is on for
  any number but 0);
- **every board's simulation** takes its own copy when it is made: `WindsurferSim._init()` sets
  **`WindsurferSim.stance_candidate`** (every way a simulation is made goes through `_init()`: `create_for()`,
  `create_default()`, `GearChoice.sim_with()`, the tools' `WindsurferSim.new()`; so the player's board, the AI
  boards of `RaceRunner` and `race_env.gd`, the LAN puppets, a board made again after a change of gear);
- **every controller** takes its own copy when it is made: **`PlayerController.stance_candidate`** (a field
  initialiser, so it is read at `PlayerController.new()`; the AI boards steer through one with `AiHands` too);
- the entry points that set it: `StanceCandidate.use(candidate)` (put another in place of the shared one, for
  tests and tools, before boards are made), `StanceCandidate.apply_options(options)` (set `stance.` options on
  the shared one), `StanceCandidate.forget_active()` (the next `active()` reads the file and the command line
  again), `StanceCandidate.command_line_lines()` (what the command line set, for the log);
- **`PhysicsOverrides`** (`Game/dev/physics_overrides.gd`) knows the group `stance` beside sim, sail, fin and
  sailor: it sets one board's own copy (`sim.stance_candidate`), and so keeps a switch on a board made again
  after a change of gear (`WindsurferNode.change_gear()` applies the overrides again);
- **`main.gd`** prints "Stance switch (every board): player_rake_first false -> true" from
  `StanceCandidate.command_line_lines()`.

**Choices and why:**

- *The shared instance reads the command line itself.* The player's board in `main.tscn` (its simulation in
  the node's `_ready()`, its controller when the node is instantiated) is made before `main.gd` reads its
  options, and the AI boards later; reading the command line at the first `active()` makes the order not
  matter, for the game, the release build, the dev tools and the LAN guest alike. Checked in the game:
  `tools/godot.sh --headless --path Game res://main.tscn --quit-after 60 -- --stance.player_rake_first=1`
  printed `Physics override: stance.player_rake_first true -> true` (the player's board already had it on when
  it was made) and `Stance switch (every board): player_rake_first false -> true`.
- *The field is `stance_candidate`, not `stance`*: `WindsurferSim.stance` is the sailor's posture (0 at the mast
  foot, 1 in the straps), read by many files.
- *Each board its own copy* (`duplicate()`), so boards stepped side by side on worker threads share no object
  (`CLAUDE.md`'s threading note). **For the next packages:** a switch read inside the substeps must be copied
  into the simulation's own fields in `_copy_configs()` and read there; reading `stance_candidate.<field>` in
  a substep is a field of another object and takes the engine's lock on a worker thread.
- *No file under `Game/race/` or `Game/net/` changed*, and none was needed. The LAN layout is unchanged (an
  object field does not travel, `BoardSnapshot._make_layout()`); a switch a package copies into a number field
  of the simulation will travel and change the layout's hash (both PCs need the same build anyway). Both PCs must
  be started with the same `--stance.` options.
- **For P1:** the AI boards also steer through a `PlayerController` (with `AiHands`, `race_runner.gd` about line
  245), so a switch named "player_..." read in the controller reaches the AI boards' controllers too, unless P1
  reads it only where `hands == null` (the player's own keys).

**Tests** (`Game/tests/unit/test_stance_candidate.gd`, 4 tests, all pass):

- `test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09`: the six runs of step 1, bit for bit, with
  the shared instance from the game's file;
- `test_the_game_file_has_every_switch_off`: every field of the `.tres` equals the class's neutral default, every
  bool off, the shared instance off;
- `test_a_switch_on_the_shared_instance_reaches_every_board_and_the_players_controller`: `--stance.player_rake_first=1`
  (through `set_from()`, then `use()`) reaches the player's board (`windsurfer.tscn`, own config copies), its
  controller, an AI board made as `RaceRunner` makes one (own copies, a persona's gear 97 l with 5.7, `AiHands`)
  and its controller, a simulation made as `race_env.gd` makes one; every copy is its own; after
  `forget_active()` a new board and controller are off again;
- `test_the_stance_group_of_the_command_line`: `PhysicsOverrides` picks and sets the group on one board only (not
  another board, not the shared instance); `apply_options()` sets the shared one and a board made afterwards
  has it on.

**The suites after step 2:**

- `tools/check.sh`: Checked 655 files: 0 failed.
- `tools/test_parallel.sh unit --jobs=8`: **Tests 1524, passing 1522, failing 2.** The known red, and
  `test_rig_flex.gd`'s `test_the_weight_costs_little_per_board` ("21 boards under 0.05 ms a tick": 0.0504 ms), a
  stopwatch of the rig's drawn flex (`RigFlex.weigh()`, a picture function this step does not touch) timed while
  eight test processes ran side by side. Run alone (`tools/test.sh unit -gselect=test_rig_flex`): 9 of 9 pass,
  0.046 ms. Not a finding of this step; a timing test that is close to its limit under load.
- **The validation suite, before and after** (`tools/test_parallel.sh validation --jobs=8`, the same tests as
  `tools/test.sh validation` on 8 processes; before: at commit `9fbb058`, no code changed; after: with step 2):
  **Tests 50, passing 40, failing 8, both times, the same 8 tests:**
  `test_living_skipper_fleet.gd` (the fleet gathers and starts on the lake), `test_polar_sweep.gd` (planing onset
  and fully planing; speeds in the real-world range; speeds settle; top speed), `test_push_warning.gd` (the
  sailor strains before a catapult), `test_skipper.gd` (the all-rounder finishes T1 without a fall at 12, 18 and
  24 kt), `test_waves.gd` (broad reach on waves). No red that was green.

### Step 3: the tools take the gear, the physics overrides and the stance switches

`Game/dev/figure_stance.gd` and `tools/graphics/stance_probe.gd` now take:

- `--gear_board=<id>`, `--gear_sail=<id>`, `--gear_fin=<id>`: a gear page item **as the game builds it**: the
  windsurfer node's `gear` set before it is added (its `_ready()` then makes the simulation with
  `GearChoice.sim_with()`, as `main.gd` does for the player's chosen gear and `RaceRunner` for a persona's);
  `yaw_budget.gd` takes the same three options. A missing or unknown id gives that kind's default
  (`GearChoice.from_ids()`). Without any of them: the default gear of `Game/config/` (the 8.0 sail on the 117 l
  board), as before. The gear's names are printed first ("gear: ...").
- the physics overrides `--sim.`, `--sail.`, `--fin.`, `--sailor.` and `--stance.` (`PhysicsOverrides`, as
  `main.gd` hands them to the player's board; the probe had them already, `figure_stance.gd` is new to them),
  applied after the node's reset, kept through a change of gear (`physics_overrides` on the node);
- `--stance.<field>=`: the shared instance reads it when the first board is made, so it is on every board and
  the controller; printed as "stance (every board): ...".

**figure_stance, the gear set at 18 kt** (the autopilot; `--sim.substeps=3` is the default, given only to show an
override line; `--stance.player_rake_first=1` has no effect yet):

    tools/godot.sh --headless --no-header --path Game -s res://dev/figure_stance.gd -- --winds=18 --tacks=starboard --gear_board=pj_new_sealand_slalom_117 --gear_sail=nielstrots_slalom_7_4 --sim.substeps=3 --stance.player_rake_first=1

    gear: PJ New Sealand Slalom T-SEC 117 L  ·  NielsTrots RT:Racing 7.4 m²  ·  PJ New Sealand Whisker 38 cm
    stance (every board): player_rake_first false -> true
    override: sim.substeps 3 -> 3
    override: stance.player_rake_first true -> true

    === 18 kt, starboard tack, TWA 90: 1502 of 1502 ticks hooked in with the feet in the straps
      value                                 p5    median       p95   target (videos)
      mast_rake_deg                     19.401    20.770    22.900   33.00 .. 41.00 OUT
      mast_lean_deg                     19.433    23.292    26.043   23.00 .. 29.00 ok
      boom_above_deck_m                  1.084     1.112     1.146
      hip_height_legs                    0.652     0.696     0.752   0.20 .. 0.43 OUT

(10 s; the whole print in `.sim_output/p0a_figure_stance_gear.log`, not in git.)

**stance_probe, the gear set at 18 kt** (the player's controller hands-off, at t = 20 s; `--sail.max_rake_deg=25`
is the default, given only to show an override line):

    tools/godot.sh --headless --no-header --path Game -s res://../tools/graphics/stance_probe.gd -- --wind=18 --controller=player --times=20 --gear_board=pj_new_sealand_slalom_117 --gear_sail=nielstrots_slalom_7_4 --sail.max_rake_deg=25 --stance.player_rake_first=1

    gear: PJ New Sealand Slalom T-SEC 117 L  ·  NielsTrots RT:Racing 7.4 m²  ·  PJ New Sealand Whisker 38 cm
    stance (every board): player_rake_first false -> true
    override: sail.max_rake_deg 25.0 -> 25.0
    override: stance.player_rake_first true -> true
    t 20.0 wind 18 speed 22.8 kt lean 0.93 stance 1.00 hooked true harness 823 N controller player
      the higher hand over the eyes -0.04 m (the ceiling: <= 0); hands' middle minus head centre (board y) -0.08 m; hips 0.46 m off the physics' body
      space: trunk 20; hip front 137 back 163; knee front 157 back 161; elbow front 76 back 78; hips 0.87 leg up, 0.39 out
      side picture: trunk 8; hip front 140 back 176; knee front 159 back 162; elbow front 59 back 54; hips 0.90 leg up, 0.37 out; hands -0.03 torso over the shoulders
      harness loop 0.54 m below the boom; hook height 0.90 m
      the rig as drawn: rake 13, lean 10 degrees; the boom at the hands 1.37 m over the deck

**The gear is taken:** the same probe without the gear options (the default 8.0 on the 117 l) gives 22.0 kt,
rake 12, lean 11, the boom at the hands 1.39 m, and the physics' body point (+0.98 out, 0.57 up), the hands
(+0.33, 1.39) and (+0.44, 1.45), the eyes 1.50 m up: **exactly PLAN.md section 3.2's numbers for Max's board**;
with the 7.4 on the 117 l: 22.8 kt, rake 13, lean 10, the boom at 1.37 m, the body point (+1.00, 0.58).

**The suites after step 3:** `tools/check.sh` 655 files, 0 failed; `tools/test_parallel.sh unit --jobs=8`:
**Tests 1524, passing 1523, failing 1** (the known red only; the stopwatch test passed this time).

## P0-b (steps 4 to 6; Claude Sonnet 5.5, the plan's "B" model; 19 December 2026)

### Step 4: the arm gap

Defined in `tools/graphics/stance_probe.gd` (`_arm_gap()`, constants `SHOULDER_HEIGHT_SHARE`, `ARM_REACH_M`), in body axes:

- **shoulders' middle** = the feet's middle (`sim.feet_body`) + the unit vector from there to the physics' body point
  (the centre of mass, `sim.sailor.position`) x 0.818 x stature (`sailor_config.height_m`, 1.75 m: 1.43 m).
- **hands' middle** = the physics' grip (`sim.hand_grip_body`: `hand_grip_m` along the boom at `boom_height_m`) moved
  0.285 m toward the hanging side, onto the wishbone's windward arm.
- **gap** = |shoulders - hands| - reach (0.62 m at 1.75 m, scaled with height). Positive: the hands are further than
  the arms reach.
- Source: Drillis and Contini 1966, *Biomechanics of human body segments* (the standard table; shares of stature):
  shoulder height 0.818, upper arm 0.186, forearm 0.146, hand 0.108. Arm to the wrist 0.332 H = 0.58 m, to the
  fingertips 0.68 m; 0.62 m = wrist + 0.04 m of hand (a boom is held at the fingers' base). The 0.62 is the brief's
  number, checked against the table (inside 0.58 to 0.68); it is an estimate of where on the hand the grip is.

**Check, and why the first try missed.** With the grip exactly on the boom's centre line the player's shoulder-to-hands
distance was 1.41 m (gap +0.79), not about 1.1 m. Cause: the simulation's grip is on the boom's centre line, but the
hands hold the wishbone's windward arm, 0.285 m out (`RigVisuals.windward_arm_offset()`; `FigureHands.point_of()`), and
the drawn hands' middle is 0.34 to 0.35 m to windward of the grip on both controllers. With that arm (above): 18 kt,
default gear, median 15 to 40 s: **player 1.17 m, gap +0.55 m** (the brief: about 1.1 and +0.5: met); **autopilot
0.81 m, gap +0.19 m** (the brief: about 0: **not met**, 0.2 m over). Why: the line through the body point puts the
shoulders 1.25 m out (the drawn shoulders are further inboard), and the AI's drawn arms are bent (elbows about 90 degrees)
so they never reach 0.62 m; no honest reading of "reach" makes the AI's gap exactly 0. The number is the plan's ruler,
taken as defined; I did not tune the definition to hit 0.

### Steps 5 and 6: the scoreboard and the baseline

- `tools/stance/scoreboard.py` (plain Python, `python -I`; `--switches=`, `--jobs=12`, `--label=`, `--gears=`, `--winds=`,
  `--controllers=`, `--no-push`, `--also-md=`, `--also-csv=`; its header lists them). Full run (18 probe cases on 12
  processes, push_check's 2 on top): **about 70 s** (44 s with 2 push cases). `--switches="stance.x=1 --sail.y=40"` is handed to
  every tool run (checked: both reach the probe's board and controller).
- **Tool change (no physics):** `tools/graphics/stance_probe.gd` got `--score=1 --score_from=15`: it prints one
  `SCORE key=value ...` line, the median over every tick from `score_from` to the last of `--times`, with the physics' own
  numbers (rake, rig lean, body point, hang, wet length, heel), the arm gap and the side-picture numbers. The scoreboard
  does not need `figure_stance.gd` (the probe gives all columns); it still takes the same options.
- push_check rows: 18 and 24 kt, TWA 100 and 135, 150 s with gusts and waves, the beginner controller; at baseline 0 falls.
  Its `--stance.` switches reach it through `StanceCandidate.active()` reading the command line (not printed in its log).
- The baseline: `Documentation/reports/stance/baseline.md` and `baseline.csv`. Its 18 kt rows agree with section 3.2
  within 0.5 degrees and 2 cm (the table is in baseline.md).
- For the next packages: the light-air gear sets (117 l + 7.4, 97 l + 5.7) do not plane at 12 kt in the probe's window
  (`hooked` 0): read those rows as "not planing". The window starts from rest at 15 s; at 24 kt the player's rake differs
  from section 3.2 by 0.9 degrees (a different window). Tool runs side by side in one project folder worked (12 at once).
- Not verified: the 3-minute full `tools/test_parallel.sh unit` after this step (only a tool and docs changed; no code
  under `Game/`).

## P0-c (step 7, the second pass; Claude Opus 5.5, the plan's "A" model; 19 December 2026)

The result and the targets are in [videos_stance.md](videos_stance.md); the script is `tools/stance/video_stance.py`
(`frames`, `grid`, `measure`). Choices I made, each with its reason:

- **Frames pulled from the videos by the script** (ffmpeg, `-ss` before `-i`), so the table can be made again; checked
  identical to the overhaul's `stance_ref` frames on 08 2.8, 07 3.0 and 05 9.5 (difference 0).
- **The first pass's marks copied, two sets replaced**: 08's hips re-marked (they sat on the shorts' seam), 07 at 3.0
  re-marked (its body marks were about 90 px off the body; `sailor_forces.FRONT`'s are used, with the mast to the
  frame's top). The first pass's own "p" readings (05 36.0 boom, hands, trunk, hip angle; 05 10.5 knee) are left out
  of the numbers.
- **Video 14 added** (PWA training, 1280x720, an FPV drone behind the boards) for the lean from astern; only 52 s is
  kept: at 153 s the mast foot cannot be found, at 177 s the camera's yaw turns the mast's picture to leeward.
- **Video 04 used for the rig only** (the sailor is behind the sail's film): its rake, and the front foot against the
  mast foot as a share of the board's length (a ratio along one line, which foreshortening does not change).
- **05 at 34.5 used for the upper body only** (the caption hides the legs), scaled by the trunk (0.288 of stature).
- **The lean is not replaced** (24 +-6 stays): the views cannot give it better (the mast's bend, the rake and the
  camera's yaw each move it by 5 to 10 degrees; written out in videos_stance.md).
- **Rule 10's proposal**: the arm 95 to 130 degrees from the trunk and the hands within 12 cm below to 15 cm above the
  eyes along the trunk; the deck measure printed, not held.
- **Not used**: the body tracker (its model and outputs are not on this PC).

For the lead and the next packages: the probe should print, in its side picture, the hang from the front ankle to
the centre of mass, the arm-to-trunk angle and the hands over the eyes along the trunk, and take the boom's share of
the height the way the frames do (the ankle-to-eye path / 0.897), so the targets compare like with like (rule 11).
The scoreboard's own `hang deg` (3D, the feet's middle to the body point) is not the videos' hang.

Not verified: how the frames' side views stand against the probe's square side camera (08 is a fly-by, 04 from a
boat); the board length of video 04 (2.35 m is an estimate); everything about how it feels to sail.

## P0-d (step 8: the probe measures the game as the videos were measured; Claude Sonnet 5.5, 19 December 2026)

`tools/graphics/stance_probe.gd` (`_measure()`, printed by `_print_pose()` and `--score=1`) and `tools/stance/scoreboard.py` got
three columns, with the formulas of `tools/stance/video_stance.py`: `p_hang_com_deg` ("hang deg (side picture)": front ankle to the
physics' body point projected into the side picture, from the deck's normal), `p_arm_to_trunk_deg` (angle at the shoulders' middle,
hips' middle to hands' middle) and `p_hands_over_eyes_body_cm` (hands' middle minus the head's centre on the trunk's axis, cm at 1.75 m;
picture height = front ankle-knee-hip + hips-shoulders + shoulders-head path / 0.897). Choices: the deck's line in the picture is the
board's aft axis through the front ankle (the videos' deck mark); hands = `fig.hands` middle, eye = `fig.head`; the body point is
the physics' (a getter was not needed, nothing under `Game/` changed). The old 3D `hang deg` and `hands over eyes m` stay.
`baseline.md` and `baseline.csv` were run again (`--label=baseline`): **all 18 old rows' old columns and the push_check rows are
identical to the digit** (checked by script); the new columns sit beside their old ones. "Against the videos" is the block at the
end of `baseline.md`. At 18 kt every value is outside both the light and full video ranges, on both controllers.
Not verified: the camera differs (the probe's side camera is 50 degrees off the bow, the frames are near-square side views).

### P0-b repair round (19 December 2026; after two reviewers)

1. **Square side picture.** `stance_probe.gd` now projects the side picture orthographically along the board's sideways
   axis (`_side_square()`: deck line = fore-and-aft axis). Every `p_*` number is square; the old 50-degree camera's
   numbers stay as `p_*_cam50`. Elbows and arm to trunk are the skeleton's true 3D angles. New `hands over eyes square to
   the deck`. At 18 kt autopilot: hang 41 (was 57 cam50), trunk 5 (33 cam50).
2. **Third controller `fleet`** (`--controller=fleet`; scoreboard default `autopilot,player,fleet`): a node with
   `own_config_copies`, `AiHands` on its controller, holding TWA 90 by `LearnedSkipper.steer_toward_twa`, push 0.75
   (estimate), no skipper. Its stance at 18 kt is the player's (rake 12.0, boom 1.37, hang 36, gap +0.52).
3. **Arm gap** uses `RigVisuals.windward_arm_offset()` (read through the node's `_rig`): autopilot +0.15, player +0.53.
   The ruler's bias is in baseline.md.
4. `physics_overrides.gd` comment says the stance group reaches the simulation's copy only; `run_push.gd` prints the stance
   lines (and `push_check.sh` shows them); baseline.md's 0.897 is tied to Drillis and Contini (0.936 - 0.039); the test's
   comment and PHYSICS_SPEC 17.20 corrected (comments only, no recorded number touched).
5. Baseline run again (27 probe cases, 80 s): baseline.md and baseline.csv replaced; `tools/check.sh` 655 files, 0 failed;
   `test_stance_candidate`: all pass.

### P0-c repair round (after R-pic; 19 December 2026)

All seven points answered in [videos_stance.md](videos_stance.md), section "Repair round"; the marks changed in
`tools/stance/video_stance.py` (08 at 2.8: the deck and the hip; 08 at 3.2: the eye, the hip, the mast foot flagged
outside the frame; 05 at 9.5: the deck, the elbow, the eye; 05 at 34.5: R-pic's shoulder, hip, elbow and hand). Choices:
the deck is the middle of the rail's band (the top and bottom edges differ by 3 to 8 degrees); the ranges are pooled
with a line per rider; the side frames' yaw (40 and 55 degrees off square, lower bounds) comes from the nose-to-mast-
foot length against the game's 72 cm board; the probe's `_cam50` picture (40 degrees) is named as the one to compare
with; the probe's hips definition is given with the back ankle taken 0.59 m aft (the game's straps, an estimate).
I did not edit the probe or the baseline (another agent's, e755a36).

## P0-e (the probe at the videos' own camera angle; Claude Sonnet 5.5, 19 December 2026)

`tools/graphics/stance_probe.gd` takes `--view_yaw=40,55` (degrees off square toward the bow; a list) and `--view_side=windward|leeward`
(default windward). For each yaw `_side_yawed()` makes an orthographic, level picture (horizontal = aft x cos(yaw) + camera side x sin(yaw))
and `_picture_numbers()` gives in it every number of the videos' table with the suffix `_y<deg>`: hang, trunk, hip f/b, knee f/b, hips up
and out (the probe's both-ankle definition and the videos' front-ankle one), elbow f/b and arm to trunk as picture angles (the 3D ones stay
as `p_elbow_f`, `p_arm_to_trunk_deg`), hands over the eyes (deck, trunk), hands over the shoulders, and `p_boom_share` (hands above the
deck line through the front ankle / (path / 0.897)). `--view_yaw=0` reproduces the square numbers. Every old column is unchanged
(checked by script against the old `baseline.csv`: 34 of 34 rows identical in the old 41 columns; the new 32 columns are appended).
`tools/stance/scoreboard.py` runs the probe with `--view_yaw=40,55` (option `--view-yaw`), and writes two blocks (video 08 at 40, video
05 at 55; player, fleet, autopilot; 18 and 24 kt; default gear) with each rider's ranges from `videos_stance.md` and in/out. `baseline.md`
and `baseline.csv` replaced; baseline.md says the square picture is no longer compared with the videos.

Choices: the camera side is **windward** (videos_stance.md; and in v05 at 10.5 s the sailor stands on the camera's side of the rig); the
angles are 40 and 55, the estimated lower bounds, so the "game outside the range" verdicts are not helped by a larger yaw (a larger yaw
would move the hang toward the 3D value). Boom share on the video side = boom m / 1.75. Not verified: the true angles (lower bounds), how
well an orthographic picture matches a lens; the game's board heels 2 to 3 degrees and the picture ignores it.
