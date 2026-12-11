extends GutTest
## The strip sail (E01.S24, SailStrips; PHYSICS_SPEC.md 2.18): off by default, and with the
## switch on the same numbers as the Python reference it was worked out in
## (Documentation/reports/sail_strips/model/game_model.py, which writes game_reference_12.json:
## the tables' first rows and eight steady cases, each from rest). The reference is read from
## that file, so the two cannot drift apart unnoticed.

const REFERENCE_PATH: String = "../Documentation/reports/sail_strips/model/game_reference_12.json"
const RHO: float = 1.225


func _reference() -> Dictionary:
	var path: String = ProjectSettings.globalize_path("res://").path_join(REFERENCE_PATH)
	var text: String = FileAccess.get_file_as_string(path)
	assert_ne(text, "", "the reference file is there: " + path)
	return JSON.parse_string(text) as Dictionary


func _strip_config() -> SailConfig:
	var config: SailConfig = load("res://config/sail_default.tres").duplicate()
	config.strip_sail = true
	return config


func _constant_wind(speed_ms: float, from_bearing_deg: float) -> WindField:
	var config: WindConfig = WindConfig.new()
	config.speed_kt = speed_ms / SimMath.KNOT_MS
	config.from_bearing_deg = from_bearing_deg
	config.height_gradient_enabled = false
	config.gusts_enabled = false
	config.shifts_enabled = false
	return WindField.new(config)


func _body() -> SimRigidBody:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(92.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.97, 0.0))
	return body


## The sheet (0 to 1) that puts the boom at this angle from the centreline.
func _sheet_for(config: SailConfig, boom_deg: float) -> float:
	return (config.sheet_angle_out_deg - boom_deg) / (config.sheet_angle_out_deg - config.sheet_angle_in_deg)


## compute() repeated until the strips' flow has settled (4 s of sailing time).
func _settle(sail: SailModel, wind: WindField, sheet: float, rake: float) -> void:
	var rig: RigFrame = RigFrame.rigid_on(_body(), sail.config.mast_foot_local)
	for i: int in 720:
		sail.compute(rig, wind, sheet, rake, RHO, 0.0, 0.0, 0, 1.0 / 180.0)


func test_the_strip_sail_is_off_by_default() -> void:
	var config: SailConfig = load("res://config/sail_default.tres")
	assert_false(config.strip_sail, "the default sail is the sail without strips")
	assert_false(SailConfig.new().strip_sail)
	var sail: SailModel = SailModel.new(config)
	assert_null(sail._strips, "no strips are cut with the switch off")


func test_the_strips_and_their_tables_are_the_references() -> void:
	var reference: Dictionary = _reference()
	var strips: SailStrips = SailStrips.new()
	strips.build(_strip_config())
	assert_eq(strips.count, int(reference["strips"]))
	assert_almost_eq(strips.axis_m, float(reference["axis_length"]), 2e-4, "the strips' length")
	assert_almost_eq(strips.foot_to_tack_m, float(reference["foot_to_tack"]), 2e-4)
	var area: float = 0.0
	for i: int in strips.count:
		area += strips.chord[i] * strips.width[i]
		assert_almost_eq(strips.chord[i], float(reference["chord"][i]), 2e-4, "strip %d's chord" % i)
		assert_almost_eq(strips.downwash[i], float(reference["downwash_row0"][i]), 2e-4, "the lowest strip's downwash from strip %d" % i)
		assert_almost_eq(strips.tilt[i], float(reference["tilt_row0"][i]), 2e-4, "the lowest strip's tilt from strip %d" % i)
		assert_almost_eq(strips.spread[i], float(reference["spread_row0"][i]), 2e-4, "the lowest strip's stall weight of strip %d" % i)
	assert_almost_eq(area, 8.0, 0.01, "the strips' areas add up to the sail's")


