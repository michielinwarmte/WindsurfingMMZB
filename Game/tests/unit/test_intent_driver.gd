extends GutTest
## The intent mode of the learned skipper's driver (LearnedSkipper.Driver with ActionMode.INTENT, SPEC.md
## section 7): each of the eight intents on the wanted angle, the hold and the gybe; the guards of "gybe now"
## (may_gybe); the per-tick behaviour of 7.2 (the clocks, the steering, the gybe asked for only above
## 102 degrees and only every 3 s, a gybe not begun in 10 s dropped); and that no intent can take the board
## up through the wind.

const DT: float = 1.0 / 60.0
const HEAD_UP_5: int = TacticsObservation.Intent.HEAD_UP_5
const HEAD_UP_15: int = TacticsObservation.Intent.HEAD_UP_15
const BEAR_AWAY_5: int = TacticsObservation.Intent.BEAR_AWAY_5
const BEAR_AWAY_15: int = TacticsObservation.Intent.BEAR_AWAY_15
const GYBE_NOW: int = TacticsObservation.Intent.GYBE_NOW
const HOLD_BACK: int = TacticsObservation.Intent.HOLD_BACK
const FULL_POWER: int = TacticsObservation.Intent.FULL_POWER
const HOLD: int = TacticsObservation.Intent.HOLD


func _driver() -> LearnedSkipper.Driver:
	return LearnedSkipper.Driver.new(AiHands.new(), LearnedSkipper.ActionMode.INTENT)


## A board with the wind `twa_deg` off its bow (positive: from starboard), sailing.
func _telemetry(twa_deg: float) -> Telemetry:
	var t: Telemetry = Telemetry.new()
	t.twa_deg = twa_deg
	t.sailor_state = WindsurferSim.SailorState.SAILING
	return t


## Seconds of ticks with the driver steering and the board where it is.
func _tick(driver: LearnedSkipper.Driver, t: Telemetry, seconds: float, in_manoeuvre: bool = false) -> void:
	for k: int in roundi(seconds / DT):
		driver.steer(t, in_manoeuvre, DT)


# ---------------------------------------------------------------- the intents

func test_the_first_decision_takes_the_angle_the_board_sails_at_within_the_limits() -> void:
	for case: Array in [[70.0, 70.0], [20.0, 40.0], [170.0, 165.0], [-110.0, 110.0]]:
		var driver: LearnedSkipper.Driver = _driver()
		driver.decide_intent(HOLD, _telemetry(case[0]), false)
		assert_almost_eq(driver.wanted_off_deg, case[1], 1e-9, "wind angle %s" % str(case[0]))
		assert_almost_eq(driver.after_gybe_off_deg, case[1], 1e-9)


func test_head_up_and_bear_away_step_the_wanted_angle_and_stop_at_the_limits() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var t: Telemetry = _telemetry(100.0)
	driver.decide_intent(HOLD, t, false)
	assert_eq(driver.wanted_off_deg, 100.0)
	driver.decide_intent(HEAD_UP_5, t, false)
	assert_eq(driver.wanted_off_deg, 95.0)
	driver.decide_intent(HEAD_UP_15, t, false)
	assert_eq(driver.wanted_off_deg, 80.0)
	driver.decide_intent(BEAR_AWAY_5, t, false)
	assert_eq(driver.wanted_off_deg, 85.0)
	driver.decide_intent(BEAR_AWAY_15, t, false)
	assert_eq(driver.wanted_off_deg, 100.0)
	driver.decide_intent(HOLD, t, false)
	assert_eq(driver.wanted_off_deg, 100.0, "hold changes nothing")
	for k: int in 20:
		driver.decide_intent(HEAD_UP_15, t, false)
	assert_eq(driver.wanted_off_deg, 40.0, "never closer to the wind than 40 degrees")
	for k: int in 20:
		driver.decide_intent(BEAR_AWAY_15, t, false)
	assert_eq(driver.wanted_off_deg, 165.0, "never deeper than 165 degrees")
	assert_eq(driver.hands.sheet, 0.0, "the sheet is always the auto-sheet's")
	assert_true(is_nan(driver.hands.push), "and the push the pilot's own margin")


