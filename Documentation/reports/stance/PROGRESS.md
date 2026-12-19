# The stance: progress

The plan: [PLAN.md](PLAN.md). **This file and the plan are kept up to date on the branch
`stance/candidate` only** (home folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig`).
The copy on `graphics/overhaul-18dec` is the state of 19 December 2026 and is not updated.

## State (update after every step)

- **NOW (19 December 21:50): the window reached 90 %** (Max's line); R-phys of P1 was told to
  finish the check it is on and report, marking what it could not finish "cannot tell"; nothing
  new starts until the reset at 00:10 (a wake-up is set for 00:14). Week 41 %. **R-phys reported
  at 21:55: join P1 with named limits** (verdict under "Reviewers' verdicts"). **Next after the
  reset, in order:** (1) **P1's one repair** (to P1-a's agent): the Space gybe from a beam reach at
  24 kt in waves that fails with the switch on (a blocker for ever switching it on; the likely
  cause R-phys names: at a manoeuvre's start a trim above 1 is clamped to 1 at once, before the
  bleed, `player_controller.gd` about 1178 to 1182); the spec 17.21's "on the plane" made exact
  (rake-first starts at 15 kn of boat speed and is full at 19, from `planing_steer_from_ms`); the
  unused `_rail_on` (about 1219); `run_matrix.gd`'s relative `--out_dir` writing into `Game/`
  (the untracked `Game/.sim_output/p1d/` is left in place). (2) **R-phys's re-check** with its
  unfinished points: the validation suite with the switch off, the lake hold-out, the flat matrix
  off against on, the push check. (3) **The join of P1** (check, the unit suite, push) **and its
  play folder** with a checklist (a Sonnet agent). (4) **V2** (the seat; it carries R-pic's V1 item:
  the shoulder cap matte and darker, 0.30 to 0.35). **Written down as failing in P1** (the plan:
  what still fails after the repair is written down, the next packages go on): lean 20 or more and
  arm gap 0.1 m or less on the 97 l board with the 5.7 sail (the rake's 25 degree stop: P2) and
  the arm gap elsewhere (+0.11 to +0.22: P3's linked body).

- **Earlier (19 December 19:16): V1 runs** after the window's reset (window 4 %, week 27 %; the
  watch probes every 2 minutes, stops at 90 % of the window or 80 % of the week). Branch
  `graphics/stance-v1` from `stance/candidate` (`7a9e5ec`), in the worktree `-graphics-body`.
  **V1-a (Sonnet, step 1: where the arm's girth goes, `tools/stance/arm_girth.py` and a pose dump)
  done 19:19, commit `35ac73a`)**: rest against posed at 18 kt, girth as the convex hull of the
  arm's skin: the worst cut is the left upper arm at 25 % (the deltoid), 41.6 → 36.0 cm (autopilot)
  and 36.2 (player), -13 %; the right one at 25 % gets 3 to 4 % thicker; the right forearm at 50
  and 80 % -7 to 8 %; the player's upper arm at 80 % -6.8 %; all else -0.6 to -4.7 %. So only the
  left deltoid fails "no cut over 10 %"; no band-thin pinch found, **but the hull cannot see a
  dent or an arm flattened to an oval**. The face is 14.1 cm wide; the mid upper arm 32 cm round,
  about 10.2 cm across, **0.72 of the face at rest** (the target is 0.75 to 0.95); the forearm
  0.56. Tools: `tools/stance/dump_arm_pose.gd`, `tools/stance/arm_girth.py` (notes_V1.md has the
  commands). **V1-b (Opus) running since 19:20**: it measures the arm's width in the pictures
  first (the done-when line is a picture measure, and Max's complaint is what he sees), then
  mends in the plan's order. **V1-b done 19:51** (commits `a7a4851`, `bb649e6`, `efad0f3`,
  `ee00015`, pushed): at 18 kt the arms are *not* raised against the trunk (14 to 42 degrees from
  the chest's down; rest is 39; the trunk leans back), so the plan's cause does not occur there.
  The real faults: the front arm, swung in, flattened on its inside (narrowest 11.0 → 9.2 cm at a
  third down); the left 25 % cut's 13 % mostly the rest cut catching the armpit's fold; skin
  through the left armpit (vest 9 mm, lycra 15 mm). Mends: (a) the collarbone lifts a third of the
  arm's lift above 30 degrees (Inman, Saunders and Abbott 1944; under 3 degrees at 18 kt, about 9
  at 12 kt; kept); (b) the upper arm's own skin past the armhole weighted fully to the arm (the
  mend that counts); (c) not done (the upper arm twists only 1 to 8 degrees); step 3: the
  armholes cut 5 degrees deeper (pokes now 0; the lower rim a little less tidy at 0.3 m). **The
  worst girth cut 13.4 / 13.0 % → 9.5 / 9.5 %** (autopilot / player; next the right forearm's
  middle, 8.4 / 7.4 %). **The picture widths (share of the face, ahead, 45 degrees, the follow
  camera) were already in range and stay: upper arm 0.78 to 0.85 / 0.75 to 0.85, forearm 0.51 to
  0.65** (from windward the arm is end-on: not measurable). Tests: sailor 61/61, figure 30/30,
  check 655/0, unit 1523/1524 (the known red). Open: at 12 kt the left elbow end and the left 25 %
  lose 11 %; at 24 kt the autopilot's right arm lies across the chest (a stance matter for P1
  and V2). **So the plan's own picture line cannot explain Max's "way too thin"**; V1-b's guess:
  the vest's wide padded shoulders. **V1-c (Sonnet) running since 19:52:** the pictures next to
  the real frames, and the real riders' arm width against their face, shoulders and chest
  measured the same way as the game's. **V1-c done 20:00** (commit `4f82d87`, notes only):
  before and after the mend look the same at 18 kt in every view, both controllers; sheets in
  `-graphics-body/.sim_output/stance_v1/sheets/` (ahead, side, windward, close from ahead and
  windward, the player's camera, the twelve sailors front and back). **Real against game (by eye
  on gridded zooms, about +-15 %; real v07 at 3, 7, 10 s and v08 at 3 s):** upper arm / face 0.66
  against 0.78 to 0.85; forearm / face 0.50 against 0.53 to 0.60; **shoulders / face 2.3 against
  3.6; chest / face 2.0 against 3.0**; upper arm / shoulders 0.28 against about 0.22; forearm /
  shoulders 0.22 against 0.145. So against the face the game's arms are about 20 % *thicker* than
  real; **the trunk is what is off: the shoulders (the vest's padded caps) about 57 % and the
  chest about 50 % wider than real**, so the arms read 20 to 35 % thin against the trunk (the
  forearm against the shoulders worst, -34 %); the black sleeve also merges into the dark shoulder
  cap; at the follow camera the sailor is about 75 px tall, an arm about 4 px. **R-pic (Opus)
  running since 20:01**: V1's lines, and the trunk-width finding checked in centimetres against
  an anthropometric table before any repair (the plan lets the lead decide visual matters by the
  videos; no stop for Max). **R-pic done 20:08** (verdict below: keep V1; the trunk is *not* too
  wide in centimetres; the arms read thin from too little contrast between the dark shoulder and
  the black sleeve, and the forearm is about 8 % under the anthropometric table). **The repair,
  by V1-b's agent (Opus), running since 20:09:** a lighter shoulder panel as on video 07's
  wetsuit, the forearm about 8 % thicker in girth, the vest's 8 mm poke at 24 kt. **Done 20:24**
  (commits `b7e42a9`, `ae74abf`): a light shoulder panel down the outside of the upper arm (about
  40 % of its length, from v07 at 3.0 s) in `sailor_suit.gdshader`, the panel colours lighter
  (from 0.08 to 0.32 to 0.20 to 0.60, after the frame's panel 0.30 to 0.63 against the black sleeve
  0.10 to 0.12); the player's close shoulder cap 0.18 → 0.49 in lightness; the forearm's push 2.6
  → 6.2 mm (belly 28.8 → 31.1 cm, ANSUR's 31.0; middle 24.5 → 26.5); the armhole tilt 5 → 7 degrees
  (left armpit at 24 kt 8.0 → 1.0 mm; **the right armhole's front at 24 kt 2.8 → 5.2 mm at one
  vertex, worse**; the right strap at 18 kt 2.6 mm as before); tests sailor 61/61, figure 30/30,
  check 655/0, unit 1523/1524. In the picture the forearm's belly is now 0.66 to 0.70 of the face,
  over the plan's 0.65. **R-pic's re-check done 20:27: join, with named limits; V1 joined
  20:28 (`87b96a5`)**; the join's checks passed (check 655/0; unit 1522 of 1524: the known red
  and the stopwatch `test_the_weight_costs_little_per_board` under parallel load) and it is pushed. **Carried into V2** (R-pic's MINOR): the
  shoulder cap close from ahead reads as a big shiny stuck-on pad: take its shine off and darken
  it toward the frame's 0.30 to 0.35. **Next: P1** (rake-first steering, Opus) in `-graphics-figure`
  on `physics/stance-p1`, once the join's checks pass. **P1-a (Opus) running since 20:32**
  (steps 0 to 3 and 5: the "all off" guard extended with a fleet, a port-tack and another-gear
  run first; the helm split; the switch reaching the fleet too; the scoreboard; the 97 l / 5.7
  case; the pictures against the videos); then P1-b (Sonnet, step 4: the matrix and the push
  check), R-phys, the join and the play folder.
- **P1-a done 20:59** (commits `cbe48aa` step 0 alone, `11ea1ff`, `75a3200`, `f792c65`, pushed;
  notes `notes_P1.md`, table `p1_on.md`). **Step 0:** the "all off" guard also sails four runs
  recorded at `fa54a89` (the fleet at 18 kt, the player on port tack, the player on 97 l / 5.7 at
  24 kt, the fleet on 97 l / 5.7 on port tack): bit for bit. **The switch** (`--stance.player_rake_first=1`,
  and `--stance.player_rake_first_share=<0..1>`, 1 when on): `PlayerController._steer_at_rate`
  feeds a slow trim (up to 2) and the quick part into `Helm.hold_rake_first`; off, the old code
  runs unchanged (the lead read the diff); it reaches the fleet (doc comment, PHYSICS_SPEC
  17.21); `helm.gd`, `Game/race`, `Game/net` unchanged. **Done-when (player / fleet, 18 and 24 kt,
  share 1):** lean 20 or more: **met** on the default gear (20.4 to 21.7) and 117 l / 7.4 (20.0 to
  21.7; the fleet at 24 kt 19.96), **not met on 97 l / 5.7** (14 to 17); arm gap 0.1 or less:
  **met only** on 117 at 18 kt (+0.09) and 97 at 18 kt (+0.02 / +0.03), elsewhere +0.10 to +0.20
  (was about +0.55); speed not lower: **met** on the default and 117 (+0.0 to +0.8 kn) and 97 at
  18 kt (+5.0 / +7.7), **not met on 97 at 24 kt (-5.3 / -2.4 kn)**; validation with it off 40 of
  50 before and after (the same 8 reds); unit 1523 of 1525 (the known red and the stopwatch).
  **Why 97 l / 5.7 at 24 kt:** the rake sits at its 25 degree stop, so every correction goes into
  the tilt; at 20.75 s it heels 28 degrees to leeward, the reflex eases the sheet, the sailor comes
  in, the trim winds up to 1.5 and the board stays slow (no fall); the yaw budget: the leaned
  rig's forward drive (+27 → +113 N m); a 35 degree stop (a test only) ends it: **P2's rake stop**.
  Shares 0.75 and 0.5 cost 4 to 8 degrees of lean everywhere, so share 1 is kept (the plan's
  "Decide"). In waves: faster, heel 4 → 11. At 12 kt the default player loses 1.9 kn (outside the
  done-when lines). Pictures (`-graphics-figure/.sim_output/p1/pictures/sheets/`): the rig leans
  over the sailor with a lower boom; at the videos' angles the trunk, hips and hands move away
  from the targets (the drawn seat: V2). **P1-b (Sonnet, 21:00 to 21:12, commit `7e1a88f`):** the
  matrix (27 cases, 12 / 18 / 24 kt) and the push check, off and on. The switch takes effect in
  the matrix (straight at 18 kt 13.17 → 13.55 m/s, 24 kt 14.80 → 15.23; the "No field" error is
  `run_matrix.gd` line 428's override groups, harmless; the matrix prints no "Stance switch"
  line). **Flat:** all 24 manoeuvres complete both ways; falls 2 → 4 (new: gybe_beam 24 kt at
  26.3 s, and run_left 18 kt at 38.5 s after the run was done at 27.0 s). **Waves:** 0 falls both
  ways, but **gybe_broad at 12 kt never crosses with it on** (ends at TWA 128; it completes off at
  34.8 s): **the done-when line "no manoeuvre that completed off fails on" is not met.** Tacks 0.4
  to 1.1 s slower, gybes 0.6 to 3 s (gybe_beam_key at 12 kt in waves 6.8 s); after run_left at 18
  kt the speed falls 3.2 → 0.4 m/s flat and 4.3 → 0.4 in waves. **The push check** (gusts and
  waves, 0 falls in all 8): speed made good off → on 12.36 → 12.92 (18 kt, TWA 100), 8.37 → 8.37
  (18, 135), 13.82 → 14.48 (24, 100), 15.04 → 14.93 (24, 135). **"Just go":** the straight case
  holds its course (heading range off → on: flat 0.5 → 0.8, 0.2 → 0.7, 0.1 → 0.2 degrees; waves
  1.7 → 2.0, 2.2 → 2.5, 2.1 → 4.0); the 24 kt wave run is less calm on (yaw 27.7 against 15.7,
  heel 9.0 against 4.6, 12 sheet reversals against 0). **Next: P1's "Decide" by its builder (P1-a's
  agent), before R-phys:** the failed gybe, the two new falls and the stall after the run (the
  trim's wind-up, or rake-first in a manoeuvre's ends), then R-phys reviews the whole. **Sent 21:15.**
- **P1's "Decide" round done 21:41** (commits `07dc889`, `91539eb`, pushed; notes_P1.md "Decide
  round"; comparisons in `-graphics-figure/.sim_output/p1d/cmp6_*.txt`). The cause: rake-first also
  steered the tack and gybe carves (which need rake and tilt together), its trim wound up to +-2,
  it steered below the plane (the stall), and a gybe started with the hold's trim, about twice
  `Helm.steer`'s for the same course. **The mend (switch on only):** rake-first acts only in the
  course hold on the plane (its share times `_planing_blend()`, 0 in a tack or gybe and below the
  plane; a key turn keeps it, because the fleet steers with the stick nearly always); at a
  manoeuvre's start the trim is bled over 1 s (an estimate) to (1 - share / 2) of itself (cutting
  it at once gave three falls). **1. partly fixed:** gybe_broad at 12 kt in waves completes (34.8
  s, as off), **but gybe_beam at 24 kt in waves never bears away with it on** (ends at TWA -80; off
  completes at 33.8 s). **2. fixed:** no new falls, flat or in waves; run_left at 18 kt no stall
  (3.20 m/s, as off). **3. mostly fixed:** manoeuvre times -0.7 to +0.8 s against off; the 24 kt
  wave straight run still less calm (yaw 29.1 against 15.7, heel 7.9 against 4.6, 10 sheet
  reversals against 0). **Lean and speed on (18 and 24 kt):** default and 117 l / 7.4, player and
  fleet, lean 19.7 to 21.7, speed +0.3 to +1.2 kn; 97 l / 5.7 at 24 kt player 29.6 kn (off 28.4),
  fleet 26.7 (-0.8); **97 l / 5.7 at 18 kt never planes from rest, so rake-first stays off: 15.8
  kn as off (step 2's 20.7 kn lost)**. Tests: `test_stance_candidate` 5 of 5 (all off bit for
  bit); validation with it off 40 of 50, the same 8 reds. An untracked `Game/.sim_output/` appeared
  in the folder (some tool writes inside `Game/`; not deleted). **R-phys (Opus) running since
  21:42** (with a hold-out case the builder did not use). (V1-b: Opus, steps 2
  and 3: the collarbone, the skin's weights, the twist bone, the vest), V1-c (Sonnet, step 4: the pictures next to the real frames), R-pic; then
  the join and P1.

- **Earlier (19 December 16:16): P0 is joined into `stance/candidate` (`c02941c`); paused at 90 %
  of the window** (Max's line since about 16:00), week 26 %; the window resets at 19:10 and a
  wake-up is set for 19:14. The join's checks passed and the join is pushed: `tools/check.sh` 655
  files, 0 failed; unit 1522 of 1524 (the known red, and `test_rig_flex`'s stopwatch under the
  parallel load, 0.0585 against 0.05 ms, which passes alone). **Next, after the reset: V1** (the
  shoulder; Blender; A for its step 2, B for steps 1 and 4; in `-graphics-body` on
  `graphics/stance-v1`) **and P1** (rake-first steering; A; its switch must reach the fleet,
  which steers through `Helm.steer` like the player; **its first step adds a fleet (`AiHands`)
  run, and a port-tack and another-gear run, to the "all off is 0906d09" test, recorded before
  any code changes**: R-phys's named limit). V1 first (the plan's order; it needs nothing).
- **Earlier the same afternoon (16:08): going on to 90 % of the window** (Max, about 16:00: "you can go to
  90% but you need to check more often"; the watch now probes every 2 minutes and stops at 90 %
  of the window or 80 % of the week). Window 81 %, week 24 %. P0-e done 16:12 (below); R-phys's
  re-check 16:13 to 16:14: P0 may be joined, with named limits. The order was: **(1) P0-e** (Sonnet, a
  short tool step, in `-graphics-figure` on `physics/stance-p0`): the probe gets a side camera at
  each video's own angle (`--view_yaw=`; video 08 about 40 degrees off square toward the bow,
  video 05 about 55, both lower bounds) and gives in that picture every number the videos were
  measured on, the elbows, arm to trunk and the hands along the trunk too (the videos' are picture
  angles of foreshortened arms); the scoreboard compares each target in the camera of the video
  it came from; the square picture is never compared with the videos; the baseline again.
  **(2) R-phys's re-check** (a message to the same reviewer) of the tools repair `e755a36` and of
  P0-e. **(3) P0's join** into `stance/candidate` (check, the whole unit suite, push; PLAN.md
  section 3.1 points to the targets table). **(4) V1** (the shoulder) and **P1** (rake-first
  steering, which must reach the fleet too: it steers through `Helm.steer` like the player).

- **19 December 2026, 14:20: the lead started on the new account** (a chat on Opus 5.5 in the
  home folder). Max granted all of PLAN.md section 9's permissions. **P0 runs now:** branch
  `physics/stance-p0` from `stance/candidate`, in the worktree `-graphics-figure`; first agent
  P0-a (Opus: steps 1 to 3, the switches' home and the tools' options), then P0-b (Sonnet: steps
  4 to 6, the arm gap, the scoreboard, the baseline), then P0-c (Opus: step 7's second pass),
  then the reviewers R-phys and R-pic. Usage at the start: 5-hour window 1 %, week 11 %.
- **P0 steps 1 to 3 done (P0-a, Opus, 14:18 to 14:42; commits `9fbb058`, `0c43f96`, `3d49654`,
  pushed; the lead checked the branch and read the diffs under `Game/sim/` and the controller).**
  Before any change: `tools/check.sh` 652 files, 0 failed; unit 1519 of 1520 (the known red).
  **The switches' home:** class `StanceCandidate` (`Game/sim/config/stance_candidate.gd`), resource
  `Game/config/stance_candidate.tres`, one field so far, `player_rake_first` (false, read by
  nothing until P1); override group `--stance.<field>=`; the shared instance
  `StanceCandidate.active()` reads the `.tres` and the command line itself (the player's board is
  made before `main.gd` reads its options); every `WindsurferSim` and every `PlayerController`
  takes its own copy when made (field `stance_candidate`); `main.gd` logs "Stance switch (every
  board)". No file in `Game/race/` or `Game/net/` changed. Spec: `PHYSICS_SPEC.md` 17.20.
  **The test "all off is 0906d09":** `test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09`
  (`Game/tests/unit/test_stance_candidate.gd`): 12, 18, 24 kt, autopilot and player's controller,
  8 s from rest, 20 numbers per run compared bit for bit, recorded twice before any code changed;
  three more tests show the switch reaches the player's board, an AI board built as `RaceRunner`
  builds it, and both controllers. Validation 40 of 50 before and after, the same 8 reds
  (`test_polar_sweep` 4, `test_living_skipper_fleet`, `test_push_warning`, `test_skipper`,
  `test_waves`); unit after step 3: 1523 of 1524 (the known red; a `test_rig_flex` timing test
  failed once under parallel load at 0.0504 against 0.05 ms and passes alone). **The tools:**
  `figure_stance.gd` and the stance probe take `--gear_board=`, `--gear_sail=`, the physics
  overrides and `--stance.`. For P1: AI boards also steer through `PlayerController`, so the
  rake-first switch is read only when `hands == null`; a switch read in the substeps is copied in
  `_copy_configs()`. Notes: `notes_P0.md` on the branch.
- **Calibration (P0 step 8):** P0-a, about one L package (230 k tokens, 24 minutes), cost 12 % of
  the 5-hour window and 2 % of the week. So an M package costs well under 40 % of a window: by
  section 8's table, **packages as written, reviews in the same window; 80 % of a window is the
  only line** (Max, 15:30: "80% not 60%").
- **P0 steps 4 to 6 done (P0-b, Sonnet, 14:44 to 14:52; commits `59b26eb`, `2cb5721`, pushed;
  `tools/check.sh` 655 files, 0 failed; nothing under `Game/` changed).** The scoreboard:
  `python -I tools/stance/scoreboard.py --label=<name> --jobs=12 [--switches="--stance.x=1 --sail.y=40"]`,
  18 probe cases (3 winds, 2 controllers, 3 gear sets) and 4 push-check rows (18 and 24 kt, TWA
  100 and 135), about 70 s, deterministic; the table in `.sim_output/stance/scoreboard_<label>/`.
  The probe prints it with `--score=1 --score_from=15` (median over t = 15 to 40 s). The baseline:
  [baseline.md](baseline.md) and `baseline.csv` (on the branch; joined at P0's end). **The arm
  gap** (`_arm_gap()` in `tools/graphics/stance_probe.gd`): shoulders at 0.818 of the stature
  from the feet's middle along the line to the body point; hands at the physics' grip moved
  0.285 m out to the wishbone's windward arm; reach 0.62 m (Drillis and Contini 1966). At 18 kt,
  default gear: **player 1.17 m, gap +0.55 (met: round 2 said about 1.1 m); AI boards 0.81 m,
  gap +0.19** (the plan guessed about 0 from the drawn pose). The 18 kt rows agree with section
  3.2 within 0.5 degrees and 2 cm (AI: rake 17.5, lean 21.4, boom 1.17, 23.0 kn; player: 10.9,
  9.3, 1.37, 22.2 kn). The light-air gear (117 l with 7.4, 97 l with 5.7) does not plane at 12 kt
  in the window: those rows are "not planing". The push check: 0 falls at baseline.
- **P0 step 7, second pass, done (P0-c, Opus, 14:55 to 15:12; commits `a973a8c`, `f0c1a1a`,
  `d74056b`, pushed).** 14 frames from 5 videos (04, 05, 07, 08, 14), 7 new; the tool
  `tools/stance/video_stance.py measure` makes them again; overlays in
  `-graphics-figure/.sim_output/stance/video_overlays_pass2/` (not in git). **The targets**
  (light / full; the table at the top of [videos_stance.md](videos_stance.md) on the branch):
  rake 34 to 39 / 22 to 28 (31 +-5 stays); lean 24 stays, +-6 (only from ahead or astern; the
  mast's bend, the rake and the camera's yaw each move it 5 to 10 degrees); **boom at the hands
  0.81 to 0.90 m (0.46 to 0.51 of the height), replaces 0.94**; hang in the side picture (front
  ankle to the centre of mass) 62 to 70 / 58 to 62, new; hips up 0.08 to 0.25 / 0.22 to 0.27 of a
  leg, out 0.95 to 0.98; trunk 5 to 15 / 0 to 2; hip angle 87 to 108 / 104 to 107; front elbow
  167 to 175 / 143 to 165; front knee and harness loop confirm section 3.1; back knee and back
  elbow not readable; mast foot to the front strap 0.4 to 0.65 m (two scales disagree). **Not
  read:** where the lines sit on the boom (no frame shows the whole boom square with the lines
  visible): P4 takes it from makers' rigging guides. **Rule 10:** square to the deck, real hands
  are 5 cm under to 11 cm above the eyes, so "never above the eyes" is wrong for a hung-out
  sailor; along the trunk they are 10 cm under to 15 cm above, with the arm 98 to 127 degrees
  from the trunk. The new rule 10: **arm to trunk 95 to 130 degrees and the hands from 12 cm under
  to 15 cm above the eyes along the trunk**; the number square to the deck is printed, not held.
- **P0-d (Sonnet) launched 15:14:** the probe and the scoreboard get the videos' three
  side-picture measures (the hang to the centre of mass, arm to trunk, hands over eyes along the
  body); the baseline again. Then R-phys and R-pic.
- **P0-d done (Sonnet, 15:14 to 15:17; commit `08481a6`, pushed):** the three columns are in the
  probe (`--score=1`) and the scoreboard; the old columns unchanged (all 18 rows compared, 0
  differences). **Against the videos at 18 kt, default gear (autopilot / player; videos light,
  full):** hang in the side picture 57 / 55 (62 to 70, 58 to 62); arm to trunk 67 / 93 degrees
  (98 to 121, 103 to 127); hands over eyes along the body -34 / -18 cm (-10 to +7, -5 to +15).
  All outside: the game's sailor hangs less, and his hands are far under his eyes along his body
  (the arms fold down). At 24 kt only the autopilot's hang (61) is inside a range. Open: the
  probe's side camera is 50 degrees off the bow, the videos' side frames nearly square (R-pic
  judges whether the two compare).
- **R-phys (Opus) done 15:24** (its verdict under "Reviewers' verdicts"): P0's code and test
  pass; **the race fleet steers through the player's controller with AI hands (`Helm.steer`),
  not the autopilot**, so the scoreboard needs a fleet row before P1, and the arm gap should use
  the game's own lean-aware wishbone offset. **R-pic (Opus) launched 15:25** on step 7's frames;
  then one repair round for both reviews' findings, then the re-checks, then P0's join.
- **R-pic done 15:37:** two frames agree, four have marks to correct (eyes, a shoulder, a deck
  line, an extrapolated mast foot); **blocker: the probe's side picture is taken 50 degrees off
  the bow**, so it does not compare with the videos' square side views (the hang at 18 kt is
  42 to 43 square, not 58). **The repair round (one agent at a time):** (1) the tools, by P0-b's
  agent: the probe's side numbers projected square to the board, the elbow and arm to trunk from
  the 3D skeleton, a fleet row (`AiHands`), the arm gap with `windward_arm_offset()`, the minor
  points; the baseline again; (2) the frames, by P0-c's agent: the four frames re-marked, the
  ranges pooled, each video's camera angle; (3) the re-checks by the same reviewers.
- **Repair (1), the tools, done (P0-b's agent, Sonnet, 15:38 to 15:43; commit `e755a36`,
  pushed; `tools/check.sh` 655, 0 failed; `test_stance_candidate` passes, no recorded number
  touched; under `Game/` only comments and one print line in `run_push.gd`).** The probe's side
  numbers are now square to the board (the old camera's kept as `*_cam50`); the elbows and arm
  to trunk are true 3D angles; a third controller **`fleet`** (a board built as `RaceRunner`
  builds one, `PlayerController` with `AiHands` holding TWA 90 through `steer_toward_twa`, push
  0.75: an estimate, it has no skipper); the arm gap with the game's `windward_arm_offset()`;
  push_check prints the stance switches; the 0.897 tied to Drillis and Contini (eye 0.936 minus
  ankle 0.039); the spec's and the test's wording corrected. The baseline again (27 probe cases
  and 4 push-check rows, 80 s). **18 kt, default gear (rake, lean, boom, hang square, trunk, arm
  to trunk, hands over eyes along the trunk, arm gap, speed):** autopilot 18.4, 22.5, 1.17 m, 41,
  5, 63, -5.9 cm, +0.15, 23.0 kn; player 12.1, 9.5, 1.37 m, 36, 7, 87, -5.7 cm, +0.53, 22.2 kn;
  **fleet 12.0, 9.7, 1.37 m, 36, 6, 87, -5.8 cm, +0.52, 22.2 kn: the race fleet stands as Max's
  board does, not as the autopilot.** Seen square, the game's sailor hangs 36 to 41 degrees out
  where the videos show 58 to 70. Open: the probe's "hips up / out (leg)" are defined unlike the
  videos' (the frames' repair gives them in the probe's definition).
- **Repair (2), the frames, done (P0-c's agent, Opus, 15:44 to 15:50; commit `99d5e63`,
  pushed; the probe and baseline untouched).** All seven of R-pic's points answered: 08 at 2.8
  the deck read at the rail band's middle (about 2 degrees nose-up, +-2: rake 34 → 31, hang
  67 → 64; the hip marked again: trunk 15 → 5, hip angle 108 → 102); 08 at 3.2 the eye on the
  face (hands over the eyes +19 cm square, +18 along the trunk), its mast-foot distance dropped;
  05 at 9.5 elbow 156 → 143; 05 at 34.5 arm to trunk 127 → 117. **The pooled targets:** boom
  0.81 to 0.95 m; hang 55 to 70; hands over the eyes -5 to +19 cm square, -10 to +18 along the
  trunk; trunk -4 to 12 (+-7); hip angle 83 to 107; hips up 0.09 to 0.35 of a leg (+-0.06), out in
  the probe's definition 0.71 to 0.80 (an estimate: the hidden back ankle); rake 18 to 39 (31 +-5
  kept, not confirmed by the frames). The arm-to-trunk upper bound 128 rests on one frame, the
  along-trunk +18 on two. **A contradiction to settle:** the builder estimates the side frames
  were filmed about 40 (08) and 55 (05) degrees off square toward the bow (lower bounds), so the
  probe's old `*_cam50` picture, not the square one, would be the one to compare with; R-pic took
  them as nearly square (its blocker). The game's hang is 55 to 57 in the `cam50` picture and 36
  to 41 square: which ruler holds decides whether the game already hangs like the videos.
- **R-pic's re-check done 15:52** (its verdict under "Reviewers' verdicts"): the four frames
  agree; **the builder was right on the camera**: the side frames are 40 (08) to 55 or more (05)
  degrees off square toward the bow; compare each video at its own camera angle in the probe,
  `*_cam50` for 08 until then, never the square picture; the pooled targets usable with named
  limits.
- **P0-e done (Sonnet, 16:07 to 16:12; commit `4ff4fdb`, pushed; `tools/check.sh` 655, 0
  failed; the old columns identical in all 34 rows).** The probe takes `--view_yaw=40,55` and
  `--view_side` (the camera on the sailor's windward side, as the frames show; 40 degrees for
  video 08, 55 for 05, both lower bounds) and gives every videos' number in that picture, the
  elbows and arm to trunk as picture angles beside the 3D ones (columns `_y40`, `_y55`); the
  scoreboard compares video 08's ranges with the game at 40 and video 05's at 55; the square
  picture is no longer compared. **The game at 08's angle, 18 kt, default gear (player / fleet /
  autopilot against 08's range):** hang 53 / 53 / 55 against 62 to 70 (out); trunk 8 / 9 / 33
  against 0 to 12 (in, in, out); hip angle 137 / 139 / 151 against 83 to 107 (out); front elbow
  75 / 75 / 88 against 167 to 175 (out); arm to trunk 107 / 105 / 81 against 98 to 128 (in, in,
  out); hands along the trunk -10 / -11 / -25 cm against -10 to +18 (edge, out, out); **boom share
  0.77 / 0.77 / 0.67 of the height against 0.46 to 0.51 (out)**. At 05's angle nearly every row is
  out (hang 55 / 55 / 56 against 55 to 62 is the near miss; hip angle 144 to 157 against 104 to
  107; boom share 0.77 / 0.77 / 0.65 against 0.50 to 0.54). The hips: up about 0.9 of a leg
  against 0.1 to 0.35, out about 0.4 against 0.7 and more. **In sailing words: the game's sailor
  stands with straight hips and bent arms under a boom far too high; the videos' sailor sits low
  in the harness with straight arms under a low boom.**
- **Earlier: not started (19 December 2026, 14:15).** The plan was written by the lead of the graphics
  overhaul, checked by an independent reviewer (PLAN.md section 15: three blockers and nine
  smaller points, all answered in the plan) and changed on Max's word that the work does not stop
  between packages for him to test. The branch `stance/candidate` exists (made from
  `graphics/overhaul-18dec`); no package has run; every switch this plan will make does not exist
  yet. The game is `0906d09`.
- **Next:** package **P0** (the switches' home, the tools' missing options, the arm gap, the
  scoreboard, the baseline, the videos' numbers measured again on the frames, the usage
  calibration), in the home folder, by the start prompt of PLAN.md section 14.
- **P0 step 7, first pass, done on the overhaul's account (19 December, 14:05 to 14:35):**
  [videos_stance.md](videos_stance.md), commit `8685219`: 7 usable frames from videos 05, 07 and
  08 (the aim was 12 from 4). Boom at the hands 0.80 to 0.89 m for a 1.75 m sailor; the body's
  hang 61 to 74 degrees from square to the deck; hips 0.96 to 0.98 of a leg out; front elbow 156
  to 175; trunk 0 to 14 degrees. Not to be trusted yet: the lean (one frame), the hips' height on
  video 08. Not read: the lines' place on the boom, the mast foot against the straps. **It
  changes rule 10:** straight up from the deck the hands of a far hung-out sailor are level with
  or above his eyes; "chin to nose" holds along his body (PLAN.md section 3.1's note and rule 10).
- **Nothing is running.** The new account starts P0 at step 1; step 7 needs its second pass.
- **Usage:** the overhaul's account ended the week at about 79 % (its stop is 80 %; the week resets
  Monday 21 December 16:00). Not yet measured on the new account.
- **Disk:** C: 53 GB free (Max freed space on 19 December).

## The scoreboard's history

(One table per package, from `tools/stance/scoreboard.py`, with the command that made it.)

## Reviewers' verdicts

(Under each package: the reviewer, the date, each "done when" line as met, not met or cannot tell.
The lead writes the reviewer's reply in here.)

### P0

**R-phys (Opus, 19 December 15:16 to 15:24; on `3d3b2cb..08481a6`; changed no file).**
- Baseline in git and reproducible: **met**. The 18 kt rows against section 3.2: **met** for rake,
  lean and boom (largest difference 0.4 degrees, 1 cm); minor: section 3.2's hips and elbows rows
  are neither compared nor explained. "All off is 0906d09": **met** (4 of 4 pass; the numbers were
  committed in `9fbb058`, whose `Game/` is `0906d09`'s apart from the test; bit for bit: a real
  guard). The videos' table: R-pic's part.
- Code: **met.** Every board copies the switches in `WindsurferSim._init` (all ways a board is
  made, the LAN puppets too) and every `PlayerController` (AI hands too); nothing in `Game/race`
  or `Game/net`; the LAN layout hash unchanged (objects are skipped, `board_snapshot.gd:99`);
  thread-safe (built on the main thread, a copy per board); no stale instance between tests or
  restarts. Minor: the `stance` group of `physics_overrides.gd:82` sets the simulation's copy but
  not the controller's; spec 17.20 says the test checks `--stance.` while it calls `set_from()`
  and `use()` (the real command line checked by hand: it works); push_check does not log the
  switches.
- **Major for P1 (not a P0 blocker): the race fleet does not steer by the autopilot.** Race AI
  boards steer through `PlayerController` with `AiHands`, so through `Helm.steer`
  (`race_runner.gd:7,245`; `player_controller.gd:636,1164`), not through `use_autopilot`. So the
  scoreboard's "autopilot" rows and the test's label "the AI boards' steering"
  (`test_stance_candidate.gd:6`) do not measure the fleet; rule 6 of the plan is wrong on this.
  A fleet row (`AiHands`) is needed before P1. Not measured: how far the fleet's stance differs.
- The arm gap: **fair to about +-5 cm, biased high** (toward "hands too far"): shoulders on the
  body-point line -3 cm for a straight body, +2 cm at a 148 degree hip, +6 to 7 cm at 137
  (estimates from a segment model); the 0.285 m wishbone offset straight out ignores the rig's
  lean: the game's own `windward_arm_offset()` gives gaps 4 cm (autopilot) and 2.5 cm (player)
  smaller, so the ruler understates candidates that lean the rig more.
- Rows re-run directly (24 kt autopilot on 117 l with 7.4; 18 kt player on 97 l with 5.7): every
  column identical to `baseline.csv` to 4 decimals; `--switches=` reaches every run. Sources
  present, estimates labelled; minor: the 0.897 in `baseline.md` is not tied to its table, and
  its lines 47 to 48 are a broken sentence. `tools/check.sh` 655, 0 failed; unit 1522 of 1524
  (the known red and `test_rig_flex`'s stopwatch under load, 0.0510 against 0.05 ms; passes alone).
- Not checked: the validation suite, a hold-out case, step 7, the feel.

**R-pic (Opus, 19 December 15:25 to 15:37; step 7 at `08481a6`; changed no file; its sheets in
`-graphics-figure/.sim_output/review_P0_pic/`, the builder's marks red and its own green).**
- The six frames: **v07_t3.0 agree** (lean 17 / 15, lower mast 24 / 21, hang 56 / 60, trunk
  8 / 8); **v14_t52 agree** (lean 27 / 26, hang 63 / 64, trunk 10 / 9); **v08_t2.8 partly**: the
  arms agree (elbow 177 / 175, arm to trunk 105 / 105), the deck line not (5 degrees nose-up
  against 1: rake 28 / 34, hang 61 / 67), and the hip marks differ (trunk 7 / 15, hip angle
  99 / 108); **v08_t3.2 disagree**: the eye mark is about 27 px in front of the face (fixed: hands
  over the eyes +19 cm square to the deck, +12 to +14 along the body, against +11 and +7), and
  the mast foot is out of frame, so its "44 cm" is not a measurement (about 65 by extrapolation);
  **v05_t9.5 disagree**: front elbow 146 / 156, the eye mark on the back of the head, the deck
  +-4 degrees; **v05_t34.5 partly**: arm to trunk 117 / 127 (the shoulder mark), only one hand
  seen (with both, about -3 cm and 104 instead of +15).
- The targets table: copied correctly, **minor**: "light / full" is really two riders (the light
  one hangs further out: rider, not power): pool the ranges; trunk and hips up are within about
  +-7 degrees of the deck's and the hip mark's noise.
- Rule 10: **supported**, with caveats (its readings 105 to 122 degrees, about 0 to +16 cm); both
  upper bounds rest on v05_t34.5 alone; in the side views the arms show at 0.72 to 0.80 of their
  length (tilted out of the picture).
- **One ruler: blocker.** The probe at 18 kt, autopilot, t 20 / 25 s, its own camera (50 degrees
  off the bow) against square to the board: hang 58 / 57 → 42 / 43 (the probe's camera makes it
  look on target); trunk 27 / 37 → 1 / 15; elbow 81 / 97 → 8 / 20; arm to trunk 75 / 63 → 173 /
  119; hands along the trunk -29 / -37 → -19 / -21 cm. The probe should project square to the
  board for hang, trunk, rake and heights, and take the elbow and arm to trunk from the 3D
  skeleton; each video's camera angle needs an estimate (08 is a fly-by).
- Not checked: the other 8 frames, the videos' camera angles, other winds, controllers, gear.

**R-pic's re-check (15:51 to 15:52, at `99d5e63`; changed no file).**
- The four frames: **v08_t2.8 agree** (rake 31 / 31, hang 64 / 64, trunk 3 / 5, hip angle
  99 / 102; arm to trunk 105 / 112, 7 degrees from the shoulder and hip marks); **v08_t3.2
  agree** except: arm to trunk 122 / 128 (this frame alone sets the 130 bound), elbow 179 / 168,
  the rake still drawn from the old mast foot outside the frame (the true mast line gives 42),
  and the deck line unsettled (flat against 5 degrees); **v05_t9.5 agree** (arm to trunk 110 /
  103); **v05_t34.5 identical**.
- **The camera: the builder is right, R-pic's "nearly square" was wrong.** On 05 at 9.5 the
  wishbone shows as an upright loop: the camera looks almost along the boom, 55 degrees or more
  off square; on 08 at 2.8 the sailor's chest and face are seen from windward, the sail at about
  half its chord, the boom dropping about 45 degrees where about 31 would show from square. So:
  **compare each video at its own camera angle in the probe; until then `*_cam50` for 08 (for 05
  it understates the angle); never the square picture.**
- The targets: **usable, with named limits**: arm to trunk +-7 degrees between readers; the
  bounds 130 degrees and +18 cm rest on one and two frames; the probe gives the elbows and arm to
  trunk only as 3D angles while the videos' are picture angles of foreshortened arms, and has no
  `*_cam50` hands along the trunk (they moved 10 to 16 cm with the camera); **the rake is not a
  target** (31 +-5 stays the plan's number from the earlier study).

**R-phys's re-check (16:13 to 16:14, at `4ff4fdb`; changed no file).** Mended: the test comment
and the spec's wording; the arm gap with `windward_arm_offset()`; push_check prints the switches;
the 0.897 tied to its table; `baseline.md`'s sentence. Stated, not changed: the shoulders-on-line
bias (`baseline.md:41`, an estimate); the overrides' `stance` group reaches the simulation's copy
only (on purpose, with a comment and a note in the spec). **Not mended: the "all off" test has no
fleet (`AiHands`) run** (only its comment corrected). The fleet row: built as
`race_runner.gd:240-246` builds an AI board (own config copies, `stepped_by_runner`, `AiHands`, no
autopilot), steering by `LearnedSkipper.steer_toward_twa`, the skippers' own call: a fair stand-in
on a steady beam reach; push 0.75 labelled an estimate (the scripted skipper's push varies,
`skipper.gd:3653`); equal to the player's numbers is believable (the same `Helm.steer` and
auto-sheet at the same push). Rule 1: `test_stance_candidate` 4 of 4; nothing under `Game/sim`,
`Game/race`, `Game/net` or `Game/windsurfer` changed since its review. **Verdict: join, with named
limits:** the "all off" guard needs a fleet, a port-tack and another-gear run before P1 joins; the
arm gap reads about 2 to 7 cm high (estimate); the fleet's push 0.75 is an estimate. Not re-run:
the validation suite and the camera-angle columns.

### V1

**R-pic (Opus, 19 December 20:01 to 20:08; at `4f82d87`; changed no file; its files in
`-graphics-body/.sim_output/review_V1/`). Verdict: keep V1: a little better, nothing worse; it
does not yet answer Max's "too thin".**
- No cut loses over 10 %: **met, only just** (the left 25 % cut 9.5 % on both controllers). Upper
  arm 0.75 to 0.95 of the face: **met** (0.75 to 0.85 in every view at 18 kt; 0.78 to 0.97 at 12
  and 24 kt); forearm 0.5 to 0.65: **met** (0.51 to 0.65; from windward it is end-on). Tests and
  "the builder opened every picture": **cannot tell** (not run, not seen).
- The mend against `7a9e5ec`: better at the armpit (skin through the left armhole 8.4 mm vest and
  9.5 to 12.7 mm lycra → 0; the right upper arm's narrowest section 9.2 → 11.3 cm); still open:
  8 mm through the vest at 24 kt on the player's board, the right vest 1.9 → 2.6 mm (measured, not
  seen); the lycra's rim 21 to 26 mm off the skin as before; silhouettes unchanged; the twelve
  sailors intact. **PASS.**
- **In centimetres against ANSUR II** (men 1.70 to 1.80 m, 80 to 90 kg, n = 716, the public CSV):
  bideltoid 48.3 (ANSUR mean 51.0, 5th percentile 48.3); chest breadth 29.5 to 30.6 (29.0), with
  the vest 34.3; chest depth 22.6, with the vest 25.0 (25.5); face 14.1 (14.3); upper arm about 35
  round (36.0 flexed); **forearm about 28.4 (31.0 flexed)**; the vest 2.2 cm above the shoulder's
  skin (a real vest 1 to 2 cm, an estimate). **The trunk is not too wide**: the vest's edge at
  shoulder height (16.7 cm from the middle) is inside the shoulder joint (18.8 cm), so the
  deltoids make the outline; V1-c's "+57 %" came from real trunks turned toward the boom (the
  game's chest turned 45 degrees from the camera goes from 3.1 to 2.2 faces, V1-c's real range;
  none of v07 3.0, v05 36.0, v08 3.4 shows a square trunk).
- **The repair it recommends:** do not slim the vest; give the arm contrast against the shoulder
  (a lighter shoulder panel, as on v07's wetsuit: the shoulders are dark and run into the black
  sleeves); the forearm about 8 % thicker (to ANSUR's 31 cm); the upper arm is fine; compare game
  and real pictures only from matching camera angles.
- Not checked: the tests, the head's width, a real frame with a square trunk.

**R-pic's re-check (20:25 to 20:27, at `ae74abf`; changed no file; sheets
`-graphics-body/.sim_output/review_V1/r2_*.jpg`). Verdict: join V1, with named limits.**
1. The arms against the shoulder: **better** than Max's build and than its last look (at the
   follow camera the black arm leaves a light shoulder with a clear edge, both controllers; the
   twelve sailors' navy caps weakest but showing); **the arm itself looks no thicker** (its width
   in the picture unchanged; the forearm's belly 0.65 to 0.70 of the face, the middle 0.56 to 0.60,
   as the builder's).
2. The panel: **MINOR**: at rest it reads as a wetsuit's shoulder panel; close from ahead, with
   the upper arm end-on, the cap becomes a big shiny blue-grey dome inside the vest's armhole that
   looks stuck on and makes the shoulder look bigger (the real v07 panel is matte and runs across
   the chest). Mend in the picture: no shine, darker, toward 0.30 to 0.35.
3. The right armhole's 5.2 mm: measured the same; **not visible** in its 24 kt views.
4. Open: whether Max now finds the arms thick enough.


### P1

**R-phys (Opus, 19 December 21:42 to 21:55; at `91539eb`; changed no file; stopped early at 90 %
of the window; its files in `-graphics-figure/.sim_output/review_P1/`). Verdict: join P1, with
named limits.**
1. The diff: **right and explained**; off, the code takes the untouched `else` branch (rule 1 by
   construction); the switch reaches the fleet (its fleet rows change); nothing in `Game/race` or
   `Game/net`; the trim's range of 2 from the autopilot's `Helm.hold_rake_first`; the 1 s bleed
   labelled an estimate, its factor from the measured trims. Minor, all in `player_controller.gd`:
   (a) `_planing_blend` reuses `planing_steer_from_ms` 9.7 m/s, so rake-first starts at 15 kn of
   boat speed and is full at 19: the spec 17.21's "on the plane" is not exact; (b) `_rail_on` is
   never used (about 1219); (c) at a manoeuvre's start a trim above 1 is clamped to 1 at once,
   before the bleed (about 1178 to 1182).
2. Rule 1: **met** (`test_stance_candidate` 5 of 5, the ten all-off runs bit for bit). The
   validation suite: **cannot tell (not run)**.
3. Its own 12 scoreboard rows (18 and 24 kt, player and fleet, three gear sets) match
   `p1_decide_18_24.csv` to the digit.
4. **Hold-out, a 125 l board with an 8.6 sail:** at 18 and 24 kt off → on lean 9 → 21.5 / 20.8,
   speed +0.9 / +1.0 kn, arm gap +0.13 / +0.18; at 12 kt (hooked in at 14 kn) on and off are the
   same (the switch does nothing there). The lake: **cannot tell (not run)**.
5. The done-when lines: lean 20 or more **not met** (97 l / 5.7: 9.0 at 18 kt, 15.6 at 24 kt); arm
   gap 0.1 m or less **not met** (only 117 l at 18 kt 0.09 and 97 l at 18 kt 0.03; others 0.11 to
   0.22); speed not lower **met** on the player's board (the fleet's 97 l / 5.7 at 24 kt is 0.8 kn
   slower: a rule 6 finding); no manoeuvre that completes off fails on **not met**: gybe_beam at 24
   kt in waves never crosses with it on (ends at TWA -80.4; off 33.8 s): **real for a player who
   presses Space to gybe from a beam reach at 24 kt in waves**; the same gybe with the turn key
   held completes; one wave phase tried; possible cause 1(c), not verified. Validation as green as
   before: **cannot tell (not run)**.
6. `Game/.sim_output/p1d/` was written by `Game/dev/run_matrix.gd` (`tools/matrix.sh`) given a
   relative `--out_dir` (Godot's `--path Game` makes `Game/` the working folder).
- **Join: yes, with named limits** (safe off by default); the Space gybe is a blocker for ever
  switching it on; the validation suite to be re-run at the join. Not run: the validation suite,
  the lake, the flat matrix off against on, the push check, the feel.

## Decisions

| When | Who | His words, or the decision |
|---|---|---|
| 19 Dec 2026 | Max | The stance plan is for physics and picture together; no gybe; the shoulder, the body's weight and the stance through steering and physics, all fully; for a different Claude account on a Pro plan |
| 19 Dec 2026 | Max | "p1-p6 is all yours. please use video's to verify and know how to stance"; asked what he meant: "there is no stops in between to test for me. you dont stop working." So no package waits for a play-test; the videos and the reviewers are the judge; his decision comes at P6 |
| 19 Dec 2026 | Max | For later: the mast bending under the sailor hanging on the boom, with inertia; the battens as carbon tubes that make the airfoil, so the flapping and the looseness differ (look at the real videos first) |
| 19 Dec 2026 | the plan (Max may overturn at P6) | Every board sails the same candidate; weight is drawn at the size the videos show |
| 19 Dec 2026, 14:20 | Max | Granted all of section 9 at the start: agents one at a time and a wake timer after a window's reset (never the week's); branches, commits and pushes of the stance branches; Godot windows for seconds, Blender headless, runs at up to about 80 % CPU; changes under `Game/sim/` and the player's controller as switches off by default; one play folder per candidate |
| 19 Dec 2026, 14:20 | Max | His start prompt: "nothing new above 80 % of a window" (the plan said 60 %). So: no agent is started above 80 % of a 5-hour window; at 80 % the running agent finishes its step, commits and pushes, and the lead waits for the reset. The week: stop for good at 80 % |
| 19 Dec 2026, 14:55 | the lead | The arm gap keeps its one definition (P0-b's): the AI boards read +0.19 m, not the "about 0" the plan guessed from the drawn pose; the ruler is not tuned to a number. P3's aim "0 or less" holds for both sailors. R-phys judges the definition (whether 0.818 of the stature to the shoulders is fair for a body with bent knees) |
| 19 Dec 2026, 15:14 | the lead | Rule 10 is measured along the trunk from now on (P0-c's frames): arm to trunk 95 to 130 degrees, hands 12 cm under to 15 cm above the eyes along the trunk; the height square to the deck is printed and not held. The videos' targets table replaces section 3.1 where it says so (the plan is updated at P0's join) |
| 19 Dec 2026, 15:30 | Max | "80% not 60%": 80 % of a window is the only line, for builders and reviewers alike; the plan's 60 % rules (section 8's table and rules, section 14's prompt) are changed to 80 % |
| 19 Dec 2026, 15:55 | the lead | The videos' side frames are compared with the game in the probe's picture at each video's own camera angle (R-pic's re-check agreed with the builder: 08 about 40, 05 about 55 degrees off square); the square picture is never compared with the videos. A last short tool step P0-e builds that before P0's join: it follows from the settled question, it is not a second repair of a failed item |
| 19 Dec 2026, 16:05 | Max | "ooh you can go to 90% but you need to check more often": the window's line is 90 % (start nothing new above it; at 90 % the running agent finishes its step); the usage watch probes every 2 minutes (`--every=120 --stop-5h=90`), the lead before and after every launch. The week's line stays 80 % |
| 19 Dec 2026, about 16:25 | Max | Asked what takes the most tokens (the lead's answer: the video frames on Opus, about 40 of P0's 89 window points; Opus about three times Sonnet; resuming a large agent for a small re-check); offered savings (fresh agents for re-checks, smaller crops), his answer: **"no dont change you did good"**. So the way of working stays as in P0: Opus for builders of physics, frames and reviews, resumed agents for repairs and re-checks, Sonnet for tools and tables |
| 19 Dec 2026, 20:25 | the lead | V1: the forearm's girth follows ANSUR II (31 cm flexed, a named source) although its picture width then reads 0.66 to 0.70 of the face, over the plan's 0.65 (a range with no source). The vest is not slimmed: in centimetres the trunk is the right size (R-pic) |
| 19 Dec 2026, about 22:00 | Max | Asked for the planning from now (the lead: P1's finish, V2, P2, P3 this week until 80 % of the week, then V3, P4, P5, V2's second pass, P6 and V4 in the week from 21 December; P6's decision about 23 to 24 December if nights run); **"this is not the laptop"**: this PC (user `Max de Dikke`, with Blender) may run through the night, so the wake-ups after each window's reset stay. The week's reset (Monday 21 December 15:00) is Max's: the lead does not wake itself after it |

## Numbers from the videos, and Max's own if he gives them

(PLAN.md section 13 and P0 step 7.)

## The ledger

| When | Step | Model | 5-hour window before, after | Week before, after | Result |
|---|---|---|---|---|---|
| 19 Dec 14:15 | the lead starts (reading the plan) | Opus 5.5 | 1 % (resets 19:10) | 11 % (resets Mon 21 Dec 15:00) | `tools/usage_probe.py` works on this account |
| 19 Dec 14:18 | the lead: permissions, the common brief (`briefs/COMMON.md`), P0-a launched | Opus 5.5 | 1 → 4 % | 11 → 12 % | P0-a (Opus, steps 1 to 3) running on `physics/stance-p0` |
| 19 Dec 14:18 to 14:42 | P0-a: steps 1 to 3 (230 k tokens, 130 tool calls) | Opus 5.5 | 4 → 16 % | 12 → 14 % | done, pushed `3d49654`; about 6 window points make 1 week point |
| 19 Dec 14:44 to 14:52 | P0-b: steps 4 to 6 (133 k tokens, 30 tool calls) | Sonnet 5.5 | 16 → 20 % | 14 → 14 % | done, pushed `2cb5721` |
| 19 Dec 14:55 to 15:12 | P0-c: step 7, second pass (298 k tokens, 125 tool calls, many frames read) | Opus 5.5 | 20 → 38 % | 14 → 17 % | done, pushed `d74056b`; reading frames is the costly part |
| 19 Dec 15:14 to 15:17 | P0-d: the probe's video measures (106 k tokens) | Sonnet 5.5 | 38 → 41 % | 17 → 18 % | done, pushed `08481a6` |
| 19 Dec 15:16 to 15:24 | R-phys of P0 (200 k tokens) | Opus 5.5 | 41 → 49 % | 18 → 19 % | done |
| 19 Dec 15:25 to 15:37 | R-pic of P0 (step 7; 192 k tokens) | Opus 5.5 | 49 → 60 % | 19 → 21 % | done |
| 19 Dec 15:38 to 15:43 | P0 repair (1), the tools (P0-b's agent resumed; 195 k tokens) | Sonnet 5.5 | 60 → 64 % | 21 → 22 % | done, pushed `e755a36` |
| 19 Dec 15:44 to 15:50 | P0 repair (2), the frames (P0-c's agent resumed; 356 k tokens) | Opus 5.5 | 64 → 75 % | 22 → 23 % | done, pushed `99d5e63` |
| 19 Dec 15:51 to 15:52 | R-pic's re-check (resumed; 216 k tokens, 7 tool calls) | Opus 5.5 | 75 → 80 % | 23 → 24 % | done; the window at 80 %: paused until 19:10 |
| 19 Dec 16:07 to 16:12 | P0-e: the probe at the videos' camera angles (Max moved the line to 90 %; 114 k tokens) | Sonnet 5.5 | 81 → 85 % | 24 → 25 % | done, pushed `4ff4fdb` |
| 19 Dec 16:13 to 16:14 | R-phys's re-check (resumed; 212 k tokens, 6 tool calls) | Opus 5.5 | 85 → 90 % | 25 → 26 % | done; P0 joined `c02941c`; the window at 90 %: paused until 19:10 |
| **P0 in all** | 4 builder runs, 2 repairs, 2 reviews, 2 re-checks, the lead | Opus and Sonnet | 1 → 90 % of one window | 11 → 26 % | about 15 week points; resuming an agent costs about its whole context again (a re-check of 7 tool calls cost 5 window points) |
| 19 Dec 19:14 to 19:19 | V1-a: the arm's girth (97 k tokens) | Sonnet 5.5 | 4 → 7 % (resets 20 Dec 00:10) | 27 → 27 % | done, pushed `35ac73a` |
| 19 Dec 19:20 to 19:51 | V1-b: the shoulder's mend (310 k tokens, 137 tool calls) | Opus 5.5 | 7 → 25 % | 27 → 30 % | done, pushed `ee00015` |
| 19 Dec 19:52 to 20:00 | V1-c: the pictures and the real arms measured (135 k tokens) | Sonnet 5.5 | 25 → 29 % | 30 → 31 % | done, pushed `4f82d87` |
| 19 Dec 20:01 to 20:08 | R-pic of V1 (155 k tokens) | Opus 5.5 | 29 → 36 % | 31 → 32 % | done: keep, the repair named |
| 19 Dec 20:09 to 20:24 | V1 repair (V1-b's agent resumed; 374 k tokens) | Opus 5.5 | 36 → 49 % | 32 → 34 % | done, pushed `ae74abf` |
| 19 Dec 20:25 to 20:27 | R-pic's re-check of V1 (resumed; 185 k tokens) | Opus 5.5 | 49 → 54 % | 34 → 35 % | done; V1 joined `87b96a5` |
| **V1 in all** | 3 builder runs, 1 repair, 1 review, 1 re-check | Sonnet and Opus | 4 → 54 % | 27 → 35 % | about 8 week points |
| 19 Dec 20:32 to 20:59 | P1-a: rake-first steering (282 k tokens, 130 tool calls) | Opus 5.5 | 56 → 71 % | 35 → 38 % | done, pushed `f792c65` |
| 19 Dec 21:00 to 21:12 | P1-b: the handling runs (83 k tokens) | Sonnet 5.5 | 71 → 73 % | 38 → 38 % | done, pushed `7e1a88f` |
| 19 Dec 21:15 to 21:41 | P1's "Decide" (P1-a's agent resumed; 354 k tokens) | Opus 5.5 | 74 → 84 % | 38 → 40 % | done, pushed `91539eb` |
| 19 Dec 21:42 to 21:55 | R-phys of P1 (stopped early at 90 %) | Opus 5.5 | 84 → 90 % | 40 → 41 % | done: join with named limits; paused until 00:10 |
