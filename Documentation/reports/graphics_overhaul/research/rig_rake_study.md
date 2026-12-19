# Why the rig stands too upright: the study (track P, 19 Dec 2026)

For Max and Michiel. A study: nothing in the physics was changed in any commit. "Rake" = the mast tipped
back, seen from the side. "Lean" = the mast tipped to windward, seen from ahead. "CE" = the sail's centre
of effort, the point where its whole pull acts. Every number names its run (the command, from the repo
root of `WindsurfingMMZB-graphics-rig`, Git Bash, `$GODOT` = Godot 4.7.2) or its source; guesses are
marked "estimate". The facts before today are in `rig_rake_for_the_team.md`; they are not repeated here.

## The answer to Q55 in short

- On a straight course the whole windsurfer's turning balance needs the sail's pull to act over the fin
  (within about 0.1 m): the fin carries all the sideways load, and the other turning forces nearly cancel.
  The rake is simply the angle that carries the sail's centre of effort back over the fin. (Proven: section 2.)
- The game's sail puts its centre of effort 0.71 m behind the mast at zero rake (a fixed 35 % of the boom,
  old code, no measurement). The game's own pressure-based sail model (the strip sail, fitted to tunnel and
  CFD data) puts it 0.3 to 0.35 m behind. With the pull 0.4 m too far back, 13 to 17 degrees of rake is
  enough to bring it over the fin; with it in the right place it takes 26 to 32. (Proven by runs: section 3.)
- The mast foot also stands 0.07 m behind the real track's middle: about 2.6 degrees. (Measured.)
- The internal path of the force (hands, feet, mast foot) and the lean's forward pull are not the cause.
- Still a guess: the real centre of effort's place on the water; the mast's bend in the videos' 31.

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

## 3. Trials (P3)

No physics file was edited for any trial: every one is a command-line override of an existing setting, so
there are no patches in `rake_trials/`. The strip sail is the game's existing switch `SailConfig.strip_sail`
(`Game/sim/config/sail_config.gd:232`, off by default; built and tested 8 to 12 December, `PHYSICS_SPEC.md`
"With the switch on in the game"). The stop is raised with `--sail.max_rake_deg=40` because the strip sail
balances above the 25 deg stop.

**Autopilot, flat water, beam reach** (`yaw_budget.gd`, the base command of section 2 plus the options
shown; hands = height of the hands above the deck at the feet, the pitch budget's own measure, a little
higher than the drawn boom of section 1):

| Trial (options) | Gear, wind | Rake | Lean | Hands | Speed m/s | Wet length | CE ahead of fin |
|---|---|---|---|---|---|---|---|
| none | default 8.0 m², 18 kt | 13.6 | 23.3 | 1.29 m | 14.47 | 0.79 m | -0.01 m |
| none | default, 24 kt | 12.6 | 22.7 | 1.34 | 15.87 | 0.80 | +0.05 |
| `--sail.strip_sail=1 --sail.max_rake_deg=40` | default, 18 kt | **28.4** | 23.7 | 1.11 | 13.22 | 0.57 | +0.01 |
| same | default, 24 kt | **26.3** | 22.8 | 1.17 | 16.69 | 0.38 | +0.13 |
| same | default, 12 kt | 29.5 | 19.3 | 1.08 | 8.32 (none: 11.83) | 1.22 | -0.17 |
| `--sail.strip_sail=1` (stop 25) | default, 18 kt | 25.0, at the stop | 16.8 | 1.19 | 13.72 | 0.61 | +0.07 |
| `--sail.mast_foot_local=0,0.081,-0.195` (mast foot 0.07 m forward) | default, 18 kt | 16.2 | 23.4 | 1.25 | 14.69 | 0.77 | -0.01 |
| `--sail.ce_boom_fraction=0.15 --sail.max_rake_deg=40` | default, 18 / 24 kt | 33.0 / 39.0 | 7.3 / 4.5 | 1.04 / 0.91 | 8.75 / 10.31 | 1.39 / 1.10 | -0.05 / -0.02 |
| `--gear_board=pj_new_sealand_slalom_117 --gear_sail=nielstrots_slalom_7_4` | 117 l + 7.4, 18 kt | 16.2 | 23.5 | 1.23 | 15.19 | 0.76 | -0.01 |
| same + strip + stop 40 | 117 l + 7.4, 18 kt | **28.8** | 22.4 | 1.10 | 12.98 | 0.58 | +0.01 |
| `--gear_board=pj_new_sealand_slalom_97 --gear_sail=gg_sails_slalom_5_7` | 97 l + 5.7, 24 kt | 16.9 | 22.5 | 1.15 | 18.67 | 0.62 | +0.11 |
| same + strip + stop 40 | 97 l + 5.7, 24 kt | **32.2** | 19.8 | 0.99 | 16.04 | 0.41 | +0.11 |

