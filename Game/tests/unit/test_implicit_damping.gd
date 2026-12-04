extends GutTest
## SimConfig.implicit_damping (the tail fix, 4 December 2026; Documentation/reports/tail_fix/FIX_PLAN.md, phase 1): a
## strong damper on a hull with next to no inertia, worked out from the rate the hull will have at the end of the
## step, so it cannot throw the hull past rest and back. On by default since 4 December 2026 (Michiel's OK); with a
## fine step it is the plain damper.

## The feet's roll reflex as the game has it, on a hull riding on its tail.
const K_NM_PER_RAD: float = 1500.0
const C_NMS_PER_RAD: float = 600.0
## Measured on 0.44 m of wet length (Game/dev/step_stability.gd): 0.35 of the hull's own and the wet part's water.
const TAIL_RIDING_ROLL_INERTIA_KGM2: float = 0.59
const GAME_STEP_S: float = 1.0 / 180.0


func test_on_by_default() -> void:
	assert_true(SimConfig.new().implicit_damping, "the class: on")
	assert_true((load("res://config/sim_default.tres") as SimConfig).implicit_damping, "the game's settings: on")


func test_with_a_fine_step_it_is_the_plain_spring_and_damper() -> void:
	var angle: float = 0.02
	var rate: float = 0.3
	var plain: float = K_NM_PER_RAD * angle + C_NMS_PER_RAD * rate
	var fine: float = WindsurferSim.implicit_spring_damper_nm(K_NM_PER_RAD, C_NMS_PER_RAD, angle, rate, 25.0, TAIL_RIDING_ROLL_INERTIA_KGM2, 1e-7)
	assert_almost_eq(fine, plain, 0.05, "a step of a ten-millionth of a second: the plain k angle + c rate")


func test_on_a_heavy_body_it_is_the_plain_spring_and_damper() -> void:
	var plain: float = K_NM_PER_RAD * 0.02 + C_NMS_PER_RAD * 0.3
	var heavy: float = WindsurferSim.implicit_spring_damper_nm(K_NM_PER_RAD, C_NMS_PER_RAD, 0.02, 0.3, 0.0, 1.0e6, GAME_STEP_S)
	assert_almost_eq(heavy, plain, 0.02 * plain, "an inertia the damper is weak for: within 2 % (the spring looks one step ahead)")


## One step of the game's arithmetic for a turn with this torque on it: the rate first, then the angle with the new rate.
func _step(state: Vector2, torque_back_nm: float, others_nm: float, inertia: float, dt: float) -> Vector2:
	var rate: float = state.y + dt * (others_nm - torque_back_nm) / inertia
	return Vector2(state.x + dt * rate, rate)


func test_the_plain_damper_throws_a_tail_riding_hull_back_and_forth() -> void:
	# Damping x step / inertia = 600 / 180 / 0.59 = 5.7: each step reverses the roll rate and makes it 4.7 times larger.
	var state: Vector2 = Vector2(0.0, 0.1)
	for i: int in 4:
		var torque: float = K_NM_PER_RAD * state.x + C_NMS_PER_RAD * state.y
		state = _step(state, torque, 0.0, TAIL_RIDING_ROLL_INERTIA_KGM2, GAME_STEP_S)
	assert_gt(absf(state.y), 5.0, "the roll rate has grown from 0.1 to more than 5 rad/s in four steps")


func test_the_implicit_damper_brings_it_to_rest_without_passing_it() -> void:
	var state: Vector2 = Vector2(0.0, 0.1)
	var swung_back: bool = false
	for i: int in 60:
		var torque: float = WindsurferSim.implicit_spring_damper_nm(K_NM_PER_RAD, C_NMS_PER_RAD, state.x, state.y, 0.0, TAIL_RIDING_ROLL_INERTIA_KGM2, GAME_STEP_S)
		state = _step(state, torque, 0.0, TAIL_RIDING_ROLL_INERTIA_KGM2, GAME_STEP_S)
		# Coming back from the small heel it reached, the hull creeps the other way (a spring through a strong damper);
		# what it must not do is swing back with anything like the rate it had.
		if state.y < -0.005:
			swung_back = true
		if i == 0:
			assert_lt(state.y, 0.1, "slower after the first step")
	assert_false(swung_back, "the roll rate never swings back by a twentieth of what it had")
	assert_lt(absf(state.y), 0.001, "at rest within a third of a second")


func test_it_holds_against_the_other_torques_of_the_step() -> void:
	# The fin's 120 N m on 0.59 kg m2 would add 1.1 rad/s in one step; the damper sees it coming and holds: the hull
	# settles at the heel where the spring carries the torque (120 / 1500 rad), without a jump of the rate.
	var state: Vector2 = Vector2(0.0, 0.0)
	var others_nm: float = 120.0
	var largest_rate: float = 0.0
	for i: int in 900:
		var torque: float = WindsurferSim.implicit_spring_damper_nm(K_NM_PER_RAD, C_NMS_PER_RAD, state.x, state.y, others_nm, TAIL_RIDING_ROLL_INERTIA_KGM2, GAME_STEP_S)
		state = _step(state, torque, others_nm, TAIL_RIDING_ROLL_INERTIA_KGM2, GAME_STEP_S)
		largest_rate = maxf(largest_rate, absf(state.y))
	assert_lt(largest_rate, 0.25, "the plain damper's first step alone would be 1.1 rad/s")
	assert_almost_eq(state.x, others_nm / K_NM_PER_RAD, 0.005, "the heel where the spring carries the torque")


func test_the_same_answer_at_the_games_step_and_at_a_fine_one() -> void:
	# The hull's roll under a steady torque, 0.5 s on: 3 substeps and 24 substeps end at the same heel.
	var ends: Array[float] = []
	for substeps: int in [3, 24]:
		var dt: float = 1.0 / (60.0 * substeps)
		var state: Vector2 = Vector2(0.0, 0.0)
		for i: int in int(0.5 / dt):
			var torque: float = WindsurferSim.implicit_spring_damper_nm(K_NM_PER_RAD, C_NMS_PER_RAD, state.x, state.y, 60.0, TAIL_RIDING_ROLL_INERTIA_KGM2, dt)
			state = _step(state, torque, 60.0, TAIL_RIDING_ROLL_INERTIA_KGM2, dt)
		ends.append(state.x)
	assert_almost_eq(ends[0], ends[1], 0.02 * absf(ends[1]), "within 2 %")


func test_the_bodys_inertia_about_an_axis() -> void:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(8.0, Basis.IDENTITY.scaled(Vector3(3.0, 4.0, 0.5)), Vector3.ZERO)
	assert_almost_eq(body.inertia_about(Vector3.BACK), 0.5, 1e-5, "about its own long axis: the roll inertia")
	assert_almost_eq(body.inertia_about(Vector3.RIGHT), 3.0, 1e-5, "about the axis across: the pitch inertia")
