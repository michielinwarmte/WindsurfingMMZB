# The tactics simulator plan: a fin slalom AI that is fast, varied and not wasted (17 December 2026)

For Max and Michiel. Written by Claude (Opus 5.5) from a chat with Max on 17 December 2026, after reading the code of
[sail-env](https://github.com/tringermate/sail-env) (commit 94e8ec0, 30 October 2026) and the parts of this game it
connects to (`main` at 19ec1cc). The research behind it: [../research/open_source_and_science_17dec.md](../research/open_source_and_science_17dec.md).

**Revision 2, 17 December 2026 (Claude, Opus 5.5):** the main claims checked by reading the game's code, sail-env's code and the
newest physics branch. Max's decisions D1 to D9 are unchanged. What changed and why is in section 16.

**Nothing is built yet.** Numbers marked *estimate* are proposals; Max sets them in session 1. Every phase ends at a
stop written in section 9.

---

## 0. In one page

- **What:** train the AI sailors' tactical brain ("the head") in a fast 2D racing world, our own version of sail-env,
  and let it sail in the game through the existing brain files and AI hands.
- **Why there:** the game's physics runs on the CPU in GDScript at 4 to 6 times real time per board; sail-env runs
  tens of thousands of decisions a second on a laptop CPU. Training that takes nights in Godot takes minutes to hours
  there.
- **What it races:** fin slalom only, mark to mark, a gybe at every mark, no free downwind (Max's drawing, 2.2).
- **What makes it last:** the brain decides *what* (head up, gybe now, hold back), never *how*; it sees the board
  through a measured "board card" and in seconds and ratios, and it trains on a range of boards, so a physics change
  needs no training or a short top-up (sections 4 and 12).
- **What keeps it honest:** everything is drawn at random; hold-out races and unseen combinations are tested; Godot
  is the only judge; Max's feel test is a stop between big changes (sections 5 and 9).
- **Order:** faster first, believable second (Max). The **start alone** goes the whole way first, from the fork into the
  game (sessions 1 to 8), because it is the biggest gap and it tests the risky part, a brain trained in one world
  sailing in another, before most of the money is spent. The gybe marks, the full race and the fleet come after it.
- **What it cannot fix:** the speed lost *inside* a gybe. The controller sails the gybe, not the brain; that is backlog
  story E09.S22 (the AI's carve) and waits for Max's OK (TQ13).
- **How a brain gets into the game:** exported to `Game/race/brains/slalom_<run>_best.json` and raced through the
  existing `brain:<name>` door (4.9). **Where it trains:** tarpie2's RTX 3080 Ti on Linux by default (11.1).
- **Effort and cost** (*estimate*): 8 sessions to the first trained start (training 1), 21 in all; 1 to 3 million tokens
  a session; on the Pro plan about 2 to 4 weeks to training 1 and 8 to 12 weeks in all, at 2 to 4 sessions a week. The
  training itself costs no Claude tokens: it runs on the team's PC (section 10).
- **Answered on 17 December 2026:** build on `physics/realism-on` (TQ11); no fix of the rule skipper's start first, straight to the
  neural network (TQ12); decisions twice a second (TQ1). Where the work stands: `tactics_sim_PROGRESS.md`.

---

## 1. Goal and decisions

**The goal (Max, 17 December 2026):** racing against the AI feels like racing against real people: different sailors,
each recognisable, life in the fleet. **First they have to get faster;** believability is the end goal.

| # | Decision (Max, 17 December 2026) |
|---|---|
| D1 | Faster first, believable second |
| D2 | Personas as an input to one network (Claude's choice, asked by Max; reasons in 6.2) |
| D3 | Mistakes with a cause, not random noise |
| D4 | Recognisability and feel are tested; the feel test with Max is a real stop between big changes |
| D5 | First a basic head for speed, with the persona and pressure inputs in place, neutral |
| D6 | Fin slalom only, mark to mark, no free downwind; course racing and foils are out |
| D7 | No one-trick ponies: a head that breaks on a small change of wind, water, course or fleet fails, whatever its best numbers (as Max said on 8 November, `AI_TRAINING_METHOD.md`, "Why") |
| D8 | All training happens in our sail-env fork; Godot measures the board before and judges the brain after |
| D9 | Claude maintains the fork; the procedure lives in the repository, because a chat remembers nothing |

Unchanged rules this plan obeys: `Game/sim/` is Michiel's (nothing here touches it); every AI board in the game
runs the same physics and controller as the player; the AI is judged only by `AI_TRAINING_METHOD.md` (random races
through the game's doors, checks, hold-out); nothing goes to `main` without the team.

**Where it sits in the backlog.** The neural brain is the team's goal (backlog Q26). This plan is a new route to
E09.S14 (the brain learns the whole race) and E09.S15 (one brain, many personas), for slalom only. Session 1 adds a story
for it to E09 and links those two, so the two routes do not run side by side unnoticed.

### 1.1 The ground it is built on (TQ11, before session 1)

`main` stands at 13 November. The newest physics, `physics/realism-on` (14 December), is 371 commits ahead of it and not
merged. There the board sails differently: H6 (the hull's drag on the way onto the plane) and F2 (the fin) are on, by
Max's choice of 13 December. From the two polars in the repository, at 18 kt:

| True wind angle | 110° | 120° | 125° | 130° | 135° |
|---|---|---|---|---|---|
| `main` (`skipper_polar.tres`), m/s | 13.0 | 12.2 | 10.3 | 8.9 | 7.8 |
| `physics/realism-on` (`skipper_polar_realism_on.tres`), m/s | 13.6 | 13.4 | 9.8 | 8.1 | 6.6 |

So the edge where the board drops off the plane moved. Start timing moved too: on that branch the rule skipper starts
later on the lake, because the board takes longer to get going (`FOR_MAX.md`, item 2). **Every number of the rule skipper in this
plan (0.58 over the line, 78 % on time, 0.29 of the speed kept in a gybe) was measured on the old physics** and is
measured again in session 4 on the branch TQ11 chooses.

Proposed: build on `physics/realism-on` or whatever it is merged into, and write the physics commit in every result. If
Michiel expects more changes to speed, drag or turning within weeks, sessions 1 to 3 can go ahead; the card waits.

---

## 2. Scope

### 2.1 In

The fin slalom head: the start, the reaches, the gybe marks, the finish, alone and in a fleet, on open water and on
lake-shaped water, in 14 to 30 kt; personas, pressure and mistakes; the tools to measure, train, test and maintain it.

### 2.2 The course (Max's drawing, 17 December 2026)

A reaching start from a slanted line, then S1 to S5 and the finish, the legs zigzagging down the wind, a gybe round
every mark, each mark with its zone. No free downwind: every leg goes from mark to mark, from square to the wind to a
broader reach.

| What | Range (*estimate*, TQ7) |
|---|---|
| Marks | 3 to 7, alternating sides, a gybe at each |
| Leg angle | from square to the wind (true wind angle 90°) down to a limit that depends on the wind: 120° below 20 kt, 125° from 20 kt, 130° from 22 kt (see below) |
| Leg length | 150 to 500 m |
| Start | a slanted line (length 60 to 150 m, bias drawn), the start area upwind of the committee boat as the game has it; the first leg a reach to S1 |
| Finish | a line square to the last leg, 100 to 300 m after the last mark |
| Placement | any wind direction, either side first; on the lake fitted to the water with the course fitter's shore margins |

**Why the leg angle has a limit.** D6 says no free downwind: straight from mark to mark. On deep legs the fastest way is
*not* straight, but a broad reach with an extra gybe, so a fast brain would learn exactly what D6 rules out. Worked
out from the two polars for a 300 m leg, before the time the extra gybe costs:

| Wind | Leg at 120° | Leg at 125° | Leg at 130° | Leg at 135° |
|---|---|---|---|---|
| 18 kt, `main` | straight is fastest | the detour saves 1 s | 2 s | 4 s |
| 18 kt, `physics/realism-on` | straight is fastest | 5 s | 8 s | 13 s |
| 24 kt, both | straight is fastest | straight | straight | straight on `physics/realism-on`; 2 s on `main` |

The limits are read from the board card, so they move with the physics. Deeper legs are a decision for Max (TQ7).

The game does not draw this course yet: `RandomCourses.slalom()` has a run of 300 to 800 m straight down the wind to
mark 2 (a free downwind leg) and 2 to 5 marks. Session 10 adds the generator. The start (training 1) does not need it:
the suite's `--kind=slalom` already draws slalom starts.

### 2.3 Out

Changes to `Game/sim/`; everything upwind (Max: slalom training only); course racing; free downwind legs; foils; the unsteady sail and pumping
(research report, section 5: Michiel's call, independent of this plan).

---

## 3. What sail-env is, from its code

| Part | In sail-env (read 17 December 2026) | What we do with it |
|---|---|---|
| Licence | MIT, © 2026 Máté Tringer | Keep `LICENSE`; list our changes in `UPSTREAM.md` |
| Boat | J/70 polar from ORC certificates; speeding up a first-order lag (τ 4 s); slowing down a drag force balance; turning 20°/s; a gybe costs 10 % of speed; luffing is 12 % of the polar | **Replaced** by a model fed from our board card (4.2), with a planing state |
| Time | one decision per `dt` = 1 s, four 0.25 s sub-steps; `dt` is a field | `dt` = 0.5 s, as the game's skipper thinks (2 Hz) |
| Courses | starts; a windward-leeward race over 2 laps | **Replaced** by the slalom of 2.2 |
| Rules | a subset of the RRS: 10, 11, 12, 13, 22.2, mark-room 18 (zone 3 boat lengths), optional 16.1; contacts on capsules; a penalty is a 360° turn, at once in the start tasks and after getting clear in the race | **Kept**, set to our numbers: the zone 15 m as `RaceRules.ZONE_M`, our hull length and beam |
| Wind shadow | a cone along the apparent wind, 6 boat lengths, 12° half-angle, 0.75 of the wind right behind | **Kept**, set to `wind_shadow_default.tres` (deficit 0.075, length 20 m, 2.5 m half-width, 8° spread). The game lays its shadow along a trail of drifting puffs that bends through a gybe and adds several shadows up; sail-env has a straight cone and takes the strongest. Good enough at 7.5 % |
| Weather | moving shifts, puffs and lulls, a pressure gradient, current, waves (a speed factor) | **Kept** as the wind draw (5.1); waves come from our card per sea state instead |
| Actions | 7, discrete, once a second | **Replaced** by our 8 intents (4.4) |
| Observation | 60 to 94 numbers, fixed scaling, **no running normalisation** | **Replaced** by our list (4.3), same principle |
| Network | actor and critic each 2 hidden layers, tanh, orthogonal init; the actor's last layer linear. 64 wide for the starts, **128 for the bundled full-race brain** | **Kept**: `Game/race/neural_net.gd` runs any width (tanh hidden, linear out). Start at 64; 128 costs about three times the work per decision in the game, measured before it is chosen |
| Training | PPO (PureJaxRL style), several seeds in parallel; staged rules (easy first); a sampler over start situations; **kickstarting** from a teacher agent; a **league** of frozen past selves and fixed agents as opponents | **Kept**, all of it |
| Export | JSON, layers with W (inputs × outputs) and b | **Replaced** by our brain format (4.6; W transposed) |
| Starts it reports | solo: RL 86.5 % good starts against its hand-written sailor's 17.6 %; 5-boat fleet: 69.2 % against 7.2 %. Solo trained 20 M steps a seed over 5 seeds; fleet 8 M steps a seed over 3 seeds, warm-started from solo | Shows the method works on starts. Its hand-written sailor is weak (17.6 %); **our rule skipper is not** (78 % on time), so expect a smaller win |
| Full race it reports | alone, 21 to 28 s faster than its hand-written sailor over about 700 s (3 to 4 %), part of it that sailor's slow gate rounding. It took 200 M steps a seed, kickstarted from an earlier run, on an RTX 4090. **A separate start brain sails the start**; the race brain takes over after it | The full race is much harder than the start. We allow two brains too (4.6) |
| What it does not have | real tactics from the observation alone ("the open problem", its README); its full-race recipes are said to be in `sail-rl`, which is not public (404 on 17 December 2026). The bundled `sail_env/pretrained/racer/config.yaml` does hold the settings | Phases 7c and 8 are research, not a recipe to follow |
| Speed it reports | Ryzen 5 5600H laptop CPU, random actions, 1,024 episodes in parallel: solo 292,000 decisions/s, 5-boat race 44,500; on an RTX 4090 up to 3.7 M steps/s in training | Session 3 measures ours |

---

## 4. Specifications (version 1; frozen in session 1, versioned after)

All of it goes into `tools/sail_env/windsurf/SPEC.md`, the one file the fork and Godot both follow.

### 4.1 The board card (`board_card.json`)

Measured in Godot by `tools/board_card.sh` (new; built on `tools/matrix.sh`, `tools/push_check.sh` and the gybe drill
`run_race.gd --round_drill=gybe`). One block per wind (14, 18, 22, 26, 30 kt) and per sea state (flat, chop). Not 12, 18
and 24 as today's polar: training draws 14 to 26 kt and tests 28 to 30, and `SkipperPolar` holds its 24 kt values above
24 kt, so a brain would never see what really happens there:

| Field | Meaning | Measured by |
|---|---|---|
| `polar_twa_deg`, `polar_speed_ms` | settled speed per true wind angle, **twice: for a board that got onto the plane first, and for one that went there slowly** | as `skipper_polar.tres` is made today (`push_check.sh`, 150 s per case), with `--point_from_ms=9` and with the standard 5. They differ: at 14 kt and 130° 7.8 against 4.6 m/s (17 December 2026) |
| `best_reach_twa_deg` | fastest broad-reach angle for a mark-to-mark leg | from the polar |
| `planing_onset_ms`, `off_plane_speed_ms` | the speed at which it planes; its speed when it falls off | `matrix.sh` straight runs from rest |
| `t90_from_slow_s` | seconds from the start's hold-back speed to 90 % of target | `push_check.sh --timing=1` |
| `replane_s` | seconds from off the plane back to planing on a reach | matrix |
| `gybe_kept_share`, `gybe_slowest_ms`, `gybe_duration_s`, `gybe_radius_m` | a planing gybe at a mark: speed out over speed in, the slowest point, its length, its radius; **measured apart for gybes that stay on the plane and gybes that drop off it** (today's median 0.29 hides a middle half of 0.18 to 0.91: two kinds of gybe, not one) | the gybe drill (phase R), as `ai_suite_measure.py --what=roundings` measures it |
| `gybe_off_plane_share` | the share of gybes that drop off the plane | the gybe drill, checked on 100 or more gybes in full races: 8 of them kept 1.16, so the drill itself may cost speed (E09.S22 T3) |
| `gybe_fall_share`, `fall_cost_s` | the share of gybes that end in a fall; seconds a fall costs | the gybe drill and the matrix |
| `turn_rate_dps_by_speed` | the fastest turn at a few speeds | matrix |
| `physics_version` | the commit of `Game/sim/` it was measured on | git |

Two measurements on the same commit must agree within 2 % (*estimate*), or the tool is not trusted. The second one must
start differently (another length or starting speed): the tool has no chance in it without gusts, so the same command
gives exactly the same numbers and proves nothing (checked on 8 cases, 17 December 2026).

### 4.2 The board in the fork (from the card)

- **Target speed:** the card's polar at the boat's own wind and sea, interpolated; dirty air lowers the wind first.
- **Planing state:** above `planing_onset_ms` the board planes and accelerates toward target with a time constant
  τ = `t90_from_slow_s` / ln 10; below it, it accelerates to `off_plane_speed_ms` first and needs `replane_s` to plane.
- **A gybe** is a scripted manoeuvre of `gybe_duration_s` on a circle of `gybe_radius_m`. With probability
  `gybe_off_plane_share` it drops off the plane, with `gybe_fall_share` it falls and loses `fall_cost_s`; the speed out is
  the card's kept share for the kind of gybe it was. How well the gybe itself is sailed is therefore given; the brain
  chooses when and where to gybe, at what speed and with whom around it.
- **A gybe starts from a broad reach**, deeper than 100° true wind angle, as the game's controller needs. From a beam
  reach the board first bears away, and the fork charges that time too.
- **Hold back:** the target becomes the persona's hold speed (today `SkipperConfig.hold_speed_ms`, 2.5 to 3.5 m/s).
- **Turning:** limited by `turn_rate_dps_by_speed`.

### 4.3 What the network sees (`observation v1`, 89 numbers, index 0 to 88)

Fixed scaling, no running normalisation (as sail-env and `RaceObservation`), so nothing extra travels in the brain
file. Times use the board's target speed from the card. Built by `sail_env/windsurf/obs.py` and, identically, by
`Game/race/tactics_observation.gd` (new). The names go into the brain file and are checked on load.

| # | Name | Value / scale |
|---|---|---|
| 0 | `speed_share` | speed / target speed at this angle |
| 1, 2 | `twa_sin`, `twa_cos` | true wind angle |
| 3 | `planing` | 1 planing, 0 not |
| 4 | `in_manoeuvre` | 1 during a gybe |
| 5 | `since_manoeuvre` | seconds since the last one / `replane_s`, clipped at 2 |
| 6 | `countdown` | seconds to the gun / 60 (negative after it) |
| 7 | `line_margin_s` | time to the line at target speed minus the time to the gun, / 30 (the time-on-distance margin) |
| 8 | `over_line` | signed distance from the line / 50 m (> 0 on the course side) |
| 9 | `line_place` | where along the line it would cross: pin 0, boat 1 |
| 10 | `line_bias` | line bias / 15° |
| 11, 12 | `started`, `ocs` | flags |
| 13 | `next_time_s` | time to the next mark at target speed / 60 |
| 14, 15 | `next_bearing_sin`, `next_bearing_cos` | relative to the heading |
| 16 | `next_side` | +1 left to starboard, −1 to port |
| 17 | `next_out_twa` | true wind angle of the leg after the mark / 180° |
| 18 | `after_time_s` | time from the next mark to the one after / 60 |
| 19 | `marks_left` | marks still to round / 7 |
| 20 | `in_zone` | inside the next mark's 15 m zone |
| 21, 22 | `shift_sin`, `shift_cos` | wind at the board against the race's mean wind |
| 23 | `wind_share` | wind here / the race's mean wind |
| 24 | `gust_ahead` | wind 150 m upwind / the mean wind |
| 25 | `dirty_air` | the wind-shadow factor here (1 clean) |
| 26 | `card_gybe_cost_s` | time a gybe costs / 10 |
| 27 | `card_t90_s` | `t90_from_slow_s` / 30 |
| 28 | `card_radius` | `gybe_radius_m` / (target speed × 5 s) |
| 29 | `card_fall_share` | `gybe_fall_share` × 10 |
| 30 to 69 | 5 nearest boards × 8 | present; position forward, right in board-seconds (distance / target speed) / 10; heading sin, cos relative; speed share; "it has right of way over me"; "I am in its shadow" |
| 70 to 73 | persona (0 at first) | nerve, aggression, start spot, reaction to pressure, each −1 to 1 with 0 the middle |
| 74 to 76 | pressure (0 at first) | place / fleet size − 0.5; gap to the leader in seconds / 60; share of the race left |
| 77 to 80 | `polar_up_5`, `polar_up_15`, `polar_down_5`, `polar_down_15` | the card's target speed 5° and 15° higher and lower ÷ the target speed now, clipped at 2 |
| 81 to 83 | `shore_ahead`, `shore_left`, `shore_right` | seconds to the shore at target speed / 30, clipped at 1 (1 on open water) |
| 84, 85 | `penalty_owed`, `penalty_turning` | flags |
| 86 | `wanted_off` | the wanted wind angle minus the present one / 30° |
| 87 | `holding` | 1 while it holds back (intent 6) |
| 88 | `may_gybe` | 1 when the game would accept a gybe now (no manoeuvre under way, the gap over) |

**Why 77 to 88 were added.** Without them the brain is asked to act on things it cannot see:
- **The polar's shape.** The card's inputs told it what a gybe costs, not which angle is fast. Yet that is what a
  physics change moves (1.1), so "the new card needs no training" could not work.
- **The shore.** Half the races are on lake-shaped water. `ShoreLookout.water_ahead_m()` already measures this.
- **A penalty** it has to sail off, **what it last asked for** (the intents are steps from it) and **whether the game will
  listen.**

The neutral value is 0, not 0.5, because an input at 0 adds nothing. While inputs 70 to 76 are held at 0 their weights
are not trained. Before phase 8 those weights are set to 0, so switching the persona on changes nothing until
training 3 teaches it. The inputs being there saves a new brain file, not the training.

The list and its count are frozen in session 1; any later change is a new spec version, and a brain only loads
against the version it was trained on.

### 4.4 What the network chooses (`actions v1`, 8 intents)

One choice every 0.5 s, the highest output wins. Godot carries it out with the existing machinery
(`LearnedSkipper.Driver` in a new "intent" mode, `AiHands`):

| # | Intent | In Godot |
|---|---|---|
| 0 | hold | keep the wanted true wind angle |
| 1, 2 | head up 5°, 15° | `wanted_twa_deg` toward the wind |
| 3, 4 | bear away 5°, 15° | `wanted_twa_deg` away from the wind |
| 5 | gybe now | always a gybe: the driver bears away to 105° if the board is not that deep yet, then asks the controller for the manoeuvre. No intent can take the board up through the wind |
| 6 | hold back | `hands.hold_speed_ms` = the persona's hold speed, until intent 7 |
| 7 | full power | `hands.hold_speed_ms` = 0 |

**"Gybe tight" is not in version 1.** The game cannot do it: `PlayerController._turn_key_along()` gives AI hands no turn
key in a manoeuvre. If Max approves the carve (E09.S22, TQ13) it becomes intent 8 in version 2, measured on the card first.

The game's existing guards on how often a gybe may be asked for stay (`LearnedSkipper.Driver`): the fork
applies the same guards, so the brain never learns a move the game refuses.

### 4.5 The reward

- **Training 1 (the start):** there is no finish to reward, so it is paid as the suite judges (`score_m`): how far up the first
  leg it is 30 s after the gun, in board-seconds (metres / target speed / 30). Crossing early costs what it costs in
  the game: going back.
- **Phase A (faster, from training 2 on):** −1 per 60 s until the finish; finishing +1; a fall, an OCS restart and a
  penalty turn cost their own time through the physics.
- **Shaping on the time-to-go** at target speed, in both: each decision is paid γ × potential after − potential before.
  In exactly this form it does not change which policy is best.
- **Contacts:** −2 for the board at fault and −0.5 for the one with right of way, as sail-env pays them. (−0.5 for
  everybody would make a collision cheap.) Both are checked in phase 7c against the places.
- **Looking far enough ahead (γ, the discount).** sail-env's start setting, 0.99 per decision, would at our two
  decisions a second look about 50 s ahead: shorter than a start's countdown and far shorter than a race. Its
  full-race brain uses 0.999. Ours: 0.998 for the start, 0.999 for the race (*estimates*, swept in trainings 1 and 2b).
- **Phase B (believable):** each persona input gets something to gain, or the network learns to ignore it:

| Input | What it changes in the reward |
|---|---|
| nerve | the shape of the place score: at −1 every place counts the same step, at +1 nearly everything is in winning. That is what makes a gambler prefer "first or tenth" to a safe fourth; a bigger weight alone would not |
| aggression | how much a contact and a near miss cost it (never 0) |
| start spot | a small bonus for crossing near its own spot |
| reaction to pressure | moves the nerve with the place and the share of the race left, before the place score is worked out |

### 4.6 The brain file (`windsurfing-brain-2`)

The `windsurfing-brain-1` layout `NeuralNet.from_dict()` reads (per layer `w` as rows per neuron, `b`, `act`), plus:
`action_mode: "intent"`, the action names, the observation names and spec version, the board-card range it was
trained on, the decision interval, the fork commit and the training run. `tools/sail_env/windsurf/export_brain.py`
writes it (sail-env's W is inputs × outputs: transposed).

Two things the loader does not do today and session 6 adds for `intent` brains: `NeuralNet.from_dict()` never looks at
the `format` field, and `select_inputs()` fills a missing input with 0 and only warns. Both must become an error.

**One brain or two.** A file may hold the start alone (`"part": "start"`). `LearnedSkipper` then hands over to a second
brain, or to the rule skipper, once the board has crossed the line. So training 1's start can race in the game at
once, and phase 7b may keep two brains if one does not learn both (sail-env's racer is two).

### 4.7 The draws (every training race; *estimates*, TQ8)

| What | Range |
|---|---|
| Course | 2.2 with 3 to 6 marks (7 kept back); open water 50 %, lake-shaped water with a shore 50 % |
| Wind | 14 to 26 kt; steady 30 %, sail-env's moving shifts and puffs 70 % |
| Water | flat or chop, with the card's matching block |
| Board | around the measured card: speeds × 0.7 to 1.3, **the polar's angles shifted by −10° to +10°** (the edge of planing moves with the physics, 1.1; a scale alone never moves it), gybe cost × 0.5 to 2, `t90` × 0.6 to 1.6, radius × 0.7 to 1.5, fall share × 0 to 3 |
| Fleet | 1 to 12 boards (13 to 16 kept back as unseen) |
| Start | the game's countdowns of 2, 3 and 5 min, the race beginning with anything from 20 s to all of it left (most of a long countdown teaches nothing); drops in the start box, behind the line or anywhere it can still reach the line from |
| Opponents | the league: frozen past selves, the rule sailor (4.8), and (phase B) copies with random persona values |

**Kept back as unseen combinations** (never trained, tested in 9.3): 7 marks (training stops at 6), 28 to 30 kt
(training stops at 26), fleets of 13 to 16, legs 5° deeper than 2.2's limit. In Godot too: `random_suite.py` draws open
water at 14 to 26 kt, so session 10 gives it an option for the unseen set.

### 4.8 The rule sailor in the fork (teacher and opponent)

A port of the game's slalom start and gybe logic (`Skipper._slalom_start_heading()`, `_slalom_run_heading()`,
`SkipperConfig.slalom_timed_run`, `_time_to_cross_s()`) to the fork's intents; the start in session 5, the gybe marks in
session 12. Three uses: a sanity check that the fork behaves like Godot (session 5's stop), the kickstart teacher that gets training going, and an opponent in the
league.

### 4.9 From the fork to the game, step by step

What travels from Godot to the fork, and from the fork back into the game. Every arrow is a file, a command and a
check; nothing is copied by hand.

**Godot → fork (before training):**

| What | Made by | File | Read by |
|---|---|---|---|
| The board card | `tools/board_card.sh` (sessions 4 and 11) | `Game/config/board_card.json` | `sail_env/windsurf/board.py` |
| The courses | `Game/race/slalom_courses.gd` (session 10); the fork has the same generator in `slalom_course.py`, and `tools/sail_env/windsurf/export_courses.sh` writes 1,000 Godot-drawn courses so a test can check both draw the same shapes | `.sim_output/sail_env/courses_<seed>.json` | the parity test |
| The rules' and shadow's numbers | `RaceRules.ZONE_M`, `wind_shadow_default.tres` | read by a small exporter at session 5 into `tools/sail_env/windsurf/game_numbers.json` | `slalom_env.py` |
| The personas (phase B) | `Game/race/personas/*.tres` | exported to `tools/sail_env/windsurf/personas.json` | the draws (4.7) |
| Parity situations | a dev scene that freezes 200 race moments (session 7 for the start, 13 for the rest) | `.sim_output/sail_env/parity_situations.json` | parity test 1 (9.1) |

**Fork → game (after training):**

1. **Pick the seed.** Training runs several seeds; `python -m sail_env.windsurf.evaluate <run>` scores each on the
   fork's hold-out and unseen combinations (9.2, 9.3) and names the best.
2. **Export.** `python -m sail_env.windsurf.export_brain <run> --seed <n> -o Game/race/brains/slalom_<run>_best.json`
   writes `windsurfing-brain-2` (4.6): the layers with W transposed to `w` rows per neuron, `act` tanh for the hidden
   layers and linear for the last, and the note: `action_mode: "intent"`, `decision_ticks: 30` (0.5 s at the game's
   60 Hz), the observation names and spec version, the action names, the board-card range it was trained on, the fork
   commit, the run.
3. **Check it loads.** `tools/check.sh`, and a unit test that loads every `slalom_*` brain, compares its observation
   names and spec version with `tactics_observation.gd`'s, and runs one forward pass. A brain whose names or version
   do not match is refused with an error, never sailed.
4. **Run it in the game.** The existing door: `brain:slalom_<run>_best` in `tools/race.sh --skippers=...` and the
   suites (`Skippers.make()` loads `Game/race/brains/<name>.json`; `LearnedSkipper` reads `decision_ticks` from the
   note). Session 6 adds the intent mode and a `--skippers` option to `random_suite.py` so the suite can race a brain.
5. **Judge it** (9.4, 9.5): only a brain that passes replaces the one before it.
6. **Show it in the menu.** The Race page lists the newest `*_best.json` by the old curriculum's stage names
   (`race_page.gd`); session 8 adds the `slalom_` brains to that list, behind the rule skipper until TQ5 says
   otherwise.
7. **Commit** the brain, the board card it was trained against and the run's summary together, on the session's
   branch (brains are built files and are committed, `CLAUDE.md`).

---

## 5. No one-trick ponies (D7)

- **Everything drawn** (4.7), every race, never a fixed list.
- **Three tests never trained on:** (1) hold-out seeds from the same ranges; (2) the unseen combinations of 4.7;
  (3) the real game through its own doors (the menu's setups, R, random drops).
- **The gap gate:** results on (1) and (2) within 10 % of the training draw (*estimate*), reported every phase. A
  head that is excellent on its training and poor on the unseen is rejected.
- **Behaviour variety:** if every board starts at the same end or gybes at the same spot whatever the race, it learned
  a trick; the variety measures of 9.6 catch it.

---

## 6. Personas, pressure and mistakes

### 6.1 The persona stays the same person (session 2)

Today `Persona.to_skipper_config()` draws the risk and the nerve afresh each race (`_today(risk, ...)`,
`_today(start_nerve, ...)`). Split:
- **Fixed per person:** `risk`, `start_nerve`, `aggression`, `start_spot`, `start_style`, `gust_appetite`, and a new
  `pressure_response` (how pressure changes it: −1 calmer, +1 bolder).
- **Varying per day (form):** `start_timing`, `gybing`, `boat_speed`, `upwind_sense` (it also sets how well the skipper
  sees gusts and dirty air), `downwind_sense`.

The persona's other fields play no part in a slalom and are left as they are.

Test: over 100 seeds each persona's fixed traits are identical and its form varies by its `consistency`.

### 6.2 Why one network with persona inputs (D2)

One brain to train, maintain and re-measure instead of twenty; the persona values are four inputs, varied in phase B,
each with its own effect on the reward (4.5); the network learns how a bold nerve sails differently from a careful one. Separate brains per persona would multiply training
and maintenance by the number of personas and never learn what they share.

### 6.3 Pressure

`place`, `gap to the leader` and `race left` (4.3, 74 to 76). In phase B the reward's place term (4.5) makes the
choices that pay when behind (the inside at a mark, a bolder start) worth it to a bold persona and not to a careful one.

### 6.4 Mistakes with a cause (D3; in Godot, not trained)

A layer between the brain's choice and the hands (`Game/race/human_errors.gd`, new):

| Mistake | Size grows with |
|---|---|
| Misjudging the line by up to 2 s (*estimate*) | pressure × bolder persona; less with `start_timing` |
| Seeing a gust late | less `gust_appetite` and `downwind_sense` |
| Starting a gybe early or late at a mark | pressure; less `gybing` |
| Steering wobble and reaction | as today: `steering_noise_deg`, `reaction_time_s` |

In the fork the same kinds of error are drawn during training (small, random), so the brain learns to sail with
imperfect hands and is not surprised by them.

---

## 7. Where things go

```
tools/sail_env/                    sail-env vendored at 94e8ec0, its LICENSE kept
  UPSTREAM.md                      what we changed and why
  sail_env/windsurf/               our parts
    SPEC.md                        section 4, versioned
    board.py                       4.2, from board_card.json
    slalom_course.py               2.2, the same draws as the Godot generator
    slalom_env.py                  the environment: start, legs, rules, shadow, draws
    obs.py, actions.py             4.3, 4.4
    rule_sailor.py                 4.8
    export_brain.py                4.6
    retrain.py                     section 12
  configs/windsurf_*.yaml          one per training phase
  tests/windsurf/                  unit and parity tests
tools/board_card.sh                4.1 (and Game/dev/run_board_card.gd)
Game/race/slalom_courses.gd        2.2 (the game's generator)
Game/race/tactics_observation.gd   4.3
Game/race/human_errors.gd          6.4
Game/race/learned_skipper.gd       + the "intent" mode
Game/race/persona.gd               6.1
Game/config/board_card.json        the measured card the game's brain was trained against
Game/race/brains/slalom_*.json     the trained brains
Documentation/reports/racing/tactics_sim_PROGRESS.md   each session's result and the token ledger
```

---

## 8. The sessions

**Type `/slalom` in a new chat, in the repository's folder. That is all:** it finds the next session, does it, and gives each part to the
right model by itself (8.2). One session per chat (the Pro plan's limits; section 10). The Model column names the model
that does the main work. Each session: run the tests, commit on its own branch (`tactics/<n>-<name>`), write its line in
the progress file.

**The start first, all the way into the game (sessions 1 to 8).** In the first version of this plan a brain sailed in the
game only after the whole racing world was built (session 11). Now only what a start needs is built first.

| # | Session | Model | Done when |
|---|---|---|---|
| 1 | **Spec**: SPEC.md (section 4 made exact), the questions of section 14 answered with Max, the backlog story, the progress file | Opus xhigh | Max (and Michiel for TQ2 and TQ11) agree |
| 2 | **Persona fixed per person** (6.1) | Sonnet | The new test green; `tools/persona_matrix.sh` still shows the specialists; `tools/test.sh` and `tools/check.sh` green |
| 3 | **Fork set-up**: vendored, installed by section 11 on the machine of TQ10, `tools/sail_env.sh`, the versions pinned; then **sail-env's own solo start trained unchanged**, as proof the machine can train | Sonnet | `pytest tools/sail_env/tests` green; `jax.devices()` shows the expected device; our run of `configs/solo_staged.yaml` near its published 86.5 % good starts; training speed in the progress file |
| 4 | **Board card, part 1**: polar, best angle, `t90`, planing onset, turn rates; and **the rule skipper measured again** on the chosen physics (`--phase=S3 --kind=slalom`, hold-out) | Sonnet | Two runs agree within 2 %; the card and the new baseline committed with their physics commit |
| 5 | **The start world** in the fork: `board.py`, the line and the first leg, the rule sailor's start, inputs, intents, training 1's reward, the draws | Opus xhigh | Unit tests; a random agent sails 10,000 starts without an error; the rule sailor's starts land near session 4's baseline (on time within 10 points, speed over the line within 0.1) |
| 6 | **Godot side**: `tactics_observation.gd`, the "intent" mode, the strict brain-2 loader, the hand-over after the start, `random_suite.py --skippers` (4.6, 4.9) | Sonnet | Unit tests; a hand-made brain exported by `export_brain.py` sails a start in Godot; "gybe now" asked on a 90° reach ends in a gybe every time |
| 7 | **Parity for the start** (9.1) | Sonnet | All three parity tests green |
| 8 | **Training 1: the slalom start**, then its judgement in Godot (9.2 to 9.4) | Sonnet | The stop of phase 5 (section 9) |
| — | **Feel stop, and go or no-go for the rest:** Max sails against it | | Max |
| 9 | **Robustness gate** (9.5) | Sonnet | The gate's numbers |
| 10 | **Slalom generator** in `Game/race/` and the same draws in the fork (2.2); `random_suite.py --courses=slalom` (new), the unseen set (4.7) | Sonnet | Tests: every course mark to mark, legs inside the limits, alternating sides, on the lake inside the shore margins; both generators draw the same shapes; a screenshot of five courses looked at |
| 11 | **Board card, part 2**: the gybe numbers (the two kinds apart), falls, chop | Sonnet | Two runs agree within 2 % on the medians, the shares within their 95 % intervals; E09.S22 T3 answered (the drill or the head?) |
| 12 | **The full world**: marks, gybes, rules, shadow, shore, fleet, the rule sailor's gybe marks | Opus xhigh | Unit tests; 10,000 races without an error; the rule sailor's leg times within 10 % of the Godot skipper's |
| 13 | **Parity for the race** (9.1) | Sonnet | All three parity tests green, with gybes in the string |
| 14 | **Training 2a: the gybe mark** | Sonnet | Phase 7a's stop |
| 15 | **Training 2b: a full slalom alone** | Sonnet | Phase 7b's stop |
| — | **Feel stop** | | Max |
| 16 | **Training 2c: with a fleet** (rules, shadow, league) | Opus high | Phase 7c's stop |
| — | **Feel stop** | | Max |
| 17 | **Mistakes layer** (6.4) | Sonnet | Tests; the mistakes appear at their causes |
| 18 | **Training 3: personas and pressure on**, the place reward | Opus high | Phase 8's stops (9.6) |
| 19 | **Believability measures** in the suite tools | Sonnet | The measures of 9.6 reported per run |
| — | **The big feel stop** | | Max |
| 20 | **Maintenance**: `retrain.py`, the `CLAUDE.md` line, a dry run | Sonnet | A dry run end to end after a small config change |
| 21 | **Close**: documents, roadmap, backlog, archive | Sonnet | The team's review |

Session 2 does not depend on any other and can come first or in between.

**The rule skipper's own start fix (E09.S28) is not done first** (TQ12, answered 17 December 2026: "we do the neural network now,
in the long run better"). The brain is therefore judged against the rule skipper as it is, with its known slow start. So
at the stop after session 8 the speed over the line counts by its own number (0.75 or more, 9.5), not only "better than the
rule skipper".

### 8.1 Three models, three jobs

All three are the 5.5 generation. **Opus decides, Sonnet builds, Haiku runs and reports.**

| | Opus 5.5 (`claude-opus-5-5`) | Sonnet 5.5 (`claude-sonnet-5-5`) | Haiku 5.5 (`claude-haiku-5-5`) |
|---|---|---|---|
| **Job** | The thinking where a mistake is expensive and no test shows it | Building from a written spec, where tests show a mistake | Running things and reporting the numbers, where nothing has to be judged |
| **Does** | the spec; the reward; how the board behaves in the fork; the fleet and persona training; why a parity test or a training failed; the go or no-go advice at every stop; reading the diffs of 8.3 | the GDScript and Python; the generator, the loader, the inputs; the measuring tools; unit and parity tests; installing; training configs; the plain-language report to Max | starting a suite or a training and waiting for it; `tools/test.sh` and `tools/check.sh`; pulling numbers from results into a table; comparing two runs; the progress file, the token ledger, links and the backlog's tick boxes |
| **Never** | waits for runs, reads whole logs, writes routine code | changes the reward, a threshold, the spec or the ranges of 4.7 on its own | edits code in `Game/` or `tools/`, says whether a result is good, explains a failure, rounds or leaves out a number |
| **Effort** (set in the files of 8.2) | `high`; `xhigh` for sessions 1, 5 and 12 | `high` | `low` |
| **API price per million tokens, in / out** | $4 / $20 | $2 / $10 | $0.10 / $0.50, for prompts up to 100,000 tokens; five times that above |

The prices (3 November 2026) only show the proportion: Opus costs twice Sonnet, and Haiku a twentieth of Sonnet. The
team pays through the Pro plan, and how that plan counts each model against its limits was not checked. The efforts are
starting points (*estimates*); the ledger shows after session 4 whether they are right.

**Keep Haiku's jobs small:** summaries, never whole logs, so it stays under 100,000 tokens.

### 8.2 How it goes automatically

| File | What it is | Model |
|---|---|---|
| `.claude/skills/slalom/SKILL.md` | the command `/slalom`: the lead, which also does all the building | Sonnet 5.5 |
| `.claude/agents/slalom-thinker.md` | the helper the lead calls for the thinking and the reviews | Opus 5.5 |
| `.claude/agents/slalom-runner.md` | the helper the lead calls to run things and return the numbers | Haiku 5.5 |

1. **Nobody chooses a model.** Each file names its own, and the lead follows the table in 8.3.
2. **Sonnet has no separate helper**, because the lead is Sonnet: a third one would have to read everything again that the lead
   already knows.
3. **Answering or carrying on:** put `/slalom` in front, for example `/slalom TQ11: realism-on`. The command sets Sonnet for that
   message only; without it, and when a long background run wakes the chat up, the chat answers on its own standard model.
   The two helpers always keep their model. Tested on 17 December 2026 with `/slalom status`: each part ran on its own model.
4. **What passes between chats is a file**, never memory: SPEC.md, the progress file, the results.
5. **`/slalom status`** only tells where things stand. **`/slalom night`** works on by itself while you sleep: it takes the
   defaults of section 14, does sessions 1 and 4 to 8 as far as it gets, stops at the stop rules, and writes a morning report.
   **To see what is going on:** double-click `tools/slalom_status.bat` for the page on this PC (now, the tasks, the plan's
   limits, the tokens per model). Away from it: [tactics_sim_STATUS.md](tactics_sim_STATUS.md) on GitHub, and the usage in every
   commit message. Once per PC: `python -I tools/slalom_status.py setup`.
6. These two helpers are the one exception to "no agents" in section 10.
7. The files live on the branch `tactics/1-spec`, made from `physics/realism-on` (TQ11).

**When to hand up:**

| From | To | When |
|---|---|---|
| Haiku | the lead | a command fails, a number is missing or looks odd, or the instruction can be read two ways. It reports and stops; it does not try a fix |
| Sonnet | Opus | the same test is still red after two real attempts; a parity test is red and the cause is not clear; a training misses its stop; the spec is silent or contradicts the code |
| Opus | Max, or Michiel for the physics | a stop rule of section 13; a gate missed twice; anything that changes D1 to D9, the physics or a threshold |

### 8.3 Who does what, session by session

| # | Main work | Opus 5.5 (helper) | Sonnet 5.5 (the lead) | Haiku 5.5 (helper) |
|---|---|---|---|---|
| 1 Spec | **Opus**, xhigh | Makes section 4 exact; prepares the questions for Max and Michiel | Asks them and writes the answers down; makes the base branch | Makes the progress file and the backlog story from Opus's text; checks the links |
| 2 Persona | **Sonnet** | — | Splits fixed and daily traits; writes the 100-seed test | Runs the tests, the check and the persona matrix; returns the table |
| 3 Fork set-up | **Sonnet** | — | Installs, solves version trouble, pins versions, writes `tools/sail_env.sh` | Runs sail-env's tests and its own start training; reports the speed and the good starts |
| 4 Card, part 1 | **Sonnet** | Reviews what each number means and whether it was measured right: everything after this rests on the card | Writes `tools/board_card.sh` and its Godot script | Runs every measurement twice; lists the differences over 2 %; runs the rule skipper's baseline |
| 5 Start world | **Opus**, xhigh | Writes the board's behaviour, the reward and the rule sailor's start | From the spec: the line and first leg, the draws, the unit tests | Runs the 10,000 random starts and the rule sailor against the baseline |
| 6 Godot side | **Sonnet** | Reviews the intent driver and the 89 inputs against SPEC.md | Writes the inputs, the intent mode, the strict loader, the hand-over and their tests | Runs the tests and the check; compares the input names in both worlds, one by one |
| 7 Start parity | **Sonnet** | Only if red: finds why the two worlds differ | Writes the three parity tests and the scene that freezes moments | Runs them; returns the largest differences per input |
| 8 Training 1 | **Sonnet** | **Reads the results and writes the go or no-go advice for Max** | Sets the config, exports the brain, adds it to the menu | Starts the training and the Godot suites, waits, fills in the tables |
| 9 Robustness | **Sonnet** | Judges the gate: does the approach survive a physics change? | Makes the frozen copies, their cards and the top-up config | Runs both sides; returns the table |
| 10 Generator | **Sonnet** | — | Writes it in GDScript and Python, with tests; looks at the five screenshots | Draws 1,000 courses in each and compares lengths, angles and sides |
| 11 Card, part 2 | **Sonnet** | Reviews the split into two kinds of gybe | Extends the card tool | Runs the gybe drills and the 100 full-race gybes; returns the table |
| 12 Full world | **Opus**, xhigh | Writes gybes, rules, shadow and fleet | From the spec: marks, shore and unit tests | Runs the 10,000 races and the leg times |
| 13 Race parity | **Sonnet** | Only if red, as in 7 | Extends the parity tests with gybes | Runs them; returns the largest differences |
| 14 Gybe mark | **Sonnet** | Reads the result at the stop; changes the reward if it is needed | Config, export, report | Training, gybe drills, tables |
| 15 Full slalom | **Sonnet** | As in 14; decides between one brain and two (4.6) | Config, export, report | Training, full races, tables |
| 16 Fleet | **Opus**, high | Sets up the opponents and the contact costs; reads replays of collisions | Config and export | Training, fleet races, the penalty and contact table |
| 17 Mistakes | **Sonnet** | Reviews whether each mistake follows from its cause (D3) | Writes `human_errors.gd` and its tests | Counts the mistakes per cause and persona |
| 18 Personas | **Opus**, high | Sets the persona rewards; checks that each input changes the sailing | Config and export | Training; sails each persona input low and high and tables the difference |
| 19 Measures | **Sonnet** | — | Adds the measures of 9.6 to the suite tools | Runs them on 100 races a persona |
| 20 Maintenance | **Sonnet** | Reviews `retrain.py`'s inside-or-outside decision | Writes `retrain.py` | The dry run, end to end |
| 21 Close | **Sonnet** | — | Writes the closing report; moves what is finished | Links, tick boxes, the dashboard, the ledger's total |

So the main work is Opus's in 5 sessions (1, 5, 12, 16, 18) and Sonnet's in 16. Haiku does the running in all of them.

---

## 9. Tests and stops

### 9.1 Parity (session 7 for the start, session 13 for the race)

1. **Inputs:** 200 situations exported from Godot races (positions, speeds, marks, wind, others) give the same input
   list in the fork, within 1e-4 per number.
2. **Network:** a brain's outputs in Python and in `neural_net.gd` on the same 20 inputs, within 1e-5 (the way
   `tools/train/parity.py` does it today).
3. **Behaviour:** the same scripted string of intents sailed in both worlds from the same start: positions after 30 s
   within 10 m and the line crossing within 1 s (*estimates*). Larger gaps mean the board model (4.2) needs work
   before any training.

### 9.2 The fork's own evaluation

Hold-out seeds (never trained), 512 races per measure; the unseen combinations of 4.7, 256 races each; 95 %
confidence intervals, as sail-env reports them.

### 9.3 Generalisation

The gap of section 5 for every measure, on hold-out and unseen; within 10 % (*estimate*) or the phase fails.

### 9.4 Judgement in Godot

By `AI_TRAINING_METHOD.md`. The start, with the option the suite already has:
`python -I tools/heads/random_suite.py --run=<name> --count=100 --cores=8 --set=holdout --phase=S3 --kind=slalom --project=<frozen copy>/Game`
(three boards a race; `--phase=S` for one). From phase 7 on with session 10's `--courses=slalom`. And the same with the rule skipper; `suite_summary.py <off> <on>` with its sign test. A pair of
100 races a side takes about 36 minutes in phase S; S3 sails three boards a race and takes longer.
**"Not worse" needs a number:** a sign test that finds no difference can also mean too few races. With 100
three-board races a side the on-time share is known to about ± 7 points (more if boards in one race go wrong together), so
"not worse" below means: the 95 % interval of the difference rules out a loss of more than 10 points. Phase 7 adds `--phase=R` (gybe drills) and full races; phase 7c and 8
`--phase=S3` and fleets.

### 9.5 The stops per phase (*estimates* for Max to set in session 1)

| Phase | Go on if |
|---|---|
| 5. Training 1 (start) | In Godot on hold-out, against the rule skipper as session 4 measures it: `score_m` better by the sign test; on time not worse (9.4); speed over the line ≥ 0.75 of top (rule skipper 0.58 on the old physics; real foil riders 0.93 to 1.00); early starts not worse; the gap gate passed. **If it fails after two training rounds with green parity: stop. Do not build sessions 10 to 21** |
| 6. Robustness | The same brain, no retraining, in two tests: (1) on frozen copies of **both real physics versions**, `main` and `physics/realism-on`, each with its own card; (2) on a copy whose board config is changed (15 % slower; `Game/config/*.tres` in the copy only, never `Game/sim/` code). Start measures fall less than 15 %; and a top-up from the brain reaches phase 5's stop in under a fifth of training 1's time. **If either fails: stop and rethink before anything bigger** |
| 7a. Gybe mark | Gybe drills (`--phase=R`): the drill's score (metres down the next leg at a fixed time) better than the rule skipper's by the sign test; out of the turn no wider; falls not worse; gap gate. **The speed kept is reported, not judged**: the controller and the card set it (4.2), so the brain cannot reach a target for it. E09.S22 owns that number, with Max's fin target (backlog Q50) |
| 7b. Full slalom alone | Race time better than the rule skipper's by the sign test; every check of the method passes; gap gate |
| 7c. Fleet | As 7b in fleets, plus penalties and contacts no more than the rule skipper's |
| 8. Believable | The measures of 9.6 inside their bands |

### 9.6 Believability (phase 8)

- **Recognisable:** over 100 races each persona keeps its start spot (± 10 % of the line), its side and its gybe
  style; personas differ clearly from each other.
- **Like real racing**, from `metasail_event930.md` (foil races, the shares carry over): general recalls in 7 to 13 %
  of starts; a sailor's place moving 3 to 5 places in a heat of 24; about one race in three won from outside the top
  10 %.
- **Fin numbers:** the bands above are foil shares. Max's own GPS tracks are not used (his answer to backlog Q52, 26
  November 2026: no, and not to be asked again). Fin numbers come from Max's estimates (backlog Q50) and the videos.

### 9.7 Feel stops (D4)

After phase 5 (starts only), after 7b, after 7c, after 8. Max races against the AI, at least five races in different winds and on
both waters, and answers: (1) does it start like a sailor? (2) does it gybe like a sailor? (3) can you tell the
personas apart? (4) does anything look like a robot? (5) go on, or what first? For the last stop also a replay of an
AI race next to a real one: can he tell which is which?

---

## 10. Budget

- **Tokens** (*estimate*): 1 to 3 million a session; 21 sessions, 21 to 63 million in all; about 8 to 24 million to
  training 1, where the go or no-go is. Each session writes its real count in the progress file's ledger, as `CLAUDE.md` asks.
- **The Pro plan:** limits per five hours and per week, shared with chat. Plan 2 to 4 sessions a week; the models as in
  8.1 to 8.3; no agents (0.3 to 0.9 million tokens each) except the two helpers of 8.2; a fresh chat per session. The
  ledger counts the tokens **per model**.
- **Calendar** (*estimate*): 2 to 4 weeks to training 1, 8 to 12 weeks in all, with the nights and the feel stops.
- **Max's time:** session 1 (answers) and the feel stops (an hour each).
- **Training steps** (*estimate* from sail-env's own runs): training 1 about 20 to 50 million decisions a seed; the full
  race about 200 million or more (sail-env's racer: 200 million, and ours decides twice as often). Session 3's measured
  speed turns this into hours.
- **The PC:** training on the machine of TQ10, Godot judgements on 8 cores at the method's ~80 %. No Claude tokens while
  they run; one short look at the result.

---

## 11. Hardware and installation

### 11.1 Which machine

| Machine | What it has | For |
|---|---|---|
| **tarpie2** (recommended) | Ryzen 7 5800X3D, 32 GB, RTX 3080 Ti, CachyOS Linux | Training on the GPU natively (JAX supports NVIDIA GPUs on Linux; the 3080 Ti is Ampere, inside CUDA 12 and 13). Likely the 8-core 5800X3D the training method's speeds were measured on |
| The GTX 1080 Ti PC | Windows 10 | Training on the CPU natively; the GPU only through WSL2 (experimental for JAX), with CUDA 12 (CUDA 13 dropped Pascal), the 580 driver series (the last for Pascal), Windows 10 21H2 or later. Windows 10 left support on 14 October 2025 |

**The plan's default (TQ10):** train on tarpie2's GPU, so its CPU stays free for the Godot judgements; or train on the
1080 Ti PC's CPU while tarpie2 runs Godot. Not on the laptop (`CLAUDE.md`: the trainer crashed it under full load).
Session 3 measures training speed on the chosen machine before anything is planned around it.

### 11.2 Installing on tarpie2 (Linux)

Run from the repository root, in bash (on CachyOS's fish shell, start `bash` first):

```bash
# 1. A Python that JAX publishes wheels for. The existing trainer's venv uses Python 3.14 (tools/train.sh);
#    JAX may not have 3.14 wheels yet, so make a separate venv with 3.12 (check at session 3; sail-env itself is tested on 3.11 and 3.12).
python3.12 -m venv ~/.local/venvs/sail_env            # outside the repo, shared by every worktree, as the trainer's
# 2. JAX for the GPU (the 3080 Ti; CUDA comes as pip packages), then the fork and its test runner
~/.local/venvs/sail_env/bin/python -m pip install --upgrade pip
~/.local/venvs/sail_env/bin/python -m pip install "jax[cuda12]"
~/.local/venvs/sail_env/bin/python -m pip install -e tools/sail_env pytest
# 3. Check: JAX sees the GPU, and sail-env's own tests pass
~/.local/venvs/sail_env/bin/python -c "import jax; print(jax.devices())"     # expect a CUDA device
~/.local/venvs/sail_env/bin/python -m pytest tools/sail_env/tests -q
```

Session 3 writes these lines into `tools/sail_env.sh` (new), which finds the venv the way `tools/train.sh` finds its
own, so every later command is `tools/sail_env.sh <command>` and the versions that worked are pinned in
`tools/sail_env/requirements-lock.txt`.

### 11.3 Installing on the Windows PC (CPU)

Done on the GTX 1080 Ti PC on 17 December 2026. In Git Bash, from the repository root, with Python 3.12 from python.org installed:

```bash
tools/sail_env.sh setup     # makes the Python environment with the pinned versions
tools/sail_env.sh check     # expect a CPU device
tools/sail_env.sh test      # sail-env's own 211 tests, 12 minutes on a 4-core PC
```

On Max's Windows PC pip hangs on WMI (`CLAUDE.md`): there, run the two `pip install` lines of the script through
`tools/python_no_wmi.py`.

```bash
tools/sail_env.sh train configs/solo_staged.yaml --no-wandb     # a training
```

The 1080 Ti through WSL2 only if the CPU proves too slow: install WSL2 with Ubuntu, keep the Windows driver on the 580
series (no NVIDIA driver inside WSL), then follow 11.2 inside WSL with `"jax[cuda12]"`. Not tested; session 3 decides.

### 11.4 What is installed where

| Thing | Where | Made by |
|---|---|---|
| The fork's Python | Linux `~/.local/venvs/sail_env`; Windows a folder `venv-sail` next to the repository (some packages hold file names too long for Windows in a longer path) | `tools/sail_env.sh setup` |
| The fork | `tools/sail_env/` in the repo | session 3 |
| The pinned versions | `tools/sail_env/requirements-lock.txt` | session 3 |
| The game's trainer (unchanged) | `~/.local/venvs/windsurf` | `tools/train.sh` |
| Godot | as `CLAUDE.md` says (`GODOT` on Windows) | unchanged |

---

## 12. Maintenance when the physics changes (D9)

`python -I tools/sail_env/windsurf/retrain.py` (session 20), and a line in `CLAUDE.md` under the physics track:
"After a physics change, run it."

1. Measure the board card on the new physics (`tools/board_card.sh`).
2. Compare it with the range the current brain was trained on (in its brain file).
   - **Inside: no training.** The card goes into `Game/config/board_card.json` and the brain reads it as input. Steps 3 and 4 still follow: the card is a summary, and only Godot shows whether the brain sails well on the new physics.
   - **Outside:** top up from the current brain with the range **widened** to include the new card (never shifted, or
     it forgets the old), overnight.
3. The parity tests and the Godot judgement on hold-out (9.4).
4. Only if they pass does the new brain (or the old brain with the new card) go in. If not, the report says why, and the
   rule skipper sails until it is fixed: an old brain that fails on the new physics is no fallback.

---

## 13. Risks and what we do

| Risk | Sign | Response |
|---|---|---|
| The fork's board differs from Godot's | behaviour parity fails (9.1.3) | improve 4.2 before training; never train past a red parity test |
| The brain learns a trick the game punishes | good in the fork, poor in Godot | the game's rules, shadow and guards in the fork; Godot judges |
| One-trick pony | the gap gate fails | widen the draws (4.7); never lower the gate to pass |
| The physics moves outside the range | `retrain.py` says outside | top-up (section 12); TQ2 sets the range with Michiel up front |
| The branches drift further apart before anything is merged | card and brain from different commits | TQ11 before session 1; the physics commit in every result |
| The brain only beats a rule skipper with a known fault | better than it, but slow over the line | the speed over the line has its own number (0.75, 9.5) |
| The fleet's tactics do not come out of the training | 7c no better than 7b in company | sail-env calls this its open problem: keep 7b's brain, with the rule skipper's keep-clear rules on top |
| Every persona sails the same | 9.6 fails | stronger persona inputs and place reward; check persona inputs are not ignored (vary one, watch the choice) |
| The rule skipper and the brain drift apart | two systems | the rule skipper stays baseline and fallback, measured by the same tools |
| Token budget | a session runs over | split it; one task per chat; check that Haiku does the running and Opus is not waiting on runs (8.1) |
| Old GPU and drivers | the GPU path breaks | CPU first; pinned versions |

**Stop rules for any session:** a red parity test, a failed gate, a change needed in `Game/sim/`, or a decision not in
this plan: stop and ask Max, with the options, in plain language.

---

## 14. Open questions

This plan's own questions are written TQ, so they are not confused with the backlog's Q numbers.

| # | Question | Default if Max agrees | Blocks |
|---|---|---|---|
| **TQ11** | Which physics branch is this built on (1.1)? | **Answered 17 December 2026: `physics/realism-on`** | — |
| **TQ12** | The rule skipper's start fix (E09.S28, backlog Q49) first? | **Answered 17 December 2026: no, the neural network now** | — |
| TQ1 | Decisions twice a second, as the rule skipper? | **Answered 17 December 2026 (left to Claude): yes.** The same rhythm as the rule skipper, so the comparison is fair; a faster rate is tried only if the starts prove too coarse | — |
| TQ2 | For Michiel: how far may speeds, angles, gybe cost and turn radius still move? | the ranges of 4.7 | session 5 |
| TQ3 | Opponents: league of past selves, rule sailor and persona copies? | yes | session 12 |
| TQ4 | The fork inside this repository under `tools/sail_env/`? | yes | session 3 |
| TQ5 | The brain beside the rule skipper until it wins the suites, then the default? | yes | session 8 |
| TQ6 | The thresholds of 9.5 | as written | sessions 8 to 18 |
| TQ7 | The course bounds of 2.2, with the leg angle limited by the wind? | as written; deeper legs only if extra gybes between marks are fine with you | session 10 |
| TQ8 | The draws and the unseen combinations of 4.7 | as written | session 5 |
| TQ9 | *(dropped: Max's own GPS tracks; already answered, backlog Q52)* | | |
| TQ10 | Which machine trains (11.1)? | tarpie2's GPU; Godot judgements on its CPU or on another PC | session 3 |
| TQ13 | May the AI carve its gybes (E09.S22, a small controller change)? | yes, as its own story beside this plan; it is the only way to a faster gybe | nothing here; "gybe tight" in version 2 |

---

## 15. Done means

A fin slalom brain in `Game/race/brains/` that, in Godot on hold-out and on unseen combinations, starts, gybes and
races faster than the rule skipper; that keeps its level after a physics change through `retrain.py`; whose personas
are recognisable and whose fleet behaves within the bands of real racing; that Max, after the last feel stop, says
feels like racing against people.

---

## 16. What revision 2 changed, and why

| # | What was wrong or missing in version 1 | Where it came from | Now |
|---|---|---|---|
| 1 | Built on `main` of 13 November; the newest physics is 371 commits further and sails differently | `git`, the two polars, `FOR_MAX.md` | 1.1, TQ11 |
| 2 | Eleven sessions before any brain sailed in the game | section 8 | the start alone first: 8 sessions, then go or no-go |
| 3 | "Gybe now" did not give a gybe on legs of 90 to 100° | `player_controller.gd`: it gybes only from deeper than 100° | 4.4: always a gybe |
| 4 | "Gybe tight" cannot be done by AI hands | `_turn_key_along()`; E09.S22 is blocked | out of version 1 |
| 5 | Phase 7a asked for 0.6 of the speed kept, but the card fixes that number, so no training could reach it | 4.2 against 9.5 | judged on the drill's score |
| 6 | The brain could not see the shore, the polar's shape, its penalty or its own last choice | 4.3 against 4.4 and 4.7 | 12 inputs added (89) |
| 7 | Leg angles to 135° reward the free downwind sailing that D6 rules out | worked out from the polars | a limit by wind |
| 8 | Wind and marks "kept back as unseen" were also in the training draw; the card stopped at 24 kt | 4.1 and 4.7 | the ranges separated, the card to 30 kt |
| 9 | No reward for the start's training; no discount given; a collision cost a quarter of sail-env's | 4.5, sail-env's configs and `ENVIRONMENT.md` | 4.5 |
| 10 | Three of the four persona inputs had no effect on the reward, so they would be ignored | 4.5 | one effect each |
| 11 | sail-env's full-race brain (200 M steps, 128 wide, a separate start brain) was not mentioned | `sail_env/pretrained/racer/config.yaml`, `agents/export.py` | section 3, 4.6, section 10 |
| 12 | Asked again for Max's GPS tracks | backlog Q52 | dropped |
| 13 | Only "Sonnet, Opus where marked"; Haiku had no job | section 8 | 8.1 to 8.3: what each model does, per session, and `/slalom`, which does it automatically |

**Checked by reading, not by running:** no Godot run, no training and no test was done for this revision. The detour table in 2.2 is
arithmetic on the polar files and leaves out the cost of the extra gybe.
