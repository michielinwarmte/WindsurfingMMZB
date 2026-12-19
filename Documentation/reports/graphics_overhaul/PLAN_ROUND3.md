# Graphics overhaul, round 3: what Max saw when he played it

Written 19 December 2026, 12:25, by the lead; changed at 12:35 after its independent check (section 8). It continues [PLAN.md](PLAN.md) (round 1) and
[PLAN_ROUND2.md](PLAN_ROUND2.md) (round 2); their rules, decisions and never-lists hold. Where this
page says something different, this page wins. The state is kept in [PROGRESS.md](PROGRESS.md).

## 0. In short

Max played the round 2 build (`5e1d349`, play folder `WindsurfingMMZB-play-19dec2026-graphics-r2`)
and named six things. Four investigations then measured them (section 2). Round 3 builds three:

| Track | What | Who |
|---|---|---|
| G | The gybe: the sail never through the sailor, and a flip that is let go, whips over and fills, round a mast that stays near upright. Then the tack | Opus |
| I | Weight: the mast's top whips and springs back, the head and the leech shake and settle, the body's weight follows through when the board hits a wave | Opus |
| A | The arms: thick enough, in the pose the game draws them in | Sonnet |

Then one join, one independent look at the joined game against the build Max played, and a new
play folder. The stance is left alone, by Max's word (D15). The week stands at 73 % and stops at
78 %: this round is sized to those 5 points and has no repair round.

## 1. Decisions

D1 to D14 stand (PLAN.md, PLAN_ROUND2.md). New, from Max on 19 December 2026 at about 12:15:

| # | Decision |
|---|---|
| D15 | "Leave the stance for now." No steering switch, no physics switch, no picture-only trick for the upright sailor in this round. D14's question is answered: not now |
| D16 | The gybe's fault is that the sail goes through the sailor ("It goes through the sailor"; seen "in the gybe"). That is the first thing to mend |
| D17 | "Keep the stop at 80 %": the items in order of importance, stop at 78 %, the rest waits for Monday's reset and Max's word |
| D18 | Max's six points, his words: "character is standing upright way too much (weird because you can compare to videos)"; "the arms are way too thin"; "mast and loose leach should also move when mass inertia. so when you hit waves the sail moves accordingly"; "the sail going through the player"; "gybing is not good the sail rotates there is no flip"; "mass inertia as a whole". And: "make a plan as before and an independent reviewer the results" |

## 2. What the investigations found

Full findings (not in git): the reviewer's `.screenshots/review/joined_r2/INVESTIGATION.md` in the
lead's folder; `.sim_output/inertia/INVESTIGATION.md` in `-graphics-rig`;
`.sim_output/arms/INVESTIGATION.md` in `-graphics-body`.

