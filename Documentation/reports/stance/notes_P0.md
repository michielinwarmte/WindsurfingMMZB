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
