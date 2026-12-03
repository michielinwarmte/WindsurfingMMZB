extends GutTest
## The strip loads (E01.S22, FinConfig.strip_loads; Max, 3 December 2026: "the fin needs to react to the
## forces actually on it, not only by speed"): each strip of the fin meets the water on its own, at its own
## angle, pushes square to itself, and the bend follows those loads. PHYSICS_SPEC.md section 4, "Strip loads".

const RHO: float = 1025.0
## The bend follows its loads over a few steps (FinModel.STRIP_BEND_RELAX); this many settles it.
const SETTLE_STEPS: int = 60


func _fin(strips: bool, bends: bool = true, rake_deg: float = 0.0) -> FinModel:
	var config: FinConfig = (load("res://config/fin_default.tres") as FinConfig).duplicate()
	config.strip_loads = strips
	config.bends = bends
	config.strip_rake_deg = rake_deg
	return FinModel.new(config)


## A board floating at the origin (the fin's root under water), moving at v_body (identity basis).
func _body_moving(v_body: Vector3) -> SimRigidBody:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(92.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.97, 0.0))
	body.set_origin_world(Vector3.ZERO)
	body.velocity = v_body
	return body


## A board at speed with the fin slipping slip_deg to starboard (+x).
func _slipping(slip_deg: float, speed_ms: float = 10.0, rise_ms: float = 0.0) -> SimRigidBody:
	var slip: float = deg_to_rad(slip_deg)
	return _body_moving(Vector3(speed_ms * sin(slip), rise_ms, -speed_ms * cos(slip)))


## Computes the fin on the same board state until the bend has settled.
func _settle(fin: FinModel, body: SimRigidBody) -> void:
	for i: int in SETTLE_STEPS:
		fin.compute(body, FlatWater.new(), 0.0, RHO, 1.0 / 180.0)


func test_off_by_default() -> void:
	assert_false(FinConfig.new().strip_loads, "the class: the whole-fin model")
	assert_false((load("res://config/fin_default.tres") as FinConfig).strip_loads, "the default fin: the whole-fin model")


func test_the_lift_curve_copy_is_the_same_curve() -> void:
	var fin: FinModel = _fin(true)
	for tenth: int in range(-400, 401, 5):
		var slip: float = deg_to_rad(tenth / 10.0)
		assert_almost_eq(fin._strip_cl(slip), fin.lift_coefficient(slip), 1e-9, "at %.1f deg" % (tenth / 10.0))


func test_a_straight_stiff_fin_in_steady_flow_carries_the_whole_fin_lift() -> void:
	var whole: FinModel = _fin(false, false)
	var strips: FinModel = _fin(true, false)
	whole.compute(_slipping(3.0), FlatWater.new(), 0.0, RHO)
	strips.compute(_slipping(3.0), FlatWater.new(), 0.0, RHO)
	assert_almost_eq(strips.lift_n, whole.lift_n, 0.005 * whole.lift_n, "the same lift (%.1f against %.1f N)" % [strips.lift_n, whole.lift_n])
	assert_almost_eq(strips.force_world.x, whole.force_world.x, 0.01 * absf(whole.force_world.x), "the same side force")
	assert_almost_eq(strips.force_world.y, 0.0, 0.01, "a straight fin pushes nothing up")


func test_the_bent_fin_pushes_up_and_bends_most_at_the_tip() -> void:
	var fin: FinModel = _fin(true)
	_settle(fin, _slipping(3.0))
	assert_gt(fin.force_world.y, 1.0, "the bent strips push toward the deck (%.1f N)" % fin.force_world.y)
	assert_gt(fin.strip_theta[FinModel.BEND_STRIPS - 1], fin.strip_theta[0], "the slender tip turns most")
	assert_gt(fin.up_share, 0.0)
	assert_lt(fin.side_share, 1.0)


func test_both_tacks_mirror() -> void:
	var starboard: FinModel = _fin(true)
	var port: FinModel = _fin(true)
	_settle(starboard, _slipping(3.0))
	_settle(port, _slipping(-3.0))
	assert_almost_eq(port.force_world.x, -starboard.force_world.x, 0.01 * absf(starboard.force_world.x), "the side force mirrors")
	assert_almost_eq(port.force_world.y, starboard.force_world.y, 0.01 * absf(starboard.force_world.y) + 0.01, "the up-push is the same, up on both tacks")


func test_a_raked_blade_washes_out_its_tip_and_pushes_up_less() -> void:
	var straight: FinModel = _fin(true, true, 0.0)
	var raked: FinModel = _fin(true, true, 20.0)
	_settle(straight, _slipping(3.0))
	_settle(raked, _slipping(3.0))
	var tip: int = FinModel.BEND_STRIPS - 2
	assert_lt(raked.strip_lift_n[tip] / raked.strip_share[tip], straight.strip_lift_n[tip] / straight.strip_share[tip], "the raked tip carries less for its share")
	assert_lt(raked.force_world.y, straight.force_world.y, "less up-push (%.1f against %.1f N)" % [raked.force_world.y, straight.force_world.y])


func test_a_rising_tail_unloads_a_bent_fin_and_a_dropping_one_loads_it() -> void:
	# The up and down flow meets a bent strip's face (sin theta of it): the whole-fin model never saw it.
	var rising: FinModel = _fin(true)
	var dropping: FinModel = _fin(true)
	_settle(rising, _slipping(3.0, 10.0, 0.5))
	_settle(dropping, _slipping(3.0, 10.0, -0.5))
	assert_lt(rising.force_world.y, dropping.force_world.y, "rising %.1f N up, dropping %.1f N up" % [rising.force_world.y, dropping.force_world.y])


func test_a_strip_out_of_the_water_carries_nothing() -> void:
	var fin: FinModel = _fin(true, false)
	var body: SimRigidBody = _slipping(3.0)
	# The root 0.1 m above the surface: the top strips are in the air, the rest still carry.
	body.set_origin_world(Vector3(0.0, 0.16, 0.0))
	fin.compute(body, FlatWater.new(), 0.0, RHO)
	assert_eq(fin.strip_lift_n[0], 0.0, "the top strip is in the air")
	assert_gt(absf(fin.strip_lift_n[FinModel.BEND_STRIPS - 1]), 0.0, "the tip is still in the water")
