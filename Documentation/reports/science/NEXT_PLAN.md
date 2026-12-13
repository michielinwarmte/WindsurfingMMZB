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

Step 1's status: done on 12 December except the realism suite and the manoeuvre matrix, which ran before the H6 code was added (off, identical on the reach check and the tow tables, not checked there); those two are run again at the start of step 2, about 30 minutes.

## Step 1. The baseline for the switch-on work (an hour, this PC)

Most of it exists from 12 December and repeats to the last digit: all tests (7 red: `test_feet_press` and six validation reds), the lake suite `fin_today` (cost 1815.4, 14 falls), the AI's starts `finS_today_121` (phase S, 100 races, 75 % on time) and `finS3_today_131` (phase S3, 50 races, 89.3 %). Still to run on today's defaults: the realism suite (`tools/realism.sh --run=base_13dec` and the nine-start wave rides), the reach check's nine reaches (`tools/reach_check.sh --csv=1`), the onset ramp (`--twas=90 --ramp=6,13,60,60`), the matrix (`tools/matrix.sh`).

## Step 2. H6 and F2 on together, measured (half a day)

H6 and F2 were each measured alone, never together. On a new branch `physics/realism-on` from `physics/hull-science`:

1. Flip the defaults: `dry_transom_drag = true` (`sim/config/board_config.gd`); `end_plate_factor = 1.0` and `cd_plate_post_stall = true` (`sim/config/fin_config.gd`) and `end_plate_factor = 1.0` in the 11 fin files. Grep `Game/**/*.tres` for every field flipped (the lesson of 12 December).
2. Run everything of step 1 on it.
3. Update the tests that only pin the old settings: `test_fin` (the slope for the new factor), `test_fin_plate_drag` (on by default), `test_fin_ventilation` (the washout slip follows the slope), `test_hull_dry_transom` if it asserts off. Each with the reason in the test's comment and the spec.
4. Write the spec (sections 4 and 5, the F26 and fin tables), PHYSICS_SPEC's change log, the ROADMAP rows PH16 and PH6, the backlog (E01.S19 T2, E01.S23).

What to expect from the separate runs: speeds within about 0.4 kn on the polar; the onset at about 10.4 kt; the 12 kt broad reach no longer over the hump in 40 s; on Sotavento's short sea in 25 kt and more about 7 points less time on the plane; four real reds for the AI (below).

## Step 3. The AI's steering on the new physics (one or two sessions, long runs at night on Max's go)

The reds the two changes give the AI, measured on 12 December:

| What | From | Measured |
|---|---|---|
| The skipper in a two-board race not started 40 s after the gun (`test_rules_in_race`, 2 tests) | F2 | every run |
| The skipper not finishing T1 in 12 kt in the time allowed | H6 | every run |
| `test_speeds_settle`: the 15 kt polar at 45 degrees settles 10.9 % apart against 10 % | H6 | every run |
| Starts in company: 8 m less up the course 30 s after the gun, 7 to 10 penalties in 150 boards | F2 | within chance (phase S3, 50 races) |
| The broad reach in marginal wind see-saws at the hump (the step-back rule switches on and off) | H6 | hull.md section 15 |

How, by the training method (`Documentation/AI_TRAINING_METHOD.md`): first replay each red with its own command and find the cause from the board's trace before changing anything ("change the approach when the data point at a cause"); then each fix behind a switch, judged by the method's paired sign test on tune seeds and then hold-out seeds (phase S, S3, and the full races of phase A). Short runs in the session; the long rounds at night, only on Max's go, at about 80 % CPU (12 jobs on mask 0x55FF).

## Step 4. The autopilot's trim under the hull's own bounce limit (a session)

Max, 13 December (Q72): a real board does not rock by itself on flat water. The game's does on the close reach (pitch 0.8 degrees each way at 1.2 Hz at 18 kt) and while getting onto the plane. The sailor's trim aim (`_running_trim_target_deg` in `Game/sim/windsurfer_sim.gd`) is 2.0 degrees up to 24 kn, set by hand; the hull's own limit is measured (hull.md section 12: about `7.3 x (x / 0.32)^1.75` degrees, x the load number). A trim aim of the limit less a margin, behind a switch, off; measured on the reach check (pitch SD), the realism suite and the lake suite; the 19 October attempt with Savitsky's chart failed because the chart is far too low above 20 kn, which the game's own limit is not. It changes the rider's technique, so its result goes to Max before it is switched on. Done after step 2, on the new physics.

## Step 5. S2 and S1: the sailor's hang, checked on the videos (a session)

1. Find the videos: ask Max for the folder (one line), or search drives D, F, G, H, J for `original_*` files. If they cannot be found, video 07 is a YouTube Short (`UE9JXU4x1b4`, `Documentation/reports/video/INDEX.md`): fetch it again into `source/WindsurfingMMZB-videos/07_*/original_*.mp4` with yt-dlp (`pip install --user yt-dlp`, allowed under Max's install rule of 26 November), outside git, private study only. The tools read `VIDEOS_ROOT`; nothing needs moving.
2. In video 07's four frames used by the reality check, read one length that is known on the real gear: the boom's width at the harness lines, or the board's width at the straps (from the gear's specification). Scale the pose by that instead of by the trunk; compute the centre of mass's distance from the feet again (`tools/video/sailor_forces.py`, `pose_track.py`).
3. If it comes out near 0.69 m: the reality check's `com_out` row goes there (S2), and S1 (the game's sailor bounded at about 0.70 m by `lean_max_m`) has a measurement behind it besides the body model. Then S1 is measured in the game (the reach check, the realism suite, the matrix) and goes to Max with the numbers. If it comes out near 1.03 m, the body model is wrong somewhere and S1 is dropped.

## Step 6. Later, needing Max

- **The strip sail:** after Max has sailed it; its seven decisions; then its light-wind gap.
- **P1, the pump:** after a session with Max on the technique (his answer to Q74: "one big session in itself"); the two experiments' numbers are in pumping.md.
- **H1** (the friction on the wet width): look again after step 4; it also removes the close reach's rocking.
- **The strip sail and H6 together** would make light wind slower still; the light-wind power (sail, pump) is the next physics job after steps 2 to 5.

## The order, and what each needs

| Step | Needs Max? | Time | CPU |
|---|---|---|---|
| 1 baseline | no | 1 h | the suites, about 30 min |
| 2 H6 + F2 on | no (decided) | half a day | all tests, lake, realism, matrix |
| 3 the AI on the new physics | his go for night runs | 1 to 2 sessions + nights | the random suite |
| 4 trim under the bounce limit | his yes before it is switched on | a session | reach, realism, lake |
| 5 S2 then S1 | his yes for S1 with the numbers | a session | light |
| 6 strip sail, pump | yes | later | |
