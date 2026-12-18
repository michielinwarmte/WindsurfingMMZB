# SPEC.md: the slalom AI's training world and brain (`slalom-spec-1`)

The one file that the training world (the fork of sail-env in `tools/sail_env/`, Python and JAX) and the game
(`Game/race/`, GDScript) both follow. It is section 4 of [the plan](../../../../Documentation/reports/racing/tactics_sim_plan.md)
made exact. Where this file and the plan disagree, this file wins, and section 15 says why.

- **Version:** `slalom-spec-1`. Written in session 1, in the night of 17 to 18 December 2026 (Claude Opus 5.5, unattended:
  nobody could be asked). Frozen once Max agrees; every later change is a new version (`slalom-spec-2`), and a brain only
  loads against the version it was trained on (section 10).
- **Built from this file:** session 5 (the start world in the fork), session 6 (the game's side), session 7 (parity).
  The parts for training 1, the start, are exact; the parts only the full race needs (gybe marks, finish, personas,
  pressure) are defined so that the inputs exist, and are marked "later".
- **Marked values.** A value that answers an open question of the plan's section 14, or that this file had to choose
  because nobody could be asked, is marked *(default taken in the night, to confirm)*. Section 13 lists them all in plain
  language.
- **Where this file lives.** The plan's section 7 puts it at `tools/sail_env/sail_env/windsurf/SPEC.md`, inside the
  fork's Python package next to the code that follows it; section 4 says `tools/sail_env/windsurf/SPEC.md`. This file
  follows section 7. Every path of the plan's sections 4.6 and 4.9 that starts `tools/sail_env/windsurf/` means
  `tools/sail_env/sail_env/windsurf/`, and the modules are `sail_env.windsurf.<name>` (as 4.9 already writes them).

---

## 1. Words, frames and units

### 1.1 The frame (both worlds)

Everything in this file is written in **the spec frame**, which is sail-env's own frame (`sail_env/geometry.py`):

| Thing | Spec frame (the fork) | The game (`CLAUDE.md`, decision D4) | Conversion |
|---|---|---|---|
| Position | `(e, n)` metres: `e` east, `n` north | `Vector3(X, Y, Z)`: X east, Y up, Z **south** | `e = X`, `n = -Z` |
| Compass bearing, heading `h` | degrees from north, clockwise | `Telemetry.heading_deg`, `Course.bearing_deg()`: the same | none |
| Unit vector of a bearing `b` | `dir(b) = (sin b, cos b)` | `Course.direction_of(b) = (sin b, -cos b)` in (X, Z) | flip the second component |
| Bearing of a vector `v` | `bearing(v) = atan2(v.e, v.n)`, in `[0, 360)` | `Course.bearing_deg()` = `atan2(x, -z)` | none |
| Wind direction | the bearing it comes **from** | `Telemetry.wind_from_bearing_deg`: the same | none |
| True wind angle `TWA` | `wrap180(W - h)`: **positive when the wind comes from starboard** | `Telemetry.twa_deg`: the same sign | none |
| Forward and right of a board | `f = dir(h)`, `r = dir(h + 90) = (cos h, -sin h)` | `Course.direction_of(h)`, `Course.direction_of(h + 90)` | as positions |
| Tack | `+1` starboard (TWA >= 0), `-1` port | the judge's `1.0 if twa_deg >= 0.0 else -1.0` (`run_race.gd` `judge()`) | none |

`wrap180(a) = ((a + 180) mod 360) - 180`, in `[-180, 180)`: exactly the game's `Course.turn_deg(from, to) = wrap180(to - from)`.

Because the frames differ only by the sign of the north axis, every **distance, dot product, bearing and wind angle is the
same number in both worlds**. Only a 2D cross product changes sign; this spec never uses one on positions (sides are
found through bearings). Checked against `sail_env/geometry.py`, `Game/maps/course/course.gd` and
`SimMath.wind_angle_rad_of_bow()` (17 December 2026): heading north with the wind from the east gives TWA +90 in both.

### 1.2 Units and constants

- SI inside both worlds (m, s, m/s, kg; the fork's code uses radians inside). Degrees appear in this file for reading.
- **The knot is the game's: `KNOT_MS = 1852 / 3600 = 0.514444` m/s** (`SimMath.KNOT_MS`), not sail-env's `0.5144`.
  Knots appear only in the board card's wind keys and in the draws.
- Every number below that comes from a game constant is read by the fork from `game_numbers.json` (section 2), never
  typed in twice.

### 1.3 Clocks and the rhythm of decisions

- The race clock `t` is seconds relative to the gun: negative in the countdown, 0 at the gun (`RaceSim.clock_s()`).
- **One decision every 0.5 s** (TQ1, answered). In the game: `decision_ticks = 30` ticks of 1/60 s, read from the brain's
  note by `LearnedSkipper`. In the fork: `dt = 0.5` s per decision, integrated in **5 sub-steps of 0.1 s** (sail-env uses
  4 of 0.25 s at `dt = 1`). In the fork the gun falls on a decision boundary.
- The game builds the observation from the telemetry after the last physics tick, before the controller's update
  (`LearnedSkipper.update()`); the fork builds it from the state at the end of the last sub-step.

### 1.4 The two winds

The game has a wind that is the same everywhere ("the wind of the race") and the wind at a point (gusts, the lake's
local wind). Both worlds use the same two:

- **The reference wind `R(t) = (W_R, S_R)`**: direction and speed, the same everywhere, changing slowly in time.
  Game: `W_R = Telemetry.wind_from_bearing_deg`, `S_R = Telemetry.tws_10m_kt * KNOT_MS` (the field's mean: on the open
  water the base wind with its slow shifts; on the lake the map's mean of the moment). Fork: sail-env's
  `wind_at_point(wind, weather, t, 0, 0)` at the origin **without the puffs and without the pressure gradient**, i.e. the
  base direction with its oscillating shift, the drift and the random shift modes, and the base speed `wind.tws`.
  The driver's wind angle, the TWA input and every "mean wind" of section 6 use `R`.
- **The local wind `L(p, t) = (W_L, S_L)`**: what the sail feels at point `p` without the other sails' shadows.
  Fork: `water_wind(wind, weather, t, e, n)` (no current in this version). Game: `v = wind.velocity_at(Vector3(X, 10, Z))`
  divided by the shadow factor there (`wind.disturbance.factor_at(point, v)` when the field has a `WindShadows`, else 1:
  the factor is a number, so this undoes it without touching `Game/sim/`); `W_L = bearing(-v)`, `S_L = |v|` in the
  horizontal plane. The board's speed in the fork comes from `L` (section 4).

The wind shadows are a third thing, a factor `F(p)` between 0.5 and 1 (section 4.7).

---

## 2. Numbers taken from the game (`game_numbers.json`)

Session 5 writes a small exporter (`tools/sail_env.sh python -m sail_env.windsurf.game_numbers` reading the game's files,
or a Godot script) that writes `tools/sail_env/sail_env/windsurf/game_numbers.json`. The fork reads these; it never has
its own copy. The values below were read from the code on 17 December 2026 (`physics/realism-on` at 20e573e plus the
plan's commits).

| Key | Value | From |
|---|---|---|
| `knot_ms` | 0.514444 | `SimMath.KNOT_MS` |
| `rules.hull_m`, `contact_m`, `closing_ms`, `near_m`, `zone_m` | 2.4, 2.0, 1.0, 15.0, 15.0 | `RaceRules` |
| `rules.incident_s`, `board_incident_s`, `time_penalty_s`, `full_turn_deg` | 10, 20, 20, 330 | `RaceRules` |
| `shadow.length_m`, `deficit`, `half_width_m`, `spread_deg`, `full_until_m`, `most_deficit`, `stern_bend_deg` | 20, 0.075, 2.5, 8, 1, 0.5, 3 | `Game/config/wind_shadow_default.tres` |
| `slalom.wait_upwind_m`, `farthest_crossing_m`, `dive_twa_deg`, `line_inset_m` | 35, 100, 140, 6 | `RaceCourses.SLALOM_*` |
| `area.across_m`, `downwind_m`, `slalom_upwind_m`, `spawn_apart_m`, `spawn_inside_m` | 150, 100, 120, 30, 20 | `SailingArea` (`random_point(rng, 20.0)`) |
| `drops.anywhere_margin_m`, `anywhere_open_m`, `irons_deg`, `close_deg` | 300, 60, 40, 55 | `run_race.gd` `ANYWHERE_*`, `DROP_*` |
| `score.at_s` | 30 | `run_race.gd` `START_SCORE_AT_S` |
| `driver.full_stick_deg`, `dead_band_deg`, `request_every_s`, `tack_hold_s`, `clear_tack_from_deg`, `clear_tack_to_deg` | 20, 2, 3, 6, 25, 165 | `LearnedSkipper` |
| `controller.tack_up_to_twa_deg`, `gybe_ends_below_deg`, `manoeuvre_timeout_s` | 100, 120, 20 | `PlayerController` (`tack_up_to_twa_deg`; the literal `120.0` in `_manoeuvre_turn()`; `manoeuvre_timeout_s`) |
| `shore.step_m`, `room_m`, `deep_m` | 10, 40, 2 | `ShoreLookout` |

---

## 3. The board card (`Game/config/board_card.json`)

Measured in Godot by `tools/board_card.sh` and `Game/dev/run_board_card.gd` (session 4; the gybe kinds and more in
session 11). Read by the fork (`board.py`) and by the game (the observation's card inputs and target speeds).
Section 3.4 says how each number is measured.

### 3.1 Schema

```jsonc
{
  "format": "windsurfing-board-card-1",
  "spec": "slalom-spec-1",
  "physics_commit": "<git sha of the last commit that touched Game/sim/>",
  "game_commit": "<git sha of HEAD when measured>",
  "measured": "<ISO date>",
  "command": "<the board_card.sh command line>",
  "gear": {"board": "<gear id or 'default'>", "sail": "...", "fin": "...", "sailor": "default"},
  "repeat": {"max_difference_share": 0.0, "passed": true},     // the second run that starts differently (3.4)
  "twa_deg":        [40, 45, 50, 60, 70, 80, 90, 100, 105, 110, 115, 120, 125, 130, 135, 140, 150, 165],   // 18
  "turn_speeds_ms": [2, 4, 6, 8, 10, 12, 14, 16],                                                          // 8
  "blocks": [ /* one per wind_kt in [14, 18, 22, 26, 30] and sea in ["flat", "chop", "lake"]: 15 blocks */ {
    "wind_kt": 14, "sea": "chop",
    "polar_fast_ms":       [/* 18: settled speed after planing first, m/s */],
    "polar_slow_ms":       [/* 18: settled speed after getting there slowly, m/s */],
    "planing_share_fast":  [/* 18: share of the measured time planing, 0..1 (a check, not used by the fork) */],
    "planing_share_slow":  [/* 18 */],
    "best_reach_twa_deg":  0.0,
    "planing_onset_ms":    0.0,
    "off_plane_speed_ms":  0.0,
    "accel_twa_deg":       100.0,
    "accel_from_ms":       0.0,      // the speed it was held at before the release (about 3.0)
    "t_onset_s":           0.0,      // release to planing
    "t90_from_slow_s":     0.0,      // release to 0.9 x polar_fast at accel_twa_deg
    "t_hold_down_s":       0.0,      // full speed to within 1 m/s of the hold speed (3.0) after hold back
    "replane_s":           0.0,
    "turn_up_dps":         [/* 8: toward the wind, full stick, per turn_speeds_ms */],
    "turn_down_dps":       [/* 8: away from the wind */],
    "gybe": {
      "entry_twa_deg": 115.0, "count": 8,
      "duration_s": 0.0, "swept_deg": 0.0, "radius_m": 0.0,
      "kept_share": 0.0, "slowest_ms": 0.0,
      "off_plane_share": 0.0, "kept_share_planing": null, "kept_share_off_plane": null,
      "fall_share": 0.0, "cost_s": 0.0
    },
    "fall_down_s": 0.0
  } ]
}
```

Every speed is m/s, every time s, every angle degrees, every share 0 to 1. `null` means "not measured in this block"
(the fork then uses the pooled value: `kept_share`). Arrays have exactly the length of `twa_deg` (18) or
`turn_speeds_ms` (8). A file that breaks any of this is refused by both loaders with an error.

**The seas.** `flat`: no waves. `chop`: the open water's default sea (`sim.set_waves(true)` with the environment's default
wave set, as `run_race.gd` and `run_push.gd --waves=1` sail). `lake`: Lake Silvaplana's own sea
(`TrainingDrops.lake_sea()`), its thin air (0.98 kg/m3, `environment_silvaplana.tres`) and fresh water, i.e. the lake's
environment (`WindsurferSim.create_for()` of the lake) in a steady wind. The plan has only `flat` and `chop`; `lake` is
added because 80 % of the judge's slalom races are on the lake, where the same wind gives about a fifth less sail force
(section 15, item 6).

### 3.2 Reading the card (identical in both worlds)

- **A block's polar at an angle `a`** (degrees, `0..180`, either branch): 0 below 30; from 30 to 40 straight from 0 to the
  value at 40; linear between the grid angles from 40 to 165; the value at 165 from 165 to 180.
- **Between winds**: linear in `wind_kt` between the two nearest blocks of the same sea; below 14 kt the 14 kt block,
  above 30 kt the 30 kt block. Every scalar and every array is interpolated the same way (the arrays element by element).
- **Between turn speeds**: linear in speed; above 16 m/s the 16 m/s value; below 2 m/s the 2 m/s value times `v / 2`.
- **Which sea**: the fork uses the race's drawn block (section 9). The game: `lake` when the board sails on a map
  (`sim.wind is MapWindField`), else `chop` when `sim.has_waves()`, else `flat`.
- **Which wind**: the target speed uses the wind the board feels (`S_L x F`, section 4.2); every other card number,
  `v_ref` and the card inputs use `S_R`.

### 3.3 Words used below

- `polar_fast(a, s)`, `polar_slow(a, s)`: the polar of the board's sea at angle `a` and wind speed `s` (m/s), after the
  race's draw factors (section 9.4; all factors are 1 in the game).
- **`v_ref`**, the yardstick for every time and distance input: `polar_fast(a_leg, S_R)`, at least 3 m/s, where `a_leg` is
  `|wrap180(W_R - bearing(leg))|` of the leg the board is on. Before mark 1 is rounded (also before the start), the leg is
  from the start line's middle to mark 1; after rounding mark `k`, from mark `k` to the next step's target (a mark, a
  gate's middle, the finish line's middle). It changes when `R` changes and when a mark is rounded.
- **`v_here`**: `polar_fast(|TWA_L|, S_L x F)`, at least 1 m/s, with `TWA_L = wrap180(W_L - h)`.

### 3.4 How each number is measured (session 4, and 11 for the gybe's kinds)

Common to every case: the physics commit of TQ11 (`physics/realism-on` or what it is merged into), the default gear
(`board_default`, `sail_default`, `fin_default`, `sailor_default`; see section 15 item 12 on the races' gear), steady
wind (no gusts, no shifts), AI hands on the beginner controller with the auto-sheet, `hands.push` NaN (the pilot's own
margin), as `run_push.gd` sails. Every field is measured twice; the second run starts differently (another length, another
starting speed or moment), and the two agree within 2 % (*estimate*, plan 4.1) or the tool is not trusted. The exact cases
are in session 4's brief (the reply that came with this file) and in `run_board_card.gd`'s header.

| Field | What it is | Measured by |
|---|---|---|
| `polar_slow_ms[a]` | mean `speed_sailing_ms` from 40 to 150 s of a 150 s case holding `a` | `run_push.gd` way, `--point_from_ms=5` (below 5 m/s it sails 70 to 100 deg first) |
| `polar_fast_ms[a]` | the same, planing first: the board sails 70 to 100 deg until `fast_from_ms` (written in the block) = 0.9 x `polar_slow_ms[100]`, at least 5 and at most 9 m/s, then holds `a` and goes back to a reach only below 3.5 m/s (section 15, item 20) | for `a < 100` the slow value is copied (they are the same there) |
| `best_reach_twa_deg` | the angle in 90..165 with the best `polar_fast(a) x (-cos a)`, at 1 deg steps | computed from the polar |
| `planing_onset_ms` | the speed when `Telemetry.is_planing` turns true and stays true 2 s, from rest at 100 deg | median of 5 starts |
| `off_plane_speed_ms` | the speed when `is_planing` turns false, from planing at 110 deg after hold back is asked | median of 5 |
| `accel_from_ms`, `t_onset_s`, `t90_from_slow_s` | held back to 3.0 m/s at 100 deg until settled, then released: the speed at the release, the seconds to planing, the seconds to 0.9 x `polar_fast(100)` | median of 5 releases |
| `t_hold_down_s` | settled at full speed at 100 deg, hold back to 3.0 asked: seconds until the speed is 4.0 m/s or less | median of 5 |
| `replane_s` | at 100 deg, held back until `is_planing` has been false 1 s, then released: seconds until planing again | median of 5 |
| `turn_up_dps[v]`, `turn_down_dps[v]` | settled at speed `v` (held back for the slow ones) at 70 deg (down) or 120 deg (up), then a full stick (`hands.steer = +-1`) toward or away from the wind: the mean yaw rate from 0.5 to 1.5 s after | one case each; speeds the wind cannot reach copy the nearest measured |
| `gybe.*` | from a settled reach at `entry_twa_deg` 115 (planing first), `hands.tack = true`: `duration_s` the ask to `manoeuvre == NONE`; `swept_deg` the heading turned in that time; `radius_m` the path length over the swept angle in radians; `kept_share` the speed at the end over the speed at the ask; `slowest_ms`; `off_plane_share` the share not planing at the end; `kept_share_planing` / `_off_plane` the kept share of each kind (null if a kind did not occur); `fall_share` the share with a fall from the ask to 5 s after the end; `cost_s` the time from the ask until the speed is back at 0.9 x `polar_fast(115)`, less the track length sailed in that time divided by `polar_fast(115)` (a board not back within 90 s from the ask counts at 90 s; `gybe.not_planing_at_entry` counts the entries not planing) | medians (shares: counts) over `count` gybes asked at different moments; session 4 pooled (8 a block), session 11 the two kinds apart with 100 or more |
| `fall_down_s` | from `sailor_state` leaving `SAILING` to `SAILING` again | median of every fall seen in the block's cases (the time in the water does not depend on why the board fell); `null` when none was seen, and the fork then takes the median of the other blocks of the same sea, else of all blocks |

**Planing starts or ends** (`t_onset_s`, `off_plane_speed_ms`, `replane_s`) only when `is_planing` has stayed so 1 s
(it flickers tick by tick); the time and the speed are those of the moment it changed. `planing_onset_ms` keeps its 2 s.
**The lake block** sails in the lake's own wind direction (the map's Maloja at 14:30, 222 deg) and on the lake's own wave
trains, each at its median amplitude over the lake's water, the same everywhere: the lake's field is calm off the water
and the cases sail 1 to 3 km in a straight line, while from the map's origin the shore is 400 to 700 m away.

**The two speeds.** `polar_slow` and `polar_fast` differ where a board that is not planing cannot get onto the plane: at
14 kt and 130 deg in chop 4.6 against 7.8 m/s (`tactics_sim_PROGRESS.md`, 17 December 2026; `prep_card_chop.csv` 4.55 and
`prep_card_fast14.csv` 7.85 `speed_sailing_ms`). At 30 kt on flat water at 105 to 115 deg the slow board stuck nose down
at 5.7 to 6.3 against 17.6 to 18.4 planing first (`prep_card_flat.csv`, `prep_card_fast30.csv`). Both are what the game
does, and the fork reproduces them (section 4.3).

---

## 4. The board in the fork (`board.py`)

### 4.1 A board's state

Position `p`, heading `h`, speed `v` (m/s, along the heading: no leeway, no current), `planing` (true or false),
`tack` (+1 or -1), `sailing` (false while fallen or aground), the driver's state (section 7.2: `wanted_off`,
`after_gybe_off`, `gybe_pending`, `holding`, the two clocks), the gybe under way (start time, entry angle, entry speed,
outcome), `fallen_left_s`, `aground`, and the start's state (`started`, `ocs`, the crossing time, the speed at the
crossing), the judge's state (`penalties`, the incident clocks).

### 4.2 Each 0.1 s sub-step

1. **Wind.** `L` at the board, the shadow factor `F` at the board (section 4.7), the wind it feels `S_eff = S_L x F`,
   `TWA_L = wrap180(W_L - h)`.
2. **Fallen**: `v = 0`, nothing moves; `fallen_left_s` counts down; at 0 the board sails again at rest, not planing,
   on the heading it had.
3. **Aground** (section 5.6): nothing moves for the rest of the episode.
4. **In a gybe**: section 4.5.
5. **Otherwise the driver steers** (section 7.2) and the board turns (section 4.4).
6. **Speed.** The target `V = polar_fast(|TWA_L|, S_eff)` if planing, else `polar_slow(|TWA_L|, S_eff)`; while holding
   back `V = min(V, 3.0)` (section 7.1). Then
   - speeding up (`V > v`): `v <- v + (V - v)(1 - exp(-0.1 / tau))`, with `tau = tau_1` not planing, `tau_2` planing;
   - slowing down (`V <= v`): the same with `tau_dec`.
7. **Planing.** Not planing and `v >= planing_onset_ms`: planing. Planing and `v < off_plane_speed_ms`: not planing. If
   the card gives `off_plane_speed_ms >= planing_onset_ms`, the fork uses `planing_onset_ms - 0.5` for the drop.
8. **Move**: `p <- p + v x dir(h) x 0.1`.
9. The start's rules, the judge and the shore (section 5) on the move from the old `p` to the new.

### 4.3 The time constants, and why the two speeds come out right

From the card's block at the race's base wind and sea, after the draw factors (section 9.4), with
`V_s = polar_slow(accel_twa_deg)`, `V_f = polar_fast(accel_twa_deg)`, `v_h = accel_from_ms`, `v_on = planing_onset_ms`:

```text
tau_1   = t_onset_s / ln((V_s - v_h) / (V_s - v_on))                  if V_s > v_on + 0.1 and v_h < v_on, else t_onset_s
tau_2   = max(t90_from_slow_s - t_onset_s, 0.5) / ln((V_f - v_on) / (0.1 V_f))     if V_f - v_on > 0.1 V_f, else max(..., 0.5)
tau_dec = t_hold_down_s / ln(V_f - 3.0)                                  if V_f > 4.0, else t_hold_down_s
```

These reproduce the card's own measurements exactly (getting going from the hold, and slowing to it). The two speeds
follow from the planing state, not from extra rules: a board that is not planing aims at `polar_slow`; where
`polar_slow` is below `planing_onset_ms` (14 kt, 130 deg: 4.6 m/s) it never reaches the onset and stays slow; a board that
planes at 100 deg and then bears away aims at `polar_fast` (7.8 m/s) and stays planing as long as it stays above
`off_plane_speed_ms`. Holding back, a gybe that drops off the plane, or a slow drop all put it on the slow branch; to
get fast again it must head up to where `polar_slow` is above the onset, plane, then bear away. Session 5 has a unit test
for exactly this (section 12.1).

### 4.4 Turning

The driver gives a wanted on-tack angle `w` (section 7.2). The board's present on-tack angle is
`a = TWA_R x tack`, plus 360 when that is below -90 (by the lee, as `LearnedSkipper.steer_toward_twa()`). With
`e = a - w`: within `|e| < 2` nothing turns (the controller's heading hold); otherwise the stick is
`min(|e| / 20, 1)` and the board turns at `stick x rate` toward `w`, where `rate = turn_up_dps(v)` when `a > w`
(heading up) and `turn_down_dps(v)` when bearing away, never past `w`. The heading follows from `h = W_R - tack x a`.
The game's controller has more inside it (the rate loop, the settle after a manoeuvre); parity test 3 shows whether this
first-order picture is close enough.

### 4.5 A gybe

Started by the driver (section 7.2) when `a > 102` deg on a board that is sailing and not in a manoeuvre.

- **The outcome** is drawn when it starts: a fall with probability `fall_share`; else a drop off the plane with
  probability `off_plane_share`; else it stays planing.
  **From 18 December 2026 these four numbers (`fall_share`, `off_plane_share`, the kept shares, `slowest_ms`) are read at the
  angle `a0` the gybe starts at**: each block's `gybe_by_entry` holds them at `entries_deg` (105, 120, 135, 150, 165), linear
  between, the end values beyond (`card.py` `GYBE_ENTRY_NAMES`, `board.py` `start_gybe`). Session 7's parity test found that
  a gybe entered at 115 deg (what the card first measured) falls at 22 kt and more, while the gybes of a slalom start, at
  125 to 150 deg, do not. The block's own `gybe` (rate, radius, cost, and what the observation reads) is the measurement at
  135 deg; the old one is kept as `gybe_115`. A card without `gybe_by_entry` gives one entry: the block's `gybe`.
- **The turn.** The heading turns away from the wind (through dead downwind) at the card's rate
  `omega = swept_deg / duration_s` (deg/s; after the radius factor, `omega / k_radius`), from the entry angle `a0` to 120 deg
  on the new tack: `theta = (180 - a0) + (180 - 120)` degrees, taking `theta / omega` seconds. Heading:
  `h(t) = h0 - tack x omega x t` (the old tack's sign). The board moves along its heading at the speed below, so its
  radius is `v / omega`: about the card's `radius_m` at the card's entry speed, tighter when slower, as the game's fixed
  gybe rate (`PlayerController.gybe_rate_dps`) makes it.
- **The speed** goes straight from `v_in` (at the ask) to `v_min = min(slowest_ms, v_in, v_out)` at half time, then to
  `v_out = v_in x kept` at the end, where `kept` is `kept_share_planing` or `kept_share_off_plane` for the outcome (the
  pooled `kept_share` when that one is null), after the gybe-cost factor.
- **At the end**: `tack` flips; `v = v_out`; planing if the outcome was "stays planing" and `v_out >= off_plane_speed_ms`,
  else not planing; the driver's `wanted_off` becomes its `after_gybe_off` (section 7.2); the clock since the last
  manoeuvre is 0. **A fall** instead: at the end of the turn `v = 0`, not planing, `fallen_left_s = fall_down_s`.
- **During the gybe** `in_manoeuvre` is 1; the brain still decides, but only intents 1 to 4 (they change
  `after_gybe_off`), 6 and 7 do anything.

The plan (4.2) put the gybe "on a circle of `gybe_radius_m`" lasting `gybe_duration_s`; that fixes the mean speed in the
turn whatever the speed in, which the game's controller does not do (section 15, item 9).

### 4.6 Falls

Only in gybes in this version. Falls on a reach in the start (the suite measures them: 2 % of the rule skipper's starts)
are not modelled *(default taken in the night, to confirm)*.

### 4.7 The wind shadow (both the fork's physics and both worlds' inputs)

The game's physics lays the shadow along a drifting trail (`WindShadowTrail`); the fork lays it along a straight cone
pointing along each sail's apparent wind, the same thing for a board sailing straight. **Both worlds compute the inputs
25 and "shadows me" (section 6) with this cone**, from the boards' positions, speeds and headings and `R`, so the inputs
agree exactly; only the fork's physics also uses it.

For a casting board `j` (sailing, not itself) at `p_j` with velocity `u_j = v_j x dir(h_j)`, and the air's velocity
`w = S_R x dir(W_R + 180)`:

```text
a_j = w - u_j;   if |a_j| < 0.1: no shadow from j
axis bearing  b = bearing(a_j) + sign(alpha) x min(3, |alpha|),   alpha = wrap180(bearing(-dir(h_j)) - bearing(a_j))   (stern_bend_deg 3)
x = (p - p_j) . dir(b)                     # how far downwind of the sail
y = |(p - p_j) . dir(b + 90)|              # how far to the side
if x <= 0 or x >= 20: 0
width = 2.5 + x tan(8 deg);  if y >= width: 0
strength = 1 if x <= 1 else 1 - (x - 1) / (20 - 1)
deficit_j(p) = 0.075 x strength x (1 - (y / width)^2)
F(p) = 1 - min(sum over j of deficit_j(p), 0.5)
```

(the numbers are `game_numbers.json`'s `shadow.*`; the formula is `WindShadows.factor_at()`'s with the cone's axis along
the apparent wind).

---

## 5. The start world

### 5.1 The course of a training race (fork, `slalom_course.py`, training 1)

The suite judges the start on the slalom courses it draws with `--kind=slalom` (`random_suite.py`): the iQFOiL sprint
slaloms PD3 and SD3 (open water at 50 or 100 %; on the lake saved, shifted, turned up to 10 deg, or newly fitted) and the
lake's T2. All have a start line along the wind with the committee boat at its upwind end and mark 1 square to the wind
from the pin, 300 to 600 m away (`course_templates.gd` `_slalom()`; the lake files `t2_slalom`, `iq_pd3`, `iq_sd3`).
Their lines are 40 m (T2), 84 m (lake PD3 and SD3) and 168 m (open-water templates, sized for 24 boards). The fork draws
the same kind of start, a little wider:

| Draw | Range |
|---|---|
| The course's wind axis `W_0` | uniform 0 to 360 deg (the fork's base wind comes from here) |
| The side `sigma` | +1 (mark 1 to the right looking upwind, like PD3: a port-tack reach) or -1 (like SD3), half each |
| Line length `L` | uniform 40 to 170 m |
| Line bias `beta` | uniform -20 to +20 deg *(default taken in the night, to confirm)*; positive turns the boat end toward the course side |
| Mark 1's distance from the pin `D_1` | uniform 300 to 650 m |
| Mark 1's angle from the wind `90 + eps` | `eps` uniform -10 to +10 deg |

Geometry, with the line's middle at the origin:

```text
d_hat = dir(W_0 + sigma x beta)          # pin -> boat, pointing upwind
B = +L/2 x d_hat   (committee boat);   P = -L/2 x d_hat   (pin)
M1 = P + D_1 x dir(W_0 + sigma x (90 + eps));   mark 1's side = sigma (+1 left to starboard, -1 to port), as PD3 / SD3
in_dir = unit(M1 - (B + P)/2)            # the start is crossed this way (RaceSim: the first leg's direction)
```

After mark 1 (only inputs 16 to 19 read it in training 1), half the races take **the sprint slalom's shape** (as PD3/SD3,
`k = D_1 / 600`): mark 2 = `M1 + 0.45 nm x k x dir(W_0 + 180)`, side `-sigma`; mark 3 = mark 2 `+ 400 k x dir(W_0 + sigma x 102.5)`,
side `sigma`; the finish's middle = mark 3 `+ 400 k x dir(W_0 - sigma x 102.5)`. The other half take **the plan's
slalom (2.2)**: 3 to 6 marks in all, legs of 150 to 500 m at a wind angle from 90 deg to the plan's limit (120 deg below
20 kt, 125 from 20, 130 from 22), each leg on the other tack (a gybe at every mark), each mark's side
`Course.natural_side()` of its turn, the finish 100 to 300 m after the last mark, square to the last leg, 35 m long.
Session 10 replaces this with the shared generator.

### 5.2 The water

Half the training races on open water. Half on **lake-shaped water**: the open water (where `ShoreLookout.is_open()`
would be true: deep enough and 40 m from land) is the intersection of 1 to 4 half-planes. Each has a random outward
direction and its edge 60 to 400 m beyond the farthest point, in that direction, of the water the start needs (the
sailing area of 5.3, mark 1, and the line from the start's middle to mark 1). Land begins 40 m beyond each edge
(`shore.room_m`). *(The shape is a default taken in the night, to confirm; session 12 may make it more lake-like.)*

### 5.3 Where the boards are dropped (both the fork's draws and the game's suite)

The suite (`draw_race()`): 40 % "start box", 30 % "behind the line", 30 % "anywhere"; all boards of a race the same kind.
The fork draws the same shares and copies the game's rules:

- **Start box** (`SailingArea.around_start()` and `spawn_places()`): a rectangle set to `W_0`, from the line's ends
  150 m beyond each side across the wind, 100 m down the wind and 120 m up it (a slalom start); points 20 m inside it,
  30 m apart (less when there is no room); heading a reach 70 to 110 deg off `W_0` on either tack.
- **Behind the line** (`RaceCourses.slalom_slot(course, share)`, `share = (i + 1) / (N + 1)` for board `i` of `N`): the row
  35 m upwind of the committee boat, each spot back up a 140 deg reach from a point of the line; heading the beam reach
  90 deg off `W_0` on the first leg's tack (`RaceCourses.pre_start_heading_deg()`). The fork ports `slalom_slot()` and
  `slalom_dive_direction()` line by line.
- **Anywhere** (`run_race.gd` `anywhere_places()`): uniform in the box round every point of the course's steps, 300 m
  wider each way, at least 60 m from land on lake-shaped water (`openness`), 30 m apart; heading uniform, but within
  40 deg of the wind turned to 55 deg off it.
- **Reachable**: the fork redraws a board's spot (up to 50 times, then a slot "behind the line") until its distance to the
  line's segment divided by `v_ref` is at most the time left minus 5 s. (The suite asks for 30 s to spare; training also
  teaches the tight cases.)
- **Speed at the drop**: at rest, as the game resets every board (`sim.reset()`), in 70 % of the fork's races; in 30 % each
  board moves at a speed drawn from 0 to its target, planing if above the onset *(default taken in the night, to confirm)*.
- The driver's `wanted_off` starts at the board's present on-tack angle, clamped to 40..165.

### 5.4 The countdown

The game's countdowns: 120, 180 or 300 s, a third each. The time left at the drop `T_0`: in 30 % the whole countdown (as
the suite's every race and every R); otherwise `T_0 = 20 + (C - 20) u^2` with `u` uniform 0 to 1, so short ones come more
often (plan 4.7: "most of a long countdown teaches nothing"), rounded to 0.5 s *(the shape and the 30 % are defaults
taken in the night, to confirm)*. **The episode runs from `-T_0` to `+30` s** (the score's moment), at most 660 decisions.

### 5.5 The start's rules (port of `RaceSim._check_start()` and `RoundingCheck`)

With the line's ends `B`, `P` and `in_dir`: the normal `n_hat` is square to `B - P`, turned so that `n_hat . in_dir > 0`;
**`over(p) = (p - P) . n_hat`** (metres, positive on the course side, the line extended both ways: `RoundingCheck.over_line_m()`).
For each move from `p0` at `t0` to `p1` at `t1` of a board not yet started:

1. `t1 < 0` (before the gun): `ocs = over(p1) >= 0` (over now: it may still go back).
2. Otherwise, with `g = -t0 / (t1 - t0)` when `t0 < 0` (the share of the move before the gun) else 0: when `t0 < 0`,
   `ocs = over(p0 + g (p1 - p0)) >= 0` (over at the gun).
3. If `ocs`: it clears (`ocs = false`) once `over(p1) < 0`; nothing else this move.
4. Else the move starts it when it goes from `over < 0` to `over >= 0` crossing the segment `P..B` (not its extensions) at
   a share `k >= g` of the move: `started`, the start's time `t0 + k (t1 - t0)`, and its speed then.

### 5.6 The judge (port of `RaceRules`)

Every sub-step, for every pair of sailing boards within 15 m (`near_m`), who keeps clear is `RaceRules.who_keeps_clear()`:
rule 10 (port keeps clear of starboard; tack by the sign of `TWA_R`), rule 11 (overlapped on the same tack: the windward
board keeps clear, windward measured along `dir(course axis W_0)`), rule 12 (the board clear astern keeps clear: its
position more than `hull_m` 2.4 behind the other's along the other's heading), rule 18 (both within 15 m of the same next
mark: the inside board gets room; never at the start). **After the gun** a breach is two boards within `contact_m` 2.0 m
with the board that keeps clear closing at `closing_ms` 1.0 m/s or more (its own motion toward the other), at most one per
pair per `incident_s` 10 s and per board per `board_incident_s` 20 s (`RaceRules._breach()`): it gets a penalty
(`penalties += 1`). Before the gun the judge says who keeps clear but gives no penalties, as the game. A penalty cannot be
turned off in this version (the turn needs a tack: section 7.4); in the game it would cost `time_penalty_s` 20 s at the
finish.

**Aground** (lake-shaped water only): a board whose position is on land (40 m beyond the open water's edge) stops for the
rest of the episode: `sailing = false`, `v = 0`; it casts no shadow and the judge ignores it.

### 5.7 The score (`run_race.gd` `start_score_m()`, phase S3)

At the first moment `t >= 30` s: if the board has started, `score_m = |M1 - O| - |M1 - p|`, with `O = (B + P) / 2` the
line's middle (how much nearer mark 1 it is than the line's middle); if not (late, or over early and not back),
`score_m = -|over(p)|`. A board that sails past mark 1 within the 30 s loses score, as in the suite.

---

## 6. What the network sees (`observation-v1`, 89 numbers)

### 6.1 Two steps in both worlds

Each world first **gathers a situation**: a record of plain numbers in the spec frame (section 6.2). Then the same
function, `observe(situation)` in `obs.py` and `TacticsObservation.build(situation)` in
`Game/race/tactics_observation.gd`, turns it into the 89 numbers of 6.3. Parity test 1 (section 12.3) gives the game's
situations to `obs.py` and compares the numbers. Only the gathering differs between the worlds.

Fixed scaling, no running normalisation. In the fork the numbers are float32; for parity `obs.py` runs in float64
(`jax_enable_x64`), and GDScript's floats are 64-bit.

### 6.2 The situation record

| Field | Meaning | The game's source (session 6) |
|---|---|---|
| `t_s` | race clock | `race.clock_s()` |
| `self.e, self.n` | position | `Telemetry.position`: `(X, -Z)` |
| `self.heading_deg`, `self.speed_ms` | | `Telemetry.heading_deg`, `Telemetry.speed_ms` |
| `self.planing` | | `Telemetry.is_planing` (`planing_ratio > 0.5`) |
| `self.sailing` | not in the water | `Telemetry.sailor_state == SAILING` |
| `self.in_manoeuvre` | | `controller.manoeuvre != NONE` |
| `self.since_manoeuvre_s` | since the last manoeuvre ended (60 before any) | `RaceObservation.advance_since_manoeuvre()` clock |
| `self.started`, `self.ocs` | | `race.next_step_index(i) > 0`, `race.is_ocs(i)` |
| `self.penalties` | owed | `rules.penalties(i)` (0 without rules) |
| `self.tack` | | the judge's sign of `twa_deg` |
| `driver.*` | `wanted_off_deg`, `gybe_pending`, `holding`, `may_gybe`, `in_gybe_sequence` | the intent driver (7.2) |
| `wind_ref` | `W_R`, `S_R` | section 1.4 |
| `wind_here` | `W_L`, `S_L` at the board | section 1.4 |
| `wind_ahead_speed_ms` | `S_L` at `p + 150 x dir(W_R)` | the same way, at that point |
| `block` | `flat`, `chop` or `lake` | section 3.2 |
| `course_axis_deg` | for the judge's "windward" | `race.course.axis_deg` |
| `line` | `boat`, `pin` (spec frame), `in_dir` | `race.steps()[0]`: `points[0]`, `points[1]`, `in_dir` (flip Z) |
| `marks` | the rounding marks in order: position, side +1/-1 (a gate: its middle, side 0) | `race.steps()` of kind MARK and GATE |
| `finish` | the finish line's two ends | the FINISH step |
| `next_mark` | index of the next mark not rounded (= the count when all are) | from `race.next_step_index(i)` |
| `others[]` | every other board: position, heading, speed, sailing, tack, next mark index | their telemetry (the game feeds them; `set_others()` must carry these) |
| `shore` | `ahead_m`, `left_m`, `right_m` (6.4), or none on open water | `ShoreLookout.water_ahead_m()`; the learned skipper needs the lookout `run_race.gd` gives scripted skippers |
| `card` | the board's card numbers at `S_R`, after the draw factors (game: factors 1) | `Game/config/board_card.json` |
| `persona[4]`, `pressure[3]` | held at 0 in this version | zeros |

### 6.3 The 89 numbers

`clip(x, lo, hi)` limits `x`. "After the start" means `self.started`. "n/a" is the value when the number does not apply.
`t_line` and the other helpers are in 6.4.

| # | Name | Value | Clip | n/a |
|---|---|---|---|---|
| 0 | `speed_share` | `v / v_here` | 0, 2 | |
| 1 | `twa_sin` | `sin(TWA_R)`, `TWA_R = wrap180(W_R - h)` (the game's `twa_deg`) | | |
| 2 | `twa_cos` | `cos(TWA_R)` | | |
| 3 | `planing` | 1 planing, 0 not | | |
| 4 | `in_manoeuvre` | 1 while a gybe (the controller's manoeuvre) is under way | | |
| 5 | `since_manoeuvre` | `since_manoeuvre_s / replane_s` | 0, 2 | |
| 6 | `countdown` | `-t / 60` (negative after the gun) | -1, 2 | |
| 7 | `line_margin_s` | `(t_line - max(-t, 0)) / 30`: positive when late, negative with time to spare | -2, 2 | 0 after the start |
| 8 | `over_line` | `over(p) / 50` (positive on the course side) | -2, 2 | 0 after the start |
| 9 | `line_place` | where along the line it would cross, pin 0, boat 1 (6.4) | -1, 2 | 0 after the start |
| 10 | `line_bias` | `beta_R / 15` (6.4): positive when the boat end is turned toward the course side | -2, 2 | 0 after the start |
| 11 | `started` | 1 once its start counts | | |
| 12 | `ocs` | the game's `is_ocs()`: before the gun "over now", from the gun "over at the gun and not back yet" | | |
| 13 | `next_time_s` | `dist(m, p) / v_ref / 60`, `m` the next mark (before the start: mark 1) | 0, 2 | after the last mark: the finish line's nearest point |
| 14 | `next_bearing_sin` | `sin(wrap180(bearing(m - p) - h))` (positive: to the right) | | as 13 |
| 15 | `next_bearing_cos` | `cos(...)` | | as 13 |
| 16 | `next_side` | +1 left to starboard, -1 to port | | 0 (finish, gate) |
| 17 | `next_out_twa` | `wrap180(W_R - bearing(q - m)) / 180`, `q` the target of the step after `m` (positive: that leg on starboard) | | 0 after the last mark |
| 18 | `after_time_s` | `dist(q, m) / v_ref / 60` | 0, 2 | 0 after the last mark |
| 19 | `marks_left` | rounding marks still to round / 7 | 0, 1 | |
| 20 | `in_zone` | 1 when `dist(m, p) <= 15` (`zone_m`) | | 0 after the last mark |
| 21 | `shift_sin` | `sin(wrap180(W_L - W_R))` (positive: veered, clockwise) | | |
| 22 | `shift_cos` | `cos(wrap180(W_L - W_R))` | | |
| 23 | `wind_share` | `S_L / S_R` | 0, 2 | |
| 24 | `gust_ahead` | `S_L(p + 150 x dir(W_R)) / S_R` | 0, 2 | |
| 25 | `dirty_air` | `F(p)` of 4.7 (1 clean, at least 0.5) | | |
| 26 | `card_gybe_cost_s` | `gybe.cost_s / 10` | 0, 2 | |
| 27 | `card_t90_s` | `t90_from_slow_s / 30` | 0, 2 | |
| 28 | `card_radius` | `gybe.radius_m / (v_ref x 5)` | 0, 2 | |
| 29 | `card_fall_share` | `gybe.fall_share x 10` | 0, 2 | |
| 30 + 8(k-1) | `nb{k}_present` | 1 for the k-th nearest other board (k = 1..5; centre to centre, ties by the lower index) | | all 8 of a slot 0 when there are fewer boards |
| +1 | `nb{k}_forward` | `((p_j - p) . f) / v_ref / 10` | -2, 2 | |
| +2 | `nb{k}_right` | `((p_j - p) . r) / v_ref / 10` | -2, 2 | |
| +3 | `nb{k}_heading_sin` | `sin(wrap180(h_j - h))` | | |
| +4 | `nb{k}_heading_cos` | `cos(wrap180(h_j - h))` | | |
| +5 | `nb{k}_speed_share` | `v_j / v_ref` | 0, 2 | |
| +6 | `nb{k}_right_of_way` | 1 when this board must keep clear of board `j` by 5.6's rules at any distance (`RaceRules.must_keep_clear_why() != NONE`); the rule-18 mark only when both sail to the same next mark | | 0 if either is not sailing |
| +7 | `nb{k}_shadows_me` | `deficit_j(p) / 0.075` (4.7) | 0, 1 | |
| 70 | `persona_nerve` | later (phase B): `2 x start_nerve - 1` | -1, 1 | **0 in this version** |
| 71 | `persona_aggression` | later: `2 x aggression - 1` | -1, 1 | 0 |
| 72 | `persona_start_spot` | later: `2 x start_spot - 1` | -1, 1 | 0 |
| 73 | `persona_pressure_response` | later: as the new persona field, -1 calmer to +1 bolder | -1, 1 | 0 |
| 74 | `pressure_place` | later: `(place - 1) / max(N - 1, 1) - 0.5` | | 0 |
| 75 | `pressure_gap_s` | later: seconds behind the leader / 60 | 0, 2 | 0 |
| 76 | `pressure_race_left` | later: share of the race still to sail | 0, 1 | 0 |
| 77 | `polar_up_5` | `polar_fast(max(abs(TWA_L) - 5, 0), S_L F) / v_here` | 0, 2 | |
| 78 | `polar_up_15` | the same at `- 15` | 0, 2 | |
| 79 | `polar_down_5` | the same at `min(abs(TWA_L) + 5, 180)` | 0, 2 | |
| 80 | `polar_down_15` | the same at `+ 15` | 0, 2 | |
| 81 | `shore_ahead` | `ahead_m / v_ref / 30` (6.4) | 0, 1 | 1 on open water |
| 82 | `shore_left` | `left_m / v_ref / 30` | 0, 1 | 1 |
| 83 | `shore_right` | `right_m / v_ref / 30` | 0, 1 | 1 |
| 84 | `penalty_owed` | 1 when `penalties > 0` | | |
| 85 | `penalty_turning` | reserved: a penalty turn under way | | **always 0 in this version** (7.4) |
| 86 | `wanted_off` | `(w - a) / 30`: the angle the driver steers to now minus the present on-tack angle (4.4); positive: it wants to be further off the wind | -2, 2 | 0 during a gybe or a pending gybe |
| 87 | `holding` | 1 while holding back (intent 6 until intent 7) | | |
| 88 | `may_gybe` | 1 when intent 5 would be taken now (7.3) | | |

The names, in order, are exactly the second column; `nb{k}_...` for k = 1 to 5. They go into the brain file and are
checked on load (section 10).

### 6.4 The helpers

```text
# The line (5.5): d_hat = unit(B - P), Llen = |B - P|, n_hat toward the course side, over(p) = (p - P) . n_hat.
s     = (p - P) . d_hat                                 # metres along the line from the pin
d_out = max(0, -s, s - Llen)                            # metres beyond the nearer end
lag   = (t90_from_slow_s / ln 10) x (1 - clip(v / v_ref, 0, 1))         # the plan's tau = t90 / ln 10 (4.2)
t_line = sqrt(over^2 + d_out^2) / v_ref + lag                          if over(p) < 0
         (2 x over + d_out) / v_ref + 2 x gybe.duration_s + lag        if over(p) >= 0 and not started
         0                                                             after the start

# line_place (9): where its heading meets the line, else where it stands.
c = f . n_hat
if over(p) < 0 and c > 0.05:   m = p + (-over(p) / c) x f;   line_place = ((m - P) . d_hat) / Llen
else:                          line_place = s / Llen

# line_bias (10): the line's turn from straight up the reference wind, toward the course side positive.
sigma_R = +1 if n_hat . dir(W_R + 90) >= 0 else -1
beta_R  = wrap180(bearing(d_hat) - W_R) x sigma_R

# The shore (81 to 83), as ShoreLookout.water_ahead_m(): look_m = 30 x v_ref, step 10 m.
water_ahead(from p, bearing b): d = 10; while d <= look_m: if not open(p + d x dir(b)): return d - 10; d += 10; return look_m
ahead_m = water_ahead(p, h);  left_m = water_ahead(p, h - 90);  right_m = water_ahead(p, h + 90)
```

`t_line` is an estimate (straight lines, no beat); its only duty is to be the same in both worlds and in the reward's
potential (8.2).

---

## 7. What the network chooses (`actions-v1`, 8 intents)

### 7.1 The intents

One choice every 0.5 s: the highest of the 8 outputs (on a tie the lower index). In training, PPO draws from the softmax
of the same 8 numbers. The driver keeps **`wanted_off`**, the wanted angle off the wind on the tack the board is on
(degrees, unsigned, measured against `R`), between **40 and 165 deg** *(default taken in the night, to confirm)*.

| # | Name | What it does (both worlds) |
|---|---|---|
| 0 | `hold` | nothing changes: the driver keeps `wanted_off` |
| 1 | `head_up_5` | `wanted_off -= 5`, not below 40 (during a gybe: `after_gybe_off`) |
| 2 | `head_up_15` | `wanted_off -= 15`, not below 40 |
| 3 | `bear_away_5` | `wanted_off += 5`, not above 165 |
| 4 | `bear_away_15` | `wanted_off += 15`, not above 165 |
| 5 | `gybe_now` | if `may_gybe`: `after_gybe_off = wanted_off`; `gybe_pending = true`; if the present on-tack angle is below 105, `wanted_off = 105` (the bear-away); the gybe is asked once the angle is above 102. Ignored when `may_gybe` is 0 |
| 6 | `hold_back` | `holding = true`: `hands.hold_speed_ms = 3.0` *(default taken in the night, to confirm)* |
| 7 | `full_power` | `holding = false`: `hands.hold_speed_ms = 0` |

**No intent can take the board up through the wind**: the wanted angle never goes below 40 deg and the only manoeuvre
the driver ever asks for is asked above 102 deg, where the controller always gybes (`tack_up_to_twa_deg` 100).
After a gybe the board sails the same angle off the wind on the new tack (the gybe mirrors the course), changed by any
intents 1 to 4 given during it.

### 7.2 The intent driver (the game's new `ActionMode.INTENT` in `LearnedSkipper.Driver`, and the fork's copy)

At each decision (only while sailing; in the water nothing, and a pending gybe is dropped):

- On the first decision, `wanted_off = clamp(present on-tack angle, 40, 165)`.
- Apply the intent (7.1). `hands.sheet = 0` always (the auto-sheet trims); `hands.push` stays NaN (the pilot's own margin).

Every tick in the game (every 0.1 s sub-step in the fork), while sailing:

- the clocks: `since_tack_request_s += dt`; `since_manoeuvre_s = 0` in a manoeuvre, else `+= dt`;
- in a manoeuvre: `hands.steer = 0` (the controller turns by itself; AI hands get no turn key: `_turn_key_along()`);
- a gybe pending, the present on-tack angle above 102, and `since_tack_request_s >= 3`: `hands.tack = true`,
  `hands.steer = 0`, `since_tack_request_s = 0`;
- otherwise `hands.steer = LearnedSkipper.steer_toward_twa(twa_deg, tack_of(telemetry), wanted_off)`.

When a manoeuvre that the driver asked for ends (`manoeuvre` back to `NONE`): `wanted_off = after_gybe_off`,
`gybe_pending = false`. A pending gybe not started within 10 s is dropped and `wanted_off = after_gybe_off`
*(default taken in the night, to confirm)*.

### 7.3 The guards (`may_gybe`)

`may_gybe = 1` when all hold: sailing; no manoeuvre under way; no gybe pending; `since_manoeuvre_s >= manoeuvre_gap_s`;
`since_tack_request_s >= 3` (`TACK_REQUEST_EVERY_S`). `manoeuvre_gap_s` is the brain's note's value, **6 s**
(`TACK_HOLD_S`) for intent brains *(default taken in the night, to confirm)*; the fork uses the same. A rounding does not
change it (the existing `leg_done()` rule cuts to 6 s, which it already is).

### 7.4 What version 1 cannot do

- **Gybe tight** (the carve): not in version 1 (plan 4.4; E09.S22, TQ13).
- **A penalty turn** needs a tack and a gybe (`RaceRules.FULL_TURN_DEG` 330); with these intents a brain cannot sail one.
  A penalty is served as time at the finish (`time_penalty_s` 20 s), input 85 stays 0 *(default taken in the night, to
  confirm)*. In training 1 it only matters through the contact costs (8.1).

---

## 8. The reward of training 1 (the start), and the discount

### 8.1 What is paid

Per board, per decision:

```text
r = c_shape x (gamma x Phi(s') - Phi(s))                     # shaping, 8.2 (Phi of the last state is 0)
  - 2.0  for each breach this board was penalised for in the decision   (after the gun only, 5.6)
  - 0.5  for each breach in which this board had right of way           (the other board in the breach)
  - 1.0  once, when it runs aground                                       (default taken in the night, to confirm)
  + score_m / (v_ref x 30)   at the last decision (t = +30 s): the suite's score in board-seconds over 30 s (5.7)
```

- **The terminal reward is the suite's own score** (`start_score_m()`, phase S3), in board-seconds: metres over `v_ref`
  (at the scoring moment) over 30. Crossing early costs what it costs in the game: going back.
- **Contacts**: the plan's -2 for the board at fault and -0.5 for the one with right of way (4.5), but **only from the
  gun**, when the game's judge gives penalties *(default taken in the night, to confirm)*.
- Falls cost their time through the physics; no extra term.
- `c_shape = 1.0` *(default taken in the night, to confirm)*; it may be swept, because in this form it cannot change which
  policy is best.

### 8.2 The potential `Phi` (the shaping on the time to go)

```text
not started:  Phi = (30 - max(t + t_line, 0)) / 30
started:      Phi = (|M1 - O| - |M1 - p|) / (v_ref x 30) + (30 - t) / 30
```

Before the start `Phi` is the score it would make if it crossed as soon as it can at full speed and sailed on at `v_ref`;
after the start, the score it is on course for. Sailing on at `v_ref` keeps `Phi` constant; slower lowers it. At the
crossing the two halves nearly meet. `Phi` depends only on the state (including the clock), so with the same `gamma` as
PPO's the best policy is unchanged (Ng, Harada and Russell 1999), as in sail-env's start (`start_env.py`).

### 8.3 The discount and the training's settings

- **`gamma = 0.998` per decision** (0.5 s): it looks about 500 decisions, 250 s, ahead (plan 4.5, *estimate*: swept over
  0.995, 0.998, 0.999 in training 1). The shaping uses the same `gamma`.
- GAE `lambda = 0.95`; the network as sail-env's: actor and critic each two hidden layers of 64, tanh, orthogonal
  initialisation, the actor's last layer linear with 8 outputs. The other PPO settings start from
  `configs/solo_staged.yaml` (lr 3e-4, clip 0.2, entropy 0.01, 4 epochs, 4 minibatches); they are training settings, not
  part of this contract. Kickstarting from the rule sailor (section 11) is allowed.
- **Opponents in training 1: copies of the learning policy** (self-play, as sail-env's `FleetStartEnv`), every board's
  experience used. The league (frozen past selves, the rule sailor, persona copies) is TQ3's default for later phases
  *(default taken in the night, to confirm)*.
  In the game's judgement too, the three boards of phase S3 are copies of the brain.

---

## 9. The draws (training 1; plan 4.7)

The plan's ranges are TQ8's and TQ2's defaults *(default taken in the night, to confirm)*; what this file adds is marked
where it stands.

### 9.1 Each race

| What | Draw |
|---|---|
| Course and start | section 5.1 |
| Water | open 50 %, lake-shaped 50 % (5.2) |
| Sea block | open water: `chop` 70 %, `flat` 30 %; lake-shaped: `lake` 75 %, `chop` 25 % *(default taken in the night, to confirm)* |
| Wind | base speed uniform 14 to 26 kt (`x KNOT_MS`), from `W_0`; steady 30 %; 70 % with sail-env's moving shifts and puffs (`weather_shifts` and `weather_pressure` on, sail-env's default sizes) |
| Fleet `N` | 1 board 20 %; 2 to 4 50 %; 5 to 12 30 % (uniform within) *(default taken in the night, to confirm)* |
| Drops, countdown | sections 5.3, 5.4 |
| Board | 9.4 |

### 9.2 Kept back as unseen (never in training; tested in the plan's 9.3)

28 to 30 kt; fleets of 13 to 16; 7 marks; legs 5 deg deeper than 2.2's limit. Training 1 adds: lines of 171 to 200 m and
biases of 21 to 30 deg.

### 9.3 The seeds

Training seeds and the fork's hold-out seeds never overlap (the fork's evaluation uses its own range, as the suite's
`--set=holdout` starts at 700001).

### 9.4 The board around the card (plan 4.7), one draw per race and board

| Factor | Range | Applied to |
|---|---|---|
| speed `k_v` | 0.7 to 1.3 | both polars, `planing_onset_ms`, `off_plane_speed_ms`, `gybe.slowest_ms` |
| angle shift `delta` | -10 to +10 deg | both polars: `polar'(a) = polar(clamp(a - delta, 0, 180))` (the edge of planing moves) |
| gybe cost `g` | 0.5 to 2 | `kept' = clamp(1 - g (1 - kept), 0.05, 1.3)` for all three kept shares; `gybe.cost_s x g` |
| `t90` `k_t` | 0.6 to 1.6 | `t_onset_s`, `t90_from_slow_s` |
| radius `k_r` | 0.7 to 1.5 | `gybe.radius_m x k_r`; the gybe's rate `omega / k_r` |
| fall share `k_f` | 0 to 3 | `gybe.fall_share x k_f`, at most 1 |

The card inputs (26 to 29) and every target speed use the drawn values. The game uses the card as measured (all
factors 1). The ranges go into the brain file (`card_range`).

---

## 10. The brain file (`windsurfing-brain-2`)

### 10.1 Layout

The `windsurfing-brain-1` layout that `NeuralNet.from_dict()` reads, with a new format name and a fuller note:

```jsonc
{
  "format": "windsurfing-brain-2",
  "meta": {
    "actions": "intent",                 // the key LearnedSkipper.mode_of() already reads (the plan's "action_mode")
    "spec": "slalom-spec-1",
    "part": "start",                     // "start": sails until t = +30 s, then hands over (10.3); "race": all of it
    "after_start": "rule:allrounder",    // who takes over a "start" brain's board: "rule:<character>" or "brain:<name>"
    "decision_ticks": 30,
    "manoeuvre_gap_s": 6.0,
    "hold_speed_ms": 3.0,
    "persona_inputs": false, "pressure_inputs": false,
    "card": {"file": "Game/config/board_card.json", "sha256": "...", "physics_commit": "..."},
    "card_range": {"speed": [0.7, 1.3], "angle_shift_deg": [-10, 10], "gybe_cost": [0.5, 2.0], "t90": [0.6, 1.6],
                   "radius": [0.7, 1.5], "fall_share": [0.0, 3.0], "wind_kt": [14, 26], "seas": ["flat", "chop", "lake"]},
    "gamma": 0.998, "hidden": 64,
    "fork_commit": "...", "run": "...", "seed": 0, "config": "configs/windsurf_start.yaml", "steps": 0,
    "trainer": "PPO in the sail-env fork (JAX)", "date": "...", "physics_commit": "..."
  },
  "action_names": ["hold", "head_up_5", "head_up_15", "bear_away_5", "bear_away_15", "gybe_now", "hold_back", "full_power"],
  "obs_names": [/* the 89 names of 6.3, in order */],
  "obs_scale": [/* 89 x 1.0 */],
  "layers": [
    {"act": "tanh",   "b": [/* 64 */], "w": [/* 64 rows of 89 */]},
    {"act": "tanh",   "b": [/* 64 */], "w": [/* 64 rows of 64 */]},
    {"act": "linear", "b": [/* 8 */],  "w": [/* 8 rows of 64 */]}
  ]
}
```

`w` is one row per neuron: `w[o][i]` is the weight from input `i` to neuron `o` (`NeuralNet.Layer.weight(o, i)`).
sail-env's flax `Dense` kernels are inputs x outputs, so **`w[o][i] = kernel[i][o]`** (transposed), taken from the
actor's `Dense_0`, `Dense_1`, `Dense_2` of the chosen seed (`agents/export.py` shows the parameter tree). Numbers are
written with 9 significant digits (float32 round trip). The file is written the way `NeuralNet.save()` and
`tools/train/export.py` `save_brain()` write it (the note and the names first, one line per neuron).
`sail_env.windsurf.export_brain` writes it (plan 4.9 step 2).

### 10.2 The game's loader (session 6)

For `windsurfing-brain-2` every one of these is an **error, and the brain is refused** (null, never sailed):
`format` not `windsurfing-brain-1` or `-2`; `meta.actions` not `intent`; `meta.spec` not `TacticsObservation.SPEC_VERSION`;
`obs_names` not exactly `TacticsObservation.names()` (same names, same order, 89); `action_names` not exactly the 8 of 7.1;
the layer sizes not 89 in and 8 out. A brain-2 never goes through `select_inputs()`'s fill-with-zero. Brain-1 files load
as today.

### 10.3 The hand-over of a "start" brain

A `"part": "start"` brain sails its board until the race clock reaches **+30 s** (the end of what it was trained on),
then `meta.after_start` takes the board: by default the rule skipper with the all-rounder's sheet
*(default taken in the night, to confirm)*. The intent driver lets go of the hands (`hold_speed_ms = 0`, `steer = 0`,
no tack pending).

---

## 11. The rule sailor's start in the fork (`rule_sailor.py`, session 5; plan 4.8)

A port of the game's slalom start, the timed run as it is on by default (`SkipperConfig.slalom_timed_run`,
`slalom_run_clean_wind`; `Skipper._slalom_run_heading()`, `_slalom_start_heading()`, `_slalom_pick_gap()`,
`_time_to_cross_s()`, the `SLALOM_RUN_*` constants, `slalom_run_turn_s` 12, `slalom_run_aim_late_s` 2,
`start_timing_error_s` 0.5): join the run behind its spot, away on the reciprocal of the reach to mark 1, a gybe when the
time left is the way back plus the gybe, in at full speed, a loop through the line when there is time, easing when early.
Its wishes become intents at each decision, in this order: a gybe it asks for and `may_gybe` -> 5; a hold speed wanted and
not holding -> 6 (none wanted and holding -> 7); else the step toward its wanted angle `a_rule` from `wanted_off`:
`|a_rule - wanted_off| >= 10` -> 15 deg (2 or 4), `>= 2.5` -> 5 deg (1 or 3), else 0. Its uses: the check that the fork
behaves like the game (session 5's stop: on time within 10 points, speed over the line within 0.1 of session 4's
baseline), the kickstart teacher, and later an opponent.

---

## 12. Checks against this file

### 12.1 Session 5 (unit tests in `tools/sail_env/tests/windsurf/`)

1. The conventions of section 1.1: eight hand-worked cases of bearing, TWA sign, right vector, and the game-frame
   conversion.
2. **The two speeds**: with a 14 kt `chop` block, a board from rest held at 130 deg settles within 2 % of `polar_slow(130)`
   and never planes; one that planes at 100 deg and then bears away to 130 deg settles within 2 % of `polar_fast(130)`.
3. Hold back from full speed reaches 4.0 m/s at `t_hold_down_s` (within 0.3 s); release from the hold reaches the onset at
   `t_onset_s` and 0.9 of the target at `t90_from_slow_s` (within 0.3 s each).
4. `gybe_now` from a 90 deg reach: bears away to 105, gybes, ends on the other tack at 90, every time; never a tack; no
   intent sequence brings the on-tack angle below 40 or the board through the wind.
5. The start rules (5.5): over at the gun is OCS; it clears only behind the line; a crossing before the gun or beyond the
   ends is no start; the start's time is interpolated.
6. `score_m` and the reward on hand-made boards, against `start_score_m()`.
7. 89 names; every number finite and inside its clip on 10,000 random states; the n/a values.
8. A random agent sails 10,000 starts without an error (the plan's session 5 stop).

### 12.2 Session 6 (GUT tests)

The names and `SPEC_VERSION` equal the fork's (the fork writes `obs_names.json`; the test reads it); the strict loader
refuses each fault of 10.2; each intent moves the hands as in 7.1 and 7.2; "gybe now" asked on a 90 deg reach ends in a
gybe every time (the plan's session 6 stop); a hand-made brain exported by `export_brain.py` sails a start; the hand-over
at +30 s.

### 12.3 Parity (session 7; plan 9.1)

1. **Inputs**: 200 situations frozen in Godot races (the record of 6.2, written as JSON) give the same 89 numbers in
   `obs.py` within 1e-4 each.
2. **Network**: the brain's 8 outputs in Python and in `neural_net.gd` on 20 inputs within 1e-5 (as
   `tools/train/parity.py`).
3. **Behaviour**: the same scripted string of intents from the same drop in both worlds: positions after 30 s within
   10 m, the line crossed within 1 s (*estimates*). A red one means section 4 needs work before training.

---

## 13. Defaults taken in the night, to confirm

The plan's open questions (section 14), each at its default *(default taken in the night, to confirm)*:

| # | Question | Default taken |
|---|---|---|
| TQ2 | How far may the physics still move (Michiel)? | the ranges of 4.7 as written (9.4) |
| TQ3 | Opponents: league of past selves, the rule sailor, persona copies? | yes, from phase 7c; training 1 is self-play only (8.3) |
| TQ4 | The fork inside the repository under `tools/sail_env/`? | yes (already done, session 3) |
| TQ5 | The brain beside the rule skipper until it wins, then the default? | yes |
| TQ6 | The thresholds of 9.5 | as written |
| TQ7 | The course bounds of 2.2 | as written (training 1 uses the judge's start shapes, 5.1) |
| TQ8 | The draws of 4.7 | as written, with this file's additions (9.1 to 9.4) |
| TQ10 | Which machine trains? | tarpie2's GPU; Godot judgements on another PC |
| TQ13 | May the AI carve its gybes? | yes, as its own story (E09.S22); not in version 1 |

This file's own choices, each marked above *(default taken in the night, to confirm)*:

| Value | Where |
|---|---|
| Wanted angle limited to 40..165 deg; gybe asked above 102 deg; a pending gybe dropped after 10 s | 7.1, 7.2 |
| Hold back to 3.0 m/s (the middle of the personas' 2.5 to 3.5; a brain has no persona yet) | 7.1 |
| Manoeuvre gap 6 s for intent brains | 7.3 |
| A penalty is served as 20 s at the finish; input 85 always 0 | 7.4 |
| Contacts cost only after the gun; aground costs 1; `c_shape` 1 | 8.1 |
| Line bias -20..20 deg, line 40..170 m, mark 1 300..650 m (wider than the judge's 40/84/168 m and 300..600 m) | 5.1 |
| Lake-shaped water as 1 to 4 straight edges | 5.2 |
| 30 % of drops moving; 30 % with the whole countdown, the rest skewed short | 5.3, 5.4 |
| Sea shares; fleet-size shares | 9.1 |
| A "start" brain hands over at +30 s to the all-rounder's rule skipper | 10.3 |
| No falls on a reach in the fork | 4.6 |
| The card's third sea `lake`, and its angles 40 to 165 | 3.1 |
| The judgement and the card on the default gear for both arms (`--gear=0`) | 15, item 12 |

---

## 14. Versioning

`slalom-spec-1` is this file. A change to any of sections 3, 4, 5, 6, 7 or 8 that changes a number the brain sees or
does is a new version: the version string changes in `TacticsObservation.SPEC_VERSION`, in `obs.py` and in this file's
title, and brains of the old version are refused. A change of a training setting (the draws' shares, PPO's settings) is
not a new version; it is written in the run's config and the brain's note.

---

## 15. Where SPEC.md differs from the plan, and why

1. **The path.** Section 7's tree (`tools/sail_env/sail_env/windsurf/SPEC.md`), not section 4's looser
   `tools/sail_env/windsurf/SPEC.md`; the same for every `tools/sail_env/windsurf/...` path of 4.6 and 4.9
   (`export_brain.py`, `game_numbers.json`, `personas.json`, `retrain.py`): they live in the package
   `tools/sail_env/sail_env/windsurf/`, run as `sail_env.windsurf.<name>`.
2. **Training 1 needs other boards, the wind shadow and the start's rules, which the plan builds only in session 12.**
   The judge of training 1 is the suite's phase S3: three boards a race, the rules and the shadows on (plan 9.4, 9.5). A
   brain trained alone would see in Godot numbers it never saw (inputs 30 to 69, 25) and meet dirty air and penalties it
   never learned about. So the start world of session 5 includes fleets of 1 to 12 (self-play), the cone shadow (4.7) and
   the judge's rules 10 to 12 with breaches after the gun (5.6). Rule 18 and the marks stay in session 12.
3. **Training 1 needs the shore too** (plan: session 12). 80 % of the judge's slalom races are on the lake, where inputs 81
   to 83 are often below 1 near the start. Section 5.2 gives the simplest shore that puts them in range.
4. **The gybe's numbers are needed for the start** (plan: session 11). The game's slalom start is a timed run with a gybe,
   and "gybe now" is an intent; so session 4 measures a pooled gybe block per wind and sea; session 11 splits the two
   kinds and measures 100 or more.
5. **`t90_from_slow_s` cannot be measured by `push_check.sh --timing=1`** (plan 4.1): `--timing=1` in `run_push.gd` is "the
   sailor who knows the gusts", not a timing of the speed. `run_board_card.gd` measures it with its own case (3.4).
6. **A third sea, `lake`.** The plan's card has flat and chop at sea level. The judge's lake races sail in thin air
   (0.98 kg/m3 from `environment_silvaplana.tres`, through `WindsurferSim.create_for()` in `run_race.gd`) on the lake's own
   waves; at the same wind the sail has about 20 % less force. Without a lake block every lake target speed would be
   wrong by that much.
7. **The polar's angles from 40 to 165 deg** (the preparation measured 70 to 150). A slalom start holds back luffed up to
   about 45 deg (`Skipper.HOLD_LUFF_TWA_DEG`), and bearing away goes to 165 before a gybe. Nothing upwind is sailed with it:
   no intent goes below 40 or through the wind.
8. **Card fields made exact or renamed.** `polar_twa_deg`/`polar_speed_ms` "twice" became `twa_deg`, `polar_fast_ms`,
   `polar_slow_ms`; `turn_rate_dps_by_speed` became `turn_up_dps` and `turn_down_dps` (the controller heads up more slowly
   at speed, `head_up_rate_budget_dps_ms`); `fall_cost_s` became `fall_down_s` (the time in the water; the time to get
   going again comes from the board's own acceleration, so it is not counted twice); added `t_onset_s`, `accel_from_ms`,
   `t_hold_down_s` (the fork needs them for its two phases of speeding up and for holding back), `gybe.swept_deg`,
   `gybe.cost_s` (input 26 had no definition), `planing_share_*` (checks); `physics_version` became `physics_commit`.
9. **The gybe turns at the card's rate, not on a fixed circle.** The plan's circle of `gybe_radius_m` in
   `gybe_duration_s` fixes the speed in the turn; the game's controller turns at a fixed rate (`gybe_rate_dps`), so a slow
   board gybes tighter. The radius stays an input.
10. **The plan's accelerating model was ambiguous** ("accelerates to `off_plane_speed_ms` first and needs `replane_s` to
    plane"). Section 4.3 has two time constants fitted to the card and the planing state with a hysteresis; `replane_s`
    is an input (5) only.
11. **Intents step the wanted angle, not the heading** (sail-env's actions turn from the heading). The game's driver
    already holds a wanted angle (`Driver.wanted_twa_deg`), and the brain sees it (86). "Gybe now" mirrors the wanted
    angle onto the new tack.
12. **The gear.** With `--gear=1` (the suite's phase S3), a persona sails its own gear but a `brain:` skipper gets none
    (`Skippers.gear_for()` returns null for a learned skipper), so brain and rule skipper would race on different boards,
    and the brain on a board other than the card's. Both arms of every judgement and session 4's baseline therefore run
    with `--gear=0` on the default gear, the card's gear *(default taken in the night, to confirm)*. Session 6's
    `random_suite.py --skippers` must pass it.
13. **The start line.** Plan 2.2 says 60 to 150 m; the judge's slalom lines are 40 m (T2), 84 m and 168 m. The fork draws
    40 to 170 m. The judge's courses also run straight downwind from mark 1 to mark 2, which 2.2 rules out; training 1
    draws both shapes after mark 1 so inputs 17 to 19 stay in range.
14. **The plan's "race's mean wind" is the reference wind `R`** (1.4), and all "target speeds" in the inputs are the
    planing-first polar; `v_ref` is defined per leg (3.3).
15. **The brain file's note keeps the key `actions`** (`"intent"`), which `LearnedSkipper.mode_of()` reads, instead of a
    new `action_mode`; a brain-2 with any other value is refused.
16. **Contacts and penalties at the start.** The plan's contact costs apply from the gun only (the game's judge gives no
    penalties before it). Because no intent can sail a penalty turn, the penalty is served as time.
17. **Opponents in training 1 are copies of the learning policy**; the plan's league (4.7, TQ3) starts with the fleet
    phase.
18. **Decisions are sub-stepped at 0.1 s** (sail-env: 0.25 s at `dt = 1`), closer to the game's tick-by-tick steering.
19. **"Speed over the line" in the plan's stop (9.5) is `ai_suite_measure.py --what=starts`'s `share_of_top`**: the
    speed at the crossing over the board's top speed in the 30 s after. It is judged, not rewarded.

20. **The board card's measuring, session 4** (3.4 as first written differed): "planing first" takes its course from
    0.9 x the slow polar at 100 deg (5 to 9 m/s) instead of 9 m/s, because on the lake the board never reaches 9 m/s,
    and goes back to a reach only below 3.5 m/s (not 1.5 m/s under the course speed, as `run_push.gd`), so a board that
    drops off the plane at a deep angle is measured settled there instead of swinging between reach and course; planing
    counts as started or ended after 1 s; `fall_down_s` from every fall in the block, not from the matrix; the lake on
    even waves in its own wind direction (3.4).

Nothing here changes `Game/sim/`, Max's decisions D1 to D9 or a threshold of the plan's 9.5.

---

## 16. What could not be checked

- Nothing was run: no Godot case, no fork code, no test. Every value was read from the code and the preparation's CSV
  files on 17 December 2026.
- **How close the fork's first-order board is to the game's controller** (turning, getting going, the gybe): parity test 3
  and session 5's check against the rule skipper's baseline will show it.
- **The real spread of the slalom lines' angle to the wind in the suite's lake races** (the saved courses lie along 232
  and 207 deg; the lake's wind at 11:00 to 18:00 was not read): the bias range of +-20 deg is a guess. Session 4 should
  print the angle between each slalom line and the wind at the gun from its baseline's logs.
- **Whether the lake's sea and thin air are the only lake differences** that matter (the shore's lee, the map's gusts).
- **The suite's lake shore near the start areas**: the straight-edged shore of 5.2 puts the shore inputs in range; whether
  it looks like Silvaplana to the brain is not known.
- **What `--gear=1` gives a brain board**: read from `Skippers.gear_for()` (none); not run.
- **Whether the game's undisturbed local wind** (velocity over the shadow factor) is exact on the lake's `MapWindField` as
  on the open water: read for `WindField.velocity_at()` only.
- **The sizes of sail-env's weather** (puffs up to +25 %, shifts of 4 deg) against the game's gusts (about 10 to 11 % of the
  wind): not compared.
- **The cost of the fleet start in JAX** with up to 12 boards and the 660-decision episodes: session 3 measured sail-env's
  own five-boat start at 44,000 decisions a second on this PC; ours is not measured.
