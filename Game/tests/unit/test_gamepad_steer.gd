extends GutTest
## The gamepad (GamepadSteer; backlog E07.S04, 1 December 2026): the left stick steers as A and D do,
## harder the further it is pushed; RB held with it is the short turn (as Shift); RT is the arms, pulling
## the sail in; LT is the body, hanging out; the right stick is the feet; A tacks or gybes with the stick
## choosing. The sticks are set by hand (from_input off), so no pad is needed.

const DT: float = 1.0 / 60.0


func after_each() -> void:
	for action: String in ["tack", "steer_sharp"]:
		Input.action_release(action)


func _pad() -> GamepadSteer:
	var pad: GamepadSteer = GamepadSteer.new()
	pad.from_input = false
	pad.connected = true
	return pad


func _telemetry(twa_deg: float) -> Telemetry:
	var t: Telemetry = Telemetry.new()
	t.twa_deg = twa_deg
	t.awa_deg = twa_deg
	t.sail_side = -1 if twa_deg >= 0.0 else 1
	return t


func _controller_with_pad() -> PlayerController:
	var controller: PlayerController = PlayerController.new()
	controller.pad = _pad()
	return controller


func test_the_dead_zone_is_round_and_the_throw_starts_again_from_nothing() -> void:
	assert_eq(GamepadSteer.shape_stick(Vector2(0.1, 0.05), 0.15), Vector2.ZERO, "inside the dead zone: the middle")
	assert_almost_eq(GamepadSteer.shape_stick(Vector2(1.0, 0.0), 0.15).x, 1.0, 1e-6, "the end of the throw is the end")
	assert_almost_eq(GamepadSteer.shape_stick(Vector2(0.2, 0.0), 0.15).x, 0.05 / 0.85, 1e-6, "just outside: a little, no jump")
	assert_almost_eq(GamepadSteer.shape_trigger(1.0), 1.0, 1e-6)
	assert_eq(GamepadSteer.shape_trigger(0.03), 0.0, "a resting trigger is let go")


func test_the_stick_turns_harder_the_further_and_full_lock_is_the_whole_turn() -> void:
	var pad: GamepadSteer = _pad()
	pad.left = Vector2(0.5, 0.0)
	pad.steer()
	assert_almost_eq(pad.turn, pow(0.5, GamepadSteer.TURN_EXPO), 1e-6, "half way: a third of the turn, for trimming the course")
	pad.left = Vector2(-1.0, 0.0)
	pad.steer()
	assert_almost_eq(pad.turn, -1.0, 1e-6, "full lock left: the whole turn of A")
	pad.left = Vector2(0.0, -1.0)
	pad.steer()
	assert_eq(pad.turn, 0.0, "forward and back do not steer")


func test_the_short_turn_is_rb_not_lb() -> void:
	var buttons: Array[int] = []
	for event: InputEvent in InputMap.action_get_events("steer_sharp"):
		if event is InputEventJoypadButton:
			buttons.append((event as InputEventJoypadButton).button_index)
	assert_eq(buttons, [JOY_BUTTON_RIGHT_SHOULDER] as Array[int], "RB held is the short turn (Max, 1 December 2026)")


func test_rb_with_the_stick_turns_shorter_and_full_lock_alone_does_not() -> void:
	var plain: PlayerController = _controller_with_pad()
	plain.pad.left = Vector2(-1.0, 0.0)  # bearing away on starboard tack: no head-up limit
	plain.update(_telemetry(90.0), SimControls.new(), DT)
	assert_almost_eq(plain.wanted_rate_dps, -plain.turn_rate_dps, 1e-3, "full lock alone: the plain turn rate")
	var short: PlayerController = _controller_with_pad()
	short.pad.left = Vector2(-1.0, 0.0)
	Input.action_press("steer_sharp")
	short.update(_telemetry(90.0), SimControls.new(), DT)
	assert_almost_eq(short.wanted_rate_dps, -short.turn_rate_dps * short.sharp_turn_factor, 1e-3, "with RB: the short turn")


func test_the_right_stick_holds_the_body_and_lets_it_go() -> void:
	var body: MouseBody = MouseBody.new()
	body.stick(Vector2(0.5, -0.3))
	assert_almost_eq(body.side, 0.5, 1e-6)
	assert_almost_eq(body.back, -0.3, 1e-6)
	body.stick(Vector2.ZERO)
	assert_eq(body.side, 0.0, "let go: the middle")
	assert_eq(body.back, 0.0)
	body.move(Vector2(30.0, 0.0))
	body.stick(Vector2.ZERO)
	assert_gt(body.side, 0.0, "a stick in the middle leaves the mouse's body alone")


# --- The arms (RT) and the body (LT) ------------------------------------------------------------------

func test_rt_pulls_the_sail_in_as_far_as_it_is_pressed_and_let_go_lets_it_out() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad_autopilot_share = 0.0  # the player's arms alone
	var controls: SimControls = SimControls.new()
	var t: Telemetry = _telemetry(90.0)
	controller.pad.arms = 0.7
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_almost_eq(controls.sheet, 0.7, 1e-3, "RT at 70 %: the sail 70 % in")
	controller.pad.arms = 0.0
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_almost_eq(controls.sheet, 0.0, 1e-3, "let go: the sail out")
	controller.pad.arms = 1.0
	controller.update(t, controls, DT)
	assert_lt(controls.sheet, 0.1, "at the arms' pace, not in one tick")


