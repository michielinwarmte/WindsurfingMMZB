extends GutTest
## The sailor figure on screen (sailor_figure.gd, figure_skeleton.gd): the bones keep their
## length, the knees bend like hinges over the toes, the hands hold the boom, and nothing
## turns into NaN, sailing, in a tack and in a fall. The simulation is only read. Every test that
## builds a figure runs twice: with the capsule figure and with the detailed body (SkinnedSailor,
## graphics overhaul F2.1), which lays its bones on the same skeleton.

const DT: float = 1.0 / 60.0
const LENGTH_TOLERANCE_M: float = 0.002


func _sim(wind_kt: float, heading_deg: float) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_default()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	sim.reset(Vector3.ZERO, deg_to_rad(heading_deg))
	return sim


## Sails with the test autopilot for a while (heading 180 is starboard tack, 0 port tack).
func _sail(wind_kt: float, heading_deg: float, seconds: float) -> WindsurferSim:
	var sim: WindsurferSim = _sim(wind_kt, heading_deg)
	var pilot: Autopilot = Autopilot.new()
	pilot.sail = sim.sail
	pilot.sailor = sim.sailor_config
	var controls: SimControls = SimControls.new()
	for i: int in int(seconds / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
	return sim


## The two bodies: the capsules and the detailed one.
const BODIES: Array[bool] = [false, true]


func _figure(sim: WindsurferSim, detailed: bool) -> SailorFigure:
	var figure: SailorFigure = SailorFigure.new()
	figure.detailed = detailed
	add_child_autofree(figure)
	figure.build(sim.sailor_config)
	assert_eq(figure.skinned != null, detailed, "the body asked for")
	return figure


func _body_name(figure: SailorFigure) -> String:
	return "detailed" if figure.skinned != null else "capsules"


## The boom's direction in the board's axes, as windsurfer.gd works it out (the simulation's boom,
## square to the raked mast: SailConfig.boom_square_to_mast).
func _boom_dir(sim: WindsurferSim) -> Vector3:
	var rig_to_board: Basis = sim.body.basis.transposed() * sim.rig.basis
	return rig_to_board * sim.sail.boom_direction_local


## The windward arm of the wishbone, where the game's hands hold it (RigVisuals.windward_arm_offset), as
## test_skinned_sailor.gd works it out.
func _grip_offset(sim: WindsurferSim) -> Vector3:
	var boom: Vector3 = _boom_dir(sim)
	var across: Vector3 = Vector3.UP.cross(boom).normalized()
	if across.x * float(sim.sail.sail_side) > 0.0:
		across = -across
	return across * RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M


func _pose(sim: WindsurferSim, figure: SailorFigure) -> FigureSkeleton:
	figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim))
	return figure.skeleton


func _assert_bones_keep_length(s: FigureSkeleton, where: String) -> void:
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		assert_almost_eq(s.hips[side].distance_to(s.knees[side]), s.thigh_m, LENGTH_TOLERANCE_M, "thigh, " + where)
		assert_almost_eq(s.knees[side].distance_to(s.ankles[side]), s.shin_m, LENGTH_TOLERANCE_M, "shin, " + where)
		assert_almost_eq(s.shoulders[side].distance_to(s.elbows[side]), s.upper_arm_m, LENGTH_TOLERANCE_M, "upper arm, " + where)
		assert_almost_eq(s.elbows[side].distance_to(s.wrists[side]), s.forearm_m, LENGTH_TOLERANCE_M, "forearm, " + where)
		assert_almost_eq(s.wrists[side].distance_to(s.hands[side]), s.hand_m, LENGTH_TOLERANCE_M, "hand, " + where)
	assert_almost_eq(s.pelvis.distance_to(s.neck), s.torso_m, LENGTH_TOLERANCE_M, "hips to shoulders, " + where)
	assert_almost_eq(s.shoulders[0].distance_to(s.shoulders[1]), 2.0 * s.shoulder_half_m, LENGTH_TOLERANCE_M, "shoulder width, " + where)
	assert_almost_eq(s.hips[0].distance_to(s.hips[1]), 2.0 * s.hip_half_m, LENGTH_TOLERANCE_M, "hip width, " + where)
	assert_almost_eq(s.neck.distance_to(s.head), s.neck_m, LENGTH_TOLERANCE_M, "neck, " + where)


## A knee is a hinge: it lies in the plane of the leg line and the way the foot points, on
## the side the toes point to.
func _assert_knees_over_toes(s: FigureSkeleton, where: String) -> void:
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		var leg: Vector3 = s.hips[side] - s.ankles[side]
		var normal: Vector3 = leg.cross(s.foot_dirs[side]).normalized()
		var knee: Vector3 = s.knees[side] - s.ankles[side]
		assert_almost_eq(knee.dot(normal), 0.0, 1e-3, "knee in the plane of the foot, " + where)
		var out_of_line: Vector3 = knee - leg.normalized() * knee.dot(leg.normalized())
		assert_gt(out_of_line.dot(s.foot_dirs[side]), 0.0, "knee forward over the toes, " + where)


