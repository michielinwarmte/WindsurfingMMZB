extends GutTest
## The slalom brain's 89 numbers (TacticsObservation, SPEC.md section 6): the names and their count, each
## number on a small hand-made situation (many by hand-worked formulas), the places where a number does
## not apply, the rules that decide "right of way", the wind shadow, and 36 situations whose numbers the
## training world's own obs.py gave (fixtures/tactics_cases.json, made on 18 December 2026): the game
## and the fork must see the same.

const CASES_PATH: String = "res://tests/unit/fixtures/tactics_cases.json"
## One number may differ by this much between the two worlds (SPEC 12.3: 1e-4). The geometry here is in
## Godot's 32-bit vectors and the fixture's positions are 64-bit numbers, so the shadow numbers (the most
## sensitive to a position) differ in the sixth digit; in the game the positions are 32-bit to begin with.
const PARITY_TOLERANCE: float = 1e-4


## The situation of the hand-worked tests, in the spec frame. Wind from 10 degrees at 8 m/s (9 m/s and from
## 20 degrees at the board). The start line lies along the wind from the pin (0, -40) to the boat (0, 40)
## and is crossed toward the east; mark 1 is at (400, 0), 450 m east of the board. The board is at (-50, 0)
## sailing east at 5 m/s with the wind from its port side (the wind angle is -80). A flat polar of 10 m/s
## at every angle from 40 degrees up (and a ramp from 0 at 30 degrees) makes every speed target 10 m/s.
static func hand_situation() -> Dictionary:
	var grid: Array = [40.0, 45.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0, 105.0, 110.0, 115.0, 120.0, 125.0, 130.0, 135.0, 140.0, 150.0, 165.0]
	var row: Array = []
	for k: int in grid.size():
		row.append(10.0)
	return {
		"t_s": -20.0,
		"self": {"p": [-50.0, 0.0], "heading_deg": 90.0, "speed_ms": 5.0, "planing": true, "sailing": true,
				"in_manoeuvre": false, "since_manoeuvre_s": 9.0, "started": false, "ocs": false, "penalties": 0, "tack": -1.0},
		"driver": {"wanted_off_deg": 100.0, "gybe_pending": false, "holding": false, "may_gybe": true},
		"wind_ref": {"from_deg": 10.0, "speed_ms": 8.0},
		"wind_here": {"from_deg": 20.0, "speed_ms": 9.0},
		"wind_ahead_speed_ms": 6.0,
		"course_axis_deg": 10.0,
		"line": {"boat": [0.0, 40.0], "pin": [0.0, -40.0], "in_dir": [1.0, 0.0]},
		"marks": [[400.0, 0.0], [500.0, -300.0]],
		"mark_sides": [1.0, -1.0],
		"n_marks": 2,
		"next_mark": 0,
		"finish": [[600.0, -600.0], [640.0, -600.0]],
		"others": {"p": [], "heading_deg": [], "speed_ms": [], "sailing": [], "tack": [], "next_mark": [], "present": []},
		"shore": {"lake": false, "ahead_m": 0.0, "left_m": 0.0, "right_m": 0.0},
		"card": {"twa_grid": grid, "polar_fast5": [row, row, row, row, row], "k_v": 1.0, "delta_deg": 0.0,
				"gybe_cost_s": 5.0, "t90_s": 15.0, "gybe_radius_m": 30.0, "gybe_fall_share": 0.05,
				"replane_s": 6.0, "gybe_duration_s": 5.0},
	}


## Adds another board to a situation's others.
static func add_other(sit: Dictionary, at: Array, heading_deg: float, speed_ms: float, sailing: bool, tack: float, next_mark: int = -1) -> void:
	var others: Dictionary = sit["others"]
	(others["p"] as Array).append(at)
	(others["heading_deg"] as Array).append(heading_deg)
	(others["speed_ms"] as Array).append(speed_ms)
	(others["sailing"] as Array).append(sailing)
	(others["tack"] as Array).append(tack)
	(others["next_mark"] as Array).append(next_mark)
	(others["present"] as Array).append(true)


func _number(numbers: PackedFloat64Array, name: String) -> float:
	var at: int = TacticsObservation.names().find(name)
	assert_true(at >= 0, "there is a number called %s" % name)
	return numbers[at]


