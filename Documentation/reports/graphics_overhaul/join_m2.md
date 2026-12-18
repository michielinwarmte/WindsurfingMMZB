# Join of milestone 2 (19 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`. Pattern: `join_m1.md`.

## Merged (no conflicts, in this order, `--no-ff`)
1. `1c6681d` track B wave 2 (poses, hand and foot poses, the kit, the lycra shader).
2. `90c0ea5` track R wave 2 (mast shape on two supports, belly, luff, stall bands, batten-by-batten flip, load view).
3. `2ee111e` track F wave 2 (skinned sailor in the game, kit switches by spot, the "Detailed sailor" setting; it held 1c6681d).
No file was edited by hand. `git diff --stat e494e6b HEAD -- Game/sim Game/race Game/net Game/maps Game/config` is empty.

## Checks and tests
- `tools/check.sh`: 624 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=8`: 1480 tests, 1479 passing, 1 failing (2.5 min): the known red
  `test_left_in_the_middle_the_board_sails_exactly_as_before` (`test_feet_press.gd`). No new reds. (m1: 1450; 30 new.)

## Frame numbers (`.screenshots/overhaul/{before,m1,m2}/frame_numbers.txt`)
Rig view GPU ms, before / m2: starboard 12 kt 5.98 / 5.01; 18 kt 4.69 / 4.50; 24 kt 4.95 / 4.90; port 18 kt 4.68 / 4.41;
luff 0.3 5.78 / 4.78; luff 1 4.45 / 1.18 (the last is the noisy kind seen in m1). Draw calls 3 to 8, primitives about 400 000: same as before.
The rig view has no sailor, so it does not show the body's cost. Track F measured it (notes_figure.md): main scene, one board,
GPU 0.71 -> 1.14 ms a frame, visuals 0.33 -> 0.34 ms a tick, bone drawing 0.019 ms a frame. 21 boards not measured (wave 3).

## Pictures
`.screenshots/overhaul/m2/` (14 sheets, none black/bad), compare sheets `.screenshots/overhaul/compare_before_m2/`
(before left, m2 right), spot pictures `.screenshots/overhaul/m2/spots/sotavento.png` and `lake.png` (settings_defaults.cfg, autopilot, orbit camera).
Looked at: figure_01, figure_03, figure_05, motion_01, motion_06, both spots.
- The detailed sailor is in every "after" picture: white helmet, sunglasses, yellow race lycra/vest over a black wetsuit, hands on the boom with fingers, feet on the board, harness lines to a hook. The capsule man (red, yellow cap) is gone.
- `figure_01/03` (12 and 24 kt): stance, hang-out and the arms follow the old figure; bow, close and top views show hands round the boom and the lines from the boom to the hook.
- `figure_05` (gybe, fall): the body goes through the gybe with arms up on the mast/boom and no visible jump; in the fall the body is small and lost in the spray (cannot judge).
- Sotavento spot: short wetsuit look, yellow vest, helmet. Lake spot: dark full suit, yellow vest, helmet. The sail shows a leech streamer and belly.
- Leeward views show the body faintly through the clear window of the sail, as before.

## Defects seen in the detailed sailor
None clear at the sheets' size (tiles are 400 px wide; a person is 60 to 150 px). Specifically not seen: hand off or through the boom, foot through the deck,
wrung limb, missing head/kit part, pink or black material, wrong facing, body through the sail, frame-to-frame jumps in the motion sequences.
Caveats: the fall tiles (`figure_05.png`, `fig_fall_t002.0`) show the body too small to judge; finger and toe detail is not resolved by any sheet except the `close` tiles
(`figure_01.png` `close` tiles look right). Every board's lycra shows the number "7" (default; nothing sets `race_number`).

## Review (I wrote none of it)
Track F (skinned_sailor.gd, sailor_kit.gd, sailor_figure.gd, windsurfer.gd, settings)
1. Medium, `skinned_sailor.gd` `_process`/`apply_pose` (lines ~343-380): every board, every drawn frame, loops all bones with a slerp and a lerp, and sets the pose on the Skeleton3D; a far board only skips fingers and toes. With 21 boards this is the main per-frame cost; a far or off-screen board could skip `_process` or step at its pose rate (not measured for 21).
2. Low-medium, `skinned_sailor.gd:294,346`: `Time.get_ticks_usec()` twice per tick and per frame per board, always on, for a counter only used in measurements.
3. Low-medium, `windsurfer.gd` `_on_settings_changed`: every board connects to the settings' `changed`; any setting change on 21 boards does a lookup and cast each; a rebuild frees and rebuilds the figure and `_build_figure` runs `SailorKit.dress` with `find_child` (build time only, fine). `set_sail_colour` calls `_figure.set_lycra_colour` with `find_child` each call (a race sets it once).
4. Low: `for side: int in [LEFT, RIGHT]` in `_lay_bones` allocates an array each tick; `_lay_bones` runs per tick per board. Hand easing uses the simulation's step (`last_step_s`), and snapping after gaps/resets is handled (good). No controls/controller/skipper reads. Tests do not write the player's settings (temp file).
5. Low: lycra number always 7 (`sailor_lycra.gdshader` default, nothing sets it).
Track R (rig_flex.gd, rig_visuals.gd, shaders, effects.gd, force_arrows.gd)
1. Medium, `rig_flex.gd` `_update_stall` and `effects.gd` `_update_tufts`: read the private `sail._strips` (and `_strips.attached`, `.eta`) of the physics; breaks if renamed. A public getter is a physics change, so a decision.
2. Low-medium, `rig_flex.gd` belly: eased by `strip_twist_lag_s`, a lag borrowed from the twist (comment says so); estimates labelled.
3. Low, `effects.gd` `_update_tufts`/`set_tufts`: builds new packed arrays and an ImmediateMesh surface every tick while the load view (F3) is on (debug only); `leech_point/leech_stream` do string `cloth_value()` lookups per strip (debug only). `_flip_battens` eases by sim dt with a snap after a long step; both tacks are handled by `target_side`; `_send_batten_sides` writes a shader array only while flipping. `_read_leech` runs once at build.
Track B (sailor_lycra.gdshader, sailor_hands.py, sailor_kit.py, pose view, tests)
1. Low-medium: `sailor.glb` is now 1.33 MB (was 1.06) and about 36 000 triangles with the kit; 21 boards are about 750 000 triangles of sailors: needs the far-board LOD in wave 3.
2. Low: the lycra shader numbers: `front_number_height_m` etc. are fixed metres, tied to the 1.75 m model; the sailor's height scale is applied to the whole model so it holds, but build variety would break it. Number sizes are labelled estimates.
3. Low: `sailor_lycra.gdshader` uses `cull_disabled` and a per-fragment digit mask on the whole vest; cheap but at 21 boards it is overdraw on both faces. Tests cover bones, hands, kit parts and the UV2 coordinate; the GPL add-on code is not committed.
