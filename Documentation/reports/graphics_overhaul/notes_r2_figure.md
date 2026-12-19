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

## F1, F2, F3: built as a trial, OFF in the game (10:20 to 11:00)

**State in the game:** round 1's seat, unchanged, with one change: the head is held nearly upright
(`HEAD_UPRIGHT_SHARE` 0.8 of the way from the chest's up to the vertical; round 1: 0.5; the videos: "head
level, chin up"). Tests `figure` (29) and `sailor` (60) green, `tools/check.sh` 649 files, 0 failed.

**The trial** (`FigureSkeleton.seat_from_search`, `ceiling_hold`, both `false`; turned on with
`--seat=search --ceiling=1` in the probe and in `figure_view.gd`):
- `_search_seat`: the ceiling sets how far the shoulders hang under the hands (between the chin and the nose,
  0.025 m under the eyes); the power (true wind at the sail, eased) sets the trunk (32 to 22 degrees in
  space); the shoulders go out as far as the arms and both legs allow (closed form per limb); if the arms
  would bend tighter than 0.84 of their length the trunk leans further (8-degree steps, then 3 halvings);
  no trunk that keeps both legs on the straps: round 1's seat. A slow correction (`_rise_correction_m`)
  fixes the search's aim from what came out. The way out leans toward a point windward of the feet's middle
  (`AWAY_BALANCE_SHARE`), so the front leg reaches when the boom is aft. The loop may hang to 0.5 m.
- `_hold_ceiling`: the trunk turns toward upright, then the hips rise (legs within 0.97), both eased.

**Why it is off:** with it on, 7 of the figure's mapping tests fail (5 with the ceiling alone):
`test_knees_take_the_physics_knee_give`, `test_hanging_back_keeps_the_arms_long`,
`test_the_drop_lowers_the_hips_hanging_out`, `test_pulled_in_bends_the_arms`,
`test_near_a_catapult_the_body_sinks_and_the_head_goes_back`, `test_planing_hooked_in_on_both_tacks` (back
leg 0.0006 longer than the front), `test_standing_at_low_speed` (elbows 44 to 48 at 6 kt). The cause: the
pose sits at the ceiling, so every sink the physics' body asks for (knee give, drop, brace) would lift the
hands over the eyes, and the ceiling cancels it; under the upright rig at low speed the only way under the
ceiling is an upright body with folded arms. Choosing between the ceiling and those mappings is the lead's
(the plan says the ceiling, the tests say the mappings), so I left the game as it was and wrote it down.

**Trial numbers, t = 20 s (same columns as the before table):**

| 12 kt starboard autopilot search ceiling | 20.0 | 9.9 | -0.02 | 0.31 | 7, 138/150, 160/153, 68/67, 0.93/0.20 | 5, 141/165, 163/155, 77/66, 0.95/0.21, +0.12 | 0.65 |
| 12 kt port autopilot search ceiling | 20.0 | 9.5 | +0.01 | 0.12 | 3, 146/155, 159/154, 73/70, 0.95/0.06 | 0, 151/177, 161/158, 85/71, 0.96/0.10, +0.19 | 0.68 |
| 18 kt starboard autopilot search ceiling | 20.0 | 23.2 | -0.02 | 0.18 | 37, 130/160, 147/154, 98/105, 0.66/0.66 | 18, 129/163, 149/149, 66/67, 0.75/0.59, +0.00 | 0.51 |
| 18 kt port autopilot search ceiling | 20.0 | 23.3 | -0.02 | 0.21 | 39, 134/160, 153/146, 107/115, 0.67/0.65 | 22, 137/162, 155/142, 77/82, 0.74/0.60, +0.01 | 0.49 |
| 24 kt starboard autopilot search ceiling | 20.0 | 27.9 | -0.02 | 0.25 | 29, 129/141, 158/142, 114/126, 0.63/0.69 | 14, 129/142, 160/137, 80/90, 0.69/0.66, +0.04 | 0.56 |
| 24 kt port autopilot search ceiling | 20.0 | 26.4 | -0.02 | 0.14 | 20, 119/129, 143/142, 83/90, 0.59/0.70 | 8, 115/136, 145/134, 57/55, 0.67/0.64, +0.03 | 0.61 |
| 12 kt starboard player search ceiling | 20.0 | 10.9 | -0.02 | 0.37 | 3, 142/148, 166/155, 69/67, 0.92/0.24 | 0, 144/168, 168/157, 79/65, 0.94/0.26, +0.10 | 0.63 |
| 12 kt port player search ceiling | 20.0 | 10.0 | -0.02 | 0.30 | 3, 143/149, 165/153, 70/69, 0.93/0.20 | 0, 146/169, 166/156, 78/66, 0.95/0.23, +0.10 | 0.64 |
| 18 kt starboard player search ceiling | 20.0 | 22.0 | -0.03 | 0.57 | 31, 144/162, 143/164, 74/77, 0.91/0.23 | 18, 152/162, 148/165, 54/49, 0.94/0.20, -0.00 | 0.52 |
| 18 kt port player search ceiling | 20.0 | 22.1 | -0.04 | 0.57 | 30, 144/162, 146/163, 69/72, 0.92/0.21 | 17, 154/162, 150/165, 50/44, 0.95/0.19, -0.02 | 0.51 |
| 24 kt starboard player search ceiling | 20.0 | 25.0 | -0.02 | 0.43 | 28, 143/161, 139/165, 108/116, 0.85/0.39 | 15, 145/173, 143/165, 85/89, 0.91/0.28, +0.02 | 0.63 |
| 24 kt port player search ceiling | 20.0 | 24.9 | -0.02 | 0.50 | 27, 144/161, 138/158, 99/105, 0.86/0.34 | 15, 147/174, 143/158, 79/80, 0.92/0.24, +0.03 | 0.61 |

**The game now (round 1's seat, the upright head), t = 20 s:**

| 12 kt starboard autopilot | 20.0 | 9.9 | +0.03 | 0.31 | 28, 117/147, 151/160, 59/63, 0.92/0.21 | 23, 120/149, 155/162, 48/29, 0.94/0.21, +0.20 | 0.67 |
| 12 kt port autopilot | 20.0 | 9.5 | +0.03 | 0.12 | 20, 130/168, 152/165, 67/68, 0.95/0.06 | 10, 139/171, 155/167, 64/59, 0.96/0.10, +0.19 | 0.68 |
| 18 kt starboard autopilot | 20.0 | 23.2 | -0.01 | 0.19 | 41, 139/164, 150/151, 103/109, 0.68/0.65 | 27, 140/172, 152/147, 81/83, 0.76/0.58, +0.03 | 0.48 |
| 18 kt port autopilot | 20.0 | 23.3 | -0.02 | 0.25 | 44, 155/154, 160/152, 112/117, 0.70/0.64 | 38, 158/177, 161/147, 98/100, 0.79/0.56, +0.04 | 0.48 |
| 24 kt starboard autopilot | 20.0 | 27.9 | -0.02 | 0.42 | 49, 175/139, 169/145, 102/105, 0.77/0.55 | 48, 180/166, 169/142, 95/94, 0.84/0.48, +0.05 | 0.46 |
| 24 kt port autopilot | 20.0 | 26.4 | -0.01 | 0.22 | 39, 148/149, 146/139, 101/105, 0.68/0.62 | 34, 148/170, 148/133, 92/92, 0.75/0.55, +0.07 | 0.52 |
| 12 kt starboard player | 20.0 | 10.9 | +0.02 | 0.37 | 26, 117/147, 154/164, 58/62, 0.92/0.25 | 20, 119/151, 157/165, 43/21, 0.93/0.27, +0.15 | 0.65 |
| 12 kt port player | 20.0 | 10.0 | +0.01 | 0.30 | 23, 123/153, 154/161, 62/66, 0.93/0.19 | 16, 127/157, 157/163, 48/35, 0.94/0.22, +0.12 | 0.65 |
| 18 kt starboard player | 20.0 | 22.0 | -0.04 | 0.46 | 18, 138/162, 158/164, 74/76, 0.88/0.38 | 7, 140/176, 161/164, 60/55, 0.91/0.35, -0.03 | 0.55 |
| 18 kt port player | 20.0 | 22.1 | -0.05 | 0.44 | 19, 141/162, 160/163, 77/79, 0.88/0.38 | 9, 144/178, 163/163, 64/59, 0.91/0.35, -0.03 | 0.55 |
| 24 kt starboard player | 20.0 | 25.0 | -0.04 | 0.41 | 22, 144/158, 158/161, 102/106, 0.85/0.43 | 12, 148/177, 161/161, 91/89, 0.91/0.35, -0.00 | 0.61 |
| 24 kt port player | 20.0 | 24.9 | -0.03 | 0.46 | 22, 144/156, 155/150, 101/104, 0.85/0.40 | 13, 148/174, 158/151, 92/90, 0.90/0.34, +0.03 | 0.60 |

**What the trial gets:** the ceiling on every planing row and at 12 kt except 12 kt port on the autopilot
(+0.01; round 1 +0.03); at 24 kt the trunk 29 and 20 in space (14 and 8 in the side picture, the videos'
5 to 15), hip angle 119 to 129 (round 1 148 to 175), front elbow 114 at 24 kt starboard (round 1 102). It
does not get the front elbow at 18 kt above round 1 (98 to 107 against 103 to 112): on the autopilot's 18 kt
rig the front leg's reach binds (the hands 1.12 m over the ankles, 0.26 m to windward and 0.46 m behind the
front foot), so with the hands under the eyes the shoulders cannot go further out. At 24 kt port the elbows
fall to 83/90 (round 1 101/105) for the tucked trunk. On the player's controller the boom stands 1.39 m
over the deck right above the front ankle: the search finds little room (elbows 69 to 77 at 18 kt, as round
1's 74 to 77) and the hips sit 0.57 m from the physics' body (round 1 0.44 to 0.46).

**Gusty reach at 24 kt** (`--manoeuvre=reach --gusts=1 --start=15`, 14 to 27 s, trial): the higher hand at
worst -0.003 m (autopilot) and -0.004 m (player).

**The 18 kt gybe** (`--manoeuvre=gybe`): trial: the higher hand at worst +0.305 m at 30.0 s (game +0.336),
worst per tick pelvis 2.0 cm, head 5.1, knee 4.0 (round 1 2.2, 6.0, 4.4: met). After the flip (33.5 to 37 s)
the trial stands tall (trunk 1 to 9 degrees, hips 0.87 to 0.94 m) and the hands are still 0.04 to 0.19 m
over the eyes: the boom is 1.58 to 1.74 m over the deck there and the legs are at full reach. F3's ceiling
cannot be met by the figure (kind b, `physics_requests_r2_figure.md`). The flip time (S's 0.2 to 1.0 s) was
not tried: no time.

**Cost, back to back** (24 kt, 40 s, `--cost=1`, the board's after_step): round 1 0.3772 and 0.3702 ms a
tick, trial 0.3827 and 0.3783: +0.006 to +0.008 ms (budget 0.02).

**Pictures** (`.screenshots/r2_figure/`, opened): `sheet_close_round1_vs_trial.jpg` (side and ahead, 18 and
24 kt; "round 1" there is the game now, with the upright head), `sheet_side_round1_vs_trial.jpg` and
`sheet_ahead_round1_vs_trial.jpg` next to the real frames. My look: at 24 kt the trial is more upright and
compact but reads as standing tall with bent arms, not as the videos' low seat; not clearly better than
round 1's lean. Not looked at: windward and the player's camera.

**Next:** the lead decides ceiling against mappings; then the tests' expectations or the hold's reach (let
the cues' sinks through for a moment near a fall); the 18 kt elbows need the boom lower (track P).

## F4 The candidate picture: the stance on track P's raked rig (11:03 to 11:15)

The lead's decision: the search and the ceiling stay off; the upright head stays. F4: the probe and `figure_view.gd`
take `--sail.<field>=` (and the other `PhysicsOverrides` groups, the shared parser `Game/dev/physics_overrides.gd`,
as main.gd hands them over); nothing under `Game/sim/` or `Game/config/` changed. The probe prints the rake, the
lean and the boom's height at the hands (last column) and no longer has its debug lines.

Autopilot, t = 20 s, same columns as above. (a) the game now; (b) the game now with `--sail.strip_sail=1
--sail.max_rake_deg=40`; (c) `--seat=search --ceiling=1` on that rig:

| (a) 18 kt starboard autopilot | 20.0 | 23.2 | -0.01 | 0.19 | 41, 139/164, 150/151, 103/109, 0.68/0.65 | 27, 140/172, 152/147, 81/83, 0.76/0.58, +0.03 | 0.48 | 19, 23; 1.16 |
| (a) 18 kt port autopilot | 20.0 | 23.3 | -0.02 | 0.25 | 44, 155/154, 160/152, 112/117, 0.70/0.64 | 38, 158/177, 161/147, 98/100, 0.79/0.56, +0.04 | 0.48 | 18, 23; 1.16 |
| (a) 24 kt starboard autopilot | 20.0 | 27.9 | -0.02 | 0.42 | 49, 175/139, 169/145, 102/105, 0.77/0.55 | 48, 180/166, 169/142, 95/94, 0.84/0.48, +0.05 | 0.46 | 18, 23; 1.18 |
| (a) 24 kt port autopilot | 20.0 | 26.4 | -0.01 | 0.22 | 39, 148/149, 146/139, 101/105, 0.68/0.62 | 34, 148/170, 148/133, 92/92, 0.75/0.55, +0.07 | 0.52 | 19, 24; 1.18 |
| (b) 18 kt starboard autopilot raked | 20.0 | 16.6 | -0.05 | 0.29 | 69, 114/137, 154/134, 135/160, 0.85/0.34 | 37, 166/160, 158/139, 52/99, 0.88/0.35, -0.10 | 0.44 | 31, 17; 1.04 |
| (b) 18 kt port autopilot raked | 20.0 | 16.4 | -0.05 | 0.23 | 67, 120/146, 151/132, 139/160, 0.83/0.36 | 39, 166/163, 155/137, 77/117, 0.86/0.37, -0.07 | 0.45 | 30, 18; 1.05 |
| (b) 24 kt starboard autopilot raked | 20.0 | 19.3 | -0.24 | 0.14 | 38, 175/132, 163/135, 105/118, 0.82/0.43 | 36, 175/177, 165/136, 93/96, 0.87/0.37, -0.36 | 0.67 | 31, 16; 1.06 |
| (b) 24 kt port autopilot raked | 20.0 | 20.8 | -0.17 | 0.13 | 40, 165/139, 158/136, 126/143, 0.72/0.58 | 38, 165/175, 160/133, 114/126, 0.79/0.51, -0.22 | 0.65 | 31, 21; 1.04 |
| (c) 18 kt starboard autopilot search ceiling raked | 20.0 | 16.6 | -0.02 | 0.32 | 45, 117/138, 129/92, 102/115, 0.61/0.49 | 17, 128/133, 141/99, 50/55, 0.66/0.52, -0.02 | 0.45 | 31, 17; 1.04 |
| (c) 18 kt port autopilot search ceiling raked | 20.0 | 16.4 | -0.02 | 0.24 | 45, 119/139, 129/95, 106/120, 0.62/0.49 | 17, 128/134, 140/101, 55/62, 0.67/0.52, -0.02 | 0.46 | 30, 18; 1.05 |
| (c) 24 kt starboard autopilot search ceiling raked | 20.0 | 19.3 | -0.03 | 0.23 | 49, 117/145, 134/90, 105/119, 0.65/0.44 | 22, 142/144, 143/101, 58/65, 0.72/0.44, -0.02 | 0.44 | 31, 16; 1.06 |
| (c) 24 kt port autopilot search ceiling raked | 20.0 | 20.8 | -0.02 | 0.18 | 30, 113/107, 124/91, 104/118, 0.49/0.59 | 8, 111/101, 139/91, 60/65, 0.54/0.62, +0.00 | 0.59 | 31, 21; 1.04 |

What the numbers say: the raked rig draws rake 30 to 31 and the boom at the hands 1.03 to 1.06 m (game now 18 to
19 and 1.16 to 1.18). In figure_view's open-water run the raked board sails slower than in track P's flat-water
yaw_budget runs (16.4 to 16.6 kt at 18 kt, 19.3 to 20.8 at 24 kt, against 23 to 28 now) and the physics' lean is
smaller (0.62 at 18 kt against 0.89), so the body hangs out less. (b) keeps the hands 0.05 to 0.24 m under the eyes
(the ceiling has room); (c) sits at the ceiling again (-0.02) by its own aim (the hands near the nose), so the 7
mapping tests would most likely still fail with the search on; with round 1's seat on this rig a ceiling hold
would rarely act at 18 and 24 kt.

The sheet `.screenshots/r2_figure/sheet_candidate_raked_rig.jpg` (real | a | b | c; side, ahead, close; 18 and
24 kt), opened: the rig's slant reads like the videos' in (b) and (c). (b): the sailor stands tall and nearly
upright over the rail, legs straight, hands at chest to chin, arms bent: not hung out. (c): a crouch, the back knee
folded to about 90, trunk upright, hands at the face on bent arms. Neither is the videos' low seat with long
straight legs, hips hung out over the water and long arms; the missing part is the hang-out (the physics' lean and
speed on this rig in this run), not only the boom's height.

## F5 The body anchored to the physics' body point (11:11 to 11:20): a trial, OFF

**Step 1, measured** (probe `--times=20`, the long print's new "points" line; board axes as out to windward, up,
aft, m; `.sim_output/stance/f5_points.txt`):

| Case | physics' body point | figure hips | figure shoulders | figure eyes | hands (two) | hips from the point | hips inboard of it |
|---|---|---|---|---|---|---|---|
| player 18 stbd | +0.98, 0.57 | +0.64, 0.82 | +0.78, 1.30 | 1.50 | +0.33/+0.44 out, 1.39/1.45 up | 0.42 | 0.34 |
| player 18 port | +0.97, 0.60 | +0.63, 0.82 | +0.79, 1.30 | 1.50 | +0.43/+0.32, 1.45/1.39 | 0.40 | 0.34 |
| player 24 stbd | +0.95, 0.56 | +0.68, 0.80 | +0.87, 1.26 | 1.46 | +0.28/+0.44, 1.40/1.44 | 0.37 | 0.27 |
| player 24 port | +0.94, 0.51 | +0.65, 0.80 | +0.84, 1.27 | 1.47 | +0.42/+0.26, 1.45/1.41 | 0.41 | 0.29 |
| autopilot 18 stbd | +0.97, 0.55 | +0.87, 0.65 | +1.20, 1.03 | 1.23 | +0.62/+0.73, 1.15/1.23 | 0.15 | 0.11 |
| autopilot 24 stbd | +0.97, 0.53 | +0.79, 0.72 | +1.08, 1.05 | 1.25 | +0.49/+0.65, 1.18/1.23 | 0.39 | 0.18 |

The feet's point is at +0.22 out, 0.06 up. The premise holds: on the player's controller the figure's hips are
0.27 to 0.34 m inboard of the physics' body point and 0.25 m higher. But no body of this size can be there: hips
at the point (about 0.92 m from the feet's point) and a trunk in line put the shoulders about 1.1 m from the hands
(arm reach 0.62 m). The point is where the physics' one-body model puts the centre of mass (its height halves at
full lean), not a place a fixed body holding this boom can reach.

**Step 2, the trial** (`FigureSkeleton.seat_anchored`, `--seat=anchored` in the probe and figure_view;
`_anchor_seat`): one nearly straight line from the front ankle toward the physics' body point (legs 0.993, trunk
5 degrees more upright), leaned as far as the arms reach (0.97 of the comfortable reach) while the eyes stay a
margin over the higher hand.
- Margin 0 (the first try): player elbows (space) 123/128, 123/126, 133/139, 141/144, but the higher hand
  +0.01 to +0.05 m OVER the eyes; hips 0.33 to 0.36 m from the point. Autopilot elbows 103 to 115 (game now
  101 to 112), hands +0.01 to +0.03 over the eyes (game now -0.01 to -0.02).
- Margin 0.07 m (committed): the hands at or under the eyes (player 0.00 to -0.03, autopilot -0.04 to -0.06), but
  the elbows fall back: player 84 to 105, autopilot 80 to 94 (worse than the game now's 101 to 112).

**Step 3, the rule:** not met on any count (elbows 120 or more with the hands at or under the eyes: no; the hips
within 0.2 m of the point: no, 0.33 or more; autopilot no row worse: no). OFF. On the player's rig, opening the
elbows to 120 costs the hands going over the eyes, about 5 cm.

Pictures, opened: `.screenshots/r2_figure/sheet_f5_anchored.jpg` (player now | player anchored | autopilot now |
autopilot anchored; side, ahead, close; 18 and 24 kt). On the player's controller both stand nearly upright under
the boom with bent arms; the anchored trial is hardly different. Neither hangs out.

## F6 The free hand through the gybe's flip (11:52 to 12:10): ON in the game

The joined game (`origin/graphics/overhaul-18dec`, track S's slower flip) merged in cleanly (`e4f5c28`); the
figure, sailor, sailor_figure and drawn_rig tests passed before the change.

**What changed:** `FigureSkeleton._place_free_hand`: through the flip the free hand waits in front of the chest
along the level (0.15 m under the shoulders, 0.3 m ahead, 0.15 m to its side; the old place used the chest's own
"forward", which points down in the crouch and took the hand to the hip, 0.3 m under the shoulders), and from 0.3
of the flip's time on it blends toward its grip on the boom's new side as the boom comes round, arriving at the
flip's end. Timed by the flip's own length: `windsurfer.gd` now sets `_figure.skeleton.rig_flip_time_s =
_drawn_rig.flip_time_s()` before each pose (one line, the drawn rig's existing getter; no change to track S's
files). The hand on the mast is unchanged.

**Probe** (`--manoeuvre=gybe --every=0.1`; the free hand's height over the deck while it waits; the drawn flip
was 1.23 s in the 18 kt run and 1.60 s in the 12 kt run, both slowed boards):

| | 18 kt before | 18 kt after | 12 kt before | 12 kt after |
|---|---|---|---|---|
| free hand, lowest to highest | 0.55 to 1.45 m | 0.98 to 1.34 m | 0.50 to 1.44 m | 1.06 to 1.34 m |
| worst hand move in a tick | 8.5 cm | 7.3 cm | 8.7 cm | 7.0 cm |

**Test:** `test_free_hand_waits_at_the_chest_through_the_flip` (test_sailor_figure.gd): the windsurfer node gybes at
18 and 12 kt on both tacks, posed every 1, 2 and 8 ticks: the free hand stays over 0.8 m above the deck, no hand moves
more than 8 cm a tick, every joint a number. It fails on the old code (0.60 to 0.71 m, 8.4 cm). A 0.6 s flip was not
produced by a real gybe here (the board slows); the timing scales with the flip's length by construction.

**Pictures, opened:** `.screenshots/r2_figure/sheet_f6_free_hand_flip.jpg` (0.1 s steps, before and after, close
and high, 18 and 12 kt) and `f6_zoom.jpg`. After: the free hand stays at the chest by the body and reaches up to
the boom as it comes round; before it hung at the hip. The close camera is behind the sail for the first half
of the flip; the high view shows it. No hand through the sail or the body seen.