# ---------------------------------------------------------------- the names

func test_there_are_89_names_in_the_order_of_the_spec() -> void:
	var names: PackedStringArray = TacticsObservation.names()
	assert_eq(names.size(), 89)
	assert_eq(TacticsObservation.SIZE, 89)
	assert_eq(TacticsObservation.SPEC_VERSION, "slalom-spec-1")
	var seen: Dictionary[String, bool] = {}
	for name: String in names:
		assert_false(seen.has(name), "%s is there once" % name)
		seen[name] = true
	assert_eq(names[0], "speed_share")
	assert_eq(names[29], "card_fall_share")
	assert_eq(names[30], "nb1_present")
	assert_eq(names[69], "nb5_shadows_me")
	assert_eq(names[70], "persona_nerve")
	assert_eq(names[88], "may_gybe")
	for k: int in 5:
		var first: int = TacticsObservation.NEIGHBOUR_FIRST + k * TacticsObservation.NEIGHBOUR_WIDTH
		for part: int in 8:
			var expected: String = "nb%d_%s" % [k + 1, ["present", "forward", "right", "heading_sin", "heading_cos", "speed_share", "right_of_way", "shadows_me"][part]]
			assert_eq(names[first + part], expected)


func test_the_names_are_the_ones_the_training_world_has() -> void:
	var data: Dictionary = _fixture()
	var fork_names: Array = data["names"]
	assert_eq(fork_names.size(), 89)
	for i: int in fork_names.size():
		assert_eq(TacticsObservation.names()[i], str(fork_names[i]), "name %d" % i)
	# The eight intents, in the order of SPEC 7.1.
	assert_eq(TacticsObservation.INTENT_NAMES, PackedStringArray(["hold", "head_up_5", "head_up_15", "bear_away_5", "bear_away_15", "gybe_now", "hold_back", "full_power"]))
	assert_eq(TacticsObservation.Intent.GYBE_NOW, 5)
	assert_eq(TacticsObservation.INTENT_NAMES[TacticsObservation.Intent.HOLD_BACK], "hold_back")


func test_the_names_and_the_version_are_the_ones_the_fork_writes_when_it_has_written_them() -> void:
	# The fork writes obs_names.json next to SPEC.md (SPEC 12.2): a list of names, or {"spec": ..., "names": [...]}.
	var path: String = ProjectSettings.globalize_path("res://").path_join("../tools/sail_env/sail_env/windsurf/obs_names.json")
	if not FileAccess.file_exists(path):
		pending("the fork has not written obs_names.json yet (the names are compared with obs.py's through the fixture)")
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	var names: Array = []
	if parsed is Array:
		names = parsed
	elif parsed is Dictionary:
		var data: Dictionary = parsed
		names = data.get("names", data.get("obs_names", []))
		if data.has("spec"):
			assert_eq(str(data["spec"]), TacticsObservation.SPEC_VERSION, "the same spec version")
	assert_eq(names.size(), 89)
	for i: int in mini(names.size(), 89):
		assert_eq(str(names[i]), TacticsObservation.names()[i], "name %d" % i)


# ---------------------------------------------------------------- each number, worked by hand

func test_the_board_itself_and_the_clock() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(hand_situation())
	assert_eq(n.size(), 89)
	# The wind angle: wind from 10, heading 90: -80 (the wind from port).
	assert_almost_eq(_number(n, "speed_share"), 0.5, 1e-9, "5 m/s of the 10 the polar gives at 70 degrees in the felt wind")
	assert_almost_eq(_number(n, "twa_sin"), sin(deg_to_rad(-80.0)), 1e-9)
	assert_almost_eq(_number(n, "twa_cos"), cos(deg_to_rad(-80.0)), 1e-9)
	assert_eq(_number(n, "planing"), 1.0)
	assert_eq(_number(n, "in_manoeuvre"), 0.0)
	assert_almost_eq(_number(n, "since_manoeuvre"), 1.5, 1e-9, "9 s over a replane time of 6 s")
	assert_almost_eq(_number(n, "countdown"), 20.0 / 60.0, 1e-9)
	assert_eq(_number(n, "started"), 0.0)
	assert_eq(_number(n, "ocs"), 0.0)