func test_the_hands_steer_for_the_wanted_angle_on_both_tacks() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	driver.decide_intent(HOLD, _telemetry(90.0), false)
	driver.decide_intent(HEAD_UP_15, _telemetry(90.0), false)  # wanted 75
	driver.steer(_telemetry(90.0), false, DT)
	assert_eq(driver.hands.steer, 0.75, "starboard tack, 15 degrees too far off: three quarters of a stick, to starboard (heading up)")
	driver.steer(_telemetry(-90.0), false, DT)
	assert_eq(driver.hands.steer, -0.75, "port tack: the other way")
	driver.steer(_telemetry(76.0), false, DT)
	assert_eq(driver.hands.steer, 0.0, "within the dead band the stick is let go")
	driver.steer(_telemetry(60.0), false, DT)
	assert_true(driver.hands.steer < 0.0, "too close to the wind: bear away")


func test_hold_back_and_full_power_set_the_hands_hold_speed() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var t: Telemetry = _telemetry(100.0)
	driver.decide_intent(HOLD_BACK, t, false)
	assert_true(driver.holding)
	assert_eq(driver.hands.hold_speed_ms, 3.0, "3 m/s by default")
	driver.decide_intent(HEAD_UP_5, t, false)
	assert_true(driver.holding, "it holds until full power")
	assert_eq(driver.hands.hold_speed_ms, 3.0)
	driver.decide_intent(FULL_POWER, t, false)
	assert_false(driver.holding)
	assert_eq(driver.hands.hold_speed_ms, 0.0)
	driver.hold_speed_ms = 2.5  # the brain's note
	driver.decide_intent(HOLD_BACK, t, false)
	assert_eq(driver.hands.hold_speed_ms, 2.5)


func test_the_highest_output_is_the_intent_and_a_tie_goes_to_the_lower_index() -> void:
	assert_eq(LearnedSkipper.intent_of(PackedFloat32Array([0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8])), 7)
	assert_eq(LearnedSkipper.intent_of(PackedFloat32Array([0.0, 0.5, 0.9, 0.9, 0.2, 0.0, 0.0, 0.0])), 2)
	assert_eq(LearnedSkipper.intent_of(PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])), 0)
	var driver: LearnedSkipper.Driver = _driver()
	driver.decide(PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0]), false, _telemetry(100.0))
	assert_true(driver.holding, "decide() takes the highest output")
	driver.decide(PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0]), false, _telemetry(100.0))
	assert_false(driver.holding)


# ---------------------------------------------------------------- may_gybe

func test_the_guards_of_gybe_now() -> void:
	var t: Telemetry = _telemetry(90.0)
	var driver: LearnedSkipper.Driver = _driver()
	assert_true(driver.may_gybe(t, false), "a fresh driver may")
	assert_false(driver.may_gybe(t, true), "not in a manoeuvre")
	driver.since_manoeuvre_s = 5.9
	assert_false(driver.may_gybe(t, false), "not within the 6 s after a manoeuvre")
	driver.since_manoeuvre_s = 6.0
	assert_true(driver.may_gybe(t, false))
	driver.since_tack_request_s = 2.9
	assert_false(driver.may_gybe(t, false), "not within 3 s of the last request")
	driver.since_tack_request_s = 3.0
	assert_true(driver.may_gybe(t, false))
	t.sailor_state = WindsurferSim.SailorState.FALLEN
	assert_false(driver.may_gybe(t, false), "not in the water")
	t.sailor_state = WindsurferSim.SailorState.SAILING
	driver.decide_intent(GYBE_NOW, t, false)
	assert_true(driver.gybe_pending)
	assert_false(driver.may_gybe(t, false), "not with one already asked for")
	var record: Dictionary = driver.record(t, false)
	assert_false(record["may_gybe"])
	assert_true(record["gybe_pending"])
	assert_true(record["in_gybe_sequence"])


