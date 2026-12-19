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
## In a tick a bone's head moves at most this much further than the old figure's parts (the capsules
## on the same joints) moved in their largest tick, and a finger this much (it rides on the turning hand).
const JUMP_OVER_OLD_M: float = 0.01
const FINGER_JUMP_OVER_OLD_M: float = 0.05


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
## In a footstrap (wave 3) the sole tilts down to the rail about the ball of the foot, which stands on the
## pad under the strap (FigureStraps: the pad's top under the strap's middle), so the ball is checked there.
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
	if s.in_straps:
		var front: bool = side == s.front_side()
		var pad_y: float = s.straps.middles[FigureStraps.index_of(s.windward_side(), front)].y
		var ball: Vector3 = moved * sole_points[2]
		assert_almost_eq(ball.y, pad_y, ON_DECK_M, "the ball of the foot on the strap's pad, foot %d, %s" % [side, where])
		assert_lt(lowest_y, ball.y, "the heel lower, down to the rail, foot %d, %s" % [side, where])
		return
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
## controller, its drawn rig, its fall and rise), once with the capsule figure and once with the detailed
## body (the physics is the same both times): no error, every bone a number, and no bone of the detailed
## body moves further in a tick than the old figure's parts (their middles and ends) moved in their
## largest tick of the same manoeuvre (plus a centimetre; a finger five, as it rides on the turning hand
## up to 19 cm from the wrist). Tick by tick the two bodies differ a little: the detailed hand reaches
## 4.5 cm further (the boom in the fingers), so an elbow that swings over (a regrip in a tack or a gybe:
## FigureSkeleton) does so a tick or two apart in the two.
func test_manoeuvres_run_without_a_bone_jumping() -> void:
	for manoeuvre: String in ["tack", "gybe", "fall"]:
		var old: Dictionary = _sail_manoeuvre(manoeuvre, false)
		var new: Dictionary = _sail_manoeuvre(manoeuvre, true)
		var old_largest_m: float = _largest(old["steps"])
		var largest_m: float = _largest(new["steps"])
		var finger_largest_m: float = _largest(new["finger_steps"])
		gut.p("%s: the largest step in a tick of a bone %.3f m, of a finger or toe %.3f m, of an old part %.3f m; the largest turn of a bone in a tick %.1f deg (%s)" % [
			manoeuvre, largest_m, finger_largest_m, old_largest_m, new["turn_deg"], new["turn_name"]])
		assert_gt(old_largest_m, 0.0, "%s: the old figure moved" % manoeuvre)
		assert_lt(largest_m, old_largest_m + JUMP_OVER_OLD_M, "%s: no bone jumps further than the old figure's parts" % manoeuvre)
		assert_lt(finger_largest_m, old_largest_m + FINGER_JUMP_OVER_OLD_M, "%s: no finger jumps further than the old figure's parts" % manoeuvre)
		assert_true(new["finite"], "%s: every bone a number" % manoeuvre)
		if manoeuvre == "fall":
			assert_true(new["fell"], "it fell")
			assert_true(new["rose"], "and got up again after the waterstart")


static func _largest(values: PackedFloat64Array) -> float:
	var largest: float = 0.0
	for value: float in values:
		largest = maxf(largest, value)
	return largest


## Sails one manoeuvre with the windsurfer node, the detailed body or the capsules, and returns per tick
## the largest step of a bone's head (the fingers and toes apart) or of a capsule part, in the board's
## axes, and the largest turn of a bone in a tick.
func _sail_manoeuvre(manoeuvre: String, detailed: bool) -> Dictionary:
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = detailed
	node.start_heading_deg = 180.0
	add_child_autofree(node)
	node.set_physics_process(false)
	node.sim.wind_config = node.sim.wind_config.duplicate()
	node.sim.wind_config.speed_kt = 18.0
	node.sim.wind = WindField.new(node.sim.wind_config)
	node.reset()
	var figure: SailorFigure = node.find_child("SailorFigure", true, false) as SailorFigure
	var start_s: float = 20.0
	var end_s: float = start_s + (30.0 if manoeuvre == "fall" else 12.0)
	var result: Dictionary = {"turn_deg": 0.0, "turn_name": "", "finite": true, "fell": false, "rose": false}
	# Packed arrays are values: filled here and put into the result at the end.
	var steps: PackedFloat64Array = PackedFloat64Array()
	var finger_steps: PackedFloat64Array = PackedFloat64Array()
	var last: Array[Transform3D] = []
	var was_fallen: bool = false
	while node.sim.time_s < end_s:
		var now: float = node.sim.time_s
		_press_keys(manoeuvre, now, start_s)
		if manoeuvre == "fall" and now >= start_s and not result["fell"]:
			node.sim.force_fall("catapult")
		node.sail(DT)
		node.step_physics(DT)
		node.after_step()
		if node.is_fallen():
			result["fell"] = true
			was_fallen = true
		elif was_fallen:
			result["rose"] = true
		if now < start_s - 2.0:
			continue
		var places: Array[Transform3D] = _drawn_parts(figure)
		if not last.is_empty():
			var step_m: float = 0.0
			var finger_step_m: float = 0.0
			for i: int in places.size():
				var moved_m: float = places[i].origin.distance_to(last[i].origin)
				if detailed and figure.skinned.is_detail_bone(i):
					finger_step_m = maxf(finger_step_m, moved_m)
				else:
					step_m = maxf(step_m, moved_m)
				if detailed:
					var turn_deg: float = rad_to_deg(Quaternion(last[i].basis.orthonormalized()).angle_to(Quaternion(places[i].basis.orthonormalized())))
					if turn_deg > result["turn_deg"]:
						result["turn_deg"] = turn_deg
						result["turn_name"] = "%s at %.2f s" % [figure.skinned.skeleton.get_bone_name(i), now - start_s]
					if not places[i].is_finite():
						result["finite"] = false
			steps.append(step_m)
			finger_steps.append(finger_step_m)
		last = places
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	result["steps"] = steps
	result["finger_steps"] = finger_steps
	return result