| Max's point | What was measured | Kind | Round 3 |
|---|---|---|---|
| The sail through the player | A new clash probe (the body as capsules on its bones against the mast, the boom and the cloth). On a reach: no clash. In the gybe at 18 kt: the cloth through the right arm (3 to 5 cm) as the flip starts, the cloth and then the mast through the right thigh (4 to 8 cm), the mast through the left shin all the way out; at 12 kt through the torso (11 to 15 cm). **The tack is worse:** the mast and cloth through the thigh, the torso (up to 17 cm) and the head, and after it he stands inside the mast and sail while the board is stalled | a, part b | Track G |
| "The sail rotates, there is no flip" | Against video 01: (1) the game's mast lies 25 to 55 degrees back through the flip, because the physics throws its rake from 25 forward to 25 back in one tick at the swap; the real mast is carried forward and across, near upright. (2) The game's swing has an even pace; the real one is slow, whips over in 0.2 to 0.3 s, and slows at the catch. (3) The sail stays one stiff plate and its belly goes over mid-swing; the real one is slack while it turns and fills with a snap. (4) The sailor stands tall; the real one is low and compact. (5) The board slows from 9 to 5 kt; the real one planes through | a for 1 to 4 (drawn later), b for 5 | Track G |
| Mast and leech with mass inertia; inertia as a whole | Nothing in the picture has weight: every drawn motion follows its target without overshoot and nothing reads an acceleration. The rig nods with the board as one stiff stick (the physics welds it to the deck in pitch). In a reach over waves: vertical acceleration up to 0.38 g, pitch acceleration up to 596 deg/s2 at 24 kt, mainly at 1.2 and 2.4 Hz; the masthead would feel up to 48 m/s2 | a; the weld is b | Track I |
| The arms too thin | The built body at rest: upper arm 31.1 cm round (a study of 15 professional windsurfers: 32.9; strong athletes 33 to 38), forearm 26.2 (27 to 30), wrist 14.4 (16 to 17.5); the lean build 26.8 and 23.9. The wetsuit is drawn as skin with no thickness while the vest adds 2 cm to the trunk. **But in the game's pictures the forearm reads about half as thick as real** (0.3 of the face's width against 0.55 to 0.65), far thinner than the model at rest: so the arm probably loses thickness in the pose (the twist of the grip, the bent elbow). Not yet measured | a | Track A |
| Standing upright | Measured in round 2: the player's steering holds the rig upright; the picture cannot mend it | b | Not in this round (D15) |

Also the physics' own, for the team (not built here): the rig welded to the deck in pitch
(`rig_pitch_with_deck` 1; the candidate of 14 December, 0.25, is Max's open decision and would
let the rig stand steadier over chop); the body follows the board's up and down more than in
video 07 (0.90 to 1.13 against 0.71); the default sea is a smooth swell where slams are rare, so
weight will show most at 24 kt with waves, in gusts and on landings.

## 3. Rules added for round 3

PLAN.md section 3 and PLAN_ROUND2.md section 3 stand. Added:

1. **One owner per manoeuvre.** Round 2 split the gybe between two tracks and they met only after
   the join. Track G owns the gybe and the tack end to end: the drawn rig and the sailor in them.