## The hands are on the boom (or on the mast in a tack): within a few centimetres of where
## they reach for, and that is on the line of the boom.
func _assert_hands_on_boom(sim: WindsurferSim, s: FigureSkeleton, where: String) -> void:
	# The boom's windward arm, where the game holds it (FigureHands.point_of: the boom's centre line moved
	# by the wishbone arm's offset, as RigVisuals draws it).
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		assert_almost_eq(s.hands[side].distance_to(s.hand_targets[side]), 0.0, 0.02, "hand reaches, " + where)
		assert_eq(s.grips.holds[side], FigureHands.Hold.BOOM, "holding the boom, " + where)
		var on_arm: Vector3 = s.grips.point_of(FigureHands.Hold.BOOM, s.grips.along_m[side], side)
		assert_lt(s.hands[side].distance_to(on_arm), 0.03, "hand on the boom's windward arm, " + where)
		assert_between(s.grips.along_m[side], 0.1, sim.sail_config.boom_m, "hand between the mast and the clew, " + where)


func _assert_finite(s: FigureSkeleton, where: String) -> void:
	var points: PackedVector3Array = PackedVector3Array([s.pelvis, s.spine, s.neck, s.head, s.hook])
	points.append_array(s.hips)
	points.append_array(s.knees)
	points.append_array(s.ankles)
	points.append_array(s.shoulders)
	points.append_array(s.elbows)
	points.append_array(s.wrists)
	points.append_array(s.hands)
	for point: Vector3 in points:
		assert_true(point.is_finite(), "joint is a number, " + where)
	for basis: Basis in [s.pelvis_basis, s.chest_basis, s.head_basis]:
		assert_true(basis.is_finite(), "orientation is a number, " + where)
		assert_almost_eq(basis.determinant(), 1.0, 1e-3, "orientation is a rotation, " + where)


## The torso is one body: its pieces follow one curve of the spine through the pelvis, the
## middle of the back and the neck, each piece meets the next, the body turns gradually from
## the hips to the shoulders (the twist between the hip line and the shoulder line is shared
## out along the back: no piece turns by more than half of it from the next, plus a little
## for the back's bend, where a broken torso would turn all of it at one joint), and the
## harness belt sits on the pelvis. A body
## folded in half by odd inputs has no sensible twist: `check_turn` false skips that.
func _assert_torso_is_one_body(s: FigureSkeleton, figure: SailorFigure, where: String, check_turn: bool = true) -> void:
	assert_almost_eq(s.spine_point(0.0).distance_to(s.pelvis), 0.0, 1e-4, "spine starts at the pelvis, " + where)
	assert_almost_eq(s.spine_point(0.5).distance_to(s.spine), 0.0, 1e-4, "spine through the back, " + where)
	assert_almost_eq(s.spine_point(1.0).distance_to(s.neck), 0.0, 1e-4, "spine ends at the neck, " + where)
	if figure.skinned != null:
		_assert_spine_bones_are_one_body(s, figure, where, check_turn)
		return
	var ends_t: Array[float] = SailorFigure.TORSO_STATIONS_T
	var last_right: Vector3 = Vector3.ZERO
	var twist_deg: float = rad_to_deg(s.pelvis_basis.x.angle_to(s.chest_basis.x))
	for piece: int in SailorFigure.TORSO_NAMES.size():
		var node: Node3D = figure.find_child(SailorFigure.TORSO_NAMES[piece], true, false) as Node3D
		var half_length: float = 0.5 * (ends_t[piece + 1] - ends_t[piece]) * s.torso_m
		var bottom: Vector3 = node.transform * Vector3(0.0, -half_length, 0.0)
		var top: Vector3 = node.transform * Vector3(0.0, half_length, 0.0)
		assert_almost_eq(bottom.distance_to(s.spine_point(ends_t[piece])), 0.0, 1e-3, "%s starts on the spine, %s" % [node.name, where])
		assert_almost_eq(top.distance_to(s.spine_point(ends_t[piece + 1])), 0.0, 1e-3, "%s ends on the spine, %s" % [node.name, where])
		var right: Vector3 = node.transform.basis.x.normalized()
		if piece > 0 and check_turn:
			assert_lt(rad_to_deg(right.angle_to(last_right)), 0.5 * twist_deg + 10.0, "%s turned gradually, %s" % [node.name, where])
		last_right = right
	var belt: Node3D = figure.find_child("Harness", true, false) as Node3D
	assert_lt(belt.position.distance_to(s.pelvis), 0.1, "the harness belt on the pelvis, " + where)