func test_the_start_line_numbers() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(hand_situation())
	# 50 m behind the line, at the middle of it; the leg to mark 1 is 90 degrees off the wind: v_ref 10 m/s.
	# t_line = 50 / 10 + (t90 / ln 10) x (1 - 5 / 10) = 5 + 3.2575; the margin is (t_line - 20 s to the gun) / 30.
	var t_line: float = 5.0 + 15.0 / log(10.0) * 0.5
	assert_almost_eq(_number(n, "line_margin_s"), (t_line - 20.0) / 30.0, 1e-9)
	assert_almost_eq(_number(n, "over_line"), -1.0, 1e-9, "-50 m over 50")
	assert_almost_eq(_number(n, "line_place"), 0.5, 1e-9, "its heading meets the line at its middle")
	# The line lies along 0 degrees and the wind is from 10: the line is turned -10 degrees from straight up the wind.
	assert_almost_eq(_number(n, "line_bias"), -10.0 / 15.0, 1e-9)


func test_the_next_mark_and_the_one_after() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(hand_situation())
	assert_almost_eq(_number(n, "next_time_s"), 450.0 / 10.0 / 60.0, 1e-9)
	assert_almost_eq(_number(n, "next_bearing_sin"), 0.0, 1e-9, "dead ahead")
	assert_almost_eq(_number(n, "next_bearing_cos"), 1.0, 1e-9)
	assert_eq(_number(n, "next_side"), 1.0)
	# The next leg goes from (400, 0) to (500, -300): bearing 161.565; the wind from 10: -151.565 over 180.
	var out_bearing: float = rad_to_deg(atan2(100.0, -300.0))
	assert_almost_eq(_number(n, "next_out_twa"), (10.0 - out_bearing) / 180.0, 1e-9)
	assert_almost_eq(_number(n, "after_time_s"), sqrt(100.0 * 100.0 + 300.0 * 300.0) / 10.0 / 60.0, 1e-7, "(the geometry is in 32-bit vectors)")
	assert_almost_eq(_number(n, "marks_left"), 2.0 / 7.0, 1e-9)
	assert_eq(_number(n, "in_zone"), 0.0)


func test_the_wind_and_the_card_numbers() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(hand_situation())
	assert_almost_eq(_number(n, "shift_sin"), sin(deg_to_rad(10.0)), 1e-9, "veered 10 degrees")
	assert_almost_eq(_number(n, "shift_cos"), cos(deg_to_rad(10.0)), 1e-9)
	assert_almost_eq(_number(n, "wind_share"), 9.0 / 8.0, 1e-9)
	assert_almost_eq(_number(n, "gust_ahead"), 6.0 / 8.0, 1e-9)
	assert_eq(_number(n, "dirty_air"), 1.0, "no one to cast a shadow")
	assert_almost_eq(_number(n, "card_gybe_cost_s"), 0.5, 1e-9)
	assert_almost_eq(_number(n, "card_t90_s"), 0.5, 1e-9)
	assert_almost_eq(_number(n, "card_radius"), 30.0 / (10.0 * 5.0), 1e-9)
	assert_almost_eq(_number(n, "card_fall_share"), 0.5, 1e-9)


func test_the_driver_the_penalty_and_the_inputs_held_at_zero() -> void:
	var sit: Dictionary = hand_situation()
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	# The board sails 80 degrees off the wind on its port tack and the driver wants 100: 20 degrees further off.
	assert_almost_eq(_number(n, "wanted_off"), 20.0 / 30.0, 1e-9)
	assert_eq(_number(n, "holding"), 0.0)
	assert_eq(_number(n, "may_gybe"), 1.0)
	assert_eq(_number(n, "penalty_owed"), 0.0)
	assert_eq(_number(n, "penalty_turning"), 0.0)
	for name: String in ["persona_nerve", "persona_aggression", "persona_start_spot", "persona_pressure_response", "pressure_place", "pressure_gap_s", "pressure_race_left"]:
		assert_eq(_number(n, name), 0.0, "%s is held at 0 in this version" % name)
	sit["self"]["penalties"] = 2
	sit["driver"]["holding"] = true
	sit["driver"]["may_gybe"] = false
	n = TacticsObservation.build(sit)
	assert_eq(_number(n, "penalty_owed"), 1.0)
	assert_eq(_number(n, "holding"), 1.0)
	assert_eq(_number(n, "may_gybe"), 0.0)
	assert_eq(_number(n, "penalty_turning"), 0.0, "never in this version")


