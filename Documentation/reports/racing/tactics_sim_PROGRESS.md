# The slalom AI: where the work stands

The plan: [tactics_sim_plan.md](tactics_sim_plan.md). Carry on with `/slalom` in a new chat (`/slalom night` works through the night). Newest first.

## STOP, 19 December 2026 (decision of the team: the game is too early for this)

The work on the slalom start AI is **paused here**. Reasons: the fork's board still differs from the game's (behaviour parity red, mean gap about 13 m after 30 s), the brain cannot see the shore, and the game's gybes, falls and board behaviour are still being built, so a brain trained now would learn a board that is going to change. Nothing is thrown away: sessions 1 to 7 and 9 are pushed, the card has the gybe measured at five entry angles, the shore look-out is in `tactics/9-shore-guard`, and the from-rest curves are in `start_training/rest_start_curves.json`.

**To pick it up later:** (1) re-measure the board card after the game's board changes (`tools/board_card.sh`, then the gybe-only and rest-only modes of `run_board_card.gd`), (2) run `tools/parity/run_parity.sh` and look at the gap again, (3) only then train round 3 (the command is in the morning report), (4) judge it in the game with `random_suite.py` against `s4_rule_holdout_g0`. The shore guard's A/B run finished afterwards: **the guard did not help, it made the result a little worse** (see UPDATE 3). Do not switch it on as it is.

## UPDATE 3, 19 December 2026 (the shore look-out for brain boards; Max/Michiel chose "game-side shore guard")

**What was done:** the learned skipper's intent driver now has a shore look-out (`LearnedSkipper.Driver.keep_off_the_shore`, `Game/race/learned_skipper.gd`, branch `tactics/9-shore-guard`). After the brain's steering it looks along the heading as far as the board sails in 14 s (70 to 160 m); where the open water ends sooner it steers, on its own tack, to the angle with the most water ahead (in steps of 10 degrees), and from less than 25 m it heads for the most open water round it: the same idea as the rule skipper's look-out, in its simplest form. It does nothing on open water (no shore), in a manoeuvre, or while the water ahead is long enough. Nothing in `Game/sim/` changed; the brain, its 89 inputs and the fork are untouched. Three new tests (19 in the file pass); `tools/check.sh`: 0 failed; the whole unit suite: 1480 of 1482 pass; the two red ones: `test_feet_press` (already red before this change, a physics number test) and `test_tactics_observation` (its card numbers were from the old card: remade, passes now).

**Judged in the game:** the same round-2 brain (`start_run2`) on the same 100 hold-out races, without the guard (`s8_brain_run2`: 40.3 % on time, 78.7 % of boards not aground) and with it (`s9_run2_guard`); the result is below.

**Result (100 hold-out races, 300 boards, same brain, same races):**

| Measure | Without guard (`s8_brain_run2`) | With guard (`s9_run2_guard`) |
|---|---|---|
| On time | 40.3 % | 37.3 % |
| Not aground | 78.7 % | 73.7 % |
| No fall | 83 % | 81 % |
| Score, median (m) | -7.5 | -17.6 |
| Score, mean (m) | 13.3 | -5.0 |

Board by board the guard fixed 27 groundings and caused 42 new ones (sign test p 0.046: worse). The start score was better on 111 boards and worse on 167. **So the guard as built does not do its job**: it looks ahead along the heading and turns to the most open water, but the brain then runs aground in other places (the guard steers away from the shore ahead and the brain steers back, or the guard turns the board into a worse spot near the start). I have **not** found the exact cause; that needs a look at a few of the worst boards (r0057/0, r0032/1, r0031/0 lost 500 to 600 m) with the track plotted. The brain is still no-go, and the guard is left in the branch, tested but with no gain, as a starting point.

## UPDATE 2, 19 December 2026 (trying to fix the fork's board further: nothing worth keeping)

**What I tried, each tested against the same nine parity cases (position gap after 30 s; baseline: mean 13.4 m, worst 27.4 m, 4 of 9 green):**

