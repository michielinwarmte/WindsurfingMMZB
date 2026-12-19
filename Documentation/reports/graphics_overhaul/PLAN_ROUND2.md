# Graphics overhaul, round 2: what is still not what we want

Written 19 December 2026, 10:10, by the lead; changed at 10:20 after its independent review (section 12). It continues [PLAN.md](PLAN.md) (round 1, the night
of 18 to 19 December); that plan's rules, decisions D1 to D9 and never-list still hold. Where this
page says something different, this page wins. The state is kept in [PROGRESS.md](PROGRESS.md).

## 0. In short

Round 1 ended with a sailor and a sail the independent reviewers called "ready to show", but not
yet what the team wants: the stance is stiff, the rig stands too upright, the sail's flip in the
gybe was never mended, tinted film looks like dark glass, and nobody has seen any of it move.

Round 2 has four tracks and an independent look at each result:

| Track | What | Who |
|---|---|---|
| F | The sailor's stance: a seat that is worked out from where the boom really is, so the hands never go above the eyes and the body tucks in as the wind rises; the 12 kt stance; the squat after the gybe | Opus |
| S | The sail: the flip in the gybe at the videos' pace, tinted film that keeps its colour over dark water, the left-over pocket lines and prints, all 36 brand sails looked at | Opus |
| P | The rig's rake: a study (nothing in the physics changes) of why the game sails with the rig about 15 degrees too upright, what the player sees on his own controller, and what change would mend it at what cost | Opus |
| M | Seeing and measuring, in one run at the end on a quiet PC: a real play folder (C: has 11 GB free now), video clips of the game moving, the graphics card's cost with 21 boards | Sonnet |

**The budget is the limit.** The week stood at 67 % when this was written (68 % after the plan's
review) and the stop is 78 %: about 10 points, a third of round 1. Everything here is sized to
that, and the repair round runs only if there is room (section 7). What does not fit is in
section 11.

## 1. Decisions

D1 to D9 of PLAN.md stand. New:

| # | When | Decision |
|---|---|---|
| D10 | 19 Dec 2026, 09:50 (Max) | "I've now 10 GB free. Make a plan as the one we made at the beginning, with independent reviewer, that fixes or improves the part that is not really what we want. Then automatically start on that plan." |
| D11 | the lead, to be confirmed by Max | The permissions of D7 are taken to cover round 2: the same kinds of actions, the same limits, the same budget rules (a 5-hour window to 90 %, the week to 80 %). Nothing new is asked |
| D12 | the lead, to be confirmed by Max | Sunglasses stay as they are (about one racer in four) until Max says otherwise |
| D13 | 19 Dec 2026, 11:10, the lead | **The plan changed after the first reports.** Track F's new seat is not better on today's rig and stays switched off (PROGRESS.md), so the sailor in the game changes only by its head. Therefore: (1) the two separate looks of section 5 become **one independent look at the joined game** (the flip, the hands on the boom through it on both controllers, the head, the loose leech, the 20 sails never sampled); (2) track F shows its seat on the raked rig that track P found, by command line only (F4), and the reviewer gives its word on that sheet for the team's decision; (3) track S goes on for 25 minutes on the flip's mast and the sails it left; (4) then the order is: join, the look, a repair only for a FAIL, track M |
| D14 | asked of Max 19 Dec 2026, 11:05, no answer yet; changed 11:14 by the lead | Whether to build candidate switches, off by default, on their own branch, with candidate launchers. First asked for two: rake-first steering for the player, and the strip sail with a rake stop of 40 degrees. **After F4 the second is withdrawn as a cure for the stance:** on the raked rig the sailor stands taller, not lower, and the board is slower (PROGRESS.md, F4). What is left to ask: the rake-first steering for the player alone. Not built without Max's word |

## 2. What is wrong today, and what round 2 does with it

Kind (a): the picture can mend it. Kind (b): the physics puts it there.

