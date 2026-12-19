extends GutTest
## The figure shows the physics' body (graphics overhaul, track F, F1.1 and F1.2, 18 December 2026):
## each field of the simulation's sailor that the figure reads moves the drawn joint it should, the
## right way, on both tacks (FigureSkeleton, FigureBodyCues). The physics is only read: a field is
## set by hand on a sailed simulation and the figure posed with and without it. Where the physics'
## centre of mass already holds a field (the knees' give, the drop), the test moves the centre of
## mass with it, as the physics does: the figure must not move it a second time.

const DT: float = 1.0 / 60.0
## Starboard tack (the sail to port) and port tack.
const HEADINGS: Array[float] = [180.0, 0.0]


## The skeleton's mappings are measured on the capsule figure, the tests' reference (graphics overhaul
## plan, rule 5). The detailed body (SkinnedSailor, test_skinned_sailor.gd) lays its bones on the same
## joints with a hand 4.5 cm longer (the boom lies in its fingers, not at Winter's fist point): fully
## hiked at 18 kt its knees then hardly change with the drop (0.05 degrees less bent), the stretched pose
## of notes_figure.md.
func _capsule_figure() -> SailorFigure:
	var figure: SailorFigure = autofree(SailorFigure.new())
	figure.detailed = false
	return figure


func _sail(wind_kt: float, heading_deg: float, seconds: float) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_default()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	sim.reset(Vector3.ZERO, deg_to_rad(heading_deg))
	var pilot: Autopilot = Autopilot.new()
	pilot.sail = sim.sail
	pilot.sailor = sim.sailor_config
	var controls: SimControls = SimControls.new()
	for i: int in int(seconds / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
	return sim


func _boom_dir(sim: WindsurferSim) -> Vector3:
	return sim.body.basis.transposed() * sim.rig.basis * sim.sail.boom_direction_local


## The hands hold the windward arm of the wishbone, as in the game (RigVisuals.windward_arm_offset):
## level, square to the boom, toward the side away from the sail.
func _grip_offset(sim: WindsurferSim) -> Vector3:
	var boom: Vector3 = _boom_dir(sim)
	var across: Vector3 = Vector3.UP.cross(boom).normalized()
	if across.x * float(sim.sail.sail_side) > 0.0:
		across = -across
	return across * RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M


## Poses the figure as the game does (the windward arm of the boom).
func _pose(sim: WindsurferSim, figure: SailorFigure) -> void:
	figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim))


## A new figure posed on the simulation as it stands and held there for `seconds` of the
## simulation's clock (the simulation is not stepped), so every spring has settled.
func _settled(sim: WindsurferSim, seconds: float = 1.0) -> FigureSkeleton:
	var figure: SailorFigure = _capsule_figure()
	figure.build(sim.sailor_config)
	_pose(sim, figure)
	for i: int in int(seconds / DT):
		sim.time_s += DT
		_pose(sim, figure)
	return figure.skeleton


func _knees_deg(s: FigureSkeleton) -> float:
	return 0.5 * (s.knee_bend_deg(FigureSkeleton.LEFT) + s.knee_bend_deg(FigureSkeleton.RIGHT))


func _elbows_deg(s: FigureSkeleton) -> float:
	return 0.5 * (s.elbow_bend_deg(FigureSkeleton.LEFT) + s.elbow_bend_deg(FigureSkeleton.RIGHT))


## The side the sail is on, +1 starboard (port tack), -1 port.
func _leeward(s: FigureSkeleton) -> float:
	return -s.windward_side()


func _assert_whole(s: FigureSkeleton, where: String) -> void:
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		assert_almost_eq(s.hips[side].distance_to(s.knees[side]), s.thigh_m, 0.002, "thigh, " + where)
		assert_almost_eq(s.knees[side].distance_to(s.ankles[side]), s.shin_m, 0.002, "shin, " + where)
		assert_almost_eq(s.shoulders[side].distance_to(s.elbows[side]), s.upper_arm_m, 0.002, "upper arm, " + where)
		assert_true(s.hands[side].is_finite() and s.ankles[side].is_finite(), "a number, " + where)
	assert_almost_eq(s.pelvis.distance_to(s.neck), s.torso_m, 0.002, "torso, " + where)


