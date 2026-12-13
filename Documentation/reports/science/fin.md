# The fin: the papers against the game (science plan, Phase 5)

State of 12 December 2026, branch `physics/hull-science`, written by Fable on Max's desktop PC. Progress and what waits for a decision: [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md).

What this is: the plan asked for "mostly a check that nothing contradicts the sim's bending fin". The check was made against every open source on windsurf fins that could be read: one tank test of real fins under a real board's tail (the thesis and its paper), two CFD studies of the very fin the game's bend is calibrated on, one wind-tunnel flow study, and one thesis that collects the numbers of older tests. **Nothing the game plays has changed, and no code was built.** Two small tools print the comparison. One proposal comes out of it (section 9); it uses two settings the fin already has.

The spec's fin tables of 19 October 2026 (PHYSICS_SPEC, "What is written on flex, twist and lift" and the stall table after it) already took three things from these sources: the stall angles, the F-Hot fin's shape, and that the two CFD studies disagree on what the bend does to the lift. New here: the lift per degree, the drag, the loads on the game's own reaches, and how the audit's fin switch and the hull's mirror hang together.

**The short version**

1. **Nothing contradicts the game's fin where it matters for sailing.** On the game's nine standard reaches the fin makes 440 to 690 N of side force and 29 to 58 N of drag, which is 16 to 20 % of all the drag. The sources say 300 to 600 N, 20 to 50 N and "about one sixth" (section 3).
2. **The bend agrees too.** The same fin in a calibrated structure-and-flow calculation moves its tip 0.09 to 0.11 mm for every newton of side force; the game's beam gives 0.11 (section 7; checked before, on 5 November, now with the full table).
3. **The stall is where the sources put it.** The game's fin keeps its straight line to 8 degrees, peaks at 12 and has dropped by 16. The tank test found the peak at 12 to 13 degrees, a tuft study the first separation at about 10 degrees and a full stall by 16, a water-tunnel test of the F-Hot fin itself a stall from 8 degrees with the lift falling after 13.5 (section 6).
4. **One number is higher than every source: the lift per degree.** The game takes the hull as a perfect mirror for the fin, which gives 0.088 per degree. The one tank test of fins under a real board's tail measured 0.065 to 0.071 per degree at 2 m/s, 0.058 at 3.2 m/s and 0.050 at 4.1 m/s, where the same theory as the game's gives 0.090: 21 to 44 % less, and falling as the speed rises. CFD with a perfect mirror gives 11 % less than the theory. No source supports the full mirror (section 4).
5. **The game's "flat plate" drag at every slip angle is the wrong kind of drag, but the fin's drag is not too high with it.** At the same lift the game's fin has 16 to 42 % less drag than the tank's fin had (at 3 to 4 m/s, a Reynolds number about five times below sailing). The audit of 7 November built a switch that takes the plate drag away below the stall (`cd_plate_post_stall`, off). With that switch alone the fin's drag upwind falls by another 25 to 36 %, further from the measurement (section 5).
6. **The mirror and the plate drag cancel.** With the mirror taken away and the plate drag only past the stall, the fin's drag is made up the way the books say, and the game sails the same: all nine reaches within 0.2 kn of today, the fin's drag within 3 N on all of them, its share of the drag 16 to 20 % as today. Only the slip grows, by 0.2 to 0.9 degrees (section 5).
7. **So the proposal is a pair, F2:** `end_plate_factor` 2.0 to 1.0 together with `cd_plate_post_stall` on, never the switch alone. It is not urgent, because the game sails the same; it replaces two wrong parts that cancel by two right ones, and it moves the lift per degree toward what the tank measured: to 0.073, where the tank's values come to 0.049 to 0.069 for the game's fin (section 9).
8. **Whether a bending fin makes more or less side force is not known.** Two CFD studies of the same fin disagree: one finds 4 to 33 % more with the bend, the other up to 17 % less. Neither was checked against a measurement of the force. The game keeps the size of the force and tilts it 3.5 to 5.5 degrees toward the deck, which lies between the two (section 7).

