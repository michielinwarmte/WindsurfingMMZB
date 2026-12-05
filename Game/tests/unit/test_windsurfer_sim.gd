extends GutTest
## Behaviour of the whole simulation on flat water (plan, Phase 2). The wind is 15 kt at
## 10 m from the West (270 degrees); the sail sees about 12.6 kt. A simple autopilot
## plays the sailor where a real sailor would have to act (holding a course with the rig,
## trimming the sheet); the physics is untouched.

const DT: float = 1.0 / 60.0


func _sim(wind_kt: float = 15.0) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_default()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	return sim


func _run(sim: WindsurferSim, seconds: float, controls: SimControls, pilot: Autopilot = null) -> void:
	for i: int in int(seconds / DT):
		if pilot != null:
			pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)


## The pilot of the scenarios and the game: it knows the sail (to trim for the most drive)
## and the sailor (to sheet only to the pull the body can hold, and in at its pace).
func _pilot(twa_deg: float, sim: WindsurferSim) -> Autopilot:
	var pilot: Autopilot = Autopilot.new()
	pilot.target_twa_deg = twa_deg
	pilot.sail = sim.sail
	pilot.sailor = sim.sailor_config
	return pilot


func _eased() -> SimControls:
	var controls: SimControls = SimControls.new()
	controls.sheet = 0.0
	return controls


func test_floats_at_rest_level_and_at_archimedes_depth() -> void:
	var sim: WindsurferSim = _sim(0.0)
	sim.reset(Vector3.ZERO, 0.0)
	var controls: SimControls = SimControls.new()
	controls.sheet = 0.0
	_run(sim, 8.0, controls)
	var t: Telemetry = sim.telemetry
	assert_almost_eq(sim.buoyancy.submerged_volume_m3, sim.mass_model.total_mass_kg / 1025.0, sim.mass_model.total_mass_kg / 1025.0 * 0.02, "board, rig and sailor displaced (Archimedes)")
	assert_lt(absf(t.heel_deg), 2.0, "the sailor keeps it upright")
	assert_lt(absf(t.pitch_deg), 3.0)
	assert_lt(t.speed_ms, 0.05)


func test_legs_flex_on_a_kick_and_settle_again() -> void:
	var sim: WindsurferSim = _sim(0.0)
	sim.reset(Vector3.ZERO, 0.0)
	var controls: SimControls = SimControls.new()
	_run(sim, 8.0, controls)
	assert_lt(absf(sim.knee_bend_m), 0.002, "straight legs at rest")
	# The board is kicked upward at 0.5 m/s, as a wave would do. The hull is light: it
	# jumps into the sailor's legs, which give, and the sailor's body hardly moves.
	sim.body.velocity.y = 0.5
	var deepest_flex: float = 0.0
	var sailor_peak_ms2: float = 0.0
	for i: int in int(1.0 / DT):
		sim.step(DT, controls)
		deepest_flex = maxf(deepest_flex, absf(sim.knee_bend_m))
		sailor_peak_ms2 = maxf(sailor_peak_ms2, sim.sailor.acceleration.length())
	assert_gt(deepest_flex, 0.01, "the legs stretch or give by at least a centimetre")
	# Legs at 2 Hz pass a 0.5 m/s jolt on as about 0.5 m/s x 12.6 rad/s = 6 m/s2 at most.
	assert_lt(sailor_peak_ms2, 0.7 * 9.81, "the body feels well under a g of it")
	_run(sim, 4.0, controls)
	assert_lt(absf(sim.knee_bend_m), 0.002, "and are straight again four seconds later")
	var relative_speed: float = (sim.sailor.velocity - sim.body.point_velocity(sim.sailor.position)).length()
	assert_lt(relative_speed, 0.01, "the body is still on its legs")
	assert_lt(absf(sim.telemetry.pitch_deg), 3.0, "still level")


