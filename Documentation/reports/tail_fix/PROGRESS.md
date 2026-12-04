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
- [ ] **Michiel's go** on the plan (its section 9) and how the usage is paced
- [ ] Phase 0: the yardstick command, the baseline, the table of the 26-27 Nov changes that wait for Michiel's OK
- [ ] Phase 1: the step map, the mechanism, the fix, the guard test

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
