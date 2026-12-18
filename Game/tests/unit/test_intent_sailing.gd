extends GutTest
## The intent driver and the slalom skipper on real boards (the physics, the beginner controller, the race):
## "gybe now" asked on a 90 degree reach ends in a gybe, never a tack, every time (the plan's stop for
## session 6); a hand-made brain (a tiny network in the brain-2 layout, through the strict door) sails a
## start in a race without an error and its numbers stay finite; the hold-back reaches the hands; and a
## start brain hands its board to the rule skipper at +30 s.

const DT: float = 1.0 / 60.0
const DECISION_TICKS: int = 30


## A board on open water in a steady wind from 270 degrees, a beginner controller with an AI's hands on it.
func _board(wind_kt: float, heading_deg: float) -> Array:
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	var controller: PlayerController = PlayerController.new()
	var hands: AiHands = AiHands.new()
	controller.hands = hands
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	sim.reset(Vector3.ZERO, deg_to_rad(heading_deg))
	return [sim, controller, hands, controls]


func _gybe_on_a_reach(wind_kt: float, starboard: bool) -> Dictionary:
	var run: Array = _board(wind_kt, 180.0 if starboard else 0.0)
	var sim: WindsurferSim = run[0]
	var controller: PlayerController = run[1]
	var hands: AiHands = run[2]
	var controls: SimControls = run[3]
	var driver: LearnedSkipper.Driver = LearnedSkipper.Driver.new(hands, LearnedSkipper.ActionMode.INTENT)
	var side_before: float = 1.0 if starboard else -1.0
	var result: Dictionary = {"gybes": 0, "tacks": 0, "flipped": false, "pending_end": true, "falls": 0, "wanted_end": 0.0}
	var last_manoeuvre: PlayerController.Manoeuvre = PlayerController.Manoeuvre.NONE
	var asked: bool = false
	var was_fallen: bool = false
	for tick: int in 34 * 60:
		var t: Telemetry = sim.telemetry
		var in_manoeuvre: bool = controller.manoeuvre != PlayerController.Manoeuvre.NONE
		if tick % DECISION_TICKS == 0 and t.sailor_state == WindsurferSim.SailorState.SAILING:
			# 14 s of sailing the reach first (hold), then one "gybe now", then hold again.
			var intent: int = TacticsObservation.Intent.GYBE_NOW if (tick >= 14 * 60 and not asked) else TacticsObservation.Intent.HOLD
			if intent == TacticsObservation.Intent.GYBE_NOW:
				asked = true
				assert_true(driver.may_gybe(t, in_manoeuvre), "the gybe may be asked for")
				assert_true(absf(t.twa_deg) > 70.0 and absf(t.twa_deg) < 110.0, "on a reach: %.0f degrees" % t.twa_deg)
			driver.decide_intent(intent, t, in_manoeuvre)
		if t.sailor_state == WindsurferSim.SailorState.SAILING:
			driver.steer(t, in_manoeuvre, DT)
			controller.update(t, controls, DT)
		var fallen: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN
		sim.step(DT, controls)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN and not fallen:
			result["falls"] += 1
		if was_fallen and sim.sailor_state == WindsurferSim.SailorState.SAILING:
			# Up again after a fall: the controller starts afresh, as the game's board does.
			controller.reset_controls(controls)
			hands.tack = false
		was_fallen = sim.sailor_state == WindsurferSim.SailorState.FALLEN
		var now: PlayerController.Manoeuvre = controller.manoeuvre
		if now != last_manoeuvre and last_manoeuvre == PlayerController.Manoeuvre.NONE:
			if now == PlayerController.Manoeuvre.TACK_HEADING_UP or now == PlayerController.Manoeuvre.TACK_BEARING_AWAY:
				result["tacks"] += 1
			else:
				result["gybes"] += 1
		last_manoeuvre = now
	result["flipped"] = signf(sim.telemetry.twa_deg) == -side_before
	result["pending_end"] = driver.gybe_pending
	result["wanted_end"] = driver.wanted_off_deg
	result["asked"] = asked
	return result


func test_gybe_now_on_a_90_degree_reach_ends_in_a_gybe_every_time() -> void:
	for case: Array in [[18.0, true], [18.0, false], [14.0, true], [24.0, false]]:
		var result: Dictionary = _gybe_on_a_reach(case[0], case[1])
		var label: String = "%.0f kt, %s tack" % [case[0], "starboard" if case[1] else "port"]
		assert_true(result["asked"], "%s: the gybe was asked for" % label)
		assert_eq(result["gybes"], 1, "%s: one gybe" % label)
		assert_eq(result["tacks"], 0, "%s: never a tack" % label)
		assert_false(result["pending_end"], "%s: nothing left pending" % label)
		assert_true(result["flipped"], "%s: on the other tack at the end" % label)
		assert_almost_eq(float(result["wanted_end"]), 90.0, 15.0, "%s: back to a reach: %.0f" % [label, float(result["wanted_end"])])
		gut.p("%s: gybes %d, tacks %d, falls %d" % [label, result["gybes"], result["tacks"], result["falls"]])