func test_overpowered_sailor_is_catapulted_and_the_board_stays_upright() -> void:
	var sim: WindsurferSim = _sim(24.0)
	sim.reset(Vector3.ZERO, deg_to_rad(180.0))
	var controls: SimControls = _eased()
	var pilot: Autopilot = _pilot(90.0, sim)
	_run(sim, 20.0, controls, pilot)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING)
	# Head up with the sail pulled fully in and held there: more than the default 80 kg sailor
	# holds in 24 kt. (In 18 kt the sail measured in the wind tunnel can be held sheeted in, as a
	# real 6.5 can at 75 kg; the legacy sail catapulted there. PH28.) Still 24 kt with the twist
	# following its formula past the tunnel's data (no floor; Max, 30 October 2026): the sail
	# keeps less of its pull per degree, but sheeted fully in at 60 degrees it is still more than
	# the sailor holds (ph28/real-eight: over at 20.4 s, half a second after heading up).
	pilot.target_twa_deg = 60.0
	pilot.trim_sheet = false
	var fell_at: float = -1.0
	var heel_at_fall: float = 0.0
	var max_heel_after: float = 0.0
	var heel_at_end: float = 0.0
	while sim.time_s < 40.0 and (fell_at < 0.0 or sim.time_s < fell_at + 6.0):
		controls.sheet = 1.0 if fell_at < 0.0 else 0.0
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		var heel: float = absf(sim.telemetry.heel_deg)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			if fell_at < 0.0:
				fell_at = sim.time_s
				heel_at_fall = heel
			else:
				max_heel_after = maxf(max_heel_after, heel)
		heel_at_end = heel
	gut.p("catapult: fell at %.1f s, heel at the fall %.1f, largest after %.1f, at the end %.1f deg" % [fell_at, heel_at_fall, max_heel_after, heel_at_end])
	assert_gt(fell_at, 20.0, "the sailor went over")
	# "fell off" too since 4 December 2026 (the tail fix): with the front foot holding 250 N the overpowered body is
	# pulled off its feet over the sail before the board has rolled far enough to count as a catapult.
	assert_true(sim.fall_kind == "catapult" or sim.fall_kind == "tipped over" or sim.fall_kind == "fell off", "to leeward, over the sail (%s)" % sim.fall_kind)
	# Since the fall's bar moved (6 November 2026, PHYSICS_SPEC.md 7.7: a catapult past 30 degrees of
	# felt heel held for 0.2 s, where it was 20 at once) the board heels further before the sailor goes:
	# 44 degrees here, where it was under 30. It is still a catapult and still short of the standing
	# limit; the old numbers' fall is pinned in test_stay_on_the_board.gd.
	# Since the softer legs (26 November 2026, 1.2 Hz -> 0.4 Hz, PHYSICS_SPEC.md 7.5) it is 50.8 degrees,
	# 0.8 past the standing limit: the legs' roll stiffness (k times the rail offset squared) is a ninth
	# of what it was. Still a catapult (the kind is checked above), and the roll after it is smaller
	# (66 degrees, was 82). Max moved the bar to 5 degrees past the limit; for Michiel to confirm.
	# Since 4 December 2026 (the tail fix: the fin's corrected stiffness and the rider's 250 N front foot) the rider
	# holds on a little longer (up to 58 degrees while the rider's rules were being set). The bar at 10 degrees past
	# the limit; for Michiel to confirm.
	assert_lt(heel_at_fall, sim.sailor_config.standing_fall_heel_deg + 10.0, "the sailor let go before the board was rolled far past the standing limit")
	# The kick as the sailor leaves (0.3 s after) is sensitive: 42.7 degrees with the boom held
	# at 0.6 m and level, 50 at 0.62, 57.5 at 0.70, 59.4 at 0.6 with the boom square to the
	# raked mast (the default since PH16 step 16, which loosened this from 45), 63.7 at 0.70 and
	# square, 75.5 with Max's own setup (PH16 step 17: 80 kg, the hands at 0.70, the boom at
	# 1.50 m). Rolled over is past 90, which is what this checks now; and the board comes back.
	assert_lt(max_heel_after, 90.0, "and did not roll over afterwards")
	assert_lt(heel_at_end, 10.0, "the board comes back upright (6 s after the fall)")
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "back on the board after the waterstart")
	var t: Telemetry = sim.telemetry
	assert_lt(absf(t.heel_deg), 5.0, "level")
	assert_lt(t.speed_ms, 1.0, "at rest")
	assert_between(t.twa_deg, 70.0, 110.0, "across the wind, on the same tack as before")


