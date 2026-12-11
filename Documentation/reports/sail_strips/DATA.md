# The sail's data: the papers' charts read exactly (9 December 2026)

Every chart the sail rebuild needs, read from the PDFs themselves, not by eye. Most charts are vector drawings: [digitize.py](digitize.py) finds each chart's frame and tick marks and converts every marker and line vertex to data (accuracy about 0.001 of the axis; the tick fit's worst error is in each CSV's first line). The CFD paper's charts are pictures: [digitize_raster.py](digitize_raster.py) finds the dashed grid and each series' ring markers by colour (about a pixel: 0.1 degree, 0.0005 in a coefficient). The chart lists are [charts.py](charts.py) and [raster_charts.py](raster_charts.py); the tables below are printed by [evidence.py](evidence.py). To redo everything:

    python -P Documentation/reports/sail_strips/digitize.py          # vector charts (PyMuPDF: -P, not -I)
    python -P Documentation/reports/sail_strips/digitize_raster.py   # picture charts
    python -I Documentation/reports/sail_strips/evidence.py          # the tables below
    python -I Documentation/reports/sail_strips/planform.py 10       # the default sail's strips

Each CSV in [data/](data/) has the source, the figure, the page and notes in its first line, then `series,x,y`.

## The files

| File | Source and figure | x | y | Series |
|---|---|---|---|---|
| `zhang_fig6_twist.csv` | Zhang et al. 2025, Fig. 6 | angle of attack (deg) | the sail's global twist (deg): the top section against the bottom one | outhaul on / eased x 4, 6, 8 m/s (some points missing in the figure) |
| `zhang_fig7_masthead_deflection.csv` | Fig. 7 | angle of attack | the masthead's sideways position Dm (mm) against the plane of the sail's lower part | as above |
| `zhang_fig8a_lift.csv` | Fig. 8a | angle of attack | lift coefficient | as above, and Mok 2023's rigid model as Zhang plotted it |
| `zhang_fig8b_drag.csv` | Fig. 8b | angle of attack | drag coefficient (doubted by its authors) | as above |
| `zhang_fig8c_roll.csv` | Fig. 8c | angle of attack | rolling moment coefficient Mr / (q S C) | as above |
| `zhang_fig8d_ce_height.csv` | Fig. 8d | angle of attack | Zr = Mr / Fa (m above the board's top surface) | outhaul on / eased x 3 winds |
| `zhang_fig8e_lift_vs_twist.csv` | Fig. 8e | twist (deg) | lift coefficient | outhaul on x 3 winds |
| `mok2023_fig10a..f_*_by_rigback.csv` | Mok et al. 2023, Fig. 10 | angle of attack 0 to 73 | lift, drag, L/D, rolling moment, centre of pressure z_cp/h_s, yawing moment | rig-back 6.5, 16.5, 26.5 |
| `mok2023_fig9a..c_*_by_reynolds.csv` | Mok et al. 2023, Fig. 9 | angle of attack | lift, drag, rolling moment | Re 1.3, 2.6, 3.7 x 10^5 at rig-back 16.5 |
| `mok2024_fig14_wake_loss_by_region.csv` | Mok et al. 2024, Fig. 14 | angle of attack 3, 11, 19, 23 | wake total pressure loss coefficient | tip, mid-span, foot x 3 rig-backs |
| `hou_fig8a/b_*_tunnel.csv` | Hou et al. 2024, Fig. 8 | angle of attack | lift, drag | Mok's measurement (as Hou plotted it), the CFD with the tunnel's walls |
| `hou_fig9a/b_*_open_air.csv` | Hou et al. 2024, Fig. 9 | angle of attack 3 to 83 | lift, drag | the CFD in open air |
| `hou2024_fig12_pressure_part2.csv` | Hou et al. 2024, Fig. 12 (a picture: read column by column, `model/load_centre.py digitize`; to about 0.05) | share of the chord from the luff pocket's nose | pressure coefficient round the middle of Part 2 | the figure's upper and lower curve x 6, 12, 18, 28, 38, 53 deg |
| `hou_fig11a/b_part_*.csv` | Hou et al. 2024, Fig. 11 | angle of attack | each of six equal-height parts' lift and drag, over the whole sail's area | part 1 (foot) to part 6 (head) |

## The three set-ups: why the same sail gives three answers

This is the first thing to understand before fitting anything. The three sources are the same sail family (the iQFOiL one-design is the Severne HGO, 8.0 m² and 9.0 m², the game's default sail is Max's own HGO 8.0), but each sits in different surroundings, and the surroundings change the numbers as much as the gaps between them and the game:

| | Zhang et al. 2025 | Mok et al. 2023 / 2024 | Hou et al. 2024, Fig. 9 and 11 |
|---|---|---|---|
| Sail | full size HGO 8.0, flexible, rigged on a mast, a boom and a board | rigid aluminium copy of a rigged HGO 9.0 at 1:4 (0.56 m², h_s 1.38 m, mean chord 0.41 m), its unloaded rigged shape and twist frozen in | the same rigid shape, computed (RANS, k-epsilon) |
| Reynolds number | 0.5 to 1.0 x 10^6 | 1.3 to 3.7 x 10^5 | 3.7 x 10^5 |
| Below the foot | the board's deck, on the tunnel floor (a near-sealed foot) | the model hangs upside down from the tunnel's ceiling on its extension: the foot stands off the wall | nothing: open air, no deck |
| Above the head | the 6 m ceiling about 0.8 m above the head (5.26 m mast at 18 deg rake) | the tunnel's floor (a 2.5 x 2 m tunnel) | nothing |
| Walls | suction side 2 m from a wall; the authors' rough 2D estimate: +33 % lift at 25 deg, not corrected; blockage 9 % at 25 deg, neglected | blockage corrected by the area-ratio method (5.5 % at 20 deg, 11 % at 73 deg) | none (Fig. 8: the CFD with the walls) |
| Turbulence | 4 to 7 % | low (0.12 % in the CFD of the tunnel) | 5 % |
| Angle of attack | the chord of the horizontal section 0.67 m above the board, below the boom | against the boom | against the boom's axis |
| Rig-back | 18 deg, fixed | 6.5, 16.5, 26.5 deg | 16.5 deg (the shape as captured) |
| The force's height | Zr = Mr / Fa above the board's top surface; the balance has no vertical force channel | z_cp / h_s, from the balance at the model's root | per part (Fig. 11) |

What that means in numbers (tables below): the same rigid shape lifts 10 to 11 % more in the tunnel than in open air below the stall, and 26 % more at 53 deg, where blockage dominates (Hou's CFD with and without the walls); the CFD itself lifts 13 to 17 % less than Mok's measurement in the same tunnel below the stall (so the CFD's numbers carry that much doubt); and plain lifting-line theory on the default sail's planform gives a slope of 0.068 per degree in open air and 0.087 with the deck as a perfect mirror under a sealed foot ([llt_quick.py](llt_quick.py)). The full-size sail's 0.069 at 4 m/s lies between, lowered from the mirror's value by its twist, the gap under its foot and real sections' slope below 2 pi.

## The tables
**Lift slope (per degree, fitted over the points from the smallest angle to 13 degrees), the zero-lift angle, the peak**

| Source | Slope | Zero lift (deg) | Peak CL | Points | Set-up |
|---|---|---|---|---|---|
| Zhang 4 m/s, outhaul on | 0.0686 | -1.4 | 0.98 at 17 | 4 | full size, flexible, on a board on the tunnel floor |
| Zhang 6 m/s, outhaul on | 0.0589 | -1.7 | 0.98 at 17 | 4 |  |
| Zhang 8 m/s, outhaul on | 0.0531 | -1.8 | 0.90 at 16 | 4 |  |
| Zhang 4 m/s, eased | 0.0617 | -0.8 | 1.09 at 20 | 2 |  |
| Zhang 8 m/s, eased | 0.0574 | +0.2 | 0.96 at 20 | 2 |  |
| Mok rig-back 6.5 | 0.0781 | -2.4 | 1.24 at 15 | 4 | rigid 1:4, hung from the ceiling |
| Mok rig-back 16.5 | 0.0751 | -1.8 | 1.22 at 18 | 4 |  |
| Mok rig-back 26.5 | 0.0697 | -1.0 | 1.16 at 18 | 4 |  |
| Mok Re 1.3e5 (16.5) | 0.0687 | -2.6 | 1.12 at 21 | 4 |  |
| Hou: Mok's points as Hou plotted them | 0.0779 | -1.6 | 1.24 at 18 | 4 |  |
| Hou CFD in the tunnel | 0.0678 | -1.4 | 1.17 at 18 | 4 | rigid 1:4, walls modelled |
| Hou CFD in open air | 0.0607 | -1.5 | 1.17 at 23 | 4 | rigid 1:4, no walls, no deck |

For comparison: 2 pi AR / (AR + 2) for AR 3.36 (Zhang's caption) = 0.0687 per degree; for twice that AR (a perfect mirror under the foot) = 0.0845.

**What the tunnel does to the same rigid shape (Hou's CFD with the walls against the CFD in open air) and how the measurement compares with the CFD in the tunnel**

| AoA | CL tunnel CFD | CL open air | ratio | CD tunnel CFD | CD open air | ratio | measured / tunnel CFD (CL) |
|---|---|---|---|---|---|---|---|
| 3 | 0.294 | 0.266 | 1.10 | 0.072 | 0.083 | 0.87 | 1.24 |
| 6 | 0.507 | 0.457 | 1.11 | 0.085 | 0.095 | 0.89 | 1.17 |
| 9 | 0.714 | 0.645 | 1.11 | 0.115 | 0.122 | 0.94 | 1.16 |
| 12 | 0.902 | 0.811 | 1.11 | 0.157 | 0.160 | 0.98 | 1.17 |
| 15 | 1.067 | 0.973 | 1.10 | 0.215 | 0.215 | 1.00 | 1.13 |
| 18 | 1.172 | 1.094 | 1.07 | 0.282 | 0.274 | 1.03 | 1.05 |
| 28 | 1.160 | 1.106 | 1.05 | 0.497 | 0.480 | 1.04 | 0.91 |
| 53 | 0.923 | 0.732 | 1.26 | 1.141 | 0.905 | 1.26 | 0.75 |

**Rig-back (Mok et al. 2023, Fig. 10): the slope against cos(rig-back), lift, drag, the rolling moment's first peak and the centre of pressure (share of h_s)**

| Rig-back | Slope | cos | CL at 10 | Peak CL | CD at 10 | CD at 20 | CM roll max below 30 | z_cp/h_s at 10 | at 20 |
|---|---|---|---|---|---|---|---|---|---|
| 6.5 | 0.0781 | 0.994 | 0.972 | 1.245 at 15 | 0.160 | 0.392 | 1.58 | -0.378 | -0.349 |
| 16.5 | 0.0751 | 0.959 | 0.887 | 1.216 at 18 | 0.151 | 0.374 | 1.43 | -0.364 | -0.322 |
| 26.5 | 0.0697 | 0.895 | 0.767 | 1.160 at 18 | 0.135 | 0.362 | 1.22 | -0.332 | -0.291 |

Slope ratio 26.5 / 6.5 = 0.892; cos 26.5 / cos 6.5 = 0.901; cos^2 ratio = 0.811.

**The wake's total pressure loss by region (Mok et al. 2024, Fig. 14)**

| Rig-back | AoA | Tip | Mid | Foot | Foot's share |
|---|---|---|---|---|---|
| 6.5 | 3 | 0.000 | 0.006 | 0.011 | 64% |
| 6.5 | 11 | 0.011 | 0.008 | 0.031 | 63% |
| 6.5 | 19 | 0.007 | 0.032 | 0.046 | 54% |
| 6.5 | 23 | 0.016 | 0.065 | 0.085 | 51% |
| 16.5 | 3 | 0.004 | 0.009 | 0.020 | 60% |
| 16.5 | 11 | 0.015 | 0.008 | 0.029 | 56% |
| 16.5 | 19 | 0.012 | 0.027 | 0.041 | 51% |
| 16.5 | 23 | 0.016 | 0.064 | 0.068 | 46% |
| 26.5 | 3 | 0.006 | 0.011 | 0.022 | 56% |
| 26.5 | 11 | 0.006 | 0.002 | 0.024 | 76% |
| 26.5 | 19 | 0.020 | 0.019 | 0.030 | 44% |
| 26.5 | 23 | 0.023 | 0.053 | 0.039 | 34% |

**Zhang et al. 2025, Fig. 6: the twist (deg) against the angle of attack: slope, the twist at zero angle, the points**

| Series | Twist per degree | Twist at 0 deg | Points | AoA:twist |
|---|---|---|---|---|
| outhaul_on_4ms | 0.40 | -1.9 | 5 | 1.5:-1.0, 5.4:0.0, 8.8:1.2, 12.4:3.1, 16.7:5.1 |
| outhaul_on_6ms | 0.61 | -2.2 | 3 | 5.3:1.1, 12.2:5.3, 16.6:8.0 |
| outhaul_on_8ms | 0.76 | -2.2 | 5 | 1.1:-1.3, 5.1:1.7, 8.5:4.2, 12.0:6.8, 16.1:10.2 |
| eased_4ms | 0.26 | +4.6 | 4 | 12.3:7.3, 16.7:9.6, 19.9:10.5, 24.4:10.5 |
| eased_6ms | 0.28 | +7.4 | 3 | 16.6:11.8, 19.8:13.4, 23.8:13.8 |
| eased_8ms | 0.73 | +1.7 | 2 | 7.5:7.2, 16.3:13.7 (two points only; the row was missing here until 11 December 2026, the CSV had them) |

**Zhang et al. 2025, Fig. 8d: the force's height Zr (m above the board) by the angle of attack**

| Series | AoA:Zr |
|---|---|
| outhaul_on_4ms | 1.5:1.23, 5.4:1.81, 8.8:1.97, 12.4:2.07, 16.7:2.09 |
| outhaul_on_6ms | 1.3:1.08, 5.3:1.72, 8.8:1.89, 12.2:2.01, 16.6:2.05 |
| outhaul_on_8ms | 1.1:0.91, 5.1:1.63, 8.5:1.81, 12.0:1.95, 16.1:2.04 |
| eased_4ms | 8.1:1.74, 12.3:1.95, 16.7:2.05, 19.9:2.01, 24.4:2.02 |
| eased_6ms | 8.1:1.68, 12.1:1.88, 16.6:1.99, 19.8:2.00, 23.8:1.99 |
| eased_8ms | 7.5:1.60, 12.1:1.82, 16.3:1.96, 20.2:2.02, 24.2:1.97 |

**Hou et al. 2024, Fig. 11a: each part's lift (over the whole sail's area), foot to head, and their sum against Fig. 9a's whole sail**

| AoA | Part 1 (foot) | 2 | 3 | 4 | 5 | 6 (head) | Sum | Whole sail |
|---|---|---|---|---|---|---|---|---|
| 3 | 0.050 | 0.071 | 0.066 | 0.044 | 0.023 | 0.009 | 0.262 | 0.266 |
| 6 | 0.078 | 0.108 | 0.105 | 0.081 | 0.053 | 0.026 | 0.450 | 0.457 |
| 9 | 0.106 | 0.145 | 0.142 | 0.116 | 0.082 | 0.043 | 0.633 | 0.645 |
| 12 | 0.133 | 0.180 | 0.176 | 0.148 | 0.109 | 0.060 | 0.805 | 0.811 |
| 15 | 0.160 | 0.213 | 0.210 | 0.180 | 0.135 | 0.072 | 0.969 | 0.973 |
| 18 | 0.184 | 0.243 | 0.238 | 0.205 | 0.151 | 0.067 | 1.089 | 1.094 |
| 20 | 0.200 | 0.261 | 0.254 | 0.218 | 0.143 | 0.064 | 1.139 | 1.142 |
| 23 | 0.218 | 0.282 | 0.269 | 0.211 | 0.123 | 0.063 | 1.165 | 1.169 |
| 24 | 0.223 | 0.287 | 0.270 | 0.203 | 0.119 | 0.062 | 1.164 | 1.168 |
| 26 | 0.229 | 0.292 | 0.260 | 0.183 | 0.116 | 0.061 | 1.142 | 1.149 |
| 28 | 0.229 | 0.287 | 0.241 | 0.168 | 0.114 | 0.061 | 1.100 | 1.106 |
| 38 | 0.156 | 0.224 | 0.190 | 0.151 | 0.111 | 0.062 | 0.894 | 0.899 |
| 53 | 0.121 | 0.169 | 0.153 | 0.129 | 0.099 | 0.055 | 0.726 | 0.732 |

**Each part's stall (Fig. 11a): its peak and the angle of it, its slope (whole-sail area) and its zero-lift angle**

| Part | Peak | Slope 2-13 deg | Zero lift |
|---|---|---|---|
| part1_foot | 0.230 at 26 | 0.0093 | -2.3 |
| part2 | 0.292 at 26 | 0.0122 | -2.8 |
| part3 | 0.271 at 24 | 0.0123 | -2.4 |
| part4 | 0.218 at 20 | 0.0117 | -0.8 |
| part5 | 0.151 at 18 | 0.0096 | +0.6 |
| part6_head | 0.072 at 15 | 0.0057 | +1.5 |

**Each part's own (sectional) coefficients: Fig. 11 over the part's share of the area. Still 3D: each part's downwash is in them**

| Part | Area share | Slope per deg | Peak CL | CL at 12 | CD at 12 | Zero lift |
|---|---|---|---|---|---|---|
| part1_foot | 0.178 | 0.0524 | 1.29 at 26 | 0.745 | 0.228 | -2.3 |
| part2 | 0.215 | 0.0568 | 1.36 at 26 | 0.836 | 0.145 | -2.8 |
| part3 | 0.202 | 0.0611 | 1.34 at 24 | 0.871 | 0.136 | -2.4 |
| part4 | 0.177 | 0.0660 | 1.23 at 20 | 0.838 | 0.097 | -0.8 |
| part5 | 0.142 | 0.0678 | 1.07 at 18 | 0.769 | 0.073 | +0.6 |
| part6_head | 0.087 | 0.0660 | 0.83 at 15 | 0.689 | 0.094 | +1.5 |

## The default sail as strips (planform.py)

```
Sail from the tack 0.19 m to the head 5.24 m above the mast foot (luff 5.05 m along the mast; config luff_m 5.22).
Area 8.53 m2 (config 8.0); area centre 2.42 m up the mast (0.463 of luff_m; ce_height_fraction is 0.41); geometric aspect ratio luff^2/area 2.99 (config 3.41).

10 equal strips up the luff: height of the strip's middle (m), its chord at the middle (m), its area (m2), the share of the area
   1  y  0.44  chord  1.99  area 0.806  share 0.095  mast bend there 0.00
   2  y  0.95  chord  2.14  area 1.078  share 0.126  mast bend there 0.00
   3  y  1.45  chord  2.20  area 1.105  share 0.130  mast bend there 0.00
   4  y  1.96  chord  2.12  area 1.071  share 0.126  mast bend there 0.01
   5  y  2.46  chord  2.01  area 1.012  share 0.119  mast bend there 0.06
   6  y  2.97  chord  1.85  area 0.935  share 0.110  mast bend there 0.13
   7  y  3.47  chord  1.66  area 0.840  share 0.098  mast bend there 0.23
   8  y  3.98  chord  1.44  area 0.726  share 0.085  mast bend there 0.37
   9  y  4.48  chord  1.18  area 0.594  share 0.070  mast bend there 0.53
  10  y  4.99  chord  0.88  area 0.358  share 0.042  mast bend there 0.73

Scaled to the config (luff 5.22 m, area 8.0 m2): heights x 1.034, chords x 0.908; the largest chord 2.00 m (Zhang et al.: 'maximum chord 2.0 m', on a 2.3 m wishbone; boom_m 2.2).
  eta = share of the luff from the tack; chord in m; local chord / mean chord
  eta 0.05  0.26 m up  chord 1.81  c/c_mean 1.18
  eta 0.15  0.78 m up  chord 1.94  c/c_mean 1.27
  eta 0.25  1.30 m up  chord 2.00  c/c_mean 1.30
  eta 0.35  1.83 m up  chord 1.93  c/c_mean 1.26
  eta 0.45  2.35 m up  chord 1.82  c/c_mean 1.19
  eta 0.55  2.87 m up  chord 1.68  c/c_mean 1.10
  eta 0.65  3.39 m up  chord 1.51  c/c_mean 0.99
  eta 0.75  3.92 m up  chord 1.31  c/c_mean 0.85
  eta 0.85  4.44 m up  chord 1.07  c/c_mean 0.70
  eta 0.95  4.96 m up  chord 0.80  c/c_mean 0.52

Six equal-height parts (Hou et al. 2024's division; the shares turn a part's coefficient over the whole area into its own):
  part 1: share 0.178, mean chord 1.81 m
  part 2: share 0.215, mean chord 2.18 m
  part 3: share 0.202, mean chord 2.04 m
  part 4: share 0.177, mean chord 1.79 m
  part 5: share 0.142, mean chord 1.43 m
  part 6: share 0.087, mean chord 0.88 m
```

The 3D sail the game draws (tools/blender/build_rig_models.py) is the traced outline on the game's 5.26 m mast: 8.53 m² on a 5.05 m luff, 7 % more area than the configured 8.0 on a shorter luff. That is the picture, not the physics; the strips take the traced shape scaled to the config's luff and area, which gives the largest chord 2.0 m, the tunnel paper's own figure for the sail's maximum chord.

## Plain lifting-line theory on that planform (llt_quick.py)

```
Sail: luff 5.22 m, area 8.0 m2, aspect ratio 3.41; area centre at 0.441 of the luff
Formula 2 pi AR / (AR + 2): 0.0691 per degree
Open air: lift slope 0.0675 per degree, force height 0.475 of the luff (2.48 m along the mast, 2.36 m above the foot at 18 deg rake)
Deck as a perfect mirror: lift slope 0.0868 per degree, force height 0.430 of the luff (2.25 m along the mast, 2.14 m above the foot at 18 deg rake)
```

The measured force height (Zr 2.07 to 2.09 m above the board at 12 to 17 deg in 4 m/s, where the sail twists least) is, along the mast, 0.44 of the luff if the force acts at a quarter of the chord and 0.46 if at the game's 0.35 of the boom (the square boom at the tunnel's trim, boom about 15 deg off the board, 18 deg rake, the mast foot 1.6 cm over the deck). That lies between open air's 0.475 and the perfect mirror's 0.43, and the twist that already lowers the top's load at 4 m/s puts the untwisted equivalent higher still. So the board works as a partial mirror: the foot is not sealed (the HGO's foot rises from the tack to the clew, and Mok et al. 2024 found the foot's vortex the largest drag even with a wall 'near' the foot). The seal is a parameter to fit (the plan's gap factor g), not an assumption to make.