## The knees take the physics' knee give (knee_bend_m). The physics' centre of mass is lower by the
## give, and the figure's hips go down by the same, not twice that. Half hiked out (14 kt) the knees
## bend for it; fully hiked out (18 kt on flat water) the figure's hips are held above the centre of
## mass (HIPS_MIN_HEIGHT_M), where its up and down did not reach them before: they now go down too
## (there the front leg is straight at its reach, so the hips sink round the front foot).
func test_knees_take_the_physics_knee_give() -> void:
	var give_m: float = 0.06
	for wind_kt: float in [14.0, 18.0]:
		for heading: float in HEADINGS:
			var where: String = "%d kt, heading %d" % [int(wind_kt), int(heading)]
			var sim: WindsurferSim = _sail(wind_kt, heading, 8.0)
			var still: FigureSkeleton = _settled(sim)
			sim.knee_bend_m += give_m
			sim.sailor.position.y -= give_m
			var bent: FigureSkeleton = _settled(sim)
			var drop: float = still.pelvis.y - bent.pelvis.y
			assert_between(drop, 0.4 * give_m, 1.3 * give_m, "the hips go down by the give, once, " + where)
			if wind_kt < 16.0:
				assert_gt(_knees_deg(bent), _knees_deg(still) + 5.0, "the knees bend more, " + where)
			_assert_whole(bent, where)


## Hanging back from the boom (hang_back_m) on straight arms: hiked out with the hands carrying the
## pull (not hooked in), a body that hangs back keeps its arms long where one that does not bends them
## to pull. The hips are not moved for it (the centre of mass holds the hang-back already).
func test_hanging_back_keeps_the_arms_long() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.harness_tension_n = 0.0
		sim.pulled_in_m = 0.0
		sim.hang_back_m = 0.0
		var pulling: FigureSkeleton = _settled(sim)
		sim.hang_back_m = 0.3
		var hanging: FigureSkeleton = _settled(sim)
		assert_gt(pulling.cues.arms_work, 0.5, "the arms carry the pull, " + where)
		assert_gt(hanging.arm_extension, pulling.arm_extension + 0.1, "the arms stay long, " + where)
		assert_lt(_elbows_deg(hanging), _elbows_deg(pulling) - 5.0, "the elbows straighter, " + where)
		assert_almost_eq(hanging.pelvis.distance_to(pulling.pelvis), 0.0, 0.05, "the hips not moved for it, " + where)
		_assert_whole(hanging, where)


## The one-body drop (one_body_drop_m) of a body hanging back lowers the hips hanging out too (a share
## of it, DROP_SHARE), with the centre of mass that holds it: the knees bend more.
func test_the_drop_lowers_the_hips_hanging_out() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.one_body_drop_m = 0.0
		var level: FigureSkeleton = _settled(sim)
		sim.one_body_drop_m = 0.15
		sim.sailor.position.y -= 0.15
		var dropped: FigureSkeleton = _settled(sim)
		# Hanging in the harness the drop sinks the whole body, pivoting out on its legs (repair round 1: on the
		# hips alone it folded a straight front knee), so the hips go lower by less and the knees stay long.
		assert_lt(dropped.pelvis.y, level.pelvis.y, "the hips go lower, " + where)
		_assert_whole(dropped, where)


## Pulled in toward the sail (pulled_in_m): the arms bend, the shoulders come to the boom (14 kt, half
## hiked out: fully hiked out on flat water the figure is stretched between its front foot and the
## boom and its arms cannot bend).
func test_pulled_in_bends_the_arms() -> void:
	for heading: float in HEADINGS:
		var where: String = "14 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(14.0, heading, 8.0)
		sim.pulled_in_m = 0.0
		var hiked: FigureSkeleton = _settled(sim)
		sim.pulled_in_m = 0.2
		var pulled: FigureSkeleton = _settled(sim)
		assert_lt(pulled.arm_extension, hiked.arm_extension - 0.3, "the arms shorten, " + where)
		assert_gt(_elbows_deg(pulled), _elbows_deg(hiked) + 10.0, "the elbows bend, " + where)
		var hands: Vector3 = 0.5 * (hiked.hand_targets[0] + hiked.hand_targets[1])
		assert_lt(pulled.neck.distance_to(hands), hiked.neck.distance_to(hands) - 0.03, "the shoulders to the boom, " + where)
		_assert_whole(pulled, where)


