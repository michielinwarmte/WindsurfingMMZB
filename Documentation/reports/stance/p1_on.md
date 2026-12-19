# Stance scoreboard: p1_on

Switches: `--stance.player_rake_first=1`

Command: `python -I tools/stance/scoreboard.py --label=p1_on --jobs=12 --switches=--stance.player_rake_first=1`

Probe cases: median over t = 15 s to 40 s from rest, beam reach, starboard tack, open water, no gusts; `sim` columns are the physics' own numbers, the others as drawn / in the side picture (tools/graphics/stance_probe.gd --score=1). Full run took 72 s.

| gear | kt | controller | rake | rake sim | lean | lean sim | boom m | body out m | body up m | hang deg | hang deg (square) | shoulder-hand m | arm gap m | lean share | speed kt | wet len m | heel deg | hands over eyes m | hands over eyes square to deck cm | hands over eyes along trunk cm | arm to trunk deg | hands over shoulders (torso) | elbow f | elbow b | hips up (leg) | hips out (leg) | trunk deg | hip f | hip b | knee f | knee b | hang cam50 | trunk cam50 | hips up cam50 | hips out cam50 | hips off body m | hooked |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| default | 12 | autopilot | 10.4 | 9.0 | 11.0 | 10.8 | 1.41 | 0.54 | 0.79 | 33 | 12 | 0.59 | -0.03 | 0.50 | 12.1 | 1.81 | 0.7 | -0.01 | -3 | -5 | 100 | +0.17 | 69 | 73 | 0.95 | 0.12 | 23 | 120 | 172 | 165 | 173 | 19 | 11 | 0.90 | 0.34 | 0.24 | 1.00 |
| default | 12 | player | 9.7 | 8.2 | 9.9 | 9.8 | 1.42 | 0.45 | 0.83 | 29 | 10 | 0.54 | -0.08 | 0.41 | 10.5 | 1.87 | 0.8 | -0.01 | -3 | -5 | 100 | +0.18 | 77 | 83 | 0.95 | 0.13 | 21 | 121 | 167 | 162 | 174 | 12 | 12 | 0.90 | 0.28 | 0.22 | 1.00 |
| default | 12 | fleet | 8.7 | 6.9 | 10.0 | 10.0 | 1.44 | 0.43 | 0.84 | 29 | 9 | 0.54 | -0.08 | 0.40 | 10.3 | 1.89 | 0.8 | -0.00 | -2 | -4 | 110 | +0.19 | 69 | 75 | 0.95 | 0.12 | 23 | 121 | 168 | 163 | 173 | 12 | 13 | 0.91 | 0.28 | 0.24 | 1.00 |
| default | 18 | autopilot | 18.4 | 17.5 | 22.5 | 21.4 | 1.17 | 0.94 | 0.56 | 59 | 41 | 0.77 | +0.15 | 0.87 | 23.0 | 1.30 | 1.7 | -0.02 | -6 | -6 | 63 | +0.20 | 107 | 112 | 0.93 | 0.17 | 5 | 136 | 158 | 165 | 169 | 57 | 33 | 0.79 | 0.56 | 0.20 | 1.00 |
| default | 18 | player | 20.0 | 18.8 | 22.9 | 21.7 | 1.13 | 0.96 | 0.55 | 59 | 42 | 0.74 | +0.12 | 0.87 | 23.0 | 1.30 | 3.3 | -0.02 | -4 | -3 | 61 | +0.28 | 117 | 123 | 0.92 | 0.18 | 5 | 131 | 158 | 163 | 167 | 57 | 34 | 0.77 | 0.59 | 0.17 | 1.00 |
| default | 18 | fleet | 20.4 | 19.1 | 22.7 | 21.6 | 1.12 | 0.96 | 0.55 | 58 | 41 | 0.73 | +0.11 | 0.87 | 22.7 | 1.32 | 3.9 | -0.01 | -3 | -3 | 60 | +0.32 | 116 | 123 | 0.92 | 0.18 | 4 | 127 | 160 | 160 | 167 | 55 | 33 | 0.77 | 0.58 | 0.17 | 1.00 |
| default | 24 | autopilot | 18.1 | 16.6 | 22.8 | 22.1 | 1.18 | 0.99 | 0.56 | 59 | 50 | 0.90 | +0.28 | 0.91 | 27.2 | 1.17 | 1.7 | -0.04 | -7 | -10 | 66 | +0.15 | 97 | 100 | 0.94 | 0.14 | 26 | 162 | 143 | 171 | 165 | 61 | 41 | 0.83 | 0.49 | 0.35 | 1.00 |
| default | 24 | player | 19.6 | 18.6 | 21.7 | 20.5 | 1.17 | 0.91 | 0.57 | 58 | 43 | 0.79 | +0.17 | 0.83 | 25.4 | 1.31 | 3.1 | -0.03 | -4 | -5 | 62 | +0.27 | 122 | 130 | 0.93 | 0.16 | 10 | 138 | 156 | 165 | 167 | 56 | 34 | 0.81 | 0.53 | 0.19 | 1.00 |
| default | 24 | fleet | 19.2 | 18.2 | 21.4 | 20.4 | 1.18 | 0.91 | 0.57 | 57 | 42 | 0.79 | +0.17 | 0.82 | 25.0 | 1.31 | 2.8 | -0.03 | -4 | -5 | 63 | +0.26 | 119 | 127 | 0.93 | 0.16 | 10 | 141 | 155 | 166 | 168 | 55 | 34 | 0.81 | 0.53 | 0.20 | 1.00 |
| 117_7.4 | 12 | autopilot | -5.8 | -6.0 | 4.1 | 4.0 | 1.57 | 0.18 | 0.92 | 18 | 8 | 0.54 | -0.08 | 0.17 | 5.1 | 2.28 | 0.5 | +0.13 | +12 | +7 | 110 | +0.48 | 97 | 100 | 0.95 | 0.08 | 9 | 155 | 175 | 135 | 161 | 17 | 16 | 0.87 | 0.14 | 0.04 | 0.00 |
| 117_7.4 | 12 | player | -6.3 | -6.1 | 4.3 | 4.3 | 1.57 | 0.18 | 0.92 | 17 | 8 | 0.53 | -0.09 | 0.17 | 5.1 | 2.28 | 0.6 | +0.14 | +12 | +6 | 109 | +0.49 | 97 | 99 | 0.95 | 0.08 | 10 | 156 | 176 | 135 | 161 | 17 | 17 | 0.87 | 0.14 | 0.03 | 0.00 |
| 117_7.4 | 12 | fleet | -5.9 | -6.3 | 4.3 | 4.3 | 1.57 | 0.18 | 0.92 | 17 | 8 | 0.54 | -0.08 | 0.17 | 5.1 | 2.28 | 0.5 | +0.13 | +12 | +6 | 110 | +0.48 | 97 | 99 | 0.95 | 0.09 | 10 | 155 | 175 | 135 | 161 | 17 | 15 | 0.87 | 0.15 | 0.04 | 0.00 |
| 117_7.4 | 18 | autopilot | 20.8 | 20.0 | 23.3 | 22.0 | 1.11 | 0.96 | 0.57 | 59 | 42 | 0.73 | +0.11 | 0.88 | 23.9 | 1.29 | 1.8 | -0.01 | -6 | -6 | 60 | +0.22 | 116 | 122 | 0.92 | 0.18 | 8 | 136 | 155 | 164 | 167 | 58 | 37 | 0.77 | 0.59 | 0.17 | 1.00 |
| 117_7.4 | 18 | player | 21.9 | 20.6 | 23.1 | 21.7 | 1.09 | 0.96 | 0.57 | 58 | 41 | 0.71 | +0.09 | 0.87 | 23.4 | 1.28 | 3.3 | -0.02 | -5 | -4 | 58 | +0.29 | 121 | 128 | 0.91 | 0.19 | 6 | 127 | 159 | 160 | 165 | 55 | 36 | 0.75 | 0.60 | 0.15 | 1.00 |
| 117_7.4 | 18 | fleet | 22.3 | 21.0 | 23.2 | 21.6 | 1.09 | 0.95 | 0.56 | 58 | 41 | 0.71 | +0.09 | 0.87 | 23.5 | 1.30 | 3.4 | -0.01 | -4 | -4 | 57 | +0.31 | 123 | 131 | 0.91 | 0.19 | 3 | 125 | 160 | 160 | 166 | 56 | 35 | 0.75 | 0.60 | 0.14 | 1.00 |
| 117_7.4 | 24 | autopilot | 21.2 | 20.2 | 22.3 | 21.1 | 1.13 | 0.95 | 0.56 | 59 | 47 | 0.82 | +0.20 | 0.87 | 27.3 | 1.24 | 1.9 | -0.03 | -7 | -7 | 61 | +0.22 | 120 | 127 | 0.93 | 0.17 | 19 | 151 | 147 | 169 | 165 | 59 | 40 | 0.79 | 0.56 | 0.23 | 1.00 |
| 117_7.4 | 24 | player | 22.4 | 21.0 | 21.8 | 20.4 | 1.13 | 0.91 | 0.58 | 57 | 42 | 0.75 | +0.13 | 0.82 | 26.2 | 1.29 | 2.9 | -0.05 | -7 | -7 | 59 | +0.24 | 129 | 141 | 0.93 | 0.17 | 10 | 137 | 156 | 164 | 167 | 55 | 36 | 0.79 | 0.55 | 0.17 | 1.00 |
| 117_7.4 | 24 | fleet | 21.9 | 21.1 | 21.3 | 20.0 | 1.13 | 0.90 | 0.58 | 57 | 42 | 0.76 | +0.14 | 0.82 | 25.6 | 1.30 | 2.8 | -0.05 | -8 | -7 | 59 | +0.22 | 126 | 137 | 0.93 | 0.17 | 11 | 137 | 157 | 164 | 167 | 55 | 35 | 0.80 | 0.54 | 0.18 | 1.00 |
| 97_5.7 | 12 | autopilot | -9.0 | -8.3 | 2.3 | 2.3 | 1.49 | 0.11 | 0.96 | 12 | 2 | 0.45 | -0.17 | 0.10 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | -1 | 86 | +0.29 | 90 | 99 | 0.97 | 0.05 | 6 | 163 | 174 | 142 | 167 | 9 | 20 | 0.92 | 0.03 | 0.01 | 0.00 |
| 97_5.7 | 12 | player | -8.6 | -8.1 | 2.4 | 2.4 | 1.49 | 0.11 | 0.96 | 12 | 2 | 0.45 | -0.17 | 0.10 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | +0 | 85 | +0.29 | 90 | 100 | 0.97 | 0.05 | 5 | 163 | 175 | 142 | 167 | 9 | 20 | 0.92 | 0.02 | 0.01 | 0.00 |
| 97_5.7 | 12 | fleet | -9.4 | -8.9 | 2.4 | 2.4 | 1.49 | 0.11 | 0.96 | 12 | 1 | 0.46 | -0.16 | 0.09 | 4.2 | 2.30 | 0.8 | +0.03 | +1 | -1 | 86 | +0.28 | 90 | 99 | 0.97 | 0.06 | 8 | 168 | 173 | 144 | 167 | 8 | 21 | 0.93 | 0.02 | 0.01 | 0.00 |
| 97_5.7 | 18 | autopilot | 16.8 | 15.9 | 10.6 | 10.2 | 1.20 | 0.68 | 0.75 | 37 | 12 | 0.74 | +0.12 | 0.64 | 19.2 | 1.52 | 1.0 | -0.08 | -13 | -17 | 61 | +0.08 | 104 | 113 | 0.94 | 0.12 | 27 | 115 | 164 | 159 | 172 | 28 | 8 | 0.87 | 0.39 | 0.23 | 1.00 |
| 97_5.7 | 18 | player | 21.4 | 19.9 | 18.3 | 16.9 | 1.07 | 0.77 | 0.73 | 41 | 15 | 0.65 | +0.03 | 0.71 | 20.7 | 1.43 | 1.5 | -0.09 | -16 | -25 | 49 | +0.07 | 117 | 130 | 0.93 | 0.14 | 28 | 108 | 159 | 157 | 172 | 34 | 15 | 0.83 | 0.46 | 0.18 | 1.00 |
| 97_5.7 | 18 | fleet | 19.3 | 18.2 | 16.8 | 16.0 | 1.14 | 0.71 | 0.73 | 40 | 18 | 0.64 | +0.02 | 0.66 | 19.5 | 1.45 | 1.5 | -0.06 | -13 | -17 | 52 | +0.10 | 111 | 122 | 0.93 | 0.14 | 21 | 114 | 166 | 158 | 171 | 35 | 18 | 0.84 | 0.44 | 0.15 | 1.00 |
| 97_5.7 | 24 | autopilot | 24.0 | 25.0 | 15.8 | 14.6 | 1.01 | 0.97 | 0.52 | 59 | 42 | 0.90 | +0.28 | 0.88 | 30.5 | 1.30 | 3.5 | -0.06 | -12 | -11 | 44 | +0.23 | 148 | 160 | 0.91 | 0.17 | 11 | 129 | 155 | 153 | 154 | 59 | 45 | 0.78 | 0.46 | 0.30 | 1.00 |
| 97_5.7 | 24 | player | 25.6 | 25.0 | 15.3 | 14.1 | 1.04 | 0.72 | 0.74 | 39 | 19 | 0.82 | +0.20 | 0.66 | 23.1 | 1.32 | 2.8 | -0.12 | -18 | -34 | 43 | +0.05 | 131 | 153 | 0.93 | 0.16 | 20 | 114 | 153 | 159 | 167 | 33 | 19 | 0.85 | 0.41 | 0.26 | 1.00 |
| 97_5.7 | 24 | fleet | 24.6 | 23.6 | 18.5 | 17.0 | 1.02 | 0.82 | 0.69 | 46 | 28 | 0.72 | +0.10 | 0.74 | 25.1 | 1.29 | 3.4 | -0.10 | -15 | -23 | 43 | +0.12 | 135 | 153 | 0.93 | 0.16 | 21 | 121 | 157 | 156 | 164 | 43 | 30 | 0.82 | 0.46 | 0.19 | 1.00 |

