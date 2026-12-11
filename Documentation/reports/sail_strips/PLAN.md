# The sail rebuild: strips up the luff whose twist comes from the forces (story E01.S24, for a Fable session)

**The ask** (Max, 9 December 2026): "can we add the same twist as real life in game?", then "is it reachable to make the forces of the wind and movement, become the twist or does that take to much cpu", then "whe are going to set fable on this problem. so it can be really complex work", and "check the physics now against the plan and do more forework to make the fable work more easy. and make the plan way more detailed. check the research deeper".

**Status (9 December 2026, evening):** the forework is done (section 1). Nothing is built in `Game/sim/`; nothing is committed. The next step is S0 (section 7), on Max's go. **11 December 2026:** a second round of forework (section 1b): Michiel's newer physics branch checked (the sail is the same there; the rider now balances the sail's pull, a new reader of its force), the harness line measured on both, the sail's lift lagging fast motions (a second lag, with a strip-by-strip method on the shelf), and the papers to get. The same day Max answered Q1 to Q6 (section 2): the plan is ready for S0 once he has Fable access.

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

## 1b. The forework of 11 December 2026

Max: "can you do more forework to make the fable work better?" Five things, each checked, nothing in `Game/sim/` changed.

**1. The base branch (S0's check, done ahead).** This plan was written on `physics/tail-fix` d8233f6 (4 December), taken then as the newest physics. It is not: Michiel's `physics/tail-fix-swell` (98acada, 6 December) holds all of it, plus the Sotavento sea, the broadcast, and two steps of the tail fix: "the rider's balance is real" (0e4a6d9, spec 17.18, on by default) and two launch rules (98acada, spec 17.19, both off). `physics/tail-fix` itself has not moved. Checked with `git diff d8233f6 origin/physics/tail-fix-swell`: `sail_model.gd`, `sail_config.gd`, every `Game/config/sail*.tres`, `wind_field.gd` and `Game/dev/sail_bench.gd` are the same to the byte, so BASELINE.md's bench, its cost and the scorecard hold on both. A test merge of `docs/science-shelf` into `physics/tail-fix-swell` (in a scratch worktree, then aborted): three conflicts, all in documents (`CLAUDE.md`, `Documentation/PROGRESS_LOG.md`, and the dashboard, which `python -I tools/backlog.py --html` rewrites anyway). **Recommendation (Q6):** make `physics/sail-strips` from `physics/tail-fix-swell` with `docs/science-shelf` merged in, so the game's measurements (S5, F3) are made on the physics the rider's balance is in.

**2. The rider's balance: a new reader of the sail's force.** Since 0e4a6d9 the steady part of the hands' pull that the weight and the feet cannot balance tips the body toward the sail (`SailorConfig.pull_tips_the_body`; on that branch `windsurfer_sim.gd:2179` and the function at `:2292`), and whoever sheets (the auto-sheet, the pad's RT, the keys' W) holds the sail no further in than the body balances. So the sail's force and its height now set how far in the sail can be held, not only the heel and the pitch: the 0.3 m of Q1, and the height the strips make for themselves, reach the sheet and so the drive. Its commit: on video 07's statics the game's harness line went from 1169 to 790 N. The lines this plan names are elsewhere on that branch: `sail.compute()` at `windsurfer_sim.gd:649`, `_apply_rig_forces()` at `:2056`, the autopilot's calls at `autopilot.gd:481-664` (the same four functions as in 3.8).

**3. The harness line, on both branches** (`tools/reach_check.sh --winds=14,18,25 --twas=100`, steady wind, flat water, beam reach; mean over the last 15 s; every case sailed without a fall):

| Gear | Wind | d8233f6: harness (N), speed (kn) | tail-fix-swell: harness (N), speed (kn) |
|---|---|---|---|
| default (8.0 m², 85 kg) | 14 kt | 701, 27.3 | 644, 26.7 |
| default | 18 kt | 697, 30.5 | 652, 29.9 |
| default | 25 kt | 688, 34.2 | 654, 33.7 |
| 6.5 m² (the fields of `sail_6_5.tres` that differ), 82 kg | 14 kt | 616, 28.1 | 616, 28.1 |
| the same | 18 kt | 694, 33.5 | 660, 32.9 |

The 9 December runs (the science plan's Phase 2: 699, 694, 682; 614, 686) agree within 1 %. On a steady reach the rider's balance lowers the line by 0 to 8 %; on the 6.5 m² at 14 kt, the case Walls and Gale measured (415 N, one 82 kg sailor, about 14 kn), it changes nothing: the game stays about 1.5 times higher. So the harness gap is not the rider's balance; the leads stay those of the science plan's Phase 2 (the board's speed, 28 kn here against the paper's 18 to 20, and the sail's side force against its drive), and the strips' force (size, direction, height) is part of the answer. The strip sail's E3 should print this table again.

**4. The lift lags fast motions: a second lag, not the twist's.** The game's sail, like this plan's strips, is quasi-steady: each substep's force comes from that substep's wind alone. A wing whose angle of attack changes fast builds its lift only over a few chord lengths of travel (Wagner; Theodorsen for an oscillation). How fast is measured by the reduced frequency k = π f c / U (f the motion's frequency, c the chord, U the apparent wind). On the default sail (chord about 2 m at the boom), pumping at 1 Hz gives k = 0.42 at 15 m/s and 0.79 at 8 m/s (1.05 at 6 m/s, getting going); the board pitching in chop at 1 to 2 Hz gives as much or more; a strip near the head (chord about 1 m) half that. In two-dimensional theory (Theodorsen 1935; computed here with scipy) the oscillating part of the lift then reaches only 0.65 (k 0.4), 0.60 (k 0.6), 0.57 (k 0.8) and 0.55 (k 1.0) of the quasi-steady amplitude, 11 to 15 degrees late; a low aspect ratio softens this, a 3D sail less than a 2D plate (theory, rung 4). For yacht sails k is often above 1 (Gerhardt et al. 2011, quoted by Persson). **The method is on the shelf:** Persson, Larsson and Finnsgård 2024 (*Ocean Engineering* 299, open, `Documentation/Science/Persson2024_unsteady_sail_indicial_OE299.pdf`) build an unsteady sail model by the indicial response method, **strip by strip** up a 3D sail plan, and check it against URANS CFD: against the quasi-steady model it gets the thrust and side force amplitudes much better, while the drag stays better quasi-steady; its error grows with k and with the wind's own swing. It is the aerodynamics' lag, over about a second at most; the twist's lag (3.6, tau 0.1 to 0.3 s, guessed) is the cloth's. **For F1:** whether each strip gets the lift's lag too (two state numbers per strip, Jones' two-term fit of the Wagner function: cheap, and stable at any step if integrated exactly); the check is Mok et al. 2026 (the rigid sail pumped about its foot in the tunnel, on the shelf) and Persson's own 2D cases. It matters for pumping (PH39) and the rig's motion in chop, not for a steady reach. Without it the strips will over-state the force of fast rig motions.

**5. The papers.** The "lifting line for upwind sails with twist and a sheared wind" that section 3 of RESEARCH.md wanted is Jackson, P. S. (1996), *Modelling the aerodynamics of upwind sails*, J. Wind Eng. Ind. Aerodyn. 63, 17 to 34 ([doi](https://doi.org/10.1016/S0167-6105(96)00066-9)): paywalled, Elsevier. With Phillips 2004 (*J. Aircraft* 41(1), [doi](https://doi.org/10.2514/1.262), AIAA) and Gerhardt, Flay and Richards 2011 (*J. Fluid Mech.* 668, unsteady thin-airfoil theory for two interacting sails, [doi](https://doi.org/10.1017/S0022112010004842), Cambridge), these are the three to get through a university login, in that order (the science plan's section 5 has the list). Read and set aside: Maciel et al. 2021 (on the shelf) reconstructs dinghy and yacht sails from one camera, a method with no windsurf data. A new search for a windsurf sail's twist measured on the water, or in a tunnel above 8 m/s, found nothing but Zhang's tunnel: the gap of RESEARCH.md section 4 stands, and filming Max's sail (Q4, E01.S24 T7) is still the only way. Found and not fetched (the server refused the script): Tomlinson, Turnock and Prince (Southampton), a lifting line in Python for wingsail design ([eprints 469573](https://eprints.soton.ac.uk/469573/)), a template if S1 wants one.

---

## 2. Decisions for Max (ask at F1 at the latest; Q1 now)

- **Q1. The force's height today.** The force's point already moves every step (with the angle of attack, the wind's pressure, the rake, the lean and the boom's angle), but it moves from one fixed base per sail (`ce_height_fraction`, 0.41 of the luff for the slalom sails, 0.42 for the freerace ones), and that base sits too low: in the tunnel's own conditions the game's point is about 0.3 m (15 %) below the measured one at every angle and wind, since the boom was made square to the mast (30 October) after the 0.41 was matched (29 October). The strips have no base: their height comes from where they carry the load (Max, 9 December 2026: "its simulated and different all the time right?", which is what the rebuild makes true). Options: (a) match it again now, on its own (one number, `ce_height_fraction` about 0.46, an estimate; it changes the heel and pitch the sailor holds and so the tail fix's balance), or (b) leave today's sail as it is and let the strips set the height themselves (they make it from their loading). Recommendation: (b) for the rebuild; (a) only if Max wants the game's sail right before the rebuild lands, measured on its own (section 0, one change per measurement). **Max, 11 December 2026: (b).** Today's sail stays as it is; the strips set the force's height themselves.
- **Q2. CPU.** May the sail cost up to four times today's (about 60 microseconds a call, about 8 % more of every board's step)? If not, the per-tick tactic of section 6 is the plan. **Max, 11 December 2026: yes.** Up to four times today's cost per call (E1), still measured with the full fleet.
- **Q3. The outhaul as a setup choice** (on, eased): the tunnel measured both, and E01.S22 T7 asks for it. In the rebuild, or later? **Max, 11 December 2026: "first the trim but try it for tests".** So: the rebuild fits the outhaul-on trim first, to the end of A1 to A5. Then the eased trim is tried as a test: a second set of spring settings checked against the tunnel's eased points (Zhang Fig. 6 and Fig. 8, the eased curves), reported beside the outhaul-on fit. It is not yet a setup choice in the game.
- **Q4. Filming Max's HGO 8.0 with markers on the water** (E01.S24 T7; the method of Maciel et al. 2021): the only way to check the twist above 8 m/s and its lag. When? **Max, 11 December 2026: "i cant".** So there will be no film of the team's own: above the tunnel's 8 m/s the twist rests on the tunnel's law carried beyond it and on video 07 alone (A5, held out), and every number there is reported as an extrapolation with its doubt. The only other source: more public clips filmed from straight ahead (a drone or a boat in front), with the wind and the sail's size known; `tools/video/sail_flex.py` reads the twist from such a clip as it did from video 07 (of the eight videos in `Documentation/reports/video/INDEX.md` only 07 is filmed from ahead). If Max finds some, they go in as held-out checks, never as fitted points.
- **Q5. Whose session and which PC.** This folder, the data and the open papers are on the branch `docs/science-shelf` (pushed 9 December 2026). The repository is public, so the five subscription papers are not in git (`Documentation/Science/.gitignore`): on another PC they must be copied in by hand from Max. Everything but re-digitizing works without them (the charts are in `data/`). **Max, 11 December 2026: "im running".** Max runs the Fable session himself, on this PC, where the papers already are (once he has Fable access).
- **Q6. The base branch** (new, 11 December 2026; section 1b, point 1). Michiel's `physics/tail-fix-swell` (6 December) is newer than the `physics/tail-fix` this plan was written on and has the rider's balance in it. Options: (a) make `physics/sail-strips` from `physics/tail-fix-swell` with `docs/science-shelf` merged in (three conflicts, all in documents), or (b) from `docs/science-shelf` as written, on the older physics. Recommendation: (a); the sail is the same on both, and the game's checks then run on the newest physics. **Max, 11 December 2026: "lastest", that is (a).** S0 makes `physics/sail-strips` from the newest physics branch of that day (on 11 December `physics/tail-fix-swell`; check that nothing newer has appeared) and merges `docs/science-shelf` into it.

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
- **The eased sail** twists more and differently (about 10 degrees already at 12 degrees in 4 m/s): a second set of spring settings, tried as a test once the outhaul-on fit passes (Q3).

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
| The eased trim's spring | Zhang Fig. 6, green | fitted, as a test after the outhaul-on fit (Q3) |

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
- This plan, its data and the bench are on `docs/science-shelf` (from `physics/tail-fix` d8233f6). Michiel's newer `physics/tail-fix-swell` was found on 11 December (section 1b), and Max chose the latest physics (Q6): `git fetch`, find the newest physics branch (`git for-each-ref --sort=-committerdate refs/remotes`; on 11 December `physics/tail-fix-swell`), branch `physics/sail-strips` from it and merge `docs/science-shelf` into it (three document conflicts on 11 December: `CLAUDE.md`, the progress log, the dashboard; keep both sides' entries and regenerate the dashboard with `python -I tools/backlog.py --html`). If its physics moved after 11 December, run the bench and the harness table of section 1b again before anything else. On another PC, copy in the five subscription papers from Max (`Documentation/Science/.gitignore` lists them).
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
- Then the eased trim, as a test (Q3): its own spring settings against the tunnel's eased points, reported beside the outhaul-on fit; not a setting in the game yet.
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
- **The rider's balance** (`SailorConfig.pull_tips_the_body`, on `physics/tail-fix-swell`; section 1b, point 2): the body tips toward the sail when the steady pull is more than the weight and the feet balance, and the sheet is held no further in than that. The strips' force and its height therefore move how far in the sail is held. Measure it (the harness table of section 1b, the reach and push checks) with the switch off and on.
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
16. **Quasi-steady strips under fast motion** (section 1b, point 4): pumping and the rig's motion in chop run at a reduced frequency of 0.4 to 1, where 2D theory gives the oscillating lift only 55 to 65 % of the quasi-steady amplitude. Strips that take the rig's velocity per strip (3.2) without a lift lag will over-state those forces. Decide at F1; check against Mok et al. 2026.
17. **The older base**: the game's measurements made on `physics/tail-fix` miss the rider's balance (Q6).

---

## 10. To start (copy this into the Fable session)

Fill in the brackets. One goal per session; the files hold the detail, so the prompt stays short.

> Read `Documentation/reports/sail_strips/PLAN.md` first, then BASELINE.md, DATA.md and RESEARCH.md in that folder, and story E01.S24 in `Documentation/backlog/epics/E01-physics.md`.
>
> The goal: the sail rebuilt as strips whose twist comes from the forces, behind a switch that is off by default, as the plan describes. Quality of the work comes before speed: take the time it needs, follow the plan's "Quality before speed" rules, and never skip a check to save time or tokens.
>
> My answers to the plan's questions: Q1 only in the rebuild (b). Q2 yes, up to four times today's cost. Q3 first the outhaul-on trim; the eased trim tried as a test, not yet a setting. Q4 no film of my own sail is possible (video 07 is the only check above 8 m/s; [any new clips filmed from ahead]). Q5 I run this session, on this PC. Q6 the latest physics branch, with docs/science-shelf merged in. Physics changes no longer need Michiel's approval; I decide at the stops.
>
> Work through section 7 from where its log stops. Use your own judgment: if the plan's route or one of its numbers is wrong, tell me why and take the better way. Prove every change with the bench, the scorecard and the game's checks, and show me the numbers before and after. A change counts only when a target in section 5 passes and nothing else got worse beyond run-to-run spread. Never set a number from GPS or to make a test green.
>
> Stop at F1, F2 and F3, and whenever a decision is mine. Explain it in plain language, give me the options and say which one you recommend and how sure you are.
>
> Work on the branch `physics/sail-strips` (make it from the latest physics branch with `docs/science-shelf` merged in, as S0 says), commit as you go and add a line to the plan's log after each step. No push or merge, no agents, no installs without asking. I have about [amount] of Fable usage for this; if it runs short, stop building and document properly.

**Answering a stop:** short numbered decisions ("1 yes, 2 option B, 3 later"). If unsure, ask the session what each option changes when sailing.

**Max's feel reports** (the one input nothing else can give): one situation per point, with the wind strength and the gear (board, sail, fin), the water (flat, chop, swell) and the course, what was done (sheet, rake, stance), what the game did and what a real board does, how sure, and a video or GPS file if there is one. "In 22 kt on the 7.8 the board does X, a real board does Y" leads to a fix; "it feels off in strong wind" does not.

**Settings:** Fable as the model; a high effort level by default, the top one for the hardest steps (the fit backwards in S1, the twist's fit in S2). A fresh session per big step is fine: this plan's log carries the state.

## 11. Log

- **9 December 2026, the forework** (Max: "check the physics now against the plan and do more forework to make the fable work more easy. and make the plan way more detailed. check the research deeper"): this folder. 23 charts digitized exactly (vector and picture), the evidence tables, the default sail's strips, a quick lifting line, the sail bench in `Game/dev/` and its scorecard, the baseline (the code's contract, the cost: 15 microseconds a call), the deeper research with five corrections to the first look, this plan. Findings: the tunnel's twist law (0.097 x alpha x U - 2), the twist is the leech not the mast, three set-ups that differ by 10 to 26 % from their surroundings alone, each height's own stall, rake as sweep, the force 0.3 m low since 30 October (Q1). Nothing in `Game/sim/` changed; nothing committed. Next: Max's answers to Q1 to Q5 and his go for S0.
- **9 December 2026, later** (Max: "michiel does not need approval anymore from now on. the key not is quality of work not speed"): Michiel's approval taken out of the plan (Max decides at the stops; the session reviews its own work, section 0); "Quality before speed" added to section 0; the start prompt rewritten (section 10) with the quality rule, how to answer a stop, Max's feel reports and the settings. The same rule changed in `CLAUDE.md` (the physics track) and the science plan.
- **9 December 2026, the push** (Max: "i dont know" on Q1, then "commit and push todays work"): Q1 stays open; until Max decides, the plan's recommendation holds (b: the strips set the force's height; today's sail untouched). The repository turned out to be public, so the five subscription papers stay out of git (`Documentation/Science/.gitignore`); everything else of the day is on the branch `docs/science-shelf`.
- **11 December 2026, more forework** (Max: "can you do more forework to make the fable work better?"; he has no Fable access yet): section 1b. Michiel's `physics/tail-fix-swell` (6 December) is the newest physics, not `physics/tail-fix`; the sail, its configs, the wind and the bench are identical there, so BASELINE.md holds; a test merge with this branch gives three document conflicts; Q6 asks which base. The rider's balance (0e4a6d9) is a new reader of the sail's force: the sheet is held only as far in as the body balances. The harness line on both branches: 0 to 8 % lower on the newer one, the 6.5 m² at 14 kt unchanged at 616 N against Walls and Gale's 415. The lift's own lag under fast motion (reduced frequency 0.4 to 1 for pumping and chop; 2D theory 55 to 65 % of the quasi-steady amplitude), with Persson et al. 2024's strip-by-strip method put on the shelf (open access); a decision for F1. Jackson 1996 identified as the sail lifting line to get, with Phillips 2004 and Gerhardt et al. 2011 (a university login). Maciel 2021 read: no windsurf data. No new measurement of twist above 8 m/s exists. Nothing in `Game/sim/` changed; nothing committed. The scratch worktree used for the test merge and the harness runs was removed afterwards.
- **11 December 2026, Max's answers** ("1, b / 2, yes / 3, first the trim but try it for tests"): Q1 (b), today's sail untouched and the strips set the force's height; Q2 yes, up to four times today's cost; Q3 the outhaul-on trim first, then the eased trim tried as a test against the tunnel's eased points, not a setting yet. Written into section 2, 3.6, section 4, S2 and the start prompt. Then ("4. i cant / 5, im runing / 6, lastest / 7 yes for sure"): Q4 no film is possible, so video 07 stays the only check above the tunnel and every number there is an extrapolation (public clips filmed from ahead are the only other source); Q5 Max runs the session himself on this PC; Q6 the latest physics (S0 rewritten); and commit and push this work (done the same day on `docs/science-shelf`). Every question of section 2 is now answered.
- **11 December 2026, the Fable session, S0** (Max's start prompt, section 10; no usage amount given): the branch `physics/sail-strips` in its own worktree `C:\source\WindsurfingMMZB-sail-strips`, from `origin/physics/tail-fix-swell` (98acada) with `origin/docs/science-shelf` (bef7a18) merged in (4d7d7aa; three document conflicts, nothing in `Game/sim/` or `Game/config/` differs from the physics branch). The main checkout was left alone (another session's uncommitted work is in it). Baseline on this PC: the sail bench's 207 cases saved as `.sim_output/sail_bench/before.csv`; `compute()` 9.5 microseconds in even wind, 10.8 in gusty wind (BASELINE.md had 11.7 and 14.8); the scorecard's lift RMS 0.031 over 15 points; unit tests 1359 of 1360, the red one before any change being `test_feet_press.gd` (`test_left_in_the_middle_the_board_sails_exactly_as_before`, 54 asserts; it comes with the physics branch). Spec 2.17 read. Not done: fetching Jackson 1996 (needs a university login).
- **11 December 2026, S1, the rigid core** (`model/`, Python, committed 20fc6df and after; nothing in `Game/` changed). **The solver** (`lifting_line.py`): each strip a small horseshoe vortex with its bound piece parallel to the mast at the strip's own quarter chord, judged at three quarters of the chord; the trailing legs run along the sail to one line behind the leech and then downwind (level legs on a raked sail pass next to the neighbours' judging points and wreck the downwash); induced drag from the far wake; the deck and the tunnel's walls as mirror images; solved by Newton's method (plain repetition blows up: strips narrower than their chord answer themselves ten times over). `check_solver.py`, seven checks, all pass: flat rectangular wings of aspect ratio 1, 2, 4, 6 give 1.45, 2.45, 3.60, 4.21 per radian against the textbooks' 1.46, 2.47, 3.61, 4.2; induced drag within 3 % of CL^2/(pi AR); the cosine of the sweep to 0.0002; a floor equals half a doubled wing (4.405 against 4.397); the tunnel's images settle. Few strips read high: 8 strips +8 %, 12 +5 %, 24 +2 % against 96, absorbed when the fit uses the game's count. **The tunnel model's geometry** (`outline.py`, `sections.py`): Mok's rig-back is the angle of the line from the mast base to the head; the bent mast's lower part stands 9.1 degrees more upright than that line; the traced 8.0 scaled to the model's 0.56 m2 gives base to head 1.36 m (paper 1.38) and the largest chord 0.569 m (0.57): the same shape. The traced outline's aspect ratio is 3.07 (area 8.53 m2 on a 5.12 m luff), the config says 3.41 (8.0 m2, 5.22 m): for F1. Hou's six parts are level slices of the raked sail, not slices square to the mast; a strip's force is shared over them by where the pull sits on the chord (attached: fading from the mast to the leech; stalled: even). Hou's six part drags add up to 0.026 to 0.034 less than his whole-sail drag at every angle while the lifts add up: a fixed drag that is not the sail's (most likely the support), so the sail's own drag is that much lower than Fig. 9b. **The section curves** (`sections.py`, the fit backwards): per height a line of slope 2 pi from a zero-lift angle, blended into a stalled plate's force by a stall angle and a width (19 fitted numbers: six of each and the plate's level; then eight for the drag by linear least squares). What did not work, and why: reading each part's curve off point by point (while a height is attached its load barely depends on its own curve, and near the stall the strip model has several answers); a free slope per height or for the whole sail (runs to 1.15 to 1.6 x 2 pi, trading slope against stall; B4 gets worse). What was needed: the stall state spread over half a chord up and down the luff (single strips flipped to stalled between attached neighbours); stalled flow by the plate's true angle and the whole wind, not the cosine rule (Mok Fig. 10a: the same lift at every rig-back from 33 to 73 degrees); neighbouring heights held to stall alike (strength 0.4, chosen with B2 in view: said so here); and **a term the plan did not have: rake and twist together**. With the rig raked back the wind runs partly up the luff and meets a surface that falls away to leeward higher up; the angle lost is tan(rake) x the zero-lift angle's rise per metre of luff x 3/4 chord. No number is fitted for it, and it gives the measured shift of the whole sail's zero-lift angle with rig-back: +0.47 and +0.54 degrees per 10 degrees against Mok's +0.51 and +0.54. In the game the same term must use the real twist (S2). **The fitted numbers, 12 strips, foot to head**: zero-lift -0.5, -12.8, -4.8, -1.1, +1.6, +5.2 degrees (deep belly at the boom, flat open head); stall 18.9, 18.2, 16.9, 16.1, 15.6, 14.7 degrees; width 2.9, 4.7, 4.3, 2.6, 2.2, 1.9; the stalled plate's level 1.46 for the lift and 1.39 for the drag, fitted apart (an independent sign that the plate form is right); profile drag 0.28 at the foot, 0 in the middle, 0.06 at the head, plus 0.059 x (attached lift)^2. **The rigid checks** (`check_rigid.py`; fit's rms miss of a part's lift 0.0085 / 0.0080 / 0.0089 / 0.0091 at 8 / 10 / 12 / 24 strips): B1 worst miss from 3 to 15 degrees 0.027 / 0.037 / 0.039 / 0.051 (0.05 allowed), peak 1.13 at 24 degrees (1.17 +- 0.06 at 23 +- 3): pass, at 24 strips over by 0.001. B2 the parts' peak angles 29, 25, 21, 18, 17 against 26, 24, 20, 18, 15, head first: pass at every count. B3 the walls, predicted: 1.095, 1.092, 1.087, 1.076 at 6 to 15 degrees (1.10 +- 0.03; the paper's own CFD 1.109 to 1.096): pass. B4 rig-back, predicted: the rolling moment's first peak -20.3 % (12 strips; -24.7 to -20.7 at 8 and 10, -22.4 at 24) against -22.9 measured: pass; lift at 26.5 over 16.5 at 6 / 10 / 15 degrees 0.879 / 0.899 / 0.915 with 12 strips against 0.829 / 0.864 / 0.905: the first two outside +- 0.03 (0.03 in lift coefficient); with 24 strips 0.848 / 0.876 / 0.897: pass; **the 24-strip fit's numbers used on 12 strips: 0.851 / 0.879 / 0.900, pass**, B1 then 0.061. The difference is the foot's zero-lift angle (24 strips: -7.0, -9.7; 12 strips: -0.5, -12.8), which the coarse fit cannot tell well. B5 the total force from 25 to 45 degrees within 6.4 % at every count (10 % allowed). The model's lift slope is about 10 % below Hou's CFD at every rake (+0.04 at 3 degrees, -0.03 at 15), and the CFD's is 9 % below Mok's measurement. For the game (S3): plain repetition is not an option; a stored inverse of the downwash table as the solver's first guess, or the stall state as a slowly following state (Persson's lag) which leaves a nearly linear problem. Tried and left off: a smoothness rule on the zero-lift angles (B4 0.872 at 6 degrees, B2 then 1 degree out). **At STOP F1**; nothing in `Game/` changed.
- **11 December 2026, Max at F1** ("1. 12 own fit is ok right? / 2. your decision / 3 yes try / 4 okay try / s2 then?"): the 12-strip fit carried, with the 24-strip numbers printed beside it in S2 (below: they do better again); the traced shape scaled to 8.0 m2; the stall state's short lag to be tried in S3; the bent luff as traced, the deck as a partial mirror fitted in S2, the drag as fitted.
- **11 December 2026, S2, the twist, first round** (`model/twist.py`; nothing in `Game/` changed). **The set-up**: the traced 8.0 at 8.0 m2 (luff 4.96 m along the base-to-head line, mast foot 0.17 m below the tack) in Zhang's tunnel: floor 0.45 m under the board's top (not given in the paper; read off its Fig. 1), ceiling 6 m above the floor, the suction side's wall 2 m off, the other 4 m, the board as a mirror of strength g. Zhang's rig-back 18 degrees is the base-to-head line, as Mok's: at 27 degrees (if 18 were the lower mast) the clew would be under the board. A bug found and fixed on the way: with a deck right under a raked foot, the lowest strips' trailing legs ran down through the deck and crossed their own mirror image (lift went negative); they now turn downwind 2 cm above it (`make_sail(leg_floor=)`); the solver's checks and B1 to B5 are unchanged. **The tunnel's walls are worth a lot**: the rigid sail at 12.4 degrees lifts 0.80 in the open and 0.98 in Zhang's tunnel (x 1.22), so today's game sail, fitted to the tunnel's lift as if it were open sea, is that much too strong in light wind. **The twist model**: every strip above a starting height opens by top x ((eta - start) / (0.97 - start))^power; `top` sits where a hardening spring, stiffness x top x (top / 5 deg)^(hardening - 1), balances the wind's opening moment (sum of shape x force square to the strip x its arm: a third of the chord attached, half stalled); the twist reported as the tunnel's is top - 2 degrees (the rigged head's droop, which the rigid shape captured in still air already holds). The plan's first spring form, stiffness x (1 + top / stiffening), cannot harden enough and was replaced. Fitted to the outhaul-on points at 4 and 8 m/s (lift and Zr from 5 to 17 degrees, the twist everywhere; each miss over its pass mark); 6 m/s held out. **Results, 12 strips with the 24-strip fit's section numbers** (`twist_model_numbers24.json`): deck seal 0 (0.5 fits worse: 1.51 against 1.11), stiffness 139 N m per radian at 5 degrees, hardening 1.43, power 0.44, start 0.39 of the luff. A1 lift RMS 0.059 (0.04 allowed): fail, from two points at 4 m/s (12.4 degrees -0.078, 16.7 degrees +0.143: the real sail levels off there, 0.96 then 0.98, and the CFD-based curves stall later; at 8 m/s every point is within 0.023). A2 lift at 6 m/s, held out: RMS 0.025 (0.05): pass. A3 twist: worst 1.53 degrees fitted, 1.03 held out (1 allowed): fail; the model has too much twist at 1 to 5 degrees and too little at 16 (4 m/s: 3.85 against 5.10). A4 the force's height: worst 0.071 m (0.08): pass, at every wind. **With the 12-strip fit's own numbers** (`twist_model.json`): stiffness 111, hardening 1.44, power 0.40, start 0.46; A1 0.059, A2 0.028, A3 1.25 / 0.96, A4 0.111 (fail). The foot's numbers again: second check (after B4) where the 24-strip numbers do better. **A5, video 07, held out**: the head against the boom 13.9 degrees at 131 Pa and 15 degrees (seen: 16 to 26): 2 degrees under the band. **D1, the game's winds, in the open** (`twist.py winds`, beside today's bench): smooth and monotone in pressure and angle; at 88 / 157 / 245 Pa and 15 degrees the lift is 0.61 / 0.54 / 0.49 (today 0.71 / 0.52 / 0.40), the top's twist 13.7 / 16.4 / 18.3 degrees, the force's height 1.78 / 1.61 / 1.47 m (today 1.54 / 1.44 / 1.38); at 4 m/s the strips lift 14 to 20 % less than today (the walls). The strip sail does not stall up to 24 degrees in any wind in the open (the twist unloads the head, which stalls first): to look at hard. Not done yet: the eased trim's test, the lag (a setting for S3). Tried and kept: a fitted starting height for the twist (A4 0.085 -> 0.071, A3 1.85 -> 1.53).

