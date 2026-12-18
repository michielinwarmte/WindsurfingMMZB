extends GutTest
## The detailed sailor (skinned_sailor.gd, graphics overhaul F2.1): track B's body laid on FigureSkeleton's
## joints. The bones themselves are read back from the Skeleton3D (not what the code meant to set): each
## bone at a joint lies on it, no bone is scaled or sheared, the hands hold the boom's windward arm and
## the soles stand on the deck, on both tacks; a tack, a gybe, a fall and a waterstart run without a bone
## jumping further than the skeleton's own joints do; the frames draw between two solved poses; a far
## board leaves its fingers and toes. The simulation is only read.

const DT: float = 1.0 / 60.0
const HEADINGS: Array[float] = [180.0, 0.0]
## A bone at a joint lies on it within this (the brief's 1 cm).
const ON_JOINT_M: float = 0.01
## The boom's centre lies in the grip within this of the boom's windward arm (the brief's 2 cm).
const ON_BOOM_M: float = 0.02
## The soles on the deck: the sole's points (heel, under the ankle, the ball) within this of the deck.
const ON_DECK_M: float = 0.015
## A bone's head moves at most this much further in a tick than the skeleton's own joints moved in it
## (the old figure's capsules lie on those joints), and a finger's this much (it rides on the turning hand).
const JUMP_OVER_JOINTS_M: float = 0.01
const FINGER_JUMP_OVER_JOINTS_M: float = 0.03


func _sim(wind_kt: float, heading_deg: float) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_default()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	sim.reset(Vector3.ZERO, deg_to_rad(heading_deg))
	return sim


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


func _boom_dir(sim: WindsurferSim) -> Vector3:
	return sim.body.basis.transposed() * sim.rig.basis * sim.sail.boom_direction_local


## The windward arm of the wishbone, as the game holds it (RigVisuals.windward_arm_offset).
func _grip_offset(sim: WindsurferSim) -> Vector3:
	var boom: Vector3 = _boom_dir(sim)
	var across: Vector3 = Vector3.UP.cross(boom).normalized()
	if across.x * float(sim.sail.sail_side) > 0.0:
		across = -across
	return across * RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M


func _figure(sim: WindsurferSim, height_m: float = 1.75) -> SailorFigure:
	var figure: SailorFigure = SailorFigure.new()
	# In the tree: a skeleton outside it does not bring its bones' global poses up to date.
	add_child_autofree(figure)
	var config: SailorConfig = sim.sailor_config
	if not is_equal_approx(height_m, config.height_m):
		config = config.duplicate()
		config.height_m = height_m
	figure.build(config)
	return figure


## Posed as the game does, held for a second of the simulation's clock so the springs settle, and the
## bones written into the skeleton.
func _settled(sim: WindsurferSim, figure: SailorFigure) -> FigureSkeleton:
	for i: int in 60:
		sim.time_s += DT
		figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim))
	_draw(figure)
	return figure.skeleton


## The bones as drawn now, read back from the skeleton.
func _draw(figure: SailorFigure) -> void:
	figure.skinned.apply_pose(1.0)
	figure.skinned.skeleton.force_update_all_bone_transforms()


func _bone_head(figure: SailorFigure, bone: int) -> Vector3:
	return figure.skinned.drawn_global(bone).origin


func test_the_detailed_body_is_the_default_and_loads() -> void:
	var sim: WindsurferSim = _sim(12.0, 180.0)
	var figure: SailorFigure = _figure(sim)
	assert_true(figure.detailed, "the detailed body is the default")
	assert_not_null(figure.skinned, "and it loads")
	assert_not_null(figure.skinned.skeleton, "its skeleton")
	assert_null(figure.find_child("Belly", true, false), "no capsules beside it")
	var capsules: SailorFigure = autofree(SailorFigure.new())
	capsules.detailed = false
	capsules.build(sim.sailor_config)
	assert_null(capsules.skinned, "the capsule figure has no detailed body")
	assert_not_null(capsules.find_child("Belly", true, false), "and has its capsules")


