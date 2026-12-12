extends GutTest
## The area the water's friction acts on when the bottom is heeled
## (BoardConfig.friction_on_wet_width; PHYSICS_SPEC.md section 5, F25; the report
## Documentation/reports/science/hull.md). A heeled bottom's high rail is dry over
## 2 b tan(heel) / (pi tan(trim)) more of the length than its low rail (NACA TN 4187, Savitsky,
## Prowse and Lueders 1958, equation 2), so the wet bottom is a trapezoid. With the switch off
## the hull counts the low rail's wet length times the full width, as before. The hull is held
## still at a trim, a heel and a wet length, as test_hull_suction.gd holds it.

const G: float = 9.81
const SPEED_MS: float = 12.35  # 24 knots
const WIDTH_M: float = 0.6
const WET_LENGTH_M: float = 0.9


func _water() -> WaterConfig:
	return load("res://config/water_default.tres")


## A flat rectangular plate (no vee, no rocker, no outline): TN 4187's rolled plate.
func _plate(on_wet_width: bool) -> BoardConfig:
	var board: BoardConfig = (load("res://config/board_default.tres") as BoardConfig).duplicate()
	board.width_m = WIDTH_M
	board.tail_width_m = WIDTH_M
	board.nose_width_m = WIDTH_M
	board.deadrise_deg = 0.0
	board.nose_rocker_m = 0.0
	board.tail_rocker_m = 0.0
	board.friction_on_wet_width = on_wet_width
	return board


## The shipped board with the switch set as asked.
func _shipped(on_wet_width: bool) -> BoardConfig:
	var board: BoardConfig = (load("res://config/board_default.tres") as BoardConfig).duplicate()
	board.friction_on_wet_width = on_wet_width
	return board


## The hull on a board, held at a trim (bow up), a heel and the wet length asked for (the low
## rail's, HullModel.wetted_length_m), moving level bow first: the hull moved up or down until
## its own wet length is the one asked for, then evaluated once, as one substep does.
func _hull_held(board: BoardConfig, trim_deg: float, heel_deg: float, length_m: float = WET_LENGTH_M) -> HullModel:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(102.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.15, 0.1))
	var hull: HullModel = HullModel.new(board, _water())
	var buoyancy: BuoyancyModel = BuoyancyModel.new(board, _water())
	var low: float = -0.3
	var high: float = 0.3
	for i: int in 61:
		var height_m: float = 0.5 * (low + high)
		body.basis = Basis(Vector3.RIGHT, deg_to_rad(trim_deg)) * Basis(Vector3.BACK, deg_to_rad(heel_deg))
		body.set_origin_world(Vector3(0.0, height_m, 0.0))
		body.velocity = Vector3(0.0, 0.0, -SPEED_MS)
		body.angular_velocity = Vector3.ZERO
		body.internal_velocity = Vector3.ZERO
		body.clear_forces()
		buoyancy.apply(body, FlatWater.new(), 0.0, G)
		hull.compute(body, buoyancy, FlatWater.new(), 0.0, G, body.mass_kg, 1.0)
		if hull.wetted_length_m > length_m:
			low = height_m
		else:
			high = height_m
	assert_almost_eq(hull.wetted_length_m, length_m, 0.01, "held at %.2f m wet" % length_m)
	return hull


## TN 4187's wet area of a rolled flat plate: the mean of the two rails' wet lengths times the
## width, the high rail dry over 2 b tan(heel) / (pi tan(trim)) more than the low one (a
## triangle once the high rail is dry back to the transom). Computed here, not read from the model.
func _tn_4187_area_m2(trim_deg: float, heel_deg: float, length_m: float) -> float:
	var dry_m: float = 2.0 * WIDTH_M * tan(deg_to_rad(absf(heel_deg))) / (PI * tan(deg_to_rad(trim_deg)))
	if dry_m < length_m:
		return (length_m - 0.5 * dry_m) * WIDTH_M
	return 0.5 * length_m * length_m / dry_m * WIDTH_M