func test_the_steady_cases_are_the_python_models() -> void:
	var reference: Dictionary = _reference()
	var strips: SailStrips = SailStrips.new()
	strips.build(_strip_config())
	for case: Dictionary in reference["cases"]:
		var label: String = "%s m/s, %s deg, rig-back %s" % [case["speed"], case["aoa_deg"], case["rig_back_deg"]]
		strips.reset()
		var aoa: float = deg_to_rad(float(case["aoa_deg"]))
		var rig_back: float = deg_to_rad(float(case["rig_back_deg"]))
		var answer: Vector3 = strips.steady(aoa, rig_back, float(case["speed"]), RHO, 400, 0.15)
		assert_almost_eq(answer.x, float(case["lift"]), 0.003 * float(case["lift"]), "lift, " + label)
		assert_almost_eq(answer.y, float(case["drag"]), 0.003 * float(case["drag"]), "drag, " + label)
		assert_almost_eq(answer.z, float(case["zr"]), 0.003, "the force's height, " + label)
		assert_almost_eq(strips.steady_yaw_arm_m, float(case["yaw_arm"]), 0.003, "the force's arm behind the mast foot, " + label)
		assert_almost_eq(rad_to_deg(strips.top_twist()), float(case["top_deg"]), 0.03, "the top's twist, " + label)


func test_the_sea_under_the_foot_gives_lift_and_takes_drag() -> void:
	# The sea's surface lets no air through, which works as a second sail mirrored under the
	# water (SailConfig.strip_over_the_sea): the open foot loses less. In unbounded air (the
	# switch off: the strip sail until 11 December 2026) the same sail at the same angle lifts
	# less and has less lift for its drag; and the closer the water lies under the board's top,
	# the more the sea gives. The bands are round the Python model's numbers (lift 0.589 against
	# 0.550, lift over drag 5.81 against 5.31: model/game_model.py, 10 m/s at 12 degrees).
	var over_sea: Vector3 = _steady_over(true, 0.15)
	var no_sea: Vector3 = _steady_over(false, 0.15)
	assert_almost_eq(over_sea.x, 0.589, 0.003, "the lift over the sea")
	assert_almost_eq(no_sea.x, 0.550, 0.003, "the lift in unbounded air")
	assert_almost_eq(over_sea.x / over_sea.y, 5.81, 0.03, "the lift over drag over the sea")
	assert_almost_eq(no_sea.x / no_sea.y, 5.31, 0.03, "the lift over drag in unbounded air")
	var close: Vector3 = _steady_over(true, 0.10)
	var far: Vector3 = _steady_over(true, 0.25)
	assert_gt(close.x / close.y, over_sea.x / over_sea.y, "water closer under the deck gives more")
	assert_gt(over_sea.x / over_sea.y, far.x / far.y)
	assert_gt(far.x / far.y, no_sea.x / no_sea.y)


## The strips' steady lift (x) and drag (y) coefficients at 10 m/s and 12 degrees, rig-back 18,
## over the sea this far under the board's top, or in unbounded air.
func _steady_over(over_sea: bool, deck_above_water_m: float) -> Vector3:
	var config: SailConfig = _strip_config()
	config.strip_over_the_sea = over_sea
	config.strip_deck_above_water_m = deck_above_water_m
	var strips: SailStrips = SailStrips.new()
	strips.build(config)
	return strips.steady(deg_to_rad(12.0), deg_to_rad(18.0), 10.0, RHO, 400, 0.15)