1. **Measured the start from rest** (new mode `run_board_card.gd --rest_only=1 --driver=1`; data in `start_training/rest_start_curves.json`, all 15 blocks). It reproduces the game's start exactly (18 kt: 2.75, 5.16, 7.73, 10.20 m/s at 2, 4, 6, 8 s). The card's own timings come from a board held at 3 m/s and let go, which is slower than a standing start. Fitting the fork's time constants to this curve (one, then three constants, with a quick climb and a slow creep) fixed the first 5 s well (0.13 m/s error at 18 kt), but the 30 s gaps got **worse** (worst 43 m, mean 20 m): later in the scripts, at deeper or higher angles and after turns, the game accelerates more slowly than the 100-degree start says. The start is not one number; how fast the board gets going depends on the wind angle and on what it did before. **Not used.**
2. **The game's heading settles 1.3 degrees off-wind of the wanted angle** (at 8 m/s and more), the fork stops up to 2 degrees on either side. Putting that offset into the fork changed the mean gap from 13.4 to 12.9 m. **Not used** (too small to matter).
3. **Speed lost in turns** (a loss proportional to the angle turned): helps script 3 (gaps 7 m, 4 m, 7 m down to 1 m) and hurts scripts 1 and 2; the mean does not move (13.4 to 12.8 m at best). **Not used.**

**What this says:** the three effects named in the parity report are real but each is small; together with the angle-dependent acceleration they add up to about 13 m (4 to 5 % of the 300 m sailed in 30 s). A gap that size also comes from a timing difference of about 1 second. Getting every case under 10 m would need a physics model of the board's acceleration by angle and state (the card has one number for it), which is much more than the fork's simple speed model, or a card measured at many angles and states. I do not recommend it before round 3.

**Recommendation for Max:** accept the behaviour parity as "close enough, with the gap known" and judge the fork by the outcome that matters: the same race sailed by the rule skipper in the fork (81.6 % on time) and in the game (75.3 %) is 6 points apart; a brain's result must be confirmed in the game anyway (rule 9.5). If you want a stricter test, a better one is the **fork-versus-game gap of the rule skipper's start results on the hold-out set**, not positions after 30 s of a scripted string. The things that really hurt the brain in the game are different: no shore look-out (21 % of its boards ran aground) and falls (17 %).

## UPDATE, 19 December 2026 (gybe card re-measured)

**What was wrong:** the board card measured every gybe entered at 115 degrees. That is the worst case. Real slalom gybes start deeper, so at 22 to 30 kt the card said "every gybe falls", while the game's gybes did not.

**What was done:** the gybe was measured again for all 15 blocks (5 winds, 3 seas) at five entry angles (105, 120, 135, 150, 165 degrees), 20 gybes each, 1,500 gybes in all (tool: `run_board_card.gd --gybe_only=1`). The numbers are in `Game/config/board_card.json` as `gybe_by_entry`. The old 115-degree numbers are kept as `gybe_115`; the `gybe` block now holds the 135-degree entry, so the game's reading (`tactics_card.gd`) and the fork's inputs agree. The fork reads the numbers at the real entry angle (branch tactics/9-gybe-card). Nothing in `Game/sim/` changed. Fork tests: 46 passed.

**What the numbers say:** falls happen almost only in flat water, at 26 to 30 kt, and at shallow entry (105 to 135 degrees; 65 to 100 % fall at 135 degrees). From 150 degrees on nobody falls. Chop and lake almost never fall. Deeper entry keeps more speed (about 0.5 to 0.85 of the speed at 150 to 165 degrees against 0.2 to 0.4 at 105 to 135 degrees).

**Parity of behaviour after the change:** still **red**, but closer. Worst gap after 30 s: 27 m (was 59 m). Green in 4 of 9 cases (was 3 of 9). Table: `tactics_sim_parity_s9_after_gybe_card.txt`. What is left: the fork is slower to get onto the plane at 18 kt, the game loses more speed in turns, and the game's heading wanders 3 to 5 degrees where the fork's does not. These sit in the fork's board model, not in the card.

**Next, and the decision for Max/Michiel:** (a) improve the fork's board model for those three effects (fork-side work, allowed), then run the parity test again; or (b) agree that the 10 m limit after 30 s is too strict for a 30 s string with a gybe in it (a 1-second timing difference is already 10 m at 10 m/s) and accept 4 of 9 plus the speed and heading gaps as "close enough" for round 3. Round 3 is not started. The brain is still no-go.

## MORNING REPORT, 18 December 2026, 17:45 (for Michiel and Max)

**Short version: the start brain does not work in the game yet. No-go as it is. Training itself works, but the fork's board does not behave like the game's board (the parity test of behaviour is red), mostly in the gybe at 18 to 26 kt. That is the next thing to fix, before a third training round.**

