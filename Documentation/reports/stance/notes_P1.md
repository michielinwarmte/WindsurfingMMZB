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

## Step 1: the switch, the player's helm split into the slow trim and the quick correction

`StanceCandidate.player_rake_first` (bool, off) and `player_rake_first_share` (0 to 1, 1.0; no effect with the
switch off), read through `StanceCandidate.rake_first_share()` (a method, so no engine lock on a worker thread).
`PlayerController._steer_at_rate` (the course hold, the key turns, a tack's carve): with the switch on the trim may
run to 2 (the rake's range, then the tilt's), `head_up` = trim + quick part, and `_hold_rake_first()` hands it to
`Helm.hold_rake_first` with the quick part (plus (1 - share) of the steady part) as the correction: the steady helm
goes into the rake up to its stop, the quick part and the rest into the tilt. While pivoting, `Helm.steer` as
before; in the air both parts held as `helm_right` was; the rail and the legs unchanged. Off: the old code in the
`else` branch, untouched. The full description: PHYSICS_SPEC.md section 17.21 and the tuning log's row.

Choices:

- **The switch reaches the race fleet's boards too** (the lead's word; architecture rule 7): they steer through a
  `PlayerController` with `AiHands`. Said in the field's doc comment and in the spec. The autopilot is left alone.
- **No change to `Game/sim/helm.gd`**: the split and the share are made in the controller and handed to the
  existing `Helm.hold_rake_first`; share 0 gives `Helm.steer`'s rake and tilt by the same formula.
- **The old patch** (`head_up_by_rake.patch`) overwrote the tilt after `Helm.steer` with its own state; this keeps
  the autopilot's function instead, so the rake and the tilt come from one rule.
- **The switch is read from the controller's own copy**, so `--stance.player_rake_first=1` on the command line is
  the way to switch it (the `--stance.` group of `PhysicsOverrides` sets the simulation's copy only).

New test (`test_stance_candidate.gd`, 20 s from rest, 18 kt, default gear): rake / tilt / the rig's lean, off -> on:

| Case | off | on |
|---|---|---|
| player, starboard | 0.39 / -0.39 / 10.7 | 0.73 / -0.02 / 21.4 |
| fleet (AiHands), starboard | 0.40 / -0.40 / 10.5 | 0.71 / 0.01 / 21.7 |
| player, port | 0.41 / 0.41 / 9.8 | 0.68 / -0.02 / 21.8 |
| player, share 0.5 | | 0.53 / -0.27 / 14.3 |

`tools/test.sh unit -gselect=test_stance_candidate`: 5 of 5 pass (the ten bit-for-bit runs too);
`tools/check.sh`: 655 files, 0 failed.
