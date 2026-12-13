extends GutTest
## The pull aft of the buoyancy a planing bottom keeps (BoardConfig.dry_transom_drag;
## PHYSICS_SPEC.md section 5, F26; the report Documentation/reports/science/hull.md section 15).
## Behind a transom and rails that run dry the water's static pressure reaches the hull only
## through the bottom, square to it, so the buoyancy the bottom keeps pulls back by the tangent
## of the bottom's slope against the water: Savitsky's (1964) pressure drag, the whole load times
## the tangent of the trim. With the switch off the buoyancy pushes straight up, as before. The
## hull is held still at a trim and a wet length, as test_hull_friction_area.gd holds it.

const G: float = 9.81
const MASS_KG: float = 102.0
const SPEED_MS: float = 12.35  # 24 knots: length Froude number 2.6, the transom fully dry
const WIDTH_M: float = 0.6
const WET_LENGTH_M: float = 0.9

var _body: SimRigidBody = null
var _buoyancy: BuoyancyModel = null


func _water() -> WaterConfig:
	return load("res://config/water_default.tres")


## A flat rectangular plate (no vee, no rocker, no outline): the plate of Savitsky's tank work.
func _plate(dry_transom: bool, buoyancy_factor: float = 1.0) -> BoardConfig:
	var board: BoardConfig = (load("res://config/board_default.tres") as BoardConfig).duplicate()
	board.width_m = WIDTH_M
	board.tail_width_m = WIDTH_M
	board.nose_width_m = WIDTH_M
	board.deadrise_deg = 0.0
	board.nose_rocker_m = 0.0
	board.tail_rocker_m = 0.0
	board.dry_transom_drag = dry_transom
	board.planing_buoyancy_factor = buoyancy_factor
	return board


## The shipped board with the switch set as asked.
func _shipped(dry_transom: bool) -> BoardConfig:
	var board: BoardConfig = (load("res://config/board_default.tres") as BoardConfig).duplicate()
	board.dry_transom_drag = dry_transom
	return board


## The hull on a board at a trim (bow up) and a height, moving level bow first, evaluated once,
## as one substep does. The body and the buoyancy are kept in _body and _buoyancy.
func _hull_at(board: BoardConfig, trim_deg: float, height_m: float, speed_ms: float) -> HullModel:
	_body = SimRigidBody.new()
	_body.set_mass_properties(MASS_KG, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.15, 0.1))
	var hull: HullModel = HullModel.new(board, _water())
	_buoyancy = BuoyancyModel.new(board, _water())
	_body.basis = Basis(Vector3.RIGHT, deg_to_rad(trim_deg))
	_body.set_origin_world(Vector3(0.0, height_m, 0.0))
	_body.velocity = Vector3(0.0, 0.0, -speed_ms)
	_body.angular_velocity = Vector3.ZERO
	_body.internal_velocity = Vector3.ZERO
	_body.clear_forces()
	_buoyancy.apply(_body, FlatWater.new(), 0.0, G)
	hull.compute(_body, _buoyancy, FlatWater.new(), 0.0, G, _body.mass_kg, 1.0)
	return hull


## The height at which the hull, held at this trim, is wet over the length asked for.
func _height_for(board: BoardConfig, trim_deg: float, speed_ms: float, length_m: float = WET_LENGTH_M) -> float:
	var low: float = -0.3
	var high: float = 0.3
	for i: int in 61:
		var height_m: float = 0.5 * (low + high)
		var hull: HullModel = _hull_at(board, trim_deg, height_m, speed_ms)
		if hull.wetted_length_m > length_m:
			low = height_m
		else:
			high = height_m
	return 0.5 * (low + high)


## The hull held at a trim and the wet length asked for.
func _hull_held(board: BoardConfig, trim_deg: float, speed_ms: float = SPEED_MS, length_m: float = WET_LENGTH_M) -> HullModel:
	var hull: HullModel = _hull_at(board, trim_deg, _height_for(board, trim_deg, speed_ms, length_m), speed_ms)
	assert_almost_eq(hull.wetted_length_m, length_m, 0.01, "held at %.2f m wet" % length_m)
	return hull