2. **The clash probe is a gate.** `tools/graphics/clash_probe.gd` (track G copies the reviewer's):
   no body part deeper than 3 cm inside the mast, the boom or the cloth at any tick of the gybe at
   12, 18 and 24 kt on both tacks, sailed with the player's keys: through the flip and on the way
   out. After the flip's window the mast is the physics' own, so there the sailor makes room (the
   front foot and shin). Builder and reviewer use the same probe. A test holds it.
3. **Drawn later, never elsewhere (rule 7 of round 2), applied to the flip.** At the swap the
   physics moves the boom's side and the mast's rake in one tick. The picture may take the flip's
   own time (0.6 s on the plane, 1.6 s off it) to get there, mast and sail together, and must end
   where the physics has them: the drawn mast starts toward the physics' mast at the middle of the
   swing, moves one way only, and is within 2 degrees of it when the window ends (a test). No jump
   and no drift after it. Outside that window the drawn rig is the physics' rig.
4. **Weight is the picture's own bend, not the rig's place.** A spring may bend the mast's top,
   twist the head, shake the leech and dip the trunk. It may not move the rig's direction, the
   hands, the hips or the feet from where the physics has them.
5. **Measure in the pose.** The arms are measured as the game draws them (the reach's pose, the
   hands closed on the boom), not only at rest.
6. **Who owns which file.** G: `drawn_rig.gd`; the lines of `windsurfer.gd` that pass the drawn
   rig to the sail and the figure (about 440 to 470); the flip's part of `rig_visuals.gd`; the
   sailor's gybe and tack, which live inside `solve`, `_place_hands`, `_place_feet` and
   `_wanted_hips` of `figure_skeleton.gd`; the tests `test_drawn_rig.gd`, `test_sailor_figure.gd`
   and `test_rig_visuals.gd`. I: `rig_flex.gd`, `figure_body_cues.gd` and a new test file
   `test_rig_flex.gd`; in `rig_visuals.gd` only a few lines in `_set_cloth` and in
   `figure_skeleton.gd` only one offset at the end of `solve()`, each calling its own file; it
   does not touch `windsurfer.gd` (it reads the physics through the `get_parent().get("sim")`
   pattern `rig_visuals.gd` already has). A: the Blender builders, the model, `sailor_suit.gdshader`,
   the forearm's twist in `skinned_sailor.gd` (`TWIST_SHARE`) and the body's tests. Nobody touches
   `Game/sim/` or `player_controller.gd` (the rake's throw at the swap comes from there and stays).

## 4. The work

Each track gets a new branch from the lead's head (the commit that holds this plan; the game in
it is `5e1d349` plus round 2's free-hand repair `f616383`).

| Track | Folder (in `C:/Users/Max de Dikke/source`) | Branch | Brief | Cap |
|---|---|---|---|---|
| G | `WindsurfingMMZB-graphics-figure` | `graphics/r3-gybe` | [briefs/r3_G.md](briefs/r3_G.md) | 60 min |
| I | `WindsurfingMMZB-graphics-sail` | `graphics/r3-weight` | [briefs/r3_I.md](briefs/r3_I.md) | 45 min |
| A | `WindsurfingMMZB-graphics-body` | `graphics/r3-arms` | [briefs/r3_A.md](briefs/r3_A.md) | 40 min |
| Lead, join, the look | `WindsurfingMMZB-graphics` | `graphics/overhaul-18dec` | | |
| "Before" (what Max played) | `WindsurfingMMZB-graphics-rig` | `graphics/r2-play` (`5e1d349`) | | |

**Track G, done when:** the clash probe's table before and after (the gate of rule 2 met in the
gybe; the tack as far as the time allows, with its numbers); sequences at 0.1 s steps, close, from
high and from the side, next to video 01, that the builder has opened; the flip still takes 0.6 s
on the plane and 1.6 s off it and ends where the physics has the rig; no joint moves more in one
tick than round 2's worst (hand 8 cm, knee 4.4 cm, pelvis 2.2 cm, head 6 cm).

**Track I, done when:** on a real reach over waves at 18 and 24 kt the masthead's lag, the head's
extra twist and the trunk's dip each leave their rest value (a getter and a test on the range for
each), each settles within about half a second with no drift, nothing of rule 4 moves, and the
picture cost for 21 boards rises by less than 0.05 ms a tick; sequences at 0.05 s steps from the
side and from astern through the biggest pitch acceleration, before and after, that the builder
has opened. The cost is timed on the update alone, in a loop, not on a whole game
next to other runs.

**Track A, done when:** the default sailor's arm in the reach's pose measures: upper arm 34 to
37 cm round, forearm 28 to 30, wrist 16 to 17.5 (the lean build not under 31 and 26); in a close
picture the forearm is 0.5 to 0.65 of the face's width; no sleeve through the vest or lycra at the
shoulder, the hands still close round the boom; the body's tests pass or are changed keeping what
they guard.

## 5. Milestones

| Step | What | Who |
|---|---|---|
| 0 | This plan and the briefs checked by someone who wrote none of it; blockers answered in section 8 | Opus, 10 minutes |
| 1 | G, I and A side by side | Opus, Opus, Sonnet |
| 2 | Join in the lead's folder; the whole test suite and the check; nothing forbidden changed | the lead or Sonnet |
| 3 | **The independent look at the joined game** against the build Max played: the clash probe and the gybe's sequences, the flip against video 01, the tack, weight over waves and in a gust, the arms; PASS, MINOR or FAIL, and better, same or worse | a new Opus reviewer ([briefs/r3_REVIEW.md](briefs/r3_REVIEW.md)), with round 2's reviewer's sheets and probes as its "before" |
| 4 | A new play folder `WindsurfingMMZB-play-19dec2026-graphics-r3` from the final commit (round 2's stays) | Sonnet (track M's agent) |
| 5 | The state in PROGRESS.md, the summary for Max | the lead |