The ladder of trust (the plan's rule): measured at full size, then a scaled model, then CFD that was checked, then theory, then an estimate. The tank test is full size but slow (so: trends and coefficients, at a Reynolds number about five times below a sailing fin's). The CFD studies were checked for the bend only, not for the force. GPS never sets a number.

---

## 1. The game's fin today

`FinConfig` (`Game/sim/config/fin_config.gd`) and `FinModel` (`Game/sim/fin_model.gd`); the spec's section 4.

| What | Value | Where it comes from |
|---|---|---|
| Size | 38 cm deep, 365 cm² (aspect ratio 3.96) | a slalom fin for the default board |
| The hull as a mirror | `end_plate_factor` 2.0: the fin counts as one half of a wing twice as long | an assumption; the spec's own note says "neither is measured" |
| Lift per degree | 2π·A/(A+2) with A the mirrored aspect ratio: **0.0875 per degree** | wing theory |
| Stall | straight to 8°, a slower rise to the peak (0.85) at 12°, down to 70 % of the peak at 16°, then toward a flat plate | section 4.4 of the spec |
| Drag | profile 0.008, plus the drag of making lift (lift² / (π·A·0.9)), plus a small term, plus **a flat plate's drag, 1.2·sin²(slip), at every slip** | the plate at every slip is the legacy; `cd_plate_post_stall` (off) keeps it for the stalled fin only |
| The bend | a beam whose stiffness follows the chord to the fourth power, calibrated on the flex test of the F-Hot 37 cm slalom fin (Nascimento 2017: 100 N at 80 % of the span moves that point 20 mm). The bent fin pushes square to itself, so part of its force points up | measured, on one fin |
| Air reaching the fin (`ventilates`), loads strip by strip (`strip_loads`) | built, off | spec 4, PH43 |

## 2. What was read

All of these are open. The copies are kept outside git (`.sim_output/science_pdfs/`), as with the other fetched papers.

