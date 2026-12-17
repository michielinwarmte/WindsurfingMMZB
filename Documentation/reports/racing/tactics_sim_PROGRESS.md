# The slalom AI: where the work stands

The plan: [tactics_sim_plan.md](tactics_sim_plan.md). Carry on with `/slalom` in a new chat (`/slalom night` works through the night). Newest first.

| Session | State |
|---|---|
| 1 Spec | written in the night of 17 December; **Max to confirm** the defaults |
| 2 Persona | open (can be done at any time) |
| 3 Fork set-up | **done** on 17 December 2026, before session 1 |
| 4 Board card, part 1 | **next**; a first try is in (below) |
| 5 to 21 | open |

**Answered (17 December 2026):** TQ1 twice a second · TQ11 `physics/realism-on` · TQ12 no, the neural network now.
**Open, with a default in the plan:** TQ2 (Michiel), TQ3 to TQ8, TQ10, TQ13.

## Night run: where to pick up (17 December, 21:25)

Branch `tactics/4-card`. Session 1 is committed and pushed. **Session 4 is under way:**
- The baseline is **done** (table below).
- The card tool is written and committed (`tools/board_card.sh`, `Game/dev/run_board_card.gd`). Its short run worked and
  showed two faults, both fixed, **not yet run again**: planing-first never left 100 degrees where the board cannot do
  9 m/s (the lake), and flickering planing gave a replane time of 0.02 s.
  Next, after the baseline has ended: (1) `--quick=1` once more on `--sea=lake`; (2) an Opus look at the two changes to
  the measuring method (they differ from SPEC.md 3.4: fast_from = min(9, 0.9 x slow polar at 100), back to a reach only
  below 3.5 m/s; planing counts after 1 s); (3) `tools/board_card.sh --jobs=4` (about 4 hours, *estimate*; it keeps
  finished blocks).
- Then: the Opus review of what each number means (`slalom-thinker` role, model opus), the baseline's table, commit, push.

## 17 December 2026, 23:10: the rule skipper's slalom start, measured again (session 4)

`--run=s4_rule_holdout_g0`: 100 races of three boards, hold-out, `--phase=S3 --kind=slalom`, `--gear=0` (default gear),
persona:hana's head, physics of `physics/realism-on`. **This is what training 1's brain has to beat.**

| Measure | Rule skipper |
|---|---|
| On time (`start %`) | 75.3 % of 300 boards |
| Speed over the line, share of top (median, 285 starts) | **0.57** (middle half 0.45 to 0.75) |
| `score_m` (metres up the first leg 30 s after the gun) | median 237.6, mean 176.2 |
| Not over early | 87.0 % |
| No fall | 95.0 % |
| No penalty | 97.3 % |
| Start, median seconds after the gun | 3.8 |

Not measured yet: the angle between each slalom line and the wind at the gun (SPEC.md section 16).

## 17 December 2026, the night: session 1, the spec

[SPEC.md](../../../tools/sail_env/sail_env/windsurf/SPEC.md) (`slalom-spec-1`) is written by Opus 5.5 (xhigh), read from
the code. **Nothing in it was run.** Branch `tactics/1-spec`.

**Defaults taken in the night, to confirm:** TQ2 the board ranges of 4.7 (for Michiel) · TQ3 a league from phase 7c ·
TQ4 the fork in this repository · TQ5 the brain beside the rule skipper until it wins · TQ6 the thresholds as written ·
TQ7 the course bounds as written · TQ8 the draws as written · TQ10 tarpie2's GPU · TQ13 carving as its own story, not in
version 1. The spec's own choices are in its section 13.

**What Max should know (SPEC.md section 15):**
1. **Sessions 4 and 5 are bigger than planned.** Training 1 is judged on three boards, mostly on the lake, so the start
   world needs the fleet, the wind shadow, the rules, a simple shore and a gybe (planned for sessions 11 and 12).
2. **The judgement runs both sides on the default gear** (`--gear=0`): with `--gear=1` a brain gets the default gear and
   a persona its own, which is not a fair race.