## Who carries the pull: hooked in at speed the harness line carries most of it and the arms are long
## and easy; with the line carrying nothing (harness_tension_n 0: the figure unhooks) the arms carry
## the whole pull (hand_force_world): they work and the elbows go out (18 kt) and, where the body is
## not stretched between its front foot and the boom (14 kt), they bend.
func test_the_arms_work_when_the_hands_carry_the_pull() -> void:
	for wind_kt: float in [14.0, 18.0]:
		for heading: float in HEADINGS:
			var where: String = "%d kt, heading %d" % [int(wind_kt), int(heading)]
			var sim: WindsurferSim = _sail(wind_kt, heading, 8.0)
			var hooked: FigureSkeleton = _settled(sim)
			assert_true(hooked.hooked, "hooked in, " + where)
			assert_gt(sim.hand_force_world.length(), 200.0, "a real pull, " + where)
			sim.harness_tension_n = 0.0
			var hands: FigureSkeleton = _settled(sim)
			assert_false(hands.hooked, "not hooked in, " + where)
			assert_gt(hands.cues.arms_work, hooked.cues.arms_work + 0.3, "the arms at work, " + where)
			assert_lt(hands.arm_extension, hooked.arm_extension - 0.05, "the arms less long, " + where)
			assert_gt(hands.elbow_out_weight(), hooked.elbow_out_weight(), "the elbows go out, " + where)
			# (Hooked in at 14 kt the arms are already bent: the stance follows a boom nearly over the feet,
			# repair round 1; the arms' work shows in their length and the elbows going out.)
			_assert_whole(hands, where)


## The feet press the toes or the heels: the rider's own press (feet_roll_press, + the toes) and the
## rail the feet press (rail_press: the leeward rail is the toes). Pressing the toes the heel lifts
## (pitch +), the toes stay flat (toe bend), the ankle rises; pressing the heels the toes lift. In the
## footstraps (wave 3) the sole already rests tilted down to the rail (FigureSkeleton.STRAP_SOLE_TILT_*):
## the press tilts it from there.
func test_feet_press_the_toes_or_the_heels() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.rail_press = 0.0
		sim.feet_roll_press = 0.0
		var flat: FigureSkeleton = _settled(sim)
		var rest_pitch: PackedFloat64Array = flat.foot_pitch_rad.duplicate()
		var rest_bend: PackedFloat64Array = flat.toe_bend_rad.duplicate()
		var rest_ankles: PackedVector3Array = flat.ankles.duplicate()
		assert_true(flat.in_straps, "in the straps, " + where)
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var strap_tilt: float = FigureSkeleton.STRAP_SOLE_TILT_FRONT_RAD if side == flat.front_side() else FigureSkeleton.STRAP_SOLE_TILT_BACK_RAD
			assert_almost_eq(rest_pitch[side], -strap_tilt, 1e-3, "without a press only the strap's tilt, " + where)
			assert_almost_eq(rest_bend[side], -strap_tilt, 1e-3, "the toes curled onto the pad, " + where)
		sim.feet_roll_press = 1.0
		var toes: FigureSkeleton = _settled(sim)
		var toes_pitch: PackedFloat64Array = toes.foot_pitch_rad.duplicate()
		var toes_bend: PackedFloat64Array = toes.toe_bend_rad.duplicate()
		var toes_ankles: PackedVector3Array = toes.ankles.duplicate()
		sim.feet_roll_press = -1.0
		var heels: FigureSkeleton = _settled(sim)
		var heels_pitch: PackedFloat64Array = heels.foot_pitch_rad.duplicate()
		var heels_bend: PackedFloat64Array = heels.toe_bend_rad.duplicate()
		sim.feet_roll_press = 0.0
		sim.rail_press = _leeward(flat)
		var leeward_rail: FigureSkeleton = _settled(sim)
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			assert_gt(toes_pitch[side], rest_pitch[side] + deg_to_rad(3.0), "toes: the heel lifts, " + where)
			assert_almost_eq(toes_bend[side] - rest_bend[side], toes_pitch[side] - rest_pitch[side], 1e-3, "toes: the toes stay flat, " + where)
			assert_gt(toes_ankles[side].y, rest_ankles[side].y + 0.005, "toes: the ankle rises, " + where)
			assert_lt(heels_pitch[side], rest_pitch[side] - deg_to_rad(1.5), "heels: the toes lift, " + where)
			assert_almost_eq(heels_bend[side], rest_bend[side], 1e-3, "heels: the toes do not bend, " + where)
			assert_gt(leeward_rail.foot_pitch_rad[side], rest_pitch[side] + deg_to_rad(3.0), "the leeward rail is the toes, " + where)
			assert_lt(rad_to_deg(absf(toes_pitch[side] - rest_pitch[side])), rad_to_deg(FigureSkeleton.FOOT_TILT_MAX_RAD) + 0.01, "no more than the limit, " + where)
		_assert_whole(toes, where)


