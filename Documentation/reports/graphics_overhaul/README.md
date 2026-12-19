# The graphics overhaul (18 to 19 December 2026): the map of this folder

Open this first. The lead's own account of the latest state is the "State" block in
[PROGRESS.md](PROGRESS.md); where this page disagrees with it, PROGRESS.md wins.

## What the work was

1. Picture only: nothing under `Game/sim/`, `race`, `net`, `maps` or `config` changed (every join checked).
2. Show what the physics already computes: the sail's twist, mast bend, belly and flip; the
   sailor's knees, hang-back, press and near-falls (E08, E16.S07).
3. A detailed sailor (free MakeHuman base, built in Blender) in a racer's kit. Three tracks (R rig,
   B body and kit, F figure in the game), later a fourth (S the sail's look), and a joiner.
4. After the team saw the first pictures the bar became "like real video frames" (PLAN D8), and
   every milestone from the second on got an independent review (PLAN D9, [briefs/REVIEWER.md](briefs/REVIEWER.md)).
5. Milestone 3 was rebuilt to real frames: feet in the straps, a seated stance, a new sail.

## Where it stands

- Branch `graphics/overhaul-18dec`, pushed. **Nothing is merged to `main`.**
- The joined game is `4ee465a` (PROGRESS.md; [join_m3.md](join_m3.md), [join_m3_r1.md](join_m3_r1.md),
  [join_m3_r2.md](join_m3_r2.md)). Earlier joins: `02d061e` (milestones 1 and 2), `cea5c87`, `a8b4ce9`.
- **No standalone play folder was built**: C: has about 3.2 GB free; a build needs about 6. To look
  at it anyway there is a launcher folder, `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics`:
  each launcher starts the installed Godot on this work folder (its `README.txt` explains).
- Reviews, in `.screenshots/review/` (not in git): the sail `sail_m3` (fail), `sail_m3_r1` (fail),
  `sail_m3_r2` (ready, in the sail's folder); the sailor `sailor_m3` (fail), `sailor_m3_r1` (ready as
  "the stance on today's rig"), `sailor_m3_r2` (in the figure's folder). The sailor's round 2 pose
  (`78e00c1`) fails at 24 kt and is **not** in the joined game; it stays on `graphics/sailor-figure`.
- Final pictures and their story: [SHOWCASE.md](SHOWCASE.md).

## The documents here

| Document | What it is |
|---|---|
| [PLAN.md](PLAN.md) | The plan: the team's decisions D1 to D9, the tracks, the rules, the milestones |
| [PROGRESS.md](PROGRESS.md) | The lead's running account: State block, token ledger, log. Continue from here |
| [SHOWCASE.md](SHOWCASE.md) | What the night gave, for Max and Michiel; final pictures in `pictures/showcase/m3/`, the first ones in `pictures/showcase/` |
| [join_m1.md](join_m1.md), [join_m2.md](join_m2.md), [join_m3.md](join_m3.md), [join_m3_r1.md](join_m3_r1.md), [join_m3_r2.md](join_m3_r2.md) | The joiner's reports: merges, checks, tests, pictures, code review (and [baseline.md](baseline.md), the preflight before any change) |
| [briefs/](briefs/) | What each agent was told: `COMMON.md`, `REVIEWER.md`, `wave1_*` to `wave3_*` per track |
| [notes_rig.md](notes_rig.md), [notes_sail.md](notes_sail.md), [notes_figure.md](notes_figure.md), [notes_body.md](notes_body.md) | Each track's notes: done, choices, failed, what still differs |
| [sources_rig.md](sources_rig.md), [sources_sail.md](sources_sail.md), [sources_figure.md](sources_figure.md), [sources_body.md](sources_body.md) | Each drawn thing, its physics field, where its numbers come from |
| [physics_requests_rig.md](physics_requests_rig.md), [_sail](physics_requests_sail.md), [_figure](physics_requests_figure.md), [_body](physics_requests_body.md) | What the physics would need to offer, per track |
| [sailor_model.md](sailor_model.md), [SKELETON.md](SKELETON.md) | The sailor's body: build, licences, bones, kit parts |
| [research/](research/) | Reference notes; key ones: [stance_from_videos.md](research/stance_from_videos.md), [sail_from_videos.md](research/sail_from_videos.md), [rig_rake_for_the_team.md](research/rig_rake_for_the_team.md), [sim_inventory.md](research/sim_inventory.md) |

## For the physics team

Most important first. No physics file was changed.

1. **The rig stands too upright (the main finding).** Beam reach, 18 and 24 kt, in the game: rake
   about 18 degrees (videos: 33 to 41), lean to windward about 22 (video 07: about 28), boom at the
   hands 1.13 to 1.16 m above the deck (the videos' stance: about 0.94 m). So the hands sit at eye
   level, the harness lines are too long, the hips too high. By hand arithmetic, rake and lean
   explain the whole gap. The picture follows the physics, so this work cannot mend it: a decision
   for Max and Michiel, options listed without a choice. Detail:
   [research/rig_rake_for_the_team.md](research/rig_rake_for_the_team.md); FQ9 in
   [physics_requests_figure.md](physics_requests_figure.md); open question Q55 in
   [QUESTIONS.md](../../backlog/QUESTIONS.md); ROADMAP PH47.
2. **The gybe: the boom changes side in one step** (the rig whips over in about 0.2 s) and, in the
   first review's run, the board slowed from 22 to 4 kt. `.screenshots/review/sail_m3/REVIEW.md`,
   `sail_m3_r1/REVIEW.md`.
3. **Fields that never move in the game**: `leg_sway_m` and `harness_jolt_n` are always 0 (the
   harness rope is off), the rider's pitch and roll rates are 0 (switches off), the fall shares stay
   under 0.31 (FQ1, FQ3, FQ7, FQ8 in [physics_requests_figure.md](physics_requests_figure.md)).
4. **Fields the figure would like**: per-foot press (FQ2), a "hooked" state (FQ4), the arms' own
   force (FQ5), the centre of mass's 30 Hz alternation at 24 kt (FQ6). Same file.
5. **Public getters**: the rig reads the private `SailModel._strip_on` and `_strips` (P1, P6), so a
   rename breaks the picture silently. [physics_requests_rig.md](physics_requests_rig.md)
6. **Sail and mast numbers with one source**: mast bend 0.11 m drawn against about 0.2 m in video 07
   (P3); belly from one batten's measurement (P7); the twist's steady table kept by the picture
   (P2); the rig's inertial load (P4); the top strips' load share (P5). Same file.
7. **Not in the physics, so not drawn**: wetness of the sail after a fall; the sun's direction as
   a number ([physics_requests_sail.md](physics_requests_sail.md)); the body asks for nothing ([_body](physics_requests_body.md)).

## Not done and not verified

- **The graphics card's time was not measured** (it read 0.00 ms: the window had no GPU surface that
  night). Only triangle counts were taken (a sail 8,274 to 13,602 before round 1, the default
  sail 9,822 after).
- **The cost with 21 boards**: not measured. Likely cost: `figure_skeleton.gd` allocates per board
  per tick ([join_m3.md](join_m3.md), review item 1).
- **How it looks in motion on a person's screen**, and how it feels: not judged. The reviewers took
  still pictures; the tack, gust and chop were not re-shot in the last round; the 3137 x 1263
  window was not tried.
- **No standalone play folder** (disk; a launcher folder instead, see above). Not judged: glasses on a sailor in the game, a planing fleet at mid
  distance, bare feet on starboard tack, gybes at 12 and 24 kt.
- **Postponed parts of wave 3**: [briefs/wave3_R.md](briefs/wave3_R.md) (board and fin cues, small
  parts, surfaces); the rest of [briefs/wave3_B.md](briefs/wave3_B.md) (not verified which parts
  were built); PLAN F3.1 and F3.2: the gybe's foot change, limp falls, the fleet's cost.
- Last join's checks: `tools/check.sh` 649 files, 0 failed; 1504 unit tests, the one known red
  (`test_left_in_the_middle_the_board_sails_exactly_as_before`). Other suites: not run for this work.
