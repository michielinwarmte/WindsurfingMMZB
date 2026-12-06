# The realism suite: the game's board set beside the videos

Made on 5 December 2026 after Michiel's review of the tail fix ("It should not only be about falls, but about realism
how the board acts. Really try to get this correct by comparing the video analysis to the game. Setup a proper test
suite for this"). It is the yardstick for the board's behaviour from now on: a change to the physics is run through
it before and after, and the two reports are compared row by row.

## What it does

It sails a fixed list of rides in the game's own physics, with the player's own controller and a gamepad whose
triggers and sticks a script holds, and writes down every tick of every ride. Then it works out, for each ride, the
same numbers that were read from the videos, and sets them side by side.

    tools/realism.sh --run=<name> [--starts=0,1,2] [--jobs=8] [--only=<ride,ride>] [--compare=<earlier run>]

About 10 minutes for everything on 10 cores. The report is `.sim_output/realism/<name>/report.md` (a table per group),
with `report.json` (the same as numbers), `rides.csv` (one line per ride and start) and every ride's trace in
`traces/`. `--compare` adds the earlier run's number to every row. The exit code is 1 when a strict row fails.

One ride by hand, for a closer look (every option is in the script's header):

    tools/godot.sh --headless --path Game -s res://dev/realism_run.gd -- --sea=spot --wind=28 --tack=out \
        --press=lt:1:8:20 --trace=/tmp/ride.csv

## The rides (`tools/realism/cases.json`)

| Kind | Rides | What they are |
|---|---|---|
| Flat water | `flat20_mid`, `flat30_race`, `flat20_default` | The game's open water with the waves off |
| The game's open sea | `open18_mid_up`, `open20_mid`, `open23_race`, `open28_race`, `open35_race`, `open20_default` | The medium chop of the settings |
| Max's new waves | `sota20_out_mid`, `sota20_in_mid`, `sota25_out_c25`, `sota28_out_race`, `sota28_in_race`, `sota35_out_race`, `sota35_in_race`, `sota20_out_default` | Sotavento (`maps/sotavento/spot.tres`), its own sea built for the wind: going out against the waves and coming back in with them |
| Michiel's own setup | `michiel_open18` | His saved settings of 5 December (129 l, 9.0 m², the 42 cm fin, 18 kt, medium chop): `tools/realism/settings_michiel_5dec.cfg` |
| The rider presses | `back_*` (LT, the weight to the back, full and half, at speed and from the start), `front_*` (the stick forward), `ease_*` (RT let go), `full_*` (RT held all the way in) | The same waters, with one press for a few seconds in the measured part |

The gear is Max's chart for the wind (117 l with 7.4 m² at 20 kt, 97 l with 5.7 m² at 28 kt and so on, a 90 kg rider),
plus the game's default gear and Michiel's own. Every ride is sailed from three starts (the wind's and the waves'
random seed), 60 s to settle and 40 s measured.

## The rows, and where each number comes from

Every row has the real number, a tolerance, its source in words, and whether it is strict. **Strict** rows are those
with a measured number or a plain statement from the team behind them; a failing strict row is a defect. The others
are estimates, kept in sight but not counted as failures.

| Group | Rows | Source |
|---|---|---|
| What a planing board does not do | the tail's bottom clear of the water (at most 2 % of the time), the nose's bottom in the water (at most 1 %), the hull in the air, falls on a straight course, the share of the time planing | Videos 04, 06 and 07 (side and front views): in every frame the tail is in the water and the nose clear; the riders do not fall on their straights |
| The ride beside the videos | the wet length (0.60 ± 0.15 m), the trim (about 3°), the nose's height (20 to 25 cm), the pitch's fast spread (1.5 to 1.9°), its middle 90 % (±2.5°), its rhythm (about 1.5 Hz), where the board turns about (near the tail), the heel (within 5°), the rig's rake (31°) and lean (24°), the legs' travel (1.6 to 3.0 cm) | Videos 04, 06, 07 and 08 as measured in `Documentation/reports/video/` (`side_pitch.py`, `pose_track.py`, the frame readings); the same definitions as `tools/video/reality_check.py` |
| The speed on the water it sails | 30 to 35 kn on the videos' gear, 27 to 30 kn going out and 35 kn and more coming in at Sotavento | Max, 26 November 2026 (Q53) |
| What the board does when the rider presses | the weight to the back lifts the nose, keeps the tail in the water, does not make the board dive or bounce; the front foot lowers the nose; a sail let out does not rear the board; a sail held full in keeps the tail in | Michiel, 5 December 2026 ("the tail of the board get bounced out of the water. The rotation point of this bounce especially is not correct ... In real life putting too much pressure on the backfoot makes the nose fly out too much and catch wind itself"); Max, 3 December 2026 ("when planing the tail of the board lifts up ... sheeting in") |
| The rider's balance (added with the fix of 5 December) | the hands' pull as a share of what the rider's weight and feet balance (at most 1, strict); the harness line's force per kilogram of rider (9.2 N/kg), the share of the rider's weight that hangs on the boom (68 %), how far the centre of mass is out from the feet (1.03 m) | Statics; Gourlay & Martellotta 2011, section 6.5 (the hiked sailor's righting moment is the limit when planing); Hanke, Boards 2015 ("the max sailforce is about 35-40% of the weight of the sailor ... Otherwise the sailor would catapult"). The three numbers: video 07, four frames, the rider's joints read by eye and the forces from the balance about the feet (`tools/video/sailor_forces.py`, 26 November 2026); estimates, not strict. For comparison Walls & Gale 2001 measured 4.9 N/kg in the harness line on average over 12 to 30 kn (one expert sailor, 6.5 and 5.0 m2, not hiked flat all the time) |

