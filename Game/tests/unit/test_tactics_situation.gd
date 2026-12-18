extends GutTest
## The gatherer of the slalom brain's situation (TacticsSituation, SPEC.md 6.2): the game's race and a board's
## telemetry become the record in the spec frame: (east, north) = (X, -Z), the line, the marks and the finish,
## the next mark, the other boards (from the judge, or from the positions and velocities the skipper is
## given), the wind without the other sails' shadows, the shore, and the card.

const GRID_PATH: String = "res://maps/silvaplana/terrain/shore_heights.json"
const MAP_CONFIG_PATH: String = "res://maps/silvaplana/map_config.tres"
const MID_LAKE_LV95: Vector2 = Vector2(2780086.68, 1146083.6)


## A disturbance that takes a fifth of the wind everywhere.
class FifthOff extends WindDisturbance:
	func factor_at(_point: Vector3, _undisturbed: Vector3) -> float:
		return 0.8


func _race() -> RaceSim:
	var race: RaceSim = RaceSim.new(RaceCourses.t1_loop(270.0, Vector2.ZERO), 1, 60.0)
	race.add_board("a")
	race.add_board("b")
	race.add_board("c")
	race.start()
	return race


func _wind(from_deg: float = 270.0, kt: float = 18.0) -> WindField:
	var config: WindConfig = WindConfig.new()
	config.speed_kt = kt
	config.from_bearing_deg = from_deg
	config.gusts_enabled = false
	config.shifts_enabled = false
	return WindField.new(config)


func _telemetry(at: Vector3, heading_deg: float, from_deg: float = 270.0) -> Telemetry:
	var t: Telemetry = Telemetry.new()
	t.position = at
	t.heading_deg = heading_deg
	t.speed_ms = 6.5
	t.wind_from_bearing_deg = from_deg
	t.tws_10m_kt = 18.0
	t.twa_deg = Course.turn_deg(heading_deg, from_deg)
	t.is_planing = true
	t.sailor_state = WindsurferSim.SailorState.SAILING
	return t


func _card() -> Dictionary:
	return TacticsCard.default().record("chop", 18.0 * SimMath.KNOT_MS)


func _gather(race: RaceSim, t: Telemetry, others: Dictionary = {}, shore: ShoreLookout = null, wind: WindField = null) -> Dictionary:
	var driver: LearnedSkipper.Driver = LearnedSkipper.Driver.new(AiHands.new(), LearnedSkipper.ActionMode.INTENT)
	if others.is_empty():
		others = TacticsSituation.others_of(race, 0, null, PackedVector2Array(), PackedVector2Array(), 270.0, false)
	return TacticsSituation.gather(t, race, 0, wind if wind != null else _wind(), _card(), driver.record(t, false), 12.0, false, others, shore)


func test_positions_become_east_and_north_and_the_course_comes_across() -> void:
	var race: RaceSim = _race()
	var t: Telemetry = _telemetry(Vector3(120.0, 0.0, -45.0), 180.0)
	var sit: Dictionary = _gather(race, t)
	assert_eq(sit["self"]["p"], [120.0, 45.0], "(X, Z) is (east, -north)")
	assert_eq(sit["self"]["heading_deg"], 180.0)
	assert_eq(sit["self"]["speed_ms"], 6.5)
	assert_true(sit["self"]["planing"])
	assert_true(sit["self"]["sailing"])
	assert_false(sit["self"]["in_manoeuvre"])
	assert_eq(sit["self"]["since_manoeuvre_s"], 12.0)
	assert_eq(sit["self"]["tack"], 1.0, "heading south with the wind from the west: from starboard")
	assert_eq(sit["t_s"], race.clock_s())
	assert_eq(sit["wind_ref"]["from_deg"], 270.0)
	assert_almost_eq(float(sit["wind_ref"]["speed_ms"]), 18.0 * SimMath.KNOT_MS, 1e-9)
	assert_eq(sit["course_axis_deg"], race.course.axis_deg)
	# The start line: the boat and the pin as the race has them, Z flipped.
	var start: RaceStep = race.steps()[0]
	assert_eq(sit["line"]["boat"], [start.points[0].x, -start.points[0].y])
	assert_eq(sit["line"]["pin"], [start.points[1].x, -start.points[1].y])
	assert_eq(sit["line"]["in_dir"], [start.in_dir.x, -start.in_dir.y])
	# The marks: every MARK and GATE step, in order, with the side of the rounding (a gate: 0); the finish.
	var wanted: int = 0
	for step: RaceStep in race.steps():
		if step.kind == RaceStep.Kind.MARK or step.kind == RaceStep.Kind.GATE:
			wanted += 1
	assert_eq(sit["n_marks"], wanted)
	assert_eq((sit["marks"] as Array).size(), wanted)
	assert_eq((sit["mark_sides"] as Array).size(), wanted)
	var finish: RaceStep = race.steps()[race.steps().size() - 1]
	assert_eq(sit["finish"][0], [finish.points[0].x, -finish.points[0].y])
	var first_mark: RaceStep = race.steps()[1]
	assert_eq(sit["marks"][0], [first_mark.target().x, -first_mark.target().y])
	var side: float = sit["mark_sides"][0]
	assert_eq(side, 0.0 if first_mark.kind == RaceStep.Kind.GATE else (-1.0 if first_mark.side == CourseMark.Rounding.PORT else 1.0))


