# The tail fix: progress

The plan: [FIX_PLAN.md](FIX_PLAN.md). Branch `physics/tail-fix` (made 4 December 2026 from `physics/tail-lift-3dec`,
the night's research branch with its switches off), worktree `../WindsurfingMMZB-tail` on Michiel's Linux PC.
Nothing is committed or pushed yet; no game code is changed.

## To continue

Read this list first after any stop. Do the first unticked step.

- [x] 4 Dec: the remote branches fetched (`physics/reality-fixes`, `gp/gamepad-1dec`, `physics/tail-lift-3dec` and its
      `-candidate`); the worktree made; `tools/check.sh` 532 files, 0 failed
- [x] 4 Dec: the dossiers (DOSSIER_FEEDBACK.md, DOSSIER_HULL_PITCH_HISTORY.md) by two agents; the hull, the mass
      model, the sailor's feet and the rig read by the lead
- [x] 4 Dec: the night's key case reproduced; the blocks ride1, conv1, tech_s03, tech1, chart1, layers1 (below)
- [x] 4 Dec: FIX_PLAN.md written
- [x] 4 Dec: **Michiel's go** (phases 0 and 1; the preview; always commit to the branch; use what there is from Max,
      search the web when needed; agents kept within half of a 5-hour window and 85 % of the week, my own use kept low)
- [x] Phase 0: the preview (`tools/play_tail_preview.sh`, `Game/dev/physics_overrides.gd`); the yardstick
      (`tools/tail_fix/yardstick.sh`) and today's baseline `base_s03`; the table of the base's unapproved changes (below)
- [x] Phase 1: the mechanism (the feet's roll reflex), the fix behind `SimConfig.implicit_damping` (off), the guard
      test, the spec's 17.15, the checks with the switch on (below)
- [x] 4 Dec: **Michiel's OK on the switch and the band** ("both yes"): `implicit_damping` on by default (the class and
      `sim_default.tres`), `test_polar_sweep`'s fin side force band 650 -> 700 N; all tests 1228: the 8 known reds
- [x] 4 Dec: **Michiel's go for phases 2 and 3** ("Go, light wind is not a prio right now. Please move through the
      phases by yourself with the parameters we put"): work on through the phases, commit to the branch, agents sparingly
