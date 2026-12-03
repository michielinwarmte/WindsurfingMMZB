# The tail that lifts: sources (3-4 December 2026)

Every number used by the research, where it comes from and how good it is. "Read" = the text was read
tonight; "spec" = taken from PHYSICS_SPEC.md's own sources tables (read earlier by the team).

## The board's pitch balance

| What | Value | Source | Quality |
|---|---|---|---|
| The rig's bow-down moment, RS:X upwind at 12 kn | 270 N m = sail drive about 150 N x the centre of effort 1.8 m above the board ("the offset vertical distance between the sail drive and hydrodynamic resistance") | Gourlay & Martellotta 2011, §6.1 p. 14 (read) | analysis (estimate of the drive: board 100 N + fin at L/D 10) |
| Where the weight acts | sailor 77.5 kg "centred at the rear footstrap, 0.3 m forward of the board's trailing edge ... leaned slightly toward the back of the board, to balance the forward drive"; rig 12.5 kg CG 0.1 m AFT of the trailing edge (mast track 1.4 m, rake 20 deg); board 19.5 kg at 1.4 m; total 110 kg at 0.35 m | same, §6.1 (read) | assumption of the authors |
| The hydrodynamic centre of pressure | 0.6 m forward of the trailing edge (from the moment balance) | same, §6.1 (read) | analysis |
| Wet length when planing | about 0.8 m = 1.3 x the centre of pressure's distance, nearly constant from 8 to 24 kn; trim 3 deg at 12 kn, 2 deg at 14 kn | same, §7.2 p. 15 (read; 2D planing theory, Tuck 1994) | theory, smooth water |
| Aerodynamic lift on the board | "neglected" | same, §6.1 (read) | — (not in the paper) |
| Real slalom boards' wet length | 0.5 to 0.7 m | videos 04, 06 (Documentation/reports/video/) | measured by eye, single camera |
| Real rig rake / windward tilt | ~31 deg / ~24 deg | videos 04, 07, 08 | measured by eye |

## The fin

| What | Value | Source | Quality |
|---|---|---|---|
| Flex of the real F-Hot 37 cm slalom fin | 55 N/mm at 40 % span, 5 N/mm at 80 % | Nascimento 2017 (spec [F1]) | measured; the game's beam repeats both within 6 % |
| Twist under load | "a fine balance between the torsional moments on each 2D section (which tend to increase the local angle of attack, since the centre of pressure is ahead of the shear centre), and rake, which has the opposite effect" | Chiu et al. 1995, as summarised by Gourlay & Martellotta 2011 p. 1-2 (read) | experiment (photogrammetry), summary only |
| Twist on the F-Hot by FSI | under 1 deg at the tip, raising the angle | Cardoso de Brito 2021, Tables B.7-B.9 (spec [F2]) | two-way FSI |
| Twist on the F-Hot by FSI (earlier) | the tip's angle lowered by up to half at 25 kn | Saldanha 2019 §6.3 (spec [F5]) | FSI; contradicts [F2] |

| The blade's rake (for `strip_rake_deg`) | the game's own 3D fin: leading edge aft by 0.30 x span x s^1.4 (`tools/blender/build_rig_models.py` FIN_SWEEP), so the quarter-chord line leans back about 17-20 deg over the bending part (s 0.4-0.9) | the 3D model (read) | a drawing, not a measurement; block 2 tests 10/15/20 |

## The sailor's roll hold

| What | Value | Source | Quality |
|---|---|---|---|
| The feet's largest roll moment (`feet_moment_max_nm`) | 120 N m: "pressing the toes or the heels moves the foot's pressure about 0.1 m either way from the ankle ... 75 Nm at the body's weight; the straps and the second foot add some" | `sailor_config.gd` comment (U1) | estimate; the game's feet carry only ~40 % of the weight hooked in (the harness the rest) |

## Anecdotal (sailors' forums; not used for numbers)

- The fin's side load lifts the windward rail; air gets under the board and lifts the nose; too much fin lift
  makes the board hard to hold down (seabreeze.com.au "What is lift", "Who lift board up?", "Reasons why nose fly
  too much"). Fits Max's "nose up, railed a bit" and Q54.
