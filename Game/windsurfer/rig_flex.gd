class_name RigFlex
extends RefCounted
## How the rig gives under the sail's load, for the picture only (graphics overhaul, wave 1, tasks
## R1.1 and R1.2; Documentation/reports/graphics_overhaul/sources_rig.md has every mapping with its
## source). RigVisuals owns one, calls update() from shape_sail() and hands the results to the
## cloth's and the mast's shaders. Nothing here feeds back into the physics (CLAUDE.md, rule 2).
##
## Two things move with the load:
## - the twist (R1.1): the top of the sail opens to leeward. With the strip sail on, the picture
##   draws the strip sail's own twist (SailModel.strip_top_twist_rad). With it off (the game's
##   default), the twist the strip sail would have in the same wind and at the same angle of attack:
##   its steady answer from a table (SailTwistTable, made by Game/dev/make_sail_twist_table.gd),
##   eased with the strip sail's own lag (SailConfig.strip_twist_lag_s, 0.2 s). The shape up the sail
##   is the strip sail's: none below SailConfig.strip_twist_start of the luff (above the boom, so
##   the boom's chord and the foot never move), then straight up to the head.
## - the mast to leeward (R1.2): the wind tunnel's law (Zhang et al. 2025, Fig. 7): the masthead
##   stands about 0.11 m to leeward with no load (the rigged mast's set) and moves out 2.2 to
##   2.6 mm more per pascal of load (the apparent wind's pressure times the lift coefficient, which
##   is the lift over the area). A short, damped spring follows that, so a gust or a landing shows.
##   Up the mast it has a cantilever's shape, held at the boom (cantilever_shape()).

# --- The twist (R1.1) ---------------------------------------------------------------------
## The most head twist drawn, degrees. A guard for a sail turned square to the wind on a run (the
## strip sail's steady answer past the stall); sailing to windward and on a reach stays far below.
const TWIST_HEAD_MAX_DEG: float = 40.0

# --- The mast to leeward (R1.2) -------------------------------------------------------------
## The masthead's sideways set with almost no load, m: 109 to 112 mm off the plane of the sail's
## lower part (Zhang et al. 2025, Fig. 7, the HGO 8.0 rigged in the wind tunnel; Documentation/
## reports/sail_strips/data/zhang_fig7_masthead_deflection.csv). The battens' push on the mast.
const MAST_SET_M: float = 0.11
## How much further the masthead moves to leeward per pascal of load (pressure x lift
## coefficient), m: 2.2 to 2.6 mm (the same figure, outhaul on; RESEARCH.md, section 2), the middle
## of that. Measured up to about 40 Pa of load; a bending beam stays straight-line elastic, so the
## game's 50 to 150 Pa take the same rate (an extrapolation).
const MAST_LEE_M_PER_PA: float = 0.0024
## The most drawn to leeward at the masthead, m: a guard only (a catapult's spike of lift).
const MAST_LEE_MAX_M: float = 0.6
## The loaded mast's swing, Hz, and its damping ratio: ESTIMATES. No measurement was found (a web
## search on 18 December 2026 found none for a windsurf mast). A cantilever's first mode,
## f = 1.875^2 / (2 pi) x sqrt(EI / (m L^4)), with the mast above the boom (L = 3.8 m), a race
## mast's bending stiffness EI of about 3700 N m2 (a mid-span bend of some 0.15 m under 30 kg over
## 4.5 m, the IMCS test) and some 1.5 kg per metre of mast, sleeve and cloth gives about 2 Hz; the
## sail's air damps it strongly (0.4: a gust's step overshoots by about a quarter).
const MAST_SPRING_HZ: float = 2.0
const MAST_SPRING_DAMPING: float = 0.4
## The spring is stepped in pieces no longer than this, s, so it is stable at any tick.
const SPRING_SUBSTEP_S: float = 1.0 / 120.0