func test_the_shape_of_the_polar_round_the_angle_the_board_sails() -> void:
	var sit: Dictionary = hand_situation()
	# Wind here from 20, the board heading 338: 42 degrees off the wind here. The polar is 0 at 30, 10 at 40.
	sit["self"]["heading_deg"] = 338.0
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	assert_almost_eq(_number(n, "polar_up_5"), 0.7, 1e-9, "at 37 degrees: 7 of 10")
	assert_almost_eq(_number(n, "polar_up_15"), 0.0, 1e-9, "at 27 degrees: nothing")
	assert_almost_eq(_number(n, "polar_down_5"), 1.0, 1e-9)
	assert_almost_eq(_number(n, "polar_down_15"), 1.0, 1e-9)
	# On a reach the polar is flat: all four are 1.
	var flat: PackedFloat64Array = TacticsObservation.build(hand_situation())
	assert_almost_eq(_number(flat, "polar_up_5"), 1.0, 1e-9)
	assert_almost_eq(_number(flat, "polar_down_15"), 1.0, 1e-9)


func test_the_shore_numbers() -> void:
	var sit: Dictionary = hand_situation()
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	for name: String in ["shore_ahead", "shore_left", "shore_right"]:
		assert_eq(_number(n, name), 1.0, "open water: %s is 1" % name)
	sit["shore"] = {"lake": true, "ahead_m": 150.0, "left_m": 3000.0, "right_m": 0.0}
	n = TacticsObservation.build(sit)
	# Seconds of sailing at v_ref (10 m/s) over 30 s: 150 m is 15 s, half; far water is 1; the shore at 0 is 0.
	assert_almost_eq(_number(n, "shore_ahead"), 0.5, 1e-9)
	assert_eq(_number(n, "shore_left"), 1.0, "clipped")
	assert_eq(_number(n, "shore_right"), 0.0)


# ---------------------------------------------------------------- the other boards

## The hand situation with three others: a board 10 m up the wind from this one (it casts a shadow on it), a
## board on the other tack, and a board 30 m to the north.
func _with_company() -> Dictionary:
	var sit: Dictionary = hand_situation()
	var up_wind: Vector2 = TacticsObservation.dir_of(10.0) * 10.0
	add_other(sit, [-50.0 + up_wind.x, up_wind.y], 100.0, 0.0, true, -1.0)
	add_other(sit, [-45.0, -20.0], 90.0, 3.0, true, 1.0)
	add_other(sit, [-50.0, 30.0], 100.0, 8.0, true, -1.0)
	return sit


func test_the_nearest_boards_come_first_with_what_they_are_to_this_board() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(_with_company())
	var up_wind: Vector2 = TacticsObservation.dir_of(10.0) * 10.0
	# Nearest: the board 10 m up the wind (heading 100: ten degrees to the right of this board's).
	assert_eq(_number(n, "nb1_present"), 1.0)
	assert_almost_eq(_number(n, "nb1_forward"), up_wind.x / 10.0 / 10.0, 1e-6, "forward is east here")
	assert_almost_eq(_number(n, "nb1_right"), -up_wind.y / 10.0 / 10.0, 1e-6, "right is south here: it is to the left")
	assert_almost_eq(_number(n, "nb1_heading_sin"), sin(deg_to_rad(10.0)), 1e-9)
	assert_almost_eq(_number(n, "nb1_heading_cos"), cos(deg_to_rad(10.0)), 1e-9)
	assert_eq(_number(n, "nb1_speed_share"), 0.0)
	# Second: the board on the other tack 20.6 m away to the south-east.
	assert_eq(_number(n, "nb2_present"), 1.0)
	assert_almost_eq(_number(n, "nb2_forward"), 5.0 / 100.0, 1e-9)
	assert_almost_eq(_number(n, "nb2_right"), 20.0 / 100.0, 1e-9)
	assert_almost_eq(_number(n, "nb2_heading_sin"), 0.0, 1e-9)
	assert_almost_eq(_number(n, "nb2_heading_cos"), 1.0, 1e-9)
	assert_almost_eq(_number(n, "nb2_speed_share"), 0.3, 1e-9)
	# Third: 30 m to the north (to its left), speed 8 of 10.
	assert_almost_eq(_number(n, "nb3_forward"), 0.0, 1e-9)
	assert_almost_eq(_number(n, "nb3_right"), -30.0 / 100.0, 1e-9)
	assert_almost_eq(_number(n, "nb3_speed_share"), 0.8, 1e-9)
	# Only three boards: the last two slots are all zeros (n/a).
	for slot: int in [4, 5]:
		for part: String in ["present", "forward", "right", "heading_sin", "heading_cos", "speed_share", "right_of_way", "shadows_me"]:
			assert_eq(_number(n, "nb%d_%s" % [slot, part]), 0.0, "slot %d %s" % [slot, part])