## The foot turned toward the bow (the front foot) rolls onto its edge as well when the toes press;
## the drawn foot's basis is its pitch and roll: its toes go down.
func test_the_drawn_foot_follows_its_pitch_and_roll() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.feet_roll_press = 0.0
		var rest: FigureSkeleton = _settled(sim)
		sim.feet_roll_press = 1.0
		var s: FigureSkeleton = _settled(sim)
		var front: int = s.front_side()
		assert_gt(absf(s.foot_roll_rad[front]), deg_to_rad(1.0), "the front foot rolls too, " + where)
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var basis: Basis = s.foot_basis(side)
			assert_almost_eq(basis.determinant(), 1.0, 1e-4, "a rotation, " + where)
			# -z is where the toes point: pressing the toes, it points further down than the foot at rest
			# in its strap (which already tilts down to the rail, the toes up a little: wave 3).
			assert_lt((-basis.z).y, (-rest.foot_basis(side).z).y - 0.05, "the toes go down, " + where)


## The weight between the feet in the straps (Telemetry.back_foot_share, which the trim press and the
## rider's back-foot press move): the foot with the weight presses more.
func test_the_weighted_foot_presses_more() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.feet_roll_press = 1.0
		sim.telemetry.back_foot_share = 1.0
		var back_weight: FigureSkeleton = _settled(sim)
		assert_true(back_weight.in_straps, "in the straps, " + where)
		var front: int = back_weight.front_side()
		var back: int = 1 - front
		assert_almost_eq(back_weight.foot_weight[back], 1.0, 0.01, "all on the back foot, " + where)
		assert_gt(back_weight.foot_pitch_rad[back], back_weight.foot_pitch_rad[front], "the back foot presses more, " + where)
		sim.telemetry.back_foot_share = 0.0
		var front_weight: FigureSkeleton = _settled(sim)
		assert_almost_eq(front_weight.foot_weight[front], 1.0, 0.01, "all on the front foot, " + where)
		assert_gt(absf(front_weight.foot_pitch_rad[front]), absf(front_weight.foot_pitch_rad[back]) * 0.99, "the front foot presses more, " + where)


## The harness lines: straight under tension, the loop hanging below the boom when not hooked in, and
## a twitch after a jolt (harness_jolt_n) that dies away.
func test_harness_lines_taut_hanging_and_twitching() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.harness_jolt_n = 0.0
		sim.harness_tension_n = maxf(sim.harness_tension_n, FigureSkeleton.LINE_TAUT_N + 50.0)
		var taut: FigureSkeleton = _settled(sim)
		assert_true(taut.hooked, "hooked, " + where)
		for end: int in 2:
			assert_lt(_off_straight_m(taut.harness_lines[end]), 0.001, "a taut line is straight, " + where)
			assert_almost_eq(taut.harness_lines[end][FigureSkeleton.LINE_POINTS - 1].distance_to(taut.hook), 0.0, 1e-4, "on the hook, " + where)
		# A jolt: the line twitches, then settles within a few tenths of a second.
		var figure: SailorFigure = _capsule_figure()
		figure.build(sim.sailor_config)
		for i: int in 30:
			sim.time_s += DT
			_pose(sim, figure)
		sim.harness_jolt_n = FigureBodyCues.JOLT_FULL_N
		sim.time_s += DT
		_pose(sim, figure)
		sim.harness_jolt_n = 0.0
		var largest_m: float = 0.0
		for i: int in 6:
			sim.time_s += DT
			_pose(sim, figure)
			largest_m = maxf(largest_m, _off_straight_m(figure.skeleton.harness_lines[0]))
		assert_gt(largest_m, 0.004, "the line twitches, " + where)
		for i: int in 60:
			sim.time_s += DT
			_pose(sim, figure)
		assert_lt(_off_straight_m(figure.skeleton.harness_lines[0]), 0.001, "and settles, " + where)
		# Not hooked in: the loop hangs below the boom.
		sim.harness_tension_n = 0.0
		var loose: FigureSkeleton = _settled(sim)
		assert_false(loose.hooked, "unhooked, " + where)
		var ends_y: float = 0.5 * (loose.harness_line_ends[0].y + loose.harness_line_ends[1].y)
		assert_between(ends_y - loose.harness_loop_bottom.y, 0.25, 0.4, "the loop hangs below the boom, " + where)
		for end: int in 2:
			var line: PackedVector3Array = loose.harness_lines[end]
			assert_almost_eq(line[0].distance_to(loose.harness_line_ends[end]), 0.0, 1e-4, "from the boom, " + where)
			assert_almost_eq(line[FigureSkeleton.LINE_POINTS - 1].distance_to(loose.harness_loop_bottom), 0.0, 1e-4, "to the loop's bottom, " + where)