## The detailed body's back: its spine bones on the spine's curve (with their rest offset from it), the
## pelvis bone on the pelvis, each spine bone turned gradually from the spine bone below (as the capsule
## torso's pieces are checked from the second up).
func _assert_spine_bones_are_one_body(s: FigureSkeleton, figure: SailorFigure, where: String, check_turn: bool) -> void:
	var body: SkinnedSailor = figure.skinned
	body.apply_pose(1.0)
	body.skeleton.force_update_all_bone_transforms()
	var twist_deg: float = rad_to_deg(s.pelvis_basis.x.angle_to(s.chest_basis.x))
	var spine: PackedInt32Array = body.spine_bones()
	var last_right: Vector3 = Vector3.ZERO
	assert_lt(body.drawn_global(body.joint_bone("pelvis", 0)).origin.distance_to(s.pelvis), 0.01, "the pelvis bone on the pelvis, " + where)
	for index: int in spine.size():
		var place: Transform3D = body.drawn_global(spine[index])
		assert_lt(place.origin.distance_to(body.spine_bone_joint(s, index)), 0.01, "spine bone %d on the spine, %s" % [index, where])
		if check_turn and index > 0:
			assert_lt(rad_to_deg(place.basis.x.angle_to(last_right)), 0.5 * twist_deg + 10.0, "spine bone %d turned gradually, %s" % [index, where])
		last_right = place.basis.x


func _assert_figure_finite(figure: SailorFigure, where: String) -> void:
	for child: Node in figure.find_children("*", "Node3D", true, false):
		assert_true((child as Node3D).transform.is_finite(), "%s is a number, %s" % [child.name, where])


func test_two_bone_limb_keeps_its_bones_and_bends_toward_the_pole() -> void:
	var a: float = 0.43
	var b: float = 0.43
	var cases: Array[Vector3] = [Vector3(0.0, -0.8, 0.0), Vector3(0.3, -0.5, 0.2), Vector3(0.0, -2.0, 0.0), Vector3(0.0, -0.01, 0.0)]
	for target: Vector3 in cases:
		var pole: Vector3 = Vector3.FORWARD
		var joints: PackedVector3Array = FigureSkeleton.solve_two_bone(Vector3.ZERO, target, a, b, pole)
		assert_almost_eq(joints[0].length(), a, 1e-4, "first bone keeps its length")
		assert_almost_eq(joints[0].distance_to(joints[1]), b, 1e-4, "second bone keeps its length")
		if target.length() < a + b and target.length() > absf(a - b):
			assert_almost_eq(joints[1].distance_to(target), 0.0, 1e-3, "the end reaches a target within reach")
			assert_gt(joints[0].dot(pole), 0.0, "the joint bends the way the pole points")
	# Out of reach: straight at the target, stopping short.
	var far: PackedVector3Array = FigureSkeleton.solve_two_bone(Vector3.ZERO, Vector3(0.0, -2.0, 0.0), a, b, Vector3.FORWARD)
	assert_almost_eq(far[1].length(), a + b, 1e-3, "out of reach the limb is straight")


func test_planing_hooked_in_on_both_tacks() -> void:
	for detailed: bool in BODIES:
		for heading: float in [180.0, 0.0]:
			var where: String = "18 kt, heading %d" % int(heading)
			var sim: WindsurferSim = _sail(18.0, heading, 8.0)
			# Planing: at 18 kt the board runs at over 12 m/s, where it skips on the flat water
			# and the planing ratio swings from 0.2 to 1 within a second (Session 39), so the
			# check is on the speed, which only a planing board reaches.
			assert_gt(sim.telemetry.speed_ms, 8.0, "planing, " + where)
			var figure: SailorFigure = _figure(sim, detailed)
			var s: FigureSkeleton = _pose(sim, figure)
			_assert_bones_keep_length(s, where)
			_assert_knees_over_toes(s, where)
			_assert_hands_on_boom(sim, s, where)
			_assert_finite(s, where)
			_assert_figure_finite(figure, where)
			_assert_torso_is_one_body(s, figure, where)
			# Hanging out to windward: the hips beyond the windward rail, toward the side the
			# simulation leans to, the body facing the sail, hooked in.
			var windward: float = signf(sim.lean)
			assert_gt(s.pelvis.x * windward, 0.5 * sim.board_config.width_m, "hips out over the water, " + where)
			assert_lt(s.facing_side * windward, 0.0, "facing the sail, " + where)
			assert_true(s.hooked, "hooked in, " + where)
			# The simulation's hiked centre of mass is lower and further from the boom than a
			# body of fixed size can be: the hips go about 0.3 m up and 0.25 m in (see
			# FigureSkeleton._place_pelvis), not more.
			assert_lt(s.pelvis_offset_m, 0.55, "hips near the centre of mass, " + where)
			# The front leg (toward the bow) nearly straight, the back leg bent more.
			var front: int = FigureSkeleton.RIGHT if s.facing_side < 0.0 else FigureSkeleton.LEFT
			var back: int = 1 - front
			assert_lt(s.ankles[front].z, s.ankles[back].z, "the front foot is forward, " + where)
			var front_reach: float = s.hips[front].distance_to(s.ankles[front])
			var back_reach: float = s.hips[back].distance_to(s.ankles[back])
			assert_gt(front_reach, 0.95 * s.leg_length_m(), "front leg nearly straight, " + where)
			assert_gt(front_reach, back_reach, "back leg bent more, " + where)