- [ ] Phase 1, left open: the start in 30 kt on a sail too big for it (still depends on the step)
- [ ] Phase 2: the sail at full sheet (first: Max's chart with the wind as the game applies it, below)
- [ ] Phase 3: the rider's hold

## How to run things here (Linux)

```
cd ../WindsurfingMMZB-tail
export PATH="$HOME/.local/bin:$PATH"                     # git-lfs
export GODOT=$HOME/.local/opt/godot/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64   # tools/heads/pool.py needs it
python tools/tail_fix/make_tech_jobs.py $PWD/tools/fin_tail tech > .sim_output/tail_fix/<run>/jobs.txt
python -I tools/heads/pool.py --jobs=.sim_output/tail_fix/<run>/jobs.txt --out=$PWD/.sim_output/tail_fix/<run> \
    --cores=8 --timeout=900 --script=res://dev/tail_budget.gd --project=$PWD/Game
python -I tools/tail_fix/conv_table.py .sim_output/tail_fix/conv1 [flat|sea]
python -I tools/tail_fix/tech_table.py .sim_output/tail_fix/tech1
python -I tools/fin_tail/summary.py .sim_output/tail_fix/chart1 --by=tag,water
```

`--out` must be an absolute path (the pool runs Godot inside `Game/`). The probe takes `--sim.substeps=<n>` (the game's
value is 3, `Game/config/sim_default.tres`). A headless run rewrites `Game/project.godot` and
`Game/default_bus_layout.tres`: `git checkout --` them before committing. 8 jobs at a time is half this PC's threads.

## The blocks of 4 December 2026 (708 runs)

| Block | Runs | What | Read |
|---|---|---|---|
| smoke | 1 | the night's case (24 kt, 100 degrees, flat, default gear) | reproduced: own sheet pitch 1.07, wet 0.93 m, push 0.78 m; +1 step -0.04 / 1.20 m; then a catapult |
| ride1 | 72 | riding on the tail (aim 4, front foot 450 N) with one piece changed at a time, 3 substeps, and once with 8 substeps | no piece steadies it (legs 0.4 to 4 Hz, damping, reflex, front-foot reaction, spray root, air, launch, stiff fin); **8 substeps does: pitch swing 0.00** |
| conv1 | 140 | the game as it is and riding on the tail at 2, 3, 4, 6, 8, 12, 16, 24 substeps, flat; 3, 8, 16 in the open sea (two starts); each with the sheet-in sweep | plan 3.2, 3.3, 3.5 |
| tech_s03 | 15 | the front foot at 150 / 250 / 350 N (aim 2 at every speed), 3 substeps | 350 N bounces or falls; on race gear even 150 N with the aim at 2 at speed bounces (pitch swing 4.0) |
| tech1 | 60 | trim aim 2 / 3 / 4 x front foot 150 / 250 / 350 / 450 N, 12 substeps, five cases | plan 3.4; the pull is the lever, the aim only matters from 350 N |
| chart1 | 240 | Max's chart (5 gears x 3 angles x flat + 3 sea starts): the game at 3 and at 12 substeps, and two riders at 12 substeps (aim 4 + 450 N; aim 3 + 250 N) | below |
| layers1 | 180 | Max's chart at 12 substeps with the night's sail (`twist_peak_share` 1.0, the fin as it is): alone, with the front foot at 250 N, and at 350 N (aim 3) | below |

### chart1: Max's chart at a fine step

`python -I tools/tail_fix/chart_table.py .sim_output/tail_fix/chart1 [--rows]`. ownfall = fell at the autopilot's own
sheet; sweepfall = fell somewhere in the sheet-in sweep; fullheld = held full sheet; reach = the highest sheet without a
fall; the rest are means at the own sheet.

```
arm              water    n ownfall sweepfall fullheld  reach  speed   wet  pitch  p_sd
chartbase_s03    flat    15       0        13        2   0.89  15.74  1.14   0.29  0.30
chartbase_s03    sea     45       5        20       20   0.92  13.25  1.31   0.35  1.54
chartbase_s12    flat    15       0        11        4   0.94  15.76  1.12   0.51  0.31
chartbase_s12    sea     45       1        23       21   0.92  13.33  1.27   0.74  1.50
chartmid_s12     flat    15       4         9        2   0.94  16.89  0.89   1.21  0.15   (aim 3, front foot 250 N)
chartmid_s12     sea     45       1        25       19   0.90  13.82  1.08   1.56  1.44
chartride_s12    flat    15       3         9        3   0.95  17.47  0.60   2.02  0.35   (aim 4, front foot 450 N)
chartride_s12    sea     45       6        28       11   0.83  12.53  1.06   1.50  2.60
```

Read: the step and the rider's pull shorten the wet length on the chart's gear (flat 1.12 -> 0.89 -> 0.60 m) and add
1.1 to 1.7 m/s, but the falls at full sheet stay (11 -> 9 of 15 flat), a stronger rider falls at his own sheet from
23 kt (4 and 3 of 15), and in the sea the simple strong rider is worse (pitch swing 2.6, 6 own falls). The night's
baseline (80 % flat, 57 to 60 % sea) is reproduced: 13 of 15 and 25 of 45.

### layers1: the three layers together on Max's chart

```
arm                  water    n ownfall sweepfall fullheld  reach  speed   wet  pitch  p_sd
chartsailb_s12       flat    15       0         1       14   1.00  15.34  1.15   0.71  0.26   (the night's sail)
chartsailb_s12       sea     45       0        10       35   0.98  13.63  1.34   0.38  1.50
chartmidsailb_s12    flat    15       1         3       11   0.98  16.57  0.85   1.54  0.11   (+ front foot 250 N, aim 3)
chartmidsailb_s12    sea     45       0        17       28   0.94  13.58  1.14   1.36  1.36
chartstrongsailb_s12 flat    15       0         7        8   0.95  16.15  0.72   2.07  0.26   (+ front foot 350 N, aim 3)
chartstrongsailb_s12 sea     45       1        17       27   0.95  13.63  1.15   1.30  1.84
```

Per chart row, flat, the night's sail + 250 N: 18 / 20 / 23 kt all 3 of 3 held (wet 0.95 / 0.89 / 0.79 m; 13.5 / 15.0 /
17.4 m/s against the game's 13.6 / 15.3 / 16.8); 25 kt 1 of 3 held; 28 kt 1 of 3 held and 1 own fall. Read: the sail
stops the falls and leaves the wet length (1.15 m); the rider shortens it; together both, on flat water up to 23 kt.
Open: 25 to 28 kt, the sea (the fixed stronger pull costs falls there), the last stretch to 0.5 to 0.7 m.

## Phase 0: the preview, the yardstick's baseline, the tests' baseline on this PC

**The preview** (`tools/play_tail_preview.sh [lake] [--old=1] [--part=step|sail|rider]`): the game's own sailing scene
with `--sim.substeps=12 --sail.twist_peak_share=1.0 --sailor.front_foot_pull_held_n=250 --sailor.running_trim_deg=3
--sailor.running_trim_fast_deg=3` (read by `Game/dev/physics_overrides.gd`; nothing changes without the options).
On Max's Windows PC the same options go after `--` in a play folder's launcher. Checked: the options are applied
(the game prints them), a screenshot at 18 kt on the autopilot, `test_physics_overrides.gd` (5 tests).

The gamepad bench through the real controller in waves and gust patches (`tools/pad_check.sh --tasks=trim`, RT 0.6 to
1.0 x LT 0 to 1, 18 and 24 kt, beam and broad reach, 48 cases each; `.sim_output/pad/prev_*`):

| | Falls | Mean end speed at RT 1.0 | Read |
|---|---|---|---|
| The game (3 steps) | 5 | 15.5 kt | 5 falls of 12 at RT 1.0 |
| 12 steps | 5 | 17.7 kt | the same falls |
| 12 steps + the rider (250 N, aim 3) | 17 | 13.5 kt | a fixed stronger pull falls more in waves and gusts |
| The preview (12 steps + the night's sail + the rider) | 1 | 8.3 kt | no falls, but full RT stalls the sail (as the night's B does), worst on the broad reach |

So the preview shows the direction on flat water or small chop at 16 to 23 kt with the sail near, not at, full sheet;
in waves and gusts through the gamepad it is not better than today's game. Say so when it is handed to Max.

**The yardstick's baseline** (`tools/tail_fix/yardstick.sh base_s03`; today's game, the 204 tune cases):