func test_autopilot_sheets_for_the_most_drive_when_it_knows_the_sail() -> void:
	var sim: WindsurferSim = _sim()
	var pilot: Autopilot = Autopilot.new()
	assert_almost_eq(pilot.best_alpha_deg(deg_to_rad(90.0)), 15.0, 1e-9, "a fixed angle without the sail")
	pilot.sail = sim.sail
	pilot.sailor = sim.sailor_config
	var reaching: float = pilot.best_alpha_deg(deg_to_rad(90.0))
	var pointing: float = pilot.best_alpha_deg(deg_to_rad(25.0))
	assert_between(reaching, 16.0, 22.0, "on a reach the most drive is near the stall")
	assert_between(pointing, 10.0, 22.0, "close to the wind the drag counts, so no further than the stall")
	assert_true(pointing <= reaching)
	assert_lt(pilot.best_alpha_deg(deg_to_rad(8.0)), reaching, "very close to the wind the sail is feathered")


## Runs the simulation with the player's controller reading the keys.
func _play(sim: WindsurferSim, controller: PlayerController, controls: SimControls, seconds: float) -> void:
	for i: int in int(seconds / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)


func _beginner_sim(heading_deg: float) -> Array:
	var sim: WindsurferSim = _sim(18.0)
	sim.reset(Vector3.ZERO, deg_to_rad(heading_deg))
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config)
	return [sim, controller, _eased()]


func _turned_right_deg(sim: WindsurferSim, controller: PlayerController, controls: SimControls, action: String, seconds: float) -> float:
	var before: float = sim.telemetry.heading_deg
	Input.action_press(action)
	_play(sim, controller, controls, seconds)
	Input.action_release(action)
	return wrapf(sim.telemetry.heading_deg - before, -180.0, 180.0)


func test_beginner_sails_off_by_itself_and_turns_both_ways_when_planing_on_both_tacks() -> void:
	for heading: float in [180.0, 0.0]:
		var parts: Array = _beginner_sim(heading)
		var sim: WindsurferSim = parts[0]
		var controller: PlayerController = parts[1]
		var controls: SimControls = parts[2]
		_play(sim, controller, controls, 8.0)
		assert_lt(absf(wrapf(sim.telemetry.heading_deg - heading, -180.0, 180.0)), 25.0, "the heading hold keeps it from rounding up at low speed (start %s)" % heading)
		_play(sim, controller, controls, 17.0)
		assert_gt(sim.telemetry.speed_ms, 7.0, "planing without touching a key (start %s)" % heading)
		assert_gt(_turned_right_deg(sim, controller, controls, "steer_right", 2.0), 10.0, "D turns right when planing (start %s)" % heading)
		assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "without falling")
		_play(sim, controller, controls, 2.0)
		assert_lt(_turned_right_deg(sim, controller, controls, "steer_left", 2.0), -10.0, "A turns left when planing (start %s)" % heading)
		assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "without falling")