func test_the_next_mark_follows_the_step_the_race_sends_the_board_to() -> void:
	var race: RaceSim = _race()
	var t: Telemetry = _telemetry(Vector3.ZERO, 0.0)
	var sit: Dictionary = _gather(race, t)
	assert_eq(sit["next_mark"], 0, "before the start: mark 1")
	assert_false(sit["self"]["started"])
	var marks: int = sit["n_marks"]
	race.place_board(0, Vector2.ZERO, 1)
	sit = _gather(race, t)
	assert_eq(sit["next_mark"], 0, "started, going to mark 1")
	assert_true(sit["self"]["started"])
	race.place_board(0, Vector2.ZERO, 2)
	assert_eq(_gather(race, t)["next_mark"], 1, "mark 1 rounded")
	race.place_board(0, Vector2.ZERO, marks + 1)
	assert_eq(_gather(race, t)["next_mark"], marks, "all marks rounded: the finish")
	race.place_board(0, Vector2.ZERO, marks + 2)
	assert_eq(_gather(race, t)["next_mark"], marks, "finished: still the finish")


func test_the_others_come_from_the_judge_without_this_board() -> void:
	var race: RaceSim = _race()
	race.update_board(0, Vector2(10.0, 5.0))
	race.update_board(1, Vector2(40.0, -30.0))
	race.update_board(2, Vector2(-25.0, 12.0))
	race.place_board(2, Vector2(-25.0, 12.0), 1)
	var rules: RaceRules = RaceRules.new(3, 270.0)
	rules.set_board(0, Vector2(10.0, 5.0), 90.0, 1.0, 5.0)
	rules.set_board(1, Vector2(40.0, -30.0), 200.0, -1.0, 7.5)
	rules.set_board(2, Vector2(-25.0, 12.0), 10.0, 1.0, 3.0, false)
	var others: Dictionary = TacticsSituation.others_of(race, 0, rules, PackedVector2Array(), PackedVector2Array(), 270.0, false)
	assert_eq((others["p"] as Array).size(), 2, "the two others, not this board")
	assert_eq(others["p"][0], [40.0, 30.0], "game (40, -30) is east 40, north 30")
	assert_eq(others["heading_deg"][0], 200.0)
	assert_eq(others["speed_ms"][0], 7.5)
	assert_eq(others["tack"][0], -1.0)
	assert_true(others["sailing"][0])
	assert_eq(others["next_mark"][0], -1, "not started yet")
	assert_false(others["sailing"][1], "in the water")
	assert_eq(others["next_mark"][1], 0, "started, sailing to mark 1")
	# Blind: no one.
	var none: Dictionary = TacticsSituation.others_of(race, 0, rules, PackedVector2Array(), PackedVector2Array(), 270.0, true)
	assert_eq((none["p"] as Array).size(), 0)


func test_without_the_judge_the_others_come_from_where_they_are_and_how_they_move() -> void:
	var race: RaceSim = _race()
	# One board moving east at 6 m/s (game X), one moving south (game +Z) at 4 m/s.
	var positions: PackedVector2Array = PackedVector2Array([Vector2(100.0, 0.0), Vector2(0.0, -50.0)])
	var velocities: PackedVector2Array = PackedVector2Array([Vector2(6.0, 0.0), Vector2(0.0, 4.0)])
	var others: Dictionary = TacticsSituation.others_of(race, 0, null, positions, velocities, 270.0, false)
	assert_eq(others["p"][1], [0.0, 50.0])
	assert_almost_eq(float(others["heading_deg"][0]), 90.0, 1e-6)
	assert_almost_eq(float(others["heading_deg"][1]), 180.0, 1e-6)
	assert_almost_eq(float(others["speed_ms"][0]), 6.0, 1e-9)
	assert_almost_eq(float(others["speed_ms"][1]), 4.0, 1e-9)
	assert_eq(others["tack"][0], -1.0, "heading east with the wind from the west: from dead astern, -180: port")
	assert_eq(others["tack"][1], 1.0, "heading south with the wind from the west: from starboard")
	assert_true(others["sailing"][0])
	assert_eq(others["next_mark"][0], -1)