func test_standing_at_low_speed() -> void:
	for detailed: bool in BODIES:
		var sim: WindsurferSim = _sail(6.0, 180.0, 6.0)
		assert_false(sim.telemetry.is_planing)
		var figure: SailorFigure = _figure(sim, detailed)
		var s: FigureSkeleton = _pose(sim, figure)
		_assert_bones_keep_length(s, "standing")
		_assert_knees_over_toes(s, "standing")
		_assert_hands_on_boom(sim, s, "standing")
		_assert_finite(s, "standing")
		_assert_torso_is_one_body(s, figure, "standing")
		# Upright over the board, knees soft, elbows bent, the shoulders below the boom's height.
		assert_lt(absf(s.pelvis.x), 0.5 * sim.board_config.width_m, "hips over the board")
		# (0.8: the hands on the boom's windward arm, where the game holds it since wave 3's tests, lean the
		# trunk a little toward it; 0.85 with the hands on the boom's centre line.)
		assert_gt(s.neck.y - s.pelvis.y, 0.8 * s.torso_m, "upright")
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var knee_angle: float = rad_to_deg((s.hips[side] - s.knees[side]).angle_to(s.ankles[side] - s.knees[side]))
			assert_between(knee_angle, 120.0, 172.0, "soft knee")
			var elbow_angle: float = rad_to_deg((s.shoulders[side] - s.elbows[side]).angle_to(s.hands[side] - s.elbows[side]))
			assert_between(elbow_angle, 70.0, 130.0, "elbow bent about a right angle")
		assert_false(s.hooked, "not hooked in standing")


func test_tack_turns_the_body_round_without_breaking_it() -> void:
	for detailed: bool in BODIES:
		for action: String in ["steer_left", "steer_right", "tack"]:
			Input.action_release(action)
		var sim: WindsurferSim = _sim(18.0, 180.0)
		var controller: PlayerController = PlayerController.new()
		controller.set_sail(sim.sail, sim.sailor_config)
		var controls: SimControls = SimControls.new()
		controls.sheet = 0.0
		var figure: SailorFigure = _figure(sim, detailed)
		var facing_at_start: float = 0.0
		var saw_facing_bow: bool = false
		for i: int in int(40.0 / DT):
			if sim.time_s >= 25.0 and sim.time_s < 25.1:
				Input.action_press("tack")
			else:
				Input.action_release("tack")
			controller.update(sim.telemetry, controls, DT)
			sim.step(DT, controls)
			if sim.sailor_state != WindsurferSim.SailorState.SAILING:
				continue
			var s: FigureSkeleton = _pose(sim, figure)
			if i == int(20.0 / DT):
				facing_at_start = s.facing_side
			if absf(s.facing_side) < 0.2:
				saw_facing_bow = true
			# Checked twice a second (every tick would be thousands of asserts).
			if i % 30 == 0:
				var where: String = "t %.1f s" % sim.time_s
				_assert_bones_keep_length(s, where)
				_assert_knees_over_toes(s, where)
				_assert_finite(s, where)
				_assert_torso_is_one_body(s, figure, where)
		Input.action_release("tack")
		assert_eq(facing_at_start, -1.0, "faces port on starboard tack")
		assert_true(saw_facing_bow, "turns round through facing the bow")
		assert_eq(figure.skeleton.facing_side, 1.0, "faces starboard on port tack")


func test_odd_inputs_never_stretch_or_break_the_body() -> void:
	for detailed: bool in BODIES:
		var sim: WindsurferSim = _sail(12.0, 180.0, 3.0)
		var figure: SailorFigure = _figure(sim, detailed)
		# The grip far out of reach, then right at the feet.
		sim.hand_grip_body = Vector3(-2.5, 3.0, 2.0)
		var s: FigureSkeleton = _pose(sim, figure)
		_assert_bones_keep_length(s, "grip out of reach")
		_assert_finite(s, "grip out of reach")
		sim.hand_grip_body = sim.feet_body
		s = _pose(sim, figure)
		_assert_bones_keep_length(s, "grip at the feet")
		_assert_finite(s, "grip at the feet")
		_assert_figure_finite(figure, "grip at the feet")
		_assert_torso_is_one_body(s, figure, "grip at the feet", false)


func test_fall_poses_without_error() -> void:
	for detailed: bool in BODIES:
		var sim: WindsurferSim = _sail(18.0, 180.0, 6.0)
		var figure: SailorFigure = _figure(sim, detailed)
		_pose(sim, figure)
		sim.force_fall("catapult")
		var controls: SimControls = SimControls.new()
		for eased: float in [0.0, 0.25, 0.5, 1.0]:
			sim.step(DT, controls)
			figure.pose_fallen(sim, eased)
			_assert_figure_finite(figure, "fall at %.2f" % eased)
		assert_eq(sim.sailor_state, WindsurferSim.SailorState.FALLEN)
		assert_false(figure.find_child("HarnessLineLeft", true, false).visible, "no harness line in the water")