func test_a_gybe_now_that_the_guards_forbid_is_ignored() -> void:
	var t: Telemetry = _telemetry(90.0)
	var driver: LearnedSkipper.Driver = _driver()
	driver.decide_intent(HOLD, t, false)
	driver.since_manoeuvre_s = 2.0
	driver.decide_intent(GYBE_NOW, t, false)
	assert_false(driver.gybe_pending)
	assert_eq(driver.wanted_off_deg, 90.0, "and the bear-away is not made either")
	driver.since_manoeuvre_s = 100.0
	driver.decide_intent(GYBE_NOW, t, true)
	assert_false(driver.gybe_pending, "nor in a manoeuvre")


func test_gybe_now_remembers_the_wanted_angle_and_bears_away_to_105_first() -> void:
	var t: Telemetry = _telemetry(90.0)
	var driver: LearnedSkipper.Driver = _driver()
	driver.decide_intent(HOLD, t, false)
	driver.decide_intent(GYBE_NOW, t, false)
	assert_true(driver.gybe_pending)
	assert_eq(driver.after_gybe_off_deg, 90.0, "the angle it will sail on the new tack")
	assert_eq(driver.wanted_off_deg, 105.0, "first the bear-away")
	# Already further off the wind than 105: no bear-away.
	var deep: LearnedSkipper.Driver = _driver()
	var t_deep: Telemetry = _telemetry(130.0)
	deep.decide_intent(HOLD, t_deep, false)
	deep.decide_intent(GYBE_NOW, t_deep, false)
	assert_eq(deep.wanted_off_deg, 130.0)
	assert_eq(deep.after_gybe_off_deg, 130.0)


func test_steps_during_a_gybe_change_the_angle_after_it_not_the_bear_away() -> void:
	var t: Telemetry = _telemetry(90.0)
	var driver: LearnedSkipper.Driver = _driver()
	driver.decide_intent(HOLD, t, false)
	driver.decide_intent(GYBE_NOW, t, false)
	driver.decide_intent(HEAD_UP_15, t, false)
	assert_eq(driver.wanted_off_deg, 105.0, "the bear-away stays")
	assert_eq(driver.after_gybe_off_deg, 75.0)
	driver.decide_intent(BEAR_AWAY_5, t, true)  # now in the manoeuvre
	assert_eq(driver.after_gybe_off_deg, 80.0)
	for k: int in 20:
		driver.decide_intent(HEAD_UP_15, t, true)
	assert_eq(driver.after_gybe_off_deg, 40.0, "the limits hold there too")


# ---------------------------------------------------------------- the gybe over the ticks

func test_the_gybe_is_asked_only_above_102_degrees_and_then_once_every_3_s() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(90.0)
	driver.decide_intent(HOLD, board, false)
	driver.decide_intent(GYBE_NOW, board, false)
	_tick(driver, board, 1.0)
	assert_false(driver.hands.tack, "at 90 degrees: not yet")
	assert_true(driver.hands.steer < 0.0 or driver.hands.steer > 0.0, "it steers for 105 meanwhile")
	board.twa_deg = 102.0
	_tick(driver, board, 0.5)
	assert_false(driver.hands.tack, "102 is not above 102")
	board.twa_deg = 102.5
	driver.steer(board, false, DT)
	assert_true(driver.hands.tack, "above 102: asked")
	assert_eq(driver.hands.steer, 0.0, "and the stick is let go")
	driver.hands.tack = false  # the controller took it, but the manoeuvre has not begun
	_tick(driver, board, 2.5)
	assert_false(driver.hands.tack, "not again within 3 s")
	_tick(driver, board, 0.6)
	assert_true(driver.hands.tack, "again after 3 s while it has not begun")