func test_the_foots_own_drag_can_be_taken_out() -> void:
	# SailConfig.strip_foot_drag_kept: 1 keeps the foot section's own drag as it was fitted to the
	# hanging model's open foot, 0 takes it out. It is 0.031 of the whole sail's drag coefficient,
	# and next to nothing else moves (the lift by 0.002: the little of the foot's drag that points
	# along the whole sail's lift). The numbers are the Python model's (model/game_model.py,
	# foot_drag_kept, 10 m/s at 12 degrees: drag 0.1013 / 0.0859 / 0.0705, lift 0.5887 / 0.5910).
	var kept: Vector3 = _steady_with_foot_drag(1.0)
	var half: Vector3 = _steady_with_foot_drag(0.5)
	var none: Vector3 = _steady_with_foot_drag(0.0)
	var fitted: Vector3 = _steady_over(true, 0.15)
	assert_eq(kept.x, fitted.x, "1 is the sail as fitted, to the last digit")
	assert_eq(kept.y, fitted.y)
	assert_eq(kept.z, fitted.z)
	assert_almost_eq(kept.y, 0.1013, 0.0005, "the drag as fitted")
	assert_almost_eq(half.y, 0.0859, 0.0005, "the drag with half of the foot's own")
	assert_almost_eq(none.y, 0.0705, 0.0005, "the drag without the foot's own")
	assert_almost_eq(kept.x, 0.5887, 0.003, "the lift as fitted")
	assert_almost_eq(none.x, 0.5910, 0.003, "the lift hardly moves")
	assert_almost_eq(none.z, kept.z, 0.02, "nor does the force's height")


## The strips' steady lift (x) and drag (y) coefficients and the force's height (z) at 10 m/s and
## 12 degrees, rig-back 18, over the sea, with this much of the foot section's own drag kept.
func _steady_with_foot_drag(kept: float) -> Vector3:
	var config: SailConfig = _strip_config()
	config.strip_foot_drag_kept = kept
	var strips: SailStrips = SailStrips.new()
	strips.build(config)
	return strips.steady(deg_to_rad(12.0), deg_to_rad(18.0), 10.0, RHO, 400, 0.15)


func test_compute_gives_the_tunnel_case_with_the_sail_set_as_in_the_tunnel() -> void:
	# The reference's case of 8 m/s at 12 degrees, rig-back 18: a board at rest heading North, the
	# boom on the centreline (the game rakes its mast in the board's own plane, the tunnel in the
	# sail's: with the boom on the centreline they are the same plane), the wind 12 degrees off
	# the bow to starboard.
	var reference: Dictionary = _reference()
	var case: Dictionary = reference["cases"][2]
	assert_eq(float(case["speed"]), 8.0)
	assert_eq(float(case["aoa_deg"]), 12.0)
	var config: SailConfig = _strip_config()
	config.max_rake_deg = 18.0
	config.sheet_angle_in_deg = 0.0
	var sail: SailModel = SailModel.new(config)
	_settle(sail, _constant_wind(8.0, 12.0), 1.0, 1.0)
	assert_almost_eq(rad_to_deg(sail.alpha_rad), 12.0, 1e-3)
	assert_almost_eq(sail.cl, float(case["lift"]), 0.003 * float(case["lift"]), "the lift coefficient")
	assert_almost_eq(sail.cd, float(case["drag"]), 0.003 * float(case["drag"]), "the drag coefficient")
	assert_almost_eq(rad_to_deg(sail.strip_top_twist_rad), float(case["top_deg"]), 0.03, "the top's twist")
	# The tunnel's height and yaw arm: the force's level moment about the mast foot, and its
	# moment about the vertical through it, over the level force. (compute() hands the sim one
	# force at one point; that keeps the strips' moment all but a small twisting part about the
	# force's own line, hence the wider margin than the strips' own in the test above.)
	var arm: Vector3 = sail.ce_world - sail.config.mast_foot_local
	var moment: Vector3 = arm.cross(sail.force_world)
	var level_force: float = Vector2(sail.force_world.x, sail.force_world.z).length()
	assert_almost_eq(Vector2(moment.x, moment.z).length() / level_force, float(case["zr"]), 0.01, "the force's height above the mast foot")
	assert_almost_eq(absf(moment.y) / level_force, float(case["yaw_arm"]), 0.01, "the force's arm behind the mast foot")
	assert_false(sail.is_luffing)