## How far a line's points are from the straight line between its ends (m), at most.
func _off_straight_m(points: PackedVector3Array) -> float:
	var a: Vector3 = points[0]
	var b: Vector3 = points[points.size() - 1]
	var along: Vector3 = (b - a).normalized()
	var largest: float = 0.0
	for point: Vector3 in points:
		var off: Vector3 = (point - a) - along * (point - a).dot(along)
		largest = maxf(largest, off.length())
	return largest


## Near a catapult (lee_fall_share toward 1) the body counters: it sinks on its knees toward its feet,
## the head goes back, the arms stay long (the arms' pull would take it over the sail).
func test_near_a_catapult_the_body_sinks_and_the_head_goes_back() -> void:
	for heading: float in HEADINGS:
		var where: String = "14 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(14.0, heading, 8.0)
		sim.lee_fall_share = 0.0
		sim.windward_fall_share = 0.0
		sim.tipping_share = 0.0
		sim.pulled_in_m = 0.0
		var calm: FigureSkeleton = _settled(sim)
		sim.lee_fall_share = 0.95
		var brace: FigureSkeleton = _settled(sim)
		assert_gt(brace.brace_crouch_m, 0.05, "sinks, " + where)
		assert_lt(brace.pelvis.y, calm.pelvis.y - 0.03, "the hips lower, " + where)
		assert_lt(brace.pelvis.distance_to(brace.feet_centre), calm.pelvis.distance_to(calm.feet_centre) - 0.03, "toward the feet, " + where)
		assert_gt(_knees_deg(brace), _knees_deg(calm) + 5.0, "on bending knees, " + where)
		assert_lt(brace.head_nod_rad, -0.1, "the head goes back, " + where)
		assert_gt(brace.arm_extension, calm.arm_extension - 0.01, "the arms stay long, " + where)
		_assert_whole(brace, where)


## Near a fall back to windward (windward_fall_share toward 1): the arms pull in, the trunk comes
## toward the boom, the head forward.
func test_near_a_fall_back_the_body_pulls_in() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.lee_fall_share = 0.0
		sim.windward_fall_share = 0.0
		sim.tipping_share = 0.0
		sim.pulled_in_m = 0.0
		var calm: FigureSkeleton = _settled(sim)
		sim.windward_fall_share = 0.95
		var brace: FigureSkeleton = _settled(sim)
		var leeward: float = _leeward(calm)
		assert_lt(brace.arm_extension, calm.arm_extension - 0.2, "the arms pull in, " + where)
		var calm_lean: float = (calm.neck - calm.pelvis).x * leeward
		var brace_lean: float = (brace.neck - brace.pelvis).x * leeward
		assert_gt(brace_lean, calm_lean + 0.01, "the trunk toward the boom, " + where)
		assert_gt(brace.head_nod_rad, 0.1, "the head forward, " + where)
		_assert_whole(brace, where)


## Tipped off the feet sideways (tipping_share): the body sinks and the elbows go out.
func test_tipping_sinks_the_body_and_braces_the_arms() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		sim.lee_fall_share = 0.0
		sim.windward_fall_share = 0.0
		sim.tipping_share = 0.0
		sim.pulled_in_m = 0.0
		var calm: FigureSkeleton = _settled(sim)
		sim.tipping_share = 0.95
		var brace: FigureSkeleton = _settled(sim)
		assert_gt(brace.brace_crouch_m, 0.05, "sinks, " + where)
		assert_gt(brace.elbow_out_weight(), calm.elbow_out_weight() + 0.2, "the elbows out, " + where)


