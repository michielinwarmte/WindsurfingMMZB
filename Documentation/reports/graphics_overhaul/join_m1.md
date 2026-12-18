# Join of milestone 1 (18 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`.

## Merged (no conflicts, in this order)
1. `8de216e` track B, the sailor's body model (model, bone list, suit shader, model view, test).
2. `89832ed` track R, the rig (twist, mast bend, loose leech, `rig_flex.gd`, the twist table).
3. `dfd02ef` track F, the figure reads the physics' body (`figure_body_cues.gd`, skeleton, figure).

No file was edited by hand. `git diff --stat e494e6b HEAD -- Game/sim Game/race Game/net Game/maps Game/config` is empty.

## Checks and tests
- `tools/check.sh`: 615 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=8`: 1450 tests, 1449 passing, 1 failing (2.2 min). The one red is the known one,
  `test_left_in_the_middle_the_board_sails_exactly_as_before` in `test_feet_press.gd`. No new reds. (Baseline: 1407 tests; 43 new.)

## Frame numbers (rig view, before -> m1; `.screenshots/overhaul/{before,m1}/frame_numbers.txt`)
| Run | GPU ms before | GPU ms m1 |
|---|---|---|
| starboard 12 kt | 5.98 | 4.63 |
| starboard 18 kt | 4.69 | 4.93 |
| starboard 24 kt | 4.95 | 5.09 |
| port 18 kt | 4.68 | 0.91 |
| luff 0.3 | 5.78 | 1.83 |
| luff 1 | 4.45 | 0.93 |
The primitives and draw calls are the same. Readings are noisy (the last three m1 numbers, 0.9 to 1.8 ms, and 59 to 60 fps on the luff runs, are not trustworthy; probably the PC's state, the screen or other load during the capture). The three steady runs show the picture's cost within about 0.25 ms of before. Rule 8 (21 boards) is not measured here (F3.2).

## Pictures (`.screenshots/overhaul/compare_before_m1/`, before left, m1 right; all 14 sheets of m1 have no black picture)
The change is subtle in stills; nothing is broken (no part missing, no sail inside out, no figure through the board).
- `rig_05.png` masthead views 12/18/24 kt: a thin loose ribbon of leech now trails off the top batten (new); head twisted slightly more open.
- `rig_01.png` port tack: boom view shows the harness lines hanging/sagging from the boom (before: straight, sticks); sail top and mast curve nearly the same; bow and fin views unchanged.
- `rig_03.png` starboard boom/bow/drone views: sail and mast almost identical to before, as the plan wants (boom-level chord unchanged); the mast's lean to leeward a little more at the head in the bow views.
- `luff_01.png`: flutter pictures identical to the eye; the leech is drawn by the flutter there, as designed.
- `figure_01.png` 12 kt sheets: the capsule figure is the same shape; the new read-out line (knee give, arms work, brace) is added; arms slightly longer/straighter in some frames.
- `motion_03.png` 18 kt sequence: sail and sailor look the same as before; no jitter visible in the stills.
The new sailor model (B) is not in the game yet (wave 2); it was not captured here.

## Review findings (I wrote none of it)
Track R (rig_flex.gd, rig_visuals.gd, shaders)
1. Medium, `rig_flex.gd:155`: reads the private field `sail._strip_on` of the physics (declared as a wish in `physics_requests_rig.md`); breaks if the field is renamed. A public getter is a physics change, so it needs a decision.
2. Low-medium, `rig_visuals.gd:_air_density()` (about line 350): `parent.get("sim")` (a string lookup) every tick per board; cache it once.
3. Low, `rig_visuals.gd` `BATTEN_V` / `sail_cloth.gdshaderinc:89`: the seven batten lines are fixed; the one six-batten sail is off by up to 0.05. `_set_cloth` builds a new Dictionary every tick (older behaviour). The 120 Hz sub-step loop is bounded (at most 12 steps). The mast's spring frequency and damping are labelled estimates. Tests cover both tacks, puppets, gaps and snaps.
Track F (figure_body_cues.gd, figure_skeleton.gd, sailor_figure.gd)
1. Low-medium, `figure_skeleton.gd:~1206-1237`: `_shape_harness_lines` allocates a new PackedVector3Array for each line every tick; reuse the arrays.
2. Low, `figure_body_cues.gd:130-179`: reads `sim.body.point_world(...)`, `sim.sailor.position` and many sim fields directly each tick (public fields, but a lot of cross-object reads; fine for the main thread, note for the thread rules). Never reads controls/controller/skipper.
3. Low, the arm and brace constants are all estimates (labelled); `HANG_BACK_LONG_ARMS_M`, `PULLED_IN_FULL_M` need real-sailing range checks (notes_figure.md has a range table). Gap handling is good (negative dt snaps; test for gaps of 1, 2, 8 ticks).
Track B (sailor model, suit shader, tests)
1. Low, `sailor_suit.gdshader:25-27`: limb lengths `ARM_LENGTH_M`, `LEG_LENGTH_M`, `NECK_LENGTH_M` are hard-coded; if the body is rescaled for build variety (B3.1) the bands change width.
2. Low: the model is 1.06 MB and not yet used by any game scene (only the dev view and test), so its cost and the F2 skinning are unproven.
3. Low: the add-on's GPL code is not committed (correct); only the exported glb. Confirm the licence text is in `sailor_model.md` before the glb is shipped. Tests cover bones, lengths, facing, triangle budget and the UV2 coordinate.
No declaration without static type, no easing by the frame's delta, no controls/controller/skipper reads were found in the three diffs (grep and read).