func test_a_board_up_the_wind_takes_some_of_this_boards_wind() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(_with_company())
	# Worked by hand: the air moves along 190 degrees at 8 m/s; the board up the wind is at rest, so its apparent
	# wind is the air itself, and its shadow bends 3 degrees toward its stern: the axis is 193 degrees. This board
	# is 10 m up the wind along 10 degrees: down the shadow x = 10 cos(183 degrees) -> 9.986 m, to its side y = 0.523 m.
	var x_m: float = -10.0 * cos(deg_to_rad(183.0))
	var y_m: float = 10.0 * absf(cos(deg_to_rad(273.0)))
	var width_m: float = 2.5 + x_m * tan(deg_to_rad(8.0))
	var strength: float = 1.0 - (x_m - 1.0) / 19.0
	var deficit: float = 0.075 * strength * (1.0 - (y_m / width_m) * (y_m / width_m))
	assert_almost_eq(_number(n, "nb1_shadows_me"), deficit / 0.075, 1e-6)
	assert_almost_eq(_number(n, "dirty_air"), 1.0 - deficit, 1e-6)
	# The other boards cast none on it (one is down the wind, one off to the side).
	assert_eq(_number(n, "nb2_shadows_me"), 0.0)
	assert_eq(_number(n, "nb3_shadows_me"), 0.0)


func test_port_keeps_clear_of_starboard_and_the_rest_of_the_rules_of_the_spec() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(_with_company())
	# This board is on port tack. Rule 10: it keeps clear of the starboard-tack board (second).
	assert_eq(_number(n, "nb2_right_of_way"), 1.0, "port keeps clear of starboard")
	# Rule 11: same tack, overlapped: the windward board keeps clear. Both others here are to leeward of... the
	# axis is 10 degrees: the first is up the wind of this board (windward of it), so it keeps clear, not this.
	assert_eq(_number(n, "nb1_right_of_way"), 0.0)
	assert_eq(_number(n, "nb3_right_of_way"), 0.0, "the third is to the north: this board is to leeward of it")
	# A board that is not sailing is kept clear of by nobody (and keeps clear of nobody).
	var sit: Dictionary = _with_company()
	sit["others"]["sailing"][1] = false
	n = TacticsObservation.build(sit)
	assert_eq(_number(n, "nb2_right_of_way"), 0.0, "in the water: n/a")
	sit = _with_company()
	sit["self"]["sailing"] = false
	n = TacticsObservation.build(sit)
	assert_eq(_number(n, "nb2_right_of_way"), 0.0, "this board in the water: n/a")