3. **The lake needs its own card block:** its thin air gives about 20 % less sail force than the open water.
4. **A brain cannot sail a penalty turn** (that needs a tack): the penalty is served as 20 s at the finish, in the fork.

## 17 December 2026: the preparation

Branch `tactics/1-spec`, made from `physics/realism-on` at 20e573e. Nothing is committed yet. Done by Opus 5.5 in one chat.

**The PC:** i7-6700K (4 cores), 16 GB, GTX 1080 Ti, Windows 10. **Installed:** Python 3.12.10, Godot 4.7.2 in
`~/.local/opt/godot/4.7.2-stable/` (checksum checked), JAX 0.12.1 on the processor in `C:\Source\venv-sail`. Set `GODOT` to the
`..._win64_console.exe` there before using the tools. The suite on this PC: `--cores=4 --cpu_mask=0x55`.

| Test | Result |
|---|---|
| The game loads (`tools/check.sh`) | 606 files, 0 failed |
| sail-env's own tests | 211 passed, 12 minutes |
| Simulator speed, decisions a second | start alone 383,000; five-boat start 44,000; race alone 271,000; five-boat race 39,000 |
| **sail-env's start training, unchanged** (5 seeds × 20 million) | **85.0 % ± 3.1 good starts; the author's brain 86.5 % ± 3.0 on the same test.** 18 minutes: about 90,000 decisions a second |
| The rule skipper's slalom starts, 20 races of three boards (tune, seed 902) | speed over the line **0.60** of top (56 starts; 0.58 on the old physics); on time 77 %; not over early 82 %; `score_m` median 239 m |
| The old neural brain `tk_c2_best`, one start | 15 m up the course 30 s after the gun, with a fall; the rule skipper 189 m from the same spot. One race: no proof |
| Time for the Godot judgement | 20 three-board races in 26 minutes on 4 cores, so **a pair of 100 races a side takes about 4 hours** here |

**What the board measurements showed** (speed in m/s, default gear, no gusts; all rows in `tactics_sim_data/`):

| Chop | 90° | 100° | 110° | 120° | 125° | 130° | 135° |
|---|---|---|---|---|---|---|---|
| 14 kt | 10.0 | 10.2 | 8.2 | 6.9 | 5.6 | 4.6 | 4.3 |
| 18 kt | 11.3 | 12.3 | 13.6 | 13.4 | 9.8 | 8.1 | 6.6 |
| 22 kt | 12.2 | 13.3 | 15.3 | 14.4 | 14.3 | 13.6 | 10.5 |
| 26 kt | 12.9 | 13.9 | 16.8 | 16.4 | 15.5 | 15.5 | 15.2 |
| 30 kt | 13.5 | 14.5 | 15.9 | 16.2 | 16.4 | 16.7 | 14.8 |

1. **At 14 kt the same course has two speeds.** A board that planes first and then bears away does 7.8 m/s at 130°, one that goes
   there slowly 4.6. At 18 kt there is no difference. The card needs both, and the fork's board has to be able to fall
   from one to the other (plan 4.1, 4.2).
2. **For Michiel: at 30 kt on flat water at 105 to 115° the board gets stuck nose down** (5.7 m/s at 110°, trim −7.7°, not planing for the whole
   110 s) when it bears away early. Planing first, it does 18 m/s. It looks like the nose-down state `FOR_MAX.md` describes
   for 24 kt; not proven to be the same. 30 kt is only in the unseen set.
3. **The measuring tool has no chance in it:** the same command gives exactly the same numbers, so a repeat proves nothing. The plan now
   asks for a second run that starts differently.

**Not checked:** the project's own unit tests (`tools/test.sh`) were not run: nothing in `Game/` was changed. The measurements used the default gear;
the races use each persona's own gear, which session 4 has to settle.

**Tokens per model:** in [tactics_sim_STATUS.md](tactics_sim_STATUS.md) and in the commit messages, from here on.