func test_the_wind_is_the_fields_without_the_shadow_over_it() -> void:
	var race: RaceSim = _race()
	var t: Telemetry = _telemetry(Vector3(30.0, 0.0, 60.0), 180.0)
	var field: WindField = _wind(270.0, 18.0)
	var clean: Dictionary = _gather(race, t, {}, null, field)
	assert_almost_eq(float(clean["wind_here"]["from_deg"]), 270.0, 1e-6)
	assert_almost_eq(float(clean["wind_here"]["speed_ms"]), 18.0 * SimMath.KNOT_MS, 1e-6)
	assert_almost_eq(float(clean["wind_ahead_speed_ms"]), 18.0 * SimMath.KNOT_MS, 1e-6)
	field.disturbance = FifthOff.new()
	assert_almost_eq(field.velocity_at(Vector3(30.0, 10.0, 60.0)).length(), 0.8 * 18.0 * SimMath.KNOT_MS, 1e-6, "the field really is shadowed now")
	var shadowed: Dictionary = _gather(race, t, {}, null, field)
	assert_almost_eq(float(shadowed["wind_here"]["speed_ms"]), 18.0 * SimMath.KNOT_MS, 1e-6, "the factor is taken off again")
	assert_almost_eq(float(shadowed["wind_here"]["from_deg"]), 270.0, 1e-6)
	assert_almost_eq(float(shadowed["wind_ahead_speed_ms"]), 18.0 * SimMath.KNOT_MS, 1e-6)
	# A wind that blows from the north-west at the board (the lake's field varies); a missing field falls back on the reference wind.
	var none: Dictionary = TacticsSituation.local_wind(null, Vector2.ZERO, {"from_deg": 123.0, "speed_ms": 4.0})
	assert_eq(none["from_deg"], 123.0)
	var north: WindField = _wind(0.0, 12.0)
	var from_north: Dictionary = TacticsSituation.local_wind(north, Vector2(5.0, 5.0), {"from_deg": 1.0, "speed_ms": 1.0})
	assert_almost_eq(float(from_north["from_deg"]), 0.0, 1e-6)


func test_the_shore_is_looked_at_for_thirty_seconds_of_sailing() -> void:
	var grid: TerrainGrid = TerrainGrid.load_from(GRID_PATH)
	var config: MapConfig = load(MAP_CONFIG_PATH)
	var at3: Vector3 = config.lv95_to_game(MID_LAKE_LV95.x, MID_LAKE_LV95.y, config.lake_level_m)
	var lookout: ShoreLookout = ShoreLookout.for_lake(grid, Vector2(at3.x, at3.z))
	var race: RaceSim = _race()
	var t: Telemetry = _telemetry(at3, 132.0)
	var sit: Dictionary = _gather(race, t, {}, lookout)
	assert_true(sit["shore"]["lake"])
	var look_m: float = 30.0 * TacticsObservation.v_ref(sit)
	var here: Vector2 = Vector2(at3.x, at3.z)
	assert_almost_eq(float(sit["shore"]["ahead_m"]), lookout.water_ahead_m(here, 132.0, look_m), 1e-6)
	assert_almost_eq(float(sit["shore"]["left_m"]), lookout.water_ahead_m(here, 42.0, look_m), 1e-6)
	assert_almost_eq(float(sit["shore"]["right_m"]), lookout.water_ahead_m(here, 222.0, look_m), 1e-6)
	# The observation reads it as seconds of sailing at v_ref over 30.
	var numbers: PackedFloat64Array = TacticsObservation.build(sit)
	assert_almost_eq(numbers[TacticsObservation.names().find("shore_ahead")], clampf(float(sit["shore"]["ahead_m"]) / look_m, 0.0, 1.0), 1e-9)
	# On the open water: no lookout, 1 everywhere.
	assert_false(_gather(race, t)["shore"]["lake"])


func test_the_whole_record_makes_89_finite_numbers() -> void:
	var race: RaceSim = _race()
	var sit: Dictionary = _gather(race, _telemetry(Vector3(-80.0, 0.0, 130.0), 75.0))
	var numbers: PackedFloat64Array = TacticsObservation.build(sit)
	assert_eq(numbers.size(), 89)
	for i: int in 89:
		assert_false(is_nan(numbers[i]) or is_inf(numbers[i]), TacticsObservation.names()[i])
	assert_eq(numbers[TacticsObservation.names().find("started")], 0.0)
	assert_true(numbers[TacticsObservation.names().find("countdown")] > 0.5, "a minute to the gun")


func test_the_sea_of_a_board_picks_the_cards_block() -> void:
	var flat: WindsurferSim = WindsurferSim.create_default(false)
	assert_eq(TacticsSituation.sea_of(flat), "flat")
	var chop: WindsurferSim = WindsurferSim.create_default(true)
	assert_eq(TacticsSituation.sea_of(chop), "chop")
	assert_eq(TacticsSituation.sea_of(null), "flat")