func test_rule_11_windward_and_rule_12_astern_by_the_game_judge_on_the_same_cases() -> void:
	# The same answers as RaceRules.who_keeps_clear() gives for the same boards, in game coordinates.
	var cases: Array[Dictionary] = [
		# this board at (0, 0) heading 90; the other (a) 10 m to the north, same tack, overlapped; (b) 30 m behind it
		{"other": [0.0, 10.0], "heading": 90.0, "tack": -1.0},
		{"other": [0.0, -10.0], "heading": 90.0, "tack": -1.0},
		{"other": [-30.0, 0.0], "heading": 90.0, "tack": -1.0},
		{"other": [30.0, 0.0], "heading": 90.0, "tack": -1.0},
		{"other": [5.0, 4.0], "heading": 200.0, "tack": -1.0},
		{"other": [-12.0, 3.0], "heading": 20.0, "tack": 1.0},
	]
	for case: Dictionary in cases:
		var sit: Dictionary = hand_situation()
		sit["self"]["p"] = [0.0, 0.0]
		add_other(sit, case["other"], case["heading"], 5.0, true, case["tack"])
		# The judge, in game coordinates (Z south): north is -Z.
		var rules: RaceRules = RaceRules.new(2, 10.0)
		rules.set_board(0, Vector2(0.0, 0.0), 90.0, -1.0, 5.0)
		var at: Array = case["other"]
		rules.set_board(1, Vector2(float(at[0]), -float(at[1])), float(case["heading"]), float(case["tack"]), 5.0)
		var judge_says: bool = rules.who_keeps_clear(0, 1) == 0
		assert_eq(TacticsObservation.must_keep_clear(sit, 0), judge_says, "the same as RaceRules for %s" % str(case))


func test_rule_18_at_a_mark_both_sail_to_gives_the_inside_board_room() -> void:
	var sit: Dictionary = hand_situation()
	# Both have started and sail to mark 1 at (400, 0), side by side heading east and within 15 m of it. This
	# board is 11.7 m from the mark, the other 9.5 m (the inside board): this board keeps clear. The windward
	# rule alone says the opposite (this board is south of the other: it is to leeward).
	sit["self"]["started"] = true
	sit["next_mark"] = 0
	sit["self"]["p"] = [390.0, -6.0]
	add_other(sit, [391.0, 3.0], 90.0, 6.0, true, -1.0, 0)
	assert_true(TacticsObservation.must_keep_clear(sit, 0), "the outside board keeps clear")
	# Swapped: this board is the inside one and has room, though by the windward rule it would keep clear.
	sit["self"]["p"] = [391.0, 3.0]
	sit["others"]["p"][0] = [390.0, -6.0]
	assert_false(TacticsObservation.must_keep_clear(sit, 0), "the inside board has room")
	# The other has not started: no rule 18 (it needs a mark both sail to), and the windward rule decides.
	sit["others"]["next_mark"][0] = -1
	assert_true(TacticsObservation.must_keep_clear(sit, 0), "windward keeps clear")


func test_more_than_five_boards_only_the_five_nearest_are_seen_and_ties_go_to_the_lower_index() -> void:
	var sit: Dictionary = hand_situation()
	for k: int in 7:
		add_other(sit, [-50.0 + 10.0 * (k + 1), 0.0], 90.0, float(k), true, -1.0)
	# Two boards at the same distance (index 7 and 8): the lower index comes first.
	add_other(sit, [-50.0, 20.0], 90.0, 1.5, true, -1.0)
	add_other(sit, [-50.0, -20.0], 90.0, 2.5, true, -1.0)
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	# Distances 10 (k=0), 20 (k=1), 20 (index 7), 20 (index 8), 30...: the 5 nearest are k=0, k=1, 7, 8, k=2.
	assert_almost_eq(_number(n, "nb1_speed_share"), 0.0, 1e-9)
	assert_almost_eq(_number(n, "nb2_speed_share"), 0.1, 1e-9, "k=1 (index 1) at 20 m first")
	assert_almost_eq(_number(n, "nb3_speed_share"), 0.15, 1e-9, "then index 7")
	assert_almost_eq(_number(n, "nb4_speed_share"), 0.25, 1e-9, "then index 8")
	assert_almost_eq(_number(n, "nb5_speed_share"), 0.2, 1e-9, "then k=2 at 30 m")


# ---------------------------------------------------------------- where a number does not apply

func test_after_the_start_the_line_numbers_are_zero() -> void:
	var sit: Dictionary = hand_situation()
	sit["self"]["started"] = true
	sit["next_mark"] = 0
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	for name: String in ["line_margin_s", "over_line", "line_place", "line_bias"]:
		assert_eq(_number(n, name), 0.0, "%s is 0 after the start" % name)
	assert_eq(_number(n, "started"), 1.0)
	assert_eq(TacticsObservation.t_line_s(sit, 10.0), 0.0, "and the time to the line")


