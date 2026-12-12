extends SceneTree
## The hull towed on flat still water: its trim, wet length and drag by speed, for a weight that
## rests on it at a given point. A measuring tool for the science plan's Phase 4 (the hull and the
## water, Documentation/reports/science/hull.md). It changes nothing in the game and steers nothing.
##
## A towing tank holds a model's speed and lets it find its own height and trim under its weight.
## This does the same with the game's hull alone (no sail, no fin, no rider's balance): the hull is
## held level across (no slip; --heel=<deg> rolls it), moved bow first at each speed, and its height and trim are
## searched until the water carries the load (planing lift plus buoyancy = load) and the water's
## force passes through the point where the load rests (no pitching moment about that point). The
## buoyancy and the hull models are run exactly as one substep of WindsurferSim.step runs them
## (the way Game/dev/hull_probe.gd does).
##
## The comparison it was made for: Gourlay and Martellotta 2011 (the RS:X sailboard report, CMST
## 2011-02), section 7: 110 kg of board, rig and sailor (1080 N) resting 0.6 m ahead of the tail,
## two-dimensional planing theory (Tuck 1994) plus a flat plate's friction; its Fig. 9 (trim) and
## Fig. 10 (drag) are theory, not a measurement, on a board 0.77 m wide.
##
## Run from the repo root (Git Bash):
##   tools/godot.sh --path Game --headless -s res://dev/hull_tow.gd
##   tools/godot.sh --path Game --headless -s res://dev/hull_tow.gd -- --load=1080 --at=0.6 --speeds_kt=8,10,12,14,16,18,20,22,24
##   ... -- --load=700 --at=0.5 --board.planing_buoyancy_factor=0.3      another load, another board number
## --load: the weight the water carries (N). --at: where it rests, metres ahead of the tail.
## --speeds_kt: the towing speeds (knots). --board_file / --board.<field>: another board, as hull_probe.
## --heel: the board rolled this many degrees about its own length, held there (the starboard rail down).

const KNOT_MS: float = 0.514444
## The trims searched for a balance (degrees, bow up positive): a board at rest with the weight
## forward lies bow down.
const TRIM_FROM_DEG: float = -4.0
const TRIM_TO_DEG: float = 14.0

var _options: Dictionary[String, String] = {}
var _sim: WindsurferSim
var _load_n: float = 1080.0
var _at_m: float = 0.6
var _heel_deg: float = 0.0


