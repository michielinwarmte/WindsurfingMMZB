# Why the rig stands too upright: the study (track P, 19 Dec 2026)

For Max and Michiel. A study: nothing in the physics was changed in any commit. "Rake" = the mast tipped
back, seen from the side. "Lean" = the mast tipped to windward, seen from ahead. "CE" = the sail's centre
of effort, the point where its whole pull acts. Every number names its run (the command, from the repo
root of `WindsurfingMMZB-graphics-rig`, Git Bash, `$GODOT` = Godot 4.7.2) or its source; guesses are
marked "estimate". The facts before today are in `rig_rake_for_the_team.md`; they are not repeated here.

## 1. What the player sees (P1)

Beam reach (TWA 90), flat water, steady wind, starboard tack, the default gear (`board_default.tres`
2.28 m 117 l, `sail_default.tres` 8.0 m², max rake 25 deg). Medians over 15 to 40 s of sailing.

| Who sails | 12 kt | 18 kt | 24 kt |
|---|---|---|---|
| **Autopilot** (game's windsurfer scene) rake / lean / boom at the hands / speed | 9.0 / 10.8 deg / 1.41 m / 12.1 kn | **17.6 / 21.6 deg / 1.16 m** / 23.2 kn | **16.6 / 22.0 deg / 1.19 m** / 27.0 kn |
| **Player, beginner, hands-off** (game's windsurfer scene) | 6.4 / 7.3 deg / 1.45 m / 12.5 kn | **10.6 / 9.7 deg / 1.38 m** / 22.0 kn | **9.5 / 9.9 deg / 1.40 m** / 24.4 kn |
| Player, beginner, hands-off, matrix harness, mouse body centred (rake / lean / speed) | 8.2 / 7.9 deg / 13.9 kn | 9.0 / 13.6 deg / 25.6 kn | 8.4 / 13.7 deg / 28.8 kn |
| Player, advanced, hands-off | rake 0, lean 0, no sheet: the board stops (0.3 to 1.3 m/s) | same | same |
| Videos (`tools/video/reality_cases.json`, `research/stance_from_videos.md`) | | rake 31 +-5, lean 24, boom about 0.94 m | same |

Rake and lean are the physics' own (`sim.rake_deg`, `sim.rig_lean_deg`); the mast as drawn reads 0.8 to
1.4 deg more rake and 0.1 to 1 deg more lean (`mast_rake_deg`, `mast_lean_deg` in the same runs). "Boom at
the hands" is the drawn boom's height above the deck at the hands (`boom_above_deck_m`).

Runs (output in `.sim_output/rake_study/`, not in git):
- Autopilot: `"$GODOT" --headless --no-header --path Game -s res://dev/figure_stance.gd -- --winds=12,18,24 --tacks=starboard --twa=90`
- Player in the game's scene: the same with `--pilot=player` (an option added to `figure_stance.gd` today:
  the scene's `PlayerController` in beginner mode, auto-sheet on, no keys, no mouse body).
- Matrix harness: `"$GODOT" --headless --no-header --path Game -s res://dev/run_matrix.gd -- --out_dir=../.sim_output/rake_study/m_beg_body --only=straight --winds=12,18,24 --every=6 --body_carve=0 --body_back=0`;
  the same without the two body options gives the same numbers to the last digit; means of the CSV's last
  15 s. Advanced: `--controller.mode=1 --controller.auto_sheet=0`.

**What Max sees.** His round 1 launchers (`WindsurfingMMZB-play-19dec2026-graphics/c1_18kt_flat.cfg`,
`c2_24kt_waves.cfg`, read only) start with `control_mode=0` (beginner), `auto_sheet=true`, the mouse body
on and centred. So hands-off he sees the **beginner row: rake about 10 to 12 deg as drawn, lean about 10
deg, the boom about 1.38 to 1.40 m above the deck at the hands**, against 31 / 24 / 0.94 in the videos.
In c2's chop the older reality check read the same picture on race gear: rake 10.6 to 14.2, lean 10.2 to
11.5 (`rig_rake_for_the_team.md` section 5). The autopilot rows (17 to 18 deg) are what the AI boards and
the figure tools show, not Max's own board.

**Why the player's rig is more upright than the autopilot's** (proven from the code and the CSV): the
beginner steers with `Helm.steer` (`player_controller.gd:1160`), which sets the rig's sideways tilt to
minus the rake. In the matrix run at 18 kt rake = 0.361 and tilt = -0.361 (`m_beg_body/straight_18.csv`);
the tilt's 0.361 x 30 deg (`rig_tilt_range_deg`) = 10.8 deg stands the rig up from the body's 0.978 x 25 =
24.5 deg of hang: 24.5 - 10.8 = 13.7 deg, the measured 13.6. The autopilot uses `Helm.hold_rake_first`:
the rake takes the helm and the lean stays the body's. Why the player's rake (9 to 11 deg) is lower than
the autopilot's (17 to 18): not proven; the player's turn-rate loop and the autopilot's course loop settle
in different places, and the tilt steers too (estimate).