**What is finished**
- Session 3 (fork set-up), 4 (board card, provisional), 5 (the start world in the fork), 6 (the game's side: brain loader, the 89 inputs, intents, hand-over at +30 s) are done and pushed.
- Session 8 (training) ran twice; both brains were measured. Session 7 (parity tests) ran at 17:30 and is **done, with a red result**: inputs green (largest difference 3.7e-7, limit 1e-4), network green (3.6e-7, limit 1e-5), behaviour **red** (fork and game within 10 m after 30 s in only 3 of 9 cases, worst 59 m). Report: `tactics_sim_parity_s7.md`, branch tactics/7-parity.

**The numbers**
- Round 1 (12 M steps, plain copy of the rule sailor, then PPO): on time 42 % in the fork against 82 % for the rule sailor. It had barely learned the rare switches (hold back, full power, gybe).
- Round 2 (10 M steps, weighted copying, smaller entropy bonus): in the fork on 192 hold-out races: on time 74.7 % (rule sailor 81.6 %), score_m median 253 (275.5), no penalty 97.9 % (83.7 %), start 3.75 s after the gun (0.66 s). Better than the rule sailor in 68 of 192 races. About level with the game's own rule skipper (75.3 % on time, median 237.6).
- **In the game** (100 hold-out races, 300 boards, same races as the session 4 baseline, `s8_brain_run2`): on time **40.3 %** (rule skipper 75.3 %), score_m median **-7.5** (237.6), no fall 83 % (95 %), not aground 78.7 % (99.3 %), better in 50 boards, worse in 242. The brain loses in the game what it wins in the fork.
- Even on the 236 boards that did not run aground, the brain's median score is 46.5 against 255.1 for the rule skipper. So the shore is not the whole story: the fork world and the game disagree about how the board behaves or what it sees.

**What went wrong / what could not be checked**
- The parity agent waited about 7 hours for a Bash permission; after the user's "go" it ran in 25 minutes. Test 1 and 2 are green, so the numbers the brain reads and the answers it gives are the same in game and fork. **Test 3 (behaviour) is red, and that is the likely place of the gap.** Causes, from the traces: (1) the card's gybe block says every gybe at 24 kt falls and ends at rest (fall share 1.0, kept 0.05), but the game's board did not fall in any of 9 runs and kept 5 to 7 m/s (the card measured gybes entered at 115 deg; the script gybes start at 125 to 145 deg, or the gybe block is noisy); a brain trained in the fork learns that gybing at 22 kt or more is a disaster; (2) at 18 kt the fork gets onto the plane slower (7.5 against 10.2 m/s at 8 s, `tau_1` 12 s); (3) the game loses speed in turns, the fork does not; (4) the game's heading wanders 2 to 4 degrees, the fork's is exact. Not compared: the line crossing time and the lake. Thin coverage in test 1: no board had started, fallen or gybed in the 255 situations. Also: the plan's stop rule (fail after two rounds with green parity) does **not** apply, parity is not green.
- The brain has no shore awareness: in the game, 21 % of its boards ran aground during the long sail to the line (the rule skipper looks out for the shore). The fork has no shore.
- The board card is provisional (chop and lake timings differ 174 % between two passes; plan wants 2 %). The gybe on flat water at 22, 26 and 30 kt falls every time.
- Round 2's PPO part added little over the copy (selection by the paired gap and a teacher term inside PPO, Opus step 3 and 4, were not built).

**Defaults taken in the night, to confirm** (session 1 spec defaults; card defaults of session 4 and 5; the wave-driven numbers used as measured; unrated card timings use the sea median).

**What the person has to decide**
1. Repair the fork's board: re-measure the gybe block at 22 and 26 kt with entries at 110 to 145 degrees (session 11 plans 100 gybes per block), look at `tau_1` at 18 kt, then run `tools/parity/run_parity.sh --only=behaviour` until it is green. Then train round 3.
2. Whether to give brain boards the game's shore look-out (a change in `Game/race/`, not `Game/sim/`).
3. Whether to accept the card's 2 % limit being missed for chop and lake (Max).
4. Go/no-go for the start brain: my advice is **no-go**, first parity, then one more round if the behaviour test shows the fork can be fixed.

**Usage** (`python -I tools/slalom_status.py once`, 18 Dec 16:45): Opus 5.5 530k written; Sonnet 5.5 436k written; Haiku 5.5 8k written. Five-hour window 45 %, week 62 %.

**Branches** (all pushed): tactics/4-card, tactics/5-start-world, tactics/6-godot-side, tactics/7-parity (the three parity tests), tactics/8-start-training (trainer, round 2 brain `Documentation/reports/racing/start_training/run2_brain_best.json`, also copied to `Game/race/brains/start_run2.json`).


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
- The card tool is reviewed by Opus and fixed (`tools/board_card.sh`, `Game/dev/run_board_card.gd`; SPEC.md 3.4 and
  section 15). The worst fault: the lake cases sailed where the lake's waves are zero, as on land.
- **The full measurement was started at 23:30:** `tools/board_card.sh --jobs=4` (about 4 hours, *estimate*; finished
  blocks land in `.sim_output/board_card/blocks/`, the same command goes on). Do not edit `Game/` while it runs.
- **04:22: the first card finished, but the two passes disagreed (largest 173.7 %; the plan wants 2 %).** The speeds
  (polars) mostly agreed (13 of 540 values over 2 %, worst 9 %); the turn rates, planing timings, gybe shares did not.
  Opus looked: the tool sampled too narrowly (repeats 0.7 s apart, all inside one wave cycle; onset runs all from 0 s;
  one sample per turn rate; speed runs too short for deep angles) and the comparison divided by tiny numbers. Fixed
  (commit "the card tool samples over more wave moments"): 9 repeats 2.3 s apart, turn rate the median of 5, longer
  speed runs, differences kept per family, cases missing in one pass listed apart. The first card is kept in
  `.sim_output/board_card_run1/`.
- **04:36 to 08:46: the second measurement ran on the 5 flat blocks, then was stopped on the user's order ("we need to
  move forward").** Those 5 flat blocks agree much better (turn rates within 8 % except 14 kt at 22 %, speeds within
  ~5 %, gybe radius up to 30 %).