## Sailor polish (6 November 2026): planing, the feet stand in the windward footstraps and stay
## there when the weight moves between them (the trim, the mouse's back foot): the hips and the
## knees move it, not the feet. Before, the feet followed the feet's pressure point and slid up to
## half a metre out of the straps (the back foot off the tail with the back foot pressed).
func test_planing_feet_stay_in_the_straps_while_the_weight_moves() -> void:
	for detailed: bool in BODIES:
		var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
		assert_gt(sim.stance, 0.95, "planing in the straps")
		var figure: SailorFigure = _figure(sim, detailed)
		var s: FigureSkeleton = _pose(sim, figure)
		var front: int = s.front_side()
		assert_true(s.in_straps, "the figure is in the straps")
		# Wave 3: each foot under its strap, the strap across the instep (test_feet_go_under_their_straps).
		_assert_under_strap(s, front, true, "the front foot")
		_assert_under_strap(s, 1 - front, false, "the back foot")
		var before: PackedVector3Array = s.ankles.duplicate()
		# All the weight onto the back strap, then onto the front strap, a few ticks each.
		for press: float in [0.4, -0.4]:
			sim.trim_press_m = press
			sim.feet_body.z += press
			for i: int in 10:
				sim.time_s += DT
				s = _pose(sim, figure)
				for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
					assert_almost_eq(s.ankles[side].distance_to(before[side]), 0.0, 0.01, "the feet stay put, press %.1f" % press)
			sim.feet_body.z -= press


## A foot under its windward strap (wave 3, 19 December 2026: "the feet are not in the footstraps"): the
## strap's middle crosses the instep at FigureSkeleton.STRAP_FROM_ANKLE_*_M from the ankle along the foot
## (within 1.5 cm, and within 1.5 cm of the foot's middle line), only the toes past its front edge (60 to
## 72 % of the foot behind it), the ball of the foot on the pad under the strap, the sole tilted down to
## the rail.
func _assert_under_strap(s: FigureSkeleton, side: int, front: bool, where: String) -> void:
	var strap: int = FigureStraps.index_of(s.windward_side(), front)
	var middle: Vector3 = s.straps.middles[strap]
	var toes: Vector3 = s.foot_dirs[side]
	var under_ankle: Vector3 = s.strap_foot(s.windward_side(), front).origin
	var to_middle: Vector3 = Vector3(middle.x - under_ankle.x, 0.0, middle.z - under_ankle.z)
	var into_m: float = (FigureSkeleton.STRAP_FROM_ANKLE_SHOE_M if s.wears_shoes else FigureSkeleton.STRAP_FROM_ANKLE_BARE_M) * s.foot_length_m / 0.266
	assert_almost_eq(to_middle.dot(toes), into_m, 0.015, "%s: the strap across the instep" % where)
	assert_lt((to_middle - toes * to_middle.dot(toes)).length(), 0.015, "%s: the strap across the foot's middle" % where)
	var level_ankle: Vector3 = Vector3(s.ankles[side].x, 0.0, s.ankles[side].z)
	assert_lt(level_ankle.distance_to(Vector3(under_ankle.x, 0.0, under_ankle.z)), 0.03, "%s: the ankle where the strap puts it" % where)
	var heel_behind_m: float = FigureSkeleton.HEEL_BEHIND_SHARE * s.foot_length_m
	# How much of the foot is in, from the heel to the strap's middle (research: 60 to 70 %).
	var in_share: float = (into_m + heel_behind_m) / s.foot_length_m
	assert_between(in_share, 0.6, 0.72, "%s: only the toes through the strap" % where)
	var ball: Vector3 = s.foot_grounds[side] + s.foot_basis(side) * Vector3(0.0, 0.0, -FigureSkeleton.BALL_AHEAD_SHARE * s.foot_length_m)
	assert_almost_eq(ball.y, middle.y, 0.02, "%s: the ball of the foot on the pad" % where)
	assert_lt(s.foot_pitch_rad[side], -0.1, "%s: the heel lower than the toes, down to the rail" % where)


## Wave 3: on both tacks, bare feet and in shoes, the board's own straps (read from board.glb): each foot
## under its strap, the front foot's heel at or over the windward rail, the knees over the toes.
func test_feet_go_under_their_straps() -> void:
	var board_scene: Node3D = autofree((load("res://assets/models/board.glb") as PackedScene).instantiate() as Node3D)
	var straps_mesh: MeshInstance3D = board_scene.find_child("Footstraps", true, false) as MeshInstance3D
	var hull: MeshInstance3D = board_scene.find_child("Hull", true, false) as MeshInstance3D
	for shoes: bool in [false, true]:
		for heading: float in [180.0, 0.0]:
			var where: String = "heading %d, %s" % [int(heading), "shoes" if shoes else "bare feet"]
			var sim: WindsurferSim = _sail(18.0, heading, 8.0)
			var figure: SailorFigure = _figure(sim, false)
			figure.skeleton.straps = FigureStraps.from_model(straps_mesh, hull, Transform3D.IDENTITY, sim.board_config)
			figure.skeleton.wears_shoes = shoes
			var s: FigureSkeleton = _pose(sim, figure)
			for i: int in 30:
				sim.time_s += DT
				s = _pose(sim, figure)
			assert_eq(s.straps.source, "model", "the straps from the board's model")
			assert_true(s.in_straps, "in the straps, " + where)
			var front: int = s.front_side()
			_assert_under_strap(s, front, true, "front foot, " + where)
			_assert_under_strap(s, 1 - front, false, "back foot, " + where)
			_assert_knees_over_toes(s, where)
			_assert_bones_keep_length(s, where)
			# The front foot's heel at or just over the windward rail.
			var strap: int = FigureStraps.index_of(s.windward_side(), true)
			var heel: Vector3 = s.foot_grounds[front] - s.foot_dirs[front] * (FigureSkeleton.HEEL_BEHIND_SHARE * s.foot_length_m)
			assert_gt(absf(heel.x), s.straps.rail_out_m[strap] - 0.03, "the front heel at the rail, " + where)
			assert_lt(absf(heel.x), s.straps.rail_out_m[strap] + 0.1, "and not far past it, " + where)


