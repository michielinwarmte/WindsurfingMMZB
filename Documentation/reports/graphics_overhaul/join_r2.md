# Join of round 2 (19 December 2026)

Joiner: Sonnet. Branch `graphics/overhaul-18dec`. Pattern: `join_m3_r2.md`. Start head: `8995c93`.

## Merge
Three merges, `--no-ff`, all clean, no conflicts, in this order:
- `91e0326` physics/rig-rake-study-19dec (documents, `Game/dev/yaw_budget.gd`, `figure_stance.gd`) -> `137bbc9`
- `61c8972` graphics/r2-sail (gybe flip pace, `drawn_rig.gd`, tests) -> `e23d51f`
- `e19d656` graphics/r2-figure (head upright, stance probe, dev-view options; seat trials OFF) -> `2d3f70d`
- Forbidden files: `git diff --stat c573829 HEAD -- Game/sim Game/race Game/net Game/maps Game/config` printed nothing.

## Checks and tests
- Godot import: exit 0, 0 `^ERROR`, 0 `SCRIPT ERROR`. It made one new untracked file, `Game/dev/yaw_budget.gd.uid`; committed with the report (a uid file, not a game change).
- `tools/check.sh`: 651 files, 0 failed.
- `tools/test_parallel.sh unit --jobs=8`: 1509 tests, 1508 passing, 1 failing (1.6 min): the known red `test_left_in_the_middle_the_board_sails_exactly_as_before` (`test_feet_press.gd`). Nothing else.
- Test logs: `^ERROR` 4, `SCRIPT ERROR` 0. The four are the tests' own expected ones (NeuralNet layer/inputs, NeuralNet no layers, "No physics number sail.no_such_number", "Old lake course ... Swiss coordinates"). Round 1 had 6; none is new.

## Pictures (`pictures/showcase/r2/`, 1600 x 900 JPG, savanna_slalom_7_5 brand sail via my own settings file, 18 kt, no waves)
1. [01_player_camera_18kt_autopilot.jpg](pictures/showcase/r2/01_player_camera_18kt_autopilot.jpg): the follow camera from behind, autopilot, planing, spray trail. The sailor is small, the sail tall and thin; the head looks upright. The status panel and compass are on (`--hud=0` did not hide them).
2. [02_player_camera_18kt_own_controller.jpg](pictures/showcase/r2/02_player_camera_18kt_own_controller.jpg): the same with the player's own controller, hands-off. The board is close to head-on, the sail seen from the front; status says "luffing" with a full HUD. Wrong: this is not a sailing state, the board has turned toward the wind; it does not show the same sailing as picture 1.
3. [03_lake_player_camera.jpg](pictures/showcase/r2/03_lake_player_camera.jpg): Lake Silvaplana, mountains behind, sail seen from behind and to the side. I used `--autopilot=1` here (the status says "displacement", not planing). The sail fills the frame and is cut at the top.
4. [04_gybe_mid_flip.jpg](pictures/showcase/r2/04_gybe_mid_flip.jpg): rig view, `--manoeuvre=gybe`, savanna sail, 3.6 s after the start, from starboard. The sail has pale upper panels and darker lower ones, which may be the flip passing from the top down, but I could not confirm it was mid-flip: the timing differs run to run and I did not get the rig's own flip numbers. Treat it as "near the gybe", not proven.

## Not verified
- Picture 4 as a true mid-flip; 2 and 3 as the player's real play (hands-off sailing ends luffing; lake uses autopilot).
- No picture compared with a real frame; these are what I see.
- Motion, frame cost, the seat trials (OFF).