## Where a pull at one point of the boom would hold the sail, along the boom from the mast's line
## (m): where the line from the mast foot through the sail force's own line crosses the boom.
## (The force's line is followed to the plane of mast and boom first; the board stands level
## heading North, so the world's axes are the rig's.)
func _pull_on_the_boom_m(sail: SailModel) -> float:
	var mast: Vector3 = sail.mast_direction()
	var boom: Vector3 = sail.boom_direction_local
	var normal: Vector3 = mast.cross(boom).normalized()
	var point: Vector3 = sail.ce_local - sail.config.mast_foot_local
	var force: Vector3 = sail.force_world
	var on_plane: Vector3 = point - force * (point.dot(normal) / force.dot(normal))
	var c: float = mast.dot(boom)
	var up: float = (on_plane.dot(mast) - c * on_plane.dot(boom)) / (1.0 - c * c)
	var aft: float = (on_plane.dot(boom) - c * on_plane.dot(mast)) / (1.0 - c * c)
	return aft * sail.config.boom_height_m / up


func test_the_pull_crosses_the_boom_just_ahead_of_the_harness_lines() -> void:
	# Check B7 of the plan. A bellied section's force sits behind its quarter chord by the belly's
	# own moment over its load (SailConfig.strip_camber_moment). With that in the strips, the
	# one point of the boom where a pull holds the sail lies 0.5 to 0.7 m from the mast in
	# sailing winds: just ahead of where Max's harness lines sit (0.6 to 0.8 m, "a bit back of
	# the centre of pressure"; the game's hands: 0.70 m). With every attached strip's force at
	# its quarter chord it lay at 0.41 to 0.48 m, and the rider could not hold the sail.
	# The tunnel's stance, as in the test above; the place is measured from the mast, which
	# stands ahead of the strips' line (boom_front_aft_m()).
	var config: SailConfig = _strip_config()
	config.max_rake_deg = 18.0
	config.sheet_angle_in_deg = 0.0
	for case: Vector2 in [Vector2(12.0, 12.0), Vector2(12.0, 15.0), Vector2(20.0, 9.0)]:
		var sail: SailModel = SailModel.new(config)
		_settle(sail, _constant_wind(case.x, case.y), 1.0, 1.0)
		var from_mast: float = _pull_on_the_boom_m(sail) - sail.boom_front_aft_m()
		assert_between(from_mast, 0.45, 0.70, "%.0f m/s at %.0f deg: the pull crosses the boom %.2f m from the mast" % [case.x, case.y, from_mast])


func test_the_hands_are_measured_from_the_mast_which_bows_ahead_of_the_strips_line() -> void:
	# The strips lie on the straight line from the tack to the head. The traced mast bows ahead
	# of that line: 0.24 m at the default boom's height. The boom starts on the mast, so the
	# rider's hands (SailorConfig.hand_grip_m along the boom, from the mast) are that much
	# nearer the line the strips' force is measured from.
	var sail: SailModel = SailModel.new(_strip_config())
	assert_almost_eq(sail.boom_front_aft_m(), -0.240, 0.003, "the mast at the boom stands 0.24 m ahead of the strips' line")
	var plain: SailModel = SailModel.new(load("res://config/sail_default.tres"))
	assert_eq(plain.boom_front_aft_m(), 0.0, "the sail without strips: the boom starts on the mast's line")
	# The sim: the same hands with the switch off, 0.24 m nearer the line with it on.
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	var grip_m: float = sim.sailor_config.hand_grip_m
	sim.reset(Vector3.ZERO, 0.0)
	assert_eq(sim._hand_grip_m, grip_m, "the switch off: the hands as they were")
	sim.sail_config.strip_sail = true
	sim.reset(Vector3.ZERO, 0.0)
	assert_almost_eq(sim._hand_grip_m, grip_m - 0.240, 0.003, "the switch on: measured from the bowed mast")