Heel stays at 1.6 to 1.9 deg in every row. No falls in any run (these runs are short and steady; gusts were
not tested: none of these tools has a gust option).

**The player's controller** (`run_matrix.gd --only=straight`, beginner, `Helm.steer`; rake = control x stop):

| Trial | Gear, wind, water | Rake | Lean | Speed m/s | Wet length |
|---|---|---|---|---|---|
| none | 117 l + 7.4, 18 kt, flat | 10.9 | 11.5 | 13.57 | 0.81 |
| strip + stop 40 | same | 21.5 | 8.6 | 11.27 | 0.86 |
| none | 97 l + 5.7, 24 kt, flat | 12.3 | 9.3 | 16.78 | 0.72 |
| strip + stop 40 | same | 23.3 | 3.6 | 13.27 | 0.80 |
| none | 97 l + 5.7, 24 kt, `--waves=1` | 13.9 | 3.3 | 13.08 | 1.30 |
| strip + stop 40 | same | 22.7 | -0.7 | 10.55 | 1.40 |

Command, e.g. the second row: `"$GODOT" --headless --no-header --path Game -s res://dev/run_matrix.gd --
--out_dir=../.sim_output/rake_study/m_117_strip --only=straight --winds=18 --every=6
--gear_board=pj_new_sealand_slalom_117 --gear_sail=nielstrots_slalom_7_4 --sail.strip_sail=1
--sail.max_rake_deg=40`; means of the CSV's last 15 s (`rake_trials/csv_means.py`, whose `rake_deg`
column assumes a 25 deg stop: for the strip rows multiply `rake` by 40).

The 25 November rake-first trial for the player is a code edit in `player_controller.gd` (no override
exists), so it was not re-run.

**What the trials show.**
1. The strip sail moves the autopilot's balanced rake from 13 to 17 deg to **26 to 32 deg** on all three
   gear sets, inside the videos' 31 +- 5, with the lean unchanged (20 to 24 against 24), and the CE again
   over the fin. The hand balance of section 2 predicted 28.8 deg; measured 28.4 and 28.8. This is the
   proof that the CE's place behind the mast is the cause.
