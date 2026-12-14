# The science work, wrapped up: what waits for Max, in one list

State of 12 December 2026, branch `physics/hull-science` (pushed as a backup, not merged), written by Fable on Max's desktop PC. This is the last phase of the science plan ([PLAN.md](PLAN.md), Phase 6). It measures nothing new: it gathers what the five reports found and what each one proposes. Every number here comes from one of them, and every line says which.

**Nothing the game plays has changed.** Two things were built for the hull, each behind a switch that is off (H1 and H6 below). The strip sail of the days before is behind its own switch, off. With the switches off the game sails exactly as before.

## 0. Since then: NEXT_PLAN.md on `physics/realism-on` (13 to 14 December 2026), the Stops for Max

H6 and F2 are on, as you decided. What the plan's Stops bring back, in short (the details with every run: [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md) step 9). **Nothing below is switched on.** Each item is a switch that is off, waiting for your yes or no.

1. **The 12 kt race (step 3b).** With H6 the AI does not finish the T1 race in 12 kt (the old physics: 11:50). The new physics needs about 14 kt to sail the time the old one sailed in 12 (12.5 kt 16:01, 13 kt 13:43, 14 kt 11:32). The time is lost downwind: the board hardly planes at 12 kt, and every gybe drops it off the plane for about 20 s. That is H6 doing what it should: a real board without a pump is slow in 12 kt. So the 12 kt race test can only pass again with the pump (P1) or with the test's wind raised. My recommendation: leave the test red until the pump is built; do not tune the AI to it.
   - *A new AI polar* (`skipper_polar_realism_on.tres`, built, not the default): the 18 and 24 kt races 12 and 8 s faster, the 13 kt race 43 s faster. In the starts it changes nothing. A candidate for the races.
   - *The rider steps back to the straps more slowly* (`stance_aft_rate_per_s` 0.5, built, off): today the weight goes back to the straps in one second, the bow shoots up and the board stalls at the hump, every 2.5 s. With half the speed the 12 kt race finishes for the first time on the new physics (18:01, no fall). An estimate of how fast a sailor moves back, not a measurement. Its full checks: the realism suite better (71 of 119 strict rows against 67), the lake suite better (1854 against 1917), the start falls 43 to 23, starts a little sooner; but in 24 kt on a beam reach the board, started slowly, sticks with its nose 13 degrees under for two minutes, and three tests turn red. That nose-down state goes away with item 2's switch: so this one only together with item 2.
