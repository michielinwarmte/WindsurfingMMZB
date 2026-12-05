extends GutTest
## The rider's balance (5 December 2026, the tail fix; SailorConfig.pull_tips_the_body, PHYSICS_SPEC 17.18).
## A sailor holds the sail with the weight: the pull in the hands, as a moment about the feet, against the
## weight at its lever from the feet plus what the feet pass to the deck. A pull beyond that lifts the body
## toward the sail, and one that lasts takes the sailor over it. Until this the hips "held" as much again as the
## weight, for ever: a sail sheeted full in loaded the fin with twice what a sailor can hold, and the bent fin
## lifted the tail.

const DT: float = 1.0 / 60.0


func _sim(wind_kt: float, tips: bool = true) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.sailor_config.pull_tips_the_body = tips
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.height_gradient_enabled = false
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.reset(Vector3.ZERO, deg_to_rad(180.0))
	return sim


## An auto-sheet for the board; with_sailor false: one that does not know its sailor, and so holds the sail at
## its most drive whatever it pulls.
func _pilot(sim: WindsurferSim, with_sailor: bool = true) -> Autopilot:
	var pilot: Autopilot = Autopilot.new()
	pilot.sail = sim.sail
	pilot.sailor = sim.sailor_config if with_sailor else null
	pilot.air_density_kg_m3 = sim.air_density_kg_m3
	pilot.target_twa_deg = 100.0
	return pilot


## The most the body balances right now: the weight at its lever from the feet, and the feet's own moment.
func _balance_nm(sim: WindsurferSim) -> float:
	var t: Telemetry = sim.telemetry
	var lever_m: float = absf(t.sailor_position_body.x - t.feet_body.x)
	return sim.sailor_config.mass_kg * 9.81 * lever_m + sim.sailor_config.feet_moment_max_nm


## Sails for a while and gives the means over the last 10 s: [the hands' moment about the feet, the balance,
## the most the body was pulled in, the sheet].
func _sail(sim: WindsurferSim, pilot: Autopilot, controls: SimControls, seconds: float) -> PackedFloat64Array:
	var hands_sum: float = 0.0
	var balance_sum: float = 0.0
	var sheet_sum: float = 0.0
	var pulled_max: float = 0.0
	var count: int = 0
	var steps: int = int(seconds / DT)
	for i: int in steps:
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if i >= steps - int(10.0 / DT):
			hands_sum += absf(sim.telemetry.heeling_torque_nm)
			balance_sum += _balance_nm(sim)
			sheet_sum += controls.sheet
			pulled_max = maxf(pulled_max, sim.pulled_in_m)
			count += 1
	return PackedFloat64Array([hands_sum / count, balance_sum / count, pulled_max, sheet_sum / count])


func test_in_balance_the_body_stays_out_on_its_hike() -> void:
	var sim: WindsurferSim = _sim(18.0)
	var controls: SimControls = SimControls.new()
	var means: PackedFloat64Array = _sail(sim, _pilot(sim), controls, 30.0)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "sailing")
	assert_gt(sim.telemetry.speed_ms, 10.0, "planing on the 18 kt reach")
	assert_lt(means[2], 0.05, "the body is not pulled off its hike (m)")
	assert_lt(means[0], means[1], "the hands' pull is within what the weight and the feet balance (N m)")
	gut.p("18 kt reach: the hands' moment %.0f N m, the balance %.0f N m, pulled in at most %.3f m, %.1f m/s" % [means[0], means[1], means[2], sim.telemetry.speed_ms])


func test_however_hard_the_pilot_pushes_the_weight_counts_once() -> void:
	# The push dial's top rung asks for 1.6 times what the lean holds. A weight holds its own moment and no more.
	var sim: WindsurferSim = _sim(24.0)
	var pilot: Autopilot = _pilot(sim)
	pilot.hike_share = 1.6
	var controls: SimControls = SimControls.new()
	var means: PackedFloat64Array = _sail(sim, pilot, controls, 30.0)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "sailing at 24 kt with the dial at the top")
	assert_lt(means[0], means[1], "the hands' pull is within the balance (N m)")
	assert_lt(means[2], 0.1, "and the body stays out (m)")
	gut.p("24 kt, hike_share 1.6: the hands' moment %.0f N m, the balance %.0f N m, pulled in at most %.3f m" % [means[0], means[1], means[2]])