func _initialize() -> void:
	_options = _read_user_args()
	_load_n = _options.get("load", "1080").to_float()
	_at_m = _options.get("at", "0.6").to_float()
	_heel_deg = _options.get("heel", "0").to_float()
	var speeds_kt: PackedFloat64Array = _number_list(_options.get("speeds_kt", "4,5,6,7,8,9,10,12,14,16,18,20,22,24,26,28,30"))
	_sim = WindsurferSim.create_default()
	var board: BoardConfig = _sim.board_config.duplicate() as BoardConfig
	var changed: bool = false
	if _options.has("board_file"):
		board = (load(_options["board_file"]) as BoardConfig).duplicate() as BoardConfig
		changed = true
	for key: String in _options:
		if key.begins_with("board.") and key.substr(6) in board:
			var current: Variant = board.get(key.substr(6))
			var number: float = _options[key].to_float()
			board.set(key.substr(6), (number != 0.0) if current is bool else (int(number) if current is int else number))
			changed = true
	if changed:
		_sim = WindsurferSim.new(board, _sim.sail_config, _sim.fin_config, _sim.sailor_config,
			_sim.water_config, _sim.wind_config, _sim.sim_config, _sim.wave_set_config)
	board = _sim.board_config
	print("Hull tow: %.0f N resting %.2f m ahead of the tail; the board %.2f m long, %.2f m wide; flat still water, %s, no slip, no fin" % [
		_load_n, _at_m, board.length_m, board.width_m, "no heel" if _heel_deg == 0.0 else "heeled %.1f degrees" % _heel_deg])
	print("water %.0f kg/m3; the board's outline: %.2f m wide at the transom, %.2f at 0.3 m, %.2f at 0.6 m, %.2f at 0.9 m ahead of it" % [
		_sim.water_config.density_kg_m3, board.bottom_width_at(0.0), board.bottom_width_at(0.3), board.bottom_width_at(0.6), board.bottom_width_at(0.9)])
	# With BoardConfig.dry_transom_drag on (F26) the drag has a fifth part, the pull aft of the
	# buoyancy the planing bottom keeps; off, the table is the one it always was.
	var with_buoyancy_pull: bool = board.dry_transom_drag
	print("kt    m/s   | trim  wet L  beam  wet A  push at | lift  buoy  | drag  = friction + pressure + wave + bow%s | drag/load | Fn(L)  Fn(wet)" % (" + buoyancy's pull" if with_buoyancy_pull else ""))
	for speed_kt: float in speeds_kt:
		var speed_ms: float = speed_kt * KNOT_MS
		var trim_deg: float = _trim_for_balance(speed_ms)
		if trim_deg < TRIM_FROM_DEG:
			print("%4.1f  %5.2f | no balance found between %.0f and %.0f degrees of trim" % [speed_kt, speed_ms, TRIM_FROM_DEG, TRIM_TO_DEG])
			continue
		var height_m: float = _height_for_load(speed_ms, trim_deg)
		_place_and_compute(speed_ms, trim_deg, height_m)
		var hull: HullModel = _sim.hull
		var gravity: float = _sim.sim_config.gravity_ms2
		# Where the planing push acts, as a share of the wet length ahead of the wet part's aft end.
		var push_from_transom_m: float = 0.5 * board.length_m - hull.cop_local.z
		var push_share: float = (push_from_transom_m - hull.wetted_aft_m) / maxf(hull.wetted_length_m, 0.01)
		var bow_n: float = hull.resistance_n - hull.friction_n - hull.planing_drag_n - hull.residuary_n - hull.dry_transom_drag_n
		print("%4.1f  %5.2f | %5.2f %5.2f  %4.2f  %5.3f  %4.2f    | %4.0f  %4.0f  | %5.1f = %5.1f + %5.1f + %5.1f + %4.1f%s | %5.3f     | %4.2f   %4.2f" % [
			speed_kt, speed_ms, trim_deg, hull.wetted_length_m, hull.planing_beam_m, hull.friction_area_m2, push_share, hull.planing_lift_n, _kept_buoyancy_n(),
			hull.resistance_n, hull.friction_n, hull.planing_drag_n, hull.residuary_n, bow_n, (" + %5.1f           " % hull.dry_transom_drag_n) if with_buoyancy_pull else "",
			hull.resistance_n / _load_n, speed_ms / sqrt(gravity * board.length_m), speed_ms / sqrt(gravity * maxf(hull.wetted_length_m, 0.01))])
	print("trim: the bottom's angle to the level, bow up (deg). wet L: the wet length on the centreline (m). beam: the wet part's mean width (m). wet A: the area the friction acts on (m2). push at: where the planing push acts, as a share of the wet length ahead of its aft end (Savitsky's plate at speed: 0.75). lift, buoy: the planing lift and the buoyancy (N). drag: the hull's whole resistance (N) and its parts. Fn(L), Fn(wet): the Froude number on the board's length and on the wet length.")
	quit(0)