2. **The start falls (step 3e) have a cause, and it is old.** Almost every AI fall around the start (37 of 43 in the three-board starts) is a board that has stopped and **stands up on its tail**, the nose rising over 15 s to 80 degrees until the sailor falls. The old physics does it too, only less often. The cause: in the game the rig is fixed to the deck in pitch, so when the nose rises the whole rig leans back with it, and its weight pulls the nose further up. A real sailor stands upright and holds the boom, and the mast foot is a joint, so the rig stays upright when the board tips. Built as a switch (`rig_pitch_with_deck`, off): with it, a stopped board tipped 30 or 45 degrees nose up comes back level in a few seconds. Measured with the rig fully upright (share 0): **in the three-board starts no fall at all (43 before, 0 with it), in the one-board starts 26 to 4**; the speeds on every reach the same (within 0.07 m/s); from rest in 12 kt the board gets going sooner; the 12 kt race finishes (20:48, no fall). Its cost: **more catapults on the waves.** In the Sotavento wave rides the falls go 61 to 75 (not beyond chance) and the catapults 1 to 9 (the old physics had 6), and 4 fewer realism rows pass (63 of 119 against 67); starting a dead run from a standstill in 24 kt with the sail full, the board dives nose first and the sailor falls; the starts are a little later (on time 81 to 76 %). The welded rig tips forward with a diving board and spills wind, which damps the dive; held upright it does not. So the share is a trade, and **a quarter (share 0.25) keeps most of both**: in the three-board starts 43 falls to 6 with the starts as punctual as before (on time 80 % against 81), in the wave rides 3 catapults instead of 9 (falls 61 to 71, within chance), no dive on the 24 kt run, the reach speeds unchanged. In the one-board starts 26 falls to 13, the rest the hump cycle. **On races the AI never trained on (the hold-out) the falls go too (42 to 7), but the starts come later** (on time 82 to 77 %, the middle start 4.4 to 5.5 s after the gun), all of it on the lake; with one board 17 falls to 1, on time 80 to 73 %; the fully upright rig the same (42 to 2 falls, 82 to 78 %). The board is not slower off its hold; the lake's three-board starts are a knife edge, and with the rig held the AI's way in to the line goes wrong more often than right (47 against 23 starts over all the runs). So the switch fixes the falls and costs a little start timing that the AI's skipper would have to relearn on it. My recommendation: take 0.25 for the physics (a real sailor holds the rig upright, and the falls are a fault), and retrain the skipper's start on it, as the training method does after any physics change.
   - *Why the AI starts late on the new physics (the other half of step 3e):* the skipper times its run to the line with the acceleration it was given on the old physics, and on the lake the board now takes one and a half times as long again to get going. A replay shows why: as the board picks up speed the sailor steps back to the straps in one second, the nose comes up, the sail is let out, and the board stops, two or three times before it gets away. The slower step aft (item 1) fixes most of it: in that race the start goes from 8.3 s late to 0.7 s, and with the rig at a quarter as well the board gets going without a single stop. Being measured on the suites, together with a skipper setting that simply goes earlier.
3. **How far the sailor hangs out (step 5, S1).** The bound from the body model (S1) gives a third fewer falls on the waves, but the sailor then hangs out 0.56 to 0.66 m, less than the video shows (about 0.75), and is 1 to 3 kn slower on flat water. Halfway (`lean_max_m` 1.00) keeps the video's hang and every realism row but gives only 10 of S1's 23 fewer falls, within chance. The falls on the waves and the hang go together; no value gives both. My recommendation: keep today's sailor, and look for the falls on the waves elsewhere (item 2 may be part of it). [sailor.md](sailor.md) section 5.
4. **The rider's trim under the hull's bounce limit (step 4):** built, off, and measured worse (the board pitches more and is slower). Not proposed.
5. **Two tests that stop too early (step 3c):** `test_speeds_settle` and `test_broad_reach_on_waves` sail 50 s; on the new physics the board is still getting going then, and settled at 100 to 150 s it is right. Proposal: sail them 100 s, the limits unchanged.

## The short version

1. **The plan's six phases are done:** the sail, the sailor, pumping, the hull and the water, the fin, and this wrap-up. The reports: [sail.md](sail.md) with the strip sail's [morning report](../sail_strips/MORNING_REPORT_12dec.md), [hull.md](hull.md), [sailor.md](sailor.md), [pumping.md](pumping.md), [fin.md](fin.md).
2. **Most of the game stands up against the measurements:** the sail's lift below the stall, the hull's hard landings and its bounce limit, the jump onto the plane, the fin's loads, stall and bend, the harness line once the board's speed is taken out (section 4).
3. **Five places do not, and each has a proposal** (section 2): the sail's drag, its force past the stall and its rake (the strip sail); the hull's drag on the way onto the plane (H6); how far the sailor hangs out (S1); the pump, which the game does not have (P1); and two fin settings that are both wrong and cancel (F2).
4. **The weak light wind (PH26) is not the hull.** On the way onto the plane the game's hull has about half the drag of hulls measured in a tank: it was too slippery, not too sticky. So the weakness sits in the sail and the sailor, and a pump is worth about one knot of wind.
5. **What I need from you:** five answers about real sailing (section 1), and a yes or no on six proposals (section 2). The rest needs nothing unless you disagree (section 3).

## 1. Five questions about real sailing

