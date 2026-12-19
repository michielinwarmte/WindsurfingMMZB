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

## 2. The turning balance, term by term (P2)

**The tool.** `Game/dev/yaw_budget.gd` (new today) is the pitch budget (`pitch_budget.gd`, same case and
options) with two more sections: the yaw moments of every outside force on the whole windsurfer (board,
sailor and rig together) and the levers behind them. Run:
`"$GODOT" --path Game --headless -s res://dev/yaw_budget.gd -- --wind=18 --twa=90` (and `--wind=24`).
This case is the reach check's: autopilot, flat water, steady wind, no wind gradient, so its rake (13.6 and
12.6 deg) is 4 deg below the game scene's 17.6 and 16.6 in section 1. The mechanism is the same.

**The game's balance**, default gear, autopilot, beam reach. Moments about the board's centre of mass
(1.14 m from the tail), N m; + bears away, - heads up. The sum closes to 4 N m, so nothing is missing.

| Force | Size (18 kt / 24 kt) | Where it acts | Moment 18 kt | Moment 24 kt |
|---|---|---|---|---|
| Sail, sideways part | 514 / 510 N to leeward | CE 0.17 / 0.23 m from the tail, i.e. 0.01 m behind / 0.05 m ahead of the fin; 1.74 / 1.68 m up the mast | -500 | -463 |
| Sail, forward part | 257 / 304 N | CE 0.47 / 0.36 m to windward of the centreline | +122 | +110 |
| Sailor's windage | 74 / 96 N backwards, plus a sideways part | the sailor's body, 1.04 / 1.01 m to windward | -132 | -188 |
| Fin | 585 / 607 N to windward | 0.18 m from the tail, 0.96 m behind the centre of mass | +562 | +582 |
| The weights (the board's 2 deg trim and heel tilt its up axis) | sailor 85 kg, rig | | -72 | -66 |
| Hull's water forces | sideways about 0 N | | +16 | +19 |
| **Sum** | | | **-3.5** | **-4.2** |
| Mast foot, hands, feet | inside the windsurfer: they cancel | (on the board alone: mast foot +3, feet -585, fin +562; section 1 of the print) | 0 | 0 |

**What this proves.**
1. *The path of the force inside the windsurfer is not the cause.* The earlier note (551 of 572 N through
   the hands and the back-strap foot, about 0 through the mast foot) is true, but those forces are inside
   the windsurfer and cancel; the balance closes with the outside forces alone (sum 3.5 and 4.2 N m). A
   different split between mast foot and feet would change the board's own balance and the sailor's, not
   the rake the course needs. (A rider's feet passing all of it is the code: `windsurfer_sim.gd:2278` passes
   the full yaw moment to the deck.)
2. *The rake is whatever puts the CE over the fin.* The fin carries the whole sideways load (the hull 0 N),
   and the other terms (forward pull +122, windage -132, weights -72, water +16) nearly cancel, so the sail's
   sideways force must act within about 0.1 m of the fin. In all eleven balanced runs today, at rakes from 12.6
   to 39 deg, two sail models and three gear sets, the CE sits between 0.05 m behind and 0.13 m ahead of the
   fin (section 3's table, column "CE ahead of fin").
3. *So the balanced rake is set by geometry:* how far the CE sits behind the mast foot at zero rake, how far
   the mast foot is ahead of the fin, and how high up the mast the CE is. In the game: the CE is 0.71 m behind
   the mast (the 2.2 m boom x `ce_boom_fraction` 0.35, sheeted 15 deg, estimate of the sheet), the mast foot
   1.085 m ahead of the fin, the CE 1.74 m up: rake = the angle where 1.74 sin(r) + 0.71 cos(r) = 1.085, i.e.
   13.1 deg by hand, 13.6 measured.

**The lead's guess tested.** With 24 to 28 deg of lean the CE is not 0.8 m to windward: it is 0.47 m at 23
deg of lean in the game (measured), because the CE sits 1.74 m up the mast (not 2 m) and 0.7 m back along a
boom that is sheeted to leeward, which brings it back toward the centreline. The forward pull's moment is
real (+122 N m) but the windage (-132) and the weights (-72) answer it; it is the same size on a real board
(lean 24 against the game's 23). It is not the difference.

**The same balance by hand for a real slalom board.** Same forces (no real side or forward force has been
measured; the game's sail is fitted to tunnel data), so the same condition: the CE over the fin.

| Size | Game | Real board | Source of the real number |
|---|---|---|---|
| Mast foot ahead of the fin's centre | 1.085 m (mast foot 1.265 m from the tail: the board's middle + 0.125 m, `sail_default.tres:11`, on every board) | about 1.16 m (track middle 1.31 to 1.36 m from the tail, fin centre about 0.18 m) | gear table, e.g. `Game/gear/boards/pj_new_sealand_slalom_97.tres:42-43` (track 1.256 to 1.416 m), 21 boards with fin-box screws at 0.12 and 0.235 m; the physics does not use these (`video/PROGRESS.md:127`) |
| CE behind the mast (at its height) | 0.71 m (0.77 along the boom: fixed `ce_boom_fraction` 0.35) | 0.23 to 0.35 m | the strip sail's pressure model, fitted to the tunnel and CFD of Hou et al. 2024 and Mok 2023/2024 (`PHYSICS_SPEC.md:1155-1173`: "0.23 m behind the mast's line", later "0.35 m ... against 0.77"). The 0.35 fraction has no measurement behind it: old code (`PHYSICS_SPEC.md:1214`, "AdvancedSail.cs:302, Session 25") |
| CE up the mast | 1.74 m | 1.7 to 2.0 m | strip sail 1.71 to 1.76 in today's runs; 1.99 m in the spec's example (`PHYSICS_SPEC.md:1158`) |
| Lean to windward | 23 deg | 24 deg | video 07 (`reality_cases.json`, rig_lean) |
| Windward offset of the CE | 0.47 m | about 0.57 m (estimate: the CE further forward stands further to windward) | strip sail run: 0.575 m |

Rake that puts the CE over the fin (1.74 sin r + c cos r = mast foot to fin + 0.05 m for the larger forward
pull; my arithmetic, estimate): CE 0.35 m behind the mast with the game's mast foot: **28.8 deg**; with the
real track's middle: **32.1 deg**; CE 0.23 m: 36 deg; the game's 0.77 m with the real track: 14.7 deg.

**The answer: which term differs, and by how much.** The sail's sideways force acts too far back on the
sail. At zero rake the game's CE sits 0.71 m behind the mast; the pressure-based model puts it 0.3 to 0.35 m
behind. The 0.4 m the game's CE is too far aft is 0.4 m the rider does not have to rake: about 15 deg. A
second, small term: the mast foot stands about 0.07 m behind the real track's middle (about 3 deg). The lean
is about right (23 against 24) and its term the same size.
