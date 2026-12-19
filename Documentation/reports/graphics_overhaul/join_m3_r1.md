# Join of milestone 3, repair round 1 (19 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`. Pattern: `join_m3.md`. Base: `247d430`.

## Merged (no conflicts, `--no-ff`, in this order)
1. `5eebf6f` track R repair round 1 -> `6c1bfe9`.
2. `6058859` track S repair round 1 -> `732c51d`.
3. `ca5af2a` track F repair round 1 (holds the kit's round 2 `0822416`) -> `8ae3796`.
4. `9671537` the kit's repair round 3 -> `69462ea`.
No file was edited by hand.
Forbidden files: `git diff --stat 02d061e HEAD -- Game/sim Game/race Game/net Game/maps Game/config` is empty.

## The sail rebuild (commit `71e576a`)
`build_gear_models.py --only=sails` and `build_rig_models.py` both ran, exit 0.
Changed: 37 panel pictures (36 brand sails + `Game/assets/models/sail_panels.png`), all committed.
No `.glb` changed, no default board, boom, mast or fin model changed, no `.import` or `.uid` file was new.
`gear_set.json` showed only line endings: put back with `git checkout`.
Godot import ran twice (the cache had been removed): exit 0, 0 `^ERROR`, 0 `SCRIPT ERROR`.

## Checks and tests
- `tools/check.sh`: 649 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=6`: 1504 tests, 1503 passing, 1 failing (2.8 min): the known red
  `test_left_in_the_middle_the_board_sails_exactly_as_before` (`test_feet_press.gd`). No other red. (m3: 1503; 1 new.)
- Engine errors in `.logs/tests/part_*.log`: `^ERROR` 6, `SCRIPT ERROR` 0. Nothing new: the same three as `join_m3.md`
  (NeuralNet layer/inputs, NeuralNet no layers, `sail.no_such_number`) plus 3 more of the tests' own expected messages,
  for example "The course 'Old lake course' is in Swiss coordinates: it needs its map to be placed."
  (part_8.log is an old file.) Screenshot runs print "Couldn't get Vulkan surface capabilities" lines (the window); the pictures came out fine.

## Six pictures (`.screenshots/overhaul/m3r1_join/`, JPG, 1200 frames, autopilot, HUD off, settings files from `.sim_output/join_m3/`)
1. `m3r1_1_open_18kt_stbd.jpg`: open water 18 kt, follow camera, nielstrots 7.4: black sail with red battens, MMZB patch, orange tip at the foot; yellow vest, white helmet, hooked in. Wrong or odd: the sail is seen nearly edge-on, so the film cannot be judged; the harness line is thin and hard to see.
2. `m3r1_2_open_18kt_port_lee.jpg`: port tack from 90 deg, orbit camera, same sail seen from the other side: orange swirl panels showing through, black leech and mast; sailor small. Wrong or odd: the sailor is tiny and half hidden; far-side prints cannot be judged at this size.
3. `m3r1_3_open_24kt_close.jpg`: 24 kt, point9 6.8, orbit camera: grey film with clear windows, pink batten ends, MMZB box. Wrong or odd: the sailor is hidden behind the sail; the camera is far, not close.
4. `m3r1_4_sotavento.jpg`: Sotavento, nielstrots, follow camera: black sail with red-orange swirl, sailor with helmet, harness line to the boom. Wrong or odd: the sail leans very far and is seen thin; the leech tip looks squared off.
5. `m3r1_5_lake.jpg`: Lake Silvaplana, point9, follow camera very close: the film lets the mountains through, number box and brand text (mirrored from this side) show; the sailor is partly behind the sail, helmet and vest visible. Wrong or odd: the mirrored brand text and the camera sitting this close.
6. `m3r1_6_course_12kt_default_sail.jpg`: 12 kt, default sail, course t1_loop, follow camera: red-violet sail with a window, MMZB patch, battens as thin lines, sailor upright with hands on the boom. Wrong or odd: the masthead looks cut off by the picture edge, not by the sail. No AI boards (none by option).
I compared none with the real frames in `.sim_output/stance_ref/` or `sail_ref/`; these are what I see, not a match check.
My first run of the six used relative `--settings=` paths, which the game ignored (wrong wind and sail); I took them again with absolute paths.

## Not verified
- Any match against real frames; 21-board frame cost (no capture set, no `--measure`); AI boards in a picture.
- Motion (fall, gybe, flip): no sequences taken.