There is no repair round in the budget. A row that fails the look is reported as failing; a
track that makes something that passed worse is taken out again (rule 5 of round 2).

## 6. Budget and stops

Measured 12:22: week 73 % (stop 78 %), 5-hour window 14 % (resets 16:30).

| Part | Week points |
|---|---|
| This plan, its check, the briefs | 0.4 |
| G (Opus, 60 min) | 1.3 |
| I (Opus, 45 min) | 1.0 |
| A (Sonnet, 40 min) | 0.4 |
| The join | 0.2 |
| The independent look | 0.7 |
| The play folder | 0.2 |
| The lead's turns | 0.6 |
| **Total** | **4.8: the week near 77.8 %** |

- **At 76 % with builders still out** (a second watch wakes the lead there): they are told to
  commit what works and report within five minutes. Nothing new is launched above 76 % except
  the closing steps.
- **The closing steps are never stranded:** the join with its checks, the look, the push and the
  state may run on past 78 % as far as they need, and never past Max's 80 %. The play folder is
  built only if the week is still under 78 % by then.
- **Cut in this order if short:** G's tack (Max named the gybe, D16); A's second step (the body's
  build numbers); the play folder's clips; I's third part (the body's follow-through: "mass
  inertia as a whole" is Max's own point, so it goes last). **Never cut:** the join with its
  checks, the look at what was built, the push, the state in PROGRESS.md.
- No wake-up after Monday 21 December 15:30. What is left waits for Max's word (D17).
- Disk: C: has 7.3 GB free; one more play folder is about 0.6 GB.

## 7. Not in this round

The stance (D15) and everything the rake study and round 2 named as the physics' own; the board
slowing in the gybe; the rig welded to the deck in pitch; the feet changing straps in the gybe
unless track G needs it for the gate; the face; the pocket bends and the dark leech panel on a few
brand sails; the frame rate with 21 boards on a quiet PC (still to measure, by the lead, when no
agent runs).

## 8. The independent check of this plan

An Opus agent that wrote none of it read the plan and the briefs against the code (19 December,
12:26 to 12:33). Verdict: start after two blockers are fixed. What it found and what was done:

| # | Finding | Answer |
|---|---|---|
| B1 | The stop at 78 % could strand the join and the look, which come last | Section 6: builders wrap up at 76 %; the closing steps may run to at most 80 %, Max's own limit |
| B2 | Three files had no owner or the wrong one: the lines of `windsurfer.gd` that pass the drawn rig on; the forearm's twist, which is in `skinned_sailor.gd`; the rig flex tests, which sit in a test file G edits | Rule 6 rewritten: G gets those lines, A the twist, I a test file of its own |
| S1 | Bringing an upright mast back to the physics' mast at the catch can lurch or drift | Rule 3: it starts at the middle of the swing, moves one way, and is within 2 degrees at the window's end, with a test |
| S2 | At 18 kt the mast is through the left shin after the flip's window; that mast is the physics' | Rule 2: there the sailor makes room; the gate covers the way out too |
| S3 | The head's spring would be kicked by the lift's jump at every flip | Track I: no kick while the sail is flipping or slack |
| S4 | A cost of 0.05 ms cannot be measured next to three other runs | Timed on the update alone, in a loop |
| S5 | The cut order dropped Max's own point (inertia as a whole) before the tack, which he did not name | Section 6: the tack is cut first |
| S6 | The rake's throw comes from `player_controller.gd` | Named off-limits in rule 6 |
| S7 | The sailor's gybe has no functions of its own; the brief named a measuring tool | Rule 6 and the briefs name the real places |
| - | Resuming round 2's reviewer would re-read a long, cold context | A new reviewer, with the old sheets and probes as "before" |

It found the named facts right (the 2 Hz mast spring, the fields the picture may read, the probes,
the builders, the budget against round 2). It could not check whether the rig's turning rate
reaches boards on another PC in LAN play.
