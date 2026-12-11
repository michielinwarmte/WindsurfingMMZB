# The sail today: the code, the numbers, the cost (9 December 2026, on `physics/tail-fix` d8233f6)

**11 December 2026:** Michiel's newer `physics/tail-fix-swell` (98acada) has the same sail, sail configs, wind field and bench to the byte, so every number below holds there too. Its line numbers differ: `sail.compute()` at `windsurfer_sim.gd:649`, `_apply_rig_forces()` at `:2056`, the autopilot's calls at `autopilot.gd:481-664`; and it has a new reader of the sail's force, the rider's balance (PLAN.md section 1b).

The "before" for the sail rebuild (story E01.S24, [PLAN.md](PLAN.md)). Measured with the bench [Game/dev/sail_bench.gd](../../../Game/dev/sail_bench.gd) (the game's own `SailModel.compute()` in a wind tunnel's conditions) and scored by [bench_score.py](bench_score.py) against the papers' points in [DATA.md](DATA.md). Nothing in `Game/sim/` changed.

    export GODOT=/c/Users/maxba/AppData/Local/Programs/Godot/Godot_v4.7.2-stable_win64_console.exe   # this PC
    tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd -- --time=1
    python -I Documentation/reports/sail_strips/bench_score.py

(On this PC Godot prints parse errors for `main.gd` and the LAN scripts first: its local class cache does not know `GamepadSteer`. That is the editor's cache, not the code; the bench runs anyway. Opening the project in the editor, or `tools/godot.sh --headless --path Game --import`, rebuilds it.)

## 1. The code a rebuild has to keep working

**Where it is.** `Game/sim/sail_model.gd` (358 lines): `compute()` makes one force and its point; `lift_coefficient(alpha, q)`, `drag_coefficient(cl, alpha, q)`, `twist_factor(q)` and `lift_slope_per_rad()` are the curves. `Game/sim/config/sail_config.gd`: the numbers, with their sources in the comments. `PHYSICS_SPEC.md` section 2, and 2.17 for the tunnel and the twist.

**Who calls it.**
- `WindsurferSim.step()` (`windsurfer_sim.gd:621`): `sail.compute(rig, wind, sheet, rake, air_density, rig_lean, boom_across, hold_side)` once per substep (3 per tick, 180 a second), after the fin and before `_apply_rig_forces()`.
- `_apply_rig_forces()` (`windsurfer_sim.gd:1917`) reads `force_world`, `ce_world`, `mast_direction()` and `boom_direction_local`. It takes the moment of the force about the mast foot, `(ce_world - foot) x force`, and splits it into the hands, the harness and the mast foot. **So a rebuild may hand over a moment directly (the strips' own moments summed) as long as this function gets a force and a point whose moment about the foot is that moment.** The point's height drives the heel and the pitch, the tail fix's whole balance (E01.S22).
- The telemetry (`windsurfer_sim.gd:2243-2267`): `true_wind_at_ce_world`, `aws_ms`, `awa_rad`, `sail_side`, `is_backwinded`, `rig_lean_rad`, `sail_angle_rad()`, `alpha_rad`, `lift_n`, `drag_n`, `drive_n`, `side_force_n`, `is_luffing`, `ce_local`. The catapult check reads `side_force_n` (`:818`); the sailor's stance reads `rake_rad`, `sheet_angle_rad`, `sail_side` (`:1334-1398`).
- `Autopilot` (`autopilot.gd:458-611`), from the main thread and outside the ticks: `lift_coefficient`, `drag_coefficient`, `twist_factor`, `lift_slope_per_rad`, `config.area_m2`, `config.alpha_luff_deg`, the sheet's range. It looks for the sheet with the most drive, the most the sailor can hold and the backed sail's limit. **A strip sail must still answer "the whole sail's lift and drag at this angle and this pressure", in a steady state, cheaply**: a table built when the config is copied is the obvious way.
- `Game/dev/sail_drive_table.gd`, `Game/windsurfer/rig_visuals.gd` (camber; it draws its own twist of 8 to 16 deg at the head, less than the 20 deg measured on video 07), `drawn_rig.gd`, `player_controller.gd` (the side's hysteresis).
- Tests: `tests/unit/test_sail.gd` (the tunnel's lift within 0.08, the 4 to 8 m/s ratio 0.80 +- 0.05, the force 5 % lower at 8 m/s, the twist formula at 18, 24, 34 kt, the force height by angle, mirror symmetry), `test_sail_peak_hold.gd`, `test_rig_visuals.gd`, `test_environment_config.gd` (thin air with the twist), and the validation suite (`tools/test.sh validation`; `test_rig_lean_and_fin_loading.gd` is red on purpose since PH28).

**The threading rule (F1 `no_wait`).** Boards are stepped side by side on worker threads, and in Godot 4.7.2 reading another object's field takes a global engine lock. So `compute()` reads the rig once at its top and works from copies of the config's numbers taken in `copy_config()`, called at the start of every tick. A strip sail must do the same: its strip geometry, its polars and its influence matrix belong in the model's own arrays, filled in `copy_config()` (or when the config changes), never read from the config inside a tick. The curves the autopilot calls may read the config (main thread, outside the ticks).

**The sails it must serve.** The default (`config/sail_default.tres`, the HGO 8.0), `config/sail_6_5.tres` and the 36 sails of the gear catalogue (`Game/gear/sails/*.tres`; one of them, `savanna_slalom_8_0.tres`, keeps its numbers in another layout): 5.5 to 9.0 m², luff 4.25 to 5.38 m, boom 1.77 to 2.40 m, camber 0.068 to 0.075, `twist_pressure_pa` 115 to 150 (scaled about as 125 x sqrt(8 / area)). None has an outline of its own. The strips must come from each config's luff, boom and area with one shape, the traced HGO's ([planform.py](planform.py)).

**What the rig does that the sail sees.** Rake (`rake` input x `max_rake_deg` 25: the mast tips back in the board's plane), the rig's sideways lean (`rig_lean`, which also tilts the lift: the only vertical force today), the boom square to the mast (`boom_square_to_mast`, so the point drops with the rake), the sheet (10 to 85 deg off the centreline) and pushing the boom across (backing). The apparent wind is sampled at one point (the untwisted centre of effort's height on the mast) and at the force's point, with the rig's own motion (`rig.point_velocity`); `WindField.velocity_at` has the height gradient (exponent 0.11, 10 m reference) and caches the gust pattern near the last point asked.

## 2. The cost

`compute()` on this PC (the editor engine, one thread, `sail_bench.gd --time=1`): **11.7 microseconds a call in an even wind, 14.8 in the game's wind** (height gradient and gusts). At 180 calls a second that is 2.7 ms of a second per board; for the player and 20 AI boards 56 ms a second, about 6 % of one core. Against a board's whole step (1.7 ms a tick alone on the release engine, `Documentation/archive/AI_FLEET_PLAN.md`), the sail is about 3 x 15 = 45 microseconds, **under 3 % of a board's physics**. The fleet holds 60 fps with 20 AI boards (177 fps measured, P9), so there is room, but not unlimited room: a sail four times as costly adds about 8 % to every board's step.

## 3. The scorecard
**The game's sail against the full-size tunnel (Zhang et al. 2025, outhaul on; Fig. 8a and 8d)**

| Wind m/s | AoA | CL tunnel | CL game | Gap | Zr tunnel (m) | Force height game (m) | Gap |
|---|---|---|---|---|---|---|---|
| 4 | 1.5 | 0.187 | 0.154 | -0.033 | 1.23 | 0.85 | -0.38 |
| 4 | 5.4 | 0.499 | 0.474 | -0.026 | 1.81 | 1.48 | -0.34 |
| 4 | 8.8 | 0.661 | 0.690 | +0.029 | 1.97 | 1.64 | -0.33 |
| 4 | 12.4 | 0.960 | 0.907 | -0.053 | 2.07 | 1.76 | -0.31 |
| 4 | 16.7 | 0.982 | 1.039 | +0.056 | 2.09 | 1.76 | -0.33 |
| 6 | 1.3 | 0.177 | 0.128 | -0.049 | 1.08 | 0.80 | -0.28 |
| 6 | 5.3 | 0.423 | 0.427 | +0.004 | 1.72 | 1.43 | -0.29 |
| 6 | 8.8 | 0.620 | 0.632 | +0.012 | 1.89 | 1.60 | -0.30 |
| 6 | 12.2 | 0.822 | 0.828 | +0.006 | 2.01 | 1.71 | -0.30 |
| 6 | 16.6 | 0.985 | 0.987 | +0.002 | 2.05 | 1.71 | -0.34 |
| 8 | 1.1 | 0.151 | 0.096 | -0.055 | 0.91 | 0.77 | -0.14 |
| 8 | 5.1 | 0.374 | 0.369 | -0.005 | 1.63 | 1.34 | -0.29 |
| 8 | 8.5 | 0.542 | 0.548 | +0.006 | 1.81 | 1.53 | -0.28 |
| 8 | 12.0 | 0.730 | 0.730 | +0.000 | 1.95 | 1.64 | -0.30 |
| 8 | 16.1 | 0.901 | 0.909 | +0.008 | 2.04 | 1.65 | -0.39 |

Lift: RMS gap 0.031 over 15 points (the unit test's band is 0.08).

**Drag coefficient in the working range (the game at 4 m/s, rig-back 18)**

| AoA | Game | Zhang 4 m/s (doubted by its authors) | Mok rigid, tunnel (16.5) | Hou CFD, open air |
|---|---|---|---|---|
| 6 | 0.063 | 0.025 | 0.100 | 0.095 |
| 9 | 0.084 | 0.040 | 0.134 | 0.122 |
| 12 | 0.110 | 0.077 | 0.185 | 0.160 |
| 15 | 0.126 | 0.142 | 0.256 | 0.215 |
| 18 | 0.148 | - | 0.325 | 0.274 |
| 20 | 0.148 | - | 0.374 | 0.319 |

**Past the stall: lift / drag and the total force coefficient (the game at 4 m/s)**

| AoA | Game CL / CD | Game total | Hou open air CL / CD | Hou total | Mok tunnel total (16.5) | Game / Hou |
|---|---|---|---|---|---|---|
| 20 | 1.03 / 0.15 | 1.04 | 1.14 / 0.32 | 1.19 | 1.24 | 0.88 |
| 25 | 0.92 / 0.17 | 0.93 | 1.16 / 0.43 | 1.23 | 1.18 | 0.75 |
| 28 | 0.85 / 0.19 | 0.87 | 1.11 / 0.48 | 1.21 | 1.14 | 0.72 |
| 33 | 0.74 / 0.26 | 0.79 | 1.00 / 0.55 | 1.15 | 1.13 | 0.69 |
| 38 | 0.64 / 0.35 | 0.72 | 0.90 / 0.63 | 1.10 | 1.20 | 0.66 |
| 45 | 0.48 / 0.52 | 0.71 | 0.82 / 0.76 | 1.12 | 1.32 | 0.64 |
| 53 | 0.48 / 1.30 | 1.39 | 0.73 / 0.90 | 1.16 | 1.45 | 1.19 |
| 60 | 0.47 / 1.30 | 1.38 | 0.61 / 0.99 | 1.17 | 1.55 | 1.18 |
| 73 | 0.43 / 1.30 | 1.37 | 0.38 / 1.16 | 1.22 | 1.72 | 1.12 |

**Rig-back: the game's lift and force height against rig-back 16.5, beside the rigid model's (Mok et al. 2023, Fig. 10a and 10e)**

| Rig-back | AoA | Game CL ratio | Model CL ratio | Game height ratio | Model height ratio |
|---|---|---|---|---|---|
| 6.5 | 6 | 1.000 | 1.128 | 1.123 | 1.039 |
| 6.5 | 10 | 1.000 | 1.095 | 1.114 | 1.038 |
| 6.5 | 15 | 1.000 | 1.050 | 1.111 | 1.053 |
| 26.5 | 6 | 1.000 | 0.829 | 0.847 | 0.918 |
| 26.5 | 10 | 1.000 | 0.864 | 0.856 | 0.912 |
| 26.5 | 15 | 1.000 | 0.905 | 0.859 | 0.909 |

**At the game's winds (apparent wind, rig-back 18): the twist's share, the lift at 10, 15 and 20 degrees, the force's height at 12.2**

| Wind m/s | q Pa | Twist share | CL 10 | CL 15 | CL 20 | Height m |
|---|---|---|---|---|---|---|
| 4 | 10 | 0.93 | 0.766 | 0.985 | 1.032 | 1.76 |
| 8 | 39 | 0.76 | 0.629 | 0.860 | 0.953 | 1.65 |
| 12 | 88 | 0.59 | 0.484 | 0.705 | 1.014 | 1.54 |
| 16 | 157 | 0.44 | 0.366 | 0.520 | 0.887 | 1.44 |
| 20 | 245 | 0.34 | 0.279 | 0.396 | 0.740 | 1.38 |

## 4. What the scorecard says

1. **The lift below the stall matches the full-size tunnel** (RMS 0.031 over 15 points): it was fitted to it (PH28). The rebuild must keep this.
2. **The force sits about 0.3 m too low at the tunnel's trim.** At rig-back 18 and the boom about 15 deg off the board (the tunnel's sketch), the game's force is 0.28 to 0.39 m below the measured Zr at every wind and angle from 5 to 17 deg (1.64 to 1.76 m against 1.95 to 2.07 at 12 deg, 8 to 4 m/s). Why: `ce_height_fraction` 0.41 was matched to the tunnel's 2.0 m on 29 October (PH16, 818396d) as 0.41 x 5.22 x cos 18 = 2.04 m; the next day the boom was made square to the mast (PH16 step 16, 7be6cb9), which drops the point by its 0.77 m along the boom x sin(rake) x cos(rake) x cos(boom angle), about 0.22 m at this trim, and the 0.41 was not matched again. The drop itself is real (the tunnel measured a real sail with a square boom), so the match was lost, not the geometry wrong. How much depends on the boom's angle: with the boom at 45 deg the gap is about 0.25 m; at 78 deg about 0.13 m. **This is a finding for Max now, before any rebuild**: the force's height sets the heel and pitch the sailor holds, the tail fix's balance. Raising it changes how hard the sailor is pressed in strong wind.
3. **The drag is low in the working range**: 0.11 at 12 deg against 0.16 (open-air CFD), 0.185 (the rigid model in the tunnel) and 0.077 (the full-size tunnel, whose authors doubt it). The rigid model's foot stands free of any wall and the CFD's has nothing under it, so both overstate a sail over a deck; the truth lies between the game and them.
4. **Past the stall the force is 25 to 36 % low from 25 to 45 deg** against the open-air CFD, and the flat plate above 45 deg (`cd_max` 1.3) is 12 to 19 % high. Legacy shapes with no source.
5. **Rig-back changes nothing in the game's force** (the ratios are exactly 1.000), where the rigid model loses 10 to 17 % of its lift from 16.5 to 26.5 deg. The force's height does follow the rig-back as measured (the geometry).
6. **At the game's own winds** the fitted twist formula keeps 0.59 of the rigid lift below the stall at 12 m/s of apparent wind (88 Pa), 0.44 at 16 and 0.34 at 20 (245 Pa), while near the peak the twisted top gives a lot back (`twist_peak_share`): at 20 m/s the lift at 20 deg is 2.7 times the lift at 10 deg. Nothing measured stands there; these are the numbers the strips will replace.