## A time step at or above this is a jump (the first tick, a reset, a board not posed for a long
## while): everything takes its shape at once, s (as drawn_rig.gd's snap).
const SNAP_FROM_S: float = 0.5

## What update() worked out, for RigVisuals and the tests.
## The top batten's twist (rad): the strip sail's own, or the table's eased by the lag.
var top_twist_rad: float = 0.0
## The twist at the head, the drawn quantity (rad): the top batten's carried on up the straight
## line to the head (head_share()).
var head_twist_rad: float = 0.0
## Whether the twist came from the strip sail (true) or from the table (false).
var from_strips: bool = false
## How far the masthead is drawn to leeward, m (positive; RigVisuals gives it the belly's side), and
## how fast it moves, m/s.
var mast_lee_m: float = MAST_SET_M
var mast_lee_rate_ms: float = 0.0


## One tick of the picture: `sail` the simulation's sail, `air_density_kg_m3` its air, `dt` the
## time since the last update by the simulation's clock (at or above SNAP_FROM_S: take the shape at
## once), `_flutter` the cloth's flutter now (0 to 1; the loose leech's, R1.3).
func update(sail: SailModel, air_density_kg_m3: float, dt: float, _flutter: float) -> void:
	var snap: bool = dt >= SNAP_FROM_S
	_update_twist(sail, air_density_kg_m3, dt, snap)
	_update_mast(sail, dt, snap)


func _update_twist(sail: SailModel, air_density_kg_m3: float, dt: float, snap: bool) -> void:
	from_strips = strips_on(sail)
	if from_strips:
		# The strip sail's twist already lags the load (SailStrips.solve()): drawn as it is.
		top_twist_rad = sail.strip_top_twist_rad
	else:
		var target: float = steady_top_twist_rad(sail.config, sail.aws_ms, sail.alpha_rad, air_density_kg_m3)
		var lag_s: float = maxf(sail.config.strip_twist_lag_s, 1e-3)
		var share: float = 1.0 if snap else 1.0 - exp(-dt / lag_s)
		top_twist_rad += (target - top_twist_rad) * share
	var head_max: float = deg_to_rad(TWIST_HEAD_MAX_DEG)
	head_twist_rad = clampf(top_twist_rad * head_share(sail.config), 0.0, head_max)


func _update_mast(sail: SailModel, dt: float, snap: bool) -> void:
	var target: float = mast_lee_target_m(sail.lift_n, sail.config.area_m2)
	if snap:
		mast_lee_m = target
		mast_lee_rate_ms = 0.0
		return
	# A damped spring toward the target: x'' = w^2 (target - x) - 2 zeta w x'.
	var omega: float = TAU * MAST_SPRING_HZ
	var steps: int = maxi(1, ceili(dt / SPRING_SUBSTEP_S))
	var h: float = dt / steps
	for i: int in steps:
		var acceleration: float = omega * omega * (target - mast_lee_m) - 2.0 * MAST_SPRING_DAMPING * omega * mast_lee_rate_ms
		mast_lee_rate_ms += acceleration * h
		mast_lee_m += mast_lee_rate_ms * h
	mast_lee_m = clampf(mast_lee_m, 0.0, MAST_LEE_MAX_M)


## Whether the sail is the strip sail (SailConfig.strip_sail), read from the sail's own state: the
## model's copy of the switch, which travels to a LAN puppet with the rest of the state
## (BoardSnapshot), where the config is the other PC's own copy. SailModel has no public getter for
## it (a wish in physics_requests_rig.md), so its field is read here, read only.
static func strips_on(sail: SailModel) -> bool:
	return sail._strip_on


## The twist at the head over the twist at the top batten: the strip sail's shape is a straight line
## from strip_twist_start of the luff to the top batten at strip_twist_top (shares of the straight
## line from the tack to the head; power 1), and the head is that line's end (share 1).
static func head_share(config: SailConfig) -> float:
	var span: float = maxf(config.strip_twist_top - config.strip_twist_start, 0.05)
	return (1.0 - config.strip_twist_start) / span