func test_beginner_steers_and_holds_course_dead_downwind() -> void:
	# Heading East with the wind from the West: a dead run, where the rake has no side force
	# to work with and the rig tilt and the rail do the turning.
	var parts: Array = _beginner_sim(90.0)
	var sim: WindsurferSim = parts[0]
	var controller: PlayerController = parts[1]
	var controls: SimControls = parts[2]
	_play(sim, controller, controls, 25.0)
	assert_lt(absf(wrapf(sim.telemetry.heading_deg - 90.0, -180.0, 180.0)), 15.0, "held the run for 25 s")
	assert_gt(sim.telemetry.speed_ms, 3.0, "and made way")
	assert_gt(_turned_right_deg(sim, controller, controls, "steer_right", 4.0), 15.0, "D turns right on a run")
	_play(sim, controller, controls, 2.0)
	assert_lt(_turned_right_deg(sim, controller, controls, "steer_left", 4.0), -15.0, "A turns left on a run")
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "without falling")


func _press_once(action: String, sim: WindsurferSim, controller: PlayerController, controls: SimControls) -> void:
	Input.action_press(action)
	controller.update(sim.telemetry, controls, DT)
	sim.step(DT, controls)
	Input.action_release(action)


func test_beginner_tacks_with_space_from_a_beam_reach_on_both_tacks() -> void:
	for heading: float in [180.0, 0.0]:
		var parts: Array = _beginner_sim(heading)
		var sim: WindsurferSim = parts[0]
		var controller: PlayerController = parts[1]
		var controls: SimControls = parts[2]
		_play(sim, controller, controls, 25.0)
		var tack_before: float = signf(sim.telemetry.twa_deg)
		_press_once("tack", sim, controller, controls)
		var crossed_at: float = -1.0
		var away_at: float = -1.0
		var fell: bool = false
		for i: int in int(20.0 / DT):
			controller.update(sim.telemetry, controls, DT)
			sim.step(DT, controls)
			fell = fell or sim.sailor_state == WindsurferSim.SailorState.FALLEN
			var twa: float = sim.telemetry.twa_deg
			if crossed_at < 0.0 and signf(twa) == -tack_before and absf(twa) > 5.0:
				crossed_at = sim.time_s
			if crossed_at >= 0.0 and away_at < 0.0 and signf(twa) == -tack_before and absf(twa) > 60.0:
				away_at = sim.time_s
				break
		assert_gt(crossed_at, 0.0, "the bow went through the wind (start %s)" % heading)
		assert_gt(away_at, 0.0, "and the board bore away on the new tack (start %s)" % heading)
		assert_lt(away_at - 25.0, 15.0, "within 15 s (start %s)" % heading)
		assert_false(fell, "without falling (start %s): %s at %.1f s" % [heading, sim.fall_kind, sim.time_s])
		_play(sim, controller, controls, 8.0)
		assert_gt(sim.telemetry.speed_ms, 3.0, "and got going again (start %s)" % heading)


## A wind whose air at every point comes from a few degrees elsewhere than the mean wind it
## reports, as the lake's wind does near a shore (on Lake Silvaplana at 14:30 the wind off the
## camping beach comes from 206 while the lake's mean is from 222).
class OffsetWind extends WindField:
	var offset_rad: float = 0.0

	func _init(wind_config: WindConfig, offset_deg: float) -> void:
		offset_rad = deg_to_rad(offset_deg)
		super(wind_config)

	func velocity_at(point: Vector3) -> Vector3:
		return -SimMath.dir_from_bearing(current_from_bearing_rad + offset_rad) * speed_at_height(point.y)


