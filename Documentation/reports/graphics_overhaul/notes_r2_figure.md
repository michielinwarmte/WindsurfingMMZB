# Round 2, track F notes: the sailor's stance

19 December 2026, from 10:13. Branch `graphics/r2-figure` from `d00689c`, folder
`WindsurfingMMZB-graphics-figure`. Brief: `briefs/r2_F.md`. Updated at every commit so a stopped run can be
picked up.

## F0 One ruler (done)

`tools/graphics/stance_probe.gd` (from the round 1 reviewer's probe): headless, `--controller=player` (the
player's controller hands-off at main.gd's starting push 0.75, as `main.tscn` without `--autopilot=1`),
`--table=1`, `--seat=round1` (round 1's hand-tuned seat, for back-to-back comparison), `--manoeuvre=gybe`,
`--gusts=1`, `--cost=1`. Every angle twice: in space and in figure_view's "side" picture (projected through
that camera). `Game/dev/figure_view.gd` takes `--controller=player` too. The ceiling's getter is
`FigureSkeleton.hands_over_eyes_m()`: the higher hand over the head's middle (the eye line) along the water's
vertical.

The probe reproduces round 1's review numbers at 18 kt starboard (trunk 41, hip 139/164, knee 150/151, elbow
103/109; picture trunk 27 against the reviewer's 28, hips 0.76/0.58 the same).

Choice: for the player's controller the push is set to 0.75 (main.gd `DEFAULT_PUSH_LEVEL`), because the
sailing scene does that for the player; the manoeuvre runs keep round 1's way (push unset) so their numbers
stay comparable with round 1's.

### Before (round 1's pose, `d00689c`), t = 20 s, beam reach

`| case | t | kt | higher hand over eyes m | hips off com m | space: trunk, hip f/b, knee f/b, elbow f/b, hips up/out leg | side picture: trunk, hip f/b, knee f/b, elbow f/b, hips up/out leg, hands over shoulders (torso) | loop m |`

| 12 kt starboard autopilot | 20.0 | 9.9 | +0.03 | 0.31 | 28, 117/147, 151/160, 59/63, 0.92/0.21 | 23, 120/149, 155/162, 48/29, 0.94/0.21, +0.20 | 0.67 |
| 12 kt port autopilot | 20.0 | 9.5 | +0.03 | 0.12 | 20, 130/168, 152/165, 67/68, 0.95/0.06 | 10, 139/171, 155/167, 64/59, 0.96/0.10, +0.19 | 0.68 |
| 18 kt starboard autopilot | 20.0 | 23.2 | +0.01 | 0.19 | 41, 139/164, 150/151, 103/109, 0.68/0.65 | 27, 140/172, 152/147, 81/83, 0.76/0.58, +0.03 | 0.48 |
| 18 kt port autopilot | 20.0 | 23.3 | +0.00 | 0.25 | 44, 155/154, 160/152, 112/117, 0.70/0.64 | 38, 158/177, 161/147, 98/100, 0.79/0.56, +0.04 | 0.48 |
| 24 kt starboard autopilot | 20.0 | 27.9 | -0.00 | 0.42 | 49, 175/139, 169/145, 102/105, 0.77/0.55 | 48, 180/166, 169/142, 95/94, 0.84/0.48, +0.05 | 0.46 |
| 24 kt port autopilot | 20.0 | 26.4 | +0.01 | 0.22 | 39, 148/149, 146/139, 101/105, 0.68/0.62 | 34, 148/170, 148/133, 92/92, 0.75/0.55, +0.07 | 0.52 |
| 12 kt starboard player | 20.0 | 10.9 | +0.03 | 0.37 | 26, 117/147, 154/164, 58/62, 0.92/0.25 | 20, 119/151, 157/165, 43/21, 0.93/0.27, +0.15 | 0.65 |
| 12 kt port player | 20.0 | 10.0 | +0.01 | 0.30 | 23, 123/153, 154/161, 62/66, 0.93/0.19 | 16, 127/157, 157/163, 48/35, 0.94/0.22, +0.12 | 0.65 |
| 18 kt starboard player | 20.0 | 22.0 | -0.04 | 0.46 | 18, 138/162, 158/164, 74/76, 0.88/0.38 | 7, 140/176, 161/164, 60/55, 0.91/0.35, -0.03 | 0.55 |
| 18 kt port player | 20.0 | 22.1 | -0.04 | 0.44 | 19, 141/162, 160/163, 77/79, 0.88/0.38 | 9, 144/178, 163/163, 64/59, 0.91/0.35, -0.03 | 0.55 |
| 24 kt starboard player | 20.0 | 25.0 | -0.04 | 0.41 | 22, 144/158, 158/161, 102/106, 0.85/0.43 | 12, 148/177, 161/161, 91/89, 0.91/0.35, -0.00 | 0.61 |
| 24 kt port player | 20.0 | 24.9 | -0.02 | 0.46 | 22, 144/156, 155/150, 101/104, 0.85/0.40 | 13, 148/174, 158/151, 92/90, 0.90/0.34, +0.03 | 0.60 |

What the "before" says: the ceiling fails today at 12 kt (the higher hand 1 to 3 cm over the eyes, both
controllers) and is at zero at 18 and 24 kt on the autopilot. On the player's controller the body stands
taller (hips 0.85 to 0.88 leg up) with the arms folded (front elbow 74 to 77 at 18 kt).