## The strip sail's steady twist of its top batten (rad) in an even wind of `aws_ms` meeting the
## sail at `alpha_rad`, from SailTwistTable. The table is the default 8.0's; another sail of the same
## traced shape twists as the 8.0 does at the pressure times its own mean chord over the 8.0's: the
## opening moment grows as pressure x area x chord and the spring's stiffness as the area
## (SailStrips.build()), so their ratio goes as pressure x chord. A backwinded sail twists the same
## way to its own leeward side (the angle's size is used).
static func steady_top_twist_rad(config: SailConfig, aws_ms: float, alpha_rad: float, air_density_kg_m3: float) -> float:
	var mean_chord_m: float = config.area_m2 / maxf(config.luff_m * config.strip_axis_share, 0.1)
	var pressure_pa: float = 0.5 * air_density_kg_m3 * aws_ms * aws_ms * mean_chord_m / SailTwistTable.MEAN_CHORD_M
	var table_speed_ms: float = sqrt(2.0 * pressure_pa / SailTwistTable.AIR_DENSITY_KG_M3)
	return deg_to_rad(table_top_twist_deg(table_speed_ms, rad_to_deg(absf(alpha_rad))))


## The table's twist (degrees) at a wind speed (m/s, the table's air) and an angle of attack
## (degrees): straight between its rows and columns, held at its ends. Below the first row it falls
## straight to none in no wind.
static func table_top_twist_deg(speed_ms: float, alpha_deg: float) -> float:
	var speeds: Array[float] = SailTwistTable.SPEEDS_MS
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var values: Array[float] = SailTwistTable.TOP_TWIST_DEG
	var row: int = _cell(speeds, speed_ms)
	var column: int = _cell(angles, alpha_deg)
	var row_share: float = clampf((speed_ms - speeds[row]) / (speeds[row + 1] - speeds[row]), 0.0, 1.0)
	var column_share: float = clampf((alpha_deg - angles[column]) / (angles[column + 1] - angles[column]), 0.0, 1.0)
	var width: int = angles.size()
	var low: float = lerpf(values[row * width + column], values[row * width + column + 1], column_share)
	var high: float = lerpf(values[(row + 1) * width + column], values[(row + 1) * width + column + 1], column_share)
	var twist_deg: float = lerpf(low, high, row_share)
	if speed_ms < speeds[0]:
		twist_deg *= maxf(speed_ms, 0.0) / speeds[0]
	return twist_deg


## The masthead's place to leeward the load asks for, m: the set plus the tunnel's rate times the
## load in pascal (the lift over the area: the pressure times the lift coefficient).
static func mast_lee_target_m(lift_n: float, area_m2: float) -> float:
	var load_pa: float = absf(lift_n) / maxf(area_m2, 0.1)
	return minf(MAST_SET_M + MAST_LEE_M_PER_PA * load_pa, MAST_LEE_MAX_M)


## The mast's sideways bend up from the boom as a share of the masthead's, at a share `s` of the
## way from the boom (0) to the masthead (1): a cantilever held at the boom (the boom and the
## sailor's hands hold the mast there) under an even load along it, y = s^2 (6 - 4 s + s^2) / 3
## (Roark, a cantilever with a uniform load). A load that falls toward the head with the chord (a
## triangle) differs from it by under 3 % of the masthead's bend at every height. The same formula
## is in mast_bend.gdshaderinc (the tube and the cloth bend together).
static func cantilever_shape(s: float) -> float:
	var x: float = clampf(s, 0.0, 1.0)
	return x * x * (6.0 - 4.0 * x + x * x) / 3.0


## The cell of a rising list a value falls in: the index of its lower end (0 to size - 2).
static func _cell(list: Array[float], value: float) -> int:
	var index: int = 0
	while index < list.size() - 2 and value > list[index + 1]:
		index += 1
	return index
