# The game's hull against the papers (science plan, Phase 4)

State of 12 December 2026, branch `physics/hull-science` (from `physics/sail-strips`). Written by Fable in the night of 11 to 12 December and finished the next morning, after Max's laptop restarted itself in the middle of a run. **Not finished:** the list at the end says what is still open. To continue on another PC: [HANDOVER_12dec.md](HANDOVER_12dec.md).

What this is: the hull model of the game (`Game/sim/hull_model.gd`) measured on its own, towed like a model in a tank, and compared with the papers of the plan's Phase 4. Nothing the game plays has changed. Two findings are built, each behind a switch that is off (sections 6 and 15).

**The short version**

1. At planing speed the game's hull is right: towed as a flat plate it gives Savitsky's measured drag within 1 % from 18 to 24 kn (section 2). No lever for the light-wind gap was found there.
2. Gourlay and Martellotta's theory for the RS:X gives 35 to 40 % less drag than Savitsky's tank at 12 to 16 kn. Savitsky's is a measurement and wins; the game follows Savitsky (section 2).
3. The hump (the wave drag before planing) has the right height and place, but the wrong shape on both sides: too much drag at 1 to 3 kn, too little from 7 to 12 kn (section 3). Not changed; a proposal.
4. A hard landing's force: below its hand-set limit the game's rule is the one NACA measured on landing flat plates (1951), and the limit starts where those measurements end; a theory of a plate entering the water is 10 to 25 % lower there (section 4). Not changed.
5. Over waves the board loses most speed in waves of 8 to 12 m long, 3.5 to 5 board lengths (section 5). No paper to judge that against yet.
6. **New finding, built behind a switch (off):** a heeled board is charged friction on its whole width, but its high rail is out of the water. With the switch on the game is 0.2 to 1.3 kn faster upwind and on a beam reach (section 6). For Max to decide, after the checks that could not be run on the laptop.

7. **New finding, built behind a switch (off), 12 December:** between 6 and 12 kn the game's hull has about half the drag of tank-tested planing hulls of its weight and length. The cause: the buoyancy pushes straight up, where behind a dry tail it should push square to the bottom and so also pull back. With the switch on the flat plate is within 12 % of Savitsky's tank at 8 kn (31 % today) and the board needs 10.4 kt of wind to get going (9.8 today) (section 15). For Max to decide.