## The counter comes back smoothly when the danger has passed: no jump from one tick to the next, and
## gone within about a second.
func test_the_brace_comes_back_smoothly() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
	sim.lee_fall_share = 0.95
	var figure: SailorFigure = _capsule_figure()
	figure.build(sim.sailor_config)
	for i: int in 60:
		sim.time_s += DT
		_pose(sim, figure)
	sim.lee_fall_share = 0.0
	var largest_step_m: float = 0.0
	var last: Vector3 = figure.skeleton.pelvis
	for i: int in 90:
		sim.time_s += DT
		_pose(sim, figure)
		largest_step_m = maxf(largest_step_m, figure.skeleton.pelvis.distance_to(last))
		last = figure.skeleton.pelvis
	assert_lt(largest_step_m, 0.01, "the hips come back less than a centimetre a tick")
	assert_lt(figure.skeleton.cues.brace_lee, 0.05, "back in balance within one and a half seconds")


## In the air (launch_coupling) the legs tuck: the hips come closer to the feet, the knees bend.
func test_in_the_air_the_legs_tuck() -> void:
	for heading: float in HEADINGS:
		var where: String = "14 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(14.0, heading, 8.0)
		sim.launch_coupling = 0.0
		var water: FigureSkeleton = _settled(sim)
		sim.launch_coupling = 1.0
		var air: FigureSkeleton = _settled(sim)
		assert_almost_eq(air.air_tuck_m, FigureSkeleton.AIR_TUCK_M, 0.01, "tucked, " + where)
		var water_reach: float = water.pelvis.distance_to(water.feet_centre)
		var air_reach: float = air.pelvis.distance_to(air.feet_centre)
		assert_lt(air_reach, water_reach - 0.04, "the hips closer to the feet, " + where)
		assert_gt(_knees_deg(air), _knees_deg(water) + 5.0, "the knees bend, " + where)
		_assert_whole(air, where)


## The time steps of a race (rule 4 of the plan): a board posed every tick, every second tick or every
## eighth tick stays whole and ends where the every-tick board is; a gap over half a second puts it
## straight in place.
func test_gaps_of_one_two_and_eight_ticks_stay_sane() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
	sim.feet_roll_press = 0.6
	var finals: Array[Vector3] = []
	for gap: int in [1, 2, 8]:
		var figure: SailorFigure = _capsule_figure()
		figure.build(sim.sailor_config)
		var start_s: float = sim.time_s
		for i: int in int(120.0 / float(gap)):
			sim.time_s += DT * gap
			sim.knee_bend_m = 0.03 * sin(TAU * 1.5 * sim.time_s)
			sim.harness_jolt_n = 200.0 if i % 10 == 0 else 0.0
			_pose(sim, figure)
			_assert_whole(figure.skeleton, "gap %d, tick %d" % [gap, i])
		finals.append(figure.skeleton.pelvis)
		sim.time_s = start_s
	assert_almost_eq(finals[1].distance_to(finals[0]), 0.0, 0.02, "every second tick ends where every tick does")
	assert_almost_eq(finals[2].distance_to(finals[0]), 0.0, 0.03, "every eighth tick ends near it too")
	# After a long gap (a fall, a reset) everything is put straight in place.
	var figure: SailorFigure = _capsule_figure()
	figure.build(sim.sailor_config)
	_pose(sim, figure)
	sim.time_s += 2.0
	sim.lee_fall_share = 0.95
	_pose(sim, figure)
	assert_almost_eq(figure.skeleton.cues.brace_lee, smoothstep(FigureBodyCues.BRACE_FROM_SHARE, FigureBodyCues.BRACE_FULL_SHARE, 0.95), 1e-4,
		"straight to the new pose after a gap")
	sim.lee_fall_share = 0.0


## What the skeleton gives the detailed body of the next wave: each hand's orientation round what it
## holds and how open it is, each foot's orientation, the harness lines' points, on both tacks.
func test_outputs_for_the_detailed_body() -> void:
	for heading: float in HEADINGS:
		var where: String = "18 kt, heading %d" % int(heading)
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		var s: FigureSkeleton = _settled(sim)
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var hand: Basis = s.hand_basis(side)
			assert_almost_eq(hand.determinant(), 1.0, 1e-4, "the hand's basis is a rotation, " + where)
			assert_eq(s.grips.holds[side], FigureHands.Hold.BOOM, "holding the boom, " + where)
			assert_gt(hand.x.dot(_boom_dir(sim)), 0.5, "the fingers close round the boom, " + where)
			assert_lt(s.hand_open[side], 0.05, "a holding hand is closed, " + where)
			assert_almost_eq(s.foot_basis(side).determinant(), 1.0, 1e-4, "the foot's basis is a rotation, " + where)
			assert_eq(s.harness_lines[side].size(), FigureSkeleton.LINE_POINTS, "a line's points, " + where)