## Against video 08, in its camera (40 degrees off square toward the bow, windward side)

The game's median over t = 15 to 40 s, default gear, in a picture taken at the video's own angle (`--view_yaw=40`), against video 08's own ranges (`videos_stance.md`, "Per rider"). Elbow and arm to trunk are PICTURE angles here, as in the videos. in / out(+- distance to the range).

| column | video 08 | 18 kt player | 18 kt fleet | 18 kt autopilot | 24 kt player | 24 kt fleet | 24 kt autopilot |
|---|---|---|---|---|---|---|---|
| hang (front ankle to the body's centre of mass, deg) | 62 to 70 | 56 out (-6) | 55 out (-7) | 55 out (-7) | 55 out (-7) | 54 out (-8) | 60 out (-2) |
| trunk (deg from the deck's normal) | 0 to 12 | 36 out (24) | 36 out (24) | 33 out (21) | 37 out (25) | 36 out (24) | 42 out (30) |
| hip angle (front) | 83 to 107 | 150 out (43) | 148 out (41) | 151 out (44) | 156 out (49) | 158 out (51) | 169 out (62) |
| front knee | 157 to 166 | 156 out (-1) | 154 out (-3) | 159 in | 158 in | 160 in | 165 in |
| hips up (leg) | 0.09 to 0.25 | 0.76 out (0.51) | 0.75 out (0.50) | 0.79 out (0.54) | 0.80 out (0.55) | 0.81 out (0.56) | 0.83 out (0.58) |
| hips out (leg), the probe's definition | 0.71 to 0.76 | 0.60 out (-0.11) | 0.60 out (-0.11) | 0.55 out (-0.16) | 0.54 out (-0.17) | 0.53 out (-0.18) | 0.48 out (-0.23) |
| hips out (leg), from the front ankle | 0.95 to 0.97 | 0.77 out (-0.18) | 0.77 out (-0.18) | 0.73 out (-0.22) | 0.72 out (-0.23) | 0.71 out (-0.24) | 0.67 out (-0.28) |
| front elbow, picture angle | 167 to 175 | 95 out (-72) | 93 out (-74) | 88 out (-79) | 105 out (-62) | 102 out (-65) | 86 out (-81) |
| arm to trunk, picture angle | 98 to 128 | 81 out (-17) | 83 out (-15) | 81 out (-17) | 77 out (-21) | 77 out (-21) | 68 out (-30) |
| hands over the eyes, square to the deck (cm) | +0 to +19 | -3 out (-3) | -2 out (-2) | -5 out (-5) | -4 out (-4) | -4 out (-4) | -6 out (-6) |
| hands over the eyes, along the trunk (cm) | -10 to +18 | -25 out (-15) | -24 out (-14) | -25 out (-15) | -28 out (-18) | -28 out (-18) | -32 out (-22) |
| hands over the shoulders (torso) | +0.47 to +0.81 | +0.23 out (-0.24) | +0.26 out (-0.21) | +0.17 out (-0.30) | +0.22 out (-0.25) | +0.21 out (-0.26) | +0.12 out (-0.35) |
| boom as a share of the height | 0.46 to 0.51 | 0.65 out (0.13) | 0.65 out (0.13) | 0.67 out (0.15) | 0.67 out (0.15) | 0.67 out (0.16) | 0.66 out (0.14) |

## Against video 05, in its camera (55 degrees off square toward the bow, windward side)

The game's median over t = 15 to 40 s, default gear, in a picture taken at the video's own angle (`--view_yaw=55`), against video 05's own ranges (`videos_stance.md`, "Per rider"). Elbow and arm to trunk are PICTURE angles here, as in the videos. in / out(+- distance to the range).

| column | video 05 | 18 kt player | 18 kt fleet | 18 kt autopilot | 24 kt player | 24 kt fleet | 24 kt autopilot |
|---|---|---|---|---|---|---|---|
| hang (front ankle to the body's centre of mass, deg) | 55 to 62 | 57 in | 56 in | 56 in | 55 out (-0) | 54 out (-1) | 60 in |
| trunk (deg from the deck's normal) | -4 to 2 | 42 out (40) | 42 out (40) | 38 out (36) | 41 out (39) | 41 out (39) | 43 out (41) |
| hip angle (front) | 104 to 107 | 157 out (50) | 155 out (48) | 157 out (50) | 162 out (55) | 163 out (56) | 172 out (65) |
| front knee | 167 to 176 | 156 out (-11) | 153 out (-14) | 158 out (-9) | 158 out (-9) | 159 out (-8) | 164 out (-3) |
| hips up (leg) | 0.22 to 0.35 | 0.72 out (0.37) | 0.71 out (0.36) | 0.76 out (0.41) | 0.76 out (0.41) | 0.77 out (0.42) | 0.80 out (0.45) |
| hips out (leg), the probe's definition | 0.76 to 0.80 | 0.66 out (-0.10) | 0.66 out (-0.10) | 0.61 out (-0.15) | 0.60 out (-0.16) | 0.59 out (-0.17) | 0.54 out (-0.22) |
| hips out (leg), from the front ankle | 0.94 to 0.97 | 0.76 out (-0.18) | 0.77 out (-0.17) | 0.72 out (-0.21) | 0.71 out (-0.23) | 0.70 out (-0.24) | 0.66 out (-0.28) |
| front elbow, picture angle | 143 to 165 | 109 out (-34) | 108 out (-35) | 100 out (-43) | 117 out (-26) | 114 out (-29) | 96 out (-47) |
| arm to trunk, picture angle | 103 to 117 | 69 out (-34) | 70 out (-33) | 70 out (-33) | 68 out (-35) | 68 out (-35) | 64 out (-39) |
| hands over the eyes, square to the deck (cm) | -5 to +5 | -3 in | -2 in | -5 in | -4 in | -4 in | -6 out (-1) |
| hands over the eyes, along the trunk (cm) | -2 to +16 | -35 out (-33) | -34 out (-32) | -33 out (-31) | -37 out (-35) | -36 out (-34) | -38 out (-36) |
| hands over the shoulders (torso) | +0.17 to +0.50 | +0.21 in | +0.23 in | +0.16 out (-0.01) | +0.21 in | +0.20 in | +0.12 out (-0.05) |
| boom as a share of the height | 0.50 to 0.54 | 0.63 out (0.08) | 0.62 out (0.08) | 0.65 out (0.11) | 0.65 out (0.11) | 0.65 out (0.11) | 0.65 out (0.11) |

## push_check (the player's beginner controller with auto-sheet, open water with waves, gusts on, TWA 100 and 135, 150 s each)

| kt | TWA | falls | speed made good m/s | vmg m/s | sailing share | speed sailing m/s | heel lee max deg | lean mean |
|---|---|---|---|---|---|---|---|---|
| 18.0 | 100.0 | 0 | 12.915 | -2.892 | 1.000 | 12.934 | 4.19 | 0.871 |
| 24.0 | 100.0 | 0 | 14.481 | -3.024 | 1.000 | 14.492 | 4.72 | 0.811 |
| 18.0 | 135.0 | 0 | 8.370 | -6.113 | 1.000 | 8.378 | 2.94 | 0.259 |
| 24.0 | 135.0 | 0 | 14.931 | -10.860 | 1.000 | 14.940 | 9.38 | 0.724 |

Arm gap = |shoulders - hands| - 0.62 m reach; shoulders on the line from the feet through the physics' body point at 0.818 x 1.75 m (Drillis and Contini 1966); hands = the physics' grip + the game's windward_arm_offset() of the wishbone (0.285 m out). Positive: further than the arms reach. The columns compared with the videos are the ones without cam50: the side picture is square to the board (orthographic along its sideways axis), elbows and arm to trunk are true 3D angles; the cam50 columns are the old camera 50 degrees off the bow, kept for reference. See baseline.md.