func test_a_gybe_that_ends_hands_back_the_angle_it_was_going_to_sail() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(90.0)
	driver.decide_intent(HOLD, board, false)
	driver.decide_intent(GYBE_NOW, board, false)
	board.twa_deg = 110.0
	driver.steer(board, false, DT)
	assert_true(driver.hands.tack)
	driver.hands.tack = false
	# The controller gybes: the driver lets the stick go and waits.
	board.twa_deg = 150.0
	_tick(driver, board, 3.0, true)
	assert_eq(driver.hands.steer, 0.0, "in a manoeuvre the controller turns by itself")
	assert_true(driver.gybe_pending, "the gybe is still on")
	assert_eq(driver.wanted_off_deg, 105.0)
	# It ends, on the other tack, at 118 degrees: back to the angle it was going to sail (90), steering for it.
	board.twa_deg = -118.0
	driver.steer(board, false, DT)
	assert_false(driver.gybe_pending)
	assert_eq(driver.wanted_off_deg, 90.0)
	assert_true(driver.hands.steer != 0.0, "and it steers for it at once (head up on the new, port tack)")
	assert_eq(driver.since_manoeuvre_s, DT, "the clock since the manoeuvre starts again")
	assert_false(driver.may_gybe(board, false), "no new gybe within the 6 s")
	_tick(driver, board, 6.0)
	assert_true(driver.may_gybe(board, false))


func test_a_gybe_not_begun_within_10_s_is_dropped_and_the_angle_goes_back() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(90.0)  # the board never gets above 102
	driver.decide_intent(HOLD, board, false)
	driver.decide_intent(GYBE_NOW, board, false)
	_tick(driver, board, 9.5)
	assert_true(driver.gybe_pending)
	assert_eq(driver.wanted_off_deg, 105.0)
	_tick(driver, board, 1.0)
	assert_false(driver.gybe_pending, "after 10 s: dropped")
	assert_eq(driver.wanted_off_deg, 90.0, "and the angle it had before")
	assert_false(driver.hands.tack, "no gybe was ever asked")


func test_a_board_in_the_water_drops_the_gybe_asked_for() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(90.0)
	driver.decide_intent(HOLD, board, false)
	driver.decide_intent(GYBE_NOW, board, false)
	driver.drop_pending()
	assert_false(driver.gybe_pending)
	assert_eq(driver.wanted_off_deg, 90.0)
	# The hand-over lets everything go.
	driver.decide_intent(HOLD_BACK, board, false)
	driver.decide_intent(GYBE_NOW, board, false)
	driver.hands.steer = 0.7
	driver.hands.tack = true
	driver.release()
	assert_false(driver.holding)
	assert_false(driver.gybe_pending)
	assert_eq(driver.hands.hold_speed_ms, 0.0)
	assert_eq(driver.hands.steer, 0.0)
	assert_false(driver.hands.tack)


func test_the_clocks_run_while_the_board_sails() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(90.0)
	driver.since_tack_request_s = 0.0
	driver.since_manoeuvre_s = 0.0
	_tick(driver, board, 2.0)
	assert_almost_eq(driver.since_tack_request_s, 2.0, 0.02)
	assert_almost_eq(driver.since_manoeuvre_s, 2.0, 0.02)
	_tick(driver, board, 1.0, true)
	assert_eq(driver.since_manoeuvre_s, 0.0, "in a manoeuvre it is held at 0")
	assert_almost_eq(driver.since_tack_request_s, 3.0, 0.03)


func test_before_the_first_decision_the_wanted_angle_the_brain_sees_is_where_the_board_is() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var record: Dictionary = driver.record(_telemetry(20.0), false)
	assert_eq(record["wanted_off_deg"], 40.0, "kept within the limits")
	record = driver.record(_telemetry(75.0), false)
	assert_eq(record["wanted_off_deg"], 75.0)
	assert_false(record["holding"])
	assert_true(record["may_gybe"])
	# And nothing is steered before the first decision.
	driver.steer(_telemetry(75.0), false, DT)
	assert_eq(driver.hands.steer, 0.0)