func test_both_tacks_mirror() -> void:
	var config: SailConfig = _strip_config()
	var sail_a: SailModel = SailModel.new(config)
	var sail_b: SailModel = SailModel.new(config)
	var sheet: float = _sheet_for(config, 30.0)
	_settle(sail_a, _constant_wind(10.0, 45.0), sheet, 0.6)
	_settle(sail_b, _constant_wind(10.0, 315.0), sheet, 0.6)
	assert_eq(sail_a.sail_side, -1)
	assert_eq(sail_b.sail_side, 1)
	assert_gt(sail_a.drive_n, 50.0, "the sail drives")
	assert_almost_eq(sail_b.drive_n, sail_a.drive_n, 1e-6 * sail_a.drive_n)
	assert_almost_eq(sail_b.side_force_n, -sail_a.side_force_n, 1e-6 * absf(sail_a.side_force_n))
	assert_almost_eq(sail_b.force_world.y, sail_a.force_world.y, 1e-6 * absf(sail_a.side_force_n))
	assert_almost_eq(sail_b.ce_local.x, -sail_a.ce_local.x, 1e-6, "the centre of effort mirrors with the boom")
	assert_almost_eq(sail_b.ce_local.y, sail_a.ce_local.y, 1e-6)
	assert_almost_eq(sail_b.torque_body.x, sail_a.torque_body.x, 1e-6 * absf(sail_a.torque_body.x), "the same pitch moment")
	assert_almost_eq(sail_b.torque_body.z, -sail_a.torque_body.z, 1e-6 * absf(sail_a.torque_body.z), "the roll moment mirrors")


func test_no_force_without_wind_and_clear_forgets_the_flow() -> void:
	var config: SailConfig = _strip_config()
	var sail: SailModel = SailModel.new(config)
	var rig: RigFrame = RigFrame.rigid_on(_body(), config.mast_foot_local)
	sail.compute(rig, _constant_wind(0.3, 90.0), 0.5, 0.0, RHO)
	assert_eq(sail.force_world, Vector3.ZERO)
	assert_eq(sail.lift_n, 0.0)
	_settle(sail, _constant_wind(10.0, 60.0), _sheet_for(config, 45.0), 0.5)
	assert_gt(sail.strip_top_twist_rad, deg_to_rad(3.0), "the loaded sail has twisted open")
	sail.clear()
	assert_eq(sail.force_world, Vector3.ZERO)
	assert_eq(sail.strip_top_twist_rad, 0.0)
	assert_eq(sail._strips.top_twist(), 0.0, "the flow starts again from rest")
	assert_eq(sail._strips.gamma[5], 0.0)
	assert_eq(sail._strips.attached[5], 1.0)


func test_the_top_twists_open_and_the_force_comes_down_as_the_wind_rises() -> void:
	var config: SailConfig = _strip_config()
	var sheet: float = _sheet_for(config, 30.0)
	var twist_deg: Array[float] = []
	var cl: Array[float] = []
	var height: Array[float] = []
	for speed: float in [4.0, 8.0, 12.0, 16.0]:
		var sail: SailModel = SailModel.new(config)
		_settle(sail, _constant_wind(speed, 42.0), sheet, 0.7)
		twist_deg.append(rad_to_deg(sail.strip_top_twist_rad))
		cl.append(sail.cl)
		height.append(sail.ce_local.y)
	for i: int in range(1, 4):
		assert_gt(twist_deg[i], twist_deg[i - 1] + 1.0, "more wind, more twist")
		assert_lt(cl[i], cl[i - 1], "more wind, a smaller lift coefficient")
		assert_lt(height[i], height[i - 1], "more wind, the force lower on the mast")


func test_backwinded_the_sail_pushes_to_windward_with_less() -> void:
	# As the sail without strips' test: the wind from 60 degrees to starboard; the boom at 75
	# degrees takes it on the lee face (-15), the boom at 45 on the windward face (+15).
	var config: SailConfig = _strip_config()
	var backed: SailModel = SailModel.new(config)
	_settle(backed, _constant_wind(10.0, 60.0), _sheet_for(config, 75.0), 0.0)
	var normal: SailModel = SailModel.new(config)
	_settle(normal, _constant_wind(10.0, 60.0), _sheet_for(config, 45.0), 0.0)
	assert_true(backed.is_backwinded)
	assert_lt(normal.side_force_n, 0.0, "the wind from starboard pushes to port (leeward)")
	assert_gt(backed.side_force_n, 0.0, "backwinded it pushes to starboard (windward)")
	var share: float = backed.lift_n / normal.lift_n
	assert_gt(share, 0.6, "about backwind_efficiency of the lift (the lighter load twists it less)")
	assert_lt(share, 0.85)


