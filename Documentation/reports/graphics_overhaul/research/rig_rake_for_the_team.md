# The rig stands too upright: the facts for Max and Michiel (19 Dec 2026)

Read-only research. Nothing was run or changed. "Rake" = the mast tipped back, seen from the side. "Lean" = the mast tipped to windward, seen from ahead.
Root = `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-figure/` (code, docs). Short names below are relative to it.

## 1. The gap in one table (beam reach, hooked in, 18 and 24 kt)

| | Game | Videos | Where each comes from |
|---|---|---|---|
| Rake from vertical | 18 deg | 33 to 41 deg | Game: `Game/dev/figure_stance.gd`, table in `Documentation/reports/graphics_overhaul/physics_requests_figure.md` (FQ9, lines 15-20). Videos 08, 04: 33-36; video 06: 38-41 (camera height) (`Documentation/reports/video/INDEX.md:62`). |
| Lean to windward | 22 deg | about 28 deg (23-29) | Same FQ9 table. Video 07, front view (INDEX.md:62). |
| Boom above deck at the hands | 1.13 to 1.16 m | about 0.94 m (0.71-1.19) | Videos: not measured, derived from the sailor's stance (`research/stance_from_videos.md` lines 84, 150; FQ9 lines 22-27). |

The physics' own numbers agree with the drawn mast: rake x `max_rake_deg` 17-18 deg, `rig_lean_deg` 21-22 (FQ9 lines 19-20).

## 2. Where the rake comes from

**Who commands it.**
- The autopilot (used for the measurement): `Game/sim/autopilot.gd:229-255`. It compares the true wind angle with the target. It adds a slow "trim" that grows while the course is wrong (`_rake_trim`, :243) to a quick correction (:244). The sum is `head_up`. `Helm.hold_rake_first` (`Game/sim/helm.gd:41-48`) moves `controls.rake` toward it at 3 per second. The rake takes the helm first, up to its stop, and the sideways tilt takes only the rest.
- The player: `Game/windsurfer/player_controller.gd`. Beginner mode steers with `Helm.steer` (:1160): rake and tilt together, so the rig stays nearly upright (`reality_fixes/PROGRESS.md:119-121`). Advanced mode: Q/E rake directly (:590, :636). Extra rake is added at the start and in a nose dive (`start_rake_back`, `nose_dive_rake_back`, :1914-1924).
- Technique config: none for the steady rake. `SailorConfig` holds the lean, not the rake.

**What limits it.** `rake` runs -1 to +1. Real angle = `rake` x `max_rake_deg` (`Game/sim/sail_model.gd:167`). `max_rake_deg` is 25 on every sail (`Game/sim/config/sail_config.gd:75`; `Game/config/sail_default.tres:21`; `sail_6_5.tres:20`). Sails under `Game/gear/sails/` also carry the field; I did not read each.

**What rake does in the physics.**
- It tips the mast direction (`sail_model.gd:339-342`). The sail's centre of effort (CE) sits up that mast, so raking back moves the CE aft by CE height x sin(rake) (spec `PHYSICS_SPEC.md:1019`, 0.49 m at 15 deg). A CE behind the fin's centre makes the bow head up. That is the steering (spec :250).
- It moves the hands and the harness line points: the boom hangs square to the mast (`sail_default.tres:17`, `sailor_config.gd:372` area, `windsurfer_sim.gd:1468-1473`, :2123). So rake lowers the boom.
- Read from code: the rig's mass position uses lean only, not rake (`Game/sim/mass_model.gd:112`).
- The spec's literature notes "rake changes no force" (ROADMAP.md PH28 entry). Rake moves where forces act, not how big they are.

**Why about 18 deg on a beam reach: a steering balance, not a limit.** What I can prove from files:
- 18 deg is 0.70 of the 25 deg stop, so the stop is not reached. The autopilot comment says the rake sits "at its 25 degree stop" (`autopilot.gd:82-83`). That is out of date against the measurement.
- Raising the stop to 35 deg changed nothing: rake 0.50 x 35 = 17.5 deg, same speed (`reality_fixes/PROGRESS.md:344-353`).
- So the autopilot's trim settles where the course holds straight. In the game the sail's sideways force goes 551 of 572 N through the hands and the back-strap foot (yaw -651 N m) against the fin (+614). The mast foot carries about 0 (PROGRESS.md:353-355; backlog `E01-physics.md:98`, T9).
- Not proven: why real boards need 31 deg for the same balance. That is Michiel's question (Q55, below). I could not tell this without running experiments.

## 3. Where the lean comes from