## The stance follows the boom (wave 3's repair round, 19 December 2026; the lead's decision after the
## independent look: "the stance follows the boom the physics gives"): planing hooked in at 18 kt on both
## tacks the hands are by the face (in this setup, the simulation alone on flat water, up to 0.45 of a
## trunk above the shoulder line; in the game's own run 0.25 to 0.28, Game/dev/figure_stance.gd; the
## review measured 0.64, the hands over the head), the front leg nearly straight (knee 155 to 178), the
## back leg a little softer (140 to 165), the body near one line from the feet to the shoulders under this
## high boom (hip 145 to 180), hanging on the harness lines (the hook within 0.6 m of their middle on the
## boom here, 0.47 to 0.52 in the game's run; the review: 0.68 to 0.73 m). Measured over a second
## (FigureSkeleton.stance_values()).
func test_planing_the_stance_follows_the_boom() -> void:
	var ranges: Dictionary[String, Vector2] = {
		"hands_above_shoulders_torsos": Vector2(0.1, 0.45),
		"knee_front_deg": Vector2(155.0, 178.0),
		"knee_back_deg": Vector2(140.0, 165.0),
		"hip_angle_front_deg": Vector2(145.0, 180.0),
		"hook_from_boom_m": Vector2(0.2, 0.6),
		"hip_to_feet_legs": Vector2(0.85, 0.99),
	}
	for detailed: bool in BODIES:
		for heading: float in [180.0, 0.0]:
			var where: String = "18 kt, heading %d, %s" % [int(heading), "detailed" if detailed else "capsules"]
			# Long enough for the steady hiked reach the game's pictures show (lean about 0.85).
			var sim: WindsurferSim = _sail(18.0, heading, 20.0)
			assert_gt(absf(sim.lean), 0.75, "hanging out, " + where)
			var means: Dictionary[String, float] = _stance_over_a_second(sim, figure_for(sim, detailed), Vector3.ZERO)
			for key: String in ranges:
				assert_between(means[key], ranges[key].x, ranges[key].y, "%s, %s" % [key, where])


## The same rule under a lower boom (the mast raked back 35 degrees and leaned 28 to windward, as in the
## videos, instead of the physics' 18 and 22): the same rule, no hip height fixed, sits the body lower and
## breaks it more at the hips by itself (here only a few centimetres and degrees: the drawn mast alone moves,
## the boom's direction stays the physics'; the videos' full seat needs the physics' own rake, FQ9).
func test_under_a_lower_boom_the_same_rule_sits_low() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 20.0)
	var high: Dictionary[String, float] = _stance_over_a_second(sim, figure_for(sim, false), Vector3.ZERO)
	var windward: float = signf(sim.lean)
	var raked: Vector3 = Vector3(tan(deg_to_rad(28.0)) * windward, 1.0, tan(deg_to_rad(35.0))).normalized()
	var low: Dictionary[String, float] = _stance_over_a_second(sim, figure_for(sim, false), raked)
	assert_lt(low["boom_above_deck_m"], high["boom_above_deck_m"] - 0.1, "the raked rig's boom is lower")
	assert_lt(low["hip_height_legs"], high["hip_height_legs"] - 0.01, "the hips sit lower")
	assert_lt(low["hip_angle_front_deg"], high["hip_angle_front_deg"] - 1.0, "more broken at the hips")
	assert_between(low["hands_above_shoulders_torsos"], 0.1, 0.45, "the hands still by the face")


func figure_for(sim: WindsurferSim, detailed: bool) -> SailorFigure:
	return _figure(sim, detailed)


