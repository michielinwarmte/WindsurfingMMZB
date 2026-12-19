# Join of milestone 3, repair round 2 (19 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`. Pattern: `join_m3_r1.md`. Base: `e8b6892`.

## Merge
- One commit, `--no-ff`, no conflicts: `8704642` (track S repair round 2: battens on their own line, the prints' places, film keeping its colour) -> `175f2f2`.
- It holds the rebuilt savanna sail models and the 37 sail pictures. No Blender rebuild was run. Nothing from `graphics/sailor-figure` was merged.
- Forbidden files: `git diff --stat 02d061e HEAD -- Game/sim Game/race Game/net Game/maps Game/config` is empty.

## Checks and tests
- Godot import (run twice): exit 0, 0 `^ERROR`, 0 `SCRIPT ERROR`. No `.import` or `.uid` file changed or was new.
- `tools/check.sh`: 649 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=6`: 1504 tests, 1503 passing, 1 failing (2.8 min): the known red `test_left_in_the_middle_the_board_sails_exactly_as_before` (`test_feet_press.gd`). Nothing else.
- Engine errors in `.logs/tests/part_*.log`: `^ERROR` 6, `SCRIPT ERROR` 0. Same as `join_m3_r1.md`, nothing new.

## Twelve pictures asked, eleven kept (`pictures/showcase/m3/`, 1600 x 900 JPG, game pictures only, detailed sailor on, HUD off except 01-03)
1. [01_player_open_18kt.jpg](pictures/showcase/m3/01_player_open_18kt.jpg): player camera, open water 18 kt, savanna 8.0, status says planing. Wrong: seen from behind the sailor is small; the sail leans far.
2. [02_player_lake.jpg](pictures/showcase/m3/02_player_lake.jpg): the lake, s3kauai 7.6, planing, mountains behind. Wrong: the sail leans far and is seen thin; the sailor is small.
3. [03_player_sotavento.jpg](pictures/showcase/m3/03_player_sotavento.jpg): Sotavento, s3kauai 7.6 on port tack, planing. Wrong: the sailor's back arm is bent and tight, the body is a stiff line.
4. [04_stance_side_18kt.jpg](pictures/showcase/m3/04_stance_side_18kt.jpg): sailor from the side at 18 kt, hooked in. Wrong: stiff straight plank body, bent arms; the mast top is cut by the frame.
5. [05_stance_ahead_18kt.jpg](pictures/showcase/m3/05_stance_ahead_18kt.jpg): from ahead at 18 kt. Wrong: the face is mannequin-like and the head looks back over the shoulder.
6. [06_stance_side_24kt.jpg](pictures/showcase/m3/06_stance_side_24kt.jpg): from the side at 24 kt, port tack. Wrong: leans back more instead of tucking in; the mast top is cut by the frame.
7. [07_feet_in_straps.jpg](pictures/showcase/m3/07_feet_in_straps.jpg): both feet close, boots at the straps, fin below. Wrong: the feet sit beside the strap loops, not clearly under them.
8. [08_head_and_harness.jpg](pictures/showcase/m3/08_head_and_harness.jpg): left, helmet, face and harness bar with lines; right, hands on the boom and the face. Wrong: the hook is small and hard to see; the face is mannequin-like.
9. [09_sail_backlit_savanna.jpg](pictures/showcase/m3/09_sail_backlit_savanna.jpg): savanna 8.0 from windward, sun behind the masthead, light through the film. Wrong: the sailor is small; the glow at the masthead is a strong bloom.
10. [10_sail_leeward_see_through.jpg](pictures/showcase/m3/10_sail_leeward_see_through.jpg): point9 7.8 from leeward, sailor and sea through the clear panel. Wrong: the sailor is a faint ghost, and the sail stands very upright for a planing board.
11. [11_three_brand_sails.jpg](pictures/showcase/m3/11_three_brand_sails.jpg): s3kauai, point9 and tripletone side by side, battens and prints visible. Wrong: the boom ends are cut at the tile edges; the sail stands upright.
12. Fleet: left out. Two tries (`--course=t1_loop` with six AI skippers, `--spawn=line`) showed only the player; the AI boards were far off or not in view.

## Not verified
- No picture was compared with a real frame; these are what I see.
- Hook and harness line detail (08), motion, a fleet picture, frame cost.
- Free space on C: at the end: 3.3 GB. My PNGs were deleted.