- Formula: `Game/sim/windsurfer_sim.gd:1406-1425`. Lean = (body's lean share, 0 to 1) x `max_rig_lean_deg` (25, `Game/sim/config/sailor_config.gd:602`) + the arms' tilt (`rig_tilt_range_deg` 30, :652), capped at `max_total_rig_lean_deg` 45 (:654).
- Added lean: the push dial's `rig_lean_extra_deg` is 0, 0, 0, 0, 3, 7, 10 along the dial (`Game/sim/config/push_curve_config.gd:32`), so zero at default.
- The harness-line rule (`harness_line_m`, `windsurfer_sim.gd:1418-1422`, line gap :1468) would lean the rig out until the line is taut. It is off: default 0 (`sailor_config.gd:372`) and `sailor_default.tres` does not set it. The note at `sailor_config.gd:362-371` records Max's 30 inch lines. A measurement that the board bore away with it on is in the spec (the PH28 entry, "Step 16").
- With rake-first steering (the autopilot), the tilt command is only the rest of the helm, so lean is mostly the body's lean: about 0.88 of 25 = 22 deg. The player's helm cancels most of it: "25 deg hanging - 18 deg tilt = 7 deg lean" (`video/PROGRESS.md:119-121`).
- The real 28 deg is above the 25 deg nominal figure. A sailor can get there only with arms' tilt or the push dial's extra lean.
- Why the lean share is 0.88 and not 1.0: not found in the files I read. I could not tell without a run.

## 4. The boom's height

- Config: `boom_height_m` 1.5 on the default sail (`Game/config/sail_default.tres:10`), 1.4 on `sail_6_5.tres:11`. It is measured along the mast from the foot. Mast foot at y 0.081 m, z -0.125 m (`sail_default.tres:11`). Hands 0.7 m along the boom (`sailor_default.tres:36`). Sailor 1.75 m, 85 kg (:7, :10).
- Documents: the spec lists 1.4 m, a legacy value (`PHYSICS_SPEC.md:1184`). `sailor_config.gd:362-371` quotes Max's 1.50 m boom and "spec section 14: line 0.30 to 0.40 m". I found no document giving a real slalom boom height above the deck. The 0.94 m is derived from the stance, not measured.
- Plain geometry, my arithmetic (boom root = 1.5 x cos(lean) x cos(rake)):
  - Game 18.4 deg rake, 22.6 lean: 1.5 x 0.923 x 0.949 = 1.31 m. FQ9 says about 1.32: match.
  - Videos 35 / 28: 1.5 x 0.883 x 0.819 = 1.085 m. At 33 / 28: 1.11 m. At the reality case's 31 / 24: 1.18 m.
  - The root drops 0.2 to 0.23 m (to 0.13 with 31/24).
- Hands, same method (my assumptions: sheet angle 15 deg, boom square to the mast, hands 0.7 m out, the sideways part ignored; not run in the game):
  - Game: 1.31 - 0.18 = 1.13 m, which matches the measured 1.13. This check supports the method.
  - Videos 35 / 28: hands about 0.80 m. At 33 / 28: about 0.84. At 31 / 24: about 0.90.
- Result: plain geometry with the videos' angles lowers the hands by 0.23 to 0.33 m. The gap to the videos' stance is 0.19 m (1.13 vs 0.94). So rake and lean explain all of it, and slightly more. What is left is within the stance's own spread (0.71 to 1.19). This agrees with FQ9 line 29: "the cause is the rake".
- Caveats: the sheet angle is my assumption; the mast bend is ignored; "deck" level in the 0.94 figure is taken as in FQ9.

## 5. What is already known

| Row (`tools/video/reality_cases.json`) | Real | Game, last run | Verdict |
|---|---|---|---|
| `rig_rake` (:52-75), strict, tol 5 | 31 deg (33-36 in the picture, minus lean) | 10.6 to 11.0 deg (14 Dec, hull-science folder); 11.9 to 14.2 (25 Nov, main) | FAIL |
| `rig_lean` (:77-95), strict, tol 4 | 24 deg (23-29 in the picture) | 11.5 deg (14 Dec); 10.2 (25 Nov) | FAIL |

Sources: `C:/Users/Max de Dikke/source/WindsurfingMMZB-hull-science/.sim_output/reality/report.md` lines 5-7; `.../WindsurfingMMZB/.sim_output/reality/report.md` lines 5-7. These runs use the player's controller, so they read lower than the autopilot's 18/22 in FQ9. Also in the same case file: the game's rake is a share of `max_rake_deg`.

Earlier work, in order:
- 25 Nov 2026: first reality check, rake 14.2/11.9 vs 31, lean 10.2 vs 24 (`video/PROGRESS.md:113`).
- 25 Nov: cause of the lean gap is the player's `Helm.steer` (tilt = -rake). A trial with `hold_rake_first` for the player gave lean 24-25 and rake 19-20 on 117 l + 7.4, but on 97 l + 5.7 the wet length grew to 1.22-1.32 m and speed fell 1.4 kn (`video/PROGRESS.md:118-129`). Moving the CE sweep: "31 deg needs CE at 10 % (unreal)". Max lean 40/55 did not close it.
- 26 Nov: a straight course needs about 17.5 deg of rake (8.8 with weight back); opening the stop to 35 changes nothing (`reality_fixes/PROGRESS.md:339-356`).
- Open items: **Q55** (Michiel): why 17 deg where real boards hold 31 (`Documentation/backlog/QUESTIONS.md:324-328`), answer empty. **E01.S08 T9** (yaw balance, `E01-physics.md:98`). **E07.S12 T8**: rake-first steering for the player plus a rake stop near 35, waits for T9 (`E07-controls.md:100`). **E01.S08 T8** (`E01-physics.md:97`) and the T12 list (:225): "rake on a straight course 11 degrees against 31". `ROADMAP.md` has no separate rake item that I found; its PH-rows quote the same finding.
- 19 Dec 2026 (tonight): FQ9 itself, the figure's request to physics.
- I found no recorded decision by Max or Michiel on changing the rake. No question exists on the boom height or the harness lines' length for this gap.

## 6. The options (no choice made)

1. **Leave it.** Files: none. Who: Max. Touches: nothing. Cost: the picture keeps the rig upright, the hips sit about 0.5 of a leg above the ankles instead of 0.2-0.43 (FQ9 lines 36-42). The reality check keeps two strict reds.
2. **Change how far the sailor rakes and leans the rig in the physics.** Two different sub-options:
   a. Raise `max_rake_deg` (25, `sail_*.tres`; 35 suggested in `video/PROGRESS.md:129`). Measured alone: no effect, because the autopilot settles at 0.5-0.7 of the stop (PROGRESS.md:347). Needs the balance fixed first (E01.S08 T9).
   b. Change the balance so a straight course needs more rake (the fin, the feet's place, the CE height, the mast foot: Q55's options line, QUESTIONS.md:326), and/or raise the lean (`max_rig_lean_deg`, the dial's extra lean). Who: Michiel (physics), with Max.
   - Touches: steering balance, the speed (the 25 Nov trial lost 1.4 kn on 97 l + 5.7), wet length and trim (they got worse), the validation tests (e.g. `Game/tests/validation/test_rig_lean_and_fin_loading.gd`, `Game/tests/unit/test_hooked_in_rig_lean.gd`, which hard-code today's lean), the AI skipper's trained numbers (`race/skipper.gd` uses rake and lean) and its training, and the multiplayer layout only if the rig's state is synced (not checked).
3. **Change the boom's height or the lines' length in the config.** `boom_height_m` (`sail_default.tres:10`, 1.5; `sail_6_5.tres:11`, 1.4) or `harness_line_m` (`sailor_config.gd:372`, off). Who: Max decides (the boom height is Max's own setup, `sailor_config.gd:362`), Michiel checks. Lowering the boom lowers the CE and the hands. Touches: the CE height, heel moment and the steering; `boom_height_m` is also read for the stance balance (`windsurfer_sim.gd:1489`) and the line gap (:1473). A short line was tried and the board bore away past what the rake could steer (the PH28 entry, "Step 16"). Config only, no code, but the physics changes.
4. **Draw the rig at the videos' angle while the physics keeps its own.** Do not. Architecture rule 2 in `CLAUDE.md:76`: "The simulation drives the visuals. Nothing visual feeds back into the physics." The reverse also holds in this project's practice: the picture shows what the physics has (FQ9 line 36: "the rig is drawn where the physics has it"). Drawn 15 deg more raked, the hands and the harness line would sit where the physics has no hands, the sail would show a force direction the physics does not use, and the multiplayer and replay pictures would no longer match the simulation. The honest way to the right picture is option 2 or 3.

## 7. What I could not find or verify

- Why the lean share is 0.88 rather than 1.0 at 18 and 24 kt.
- Why real boards need 31 deg for a balance the game holds at 17.5 deg (Q55 is still open).
- A real slalom boom height above the deck in any document.
- Whether the AI skipper and the multiplayer sync use rake or lean beyond reading the sim's own outputs (I did not read them).
- My hand arithmetic in section 4 (the sheet angle of 15 deg, the neglected sideways part) is an estimate, not a run.
- The two reality reports are older runs (25 Nov, 14 Dec); no run from the `-graphics` folders exists.
- `research/stance_from_videos.md` was read from the `-graphics` worktree; the `-figure` copy was not checked.