# ---------------------------------------------------------------- a brain in a race

## A race of the old T1 course with one board dropped behind its line, the skipper set up on it, the brain given.
func _skipper_in_a_race(brain: NeuralNet, prestart_s: float = 5.0) -> Array:
	var options: RaceEnv.Options = RaceEnv.Options.new()
	options.prestart_s = prestart_s
	var env: RaceEnv = RaceEnv.new(RaceCourses.t1_loop(270.0, Vector2.ZERO), 1, 15.0, options)
	env.reset(5)
	var board: RaceEnv.Board = env.board(0)
	var skipper: LearnedSkipper = LearnedSkipper.new()
	skipper.brain_name = "hand_made"
	skipper.setup(board.sim, board.controller, board.hands, env.race, 0)
	skipper.brain = brain
	return [env, board, skipper]


func _step(run: Array, ticks: int) -> void:
	var env: RaceEnv = run[0]
	var board: RaceEnv.Board = run[1]
	var skipper: LearnedSkipper = run[2]
	for k: int in ticks:
		skipper.update(board.sim.telemetry, DT)
		env.tick()


func test_a_hand_made_brain_sails_a_start_without_an_error_and_decides_twice_a_second() -> void:
	var run: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.HOLD))
	var env: RaceEnv = run[0]
	var board: RaceEnv.Board = run[1]
	var skipper: LearnedSkipper = run[2]
	assert_eq(skipper.decision_ticks, 30, "the note says 30 ticks: 0.5 s")
	assert_eq(skipper.manoeuvre_gap_s, 6.0)
	assert_eq(LearnedSkipper.mode_of(skipper.brain), LearnedSkipper.ActionMode.INTENT)
	assert_true(env.race.clock_s() < 0.0, "a countdown")
	var worst_speed: float = 0.0
	for second: int in 20:
		for k: int in 60:
			skipper.update(board.sim.telemetry, DT)
			env.tick()
			worst_speed = maxf(worst_speed, board.sim.telemetry.speed_ms)
		assert_eq(skipper.last_observation.size(), 89)
		for i: int in 89:
			assert_false(is_nan(skipper.last_observation[i]) or is_inf(skipper.last_observation[i]), "%s is finite" % TacticsObservation.names()[i])
		assert_eq(skipper.last_intent, TacticsObservation.Intent.HOLD)
	assert_eq(skipper.note, "intent hold")
	assert_true(worst_speed > 1.0, "the board sails (%.1f m/s)" % worst_speed)
	# The wanted angle was taken from the board at the first decision and the board steers for it.
	assert_true(skipper.driver().wanted_off_deg >= 40.0 and skipper.driver().wanted_off_deg <= 165.0)
	assert_eq(skipper.driver().mode, LearnedSkipper.ActionMode.INTENT)
	assert_true(skipper.last_situation.has("card"), "the record is kept for the parity test")


func test_hold_back_and_full_power_reach_the_hands_through_the_brain() -> void:
	var run: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.HOLD_BACK))
	var board: RaceEnv.Board = run[1]
	var skipper: LearnedSkipper = run[2]
	_step(run, 70)
	assert_eq(board.hands.hold_speed_ms, 3.0, "held back to 3 m/s")
	assert_true(skipper.driver().holding)
	# The observation sees it from the next decision on.
	var holding: float = skipper.last_observation[TacticsObservation.names().find("holding")]
	assert_eq(holding, 1.0)
	# A brain whose note asks for another hold speed.
	var slow_run: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.HOLD_BACK, {"hold_speed_ms": 2.5}))
	_step(slow_run, 40)
	assert_eq((slow_run[1] as RaceEnv.Board).hands.hold_speed_ms, 2.5)
	var power: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.FULL_POWER))
	_step(power, 40)
	assert_eq((power[1] as RaceEnv.Board).hands.hold_speed_ms, 0.0)


func test_a_brain_that_always_bears_away_ends_at_the_limit_and_sails_on() -> void:
	var run: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.BEAR_AWAY_15))
	var skipper: LearnedSkipper = run[2]
	_step(run, 10 * 60)
	assert_eq(skipper.driver().wanted_off_deg, 165.0, "stopped at 165 degrees")
	assert_false(skipper.driver().gybe_pending)