## Where every bone (the detailed body: read back from the skeleton, as drawn at the tick) or every
## capsule part is, in the board's axes (through the figure's root, which the fall and the rise move).
func _drawn_parts(figure: SailorFigure) -> Array[Transform3D]:
	var root: Transform3D = figure.root_transform()
	var places: Array[Transform3D] = []
	if figure.skinned != null:
		figure.skinned.apply_pose(1.0)
		figure.skinned.skeleton.force_update_all_bone_transforms()
		for bone: int in figure.skinned.bone_count():
			places.append(root * figure.skinned.drawn_global(bone))
		return places
	# The capsules: each part's middle and, for a capsule or a tube, both its ends (where the joints are:
	# a capsule's end moves with its joint, its middle only half as far).
	var parts_root: Node3D = figure.get_child(0) as Node3D
	for part: Node in parts_root.get_children():
		if not part is Node3D or (part as Node3D).name.begins_with("HarnessLine"):
			continue
		var place: Transform3D = root * (part as Node3D).transform
		places.append(place)
		var half_m: float = 0.0
		if part is MeshInstance3D and (part as MeshInstance3D).mesh is CapsuleMesh:
			var capsule: CapsuleMesh = (part as MeshInstance3D).mesh as CapsuleMesh
			half_m = 0.5 * capsule.height - capsule.radius
		elif part is MeshInstance3D and (part as MeshInstance3D).mesh is CylinderMesh:
			half_m = 0.5 * ((part as MeshInstance3D).mesh as CylinderMesh).height
		if half_m > 0.0:
			places.append(Transform3D(place.basis, place * Vector3(0.0, half_m, 0.0)))
			places.append(Transform3D(place.basis, place * Vector3(0.0, -half_m, 0.0)))
	return places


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


# --- The kit (F2.2) -------------------------------------------------------------------------------------


## A node standing in for a spot's sailing scene (SpotSailing holds its Spot in `spot`).
func _spot_scene(spot_id: String) -> Node3D:
	var script: GDScript = GDScript.new()
	script.source_code = "extends Node3D\nvar spot: Spot = null\n"
	script.reload()
	var scene: Node3D = Node3D.new()
	scene.set_script(script)
	var spot: Spot = Spot.new()
	spot.id = spot_id
	scene.set("spot", spot)
	add_child_autofree(scene)
	return scene


## The outfit by the place: Sotavento warm, everything else cold; the figure finds its place by itself
## (walking up to the sailing scene), as the player's board, an AI board beside it or a LAN puppet would.
func test_the_outfit_by_the_spot() -> void:
	assert_eq(SailorKit.outfit_for("sotavento"), SailorKit.WARM, "Sotavento: warm")
	assert_eq(SailorKit.outfit_for(SailorKit.LAKE), SailorKit.COLD, "the lake: cold")
	assert_eq(SailorKit.outfit_for(SailorKit.OPEN_WATER), SailorKit.COLD, "the open water: cold")
	assert_eq(SailorKit.outfit_for("somewhere_new"), SailorKit.COLD, "a spot not in the table: cold")
	var sim: WindsurferSim = _sim(12.0, 180.0)
	for spot_id: String in ["sotavento", "elsewhere"]:
		var scene: Node3D = _spot_scene(spot_id)
		var board: Node3D = Node3D.new()
		scene.add_child(board)
		var figure: SailorFigure = SailorFigure.new()
		board.add_child(figure)
		figure.build(sim.sailor_config)
		assert_eq(figure.place, spot_id, "the figure found its spot")
		assert_eq(figure.outfit, SailorKit.WARM if spot_id == "sotavento" else SailorKit.COLD, "and dressed for it")
	var open: SailorFigure = _figure(sim)
	assert_eq(open.place, SailorKit.OPEN_WATER, "no spot above it: the open water")
	assert_eq(open.outfit, SailorKit.COLD)


