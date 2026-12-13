# The plan after the science work (written 13 December 2026)

For the next sessions on `physics/hull-science` (or a branch from it), after Max's decisions of 13 December on [FOR_MAX.md](FOR_MAX.md). Written by Claude Opus 5.5 after the Fable session's weekly limit; **every step can be done by Opus**: it is code, measurement and documents in this repository with the tools that already exist, nothing that needs Fable. The rules stay those of [HANDOVER_12dec.md](HANDOVER_12dec.md) section 3: commit and push after every step, no merge, sources for every number, before and after measurements, nothing installed without asking, the repository is public (no paper copies, no private detail in git).

## Max's decisions (13 December 2026)

| # | Decision | What it means for the work |
|---|---|---|
| H6 | **On.** "You are not seeing the bigger picture here, 0.4 knots is nothing": each part of the game should be right by itself; the onset moving from 9.8 to 10.4 kt of wind is inside what anyone can tell on the water | `BoardConfig.dry_transom_drag` becomes `true` by default |
| F2 | **Yes.** The fin's two settings together | `FinConfig.end_plate_factor` 1.0 and `cd_plate_post_stall` true, in the script **and** in every fin file (`config/fin_default.tres`, `gear/fins/*.tres` store the factor themselves) |
| S1 | "Check it next time" | Check the sailor's hang against the videos (with S2), then decide |
| S2 | The videos **are** on this PC, Max says. Not found yet: they are not at the tools' default `source/WindsurfingMMZB-videos`, nor under Videos, Downloads, Desktop or Documents; a search of the whole user folder ran 5 minutes without a hit and was stopped. Drives D, F, G, H, J not searched | Do the check myself: read one known length in video 07's four frames |
| P1 | Later, yes | After a session with Max on the pumping technique |
| Strip sail | Max asked whether it is more realistic (answered in FOR_MAX.md) | Max sails it against today's (`tools/play_strips.sh lake`, `--old=1`); its seven decisions after that |
| Q70 to Q74 | Answered (QUESTIONS.md); open: is "10 knots" with the 8.0 with or without pumping? | Ask once more when it fits |

## How a change is judged (agreed with Max, 13 December 2026)

More realistic does not mean faster or more stable. A physics change is judged against the sources (tank tests, tunnel data, the videos, Max's answers about real sailing), never by whether the board got faster or steadier; the game is already 16 to 33 % above the real-world speed bands. When a right change makes the sailing worse, the rider's and the AI's steering were tuned on the old physics: the steering is adapted (step 3), the physics is not undone. Stability belongs to the rider: a real board is lively and the sailor keeps it steady (step 4).

## Running on this PC while Max plays (Max, 13 December 2026)

The desktop PC has 16 logical processors. With a game running it sits at about 72 %, which leaves room for about 3 Godot jobs at once. So:

- **While Max plays:** at most 3 jobs at once (`--jobs=3`, `--cores=3`). Each run takes about three times as long as on 12 December (an estimate from the free cores; the real times are written down as they come).
- **When the game is closed, or at night on Max's go:** the long runs (the realism suite's nine-start rides, the AI's random suite) with 12 jobs on mask 0x55FF, about 80 % CPU (the standing rule).
- **The load changes the waiting, not the numbers.** The simulation has a fixed time step and repeats to the last digit. The exception is a test that reads the clock (`test_race_fleet_frame`, `test_course_on_water`, and the timing lines of `test_fin_bend`, `test_planing_wet_area`, `test_polar_sweep`, `test_rig_lean_and_fin_loading`): a red there under load is run again alone with the game closed before it counts.

| Run | Measured on 12 December, PC free | Estimate with the game running, 3 jobs |
|---|---|---|
| All tests (`tools/test_parallel.sh all`) | 10 min at 6 jobs | 25 to 30 min |
| Lake suite (`tools/lake_suite.sh --cases=1`) | 2.6 min at 11 cores | about 10 min |
| Realism suite plus the nine-start wave rides (`tools/realism.sh`) | about 10 min an arm at 6 jobs | about 30 min an arm |
| Manoeuvre matrix (`tools/matrix.sh`, 27 cases) | a few minutes | about 10 min |
| Reach check, nine reaches; the onset ramp | 1 to 4 min | 3 to 10 min |
| AI starts, phase S (100 races) / S3 (50 races) | 14 / 18 min at 12 cores | 50 / 70 min: better with the game closed |

## Step 1. Finish the baseline (about an hour with the game running)

Done on 12 December on today's code (the game's code has not changed since, only a dev tool was added): all tests (1442, the seven known reds: `test_feet_press`, three in `test_polar_sweep`, two in `test_living_skipper_fleet`, `test_push_warning`), the lake suite `fin_today` (cost 1815.4, 14 falls, twice identical), the AI's starts `finS_today_121` and `finS3_today_131`, the 15 kt polar, the nine reaches, the onset ramp.

