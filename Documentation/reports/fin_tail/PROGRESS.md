# The tail that lifts: progress (night of 3 to 4 December 2026)

The plan: [RESEARCH_PLAN.md](RESEARCH_PLAN.md). Branch `physics/tail-lift-3dec` (from `gp/gamepad-1dec`, with
`physics/reality-fixes` merged in), worktree `C:/Users/Max de Dikke/source/WindsurfingMMZB-tail`.
Max's go: 3 Dec 2026, 19:40 ("okay start"). **End: 09:00, 4 Dec 2026.** No agents. Push at the end (not merge).

## To continue

Read this list first after any stop (a usage limit, a heartbeat, a fresh chat). Do the first unticked step.

Usage windows (Max's 5-hour limit): to 00:09, 00:09-05:09, 05:09-10:09. Before a likely limit, queue a long
pool block, so the PC works on while the chat waits.

- [x] 19:42 Worktree and branch made; the reality-fixes merge's doc conflicts resolved (both sides kept)
- [x] Plan moved here; this file
- [x] 19:48 Heartbeat set in the night chat: job 131b0c99 (minutes 7/27/47, recurring) and one-shot c24ad3d8
      at 00:11 on 4 Dec (just after the reset). Session-only: they die if VS Code closes.
- [x] 19:50 `tools/check.sh` on the merge (528 files, 0 failed); merge committed 3a6bcb2
- [x] 19:46 Max's record launchers in `source/WindsurfingMMZB-play-1dec2026-gamepad`: "4 RECORD - Gamepad on open
      water.bat", "5 RECORD - Gamepad on Lake Silvaplana.bat" (pad.cfg = 24 kt, no gusts, waves on); the file lands
      there as `recording-<yyyymmdd-hhmmss>-open|lake.csv`. Max says in chat when he has recorded: then replay it
      (block 1) and read where the tail lifts (pitch, wet front, ctl_sheet, ctl_back_foot)
- [x] 19:58 The probe `Game/dev/tail_budget.gd` (committed 469cd6d): settles on the autopilot, then sweeps the
      sheet from the autopilot's own to fully in; modes fixed (feet's press + stance held; --body=back = all on
      the back strap) and autopilot (trim by feel free); the autopilot steers in both (see the state block)
- [x] 19:59 `tools/fin_tail/make_jobs.py` (blocks), `run_block.sh` (pool, 12 jobs), `summary.py` (one table,
      `--wait`), `show.py` (rows of one run); frozen copy `.sim_output/frozen/tail_469cd6d/Game`; the probe copied
      untracked into `WindsurfingMMZB-gamepad/Game/dev/` (the build Max played)
- [x] 19:59-20:30 Block 1: `b1_tail` 756 jobs (base 3 modes x 4 winds x 3 TWA x 3 gear x
      flat + 3 sea starts; arms finstiff / bank0 / bankwind2), then `b1_gamepad` 432 base jobs; summary at the end.
      done (1 186 cases): see the state block 20:35
- [x] 20:12 The load-driven fin built: `FinConfig.strip_loads` (off by default), `strip_rake_deg`, `strip_bend_twist_share`;
      `test_fin_strips.gd` 8 tests, all 39 fin tests pass; committed 1b7c155. First look in the state block
- [x] 20:31-20:50 Block 2 (`b2_strip`, 1 080 jobs): the new fin's settings; read in the state block 20:55
- [x] 20:52-21:13 Block 3 (`b3_roll`, 540 jobs): read in the state block 21:20
- [x] 21:08-21:29 Block 4 (`b4_budget`, 648 jobs): read in the state block 21:45
- [x] 21:25-21:45 Block 5 (`b5_ride`, 540 jobs): riding on the tail porpoises in every arm; state block 21:55
- [x] 21:46-21:49 Block 6 (`b6_porpoise`, 36 pitch-budget runs): state block 21:55b
- [x] 21:53-22:27 Block 7 (`b7_cross`, 1 728 jobs): state block 22:30
- [x] 22:27-22:36 Block 8 (`b8_sail`): state block 22:40. Max went to bed 22:25 ("i expect the fix tomorrow morning";
      "not immediately empty the 5 hour window": pace the windows, the CPU does the heavy work)