func test_the_lift_fades_through_zero_angle_without_a_jump() -> void:
	var config: SailConfig = _strip_config()
	var sail: SailModel = SailModel.new(config)
	var rig: RigFrame = RigFrame.rigid_on(_body(), config.mast_foot_local)
	var sheet: float = _sheet_for(config, 40.0)
	var previous_side: float = 0.0
	var first: bool = true
	# The wind swings from 3 degrees on the windward face to 3 degrees on the lee face.
	for step: int in 61:
		var wind: WindField = _constant_wind(10.0, 43.0 - 0.1 * step)
		for i: int in 90:
			sail.compute(rig, wind, sheet, 0.0, RHO, 0.0, 0.0, -1, 1.0 / 180.0)
		if not first:
			assert_almost_eq(sail.side_force_n, previous_side, 12.0, "no jump at %.1f degrees" % (3.0 - 0.1 * step))
		previous_side = sail.side_force_n
		first = false
		if step == 30:
			assert_almost_eq(sail.lift_n, 0.0, 2.0, "no lift with the wind along the chord")


func test_a_wind_from_the_leech_meets_an_edge_not_a_wall() -> void:
	var config: SailConfig = _strip_config()
	# Dead astern with the boom 5 degrees off the centreline: the wind runs along the cloth from
	# the leech to the luff. Square to the same wind (boom at 85) the sail is a wall.
	var edge_on: SailModel = SailModel.new(config)
	_settle(edge_on, _constant_wind(10.0, 180.0), _sheet_for(config, 5.0), 0.0)
	var square: SailModel = SailModel.new(config)
	_settle(square, _constant_wind(10.0, 180.0), _sheet_for(config, 85.0), 0.0)
	assert_gt(square.drag_n, 400.0, "square to the wind: a plate's drag")
	assert_lt(edge_on.drag_n, 0.25 * square.drag_n, "edge-on from behind: a fraction of it")
	assert_gt(square.drive_n, 400.0, "and the square sail drives the board downwind")


func test_every_stance_gives_a_bounded_force() -> void:
	# The sail in every wind direction, boom angle, rake and wind strength the game can reach,
	# also the ones no one sails in: the force stays finite and no larger than a plate square to
	# the wind could take (with a margin), from rest and after settling.
	var config: SailConfig = _strip_config()
	var sail: SailModel = SailModel.new(config)
	var rig: RigFrame = RigFrame.rigid_on(_body(), config.mast_foot_local)
	var worst: float = 0.0
	var worst_label: String = ""
	for speed: float in [2.0, 8.0, 25.0]:
		for rake: float in [-1.0, 0.0, 1.0]:
			for sheet: float in [0.0, 0.5, 1.0]:
				for bearing: int in range(0, 360, 15):
					var wind: WindField = _constant_wind(speed, bearing)
					sail.clear()
					for i: int in 60:
						sail.compute(rig, wind, sheet, rake, RHO, 0.0, 0.0, 0, 1.0 / 180.0)
						var size: float = sail.force_world.length() / (0.5 * RHO * speed * speed * config.area_m2)
						if is_nan(size) or size > worst:
							worst = size
							worst_label = "%s m/s, rake %s, sheet %s, wind from %d, call %d" % [speed, rake, sheet, bearing, i]
						if is_nan(size):
							break
	assert_false(is_nan(worst), "a number everywhere: " + worst_label)
	assert_lt(worst, 2.5, "no force beyond a plate's: " + worst_label)