## Each bone at one of FigureSkeleton's joints lies on it within 1 cm (the joint is the bone's head);
## the spine's bones on spine_point(t) with their rest offset from it; on both tacks, at 12 and 18 kt.
func test_bones_lie_on_their_joints_on_both_tacks() -> void:
	for wind_kt: float in [12.0, 18.0]:
		for heading: float in HEADINGS:
			var where: String = "%d kt, heading %d" % [int(wind_kt), int(heading)]
			var sim: WindsurferSim = _sail(wind_kt, heading, 8.0)
			var figure: SailorFigure = _figure(sim)
			var s: FigureSkeleton = _settled(sim, figure)
			_assert_on_joints(figure, s, where)


func _assert_on_joints(figure: SailorFigure, s: FigureSkeleton, where: String) -> void:
	var body: SkinnedSailor = figure.skinned
	assert_lt(_bone_head(figure, body.joint_bone("pelvis", 0)).distance_to(s.pelvis), ON_JOINT_M, "pelvis, " + where)
	var joints: Dictionary[String, PackedVector3Array] = {
		"shoulder": s.shoulders, "elbow": s.elbows, "wrist": s.wrists, "hip": s.hips, "knee": s.knees, "ankle": s.ankles}
	for joint: String in joints:
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var head: Vector3 = _bone_head(figure, body.joint_bone(joint, side))
			assert_lt(head.distance_to(joints[joint][side]), ON_JOINT_M, "%s %d, %s" % [joint, side, where])
	var spine: PackedInt32Array = body.spine_bones()
	for index: int in spine.size():
		assert_lt(_bone_head(figure, spine[index]).distance_to(body.spine_bone_joint(s, index)), ON_JOINT_M, "spine bone %d, %s" % [index, where])


## Every bone's turn is a pure rotation: its axes unit long and square to each other.
func test_no_bone_is_scaled_or_sheared() -> void:
	for heading: float in HEADINGS:
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		var figure: SailorFigure = _figure(sim)
		_settled(sim, figure)
		var skeleton: Skeleton3D = figure.skinned.skeleton
		for bone: int in skeleton.get_bone_count():
			var basis: Basis = skeleton.get_bone_global_pose(bone).basis
			var where: String = "%s, heading %d" % [skeleton.get_bone_name(bone), int(heading)]
			for axis: int in 3:
				assert_almost_eq(basis[axis].length(), 1.0, 1e-3, "not scaled, " + where)
			assert_almost_eq(basis.x.dot(basis.y), 0.0, 1e-3, "not sheared, " + where)
			assert_almost_eq(basis.y.dot(basis.z), 0.0, 1e-3, "not sheared, " + where)
			assert_almost_eq(basis.determinant(), 1.0, 1e-3, "a rotation, " + where)
			assert_almost_eq(skeleton.get_bone_pose_scale(bone).distance_to(Vector3.ONE), 0.0, 1e-4, "no scale in the pose, " + where)


## The boom's centre lies in each hand's grip within 2 cm of the boom's windward arm, and the soles stand
## on the deck (planing in the straps and standing at low speed), on both tacks.
func test_hands_on_the_boom_and_soles_on_the_deck() -> void:
	for case: Array in [[18.0, 8.0], [6.0, 6.0]]:
		for heading: float in HEADINGS:
			var where: String = "%d kt, heading %d" % [int(case[0]), int(heading)]
			var sim: WindsurferSim = _sail(case[0], heading, case[1])
			var figure: SailorFigure = _figure(sim)
			var s: FigureSkeleton = _settled(sim, figure)
			for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
				assert_eq(s.grips.holds[side], FigureHands.Hold.BOOM, "holding the boom, " + where)
				var on_arm: Vector3 = s.grips.point_of(FigureHands.Hold.BOOM, s.grips.along_m[side], side)
				var grip: Vector3 = figure.skinned.grip_centre(side)
				assert_lt(grip.distance_to(on_arm), ON_BOOM_M, "the boom in hand %d, %s" % [side, where])
				_assert_sole_on_deck(figure, s, side, sim.feet_body.y, where)