func test_off_there_is_no_pull_and_the_resistance_is_the_four_parts() -> void:
	# The record of what the hull did before the switch.
	var hull: HullModel = _hull_held(_plate(false), 5.0)
	assert_eq(hull.dry_transom_drag_n, 0.0, "off: no pull aft from the buoyancy")
	assert_almost_eq(hull.resistance_n, hull.friction_n + hull.residuary_n + hull.planing_drag_n + hull.bow_drag_n, 1e-6,
		"off: the resistance is friction, waves, planing and bow, as before")


func test_on_a_flat_plate_the_pull_is_the_buoyancy_times_the_tangent_of_the_trim() -> void:
	# Savitsky (1964): the pressure drag is the load times the tangent of the trim. The plate's
	# buoyancy at full planing speed is all kept (factor 1.0), so the pull is that buoyancy
	# times tan(trim). The buoyancy grid's samples make the depth-weighted slope a few percent
	# off the exact tangent, hence 5 %.
	for trim_deg: float in [3.0, 5.0, 8.0]:
		var hull: HullModel = _hull_held(_plate(true), trim_deg)
		var expected_n: float = _buoyancy.buoyancy_force_n * tan(deg_to_rad(trim_deg))
		assert_gt(_buoyancy.buoyancy_force_n, 20.0, "trim %.0f: the plate floats on some buoyancy" % trim_deg)
		assert_almost_eq(hull.dry_transom_drag_n, expected_n, 0.05 * expected_n,
			"trim %.0f: the pull is the buoyancy times tan(trim) (%.1f N), within 5 %%" % [trim_deg, expected_n])


func test_on_the_pull_is_in_the_resistance_and_acts_level_and_aft() -> void:
	var board_off: BoardConfig = _plate(false)
	var height_m: float = _height_for(board_off, 5.0, SPEED_MS)
	var off: HullModel = _hull_at(board_off, 5.0, height_m, SPEED_MS)
	var push_off: Vector3 = _body.linear_acceleration() * MASS_KG
	var on: HullModel = _hull_at(_plate(true), 5.0, height_m, SPEED_MS)
	var push_on: Vector3 = _body.linear_acceleration() * MASS_KG
	assert_gt(on.dry_transom_drag_n, 1.0, "on: there is a pull")
	assert_almost_eq(on.resistance_n - off.resistance_n, on.dry_transom_drag_n, 1e-6, "the resistance grows by the pull")
	# The body moves towards -Z, so aft is +Z. Nothing else on the body changes.
	var change: Vector3 = push_on - push_off
	assert_almost_eq(change.z, on.dry_transom_drag_n, 1e-3, "the force on the body changes by the pull, aft")
	assert_almost_eq(change.y, 0.0, 1e-3, "and not up or down")
	assert_almost_eq(change.x, 0.0, 1e-3, "and not sideways")


func test_on_there_is_no_pull_below_the_speed_at_which_the_transom_runs_dry() -> void:
	# Length Froude number 0.4 on a 2.28 m board is 1.89 m/s: below it the tail's end is wet and
	# Archimedes' force is the whole story. At rest too.
	var board: BoardConfig = _plate(true)
	var height_m: float = _height_for(board, 5.0, SPEED_MS)
	assert_eq(_hull_at(board, 5.0, height_m, 0.0).dry_transom_drag_n, 0.0, "at rest: no pull")
	assert_eq(_hull_at(board, 5.0, height_m, 1.5).dry_transom_drag_n, 0.0, "at 1.5 m/s (Froude 0.32): no pull")
	var half_way: float = _hull_at(board, 5.0, height_m, 3.3).dry_transom_drag_n
	var full: float = _hull_at(board, 5.0, height_m, SPEED_MS).dry_transom_drag_n
	assert_gt(half_way, 0.0, "at 3.3 m/s (Froude 0.70): part of the pull")
	assert_lt(half_way, 0.75 * full, "but clearly less than with the transom fully dry")