func test_after_the_last_mark_the_next_target_is_the_finish_line() -> void:
	var sit: Dictionary = hand_situation()
	sit["self"]["started"] = true
	sit["next_mark"] = 2
	sit["self"]["p"] = [620.0, -300.0]
	sit["self"]["heading_deg"] = 180.0
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	# The nearest point of the finish line (600..640, -600) to the board is (620, -600): 300 m south, dead ahead.
	var yardstick: float = TacticsObservation.v_ref(sit)
	assert_almost_eq(_number(n, "next_time_s"), 300.0 / yardstick / 60.0, 1e-9)
	assert_almost_eq(_number(n, "next_bearing_sin"), 0.0, 1e-9)
	assert_almost_eq(_number(n, "next_bearing_cos"), 1.0, 1e-9)
	for name: String in ["next_side", "next_out_twa", "after_time_s", "marks_left", "in_zone"]:
		assert_eq(_number(n, name), 0.0, "%s is 0 after the last mark" % name)


func test_without_other_boards_every_neighbour_number_is_zero() -> void:
	var n: PackedFloat64Array = TacticsObservation.build(hand_situation())
	for i: int in range(30, 70):
		assert_eq(n[i], 0.0, TacticsObservation.names()[i])


func test_during_a_gybe_or_with_one_asked_for_the_wanted_angle_number_is_zero() -> void:
	var sit: Dictionary = hand_situation()
	sit["self"]["in_manoeuvre"] = true
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	assert_eq(_number(n, "wanted_off"), 0.0)
	assert_eq(_number(n, "in_manoeuvre"), 1.0)
	sit = hand_situation()
	sit["driver"]["gybe_pending"] = true
	n = TacticsObservation.build(sit)
	assert_eq(_number(n, "wanted_off"), 0.0)


func test_numbers_that_can_grow_are_clipped_as_the_spec_says() -> void:
	var sit: Dictionary = hand_situation()
	sit["t_s"] = 200.0  # 200 s after the gun: -3.3 minutes, clipped at -1
	sit["self"]["speed_ms"] = 40.0
	sit["self"]["since_manoeuvre_s"] = 60.0
	sit["driver"]["wanted_off_deg"] = 165.0
	sit["self"]["heading_deg"] = 340.0  # 30 degrees off the wind: 130 degrees further off: clipped at 2
	var n: PackedFloat64Array = TacticsObservation.build(sit)
	assert_eq(_number(n, "countdown"), -1.0)
	assert_eq(_number(n, "speed_share"), 2.0)
	assert_eq(_number(n, "since_manoeuvre"), 2.0)
	assert_eq(_number(n, "wanted_off"), 2.0)
	sit["t_s"] = -300.0
	n = TacticsObservation.build(sit)
	assert_eq(_number(n, "countdown"), 2.0, "five minutes to the gun is 5, clipped at 2")