2. The hands come 0.13 to 0.18 m lower (FQ9's gap to the videos: about 0.19 m), and the wet length falls
   from 0.62 to 0.80 m to **0.38 to 0.58 m** (videos 0.5 to 0.7): the other strict red moves too.
3. The mast foot 0.07 m forward (the gear table's track middle) adds 2.6 deg (13.6 to 16.2), as predicted.
4. The CE's fraction alone on today's sail rakes the rig (33 to 39 deg) but the rider cannot hold it: lean
   4 to 7 deg, speed down 30 to 40 %. The hands at 0.70 m are then far behind the pull's line, the cause
   the spec found on 11 December. The strip sail carries the matching hands (measured from the bowed mast);
   a single number does not.
5. The cost: speed. Autopilot, flat: -8.6 % at 18 kt and +5 % at 24 kt on the default gear, -14.5 % on
   117 + 7.4 at 18 kt, -14 % on 97 + 5.7 at 24 kt, -30 % at 12 kt. Most of it is the strip sail's own drag,
   not the rake: at the 25 deg stop it is 13.72 m/s, at 28.4 deg 13.22 (the spec: the strip sail has 4 to 6
   of lift per 1 of drag where today's sail has 8, and today's drag is "under every measurement").
6. On the player's controller the rake doubles (11 to 12 -> 21 to 23 deg) but the lean collapses (to 4 to 9
   deg flat, -1 in chop) and the speed falls 17 to 21 %: `Helm.steer` tilts the rig to leeward by as much as
   it rakes. The player needs rake-first steering with it (backlog E07.S12 T8), as the spec found for the
   tacks (`Documentation/reports/sail_strips/proposals/head_up_by_rake.patch`: falls 7 -> 1 in 27 tacks).

## 4. The proposed change (for Michiel and Max to decide)

1. **One switch, off by default:** the strip sail (`SailConfig.strip_sail`, exists) plus a stop of 40 deg
   that applies only with it on (a new field, e.g. `SailConfig.strip_max_rake_deg = 40`, read in
   `sail_model.gd` where `max_rake_deg` is read; off: every number bit for bit as today).
2. **With the same switch, the player's helm rake-first:** `player_controller.gd:1160` calls
   `Helm.hold_rake_first` instead of `Helm.steer` when the switch is on (the tried patch above).
3. **Small and separate:** the mast foot from the board's own track (`mast_track_*_from_tail_m`, middle)
   instead of the board's middle + 0.125 m for every board: +2.6 deg, +1.5 % speed (measured).

What it does: rake 26 to 32 deg, lean 20 to 24, hands 0.13 to 0.18 m lower, wet length 0.38 to 0.58 m
(autopilot, measured). What it costs: 8 to 15 % of speed in 18 to 24 kt, 30 % at 12 kt (measured, flat);
the start of a broad reach nose-dives at 18 and 24 kt (spec, not re-run). What it breaks: 50 of 1427 tests
fail with the strip sail as default against 7 (spec, 11 December); the validation tests that fix today's
lean (`test_rig_lean_and_fin_loading.gd`, `test_hooked_in_rig_lean.gd`); the AI skippers' trained numbers
(`race/skipper.gd` reads rake and lean) need retraining; in multiplayer every PC must have the same switch.
The speed must be won back elsewhere (the hull and the chop, E01.S08 and E01.S20) or accepted if it is real.
Validation before it could go on: `tools/test.sh validation`; `tools/video/reality_check.py` (rake, lean,
wet length, speed rows); hold-out runs on gear not used here (e.g. 125 l + 8.6, a wave board); gusts and
chop with the player's controller; Max's play-test; Michiel's OK.

## 5. What was ruled out

- **The rake stop.** Today's sail settles at 0.5 to 0.7 of the 25 deg stop; the stop is not the limit
  (also 26 November: 35 deg changes nothing).
- **The path of the force (mast foot about 0, feet carry it).** Inside the windsurfer; it cancels. The
  balance closes on outside forces (section 2).
- **The lean's forward pull at 0.8 m (the lead's guess).** It is there at its size, 0.47 m to windward in
  the game, about 0.57 m on a real board (estimate), answered by the windage and the weights. Not the gap.
- **The hull's sideways force.** 0 N in every run: the fin carries the whole side load on a planing reach.
- **A single number (`ce_boom_fraction`).** It moves the rake but breaks the rider's hold (section 3, 4).

## 6. Proven, and still a guess

Proven by runs: the balance closes on outside forces; the CE sits over the fin in every balanced run; the
CE's place behind the mast sets the rake (by hand 13.1 and 28.8 deg, measured 13.6 and 28.4 / 28.8); the
mast foot's place adds 2.6 deg; the costs listed in section 3.

Still a guess: where the real CE sits (0.23 to 0.35 m behind the mast is the strip model, fitted to tunnel
and CFD on rigid model sails; nobody measured it on the water; the videos' 31 deg agrees with it but does not
measure it). The real side and forward forces (not measured; the game's used). The mast's bend: the videos
measure the rake on the luff chord (head to foot, `video/PROGRESS.md:39`); a bent mast holds the CE ahead
of that chord, so the lower mast may stand a few degrees under 31 (estimate, not measured). Why the
player's rake (9 to 11 deg) is under the autopilot's (17 to 18). Falls in gusts with the switch on (not
tested here; the spec's realism suite: falls on a straight course 20 -> 3).
Not studied: Q55's second half (the hull porpoising at 3 to 4 deg of trim).