func test_the_hands_let_the_sail_slip_when_the_body_cannot_hold_it() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad_autopilot_share = 0.0
	var controls: SimControls = SimControls.new()
	var t: Telemetry = _telemetry(90.0)
	controller.pad.arms = 1.0
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_almost_eq(controls.sheet, 1.0, 1e-3)
	t.lean = 0.97  # the body out as far as its reach: the pull is more than it holds
	for i: int in int(0.5 / DT):
		controller.update(t, controls, DT)
	assert_lt(controls.sheet, 0.6, "the sail slips out of the hands")


func test_lt_puts_the_weight_to_the_back_and_let_go_is_the_sailors_own_trim() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad_autopilot_share = 0.0
	controller.body = MouseBody.new()
	var controls: SimControls = SimControls.new()
	controller.pad.body = 1.0
	controller.update(_telemetry(90.0), controls, DT)
	assert_almost_eq(controller.body.back, 1.0, 1e-6, "LT fully: all the weight to the back")
	assert_almost_eq(controls.feet_pitch_press, 1.0, 1e-6, "the feet press with it (the body hangs back, the nose lifts)")
	controller.pad.body = 0.5
	controller.update(_telemetry(90.0), controls, DT)
	assert_almost_eq(controller.body.back, 0.5, 1e-6, "by degrees")
	controller.pad.body = 0.0
	controller.update(_telemetry(90.0), controls, DT)
	assert_eq(controller.body.back, 0.0, "let go: the sailor's own trim")
	assert_almost_eq(controller.body.side, 0.0, 1e-6, "LT moves nothing sideways")


func test_lt_and_the_right_stick_add_up() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad_autopilot_share = 0.0
	controller.body = MouseBody.new()
	var controls: SimControls = SimControls.new()
	controller.pad.body = 0.5
	controller.pad.right = Vector2(0.4, -0.2)  # the stick a little toward the front foot, the toes
	controller.update(_telemetry(90.0), controls, DT)
	assert_almost_eq(controller.body.back, 0.3, 1e-6, "LT's back weight less the stick's front foot")
	assert_almost_eq(controller.body.side, 0.4, 1e-6, "the stick's toes")


func test_the_trim_meter_says_too_loose_and_too_tight() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad_autopilot_share = 0.0
	var controls: SimControls = SimControls.new()
	var t: Telemetry = _telemetry(60.0)
	t.aws_kt = 20.0
	controller.pad.arms = 0.05
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_lt(controller.sail_trim(t), -SailGauge.TRIM_RIGHT, "the sail nearly out on a close reach: too loose")
	assert_eq(SailGauge.trim_word(controller.sail_trim(t)), "pull in")
	controller.pad.arms = 1.0
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_gt(controller.sail_trim(t), SailGauge.TRIM_RIGHT, "fully in on a close reach: too tight")
	assert_eq(SailGauge.trim_word(controller.sail_trim(t)), "let out")
	assert_eq(SailGauge.trim_word(0.0), "right")
	controller.pad.connected = false
	assert_true(is_nan(controller.sail_trim(t)), "no pad: no meter")


# --- 20 % autopilot, 80 % player (Max, 1 December 2026) --------------------------------------------------

func test_the_sheet_is_eighty_percent_rt_and_twenty_the_autopilots() -> void:
	var controller: PlayerController = _controller_with_pad()
	assert_almost_eq(controller.pad_autopilot_share, 0.2, 1e-6, "Max's 20 % by default")
	var controls: SimControls = SimControls.new()
	var t: Telemetry = _telemetry(90.0)
	t.awa_deg = 45.0
	t.aws_kt = 20.0
	controller.pad.arms = 0.0
	for i: int in int(2.0 / DT):
		controller.update(t, controls, DT)
	var auto: float = controller._auto_sheet_now
	assert_gt(auto, 0.3, "the autopilot would have the sail well in on this reach")
	assert_almost_eq(controls.sheet, 0.2 * auto, 0.01, "RT let go: only the autopilot's fifth of its trim")
	controller.pad.arms = 1.0
	for i: int in int(1.0 / DT):
		controller.update(t, controls, DT)
	assert_almost_eq(controls.sheet, 0.8 + 0.2 * controller._auto_sheet_now, 0.01, "RT fully in: the player's 80 % and the autopilot's 20 %")


func test_the_weight_back_is_eighty_percent_lt_and_twenty_the_sailors_own_trim() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.pad.body = 1.0
	assert_almost_eq(controller.weight_back(), 0.8, 1e-6, "LT fully: 80 % of a full back foot, the sailor's own trim keeps its 20 %")
	controller.pad.body = 0.0
	assert_eq(controller.weight_back(), 0.0, "let go: the sailor's own trim")
	controller.pad.connected = false
	controller.pad.body = 1.0
	assert_eq(controller.weight_back(), 0.0, "no pad: nothing")


