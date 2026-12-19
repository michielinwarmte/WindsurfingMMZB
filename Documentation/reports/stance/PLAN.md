# The stance: making the sailor stand, hang and carry his weight like a real slalom racer

Physics, steering and picture together. Written 19 December 2026 by the lead of the graphics
overhaul (a Fable session on Max's Max-plan account), **for a new session on a different Claude
account (Pro plan) that starts with no memory of this work.** Changed the same day after its
independent review (section 15) and after Max's word that the work does not stop between
packages for him to test. Everything that session needs is in this file or named by it. Progress is kept in [PROGRESS.md](PROGRESS.md) next to it.
The start prompt is in section 14.

## 0. In short

Max wants the sailor to stand like the racers in the videos: hung far out and low on the harness,
arms long, the rig raked back and leaned over him. Three rounds of graphics work (18 and 19
December 2026) could not get there, and measured why: **the picture draws what the physics has,
and the physics holds the rig and the body in places no person could join.** On Max's own board
the boom stands 1.39 m above the deck at the hands, nearly over the windward rail, while the
physics' own body point hangs 0.98 m outboard and 0.57 m up: shoulders there would be 1.1 m from
the hands, and arms reach 0.62 m. So the sailor is drawn upright under the boom with folded arms.

The cure is to make the rig and the sailor **one linked body** in the physics and the steering
(feet in the straps, hips on the harness line, hands on the boom at arm's length, the rig leaning
over him), and then to let the picture simply draw that body, with its shoulder mended and its
weight visible. Max also expects the game to get faster when the sailor really uses his weight;
the measurements so far half support that (section 3.5), and every package measures it.

The work is cut into **eleven small packages**: seven for physics and steering (P0 to P6) and four
for the picture (V1 to V4). Each is small enough for one 5-hour window on a Pro plan, ends with a
commit and a push, and is looked at by **an independent reviewer agent that built none of it** before the next
one builds on it. Every change to how the game sails is a switch that is **off by default**.
**The work does not stop between packages for Max to test** (his word): on the way **the videos
are the judge**, with the independent reviewers; every candidate gets a launcher that Max may
sail when he likes; his decision to switch anything on comes once, at the end (P6). Nothing goes
to `main` without the team.

**One lead developer runs it all by itself** (Max: "I like the agent style, so the AI does it
itself"). One chat is the lead, as in the overhaul. It starts **one agent at a time**: the builder
of a package, then that package's independent reviewer; it reads their reports, joins what
passes, keeps `PROGRESS.md`, and goes on to the next package without being asked. Max pastes one
prompt, once (section 14).

Not in this plan, by Max's word: the gybe and the tack. Noted for later (section 12): the mast
bending under the sailor hanging on the boom, and the battens as stiff carbon tubes.

## 1. What Max asked and decided

19 December 2026, after playing the build of round 2, his words: "character is standing upright
way too much (weird because you can compare to video's)"; "the arms are way too thin"; "mast and
loose leach should also move when mass inertia. so when you hit waves the sail moves accordingly";
"mass inertia as a whole". Earlier that day: "we want really good stance", "these details should
be like real life", "let an independent reviewer review every milestone to catch these things".

19 December, about 14:00, the request this plan answers, his words in short: make the plan for
the stance of the character, **physics and visual**, as detailed as the first plan, **with
multiple independent reviewers**; it is **for a different Claude account, so we start nearly at
zero**; think what we need to do to achieve a better stance like real life; "then I think the
game will be faster because the character is not using its weight"; do the usage rules again,
for a **Pro plan instead of Max**; "the body's follow-through was not built": **no gybe, and
points 1, 3 and 4 all, do fully.** Those three points were: (1) the shoulder's skinning, so the
arms keep their thickness when raised; (3) weight you can see: the body's follow-through, and
Max's decision on the rig held steadier over chop; (4) the stance, through the steering and the
physics.

19 December, about 14:20, on reading this plan: "p1-p6 is all yours. please use video's to verify
and know how to stance", and asked what he meant: **"there is no stops in between to test for
me. you dont stop working."** So: P1 to P6 run through without waiting for his play-tests; the
stance is learned from the videos and every result is checked against them; the numbers this
plan first asked him to measure on his own kit come from the videos and makers' data instead
(section 13). He also freed disk space that day (C: 53 GB free).

19 December, about 14:30: **"i like the agent style so the ai does it itself so use 1 as the lead
developer thing"**. So one chat is the lead developer, as in the overhaul, and it runs the
packages and their reviews through agents by itself; on a Pro plan that is one agent at a time.

Standing rules of the team (the repo's `CLAUDE.md` is the source; read it first):

- English only. Plain language: the team are not programmers. Explain what and why.
- **Physics: built by Michiel; since 9 December 2026 Max decides at the stops.** Every physics
  change needs a branch, an update of `Documentation/PHYSICS_SPEC.md` and
  `tools/test.sh validation`. **Quality before speed**: sources for every number, measurements
  before and after, hold-out checks, every change explained.
- Measure, do not guess. An estimate is labelled an estimate. Never ask Max to pick a
  coefficient: choose from measurements, describe the effect in sailing words, and let him sail it.
- Look the real thing up in the videos first, and check video frames yourself.
- A visual result is judged next to real frames before it is shown, by someone who did not build
  it; what Max sees on his own screen is the last word.
- Feel changes: edit, hand over a play folder, let Max sail. Play folders live in
  `C:/Users/Max de Dikke/source`, every launcher with the push gauge, the body on the mouse and
  the gamepad on. Do not ask for Max's GPS or Strava tracks.
- Nothing is deleted outside `source`, and no data inside it without asking. Branches, documents
  and play folders are kept.
- Every AI board runs the same physics as the player (architecture rule 7).

## 2. Where things are (for a session that starts at zero)

**The code.** GitHub `michielinwarmte/WindsurfingMMZB`. This plan and all the tools it names are
on the branch **`graphics/overhaul-18dec`** (pushed, **not merged into `main`**; `main` is
`c573829`). The game on that branch is commit `0906d09`; its physics is identical to `main`'s.
**The stance work's own branch is `stance/candidate`**, made from that head on 19 December:
**this plan and `PROGRESS.md` are kept up to date there, and only there**; every package's branch
starts from it and is merged back into it when its review passes.

**On Max's PC** (Windows 11, user folder `Max de Dikke`; this is the PC with Blender):

| What | Where |
|---|---|
| **The stance work's home** (a git worktree on `stance/candidate`): start every chat here | `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig` |
| The overhaul's folder (on `graphics/overhaul-18dec`; holds the real frames, the videos and the old reviews' sheets under folders git ignores; read only for this plan) | `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` |
| Three more worktrees, free for a package's own branch | `...-graphics-sail`, `...-graphics-figure`, `...-graphics-body` |
| The build Max played last (round 3) | `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics-r3` (launcher 7 is the "rig held steadier" candidate) |
| Godot 4.7.2 | `C:/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe` |
| Blender 4.5 | `C:/Program Files/Blender Foundation/Blender 4.5/blender.exe` |
| ffmpeg (not on the path) | `%LOCALAPPDATA%/Programs/ffmpeg/ffmpeg-9.1-essentials_build/bin` |
| Real frames of the stance (not in git) | the lead's folder, `.sim_output/stance_ref/` |
| The videos (not in git) | the lead's folder, `.sim_output/videos/` (01, 02, 03, 04, 05, 08, 14); video 07 in `C:/Users/Max de Dikke/source/WindsurfingMMZB-videos` |

On Max's second PC (user `maxba`) there is no Blender and none of the folders above: package V1
needs the first PC, and the videos would have to be fetched again by the steps in
`Documentation/reports/video/INDEX.md`.

**Things this PC does that cost the overhaul time** (obey them):

- The Bash shell forgets the folder and the variables after every call. Every call starts with
  `cd "<folder>" && export GODOT="<path above>" BLENDER="<path above>" && ...`.
- The `python` on the path belongs to another project (`source/AppleTvMirror/.venv`). **Never run
  a plain `pip install`.** If a package is needed, `pip install --target <a folder of this job>`.
- Never put Markdown backticks inside a double-quoted shell string: the shell runs them. Write
  text with the Edit tool or a script file.
- C: was nearly full through the overhaul (3 to 8 GB); Max freed space on 19 December (53 GB
  free). The Windows search indexer takes several GB in bursts and gives them back minutes
  later. Still check `df -h /c` before a build; under 4 GB make no play folder and say so.
- One Godot at a time per folder. Long runs at about 80 % CPU at most. `tools/screenshot.sh`
  opens a window for seconds: expected.

**The tools that exist** (all on the branch; each script's header lists its options):

| Tool | What it gives |
|---|---|
| `Game/dev/yaw_budget.gd` (headless) | The turning balance of the whole windsurfer term by term, the rake, the lean, the sail centre's place against the fin. Takes `--wind=`, `--twa=`, `--gear_board=`, `--gear_sail=`, `--sail.<field>=`, `--sailor.<field>=` |
| `Game/dev/figure_stance.gd` (headless; `--pilot=player`) | Rake, lean, the boom's height at the hands, speed, per wind, on the autopilot or the player's controller |
| `tools/graphics/stance_probe.gd` | The sailor's joints as drawn: hands against the eyes, hips, trunk, elbows, knees, in space **and as seen in the side picture**; `--controller=player`, `--manoeuvre=`, `--gusts=1`, `--seat=search\|anchored`, `--sail.<field>=` |
| `Game/dev/figure_view.gd` (a window) | Pictures of the sailor from fixed cameras; the same options |
| `Game/dev/run_matrix.gd`, `tools/matrix.sh`, `tools/lake_matrix.sh` | Every manoeuvre at 12, 18 and 24 kt, open water and lake; CSVs |
| `tools/push_check.sh` | The player's controller sailed headless in gusts: speed made good, falls |
| `python tools/video/reality_check.py` | The game against what the videos measured (rake, lean, wet length, heel, speed); cases in `tools/video/reality_cases.json` |
| `tools/graphics/clash_probe.gd` | Body parts inside the sail, mast or boom |
| `tools/fleet_measure.sh`, `tools/release.sh build` | Frame rate by fleet size; the release build |
| `python -I tools/usage_probe.py` | The account's usage: 5-hour window, week (section 8) |

**Read these, in this order, before the first package** (about half an hour):

1. `CLAUDE.md` (the repo's root).
2. This plan.
3. `Documentation/reports/graphics_overhaul/research/rig_rake_study.md` (why the rig stands
   upright; 248 lines) and `rig_rake_for_the_team.md` (the facts before it).
4. `Documentation/reports/graphics_overhaul/research/stance_from_videos.md` (the real stance,
   measured).
5. `Documentation/reports/graphics_overhaul/PROGRESS.md`, only the first bullet of "State" and
   the bullets "F5 reported" and "F4 reported".
6. `Documentation/reports/graphics_overhaul/notes_r2_figure.md` (the four attempts at the seat).

## 3. What is known

### 3.1 The real stance (from the videos; `research/stance_from_videos.md`)

**Superseded where it says so (19 December, P0 joined):** the targets every package is judged on
are the table "The targets" at the top of [videos_stance.md](videos_stance.md) (14 frames from 5
videos, pooled, checked by R-pic), compared **at each video's own camera angle** (video 08 about
40, video 05 about 55 degrees off square toward the bow; `tools/stance/scoreboard.py` does it),
never in a picture square to the board. Rule 10 is measured along the trunk (PROGRESS.md,
Decisions). The table below is kept for its history.

| Quantity | Real, on a planing reach |
|---|---|
| Rig rake back from upright | 31 degrees, +-5 (on the luff's chord, head to foot) |
| Rig lean to windward | 24 degrees (23 to 29) |
| Boom above the deck at the hands | about 0.94 m (derived from the stance: 0.71 to 1.19) |
| Hands | between chin and nose; never above the eyes |
| Hips | 0.2 to 0.43 of a leg's length above the ankles, 0.9 to 0.96 out |
| Trunk from upright | 20 to 27 degrees lightly powered; 5 to 15 fully powered |
| Hip angle | 112 to 125 lightly powered; 100 to 110 fully powered |
| Knees | front 154 to 173, back 130 to 155 |
| Elbows | front 145 to 169, back 114 to 150 |
| Harness loop below the boom | 0.3 to 0.45 m |
| Wet length of the board | 0.5 to 0.7 m |
| Body's up and down against the board's (video 07) | 0.71 |

**A first new reading on the frames themselves (19 December, [videos_stance.md](videos_stance.md):
7 usable frames from videos 05, 07 and 08, each with its marks drawn and checked; half of P0's
step 7):** the boom at the hands 0.46 to 0.51 of the sailor's height, which is 0.80 to 0.89 m for
1.75 m (lower than the 0.94 m above); the line from the ankles to the middle of the trunk 61 to
74 degrees from square to the deck (he hangs far flatter than the game draws anyone); the hips
0.96 to 0.98 of a leg out; the front elbow 156 to 175; the trunk more upright than the table
above says (0 to 14 degrees). **And one thing that changes a rule:** measured straight up from
the deck, the hands of a sailor hung that far out are level with his eyes or 6 to 11 cm above
them; "between chin and nose" is true along his own body. The lean (17 degrees, one frame) and
the hips' height on video 08 are not to be trusted yet. The second pass of step 7 finishes this.

### 3.2 The game today (measured 19 December 2026, default gear, beam reach, flat water)

| | AI boards (autopilot) | Max's own board (beginner steering, hands off) | Real |
|---|---|---|---|
| Rake | 17.6 degrees (18 kt), 16.6 (24 kt) | 10.6, 9.5 | 31 |
| Lean | 21.6, 22.0 | 9.7, 9.9 | 24 |
| Boom at the hands | 1.16 m, 1.19 m | 1.38 m, 1.40 m | 0.94 |
| Speed | 23.2 kn, 27.0 kn | 22.0 kn, 24.4 kn | |
| Elbows as drawn | 101 to 112 | 55 to 79 | 145 to 169 |
| Hands against the eyes | at eye level | just under the eyes | chin to nose |
| The drawn hips against the physics' body point | 0.09 to 0.18 m inboard | 0.27 to 0.34 m inboard and 0.25 m higher | |

On Max's board at 18 kt, in the board's axes: the physics' body point 0.98 m outboard and 0.57 m
up; the hands 0.33 to 0.44 m out and 1.39 to 1.45 m up; the eyes of the drawn sailor 1.50 m up.

### 3.3 Why (each with where it lives; line numbers are "about")

1. **The player's steering stands the rig up.** The beginner's helm is `Helm.steer`
   (`Game/windsurfer/player_controller.gd` about line 1160): it tilts the rig to leeward by as
   much as it rakes it. Measured: 24.5 degrees of body hang minus 10.8 of tilt = 13.7 of lean.
   The autopilot uses `Helm.hold_rake_first` (`Game/sim/helm.gd` about 41 to 48): the rake takes
   the helm first and the lean stays the body's. A trial of 25 November 2026 with rake-first for
   the player gave lean 24 to 25 and rake 19 to 20 on a 117 l board with a 7.4 sail, but on 97 l
   with 5.7 the wet length grew and the speed fell 1.4 kn; a patch
   (`Documentation/reports/sail_strips/proposals/head_up_by_rake.patch`) cut falls in tacks from
   7 to 1 of 27. Backlog E07.S12 T8.
2. **The sail's pull acts too far back, so little rake balances the board.** On a straight
   course the sail's centre of effort must sit over the fin (proven: within 0.13 m in eleven
   runs). The game's sail puts it 0.71 m behind the mast (`ce_boom_fraction` 0.35, old code with
   no measurement); the game's pressure-based strip sail (`SailConfig.strip_sail`,
   `Game/sim/config/sail_config.gd` about 232, off) puts it 0.3 to 0.35 m behind. With the strip
   sail on and `max_rake_deg` 40 (it is 25, `sail_config.gd` about 75) the autopilot rakes 26 to
   32 degrees and the hands come 0.13 to 0.18 m lower, but the board is 8 to 15 % slower at 18
   to 24 kt and 30 % at 12 kt (mostly that sail's own drag), 50 of 1427 tests fail with it as
   default, and **the sailor then stands taller, not lower** (in open water the board sailed
   16.5 kn instead of 23.2 and the physics hung the body out less, share 0.62 against 0.89).
   Moving `ce_boom_fraction` alone rakes the rig but the rider cannot hold it (the hands at
   0.70 m are then far behind the pull's line).
3. **The mast foot stands 0.07 m behind the real track's middle** on every board (it is the
   board's middle plus 0.125 m, `Game/config/sail_default.tres` about line 11; the boards'
   own `mast_track_*_from_tail_m` are not used). Moving it: +2.6 degrees of rake, +1.5 % speed.
4. **Nothing ties the rig to the body.** The lean is a formula
   (`Game/sim/windsurfer_sim.gd` about 1406 to 1425): the body's lean share times
   `max_rig_lean_deg` (25, `Game/sim/config/sailor_config.gd` about 602) plus the arms' tilt
   (`rig_tilt_range_deg` 30, about 652), capped at `max_total_rig_lean_deg` 45. The arms may
   tilt the rig further from the body than arms reach. A harness-line rule exists
   (`harness_line_m`, `sailor_config.gd` about 372, used at `windsurfer_sim.gd` about 1418 to
   1422 and 1468 to 1473) and is off: with a short line the board bore away past what the rake
   could steer (the spec's PH28 entry, "Step 16").
5. **The hang is short of real.** The lean share settles at 0.88, the stop is 25 degrees where
   real racers show 24 to 29, and the push dial's extra lean is zero at its default.
6. **The boom's height is a setting**: `boom_height_m` 1.5 on the default sail, 1.4 on
   `sail_6_5.tres`, measured along the mast; the hands 0.7 m along the boom
   (`Game/config/sailor_default.tres` about line 36); the sailor 1.75 m and 85 kg.
7. **The rig is welded to the deck in pitch** (`rig_pitch_with_deck` 1, `sailor_config.gd`
   about 630), so it nods with the board over every wave; Max's candidate of 14 December is 0.25.
   And the body follows the board's up and down 0.90 to 1.13 where video 07 shows 0.71.

### 3.4 What the picture tried, and what exists switched off

Four measured attempts in round 2 (`notes_r2_figure.md`): a seat worked out from the boom with a
hard "hands never above the eyes" limit; the same on the raked rig; a seat anchored to the
physics' body point; and the head held upright (the only one that is on). The hand geometry:
on the AI boards' rig a straight body can lean about 35 degrees before the hands pass the eyes,
which gives elbows near 108 degrees: today's pose is the best the picture can do there. The seat
trials are in `Game/windsurfer/figure_skeleton.gd` behind switches that are off, with 7 of the
figure's tests failing when the hard limit is on (the pose then sits at the limit and cancels
every sink the physics asks for).

The arms: in round 3 the wetsuit got thickness and the build more muscle (upper arm 31 to 35 cm
round at rest), and the picture hardly changed, because **with the arms raised to the boom the
upper arm is pinched at the shoulder into a thin band**: the collarbones ride on the chest and do
not lift with the arm (`Game/windsurfer/skinned_sailor.gd` about line 511), and the skin's
weights round the armhole collapse.

Weight: small springs for the mast's top, the head and the leech are in (`rig_flex.gd`,
`weigh()`); at their real size they cannot be seen. **The body's follow-through was not built.**

### 3.5 Max's hypothesis: "the game will be faster when the character uses its weight"

What the measurements say so far, on the same board and wind (section 3.2): the AI boards, whose
rig leans with the body, sail 23.2 kn at 18 kt and 27.0 kn at 24 kt; Max's board, whose rig is
held upright by the beginner's steering, 22.0 and 24.4 kn. That is 5 to 10 % in favour of the
leaned rig, but the two also sheet and trim differently, so it is a hint, not a proof. The mast
foot moved forward gave +1.5 %. The strip sail cost 8 to 15 %. So: **likely faster from the
steering and the linked body, likely slower from the strip sail's drag, unknown in sum.** Every
package reports speed on the same table (P0) so the answer builds up by measurement.

## 4. What a real stance is made of, and the order of attack

A hooked-in sailor and his rig are one linked body:

- The feet are in the straps on the windward rail.
- The hips hang on the harness line, which has a fixed length; the arms only guide, nearly
  straight.
- The line and the hands hold the boom, so the boom is one arm's length from the shoulders.
- The rig turns about the mast foot. The sailor's weight on the line holds it against the wind:
  the further he hangs out, the further the rig leans to windward, over him.
- The rake is steering: it carries the sail's centre over the fin.

So in real life the rig's lean, the boom's place and the body's hang are **not three settings but
one balance**, and the hands cannot be anywhere the arms do not reach. For the picture to be
drawable as a real stance, the physics must deliver, on the AI boards and on Max's board:

| The physics must give | Today (AI / Max's board) | Aim |
|---|---|---|
| The "arm gap": the distance from the shoulders (the body at the physics' own point) to the hands, minus an arm's reach (0.62 m for 1.75 m) | about 0 / about +0.5 m | 0 or less, always |
| Boom above the deck at the hands | 1.16 / 1.38 m | 0.90 to 1.05 m |
| Lean to windward | 22 / 10 degrees | 24, +-4 |
| Rake | 18 / 11 degrees | 31, +-5 |
| The body's hang (the line from the feet to the body point, from upright) | to be measured in P0 | to be set from the videos in P0 |

The order goes from the cheapest and safest lever to the deepest:

1. **Measure everything on one table** (P0).
2. **The player's rig leans with his body** (P1, steering): the largest gap is on Max's own board
   and its cause is a few lines of steering.
3. **Room to rake** (P2): the mast foot on the board's own track and a rake stop that is not in
   the way. Small, separate, measured gains.
4. **Rig and sailor as one linked body** (P3): arm's reach and the harness line in the physics.
5. **Where the sail's pull acts** (P4): the rake to the videos, without the strip sail's drag if
   that can be had. Its real numbers come from the videos (section 13).
6. **The hang, and the rig held steadier** (P5).
7. **The whole candidate, tested against everything, and Max's decision** (P6).

The picture runs beside it: the shoulder first (V1, needs no physics), then the seat that draws
the body where the physics has it (V2), the body's weight (V3), and the final look (V4).

## 5. The rules of the work

Physics and steering:

1. **A switch, off by default.** With every switch of this plan off, the game sails bit for bit
   as `0906d09`: a new test holds that against numbers recorded at `0906d09` in P0 (the old test
   of that kind, `test_left_in_the_middle_the_board_sails_exactly_as_before`, is the suite's one
   known red and is not the model). **All switches live in one place** that every board reads,
   the player's and the AI boards' (P0, step 2).
2. **A branch per package**, named `physics/stance-<package>` or `graphics/stance-<package>`,
   from the head of `graphics/overhaul-18dec`; a package that passes its review is merged into
   the integration branch `stance/candidate` (made in P0 from that head). Nothing to `main`.
3. **`Documentation/PHYSICS_SPEC.md` is updated in the same commit as any change under
   `Game/sim/`**, and `tools/test.sh validation` is run; a red that was green is a finding.
4. **A source for every number**: a video measurement, Max's kit, a maker's data, a paper, a
   run of this plan with its command. A guess is written "estimate" and gets a task to replace it.
5. **Before and after on the scoreboard (P0)**, at 12, 18 and 24 kt, on the autopilot and the
   player's controller, on three gear sets (the default; 117 l with 7.4; 97 l with 5.7). And one
   **hold-out** the builder did not tune on (another gear set, the lake's thin air, or waves),
   run only by the reviewer.
6. **Both sailors count**: the AI boards steer by the autopilot, Max by the player's controller.
   A gain on one that harms the other is a finding, not a pass.
   **Corrected 19 December 2026 (P0's R-phys review):** the race fleet's AI boards do *not* steer
   by the autopilot: they steer through `PlayerController` with `AiHands`, so through the same
   `Helm.steer` as Max's board (`Game/race/race_runner.gd` about lines 7 and 245;
   `player_controller.gd` about 636 and 1164). The autopilot (`use_autopilot`) is a third
   steering. So **three** sailors count: the player's controller, the fleet's (`AiHands`), and
   the autopilot; the scoreboard has a row for each, and "the AI boards" in sections 3.2 and 4
   means the autopilot's rows until the fleet's are measured.
7. **No AI training** in this plan. If a candidate changes how the fleet races, that is measured
   (P6) and reported; retraining follows `Documentation/AI_TRAINING_METHOD.md`, later, on Max's
   word.
8. **The videos are the judge, and the work does not wait for a play-test.** Every package that
   changes the stance ends with its numbers next to the videos' numbers (section 3.1, re-measured
   in P0) and its pictures next to the videos' own frames, from the side, from ahead and at the
   player's camera, on the AI boards and on the player's board. Then its reviewer, then the next
   package. Max may sail any candidate when he likes; nobody waits for him.
   **The only things that do wait for Max's word:** making a switch on by default; changing a
   number in `Game/config/` that is on without a switch; anything in `Game/race/` or `Game/net/`;
   anything to `main`. None of the packages needs one of these before P6.

Picture:

9. **The picture draws the physics' body.** Drawn later is allowed (a move the physics makes in
   one tick may take its real time on screen); drawn elsewhere is not.
10. **The hands stay between chin and nose as the sailor sees them** (along his own body: the
    arms about square to the trunk, never reaching up past his head), at any wind, on either
    tack, on either controller. Tested, not only looked at. The overhaul measured this limit as
    a height above the deck ("hands never above the eyes"), and the first reading of the frames
    shows that is too strict for a sailor who hangs far out (section 3.1's note). P0 step 7's
    second pass settles the measure, and the stance probe then prints it both ways; until then
    use both and say which one a result fails.
11. **One ruler.** Builder and reviewer use `tools/graphics/stance_probe.gd`, and judge the
    videos' targets on its side-picture numbers (the videos were measured in the picture).
12. **Look before you commit**: open every picture of a pose you hand over.
13. **Weight is a bend, not a place** (the shake of a spring may move the trunk, the head, the
    elbows, the mast's top; not the feet, the hips' anchor or the hands' grip).

The way of working (it is what keeps a Pro plan's windows from being wasted):

14. **One lead, one agent at a time.** The lead's chat does not build: it starts a builder agent
    for a package, then a reviewer agent, and keeps its own context for briefs, reports and
    decisions (section 10). An agent reads only the files its package names. If the lead's chat
    is ever closed, a new one starts from section 14's prompt and the state block of `PROGRESS.md`.
15. **Every numbered step of a package ends in a commit and a push.** A package that does not
    fit the window stops at a step's end and continues in the next window.
16. **The state block** at the top of `PROGRESS.md` is updated after every step: what is done,
    what is next, the last usage numbers, anything running.
17. **No step is "done" on the builder's word.** It is done when its numbers are in
    `PROGRESS.md` and its reviewer's verdict is written under them.

## 6. The packages

Sizes: **S** is about a quarter of an hour of building, **M** half an hour to three quarters,
**L** an hour to an hour and a half (section 8 turns these into usage). A "Decide" line is the
plan's own rule for a fork: the session takes it, writes down why, and goes on. Only P6 ends in
a decision that is Max's.

### P0 The scoreboard and the baseline (M to L; no change to how the game sails)

*Why:* every later package is judged on one table, taken the same way, against the videos.

1. In the home folder (`-graphics-rig`, branch `stance/candidate`): `tools/check.sh` and
   `tools/test_parallel.sh unit --jobs=8` once: 1519 of 1520 pass (the known red is
   `test_left_in_the_middle_the_board_sails_exactly_as_before`).
2. **The switches' home.** Today a switch cannot reach every board: the player's controller is a
   plain class with no config (`Game/windsurfer/player_controller.gd`), `--controller.<field>=`
   works only in `run_matrix.gd` and `run_push.gd`, and the game applies `--sail.`/`--sailor.`
   overrides to the player's board only (`Game/main.gd` about lines 956 to 959;
   `Game/dev/physics_overrides.gd` knows the groups sim, sail, fin and sailor). So make one
   resource, `StanceCandidate` (a config class beside the others in `Game/sim/config/`, a
   `.tres` in `Game/config/`, every field off or neutral), that **every** board's simulation and
   the player's controller read when they are made, and one override group `--stance.<field>=`
   that sets it for all boards, in the dev tools and in the game. No file under `Game/race/` or
   `Game/net/` is touched: if that turns out to be needed, it is one of rule 8's waits. A test:
   with the resource at its defaults nothing differs from `0906d09` (record the numbers of six
   short runs at `0906d09` first: 12, 18 and 24 kt, both controllers).
3. **The tools get what they lack**: `Game/dev/figure_stance.gd` and
   `tools/graphics/stance_probe.gd` take `--gear_board=` and `--gear_sail=` and the physics
   overrides (as `Game/dev/yaw_budget.gd` does) and `--stance.<field>=`.
4. **The arm gap, defined once** (in the scoreboard's code and in `baseline.md`): the shoulders'
   middle sits on the line from the feet's middle through the physics' body point, at the
   shoulder's distance for the sailor's height (from an anatomy table, named); the hands' middle
   is `hand_grip_m` along the boom at `boom_height_m`; the gap is their distance minus an arm's
   reach. Check: on the player's board at 18 kt it must give round 2's numbers (shoulders about
   1.1 m from the hands; reach 0.62 m).
5. Write `tools/stance/scoreboard.py` (plain Python, no installs): it runs the three tools for
   the cases of rule 5 and writes one CSV and one Markdown table: rake, lean, the boom at the
   hands, the body point (out, up), the body's hang angle, the arm gap, the lean share, speed,
   wet length, heel; from the probe: hands against the eyes, elbows, hips, trunk (side-picture
   numbers); `--switches="<overrides>"` makes the same table with a candidate on. One more row
   set from `tools/push_check.sh` (falls and speed made good in gusts, 18 and 24 kt). The three
   gear sets, by the ids the rake study used: the default sail (8.0) on the default board (its
   117 l); `nielstrots_slalom_7_4` on `pj_new_sealand_slalom_117`; `gg_sails_slalom_5_7` on
   `pj_new_sealand_slalom_97`.
6. Run it with nothing on: **the baseline**, committed as `baseline.md`. Its 18 kt rows must
   agree with section 3.2.
7. **The videos' numbers, measured again on the frames themselves** (Max: "use the videos to
   verify and know how to stance"). On at least twelve frames from at least four videos (the
   frames of `stance_from_videos.md`, and more from the table "Where to look" in
   `Documentation/reports/video/INDEX.md`), lightly and fully powered, with the joints marked on
   the frame (`tools/video/sailor_forces.py --overlays` does this by eye; the body tracker
   `tools/video/pose_track.py` helps on clear frames): the rake and the lean (and from which
   view each can be read), the boom's height at the hands as a share of the sailor's height, the
   body's hang (the line from the ankles to the middle of the trunk), the hips, the trunk, the
   elbows, the knees, the hands against the eyes, the harness loop's depth, where the lines sit
   on the boom as a share of its length, where the mast foot stands against the front straps.
   The overlays are saved as JPG sheets; the table replaces section 3.1 where it differs, with
   the frames' names as its source. These are the targets of every later package.
   **A first pass exists** ([videos_stance.md](videos_stance.md), 19 December: 7 usable frames
   from videos 05, 07 and 08, its script in `.sim_output/stance/measure.py` and its overlays in
   `.sim_output/stance/video_overlays/` of the home folder). **The second pass:** the frames
   that page lists, at least five more usable ones, a fourth video, two more from ahead or
   astern for the lean, the hips of video 08 marked again, where the lines sit on the boom, where
   the mast foot stands against the straps, and the measure for rule 10.
8. The usage calibration of section 8 (on the account that will do the work).

*Done when:* the baseline table and the videos' table are in git, each reproducible; the
baseline's 18 kt numbers agree with section 3.2 within 0.5 degrees and 2 cm (or the difference
is explained); the "all off is `0906d09`" test passes.
*Review:* R-phys re-runs two rows and reads step 2's code; R-pic checks six of step 7's overlays
against its own reading of the same frames.

### V1 The shoulder (M to L; picture only; needs the PC with Blender)

*Why:* Max: "the arms are way too thin". The girth is right at rest and lost in the raised pose.

1. Measure first: write `tools/stance/arm_girth.py` for Blender (no window, saves nothing): pose
   the built sailor with the game's own bone turns for a reach at 18 kt (dump them from Godot
   with a small script beside `stance_probe.gd`: the global pose of the collarbone, the upper
   arm, its twist bone, the forearm, its twist bone and the hand, both sides, the autopilot and
   the player's board) and cut the arm at five places between shoulder and elbow and three
   between elbow and wrist. A table: rest against posed, in centimetres round. Find where the
   thickness goes (expected: the first third of the upper arm).
2. Mend the cause, in this order, measuring after each: (a) the collarbone lifts and swings with
   the arm (a share of the upper arm's swing, from anatomy: about a third of the lift above
   30 degrees; `skinned_sailor.gd` about line 511); (b) the skin's weights round the shoulder
   and the armhole in `tools/blender/build_sailor.py` (smoother, the deltoid shared between
   collarbone, chest and upper arm); (c) a corrective share of the upper arm's twist bone.
   Bone names, rest pose and lengths do not change (the probes depend on them).
3. The vest and the lycra at the armhole follow: no sleeve through the vest, no gap.
4. Pictures: close, from ahead, from the side and from windward, at 18 kt, the autopilot and
   the player's board, before and after, next to `full_v08_t3.0.png` and `full_v07_t3.0.png`;
   and the twelve sailors' variety sheet.

*Done when:* posed against rest, no cut between shoulder and wrist loses more than 10 % of its
girth; in the close picture the upper arm is 0.75 to 0.95 of the face's width and the forearm
0.5 to 0.65; `test_sailor_model`, `test_skinned_sailor`, the figure and sailor tests and
`tools/check.sh` pass; the builder has opened every picture.
*Review:* R-pic.

### P1 The player's rig leans with his body (M to L; steering; switch off by default)

*Why:* cause 1. It is the largest gap, it is on Max's own board, and a trial exists.

1. The switch `StanceCandidate.player_rake_first`. Off: bit for bit as today (the test of P0).
   On: the beginner's steering rakes first, as the autopilot does. This is more than one line:
   `Helm.hold_rake_first` (`Game/sim/helm.gd` about line 41) takes a slow part (`head_up`) and a
   quick part (`correction`), and the player's loop today makes one number (`helm_right`,
   `player_controller.gd` about line 1144) that `Helm.steer` turns into rake and tilt together
   (about line 1160). So split the player's helm into the slow trim and the quick correction the
   way the autopilot does (`Game/sim/autopilot.gd` about 229 to 255). Start from
   `Documentation/reports/sail_strips/proposals/head_up_by_rake.patch` and the notes of
   25 November (`Documentation/reports/video/PROGRESS.md` about lines 118 to 129).
2. The scoreboard with it on, all cases. Expected (to verify, not to assume): on the player's
   board the lean about 22 to 25, the rake 17 to 20, the boom about 1.16 m, the arm gap near 0,
   the speed up toward the AI boards'.
3. What the old trial warned of: on the 97 l board with the 5.7 sail the wet length and the
   speed; run that case flat and in waves, and say what happens and why (the yaw budget shows
   which term moved).
4. Handling, with it on and off: `tools/matrix.sh` (tack, gybe, run, irons; it sails the
   player's controller) and `tools/push_check.sh` at 18 and 24 kt: completed manoeuvres, falls,
   time to turn. The beginner must still "just go": hands off, the board holds its course at
   every wind of the scoreboard.
5. **Against the videos:** the player's board with the switch on, from the side, from ahead and
   at the player's camera, at 18 and 24 kt, next to the videos' frames, and its probe numbers
   next to P0's videos' table.
6. A candidate launcher in a new play folder (the pattern of
   `WindsurfingMMZB-play-19dec2026-graphics-r3`): `--stance.player_rake_first=1`. Check that the
   switch really is on in the game (by its numbers in the log) before handing over.

*Done when:* the table, the handling numbers and the sheet are in `PROGRESS.md`; with the switch
on, on the player's board at 18 and 24 kt on all three gear sets: lean 20 or more, arm gap
0.1 m or less, speed not lower than off; no manoeuvre of the matrix that completed with it off
fails with it on; the validation suite as green as before with it off.
*Decide, do not wait:* if a gear set loses speed or a manoeuvre fails with it on, find the term,
try the mix of the two helms that keeps the lean (a share of rake-first, set from the runs), and
go on with the best of them; the launcher is there for Max when he likes.
*Review:* R-phys.

### V2 The seat that draws the physics' body (M; picture; after P1, again after P5)

*Why:* once rig and body can be joined, the picture should stop inventing a seat.

1. With P1's switch on, run the probe on both controllers. Then make the seat rule simple: the
   hips at the physics' body point (as near as the legs allow), the legs to the straps, the
   hands on the boom, the trunk taking what is left, the limit of rule 10. The trial
   `--seat=anchored` of round 2 is the starting code; the hand-tuned table goes.
2. The 7 tests that failed under the hard limit in round 2: with the boom lower they should pass
   again, because the pose no longer sits at the limit. Those that still fail are examined one
   by one; none is deleted.
3. Sheets: the side, ahead, windward and player's-camera pictures at 12, 18 and 24 kt, both
   tacks, both controllers, next to the real frames; the probe's table against section 3.1.
4. Today's physics must still draw sanely: with every switch off, no row worse than round 1's
   passed pose (`.screenshots/review/sailor_m3_r1/REVIEW.md` in the lead's folder has its table).

*Done when (after P1):* on both controllers at 18 and 24 kt: hands at or under the eyes; front
elbow 130 or more; the drawn hips within 0.15 m of the physics' body point; the trunk at 24 kt
more upright than at 18 kt. *Done when (after P5, the second pass):* the side-picture numbers
inside the ranges of section 3.1 for hands, hips, trunk, hip angle, knees and elbows, or each
miss named with its cause.
*Review:* R-pic, both passes.

### P2 Room to rake: the mast foot on the board's own track, and the rake's stop (S to M)

*Why:* causes 3 and 2 in part. Small, separate, already measured once.

1. A switch: the mast foot's place comes from the board's own track
   (`mast_track_*_from_tail_m`, the middle) instead of the board's middle plus 0.125 m.
   Scoreboard: expected +2 to 3 degrees of rake and about +1.5 % speed (the rake study's run).
2. The rake's stop: with P1 on, does any case of the scoreboard or the matrix sit at the
   25 degree stop? If so, a second switch raises it for those sails (to the value P4 needs, at
   most 40), and the cases are run again. If none does, write that down and change nothing.
3. Where racers set the mast foot in the track: from the videos' side frames (P0, step 7) and
   makers' guides; the middle unless they show otherwise (Max's own number if he has given one).

*Done when:* the two switches exist, are off, and their before and after rows are in
`PROGRESS.md`. *Review:* R-phys.

### P3 Rig and sailor as one linked body (L; physics; the heart of the plan)

*Why:* cause 4. Without it the body and the boom can still drift apart in gusts, in the push
dial's range and on other gear.

1. Read the lean's formula and the harness-line rule (section 3.3, cause 4) and the spec's
   "Step 16". Write in `PROGRESS.md`, in plain words, what each term stands for in a real body.
2. **The reach.** A switch: the rig may not stand further from the body than the arms reach.
   The sim gets the three points it needs from what it already has: the feet (the straps), the
   body point, and from them the shoulders (on the line from the feet through the body point,
   at the shoulder's distance for the sailor's height; anatomy tables, named in the spec). The
   arms' tilt of the rig is limited so that shoulder to hand is at most an arm's reach (0.36 of
   the body's height, to be checked against an anatomy source). Scoreboard and matrix.
3. **The line.** With P1 and P2 on, turn the harness-line rule on at the videos' loop depth
   (0.3 to 0.45 m, from the videos; P0's table) and find out whether
   the board still bears away as in "Step 16". The yaw budget says which term does it: the sail's
   forward pull acting further to windward bears the board away, and only rake can answer it,
   so the rule could only work once the rake has room (P2). Report what happens now.
4. If the line rule holds a course: the rig's lean then follows from the body's hang instead of
   a share times 25 degrees. Compare the two on the scoreboard; keep both behind the switch.
   If it does not: say exactly which force is unanswered and stop at step 2's reach limit.

*Done when:* with the switches on, the arm gap is 0 or less in every scoreboard case and through
a gusty 24 kt reach on both controllers; hands off, the board holds its course; the spec has the
new section; the validation suite is as green as before with the switches off.
*Decide, do not wait:* if step 2 changes the speed by more than 3 % either way, find the term in
the budgets that does it, write it down, and go on. The pictures of step 2 and step 4 go next to
the videos' frames. *Review:* R-phys with a hold-out.

### P4 Where the sail's pull acts: the rake to the videos (L; physics)

*Why:* cause 2. This is what lowers the boom to the videos' 0.94 m.

1. **Real numbers first.** A real sailor hangs his harness lines where the sail's pull crosses
   the boom, so the lines' place measures the pull's place. From the videos' frames (P0, step 7),
   from makers' rigging guides, and from Max's kit if he has given numbers: the lines' middle as
   a share of the boom's length, the boom's height, the mast foot's place. Write the table with sources into
   the spec. Compare with the game's 0.35 of the boom and the strip sail's place.
2. Decide the lever from those numbers, in this order of preference:
   (a) **geometry only**: today's sail forces, with the centre of effort and the hands (and the
   harness line's point) moved together to the measured place, so the rider's hold stays
   balanced; (b) the strip sail's geometry with today's force table; (c) the strip sail as it
   is. Try (a) by command-line overrides before writing any code
   (`--sail.ce_boom_fraction=`, the hands' place in the sailor's config, `--sail.max_rake_deg=`).
3. Build the chosen lever as a switch. Scoreboard, matrix, push check. Expected for a good
   lever: rake 26 to 36, lean kept at 20 or more, the boom at the hands 0.95 to 1.05 m, the wet
   length not longer than before (the videos' 0.5 to 0.7 m needs the body's fore-and-aft place,
   which earlier work found is not the rig's doing: `Documentation/reports/video/PROGRESS.md`
   about lines 125 to 132; report it, do not chase it here), speed within 3 % of P3's.
4. `python tools/video/reality_check.py`: the strict rows for rake and lean; and the candidate's
   pictures next to the videos' frames on both controllers.

*Done when:* those numbers are met on the autopilot and the player's controller at 18 and 24 kt
on all three gear sets, or the plan's own limit is reached and written down: which number
cannot be had without which cost.
*Decide, do not wait:* if every lever costs more than 5 % of speed, take the lever that gives
the videos' stance for the least speed, keep the others as switches with their numbers and a
launcher each, and go on; Max chooses among them at P6. *Review:* R-phys with a hold-out.

### P5 The hang, and the rig held steadier (M; physics)

*Why:* causes 5 and 7, and Max's "mass inertia as a whole".

1. The hang: why does the lean share settle at 0.88? Find the term. With the linked body of P3
   the hang should follow from the sail's pull and the sailor's weight; compare the body's hang
   angle with P0's target from the videos, lightly and fully powered. If a stop is in the way
   (`max_rig_lean_deg` 25 against the videos' 24 to 29), raise it behind the switch, with the
   frames as its source.
2. The rig in pitch: Max's candidate of 14 December (`rig_pitch_with_deck` 0.25 with the
   nose-down share 1; its history is in `Documentation/reports/science/FOR_MAX.md`,
   `PROGRESS_OTHER_PC.md` and `data/realism_on/rig025nd/` there, and in the spec: falls gone,
   whole races within chance, lake starts later, 18 kt beats a little slower). Put it on
   the scoreboard with P1 to P4 on: does the stance hold, do the falls stay gone?
3. The body's up and down against the board's: 0.90 to 1.13 in the game, 0.71 in video 07.
   Find what sets it (`knee_bend_m`, `windsurfer_sim.gd` about line 170, and the legs' spring);
   bring it toward 0.71 behind the switch if one number does it; otherwise write what would.

*Done when:* the hang angle is within 5 degrees of P0's target on both controllers; the rig's
weld has its rows on the scoreboard; the body's share is measured before and after.
*Review:* R-phys.

### V3 The body's weight (M; picture; after P3, better after P5)

*Why:* Max: "mass inertia as a whole"; "the body's follow-through was not built".

1. What the real body does over chop and on a landing: from video 07 (legs 1.6 to 3.0 cm, body
   0.71 of the board), video 14 at 53.0 s and video 05 at 1.5 s (the board leaves the water, the
   legs take it), and two more moments from the table "Where to look" in
   `Documentation/reports/video/INDEX.md`: sequences at 0.05 s steps, with how far and how long
   the head, the shoulders and the hips travel and settle. These are the targets; write them down.
2. Build it in `Game/windsurfer/figure_body_cues.gd`: from the sailor's own vertical and
   fore-and-aft acceleration (`sim.sailor.velocity` differenced over `sim.time_s`), the trunk and
   the head dip and settle, the elbows give, the knees take the first of it. **The arms are
   solved again after the dip** (this is why round 3 could not add it as one line): the hands
   stay on the boom, the feet in the straps, the hips' anchor where the physics has it.
3. Tune by looking, at the player's own camera first: at 18 kt on flat water nothing moves; at
   24 kt in waves and on the lake's chop a player sees the body work. If it cannot be seen at
   the player's camera at the videos' size, say so, and show the size at which it first reads.
4. **The rig's weight** (Max: "mast and loose leach should also move when mass inertia, so when
   you hit waves the sail moves accordingly"). Round 3's springs (`rig_flex.gd`, `weigh()`) were
   sized from the mast's stiffness and cannot be seen. Size them from the videos instead:
   measure, on two sequences at 0.05 s steps where the board hits chop or lands (videos 03 and
   08 were named for this), how far the mast's top and the head of the sail travel against the
   board and how long they take to settle, and set the springs to that. Then look again with
   P5's steadier rig on: the board pitching under a rig that stays is the larger part of what a
   player sees. Section 12's two notes are the step after this one.

*Done when:* a getter and a test for the dip (zero in still sailing, settles within half a
second, sane at 1, 2 and 8 tick gaps, hands, feet and hips' anchor unmoved); sequences next to
the videos' that the builder has opened; the cost for 21 boards under 0.05 ms a tick, timed
alone in a loop. *Review:* R-pic, on moving sequences.

### P6 The whole candidate: everything on, tested against everything (L; no new physics)

1. All switches of P1 to P5 on together: the scoreboard, the matrix on open water and the lake,
   the push check, the reality check, `tools/test.sh validation`, the whole unit suite. A list
   of every red with its reason.
2. Speed, the answer to Max's hypothesis: the scoreboard's speed column, off against on, per
   wind, gear and controller, with the three largest reasons from the budgets (the drag of the
   wet length, the sail's vertical lift from the lean, the sail's own drive).
3. The fleet: one race of the kind Max plays (`tools/race.sh`, the play folder's race) with the
   candidate on for every board: do the AI boards still start, round marks and finish? No
   training; numbers only.
4. Two PCs must have the same switches in LAN play: say so in the candidate's README.
5. The play folder `WindsurfingMMZB-play-<date>-stance`: launchers in pairs (as it is, and the
   candidate) for open water at 18 and 24 kt, the lake and Sotavento; the README says in sailing
   words what to feel for and what is slower or faster.

*Done when:* the report `Documentation/reports/stance/CANDIDATE.md` holds all of it.
*The plan's one decision:* this is Max's. Nothing goes on by default without his word; nothing
to `main` without the team. *Review:* R-hold (the hold-out reviewer), then Max and Michiel.

### V4 The final look (M)

The independent picture review of the whole candidate on both controllers, on a brand sail, at
the player's camera first, against the real frames and against the build Max played
(`0906d09`): the stance rows of section 3.1, the arms, the weight, and "nothing else got worse"
(the gybe, the tack and the sail are not in this plan and must be no worse). A page for the team
with pictures side by side: `Documentation/reports/stance/SHOWCASE.md`.

### The order and what waits on what

P0 → V1 (needs nothing) → P1 → V2 first pass → P2 → P3 → V3 → P4 → P5 → V2 second pass → P6 → V4.
V1 and P1 do not touch the same files and may swap. A package whose review fails gets one repair
round; what still fails is written down as failing and the next package starts from the last
state that passed.

## 7. The independent reviewers

Four kinds, each **an agent that did not build the thing**: the lead starts it as a new agent
with nothing but its brief (never the builder itself, and never the lead). A reviewer changes no
tracked file and mends nothing; it gives its verdict in its report (and its sheets under a
folder git ignores), and the lead writes that verdict into `PROGRESS.md` under the package. The
"Prompt" column is the reviewer's task in one line; if a chat cannot start agents, Max can
paste that line into a new chat instead.
Every reviewer of a stance result puts the videos' frames next to the game's pictures.

| Reviewer | When | What it does | Prompt |
|---|---|---|---|
| **R-plan** | Before P0, and again before P3 | Reads this plan (or the package's detailed steps) against the code: do the named files, fields and tools exist, is a "done when" impossible, is something Max asked for missing | "You are the independent reviewer R-plan of Documentation/reports/stance/PLAN.md on branch graphics/overhaul-18dec. Read its section 7 and do your part for <package>." |
| **R-phys** | After every P package | Reads the whole diff under `Game/sim/` and the steering. Checks rule 1 (off is bit for bit), the spec, a source for every number. Re-runs two rows of the scoreboard itself. Runs **one hold-out case the builder did not use**. Verdict per "done when" line: met, not met, cannot tell | the same, "R-phys" |
| **R-pic** | After every V package | [The picture reviewer's brief](../graphics_overhaul/briefs/REVIEWER.md) with its additions [r2](../graphics_overhaul/briefs/r2_REVIEW.md) and [r3](../graphics_overhaul/briefs/r3_REVIEW.md): its own pictures next to real frames, both controllers, moving sequences, the probe's numbers; PASS, MINOR or FAIL per row, better, same or worse than the build Max played | the same, "R-pic" |
| **R-hold** | At P6 | Tries to break the candidate's claims: other gear (a 125 l board with 8.6, a small board in 30 kt), the lake's thin air, Sotavento's waves, gusts, a beginner who never touches the keys, a player who pushes the dial to its end. Reports every case where the candidate is worse than today | the same, "R-hold" |

And two people: **Max** may sail any candidate when he likes (each has a launcher and a short
checklist in sailing words), but no package waits for him; his decision comes at P6.
**Michiel** owns the physics and hears of the candidate through Max before that decision.

Lessons from the overhaul's reviews, to keep: the builder's own pictures are never the proof; a
reviewer that only looks at the autopilot misses what Max sees; a still picture hides what a
sequence shows; a builder who did not run a test file leaves it red (run the whole unit suite at
every join); "it cannot be seen" is a finding, not a pass.

## 8. Models and usage on a Pro plan

**What is known.** The overhaul ran on a Max plan. There, one Opus builder at its highest effort
cost 5 to 7 points of a 5-hour window per run of half an hour to an hour, a Sonnet run about a
third of that, and six window points made about one point of the week. A Pro plan has a
fraction of that allowance (5 to 20 times less, depending on which Max tier this was): **one
package of size M may be most of a Pro window.** What models the Pro account offers in Claude
Code is not known here: look at `/model`.

**The first job (P0, step 5): calibrate.** Run `python -I tools/usage_probe.py` (it prints the
5-hour window, the week and, if the plan has one, the top model's own week; it reads the
logged-in account: the `claude` program on the path or in the VS Code extension, so **check
its numbers once against `/usage`**, in case the old account is still logged in there). If it
does not work on the Pro account, read `/usage` by hand and type the numbers into the ledger. Note the numbers, do P0's steps 1 to 3, note them again: that is what
an M package costs on this account and model. Write it into `PROGRESS.md`. Then:

| If an M package costs | Do |
|---|---|
| under 40 % of a window | work as the packages are written, one a window, review in the same window when under 80 % (Max, 19 December: "80% not 60%") |
| 40 to 80 % | one package a window; the review in the next window |
| over 80 % | split every package at its numbered steps: one or two steps a window, and use the next smaller model for measuring and tables |

**Rules.**

- Probe before and after every step; the ledger in `PROGRESS.md` gets a row per step.
- **Start no agent above 90 % of a window** (Max, 19 December: first "80% not 60%", then about
  16:00 "you can go to 90% but you need to check more often": the watch probes every 2 minutes,
  and the lead probes before and after every launch). **At 90 %: the running agent is told to finish its
  step, commit and push; the lead writes the state block and stops launching.** It then sets one
  timer for a few minutes after the window's reset and goes on by itself when it fires. (The
  chat must stay open for that; if it was closed, Max pastes section 14's prompt again.)
- **The week: stop for good at 80 %** unless Max says otherwise, and never set anything to wake
  after the week's reset: the new week is Max's.
- The background watch is a script, not a model: it costs no usage.
  `python -I tools/usage_probe.py --watch --every=120 --stop-5h=90 --stop-week=80 --stop-top=80`
  ends, and so wakes the session, when a limit is reached.
- **One lead and one agent at a time.** The overhaul ran with a lead and up to 3 Opus, 5 Sonnet
  and 20 Haiku agents side by side; a Pro window does not hold that. Here the lead starts **one**
  agent, waits for its report, and only then starts the next: a package's builder, then its
  reviewer, then (at most once) the repair and the re-check, then the join's checks. Never two
  at once. The table "Who does each package" below names the model of every agent.
- **Keep the lead's context small**: the agents do the reading; the lead reads reports of at
  most 300 words, the tests' last lines, tables, and the few pictures that decide something
  (JPG sheets of at most 1920 pixels).
- **Three kinds of model** (look at `/model` for what the account offers): **A** is the best it
  has (Opus if the plan offers it, otherwise Sonnet); **B** is Sonnet; **C** is Haiku. A does the
  reasoning about the physics, the skinning and every review; B does tools, scoreboards, tables,
  launchers, play folders and documents; C only finds files and facts. The lead gives every
  agent its model when it starts it. **The lead itself runs on B**, unless the calibration
  shows the window can carry A for it: it only briefs, reads short reports, checks git and the
  tests' last lines, and decides.

**Who does each package** (at most one subagent beside the chat, ever):

| Package | The builder agent | Another agent before or after it, never at the same time | The reviewer agent |
|---|---|---|---|
| P0 steps 1 to 6: the switches' home, the tools, the scoreboard, the baseline | B; step 2's design (where the switches live) on A | C to find where each board is made and where overrides are read | R-phys on A |
| P0 step 7: the videos' numbers | a first pass was done on the overhaul's account on 19 December (`videos_stance.md`, 7 frames); the second pass on A | none | R-pic on A checks six overlays |
| P0 step 8: the usage calibration | whichever model does P0 | none | none |
| V1 the shoulder | A for step 2 (the skinning); B for step 1 (measuring) and step 4 (pictures) | none (Blender runs are short) | R-pic on A |
| P1 rake-first steering | A | B to run the matrix and the push check and bring back two tables | R-phys on A |
| V2 the seat | B; A if a test of step 2 still fails | none | R-pic on A |
| P2 the mast foot and the rake's stop | B | none | R-phys on A (short) |
| P3 the linked body | A | B to run the scoreboard and the matrix | R-phys on A, with a hold-out |
| V3 the body's and the rig's weight | A for step 1 (the videos' sequences) and step 3 (tuning by looking); B for step 2 (the code) | none | R-pic on A, on sequences |
| P4 where the sail's pull acts | A | B to run the scoreboard, the matrix and the reality check | R-phys on A, with a hold-out |
| P5 the hang and the steadier rig | A | B for the runs | R-phys on A |
| P6 the whole candidate | B for the runs, the play folder and the report; A for step 2 (why it is faster or slower) | none | R-hold on A |
| V4 the final look | (it is a review) | none | R-pic on A |

Every agent is told its time cap (S 20 minutes, M 45, L 75) and to come back with a report of
at most 300 words. If the account has no model better than Sonnet, A and B are the same model:
keep the packages' order and give each agent half a package (the steps are numbered for that).

**The ledger's guess, to be replaced by P0's measurement** (in units of "one M package"):

| Package | Size | Reviews |
|---|---|---|
| P0 | 2 | 0.5 |
| V1 | 1.5 | 0.5 |
| P1 | 1.5 | 0.5 |
| V2 (two passes) | 1.5 | 1 |
| P2 | 0.7 | 0.3 |
| P3 | 2 | 0.7 |
| V3 | 1 | 0.5 |
| P4 | 2 | 0.7 |
| P5 | 1 | 0.4 |
| P6 | 1.5 | 0.7, and Max |
| V4 | 1 | (it is a review) |
| **Sum** | **about 15.5** | **about 6** |

So about twenty-two M-sized pieces of work: on a Pro plan, three to six weeks of windows,
depending on the calibration. P0, V1 and P1 come first because they give something to see and
sail within the first week.

## 9. Permissions to ask Max for at the start, and what is never done

The new account has no permissions from the overhaul. Ask Max once, at the start, for:
starting agents, one at a time, and a timer that wakes the lead after a usage window's reset
(never after the week's); branches, commits and pushes of this plan's branches; Godot windows that open for seconds and
Blender without a window while he works; headless runs at up to about 80 % CPU; one play folder
per candidate in `source` (about 0.6 GB each; ask again when C: has under 4 GB free); **changes
under `Game/sim/` and in the player's controller, as switches that are off by default, on this
plan's branches** (the overhaul did not have this one).

Never, whatever the package: a merge into or a push to `main`; a force-push or a rebase of
pushed commits; a switch on by default without Max's word; AI training; a change in
`Game/race/` or `Game/net/`; deleting anything that existed before this plan started; `rm -rf`,
`git reset --hard`, `git clean`, `git stash` (the stash is shared between the worktrees);
work in another folder of `source` than this plan's worktrees and play folders; stopping a
process this job did not start; a plain `pip install`; a real maker's or person's name or logo
in `Game/`; a real rider's name in git; downloading videos (the ones on the PC are enough).

## 10. How the lead works

The lead is one chat in the home folder (`-graphics-rig`, branch `stance/candidate`). It does not
build and it does not review. Per package it does this, by itself, and then takes the next one:

1. **Look**: `date +%H:%M`, the usage probe, `df -h /c`, `git status`, the state block.
2. **Prepare**: a branch for the package from `stance/candidate`, checked out in a free worktree
   (`-graphics-figure`, `-graphics-sail` or `-graphics-body`).
3. **Start the builder agent** (its model from section 8's table). Its launch message holds:
   its package ("your brief is `Documentation/reports/stance/PLAN.md`, section 6, package <id>,
   with the rules of section 5; read sections 2 and 3 first"); its folder and branch; the shell
   line (every call starts with the `cd` and the `GODOT` and `BLENDER` exports of section 2); its
   time cap; "commit and push after every numbered step"; the never-list of section 9; "open
   every picture before you commit what it shows, and put the videos' frames next to it"; "you
   work unattended: where you would ask, choose and write the choice down"; and the report it
   must come back with (each "done when" line with its number, met or not; the commit; the
   sheets' paths; what it could not verify; at most 300 words). The overhaul's
   [COMMON.md](../graphics_overhaul/briefs/COMMON.md) is the model for these messages.
4. **When it reports**: check its branch (pushed; no file changed that rule 8 says waits for Max;
   the tests it names), write its numbers into `PROGRESS.md`, commit, push.
5. **Start the reviewer agent** (section 7), in the builder's folder, with the commit to review
   and nothing of the builder's own claims beyond what changed. When it reports: its verdict
   into `PROGRESS.md`.
6. **If a "done when" line is not met or a row fails**: one repair by the same builder (a message
   to it), one re-check by the same reviewer (a message to it). What still fails is written
   down as failing. A package that made something worse is not joined.
7. **Join**: merge the package's branch into `stance/candidate` in the home folder;
   `tools/check.sh` and the whole unit suite (`tools/test_parallel.sh unit --jobs=8`): only the
   one known red; push. If the package is a candidate: the play folder and its checklist (a B
   agent), and a line for Max saying it is there. The work does not wait for him.
8. **The state block, the ledger, the next package.** At a "Decide" line the lead decides by the
   plan's rule and writes why.

The lead says plainly what could not be verified; how it feels to sail always belongs there.
It stops only for section 8's usage rules (and then wakes itself), for one of rule 8's waits, and
at P6's decision.

`PROGRESS.md` holds: the state block (first), the scoreboard's history (one table per package),
the reviewers' verdicts, the decisions (who, when, his words), the ledger, the numbers from the
videos.

## 11. Risks

| Risk | Then |
|---|---|
| Rake-first steering makes the game harder to "just go" | P1 step 4 measures it; it stays a switch, and a milder mix of the two helms is the fallback (P1's "Decide") |
| The harness-line rule still bears the board away (the old "Step 16") | P3 stops at the reach limit, which alone closes the arm gap; the line waits for P4's rake |
| Every way to rake the rig costs speed | P4's "Decide": the best stance for the least speed goes on, the others stay as switches, Max chooses at P6; the stance can still be had from P1 and P3 with the boom at 1.16 m ("a fair club sailor", by the overhaul's reviewer) |
| The candidate changes how the AI fleet races | P6 measures; no training in this plan; a candidate may be the player's only at first, if Max accepts that the AI boards then differ (architecture rule 7 says they should not: his call) |
| The shoulder's mend breaks the kit at the armhole or the tests' pose numbers | V1 step 3; a test that pins a number is changed keeping what it guards |
| The body's weight cannot be seen at the player's camera at its real size (as the rig's springs could not) | V3 step 3 says at what size it reads; Max decides whether it may be larger than real |
| A Pro window ends mid-step | rule 15: steps end in commits; the state block; nothing runs unattended across windows |
| The second PC has no Blender, videos or frames | V1 and the picture reviews on the first PC; or fetch the videos by INDEX.md's steps |
| C: fills during a build | section 2; check before every build; ask Max under 4 GB |

## 12. Not in this plan, and noted for later

Not in this plan (Max, 19 December: "no gybe"): the gybe (round 3 brought the sail's deepest
pass through the sailor from 8 to 6 or 7 cm at 18 kt; the aim of 3 cm is not met) and the tack
(18 cm, untouched). The clash probe `tools/graphics/clash_probe.gd` and its gate are ready for
whoever takes them. Also not: the face, a few brand sails' pocket lines, the frame rate with 20
AI boards (7 a second on the release build; the physics fills the tick).

**Noted for later, Max's words of 19 December 2026:**

1. "The player is hanging on the boom, bending the mast more, with mass inertia. I think you did
   not account for that." True: round 3's mast spring reads only the rig's own acceleration.
   The sailor's weight on the harness line and the hands loads the boom and so bends the mast,
   and it changes when his body is thrown about. The physics has the line's tension
   (`harness_tension_n`) and the hands' forces; a later package can drive the mast's bend from
   them, once P3 has made the line real.
2. "The battens are in real life tubes of carbon that make the airfoil shape. In the game it is
   weird, so the flapping and the looseness are different. For this you really need to take a
   good look at the real videos." So: a study first, on the videos' frames, of how a battened
   sail holds its shape (the profile stays between the battens; the leech opens and closes as a
   whole panel between two battens; a cambered sail does not flap, it rotates and pops), and
   only then a rebuild of the sail's loose and luffing states in `rig_visuals.gd` and its
   shader.

## 13. Numbers this plan takes from the videos (Max's own are welcome, never waited for)

Max, 19 December: the work does not wait for him, and the videos are the source. So:

| Number | Where it comes from | Used by |
|---|---|---|
| The boom's length and its height above the deck | P0 step 7 (frames), makers' rigging guides | P4 |
| Where the harness lines sit on the boom, and their length | P0 step 7; the videos' loop depth 0.3 to 0.45 m | P3, P4 |
| The sailor's height and weight, the hook's height | the game's own sailor (1.75 m, 85 kg) and an anatomy table | P0, P3 |
| Where the mast foot sits in the track | P0 step 7, makers' guides; the track's middle unless they show otherwise | P2 |

If Max measures his own kit one day (a tape measure: the boom's length and height, the two
fixings of his lines from the boom's front end and the lines' length, his height and weight, the
mast foot's distance from the tail), his numbers go into `PROGRESS.md` and are used beside the
videos'.

Two choices the plan makes itself, for Max to overturn at P6 if he wants:

- **Every board sails the same candidate** (architecture rule 7). The steering switch of P1 only
  brings the player to what the AI boards already do. (Corrected 19 December: the race fleet
  steers through the player's `Helm.steer` too, rule 6; so P1's switch reaches the fleet as well,
  and P6 measures what that does to the races.)
- **Weight is drawn at the size the videos show.** If it cannot be seen at the player's camera
  at that size, the package says at what size it first reads, and leaves it at the videos' size.

## 14. The start prompt for the new account

Paste this as the first message of a new chat, opened in the folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig` (branch `stance/candidate`):

> You are the lead developer of the windsurfing game's stance work on this PC. Read `CLAUDE.md`,
> then `Documentation/reports/stance/PLAN.md` (all of it) and the state block of
> `Documentation/reports/stance/PROGRESS.md`, on the branch `stance/candidate`. You start with no
> memory of the earlier work: the plan names everything. Ask me once for the permissions of the
> plan's section 9. Then run the plan yourself, as its section 10 says: start one agent at a time
> (the builder of the next package, then its independent reviewer), read their reports, join what
> passes, keep PROGRESS.md, and go on to the next package without asking me. This is a Pro plan:
> obey the usage rules of section 8 (one agent at a time, nothing new above 90 % of a window,
> wake yourself after a window's reset, stop for good at 80 % of the week). Do not stop between
> packages for me to test: the videos and the reviewers are the judge. Stop only at P6's decision.

If the chat is closed before the work is done, the same prompt in a new chat continues from the
state block.

## 15. The independent review of this plan

An Opus agent that wrote none of it read the plan against the code on 19 December 2026 (about
14:00 to 14:05). Verdict: hand over after the blockers are fixed. What it found and what was done:

| # | Finding | Answer |
|---|---|---|
| B1 | The scoreboard's tools cannot yet take other gear or overrides (`figure_stance.gd` has neither; the stance probe has no gear option) | P0 step 3 adds them first |
| B2 | A switch cannot reach the player's controller or the AI boards: there is no controller config, and the game applies overrides to the player's board only | P0 step 2: one `StanceCandidate` resource that every board reads, and one `--stance.` override group; rule 1 |
| B3 | Which branch holds PROGRESS.md was not said; the next chat could read a stale state | Section 2: `stance/candidate`, in the folder `-graphics-rig`, and only there; the start prompt names it |
| S1 | The example test for "off is as before" is the suite's known red | Rule 1: a new test against numbers recorded at `0906d09` |
| S2 | The arm gap was used in P0 and defined in P3 | P0 step 4 defines it and checks it against round 2's numbers |
| S3 | P4's wet length of 0.5 to 0.7 m is out of the rig's reach | "Not longer than before", with the reason |
| S4 | A reviewer may change no file, yet was to write into PROGRESS.md | The builder's next chat pastes the verdict in |
| S5 | `Documentation/reports/hull_science/` does not exist | The right paths, in P5 |
| S6 | Rake-first for the player is more than one line (the helm must be split in a slow and a quick part) | P1 step 1 says so; P1 is sized M to L |
| S7 | Max's "mast and leech with inertia over waves" was not planned | V3 step 4: the rig's springs sized from the videos, and looked at again with the steadier rig |
| S8 | The usage probe reads whichever account the `claude` program is logged into | Section 8: check once against `/usage` |
| S9 | "Max's board" named no gear; two of the three gear sets shared a board | P0 step 5 names the three sets by their ids |

Changed after that review, on Max's word of 19 December (about 14:30): one lead developer runs
the packages and their reviews through agents, one at a time (sections 7, 8, 10 and 14).

It found every named field, file, tool and document to exist where the plan says. It could not
check: the measured numbers of sections 3.2 and 3.3 (they are this session's own runs), which
models a Pro account offers, and whether the matrix is enough for "both sailors count" (the
matrix sails the player's controller only; the AI boards are covered by the scoreboard's
autopilot rows and P6's race).