func test_no_string_of_intents_takes_the_board_through_the_wind() -> void:
	# 3000 random decisions on random boards: the wanted angle stays within 40 and 165 degrees, and a tack or gybe
	# is only ever asked of the controller above 100 degrees off the wind (where it always gybes).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var driver: LearnedSkipper.Driver = _driver()
	var board: Telemetry = _telemetry(80.0)
	var asked: int = 0
	for k: int in 3000:
		board.twa_deg = rng.randf_range(-179.0, 179.0)
		var in_manoeuvre: bool = rng.randf() < 0.1
		driver.decide_intent(rng.randi_range(0, 7), board, in_manoeuvre)
		assert_true(driver.wanted_off_deg >= 40.0 and driver.wanted_off_deg <= 165.0, "wanted %.1f" % driver.wanted_off_deg)
		assert_true(driver.after_gybe_off_deg >= 40.0 and driver.after_gybe_off_deg <= 165.0)
		for t: int in 5:
			driver.since_manoeuvre_s += 1.0
			driver.hands.tack = false
			driver.steer(board, in_manoeuvre, 1.0)
			if driver.hands.tack:
				asked += 1
				assert_true(absf(board.twa_deg) > LearnedSkipper.GYBE_ASK_ABOVE_DEG - 1e-9, "asked at %.1f degrees" % board.twa_deg)
	assert_true(asked > 0, "some gybes were asked (%d)" % asked)


# ---------------------------------------------------------------- the shore look-out (session 9)

## A lake with land to the east: the open water ends 60 m ahead on every heading from north to just short of south
## (0 to 179 degrees), and is open on the others.
class EastShore extends ShoreLookout:
	var escape_deg: float = 200.0

	func water_ahead_m(_from: Vector2, heading_deg: float, look_m: float) -> float:
		return 60.0 if fposmod(heading_deg, 360.0) < 180.0 else look_m

	func most_open_heading_deg(_from: Vector2) -> float:
		return escape_deg


## Land all round: no heading has more than 10 m of water.
class NoWaterShore extends ShoreLookout:
	func water_ahead_m(_from: Vector2, _heading_deg: float, _look_m: float) -> float:
		return 10.0

	func most_open_heading_deg(_from: Vector2) -> float:
		return 200.0


## A board with the wind from the west on starboard tack, `twa_deg` off the wind, sailing at `heading_deg`.
func _board_near_shore(twa_deg: float, heading_deg: float) -> Telemetry:
	var t: Telemetry = _telemetry(twa_deg)
	t.wind_from_bearing_deg = 270.0
	t.heading_deg = heading_deg
	t.speed_ms = 10.0
	return t


func test_the_shore_look_out_does_nothing_without_a_shore_or_in_a_manoeuvre_or_with_water_ahead() -> void:
	var driver: LearnedSkipper.Driver = _driver()
	var t: Telemetry = _board_near_shore(100.0, 170.0)
	driver.hands.steer = 0.25
	assert_false(driver.keep_off_the_shore(t, null, false), "open water: no shore")
	assert_false(driver.keep_off_the_shore(t, EastShore.new(), true), "a manoeuvre under way")
	assert_false(driver.keep_off_the_shore(_board_near_shore(100.0, 250.0), EastShore.new(), false), "open water ahead")
	assert_eq(driver.hands.steer, 0.25, "the hands were not touched")


func test_the_shore_look_out_heads_up_to_the_angle_with_water_ahead() -> void:
	# Heading 170 (south-south-east) has the shore 60 m ahead; 180 and beyond is open: it heads up from 100 to 90 degrees.
	var driver: LearnedSkipper.Driver = _driver()
	var t: Telemetry = _board_near_shore(100.0, 170.0)
	assert_true(driver.keep_off_the_shore(t, EastShore.new(), false))
	assert_almost_eq(driver.hands.steer, 0.5, 1e-6, "10 degrees of error on the 20 degree stick, heading up")


func test_the_shore_look_out_at_the_edge_heads_for_the_most_open_water() -> void:
	# No water ahead on any heading: the most open water lies at 200 degrees, 70 degrees off the wind: full stick up.
	var driver: LearnedSkipper.Driver = _driver()
	var t: Telemetry = _board_near_shore(100.0, 170.0)
	assert_true(driver.keep_off_the_shore(t, NoWaterShore.new(), false))
	assert_eq(driver.hands.steer, 1.0)
