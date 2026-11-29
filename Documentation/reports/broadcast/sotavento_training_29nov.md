# The AI training at Sotavento, night of 28 to 29 November 2026

Max, 28 November 2026, 23:15: "do the ai training on sotavento with 8 ai's and the waves ... stop tomorrow morning at 9"; then "no one trick pony's!!!", "20-30 knots for now 1-1,4 waves. high tide only. rest the same", "the spread of the field is also important. it needs to be close", "train on sotavento with the slalom x course".

Branch `ai/sotavento-28nov` (folder `source/WindsurfingMMZB-sota-train`, from `broadcast/on-sotavento` 4df1d80).

## How it was run

`python -I tools/heads/sota_suite.py` (new): event heats of the live week (`--event=sotavento_2026`, slalom X, eight AI sailors, the TV director and the commentary without the voice), headless at 60 frames a game second. Each job sails two heats in a row with the same skipper objects (the second heat is the game's R). Every job draws its own conditions, the same for every arm (so the arms are compared job by job):

| | drawn |
|---|---|
| wind | 20 to 30 kt, from 025 turned up to 20 deg either way; gusts in half the jobs, shifts (5 to 15 deg) in a third |
| waves | the spot's sea times 1.0 to 1.4 (crests about 1.2 to 1.8 m) |
| tide | high water only: 0.9 to 1.25 m above mean sea level |
| countdown | 60, 90, 120 or 180 s |
| sailors | another eight of the 64 each job (`--event_skip` 0 to 15), the race's dice |

Measured per heat: boards that lost a mark (a leg 30 s over the heat's middle board, or gave up), falls, the 4th board's time (the cut), and how close the field is (winner to 4th, boards home when the heat is decided). Speed: about 27 jobs (54 heats) an hour with 12 games at once, the PC at 100 % (Max: "if it needs 100 it needs it").

## What was found

**The conditions, not the sailors, decide mark 1.** In these conditions a third of all boards lose a mark (35 % in the base arm of the tune set, 36 % on the hold-out set), nearly all of them at mark 1 (96 of 113). It goes with the wind's direction:

| wind from (025 = the course's) | heats | boards lost at mark 1, per heat | winner to 4th |
|---|---|---|---|
| 005 to 015 | 49 | 1.7 | 17 s |
| 015 to 022 | 44 | 0.9 | 15 s |
| 022 to 029 | 16 | 2.2 | 19 s |
| 029 to 036 | 25 | 2.9 | 33 s |
| 036 to 046 | 38 | 3.6 | 47 s |

The wind's strength (20 to 30 kt), the waves (1.0 to 1.4) and the gusts made little difference. The course is laid for 025 (the reaches in 125 deg off the wind, out 105): with the wind veered to 040 the reach into mark 1 becomes a run at about 140 deg and the reach out a tight 85 deg reach. The fleet arrives at mark 1 together, deep, and must gybe onto a tight reach.

**What goes wrong there (one heat traced second by second, 27.8 kt from 036):** a board came in at 13 m/s, gybed 21 m before the mark, came out at 5 m/s, and while keeping clear of another board ("passing clear, keeping clear") headed up to 52 deg off the wind: off the plane at 4.5 m/s. From then on it never got speed again: back and forth near the mark, then "beating" at 1 to 2 m/s, 60 m from the mark, until it gave up. Four of the eight gave up before mark 1 in that heat.

## The trials (nothing switched on)

Paired sign tests, job against job (better / worse; p under 0.05 counts).

| Trial | Tune seed 1 (24 jobs) | Hold-out seed 1 (18 jobs) | Tune seed 2 (9 to 10 jobs, stopped at 08:45) | Verdict |
|---|---|---|---|---|
| `pass_keeps_mark_side` (new): near a mark the keep-clear turn may not cut inside it; slows instead | lost marks 14/8, cut 13/5 (p 0.10) | lost marks 11/6, cut 8/4 | lost marks 0/4 | chance; off |
| `keep_clear_by_passing` off | cut 14/2 (p 0.004), closer field 11/5 | cut 5/8, lost marks 10/5 | not run | did not hold on the hold-out; off |
| `--event_last_level=0.8` (the roster's last seed 0.8 instead of 0.55) | nothing (closer field 6/8) | not run | not run | no closer field; dropped |
| `--event_risk_share=0.5` (each sailor's risk half-way to a pro's 0.6) | not run | lost marks 11/4 (p 0.12), closer field 9/4 | lost marks 2/5, closer 1/4 | chance; off |
| `pass_keeps_planing` (new, from the trace): on a reach the keep-clear turn stays 70 deg or more off the wind; slows instead | not run | not run | lost marks 1/5, closer field 1/6 | worse; off |

Tune seed 2 stopped at 08:23, not at 08:45 as planned: my clean-up of the lake runs also stopped that block's controller (its command line matched), and its games could no longer record. The jobs finished before then are kept.

The lake check (Lake Silvaplana, phase L laylines in company, hold-out seed, runs `sota_lakeL_*`) ran beside the blocks for the first two switches and got only 19 drills each, because the PC was full: `keep_clear_by_passing` off scored better 11 / worse 5 (chance) but broke "no penalty" on 4 boards and fixed it on 2, as expected from why that switch was turned on (8 November); `pass_keeps_mark_side` better 2 / worse 6 (no gain). Too few to judge either way.

## For the next night

1. Mark 1 in a veered wind is where the races are lost (and where the field spreads: 47 s winner to 4th). Next idea from the trace: the gybe at the deep mark is started too early (21 m before it) and too slow out; the AI should come in wide and gybe at the mark, not before it, when the approach is deeper than about 135 deg. The race committee's view is a question for Max: does a real course get re-laid when the wind is 15 to 20 deg off it?
2. Several jobs hit the 40-minute limit when 24 games shared the PC (one heat instead of two): keep the pool at 12 games, no extra runs beside it.
3. A few games died while building the sea at load (no heat, no error): about 1 in 25 jobs.