func test_a_gybe_now_brain_in_a_race_gybes_when_it_may_and_not_before() -> void:
	var run: Array = _skipper_in_a_race(TacticsTestBrains.brain(TacticsObservation.Intent.GYBE_NOW), 5.0)
	var env: RaceEnv = run[0]
	var board: RaceEnv.Board = run[1]
	var skipper: LearnedSkipper = run[2]
	var gybes: int = 0
	var tacks: int = 0
	var last: PlayerController.Manoeuvre = PlayerController.Manoeuvre.NONE
	for k: int in 60 * 32:
		skipper.update(board.sim.telemetry, DT)
		env.tick()
		var now: PlayerController.Manoeuvre = board.controller.manoeuvre
		if now != last and last == PlayerController.Manoeuvre.NONE:
			if now == PlayerController.Manoeuvre.TACK_HEADING_UP or now == PlayerController.Manoeuvre.TACK_BEARING_AWAY:
				tacks += 1
			else:
				gybes += 1
		last = now
	assert_eq(tacks, 0, "a brain that says gybe now all the time never tacks")
	assert_true(gybes >= 1, "and gybes (%d)" % gybes)
	# Gybes are at least the gap apart: 32 s allow at most 5 (6 s gap plus the gybe itself).
	assert_true(gybes <= 5, "no more than the guards allow (%d)" % gybes)


# ---------------------------------------------------------------- the hand-over of a start brain

func test_a_start_brain_hands_its_board_to_the_rule_skipper_at_30_seconds() -> void:
	var brain: NeuralNet = TacticsTestBrains.brain(TacticsObservation.Intent.HOLD_BACK, {"part": "start", "after_start": "rule:allrounder"})
	assert_not_null(brain)
	var run: Array = _skipper_in_a_race(brain, 5.0)
	var env: RaceEnv = run[0]
	var board: RaceEnv.Board = run[1]
	var skipper: LearnedSkipper = run[2]
	_step(run, 60 * 20)
	assert_false(skipper.has_handed_over(), "20 s into the race clock: the brain still sails (clock %.1f)" % env.race.clock_s())
	assert_eq(board.hands.hold_speed_ms, 3.0)
	# Up to the second just before +30 s.
	while env.race.clock_s() < 29.9:
		_step(run, 1)
	assert_false(skipper.has_handed_over(), "not before +30 s")
	assert_true(skipper.driver().holding)
	while env.race.clock_s() < 30.1:
		_step(run, 1)
	assert_true(skipper.has_handed_over(), "at +30 s")
	assert_true(skipper.successor() is Skipper, "the rule skipper")
	assert_false(skipper.driver().holding, "the intent driver let the hold go")
	# The rule skipper sails the board for another ten seconds without an error, and the hands are its own.
	var steers: Dictionary[float, bool] = {}
	for k: int in 60 * 10:
		_step(run, 1)
		steers[board.hands.steer] = true
	assert_true(steers.size() > 1, "its hands move")
	assert_ne(skipper.note, "", "its note shows through")
	assert_false(skipper.note.begins_with("intent "), "not the brain's: %s" % skipper.note)
	# R: set up again on a new race, and the brain sails the start again.
	var again: RaceEnv = RaceEnv.new(RaceCourses.t1_loop(270.0, Vector2.ZERO), 1, 15.0, RaceEnv.Options.new())
	again.reset(6)
	var fresh: RaceEnv.Board = again.board(0)
	skipper.setup(fresh.sim, fresh.controller, fresh.hands, again.race, 0)
	assert_false(skipper.has_handed_over(), "the brain sails the start again")
	assert_null(skipper.successor())


func test_the_brain_the_training_worlds_exporter_wrote_sails_a_start_without_an_error() -> void:
	var brain: NeuralNet = BrainLoader.load_file("res://tests/unit/fixtures/exported_start_brain.json")
	assert_not_null(brain)
	if brain == null:
		return
	var run: Array = _skipper_in_a_race(brain, 5.0)
	var skipper: LearnedSkipper = run[2]
	_step(run, 60 * 12)
	assert_eq(skipper.last_intent, TacticsObservation.Intent.GYBE_NOW, "it says gybe now, and the guards decide")
	assert_eq(skipper.last_observation.size(), 89)
	for i: int in 89:
		assert_false(is_nan(skipper.last_observation[i]) or is_inf(skipper.last_observation[i]), TacticsObservation.names()[i])
	assert_true(skipper.driver().gybe_pending or skipper.driver().since_manoeuvre_s < 1.0e8, "a gybe was asked for")