The ladder of trust (the plan's rule): measured at full size, then a scaled model in a tank, then CFD that was checked, then theory, then an estimate. GPS never sets a number.

---

## 1. What the hull does today

| Part | How the game does it | Where the number comes from |
|---|---|---|
| Friction | ITTC 1957 line x dynamic pressure x wet area. Wet area = (wet length - half the vee's dry front) x mean width, or the still-water grid's area if that is larger | Standard; the area rule is Savitsky 1964's mean wetted length |
| Wave drag (the hump) | `0.09 x exp(-((Fr - 0.55) / 0.25)^2) x buoyancy`, Fr on the wet length | A hand-fitted bell |
| Planing lift | 12 strips along the wet length, anchored to Savitsky's dynamic term `0.012 trim^1.1 sqrt(lambda)`; the buoyancy from the grid | Savitsky 1964 (tank, measured) |
| Where the push acts | The root's push as a triangle, centre at Savitsky's `0.75 - 1 / (5.21 Cv^2 / lambda^2 + 2.39)` | Savitsky 1964 |
| A hard landing | The push scaled by `(1 + sink speed / (speed x angle))^2`, the bracket held at 2 | The factor is theory (the spray root's advance); the limit 2 is hand-set |
| A heeled bottom | The lift uses the wet width strip by strip (F23, NACA TN 4187). The friction does not (section 6) | TN 4187 (tank, measured) |

The default board: 2.28 m long, 0.72 m wide (at 1.14 m), 0.32 m at the transom, 0.62 m at 0.6 m, 0.70 m at 0.9 m; nose rocker 0.128 m starting 0.68 m from the tail; 1 degree of vee. Sea water 1025 kg/m3. Sailor 85 kg, rig 9.5 kg, board 7.8 kg (about 1003 N).

The tool: `Game/dev/hull_tow.gd` tows the hull alone at a load, a point where the load rests, speeds and a heel, and finds the trim and height where it balances. The commands are in section 8; the tables are in [data/hull/](data/hull/).

## 2. Planing drag (Phase 4b)

### The game's board against Savitsky's plate and Gourlay's theory

Gourlay and Martellotta (2011) computed an RS:X with 1080 N on it, the weight 0.60 m ahead of the tail. The same load on the game's default board, on Savitsky's flat plate (my copy of his 1964 method, [savitsky_plate.py](savitsky_plate.py)) and Gourlay's own figures 9 and 10:

| Speed | Game's board: trim / wet length / drag | Savitsky plate 0.77 m: trim / wet length / drag | Gourlay Fig. 9 trim / Fig. 10 drag |
|---|---|---|---|
| 8 kn | 12.7 deg / 1.11 m / 192 N | 9.9 / 0.91 / 209 | 9.8 deg / 200 N |
| 10 kn | 9.2 / 1.07 / 164 | 7.4 / 0.87 / 170 | 5.1 / 112 |
| 12 kn | 7.4 / 1.01 / 156 | 5.6 / 0.85 / 148 | 3.1 / 95 |
| 14 kn | 6.1 / 0.96 / 150 | 4.4 / 0.83 / 138 | 2.2 / 87 |
| 16 kn | 5.1 / 0.94 / 149 | 3.5 / 0.83 / 137 | 1.5 / 89 |
| 18 kn | 4.2 / 0.93 / 145 | 2.9 / 0.82 / 142 | 1.1 / 97 |
| 20 kn | 4.0 / 0.87 / 150 | 2.4 / 0.82 / 151 | 0.85 / 110 |
| 22 kn | 4.1 / 0.73 / 150 | 2.0 / 0.81 / 165 | 0.7 / 125 |
| 24 kn | 3.6 / 0.71 / 151 | 1.8 / 0.81 / 181 | 0.55 / 143 |
| 28 kn | 2.8 / 0.69 / 161 | | |

A Savitsky plate as narrow as the board's tail (0.49 m) gives 304, 253, 210, 181, 163, 153, 149, 150, 154 N from 8 to 24 kn and 170 N at 28: the game's tapered board lies between the two plates, as it should.

### The game's hull as a flat rectangle: the clean check

The board made a flat 0.77 m rectangle with no vee and no rocker (`--board.width_m=0.77 --board.tail_width_m=0.77 --board.nose_width_m=0.77 --board.deadrise_deg=0 --board.nose_rocker_m=0`), same load:

| Speed | Game as a plate: trim / wet length / drag | Savitsky | Difference in drag |
|---|---|---|---|
| 8 kn | 8.7 deg / 1.08 m / 144.7 N | 208.7 N | -31 % |
| 10 kn | 6.7 / 0.99 / 137.7 | 169.8 | -19 % |
| 12 kn | 5.3 / 0.92 / 133.0 | 147.7 | -10 % |
| 14 kn | 4.2 / 0.89 / 131.1 | 137.8 | -5 % |
| 16 kn | 3.4 / 0.87 / 133.6 | 136.6 | -2 % |
| 18 kn | 2.8 / 0.85 / 140.4 | 141.5 | -1 % |
| 20 kn | 2.3 / 0.84 / 150.8 | 151.1 | 0 % |
| 22 kn | 2.0 / 0.84 / 164.4 | 164.5 | 0 % |
| 24 kn | 1.7 / 0.83 / 180.9 | 180.9 | 0 % |

**From 18 kn up the game is Savitsky's tank within 1 %.** Below that the game has less drag, down to 31 % less at 8 kn. The reason: the game adds the whole still-water buoyancy of the sunk tail to the planing lift, where Savitsky's formula counts a smaller share of it at low speed. So the plate needs less trim, and less trim is less drag. `BoardConfig.planing_buoyancy_factor` (1.0 today) is the existing lever. It is a gap of more than 20 % at 8 to 10 kn, so by the plan's rule it is recorded for Max: **no change proposed**, because less drag here helps the board over the hump, and the game already planes late (PH16).

### Gourlay's theory against Savitsky's tank

Gourlay's two-dimensional theory gives 95, 87, 89 N at 12, 14, 16 kn where Savitsky's measured plate gives 148, 138, 137 N: 35 to 40 % less. A two-dimensional theory has no water escaping round the sides, so it overstates the lift and needs too little trim. On the ladder a tank measurement beats theory. The game follows Savitsky. Gourlay's text is still useful for what was observed on the water (section 3).

### The game's own sailing state

The 12 kt beam reach with today's sail (24.4 kn): the hull carries 668 N of planing lift and 31 N of buoyancy, 699 N of about 1003 N; the rig's lean, the fin and the air carry the rest. Pitch 2.75 deg, wet length 0.77 m, friction area 0.382 m2, resistance 124.5 N = friction 92.1 + pressure 32.4; the push acts 0.62 m from the tail.

That same load towed (699 N at 0.62 m, 24.4 kn): the game 2.35 deg / 0.71 m / 115.0 N (friction 87.3 + pressure 27.7); Savitsky's 0.50 m plate 1.99 deg / 0.85 m / 126.9 N (102.6 + 24.3). **The game is 9 % below the tank standard at its own sailing state.** So the hull's planing drag is not where the light-wind gap (PH26) comes from.

### Where the push acts

As a share of the wet length ahead of its aft end, the game's push sits at 0.58 to 0.72 up to 20 kn and at 0.85 to 0.89 from 22 to 28 kn. Savitsky's plate never goes beyond 0.75; a flat plate's pressure shape on this tapered tail gives about 0.79. With the existing option `push_at_savitsky_centre` on it is 0.73 to 0.74. That option is F24's and waits for Michiel; this is one more measurement for it, nothing new is proposed.

### Still to read for 4b

Nothing. (Read since: Kato 2008, section 13; Radojčić 2014 and Ghadimi 2016, section 15.)

## 3. The hump (Phase 4a)

The theory: Benzaquen, Darmon and Raphaël (2014), the wave drag of an oval pressure patch moving over water, by its width-to-length ratio and Froude number. My copy: [wave_drag_patch.py](wave_drag_patch.py), which also reads a tow table and compares line by line. It is linear theory for a thin patch: a trend, not a number to set.

The default board towed with 1010 N, the weight 1.10 m ahead of the tail (a sailor standing forward, the board near level), 0.90 m and 0.75 m:

| Speed | Weight at 1.10 m: whole drag (game's wave + pressure part, theory's wave drag) | Weight at 0.90 m: whole drag | Weight at 0.75 m: whole drag |
|---|---|---|---|
| 1 kn | 5.0 N (4.1 vs 0.0) | | |
| 2 kn | 18.8 (15.8 vs 0.0) | | |
| 3 kn | 47.4 (41.1 vs 5.9) | | |
| 4 kn | 83.8 (73.2 vs 53.1) | 118.3 | |
| 5 kn | 105.5 (89.6 vs 74.2) | 113.2 | 157.3 |
| 6 kn | 98.4 (76.4 vs 75.8) | 90.3 | 115.0 |
| 7 kn | 76.8 (48.2 vs 71.8) | 69.8 | 92.5 |
| 8 kn | 64.4 (29.4 vs 66.0) | 63.8 (32.9 vs 81.6) | 89.2 (63.1 vs 97.3) |
| 9 kn | 63.9 (21.0 vs 60.3) | 68.9 | 91.2 |
| 10 kn | 72.5 (21.1 vs 55.2) | 77.7 (31.7 vs 61.2) | 95.3 |
| 12 kn | 96.1 (25.7 vs 43.7) | 98.2 | 110.2 |
| 14 kn | 122.3 (29.7 vs 35.2) | 120.1 | 124.5 |
| 16 kn | 146.7 (33.1 vs 28.5) | 143.6 | 138.6 |

What it says:

- **The peak is right.** The game's 0.09 of the weight at Fr 0.55 lies inside the theory's 0.078 to 0.098 at Fr 0.55 to 0.61.
- **Too much drag when slow.** At 1, 2 and 3 kn the game charges 4, 16 and 41 N of wave drag where the theory has 0, 0 and 6 N. A bell curve has a long tail to the slow side; real wave drag dies away much faster there. A board drifting or pottering along is held back too much.
- **Too little drag between the hump and planing.** At 7 to 12 kn with a flat trim, the game's wave and pressure drag together are a third to two thirds of the theory's wave drag alone. The game's whole drag has a hollow of 64 N (0.063 of the weight) at 8 to 9 kn where the theory would give some 100 to 115 N. Tank-tested hard-chine hulls have 0.10 to 0.14 there (motorboats: a trend only).
- **Where the sailor stands matters a lot.** At 5 kn the drag is 106 N with the weight at 1.10 m and 157 N at 0.75 m; at 14 kn it is the same either way.

What was seen on the water (Gourlay and Martellotta 2011, GPS on RS:X boards, 2.86 m long): the wave drag peaks at Fr 0.5, 5.1 kn for that board. Average sailors stay stuck near hull speed, 4.1 kn. Top sailors pump through and hold 6 to 8 kn, "marginal planing". The planing hump is at 4.8 kn at the most trim, with the sailor in the back straps.

**A proposal, not built:** replace the bell by the theory's curve (zero when slow, a longer fall after the peak), behind a switch. I recommend **not building it yet**, about 60 % sure: (a) it is theory against a hand fit, and no tank test of a board exists; (b) the second gap would add drag at 7 to 12 kn, and the game already planes late (PH16: the onset check is red on purpose, 13.4 kn against the 8 to 10 kn of real boards), so it would move the game away from what is seen on the water unless something else is found first; (c) the first gap (slow speeds) is safe and small, and could be done alone if Max finds drifting too sticky. Radojčić 2014's tank regressions for the hump should be read first. *(12 December: read, section 15. The tank series confirms the second gap, too little drag from 6 to 12 kn, and a cause other than the bell's shape was found for most of it. The slow side, 1 to 3 kn, is below the series' speeds: still theory against a hand fit.)*

## 4. A hard landing (Phase 4c)

The theory: Reinhard, Korobkin and Cooker (2013), section 5: a flat plate at a small angle moving fast forward while it sinks into still water. Read from the page images (equations 5.1 to 5.5); my copy [plate_entry.py](plate_entry.py) reproduces their figure 2a and 2b. With chi = sink speed / (forward speed x angle), the push compared with steady planing on the same wet length:

| chi | Theory | Game (bracket held at 2) | Game without the limit |
|---|---|---|---|
| 0.05 | 0.99 | 1.10 | 1.10 |
| 0.1 | 1.06 | 1.21 | 1.21 |
| 0.25 | 1.30 | 1.56 | 1.56 |
| 0.5 | 1.78 | 2.25 | 2.25 |
| 0.75 | 2.35 | 3.06 | 3.06 |
| 1.0 | 3.00 | 4.00 | 4.00 |
| 1.5 | 4.56 | 5.00 | 6.25 |
| 2 | 6.46 | 6.00 | 9.00 |
| 3 | 11.26 | 8.00 | 16.00 |
| 5 | 24.85 | 12.00 | 36.00 |

chi = 1 at 12 m/s and 3 degrees of trim is a sink speed of 0.63 m/s: a firm landing off a piece of chop.

What it says: with the limit the game stays between 7 % under and 33 % over the theory up to chi = 2, and falls too low beyond (very hard landings). Without the limit it would be 25 to 45 % above the theory everywhere. (Read against the theory alone, the hand-set limit does a reasonable job; the measurements below change that reading up to chi = 1.) The theory's own curve could replace both the formula and the limit; it is two-dimensional (a wide plate) where the game's strips are the slender limit, so again a trend. **No change proposed.** The theory also finds pressure below the air's near the trailing edge, which bears on the suction question (F24, Savitsky 2003).

### The same question against measurements: NACA's flat-plate landings (added 12 December, the other PC)

Smiley's two NACA reports of 1951 were read in full on the other PC (TN 2583 from its text copy, which is run together but readable; TN 2453, the experiments it builds on, fetched from NASA's open archive and read as text and from the pages' pictures).

**The experiment (TN 2453, measured at full model size in the Langley impact basin).** A flat rectangular plate, 1 ft wide and 5 ft long, was landed on smooth water at fixed trims of 6, 9, 12, 15, 30 and 45 degrees, at 25 to 86 ft/s, with the path pointing down by 1.8 to 21 degrees, and also towed in steady planing. Pressures at 19 places on the bottom, the draft, the wet length, the speeds and the whole load were recorded; the load from the accelerometer and the load from adding up the pressures agree (its figure 4).

**What it found.**

- The pressures on a landing plate are those of a steadily planing plate with the same trim and wet length, at the "equivalent planing speed": the forward speed plus the sink speed over the tangent of the trim. Landing and planing pressures along the centreline, scaled that way, fall on one curve at 6, 15 and 30 degrees (its figure 9). In the words of section 4's table: the push goes with `(1 + chi)^2`.
- That is exactly the game's rule below its limit. The game's strips push by the speed of the bottom into the water times the speed at which the spray root runs forward, and each of the two grows by `1 + chi` when the hull sinks.
- The slowing-down of the plate itself changes the pressures by less than the measurements can show (two loadings, one twice as heavy as the other, give the same pressures).
- For wet lengths shorter than 1.5 times the width the pressures are **higher** than that rule, and more so the steeper the path: the water piled up ahead of a short plate also moves forward. A planing board is wet over 1.0 to 1.5 of its width, so it is in that range.
- The range that was tested (its table 1, as chi = tangent of the path's angle over the tangent of the trim): 0.35 to 0.55 and one landing at 1.27 at 6 degrees of trim; 0.2 to 0.8 at 9 to 15 degrees; under 0.7 at 30 and 45 degrees. At the low trims the gauges read low at the pressure's peak (the gauges were too large for it, the report says), so the peak is less sure there than the rest.

**What that changes in this section.** Measured in a tank beats theory on the ladder. Up to chi = 1 the game is not "10 to 33 % above" anything: it is the measured rule, and Reinhard's two-dimensional theory is the one that is low (it has no flow round the sides and a wet length that it solves for itself). The hand-set limit starts at chi = 1, which is where the measurements end (one landing at 1.27). Beyond that nothing in hand is measured: the measured rule carried on would give 6.25, 9 and 16 at chi 1.5, 2 and 3, the game gives 5, 6 and 8, the theory 4.6, 6.5 and 11.3. **Still no change proposed**, and now with a better reason: where there are measurements the game follows them, and where the limit acts there are none. Two things to keep in mind: a landing from half a metre up at 12 m/s and 3 to 6 degrees of trim is chi 2.5 to 5, far beyond every test; and on a board's short wet length the real push is, if anything, higher than the game's.

## 5. Over waves (Phase 4d)

A new option of the reach tool puts one regular wave on the water: `--wave=<length m>,<height m>[,<offset deg>]` (`Game/dev/run_reach.gd`). 18 kt of wind, today's sail, the autopilot sailing.

Close reach (60 degrees), 19.8 kn on flat water. Waves 25 times as long as high:

| Wave length | 1.5 m | 2.5 | 4 | 6 | 8 | 12 | 16 | 24 |
|---|---|---|---|---|---|---|---|---|
| Speed (kn) | 17.7 | 17.4 | 15.4 | 12.9 | 9.9 | 9.4 | 13.0 | 15.5 |

The loss peaks at 8 to 12 m, 3.5 to 5 board lengths, where the board pitches hardest (pitch varies 3.8 to 5.7 degrees).

Waves all 0.20 m high:

| Wave length | 3 m | 4 | 6 | 8 | 12 | 16 | 24 |
|---|---|---|---|---|---|---|---|
| Speed (kn) | 12.0 | 13.2 | 14.4 | 14.3 | 15.4 | 16.5 | 19.0 |

At a fixed height the shortest, steepest waves cost most. **Corrected on 12 December (the other PC), after reading De Luca, Pensa and Pigazzini (2023) in full:** their peak at 2.5 to 3 hull lengths is found at a fixed steepness (their Figure 5 has one curve per length-to-height ratio), not at a fixed height. So the table to set beside it is the first one above, and that one does have a peak, at 3.5 to 5 board lengths. A sailed board that slows down and falls off the plane is still not a model towed at a fixed speed; section 11 tows the hull the tank's way and compares properly.

Beam reach (100 degrees), 29.9 kn on flat water: any wave gives 25.8 to 26.6 kn (11 to 14 % less). The friction area grows from 0.36 to 0.63 to 0.79 m2 and the friction from 127 to 168 to 208 N. The same with 7, 13 or 25 rows in the buoyancy grid, so it is not the grid. This is what led to section 6: part of that extra area is not wet.

De Luca 2023 is read in full: section 11. Hewitt 2011 is read in full: section 14.

## 6. The friction on a heeled bottom (new: F25, built behind a switch, off)

**What was found.** The hull charges friction on the low rail's wet length times the full mean width. But a heeled planing bottom is not wet across its width that far forward: the high rail is dry over `2 b tan(heel) / (pi tan(trim))` more of the length than the low rail. That is NACA TN 4187 (Savitsky, Prowse and Lueders 1958, equation 2), measured on rolled flat plates in a tank. The game already uses exactly this for the lift since F23 (`_wet_width`); the spec says there "the friction area ... unchanged". So the lift knew the high rail was dry and the friction did not.

**How big.** From the game's own reach runs, the area counted against the trapezoid TN 4187 gives:

| Case | Heel | Area counted | Trapezoid | Friction counted, and on the trapezoid |
|---|---|---|---|---|
| 18 kt close reach | 4.9 deg | 0.650 m2 | 0.452 (70 %) | 102.3 N, 71.2 N |
| 18 kt beam reach | 1.9 deg | 0.365 | 0.300 (82 %) | 127.3, 104.7 |
| 12 kt beam reach | 1.9 deg | 0.382 | 0.327 (86 %) | 92.1, 78.9 |

So 14 to 30 % too much friction at 2 to 5 degrees of heel.

**What was built.** `BoardConfig.friction_on_wet_width`, off by default. On, the friction area is the wet span times the mean width (as today) times the share of the outline the water reaches, summed over the lift's own 12 strips (`HullModel._wet_bottom_area`). Off, the game is identical: the reach check's nine lines are the same character for character.

**The tow at a fixed heel** (800 N at 0.62 m, 24 kn; [data/hull/tow_heel_800_at0.62.txt](data/hull/tow_heel_800_at0.62.txt)):

| Heel | Off: area / friction / whole drag | On: area / friction / whole drag |
|---|---|---|
| 0 deg | 0.349 m2 / 86.2 N / 122.8 N | 0.341 / 84.1 / 120.7 |
| 2 deg | 0.390 / 91.3 / 133.4 | 0.344 / 80.5 / 122.7 |
| 5 deg | 0.469 / 109.6 / 159.7 | 0.333 / 77.9 / 128.1 |
| 8 deg | 0.539 / 125.7 / 183.1 | 0.327 / 76.2 / 133.7 |

Off, heeling the board 8 degrees costs 60 N (49 % more drag), nearly all of it friction on a rail that is in the air. On, it costs 13 N, which is the lift's own loss.

**The reach check, before and after** (40 s per case, means over the last 15 s; the full lines are in [data/hull/](data/hull/)):

| Wind, course | Speed off to on | Friction off to on | Area off to on |
|---|---|---|---|
| 12 kt, 60 | 13.3 to 13.5 kn | 63 to 61 N | 0.85 to 0.81 m2 |
| 12 kt, 100 | 24.4 to 24.9 | 92 to 83 | 0.38 to 0.33 |
| 12 kt, 135 | 10.8 to 10.8 | 53 to 53 | 1.09 to 1.10 |
| 18 kt, 60 | 19.8 to 21.1 | 102 to 77 | 0.65 to 0.43 |
| 18 kt, 100 | 29.9 to 30.7 | 127 to 112 | 0.36 to 0.30 |
| 18 kt, 135 | 19.8 to 19.5 (not settled, see below) | 101 to 104 | 0.64 to 0.69 |
| 24 kt, 60 | 21.2 to 22.2 | 105 to 79 | 0.58 to 0.39 |
| 24 kt, 100 | 33.3 to 34.5 | 161 to 138 | 0.38 to 0.30 |
| 24 kt, 135 | 35.9 to 36.8 | 215 to 197 | 0.44 to 0.39 |

The 12 kt beam reach goes from 24.4 to 24.9 kn: toward the 25 kn Max called possible (F3), by a sourced correction and not by a fitted number.

**The one case that is slower, and why.** The 18 kt broad reach is still coming onto the plane when the 40 s end (17 kn at 12 s, 21 kn at 40 s, with either setting), so its mean is a snapshot of an acceleration. With the switch on the board, slow and level with the nose's rocker in the water, has 2 % more area (0.943 against 0.925 m2 at the same 1.57 m wet length), 1.2 N more friction, and planes about a second later. The 2 % is the second, small thing the strips do: the vee's dry front is taken where it really is. Today's rule always takes off a dry front sized on the mean width and the chord's trim; level and slow, with the rails under water, there is no dry front (tow at 10 to 18 kn with the weight forward: +2.2 to +3.8 % area). On a planing board's wide front the dry corners are a little larger than the rule's (-2.3 % at 0.75 m wet). Both are within 4 % when level. **Not checked:** the settled speed of that case; the 120 s run for it was the one the laptop died in.

**The tests.** `Game/tests/unit/test_hull_friction_area.gd`, six tests, 31 asserts, all pass: off = the full width heeled or not; on, a level flat plate is unchanged; on, a plate heeled 2.5, 5, 10 and -5 degrees wets TN 4187's trapezoid within 5 %; the friction follows the area and the lift is untouched; the shipped board level within 3 % on a short and a long wet length; the shipped board heeled 5 degrees wets between 40 and 67 % of what is counted today.

**Recommendation to Max: turn it on, once the checks below have run on the other PC. About 75 % sure it is right.** For: it is a tank measurement, the same one the lift already uses, so the model becomes consistent with itself; nothing is fitted. Against, and the reason for 75 and not 95: TN 4187 measured plates at steady heel, and the game's board also meets waves across its width (the strips handle that the same way, but nothing measured covers it); and a faster close reach changes what the AI fleet and the validation's targets see. **Still to run before it can be switched on:** `tools/test.sh validation`, `tools/matrix.sh`, `python tools/video/reality_check.py`, the realism suite, and the 18 kt broad reach for 120 s.

**The checks have run (12 December, the other PC), and the recommendation changes: leave it off for now. About 75 % sure.** All numbers are in [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md), step 2; the summary:

- *Nothing breaks.* All 1434 tests with the switch on: the same 7 known reds, no new one. `tools/matrix.sh`: the same two falls (the 24 kt gybes) both ways. The reality check: the same 3 of 10 strict rows both ways.
- *Flat water gets faster, as section 6 said.* Every planing reach 2 to 7 % (0.5 to 1.5 kn); the 18 kt broad reach is settled at 120 s (32.1 to 33.0 kn), so the laptop's one slower case was the snapshot it was thought to be. The flat-water bounce on the 18 kt close reach goes away (section 12).
- *But the game is already faster than the validation's speed bands*, by 16 to 33 % (`test_polar_sweep`, a known red), and the switch adds 2.5 to 6 % on top.
- *And on Sotavento's short sea the board sails worse with it.* Ten rides, nine starts each, off and on ([data/hull/realism_9starts_friction_switch_off_vs_on.txt](data/hull/realism_9starts_friction_switch_off_vs_on.txt), made by [tools/compare_realism_runs.py](tools/compare_realism_runs.py)). What is firm, over the 72 Sotavento rides: the friction is lower as intended in all eight rides (for example 95 to 76 N, 137 to 96 N), and yet the board spends less time on the plane (5.3 points of the ride less, give or take 1.6) and averages 0.7 kn less (give or take 0.4). While planing it is slower in seven of the eight rides (17.3 to 16.9, 21.1 to 19.4, 16.1 to 15.5 kn ...) and its pitch swings more in six of the eight (spread 4.0 to 5.6, 6.9 to 8.7 degrees ...). On flat water and the open water's waves it is the other way round, as expected: faster (32.5 to 32.9 and 26.0 to 27.1 kn while planing) and steadier.
- *The falls: probably more in a medium wind, not proven.* Over all 90 rides the falls go from 69 to 80, which is inside chance (30 rides with more falls, 22 with fewer, 38 the same; sign test p = 0.33). The first three starts had pointed at Sotavento in 20 to 25 kt. On the six fresh starts of those four rides the falls go from 7 to 16 (9 rides with more, 3 with fewer, 12 the same; p = 0.15; 0.38 more falls per ride, give or take 0.18): about two standard errors, so likely real but not shown. Sotavento at 28 to 35 kt: 31 to 31 on the fresh starts. Flat water and the open water's waves: 11 to 9. The falls are of the kind already known (the board in the air over a crest, it heels 25 to 45 degrees, the sailor goes off to leeward); there is no new kind.
- *Why the board planes less on the short sea is not understood.* What is measured: with the switch on the friction follows the wet width, so on a short sea it changes with every wave where it was nearly constant before. Whether that, or the lost nose-down pull of the friction (it acts below the centre of mass), is the cause has not been separated.

So: the correction itself stands (a tank measurement, nothing fitted, the tests pass), but switching it on today would make the game faster on flat water, where it is already too fast, and slower and rougher on short waves. **It should go on together with two other things, not before them:** whatever is decided about the low drag at 8 to 12 kn (H3, and section 13), and the pilot holding the trim over short waves (the autopilot work this branch leads to). Then these same checks again; the tools are ready (`tools/h1_checks.sh`, `tools/compare_realism_runs.py`).

## 7. The other parts of Phase 4

- **4e, the bottom's shape** (Matveev 2024, the one study of modern windsurf bottoms): paywalled, for Max to get. Skipped until then; the surfboard CFD papers are a trend at best.
- **4f, the centre of pressure by speed** (Tuck and Dixon 1989, read on 11 December; written up on 12 December on the other PC with `tools/push_centre_by_speed.py` on the tow tables of section 2). The measure is the wet length over the distance from the wet part's aft end to where the push acts (Tuck and Dixon's l_W / l_P; 1.33 is three quarters of the way forward, 2.0 the middle):

  | Speed | The game as a flat plate | Savitsky's plate (measured, deep water) | The game's default board | Tuck and Dixon's theory at the same load number C_F |
  |---|---|---|---|---|
  | 8 kn | 1.59 | 1.59 | 1.72 | 1.53 (C_F 0.17 to 0.23) |
  | 12 kn | 1.43 | 1.42 | 1.56 | 1.52 |
  | 16 kn | 1.39 | 1.38 | 1.49 | 1.51 |
  | 20 kn | 1.37 | 1.36 | 1.39 | 1.51 |
  | 24 kn | 1.35 | 1.35 | 1.15 | 1.50 (C_F 0.03 to 0.04) |

  As a plate the game puts the push where Savitsky measured it, to 0.01 at every speed: the triangle of step 5 in `_apply_planing_lift` does what it was built for. The default board is 0.02 to 0.05 of the wet length further aft than the plate up to 20 kn and jumps forward from 22 kn (section 2, point H5). Tuck and Dixon's curve moves the same way as Savitsky's (toward the middle as the load grows against the speed), but a planing board lives at the lightest end of their figure (C_F 0.03 to 0.23 of a scale that runs to 2), where their curve is flat at 1.50 to 1.53. So their theory, made for a board on a film of water, neither confirms nor contradicts anything here. **No change proposed; 4f is closed.**
- **The planing onset with the wind rising and falling** (does the board stay planing below the wind it needed to start?): the tool is built and the answer is yes, by about 3 knots of wind. Section 13.

## 8. How to repeat the measurements

Set `GODOT` first (CLAUDE.md). All from the repo root.

```
# The tow tables of sections 2 and 3
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=1080 --at=0.60 --speeds_kt=8,10,12,14,16,18,20,22,24,28
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=1080 --at=0.60 --speeds_kt=8,10,12,14,16,18,20,22,24 --board.width_m=0.77 --board.tail_width_m=0.77 --board.nose_width_m=0.77 --board.deadrise_deg=0 --board.nose_rocker_m=0
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=1010 --at=1.1 --speeds_kt=1,2,3,4,5,6,7,8,9,10,12,14,16

# Savitsky's plate, the plate entering the water, the hump against the patch theory
python -I Documentation/reports/science/savitsky_plate.py --load=1080 --at=0.60 --beam=0.77 --speeds_kt=8,10,12,14,16,18,20,22,24
python -I Documentation/reports/science/plate_entry.py
python -I Documentation/reports/science/wave_drag_patch.py Documentation/reports/science/data/hull/tow_default_1010_at1.1.txt

# Section 6: the heel tow and the reach check with the switch
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=800 --at=0.62 --speeds_kt=20,24 --heel=5 --board.friction_on_wet_width=1
tools/reach_check.sh
tools/reach_check.sh --board.friction_on_wet_width=1

# Section 5: one wave, and the whole sweep
tools/reach_check.sh --winds=18 --twas=60 --wave=8,0.32
Documentation/reports/science/tools/wave_sweep.sh 25
```

The small helpers in [tools/](tools/): `hull_state.py` (the hull's state from a reach CSV), `heel_area.py` (the counted area against the trapezoid), `reach_series.py` (a reach CSV in 4 s steps), `pdf_text.py` and `pdf_page.py` (a PDF's text, or pages as pictures; they need pypdf and PyMuPDF).

## 9. For Max: the gaps and what I recommend

| # | What | Options | Recommended | How sure |
|---|---|---|---|---|
| H1 | Friction on a heeled bottom's dry rail (section 6) | (a) switch on now, (b) leave off until H3 and the pilot's trim over short waves are done, then check again | (b): the checks have run, see the end of section 6 | 75 % |
| H2 | The hump's shape (section 3) | (a) leave, (b) only the slow side (less drag at 1 to 3 kn), (c) the theory's whole curve | (a): the fast side's gap has another cause (H6); the slow side only if Max finds drifting too sticky | 65 % |
| H3 | The game's plate has 10 to 31 % less drag than Savitsky's at 8 to 12 kn (section 2) | (a) leave, (b) lower `planing_buoyancy_factor` | (a): two thirds of this gap is H6's missing pull, not the factor. With the pull on, a factor of 0.6 to 0.7 fits Savitsky's trim and drag together (section 15), but the factor has known costs (the bounce of section 12) | 70 % |
| H4 | The limit on a hard landing (section 4) | (a) leave, (b) the theory's curve | (a): NACA's landing tests confirm the game's rule up to where the limit starts; beyond it nothing is measured | 80 % |
| H5 | The push's centre at 0.85 to 0.89 above 22 kn (section 2) | belongs to F24's option, which waits for Michiel | pass the numbers on | |
| H6 | The buoyancy's pull aft behind a dry tail (section 15; `dry_transom_drag`, built, off; **taken on 13 December 2026, on**, see section 15's end) | (a) switch on now, (b) leave off until the light-wind power (the sail in light wind, pumping) is looked at, then switch on together, (c) never | (b): the physics is the model's own standard (Savitsky) and the plate check supports it, but by itself it makes the late planing (PH16) and the weak light wind (PH26) a little worse, and on a strong-wind short sea the board is off the plane more (7 points; falls unchanged); Max's answers to section 13's questions would settle how soon | 70 % that it belongs in the game, 60 % for waiting |

None of these explains the light-wind gap (PH26) by itself. H1 helps a little (the 12 kt beam reach 24.4 to 24.9 kn). H6 goes the other way: the hull was too slippery on the way onto the plane, so the light-wind weakness lies in the sail and the sailor more than was thought.

## 10. Still open in Phase 4

(12 December, the other PC: point 1 is done, see [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md); De Luca of point 2 is done, section 11; sections 11 and 12 are new.)

1. ~~The checks for H1 that the laptop could not run.~~ Done: the end of section 6.
2. ~~De Luca 2023~~ (section 11) and ~~Kato 2008~~ (section 13) are read and written up. ~~Hewitt 2011~~ too (section 14), and ~~Radojčić 2014~~ (section 15). ~~Smiley's TN 2583~~ and the experiments behind it (TN 2453) too, section 4. ~~Ghadimi 2016~~: section 15. (The PDFs can be read on this PC without installing anything: `pdftotext` and `tools/pdf_page_png.ps1`.) **The reading list of Phase 4 is done.**
3. ~~4f written up against Tuck and Dixon's figures.~~ Done: section 7.
4. ~~A tool for the planing onset with the wind rising and falling.~~ Done: section 13.
5. ~~`run_reach.gd` prints "flat water" when `--wave` is given.~~ Fixed.
6. Then the plan's Phase 2 (the sailor), 3 (pumping), 5 (the fin) and 6 (the wrap-up).

## 11. The hull towed through waves, the way a tank does it (added 12 December, the other PC)

**Why.** Section 5 sailed the board over waves and looked at the speed it lost. A tank does something cleaner: it tows the model at a fixed speed, lets it rise, fall and pitch freely, and reads the towing force. De Luca, Pensa and Pigazzini (2023) did that with two planing hulls. To set the game beside them the game's hull has to be towed the same way.

**The tool:** `Game/dev/hull_tow_waves.gd` (its header has the options). A rigid weight rests on the hull at one point; the hull is held on its course at the towing speed; the buoyancy and the hull models run substep by substep in the order `WindsurferSim.step` runs them. The mean backward force over 30 wave meetings, less the same on flat water, is the extra drag of the waves. Three checks of the tool itself:

- It meets the waves as often as theory says (deep-water waves met at the towing speed): equal to 0.01 Hz in every run.
- On flat water it settles where the still tow of section 2 (`hull_tow.gd`) finds the balance: 1003 N at 0.80 m, 8.55 kn: 79.0 N and 4.75 degrees against 79.2 N and 4.76.
- The answers do not depend on the time step: 3 substeps (the game's) and 12 give the same bounce (section 12) within 2 %.

**What De Luca measured** (page numbers of the paper; the numbers in their figures could not be read off on this PC, which has no PDF renderer yet, so only what the text states is used):

- Two hulls of the Naples series, 1.44 m on the waterline, 26.5 and 20.9 kg, pitch radius of gyration 0.25 of the length, towed at 3.5 and 4.5 m/s: Froude numbers on the length of 0.93 and 1.20 (p. 3). Head waves from 1/100 to 1/20 steep; 1/50 is the reference.
- The mean extra drag has one peak, at the same wave length for every steepness: 2.5 hull lengths at the lower speed, 3.0 at the higher (p. 5). The hull's slenderness does not move it.
- Worked out here from their numbers: those two peaks are one and the same meeting frequency, 1.63 and 1.64 Hz. That is their own explanation (p. 5: "the same encounter/critical frequency is reached with longer waves when traveling at a higher speed"), and the arithmetic confirms it.
- At 1/50 the peak is about 70 % (the wider hull) and 80 % higher at the higher speed; at 3.0 lengths the extra drag is 88 and 118 % higher (p. 6). (The paper calls the speed step "18 %"; its two speeds differ by 29 %.)
- The extra drag grows faster than the wave's height, and follows the bow's accelerations more than the heave or the pitch; its peak is at shorter waves than the motions' peak (p. 6).

**The game's hull at the same two Froude numbers** (8.55 and 11.03 kn for the 2.28 m board), 1003 N on it, the same radius of gyration. Two set-ups that run steady on flat water at both speeds: the hull as a flat plate 0.60 m wide with the weight at 0.80 m (trim 5.7 and 4.7 degrees), and the default board with the weight forward at 1.00 m (trim 1.0 degree). The default board with the weight at 0.80 m bounces by itself at 11 kn (section 12), so it has no clean flat-water drag to take off. The extra drag in N, and in brackets as the usual number without units (over rho g amplitude^2 width^2 / length):

*The flat plate, weight at 0.80 m* ([data/hull/wavetow_plate060_at0.80_ratio100.txt](data/hull/wavetow_plate060_at0.80_ratio100.txt), `_ratio50`, `_ratio25`):

| Wave length / board length | 1/100: 8.6 kn | 11.0 kn | 1/50: 8.6 kn | 11.0 kn | 1/25: 8.6 kn | 11.0 kn |
|---|---|---|---|---|---|---|
| 1.0 | -2 | -3 | 3 (3.6) | 1 (0.9) | 42 (12.7) | 32 (9.9) |
| 1.5 | -1 | -3 | 21 (11.1) | 23 (12.2) | 92 (12.4) | 52 (7.1) |
| 2.0 | 1 (1.0) | -2 | 39 (11.7) | 51 (15.5) | 153 (11.6) | 120 (9.1) |
| 2.25 | 2 (2.4) | -1 | 33 (7.9) | 60 (14.4) | 151 (9.0) | 182 (10.9) |
| 2.5 | 6 (4.6) | 1 (0.9) | 32 (6.3) | 39 (7.6) | 167 (8.1) | 230 (11.1) |
| 2.75 | 10 (6.1) | 4 (2.5) | 39 (6.3) | 27 (4.3) | 171 (6.9) | 256 (10.3) |
| 3.0 | 13 (7.1) | 7 (3.9) | 47 (6.4) | 36 (4.8) | 126 (4.2) | 262 (8.8) |
| 3.5 | 22 (8.7) | 17 (6.6) | 65 (6.4) | 52 (5.1) | 143 (3.5) | 246 (6.1) |
| 4.0 | 30 (8.9) | 29 (8.8) | 79 (6.0) | 65 (4.9) | 158 (3.0) | 188 (3.6) |
| 5.0 | 30 (5.9) | 33 (6.4) | 80 (3.9) | 84 (4.0) | 183 (2.2) | 162 (2.0) |
| 6.0 | 27 (3.6) | 24 (3.3) | 63 (2.1) | 71 (2.4) | 193 (1.6) | 181 (1.5) |

Flat-water drag: 80.2 N at 8.6 kn, 99.0 N at 11.0 kn. At 1/50 the pitch swings 7.7 degrees each way at 2.0 lengths (8.6 kn) and 9 to 11 degrees from 2.0 to 2.5 lengths (11.0 kn), then drops to 4 and climbs again to 12 degrees at 6 lengths.

*The default board, weight forward at 1.00 m* (`data/hull/wavetow_default_at1.00_ratio*.txt`): no peak at all. The number without units falls steadily from 8 to 16 at one board length to 1 to 4 at six, at every steepness and both speeds. A board trimmed to 1 degree meets every wave with its nose rocker; nothing like the tank's model.

**What agrees with the tank (trends; rule 5: motorboats give trends, not numbers):**

1. There is a peak: the extra drag, counted the tank's way, is largest for waves a few board lengths long and falls off on both sides. The plate: 2.0 to 4.0 lengths, depending on the steepness; the tank: 2.5 to 3.0.
2. At the tank's reference steepness the peak moves to longer waves and grows at the higher speed: from 2.0 to 2.0 to 2.25 lengths and by a third (11.7 to 15.5), where the tank has 2.5 to 3.0 and 70 to 80 %. The same direction, smaller steps.
3. In the smallest waves (1/100) the extra drag is largest where the bow's up-and-down acceleration is largest (4 board lengths: 0.8 g at 8.6 kn, 2.0 g at 11 kn, root mean square), one step before the pitch's largest swing (5 lengths). That is the tank's order: the drag follows the bow's accelerations, and peaks at shorter waves than the motions. In steeper waves the game adds a second hump at 2 lengths that the bow's acceleration does not show (point 4).

**What does not:**

4. **The game's peak moves with the steepness** (4 lengths in the smallest waves, 2 at 1/50, 1 to 2.75 at 1/25), where the tank has one wave length for every steepness. In small waves the game's hull answers smoothly; in steeper ones it is kicked into the bounce of section 12, and that bounce has its own frequency.
5. **In long waves the game's hull pitches far more than the wave slopes.** A hull on waves much longer than itself follows the water: its pitch swings about as far as the wave's own slope. The plate swings 2.4 to 4.2 times the slope at five and six board lengths (12.6 degrees each way at 1/50, where the wave slopes 3.6 degrees). The waves meet it there 0.66 to 0.87 times a second, and that is the bounce's own frequency.
6. At 3.0 lengths and 1/50 the plate's extra drag is 23 % lower at the higher speed (47 to 36 N); the tank's is 88 to 118 % higher. The plate's peak lies at shorter waves than the tank's, so 3.0 lengths is on the far side of it.

So over waves the game's hull has the tank's main trend (a peak a few lengths long that moves out and grows with speed), and one thing of its own: a slow bounce that waves excite too easily. Section 12 is about that bounce. **Nothing changed in the game.**

To repeat:

```
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow_waves.gd -- --speeds_kt=8.55,11.03 --lengths_m=2.28,3.42,4.56,5.13,5.70,6.27,6.84,7.41,7.98,9.12,11.40,13.68 --ratio=50 --at=0.8 --board.width_m=0.6 --board.tail_width_m=0.6 --board.nose_width_m=0.6 --board.deadrise_deg=0 --board.nose_rocker_m=0 --board.tail_rocker_m=0
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow_waves.gd -- --speeds_kt=8.55,11.03 --lengths_m=2.28,3.42,4.56,5.13,5.70,6.27,6.84,7.41,7.98,9.12,11.40,13.68 --ratio=50 --at=1.0
python -P Documentation/reports/science/tools/wave_encounter.py <reach csv> ...      # the sailed runs of section 5: how often the board meets the wave, how far it pitches
```

## 12. The bounce on flat water (porpoising), against the tank's limit (added 12 December, the other PC)

**What was seen.** Towed on flat water with a rigid weight (`hull_tow_waves.gd --calm=1`), the default board with 1003 N at 0.80 m from the tail does not run steady between 8.6 and 20 kn: its pitch swings 0.4 to 4.5 degrees each way, 0.7 to 1.1 times a second, and never dies out ([data/hull/wavetow_calm_default_at0.80.txt](data/hull/wavetow_calm_default_at0.80.txt)). A planing hull that rocks by itself on flat water is porpoising. Tanks have measured where it starts: above a limit trim that falls as the hull gets lighter for its speed (Day and Haag 1952, in Savitsky 1964, figure 21; the game computes it as `HullModel.critical_trim_deg` and steers nothing with it: spec F22). The spec's F22 ends: "it is not known whether the chart or the model is nearer a real board". This section measures the model's own limit, which nobody had.

**Not the tool, not the grid, not one switch.** The bounce is the same with 12 substeps as with 3. It is there with a finer buoyancy grid (13 and 25 rows), without the hard landing's factor (`spray_root_factor_max` 1), with a lag on the lift, with the push at Savitsky's centre, with less planing buoyancy (worse), with a lighter or heavier pitch inertia (radius of gyration 0.15 to 0.35 of the length: smaller or larger swing, still there), and with the weight 0.30 m higher. What does decide it is **where the weight rests**: at 1.00 m the board trims to 1 degree and runs dead steady at every speed; at 0.60 m it trims to 8 to 11 degrees and bounces hard, as the tank's limit says it should there.

**The clean test: the hull as a flat plate** (0.60 m wide rectangle, no vee, no rocker: the shape the tank's models had), 1003 N, the weight moved aft in steps of 5 cm until the bounce starts ([data/hull/wavetow_calm_plate060_by_weight_place.txt](data/hull/wavetow_calm_plate060_by_weight_place.txt)):

| Speed | The load number x = sqrt(C_L / 2) | The game's plate: last steady trim to first bouncing trim | The tank's limit (Day and Haag, flat bottom) |
|---|---|---|---|
| 10 kn | 0.320 | 7.0 to 7.6 deg | 9.3 (the chart ends at 0.30) |
| 12 kn | 0.267 | 5.3 to 5.8 | 7.5 |
| 14 kn | 0.229 | 4.2 to 4.4 | 5.0 |
| 16 kn | 0.200 | 3.3 to 3.5 | 3.8 |
| 18 kn | 0.178 | 2.7 to 2.8 | 2.8 |
| 20 kn | 0.160 | 2.2 to 2.3 | 2.05 |
| 24 kn | 0.134 | 1.58 to 1.62 | 1.17 |
| 28 kn | 0.114 | 1.20 | 0.76 (below the chart, which ends at 0.13) |

(From the braked start. Dropped in at 4 degrees the bounce starts 0.1 to 1.4 degrees lower: there is a band where the plate can run steady or bounce, depending on how it got there. Hewitt, Balmforth and McElwaine 2011 found such a band for a paddle skipping on a stream, though at much steeper angles and by another mechanism: section 14.)

**What it says.**

- **The game's hull has a porpoising limit, and as a plate it is the tank's within about a quarter over the chart's whole range:** 25 % low where the hull is slow and heavy (10 to 12 kn), right at 16 to 18 kn, 10 to 40 % high where it is fast and light (20 to 24 kn). Nothing in the model is fitted to that chart; the limit comes out of the strips. This answers F22's open question for the chart's range: the model is near the chart. It is a point for the hull model, like the plate's drag of section 2.
- A fit of the game's own limit, for later use: about `7.3 x (x / 0.32)^1.75` degrees (within 0.3 degrees of every row above).
- **The default board bounces at lower trims than the plate.** At 11 kn it bounces at 3.5 degrees where the plate is steady to 5.3 and more. Its bottom is not a plate: the nose's rocker starts 0.68 m from the tail, and at 11 to 16 kn the wet part is 1.5 to 1.6 m long, so more than half of the wet bottom is on the rocker. A bottom with rocker lifts less than a flat one at the same trim (the hull model's own rule for convex buttocks, after Savitsky 1964 and Savitsky and Brown 1976), and its wet front sits on a slope that grows forward. Which of the two lowers the limit, and whether a real board's rocker does the same, is not measured: no tank test of a board's porpoising exists.
- **The sailed board rides on that limit.** On the 18 kt close reach (19.8 kn, flat water, steady wind) the board's pitch swings 0.8 degrees each way at 1.2 Hz and does not die out (the laptop's CSV; `tools/wave_encounter.py` and the reach check's pitchSD column, 0.33 degrees). Its trim there is 2.4 to 2.6 degrees at x of about 0.17, where the chart's limit is 2.4. The broad reach bounces 1 degree each way while it gets onto the plane and settles once it is fast. With H1's switch on the close reach's bounce is gone (0.33 to 0.00, [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md)).
- **Over waves the same bounce is what the hull does too much of** (section 11, points 4 and 5).

**What this is not.** A rider is not a rigid weight: the legs give, the rig presses on the mast foot, and the pilot trims. The towed bounce says what the hull does by itself, and where the rider and the pilot have to keep the trim to stay out of it. It does not say the sailed game bounces everywhere between 9 and 20 kn; the reach check shows where it does.

**Proposals, nothing built:**

1. *For the pilot (the autopilot and the player's helper), not the physics:* keep the trim under the hull's own limit while getting onto the plane and on the close reach. F22 tried a trim target under the chart's limit and reverted it, because the chart is far too low for this hull above 20 kn (1.2 degrees at 24 kn where the game's hull is steady to 1.6, and the extrapolation below the chart falls to 0.5). The game's own limit, measured above, is the number to try instead. This is the first thing to take up when the autopilot is next worked on.
2. *For the physics, a question and not yet a proposal:* the limit is 25 % low at 10 to 12 kn. The lever would be the share of the still water's buoyancy a planing bottom keeps (section 2 found the same speeds 10 to 31 % low in drag for the same reason), but `planing_buoyancy_factor` below 1 makes the towed bounce worse, not better, so that is not it. Not understood yet; left open.
3. *For Max:* does a real slalom board ever rock by itself on flat water while it gets going, or on a close reach? If it never does, the sailed bounce on the close reach is something to remove (H1 does part of it).

## 13. Getting onto the plane and coming off it, with the wind rising and falling (added 12 December, the other PC)

**The tool:** `tools/reach_check.sh --twas=90 --ramp=<low kt>,<high kt>,<seconds per knot>[,<hold s>]` (the new `--ramp` of `Game/dev/run_reach.gd`). One ride on flat water: the wind is held low, rises slowly, is held high, falls back as slowly and is held low again. The autopilot holds the angle; it does not pump. The tool prints the board's speed, planing share, trim and wet area per knot of wind, rising beside falling, and where the board has settled at the end of each hold.

**What the game does** (default gear: the 8.0 m2 sail, an 85 kg sailor, the default board; (Corrected 13 December 2026: the game's runs here use the sim's default gear, the 8.0 m2 sail and an 85 kg sailor (`config/sail_default.tres`, `config/sailor_default.tres`), not the 6.5 m2 and 75 kg written before. The power for the weight is close (0.094 against 0.087 m2 per kg), so Max's answers fit both.); beam reach; [data/hull/onset_ramp_beam_reach_by_rate.txt](data/hull/onset_ramp_beam_reach_by_rate.txt)):

| Wind | Board speed, wind rising | Board speed, wind falling | Planing share, rising and falling | Wet area, rising and falling |
|---|---|---|---|---|
| 6 kt | 3.1 kn | not settled (8.4, 7.5, 6.2 kn at 30, 60, 120 s per knot) | 0.01, falling away | 1.37, 1.2 m2 |
| 7 kt | 3.5 kn | 9.8 kn | 0.01, 0.31 | 1.37, 1.11 m2 |
| 8 kt | 4.0 kn | 11.9 kn | 0.01, 0.40 | 1.37, 1.04 m2 |
| 9 kt | 4.8 kn | 13.9 kn | 0.05, 0.49 | 1.32, 0.96 m2 |
| 10 kt | the jump (12.0, 14.2, 15.5 kn at 30, 60, 120 s per knot) | 17.1 kn | 0.53, 0.67 | 0.86, 0.70 m2 |
| 11 kt | 20.2 kn | 20.6 kn | 0.68, 0.69 | 0.51, 0.48 m2 |
| 12 kt | 23.1 kn | 23.3 kn | 0.66, 0.66 | 0.40, 0.39 m2 |
| 13 kt | 24.3 kn | 24.4 kn | 0.66, 0.66 | 0.38, 0.38 m2 |

(The middle columns are the ramp at 60 s per knot. At 30 and 120 s per knot the falling speeds from 7 kt up are the same within 0.2 kn, so they are steady states and not a board still slowing down.)

- **Between 6.5 and 9.7 kt of wind the game has two steady states.** Coming from below the board sails in the water at 3 to 5 kn. At 9.7 kt of wind it jumps (9.7 at 120 s per knot, 9.8 at 60, 10.1 at 30, 10.8 at 10: the slower the ramp, the nearer the true edge) and within a knot of wind it does 15 to 20 kn. Coming from above it stays on the fast side: 13.9 kn at 9 kt, 11.9 at 8, 9.8 at 7.
- **The fast side ends between 6.0 and 6.5 kt of wind.** Held for 300 s after the fall ([data/hull/onset_fast_branch_low_end.txt](data/hull/onset_fast_branch_low_end.txt)): 10.7 kn at 7.5 kt, 9.6 kn at 7.0 kt, 8.5 kn at 6.5 kt, each steady (the same 25 s earlier); at 6.0 and 5.5 kt the board is back at 3.0 and 2.8 kn. So the band is 3.2 kn of wind wide, and the board drops out once its own speed is under about 8.5 kn.
- **That last number agrees with the one real figure in hand:** "a planing board drops off the plane below about 8 kn" of board speed (The Windsurf Loop, 2015; already the source of `test_polar_sweep`'s onset band).
- **Below 9 kt of wind the fast side is not planing by the game's own measure.** The water's lift carries 24 to 49 % of the weight, 1.0 to 1.1 of the bottom's 1.37 m2 is wet, the trim is 3.5 to 4.2 degrees. The board does 1.3 to 1.5 times the wind's speed half sunk.
- **Variants** ([data/hull/onset_ramp_variants.txt](data/hull/onset_ramp_variants.txt), 60 s per knot): a 65 kg sailor with a 6.0 m2 sail jumps at 9.5 kt; at 110 degrees off the wind the jump comes later, 10.5 kt, and the fast side ends between 6 and 7 kt; the friction switch of section 6 changes nothing here (9.8 kt, 9.7 kn at 7 kt).

**Against Kato (2008).** Kato's paper (Japan Society of Mechanical Engineers, sports engineering symposium, Akita, November 2008; in Japanese, read from the text copy) is a calculation, not a measurement: the balance of forces and moments on sail, board, fin and sailor, solved for a 6 m2 sail, a 65 kg sailor and a board 0.6 m wide of 8 kg. What it finds on a beam reach:

- At 5 m/s of wind (9.7 kn) the board never passes the wind's speed and the water's lift never passes the buoyancy; at 5.5, 6 and 7 m/s it does both. So the wind that starts the planing lies between 9.7 and 10.7 kn. The game with Kato's sailor and sail (on its own default board): 9.5 kn.
- With the wind rising slowly the speed creeps up and then jumps to the planing speed; with the wind falling it stays on the planing side down to a lower wind and then drops back: "a jump with hysteresis", which Kato says is close to what one feels when a gust arrives (his figure 9). His reason for the jump: the drive grows slowly, but once the board lifts, the trim falls, and with it the pressure drag and the wet area. The game shows the same thing for the same reason (the table's trim and area columns).
- His figure 9, read off the page's picture (to about 0.05 m/s of wind and 0.3 m/s of board speed; the page rendered with `tools/pdf_page_png.ps1`): with the wind rising the board does 3.1 m/s (6 kn) in 4.5 m/s of wind and 4.0 m/s (7.8 kn) in 5.3 m/s (10.3 kn), where it jumps to 9.8 m/s (19 kn); it reaches 12.6 m/s in 6.5 m/s of wind. With the wind falling it stays on the planing side down to 4.95 m/s of wind (9.6 kn), still doing 8.2 m/s (16 kn), and there drops to 3.8 m/s (7.4 kn). **His band is 0.35 m/s wide: 0.7 kn of wind.**

| | Kato's calculation (65 kg, 6 m2) | The game (65 kg, 6.0 m2 on the default board) | The game, default gear |
|---|---|---|---|
| Wind at the jump onto the plane | 10.3 kn | 9.5 kn | 9.7 kn |
| Board speed just before and after the jump | 7.8 and 19 kn | 5.8 and about 16 kn | 4.8 and about 15 kn |
| Wind at which the fast side ends | 9.6 kn | between 6 and 7 kn | between 6.0 and 6.5 kn |
| Board speed there | 16 kn | about 8 to 9.6 kn | 8.5 kn |
| Width of the band | 0.7 kn | about 3 kn | 3.2 kn |

  The jump onto the plane sits within a knot of Kato's. The difference is the way down: Kato's board leaves the fast side while it is still planing at 16 kn; the game's slides on down to 8.5 kn, half sunk, before it lets go, so its band is four to five times as wide.

A caution: Kato builds on Savitsky's plate and a friction line, as the game does. The agreement shows the game's balance behaves like an independent calculation of the same kind. It is not a measurement of a board.

**What is not known, and a question for Max.** Nothing in hand says at what wind a real board with this gear gets going, or how far the wind may drop before it falls back. I suspect the game's fast side reaches too far down (a board holding 9.6 kn in 7 kt of wind, half sunk). Kato's calculation points the same way (a band of 0.7 kn against 3.2), but it is a calculation; so this is an estimate, not a measurement. It would fit H3: at 8 to 12 kn the game's hull has 10 to 31 % less drag than Savitsky's plate (section 2). The existing lever moves the low end and nothing else: with `planing_buoyancy_factor` at 0.85 the fast side still lives at 7 kt (8.7 kn); at 0.7 it ends between 7 and 8 kt; the jump stays at 9.9 to 10.0 kt and from 11 kt up nothing changes. But a lower factor makes the flat-water bounce of section 12 worse, so it is not a free change.

*The question:* on flat water with a 6.5 and about 75 kg, without pumping, (a) at what wind do you get planing on a beam reach, (b) once planing, how far can the wind drop before you fall off, and (c) does a board hold 9 to 10 kn in 7 kt of wind? The answers decide H3.

**To repeat:**

```
tools/reach_check.sh --twas=90 --ramp=6,13,60,60                                   # the table (4 minutes)
tools/reach_check.sh --twas=90 --ramp=6.5,13,60,300                                # the long hold at 6.5 kt
tools/reach_check.sh --twas=90 --ramp=6,14,60,60 --board.planing_buoyancy_factor=0.7
```

## 14. Skipping (Hewitt, Balmforth and McElwaine 2011), and the check it suggests (added 12 December, the other PC)

**The paper** (*Continual skipping on water*, J. Fluid Mech. 669, 328 to 353; read in full from the text copy). A tank experiment: a flat rectangular paddle on a pivoted arm 0.35 m long rests on a thin fast stream (about 5 mm deep, 0.6 to 1.2 m/s, in a channel 0.1 m wide). The arm lets the paddle rise and fall; its angle to the water is fixed, from 24 degrees (the shallowest they used) to 70 and more. The weight on the paddle is the thing they vary.

What they measured:

- A heavy paddle or a slow stream: it planes steadily, with a foaming wedge of water piled up ahead of it. A light paddle or a fast stream: it bounces off the water again and again, with a fixed height and rhythm, for as long as the stream runs.
- The weight at which the bouncing starts grows with the square of the stream's speed (their figure 10b). So what decides it is the weight over the speed squared, the same load number that Day and Haag's chart of section 12 is drawn against.
- Between the two there can be a band where both happen, depending on how the paddle was put in. It is widest for paddles at 40 to 70 degrees and for wide ones; at shallower or steeper angles there was little or none.
- Each bounce leaves the water faster than it came in. A lift that depends only on how deep the paddle sits cannot do that (it acts as a spring and gives back what it took). Their explanation: the wedge of water ahead of the paddle takes time to build and to fall, so the wet length lags behind the depth, and that lag feeds the bounce from the stream's forward motion. They say this in so many words about models that use measured fits for the lift on a planing object.
- Their own theory reproduces this in kind only; they call the agreement in numbers poor, and they ask for experiments at shallower angles.

**What it means for the game.** A board runs at 2 to 8 degrees, on deep water, free to pitch: far from this experiment. Nothing in it can set a number in the game. But it makes one clear statement that can be checked: a hull whose lift follows its depth without a delay cannot keep bouncing in rise and fall alone.

**The check** (`hull_tow_waves.gd --calm=1 --start=kicked --hold_trim=<deg>`, new: the carriage also holds the pitch; [data/hull/wavetow_calm_trim_held.txt](data/hull/wavetow_calm_trim_held.txt)). The flat plate held at 3, 6 and 9 degrees and the default board held at 4 degrees, 1003 N, at 10, 14, 18 and 24 kn, dropped in: **steady in all 16 cases**, the rise and fall die out, also where the held trim is far above the trim at which the free plate bounces (9 degrees at 24 kn, where the free plate bounces from 1.6 degrees).

So the game's bounce of section 12 is entirely the pitch-and-heave kind that Day and Haag charted (it needs the freedom to pitch), and the game has no bounce of Hewitt's kind. That is what its lift model should do: the wet length in `_apply_planing_lift` follows the hull's position at once, with no wedge of water that builds up over time. Whether a real board at 2 to 8 degrees has any of Hewitt's effect is not known (their shallowest angle was 24 degrees). **No change proposed.** If Max's answer to section 12's question is that a real board does bounce on flat water at speed in a way the pitch alone does not explain, this is the place to look.

## 15. The drag on the way onto the plane against a tank series, and the buoyancy's pull aft (new: F26, built behind a switch, off; taken on 13 December, on) (added 12 December, the other PC)

**The short of it.** Between 6 and 12 kn the game's hull has about half the drag that tank-tested planing hulls of the same weight and length have. A cause was found in the physics: the game lets the buoyancy push straight up at every speed, but behind a tail that runs dry the water can only push through the bottom, square to it, so on a bottom that is tilted bow up the buoyancy also pulls back. Built as `BoardConfig.dry_transom_drag`, **off**; off, the game is the same to the last digit. On, the flat plate comes from 31, 19 and 10 % below Savitsky's tank at 8, 10 and 12 kn to 12, 5 and 1 % below; the board needs 10.4 kt of wind to get going where it needed 9.8, and the too-wide band of section 13 shrinks from 3.2 to about 2 kt. For Max to decide (H6 in section 9).

### The tank series

Radojčić, Zgradić, Kalajdžić and Simić (2014), *Resistance Prediction for Hard Chine Hulls in the Pre-Planing Regime*, Polish Maritime Research 21(2), 9 to 26 (open access, doi 10.2478/pomr-2014-0014; the handover's file was a web page, the real PDF was fetched from the link in it and read in full, the appendix from the page's picture). The paper turns two families of tank-tested planing hulls with hard rails (the US Coast Guard's series and the Technical University of Nova Scotia's) into formulas. Its "Simple model" gives the mean drag over weight from two numbers only: the speed (as a Froude number on the cube root of the displaced volume) and the slenderness (the length over that cube root). It is given for a hull of 100000 lb; the friction is brought to the board's size here with the ITTC 1957 line, as the paper does it.

| | What the series covers | The default board with 1010 N on it |
|---|---|---|
| Speed (volume Froude number) | 0.6 to 3.5 | that is 2.5 to 14.5 kn |
| Length over the cube root of the displaced volume | 3.9 to 6.9 | 4.90 |
| Length over width | 2.5 to 4.6 | 3.2 |
| Where the weight rests, ahead of the tail | 0.27 to 0.41 of the length | that is 0.62 to 0.93 m |
| Vee of the bottom | 12 to 24 degrees | 1 degree |

So a sailboard is inside the series in everything but the vee, and it has no spray rails. The hulls are motorboats; the Simple model is a mean over them, and the paper itself says it is weaker near the edges. On the ladder this is a tank measurement, but of other hulls: **a band to compare against, not a number to set.** The vee matters little at the hump and a lot at the fast end (the paper's figures 31 and 32, read by eye: at the top of the speed range the flattest hulls have about 0.12 to 0.13 of their weight in drag, the deepest 0.20), so a flat board should sit near the mean at 6 to 9 kn and clearly under it from 12 kn up.

**The tool:** [tools/radojcic_hump.py](tools/radojcic_hump.py) holds the paper's Appendix 1 (checked against its figure 11) and prints the tank's drag over weight beside a tow table of the game.

### The game against the series

The default board towed with 1010 N, the weight 0.75 m and 0.90 m ahead of the tail (both inside the series; [data/hull/tank_series_radojcic_vs_game.txt](data/hull/tank_series_radojcic_vs_game.txt)). Drag over weight:

| Speed | The tank series, at the board's size | Game today, weight at 0.75 m | Game today, weight at 0.90 m | Switch on, at 0.75 m | Switch on, at 0.90 m |
|---|---|---|---|---|---|
| 5 kn | 0.138 | 0.156 (1.13 of the tank) | 0.112 (0.81) | 0.174 (1.26) | 0.127 (0.92) |
| 6 kn | 0.161 | 0.114 (0.71) | 0.089 (0.56) | 0.153 (0.95) | 0.121 (0.75) |
| 7 kn | 0.173 | 0.092 (0.53) | 0.069 (0.40) | 0.145 (0.84) | 0.112 (0.65) |
| 8 kn | 0.176 | 0.088 (0.50) | 0.063 (0.36) | 0.147 (0.84) | 0.111 (0.63) |
| 9 kn | 0.172 | 0.090 (0.52) | 0.068 (0.40) | 0.145 (0.84) | 0.114 (0.66) |
| 10 kn | 0.166 | 0.094 (0.57) | 0.077 (0.46) | 0.140 (0.85) | 0.117 (0.71) |
| 12 kn | 0.153 | 0.109 (0.71) | 0.097 (0.64) | 0.141 (0.93) | 0.129 (0.84) |
| 14 kn | 0.159 | 0.123 (0.78) | 0.119 (0.75) | 0.146 (0.92) | 0.144 (0.90) |

- **Today the game has 36 to 57 % of the tank's drag from 7 to 10 kn.** The tank's drag keeps rising to a top at 8 kn and stays high to 10; the game's falls from 5 kn on into a hollow at 8 kn. This is section 3's "too little drag between the hump and planing" again, now against measurements instead of a theory.
- With the switch on it is 63 to 85 % of the tank's mean there, and the hollow is nearly gone (0.145 to 0.147 from 7 to 9 kn with the weight at 0.75 m).
- At 5 kn with the weight far aft the game was already above the tank and goes further above (1.13 to 1.26). There the game's hand-fitted hump (the bell of section 3) and the new pull may count some of the same drag twice. With the weight at 0.90 m it stays under (0.92).

### The cause: buoyancy that pushes straight up behind a dry tail

The game gives the hull two forces from the water under it: the planing lift, square to the bottom (so it also pulls back, by the tangent of the trim), and the buoyancy, Archimedes' force, straight up. Archimedes' force is what the water's own weight does to a body that is wet all round: the pressure on the bottom, on the rails and on the tail's end face, added up, points straight up.

At speed the water leaves the tail's end and the hard rails clean. That is what a planing hull is, and it is why a board's wake starts as a hollow behind the tail. Then the tail's end face is in air, the pressure that pushed it forward is gone, and what is left of the water's weight pushes only on the bottom, square to it. On a bottom tilted bow up, that push leans back. Savitsky's 1964 method, the game's own standard, says exactly this: the pressure drag of a planing hull is its **whole** load times the tangent of the trim, and his lift formula has the buoyancy's part inside it. The game charges that tangent on the planing lift only.

How much it is: at planing speed almost nothing (on the 12 kt beam reach the hull has 31 N of buoyancy at 2.75 degrees: 1.5 N). On the way onto the plane a lot: at 8 kn the towed board carries 563 to 735 N of its 1010 N on buoyancy at 3 to 6 degrees, which is 48 to 59 N of pull, where its whole drag today is 64 to 89 N.

### What was built

`BoardConfig.dry_transom_drag` (off). With it on, `HullModel._apply_dry_transom_drag` adds a pull aft at the centre of buoyancy:

- the buoyancy the hull keeps (after F21's `planing_buoyancy_factor`, 1.0 today, so all of it)
- times the slope of the wet bottom against the water. The slope is taken the way the water's weight feels it: weighted by the depth, along the wet part of the centreline. For a flat bottom that is the tangent of the trim; a long, shallow, curved-up nose counts for little; on a wave the water's own slope is in it; and when the tail has lifted clear of the water it is zero. It is held at 0.5 (27 degrees) at the most;
- phased in between length Froude numbers 0.4 and 1.0 (3.7 to 9.2 kn for this board), the same speeds over which F21 lets a planing bottom lose buoyancy. Below 3.7 kn the tail's end is wet and nothing changes.

Unit tests: `Game/tests/unit/test_hull_dry_transom.gd` (8 tests: off there is no pull; on a flat plate it is the buoyancy times the tangent of the trim within 5 % at 3, 5 and 8 degrees; it is in the resistance and acts level and aft; none at rest or below Froude 0.4; none with the tail clear; half with half the buoyancy kept; never negative and never above its cap on the shipped board).

A slip found on the way: `hull_tow.gd` balanced the load against the planing lift plus the grid's whole buoyancy, also when `planing_buoyancy_factor` was below 1. Fixed (it now counts the buoyancy the hull keeps). No table in this report was made with that factor below 1 before today, and the tables at 1.0 come out the same to the last digit.

### The check on Savitsky's plate

The 0.77 m flat plate of section 2 (1080 N resting 0.60 m ahead of its aft end), towed with the pull off and on and with different shares of the buoyancy kept ([data/hull/plate077_savitsky_by_buoyancy_share.txt](data/hull/plate077_savitsky_by_buoyancy_share.txt)). Drag against Savitsky's tank formula, and in brackets the trim against his:

| | 8 kn | 10 kn | 12 kn | 14 kn | 16 kn | 18 to 24 kn |
|---|---|---|---|---|---|---|
| Today (pull off, share 1.0) | -31 % (-1.2 deg) | -19 % (-0.7) | -10 % (-0.4) | -5 % (-0.2) | -2 % (-0.1) | -1 to 0 % |
| **Pull on, share 1.0** | **-12 % (-1.2)** | **-5 % (-0.7)** | **-1 % (-0.4)** | **+1 % (-0.2)** | **+1 % (-0.1)** | +1.5 to +0.6 % |
| Pull on, share 0.8 | -5 % (-0.5) | 0 % (-0.4) | +1 % (-0.2) | +2 % (-0.1) | +2 % (-0.1) | +1.6 to +0.4 % |
| Pull on, share 0.7 | -2 % (-0.2) | +2 % (-0.2) | +2 % (-0.1) | +2 % (-0.1) | +2 % (0.0) | +1.6 to +0.3 % |
| Pull on, share 0.6 | +1 % (+0.2) | +4 % (+0.1) | +3 % (0.0) | +3 % (0.0) | +2 % (0.0) | +1.7 to +0.2 % |
| Pull on, share 0.5 | +5 % (+0.6) | +6 % (+0.3) | +4 % (+0.1) | +3 % (+0.1) | +2 % (0.0) | +1.7 to +0.1 % |
| Pull off, share 0.7 | -18 % (-0.1) | -9 % (-0.1) | -5 % (-0.1) | -2 % (-0.1) | -1 % (0.0) | 0 % |
| Pull off, share 0.6 | -13 % (+0.2) | -6 % (+0.1) | -3 % (0.0) | -1 % (0.0) | 0 % (0.0) | 0 % |
| Pull off, share 0.5 | -8 % (+0.6) | -2 % (+0.3) | -1 % (+0.1) | 0 % (+0.1) | +1 % (0.0) | 0 % |

What it says:

- **The pull alone takes two thirds of the gap away** (31, 19, 10 % down to 12, 5, 1 %) and costs up to 1.5 % too much from 14 kn up. The trim does not move: the pull acts low, at the centre of the sunk part, about level with where the load rests.
- **Only with the pull on can the plate have Savitsky's trim and his drag at the same time**: with 0.6 to 0.7 of the buoyancy kept the trim is within 0.2 degrees and the drag within 2 to 4 % at every speed. With the pull off, the share that gives his trim (0.6 to 0.7) leaves the drag 13 to 18 % short at 8 kn, and the share that comes nearest in drag (0.5) has the trim 0.6 degrees too high. That is the best evidence here that the pull belongs in the model, and it does not rest on the motorboat series.
- The few percent too much above 14 kn with the pull on: the game's friction area on the plate is a little larger than Savitsky's (90.9 N of friction against his 87.2 N at 18 kn). Until now the missing pull hid that.
- **A second thing this shows, not acted on:** on this plate the share of the buoyancy that fits Savitsky is 0.6 to 0.7, not the 1.0 the game uses and not the 0.5 the spec's F21 names as the sourced value. F21's lever has known costs (the bounce of section 12 gets worse, the spec's F21 notes), so it stays where it is; this is one more measurement for it.

### What the switch does in the game (share 1.0, the game's value)

**Getting onto the plane and coming off** (section 13's ramp, 60 s per knot, the long holds; [data/hull/onset_ramp_dry_transom_on.txt](data/hull/onset_ramp_dry_transom_on.txt)):

| | Today | Switch on | Kato's calculation (section 13) |
|---|---|---|---|
| Wind at the jump onto the plane | 9.8 kt | 10.4 kt | 10.3 kn (his lighter sailor and smaller sail; the game with those: 9.5 kt today) |
| Wind at which the fast side ends | between 6.0 and 6.5 kt | between 8.0 and 8.5 kt | 9.6 kn |
| Board speed there | 8.5 kn | 7.7 kn | 16 kn |
| Width of the band | 3.2 kt | about 2 kt | 0.7 kn |
| Held for 300 s after the fall | 10.7 kn at 7.5 kt, 9.6 at 7.0, 8.5 at 6.5; back to 3.0 kn at 6.0 kt | 12.4 kn at 9.5 kt, 10.1 at 9.0, 7.7 at 8.5; back to 4.0 kn at 8.0 kt | |

The board no longer holds 9.6 kn in 7 kt of wind, half sunk (section 13's suspicion); it drops out once it is under about 7.7 kn, still close to the one real figure in hand (about 8 kn, The Windsurf Loop). From 11 kt of wind up nothing changes (19.7 against 20.2 kn at 11 kt rising, 23.0 against 23.1 at 12).

**The reach check, settled** (120 s per case, means over the last 30 s; [data/hull/reach120_dry_transom_on.txt](data/hull/reach120_dry_transom_on.txt) against section 6's off run): eight of the nine cases are the same within 0.5 kn (the 12 kt close reach 13.4 to 12.9 kn, the 12 kt beam reach 24.7 to 24.6, the 18 kt broad reach 32.1 to 32.0, the 24 kt cases within 0.2). A planing board does not notice the switch. After 40 s the same reaches show the later start (the 12 kt beam reach 24.4 to 23.7 kn, the 18 kt broad reach 19.8 to 17.5; [data/hull/reach_check_dry_transom_on.txt](data/hull/reach_check_dry_transom_on.txt)).

**The one case that changes: the broad reach in marginal wind** (135 degrees off the wind; [data/hull/broad_reach_135_dry_transom_off_on.txt](data/hull/broad_reach_135_dry_transom_off_on.txt)):

| Wind | Today | Switch on |
|---|---|---|
| 8 to 11 kt | 3.2 to 4.7 kn, in the water | the same |
| 11.2 kt | 10.1 kn | |
| 11.5 kt | | 5.0 kn, the nose see-sawing |
| 12 kt | 11.2 kn | 5.0 kn, the nose see-sawing |
| 12.2 kt | | 8.0 kn |
| 13 kt | 12.5 kn | 9.3 kn |
| 14 kt | 13.9 kn | 11.2 kn |

- The wind needed to get over the hump on this course goes from about 11.1 to about 12.1 kt, and above it the board is 2.7 to 3.2 kn slower up to 14 kt (it is half sunk there with either setting: the water's lift carries 0.3 to 0.5 of the weight).
- **A side effect to fix with the autopilot, not in the hull:** just under that wind (11.5 and 12 kt) the board see-saws with the switch on: the nose rises to 9 degrees, the board fails to get over, the nose drops to -3 degrees, and again, every 6 seconds, at a steady 5 kn. With the switch off it is steady on both sides of its threshold (11.0 and 11.2 kt). My reading from the code, not yet tested by changing it: the sailor's rule for the hump (`SailorConfig.hump_trim_deg`, in `WindsurferSim`) steps the weight back as soon as the board passes its hump speed of 2.7 m/s (5.2 kn) and lets it forward again below that speed, with nothing in between. The board sits right at that speed here: the step back lifts the nose, the drag grows, the speed drops under 2.7 m/s, the weight comes forward, the nose drops, the speed comes back, and so on. With the switch off the board breaks through on the first step back at the wind where it first reaches that speed, so the rule's on-and-off never showed. A real sailor in that wind would stay forward and level, or head up to build speed. It changes the rider, so it is a proposal for the sailor's phase: a band instead of one speed, or stepping back only when the sail's drive can carry the board through.

**The 15 kt polar** (`test_polar_sweep`, 50 s from rest, off to on): 60 to 120 degrees off the wind the same within 0.1 kn; 40 degrees 9.2 to 10.5 kn; the deep courses slower, 135 degrees 14.8 to 13.0 kn, 150 degrees 11.2 to 8.0 and 165 degrees 9.4 to 8.0, which moves them further under their real-world references (21, 14 and 8.3 kn).

**All tests with the switch on** (a frozen copy of the game with only the switch's default flipped, as for H1): 1442 tests, 1431 pass, 9 red and 2 "not met yet"; with it off 1434 pass, 7 red (the known seven) and 1 "not met yet". What differs:

- one new test is red by construction (it checks that the shipped board has the switch off);
- `test_speeds_settle`: on the 15 kt polar at 45 degrees the speed still moves 10.9 % over the last 10 s, the limit is 10 %;
- **the AI skipper's race test:** the all-rounder no longer finishes the T1 course in 12 kt in the time allowed (at 18 and 24 kt it does). Its deep legs in 12 kt no longer get over the hump. This is the same thing as the broad-reach table above, seen in a race;
- the wet-front target of the 18 kt broad reach is "not met yet" after 40 s (the later start; settled it is unchanged);
- one of the two known fleet-start reds happens to pass.

The manoeuvre matrix (27 cases): the same two falls as with the switch off (the two gybes in 24 kt), nothing unfinished.

**The realism suite** (all 29 rides from three starts, then the ten wave rides from nine starts each, off and on; [data/hull/realism_9starts_dry_transom_off_vs_on.txt](data/hull/realism_9starts_dry_transom_off_vs_on.txt), made by [tools/compare_realism_runs.py](tools/compare_realism_runs.py)):

- *Falls: no difference.* 26 off and 25 on over the 87 rides of the whole suite; 69 off and 74 on over the 90 wave rides, 0.06 more per ride, give or take 0.11.
- *Flat water and the open water's waves, 18 to 30 kt: the same.* Every ride within 0.6 kn and within 4 points of its time on the plane (the 35 kt ride on open water differs by more from start to start than between off and on).
- *Sotavento's short sea at 20 kt: the same.* Three rides, 27 pairs: the time on the plane 0.2 points lower, give or take 1.6.
- *Sotavento's short sea at 25 to 35 kt: the board is off the plane more.* Five rides, 45 pairs: 7.1 points less of the ride on the plane (give or take 2.8) and 1.2 kn slower (give or take 0.5). The 35 kt ride going out carries most of it (49 to 32 % on the plane, 20.8 to 16.7 kn).

This is the direction H1 had on the same sea (section 6). A likely cause, not measured: a wave that knocks the board off the plane leaves it just under planing speed, which is where this pull is largest, so it takes longer to climb back.

**The price:** the game already planes late (PH16) and is too weak in light wind (PH26). This switch makes both a little worse (0.6 kt more wind to get going on a beam reach, a knot more on a broad reach, and the AI's 12 kt race no longer finishes in time), and on a short sea in 25 kt and more the board spends 7 points less of the ride on the plane, because it takes away drag the hull was wrongly spared. If the hull is right with it, the missing light-wind power has to come from where a real sailor gets it: the sail in light wind and pumping (the plan's Phase 3), not from a slippery hull.

### Three more checks, from Ghadimi, Tavakoli and Dashtimanesh (2016)

*Calm Water Performance of Hard-Chine Vessels in Semi-Planing and Planing Regimes*, Polish Maritime Research 23(4), 23 to 45 (open access, doi 10.1515/pomr-2016-0068; fetched and read in full on the other PC, the equations and figures from the pages' pictures). A strip model of a planing hull, carried down into the speeds before planing, and set beside three tank series (Fridsma's, the US Coast Guard's, Southampton's). On the ladder: a calculation that was checked against tanks.

1. **The speeds over which the tail's effect comes in.** The model uses Garme's (2005) transom function: towards the tail the pressure falls away to the air's over a length that grows with the speed. For the buoyancy the authors let that length grow in a straight line from nothing at a beam Froude number of 1 to Garme's planing value at 2 (their equations 19 and 20; the plan's note had these from a garbled copy, now checked in the PDF). For a board 0.6 m wide that is 4.7 to 9.4 kn. The game's phase for F21 and for the new pull runs from 3.7 to 9.2 kn. So the two agree on where the change happens. It is the authors' assumption, not a measurement; with it their trims are 11 to 24 % off near a beam Froude number of 1 and closer above.
2. **The share of the buoyancy that is kept.** Worked out here from their function for a wedge of water under a flat bottom (my own sum, not a figure of theirs): on the plate of the check above 0.9 at 8 kn, 0.75 to 0.8 at 10 kn, 0.7 at 12, 0.65 at 14, 0.6 at 16 and 0.5 at 24 kn. The plate check found 0.6 to 0.7 from 8 to 16 kn. The same range, and it says the share falls with speed rather than being one number.
3. **A model with the same gap as the game has the same shortfall.** Their drag is friction plus the *planing* push times the sine of the trim (their equation 27); the buoyancy pulls nothing back, exactly as in the game today. Against Fridsma's tank hulls with a 10 degree vee, the flattest tested (their figure 9, cases 1 and 2, read off the picture to about 0.005), their drag is under the tank at every speed below a beam Froude number of 2.5: 26, 14, 12 and 14 % under at 1.03, 1.27, 1.65 and 2.3 in case 1, and 19, 13, 15, 5, 14 and 7 % under from 1.03 to 2.0 in case 2. They note the underprediction themselves for one case and give no cause.

Fridsma's measured drag over weight in those two cases, at the beam Froude numbers of the board at 7 to 10 kn (1.5 to 2.1): 0.12 to 0.14 (case 1, light, the weight at 30 % of the length) and 0.11 to 0.12 (case 2, twice as heavy for its width, the weight at 35 %). The game today: 0.09 with the weight at 33 % and 0.06 to 0.08 at 39 %. With the switch on: 0.14 to 0.15 and 0.11 to 0.12. These hulls are slimmer than a board (five times as long as wide, a board 3.2 to 3.8) and the numbers are read from a small chart, so this is a band again; but it is a second tank series, with nearly the board's flat bottom, and it puts the game today below the band and the switch inside it.

### What is measured and what is estimated

- *Measured (tank):* Savitsky's plate; the series' mean. *Physics that follows from the model's own standard:* the whole load times the tangent of the trim.
- *Estimated:* the speeds over which the pull comes in (F21's 0.4 to 1.0 on the length, 3.7 to 9.2 kn; Ghadimi's model above takes nearly the same range, 4.7 to 9.4 kn, as an assumption; nothing measured on a board). A tail may well run dry sooner than 9 kn: a rule of thumb from studies of transom sterns, from memory and not read for this report, puts it at about 2.5 to 3 times the square root of gravity times the tail's depth, which for a tail 5 to 10 cm deep is 3.5 to 6 kn. But at those speeds the game's hand-fitted hump (the bell of section 3, 0.09 of the buoyancy at its top) already stands for the pressure drag: in the tow tables the bell fades out from 5 to 8 kn (68, 41, 16, 4 N with the weight at 0.90 m) while the pull fades in (15, 32, 43, 48 N), and their sum falls smoothly from 83 to 52 N. Bringing the pull in sooner without touching the bell would count the same drag twice at 4 to 6 kn (it is already above the tank at 5 kn with the weight aft). So the slow phase is kept as the hand-over from the bell to the pull. The clean way would be one curve for both, checked against a tank test of a board; there is none.
- *Not known:* how a nearly flat 2.3 m board differs from the series' vee hulls at the hump; no tank test of a board exists in what was read.

**To repeat:**

```
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=1010 --at=0.75 --speeds_kt=4,5,6,7,8,9,10,12,14,16,18,20,24 --board.dry_transom_drag=1 > tow_on.txt
python -I Documentation/reports/science/tools/radojcic_hump.py Documentation/reports/science/data/hull/tow_default_1010_at0.75.txt tow_on.txt
tools/godot.sh --headless --no-header --path Game -s res://dev/hull_tow.gd -- --load=1080 --at=0.60 --speeds_kt=8,10,12,14,16,18,20,22,24 --board.width_m=0.77 --board.tail_width_m=0.77 --board.nose_width_m=0.77 --board.deadrise_deg=0 --board.nose_rocker_m=0 --board.dry_transom_drag=1 --board.planing_buoyancy_factor=0.7
tools/reach_check.sh --board.dry_transom_drag=1
tools/reach_check.sh --twas=90 --ramp=6,13,60,60 --board.dry_transom_drag=1
tools/test.sh unit -gselect=dry_transom
```

**Taken on 13 December 2026.** Max took H6 ("each part of the game right by itself") together with the fin's pair F2 (fin.md section 9). `BoardConfig.dry_transom_drag` is true on `physics/realism-on` (from `physics/hull-science` e4f559c). With both on: the planing onset 10.4 kt of wind (9.8 off), off again at 9.7 (9.3); the 120 s reaches as with H6 alone (the 12 kt broad reach still 5.0 kn, under the hump); the realism suite's falls 26 to 22 and the nine-start rides' 69 to 61 (no difference, p = 0.57), flat and open water a little faster, Sotavento's short sea at 25 to 35 kt slower (35 kt outside 20.8 to 15.6 kn); the lake suite 1815.4 to 1916.7, three broad-reach and start cases at 14 to 16 kt no longer plane; four new reds in the tests (the 15 kt polar settling at 45°, the skipper's 12 kt race, the broad reach on waves at 120°, the stiff fin's slip, re-pinned). The data: [data/realism_on/](data/realism_on/); the reds: [NEXT_PLAN.md](NEXT_PLAN.md) step 3; the spec: F26's last bullets.