## The stance's measures averaged over a second of posing (the simulation held), with the mast drawn along
## `mast_dir` (zero: the physics' own).
func _stance_over_a_second(sim: WindsurferSim, figure: SailorFigure, mast_dir: Vector3) -> Dictionary[String, float]:
	var sums: Dictionary[String, float] = {}
	var ticks: int = 60
	for i: int in ticks:
		sim.time_s += DT
		figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim), mast_dir)
		var values: Dictionary[String, float] = figure.skeleton.stance_values()
		for key: String in values:
			sums[key] = sums.get(key, 0.0) + values[key] / float(ticks)
	assert_true(figure.skeleton.hooked and figure.skeleton.in_straps, "hooked in, in the straps")
	_assert_bones_keep_length(figure.skeleton, "the stance")
	return sums


## The board's straps as its model has them (FigureStraps.from_model on board.glb): each strap's middle
## where BoardConfig puts it, the pad under it at the deck's height there, a foot through it pointing
## inboard and forward by the strap's turn (10 degrees at the front, 18 at the back).
func test_straps_are_read_from_the_board_model() -> void:
	var board: BoardConfig = preload("res://config/board_default.tres")
	var board_scene: Node3D = autofree((load("res://assets/models/board.glb") as PackedScene).instantiate() as Node3D)
	var straps: FigureStraps = FigureStraps.from_model(board_scene.find_child("Footstraps", true, false) as MeshInstance3D,
		board_scene.find_child("Hull", true, false) as MeshInstance3D, Transform3D.IDENTITY, board)
	assert_eq(straps.source, "model")
	var config: FigureStraps = FigureStraps.from_config(board)
	for strap: int in 4:
		var starboard: bool = strap >= FigureStraps.STARBOARD_FRONT
		var front: bool = strap == FigureStraps.PORT_FRONT or strap == FigureStraps.STARBOARD_FRONT
		var where: String = "%s %s" % ["starboard" if starboard else "port", "front" if front else "back"]
		var middle: Vector3 = straps.middles[strap]
		assert_almost_eq(Vector2(middle.x, middle.z).distance_to(Vector2(config.middles[strap].x, config.middles[strap].z)), 0.0, 0.01, "the middle where the config has it, " + where)
		var toes: Vector3 = straps.foot_dirs[strap]
		assert_lt(toes.x * middle.x, 0.0, "the toes toward the board's middle, " + where)
		assert_lt(toes.z, 0.0, "and a little forward, " + where)
		var forward_deg: float = rad_to_deg(asin(-toes.z))
		assert_almost_eq(forward_deg, FigureStraps.FRONT_STRAP_TURN_DEG if front else FigureStraps.BACK_STRAP_TURN_DEG, 3.0, "by the strap's turn, " + where)
		assert_gt(straps.rail_out_m[strap], absf(middle.x) + 0.05, "the rail outboard of the strap, " + where)
	# The pad under the straps (read off board.glb by hand: the screw plugs' tops less 4 mm, 19 December 2026):
	# about 5.1 cm above the board's middle plane at the front straps, 1.2 cm at the back.
	assert_almost_eq(straps.middles[FigureStraps.STARBOARD_FRONT].y, 0.051, 0.005, "the front pad's height")
	assert_almost_eq(straps.middles[FigureStraps.STARBOARD_BACK].y, 0.012, 0.007, "the back pad's height")


## The rig as drawn: the physics turns the boom over to the other side in one tick when the sail
## changes sides; the drawn boom swings across round the mast instead, a little each tick, in the
## videos' 0.6 s on the plane (DrawnRig.FLIP_PLANING_S; round 2, S1), and ends where the physics has
## it. The flip's times on both tacks, off the plane and at tick gaps: test_drawn_rig.gd.
func test_drawn_boom_swings_across_instead_of_jumping() -> void:
	var rig: DrawnRig = DrawnRig.new()
	var port: Vector3 = Vector3(-0.9, 0.0, 0.44).normalized()
	var starboard: Vector3 = Vector3(0.9, 0.0, 0.44).normalized()
	rig.update(Vector3.UP, port, Basis.IDENTITY, -1.0, 10.0)
	assert_almost_eq(rig.boom_dir.distance_to(port), 0.0, 1e-4, "starts where the physics has it")
	var largest_step_rad: float = 0.0
	var flipping_ticks: int = 0
	for i: int in 90:
		var before: Vector3 = rig.boom_dir
		rig.update(Vector3.UP, starboard, Basis.IDENTITY, DT, 10.0)
		flipping_ticks += 1 if rig.flipping else 0
		largest_step_rad = maxf(largest_step_rad, before.angle_to(rig.boom_dir))
	assert_almost_eq(flipping_ticks * DT, DrawnRig.FLIP_PLANING_S, 2.0 * DT, "it swings across in the videos' 0.6 s on the plane")
	# Round 3, G2: the gybe whips over in its middle (DrawnRig.whip_ease, fastest 2.5 times the mean pace).
	assert_lt(largest_step_rad, 0.32, "never more than about 18 degrees in a tick")
	assert_almost_eq(rig.boom_dir.distance_to(starboard), 0.0, 0.01, "and ends where the physics has it")


