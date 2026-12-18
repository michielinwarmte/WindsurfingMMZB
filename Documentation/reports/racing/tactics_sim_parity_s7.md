# Session 7: do the training world and the game agree? (parity, 18 December 2026)

Written at the end of session 7 of the slalom AI plan (SPEC.md 12.3). Nothing was tuned and nothing in `Game/sim/` was
touched. The three tests were run once, on the default board card of 18 December 2026 (the provisional one).

## In one paragraph

Two of the three tests are green with a lot of room: the game and the fork turn the same situation into the same 89
numbers (largest difference 3.7e-7, the limit is 1e-4), and the game's network and the Python network give the same 8
outputs (largest difference 3.6e-7, the limit is 1e-5). The third test is RED: sailing the same string of intents from
the same drop, the fork's board is within 10 m of the game's board after 30 s in only 3 of 9 cases (the worst is 59 m).
The biggest cause is the gybe at 18 and 24 kt: the card's gybe numbers (a fall every time at 24 kt, little speed kept)
do not match what the game's board does in these runs. The rest is the first-order board being a little slow to get
onto the plane and having no speed loss in turns. This matters for training: a brain trained in the fork will learn the
fork's gybe, which is much worse than the game's at 18 to 24 kt.

## Test 1: the inputs (89 numbers) from real situations

What was compared. Godot sailed four slalom starts (open water at 14, 22 and 26 kt on the PD3 template at 50 %, and the
lake's iQFOiL PD3 at 14:30, 16.9 kt), each with 3 learned boards in the intent mode (a random brain with two hidden
layers of 64, rules and wind shadows on, countdown 30 s, 30 s after the gun), and froze a situation of each board every
3 s, 255 situations in all (plus a first short trial at 18 kt that is not counted). Each situation record (SPEC 6.2) was
written as JSON next to the 89 numbers the game made from it. `obs.py` (float64) made the 89 numbers from the same record
and each was compared.

Result: GREEN. The largest difference over all 255 x 89 numbers is 3.7e-7 (limit 1e-4); no situation is above the limit.
The 65 inputs not listed below are equal to better than 1e-9.

| Input | Largest difference |
|---|---|
| line_place | 3.7e-7 |
| over_line | 1.9e-7 |
| nb1_forward | 1.5e-7 |
| nb2_right | 1.2e-7 |
| nb1_right | 1.0e-7 |
| line_margin_s | 9.5e-8 |
| next_time_s | 6.0e-8 |
| nb2_shadows_me | 5.4e-8 |
| nb1_shadows_me | 4.5e-8 |
| every other input | below 5e-8 |

The differences are the game's 32-bit vectors against the fork's 64-bit numbers (they are largest where a number divides
by a small distance, `line_place`). The worst situations are all on the lake (3.4e-7 at most).

Expected small differences: rule 18 did not come up (no two boards sailing to the same mark in these starts), and the
tack sign at -180 deg did not come up (no situation within 1 deg of dead downwind), so neither is tested by this run.

What this test does and does not show. It shows that the game's record, its function `TacticsObservation.build()` and
the fork's `observe()` agree on real records, including the lake's shore distances, neighbours, shadows and the
card. It does not show that the game gathers the record the way the fork's world would for the same physical state (for
example the wind 150 m ahead, or the rule judge's `others`): the fork has its own gathering and only the second step is
compared. Also thin coverage of states: in all 255 situations the board had not started (nobody crossed the line within
30 s of the gun with these random brains), none was fallen, none was in a gybe, none held back, and 135 were OCS. The
`started`, `in_manoeuvre`, `holding`, `penalty_owed` branches were therefore only covered by the 36 hand-made situations
of `test_tactics_observation.gd`, not by real ones. A second run with a brain that crosses the line and gybes would
close this.

## Test 2: the network