Still to run, because they ran before the H6 code went in (at 13:34 on 12 December):

1. `tools/realism.sh --run=base_13dec --jobs=3` (87 rides).
2. `tools/realism.sh --run=base_13dec_9starts --only=sota20_out_mid,sota20_in_mid,sota25_out_c25,sota28_out_race,sota28_in_race,sota35_out_race,sota35_in_race,sota20_out_default,open35_race,flat30_race --starts=0,1,2,3,4,5,6,7,8 --jobs=3` (90 rides).
3. `tools/matrix.sh` into `.sim_output/otherpc/realism_on/matrix_base.txt`.
4. Check: `base_13dec` against `h1_off` (12 December) should be identical. If not, find out why before anything else.

Nothing in git changes but the log (PROGRESS_OTHER_PC.md, step 9).

## Step 2. H6 and F2 switched on together (half a day)

H6 and F2 were each measured alone, never together.

**2a. A branch.** `git switch -c physics/realism-on` from `physics/hull-science`, pushed. `physics/hull-science` stays as it is; going back is switching branches.

**2b. The edits** (all in `Game/`):

| File | Change |
|---|---|
| `sim/config/board_config.gd` | `dry_transom_drag: bool = true`; its comment: on since 13 December 2026 (Max), sources hull.md section 15 |
| `sim/config/fin_config.gd` line 22 | `end_plate_factor: float = 1.0`; comment: the tank test under a real board's tail (Sutherland 1993), CFD (Cardoso de Brito 2021), fin.md sections 4 and 9 |
| `sim/config/fin_config.gd` line 103 | `cd_plate_post_stall: bool = true` |
| `config/fin_default.tres` and the 10 files `gear/fins/*.tres` that store `end_plate_factor = 2.0` | `1.0` (the sails' own `end_plate_factor` 1.4 is another thing and stays) |

Then grep the whole of `Game/` (`.gd`, `.tres`, `.tscn`, `.json`) for the three fields, to find any other place that sets them; `windsurfer/rig_visuals.gd` reads the fin file only for drawing.

**2c. A quick look first** (10 minutes): the reach check's nine reaches and the onset ramp, against today's and against each change alone. Expected from the separate runs: speeds within about 0.4 kn, the onset near 10.4 kt of wind, the 12 kt broad reach not over the hump in 40 s, the board slipping 0.2 to 0.9 degrees more. A surprise here stops the step until it is understood.

**2d. The tests that pin the old settings.** Each one looked at, not just given a new number:

| Test | Today | With the change | What to do |
|---|---|---|---|
| `test_hull_dry_transom` / `test_off_the_shipped_board_is_untouched` | the shipped board has the switch off | on | becomes "the shipped board has it on"; a test that off still gives the old model stays |
| `test_fin_plate_drag` / `test_off_by_default` | off | on | becomes "on by default" |
| `test_fin` / `test_aspect_ratio_and_slope` | effective aspect ratio 7.91 | 3.96 | the new number, with the source in the comment |
| `test_fin_ventilation` / `test_the_washout_slip_falls_with_the_speed` | 9.2 deg at 5 m/s, 2.1 at 10 | 12.0 (the stall's angle) and 2.6 | **look first**: with less lift per degree the fin cannot make the needed lift unstalled at 5 m/s. The ventilation is off in the game (`FinConfig.ventilates`), so the game is not affected; the test is worked out again for the new slope and the finding goes to PH6 |
| `test_feet_press` | red (pinned numbers) | red | unchanged, as before |

The real reds the changes give the AI (step 3) are **not** loosened or re-pinned: `test_rules_in_race` (2 tests), `test_skipper` T1 in 12 kt, `test_speeds_settle` at 45 degrees.

**2e. The full measurement**, all against step 1: all tests; the lake suite (`--label=realism_on`); the realism suite and the nine-start rides; the matrix; the reach check of 120 s. The realism suite and the nine-start rides with the game closed. A table of before and after, judged by the rule above (the sources, not speed or steadiness).

**2f. The documents:** PHYSICS_SPEC.md (F26 on by default; the fin's section 4 table: `end_plate_factor` 1.0 and `cd_plate_post_stall` on, with their sources; the change log), hull.md section 15 and fin.md section 9 ("taken on 13 December"), ROADMAP PH16 and PH6, backlog E01.S19 T2 ticked and E01.S23, PROGRESS_LOG.md, PROGRESS_OTHER_PC.md. Commit and push.

**Stop: the table goes to Max.**

## Step 3. The AI's steering on the new physics (one or two sessions, plus nights on Max's go)

Each red is first replayed and its cause found in the board's trace, before anything is changed.

| # | Red | From | How to look | First guess (to be checked, not assumed) |
|---|---|---|---|---|
| 3a | In a two-board race on T1 the AI has not crossed the line 40 s after the gun (`tools/test.sh unit -gselect=test_rules_in_race`) | F2 | the race tool on the same course with a trace: where is the board at the gun, how fast, which way | the board slips more upwind, so its approach to the line falls short |
| 3b | The all-rounder does not finish T1 in 12 kt in the time allowed (`test_skipper`) | H6 | the time it needs and where it loses it, against the test's limit | the board gets planing later; is the limit itself based on the old speeds (then the limit is wrong, judged against the real speed bands) or does the skipper fail to get going (then the skipper) |
| 3c | `test_speeds_settle`: at 45 degrees in 15 kt the speed is still 10.9 % apart over the last 10 s (limit 10 %) | H6 | the speed trace of that run | the board see-saws at the hump (then it is 3d) or is still speeding up (then the test's time) |
| 3d | On a broad reach in marginal wind the board see-saws at the hump | H6 | hull.md section 15; the step-back rule in `windsurfer_sim.gd` (about lines 1460 to 1500) switches at one speed with no margin | the rule switches on and off; a band or a hold time, behind a switch |
| 3e | Starts in company: 8 m less up the course, more penalties (within chance) | F2 | phase S and S3 again on the branch, the same seeds | look at the broken starts' replays if it holds |

Every fix behind its own switch, judged by the training method (`Documentation/AI_TRAINING_METHOD.md`): the same races with and without, the paired sign test, first on tune seeds, then on hold-out seeds. Short runs in the session; the long rounds at night, only on Max's go, at about 80 % CPU. A fix that changes the rider (3d) goes to Max with its numbers.

**Stop: the fixes and their numbers go to Max before they are switched on.**

## Step 4. The rider keeps the board from rocking (a session)

Max (Q72): a real board does not rock by itself on flat water. The game's does on the 18 kt close reach (0.8 degrees each way at 1.2 Hz; pitch SD 0.33 in the reach check) and while getting onto the plane.

1. **Measure the hull's own bounce limit again with H6 on.** The limit of hull.md section 12 (`7.3 x (x / 0.32)^1.75` degrees, x = the square root of half the load coefficient) was measured with H6 off, and H6 changes the drag. The flat plate towed with the weight moved aft in steps (`hull_tow_waves.gd --calm=1`, as in section 12), 10 to 28 kn.
2. **Build, behind a switch, off:** `SailorConfig.trim_under_bounce_limit`. The trim the feet aim for (`_running_trim_target_deg` in `windsurfer_sim.gd`, today 2.0 degrees up to 24 kn) becomes the lower of today's aim and the hull's own limit less a margin. The limit from the hull's load, speed and wet width, a function beside `HullModel.critical_trim_deg_for` (Savitsky's chart, which failed on 19 October because it is far too low above 20 kn; the game's own limit does not have that problem). The margin chosen from the measurement, not by hand.
3. **Measure:** the reach check (pitch SD on every reach), the onset ramp, the realism suite, the lake suite, the matrix, all tests. A cross-check: Gourlay and Martellotta 2011 give 3 degrees at 12 kn and 2 at 14 kn.

**Stop: it changes the rider's technique, so it is switched on only on Max's yes.**

## Step 5. S2, then S1: how far the sailor hangs out, on the videos (a session)

1. **Find the videos.** Ask Max for the folder. If none: search drives D, F, G, H and J for `original_*` files. If still none: video 07 is a YouTube Short (`UE9JXU4x1b4`, `Documentation/reports/video/INDEX.md`); fetch it again into `source/WindsurfingMMZB-videos/07_*/original_*.mp4` with yt-dlp (`pip install --user yt-dlp`, allowed by Max's install rule of 26 November), outside git, private study only. The tools find the folder through `VIDEOS_ROOT`.
2. **A known length.** Video 07 is filmed from a drone in front of the board: a 72 cm wide board and a 7.4 sail (INDEX.md). Read the board's width at its widest, or the boom's width, in the four frames sailor.md section 4 uses, and scale the pose by that instead of by the trunk (`tools/video/sailor_forces.py`, `pose_track.py`).
3. **S2:** the centre of mass's distance from the feet again. If it comes out near 0.69 m, the reality check's `com_out` row (`tools/video/reality_cases.json`) goes there, give or take what the reading allows.
4. **S1** (Max: "check it next time"): if the video agrees with the body model (about 0.70 m), the game's sailor is bounded (`--sailor.lean_max_m=0.92 --sailor.lean_height_drop_m=0.315`, sailor.md section 5) and measured on the new physics: the reach check, the realism suite, the matrix, the lake suite, all tests. If the video says about 1.03 m, the body model is wrong somewhere and S1 is dropped.

**Stop: S1 changes the rider, so it goes to Max with the numbers.**

## Step 6. Later, with Max

- **The strip sail:** Max sails it against today's (`tools/play_strips.sh lake` and `--old=1`); its seven decisions after that.
- **P1, the pump:** after a session with Max on the technique (Q74: "one big session in itself").
- **H1** (the friction on the wet width): looked at again after step 4; it also takes the close reach's rocking away.
- **The light-wind power** (the sail in light wind, the pump): the next physics job after steps 2 to 5.

## The order at a glance

| Step | Needs Max | Time with the game running | Long runs |
|---|---|---|---|
| 1 Finish the baseline | no | about 1 h | the realism suite, better with the game closed |
| 2 H6 + F2 on | no (decided); the table goes to him | half a day | realism, all tests |
| 3 The AI on the new physics | his go for the night runs; the fixes before they go on | 1 to 2 sessions + nights | the random suite, at night |
| 4 Trim under the bounce limit | his yes before it goes on | a session | reach, realism, lake |
| 5 S2, then S1 | the video folder; his yes for S1 | a session | light |
| 6 Strip sail, pump, light-wind power | yes | later | |