## The sole's heel, middle (under the ankle) and ball, from the rest model, carried by the posed foot:
## on the deck's plane under the foot (foot_basis through foot_grounds) and the lowest of them on the deck.
func _assert_sole_on_deck(figure: SailorFigure, s: FigureSkeleton, side: int, deck_y: float, where: String) -> void:
	var body: SkinnedSailor = figure.skinned
	var foot: int = body.joint_bone("ankle", side)
	var skeleton: Skeleton3D = body.skeleton
	var rest: Transform3D = skeleton.get_bone_global_rest(foot)
	var toes_rest: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("ball_l" if side == FigureSkeleton.LEFT else "ball_r")).origin
	var ankle_rest: Vector3 = rest.origin
	var sole_points: PackedVector3Array = PackedVector3Array([
		Vector3(ankle_rest.x, 0.0, ankle_rest.z + 0.25 * s.foot_length_m),
		Vector3(ankle_rest.x, 0.0, ankle_rest.z),
		Vector3(toes_rest.x, 0.0, toes_rest.z)])
	var moved: Transform3D = body.drawn_global(foot) * rest.inverse()
	var normal: Vector3 = s.foot_basis(side).y
	var lowest_y: float = INF
	for point: Vector3 in sole_points:
		var posed: Vector3 = moved * point
		assert_lt(absf((posed - s.foot_grounds[side]).dot(normal)), ON_DECK_M, "sole on the foot's plane, foot %d, %s" % [side, where])
		lowest_y = minf(lowest_y, posed.y)
	assert_almost_eq(lowest_y, deck_y, ON_DECK_M, "sole on the deck, foot %d, %s" % [side, where])


## Another height is one even scale of the whole body: the bones still lie on the joints.
func test_a_taller_sailor_is_the_body_scaled_evenly() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
	var figure: SailorFigure = _figure(sim, 1.9)
	var s: FigureSkeleton = _settled(sim, figure)
	assert_almost_eq(figure.skinned.scale.distance_to(Vector3.ONE * 1.9 / 1.75), 0.0, 1e-5, "one even scale")
	_assert_on_joints(figure, s, "1.9 m")


## The frames draw between the last two solved poses: half way at a share of a half, the new pose at 1;
## a pose after seven ticks without one draws over eight ticks.
func test_frames_draw_between_the_last_two_poses() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
	var figure: SailorFigure = _figure(sim)
	_settled(sim, figure)
	var body: SkinnedSailor = figure.skinned
	var hand: int = body.joint_bone("wrist", FigureSkeleton.RIGHT)
	var before: Vector3 = body.target_global(hand).origin
	# The body moves: the boom swung a little.
	sim.time_s += DT
	figure.pose_sailing(sim, _boom_dir(sim).rotated(Vector3.UP, 0.15), _grip_offset(sim))
	var after: Vector3 = body.target_global(hand).origin
	assert_gt(before.distance_to(after), 0.01, "the hand moved between the ticks")
	body.apply_pose(0.0)
	body.skeleton.force_update_all_bone_transforms()
	assert_lt(_bone_head(figure, hand).distance_to(before), 0.002, "share 0: the previous pose")
	body.apply_pose(1.0)
	body.skeleton.force_update_all_bone_transforms()
	assert_lt(_bone_head(figure, hand).distance_to(after), 0.002, "share 1: the new pose")
	body.apply_pose(0.5)
	body.skeleton.force_update_all_bone_transforms()
	assert_lt(_bone_head(figure, hand).distance_to(before.lerp(after, 0.5)), 0.01, "share 0.5: half way")
	assert_eq(body.gap_ticks(), 1, "posed every tick")
	for i: int in 7:
		figure.tick_without_pose()
	sim.time_s += 8.0 * DT
	figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim))
	assert_eq(body.gap_ticks(), 8, "posed every eighth tick: drawn over eight ticks")
	# After a long gap (a reset, a fall) the bones go straight to the new pose.
	sim.time_s += 2.0
	figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim))
	assert_eq(body.solved_rotation(hand), body.previous_rotation(hand), "snapped: nothing to draw between")