What was compared. One brain file (`windsurfing-brain-2` layout, 89 -> 64 -> 64 -> 8, tanh, random weights, made by
`tools/parity/parity_brain.py`) read through the game's strict `BrainLoader` and run in `neural_net.gd` on 20 random
inputs of 89 numbers; the same inputs through NumPy (float64, as the exporter's `forward()`) and through a flax network
(float32, the brain's weights put in its Dense layers, as the trainer's actor).

Result: GREEN (limit 1e-5).

| Pair | Largest difference over the 8 outputs |
|---|---|
| game against NumPy | 6.5e-8 |
| game against flax | 3.6e-7 |
| NumPy against flax | 3.3e-7 |

The intent chosen (the highest output) is the same in the game and NumPy for 20 of 20 inputs. The brain was written by
my own few lines in the exporter's layout (see "what was not done"); the game's strict loader accepted it, which checks
the layout.

## Test 3: the behaviour from the same drop

What was compared. The same string of intents every 0.5 s for 60 s, three scripts, sailed from the same drop (the origin,
at rest, 100 deg off a steady wind from 270 deg, starboard tack, flat sea, no gusts, no shifts) at 14, 18 and 24 kt, in the
game (the real board and controller with the intent driver, `Game/dev/parity_behaviour.gd`) and in the fork's board
(`board.py` with the card; the gybe drawn as "stays planing", `u = 0.99`). Script 1: full power, bear away to 130,
hold back at 16 s, full power at 22 s, gybe at 34 s. Script 2: head up to 70, bear away to 115, hold back at 28 s, bear
away to 130, gybe at 44 s. Script 3: bear away to 145 in steps, gybe at 18 s, head up, hold back, gybe at 52 s.

Result: RED. Position gap after 30 s (limit 10 m):

| Script | 14 kt | 18 kt | 24 kt |
|---|---|---|---|
| 1 | 4.0 m | 12.7 m (red) | 23.8 m (red) |
| 2 | 15.8 m (red) | 18.6 m (red) | 27.4 m (red) |
| 3 | 8.5 m | 9.8 m | 59.2 m (red) |

Gaps after 60 s: 8 to 117 m. Mean speed gap 0.4 to 2.5 m/s (largest single gap 9.2 m/s, in a gybe); mean heading gap 3 to 11 deg
(largest 61 deg, again in a gybe). The full 0.5 s traces and every 4 s are printed by `parity_behaviour.py compare`.

What accounts for it, from the traces (not tuned, not fixed):

1. **The gybe, at 18 and especially 24 kt (the biggest cause).** The card's gybe numbers for flat water at 24 kt say
   `fall_share` 1.0, `kept_share` 0.05 and slowest speed 0.002 m/s (14 kt: every gybe drops off the plane, kept 0.19; 18
   kt: kept 0.22). So every fork gybe at 24 kt ends with the board at rest or near it (speed 0.00 to 0.44 m/s, heading
   exactly 30.0 or 150.0). In the game, 4 gybes at 24 kt (scripts 1, 2 and 3 twice) had no fall at all (0 falls in all 9
   runs) and the board kept 5 to 7 m/s. The gap jumps 25 to 50 m in one gybe at 24 kt and 10 to 25 m at 18 kt.
   Either the card's gybe block is wrong for this entry (it was measured from 115 deg; these gybes start at 125 to
   145 deg), or the provisional measurement is noisy at 22 and 26 kt (the card's note says the timing numbers of the
   chop and lake blocks are noisy; this is flat, which is called well measured, but the gybe block was pooled over 8
   gybes). Gybe timing also differs: at 18 kt the fork's heading is 103 deg at 36 s where the game's is 121 deg (the
   game's gybe turns a little slower early on).
2. **Getting onto the plane at 18 kt.** In the first 8 s the game reaches 10.2 m/s and the fork 7.5 m/s (script 1,
   18 kt; 5.2 against 3.9 at 4 s). That alone is 11 m by 8 s. At 14 kt and 24 kt the start is close. The fork's
   acceleration time constants (SPEC 4.3) come from the card's accel numbers, and at 18 kt `t_onset_s` is 2.5 s but
   `tau_1` is 12 s: the fitted first-stage constant is slow.
3. **Turns lose speed in the game and not in the fork.** After bearing away or heading up at 24 kt the game's speed dips
   (script 2, 24 kt, t=24 s: 10.6 against 13.6 m/s) where the fork's first-order board keeps it. Sailing 70 deg off
   the wind the game also runs 1 m/s slower than the fork's polar (11.1 against 12.2 m/s).
4. **Heading hold.** The game's heading wanders 2 to 4 deg from the wanted angle on a steady course (bow at 166 to 168 deg
   when 170 is wanted); the fork holds it exactly. A small but constant sideways drift.
5. Planing state: in script 3 at 24 kt after the first gybe the game is planing again at 28 s and the fork is not
   (`replane`): the fork needs its gybe's slow exit to speed up again.

Not compared: the time the start line is crossed (this test has no start line; a start would need the line and the
timed run of the rule skipper, not done) and the lake (the card's lake block is measured on even lake waves; the
game side of this test sails flat water only, so lake was not compared).

## What this means for training 1

- Inputs and network: nothing to fix. A brain trained in the fork reads the same numbers in the game, and the game
  computes the same outputs.
- The fork's board follows the game's board in the straight and the turns to a few metres per 10 s at 14 kt, and worse
  at 18 and 24 kt. The gybe is the part to look at before trusting a trained brain at 18 to 26 kt: the fork's gybe
  there ends at rest, the game's does not. A brain trained against it will learn to avoid gybing at 22 kt and above, or to
  gybe only when nothing else is possible, and it will make a different start from what the game allows. At 14 kt
  the fork and the game agree to 4 to 16 m after 30 s, which is the order of the 10 m limit. The lead decides; the
  likely work is a re-measurement of the gybe block at 22 and 26 kt on gybes entered at 110 to 145 deg (session 11
  already plans 100 gybes per block) and a look at the fork's `tau_1` at 18 kt.

## What was not done and what could not be checked

- The line crossing time (no start line in the behaviour test) and the lake in the behaviour test (waves).
- Situations after the start, in a gybe, held back, or with a penalty, in the inputs test (see above); rule 18; the tack
  sign at -180 deg.
- The behaviour test has one drop (at rest, 100 deg) per wind and the gybe outcome drawn as "stays planing"; one fork run
  per case (a different draw would change the gybe: with u_off = 0 the fork would drop off the plane). Each game run is one
  sample of a board whose gybe can fall; no fall happened.
- The brain file of tests 1 and 2 was written by `tools/parity/parity_brain.py`, my own few lines in the exporter's
  layout, because the sandbox of this session refused to import `export_brain` (a permission block, not a fault of the
  module). The game's strict loader accepted it. Outputs are written under the scratchpad of the session
  (`tools/parity/out/` was refused as well); `run_parity.sh` writes to `tools/parity/out/` or `$PARITY_OUT`.
- How it feels to sail was not looked at; only numbers.

## Files

- `tools/parity/run_parity.sh` (all three tests and the tables), `parity_brain.py`, `parity_inputs.py`, `parity_network.py`,
  `parity_behaviour.py`.
- `Game/dev/parity_inputs.gd`, `parity_network.gd`, `parity_behaviour.gd` (Godot scripts, run through `tools/godot.sh`).
- No test was added under `Game/tests/unit/` (the existing `test_tactics_observation.gd` already compares 36 hand-made
  situations with `obs.py`).
- Run once on 18 December 2026 with `run_parity.sh`'s own steps run by hand (the same commands): inputs about 4 minutes,
  network 20 seconds, behaviour 3 minutes. Training of the start was running in the background at the same time.