| Source | What it is | How far it carries |
|---|---|---|
| Sutherland 1993, *Windsurfer Fin Hydrodynamics*, MSc thesis, Southampton (the spec's [S1]; from the author's own site; read: chapters 6 to 9, figures 8.9 to 8.14 by eye), and its summary, Sutherland and Wilson 1994 (WIT Press, read in full) | **A tank test.** Five F-Hot fins of the time (three slalom "blades" 26 to 30 cm, a speed fin 23 cm, a course fin 40 cm) bolted under the last 100 cm of a real board, held level and at a planing trim, towed at 2.2, 3.2 and 4.1 m/s, yaw up to 15 degrees. Every run was made twice, with the fin and with the fin box taped over, so the fin's own force is the difference. Lift and drag coefficients on the fins' measured areas; classical theory and a panel program beside them | The only measured forces on windsurf fins in water with the board's tail and the water surface there. But slow: 2 to 4 m/s, where a slalom board does 10 to 17; Reynolds number 1.4 to 2.5 x 10⁵ (my arithmetic, on a mean chord of 7 cm) against about 10⁶ when sailing. The author: the flow turned turbulent between 2 and 3 m/s; "it is thought that similar trends would appear at normal windsurfer operational speeds" |
| Cardoso de Brito 2021, MSc thesis, Instituto Superior Técnico (the spec's [F2]; read: the fin, the flow set-up, the results, Appendix B) | **CFD with the structure**, of the F-Hot 37 cm slalom fin (300 cm²), the fin of the game's flex test. Lift and tip movement at 10 to 35 kn and 2, 4 and 6 degrees, for the fin as built and for the fin bent by its own load | The structure was checked against the flex tests (two point loads). The flow was not checked against any measured force. The fin's root sits on the edge of the flow box, where the flow is held parallel: in effect a perfect mirror, no board, no water surface |
| Saldanha 2019, extended abstract of an MSc thesis, the same institute and fin (the spec's [F5]; its figure 9 read by eye) | The same kind of calculation two years earlier, 10 to 25 kn | As above. It disagrees with Brito on what the bend does to the lift |
| Santos 2018, MSc thesis, the same institute and fin (the spec's [F7]; read: chapters 6 to 8) | CFD of the section and one case of the whole fin at zero angle; and a short report of **a water-tunnel test of the same F-Hot fin** at Newcastle (Tansley 2018): stall from 8 degrees, the lift falling after 13.5, the tip's bend not dropping after the stall | No force numbers are given. Tansley's own report was searched for and not found online |
| Hansen 2011, student thesis, Curtin University (the spec's [F6]; read: the abstract, the tuft results, the conclusions) | **The flow on an RS:X 66 cm fin**, a half-size model in a wind tunnel with tufts; no forces. The section is 8.5 to 8.8 % thick, close to a NACA 65-009 | When the flow lets go, by angle. A course-racing fin, at a water speed of 1 to 1.9 m/s in the comparison |
| Fagg 1997, PhD thesis, Bournemouth (on the shelf; read: chapters 1 and 2) | A new fin of his own (variable camber); its first chapters collect what older tests found | Second-hand numbers (Broers, Chiu and others 1992; Sutherland and Wilson): loads, stall angles, speeds where cavitation starts |
| Begovic et al. 2026 (on the shelf, a foil paper) | An iQFOiL foil in a towing tank, no yaw | One principle only: a slender carbon foil bends enough above about 4 m/s to change its forces. No side force was tested |

**Found and not read:** Brandner and Walker 2004, a surfboard fin in a cavitation tunnel (15th Australasian Fluid Mechanics Conference): a fin on a wall at a high Reynolds number, which would test the mirror directly. Both servers that hold it refuse scripted downloads, so they were left alone; a person can download it in a browser ([the conference's copy](https://people.eng.unimelb.edu.au/imarusic/proceedings/15/AFMC00105.pdf)).

## 3. The loads, and the fin's share of the drag

The game's fin on the standard reach check (flat water, steady wind, means over the last 15 s; `tools/reach_check.sh --csv=1`, then [tools/fin_reach_table.py](tools/fin_reach_table.py)). The run repeats to the last digit, so there is no run-to-run spread.

| Wind, course | Speed (kn) | Slip (deg) | Side force (N) | Fin drag (N) | Fin's share of the drive | Tip bend (deg) | Force tilted (deg) |
|---|---|---|---|---|---|---|---|
| 12 kt, 60° | 13.3 | 5.7 | 440 | 29 | 20 % | 6.4 | 3.5 |
| 12 kt, 100° | 24.4 | 2.2 | 556 | 36 | 18 % | 8.1 | 4.5 |
| 12 kt, 135° | 10.8 | 0.9 | 43 | 5 | 6 % | 0.6 | 0.4 |
| 18 kt, 60° | 19.8 | 3.9 | 660 | 39 | 18 % | 9.6 | 5.3 |
| 18 kt, 100° | 29.9 | 1.5 | 581 | 45 | 17 % | 8.4 | 4.7 |
| 18 kt, 135° | 19.8 | 0.9 | 160 | 17 | 9 % | 2.3 | 1.3 |
| 24 kt, 60° | 21.2 | 3.5 | 684 | 40 | 16 % | 9.9 | 5.5 |
| 24 kt, 100° | 33.3 | 1.3 | 603 | 52 | 17 % | 8.7 | 4.9 |
| 24 kt, 135° | 35.9 | 1.0 | 546 | 58 | 17 % | 7.9 | 4.4 |

(On a steady reach the drive equals all the drag, so the share of the drive is the share of the total drag.)

What the sources say:

- Fagg (from the tests of Broers, Chiu and others): fin lift **300 to 600 N**, drag **20 to 50 N**, the fin's drag "approximately **one sixth** of the total drag" (17 %).
- Sutherland and Wilson (from two papers of the Royal Institution of Naval Architects): lift about 500 N (the scan prints "SOON"), drag about 30 N.

The game: 440 to 684 N on the seven reaches that load the fin, 29 to 58 N, 16 to 20 %. The two light broad reaches (12 and 18 kt at 135°) load the fin little, as they should: the sail pushes mostly forward there. **This agrees.** The game's top values are a little above the old ranges, at board speeds (30 to 36 kn) that those tests of the early 1990s did not reach.

## 4. The lift per degree

This is the one place where the sources and the game differ. All numbers: [data/fin/fin_against_sources.txt](data/fin/fin_against_sources.txt), printed by [tools/fin_against_sources.py](tools/fin_against_sources.py).

**The tank test** (Sutherland 1993, figure 8.13: the blade fin "Blade 1", 26.2 cm, at the three speeds; read by eye, and the thesis's own words):

| Speed | Lift coefficient at 2°, 4°, 6° | Per degree (a straight line up to 6°) |
|---|---|---|
| 2.2 m/s | 0.155, 0.285, 0.42 (then 0.53 at 8°, 0.62 at 10°, the peak 0.68 at 12°) | **0.071** (the thesis: "approximately 0.065" below the stall) |
| 3.2 m/s | 0.115, 0.23, 0.355 | **0.058** |
| 4.1 m/s | 0.095, 0.205 (0.25 at 5°) | **0.050** |
| The thesis's classical theory for this fin, with the mirror (the game's own kind of formula) | | 0.090 |
| The thesis's panel program, with the mirror | | 0.080 |

The thesis, section 8.3.3: "The value obtained through tank testing can be seen to be lower than both theoretical estimates ... This could be due to the fact that neither theoretical approach takes into account the boundary layer next to the board", and: "An increase in flow speed is seen to reduce the lift slope." The lower, longer speed fin gave 0.055 to 0.058 per degree at 2.2 m/s. The board alone made no side force (it was held level).

So under a real board's tail the blade made **21 to 44 % less lift per degree than the mirrored theory**, and less as the speed rose.

**The CFD of the F-Hot 37 cm fin** (aspect ratio 4.56), the fin as built, lift turned into a coefficient with the thesis's own density and area:

| | 2° | 4° | 6° |
|---|---|---|---|
| Brito 2021, 10 to 35 kn (tables B.1 to B.3) | 0.080 to 0.086 per degree | 0.076 to 0.080 | 0.076 to 0.079 |
| Saldanha 2019, 20 and 25 kn (figure 9, by eye) | 0.089 to 0.091 | 0.083 to 0.085 | 0.075 to 0.076 |
| The game's formula for this fin, with the mirror | 0.090 | 0.090 | 0.090 |
| Helmbold's formula (the textbook one for short wings), with the mirror / without | 0.088 / 0.072 | | |

Brito's mean over all 18 cases is **0.080 per degree: 11 % under the game's formula**, the same value as the 1993 panel program. Both CFD studies show the line bending a little already between 2 and 6 degrees, where the game's is straight to 8.

**How to weigh this.**

- The CFD and the panel program are the most favourable case there is: a perfect mirror with no board edge, no boundary layer under the board and no water surface. They still give 11 % less than the game's formula.
- The tank has the board, its boundary layer and the water surface, and gives 21 to 44 % less. Its weak point is the speed: 2 to 4 m/s. A low Reynolds number can cost a thin section some lift. But the measured loss grew as the speed and the Reynolds number rose, so it is not likely to go away at sailing speed.
- One thing would make the loss grow with speed (my reasoning; no source read here measures it): beside a narrow, planing tail the water surface is at the fin's root, and at speed a water surface does not act as a mirror; it lets the pressure go.

**So no source supports the full mirror, and the one measurement says the lift per degree is a fifth to two fifths lower.** Moved to the game's fin shape by the same ratios, the sources give 0.049 to 0.078 per degree where the game has 0.0875 (an estimate, as is every such move). Put as the game's setting: `end_plate_factor` 1.25 gives the CFD's value (0.078), 1.0 (no mirror) gives 0.073, and the tank's values at 3 and 4 m/s lie below what the setting can sensibly reach.

**What it would change in the game** (the nine reaches with the mirror at 2.0, 1.5, 1.25 and 1.0; [data/fin/reach_fin_seven_settings.txt](data/fin/reach_fin_seven_settings.txt)):

| Mirror | Speed against today | Slip against today | Fin's share of the drag |
|---|---|---|---|
| 2.0 (today) | | 0.9 to 5.7° | 16 to 20 % (6 and 9 % on the two light broad reaches, which the other rows leave out too) |
| 1.5 | 0 to -0.4 kn | +0.05 to +0.5° | 17 to 24 % |
| 1.25 | 0 to -0.4 kn | +0.1 to +0.9° | 17 to 26 % |
| 1.0 | 0 to -0.7 kn | +0.15 to +1.15° | 17 to 27 % |

The largest effects are in 12 kt of wind (upwind 13.3 to 12.6 kn with the slip from 5.7 to 6.9 degrees; the beam reach 24.4 to 23.8 kn). In 18 and 24 kt the reaches lose 0.1 to 0.3 kn. So this number is not what decides the game's speeds; it mostly decides how much the board crabs sideways upwind. (The thesis notes that a leeway of about 6 degrees on a beam reach "corresponds to sailing observations", on the boards of 1993; the game's beam reaches have 1.3 to 2.2 degrees, at much higher board speeds.)

## 5. The drag: the mirror and the plate drag cancel

**By angle.** The tank's drag coefficients for Blade 1 at its two faster speeds (figure 8.14, by eye; at 2.2 m/s the drag was two to three times higher, the flow not yet turbulent), beside the game's curve:

| Slip | Tank, 3.2 to 4.1 m/s | Game today (mirror 2.0, plate at every slip) | Mirror 2.0, plate only past the stall | Mirror 1.25, plate only past the stall | Mirror 1.0, plate only past the stall |
|---|---|---|---|---|---|
| 0° | 0.009 | 0.0080 | 0.0080 | 0.0080 | 0.0080 |
| 2° | 0.011 to 0.013 | 0.0115 | 0.0101 | 0.0104 | 0.0105 |
| 4° | 0.019 to 0.022 | 0.0207 | 0.0149 | 0.0162 | 0.0168 |
| 6° | 0.025 (one speed) | 0.0355 | 0.0224 | 0.0256 | 0.0268 |

At zero slip the game's profile drag (0.008) matches the tank (0.009). By angle, today's curve is right at 2 and 4 degrees and 40 % high at 6.

**At the same lift.** A fin in the game works at the side force the sail asks for, not at a given angle, and the tank's fin made less lift at each angle. So the fair comparison is the drag at the same lift coefficient (the tank's lift and drag at the same speed and angle):

| Tank: speed, angle | Lift coefficient | Tank drag | Tank lift over drag | Game today | Game, mirror 1.0 and plate only past the stall |
|---|---|---|---|---|---|
| 3.2 m/s, 4° | 0.230 | 0.022 | 10.5 | 0.0138 (16.7) | 0.0136 (16.9) |
| 3.2 m/s, 6° | 0.355 | 0.025 | 14.2 | 0.0211 (16.9) | 0.0207 (17.2) |
| 4.1 m/s, 4° | 0.205 | 0.019 | 10.8 | 0.0127 (16.1) | 0.0126 (16.3) |
| 4.1 m/s, 5° | 0.250 | 0.022 | 11.4 | 0.0148 (16.9) | 0.0146 (17.1) |

**At the same lift the game's fin has 16 to 42 % less drag than the tank's fin had** (over all seven points of the two speeds). Part of that is the Reynolds number: the tank's drag was still falling from 3.2 to 4.1 m/s, and a sailing fin runs about five times higher. How much is left at sailing speed is not known. What can be said: the game's fin is not draggier than the measured one, and the two columns of the game are the same within 2 %.

**The plate drag is the wrong kind.** A third of today's drag at 4 to 6 degrees is the flat-plate term, which belongs to a stalled fin (the audit of 7 November; Hoerner; Viterna and Corrigan 1982). The audit's switch takes it away below the stall. On the reaches (the same data file):

| Setting | Speed against today (kn) | Fin drag (N), the nine reaches | Fin's lift over drag upwind (60°) | Fin's share of the drag |
|---|---|---|---|---|
| Today | | 29, 36, 5, 39, 45, 17, 40, 52, 58 | 15 to 17 | 16 to 20 % |
| The switch alone | 0 to +0.9 | 19, 31, 5, 29, 42, 17, 30, 50, 58 | **23 to 24** | 12 to 17 % |
| The switch, mirror 1.25 | -0.1 to +0.3 | 24, 33, 5, 34, 43, 17, 36, 51, 57 | 18 to 19 | 14 to 18 % |
| **The switch, mirror 1.0** | **-0.2 to +0.2** | 27, 35, 5, 38, 45, 17, 39, 52, 57 | **16 to 17** | **16 to 20 %** |

**The switch with the mirror at 1.0 gives the game's sailing of today almost to the digit**, with a fin whose drag is made up of the right parts and whose lift per degree has no mirror in it. The switch alone gives a fin with a lift over drag of 23 to 24 upwind, where the tank measured 8 to 14 and the game has 15 to 17, and makes the reaches up to 0.9 kn faster (0.5 to 0.6 kn upwind in 12 and 18 kt, 0.9 kn on the 24 kt broad reach).

## 6. The stall

| Source | What it found |
|---|---|
| Sutherland 1993 (tank, figures 8.11 and 8.13) | Blade fins: the lift peaks at 12 to 13 degrees (0.68 to 0.73), then falls. The speed fin (lower, longer chord): still rising at 15 degrees (0.8). "Stall at between 10 and 15 degrees" |
| Tansley 2018, as Santos 2018 reports it (the F-Hot 37 in a water tunnel) | "The fin enters in stall at 8°"; the lift is hard to predict after 7 to 8 degrees and falls after 13.5 |
| Hansen (tufts on the RS:X 66) | Separation starts at about 10 degrees, at the root's trailing edge; fully stalled by 16. (Its own CFD said 20 degrees: it did not agree with its tunnel) |
| Fagg (older tests) | Stall angles of 9 to 14 degrees for the fins of the time |
| The game | straight to 8, peak at 12 (0.85 with the mirror at 2.0; 0.73 at 1.0), down by 16 |

The angles agree (the spec's table of 19 October found the same). The game's peak (0.85) is above the tank's (0.68 to 0.73); with the mirror at 1.0 it would be 0.73. On the nine reaches the fin works at 1 to 6 degrees (up to 7 with the mirror at 1.0), below the stall on all of them.

## 7. The bend

**The stiffness.** Brito's calculation with the flow and the structure settled together (tables B.4 and B.5; the structure was fitted to the two flex tests):

| | 10 kn | 15 | 20 | 25 | 30 | 35 |
|---|---|---|---|---|---|---|
| Tip movement at 2° (mm) | 7.9 | 17.6 | 32.4 | 52.1 | 74.8 | 97.1 |
| Tip movement at 4° (mm) | 14.5 | 33.3 | 61.1 | 97.7 | 141.1 | 186.0 |
| Per newton of lift (mm/N) | 0.108 / 0.106 | 0.105 / 0.105 | 0.103 / 0.103 | 0.100 / 0.100 | 0.097 / 0.097 | 0.092 / 0.092 |

The game's beam for that fin gives 0.11 mm per newton (the spec, PH43, 5 November 2026). The calculation stiffens a little at large loads (0.092 at 35 kn, where the tip has moved half the fin's length); the game's beam is straight and capped by angle. **This agrees**, as found before.

**What the bend does to the force.** Here the two CFD studies of the same fin disagree (the spec's table of 19 October noted it: "theory, contradictory, not to be used"):

| | 2° | 4° | 6° |
|---|---|---|---|
| Brito 2021, bent over unbent, 10 to 35 kn | 1.04 to 1.33 | 1.04 to 1.31 | 1.06 to 1.27 |
| Saldanha 2019, 20 and 25 kn (by eye) | 0.83 to 0.85 | 0.91 to 0.97 | 0.96 to 1.05 |

Brito ascribes the gain to the fin twisting toward a larger angle; Saldanha finds a loss. Neither compared its force with a measurement, and Brito notes that the twist was the least settled number of the work. **So the sources do not say whether a bending slalom fin makes more or less side force.** The game keeps the size of the force and turns it with the bend: 3.5 to 5.5 degrees toward the deck on the loaded reaches, which takes under 1 % from the sideways part and lifts the tail with 50 to 70 N on the reaches (about 120 N upwind in 18 and 24 kt, where the board also heels 5 degrees). That is the plain mechanics of a bent blade, and it lies between the two studies. No change.

The water-tunnel test (Tansley, through Santos) saw the tip bend more with speed and angle and not spring back after the stall. Begovic's tank test of the iQFOiL foil supports only the general point that carbon blades of this slenderness bend enough to matter above about 4 m/s.

## 8. The fin's speed limits

- **Cavitation** (the water boiling in the low pressure on the fin): Fagg's simple estimate puts its start at 19.6 m/s (about 38 kn) for a fin of that time, and cites others for sections that stay clear of it to 20 or 25 m/s. The game's fastest standard reach is 35.9 kn. So the game sails just under that edge and has no cavitation, which is right for slalom; a speed-record board would need it.
- **Air reaching the fin** (ventilation, the spin-out): Fagg names it as the cause of spin-out when the fin is not kept under water. The game has a model for it behind a switch (`ventilates`, off; story E01.S03). Nothing in these sources adds a number to it: the tank test did not ventilate its fins, and the two classic studies (Swales 1974; Chiu and others 1992) are still not found.

## 9. The proposal, and what Max decides

**Taken on 13 December 2026.** Max took F2 together with the hull's H6 ("each part of the game right by itself"): `end_plate_factor` 1.0 in `fin_config.gd`, `fin_default.tres` and the ten fins of `Game/gear/fins/` (they store it themselves), `cd_plate_post_stall` on, on `physics/realism-on`. The fin tests follow the new fin: the effective aspect ratio 3.956; the washout angle at 10 m/s 2.56°; at 5 m/s the fin needs CL 0.746, above its peak of 0.733, so it stalls (ventilation is off; a note for PH6); the stiff fin's slip 1.75° (1.7528 with both on, 1.7517 with F2 alone). The numbers of the pair with H6: PHYSICS_SPEC F26's last bullets and [data/realism_on/](data/realism_on/); the reds they give the AI: [NEXT_PLAN.md](NEXT_PLAN.md) step 3.

**F1. No change is needed for the game to be right in what the fin does to the sailing.** Its loads, its share of the drag, its stall and its bend agree with the sources.

**F2. A pair of settings, to be taken together or not at all:** `FinConfig.end_plate_factor` 2.0 to 1.0, and `FinConfig.cd_plate_post_stall` on (the open switch of the realism audit of 7 November, story E01.S19 T2). Together:

- the game's sailing stays (all nine reaches within 0.2 kn, the fin's drag within 3 N, its share of the drag 16 to 20 %);
- the fin's lift per degree goes from 0.0875 to 0.073: the full mirror, which no source supports, is gone. The tank's 0.050 to 0.071, moved to the game's fin, would be 0.049 to 0.069;
- no flat-plate drag on a fin that is not stalled;
- the board crabs 0.2 to 0.9 degrees more, most of all upwind in light wind.

The switch alone makes the fin better than the measured one (section 5); the audit found that it also made the Shift tacks fall and the AI slower, because the steering was tuned on today's drag. The mirror alone makes the fin's drag upwind 33 to 41 % higher than today and its share of all the drag up to 27 %.

**How F2 does on every test, on the turns and on the AI's starts (12 December 2026).** Checked on everything from a frozen copy with the mirror at 1.0 in the default and in every fin file (a first run that changed only the script's default turned out to test the switch alone, because the fin files store 2.0 themselves; set aside under that name). **Speeds:** the validation's 15 kt polar within 0.4 kn of today at every angle (40 degrees 9.2 to 9.8 kn), the leeway up to 0.8 degrees more; the lake suite's 30 courses within -0.75 to +1.34 km/h, mean +0.06 (it repeats to the last digit). **Turns:** the lake suite's 27 tacks, gybes and reflex checks the same, one fall fewer (the 18 kt carve). **Tests:** 1442, 11 red against today's 7 (the switch alone: 8). New reds: two that pin the old settings (`test_fin`'s slope, `test_fin_plate_drag`'s off by default), one whose number follows the slope (`test_fin_ventilation`'s washout slip), and one real one: in `test_rules_in_race` the AI skipper of a two-board race has not started 40 s after the gun. The fleet start on T1 turns green; on the lake the same 13 boards are late, 7 over early against 5. **The AI's starts:** alone (the training method's phase S, the same 100 drawn races) 75 to 81 % on time, 8 fixed and 2 broken (chance, p 0.055); in company of three (phase S3, 50 races, 150 boards) 89.3 to 88.7 %, 9 fixed and 10 broken, penalties 7 to 10, the distance up the course 30 s after the gun 8 m less on average. So the steering, tuned on today's fin, neither gains nor loses beyond chance, with small signs both ways. Raw output: `.sim_output/otherpc/fin/` (`f2_pair_*`, `lake_three_way.txt`, `polar_three_way.txt`, `starts_pair_summary.txt`, `starts3_pair_summary.txt`; not in git).

**My recommendation:** Take it together with the next work on the steering (the AI's helm and starts), with the full checks before and after, not on its own now: the physics is better, the sailing the same, and the AI needs a look at its starts in company and at the two-board race. It is not urgent (75 % that the pair is nearer the truth than today; 60 % for waiting). Going further toward the tank (a lift per degree of 0.05 to 0.06) is not proposed: it rests on one test at 2 to 4 m/s, and it would change how high the board points.

**One side note, no action:** the game draws a 38 cm fin of 365 cm² with a root chord of 14 cm. The real F-Hot 37 has 300 cm² and a root chord of 10 cm. The game's outline is wider at the root and tapers more than the real one (the spec's table of 19 October has this too). The bend's calibration uses the same outline for the test fin, so the stiffness is not affected; it is something for whoever next draws the fin.

## 10. Measured, estimated, and how to repeat

**Measured (from the sources):** the tank's lift and drag coefficients (figures, read by eye: about 0.01 in a lift coefficient, 0.002 in a drag coefficient; the thesis's own 0.065 per degree); Brito's lift and tip movement (tables); Saldanha's lift (a figure, by eye: about 15 N); Hansen's separation angles; the flex test behind the game's bend.

**Measured (in the game):** the nine reaches with seven fin settings; the run repeats exactly.

**Estimated, and labelled so above:** the sources' lift per degree moved to the game's fin shape (0.049 to 0.078); the reading that the water surface lowers the mirror's effect (my reasoning, no measurement); how much of the tank's extra drag at the same lift is its low Reynolds number.

**Not known:** what the bend does to the size of the force; the lift per degree of a slalom fin under a planing board at sailing speed (nobody has measured it in the open literature found); ventilation.

**To repeat:**

```
python -I Documentation/reports/science/tools/fin_against_sources.py
tools/reach_check.sh --csv=1                                                        # today's fin
tools/reach_check.sh --csv=1 --fin.end_plate_factor=1.0 --fin.cd_plate_post_stall=1   # F2 (a switch takes 1, not "true")
python -I Documentation/reports/science/tools/fin_reach_table.py .sim_output/reach
```

(Copy `.sim_output/reach/` aside between runs: each run overwrites the traces of the cases it sails and leaves older cases' files in place.)

**References.** Sutherland, L.S. (1993), *Windsurfer Fin Hydrodynamics*, MSc thesis, University of Southampton ([the author's copy](https://leighsutherland.com/wp-content/uploads/2022/10/Full-MSc-Thesis.pdf)); the spec's [S1]. Sutherland, L.S. and Wilson, P.A. (1994), "Fin hydrodynamics of a windsurfer", *Marine, Offshore and Ice Technology*, WIT Press, pp. 51 to 58 ([open copy](https://www.witpress.com/Secure/elibrary/papers/CMO94/CMO94006FU.pdf)). Cardoso de Brito (2021), Saldanha (2019), Santos (2018), Hansen (2011), Nascimento (2017): the spec's [F2], [F5], [F7], [F6], [F1], with their links. Fagg, S.B. (1997), PhD thesis, Bournemouth University (on the shelf). Helmbold's formula: any wing-theory text (the lift slope of a wing of aspect ratio A is 2π·A / (2 + √(A² + 4)) per radian).