## Puts the hull level across at a trim with its origin at a height, moving bow first, and runs
## one step of the buoyancy and the hull models on it.
func _place_and_compute(speed_ms: float, trim_deg: float, height_m: float) -> void:
	var body: SimRigidBody = _sim.body
	# Trimmed about the level across-axis, then rolled about the board's own length (the starboard rail down).
	var trimmed: Basis = Basis(Vector3.RIGHT, deg_to_rad(trim_deg))
	body.basis = trimmed * Basis(Vector3.FORWARD, deg_to_rad(_heel_deg))
	body.set_origin_world(Vector3(0.0, height_m, 0.0))
	body.velocity = Vector3(0.0, 0.0, -speed_ms)
	body.angular_velocity = Vector3.ZERO
	body.internal_velocity = Vector3.ZERO
	body.clear_forces()
	_sim.buoyancy.apply(body, _sim.hull_water, 0.0, _sim.sim_config.gravity_ms2)
	_sim.hull.compute(body, _sim.buoyancy, _sim.hull_water, 0.0, _sim.sim_config.gravity_ms2, _load_n / _sim.sim_config.gravity_ms2)


## What the water carries at this state: the planing lift plus the buoyancy the hull keeps
## (N, upward). With BoardConfig.planing_buoyancy_factor below 1 (F21) a planing bottom keeps
## only part of the grid's buoyancy; at 1.0, the shipped value, it keeps all of it.
func _carried_n() -> float:
	return _sim.hull.planing_lift_n + _kept_buoyancy_n()


func _kept_buoyancy_n() -> float:
	return maxf(_sim.buoyancy.buoyancy_force_n - _sim.hull.buoyancy_correction_n, 0.0)


## The board origin's height at which the water carries the load, at a speed and a trim
## (the deeper the hull, the more it carries).
func _height_for_load(speed_ms: float, trim_deg: float) -> float:
	var low: float = -0.35
	var high: float = 0.35
	for i: int in 50:
		var middle: float = 0.5 * (low + high)
		_place_and_compute(speed_ms, trim_deg, middle)
		if _carried_n() > _load_n:
			low = middle
		else:
			high = middle
	return 0.5 * (low + high)


## The water's pitching moment about the point where the load rests (N m, bow up positive), with
## the hull carrying the load at this speed and trim.
func _moment_about_the_load(speed_ms: float, trim_deg: float) -> float:
	var height_m: float = _height_for_load(speed_ms, trim_deg)
	_place_and_compute(speed_ms, trim_deg, height_m)
	var body: SimRigidBody = _sim.body
	var board: BoardConfig = _sim.board_config
	var rest_point: Vector3 = body.point_world(Vector3(0.0, -0.5 * board.thickness_m, 0.5 * board.length_m - _at_m))
	# The body keeps the water's forces as one force and one moment about its centre of mass
	# (its own bookkeeping, read here as a tool may): moved to the point where the load rests.
	var force: Vector3 = body._force_sum
	var moment: Vector3 = body.torque_sum() + (body.position - rest_point).cross(force)
	# Bow up is a turn about the board's starboard axis (+x) that lifts the bow (-z).
	return moment.dot(body.starboard_axis())


## The trim at which the water's force passes through the point where the load rests: the
## lowest trim, searched upward in small steps, where the moment changes from bow up to bow
## down (a flatter board is wet further forward, so the water lifts its bow). Below
## TRIM_FROM_DEG: none found.
func _trim_for_balance(speed_ms: float) -> float:
	var step: float = 0.2
	var before_trim: float = TRIM_FROM_DEG
	var before: float = _moment_about_the_load(speed_ms, before_trim)
	var trim: float = before_trim + step
	while trim <= TRIM_TO_DEG:
		var now: float = _moment_about_the_load(speed_ms, trim)
		if before > 0.0 and now <= 0.0:
			var low: float = before_trim
			var high: float = trim
			for i: int in 30:
				var middle: float = 0.5 * (low + high)
				if _moment_about_the_load(speed_ms, middle) > 0.0:
					low = middle
				else:
					high = middle
			return 0.5 * (low + high)
		before = now
		before_trim = trim
		trim += step
	return TRIM_FROM_DEG - 1.0


func _number_list(text: String) -> PackedFloat64Array:
	var values: PackedFloat64Array = PackedFloat64Array()
	for part: String in text.split(",", false):
		values.append(part.to_float())
	return values


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