## Each outfit sets the wetsuit's reach on the body's shader and shows its kit parts: the warm one the
## short suit and bare feet, the cold one the full suit and the shoes; helmet, glasses, vest, lycra,
## harness and hook in both. A part the model lacks is skipped.
func test_the_outfits_dress_the_body() -> void:
	var sim: WindsurferSim = _sim(12.0, 180.0)
	var figure: SailorFigure = _figure(sim)
	var body: SkinnedSailor = figure.skinned
	var outfits: Dictionary = SkinnedSailor.bone_list().get("outfits", {})
	var parts: Dictionary = SkinnedSailor.bone_list().get("kit_parts", {})
	for outfit: String in [SailorKit.WARM, SailorKit.COLD]:
		SailorKit.dress(body, outfit)
		var numbers: Dictionary = outfits[outfit]
		assert_almost_eq(float(body.body.get_instance_shader_parameter("sleeve_to")), float(numbers["sleeve_to"]), 1e-4, "the sleeves, " + outfit)
		assert_almost_eq(float(body.body.get_instance_shader_parameter("leg_to")), float(numbers["leg_to"]), 1e-4, "the legs, " + outfit)
		for part_name: String in parts:
			if not part_name.begins_with("Kit_") or body.model.find_child(part_name, true, false) == null:
				continue
			var worn: bool = outfit in ((parts[part_name] as Dictionary).get("outfits", []) as Array)
			assert_eq(SailorKit.is_worn(body, part_name), worn, "%s in the %s outfit" % [part_name, outfit])
	SailorKit.dress(body, SailorKit.WARM)
	if body.model.find_child("Kit_Shoe_L", true, false) != null:
		assert_false(SailorKit.is_worn(body, "Kit_Shoe_L"), "bare feet in the warm water")
	if body.model.find_child("Kit_Helmet", true, false) != null:
		assert_true(SailorKit.is_worn(body, "Kit_Helmet"), "the helmet always")


## The lycra takes the race's colour where the sail does (WindsurferNode.set_sail_colour), also after the
## figure is built again (a change of gear).
func test_the_lycra_takes_the_race_colour() -> void:
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = true
	add_child_autofree(node)
	var colour: Color = Color(0.1, 0.6, 0.9)
	node.set_sail_colour(colour)
	var lycra: GeometryInstance3D = node.find_child("Kit_Lycra", true, false) as GeometryInstance3D
	if lycra == null:
		pass_test("no lycra in the model yet")
		return
	assert_eq(lycra.get_instance_shader_parameter(SailorKit.LYCRA_COLOUR_UNIFORM), colour, "the lycra in the race's colour")
	node.change_gear(null)
	lycra = node.find_child("Kit_Lycra", true, false) as GeometryInstance3D
	assert_eq(lycra.get_instance_shader_parameter(SailorKit.LYCRA_COLOUR_UNIFORM), colour, "kept after a change of gear")


## Each racer has a look of its own (wave 3; the join's review: every lycra showed the number 7): a race
## number from 1 to 99, the kit's colours and glasses on about one racer in four, the same every time for
## the same board, and a board takes it from its name above the mast (or its sail's colour), also after its
## figure is built again.
func test_each_racer_has_a_look_of_its_own() -> void:
	var sim: WindsurferSim = _sim(12.0, 180.0)
	var figure: SailorFigure = _figure(sim)
	var first: Dictionary = figure.dress_racer(hash("Lena"))
	assert_eq(figure.dress_racer(hash("Lena")), first, "the same look for the same board")
	var lycra: GeometryInstance3D = figure.skinned.model.find_child("Kit_Lycra", true, false) as GeometryInstance3D
	assert_eq(int(lycra.get_instance_shader_parameter("race_number")), int(first["race_number"]), "the number on the lycra")
	var glasses: GeometryInstance3D = figure.skinned.model.find_child("Kit_Glasses", true, false) as GeometryInstance3D
	assert_eq(float(glasses.get_instance_shader_parameter("glasses_worn")), 1.0 if first["glasses"] else 0.0, "the glasses worn or not")
	var numbers: Dictionary = {}
	var helmets: Dictionary = {}
	var with_glasses: int = 0
	for i: int in 40:
		var look: Dictionary = figure.dress_racer(hash("racer %d" % i))
		assert_between(int(look["race_number"]), 1, 99, "a race number")
		numbers[look["race_number"]] = true
		helmets[look.get("helmet_colours", "")] = true
		with_glasses += 1 if look["glasses"] else 0
	assert_gt(numbers.size(), 25, "numbers of their own")
	assert_gt(helmets.size(), 4, "helmets of several colours")
	assert_between(with_glasses, 4, 18, "glasses on about one racer in four")
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = true
	add_child_autofree(node)
	node.set_name_label("Tobias")
	var board_lycra: GeometryInstance3D = node.find_child("Kit_Lycra", true, false) as GeometryInstance3D
	assert_eq(int(board_lycra.get_instance_shader_parameter("race_number")), 1 + posmod(hash("Tobias"), 99), "the board's number from its name")
	node.change_gear(null)
	board_lycra = node.find_child("Kit_Lycra", true, false) as GeometryInstance3D
	assert_eq(int(board_lycra.get_instance_shader_parameter("race_number")), 1 + posmod(hash("Tobias"), 99), "kept after a change of gear")