func test_the_flow_follows_a_gust_with_a_short_lag() -> void:
	var config: SailConfig = _strip_config()
	var sail: SailModel = SailModel.new(config)
	var rig: RigFrame = RigFrame.rigid_on(_body(), config.mast_foot_local)
	var sheet: float = _sheet_for(config, 30.0)
	_settle(sail, _constant_wind(8.0, 42.0), sheet, 0.7)
	var twist_before: float = sail.strip_top_twist_rad
	var gust: WindField = _constant_wind(12.0, 42.0)
	var settled: SailModel = SailModel.new(config)
	_settle(settled, gust, sheet, 0.7)
	# One call into the gust the twist has hardly moved (it lags), so the sail pulls harder than
	# it will; a second later it has settled.
	sail.compute(rig, gust, sheet, 0.7, RHO, 0.0, 0.0, 0, 1.0 / 180.0)
	assert_almost_eq(sail.strip_top_twist_rad, twist_before, deg_to_rad(0.5), "the twist lags")
	assert_gt(sail.lift_n, settled.lift_n, "so the first moment of a gust pulls harder")
	for i: int in 360:
		sail.compute(rig, gust, sheet, 0.7, RHO, 0.0, 0.0, 0, 1.0 / 180.0)
	assert_almost_eq(sail.lift_n, settled.lift_n, 0.01 * settled.lift_n, "two seconds on it has settled")
	assert_almost_eq(sail.strip_top_twist_rad, settled.strip_top_twist_rad, deg_to_rad(0.1))


func test_the_curves_the_autopilot_asks_for_come_from_the_strips() -> void:
	var reference: Dictionary = _reference()
	var config: SailConfig = _strip_config()
	var sail: SailModel = SailModel.new(config)
	var case: Dictionary = reference["cases"][2]  # 8 m/s, 12 degrees, rig-back 18
	var q: float = 0.5 * RHO * 64.0
	var cl: float = sail.lift_coefficient(deg_to_rad(12.0), q)
	assert_almost_eq(cl, float(case["lift"]), 0.03 * float(case["lift"]), "the steady lift at 8 m/s and 12 degrees")
	assert_almost_eq(sail.drag_coefficient(cl, deg_to_rad(12.0), q), float(case["drag"]), 0.05 * float(case["drag"]))
	assert_eq(sail.lift_coefficient(0.0, q), 0.0, "the luff's fade at zero angle")
	assert_almost_eq(sail.lift_coefficient(deg_to_rad(-12.0), q), config.backwind_efficiency * cl, 1e-9, "backwinded")
	assert_almost_eq(sail.twist_factor(0.0), 1.0, 1e-9)
	var previous: float = 1.0
	for q_pa: float in [20.0, 60.0, 120.0, 250.0]:
		var share: float = sail.twist_factor(q_pa)
		assert_lt(share, previous, "the lift's slope falls as the pressure rises (%.0f Pa)" % q_pa)
		assert_gt(share, 0.2)
		previous = share
	assert_gt(sail.lift_slope_per_rad(), 2.0)
	assert_lt(sail.lift_slope_per_rad(), 4.5)
	# One table per different sail: a second model of the same sail takes the same one.
	var again: SailModel = SailModel.new(config)
	assert_eq(again.lift_coefficient(deg_to_rad(12.0), q), cl)


func test_the_sail_without_strips_is_untouched_by_the_switchs_code() -> void:
	# The default sail's force with the new last argument (the time step) given or not: the same.
	var config: SailConfig = load("res://config/sail_default.tres")
	var a: SailModel = SailModel.new(config)
	var b: SailModel = SailModel.new(config)
	var rig: RigFrame = RigFrame.rigid_on(_body(), config.mast_foot_local)
	a.compute(rig, _constant_wind(10.0, 45.0), 0.6, 0.5, RHO)
	b.compute(rig, _constant_wind(10.0, 45.0), 0.6, 0.5, RHO, 0.0, 0.0, 0, 1.0 / 180.0)
	assert_eq(a.force_world, b.force_world)
	assert_eq(a.ce_world, b.ce_world)
	assert_eq(a.strip_top_twist_rad, 0.0)
