# Join of milestone 3 (19 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`. Pattern: `join_m2.md`. Base: `42de905`.

## Merged (no conflicts, in this order, `--no-ff`)
1. `2ca3692` track R wave 3 (sleeve, profile, twist and leech, masthead streamer, the flip) -> `a3e91e0`.
2. `cfd0b70` track S wave 3 (film and cloth, battens and seams, brand sails repainted) -> `3ff5251`.
3. `742fd25` track F wave 3 (feet in the straps, seated stance, each racer's look; holds `74e255c`) -> `5474dc5`.
No file was edited by hand.
Forbidden files: `git diff --stat 02d061e HEAD -- Game/sim Game/race Game/net Game/maps Game/config` is empty.
`Game/gear` has no changes at all since 02d061e.

## The sail rebuild
`tools/blender.sh tools/blender/build_gear_models.py --only=sails` ran (3 min 19 s). Afterwards `git status` showed only
`gear_set.json`, and only its line endings differed (`--ignore-cr-at-eol` empty): put back with `git checkout`.
No sail model or picture changed, so the committed models were already R's mesh with S's panels. Nothing to commit for the rebuild.
Godot import ran once (exit 0, 0 `^ERROR`, 0 `SCRIPT ERROR`); it made no new `.import` or `.uid` files.

## Checks and tests
- `tools/check.sh`: 649 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=6`: 1503 tests, 1502 passing, 1 failing (2.9 min): the known red
  `test_left_in_the_middle_the_board_sails_exactly_as_before` (`test_feet_press.gd`). No other red. (m2: 1480; 23 new.)
- Engine errors: `^ERROR` 6 in `.logs/tests/part_*.log`, `SCRIPT ERROR` 0. The three first distinct ones are the tests' own
  expected messages: "NeuralNet: a layer takes 3 inputs but the one before gives 1.", "NeuralNet: the brain has no layers.",
  "No physics number 'sail.no_such_number' to set." (part_8.log is an old file from an earlier run; it holds the known red too.)

## Six pictures (`.screenshots/overhaul/m3_join/`, JPG, `tools/screenshot.sh`, 1200 frames, autopilot, HUD off, own settings files in `.sim_output/join_m3/`)
1. `m3_1_open_18kt_stbd.jpg`: open water, 18 kt, follow camera from behind, nielstrots 7.4: black sail with red panels and a white logo patch, sailor in yellow vest, hooked in, feet in the straps. Looks right.
2. `m3_2_open_18kt_port_lee.jpg`: port tack, leeward side view, same sail: orange-to-red panel fade, white MMZB patches, battens as dark lines. Sailor hidden behind the sail. Nothing wrong seen; the sail is small in the picture.
3. `m3_3_open_24kt_close.jpg`: 24 kt, point9 6.8, close orbit camera: grey sail with clear windows, pink batten ends, Point.9 logo, sailor with helmet and number 7 on the vest, hands on boom. The leeward logos read mirrored (seen through the cloth); looks plausible.
4. `m3_4_sotavento.jpg`: Sotavento, nielstrots, follow camera: sail and sailor fine; displacement mode, turquoise water. Sailor leans well back.
5. `m3_5_lake.jpg`: Lake Silvaplana, point9, follow camera: the camera is very close, the sail fills the left half and the body is partly behind it. Sail looks good. Lake's own wind (18 kt) was used.
6. `m3_6_course_12kt_default_sail.jpg`: 12 kt, default red sail, course t1_loop: red sail with window and logos, sailor standing; fine. No simple option for AI boards (the race starts from the menu), so no AI in it.

## Review (I wrote none of it)
1. Medium, `figure_skeleton.gd` (about 430 new lines; the tick near lines 650-900): per board, per physics tick, many allocations (Vector3 sets, `Dictionary` in `stance_values` line ~159) and a harness copy `_harness_lines_copy` (line 1591) with 2 x LINE_POINTS `harness_line_point` calls and a new Array. At 21 boards this is the main new tick cost; not measured for 21.
2. Medium, `rig_flex.gd:204-207` and `effects.gd:549`: still read the physics' private `sail._strips` (`.attached`, `.eta`) and `sail._strip_on` (line 269). A rename breaks it silently. Same as m2 finding.
3. Low-medium, `windsurfer.gd:519-522`: `find_child("Footstraps")` and `get_node_or_null("Hull")` on the rig; build time only, but a model without those names gives no straps (check the fallback).
4. Low-medium, `figure_skeleton.gd:659-661,892`: the figure reads `sim.body.basis`, `sim.rig.basis`, `sim.sail.mast_direction()`, `sim.mass_model.feet_position_body(...)`. All reads; nothing in the figure writes back into `sim`. I found no write.
5. Low, `windsurfer.gd:508-512`: `_racer_seed` uses the name label, else the sail colour, so two boards with the same colour and no name get the same look; the player's own board stays on the kit's default.
6. Low, `skinned_sailor.gd:298,352`: `Time.get_ticks_usec()` now only runs when `measure_cost` is on (better than m2).
7. Low, `sailor_kit_part.gdshader` / `sailor_suit.gdshader` (+219 lines): heavier fragment work per board; overdraw at 21 boards not measured.
8. Low, `rig_visuals.gd`: `twist_shape`, `leech_open_for`, `leech_slack_for` are static and pure (good for tests); the doc comment at the top of the diff says the old pressure code is "kept for the tests", i.e. some dead code remains.

## Not verified
- 21-board frame cost (no capture set, no `--measure` run).
- AI boards in a race picture.
- The sailor's fall, gybe and the flip in motion (no sequences taken).
- The review is from diffs and greps, not a full read.