| # | What a sailor sees | Kind | Named by | Round 2 |
|---|---|---|---|---|
| 1 | The rig stands about 15 degrees too upright: rake 18 against 31 in the videos, the boom about 0.2 m too high at the hands. On the player's own controller it is worse (rake about 11, lean about 11.5 in the reality check) | b | both reviewers' number 1 | Track P: the study. No physics change |
| 2 | A stiff, tall body with bent arms (elbows 101 to 117 degrees) | a + b | sailor reviewer | Track F |
| 3 | At 24 kt the body leans back further; real sailors sit lower and tuck in | a | sailor reviewer | Track F |
| 4 | At 12 kt the arms fold in front of the face (elbows about 60) | a + b | sailor reviewer | Track F |
| 5 | After the gybe's flip he squats with the hands overhead | a | sailor reviewer | Track F |
| 6 | The rig whips over in about 0.2 s in the gybe | a + b | Max ("flipping the sail needs to be better"), sail reviewer | Track S |
| 7 | Tinted film over dark water or land reads as dark grey glass | a | sail reviewer | Track S |
| 8 | Soft bends or steps in a few pocket lines, one folded top pocket, one name under the sleeve, crisp show-through on two sails | a | sail reviewer | Track S |
| 9 | 20 of the 36 brand sails were never looked at | - | the lead | Track S (builder) and the reviewer |
| 10 | The luff sleeve is a thin wedge seen close from ahead | a | sail reviewer | Track S, last, if time |
| 11 | Nobody has seen it move; the reviews were on still pictures | - | the lead | Track M's clips; the reviewers judge sequences |
| 12 | The graphics card's cost and the frame with 21 boards are unknown | - | PLAN rule 8 | Track M |
| 13 | No real play folder | - | Max's rule for play folders | Track M |
| 14 | The reviews used the autopilot; the player's own controller holds the rig differently | - | the lead, from the reality check | The reviewers' new rule, section 5 |
| 15 | The face looks like a mannequin | a | sailor reviewer (a PASS row) | Not in this round (section 11) |
| 16 | The loose leech and the twist do not show from behind: the head does not visibly fall off | b, perhaps part a | Max ("loose leech is ugly"), sail reviewer in round 1 | Track S checks whether the picture hides what the physics twists (S2b); the upright rig is track P's; the reviewer has a row for it |

## 3. Rules added for round 2

PLAN.md section 3 stands (picture only, every drawn motion names its source, the same for every
board, time by `sim.time_s`, tests, plain code). Added, from what went wrong in round 1:

1. **Look before you commit.** A builder opens every picture of a pose or a sail it hands over.
   Round 1's last pose was committed unseen and failed.
2. **One ruler.** Builder and reviewer measure the stance with the same probe
   (`.sim_output/review/sailor_m3_r1/probe.gd` in the lead's folder, copied to
   `tools/graphics/stance_probe.gd` by track F). In round 1 their numbers differed by up to 20
   degrees. The probe prints each angle twice: in space, and as seen in the side picture, because
   the videos' targets were measured in the picture (`research/stance_from_videos.md` line 16).
   The targets are judged on the side-picture numbers.
3. **What the player sees.** Every look is taken twice: with the autopilot
   (`res://main.tscn --autopilot=1`), and with the player's own controller sailing hands-off:
   `res://main.tscn` without `--autopilot=1` (the controller holds its heading with no key
   pressed), and in the dev views the option `--controller=player` that track F adds.
4. **Moving, not only still.** Each look includes sequences at 0.1 s steps (the gybe's flip, a
   gust, the chop) next to the video's own sequence.
5. **No step back.** A track's result is not joined if a row that passed in round 1 now FAILS,
   or if a hand is above the eyes anywhere. A MINOR row that is a little worse next to rows that
   are better goes to the lead, who opens the sheets and decides. What is not joined waits on its
   branch, and round 1's passed state stays in the game.
6. **A hard ceiling for the stance:** the hands are never above the eyes, at any wind, on either
   tack, on either controller. This is tested, not only looked at.