func test_every_number_is_finite_and_inside_its_limits_on_many_random_situations() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	for trial: int in 300:
		var sit: Dictionary = hand_situation()
		sit["t_s"] = rng.randf_range(-300.0, 60.0)
		sit["self"]["p"] = [rng.randf_range(-400.0, 700.0), rng.randf_range(-700.0, 300.0)]
		sit["self"]["heading_deg"] = rng.randf_range(0.0, 360.0)
		sit["self"]["speed_ms"] = rng.randf_range(0.0, 20.0)
		sit["self"]["started"] = rng.randf() < 0.5
		sit["next_mark"] = rng.randi_range(0, 2)
		sit["wind_here"]["from_deg"] = rng.randf_range(0.0, 360.0)
		sit["driver"]["wanted_off_deg"] = rng.randf_range(40.0, 165.0)
		sit["shore"] = {"lake": rng.randf() < 0.5, "ahead_m": rng.randf_range(0.0, 900.0), "left_m": rng.randf_range(0.0, 900.0), "right_m": 0.0}
		for k: int in rng.randi_range(0, 8):
			add_other(sit, [rng.randf_range(-300.0, 500.0), rng.randf_range(-300.0, 300.0)], rng.randf_range(0.0, 360.0),
					rng.randf_range(0.0, 15.0), rng.randf() < 0.8, 1.0 if rng.randf() < 0.5 else -1.0)
		var n: PackedFloat64Array = TacticsObservation.build(sit)
		assert_eq(n.size(), 89)
		for i: int in 89:
			assert_false(is_nan(n[i]) or is_inf(n[i]), "%s is finite" % TacticsObservation.names()[i])
		assert_between(_number(n, "speed_share"), 0.0, 2.0)
		assert_between(_number(n, "countdown"), -1.0, 2.0)
		assert_between(_number(n, "line_margin_s"), -2.0, 2.0)
		assert_between(_number(n, "over_line"), -2.0, 2.0)
		assert_between(_number(n, "line_place"), -1.0, 2.0)
		assert_between(_number(n, "next_time_s"), 0.0, 2.0)
		assert_between(_number(n, "dirty_air"), 0.5, 1.0)
		assert_between(_number(n, "shore_ahead"), 0.0, 1.0)
		assert_between(_number(n, "wanted_off"), -2.0, 2.0)
		for k: int in 5:
			assert_between(_number(n, "nb%d_shadows_me" % (k + 1)), 0.0, 1.0)
			assert_between(_number(n, "nb%d_forward" % (k + 1)), -2.0, 2.0)


# ---------------------------------------------------------------- the same numbers as the training world

func _fixture() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CASES_PATH))
	assert_true(parsed is Dictionary, "the fixture %s is there" % CASES_PATH)
	return parsed if parsed is Dictionary else {}


func test_36_situations_give_the_numbers_the_training_worlds_obs_py_gave() -> void:
	var data: Dictionary = _fixture()
	var cases: Array = data.get("cases", [])
	assert_eq(cases.size(), 36)
	var worst: float = 0.0
	var worst_name: String = ""
	for entry: Variant in cases:
		var case: Dictionary = entry
		var expected: Array = case["expected"]
		var got: PackedFloat64Array = TacticsObservation.build(case["situation"])
		assert_eq(got.size(), expected.size())
		for i: int in expected.size():
			var difference: float = absf(got[i] - float(expected[i]))
			if difference > worst:
				worst = difference
				worst_name = "%s in %s" % [TacticsObservation.names()[i], str(case["name"])]
			if difference > PARITY_TOLERANCE:
				fail_test("%s: %s is %.9f here and %.9f in the training world" % [str(case["name"]), TacticsObservation.names()[i], got[i], float(expected[i])])
				return
	gut.p("the worst difference over 36 x 89 numbers: %.9f (%s)" % [worst, worst_name])
	assert_true(worst <= PARITY_TOLERANCE)
	assert_true(worst < 1e-4 / 5.0, "with room to spare: %.9f" % worst)


func test_the_cards_numbers_are_the_training_worlds_for_every_sea_and_wind() -> void:
	var data: Dictionary = _fixture()
	var card: TacticsCard = TacticsCard.default()
	assert_not_null(card)
	for entry: Variant in data.get("cards", []):
		var case: Dictionary = entry
		var sea: String = str(case["sea"])
		var wind_ms: float = float(case["s_ref_ms"])
		var expected: Dictionary = case["card"]
		var got: Dictionary = card.record(sea, wind_ms)
		var label: String = "%s at %.2f m/s" % [sea, wind_ms]
		for key: String in ["gybe_cost_s", "t90_s", "gybe_radius_m", "gybe_fall_share", "replane_s", "gybe_duration_s", "k_v", "delta_deg"]:
			assert_almost_eq(float(got[key]), float(expected[key]), 1e-4 * maxf(absf(float(expected[key])), 1.0), "%s: %s" % [label, key])
		var got_polar: Array = got["polar_fast5"]
		var want_polar: Array = expected["polar_fast5"]
		for w: int in 5:
			for a: int in 18:
				assert_almost_eq(float(got_polar[w][a]), float(want_polar[w][a]), 1e-5, "%s: polar %d %d" % [label, w, a])
		for a: int in 18:
			assert_almost_eq(float(got["twa_grid"][a]), float(expected["twa_grid"][a]), 1e-9)