func test_beginner_tacks_in_a_local_wind_that_differs_from_the_mean() -> void:
	# The local wind comes from 16 degrees to the left of the mean: the board on starboard
	# tack turns right through it, so the bow is through the local wind 16 degrees before it
	# is through the mean. The backed sail stops pushing once the boom, fully across (35
	# degrees on the new side), lies along the wind it meets; judged on the mean wind the rig
	# would only be flipped 41 degrees past the local wind, and the board stalled there.
	var sim: WindsurferSim = _sim(18.0)
	sim.wind = OffsetWind.new(sim.wind_config, -16.0)
	sim.reset(Vector3.ZERO, deg_to_rad(180.0))
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config)
	var controls: SimControls = _eased()
	_play(sim, controller, controls, 25.0)
	var t: Telemetry = sim.telemetry
	assert_almost_eq(t.twa_at_sail_deg, t.twa_deg - 16.0, 0.5, "the sail meets the local wind, 16 degrees closer to the bow")
	_press_once("tack", sim, controller, controls)
	var done_at: float = -1.0
	var fell: bool = false
	for i: int in int(20.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		fell = fell or sim.sailor_state == WindsurferSim.SailorState.FALLEN
		if sim.telemetry.twa_deg < -50.0:
			done_at = sim.time_s
			break
	assert_gt(done_at, 0.0, "the tack completes onto port tack (the mean TWA past 50 degrees), ended at TWA %.1f" % sim.telemetry.twa_deg)
	assert_false(fell, "without falling")


func test_beginner_tacks_by_holding_the_turn_key() -> void:
	# Starboard tack, D held: heading up through the wind and on round onto port tack.
	var parts: Array = _beginner_sim(180.0)
	var sim: WindsurferSim = parts[0]
	var controller: PlayerController = parts[1]
	var controls: SimControls = parts[2]
	_play(sim, controller, controls, 25.0)
	var crossed: bool = false
	Input.action_press("steer_right")
	for i: int in int(15.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.telemetry.twa_deg < -40.0:
			crossed = true
			break
	Input.action_release("steer_right")
	assert_true(crossed, "D held from a beam reach takes the board through the wind and onto the other tack")


func test_beginner_gets_out_of_irons() -> void:
	# At rest, head to wind (heading West, wind from the West). D turns the bow to starboard,
	# so the wind comes onto the port side and the board bears away on port tack.
	var parts: Array = _beginner_sim(270.0)
	var sim: WindsurferSim = parts[0]
	var controller: PlayerController = parts[1]
	var controls: SimControls = parts[2]
	_play(sim, controller, controls, 2.0)
	var away: bool = false
	Input.action_press("steer_right")
	for i: int in int(20.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.telemetry.twa_deg < -45.0 and sim.telemetry.speed_ms > 1.5:
			away = true
			break
	Input.action_release("steer_right")
	assert_true(away, "out of irons and sailing on port tack within 20 s")


func test_beginner_gybes_with_space_and_settles_on_the_new_course() -> void:
	var parts: Array = _beginner_sim(180.0)
	var sim: WindsurferSim = parts[0]
	var controller: PlayerController = parts[1]
	var controls: SimControls = parts[2]
	_play(sim, controller, controls, 25.0)
	# Bear away to a broad reach first, as a sailor does before a gybe.
	Input.action_press("steer_left")
	_play(sim, controller, controls, 2.0)
	Input.action_release("steer_left")
	_play(sim, controller, controls, 3.0)
	assert_gt(sim.telemetry.twa_deg, 110.0, "on a broad reach")
	_press_once("tack", sim, controller, controls)
	var done_at: float = -1.0
	var fell: bool = false
	for i: int in int(15.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		fell = fell or sim.sailor_state == WindsurferSim.SailorState.FALLEN
		if controller.manoeuvre == PlayerController.Manoeuvre.NONE and sim.telemetry.twa_deg < 0.0:
			done_at = sim.time_s
			break
	assert_gt(done_at, 0.0, "the gybe completed")
	assert_lt(done_at - 30.0, 12.0, "within 12 s")
	assert_false(fell, "without falling")
	# Settling: five seconds later the heading hardly moves any more.
	_play(sim, controller, controls, 5.0)
	var heading_a: float = sim.telemetry.heading_deg
	_play(sim, controller, controls, 2.0)
	# The turn rate averaged over the last second: at 12 m/s on the broad reach the board
	# skips on the flat water and its yaw rate swings by +-10 degrees a second from one
	# bounce to the next, so a single sample says little about whether it still turns.
	var yaw_sum: float = 0.0
	for i: int in int(1.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		yaw_sum += sim.telemetry.yaw_rate_dps * DT
	var drift: float = absf(wrapf(sim.telemetry.heading_deg - heading_a, -180.0, 180.0))
	assert_lt(drift, 10.0, "steady on the new course")
	assert_lt(absf(yaw_sum), 6.0, "no longer turning (%.1f degrees a second on average)" % yaw_sum)
	assert_gt(sim.telemetry.speed_ms, 4.0, "and still moving")


func test_beam_reach_sets_off_and_planes() -> void:
	var sim: WindsurferSim = _sim()
	sim.reset(Vector3.ZERO, deg_to_rad(180.0))  # heading South, wind from the West: starboard tack
	var controls: SimControls = _eased()
	var pilot: Autopilot = _pilot(90.0, sim)
	_run(sim, 10.0, controls, pilot)
	var t: Telemetry = sim.telemetry
	assert_gt(t.speed_ms, 2.0, "making way after 10 s")
	assert_eq(t.sail_side, -1, "boom to port on starboard tack")
	_run(sim, 35.0, controls, pilot)
	t = sim.telemetry
	assert_between(t.twa_deg, 70.0, 110.0, "holding the beam reach")
	assert_gt(t.speed_kmh, 18.0, "fast after 45 s")
	# The dynamic lift is the planing bottom's plus the fin's upward part: hooked in, the
	# sailor loads the fin (a few degrees of leeward bank, U1.6) and the tilted fin carries
	# some of the weight that the bottom carried before.
	var weight_n: float = sim.mass_model.total_mass_kg * sim.sim_config.gravity_ms2
	var dynamic_share: float = t.planing_ratio + maxf(sim.fin.force_world.y, 0.0) / weight_n
	assert_gt(dynamic_share, 0.5, "planing: the dynamic lift carries more than half the weight")
	assert_gt(sim.fin.force_world.y, 0.0, "the loaded fin lifts")
	assert_lt(absf(t.heel_deg), 25.0, "not capsized")
	assert_between(t.pitch_deg, -3.0, 10.0, "sensible trim")
	assert_lt(t.submersion_ratio, 0.5, "riding high")


func test_close_hauled_makes_progress_upwind() -> void:
	var sim: WindsurferSim = _sim()
	sim.reset(Vector3.ZERO, deg_to_rad(180.0))
	var controls: SimControls = _eased()
	var pilot: Autopilot = _pilot(45.0, sim)
	_run(sim, 45.0, controls, pilot)
	var t: Telemetry = sim.telemetry
	assert_between(t.twa_deg, 35.0, 60.0, "close-hauled")
	assert_gt(t.vmg_ms, 1.0, "gaining to windward")
	assert_gt(t.speed_ms, 3.0)


func test_head_to_wind_stops() -> void:
	var sim: WindsurferSim = _sim()
	sim.reset(Vector3.ZERO, deg_to_rad(270.0))  # bow into the wind
	sim.body.velocity = SimMath.to_world(sim.body.basis, Vector3(0.0, 0.0, -4.0))
	var controls: SimControls = SimControls.new()
	controls.sheet = 1.0
	_run(sim, 15.0, controls)
	assert_lt(sim.telemetry.speed_ms, 1.0, "no drive head to wind")


func _twa_change_with_rake(start_heading_deg: float, rake: float) -> float:
	var sim: WindsurferSim = _sim()
	sim.reset(Vector3.ZERO, deg_to_rad(start_heading_deg))
	var controls: SimControls = _eased()
	var pilot: Autopilot = _pilot(90.0, sim)
	_run(sim, 20.0, controls, pilot)  # get going on a beam reach
	pilot.hold_course = false
	controls.rig_tilt = 0.0  # the pilot leaves its helm behind; this test is about the rake alone
	controls.lean = 0.0
	var twa_before: float = sim.telemetry.twa_deg
	# On top of the rake the pilot needed to hold the course: at speed the rig leaned to
	# windward with the hiked sailor bears the board away, and the trim is rake back.
	# Only the first two seconds count: a planing board whose rig is then held still, with
	# no one steering, wobbles rail to rail (the bank carves, the carve flings the sailor,
	# the sailor re-heels the board), and where that leaves the heading later says nothing
	# about the rake. The direction the board sets off in does. Heading up is the slower of
	# the two (into a stronger apparent wind, with the fin loaded), bearing away the faster.
	controls.rake = clampf(controls.rake + rake, -1.0, 1.0)
	# Up to a fall: since the front foot's couple (PH28) the board rides on its last metre and
	# turns more readily, and at 15 kt a half rake back on top of the pilot's (full rake) heads it
	# up at 40 degrees a second and catapults the sailor within half a second. Where a board with
	# nobody on it points after that says nothing about the rake; the way it set off does.
	for i: int in int(2.0 / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.sailor_state != WindsurferSim.SailorState.SAILING:
			gut.p("fell (%s) %.2f s after the rake, the wind angle %.1f -> %.1f deg" % [sim.fall_kind, sim.time_s - 20.0, twa_before, sim.telemetry.twa_deg])
			break
	return absf(sim.telemetry.twa_deg) - absf(twa_before)


func test_rake_back_heads_up_and_rake_forward_bears_away_on_both_tacks() -> void:
	# Half rake for three seconds: a full swing at planing speed spins the board right
	# through a gybe, which makes the wind angle meaningless. Both tacks must mirror.
	var starboard_up: float = _twa_change_with_rake(180.0, 0.5)
	var starboard_away: float = _twa_change_with_rake(180.0, -0.5)
	var port_up: float = _twa_change_with_rake(0.0, 0.5)
	var port_away: float = _twa_change_with_rake(0.0, -0.5)
	gut.p("the wind angle's change in 2 s or up to a fall: starboard up %.2f, away %.2f; port up %.2f, away %.2f deg" % [starboard_up, starboard_away, port_up, port_away])
	assert_lt(starboard_up, -4.0, "starboard tack, rake back: the wind angle gets smaller (heading up)")
	assert_gt(starboard_away, 8.0, "starboard tack, rake forward: bearing away")
	assert_lt(port_up, -4.0, "port tack, rake back heads up")
	assert_gt(port_away, 8.0, "port tack, rake forward bears away")
	assert_almost_eq(port_up, starboard_up, 0.25 * absf(starboard_up) + 2.0, "the tacks mirror (heading up)")
	assert_almost_eq(port_away, starboard_away, 0.25 * absf(starboard_away) + 2.0, "the tacks mirror (bearing away)")


func test_both_tacks_are_mirror_images() -> void:
	var starboard: WindsurferSim = _sim()
	starboard.reset(Vector3.ZERO, deg_to_rad(180.0))
	_run(starboard, 30.0, _eased(), _pilot(90.0, starboard))
	var port: WindsurferSim = _sim()
	port.reset(Vector3.ZERO, deg_to_rad(0.0))
	_run(port, 30.0, _eased(), _pilot(90.0, port))
	assert_almost_eq(port.telemetry.speed_ms, starboard.telemetry.speed_ms, 0.03 * starboard.telemetry.speed_ms + 0.05, "same speed within a few %")
	assert_almost_eq(port.telemetry.heel_deg, -starboard.telemetry.heel_deg, 2.0)
	assert_eq(port.telemetry.sail_side, 1)
	assert_eq(starboard.telemetry.sail_side, -1)


func test_identical_runs_are_identical() -> void:
	var a: WindsurferSim = _sim()
	a.reset(Vector3.ZERO, deg_to_rad(180.0))
	var b: WindsurferSim = _sim()
	b.reset(Vector3.ZERO, deg_to_rad(180.0))
	_run(a, 5.0, _eased(), _pilot(90.0, a))
	_run(b, 5.0, _eased(), _pilot(90.0, b))
	assert_eq(a.body.position, b.body.position)
	assert_eq(a.body.basis, b.body.basis)