How the numbers are worked out (`tools/realism/suite.py`):

- Only the ticks on which the board planes count (the rider up, `planing_ratio` at least 0.5, 6 m/s or more), except
  for the falls and the planing share themselves.
- "Fast spread" is what the video analysis calls it: the value minus its own 1 s moving average, then the standard
  deviation. The middle 90 % and the rhythm (the upward zero crossings per second) are of the same fast part.
- The tail is "clear of the water" when the bottom at the tail's centre is more than 5 mm above the water under it
  while some of the hull still touches. The nose is "in the water" when the bottom at the nose is below it.
- The point the board turns about: the fast changes of the tail's and the nose's height above the water give the
  board's small turns and how far the tail moves with them; the tail's movement per radian is the distance from the
  tail to the point it turns about.
- A press row compares the seconds of the press with the seconds before it.
- "The most" of a ride (the pull's share) is its 95th percentile over the planing ticks, so one jolt does not decide.
- The share of the weight on the boom is the up force at the hands over the rider's weight; the centre of mass out
  from the feet is the body's distance from the feet across the board.

## What it cannot tell

How the board feels to sail, and how it looks. The videos' own limits are in their reports (one rider, one spot,
angles read from a moving camera). The speeds are Max's words, not a measurement of the videos. The rows marked as
estimates say so in the report.

Known limits of the suite itself:

- The rider is a script: RT follows the trim meter's middle (a skilled hand), the stick holds the course, and the
  presses are fixed. A person may sail a wave differently.
- After a fall the board is started again where it lies; in a rough sea a ride can come back on the other tack and
  leave its course (one of 87 rides did in the run `bal2`: Sotavento at 35 kt, start 1, which then sailed where
  there are no waves). Its numbers are still averaged in; the falls row shows such a ride.
- A press row on flat water can read "nothing happened" for a good reason: on flat water the rider's technique
  already has all the weight on the back strap, so LT has nothing to add there (`back_nose_up` on the two flat rides).

## The runs so far

| Run | What | Strict rows passing |
|---|---|---|
| `base_5dec` | `physics/tail-fix-swell` as merged (yesterday's fix plus Max's new waves), before today's work | 27 of 101 |
| `bal2` | The rider's balance (spec 17.18): a pull the weight cannot hold lifts the body; the hands hold what the body balances | 49 of the same 101; 67 of 119 with the new strict row (the pull within the balance: 18 of 18) |

The arms of the waves (spec 17.19), each on the 22 sea and flat rides from three starts, beside `bal2` (53 of the
same 102 strict rows); falls flat / open sea / Sotavento:

| Run | What | Strict rows | Falls |
|---|---|---|---|
| `bal2` | the game as committed (17.18) | 53 | 0 / 4 / 18 |
| `t16`, `t8`, `off` | the rider rides through the chop's shaking (`bounce_tolerance_dps` 16, 8, 60) | 48, 49, 48 | 1 / 6 / 12, 1 / 9 / 19, 0 / 8 / 16 |
| `t16a3` | the same with the nose let up in chop (`running_trim_rough_fast_deg` 3) | 50 | 4 / 7 / 16 |
| `carry0`, `air` | the launch's lock off, or only in the air | 48, 54 | 0 / 5 / 21, 0 / 3 / 20 |
| `mom`, `airmom` | rule 1: the rider who joins brings their own turning | 56, 54 | 1 / 4 / 16, 0 / 3 / 19 |
| `roll`, `rollmom` | rule 2: the kit rolls as one in the air (and with rule 1) | 52, 52 | 2 / 0 / 9, 2 / 0 / 15 |
| `rollmom_a3` | both rules, the nose let up in chop | 53 | 5 / 6 / 16 |

Six more starts of the four flat rides (`flat_off`, `flat_mom`, `flat_roll`, `flat_rollmom`): flat water at 30 kt
falls in 1 of 9 starts with the switches off, 4 with rule 1, 5 with rule 2 and 5 with both; the other flat rides
never fall.

The newest numbers are in [PROGRESS.md](PROGRESS.md).
