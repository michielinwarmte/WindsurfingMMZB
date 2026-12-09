# The sail rebuild: strips up the luff whose twist comes from the forces (story E01.S24, for a Fable session)

**The ask** (Max, 9 December 2026): "can we add the same twist as real life in game?", then "is it reachable to make the forces of the wind and movement, become the twist or does that take to much cpu", then "whe are going to set fable on this problem. so it can be really complex work", and "check the physics now against the plan and do more forework to make the fable work more easy. and make the plan way more detailed. check the research deeper".

**Status (9 December 2026, evening):** the forework is done (section 1). Nothing is built in `Game/sim/`; nothing is committed. The next step is S0 (section 7), on Max's go.

**Who:** one Fable session leads and does the hard parts itself (the inverse fit, the solver, the twist law, the review of its own numbers). No agents unless Max says so first. Since 9 December 2026 a physics change no longer needs Michiel's approval (Max): Max decides at the stops, and the session's own review (section 0, "Quality before speed") takes the place of Michiel's. Max's sailing is the check for the feel.

**What this file is:** the plan a Fable session works from. It says what to build, what the data are, what counts as done, where to stop and ask, and what will bite. The route in section 3 is a recommendation with reasons; Fable may take another if it says why at stop F1. The other files: [BASELINE.md](BASELINE.md) (the sail today, measured), [DATA.md](DATA.md) (the papers' charts read exactly), [RESEARCH.md](RESEARCH.md) (what the numbers and the literature say, and the corrections to the first look), and the older [../science/PLAN.md](../science/PLAN.md) (the reading plan for all the papers) and [../science/sail.md](../science/sail.md) (the first look).

---

## 0. In one page

**The goal.** Today the sail is one panel with one number for its twist (`SailModel.twist_factor(q)`, a formula fitted to the tunnel) and three fitted add-ons. Build instead a sail of 8 to 12 strips up the luff, each with its own chord, height, wind, angle of attack, stall and twist; the strips share their downwash (a small lifting line, the deck under the foot as a partial mirror); each strip's twist comes from its own load through a spring that stiffens as it opens, followed with a short lag. Behind a switch, off by default, today's sail untouched. Not a cloth or CFD simulation: that is far too slow for 21 boards at 180 Hz.

**Why.** Not top speed (PH28's estimate: the shape alone is worth about 3 % of peak lift on broad reaches). The reasons are the behaviour where nothing was measured and where the game lives: strong wind (100 to 300 Pa against the tunnel's 39), the gusts (the top spills, the force drops lower), the rake (today it changes no force; on the model it is worth 10 to 20 % of lift and 23 % of the rolling moment), the stall past 25 degrees (25 to 36 % weak today, the band of getting going downwind), the drag (low today) and the force's height (0.3 m low today). One model instead of five patches.

**What the forework found that changes the job** (details in RESEARCH.md and BASELINE.md):
1. **The twist follows one law in the tunnel**: twist = 0.097 x alpha x U - 2 (degrees, m/s), within half a degree of all 11 outhaul-on points. It grows with the square root of the load: the stiffening spring of T4 has its target. Extrapolated, it gives about the 20 degrees video 07 shows at 130 Pa.
2. **The twist is the leech opening, not the mast**: the masthead moves sideways only 2.2 to 2.6 mm per pascal of load (under one degree), against ten degrees of twist.
3. **The three sources sit in three different surroundings** (full size on a board under a 6 m ceiling; the rigid model hanging from a ceiling; the CFD in open air). They differ by 10 to 26 % from that alone. The lifting line must reproduce the walls before it is trusted with the deck.
4. **Hou et al. give each height's own curve** (six parts, foot to head; the head stalls at 15 degrees, the foot at 26): the strips' section curves, once their downwash is taken out.
5. **The force sits 0.3 m too low today** at the tunnel's trim (since the boom was made square to the mast on 30 October). That is a question for Max now (section 2, Q1).
6. **Rig-back acts as sweep**: the slope falls as cos(rig-back) (0.892 against 0.901).
7. **The game's GPU wind tunnel (PH15) cannot be the reference** for the sail's own forces (its report: half the right lift on its cells).
8. **CPU**: today's `compute()` costs 15 microseconds in the game's wind, under 3 % of a board's step. A strip sail at up to four times that is affordable, but only with care (section 6).

**The stops**: F1 after the design and the rigid checks (before the twist and before any GDScript), F2 after the bench (before the game), F3 after the game's measurements (before Max sails). Plus the standing ones: ask before agents, before installing anything new, before pushing, before touching `main`.

**Quality before speed** (Max, 9 December 2026: "the key note is quality of work not speed"). What that means here, in practice:
- **Take the time the work needs.** No step is done until its checks have run and been read. Saving time or tokens is never a reason to skip a check, a hold-out or a measurement.
- **Every number has a label**: the source and its figure, or "fitted to" what, or "guessed". The settings table (section 4) is kept current as the work goes.
- **Measure before and after every change**, on the same cases, and run the game's checks more than once to know their run-to-run spread: a change smaller than the spread is "no change".
- **One change per measurement.** Never change the sail and anything else in the same run, and never stack a new change on one that has not been measured.
- **Find the cause before tuning.** If a check fails, find out why; do not move a setting until it passes. A held-out check that fails is reported as failed, not refitted.
- **Review your own work as a reviewer would**, now that Michiel's review is no longer the gate: reread every diff, test the edge cases (no wind, a backed sail, luffing, a tack, the rig in the water, 30 kt gusts, both tacks for symmetry, the same numbers on a rerun), and check the threading rule.
- **Say how sure you are.** Every report gives the size of the doubt, in plain language.
- **If the Fable budget runs short**, stop building and document properly: the log, the spec, the story, what is left and why.


---

## 1. The forework: what exists now

| What | Where | How to run |
|---|---|---|
| The papers' charts as data: 23 CSVs, Zhang Fig. 6, 7, 8a-e; Mok 2023 Fig. 9a-c, 10a-f; Mok 2024 Fig. 14; Hou Fig. 8, 9, 11 | `data/` | rebuilt by the two digitizers |
| The vector digitizer (frame and ticks found from the paths; markers and lines read exactly) | [digitize.py](digitize.py), the list [charts.py](charts.py) | `python -P Documentation/reports/sail_strips/digitize.py` (`--probe <pdf> <page> x0,y0,x1,y1` to add a chart) |
| The picture digitizer (the CFD's charts: dashed grid, ring markers by colour, searched at the CFD's angles) | [digitize_raster.py](digitize_raster.py), the list [raster_charts.py](raster_charts.py) | `python -P .../digitize_raster.py` |
| The evidence tables (slopes, peaks, walls, rig-back, the wake's loss by region, the twist, the force's height, the six parts and their own section coefficients) | [evidence.py](evidence.py), printed into [DATA.md](DATA.md) | `python -I .../evidence.py` |
| The default sail as strips (the traced HGO 8.0 scaled to the config: chord by height, area shares, the six parts' shares) | [planform.py](planform.py) | `python -I .../planform.py 10` |
| A quick lifting line (Glauert) on that planform: open air against a perfect deck mirror | [llt_quick.py](llt_quick.py) | `python -I .../llt_quick.py` |
| The sail bench: the game's own `SailModel.compute()` in the tunnel's conditions (4, 6, 8 m/s at rig-back 18; rig-back 6.5, 16.5, 26.5; the game's 12, 16, 20 m/s), with `--time=1` for the cost | [Game/dev/sail_bench.gd](../../../Game/dev/sail_bench.gd) | `tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd -- --time=1` (writes `.sim_output/sail_bench/bench.csv`) |
| The scorecard: the bench against the papers | [bench_score.py](bench_score.py), printed into [BASELINE.md](BASELINE.md) | `python -I .../bench_score.py` |
| The baseline, the code's contract, the cost | [BASELINE.md](BASELINE.md) | |
| The deeper research and the corrections | [RESEARCH.md](RESEARCH.md) | |

On this PC: `export GODOT=/c/Users/maxba/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe` first; PyMuPDF and pypdf are in the user's Python (`python -P`, not `-I`, for scripts that import them); numpy and Pillow are there too. Godot prints parse errors from a stale local class cache (`GamepadSteer`) before running a dev script; harmless (BASELINE.md).

---

## 2. Decisions for Max (ask at F1 at the latest; Q1 now)

- **Q1. The force's height today.** The force's point already moves every step (with the angle of attack, the wind's pressure, the rake, the lean and the boom's angle), but it moves from one fixed base per sail (`ce_height_fraction`, 0.41 of the luff for the slalom sails, 0.42 for the freerace ones), and that base sits too low: in the tunnel's own conditions the game's point is about 0.3 m (15 %) below the measured one at every angle and wind, since the boom was made square to the mast (30 October) after the 0.41 was matched (29 October). The strips have no base: their height comes from where they carry the load (Max, 9 December 2026: "its simulated and different all the time right?", which is what the rebuild makes true). Options: (a) match it again now, on its own (one number, `ce_height_fraction` about 0.46, an estimate; it changes the heel and pitch the sailor holds and so the tail fix's balance), or (b) leave today's sail as it is and let the strips set the height themselves (they make it from their loading). Recommendation: (b) for the rebuild; (a) only if Max wants the game's sail right before the rebuild lands, measured on its own (section 0, one change per measurement).
- **Q2. CPU.** May the sail cost up to four times today's (about 60 microseconds a call, about 8 % more of every board's step)? If not, the per-tick tactic of section 6 is the plan.
- **Q3. The outhaul as a setup choice** (on, eased): the tunnel measured both, and E01.S22 T7 asks for it. In the rebuild, or later?
- **Q4. Filming Max's HGO 8.0 with markers on the water** (E01.S24 T7; the method of Maciel et al. 2021): the only way to check the twist above 8 m/s and its lag. When?
- **Q5. Whose session and which PC.** This folder, the data and the open papers are on the branch `docs/science-shelf` (pushed 9 December 2026). The repository is public, so the five subscription papers are not in git (`Documentation/Science/.gitignore`): on another PC they must be copied in by hand from Max. Everything but re-digitizing works without them (the charts are in `data/`).

---

## 3. The model (recommended route)

### 3.1 The strips and their geometry
- **How many**: 8 to 12 along the luff; cosine spacing (closer at the foot and the head, where the load changes fastest) or equal; decide by the rigid checks (B1 to B4), not by taste. The count is fixed per sail when the config is copied.
- **The shape**: the traced HGO outline, scaled to each config's `luff_m` and `area_m2` (planform.py: the largest chord comes out 2.0 m, the tunnel paper's figure). One shape for all 38 sails; do not fit to the outline's details (it is a trace of a flat drawing, with estimates at the foot).
- **Each strip**: its height on the mast (eta from 0 at the tack to 1 at the head), its chord, its quarter-chord point, its section's chord direction square to the mast (as the boom is), rotated about the mast by the strip's twist. The mast's bend aft (`RigVisuals.MAST_BEND_AFT_M` 0.85 m at the top, quadratic from the boom up) moves the upper strips back; whether the physics uses it is a choice (it changes the sweep up the sail); say which at F1.
- **The rig's state** comes in as today: `rake` (in the board's plane), `rig_lean`, the sheet, `boom_across`, the held side.

### 3.2 Each strip's wind
- The true wind at the strip's height and the rig's velocity there: `wind.velocity_at(point) - rig.point_velocity(point)`. That brings in the wind's height gradient (exponent 0.11) and, for free, everything the rig's motion does: pumping, the board's roll and pitch in waves, the rig's lean rate.
- Cheap version (section 6): `velocity_at` at two or three heights and interpolate; the gust pattern is cached near the last point asked, so nearby heights are cheap.

### 3.3 Each strip's angle of attack
- The local apparent wind projected on the plane square to the mast (the sweep: the part of the wind along the mast does nothing but cost a little; this is what makes rake act as cos(rig-back), RESEARCH.md); the angle between it and the strip's chord; minus the downwash.
- Today's luffing and backwinded logic (`alpha_luff_deg`, `backwind_efficiency`) moves to the strips: as the sheet is eased the head luffs first, as a real sail does.
- Keep the two angle definitions apart: the game's `alpha_rad` is the boom's chord; Zhang's is the section 0.67 m above the board, below the boom; Mok's and Hou's the boom's. The telemetry keeps reporting the boom's.

### 3.4 The downwash: a small lifting line with images
- Horseshoe vortices on the strips' quarter-chord line (Weissinger: the downwash taken at three quarters of the chord gives the right slope for low aspect ratios). N strips, an N x N influence matrix.
- **The deck as a partial mirror**: image vortices below the deck with strength g x (the strip's), g from 0 (open air) to 1 (a sealed foot). g is fitted (A4, the force's height, and A1, the slope), and so is its dependence on rake if the data ask for it (Mok 2024: the foot's loss changes with rig-back). The mirror plane is the water surface or the deck: say which.
- **Walls for the bench only**: the tunnel's floor and ceiling (heights), and the suction-side wall 2 m off, as image series. B3 checks the method on the rigid model (Hou's tunnel against open air, 1.10). The Zhang cases then run with their own tunnel (the floor under the board, the ceiling 6 m up, about 0.8 m over the head).
- The influence matrix depends only on the geometry (rake, lean, bend, the strips' positions), not on the twist (in a lifting line the twist only changes the right-hand side): compute it in `copy_config()` for a table of rakes, or when the rake or lean has moved by more than a set step.

### 3.5 The section curves (the polars)
- **Below the stall**: each strip's section slope a_s (thin-airfoil 2 pi times a factor; RESEARCH.md: the open-air CFD sits 10 % under a 2 pi lifting line), and its zero-lift angle from its camber (Hou's Table 1: 0.085, 0.11, 0.10, 0.065, 0.047, 0.047 from foot to head; today's sail: one camber 0.07 and 28 degrees per unit of camber).
- **Through and past the stall**: from Hou's six parts (Fig. 11): their own coefficients over their own areas are in DATA.md, but with their downwash in them. The fit backwards: find the section curves which, run through the same lifting line in open air with Hou's geometry, give Fig. 11's six curves and Fig. 9's whole sail. Then check them in the tunnel's walls against Mok's measurement (Fig. 8, Mok 2023 Fig. 10), remembering the CFD's own 13 to 17 % shortfall. Past about 45 degrees, a flat plate (normal force about 1.2 times sin alpha) is the known end.
- **The rigged washout**: the rigid model carries the twist it had when it was scanned; do not add more twist to it in the fit. Its parts' zero-lift angles (-2.3 at the foot to +1.5 at the head) are where that washout shows.
- **Drag**: each strip's profile drag (from Hou's parts' drag less their induced part) plus the induced drag the lifting line gives, plus the mast and boom (today's `cd_parasitic` 0.04 is the whole rig's; split it or keep it whole, say which).
- **Reynolds number**: the model's data are Reynolds-independent above 2.6 x 10^5 (Mok 2023 Fig. 9); the full sail is at 0.5 to 1 x 10^6. Use the model's shapes, and let the full-size tunnel set the level where they differ.

### 3.6 The twist: from the forces
- **The balance**: each strip's twist (positive opening to leeward) is where its spring balances the aerodynamic moment that opens it. The tunnel's law (RESEARCH.md, section 2) says what the whole sail does: twist at the top = 0.097 x alpha x U - 2 (outhaul on), that is about alpha times the square root of the pressure. A spring whose stiffness rises with its own twist (k = k0 (1 + theta / theta_s), or a square-root law outright) reproduces "the load quadruples, the twist doubles". Fit k0 and theta_s to 4 and 8 m/s; hold 6 m/s and video 07 out.
- **Up the luff**: the twist grows from about the boom to the head (video 07: 15 degrees just above the boom to 25 at 57 % of the luff; the tunnel's top section). The distribution is a shape (a power of the height above the boom, say) with one or two settings; or it comes out of the strips' own loads if each strip has its own spring. Say which at F1.
- **The -2 degrees**: the loose tip drops under its own weight with no load (outhaul on). Keep it as the rigged twist with no wind, or leave it out and say what that costs at small angles.
- **The masthead's sideways bend** (Fig. 7: 2.2 to 2.6 mm per pascal of load) is under a degree: model it or say why not.
- **The lag**: the twist follows its balance with a time constant tau (0.1 to 0.3 s is a guess, no source; RESEARCH.md section 4), integrated exactly (theta += (theta_eq - theta) x (1 - exp(-dt / tau))), which is stable at any step. A quasi-static solve inside the step would be stiff; the lag avoids it.
- **The eased sail** twists more and differently (about 10 degrees already at 12 degrees in 4 m/s): a second set of spring settings if Q3 says yes.

### 3.7 The force, its moment, its point
- Each strip's lift (square to its local wind and its span) and drag (along it), in world axes. The sum is the force. The sum of each strip's force times its arm about the mast foot is the moment: that is what `_apply_rig_forces()` really needs (it splits the moment into hands, harness and mast foot). Hand over the force and a point on its line whose moment about the foot equals the strips' moment (the point nearest the strips' centre on that line).
- **The vertical force comes out by itself** (a raked, leaned, twisted sail's lift tilts); today only the lean makes one. No balance measured it (Zhang's has no vertical channel; Mok: "relatively small"). Report its size; do not tune it.
- Rake now changes the force (sweep) as well as its point. B4 checks it.

### 3.8 What the rest of the game still gets (the contract)
- `compute()`'s outputs keep their names and meanings (BASELINE.md, section 1): `force_world`, `ce_world`, `ce_local`, `lift_n` and `drag_n` (relative to the apparent wind at the boom's height), `drive_n`, `side_force_n`, `alpha_rad` (the boom's), `cl`, `cd` (whole-sail equivalents over `area_m2` and the boom-height wind), `twist_share` (as a diagnostic: the lift over the untwisted lift), the side and luffing flags, the wind fields.
- New, for the visuals and the telemetry: each strip's twist and load. `RigVisuals` can draw the real twist instead of its own 8 to 16 degrees (optional; a visuals task).
- **The autopilot** (`autopilot.gd:458-611`, the main thread, outside the ticks) still asks for `lift_coefficient(alpha, q)`, `drag_coefficient(cl, alpha, q)`, `twist_factor(q)` and `lift_slope_per_rad()`. Give it a steady-state table built in `copy_config()`: the strip sail at rest in an even wind, the default rake, over a grid of angles (0 to 90 degrees) and pressures (0 to 400 Pa), twist at its balance. The same table answers `sail_drive_table.gd`.

### 3.9 The other sails
Every config builds its strips from its own luff, area and boom with the one shape. `twist_pressure_pa` (115 to 150 today, about 125 x sqrt(8 / area)) becomes the spring's scale with the same rule, or a stiffness from the mast (IMCS) if Max wants it. The 6.5 and the 36 gear sails get no fit of their own: say so in the spec.

---

## 4. The settings: measured, fitted, guessed

| Setting | From | Kind |
|---|---|---|
| The shape (chord by height) | the traced HGO outline, scaled (planform.py) | measured (a drawing) |
| Camber and zero-lift by height | Hou Table 1, Fig. 11 | measured on the rigid model / computed |
| Section slope factor | Hou's open-air CFD against the lifting line (B1) | computed, checked against Mok's measurement (B3) |
| Section curves through the stall | Hou Fig. 11 by the fit backwards | computed (13 to 17 % doubt) |
| Sweep with rake | geometry (cos), checked on Mok Fig. 10 | theory, checked |
| The deck's seal g | A1, A4 | **fitted** |
| The spring k0, theta_s | Zhang Fig. 6 at 4 and 8 m/s | **fitted** |
| The twist's shape up the luff | video 07, Zhang's top section | **fitted** (one or two numbers) |
| The rigged twist (-2 deg at the top) | Zhang Fig. 6 | measured |
| The lag tau | none | **guessed** (a setting) |
| The eased trim's spring | Zhang Fig. 6, green | fitted (if Q3 yes) |

About six fitted numbers against about a hundred points (Zhang's 30 lift, 30 heights, 22 twists, 22 masthead points, the six parts' 80, the rig-back curves). **Held out of the fit**: everything at 6 m/s, video 07, Mok's rig-back curves (the sweep must predict them, not be fitted to them), Hou's tunnel CFD and Mok's tunnel measurement (the walls must predict them).

---

## 5. The targets (the scorecard to pass)

`bench_score.py` prints today's column; extend it to print the strip sail's beside it.

| Id | What | Data | Pass | Today |
|---|---|---|---|---|
| A1 | Lift, outhaul on, 5 to 17 deg, 4 and 8 m/s (fitted) | Zhang Fig. 8a | RMS 0.04 | 0.031 |
| A2 | The same at 6 m/s (held out) | Zhang Fig. 8a | RMS 0.05 | 0.031 (fitted then) |
| A3 | The twist, defined as the paper's (the top section against the section 0.67 m up), all outhaul-on points | Zhang Fig. 6 | within 1 deg (fitted at 4, 8; 6 held out) | no twist by height |
| A4 | The force's height Zr at the tunnel's trim (boom 15 deg, rake 18, the tunnel's floor and ceiling) | Zhang Fig. 8d | within 0.08 m, 5 to 17 deg, every wind | 0.28 to 0.39 m low |
| A5 | The head's twist at about 130 Pa at the video's angle (held out) | video 07 (`tools/video/sail_flex.py`) | 16 to 26 deg | 8 to 16 drawn, none in the physics |
| B1 | The rigid shape in open air, no deck: whole-sail lift | Hou Fig. 9a | within 0.05 below 18 deg; peak 1.17 +- 0.06 at 23 +- 3 deg | (not comparable) |
| B2 | Each height's stall, head first | Hou Fig. 11a | the peaks' order and angles (15, 18, 20, 24, 26) within 3 deg | one stall |
| B3 | The tunnel's walls as images on the rigid shape | Hou Fig. 8a against Fig. 9a | lift x 1.10 +- 0.03 from 6 to 15 deg | none |
| B4 | Rig-back (predicted, not fitted) | Mok 2023 Fig. 10a, 10d | lift ratios 26.5 / 16.5 at 6, 10, 15 deg: 0.83, 0.86, 0.91 +- 0.03; the rolling moment's peak -23 +- 5 % from 6.5 to 26.5 | ratios 1.000 |
| B5 | Past the stall (rigid, open air) | Hou Fig. 9 | total force within 10 % from 25 to 45 deg | 25 to 36 % low |
| C1 | Drag at 12 deg, full size with the deck | none trustworthy | between today and the open-air CFD: 0.11 to 0.16; best L/D 6 to 8 | 0.11; L/D 8.4 |
| C2 | The foot's share of the drag falls as g goes to 1 | Mok 2024 Fig. 14 (the trend) | it does | no foot |
| D1 | The game's winds, 39 to 300 Pa | none | smooth and monotone in pressure; no jumps in the force or its point across angles; report the numbers beside today's | formula |
| E1 | Cost | BASELINE.md | at most 4 x today per call (60 microseconds in the game's wind, editor engine, this PC), or the same per tick; the fleet still 60 fps with 20 AI boards | 14.8 microseconds |
| E2 | The switch off | | every unit test and a reach check identical to the last digit | |
| E3 | The switch on | | `tools/test.sh` passes or each re-pin explained in the spec; the validation suite no new red; the reach and push checks no new falls | |

---

## 6. CPU and threads

**The budget** (BASELINE.md): 15 microseconds a call today, 180 calls a second per board, a board's step 1.7 ms a tick alone (release engine). At four times the cost the sail adds about 8 % to every board's step.

**What costs** in GDScript (roughly 0.05 to 0.1 microseconds per simple operation, more for a call or a `Vector3` made): the wind (`velocity_at` is most of today's 15), the per-strip trigonometry, the N x N solve, any allocation.

**Tactics, in the order to try them**:
1. Sample the wind at two or three heights and interpolate; the rig's motion per strip is cheap (its angular velocity crossed with the strip's arm).
2. The influence matrix from a table over rake (and lean) made in `copy_config()`, never rebuilt inside a step.
3. Warm start: each substep starts from the last substep's circulation; a fixed small number of passes (two or three) of a damped fixed point; **a fixed count, never "until converged"**, so every PC and every rerun gives the same numbers.
4. Preallocated `PackedFloat64Array`s, filled in place; no `Array` or `Vector3` made inside the strip loop where a float will do.
5. If per substep is still too dear: the full solve once per tick (60 Hz) and, per substep, each strip's force moved linearly with its own change of angle and pressure (its slope from the last solve). Measure the difference on the reach and push checks before choosing.
6. Only if all that fails: C++ in `native/` (the precedent is the wave query; `tools/native.sh`; built on every PC, not in git, needs the same compiler as the engine). That changes every PC's setup and the release: Max's OK first.

**Threads** (BASELINE.md, section 1): everything `compute()` needs lives in the model's own fields and arrays, filled by `copy_config()`; never read a config's or another object's field inside the step. The autopilot's table is read on the main thread outside the ticks.

---

## 7. The steps

**S0. Set up (short).**
- This plan, its data and the bench are on `docs/science-shelf` (from `physics/tail-fix` d8233f6). Check that `physics/tail-fix` has not moved on since (if it has, merge it into `docs/science-shelf` first, and say so). Branch `physics/sail-strips` from `docs/science-shelf`. On another PC, copy in the five subscription papers from Max (`Documentation/Science/.gitignore` lists them).
- Run the bench and the scorecard; save `.sim_output/sail_bench/bench.csv` as `before.csv`; run `tools/test.sh` (note what is red before you start; `test_rig_lean_and_fin_loading.gd` is red on purpose).
- Read BASELINE.md, DATA.md, RESEARCH.md, and spec section 2 (2.17 in full).
- Fetch the lifting-line sail paper in RESEARCH.md's table if it is open (ask Max for paywalled ones).

**S1. The rigid core, offline (Python, `Documentation/reports/sail_strips/model/`).**
- The strips (3.1), the lifting line with images (3.4), the angle with sweep (3.3), the section curves by the fit backwards from Hou's six parts (3.5).
- Check B1, B2, B3 (the walls), B4 (rig-back, predicted), report B5.
- Done when B1 to B4 pass; B5 is reported with the CFD's own doubt.

**STOP F1. The design.** Tell Max, in plain language: the equations; the settings table (section 4) with what was fitted to what; which rigid checks pass and by how much; the operation count per call and the CPU estimate against section 6; the choices still open (the mast's bend in the physics, the drag's split, the twist's shape up the luff, the deck's plane); Q1 to Q5 if not yet answered. Wait for the go.

**S2. The twist, offline.**
- The spring and its stiffening (3.6), the shape up the luff, the rigged -2 degrees, the lag.
- Fit to Zhang at 4 and 8 m/s (A1, A3, A4). Check 6 m/s (A2) and video 07 (A5) without refitting.
- The eased trim if Q3 says yes.
- The game's winds (D1): print lift, twist and the force's height at 12, 16, 20 m/s beside today's (BASELINE.md, section 3, the last table). This is where the rebuild will change how the game sails: look at it hard.

**S3. Into the game, behind the switch.**
- `SailConfig`: a switch (for example `strip_sail`, off), the spring's settings, the strip count. `SailModel`: the strip path in `compute()`, everything in `copy_config()`, the autopilot's table (3.8). Today's path untouched with the switch off.
- Unit tests: a new file that pins a handful of cases against the Python model (within 1 %), the contract (3.8) with the switch on, mirror symmetry, no force without wind, the threading rule (nothing reads the config inside `compute()`).

**S4. The bench.**
- `sail_bench.gd` with a `--strips=1` option (or a second sail file with the switch on); the scorecard with both columns; `--time=1` for E1.

**STOP F2. The bench.** The scorecard both ways (A to E), the cost, the parity with the Python model, what the game's winds will do (D1). Go into the game or not.

**S5. The game.**
- E2 first (switch off, identical). Then with the switch on: `tools/reach_check.sh` (12, 18, 24 kt; close, beam, broad), `tools/push_check.sh` in gusts and waves, the tail-lift falls (E01.S22's tools, `tools/play_tail_preview.sh` for Max later), `tools/test.sh` and `tools/test.sh validation`, the frame measure with 20 AI boards.
- Compare each with the switch off; explain every change bigger than the run-to-run spread.

**STOP F3. The game's numbers** before Max sails anything.

**S6. Hand over.**
- A way for Max to sail both (a play folder or a launcher flag, as `tools/play_tail_preview.sh` does).
- The spec: a new 2.18 (the strip sail, its settings and their sources, what was fitted, what is guessed); 2.17 kept for the switch off.
- E01.S24's ticks, this file's log, `Documentation/PROGRESS_LOG.md`, ROADMAP PH28, the AI speed table's re-measure listed (not done unless asked).

---

## 8. What else changes (check each one)

- **The autopilot** (`autopilot.gd:458-611`): its table (3.8); its own `alpha_luff_deg` (5) is not the sail's (2), an open point of review_sail.md 7b.
- **The AI's speed table** (`skipper_polar.tres`): built on today's sail; its start test is already red until it is re-measured (E01.S22 T12). A changed sail needs a re-measure: list it, Max decides when.
- **The tail fix** (E01.S22; it was waiting for Michiel's review, T9, which since 9 December no longer gates it): the force's size and height set the board's pitch balance, and the strip sail moves both (Q1). Measure the strip sail against the tail fix as it stands, one change at a time; if the balance needs re-tuning after the sail, that is its own step with its own before and after.
- **The tests**: `test_sail.gd`, `test_sail_peak_hold.gd`, `test_rig_visuals.gd`, `test_environment_config.gd`, the validation suite.
- **The visuals**: `rig_visuals.gd` draws its own twist (8 to 16 deg at the head); it could draw the strips' (a visuals task, optional).
- **The wind shadow** (`wind_shadow_default.tres`, PH15): its numbers rest on the sail's drag (about 86 N on the 18 kt beam reach). A changed drag changes the argument, not the numbers: note it.
- **The gear**: all 38 sail configs get strips from their sizes (3.9).
- **LAN multiplayer** (`mp/lan`, not merged): if it ever needs the same numbers on two PCs, the fixed iteration count (section 6) is what makes that possible.
- **The telemetry's readers** (`tools/*.py` reading `alpha_deg`, `sail_lift_n`, ...): the meanings stay (3.8).

---

## 9. What will bite

1. **The deck counted twice**: the drag's aspect ratio already carries `end_plate_factor` 1.4. With the mirror, that factor goes (for the strip path).
2. **The twist counted twice**: `twist_factor`, `twist_peak_share`, `twist_stall_shift_deg`, `twist_ce_drop` are fits to what the strips should do by themselves. With the switch on they are off.
3. **Three angle definitions** (3.3).
4. **Hou's parts are over the whole sail's area**, not their own, whatever the caption says (the six add up to the whole: DATA.md).
5. **The rigid model's built-in washout**: do not add twist to it.
6. **The bench's boom angle** (15 degrees, from a sketch) moves the force's height through the square boom: the drop is 0.77 m x sin(rake) x cos(rake) x cos(boom). At 45 degrees the gap would read 0.25 m, at 78 degrees 0.13.
7. **Zr is a moment over a force with no vertical channel**: a vertical force biases it slightly. Compare like with like (the bench computes Zr the same way).
8. **The tunnel's ceiling 0.8 m over the head** and its wall 2 m off the suction side: the Zhang cases need them as images, or the fit takes their effect for the sail's.
9. **Blockage at large angles**: corrected in Mok, not in Zhang, absent in Hou's open air.
10. **The CFD is 13 to 17 % under the measurement** below the stall: Hou's curves are shapes and trends, not absolute numbers.
11. **The PH15 GPU tunnel is not a reference** for the sail's forces.
12. **A Python model that drifts from the GDScript one**: the bench always runs the game's own code; the Python model is for design and the parity test.
13. **Determinism**: a fixed iteration count; no "until converged" loops; no random numbers.
14. **Threads**: nothing read from the config inside `compute()`.
15. **Fitting the game's feel by the papers' numbers, or the papers by GPS**: neither. GPS tracks never set a number (the science plan's rule 6).

---

## 10. To start (copy this into the Fable session)

Fill in the brackets. One goal per session; the files hold the detail, so the prompt stays short.

> Read `Documentation/reports/sail_strips/PLAN.md` first, then BASELINE.md, DATA.md and RESEARCH.md in that folder, and story E01.S24 in `Documentation/backlog/epics/E01-physics.md`.
>
> The goal: the sail rebuilt as strips whose twist comes from the forces, behind a switch that is off by default, as the plan describes. Quality of the work comes before speed: take the time it needs, follow the plan's "Quality before speed" rules, and never skip a check to save time or tokens.
>
> My answers to the plan's questions: Q1 [fix the force's height now / only in the rebuild]. Q2 [the CPU budget]. Q3 [the outhaul as a setting: yes / later]. Q4 [filming: when]. Q5 [this PC / Michiel's]. Physics changes no longer need Michiel's approval; I decide at the stops.
>
> Work through section 7 from where its log stops. Use your own judgment: if the plan's route or one of its numbers is wrong, tell me why and take the better way. Prove every change with the bench, the scorecard and the game's checks, and show me the numbers before and after. A change counts only when a target in section 5 passes and nothing else got worse beyond run-to-run spread. Never set a number from GPS or to make a test green.
>
> Stop at F1, F2 and F3, and whenever a decision is mine. Explain it in plain language, give me the options and say which one you recommend and how sure you are.
>
> Work on the branch `physics/sail-strips` (make it from `docs/science-shelf`, as S0 says), commit as you go and add a line to the plan's log after each step. No push or merge, no agents, no installs without asking. I have about [amount] of Fable usage for this; if it runs short, stop building and document properly.

**Answering a stop:** short numbered decisions ("1 yes, 2 option B, 3 later"). If unsure, ask the session what each option changes when sailing.

**Max's feel reports** (the one input nothing else can give): one situation per point, with the wind strength and the gear (board, sail, fin), the water (flat, chop, swell) and the course, what was done (sheet, rake, stance), what the game did and what a real board does, how sure, and a video or GPS file if there is one. "In 22 kt on the 7.8 the board does X, a real board does Y" leads to a fix; "it feels off in strong wind" does not.

**Settings:** Fable as the model; a high effort level by default, the top one for the hardest steps (the fit backwards in S1, the twist's fit in S2). A fresh session per big step is fine: this plan's log carries the state.

## 11. Log

- **9 December 2026, the forework** (Max: "check the physics now against the plan and do more forework to make the fable work more easy. and make the plan way more detailed. check the research deeper"): this folder. 23 charts digitized exactly (vector and picture), the evidence tables, the default sail's strips, a quick lifting line, the sail bench in `Game/dev/` and its scorecard, the baseline (the code's contract, the cost: 15 microseconds a call), the deeper research with five corrections to the first look, this plan. Findings: the tunnel's twist law (0.097 x alpha x U - 2), the twist is the leech not the mast, three set-ups that differ by 10 to 26 % from their surroundings alone, each height's own stall, rake as sweep, the force 0.3 m low since 30 October (Q1). Nothing in `Game/sim/` changed; nothing committed. Next: Max's answers to Q1 to Q5 and his go for S0.
- **9 December 2026, later** (Max: "michiel does not need approval anymore from now on. the key not is quality of work not speed"): Michiel's approval taken out of the plan (Max decides at the stops; the session reviews its own work, section 0); "Quality before speed" added to section 0; the start prompt rewritten (section 10) with the quality rule, how to answer a stop, Max's feel reports and the settings. The same rule changed in `CLAUDE.md` (the physics track) and the science plan.
- **9 December 2026, the push** (Max: "i dont know" on Q1, then "commit and push todays work"): Q1 stays open; until Max decides, the plan's recommendation holds (b: the strips set the force's height; today's sail untouched). The repository turned out to be public, so the five subscription papers stay out of git (`Documentation/Science/.gitignore`); everything else of the day is on the branch `docs/science-shelf`.