## A far board (WindsurferNode.set_far_away) does not pose its fingers and toes: they keep their pose
## while the hand opens and the foot presses.
func test_a_far_board_leaves_its_fingers_and_toes() -> void:
	var sim: WindsurferSim = _sail(18.0, 180.0, 8.0)
	var figure: SailorFigure = _figure(sim)
	_settled(sim, figure)
	var body: SkinnedSailor = figure.skinned
	# The rig flipping lets the back hand go (it opens).
	var free_hand: int = 1 - figure.skeleton.front_side()
	var suffix: String = "_l" if free_hand == FigureSkeleton.LEFT else "_r"
	var finger: int = body.bone_index("index_02" + suffix)
	var toes: int = body.bone_index("ball" + suffix)
	assert_true(body.is_detail_bone(finger) and body.is_detail_bone(toes), "fingers and toes are the detail")
	var finger_closed: Quaternion = body.solved_rotation(finger)
	var toes_before: Quaternion = body.solved_rotation(toes)
	figure.set_far_away(true)
	sim.feet_roll_press = 1.0
	for i: int in 30:
		sim.time_s += DT
		figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim), Vector3.ZERO, true)
	assert_gt(figure.skeleton.hand_open[free_hand], 0.5, "the hand that let go is open")
	assert_eq(body.solved_rotation(finger), finger_closed, "a far board's finger stays")
	assert_eq(body.solved_rotation(toes), toes_before, "a far board's toes stay")
	figure.set_far_away(false)
	sim.time_s += DT
	figure.pose_sailing(sim, _boom_dir(sim), _grip_offset(sim), Vector3.ZERO, true)
	assert_gt(rad_to_deg(body.solved_rotation(finger).angle_to(finger_closed)), 10.0, "near again, the open hand's fingers open")
	sim.feet_roll_press = 0.0


## The harness lines end at the hook: the model's own once sailor_bones.json has its place (then the
## hook rides on the pelvis bone), the skeleton's until then.
func test_harness_lines_end_at_the_hook() -> void:
	for heading: float in HEADINGS:
		var sim: WindsurferSim = _sail(18.0, heading, 8.0)
		var figure: SailorFigure = _figure(sim)
		var s: FigureSkeleton = _settled(sim, figure)
		assert_true(s.hooked, "hooked in at 18 kt")
		for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
			var line: PackedVector3Array = s.harness_lines[side]
			assert_lt(line[line.size() - 1].distance_to(s.hook), 1e-4, "the line ends at the hook")
		var model_hook: Vector3 = figure.skinned.hook_offset()
		var pelvis: Transform3D = figure.skinned.drawn_global(figure.skinned.joint_bone("pelvis", 0))
		if model_hook != Vector3.INF:
			# The hook on the pelvis bone: its place in the pelvis's axes, turned with the pelvis.
			assert_lt((s.pelvis + s.pelvis_basis * model_hook).distance_to(s.hook), 1e-4, "the model's hook")
		else:
			assert_lt(s.hook.distance_to(s.pelvis + s.pelvis_basis * Vector3(0.0, FigureSkeleton.HOOK_UP_M, -FigureSkeleton.HOOK_FORWARD_M)), 1e-4,
				"the skeleton's hook until the model has one")
		assert_lt(pelvis.origin.distance_to(s.pelvis), ON_JOINT_M, "the pelvis bone where the hook hangs from")


## A tack, a gybe, a fall and the waterstart after it, sailed by the game's own windsurfer node (its
## controller, its drawn rig, its fall and rise): no error, no bone that is not a number, and no bone's
## head moving further in a tick than the skeleton's joints moved (plus a centimetre; fingers three, as
## they ride on the turning hand). The rise after the waterstart included.
func test_manoeuvres_run_without_a_bone_jumping() -> void:
	for manoeuvre: String in ["tack", "gybe", "fall"]:
		var worst: Dictionary = _sail_manoeuvre(manoeuvre)
		gut.p("%s: worst bone step %.3f m (%s) against the joints' %.3f m; worst finger step over the joints %.3f m; worst turn %.1f deg (%s)" % [
			manoeuvre, worst["bone_m"], worst["bone_name"], worst["joints_m"], worst["finger_over_m"], worst["turn_deg"], worst["turn_name"]])
		assert_lt(worst["over_m"], JUMP_OVER_JOINTS_M, "%s: no bone jumps beyond the joints (%s)" % [manoeuvre, worst["over_name"]])
		assert_lt(worst["finger_over_m"], FINGER_JUMP_OVER_JOINTS_M, "%s: no finger jumps beyond the joints" % manoeuvre)
		assert_true(worst["finite"], "%s: every bone a number" % manoeuvre)
		if manoeuvre == "fall":
			assert_true(worst["fell"], "it fell")
			assert_true(worst["rose"], "and got up again after the waterstart")