7. **Drawn later is allowed, drawn elsewhere is not.** The picture may take the videos' time to
   show a change the physics makes in one step (the sail's flip). It may not hold the rig at an
   angle the physics does not have (round 1's rake research, option 4).

## 4. The work

Folders are the round 1 work folders in `C:/Users/Max de Dikke/source`; each track gets a new
branch from the lead's head (the commit that holds this plan; the game in it is `6aab31e`'s).
Round 1's branches stay as they are.

| Track | Folder | Branch |
|---|---|---|
| Lead, joins | `WindsurfingMMZB-graphics` | `graphics/overhaul-18dec` |
| F | `WindsurfingMMZB-graphics-figure` | `graphics/r2-figure` |
| S | `WindsurfingMMZB-graphics-sail` | `graphics/r2-sail` |
| P | `WindsurfingMMZB-graphics-rig` | `physics/rig-rake-study-19dec` |
| M | `WindsurfingMMZB-graphics-body` | `graphics/r2-measure` |

### Track F: the stance ([briefs/r2_F.md](briefs/r2_F.md))

Owns `Game/windsurfer/figure_skeleton.gd`, the sailor's other scripts, their tests,
`Game/dev/figure_*.gd`.

- **F1 The seat worked out from the boom.** Today the seat is a table of numbers tuned by hand at
  one rig position. Replace it by a small search: given where the hands, the straps and the
  physics' body are this tick, pick the hips and the trunk that best meet the videos' targets, in
  this order: (1) hands at or below the eyes, always; (2) the body nearer the videos as the power
  rises (lower hips, smaller hip angle, more upright trunk at 24 kt than at 18 kt); (3) arms as
  long as that allows; (4) the harness loop 0.3 to 0.5 m. It must hold on the autopilot's rig and
  on the player's more upright one, and so follows by itself when the rake is mended later.
  *Done when:* the probe's table at 12, 18 and 24 kt, both tacks, both controllers: no hands above
  the eyes; the trunk and hip angle at 24 kt are smaller than at 18 kt; the front elbow at 18 kt is
  above round 1's 103 to 112 degrees; a test holds the ceiling on a reach and through the 18 kt
  gybe; the picture cost per board rises by at most 0.02 ms a tick (measured back to back).
- **F2 The 12 kt stance.** Off the plane the sailor stands back from the boom, elbows open (the
  videos' light-wind frames give the number). *Done when:* elbows at 12 kt at or above 90 degrees,
  hands not in front of the mouth.
- **F3 The gybe's way out.** No deep squat with the hands overhead after the flip.
  *Done when:* in the 18 kt gybe sequence the hands stay at or below the eyes, and no joint moves
  more than round 1's worst tick (knee 4.4 cm, pelvis 2.2 cm).

### Track S: the sail ([briefs/r2_S.md](briefs/r2_S.md))

Owns `Game/windsurfer/rig_visuals.gd`, `drawn_rig.gd`, the sail's shaders, `tools/blender/` sail
builders, the sail models and panel pictures, their tests.

- **S1 The flip at the videos' pace.** Measure how long the rig takes to go over in three gybes in
  the videos; ease the drawn flip to that (today about 0.2 s), battens going over from the bottom
  up as now. The videos' times are known (`Documentation/reports/video/INDEX.md` line 66: 0.6 s on
  the plane in videos 01 and 02, about 0.75 s in 08, 1.6 s off the plane in 03). The figure
  already follows the drawn boom (`windsurfer.gd` passes `_drawn_rig.boom_dir`), so the hands
  follow by themselves, but only track F sees its side: the joined gybe gets its own look
  (section 5, step 5). *Done when:* a 0.1 s sequence with the sailor in it next to a video's; a
  test on the duration; nothing jumps at a 1, 2 or 8 tick gap.
- **S2b The loose leech from behind.** At 24 kt in a gust the physics twists the sail about 21
  degrees. Does the picture show the head falling off, next to the videos' frames? If the picture
  hides it, mend that; if only the upright rig hides it, write that down.
- **S2 Tinted film keeps its colour.** A lit colour and sheen of the film's own, so teal stays teal
  over the lake (video 07 at 7.0 s). *Done when:* tripletone 7.7 on the lake and from above reads
  as its colour; the smoke film and the glow with the sun behind are no worse.
- **S3 Every sail looked at.** One contact sheet of all 36 from the leeward side; mend the named
  pocket lines (nielstrots 6.5 and 9.0, gg 5.7, southsails 6.0, savanna 5.5, s3kauai 6.1's top
  pocket), southsails 6.0's name, the crisp show-through (gg 8.4, nielstrots 9.0), and what the
  sheet shows on the 20 never sampled. *Done when:* the builder has opened the sheet and lists
  what is left.
- **S4 The sleeve from close ahead**, only if S1 to S3 are done.

### Track P: the rake study ([briefs/r2_P.md](briefs/r2_P.md))

Read and measure only. No tracked file under `Game/sim/`, `Game/config/` or
`Game/windsurfer/player_controller.gd` changes. A trial edit lives only as a saved patch file.

- **P1 What the player sees:** rake, lean and the boom's height at the hands, at 12, 18 and 24 kt,
  on the autopilot and on the player's controllers (beginner, advanced, body on the mouse).
- **P2 The turning balance, term by term,** on a beam reach from the game's own numbers, next to a
  hand calculation for a real slalom board with sourced sizes. Which term differs? (The lead's
  guess to test, an estimate: with the rig leaned 24 to 28 degrees to windward the sail's forward
  pull acts about 0.8 m to windward of the board's middle and turns the board away from the wind;
  only a sail centre about 0.3 m behind the fin balances that, which is about 30 degrees of rake.)
- **P3 Trials** with existing switches, command-line overrides or a saved patch: which lever moves
  the balanced rake, and what it costs in speed, wet length and falls, on two board and sail sizes.
- **P4 The page for Max and Michiel:** `research/rig_rake_study.md`: the answer to Q55 as far as
  it is proven, the proposed change with its files, what it would do to the picture, what
  validation it needs. Estimates labelled. The lead reads it and re-runs one of its numbers.

### Track M: seeing and measuring ([briefs/r2_M.md](briefs/r2_M.md))

One run, after the last join, when no other agent is at work (numbers taken while three other
jobs run mean nothing).

- **M1 The play folder** `WindsurfingMMZB-play-19dec2026-graphics-r2`, from a release build of the
  final commit, after the pattern of `WindsurfingMMZB-play-18dec2026-realism`: launchers with the
  push gauge, the body on the mouse and the gamepad on, a README.
- **M2 Clips** of 8 to 12 s as small MP4 files in the play folder's `clips/`: the player's camera
  at 18 kt, at 24 kt with waves, and on the lake. A gybe and a tack only if a way to film them
  without jumps is found.
- **M3 The cost:** the graphics card's time and the boards' picture time in a race with 21 boards,
  detailed sailor on and off, the runs taken in turns. Over 1 ms more than the old figure is
  reported as a finding for the next round (a level-of-detail rule).

## 5. Milestones and the independent looks

| Step | What | Who | Gate |
|---|---|---|---|
| 0 | This plan and the briefs reviewed by someone who wrote none of it | Opus | Blockers answered in section 12 before any launch |
| 1 | F, S and P run side by side, each at most about 75 minutes (P 50) | 3 Opus | Each commits, pushes, reports |
| 2 | **Look at the sailor** (in F's folder) and **look at the sail** (in S's folder) | 2 new Opus reviewers, [briefs/REVIEWER.md](briefs/REVIEWER.md) plus [briefs/r2_REVIEW.md](briefs/r2_REVIEW.md) | PASS, MINOR or FAIL per row, and better, same or worse than round 1's passed state |
| 3 | **Join at once** what the look lets through (rule 5), with P's pages | Sonnet | The whole test suite and the check: no new red; no forbidden file changed |
| 4 | One repair round per track, only if the week is at 73 % or less after the looks: FAIL rows first | the same builders, at most 40 minutes | - |
| 5 | Re-check of the repaired rows, and **the joined gybe** at 0.1 s steps on both controllers (the hands on the boom through the slower flip) | the same reviewers, by message | Rule 5 again; then the second join |
| 6 | M: the play folder, the clips, the cost. The lead opens the final pictures and starts each launcher once | Sonnet, the lead | - |
| 7 | Documents: PROGRESS, SHOWCASE, roadmap and backlog, the progress log, the summary for the team | the lead (a Sonnet agent if the budget allows) | - |

One repair round at most, not two. What still fails is reported as failing.

## 6. Who does what

The lead (Fable) plans, briefs, launches, reads every report, looks at the key pictures itself and
decides. Opus (effort xhigh): the three builders, then the two reviewers; never more than three at
once. Sonnet: the joins, M, perhaps the documents. Haiku: none planned.

## 7. Budget and the stop rules

Measured 19 December 09:51: 5-hour window 27 % (resets 11:30), week 67 % (resets Monday 21
December 16:00), the top model's own week 22 %. Round 1's ledger: one Opus run costs 5 to 7 points
of a 5-hour window with the lead's turns, and about 6 window points make 1 point of the week.

The plan's reviewer checked this against the ledger: round 1's wave of three Opus builders cost
4 points of the week, not 3.5, and a repair ran to 79 minutes. So:

| Part | Week points |
|---|---|
| This plan, its review, the briefs (spent: 67 to 68 %) | 1.0 |
| F, S, P (capped at 75, 75 and 50 minutes) | 3.6 |
| Two looks | 1.6 |
| The first join | 0.4 |
| M: play folder, clips, cost | 0.5 |
| The lead's turns | 1.3 |
| **Sure to run** | **8.4: the week near 75.5 %** |
| Two repairs, their re-checks, the second join (only with room) | 2.3 |
| **With repairs** | **10.7: over the 78 % stop, so the repairs run only in part or not at all unless the first steps come in cheaper** |

- **Stops, as in PLAN.md section 7:** the watch `python -I tools/usage_probe.py --watch --every=600
  --stop-5h=86 --stop-week=78 --stop-top=78`; launch gate 86 % of the window and 76 % of the week;
  at 89 % of the window the agents are paused and one wake-up is set for after the reset; at 78 %
  of the week everything is committed, pushed and handed over, with no wake-up. No wake-up after
  Monday 21 December 15:30.
- **The repair gate:** after the looks, a repair is launched only if the week is at 73 % or less,
  and only for FAIL rows; at 74 % or more the job goes straight to the join of what passed and to
  M. Whatever happens, at 76 % the last join and M start.
- **If the week runs short, cut in this order:** the documents agent (the lead writes a short
  state instead); S4; the repairs of MINOR rows; the repairs of FAIL rows (the track then stays
  unjoined, rule 5); M's clips and cost. **Never cut:** the looks at what was built, the join of
  what passed with its checks, the push, the play folder, the state in PROGRESS.md.
- **Disk:** 11 GB free at the start. Four import caches (about 1.8 GB), one release build and one
  play folder (about 2 GB) are counted. A guard stops new folders and builds under 4 GB. Import
  caches of idle folders are removed when their agent finishes (they rebuild in two minutes).

## 8. Permissions and what stays off-limits

As PLAN.md section 8, unchanged: only the five `WindsurfingMMZB-graphics*` folders and the play
folders this job makes; commits and pushes of this job's branches; Godot windows for seconds,
Blender without a window, up to about 80 % CPU; installs a check needs (here: a video encoder for
the clips if none is found). Never: `main`; a force-push; a change under `Game/sim/` or a physics
number, a switch flipped, AI training; anything deleted that existed before 18 December 21:00;
another folder of `source`; stopping a process this job did not start; a real maker's or person's
name in `Game/`.

New in round 2, inside those limits: one release build and one play folder (about 2 GB together);
track P may run the game's own measuring tools and try an edit that is saved as a patch and undone
before anything is committed. No video is downloaded: the videos of round 1 are in the lead's
folder (`.sim_output/videos/`: 01, 02, 03, 04, 05, 08, 14) and video 07 in `WindsurfingMMZB-videos`.

## 9. Working unattended

As PLAN.md section 9. Each agent's shell starts every call with its own `cd` and the `GODOT` and
`BLENDER` paths ([briefs/COMMON.md](briefs/COMMON.md)); one Godot and one git writer per folder;
small commits, pushed; the state block of PROGRESS.md updated after every launch, report and join.
A reviewer works in the folder of the track it reviews, after that track's builder has finished.

## 10. Risks

| Risk | Then |
|---|---|
| The stance cannot get both long arms and low hands on today's rig (round 1's lesson) | The order in F1 decides; the reviewer judges "better than round 1", not "like the videos". The real cure is track P's subject |
| The flip's easing lets the hands leave the boom | S1's getter; the reviewer's gybe sequence; if it cannot be made clean in one repair round, the flip stays as it was |
| The film's new colour spoils the glow or the smoke film | S2's "no worse" rows; rule 5 |
| Track P finds no single cause | It reports what is ruled out and what trial would decide; that is still more than Q55 has today |
| The display sleeps, so the graphics card's time reads 0 | M says so; the number is then taken at M3 or stays "not measured" |
| The disk fills again (the search indexer) | The guard; caches removed; M3 waits and the launcher folder of round 1 stays the way in |
| The week's 78 % comes early | Section 7's repair gate and cut order; hand-over as in PLAN.md |
| It is daytime: game windows open for seconds and take the keyboard; a key Max types can reach a run on the player's controller | Max is told at the start. A run that looks disturbed is taken again |
| The slower flip and the new seat meet only after the join | The joined gybe's own look (step 5); if the hands leave the boom and one repair does not mend it, the flip stays as it was |