```
set    water wind       n ownfall  held  nan |   wet  speed  pitch  p_sd  faster  minpit
chart  flat            15       0     2    0 |  1.14  15.74   0.29  0.30     83%   -0.66
chart  sea             45       5    20    0 |  1.31  13.25   0.35  1.54     53%   -1.30
gear   flat  12 kt      9       0     9    0 |  1.67   6.71   2.63  0.53     39%   -1.10
gear   flat  18+ kt    27       3     8    0 |  1.18  14.57  -0.94  0.38     76%   -1.89
gear   sea   12 kt     27       0    27    0 |  1.71   6.79   2.20  0.86     30%   -1.70
gear   sea   18+ kt    81       6    24    0 |  1.33  14.10   0.13  1.62     47%   -0.95
```

**The unit tests on this PC** (`bash tools/test_parallel.sh unit --jobs=8`, 1.8 minutes): 1170 tests, 3 failing, the
same three without today's changes: `test_feet_press` "exactly as before" (numbers recorded on Max's Windows PC; on
Linux the same run differs from the eighth number on), and `test_mouse_body` / `test_push_on_mouse` (their sailing
scene reads this PC's own saved settings, where the body on the mouse is on).

## Phase 1: the mechanism (4 December, first findings)

- **The birth of the bounce** (`.sim_output/tail_fix/birth/`; the probe's new `--levels=own --sweep_substeps=3
  --trace_every=1`): a steady tail-riding board (12 steps) switched to 3 steps is thrown out of the water within four
  frames. From the first frame the fin's side force flips (560, 1316, 635, 2955 N) and the legs' force with it (721, 591,
  1341, 549, 2115 N): a frame-to-frame flip, sideways first, not a slow up-and-down bounce.
- **The feet's roll reflex is the trigger** (`roll1`, 39 runs; `tools/tail_fix/make_roll_jobs.py`): with the reflex's
  damper (`feet_roll_damping_nms_per_rad` 600) set to 0, tail-riding at 3 steps is steady and lands on the fine step's
  numbers exactly (default 18 kt: 16.0 m/s on 0.44 m, pitch swing 0.00; mid 18 kt: 16.9 m/s on 0.40 m, 0.02); with 75 to
  600 it bounces or falls. At 12 steps it is steady even with 8 times the damping (4800). So it is not the damper's
  size but its limit: the reflex asks for up to the feet's whole 120 N m at once, and on a hull with about 1 kg m2 of
  roll inertia (only the tail wet) one step of 1/180 s of that torque is 0.7 rad/s of roll rate, back and forth.
  mid 24 kt still falls at 3 steps without the damper: there is a second piece to find.
- **The small-motion test** (`Game/dev/step_stability.gd`, `tools/tail_fix/step_stability.py`): the water's stiffness
  and damping on the hull measured by nudging it (heave 23 to 48 kN/m, 1.8 kN s/m; the hull with its water 43 kg and
  31 kg m2, a push at the feet meets 20 kg). The three-part model built from them (hull heave, hull pitch, sailor on the
  legs) does not match the game (it grows slowly at every step, where the game is steady from 8): the sailor's and the
  rig's answers are missing from it. Kept as a tool; not used as evidence.

## Phase 1: the fix and its checks (4 December)

**The fix.** `SimConfig.implicit_damping` (off by default): the feet's roll reflex worked out from the heel and the
roll rate the hull will have at the end of the substep, with the other torques of the substep
(`WindsurferSim.implicit_spring_damper_nm`, `SimRigidBody.inertia_about`; PHYSICS_SPEC.md 17.15 and a tuning-log row).
The hull's roll inertia measured: 0.59 kg m2 on the tail (0.44 m wet), 1.82 on the game's 0.97 m; the old form's
damper x step / inertia is 5.7 and 1.8 (it overshoots above 2: at about 0.9 m of wet length, the shortest the game
ever rode).

**Convergence** (`conv_imp2`: 30 runs; `python -I tools/tail_fix/conv_table.py .sim_output/tail_fix/conv_imp2`): with
the switch on, the game's own trim and tail-riding give the same numbers at 3, 6 and 12 substeps on all ten flat cases
(the plan's table). The first form of the fix (`conv_imp1`: without the other torques) made the game worse at 3
substeps: the damper has to see what the fin and the water are about to do within the step.

**The yardstick** (`imp_s03`, `imp_s12`, `base_s12`; 204 cases each):

```
                         old calculation (base)            new calculation (imp)
set    water wind     n   3 substeps      12 substeps       3 substeps      12 substeps
                          ownfall held    ownfall held      ownfall held    ownfall held
chart  flat          15      0      2        0      4          1      3        1      4
chart  sea           45      5     20        1     21          0     27        0     22
gear   flat  12 kt    9      0      9        0      9          0      9        0      9
gear   flat  18+ kt  27      3      8        0      9          1      9        1      9
gear   sea   12 kt   27      0     27        0     27          0     27        0     27
gear   sea   18+ kt  81      6     24        4     31          4     27        2     26
```

3 against 12 substeps (`yardstick.py compare`): flat cases differing by more than 2 % in speed or wet length 26 of 48
(old) -> 10 of 49 (new); outcomes differing (flat) 6 -> 1 of 51, (sea) 35 -> 18 of 153. No NaN in any run.
What still differs, scanned over 3 to 24 substeps (`scan1`, 48 runs): mid gear at 30 kt, 110 degrees: ploughs at 7 m/s
at 3 to 8 substeps, planes at 20.6 m/s from 12; default gear at 30 kt: erratic to 8, settled from 12 (both: the start
with the nose under at 5 to 7 m/s, the feet's pitch moment running to its strap limit: `birth/start_mid30_*`); race
gear at 24 kt and the chart's 25 kt row on a beam reach: still settling when the yardstick's 25 s end (the two steps do
the same a second apart).

**The standard checks, switch off and on** (`.sim_output/tail_fix/checks/`):

| | Switch off | Switch on |
|---|---|---|
| All tests (`tools/test_parallel.sh all`, 1226) | 8 failing: the 5 validation reds of the roadmap (the polar's speeds, the onset, the top speed, the push warning, the lake fleet start), `test_feet_press` (numbers recorded on Windows), `test_mouse_body` and `test_push_on_mouse` (this PC's saved settings) | the same 8, and one band: `test_polar_sweep` "fin side force 660 N" against 100 to 650 (`test_off_by_default` also fails while the default is flipped for the check, as it should) |
| `tools/matrix.sh` flat, 27 cases | 0 falls, 0 NaN, all done | the same; the numbers move by about 1 % |
| `tools/matrix.sh --waves=1`, 27 | 0 falls, 0 NaN, all done | the same |
| `tools/lake_matrix.sh` | 0 falls, 1 manoeuvre unfinished (known) | the same |
| `tools/lake_matrix.sh --lake_waves=1` | 0 falls, all done | the same |
| The gamepad bench, trim job, waves and gusts, 48 cases | 5 falls (all 24 kt, RT 1.0), mean end speed 20.6 kt | 8 falls (5 at RT 1.0; 3 with LT 1.0 at RT 0.8 to 0.9), 19.3 kt |

The gamepad bench on four other starts of the sea and the gusts (`--seed_offset`, which the bench named and never read
until today; `.sim_output/pad/seed*`), with the first: 240 cases each.

| | Falls | Mean end speed | 18 kt | 24 kt (the 8.0, too big for it by Max's chart) |
|---|---|---|---|---|
| Switch off | 32 | 20.4 kt | no falls | 32 falls (17 at RT 1.0) |
| Switch on | 35 | 20.2 kt | no falls, the same speeds | 35 falls (20 at RT 1.0) |

Per start the falls were 5/8, 5/7, 5/6, 12/9 and 4/5 (off/on): the first start's 8 against 5 is scatter. Through the
gamepad in waves and gusts the switch is neutral.

**The preview's settings at the game's 3 substeps** (the switch on, the night's sail, 250 N and aim 3; the yardstick's
204 cases, `preview_s03`, beside today's game):

```
set    water wind       n ownfall  held  nan |   wet  speed  pitch  p_sd  faster  minpit   | today: held  wet  speed
chart  flat            15       0    14    0 |  0.85  16.91   1.51  0.09     46%    0.96   |           2  1.14  15.74
chart  sea             45       0    24    0 |  1.13  13.71   1.31  1.41     31%    0.38   |          20  1.31  13.25
gear   flat  12 kt      9       0     8    0 |  1.70   5.59   3.31  0.88     17%   -1.43   |           9  1.67   6.71
gear   flat  18+ kt    27       0    19    0 |  0.93  15.91   1.42  0.47     57%    1.02   |           8  1.18  14.57
gear   sea   12 kt     27       0    27    0 |  1.69   5.58   2.98  1.36     19%   -2.09   |          27  1.71   6.79
gear   sea   18+ kt    81       4    42    0 |  1.13  13.22   1.79  1.64     29%   -0.01   |          24  1.33  14.10
```

Read: full sheet held 14 of 15 on Max's chart (2 today), the wet length 0.85 m (1.14), 1.2 m/s faster, the nose up
through the whole sheet-in (lowest pitch +0.96 degrees against -0.66). The costs: 12 kt is 17 % slower (the night's
sail, B's known cost), in waves at 18 kt and up it is 6 % slower, and the last steps of sheet-in add speed in fewer
cases (the sail stalls near full sheet, as B's does). `tools/play_tail_preview.sh` now sails these settings.

**The guard**: `Game/tests/validation/test_time_step.gd` (2 tests, switch on inside the test): riding on the tail
16.03 m/s on 0.44 m at 3 substeps against 16.02 on 0.44 at 12; the game's own trim 15.35 on 0.99 at both.

## Phase 0: what the base carries beyond `main` (physics that still waits for Michiel's OK)

`physics/tail-fix` starts from the night's research branch, which holds the gamepad build and the reality fixes of 26
to 27 November. Six physics changes in it are not on `main` (`git diff main physics/tail-fix -- Game/sim Game/config`).
Each is re-measured on the converged calculation in the phase named and then kept, replaced or taken out; until then
they stay as Max played them on 3 December.

| # | Change (date) | Where | The switch back | Its source | Re-measured in |
|---|---|---|---|---|---|
| 1 | The legs 1.2 Hz / 0.9 -> 0.8 Hz / 1.0 (26 Nov) | `sailor_default.tres` | `--sailor.leg_natural_frequency_hz=1.2 --sailor.leg_damping_ratio=0.9` | the body tracker on video 07 (legs 1.6 to 3.0 cm, the body 0.71 of the board) | phase 3 |
| 2 | The nose lifted in a bounce, fading 12.3 to 13.5 m/s (27 Nov) | `trim_aft_when_spearing` | `--sailor.trim_aft_when_spearing=0` | Max: "it is lifted at the fin and nose is in the water"; a rule, with a fade fitted to falls | phase 3 (a dodging rule: likely goes) |
| 3 | The sail stalls later when it twists: 11 degrees x the twist, from 39 Pa (26 Nov) | `twist_stall_shift_deg`, `twist_stall_shift_from_pa` | `--sail.twist_stall_shift_deg=0` | video 07's head twist (about 20 degrees, 16 to 26); beyond the tunnel an estimate | phase 2 |
| 4 | The sheet's stop 12 -> 10 degrees (26 Nov) | `sheet_angle_in_deg` in every sail | `--sail.sheet_angle_in_deg=12` | Max's drone photo of a sail fully in; 10 chosen because 5 and 8 rolled the board over in a test | phase 2 |
| 5 | The push ladder: the sail fully in from 50 % push, the pull held longer (26 Nov) | `push_curve_default.tres` | the file | Max: "not sheeted in enough" (a control, not physics) | phase 5 |
| 6 | Switches, all off: the strip fin, the fin's ventilation, the sail's give-back held or faded | `FinConfig.strip_loads`, `ventilates`, `SailConfig.twist_peak_hold_from_pa`, `twist_peak_fade_to_pa` | already off | the night's research | phase 2 and 3 |

## Token ledger

| When | Who | What | Tokens |
|---|---|---|---|
| 4 Dec | agent (Sonnet) | the feedback dossier | 301 000 |
| 4 Dec | agent (Opus) | the hull and pitch history | 577 000 |
| 4 Dec | agent (Sonnet) | how a session can read the usage meters (it cannot; `/usage` shows them to the user) | 39 000 |
| 4 Dec | the lead (Fable) | reading, the runs, the plan | not metered from inside the session |

## The rules that were tuned around the bounce (the ledger for phase 2)

To be re-tested one at a time on the converged calculation. From DOSSIER_HULL_PITCH_HISTORY.md, section 2, and the
config's own comments. "Why" is the symptom each one cured.

| Rule | Value today | Why it was set | Phase 2's test |
|---|---|---|---|
| The front foot's held pull (`front_foot_pull_held_n`) | 150 N | 200 lowered to 150 on 31 Oct (commit 6b46fe7: no fall on the 24 kt broad reach in waves, the beam reaches steadier; the low end of Max's 150 to 250) | Max's range; the wet length against the pull |
| The trim aimed for at speed (`running_trim_fast_deg`, 12.3 to 13.5 m/s) | 1.5 (2.0 below) | "the band where this hull starts to tail-walk" | one aim from Max's nose attitude |
| The bounce's veto on moving back (`bounce_tolerance_dps`) | 1.7 deg/s | the "bounce lock" of 30 Oct | off, then a sourced reflex if needed |
| The nose lifted in a bounce and its fade (`trim_aft_when_spearing`) | on, fading 12.3 to 13.5 m/s | 27 Nov: the nose in the water on the lake; faster, it launched off waves | still needed? |
| The moment the straps cannot hold (`feet_pitch_excess_nm`) | dropped | PH28: only a fall timer reads it | conserved: the body gives way |
| The rail's shape by point of sail | 5 upwind, 2 across (as set on 31 Oct; check today's value) | Max's 10 degrees upwind bounced this hull (autopilot_rework.md) | Max's own numbers again |
| The legs (`leg_natural_frequency_hz`, damping) | 0.8 Hz, 1.0 | from the body tracker (video 07) | kept unless the step changes the fit |
| The launch rules (`launch_carry_share`, `front_foot_react_dps`) | 0.5, 20 deg/s | the dive after a crest (5 Nov) | still needed? |
