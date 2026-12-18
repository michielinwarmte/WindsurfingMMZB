class_name RigFlex
extends RefCounted
## How the rig gives under the sail's load, for the picture only (graphics overhaul, wave 1, task
## R1.1; Documentation/reports/graphics_overhaul/sources_rig.md has every mapping with its
## source). RigVisuals owns one, calls update() from shape_sail() and hands the results to the
## cloth's and the mast's shaders. Nothing here feeds back into the physics (CLAUDE.md, rule 2).
##
## What moves with the load:
## - the twist (R1.1): the top of the sail opens to leeward. With the strip sail on, the picture
##   draws the strip sail's own twist (SailModel.strip_top_twist_rad). With it off (the game's
##   default), the twist the strip sail would have in the same wind and at the same angle of attack:
##   its steady answer from a table (SailTwistTable, made by Game/dev/make_sail_twist_table.gd),
##   eased with the strip sail's own lag (SailConfig.strip_twist_lag_s, 0.2 s). The shape up the sail
##   is the strip sail's: none below SailConfig.strip_twist_start of the luff (above the boom, so
##   the boom's chord and the foot never move), then straight up to the head.

# --- The twist (R1.1) ---------------------------------------------------------------------
## The most head twist drawn, degrees. A guard for a sail turned square to the wind on a run (the
## strip sail's steady answer past the stall); sailing to windward and on a reach stays far below.
const TWIST_HEAD_MAX_DEG: float = 40.0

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


## One tick of the picture: `sail` the simulation's sail, `air_density_kg_m3` its air, `dt` the
## time since the last update by the simulation's clock (at or above SNAP_FROM_S: take the shape at
## once), `_flutter` the cloth's flutter now (0 to 1; the loose leech's, R1.3).
func update(sail: SailModel, air_density_kg_m3: float, dt: float, _flutter: float) -> void:
	var snap: bool = dt >= SNAP_FROM_S
	_update_twist(sail, air_density_kg_m3, dt, snap)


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


## The cell of a rising list a value falls in: the index of its lower end (0 to size - 2).
static func _cell(list: Array[float], value: float) -> int:
	var index: int = 0
	while index < list.size() - 2 and value > list[index + 1]:
		index += 1
	return index