## 11. Not in this round

It does not fit the 11 points, or it is not the lead's to decide:

- **The physics change for the rake** (a switch, off by default, on its own branch, with the spec,
  validation and the reality check). Track P prepares it; building it needs Max's word and about
  three Opus runs.
- **The face** (item 15) and more detail on the body.
- Round 1's postponed parts: the feet changing straps in the gybe, limp falls, the rest of
  `briefs/wave3_R.md` and `briefs/wave3_B.md`.
- Sunglasses for everyone (D12), the 3137 x 1263 window, anything in `main`.

## 12. The independent review of this plan

An Opus agent that wrote none of it read the plan and the briefs and checked what they name
against the folders (19 December, 10:00 to 10:09; 0.17 M tokens). Verdict: start after the
blockers are fixed. What it found and what was done:

| # | Finding | Answer |
|---|---|---|
| B1 | The four new branches did not exist yet | Made by the lead from the commit that holds this plan, before the launch |
| B2 | "The gybe videos are not on this PC" | They are, in the lead's `.sim_output/videos/` (the reviewer looked only in `WindsurfingMMZB-videos`). But the flip's times are already measured (INDEX.md line 66), so S1 uses them and the saved 0.1 s sequences. Downloads are forbidden in every brief |
| B3 | No tool takes pictures with the player's controller | Rule 3 now names the way: `main.tscn` without `--autopilot=1`; track F adds `--controller=player` to its dev view and the probe |
| B4 | Nobody looks at F and S together; the drawn rig's test sits in F's test file | No getter is needed (the figure follows the drawn boom already); S may edit that one test; F's ceiling test covers the gybe; the joined gybe gets its own look (step 5) |
| B5 | The budget was about 2 points short and could strand unjoined work | Section 7 rewritten: what passes its look is joined at once; the repair round has a gate; the play folder is never cut; builders are capped at 75 minutes |
| S1 | The probe measures in space, the videos' targets in the picture | Rule 2: the probe prints both; targets are judged on the picture's numbers |
| S2 | `--gear_sail` works only in the rig view; `main.tscn` takes the sail from the settings file | Corrected in the briefs |
| S3 | Gybe and tack clips have no clean way to be filmed | Clips 1, 2 and the lake are required, the others only if a way is found |
| S4 | The cost measured next to three other jobs is skewed | M runs once, at the end, on a quiet PC |
| S5 | "Cost not higher" cannot be met by a search | A budget of 0.02 ms a tick per board |
| S6 | "One row worse = not joined" throws good work away | Rule 5 softened: a new FAIL or a hand above the eyes blocks; the rest the lead decides from the sheets |
| S7 | Two reviewers would both run Godot in the lead's folder | The sail's "before" pictures are taken in M's folder, which holds the same game until M runs |
| S8 | Max's "loose leech is ugly" was missing | Item 16, S2b and a row for the reviewer |
| S9 | The reviewer's sail sample could not be met as written | "The 20 never sampled" |
| S10 | It is daytime | Max is told; section 10 |
| S11 | Four import caches were not counted | Section 7, disk |

It could not check: Godot itself (the movie writer, the probe on the player's controller), whether
a hands-off player's controller holds a 60 s reach, and the real token costs.