Your answers decide more than any paper could: nobody has measured these. They are also in the backlog's question list as Q70 to Q74 ([QUESTIONS.md](../../backlog/QUESTIONS.md), section L).

| # | The question | What the game does | What your answer decides |
|---|---|---|---|
| 1 | On flat water with a 6.5 and about 75 kg, without pumping: at what wind do you get planing on a beam reach? | It gets going at 9.7 kt of wind | H6 and H3: how much drag the hull should have at the hump |
| 2 | Once planing, how far can the wind drop before you fall off the plane? Does a board hold 9 to 10 kn in 7 kt of wind? | It stays fast down to 6.5 kt, doing 9.8 kn in 7 kt. I suspect that reaches too far down | The same two, and a target for the autopilot |
| 3 | Does a real slalom board ever rock by itself on flat water, nose up and down about once a second, while it gets going or on a close reach? | The game's does, a little, on the close reach | Whether the autopilot should trim it away or the hull needs a look |
| 4 | With the 8.0 on the slalom board: in how little wind do you get planing without pumping, and in how little with? How long do you pump to get there? | A quarter more sail lift buys 1 kt of wind at the onset; from rest it takes 10 to 18 s | The strength of the pump (P1) |
| 5 | How do you pump a fin board onto the plane: the rig pulled to windward and back, the boom pulled in and let out, or both, and about how many a second? | No pump | Which of the two measured motions the pump is built on |

Where each comes from: 1 and 2 [hull.md](hull.md) section 13, 3 section 12, 4 and 5 [pumping.md](pumping.md) section 9.

**Max's answers (13 December 2026)**, and what they settle (the full text is in QUESTIONS.md, Q70 to Q74). (Corrected 13 December 2026: the game's runs here use the sim's default gear, the 8.0 m2 sail and an 85 kg sailor (`config/sail_default.tres`, `config/sailor_default.tres`), not the 6.5 m2 and 75 kg written before. The power for the weight is close (0.094 against 0.087 m2 per kg), so Max's answers fit both.)

1. "Seems about right": the game's 9.7 kt stands. H6 alone would make it 10.4, so H6 only comes together with more light-wind power.
2. "Also ok": the game's staying on the plane down to 6.5 kt is right. My suspicion was wrong; H3 stays "leave".
3. "No, but you can if you want it to": a real board does not rock by itself. The game's own rocking on the close reach is to be removed by the rider's trim, the autopilot's next job. H1 (which also removes it) gains a point.
4. "10 knots": still open whether that is without or with pumping. The game, with the 8.0 and 85 kg, gets planing at 9.7 to 10 kt without a pump, so if it is without, the game is right.
5. "Too hard to tell, a big session in itself": the pump (P1) waits for its own session on the technique before anything is built.

## 2. The proposals that need your yes or no

In the order I would take them. "Built, off" means you can have it switched on for a test without anything else changing.