## A hand holding the boom keeps its hold when the place it should hold moves a little (it slides
## at a person's pace), and lets go and takes a new hold, one hand at a time, when it moves far.
func test_hands_slide_and_regrip_one_at_a_time() -> void:
	var hands: FigureHands = FigureHands.new()
	hands.boom_root = Vector3(0.0, 1.5, -0.1)
	hands.boom_dir = Vector3.BACK
	var holds: PackedInt32Array = PackedInt32Array([FigureHands.Hold.BOOM, FigureHands.Hold.BOOM])
	hands.update(holds, PackedFloat64Array([0.9, 0.5]), FigureHands.RIGHT, -1.0)
	var start: Vector3 = hands.positions[FigureHands.LEFT]
	hands.update(holds, PackedFloat64Array([0.95, 0.5]), FigureHands.RIGHT, DT)
	assert_lt(hands.positions[FigureHands.LEFT].distance_to(start), FigureHands.SLIDE_RATE_MS * DT + 1e-4, "a small move is a slide")
	hands.update(holds, PackedFloat64Array([1.3, 0.1]), FigureHands.RIGHT, DT)
	assert_true(hands.is_reaching(FigureHands.RIGHT), "the first hand lets go to take a new hold")
	assert_false(hands.is_reaching(FigureHands.LEFT), "the other holds on meanwhile")
	for i: int in 60:
		hands.update(holds, PackedFloat64Array([1.3, 0.1]), FigureHands.RIGHT, DT)
	assert_almost_eq(hands.along_m[FigureHands.LEFT], 1.3, 0.01, "both hands end where they should hold")
	assert_almost_eq(hands.along_m[FigureHands.RIGHT], 0.1, 0.01)


## Round 2 F6 (after video 01's gybe): through the rig's flip the free hand lets go and waits up at the chest,
## not down at the hip (the reviewer of the joined game: 0.55 m over the deck through the whole flip), then takes
## the boom on the new side. The game's own windsurfer node gybes as figure_view.gd does (a short bear-away, then
## Space), at 18 kt and at 12 kt (the drawn flip 1.2 to 1.6 s as the board slows), on both tacks, posed every tick
## and every 2 and 8 ticks.
func test_free_hand_waits_at_the_chest_through_the_flip() -> void:
	for wind_kt: float in [18.0, 12.0]:
		for heading: float in [180.0, 0.0]:
			for gap: int in [1, 2, 8]:
				var where: String = "%d kt, heading %d, posed every %d ticks" % [int(wind_kt), int(heading), gap]
				var seen: Dictionary = _gybe_free_hand(wind_kt, heading, gap)
				assert_gt(int(seen["free_ticks"]), 0, "a hand lets go in the flip, " + where)
				assert_gt(float(seen["lowest_m"]), 0.8, "the free hand waits at the chest, not at the hip (round 1 of the joined game: 0.55 m), " + where)
				if gap == 1:
					assert_lt(float(seen["largest_move_m"]), 0.08, "no hand jumps (round 1's worst reach: 7.7 cm a tick), " + where)
				assert_true(bool(seen["finite"]), "every joint a number, " + where)
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)


## Sails the gybe with the windsurfer node; returns the free hand's lowest height over the deck while it waits
## (FigureHands.Hold.FREE, not reaching), how many poses it waited, the largest move of a hand per tick and
## whether every joint stayed a number.
func _gybe_free_hand(wind_kt: float, heading: float, gap: int) -> Dictionary:
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = false
	node.start_heading_deg = heading
	add_child_autofree(node)
	node.set_physics_process(false)
	node.sim.wind_config = node.sim.wind_config.duplicate()
	node.sim.wind_config.speed_kt = wind_kt
	node.sim.wind = WindField.new(node.sim.wind_config)
	node.reset()
	var s: FigureSkeleton = (node.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var start_s: float = 25.0
	var steer: String = "steer_left" if heading > 90.0 else "steer_right"
	var seen: Dictionary = {"free_ticks": 0, "lowest_m": INF, "largest_move_m": 0.0, "finite": true}
	var last: PackedVector3Array = PackedVector3Array()
	var tick: int = 0
	while node.sim.time_s < start_s + 10.0:
		var now: float = node.sim.time_s
		if now >= start_s and now < start_s + 0.6:
			Input.action_press(steer)
		else:
			Input.action_release(steer)
		if now >= start_s + 2.0 and now < start_s + 2.1:
			Input.action_press("tack")
		else:
			Input.action_release("tack")
		node.sail(DT)
		node.step_physics(DT)
		tick += 1
		var pose: bool = now < start_s or tick % gap == 0
		node.after_step(pose)
		if not pose or now < start_s:
			continue
		for side: int in 2:
			if not s.hands[side].is_finite():
				seen["finite"] = false
			if last.size() == 2 and gap == 1:
				seen["largest_move_m"] = maxf(float(seen["largest_move_m"]), s.hands[side].distance_to(last[side]))
			if s.grips.holds[side] == FigureHands.Hold.FREE and not s.grips.is_reaching(side):
				seen["free_ticks"] = int(seen["free_ticks"]) + 1
				seen["lowest_m"] = minf(float(seen["lowest_m"]), s.hands[side].y)
		last = s.hands.duplicate()
	return seen