func test_off_the_area_is_the_low_rails_length_times_the_full_width() -> void:
	# The record of what the hull did before the switch: heeled or not, the same area.
	var level: HullModel = _hull_held(_plate(false), 4.0, 0.0)
	var heeled: HullModel = _hull_held(_plate(false), 4.0, 5.0)
	assert_almost_eq(level.friction_area_m2, WET_LENGTH_M * WIDTH_M, 0.005, "level: the wet length times the width")
	assert_almost_eq(heeled.friction_area_m2, WET_LENGTH_M * WIDTH_M, 0.005, "heeled 5 degrees: still the full width")


func test_on_a_level_plate_is_unchanged() -> void:
	var off: HullModel = _hull_held(_plate(false), 4.0, 0.0)
	var on: HullModel = _hull_held(_plate(true), 4.0, 0.0)
	assert_almost_eq(on.friction_area_m2, off.friction_area_m2, 0.005, "a level flat plate is wet across its whole width")
	assert_almost_eq(on.friction_n, off.friction_n, 0.01 * off.friction_n, "and its friction is the same")


func test_on_a_heeled_plate_is_wet_on_tn_4187s_trapezoid() -> void:
	# Trim 4 degrees, 0.9 m wet along the low rail, 0.6 m wide: the high rail is dry over
	# 0.24 m more at 2.5 degrees of heel, 0.48 m at 5, and 0.96 m at 10 (a triangle).
	for heel_deg: float in [2.5, 5.0, 10.0, -5.0]:
		var hull: HullModel = _hull_held(_plate(true), 4.0, heel_deg)
		var expected_m2: float = _tn_4187_area_m2(4.0, heel_deg, WET_LENGTH_M)
		assert_almost_eq(hull.friction_area_m2, expected_m2, 0.05 * expected_m2,
			"heel %.1f: the wet area is TN 4187's (%.3f m2), within 5 %%" % [heel_deg, expected_m2])


func test_the_friction_follows_the_area() -> void:
	var off: HullModel = _hull_held(_plate(false), 4.0, 5.0)
	var on: HullModel = _hull_held(_plate(true), 4.0, 5.0)
	assert_lt(on.friction_area_m2, 0.8 * off.friction_area_m2, "heeled 5 degrees the plate wets under 80 % of its full width's area")
	assert_almost_eq(on.friction_n / off.friction_n, on.friction_area_m2 / off.friction_area_m2, 0.001,
		"the friction is in step with the area (the same speed and Reynolds number)")
	assert_almost_eq(on.planing_lift_n, off.planing_lift_n, 0.001 * absf(off.planing_lift_n), "the planing lift is not touched")


func test_the_shipped_board_level_is_unchanged() -> void:
	# The shipped board has a 1 degree vee and an outline that narrows to the tail and the nose.
	# Level, only the vee's short dry front is not wet, with the switch or without it. Without
	# it that front is sized on the mean width, with it on the width where it lies (the front
	# of a planing board's wet part is wider than its tail, so its dry corners are a little
	# larger): the same area within 3 % on a short wet length (planing) and a long one (slow).
	for length_m: float in [0.75, 1.6]:
		var off: HullModel = _hull_held(_shipped(false), 3.0, 0.0, length_m)
		var on: HullModel = _hull_held(_shipped(true), 3.0, 0.0, length_m)
		assert_almost_eq(on.friction_area_m2, off.friction_area_m2, 0.03 * off.friction_area_m2,
			"level, %.2f m wet: within 3 %%" % length_m)


func test_the_shipped_board_heeled_loses_its_high_rails_dry_part() -> void:
	# Heeled 5 degrees at a trim of 3: the high rail is dry over 2 b tan(5) / (pi tan(3)) more
	# of the length, about 0.6 m of a 0.56 m wide bottom, so some 0.75 m wet along the low rail
	# is a triangle of under two thirds of the area counted without the switch.
	var off: HullModel = _hull_held(_shipped(false), 3.0, 5.0, 0.75)
	var on: HullModel = _hull_held(_shipped(true), 3.0, 5.0, 0.75)
	assert_lt(on.friction_area_m2, 0.67 * off.friction_area_m2, "heeled 5 degrees: under two thirds of the full width's area")
	assert_gt(on.friction_area_m2, 0.40 * off.friction_area_m2, "and well over a third of it")