| # | What it is | State | My recommendation | How sure | Read |
|---|---|---|---|---|---|
| Strip sail | The sail as strips that twist under the wind's load, built from the tunnel's data. More like the videos (the realism suite 64 to 90 of 119 rows, falls on a straight course 20 to 3), slower in light wind (the 12 kt beam reach 24.4 to 19.1 kn), and the player's tacks at 18 and 24 kt fall | Built, off. `tools/play_strips.sh [lake\|sotavento] [--old=1] [--foot=0]` sails both | Seven decisions, each with its own recommendation: the foot's own drag to 0; sail it first, then the helm behind its own switch; the twist law behind a switch, not urgent; accept the cost for now; the rake's stop stays at 25; today's sail on the threads, yes; keep the strip sail as an experiment | 50 to 80 % by item | [morning report](../sail_strips/MORNING_REPORT_12dec.md), "The decisions that are yours" |
| H6 | **The hull's drag on the way onto the plane.** Between 7 and 10 kn the towed hull has 36 to 57 % of the drag a tank series measured. A cause was found: behind a tail that runs dry the water's weight pushes square to the bottom, so it also pulls back | Built, off (`BoardConfig.dry_transom_drag`). On: the board needs 10.4 kt of wind to get going (9.8 today) and stays fast after the wind drops over about 2 kt (3.2 today). On a short sea in 25 kt and more it is off the plane more; falls unchanged | It belongs in the game, switched on together with the work on light-wind power (the sail in light wind, the pump), not before: alone it makes the late planing and the weak light wind a little worse | 70 % that it belongs, 60 % for waiting | [hull.md](hull.md) section 15 |
| P1 | **A pump.** The game has none and its sail cannot make one: it does not feel its own motion. Measured on a rocked wing: 1.6 times the standing lift at 15 degrees, 2.8 times at 30. On a model of a real sail's shape pumped by the sheet: the same lift, but only 3 to 17 % more than standing at 15 degrees and 27 to 46 % at 30, because a real sail is not stalled at 15 | Not built; a pump is a new control. Three parts behind a switch: the rig's own motion in the sail's wind, a lift held toward the unstalled line while the rig swings, the sailor's power as the limit (about 200 W held, an estimate) | Build it with the pump's control and figure (E01.S09, E07.S06), after your answers 4 and 5 | The shape is measured, on rigid models; the size on a soft full-size sail is measured nowhere | [pumping.md](pumping.md) section 9 |
| S1 | **The sailor hangs further out than a body can.** A 1.75 m body holding the boom reaches 0.70 m out from its feet; the game's sailor hangs 0.77 to 0.86 m out (8 to 17 % more righting moment) | Not built: it is two numbers in the sailor's settings, and it changes the rider (0.5 to 1.1 kn slower on close and beam reaches, a lighter harness, steadier close reaches) | Take it into the next round of work on the rider, with the full checks before and after | 80 % that the body's limit is about 0.7 m; 65 % that the game is better with it | [sailor.md](sailor.md) sections 3 to 5 and 8 |
| S2 | **The reality check's number for the hang is too big.** Its 1.03 m from video 07 scales the picture by the trunk, which the picture shortens. From a body's real lengths the same video gives 0.69 m | A look at the four frames on the PC that has the videos, reading one known length (the boom's width, the board's width at the straps) | That look, and then the row to about 0.69 m, give or take 0.10 | 85 % that 1.03 m is too big; 70 % for 0.69 m | [sailor.md](sailor.md) section 4 |
| F2 | **Two fin settings that belong together.** The game treats the hull as a perfect mirror for the fin, which no source supports (a tank test under a real board's tail: 21 to 44 % less lift per degree; CFD 11 % less). And the fin has a flat-plate drag at every angle that belongs to a stalled fin only. The two cancel | Both are settings that exist (`end_plate_factor` 2.0 to 1.0 with `cd_plate_post_stall` on). Together the game's speeds stay (within 0.4 kn on the polar, 1.3 km/h on the lake), the turns the same, the AI's starts change only within chance | Take it together with the next work on the steering (the AI's helm and starts), with the full checks before and after, not on its own now: the physics is better, the sailing the same, and the AI needs a look at its starts in company and at the two-board race | 75 % that the pair is nearer the truth than today; 60 % for waiting | [fin.md](fin.md) section 9 |

**Max's decisions, second round (13 December 2026):** H6 **on** ("you are not seeing the bigger picture here, 0.4 knots is nothing"); F2 **yes**; S1 "check it next time"; S2: the videos are on this PC, so the check is mine. The work that follows is planned in [NEXT_PLAN.md](NEXT_PLAN.md). The first round, kept for the record:

**Max's decisions (13 December 2026)** and what follows:

- **Strip sail:** Max asked whether it is more realistic, and with or without the twist. Answered: more realistic in how the board rides (the realism suite 64 to 90 of 119 rows, falls on a straight course 20 to 3, the tail clear of the water 5 to 17 of 18 rides) and better founded; less realistic in light wind (the 12 kt beam reach 19.1 kn, where Max says 25 is possible) and its tacks fall until the helm is adapted. It always twists (its top opens as the wind rises, as a real sail's does); the open question is only how the twist is made (the spring, recommended, or the tunnel's law). Not yet the game's sail; Max to sail it against today's.
- **H6:** "if it is more realistic yes on". The hull with it is more realistic (the tank series), but switched on alone the board gets going at 10.4 kt of wind, where Max's answers say 9.7 to 10 is right. Today's hull is too slippery and today's sail too strong in light wind, and the two cancel, as the fin's two settings do. So it stays off until it can go on together with the sail's light-wind part, so that the onset stays at 9.7 to 10 kt; told to Max.
- **P1:** "later yes". Built after the session on the pumping technique.
- **S1:** Max does not know. The lead decides from the data: do it, in the next round of work on the rider, with the full checks before and after (the body's limit is about 0.70 m by two independent ways).
- **S2:** "check it yourself next time". A task for the next session on the PC that has the videos (they are not on the desktop PC): read one known length in video 07's four frames and set the reality check's `com_out` row.
- **F2:** Max asked for more information; explained in plain words (the fin grips too well and drags too much, and the two cancel). Waiting for his word.

## 3. Settled unless you disagree

| # | What | Where it stands | Read |
|---|---|---|---|
| H1 | The friction on a heeled board's dry rail (`BoardConfig.friction_on_wet_width`, built, off) | Leave it off for now. The checks ran: no test turns red, but on a short sea the board planes less with it and I have not found out why. Again after H6 and the autopilot's trim over short waves | [hull.md](hull.md) section 6 |
| H2 | The shape of the drag hump at low speed | Leave. The gap on its fast side has another cause (H6). Its slow side only if you find drifting too sticky | section 3 |
| H3 | The game's flat plate has 10 to 31 % less drag than the tank's at 8 to 12 kn | Leave. Two thirds of it is H6's missing pull | sections 2 and 15 |
| H4 | The limit on a hard landing | Leave. NACA's landing tests confirm the game's rule up to where the limit starts; beyond that nothing is measured | section 4 |
| H5 | The push's centre far forward above 22 kn | It belongs to Michiel's open option F24; the numbers are passed on | section 2 |
| S3 | The harness line's force against the one measurement (Walls and Gale 2001) | Nothing to change in the sailor. 40 % of the gap is the board's speed, and the paper's number is an average over a whole reach, not a full hike | [sailor.md](sailor.md) section 6 |
| S4 | The spec paired that paper's two forces with the wrong sails | Corrected on 12 December (415 N belongs to the 6.5 m², 382 N to the 5.0 m²). No number in the game changes | the spec's [W1] row |
| P2 | The sailor's body during the pump | For the build of the figure (E07.S06), after video of fin pumping | [pumping.md](pumping.md) section 8 |
| P3 | Until a pump exists | Nothing in either sail should be tuned to make shaking the sheet pay: on the bench it gives nothing, and that is right for a sail without the pump's flow | section 9 |
| F1 | The fin's loads, its share of the drag, its stall and its bend | No change needed | [fin.md](fin.md) sections 3, 6 and 7 |

## 4. The game against the measurements, part by part

| Part | Where the game agrees | Where it does not |
|---|---|---|
| **The sail** (today's) | The lift per degree below the stall and the angle of no lift; where it stalls (18 degrees; the tunnel's model 15 to 21); the force coming down as the rig rakes back | Its drag in the working range is low (best lift over drag 8.4; the tunnel's model, with an open foot, 6.0 to 6.3; the truth lies between). Between 25 and 45 degrees past the stall its force is 30 to 35 % low. Raking the rig changes nothing in its forces (the model: 21 % less lift at 10 degrees of attack from 6.5 to 26.5 degrees of rig-back). Its force sits 0.28 to 0.39 m lower than measured |
| **The hull** | A hard landing up to where the limit starts (NACA's flat-plate landings). The speed at which a planing plate starts to rock, within about a quarter of the tank's chart. The jump onto the plane and the staying on it as the wind drops, as in Kato's calculation (2008) | On the way onto the plane it has about half the measured drag (H6). The friction on a heeled bottom counts the dry rail (H1). It may stay on the plane too far down (question 2) |
| **The sailor** | The largest reach against the foil model's chart, within 0.04 m up to 40 degrees of rig lean. The harness line's force once the board's speed is taken out | It hangs 0.77 to 0.86 m out where a body reaches 0.70 m (S1). The reality check's own number for the hang, 1.03 m, is too big (S2) |
| **Pumping** | That shaking the sheet gives nothing on a sail without the pump's flow | There is no pump, and neither sail could make the measured force (P1) |
| **The fin** | The side force (440 to 684 N on the loaded reaches; the sources 300 to 600), the drag (29 to 58 N; 20 to 50), its share of all the drag (16 to 20 %; "one sixth"), the stall (the tank's peak at 12 to 13 degrees), the bend (0.11 mm per newton at the tip; a calibrated calculation 0.092 to 0.108) | The lift per degree is high (0.0875; the tank 0.050 to 0.071, CFD 0.080) and an unstalled fin carries a stalled fin's plate drag. The two cancel (F2) |

## 5. What nobody has measured

These stay estimates in the game, whatever is decided above.

- **A windsurf board in a towing tank.** No test exists in what was read. The drag on the way onto the plane and the bounce limit are set beside hulls with a vee and beside flat plates.
- **The wind at which a real board with this gear gets planing and falls off again.** Your answers 1, 2 and 4 are the only source.
- **What a pump gains on a soft, twisted, full-size sail.** Both experiments used rigid models, at a quarter and a thirtieth of the size.
- **The lift per degree of a slalom fin under a planing board at sailing speed,** and what the fin's bend does to the size of its force (two calculations of the same fin disagree in sign). No number for ventilation either.
- **The sail's twist above 8 m/s of wind,** except by one video.
- **The controls.** No paper measures what a sailor does with the rake, the sheet, the rail or the feet.

And four things in the game itself that I measured but do not understand yet: why the board planes less on a short sea with H1 or H6 on; why the hull's own bounce limit is 25 % low at 10 to 12 kn; why the 24 kt broad reach is 1.2 kn faster with the hang bounded by the body; and what makes the last 30 % of the harness line's gap to the one measurement.

## 6. The order I would take

1. **Your five answers** (section 1). Ten minutes, and they settle H6's timing, P1's strength and one target for the autopilot.
2. **Sail the strip sail against today's** (`tools/play_strips.sh`) and decide its seven points.
3. **Light-wind power as one job:** the sail in light wind (the strip sail's decisions on the foot's drag and the twist), the pump (P1), and H6 switched on with them, so the board planes at the right wind for the right reason.
4. **The rider as one job:** S1, after S2's look at the video frames, with the full checks before and after.
5. **The fin (F2)** with the next work on the AI's steering, its starts in company first.
6. **Meanwhile, needing no decision:** the autopilot learns to hold the board's trim under the hull's own bounce limit and over short waves ([hull.md](hull.md) sections 6 and 12). That is what I work on next.

## 7. Where things are

- The plan and its log: [PLAN.md](PLAN.md). The work on this PC as it happened, with every run: [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md).
- The papers: [the science shelf](../../Science/README.md). The repository is public, so the subscription papers and every page copied from a paper stay on the PCs, outside git.
- The measurements behind the tables: [data/](data/) and the tools in [tools/](tools/); each report's last section says how to repeat its numbers.
- The switches, all off: `BoardConfig.friction_on_wet_width` (H1), `BoardConfig.dry_transom_drag` (H6), `SailConfig.strip_sail` (the strip sail), `FinConfig.cd_plate_post_stall` (half of F2).
