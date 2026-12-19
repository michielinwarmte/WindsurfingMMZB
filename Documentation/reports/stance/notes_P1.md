# Package P1: the builder's notes

The plan: [PLAN.md](PLAN.md), section 6, package P1 (steps 1, 2, 3 and 5; step 4, the handling runs, and step 6,
the play folder, are other agents'). Branch `physics/stance-p1` (from `stance/candidate` at `fa54a89`), folder
`WindsurfingMMZB-graphics-figure`. Builder: Claude Opus 5.5 (the plan's "A"), 19 December 2026, unattended.

## Step 0: the "all off is 0906d09" guard, extended before any code

P0's physics reviewer named its limit: the six runs miss the race fleet's steering, the port tack and other gear.
`test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09` (`Game/tests/unit/test_stance_candidate.gd`)
now sails four more runs, recorded at `fa54a89` (its `Game/` sails as `0906d09`), the same fingerprint (20 numbers
as the exact bits of their 64-bit floats), 8 s from rest, beam reach:

| Case | what | speed (m/s) | heading | rig lean (deg) |
|---|---|---|---|---|
| 18 kt fleet | a board built as `RaceRunner` builds an AI board (own config copies, stepped by the runner, `PlayerController` with `AiHands`, the hands holding TWA 90 by `LearnedSkipper.steer_toward_twa`, push 0.75) | 9.441 | 177.60 | 16.78 |
| 18 kt player port | the player's controller hands-off, port tack (heading 0) | 9.935 | 7.27 | -9.97 |
| 24 kt player 97_5.7 | the player's controller on `pj_new_sealand_slalom_97` + `gg_sails_slalom_5_7` | 11.488 | 173.07 | 9.53 |
| 24 kt fleet 97_5.7 port | the fleet's steering on that gear, port tack | 10.781 | 2.26 | -8.46 |

Recorded with `tools/test.sh unit -gselect=test_stance_candidate` (the table empty, the printed lines copied in by
a script), then run again with the table filled: 4 of 4 tests pass (two runs, identical bits).
