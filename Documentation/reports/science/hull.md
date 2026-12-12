# The game's hull against the papers (science plan, Phase 4)

State of 12 December 2026, branch `physics/hull-science` (from `physics/sail-strips`). Written by Fable in the night of 11 to 12 December and finished the next morning, after Max's laptop restarted itself in the middle of a run. **Not finished:** the list at the end says what is still open. To continue on another PC: [HANDOVER_12dec.md](HANDOVER_12dec.md).

What this is: the hull model of the game (`Game/sim/hull_model.gd`) measured on its own, towed like a model in a tank, and compared with the papers of the plan's Phase 4. Nothing the game plays has changed. One finding is built, behind a switch that is off (section 6).

**The short version**

1. At planing speed the game's hull is right: towed as a flat plate it gives Savitsky's measured drag within 1 % from 18 to 24 kn (section 2). No lever for the light-wind gap was found there.
2. Gourlay and Martellotta's theory for the RS:X gives 35 to 40 % less drag than Savitsky's tank at 12 to 16 kn. Savitsky's is a measurement and wins; the game follows Savitsky (section 2).
3. The hump (the wave drag before planing) has the right height and place, but the wrong shape on both sides: too much drag at 1 to 3 kn, too little from 7 to 12 kn (section 3). Not changed; a proposal.
4. The hand-set limit on a hard landing's force agrees with the theory of a plate entering the water up to hard landings, and is too low beyond (section 4). Not changed.
5. Over waves the board loses most speed in waves of 8 to 12 m long, 3.5 to 5 board lengths (section 5). No paper to judge that against yet.
6. **New finding, built behind a switch (off):** a heeled board is charged friction on its whole width, but its high rail is out of the water. With the switch on the game is 0.2 to 1.3 kn faster upwind and on a beam reach (section 6). For Max to decide, after the checks that could not be run on the laptop.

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

Kato 2008 (a text copy is made; in Japanese), Radojčić 2014 (the download gave a web page, not the PDF: fetch it again), Ghadimi 2016.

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

**A proposal, not built:** replace the bell by the theory's curve (zero when slow, a longer fall after the peak), behind a switch. I recommend **not building it yet**, about 60 % sure: (a) it is theory against a hand fit, and no tank test of a board exists; (b) the second gap would add drag at 7 to 12 kn, and the game already planes late (PH16: the onset check is red on purpose, 13.4 kn against the 8 to 10 kn of real boards), so it would move the game away from what is seen on the water unless something else is found first; (c) the first gap (slow speeds) is safe and small, and could be done alone if Max finds drifting too sticky. Radojčić 2014's tank regressions for the hump should be read first.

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

What it says: with the limit the game stays between 7 % under and 33 % over the theory up to chi = 2, and falls too low beyond (very hard landings). Without the limit it would be 25 to 45 % too high everywhere. So the hand-set limit does a reasonable job. The theory's own curve could replace both the formula and the limit; it is two-dimensional (a wide plate) where the game's strips are the slender limit, so again a trend. **No change proposed.** The theory also finds pressure below the air's near the trailing edge, which bears on the suction question (F24, Savitsky 2003).

Smiley's NACA TN 2583 (1951): the scan's text is garbled, read at summary level only (the shape of the pressure along the length depends only on the normal load coefficient). A page-by-page reading from images is open.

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

At a fixed height the shortest, steepest waves cost most. De Luca, Pensa and Pigazzini (2023) towed planing motorboat hulls and found the added drag peaking at waves of 2.5 to 3 hull lengths; the game shows no such peak at a fixed height. Their hulls are heavy and towed at a fixed speed; a board is light and sailed. A trend only, and not yet read against their figures in detail.

Beam reach (100 degrees), 29.9 kn on flat water: any wave gives 25.8 to 26.6 kn (11 to 14 % less). The friction area grows from 0.36 to 0.63 to 0.79 m2 and the friction from 127 to 168 to 208 N. The same with 7, 13 or 25 rows in the buoyancy grid, so it is not the grid. This is what led to section 6: part of that extra area is not wet.

Still to read: Hewitt 2011, De Luca 2023 in detail (text copies are made).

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

## 7. The other parts of Phase 4

- **4e, the bottom's shape** (Matveev 2024, the one study of modern windsurf bottoms): paywalled, for Max to get. Skipped until then; the surfboard CFD papers are a trend at best.
- **4f, the centre of pressure by speed** (Tuck and Dixon 1989, read on 11 December): the tow tables above give the game's "push at" by speed; the comparison with their figures 4 and 5 ([data/tuck_dixon_1989_fig4_fig5.csv](data/tuck_dixon_1989_fig4_fig5.csv)) is not written yet.
- **The planing onset with the wind rising and falling** (does the board stay planing below the wind it needed to start?): no tool exists for it. Open.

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
| H1 | Friction on a heeled bottom's dry rail (section 6) | (a) switch on after the checks, (b) leave off | (a) | 75 % |
| H2 | The hump's shape (section 3) | (a) leave, (b) only the slow side (less drag at 1 to 3 kn), (c) the theory's whole curve | (a) for now; read Radojčić's tank data first | 60 % |
| H3 | The game's plate has 10 to 31 % less drag than Savitsky's at 8 to 12 kn (section 2) | (a) leave, (b) lower `planing_buoyancy_factor` | (a): the game already planes late | 70 % |
| H4 | The limit on a hard landing (section 4) | (a) leave, (b) the theory's curve | (a) | 70 % |
| H5 | The push's centre at 0.85 to 0.89 above 22 kn (section 2) | belongs to F24's option, which waits for Michiel | pass the numbers on | |

None of these explains the light-wind gap (PH26) by itself. H1 helps a little (the 12 kt beam reach 24.4 to 24.9 kn).

## 10. Still open in Phase 4

1. The checks for H1 that the laptop could not run (section 6, last line).
2. Kato 2008, Hewitt 2011 and De Luca 2023 read in detail and written up; Smiley's TN 2583 page by page; Radojčić 2014 and Ghadimi 2016 fetched and read.
3. 4f written up against Tuck and Dixon's figures.
4. A tool for the planing onset with the wind rising and falling.
5. `run_reach.gd` still prints "flat water" in its first line when `--wave` is given (cosmetic).
6. Then the plan's Phase 2 (the sailor), 3 (pumping), 5 (the fin) and 6 (the wrap-up).
