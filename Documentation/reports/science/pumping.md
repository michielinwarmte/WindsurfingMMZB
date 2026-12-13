# Pumping the sail: the papers against the game (science plan, Phase 3)

State of 12 December 2026, branch `physics/hull-science`, written by Fable on Max's desktop PC. Progress and what waits for a decision: [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md).

What this is: what a pumped sail gains and what it costs the sailor, as measured, set beside what the game's sail does when its rig is swung the same way, and a proposal for the pump model of PH39 (story E01.S09 T1). **Nothing the game plays has changed.** A bench was added that swings the game's own sail in an even wind (`Game/dev/pump_bench.gd`, a dev tool). The pump itself is a new control and changes the sail, so it is a proposal (section 9) and waits for Max.

**The short version**

1. **The game has no pump, and its sail could not make one.** The sail does not feel its own motion: the rig's lean and the sheet move the sail's place and angle, but their speeds never reach the sail's wind. Swinging the rig to windward and back changes the mean force by nothing; pumping the sheet through 6 degrees each way loses up to 5 % of the lift (section 1 and 5).
2. **The measured gain is large.** A rigid wing rocked like a pumped sail in a wind tunnel (Mok, Zhou and Zhang 2026) makes 1.6 times its standing lift at a mean angle of 15 degrees and 2.8 times at 30 degrees, at the best rate and the amplitude an elite sailor uses. The drag stays the same or falls below 15 degrees and rises above it (section 3).
3. **What the rocking does, in one sentence: it takes the stall away.** At the best rate the wing's mean lift lies on the straight line of its unstalled lift carried on, and a quarter above it, up to 20 degrees; at 30 degrees just on it (section 3).
4. **No sail model that takes the force of the moment can reproduce that.** Strips that take the standing wing's own force at the wind each strip meets predict less lift than the standing wing (0.46 against 0.77 at 15 degrees, where the tunnel measured 1.25). A stall that follows late, the standard model of wind turbine codes and the one the game's strip sail has, gets 0.65 to 0.68. Only a wing that cannot stall comes near (1.11) (section 4).
5. **The game's two sails on the bench say the same.** With its own motion in its wind, the sail of today loses 5 to 30 % of its lift when rocked. The strip sail, with its late stall, gains up to 16 %. The tunnel's wing gained 60 to 180 % (section 5).
6. **The game's board needs a quarter more lift to plane a knot earlier.** On a beam reach it gets going at 10 kt of wind today, at 9 kt with the sail's lift times 1.25, at 8 kt with 1.5, in 10 to 18 seconds from rest. The hump takes about 115 to 125 N of the sail's drive; at 8 and 9 kt today's sail gives 82 and 104 N. So the measured gain is of the size that explains why sailors pump onto the plane (section 6).
7. **The cost is power, and it grows with the cube of the wind.** For the game's 8.0 at the best rate, the tunnel's numbers give 80 to 130 W against the air in 8 kt of apparent wind, 265 to 445 W in 12 kt and 630 to 1050 W in 16 kt. A sailor's sustained output is about 200 W (an estimate from three studies' oxygen numbers, range 115 to 280 W; Ouadahi's one athlete made 260 W). So pumping pays in light wind and fades by itself as the wind rises (section 7).
8. **The proposal:** a pump model in three parts, behind a switch that is off: the rig's own motion in the sail's wind, a "no stall while pumped" lift from the tunnel's numbers, and the sailor's power as the limit. Its size is a trend from a rigid quarter-scale wing, so one strength number has to be set against what Max sees on the water (two questions in section 9).
9. **A second experiment, read after the first version of this report, agrees in kind and corrects the size** (section 3, the last part). A small rigid model of a real, cambered and twisted iQFOiL sail, pumped by turning it about its mast (the sheet's motion), also gains lift with the pump's rate times its swing and keeps lifting 5 to 10 degrees past its standing stall. Its mean lift comes out at the same numbers as Mok's wing (about 1.3 at 15 degrees, 1.6 to 2.0 at 30). But a cambered sail already makes 1.2 standing at 15 degrees, so below its stall the gain is 3 to 17 % at a real pump's pace, not 60 %; the large gains (27 to 63 %) come past the stall. So the pump model's lift is "toward the unstalled line", not "times 1.6".

The ladder of trust (the plan's rule): measured at full size, then a scaled model, then CFD that was checked, then theory, then an estimate. Mok's wing is a scaled, rigid model (rule 3: trends, not numbers). GPS never sets a number.

---

## 1. What the game does today

**There is no pump** (PH39 and story E01.S09 T1 are open; `gp11_broad_reach.md` proposed it: a board that sits on the hump on a broad reach has no honest way over it).

**And the sail does not feel its own motion.** The sail takes its wind at the centre of effort as the true wind less the speed of that point of the rig (`sail_model.gd`, `rig.point_velocity()`). The rig's frame turns with the hull's yaw and pitch only (`WindsurferSim._hold_the_rig()`; the roll was taken out on purpose, PHYSICS_SPEC 7.5). The rig's lean to windward, its rake and the sheet are angles the controls set: they move the sail's place and its angle to the wind, but the speed at which they change is not in the sail's wind. A player who shakes the sheet or the lean gets the standing sail's force at each instant's angle, nothing more.

The strip sail (`SailConfig.strip_sail`, off) takes the wind at three heights the same way, so it does not feel the rig's own motion either. It does have a memory: each strip's share of attached flow follows its steady value with a lag of 1.5 chords of travel (`strip_stall_lag_chords`; Leishman and Beddoes 1989), held to at most 10 degrees past the steady stall (`strip_stall_delay_max_deg`). The strip plan named the check for it: "the check is Mok et al. 2026" (`../sail_strips/PLAN.md`, section 1b point 4). This report runs that check (sections 4 and 5).

## 2. What was read

| Source | What it is | Rung |
|---|---|---|
| Mok, Zhou and Zhang 2026, *Ocean Engineering* 344, 123572 (on the shelf, a subscription copy: read from the PDF, figures 8 to 13 by eye) | A rigid wing (NACA 0012 section, no camber, no twist; aspect ratio 3.5; chord 0.41 m, a quarter of an iQFOiL sail's mean chord) rocked about an axis along its chord, 0.08 m under its foot, in a tunnel at 6 m/s (Reynolds number 1.6 x 10⁵). Amplitudes 1 to 8 degrees, reduced frequencies up to 1.07. The force averaged over the cycle, the power to move it, the flow by laser. And one elite iQFOiL sailor measured on the water (their Table 1) | a scaled, rigid model; the on-water table is full size |
| Ouadahi et al. 2014, *Procedia Engineering* 72 (on the shelf, open) | A measuring boom on a BIC One Design rig (7.8 m²) on a wheeled board on land, outdoors. One competitive windsurfer (28 years, 73 kg, 1.80 m) pumping "beating" for 2 min 46 s | full size, one athlete, one run |
| Vogiatzis et al. 2002, *Eur J Appl Physiol* 86, 450 | Oxygen uptake on the water, 15 Olympic windsurfers, pumping and not | full size; **the abstract only** (PubMed) |
| Castagna et al. 2007, *Eur J Appl Physiol* 100, 247, and 2008, 104, 1061 | Oxygen uptake on the RS:X, 10 and 19 sailors | full size; **the abstracts only** (PubMed) |
| Margi et al. 2026 and Chun and Park 2025 (the plan's third search) | The sailor's body during the pump, on the water | **abstracts only**; not on the shelf |
| Bertrand, Thiria, Godoy-Diana and Fermigier 2026, arXiv 2603.20734 (open; read in full on 12 December after the first version of this report, figures 4 to 6 by eye) | A rigid 1:30 model of an iQFOiL sail's real shape (cambered, 20 degrees of twist; chord 0.07 m, aspect ratio 2.4) in a water channel, turned back and forth about an upright axis near its mast: the sheet's motion. Mean lift and drag at mean angles of -5 to 35 degrees, by the pump's rate and swing. From videos of the French team: about one pump a second, the boom's end swinging about 0.5 m, in about 5 m/s of apparent wind, the motion coming from the sailor's body and not the arms (foil boards) | a small model at a Reynolds number of 11 900, ten to a hundred times below a sail's: trends only. Its reduced frequencies (1.3 to 3.9 by its table, which fits Mok's definition; the formula printed beside it has a factor 2 more) start above Mok's best (0.86) |
| Øye 1991, as the QBlade documentation writes it out; Leishman and Beddoes 1989 | The late stall: the model wind turbine and helicopter codes use for a wing whose angle changes fast | a model checked against aerofoil tests; no sail |

The reduced frequency is the measure of how fast a pump is for the air: k = π x rate x chord / apparent wind. The game's default 8.0 (luff 5.22 m) has a mean chord of 1.53 m, so k = 0.80 x the rate in 6 m/s of apparent wind: one pump per second there is k = 0.8.

Not found or not opened: Zhou et al. 2021 (the pumping sail in two dimensions, the paper Mok builds on) is paywalled and not on the shelf. The university page that lists Vogiatzis's and Castagna's papers refuses scripts; the abstracts came from PubMed's open interface. Their full texts stay on the plan's list of papers to get (section 5, number 6).

## 3. What the tunnel measured

**The motion.** The wing rocks about an axis along its chord under its foot: the mast tips to windward and back, the way an iQFOiL sailor pumps. A point of the sail moves across the wind faster the higher it is. At 6 degrees each way and the best rate, the head moves at two thirds of the wind's speed.

**The sailor on the water** (their Table 1, three pumps of one elite sailor): apparent wind 4.0, 5.3 and 7.0 m/s; amplitude 5.2, 5.0 and 6.3 degrees; 1.15, 1.28 and 1.23 pumps per second; reduced frequency 1.4, 1.2 and 0.9. The paper says sailors pump at 0.7 to 2 per second.

**The standing wing** (figure 8, read by eye, ±0.03): lift 0.36 at 5 degrees, 0.67 at 10, a peak of 0.80 at 12.5, then 0.74 to 0.77 from 15 to 30 degrees and 0.85 at 50. Drag 0.12 at 10 degrees, 0.24 at 15, 0.37 at 20, 0.55 at 30, 1.07 at 50. It stalls at 12.5 degrees. A real sail has a belly and twist and carries more: the game's 8.0, fitted to the full-size tunnel, has 0.93 at 15 and 0.99 at 20 degrees in the same wind.

**The rocked wing, 6 degrees each way** (figures 9 and 10, read by eye): the cycle's mean lift and drag.

| Mean angle | Standing lift, drag | k 0.54 | k 0.86 | k 1.07 | Lift at k 0.86 over standing |
|---|---|---|---|---|---|
| 10° | 0.67, 0.12 | 0.70, 0.10 | 0.85, 0.09 | 0.90, 0.05 | 1.3 |
| 15° | 0.77, 0.24 | 1.00, 0.22 | 1.25, 0.22 | 1.37, 0.20 | 1.6 |
| 20° | 0.74, 0.37 | 1.25, 0.39 | 1.68, 0.44 | 1.75, 0.45 | 2.3 |
| 30° | 0.74, 0.55 | 1.45, 0.75 | 2.05, 0.95 | 1.97, 0.95 | 2.8 |
| 50° | 0.85, 1.07 | 1.25, 1.50 | 1.48, 1.68 | 1.48, 1.65 | 1.7 |

At a mean angle of 0 the lift stays 0 and the drag falls (the wing drives itself forward a little, as a bird's wing does).

**By amplitude** (figure 9, k 0.86, read by eye): the gain grows steadily with the amplitude, and a small pump already gives a good part of it: 1 degree each way gives about 40 % of the 6-degree gain, 3 degrees about 70 %.

| Mean angle | Standing | 1° | 2° | 3° | 4° | 5° | 6° | 7° | 8° |
|---|---|---|---|---|---|---|---|---|---|
| 15° | 0.77 | 0.95 | 1.00 | 1.08 | 1.10 | 1.20 | 1.25 | 1.63 | 1.42 |
| 20° | 0.74 | 1.07 | 1.25 | 1.35 | 1.45 | 1.55 | 1.68 | 2.10 | 1.85 |
| 30° | 0.74 | 1.25 | 1.45 | 1.65 | 1.78 | 1.93 | 2.05 | 2.50 | 2.50 |

**By rate:** next to nothing at k 0.2 (all amplitudes read about 0.85 at 30 degrees, against 0.74 standing); the gain grows to k 0.86 and then levels off or falls (the paper: a loss of lift above k 0.86 to 0.97). The highest mean lift measured is 2.5, at 30 degrees, k 0.86 and 7 to 8 degrees: 3.4 times the standing wing's (the paper's number).

**The same numbers, read another way.** Carry the standing wing's lift line on straight past the stall (0.067 per degree, its slope between 5 and 10 degrees). The rocked wing's mean lift over that line:

| Mean angle | k 0.54 | k 0.86 | k 1.07 |
|---|---|---|---|
| 10° | 1.04 | 1.27 | 1.34 |
| 15° | 1.00 | 1.24 | 1.36 |
| 20° | 0.93 | 1.25 | 1.31 |
| 30° | 0.72 | 1.02 | 0.98 |
| 50° | 0.37 | 0.44 | 0.44 |

So at the best rate the rocked wing behaves, on average, like a wing that does not stall and carries a quarter more than its line, up to 20 degrees; at 30 degrees it is on the line; at 50 degrees it is far below. At half that rate it is on the line up to 20 degrees. That is this report's reading, not the paper's wording. The paper's own explanation is the vortex that forms on the leading edge at every stroke and stays over the wing for the stroke (its laser pictures, section 5 of the paper).

**The driving force** (figure 12; the paper works it out for a board doing half the true wind's speed, as a coefficient of the true wind's pressure): on a beam reach the standing wing's best is 0.72, at 15 degrees. Rocked 6 degrees each way at k 0.86 it is 1.27 at 15 degrees and 1.73 at 30 degrees (2.13 at 8 degrees of amplitude): 1.8 to 3 times. Upwind (45 degrees off the true wind) the best is at 15 degrees: 0.36 standing, 0.88 to 1.0 rocked. Downwind (135 degrees) at 30 degrees: 0.47 standing, 1.2 rocked. Its conclusions: the best mean angle is 15 degrees upwind and 30 degrees on a reach and downwind; more amplitude gives more force and less of it per watt; pumping pays most per watt downwind, then on a reach, then upwind (figure 13).

**A second experiment: a real sail shape pumped by the sheet** (Bertrand et al. 2026; added on 12 December after the first version of this report). A different group, a different motion and a different shape: a rigid 1:30 model of an iQFOiL sail with its camber and 20 degrees of twist, in water, turned about an upright axis at a tenth of the chord (the mast), so the boom's end swings in and out. The paper orders its results by the Strouhal number: the pump's rate times the swing of the boom's end, over the flow speed. It puts the French team's pumping at about 0.1. (Mok's best case, worked out the same way at the wing's mid-height, is 0.11: my arithmetic.)

Mean lift coefficient (figure 5, read by eye; each cell is the spread over the rates and swings that give that Strouhal number):

| Mean angle | Standing | Strouhal 0.06 | 0.11 | 0.17 | 0.22 |
|---|---|---|---|---|---|
| 10° | 0.90 | 0.84 to 0.93 | 0.92 to 1.07 | 0.96 to 1.21 | 0.98 to 1.28 |
| 15° | 1.19 | 1.17 to 1.31 | 1.23 to 1.39 | 1.34 to 1.58 | 1.30 to 1.72 |
| 30° (past the standing stall at 20°) | 1.23 | 1.30 to 1.50 | 1.56 to 1.80 | 1.70 to 1.96 | 1.88 to 2.00 |

- **The same kind of result as Mok's:** more lift with a faster or bigger pump, and the stall put off. The standing sail's lift peaks at 20 degrees (1.34); pumped, the peak is at 25 to 30 degrees and reaches 2.0 to 2.2.
- **The same mean lift as Mok's wing:** at the athletes' Strouhal number about 1.3 at 15 degrees (Mok: 1.25) and 1.6 to 1.8 at 30 degrees (Mok: 2.05 at his best rate).
- **But a much smaller gain below the stall,** because a cambered sail is not stalled at 15 degrees: 3 to 17 % at 15 degrees and 2 to 19 % at 10 degrees at a Strouhal number of 0.11, where Mok's flat-sectioned wing, already stalled at 15 degrees, gained 60 %. Past the stall the gain is large here too: 27 to 46 % at 30 degrees, up to 63 % at the biggest pump.
- **Against the unstalled line** (this report's reading again; the model's line is 0.12 + 0.078 per degree): at a Strouhal number of 0.11 the pumped lift is on the line at 15 degrees (0.95 to 1.08 of it) and at 0.63 to 0.73 of it at 30 degrees; at 0.22 it is up to a third above the line at 15 degrees and at 0.76 to 0.81 of it at 30. Mok's wing was a quarter above its line up to 20 degrees.
- **The drag** shows no clear trend with the pump below the stall (within about 0.07 of the standing 0.19 and 0.28 at 10 and 15 degrees) and rises past it (0.68 standing at 30 degrees, 0.70 to 0.93 pumped). The paper's drive on a close course: positive over a wider range of angles when pumped, with more side force as the price.

So two experiments with different motions and shapes put a pumped sail's mean lift at about the unstalled line near 15 to 20 degrees and at two thirds to the whole of it at 30. The size of the gain depends on how stalled the sail was standing still.

## 4. Which model can make that force

The tool: `tools/pump_rocked_wing.py` (output: `data/pumping/rocked_wing_three_models.txt`). It cuts Mok's wing into 40 strips up the span. Each strip meets the wind of the tunnel less its own speed across it, and gets its force from one of three models. The cycle's mean lift, 6 degrees each way:

| Mean angle, k | Standing | Measured | The force of the moment | A late stall, lag 3 half-chords | lag 8 | No stall at all |
|---|---|---|---|---|---|---|
| 10°, 0.86 | 0.67 | 0.85 | 0.33 | 0.47 | 0.49 | 0.75 |
| 15°, 0.54 | 0.77 | 1.00 | 0.58 | 0.69 | 0.72 | 1.03 |
| 15°, 0.86 | 0.77 | 1.25 | 0.46 | 0.65 | 0.68 | 1.11 |
| 20°, 0.86 | 0.74 | 1.68 | 0.55 | 0.76 | 0.80 | 1.46 |
| 30°, 0.86 | 0.74 | 2.05 | 0.67 | 0.86 | 0.90 | 2.11 |
| 50°, 0.86 | 0.85 | 1.48 | 0.75 | 0.79 | 0.81 | 3.00 |
| Error over all 15 cases: mean, root mean square | | | -0.80, 0.86 | -0.65, 0.71 | -0.63, 0.69 | +0.32, 0.73 |

- **The force of the moment:** each strip takes the *standing* wing's measured lift and drag at the angle and speed it meets. This is what the game's sail would do with its own motion in its wind. It predicts *less* lift than the standing wing, and less the faster the pump. The reason is plain: at the best rate a strip halfway up swings 19 degrees either side of its mean angle; on the way down it loses lift in proportion, on the way up it hits the stall and gains nothing.
- **A late stall** (Øye 1991: the share of attached flow follows its steady value with a lag; 8 half-chords of travel is the wind turbine codes' usual number, 3 is Leishman and Beddoes', which the game's strip sail has). It gives back about 0.2 of lift and still ends below the standing wing. A lag can only *delay* the stall. When the mean angle is beyond the stall, the flow is let go for most of the cycle, however late.
- **No stall at all:** the lift line carried on (slope x the sine of the angle), the force square to the chord, half of the leading edge's suction kept. This is not a model of anything that stands still; it is what a wing would do if every stroke renewed its flow. At the best rate it lands within 0.06 to 0.22 of the measurement from 10 to 30 degrees. It is far above it at 50 degrees, where the measured gain has faded, and at the slower rate at 30 degrees (1.96 against 1.45): the measured gain needs the rate, this bound does not know it.

**The power** to move the wing against the air (as a coefficient of ½ x density x wind³ x area; only the parts of the cycle where the wing must be pushed count, the paper's own definition, its figure 11): the force of the moment and the late stall agree with the paper at mean angles of 0 and 10 degrees (0.24 to 0.34 against 0.25 to 0.33 at k 0.97 to 1.07); the wing without a stall is above it (0.43 to 0.54). At 30 degrees the paper has 0.42 to 0.48; the force of the moment has 0.25 to 0.30, the late stall 0.30 to 0.36 and the wing without a stall 0.55 to 0.66. A bigger force costs more to move.

**What follows:** the pumping gain is not the sail's own speed through the air, and it is not a stall that comes late. It is a flow that a standing wing never has (the paper's leading-edge vortex), renewed at every stroke. A pump model has to add it as a term of its own. Feeding the rig's motion into the sail's wind is needed too (for the power, and for the drag that falls at small angles), but alone it makes pumping a loss.

## 5. The game's own sails on the bench

The bench: `Game/dev/pump_bench.gd` runs the game's own `SailModel.compute()` on a board at rest in an even wind of 6 m/s (11.7 kt), the boom 15 degrees off the centreline and the rig raked back 18 degrees as in the sail bench, with the rig swung 3 or 6 degrees each way at 0.5 to 1.5 times per second (k 0.4 to 1.2). Two motions: the mast rocked to windward and back (Mok's motion; the game's rig lean), and the boom pulled in and let out (the sheet). Three sails: the sail of **today** (it does not feel the motion); the same sail with the swing's speed put into the rig frame (**moved**); and the **strip sail** with the swing's speed. The data: `data/pumping/pump_bench_6ms.csv`; as tables: `pump_bench_6ms_tables.txt` (made by `tools/pump_bench_table.py`).

**The mast rocked 6 degrees each way**, the cycle's mean lift (and drag) coefficient:

| Mean angle | Sail | Held still | 0.5 /s | 1.0 /s | 1.5 /s |
|---|---|---|---|---|---|
| 15° | today | 0.93 (0.12) | 0.92 (0.12) | 0.92 (0.12) | 0.92 (0.12) |
| | moved | | 0.89 (0.10) | 0.77 (0.07) | 0.64 (0.03) |
| | strips | 0.85 (0.15) | 0.86 (0.14) | 0.89 (0.10) | 0.94 (0.04) |
| 20° | today | 0.99 (0.14) | 0.99 (0.14) | 0.99 (0.14) | 0.99 (0.14) |
| | moved | | 0.94 (0.14) | 0.85 (0.13) | 0.74 (0.11) |
| | strips | 1.07 (0.22) | 1.06 (0.21) | 1.10 (0.19) | 1.11 (0.16) |
| 30° | today | 0.78 (0.20) | 0.78 (0.20) | 0.78 (0.20) | 0.78 (0.20) |
| | moved | | 0.78 (0.21) | 0.79 (0.24) | 0.76 (0.27) |
| | strips | 1.06 (0.40) | 1.12 (0.39) | 1.21 (0.39) | 1.23 (0.40) |

- **Today:** nothing happens, at any rate. The lean only tilts the force.
- **Moved:** the lift falls by 5 to 30 % below the stall, and the drag falls with it; past the stall nothing changes. The same answer as the strips on Mok's wing.
- **The strip sail:** a small gain, at one pump a second and faster 5 to 11 % at 15 degrees and 14 to 16 % at 30 degrees, and the drag falls at 15 degrees (0.15 to 0.04 at the fastest rate: the lift's forward tilt, the part of the pumping gain that is real in this model). With a lag of 4 chords and no bound on the delay (`--lag_chords=4 --delay_deg=90`: more generous than any source) it reaches 1.39 at 30 degrees and 0.94 at 15 (`pump_bench_6ms_lag4_delay90.csv`).

In 6 m/s the 8.0 makes 176 N per unit of coefficient. Held still, the strip sail's lift is 150 N at 15 degrees and 189 N at 20. A sail that behaved like the tunnel's wing (no stall, a quarter above its line) would make about 185 N at 15, 236 N at 20 and 337 N at 30 degrees. (The strip sail's own line: 0.61 at 10 degrees and 1.07 at 20, 0.046 per degree. It stalls later than the rigid wing, so below 20 degrees its gain would be the quarter, and the large gains come only when it is sheeted in past its stall, as the paper's best reach, at 30 degrees, is.)

**The boom pulled in and let out** 6 degrees each way: no gain in any of the three sails. Today's sail loses 5 % at 15 and 20 degrees (its curve bends over; the mean of a bent curve is below its middle), the strip sail holds its lift within 2 %. Bertrand et al. 2026 measured this motion on a small model of a real sail (section 3, the last part): at the pace of a real pump the lift rose 3 to 17 % at 15 degrees and 27 to 46 % at 30. So here too the game's sails miss a gain that was measured, small below the stall and large past it. (Zhou et al. 2021, the same motion in two dimensions, is not on the shelf.)

**The pull on the sailor.** The air's moment about the mast foot, strip sail at 15 degrees: 347 N m held still; rocked 6 degrees each way its largest value in the cycle is 900 N m at 1.0 /s and 1075 N m at 1.25 /s. Held at the boom, 1.5 m up, that is roughly 230 N still and 600 to 720 N at the peak (a rough figure: the hands' and the harness line's places and the rig's own mass are left out). Ouadahi's boom read a peak of about 2300 N; that was a different rig in an unknown wind, with the rig's mass in it and a sensor at the boom's front end, so the two cannot be set against each other.

## 6. What the board needs to get over the hump

The planing onset on flat water has two states between 6.5 and 9.7 kt of wind ([hull.md](hull.md) section 13): once planing the board stays planing down to 6.5 kt; with the wind rising it gets going at 9.7 kt. A pump has to carry it from the one to the other. How much lift is that? The reach check from rest, 40 s, with the sail's whole lift curve raised (`--sail.lift_slope_factor`; data: `data/pumping/reach_light_wind_lift_raised.txt`):

| Wind | Course | Lift as today: speed, the sail's drive | x 1.25 | x 1.5 |
|---|---|---|---|---|
| 7 kt | 90° | 3.5 kn, 63 N | 3.8 kn, 76 N | 4.2 kn, 88 N |
| 8 kt | 90° | 4.0 kn, 82 N | 4.7 kn, 99 N | **13.7 kn**, planing |
| 9 kt | 90° | 5.0 kn, 104 N | **15.5 kn**, planing | **17.3 kn**, planing |
| 10 kt | 90° | **16.0 kn**, planing | 19.2 kn | 20.4 kn |
| 9 kt | 120° | 4.0 kn, 84 N | 4.6 kn, 100 N | **12.8 kn**, planing |
| 10 kt | 120° | 4.8 kn, 102 N | **13.3 kn**, planing | 15.5 kn |

- Each quarter more lift gets the board planing in about 1 kt less wind, on both courses.
- The board is stuck below about 5 kn with a drive of 82 to 104 N and goes through with 115 to 125 N (the drive in the first seconds of the rides that get through). So the hump asks for some 10 to 45 N more than today's sail gives at 8 to 9 kt.
- From rest the rides that get through pass 5 m/s (10 kn) after 7 to 18 s and are planing after 10 to 26 s. A pump has to last that long, not minutes.

These are steady gains held for the whole ride, so they bound what a pump of that mean size would do. The measured gains of section 3 (a quarter at a normal trim, a doubling sheeted in hard) are of the size the game's hump asks for. That is as far as the comparison goes: the planing onset itself is still open (hull.md, questions for Max in its section 13; the light-wind speeds above, 16 kn in 10 kt of wind, are part of that question).

## 7. What it costs the sailor

**The power against the air.** The tunnel's power coefficient (figure 11, 6 degrees each way; by eye) is 0.12 to 0.23 at k 0.64 and 0.25 to 0.42 at k 0.97, the lower number at a mean angle of 0 to 10 degrees and the higher at 30. Times ½ x density x wind³ x area, for the game's 8.0:

| Apparent wind | k 0.64: rate | power at 10° to 30° | k 0.97: rate | power at 10° to 30° |
|---|---|---|---|---|
| 4 m/s (7.8 kt) | 0.53 /s | 47 to 72 W | 0.81 /s | 78 to 132 W |
| 5 m/s (9.7 kt) | 0.66 /s | 92 to 141 W | 1.01 /s | 153 to 257 W |
| 6 m/s (11.7 kt) | 0.80 /s | 159 to 243 W | 1.21 /s | 265 to 445 W |
| 7 m/s (13.6 kt) | 0.93 /s | 252 to 387 W | 1.41 /s | 420 to 706 W |
| 8 m/s (15.6 kt) | 1.06 /s | 376 to 577 W | 1.61 /s | 627 to 1054 W |

The power grows with the cube of the wind and the best rate with the wind itself. In light wind the best pump is slow and cheap; in 14 kt of apparent wind it would take more than a rower's power at more than one pump a second.

Two cautions. The coefficient counts only the pushing half of each cycle and gives nothing back for the half in which the air pushes the rig (the paper's choice: a sailor cannot store that work). And it is the rigid wing's; a soft sail's is not measured.

**What a sailor can give.**

- Ouadahi et al. 2014: one athlete, on land, 7 pumps in 10 s (0.7 /s), about 2600 J of work on the boom in those 10 s: **260 W**. His heart rate at the end of the 2 min 46 s run was 135 beats a minute, well below what the studies below report for pumping on the water, so this was not his limit. The wind is not given. One athlete, one run.
- Vogiatzis et al. 2002 (abstract): men used 48.4 ± 5.7 ml of oxygen per kg per minute while pumping and 19.2 ± 4.4 while not; heart rate 165 ± 12 against 110 ± 10.
- Castagna et al. 2007 (abstract): on the RS:X in light wind (4 to 8 kt) 53.9 to 56.5 ml/kg/min, pumping 66 to 69 % of the time; in strong wind upwind 40.4, pumping 37 % of the time.
- Castagna et al. 2008 (abstract): 19 international sailors, maximum uptake 65.1 ± 5.9 ml/kg/min; they held 80.5 % of it for the 390 s of a test course with the newer whole-body pump.

**An estimate from those** (this report's arithmetic, not a measurement): a 75 kg sailor at 48 to 56 ml/kg/min burns 1260 to 1480 W (20.9 kJ per litre of oxygen); the pumping itself, over sailing without it, about 760 W. Muscles turn 15 to 25 % of that into work (rowing and arm work lie there; pumping itself is not measured). That gives **115 to 190 W** of work for the pump alone, or 250 to 300 W if all of the sailor's burn is counted at 20 %. Ouadahi's 260 W sits at the top of that range. So: **about 200 W sustained** (range 115 to 280 W), for minutes. For a burst a sailor has a reserve on top (in cycling 15 to 25 kJ above the sustained power; for pumping not measured, perhaps 10 kJ): 20 s at some 700 W, a minute at 370 W.

**Set against the air's power:** at 5 m/s of apparent wind (a board near the hump in 8 to 9 kt) the best pump costs 150 to 260 W, which a sailor holds for the 10 to 20 s that section 6 asks for, and longer. At 7 m/s it costs 420 to 700 W: a burst of 20 to 45 s on that reserve. At 8 m/s and more the best rate is out of reach; the sailor can only pump slower or smaller, and the gain goes with it (section 3: no gain below k 0.2). The measured elite sailor fits: in 7 m/s the pumps were at k 0.9, in 4 m/s at k 1.4 (1.15 a second; the power chart ends at k 1.07, where a 9 m2 sail in that wind takes 100 to 170 W).

**So the effort limit comes out of the physics by itself:** a pump model that charges the sailor the work done on the rig, against a sustained power and a reserve, makes pumping strong in light wind and useless in strong wind without any rule that says so.

## 8. The sailor's body during the pump

From the plan's third search (abstracts; the papers are not on the shelf, so these numbers are not checked):

- Margi et al. 2026: seven elite iQFOiL sailors pumping upwind at race pace. Knee 59 degrees and trunk 37 degrees of motion. The centre of mass swings about 16 % of the body's height toward and away from the sail (0.29 m on 1.80 m) and about 11 % (0.20 m) toward and away from the board, in the opposite rhythm; knee and trunk move in step with the swing to the sail.
- Chun and Park 2025: three national sailors; hip, knee and shoulder move together, the elbow against them; in the footstraps the legs do more and the arms less.

**What that means in forces** (arithmetic on those numbers, if they are the full swings and the motion is smooth): at 1.2 pumps a second a body of 85 kg whose centre of mass swings 0.29 m end to end needs 700 N at the peak to turn it round; that is the pull the arms and the harness put on the rig, several times a standing sail's pull in a light wind (150 to 190 N on the bench of section 5). The 0.20 m toward and away from the board is 0.58 g at the peak: the board carries 58 % more and 58 % less than the sailor's weight within each pump. A foil answers that with lift at every push. What a fin board's hull and fin do with it near the hump is measured nowhere (the plan's list of what is not measured).

**Against the game:** the game's sailor is one mass that the posture moves; a mass moved on the board already pushes the hull (the legs, the feet's press). So a pump that moves the sailor's mass would load and unload the hull in the game without new physics, and the hull's answer would be the model's own. The sailor figure has no pumping motion. Both are for the build (E01.S09, E07.S06), after a look at video of a fin sailor pumping: Margi's sailors are on foils, which is a different technique (the plan's section 4).

## 9. The proposal, and what Max decides

**P1. A pump model in three parts** (PH39, E01.S09 T1), behind a switch that is off, on its own branch, built only on Max's word:

1. **The rig's own motion in the sail's wind.** The speeds of the lean, the rake and the sheet go into the rig frame's turning rate while the sailor pumps. The bench shows what it does alone: the lift falls 5 to 30 %, the drag falls, and the air's moment times the swing's rate is the work the sailor does. Needed for the cost; never alone.
2. **The lift a pumped sail keeps.** While the rig swings, the sail's lift is held up toward the unstalled line: lift = standing lift + strength x (1.25 x the line carried on, at most about 2.0 to 2.5, less the standing lift). The strength is 0 below k 0.2, rises to 1 at k 0.86 and stays there, and grows with the amplitude as section 3's table has it (1 at 6 degrees each way). The drag follows the paper's three kinds: unchanged or less below 15 degrees, up to 1.7 times at 30 degrees. **After Bertrand et al. 2026** (section 3, the last part): the same lift for both motions, the rig rocked and the sheet pumped; the strength is better ordered by the pump's rate times its swing over the wind (the Strouhal number, about 0.1 for a real pump) than by the rate alone; and the factor on the line is 1.0 for a cambered sail at that pace, with Mok's 1.25 as the top. The practical meaning: on a sail that is not stalled the pump adds little (3 to 17 %); it pays when the sail is sheeted in past its stall, which is how a pump is done.
3. **The sailor's power as the limit.** The work done on the rig is charged against a sustained power of about 200 W and a reserve of about 10 kJ (section 7; both estimates). When the reserve is gone the pump's rate or amplitude drops to what 200 W pays for.

What is sure and what is not: the shape (no gain when slow, the best near k 0.86, more with amplitude, more past the stall, the cube of the wind in the cost) is measured, on a rigid quarter-scale wing; a second experiment, on a small rigid model of a real sail's shape pumped by the sheet (Bertrand et al. 2026), agrees in kind and corrects the size below the stall. The size on a soft, twisted, full-size sail is not measured anywhere. So part 2 gets **one strength number** on top, 1.0 as the tunnel has it, to be set against the water: see the questions.

**P2. The body.** The pump moves the sailor's mass (section 8) and the figure shows it. For the build of E07.S06, after video of fin pumping.

**P3. Until a pump exists**, nothing in today's sail or the strip sail should be tuned to make shaking the sheet pay: on the bench it gives nothing, and that is right for a sail without the pump's flow.

**What it means for the open hull decisions.** H6 (`dry_transom_drag`) is recommended to stay off "until the light-wind power (the sail in light wind, pumping) is looked at" (hull.md section 9). Section 6 puts a number on the pumping half: a quarter more lift is one knot of wind at the planing onset.

**Two questions for Max, about real sailing** (no earlier answer found in QUESTIONS.md, the spec or the logs):

1. With the 8.0 on the slalom board: in how little wind do you get planing without pumping, and in how little with? And how long do you pump to get there (seconds, or the number of pumps)? Section 6 says a pump worth a quarter of the sail's lift buys about 1 kt; your answer sets P1's strength number.
2. How do you pump a fin board onto the plane: the rig pulled to windward and back (the tunnel's motion), the boom pulled in and let out, or both at once, and about how many a second? The tunnel covers only the first.

## 10. Measured, estimated, and how to repeat

**Measured (by others):** Mok's forces and power on a rigid quarter-scale wing, read off figures 8 to 12 by eye (±0.03 to 0.05); Bertrand's mean lift and drag on a 1:30 sail model, read off figures 4 and 5 by eye (±0.03); the elite sailor's pumping rate and amplitude (full size); Ouadahi's 260 W (one athlete); the oxygen numbers (abstracts).
**Measured here (the game):** the pump bench (section 5), the light-wind reaches with the lift raised (section 6).
**Computed here:** the three strip models on Mok's wing (section 4); the power table (section 7), which carries the tunnel's coefficient to the 8.0 by the reduced frequency.
**Estimates:** the sustained 200 W and the 10 kJ reserve; the muscles' 15 to 25 %; the hand force from the moment; the forces from the body's swing; the "quarter above the line" as a rule (a reading of 15 points).
**Not measured anywhere:** a soft sail pumped in a tunnel; pumping by the sheet in three dimensions; a fin board's hull and fin under a pumping sailor.

To repeat:

```
python -I Documentation/reports/science/tools/pump_rocked_wing.py
tools/godot.sh --headless --path Game -s res://dev/pump_bench.gd                       # writes .sim_output/pump_bench/pump.csv
tools/godot.sh --headless --path Game -s res://dev/pump_bench.gd -- --lag_chords=4 --delay_deg=90 --out=<path>
python -I Documentation/reports/science/tools/pump_bench_table.py .sim_output/pump_bench/pump.csv
tools/reach_check.sh --winds=7,8,9,10 --twas=90,120 --sail.lift_slope_factor=1.25      # and 1.0, 1.5
```

The papers' pages and text (subscription copies) stay under `.sim_output/` on this PC and are not in git.
