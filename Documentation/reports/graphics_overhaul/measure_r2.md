# Round 2, track M3: the cost of the detailed sailor with 21 boards

Taken 19 December 2026 on the release build of `graphics/r2-play` (from 5e1d349), `tools/fleet_measure.sh
--sizes=20 --seconds=15 --settings=<file>`: the lake-less T1 loop race, the player's board and 20 AI boards
(21 boards), silent. Settings: the lake race file of the play folder, with `[graphics] detailed_sailor`
true or false. Six runs taken in turns (on, off, on, off, on, off), median of three. The graphics card's
time is the engine's `viewport_get_measured_render_time_gpu` of the main view (the rig view's number is
not used); it reads 2.5 ms, not 0.00, so the display was awake.

**The PC was not quiet.** Another agent's headless Godot (physics tests in another folder) started during
the runs; the frame rate (7 to 12 fps) is the AI boards' physics running behind (5 to 8 physics ticks per
frame), not the picture. Read the frame rate as "busy PC", not as the game's speed.

| | Before round 1 | Detailed sailor off | Detailed sailor on |
|---|---|---|---|
| Boards' picture time on the processor (drawing + frame setup), median ms | not in baseline.md (it has no fleet frame) | 1.18 | 1.20 |
| The frame's scripts, median ms | not in baseline.md | 0.80 | 0.85 |
| Graphics card, median ms (runs) | not in baseline.md (the rig view's 4.9 ms is not valid) | 2.51 (2.51, 2.49, 2.51) | 2.53 (2.53, 2.57, 2.51) |
| Frames per second with 21 boards, median | not in baseline.md | 10 | 7 |
| Triangles drawn a frame (runs) | not in baseline.md | 899k, 806k, 849k | 855k, 982k, 825k |

"Off" is the old capsule sailor but still round 1's sails: baseline.md holds no fleet number, so there is
no true "before round 1" figure here.

**Is the detailed sailor's extra cost with 21 boards above 1 ms? No: the difference is 0.02 ms on the
processor and 0.02 ms on the graphics card, inside the run-to-run spread (0.08 ms).** Caution: the triangle
counts do not separate the two settings either (they vary with where the boards are in each run), so this
measurement does not prove that the switch changed the 20 AI boards' figures. The frame rate difference
(10 against 7) is the busy PC and the physics catch-up, not the sailor.