func test_a_sail_held_harder_than_the_weight_balances_takes_the_sailor_over() -> void:
	# A pilot that does not know its sailor holds the sail at its most drive whatever it pulls: at 24 kt that is
	# more than the body balances. The body comes up off its hike and goes over the sail.
	var sim: WindsurferSim = _sim(24.0)
	var pilot: Autopilot = _pilot(sim, false)
	var controls: SimControls = SimControls.new()
	var pulled_max: float = 0.0
	var fell_at_s: float = -1.0
	for i: int in int(40.0 / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		pulled_max = maxf(pulled_max, sim.pulled_in_m)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			fell_at_s = (i + 1) * DT
			break
	assert_gt(fell_at_s, 0.0, "the sailor goes")
	assert_eq(sim.fall_kind, "tipped over", "over the sail")
	assert_gt(pulled_max, 0.3, "pulled up off the hike first (m)")
	gut.p("24 kt, the sail held at its most drive: pulled in %.2f m, over the sail after %.1f s" % [pulled_max, fell_at_s])


func test_switched_off_the_same_sail_is_held_for_nothing() -> void:
	# The rule as it was (pull_tips_the_body false), kept to compare: the same pilot sails on, the body never
	# leaves its hike, and the hands hold more than the weight and the feet balance.
	var sim: WindsurferSim = _sim(24.0, false)
	var controls: SimControls = SimControls.new()
	var means: PackedFloat64Array = _sail(sim, _pilot(sim, false), controls, 40.0)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "still sailing")
	assert_eq(means[2], 0.0, "never pulled in")
	assert_gt(means[0], means[1], "the hands hold more than the body balances")
	gut.p("24 kt, the old rule: the hands' moment %.0f N m against a balance of %.0f N m" % [means[0], means[1]])


func test_a_body_pulled_in_comes_back_out_when_the_sail_is_let_out() -> void:
	# Pulled a hand's width or two off the hike by a sail held too hard, then the sailor's own hands again:
	# the sail is let out, the body drops back, and the board sails on.
	var sim: WindsurferSim = _sim(24.0)
	var pilot: Autopilot = _pilot(sim, false)
	var controls: SimControls = SimControls.new()
	var pulled: bool = false
	for i: int in int(40.0 / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.pulled_in_m > 0.15:
			pulled = true
			break
	assert_true(pulled, "pulled in by the sail held too hard")
	pilot.sailor = sim.sailor_config
	var pulled_at_the_end: float = 0.0
	for i: int in int(8.0 / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if i >= int(6.0 / DT):
			pulled_at_the_end = maxf(pulled_at_the_end, sim.pulled_in_m)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "the sailor stays on")
	assert_lt(pulled_at_the_end, 0.05, "and is back out on the hike (m)")


func test_the_gamepads_hands_let_the_sail_slip_at_the_balance() -> void:
	# RT held all the way in at 24 kt: the hands hold the sail as far in as the body balances, no further.
	var sim: WindsurferSim = _sim(24.0)
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	var pad: GamepadSteer = GamepadSteer.new()
	pad.from_input = false
	pad.connected = true
	controller.pad = pad
	controller.body = MouseBody.new()
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	pad.arms = 1.0
	var hands_sum: float = 0.0
	var balance_sum: float = 0.0
	var sheet_sum: float = 0.0
	var pulled_max: float = 0.0
	var count: int = 0
	var falls: int = 0
	var was_sailing: bool = true
	var steps: int = int(40.0 / DT)
	for i: int in steps:
		var sailing: bool = sim.sailor_state == WindsurferSim.SailorState.SAILING
		if was_sailing and not sailing:
			falls += 1
		was_sailing = sailing
		if sailing:
			controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if i >= steps - int(10.0 / DT):
			hands_sum += absf(sim.telemetry.heeling_torque_nm)
			balance_sum += _balance_nm(sim)
			sheet_sum += controls.sheet
			pulled_max = maxf(pulled_max, sim.pulled_in_m)
			count += 1
	assert_eq(falls, 0, "no fall with the trigger held in")
	assert_gt(sim.telemetry.speed_ms, 10.0, "planing")
	assert_lt(hands_sum / count, balance_sum / count, "the hands' pull is within the balance (N m)")
	assert_lt(sheet_sum / count, 0.97, "the sail has slipped out a little")
	assert_lt(pulled_max, 0.15, "the body stays out (m)")
	gut.p("24 kt, RT held in: the sheet %.2f, the hands' moment %.0f N m, the balance %.0f N m, pulled in at most %.3f m" % [sheet_sum / count, hands_sum / count, balance_sum / count, pulled_max])