func test_the_reflex_near_a_fall_gets_only_the_autopilots_share() -> void:
	var eased: Array[float] = []
	for share: float in [1.0, 0.2]:
		var controller: PlayerController = _controller_with_pad()
		controller.pad_autopilot_share = share
		controller.reflex_on = true
		var controls: SimControls = SimControls.new()
		var t: Telemetry = _telemetry(90.0)
		t.awa_deg = 45.0
		t.aws_kt = 20.0
		t.speed_ms = 12.0  # the reflex works at speed (it fades out at walking pace)
		controller.pad.arms = 1.0
		controller.pad.body = 1.0
		for i: int in int(2.0 / DT):
			t.sheet = controls.sheet  # the sail where the hands put it, as the simulation reports it
			controller.update(t, controls, DT)
		var before: float = controls.sheet
		t.lee_fall_share = 0.9  # nearly pulled over
		for i: int in int(0.5 / DT):
			t.sheet = controls.sheet
			controller.update(t, controls, DT)
		eased.append(before - controls.sheet)
	assert_gt(eased[0], 0.05, "the reflex in full eases the sail near a fall")
	assert_lt(eased[1], eased[0] * 0.5, "with 20 %% autopilot it eases far less: %.3f against %.3f" % [eased[1], eased[0]])


func test_a_tack_is_the_auto_sheets_with_a_and_the_stick() -> void:
	var controls: SimControls = SimControls.new()
	var beam: Telemetry = _telemetry(90.0)
	var tacker: PlayerController = _controller_with_pad()
	tacker.update(beam, controls, DT)
	tacker.pad.left = Vector2(0.8, 0.0)
	Input.action_press("tack")
	tacker.update(beam, controls, DT)
	Input.action_release("tack")
	assert_eq(tacker.manoeuvre, PlayerController.Manoeuvre.TACK_HEADING_UP, "A with the stick toward the wind: a tack")
	assert_true(is_nan(tacker.sail_trim(beam)), "in the tack the auto-sheet trims (no meter)")
	var gyber: PlayerController = _controller_with_pad()
	gyber.update(beam, controls, DT)
	gyber.pad.left = Vector2(-0.8, 0.0)
	Input.action_press("tack")
	gyber.update(beam, controls, DT)
	Input.action_release("tack")
	assert_eq(gyber.manoeuvre, PlayerController.Manoeuvre.GYBE_BEARING_AWAY, "A with the stick away from the wind: a gybe")


func test_the_controller_turns_the_way_the_stick_says_by_degrees() -> void:
	var controller: PlayerController = _controller_with_pad()
	var controls: SimControls = SimControls.new()
	controller.pad.left = Vector2(0.6, 0.0)
	controller.update(_telemetry(90.0), controls, DT)
	assert_gt(controller.wanted_rate_dps, 0.0, "stick right: a right turn")
	controller.pad.left = Vector2(-0.6, 0.0)
	controller.update(_telemetry(90.0), controls, DT)
	assert_lt(controller.wanted_rate_dps, 0.0, "stick left: a left turn")
	assert_lt(absf(controller.wanted_rate_dps), controller.turn_rate_dps, "part of the throw, part of the rate")


func test_the_controller_moves_the_body_with_the_right_stick() -> void:
	var controller: PlayerController = _controller_with_pad()
	controller.body = MouseBody.new()
	var controls: SimControls = SimControls.new()
	controller.pad.right = Vector2(0.0, 0.8)
	controller.update(_telemetry(90.0), controls, DT)
	assert_almost_eq(controller.body.back, 0.8, 1e-6, "pulled back: the weight on the back foot")
	assert_almost_eq(controls.feet_pitch_press, 0.8, 1e-6, "the feet press with it")


func test_a_pad_that_is_not_connected_changes_nothing() -> void:
	var with_pad: PlayerController = _controller_with_pad()
	with_pad.pad.connected = false
	with_pad.pad.left = Vector2(1.0, 0.0)
	with_pad.pad.arms = 1.0
	var without: PlayerController = PlayerController.new()
	var a: SimControls = SimControls.new()
	var b: SimControls = SimControls.new()
	for i: int in 60:
		with_pad.update(_telemetry(90.0), a, DT)
		without.update(_telemetry(90.0), b, DT)
	assert_eq(with_pad.wanted_rate_dps, without.wanted_rate_dps, "the same turn")
	assert_eq(a.rake, b.rake, "the same rig")
	assert_eq(a.sheet, b.sheet, "the same sheet")


func test_a_gust_reaching_the_sail_taps_once() -> void:
	var pad: GamepadSteer = _pad()
	var taps: int = 0
	for i: int in int(5.0 / DT):
		taps += int(pad.gust_after(18.0, DT))
	assert_eq(taps, 0, "a steady wind: no tap")
	for i: int in int(2.0 / DT):
		taps += int(pad.gust_after(22.0, DT))
	assert_eq(taps, 1, "the wind 4 kt up: one tap, not one a frame")
	for i: int in int(10.0 / DT):
		taps += int(pad.gust_after(22.0, DT))
	assert_eq(taps, 1, "the gust going on: no more taps")