## Sails one manoeuvre with the windsurfer node and returns the worst steps seen.
func _sail_manoeuvre(manoeuvre: String) -> Dictionary:
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.start_heading_deg = 180.0
	add_child_autofree(node)
	node.set_physics_process(false)
	node.sim.wind_config = node.sim.wind_config.duplicate()
	node.sim.wind_config.speed_kt = 18.0
	node.sim.wind = WindField.new(node.sim.wind_config)
	node.reset()
	var figure: SailorFigure = node.find_child("SailorFigure", true, false) as SailorFigure
	var body: SkinnedSailor = figure.skinned
	var start_s: float = 20.0
	var end_s: float = start_s + (30.0 if manoeuvre == "fall" else 12.0)
	var worst: Dictionary = {"bone_m": 0.0, "bone_name": "", "joints_m": 0.0, "over_m": -1.0, "over_name": "", "finger_over_m": -1.0,
		"turn_deg": 0.0, "turn_name": "", "finite": true, "fell": false, "rose": false}
	var last_heads: PackedVector3Array = PackedVector3Array()
	var last_bases: Array[Basis] = []
	var last_joints: PackedVector3Array = PackedVector3Array()
	var was_fallen: bool = false
	while node.sim.time_s < end_s:
		var now: float = node.sim.time_s
		_press_keys(manoeuvre, now, start_s)
		if manoeuvre == "fall" and now >= start_s and not worst["fell"]:
			node.sim.force_fall("catapult")
		node.sail(DT)
		node.step_physics(DT)
		node.after_step()
		if node.is_fallen():
			worst["fell"] = true
			was_fallen = true
		elif was_fallen:
			worst["rose"] = true
		if now < start_s - 2.0:
			continue
		var root: Transform3D = figure.root_transform()
		var heads: PackedVector3Array = PackedVector3Array()
		var bases: Array[Basis] = []
		for bone: int in body.bone_count():
			var place: Transform3D = body.target_global(bone)
			heads.append(root * place.origin)
			bases.append(root.basis * place.basis)
			if not place.is_finite():
				worst["finite"] = false
		var joints: PackedVector3Array = _joints(figure.skeleton, root)
		if not last_heads.is_empty():
			var joints_m: float = 0.0
			for j: int in joints.size():
				joints_m = maxf(joints_m, joints[j].distance_to(last_joints[j]))
			for bone: int in body.bone_count():
				var step_m: float = heads[bone].distance_to(last_heads[bone])
				var over_m: float = step_m - joints_m
				var bone_name: String = body.skeleton.get_bone_name(bone)
				if body.is_detail_bone(bone):
					worst["finger_over_m"] = maxf(worst["finger_over_m"], over_m)
				elif over_m > worst["over_m"]:
					worst["over_m"] = over_m
					worst["over_name"] = "%s at %.2f s" % [bone_name, now - start_s]
				if step_m > worst["bone_m"]:
					worst["bone_m"] = step_m
					worst["bone_name"] = "%s at %.2f s" % [bone_name, now - start_s]
					worst["joints_m"] = joints_m
				var turn_deg: float = rad_to_deg(Quaternion(last_bases[bone].orthonormalized()).angle_to(Quaternion(bases[bone].orthonormalized())))
				if turn_deg > worst["turn_deg"]:
					worst["turn_deg"] = turn_deg
					worst["turn_name"] = "%s at %.2f s" % [bone_name, now - start_s]
		last_heads = heads
		last_bases = bases
		last_joints = joints
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	return worst


## The skeleton's joints in the board's axes (through the figure's root, which the fall and the rise move).
func _joints(s: FigureSkeleton, root: Transform3D) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array([s.pelvis, s.spine, s.neck, s.head])
	for list: PackedVector3Array in [s.hips, s.knees, s.ankles, s.shoulders, s.elbows, s.wrists, s.hands]:
		points.append_array(list)
	for i: int in points.size():
		points[i] = root * points[i]
	return points


## The keys a player presses (as figure_view.gd and tools/matrix.sh): Space for a tack; a short bear-away
## and then Space for a gybe.
func _press_keys(manoeuvre: String, now: float, start_s: float) -> void:
	if manoeuvre == "fall":
		return
	var space_s: float = start_s if manoeuvre == "tack" else start_s + 2.0
	if manoeuvre == "gybe":
		if now >= start_s and now < start_s + 0.6:
			Input.action_press("steer_left")
		else:
			Input.action_release("steer_left")
	if now >= space_s and now < space_s + 0.1:
		Input.action_press("tack")
	else:
		Input.action_release("tack")