- **The card in use (`Game/config/board_card.json`, 18 December 2026) is PROVISIONAL:** the 5 flat blocks from the second
  measurement and the 10 chop and lake blocks from the first (kept in `.sim_output/board_card_run1/`). Its largest
  difference between two passes is still 173.7 % (chop and lake timing numbers; the 2 % of the plan is not met).
  **Default taken on the user's order, to confirm by Max:** the wave-driven numbers (planing onset, re-planing time,
  turn rates in chop and on the lake) are used as measured, rough. Session 7's parity test will show if it matters.
- Not done: gybe on flat water at 22, 26 and 30 kt falls every time (check one gybe, session 11).
- **Checks (18 December 09:20):** `tools/check.sh` 607 files, 0 failed; unit tests 1406 of 1407 (the red one is the known `test_feet_press`, red for several sessions on the physics branch). Not checked: the card against real windsurf data; usage (see below).
- The user's deadline: everything done by 18:00 on 18 December. The final report is due then (timer 17:47).
- Then: session 5 (Opus xhigh is writing the start world), 6, 7, 8.

## 18 December 2026, 10:00: session 5, the start world in the fork (Opus xhigh wrote it, Sonnet checked)

Files in `tools/sail_env/sail_env/windsurf/` (card, geo, board, course, rules, obs, start_env, rule_sailor, check_rule_sailor,
random_starts) and tests in `tools/sail_env/tests/windsurf/`. **Done when, met:** 36 unit tests pass; a random agent sailed
10,000 starts, 0 errors (777 s); the rule sailor in the fork, 200 races (600 boards, 3 per start, seeds as drawn), against
session 4's baseline in the game:

| Measure | Fork | Game (session 4) | Band |
|---|---|---|---|
| On time | 81.8 % | 75.3 % | 65.3 to 85.3: inside |
| Speed over the line, share of top (median) | 0.66 | 0.57 | 0.47 to 0.67: inside, near the top |
| score_m (median) | 274 | 238 | |
| No fall | 100 % | 95.0 % | the fork has no falls on a reach yet |
| No penalty | 83.2 % | 97.3 % | the fork's sailor does not steer to keep clear |
| Start, s after the gun (median) | 0.65 | 3.8 | the fork's board does exactly what it is told |

The fork's sailor is a little too good (planing timings of the card in chop and on the lake do not fit together: the
card is rough there). That is a reason to trust a gain over it a little less; parity (session 7) and the judgement in the
game are the real test. **Defaults taken (to confirm):** chop and lake: planing time, re-planing time, onset speed and
turn rates take the median over the five winds of that sea; missing values the sea's median; guards on near-zero card
values; head-up and bear-away change the angle after a gybe while one is pending. The full list is in the agent's
report (SPEC.md section 13 gets the rest). **Not checked:** parity with the game, GPU speed, the sailor against the
game's own skipper beyond these numbers; the rule sailor is plain Python (a JAX port or recorded intents are needed as a
teacher in session 8).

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