func test_on_there_is_no_pull_when_the_tail_is_clear_of_the_water() -> void:
	# Bow down by 3 degrees and low enough to wet the front: the aft end of the wet part has no
	# depth to speak of (the wet part's end is found to a few millimetres), and the slope of the
	# wet bottom against the water is not one that pulls back. Bow up by the same 3 degrees the
	# same buoyancy would pull by its tangent, a twentieth.
	var hull: HullModel = _hull_at(_plate(true), -3.0, 0.0, SPEED_MS)
	print("bow down 3 degrees: buoyancy %.1f N, pull %.3f N" % [_buoyancy.buoyancy_force_n, hull.dry_transom_drag_n])
	assert_gt(_buoyancy.buoyancy_force_n, 20.0, "the bow is in the water")
	assert_lt(hull.dry_transom_drag_n, 0.001 * _buoyancy.buoyancy_force_n, "bow down, tail clear: no pull to speak of")


func test_on_the_pull_goes_with_the_buoyancy_the_planing_bottom_keeps() -> void:
	# With F21's planing_buoyancy_factor at 0.5 the planing bottom keeps half its buoyancy, so
	# at the same trim and height the pull is half.
	var height_m: float = _height_for(_plate(true), 5.0, SPEED_MS)
	var all_kept: float = _hull_at(_plate(true, 1.0), 5.0, height_m, SPEED_MS).dry_transom_drag_n
	var half_kept: float = _hull_at(_plate(true, 0.5), 5.0, height_m, SPEED_MS).dry_transom_drag_n
	assert_almost_eq(half_kept, 0.5 * all_kept, 0.01 * all_kept, "half the buoyancy kept: half the pull")


func test_on_the_shipped_board_the_pull_stays_within_its_cap() -> void:
	# The shipped board has rocker, a vee and an outline. Whatever the pose, the pull is never
	# negative and never more than the buoyancy times the cap on the slope.
	for trim_deg: float in [-2.0, 0.0, 2.0, 4.0, 8.0, 20.0, 40.0]:
		for height_m: float in [-0.10, -0.03, 0.0, 0.03]:
			var hull: HullModel = _hull_at(_shipped(true), trim_deg, height_m, 6.0)
			assert_gte(hull.dry_transom_drag_n, 0.0, "trim %.0f, height %.2f: never a push forward" % [trim_deg, height_m])
			assert_lte(hull.dry_transom_drag_n, HullModel.DRY_TRANSOM_SLOPE_MAX * _buoyancy.buoyancy_force_n + 1e-6,
				"trim %.0f, height %.2f: within the cap" % [trim_deg, height_m])


func test_the_shipped_board_has_it_on_and_off_is_the_old_model() -> void:
	# On since 13 December 2026 (Max: H6). The shipped board and the script's default carry it on.
	var board: BoardConfig = load("res://config/board_default.tres")
	assert_true(board.dry_transom_drag, "the shipped board has the switch on")
	assert_true(BoardConfig.new().dry_transom_drag, "and so has the script's default")
	var on: HullModel = _hull_at(_shipped(true), 4.0, -0.03, 6.0)
	assert_gt(on.dry_transom_drag_n, 0.0, "on: the sunk tail at 6 m/s pulls back")
	# Off is still the model as it was before F26: no pull, the resistance the four old parts.
	var off: HullModel = _hull_at(_shipped(false), 4.0, -0.03, 6.0)
	assert_eq(off.dry_transom_drag_n, 0.0, "off: no pull")
	assert_eq(off.resistance_n, off.friction_n + off.residuary_n + off.planing_drag_n + off.bow_drag_n, "off: the four old parts")