- [x] 22:36-22:45 Block 9 (`b9_chart`, Max's chart as the real-world test): state block 22:50
- [x] 22:55 Built `SailConfig.twist_peak_hold_from_pa` (off by default; 39 = the tunnel's top): the peak's recovery held at its
      measured size beyond the tunnel; `test_sail_peak_hold.gd` 5, all 60 sail tests pass; committed 4b3151f; frozen tail_4b3151f
- [x] 22:57-23:07 Block 10 (`b10_hold`): the held recovery is not enough (state block 23:10)
- [x] 23:20 Candidate B: branch `physics/tail-lift-3dec-candidate` dc5bbeb (37 sails twist_peak_share 1.0, strip fin on);
      tests 1209, 19 failing (`.sim_output/fin_tail/tests_candidate_B.log`): by design (the fin's/sail's unit tests assume the old
      defaults; test_feet_press's recorded numbers), known reds (polar speeds/onset/top speed, push warning) and the AI's race
      checks (later); play folder `source/WindsurfingMMZB-play-4dec2026-tail-B` (same 4 record launchers; starts and records)
- [x] 23:22-23:31 The baseline suite on the research branch (switches off): 1209 tests, the 5 known reds
      (`.sim_output/fin_tail/tests_branch.log`); candidate B's 19 = these 5 + 14 from its two changes
- [x] 23:20-23:26 Block 11 (`b11_robust`): A vs B on 6 new sea starts: base falls 73 -> 36 %, chart 57 -> 30 %, chart reach
      0.89 -> 0.98, speed chart +0.4 / base -1.0 m/s
- [x] 23:35 REPORT.md written (the morning report; refine with any later block)
- [x] 23:20-23:44 Block 12 (`b12_hold`, diagnosis under B): the feet's sideways hold limits B's remaining falls in waves:
      feet 200 / 300 N m: chart sea 33 -> 16 / 7 %, base sea 28 -> 25 / 17 % (-0.3 to -0.9 m/s); the body's reach (lean 1.2):
      no effect. 120 N m is an estimate (toe pressure only, sailor_config.gd); next: a source for the ankles' and the feet's
      roll moment in straps (biomechanics: ankle inversion/eversion torque)
- [x] 23:50 The feet's hold: ankle strength sourced (SOURCES.md: ~33-37 N m per ankle, men); the board's roll through the
      feet argued (load x heel-toe shift + the ankles + the legs): 120 N m plausible to low, 200-300 not sourced: left for
      Michiel, the default unchanged
- [x] 23:52 Block 13 first run INVALID for B: `run_pad.gd` named --sail./--fin. in its header but never applied them (A and B
      identical; kept as `.sim_output/pad/tail_padB_invalid_no_overrides`). Fixed: `_apply_physics_overrides` (sail, fin,
      sailor on the board's own configs). Smoke: 24 kt TWA 90 RT 1.0 LT 0: A catapult (4 kt), B no fall 24.1 kt
- [x] 00:13 Block 13 B rerun: falls A 6 / B 1 of 48; 24 kt beam RT 1.0: A falls in every LT, B none (23-24 kt); broad reach
      RT 0.9-1.0: B 2.7-3.9 kt (the sail stalls: over-sheeted at AWA 50-70; A kept 25 kt, its give-back driving even there:
      probe 18 kt 130 deg A 10.6 -> 16.0 m/s fully in, B 9.5 -> 4.2); mean end speed A 20.2 / B 17.7 kt. In REPORT.md
- [x] 00:16-00:30 The standard manoeuvre checks, A vs B (`tools/fin_tail/matrix_ab.sh`, `.sim_output/fin_tail/matrix_ab/`):
      matrix flat 27/27 and waves 27/27 no fall, no NaN, all done, for both; the lake: no fall; A 1 manoeuvre unfinished
      (known), B none. (The script's switch back failed on a regenerated .uid; fixed by hand.)
- [x] 00:33 Docs: PROGRESS_LOG entry, backlog E01.S22 (T1 done, T2 candidate B in review, T3-T6), the dashboard; the candidate
      branch merged up to the research branch (B = research + its two switches on); **both branches pushed** (origin
      `physics/tail-lift-3dec`, `physics/tail-lift-3dec-candidate`)
- [x] 00:36-00:50 Block 14 (the polar A vs B) and the gamepad at 12/30 kt: **B costs light-wind planing** (12 kt beam 11.4 ->
      8.2 m/s, 16 kt 120 deg 14.6 -> 10.3; upwind -0.8 to -0.9 at 16-24 kt; gamepad 12 kt beam best 12.5 -> 4.4 kt) and is far
      better in strong wind (gamepad 30 kt: A falls in every beam/broad case, B 28.6 / 35.5 kt; falls 62 -> 8)
- [x] 00:55 Candidate C's switch `SailConfig.twist_peak_fade_to_pa` (272b167): the give-back as measured up to 39 Pa (the eased
      sail, light-wind trim), faded to none by 100 Pa (fitted to Max's chart's lightest row); 4 tests, 64 sail tests pass
- [x] 00:57-01:20 Block 15 (candidate C): chart falls 27 / 27 % (B 13 / 33), base 33 / 32 %, faster than B; light wind still
      costs (12 kt beam 9.6 m/s vs A 11.4, B 8.2; gamepad 12 kt 4.8 kt): planing makes the apparent wind strong, so a fade
      by pressure cannot separate light from strong wind; what differs is the rig's TRIM (eased: give-back; flat: none):
      the clean fix is the trim as a setup (Max and Michiel to decide). The play folder stays B. In REPORT.md
- [ ] Remaining night (00:09-05:09 window): useful research only (no tuning): e.g. the sailor's sideways hold and the rig's
      windward tilt at full sheet against sources; real strong-wind sail data. Last window (05:09-10:09): the progress log,
      roadmap, backlog E01.S22 + new stories, push both branches, the chat summary, CronDelete the heartbeat (131b0c99)
- [x] 22:03 Max's recording folder `source/WindsurfingMMZB-play-3dec2026-record` (release of 3f6039f: gamepad + the 26-27 Nov
      physics, new fin off): 4 conditions (1 18 kt flat mid gear, 2 24 kt waves his 97/7.7/32, 3 the lake mid gear 36 fin,
      4 30 kt gusts waves race gear); the recorder logs every tick (60 Hz): raw sticks/triggers/buttons, the controller's
      reading, the pitch budget (`Game/dev/pitch_terms.gd`); MARK = LB (bit 9 of pad_buttons) when the tail lifts
- [x] 22:15 Max's 4 recordings read (`python -I tools/fin_tail/recording.py <files>`): state block 22:15
- [ ] Block 3: the new fin on the sweep; Max's two real-world tests (nose wants up; Q54)
- [ ] Block 4: checks, REPORT.md, play folder `WindsurfingMMZB-play-4dec2026-tail`, log/roadmap/backlog, commit, push
- [ ] After the report: delete the heartbeat (CronDelete)

## State blocks

(One short block per finished step: time, what was done, the numbers, what is next.)

### 19:42 Set-up started
- PC: high performance, sleep and hibernate never on mains power: no keep-awake needed.
- The merge of `physics/reality-fixes`: code clean; conflicts only in PROGRESS_LOG.md, BOARD.md and the generated
  dashboard (both sides kept, the dashboard regenerated).

### 19:50-19:58 The probe's smoke runs (times before 20:03 were first written as estimates an hour late; corrected) (24 kt, TWA 100, flat; `.sim_output/fin_tail/smoke*`)
- **Reproduced** (default gear, the game's own sailing): sheet 0.82 (the autopilot's own) -> 0.87: pitch +1.06 ->
  -0.06 deg, wet 0.95 -> 1.21 m, the push 0.80 -> 0.99 m from the tail, the fin's up-push 149 -> 193 N, the
  sail's moment -761 -> -936 N m, the fin's -94 -> -160; at 0.91 a **catapult** (the fin's push 190 -> 510 N, the
  board heeled 17-44 deg to leeward and the nose went to -9 deg first).
- **The budget at the autopilot's own sheet** (about the push, + lifts the bow): sail -761 (drive 368 N at the CE
  1.56 m up; its lift 237 N acting at the CE over the tail, 0.8 m behind the push), fin -94 (149 N up, lever
  0.72 m), sailor's weight +787 (the body 0.13 m BEHIND the tail), air +21, windage +47. The feet carry 325 N of
  834; the harness hangs the rest on the rig, which presses 360 N into the mast foot (internal: it does not enter
  the whole windsurfer's balance).
- **Race gear** (97 l + 5.7) at 24 kt: nose-down already at the own sheet (pitch -0.7 deg, wet 1.23-1.26 m, push
  1.21 m from the tail, fin 250-300 N up on a 1.13 m lever = -240 to -290 N m); a 3 % sheet-in crashes. The same
  in the gamepad build Max played and in the merged branch.
- **The autopilot's part, first answer:** fixed, fixed-back and autopilot gave the same numbers: the game's sailor
  is already at its aft limit (feet's press at its reach, all the weight on the back strap, the feet's pitch
  moment beyond the straps' hold by 34 N m). Nothing is left for the controller to do.
- Probe lessons: an unsteered board yaws off in 0.5 s (so the autopilot steers in both modes); the hand-made
  freeze let the press snap to its reach clamp (`trim_press_max_m` times the planing share); the game's
  `freeze_fore_aft` froze the hang-back too (a statue), which fell off.

### 20:10 The load-driven fin, first look (24 kt, TWA 100, flat, autopilot; `.sim_output/fin_tail/strip_smoke`)
- No rake: the same as the old fin (expected: in steady sailing the same physics); tail lift and the crash at 0.91.
- Rake 20 deg, full wash-out: the up-push 149 -> 12 N (default gear), -38 N on race gear; the first sheet-in step
  keeps the nose up (pitch 1.31 -> 1.09 deg against 1.06 -> -0.06 old); but the fin needs more slip (lift 690 ->
  900 N, race 1445 N) and the board is ~10 % slower; full sheet still crashes. Full wash-out (6.8 deg at the tip
  for 20 deg of bend) is more than Saldanha's "up to half": shares 0.25-0.5 next.
- **The crash at full sheet is the roll first**: the old trace heels the board to leeward 2 -> 4 -> 9 -> 17 -> 28 -> 44
  deg over 2.5 s (the hiked-out sailor cannot hold the extra heeling moment), then the fin's push (190 -> 510 N)
  and the nose dive, then the catapult. On the default gear (8.0 m2 at 24 kt) that is real too (Max's chart: 5.7
  there); on the race gear it should not happen.
- Gourlay 2011 read (SOURCES.md): the rig's bow-down moment is the drive times the CE height (150 N x 1.8 m at
  12 kn upwind); the game's sail term per newton of drive is the same; the extra in the game is the sail's lift and
  the fin's push acting at the tail, 0.7-0.8 m behind the push, and the levers growing as the wet length grows.

### 20:35 Block 1 read (`b1_tail`, `b1_gamepad`; `python -I tools/fin_tail/summary.py`, `cases.py`)
- **Wet length 1.2-1.6 m in the means, never below ~0.95 m when planing** (real 0.5-0.7); pitch tops out near +2 deg.
- **Sheeting to full crashes 35-62 % of the cases with the autopilot**, 49-69 % with the feet held: the autopilot is not
  the cause, it helps a little. The gamepad build Max played: the same picture (crashes 31-52 % with the autopilot).
- **Race gear (97 l + 5.7) falls at its own sheet at 24 kt TWA 90 and at 30 kt**, the winds it is made for.
- Stiff fin (`fin.bends=0`): up-push 85-88 -> 16-19 N, wet length 0.1-0.25 m shorter, the push 6-17 cm aft; the crashes
  stay. Bank 0 or 2 deg to windward: no clear gain (more crashes in the means; the arms lack 12 kt, not comparable).
- **The chain, traced (18 kt, TWA 90, default gear, `.sim_output/fin_tail/trace18`)**: sheet 0.93 -> 0.95 -> 0.96 -> 0.98:
  pitch +1.37 -> +1.05 -> -0.2 -> -0.8 deg, wet 0.96 -> 1.01 -> 1.25 -> 1.25 m, fin up-push 100 -> 190 -> 205 -> 235 N
  (the tail lifts), and **the feet's roll moment beyond their 120 N m limit 0 -> 80-107 -> 205-244 -> 280-297 N m**
  (the body tips); at 1.00 the heel runs -1.9 -> -6.6 -> -26 deg in 2 s: catapult. Two things grow with the sheet:
  the fin's push (pitch) and the fin's roll moment on the hull that the feet cannot hold (roll). The catapult check
  fires on the leeward heel (`_check_balance`).

### 20:55 Block 2 read, paired case by case against the old fin (`python -I tools/fin_tail/paired.py`)
- At the autopilot's own sheet the new fin's settings cut the fin's up-push by 30-100 N and its nose-down moment by
  15-75 N m, but **the board barely moves**: the push 2-9 cm aft, the wet length at most 5 cm shorter. The fin is
  about a tenth of the nose-down budget; the sail is the big term (-470 to -780 N m) against the sailor's weight.
- Falls in the sheet-in sweep, flat: 67 % old -> 41-63 % (best rake 20 x half wash-out 41 %); sea 69 % -> 53-63 %. The
  highest sheet reached without a fall 0.76 -> 0.85-0.92 (flat).
- Speed at the own sheet: full wash-out costs 1.2-1.7 m/s flat (0.3-0.7 sea); a quarter or half costs 0-0.5 (half
  at rake 15-20: 0.9-1.3 flat). Rake 20 x half is the best trade so far.
- The budget arithmetic: moving the push aft by dx needs dx times the water's load (about 700 N) of extra nose-up;
  0.95 m -> 0.6 m wet (push about 0.80 -> 0.45 m) needs some 250 N m. No single piece gives that: the fin up to
  ~90, so the hull's push centre (PH28: the game's push sits 0.1-0.25 m forward of Savitsky's centre, a switch
  waiting for Michiel), the sailor's weight further aft (the 26 Nov body analysis), the air, the sail's centre are
  measured in block 4.

### 21:20 Block 3 read (paired against the old game)
- **Stronger feet do not fix the crash**: falls in the sweep flat 67 % -> 56-63 %, sea 69 % -> 48-59 %, and the board is
  slower (-0.3 to -2.9 m/s) on more wet length (+0.07 to +0.26 m). The feet's roll limit is not the answer by itself.
- Best so far: the new fin (rake 20, half wash-out) with feet 300: sea falls 69 -> 38 %, the highest sheet 0.82 ->
  0.91, -0.8 m/s; flat the new fin alone is better (41 %).
- **A numerical blow-up (for Michiel)**: 4 runs went NaN, all race gear in waves at 24-30 kt, two of them the old game
  unchanged (block 1 base fixed): the first error is in `SimRigidBody.integrate` (sim_rigid_body.gd:317, "the axis
  Vector3 (0, 0, 0) must be normalized"): the angular velocity went infinite, so its axis is 0/inf. Something before
  it made a huge torque (likely the nose buried in a wave). Not caused by the new fin. The probe now stops a case at
  the blow-up (`_blown_up`, marked nan) instead of crawling to the 600 s timeout.

### 21:45 Block 4 read, and the arms compared at the same sheet (`tools/fin_tail/same_sheet.py`)
- Block 4 (paired at the own sheet): **no single piece shortens the wet length**. Savitsky's push centre: wet +0.23 m
  (the push is fixed by the moment balance; putting it further aft inside the wet patch makes the patch longer).
  Suction 1: much worse (+0.63 m, -3 m/s). Air x2: nothing (the nose rides too low for the air to matter). CE 0.35:
  nose +1.9 deg and +1.4 m/s flat, wet the same. Front foot 300: the feet pass their whole moment, push 8 cm aft at
  18 kt mid; the body itself does not move aft (the one-body reach: the hike to windward uses it).
- **At the same sheet** (the autopilot's own sheet differs per arm and hid the physics): the stiff fin is the best fin
  case (wet -0.04 to -0.08 m, push -0.06 to -0.12 m, +0.1 to +1.0 m/s); the raked strip fin is slower (-2 to -5 m/s
  flat) and wetter (+0.2 to +0.36 m): the wash-out on top of the game's large bend (60-100 mm at the tip, as the F-Hot
  FEA) spoils the fin's efficiency. So the strong wash-out is wrong as modelled; strip0 (no rake) costs 0.4-1.6 m/s.
- **The formula** (the whole windsurfer's moment balance): push place = the net load's centre + drive x its height /
  the water's load. On race gear at 24 kt the sail's lift (283 N) and the fin's push (276 N) carry 560 of ~1 000 N,
  the water only ~430 N, so the drive's couple (451 N x 1.17 m = 527 N m) puts the push ~1 m forward. Sheeting in
  raises the drive AND the lifts (less water load): the push runs forward fast: the tail lifts.
- **The loop that holds the long wet length**: long wet -> friction 284 N (race, 38 kn) -> drive 451 N (a rough
  estimate for a real slalom board at that speed: ~225 N: friction on 0.2 m2 ~80 N, pressure drag ~30, fin ~40,
  spray ~30, air ~40) -> big couple -> long wet. The short state exists (26 Nov: 0.44 m, friction -60 %) but porpoised:
  the hull's steadiness at higher trim (E01.S08 T3, Q55) looks like the lock. Block 5 tests it.

### 21:55 Block 5 read: riding on the tail porpoises (paired against the old game)
- Trim aim 4 deg at every speed + front foot 450 N: wet -0.08 (flat) / -0.32 m (sea), the push 0.1-0.3 m aft, **but the
  pitch swings 2-3 deg (the old game ~0.5), 2-6 m/s slower, falls 70-86 %**. No fin steadies it: stiff 1.7-2.1 deg,
  strip0 2.9-3.0, strip 10x25 3.2-3.2; Savitsky's push 2.9-3.0.
- The pitch budget's section 4 (18 kt, TWA 100, default gear; `.sim_output/fin_tail/porpoise`): at the normal trim
  every force damps (pitch SD 0.06 deg); riding on the tail it bounces at 1.5 Hz (SD 0.51 deg, the wet front 0.84 ->
  1.21 m) and the power into the oscillation is **the hull's water +3.6 W in heave** (it pushes up while the board
  rises: negative heave damping) and **the feet +1.3 W in pitch** (the sailor's legs and reflex in phase with the
  motion); the buoyancy, the mast foot and the fin damp. The tool's copy of the step lacks the air under the board
  and the launch coupling (small here): indicative.
- So: **the real attitude exists in the game, but the hull is not steady there**, and the board falls back to the
  nose-down, long-wet state, which sheeting in then tips further. The lock is the hull's heave damping at higher trim
  (E01.S08 T3, Q55, Michiel's), helped by the sailor's feet.

### 21:55b Block 6 (the porpoise, pitch_budget.gd, default gear, flat) and the sail's drive curve
- Riding on the tail, 3-5 of 6 runs fell before the window in every arm. The survivors: ride SD 2.1 deg, the hull's
  water +22.6 W into the heave, the bent fin +8.6 W into the pitch (the feet, the buoyancy damp); no pitch reflex:
  hull water +43.8 W heave; **stiff fin: the fin's pumping gone and the hull's heave damped (-2.2 W), SD 1.9**;
  **legs 1.2 Hz: SD 0.5 deg** (the video's 0.8 Hz rings). Normal trim: SD 0.08, all damped.
- `dev/sail_drive_table.gd` on the merged branch: the drive keeps rising to an angle of attack of 20-22 deg, which is
  nearly full sheet (boom 3-13 deg); at 180 Pa it doubles from 16 to 22 deg (the 26 Nov stall shift with twist,
  `twist_stall_shift_deg` 11, not yet approved). So the last bit of sheet adds much force: in the 18 kt trace the side
  force went 591 -> 807 N for sheet 0.93 -> 0.98. The gamepad build (the old sail, stall at 18 deg) crashed 5-10
  points less (block 1).

### 22:15 Max's recordings (`source/WindsurfingMMZB-play-3dec2026-record/recording-20261203-*.csv`)
- Max (22:10): "somethimes im a bit late with triggering the mark button and sometimes it false"; "i see now that the
  purposing is likely caused by the fin lifting the tail up" (his reading; checked against the data below, not logged as
  a decision).
- Planing 32/36/15/25 s; falls 1/0/1/1 (fell off); **the bounce while planing: pitch swing RMS 1.9 / 3.8 / 3.9 / 2.7 deg at
  1.5 / 0.9 / 0.9 / 1.1 Hz, mean pitch 2.0 / 3.8 / 4.7 / 3.9 deg**. **LT (pad_body) was 1.00 at every mark**: the weight
  fully back keeps the nose at 3-5 deg, the tail-riding state the hull cannot hold (block 5): the porpoise is what he sees.
- **At the marks** (clearest c2 24.8-25.9 s): RT 0.57 -> 1.00, sheet 0.57 -> 0.96, speed 9 -> 14.5 m/s, then the board
  **heels to leeward -6 to -25 deg**, the fin's up-push 20-50 -> 160-400 N, pitch +5 -> -3 deg, the wet front 0.9 -> 2.3 m
  (to the nose), pb_m_fin -17 -> -405 N m.
- **What feeds the bounce** (power into the pitch oscillation, W): the feet's force on the deck +14 / +40 / +50 / +45
  (the legs' spring, 0.8 Hz since 26 Nov, ringing with the board's ~1 Hz pitch), the sail +4 / +27 / +15 / +12, the
  fin +0.6 / +1.7 / -0.1 / +1.7, the feet's moment -3 / -1 / -18 / -8 (damps), the air -0.5 to -3.4 (damps). The fin's
  push against the nose-down rate: correlation +0.14 / +0.17 / +0.46 / +0.42 (it pushes up most while the tail rises).
- So Max is partly right: the fin feeds the bounce and, heeled by the roll at full sheet (lift x sin(heel): ~150 N at
  15 deg alone), it flicks the tail up at his marks; the biggest pump in his play is the legs, then the sail.
- Note: the recorder writes per rendered frame (dt 0.013-0.016 s), with the sim time in time_s.

### 22:20 Max: "the physics still needs to be like real physics!"
- Rule for the rest of the night (plan section 7): only sourced changes; the legs stay at the video's 0.8 Hz; the strip
  fin's geometry (cos tilt, the up/down flow) is physics, its strong wash-out is dropped; the sail's stall shift with
  twist (26 Nov, the tunnel's 8 m/s extrapolated) needs a source check; **the hull's porpoise at 3-5 deg is first tested
  against Savitsky's measured porpoising limit** (a lightly loaded board may truly sit near it; then a real board's
  steadiness comes from the rider's control: feet and mast-foot pressure).

### 22:25 The sail at full sheet: where the jump comes from (`sail_model.gd` lift_coefficient, `sail_config.gd`)
- `twist_peak_share` 0.45: near the peak the twisted top carries what the bottom lost, so only 45 % of the linear part's
  twist loss remains there. Read off ONE tunnel point (the eased sail at 20 deg, 8 m/s = 39 Pa: peak 0.88 where the
  linear part fell to 0.75); "the outhaul-on sail has no points past 16.5 degrees. A mixed source."
- Extrapolated: the linear share 1/(1 + q/125) is 0.41 at 180 Pa, the peak's 1 - 0.59 x 0.45 = 0.73: from the linear end to
  the peak the share alone multiplies the lift 1.8x (at the tunnel's 39 Pa: 1.17x). With the stall moved up 3-4 deg
  (twist_stall_shift_deg 11, from video 07's twist) the peak sits at 20-22 deg: exactly where full RT puts the sail
  (boom at the 10 deg stop, AWA 30-35). So the steep force rise at full sheet lies beyond any measured sail data.
- The gamepad build Max played on 1 Dec (main) had no stall shift but the same peak recovery (twist_peak_share is PH28).

### 22:30 Block 7 read (2x2x2x2, paired against the old game; xs11l08fbtn = the game itself, all zeros: the check holds)
- Stall shift off (s0): +0.5-0.6 m/s, nose +0.7-1.6 deg, falls in the sweep 63 % (67-69 % now): a small gain.
- Legs 1.2 Hz: nothing at the normal trim (slightly slower, falls 62-73 %); riding on the tail not calmer here (pitSD
  1.8-3.3 against 2.1-2.5; block 6's 0.5 came from 3 surviving runs). So the legs are not the key (and stay at the
  video's 0.8 Hz). Stiff fin: the falls the same. Riding: always slower, more falls, porpoise 1.7-3.3 deg.
- No combination of the four brings the full-sheet falls below ~60 %: the crash at full sheet is robust to all of them.
  Left: the sail's peak recovery (block 8) and the sailor's sideways hold.

### 22:40 Block 8 read (the sail's peak recovery) and the tunnel paper
- No peak recovery (`twist_peak_share` 1.0): full-sheet falls flat 67 -> 41 %, sea 69 -> 43 %, speed 0 to -0.6 m/s, the nose
  +1-2 deg at the own sheet; + no stall shift: sea 25 %, -1.0 to -1.2 m/s; + strip fin: flat 30 %, sea 28 %, -0.5 m/s;
  half (0.75): 56-58 %. **The sail's behaviour near full sheet in strong wind is the biggest single driver of the
  full-sheet crash found tonight**, and taking it out also lifts the nose.
- The paper (Documentation/Science/2501.13254v1.pdf, §4, Fig. 8): "A higher wind speed leads to a higher twist of the sail,
  a smaller local AOA and thus a smaller CL"; "The sail twist also induces a stall delay, from around 17 deg for the
  twist-free rigid sail model, to 20 deg for our case". The peak recovery (0.88 vs 0.75) is this paper's 4 -> 8 m/s data;
  beyond 39 Pa nothing is measured. So the paper cannot choose the strong-wind behaviour: Max's chart can (block 9).

### 22:50 Block 9: Max's chart (Q56) as the real-world test of the sail at full sheet
- On his chart's gear at its wind (he sails these fully powered) the game falls in the full-sheet sweep in **80 % of the
  flat cases and 60 % in waves**: the game's full-sheet force is wrong against a real sailor.
- No peak recovery: 13 % / 31 % (-0.7 / +0.3 m/s); + strip fin 13 / 33 %; + no stall shift 20 / 20 % (-1.5 / -0.1 m/s);
  half 73 / 47 %. By row: no recovery brings 18-23 kt to 8-17 %; the falls left are mostly 25-28 kt in waves.
- Sourced form (the stall shift's own design, `twist_stall_shift_from_pa`): the curve as measured up to the tunnel's 39 Pa,
  the recovery's size held beyond (not grown as a share): at 180 Pa the peak's share 0.41 + 0.13 = 0.54 (now 0.73, none
  0.41). Built as `twist_peak_hold_from_pa` (block 10).

### 23:10 Block 10 read, and the candidate at the same sheet
- The held recovery (`twist_peak_hold_from_pa` 39): Max's chart falls flat 80 -> 73 % (+ strip 67 %), sea 60 -> 42 %; base
  67 -> 59 %, 69 -> 56 %. Not enough: his chart needs the peak depowered as much as the linear part (no recovery: 13 %).
- The source for no recovery: the recovery was read off the EASED sail's 20 deg points; the model's curve is the
  outhaul-on sail's (the flat race trim), whose own data "fall by about the same share at every angle below the stall"
  and have no points past 16.5 deg (sail_config.gd). For a race-trimmed sail the tunnel shows no recovery; Max's chart
  agrees.
- At the same sheet the candidate (tps 1.0, + strip fin) is slower (-1.6 to -3.7 m/s flat at 0.85-0.95) and wetter
  (+0.12 to +0.29 m): the sail pulls less. Sheeting in still drops the nose a little (18 kt 90: +1.3 -> +0.7 deg, no
  catapult); race gear 5.7 at 24-30 kt still swings wildly at full sheet, now often nose up (+8 to +34 deg). So B removes
  the over-powered catapult his chart says is wrong, sourced, but not the whole tail lift: the pitch balance (the drive
  couple over a small water load, the long-wet friction loop) stays.

## Open question to Max
- Which rail is lower when "railed a bit" at speed: the windward one he stands on, or the leeward one? (asked 3 Dec;
  the research tests both until he answers)
