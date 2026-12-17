# The tactics simulator plan: a fin slalom AI that is fast, varied and not wasted (17 December 2026)

For Max and Michiel. Written by Claude (Opus 5.5) from a chat with Max on 17 December 2026, after reading the code of
[sail-env](https://github.com/tringermate/sail-env) (commit 94e8ec0, 30 October 2026) and the parts of this game it
connects to (`main` at 19ec1cc). The research behind it: [../research/open_source_and_science_17dec.md](../research/open_source_and_science_17dec.md).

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
- **Order:** faster first, believable second (Max). Persona and pressure inputs are in the network from day one,
  set to neutral, so nothing is retrained when they are switched on (section 6).
- **How a brain gets into the game:** exported to `Game/race/brains/slalom_<run>_best.json` and raced through the
  existing `brain:<name>` door (4.9). **Where it trains:** tarpie2's RTX 3080 Ti on Linux by default (11.1).
- **Effort and cost** (*estimate*): 11 sessions to the first trained start (training 1), about 20 sessions in all;
  1 to 3 million tokens a session; on the Pro plan about 3 to 5 weeks to training 1 and 8 to 12 weeks in all, at 2 to
  4 sessions a week. The training itself costs no Claude tokens: it runs on Max's PC (section 10).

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

---

## 2. Scope

### 2.1 In

The fin slalom head: the start, the reaches, the gybe marks, the finish, alone and in a fleet, on open water and on
lake-shaped water, in 14 to 30 kt; personas, pressure and mistakes; the tools to measure, train, test and maintain it.

### 2.2 The course (Max's drawing, 17 December 2026)

A reaching start from a slanted line, then S1 to S5 and the finish, the legs zigzagging down the wind, a gybe round
every mark, each mark with its zone. No free downwind: every leg goes from mark to mark, from square to the wind to a
broader reach.

| What | Range (*estimate*, Q7) |
|---|---|
| Marks | 3 to 7, alternating sides, a gybe at each |
| Leg angle | 0 to 45° below square to the wind (true wind angle 90° to 135°), per leg |
| Leg length | 150 to 500 m |
| Start | a slanted line (length 60 to 150 m, bias drawn), the start area upwind of the committee boat as the game has it; the first leg a reach to S1 |
| Finish | a line square to the last leg, 100 to 300 m after the last mark |
| Placement | any wind direction, either side first; on the lake fitted to the water with the course fitter's shore margins |

The game does not draw this yet: `RandomCourses.slalom()` has a run of 300 to 800 m straight down the wind to mark 2
(a free downwind leg) and 2 to 5 marks. Session 3 adds the generator.

### 2.3 Out

Changes to `Game/sim/`; course racing and windward legs; free downwind legs; foils; the unsteady sail and pumping
(research report, section 5: Michiel's call, independent of this plan).

---

## 3. What sail-env is, from its code

| Part | In sail-env (read 17 December 2026) | What we do with it |
|---|---|---|
| Licence | MIT, © 2026 Máté Tringer | Keep `LICENSE`; list our changes in `UPSTREAM.md` |
| Boat | J/70 polar from ORC certificates; speeding up a first-order lag (τ 4 s); slowing down a drag force balance; turning 20°/s; a gybe costs 10 % of speed; luffing is 12 % of the polar | **Replaced** by a model fed from our board card (4.2), with a planing state |
| Time | one decision per `dt` = 1 s, four 0.25 s sub-steps; `dt` is a field | `dt` = 0.5 s, as the game's skipper thinks (2 Hz) |
| Courses | starts; a windward-leeward race over 2 laps | **Replaced** by the slalom of 2.2 |
| Rules | a subset of the RRS: 10, 11, 12, 13, 22.2, mark-room 18 (zone 3 boat lengths), optional 16.1; contacts on capsules; a penalty is a 360° turn after getting clear | **Kept**, set to our numbers: the zone 15 m as `RaceRules.ZONE_M`, our hull length and beam |
| Wind shadow | a cone along the apparent wind, 6 boat lengths, 12° half-angle, 0.75 of the wind right behind | **Kept**, set to `wind_shadow_default.tres` (deficit 0.075, length 20 m, 2.5 m half-width, 8° spread) |
| Weather | moving shifts, puffs and lulls, a pressure gradient, current, waves (a speed factor) | **Kept** as the wind draw (5.1); waves come from our card per sea state instead |
| Actions | 7, discrete, once a second | **Replaced** by our 9 intents (4.4) |
| Observation | 60 to 94 numbers, fixed scaling, **no running normalisation** | **Replaced** by our list (4.3), same principle |
| Network | actor and critic each 2 hidden layers of 64, tanh, orthogonal init; the actor's last layer linear | **Kept**: this is exactly what `Game/race/neural_net.gd` runs (tanh hidden, linear out) |
| Training | PPO (PureJaxRL style), several seeds in parallel; staged rules (easy first); a sampler over start situations; **kickstarting** from a teacher agent; a **league** of frozen past selves and fixed agents as opponents | **Kept**, all of it |
| Export | JSON, layers with W (inputs × outputs) and b | **Replaced** by our brain format (4.6; W transposed) |
| Results it reports | solo starts: RL 86.5 % good starts against its hand-written sailor's 17.6 %; 5-boat fleet starts: RL 69.2 % against 7.2 %. Solo starts trained 20 M steps a seed over 5 seeds; fleet starts 8 M steps a seed over 3 seeds, warm-started from solo | Evidence that the method works on starts; our task differs, so our own numbers decide |
| Speed it reports | Ryzen 5 5600H laptop CPU, random actions, 1,024 episodes in parallel: solo 292,000 decisions/s, 5-boat race 44,500; on an RTX 4090 up to 3.7 M steps/s in training | Phase 5 measures ours |

---

## 4. Specifications (version 1; frozen in session 1, versioned after)

All of it goes into `tools/sail_env/windsurf/SPEC.md`, the one file the fork and Godot both follow.

### 4.1 The board card (`board_card.json`)

Measured in Godot by `tools/board_card.sh` (new; built on `tools/matrix.sh`, `tools/push_check.sh` and the gybe drill
`run_race.gd --round_drill=gybe`). One block per wind (12, 18, 24 kt) and per sea state (flat, chop):

| Field | Meaning | Measured by |
|---|---|---|
| `polar_twa_deg`, `polar_speed_ms` | settled speed per true wind angle | as `skipper_polar.tres` is made today (`push_check.sh`, 150 s per case) |
| `best_reach_twa_deg` | fastest broad-reach angle for a mark-to-mark leg | from the polar |
| `planing_onset_ms`, `off_plane_speed_ms` | the speed at which it planes; its speed when it falls off | `matrix.sh` straight runs from rest |
| `t90_from_slow_s` | seconds from the start's hold-back speed to 90 % of target | `push_check.sh --timing=1` |
| `replane_s` | seconds from off the plane back to planing on a reach | matrix |
| `gybe_kept_share`, `gybe_slowest_ms`, `gybe_duration_s`, `gybe_radius_m` | a planing gybe at a mark: speed out over speed in, the slowest point, its length, its radius | the gybe drill (phase R), as `ai_suite_measure.py --what=roundings` measures it |
| `gybe_off_plane_share` | the share of gybes that drop off the plane | the gybe drill |
| `gybe_fall_share`, `fall_cost_s` | the share of gybes that end in a fall; seconds a fall costs | the gybe drill and the matrix |
| `turn_rate_dps_by_speed` | the fastest turn at a few speeds | matrix |
| `physics_version` | the commit of `Game/sim/` it was measured on | git |

Two measurements on the same commit must agree within 2 % (*estimate*), or the tool is not trusted.

### 4.2 The board in the fork (from the card)

- **Target speed:** the card's polar at the boat's own wind and sea, interpolated; dirty air lowers the wind first.
- **Planing state:** above `planing_onset_ms` the board planes and accelerates toward target with a time constant
  τ = `t90_from_slow_s` / ln 10; below it, it accelerates to `off_plane_speed_ms` first and needs `replane_s` to plane.
- **A gybe** is a scripted manoeuvre of `gybe_duration_s` on a circle of `gybe_radius_m`, out at `gybe_kept_share` of
  the speed in; with probability `gybe_off_plane_share` it drops off the plane, with `gybe_fall_share` it falls and
  loses `fall_cost_s`. Bigger risk (a tighter or later gybe asked for) raises both shares (6.4).
- **Hold back:** the target becomes the persona's hold speed (today `SkipperConfig.hold_speed_ms`, 2.5 to 3.5 m/s).
- **Turning:** limited by `turn_rate_dps_by_speed`.

### 4.3 What the network sees (`observation v1`, 77 numbers, index 0 to 76)

Fixed scaling, no running normalisation (as sail-env and `RaceObservation`), so nothing extra travels in the brain
file. Times use the board's target speed from the card. Built by `sail_env/windsurf/obs.py` and, identically, by
`Game/race/tactics_observation.gd` (new). The names go into the brain file and are checked on load.

| # | Name | Value / scale |
|---|---|---|
| 0 | `speed_share` | speed / target speed at this angle |
| 1, 2 | `twa_sin`, `twa_cos` | true wind angle |
| 3 | `planing` | 1 planing, 0 not |
| 4 | `in_manoeuvre` | 1 during a gybe or tack |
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
| 70 to 73 | persona (neutral 0.5 at first) | nerve, aggression, start spot, reaction to pressure |
| 74 to 76 | pressure (neutral 0 at first) | place / fleet size − 0.5; gap to the leader in seconds / 60; share of the race left |

The list and its count are frozen in session 1; any later change is a new spec version, and a brain only loads
against the version it was trained on.

### 4.4 What the network chooses (`actions v1`, 9 intents)

One choice every 0.5 s, the highest output wins. Godot carries it out with the existing machinery
(`LearnedSkipper.Driver` in a new "intent" mode, `AiHands`):

| # | Intent | In Godot |
|---|---|---|
| 0 | hold | keep the wanted true wind angle |
| 1, 2 | head up 5°, 15° | `wanted_twa_deg` toward the wind |
| 3, 4 | bear away 5°, 15° | `wanted_twa_deg` away from the wind |
| 5 | gybe now | `hands.tack = true` (the controller picks gybe or tack) |
| 6 | gybe tight | as 5, with the turn asked tighter (raises the off-plane and fall chances in both worlds) |
| 7 | hold back | `hands.hold_speed_ms` = the persona's hold speed |
| 8 | full power | `hands.hold_speed_ms` = 0 |

The game's existing guards stay (`manoeuvre_gap_s`, no tack requests closer than `TACK_REQUEST_EVERY_S`): the fork
applies the same guards, so the brain never learns a move the game refuses.

### 4.5 The reward

- **Phase A (faster):** −1 per 60 s until the finish (time is all that counts in the end); potential-based shaping on
  the time-to-go at target speed (it never changes which policy is best); a fall, an OCS restart and a penalty turn
  cost their own time through the physics, and a contact −0.5 (as sail-env's right-of-way cost); finishing +1.
- **Phase B (believable):** plus a zero-sum place score (winner +1 to last −1), weighted by the persona's nerve: a
  gambler values a win above a safe fourth.

### 4.6 The brain file (`windsurfing-brain-2`)

The `windsurfing-brain-1` layout `NeuralNet.from_dict()` reads (per layer `w` as rows per neuron, `b`, `act`), plus:
`action_mode: "intent"`, the action names, the observation names and spec version, the board-card range it was
trained on, the decision interval, the fork commit and the training run. `tools/sail_env/windsurf/export_brain.py`
writes it (sail-env's W is inputs × outputs: transposed).

### 4.7 The draws (every training race; *estimates*, Q8)

| What | Range |
|---|---|
| Course | 2.2, all of it; open water 50 %, lake-shaped water with a shore 50 % |
| Wind | 14 to 30 kt; steady 30 %, sail-env's moving shifts and puffs 70 % |
| Water | flat or chop, with the card's matching block |
| Board | around the measured card: speeds × 0.7 to 1.3, gybe cost × 0.5 to 2, `t90` × 0.6 to 1.6, radius × 0.7 to 1.5, fall share × 0 to 3 |
| Fleet | 1 to 12 boards (13 to 16 kept back as unseen) |
| Start | random countdown 2, 3 or 5 min; drops in the start box, behind the line or anywhere |
| Opponents | the league: frozen past selves, the rule sailor (4.8), and (phase B) copies with random persona values |

**Kept back as unseen combinations** (never trained, tested in 9.3): 7 marks (training stops at 6), 28 to 30 kt
(training stops at 26), fleets of 13 to 16, leg angles of 45 to 50°.

### 4.8 The rule sailor in the fork (teacher and opponent)

A port of the game's slalom start and gybe logic (`Skipper._slalom_start_heading()`, `_slalom_run_heading()`,
`SkipperConfig.slalom_timed_run`, `_time_to_cross_s()`) to the fork's intents. Three uses: a sanity check that the
fork behaves like Godot (session 7's stop), the kickstart teacher that gets training going, and an opponent in the
league.

### 4.9 From the fork to the game, step by step

What travels from Godot to the fork, and from the fork back into the game. Every arrow is a file, a command and a
check; nothing is copied by hand.

**Godot → fork (before training):**

| What | Made by | File | Read by |
|---|---|---|---|
| The board card | `tools/board_card.sh` (session 4 and 5) | `Game/config/board_card.json` | `sail_env/windsurf/board.py` |
| The courses | `Game/race/slalom_courses.gd` (session 3); the fork has the same generator in `slalom_course.py`, and `tools/sail_env/windsurf/export_courses.sh` writes 1,000 Godot-drawn courses so a test can check both draw the same shapes | `.sim_output/sail_env/courses_<seed>.json` | the parity test |
| The rules' and shadow's numbers | `RaceRules.ZONE_M`, `wind_shadow_default.tres` | read by a small exporter at session 7 into `tools/sail_env/windsurf/game_numbers.json` | `slalom_env.py` |
| The personas (phase B) | `Game/race/personas/*.tres` | exported to `tools/sail_env/windsurf/personas.json` | the draws (4.7) |
| Parity situations | a dev scene that freezes 200 race moments (session 10) | `.sim_output/sail_env/parity_situations.json` | parity test 1 (9.1) |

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
   note). Session 9 adds the intent mode and a `--skippers` option to `random_suite.py` so the suite can race a brain.
5. **Judge it** (9.4, 9.5): only a brain that passes replaces the one before it.
6. **Show it in the menu.** The Race page lists the newest `*_best.json` by the old curriculum's stage names
   (`race_page.gd`); session 11 adds the `slalom_` brains to that list, behind the rule skipper until Q5 says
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
- **Fixed per person:** `risk`, `start_nerve`, `aggression`, `start_spot`, `start_style`, `start_tack`,
  `pointing_offset_deg`, `gust_appetite`, and a new `pressure_response` (how pressure changes it: −1 calmer, +1 bolder).
- **Varying per day (form):** `start_timing`, `tacking`, `gybing`, `boat_speed`, `upwind_sense`, `downwind_sense`.

Test: over 100 seeds each persona's fixed traits are identical and its form varies by its `consistency`.

### 6.2 Why one network with persona inputs (D2)

One brain to train, maintain and re-measure instead of twenty; the persona values are four inputs, varied in phase B;
the network learns how a nerve of 0.9 sails differently from 0.2. Separate brains per persona would multiply training
and maintenance by the number of personas and never learn what they share.

### 6.3 Pressure

`place`, `gap to the leader` and `race left` (4.3, 74 to 76). In phase B the reward's place term (4.5) makes the
choices that pay when behind (a tighter gybe, a bolder start) worth it to a bold persona and not to a careful one.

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

One task per session, in a fresh chat (the Pro plan's limits; section 10). Default model Sonnet, Opus where marked.
Each session: run the tests, commit on its own branch (`tactics/<n>-<name>`), write its line in the progress file.

| # | Session | Model | Done when |
|---|---|---|---|
| 1 | **Spec**: SPEC.md (section 4 made exact), Q1 to Q8 answered with Max, the progress file | Opus | Max (and Michiel for Q2) agree |
| 2 | **Persona fixed per person** (6.1) | Sonnet | The new test green; `tools/persona_matrix.sh` still shows the specialists; `tools/test.sh` and `tools/check.sh` green |
| 3 | **Slalom generator** in `Game/race/` (2.2); `random_suite.py --courses=slalom` (new) draws only these | Sonnet | Tests: every course mark to mark, legs 90° to 135°, alternating sides, on the lake inside the shore margins; a screenshot of five courses looked at |
| 4 | **Board card, part 1**: polar, best angle, `t90`, planing onset | Sonnet | Two runs agree within 2 % |
| 5 | **Board card, part 2**: the gybe numbers, falls, turn rates, chop | Sonnet | Two runs agree within 2 %; the card committed with its physics commit |
| 6 | **Fork set-up**: vendored, installed by section 11 on the machine of Q10, `tools/sail_env.sh`, the versions pinned, training speed measured | Sonnet | `pytest tools/sail_env/tests` green; `jax.devices()` shows the expected device; a speed number in the progress file |
| 7 | **The windsurf world**: `board.py`, `slalom_course.py`, `slalom_env.py`, rules and shadow at our numbers, `rule_sailor.py` | Opus | The rule sailor's slalom starts in the fork land near the Godot skipper's (on time within 10 points, speed over the line within 0.1 of `HEAD_PLAN.md`'s 0.58) |
| 8 | **Inputs, intents, reward, draws** (4.3 to 4.5, 4.7) in the fork | Opus | Unit tests; a random agent and the rule sailor run 10,000 races without an error |
| 9 | **Godot side**: `tactics_observation.gd`, the "intent" mode, the brain-2 loader with its name and version check, `random_suite.py --skippers` (4.9) | Sonnet | Unit tests; a hand-made brain exported by `export_brain.py` sails a start in Godot |
| 10 | **Parity** (9.1) | Sonnet | All three parity tests green |
| 11 | **Training 1: the slalom start**, then its judgement in Godot (9.2 to 9.4) | Sonnet | The stop of phase 5 (section 9) |
| — | **Feel stop**: Max sails against it | | Max |
| 12 | **Robustness gate** (9.5) | Sonnet | The gate's numbers |
| 13 | **Training 2a: the gybe mark** | Sonnet | Phase 7a's stop |
| 14 | **Training 2b: a full slalom alone** | Sonnet | Phase 7b's stop |
| — | **Feel stop** | | Max |
| 15 | **Training 2c: with a fleet** (rules, shadow, league) | Opus | Phase 7c's stop |
| — | **Feel stop** | | Max |
| 16 | **Mistakes layer** (6.4) | Sonnet | Tests; the mistakes appear at their causes |
| 17 | **Training 3: personas and pressure on**, the place reward | Opus | Phase 8's stops (9.6) |
| 18 | **Believability measures** in the suite tools | Sonnet | The measures of 9.6 reported per run |
| — | **The big feel stop** | | Max |
| 19 | **Maintenance**: `retrain.py`, the `CLAUDE.md` line, a dry run | Sonnet | A dry run end to end after a small config change |
| 20 | **Close**: documents, roadmap, backlog, archive | Sonnet | The team's review |

Session 2 does not depend on any other and can come first or in between.

---

## 9. Tests and stops

### 9.1 Parity (session 10)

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

By `AI_TRAINING_METHOD.md`, with the slalom-only draw of session 3:
`python -I tools/heads/random_suite.py --run=<name> --count=100 --cores=8 --set=holdout --phase=S --courses=slalom --project=<frozen copy>/Game`
and the same with the rule skipper; `suite_summary.py <off> <on>` with its sign test. About 36 minutes for a pair of
100 races a side (the method's measured speed). Phase 7 adds `--phase=R` (gybe drills) and full races; phase 7c and 8
`--phase=S3` and fleets.

### 9.5 The stops per phase (*estimates* for Max to set in session 1)

| Phase | Go on if |
|---|---|
| 5. Training 1 (start) | In Godot on hold-out: on time at least the rule skipper's (sign test not worse), speed over the line ≥ 0.75 of top (rule skipper 0.58; real foil riders 0.93 to 1.00), early starts no more than the rule skipper's; the gap gate passed |
| 6. Robustness | The same brain, no retraining, on a frozen copy whose board config is changed (15 % slower, gybe twice as costly; `Game/config/*.tres` in the copy only, never `Game/sim/` code): start measures fall less than 15 %; and a top-up from the brain reaches phase 5's stop in under a fifth of training 1's time. **If either fails: stop and rethink before anything bigger** |
| 7a. Gybe mark | Gybe drills (`--phase=R`): speed kept ≥ 0.6 (rule skipper 0.29), out of the turn no wider than the rule skipper's; gap gate |
| 7b. Full slalom alone | Race time better than the rule skipper's by the sign test; every check of the method passes; gap gate |
| 7c. Fleet | As 7b in fleets, plus penalties and contacts no more than the rule skipper's |
| 8. Believable | The measures of 9.6 inside their bands |

### 9.6 Believability (phase 8)

- **Recognisable:** over 100 races each persona keeps its start spot (± 10 % of the line), its side and its gybe
  style; personas differ clearly from each other.
- **Like real racing**, from `metasail_event930.md` (foil races, the shares carry over): general recalls in 7 to 13 %
  of starts; a sailor's place moving 3 to 5 places in a heat of 24; about one race in three won from outside the top
  10 %.
- **Fin data if available:** Max's own fin race GPX (for example the regional cup at the Kabbelaarsbank, 2013) read
  with `tools/real_races/` would give fin numbers for the start and the gybe instead of foil shares (Q9).

### 9.7 Feel stops (D4)

After phase 5, after 7b, after 7c, after 8. Max races against the AI, at least five races in different winds and on
both waters, and answers: (1) does it start like a sailor? (2) does it gybe like a sailor? (3) can you tell the
personas apart? (4) does anything look like a robot? (5) go on, or what first? For the last stop also a replay of an
AI race next to a real one: can he tell which is which?

---

## 10. Budget

- **Tokens** (*estimate*): 1 to 3 million a session; 20 sessions, 20 to 60 million in all; about 11 to 30 million to
  training 1. Each session writes its real count in the progress file's ledger, as `CLAUDE.md` asks.
- **The Pro plan:** limits per five hours and per week, shared with chat. Plan 2 to 4 sessions a week; Sonnet for
  building, Opus only where section 8 says; no agents (0.3 to 0.9 million tokens each); a fresh chat per session.
- **Calendar** (*estimate*): 3 to 5 weeks to training 1, 8 to 12 weeks in all.
- **Max's time:** session 1 (answers), the feel stops (an hour each), the GPX read if Q9 is yes.
- **The PC:** training runs on Max's CPU, Godot judgements on 8 cores at the method's ~80 %. No Claude tokens while
  they run; one short look at the result.

---

## 11. Hardware and installation

### 11.1 Which machine

| Machine | What it has | For |
|---|---|---|
| **tarpie2** (recommended) | Ryzen 7 5800X3D, 32 GB, RTX 3080 Ti, CachyOS Linux | Training on the GPU natively (JAX supports NVIDIA GPUs on Linux; the 3080 Ti is Ampere, inside CUDA 12 and 13). Likely the 8-core 5800X3D the training method's speeds were measured on |
| The GTX 1080 Ti PC | Windows 10 | Training on the CPU natively; the GPU only through WSL2 (experimental for JAX), with CUDA 12 (CUDA 13 dropped Pascal), the 580 driver series (the last for Pascal), Windows 10 21H2 or later. Windows 10 left support on 14 October 2025 |

**The plan's default (Q10):** train on tarpie2's GPU, so its CPU stays free for the Godot judgements; or train on the
1080 Ti PC's CPU while tarpie2 runs Godot. Not on the laptop (`CLAUDE.md`: the trainer crashed it under full load).
Session 6 measures training speed on the chosen machine before anything is planned around it.

### 11.2 Installing on tarpie2 (Linux)

Run from the repository root, in bash (on CachyOS's fish shell, start `bash` first):

```bash
# 1. A Python that JAX publishes wheels for. The existing trainer's venv uses Python 3.14 (tools/train.sh);
#    JAX may not have 3.14 wheels yet, so make a separate venv with 3.12 (check at session 6).
python3.12 -m venv ~/.local/venvs/sail_env            # outside the repo, shared by every worktree, as the trainer's
# 2. JAX for the GPU (the 3080 Ti; CUDA comes as pip packages), then the fork and its test runner
~/.local/venvs/sail_env/bin/python -m pip install --upgrade pip
~/.local/venvs/sail_env/bin/python -m pip install "jax[cuda12]"
~/.local/venvs/sail_env/bin/python -m pip install -e tools/sail_env pytest
# 3. Check: JAX sees the GPU, and sail-env's own tests pass
~/.local/venvs/sail_env/bin/python -c "import jax; print(jax.devices())"     # expect a CUDA device
~/.local/venvs/sail_env/bin/python -m pytest tools/sail_env/tests -q
```

Session 6 writes these lines into `tools/sail_env.sh` (new), which finds the venv the way `tools/train.sh` finds its
own, so every later command is `tools/sail_env.sh <command>` and the versions that worked are pinned in
`tools/sail_env/requirements-lock.txt`.

### 11.3 Installing on the Windows PC (CPU)

In Git Bash, from the repository root. On Max's Windows PC pip hangs on WMI (`CLAUDE.md`); use the repo's wrapper:

```bash
# 1. Python 3.12 for Windows from python.org, "Add to PATH" ticked; then:
py -3.12 -m venv ~/.local/venvs/sail_env
# 2. The CPU build of JAX and the fork, through the WMI wrapper
~/.local/venvs/sail_env/Scripts/python tools/python_no_wmi.py pip install --upgrade pip
~/.local/venvs/sail_env/Scripts/python tools/python_no_wmi.py pip install jax
~/.local/venvs/sail_env/Scripts/python tools/python_no_wmi.py pip install -e tools/sail_env pytest
# 3. Check
~/.local/venvs/sail_env/Scripts/python -c "import jax; print(jax.devices())"   # expect a CPU device
~/.local/venvs/sail_env/Scripts/python -m pytest tools/sail_env/tests -q
```

The 1080 Ti through WSL2 only if the CPU proves too slow: install WSL2 with Ubuntu, keep the Windows driver on the 580
series (no NVIDIA driver inside WSL), then follow 11.2 inside WSL with `"jax[cuda12]"`. Not tested; session 6 decides.

### 11.4 What is installed where

| Thing | Where | Made by |
|---|---|---|
| The fork's Python | `~/.local/venvs/sail_env` | 11.2 or 11.3 |
| The fork | `tools/sail_env/` in the repo | session 6 |
| The pinned versions | `tools/sail_env/requirements-lock.txt` | session 6 |
| The game's trainer (unchanged) | `~/.local/venvs/windsurf` | `tools/train.sh` |
| Godot | as `CLAUDE.md` says (`GODOT` on Windows) | unchanged |

---

## 12. Maintenance when the physics changes (D9)

`python -I tools/sail_env/windsurf/retrain.py` (session 19), and a line in `CLAUDE.md` under the physics track:
"After a physics change, run it."

1. Measure the board card on the new physics (`tools/board_card.sh`).
2. Compare it with the range the current brain was trained on (in its brain file).
   - **Inside: done.** The card goes into `Game/config/board_card.json`; the brain reads it as input; no training.
   - **Outside:** top up from the current brain with the range **widened** to include the new card (never shifted, or
     it forgets the old), overnight on the CPU.
3. The parity tests and the Godot judgement on hold-out (9.4).
4. Only if they pass does the new brain replace the old; otherwise the old one stays and the report says why.

---

## 13. Risks and what we do

| Risk | Sign | Response |
|---|---|---|
| The fork's board differs from Godot's | behaviour parity fails (9.1.3) | improve 4.2 before training; never train past a red parity test |
| The brain learns a trick the game punishes | good in the fork, poor in Godot | the game's rules, shadow and guards in the fork; Godot judges |
| One-trick pony | the gap gate fails | widen the draws (4.7); never lower the gate to pass |
| The physics moves outside the range | `retrain.py` says outside | top-up (section 12); Q2 sets the range with Michiel up front |
| Every persona sails the same | 9.6 fails | stronger persona inputs and place reward; check persona inputs are not ignored (vary one, watch the choice) |
| The rule skipper and the brain drift apart | two systems | the rule skipper stays baseline and fallback, measured by the same tools |
| Token budget | a session runs over | split it; Sonnet; one task per chat |
| Old GPU and drivers | the GPU path breaks | CPU first; pinned versions |

**Stop rules for any session:** a red parity test, a failed gate, a change needed in `Game/sim/`, or a decision not in
this plan: stop and ask Max, with the options, in plain language.

---

## 14. Open questions (session 1)

| # | Question | Default if Max agrees | Blocks |
|---|---|---|---|
| Q1 | Decisions twice a second, as the rule skipper? | yes | session 1 |
| Q2 | For Michiel: how far may speeds, gybe cost and turn radius still move? | the ranges of 4.7 | the draws |
| Q3 | Opponents: league of past selves, rule sailor and persona copies? | yes | session 8 |
| Q4 | The fork inside this repository under `tools/sail_env/`? | yes | session 6 |
| Q5 | The brain beside the rule skipper until it wins the suites, then the default? | yes | session 11 |
| Q6 | The thresholds of 9.5 | as written | sessions 11 to 17 |
| Q7 | The course bounds of 2.2 | as written | session 3 |
| Q8 | The draws and the unseen combinations of 4.7 | as written | session 8 |
| Q9 | Read Max's own fin race GPX for fin start and gybe numbers? | if the files hold starts | 9.6 |
| Q10 | Which machine trains (11.1)? | tarpie2's GPU; Godot judgements on its CPU or on another PC | session 6 |

---

## 15. Done means

A fin slalom brain in `Game/race/brains/` that, in Godot on hold-out and on unseen combinations, starts, gybes and
races faster than the rule skipper; that keeps its level after a physics change through `retrain.py`; whose personas
are recognisable and whose fleet behaves within the bands of real racing; that Max, after the last feel stop, says
feels like racing against people.
