extends GutTest
## The sailor's detailed body (Game/assets/models/sailor/sailor.glb, built by
## tools/blender/build_sailor.py; the page is Documentation/reports/graphics_overhaul/SKELETON.md):
## it loads with one skeleton, every bone of the bone list is where the list says, its joint-to-joint
## lengths are FigureSkeleton's (so nothing stretches when the game lays the bones on its joints), it
## faces the bow, it is within the triangle budget, and the names and the limb coordinates the suit's
## shader and the game look for are there.

const MODEL_PATH: String = "res://assets/models/sailor/sailor.glb"
const BONES_PATH: String = "res://assets/models/sailor/sailor_bones.json"
const SAILOR_CONFIG_PATH: String = "res://config/sailor_default.tres"
const SUIT_SHADER_PATH: String = "res://windsurfer/sailor_suit.gdshader"
## The brief's limits: lengths within 1 cm of the game's, at most 30 000 triangles.
const LENGTH_TOLERANCE_M: float = 0.01
const MAX_TRIANGLES: int = 30000
## A bone's place in the model against the bone list (the list is rounded to 0.01 mm).
const POSITION_TOLERANCE_M: float = 0.001
const BODY_MESH: String = "Body"
const BODY_SURFACE: String = "body_suit"
## The zones the builder stores in UV2.y as (zone + 0.5) / 8 (tools/blender/sailor_zones.py).
const ZONE_SLOTS: int = 8
const ZONE_HEAD: int = 1
const ZONE_ARM: int = 2
const ZONE_LEG: int = 3
const ZONE_HAND: int = 4
const ZONE_FOOT: int = 5
const ZONE_EYE: int = 6
const ZONE_NAIL: int = 7
const TWIST_BONES: PackedStringArray = [
	"upperarm_twist_l", "lowerarm_twist_l", "thigh_twist_l", "upperarm_twist_r", "lowerarm_twist_r", "thigh_twist_r",
]

var _model: Node3D
var _skeleton: Skeleton3D
var _body: MeshInstance3D
var _list: Dictionary = {}
var _figure: FigureSkeleton


func before_all() -> void:
	_model = (load(MODEL_PATH) as PackedScene).instantiate() as Node3D
	var skeletons: Array[Node] = _model.find_children("*", "Skeleton3D", true, false)
	if skeletons.size() > 0:
		_skeleton = skeletons[0] as Skeleton3D
	_body = _model.find_child(BODY_MESH, true, false) as MeshInstance3D
	_list = JSON.parse_string(FileAccess.get_file_as_string(BONES_PATH)) as Dictionary
	var config: SailorConfig = load(SAILOR_CONFIG_PATH) as SailorConfig
	_figure = FigureSkeleton.new(config.height_m)


func after_all() -> void:
	_model.free()


func test_the_model_loads_with_one_skeleton_and_the_body_on_it() -> void:
	assert_not_null(_model, "sailor.glb loads as a scene")
	assert_eq(_model.find_children("*", "Skeleton3D", true, false).size(), 1, "one Skeleton3D")
	assert_true(_body != null, "the body's mesh is called Body")
	assert_eq(_body.get_parent(), _skeleton, "Body sits on the skeleton (skinned)")
	assert_not_null(_body.skin, "Body has a skin")


func test_every_bone_of_the_list_is_in_the_skeleton_where_the_list_puts_it() -> void:
	var bones: Array = _list["bones"]
	assert_eq(_skeleton.get_bone_count(), bones.size(), "the skeleton has exactly the bones of the list")
	for entry: Variant in bones:
		var bone: Dictionary = entry as Dictionary
		var index: int = _skeleton.find_bone(str(bone["name"]))
		assert_true(index >= 0, "bone %s exists" % bone["name"])
		if index < 0:
			continue
		var parent: int = _skeleton.get_bone_parent(index)
		var parent_name: String = _skeleton.get_bone_name(parent) if parent >= 0 else ""
		assert_eq(parent_name, str(bone["parent"]), "%s's parent" % bone["name"])
		var rest: Transform3D = _skeleton.get_bone_global_rest(index)
		var head: Vector3 = _vector(bone["head"])
		var tail: Vector3 = _vector(bone["tail"])
		assert_lt(rest.origin.distance_to(head), POSITION_TOLERANCE_M, "%s's head is where the list says" % bone["name"])
		# The bone's own y axis runs along it, from its head to its tail (the convention the list states).
		assert_gt(rest.basis.y.normalized().dot((tail - head).normalized()), 0.999, "%s's y axis runs along it" % bone["name"])


func test_the_joint_to_joint_lengths_are_figure_skeletons() -> void:
	var hip_mid: Vector3 = 0.5 * (_bone_head("thigh_l") + _bone_head("thigh_r"))
	var shoulder_mid: Vector3 = 0.5 * (_bone_head("upperarm_l") + _bone_head("upperarm_r"))
	_assert_length(hip_mid.distance_to(shoulder_mid), _figure.torso_m, "hips to shoulders")
	_assert_length(_bone_head("upperarm_l").distance_to(_bone_head("upperarm_r")), 2.0 * _figure.shoulder_half_m, "between the shoulder joints")
	_assert_length(_bone_head("thigh_l").distance_to(_bone_head("thigh_r")), 2.0 * _figure.hip_half_m, "between the hip joints")
	var head_middle: Vector3 = _vector((_list["joints"]["head"] as Dictionary)["position"])
	_assert_length(shoulder_mid.distance_to(head_middle), _figure.neck_m, "shoulder line to the middle of the head")
	for side: String in ["l", "r"]:
		_assert_length(_bone_head("thigh_" + side).distance_to(_bone_head("calf_" + side)), _figure.thigh_m, "thigh " + side)
		_assert_length(_bone_head("calf_" + side).distance_to(_bone_head("foot_" + side)), _figure.shin_m, "shin " + side)
		_assert_length(_bone_head("upperarm_" + side).distance_to(_bone_head("lowerarm_" + side)), _figure.upper_arm_m, "upper arm " + side)
		_assert_length(_bone_head("lowerarm_" + side).distance_to(_bone_head("hand_" + side)), _figure.forearm_m, "forearm " + side)


func test_the_feet_have_the_game_s_length_and_ankle_height() -> void:
	# Measured on the mesh itself: the vertices of the foot zone (and the toe nails) of each side.
	var arrays: Array = _body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var limb: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for side: String in ["l", "r"]:
		# The sailor's left is -X, his right +X.
		var sign_x: float = -1.0 if side == "l" else 1.0
		var front: float = INF
		var back: float = -INF
		var sole: float = INF
		for index: int in vertices.size():
			var zone: int = _zone(limb[index])
			var vertex: Vector3 = vertices[index]
			if (zone == ZONE_FOOT or zone == ZONE_NAIL) and vertex.y < 0.2 and vertex.x * sign_x > 0.0:
				front = minf(front, vertex.z)
				back = maxf(back, vertex.z)
				sole = minf(sole, vertex.y)
		_assert_length(back - front, _figure.foot_length_m, "foot %s, heel to toes" % side)
		_assert_length(_bone_head("foot_" + side).y - sole, _figure.ankle_height_m, "ankle %s above the sole" % side)


func test_the_sailor_faces_the_bow_with_his_right_hand_on_plus_x() -> void:
	assert_gt(_bone_head("hand_r").x, 0.3, "the right hand is on +X")
	assert_lt(_bone_head("hand_l").x, -0.3, "the left hand is on -X")
	var head_middle: Vector3 = _vector((_list["joints"]["head"] as Dictionary)["position"])
	# The nose: the head zone's vertex furthest forward. Forward is -Z.
	var arrays: Array = _body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var limb: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var nose_z: float = INF
	for index: int in vertices.size():
		if _zone(limb[index]) == ZONE_HEAD and vertices[index].y > head_middle.y - 0.1:
			nose_z = minf(nose_z, vertices[index].z)
	assert_lt(nose_z, head_middle.z - 0.08, "the face is toward -Z")
	assert_gt(_bone_head("ball_l").y, -0.01, "the feet stand on y = 0")
	assert_lt(_bone_head("ball_l").z, _bone_head("foot_l").z, "the toes point to -Z")


func test_the_body_is_within_the_triangle_budget_with_four_weights_a_vertex() -> void:
	var triangles: int = 0
	for surface: int in _body.mesh.get_surface_count():
		triangles += (_body.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_lte(triangles, MAX_TRIANGLES, "at most 30 000 triangles at full detail (%d)" % triangles)
	assert_gt(triangles, 20000, "the full-detail body, not a simplified one (%d)" % triangles)
	var format: int = _body.mesh.surface_get_format(0)
	assert_eq(format & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS, 0, "at most four bones per vertex")


func test_the_names_of_skeleton_md_are_there() -> void:
	assert_eq(_body.mesh.get_surface_count(), 1, "Body has one surface")
	assert_eq((_body.mesh as ArrayMesh).surface_get_name(0), BODY_SURFACE, "its surface is body_suit")
	var material: Material = _body.mesh.surface_get_material(0)
	assert_true(material != null and material.resource_name == BODY_SURFACE, "its material is body_suit")
	for bone: String in TWIST_BONES:
		assert_true(_skeleton.find_bone(bone) >= 0, "twist bone " + bone)
	var fingers: Dictionary = _list["fingers"]
	assert_eq(fingers.size(), 10, "five finger chains a hand")
	for chain: String in fingers:
		for bone: Variant in fingers[chain] as Array:
			assert_true(_skeleton.find_bone(str(bone)) >= 0, "finger bone %s" % bone)
	for toe: String in ["ball_l", "ball_r"]:
		assert_true(_skeleton.find_bone(toe) >= 0, "toe bone " + toe)
	for joint: String in ["pelvis", "neck", "head", "shoulder_left", "elbow_right", "wrist_left", "hip_right",
			"knee_left", "ankle_right", "toes_left"]:
		assert_true((_list["joints"] as Dictionary).has(joint), "the list names the game's joint " + joint)


func test_the_limb_coordinates_survive_into_godot() -> void:
	var arrays: Array = _body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var limb: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	assert_eq(limb.size(), vertices.size(), "every vertex has its limb coordinate (UV2)")
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(ZONE_SLOTS)
	var wrist_r: Vector3 = _bone_head("hand_r")
	var elbow_r: Vector3 = _bone_head("lowerarm_r")
	var forearm: Vector3 = (wrist_r - elbow_r).normalized()
	var shoulder_r: Vector3 = _bone_head("upperarm_r")
	var low_arm: int = 0
	var high_arm: int = 0
	for index: int in vertices.size():
		var zone: int = _zone(limb[index])
		counts[zone] += 1
		var vertex: Vector3 = vertices[index]
		if vertex.x <= 0.0:
			continue
		# On the right arm: the coordinate is small at the shoulder and near 1 at the wrist; every hand
		# vertex is beyond the plane through the wrist square to the forearm.
		if zone == ZONE_ARM and vertex.distance_to(shoulder_r) < 0.08:
			low_arm += 1
			assert_lt(limb[index].x, 0.2, "an arm vertex at the shoulder is near 0")
		if zone == ZONE_ARM and vertex.distance_to(wrist_r) < 0.03:
			high_arm += 1
			assert_gt(limb[index].x, 0.9, "an arm vertex at the wrist is near 1")
		if zone == ZONE_HAND:
			assert_gt((vertex - wrist_r).dot(forearm), -0.001, "a hand vertex is beyond the wrist")
	assert_gt(low_arm, 0, "some arm vertices sit at the shoulder")
	assert_gt(high_arm, 0, "some arm vertices sit at the wrist")
	for zone: int in ZONE_SLOTS:
		assert_gt(counts[zone], 0, "zone %d has vertices" % zone)


func test_the_suit_shader_has_the_numbers_skeleton_md_names() -> void:
	assert_true(ResourceLoader.exists(SUIT_SHADER_PATH), "sailor_suit.gdshader exists")
	var shader: Shader = load(SUIT_SHADER_PATH) as Shader
	assert_not_null(shader, "it loads as a shader")
	if shader == null:
		return
	var names: PackedStringArray = PackedStringArray()
	for uniform: Dictionary in shader.get_shader_uniform_list():
		names.append(str(uniform["name"]))
	for wanted: String in ["neoprene_colour", "collar_to", "wetness"]:
		assert_true(names.has(wanted), "the suit has the uniform " + wanted)
	# The per-sailor numbers are instance uniforms (one material for the whole fleet).
	for wanted: String in ["sleeve_to", "leg_to", "accent_colour", "skin_colour"]:
		assert_true(shader.code.contains("instance uniform") and shader.code.contains(" " + wanted + " "),
			"the suit has the per-sailor number " + wanted)
	# The outfits in the bone list are a short and a full suit.
	var outfits: Dictionary = _list["outfits"]
	var warm: Dictionary = outfits["warm"]
	var cold: Dictionary = outfits["cold"]
	assert_lt(float(warm["sleeve_to"]), 0.56, "the short suit's sleeves end above the elbow (0.56 of the arm)")
	assert_lt(float(warm["leg_to"]), 0.5, "the short suit's legs end above the knee (0.5 of the leg)")
	assert_gt(float(cold["sleeve_to"]), 0.95, "the full suit's sleeves reach the wrist")
	assert_gt(float(cold["leg_to"]), 0.95, "the full suit's legs reach the ankle")


## B2.0: the body in the test poses of Game/dev/sailor_model_view_poses.gd (on the boom, hiked,
## crouched, twisted, the wrist rolled, on the toes and the heels), skinned as the graphics card does
## it. Skin pressed together inside a deep bend (the elbow's crease, the groin, the back of the knee)
## collapses there as real flesh would and is hidden in the fold, so only a little of it is allowed;
## the surfaces seen from outside (the head, the neck, the back, the shoulder's top, the outside of the
## upper arm and the forearm in a rolled wrist) keep all but at most two triangles (one under the jaw
## collapses when the head turns 110 degrees against the hips).
const POSE_MAX_COLLAPSED: int = 48
const POSE_MAX_SPOILED_SEEN: int = 2
const POSE_MAX_FOLDED: int = 100
const BONES_THAT_MUST_STAY_WHOLE: PackedStringArray = [
	"head", "neck_01", "spine_01", "spine_02", "upperarm_twist_l", "upperarm_twist_r", "lowerarm_twist_l", "lowerarm_twist_r",
]


func test_the_test_poses_bend_the_body_without_collapsing_it() -> void:
	var poser: SailorModelPoses = SailorModelPoses.new(_skeleton)
	for pose: String in SailorModelPoses.POSE_NAMES:
		poser.set_pose(pose)
		var stats: Dictionary = poser.skin_stats(_body)
		var collapsed: int = 0
		var folded: int = 0
		for bone_name: String in stats:
			var entry: Dictionary = stats[bone_name]
			collapsed += int(entry["collapsed"])
			folded += int(entry["folded"])
			if BONES_THAT_MUST_STAY_WHOLE.has(bone_name) and pose != "boom_bent":
				assert_lte(int(entry["collapsed"]) + int(entry["folded"]), POSE_MAX_SPOILED_SEEN,
					"%s: (almost) no triangle of %s collapses or folds" % [pose, bone_name])
		assert_lte(collapsed, POSE_MAX_COLLAPSED, "%s: at most %d collapsed triangles (%d)" % [pose, POSE_MAX_COLLAPSED, collapsed])
		assert_lte(folded, POSE_MAX_FOLDED, "%s: at most %d folded triangles (%d)" % [pose, POSE_MAX_FOLDED, folded])
	poser.set_pose("rest")


func test_a_rolled_wrist_is_shared_by_the_forearm_s_twist_bone() -> void:
	var poser: SailorModelPoses = SailorModelPoses.new(_skeleton)
	for pose: String in ["wrist_in", "wrist_out"]:
		poser.set_pose(pose)
		for side: String in ["l", "r"]:
			assert_almost_eq(absf(poser.rolls_deg["lowerarm_twist_" + side]), 90.0, 0.5, "%s: the %s hand is rolled 90 degrees" % [pose, side])
			# The twist bone turns by half the hand's roll against the forearm (SKELETON.md, section 6).
			# (The poser's own bone places: the skeleton outside the scene tree does not update its own.)
			var globals: Array[Transform3D] = poser.posed_globals()
			var forearm: Basis = globals[_skeleton.find_bone("lowerarm_" + side)].basis
			var twist: Basis = globals[_skeleton.find_bone("lowerarm_twist_" + side)].basis
			var relative: Quaternion = Quaternion(forearm.orthonormalized()).inverse() * Quaternion(twist.orthonormalized())
			assert_almost_eq(rad_to_deg(relative.get_angle()), 45.0, 1.0, "%s: the %s forearm's twist bone turns half" % [pose, side])
		var stats: Dictionary = poser.skin_stats(_body)
		for bone_name: String in ["lowerarm_l", "lowerarm_twist_l", "hand_l", "lowerarm_r", "lowerarm_twist_r", "hand_r"]:
			var entry: Dictionary = stats.get(bone_name, {"collapsed": 0, "folded": 0})
			assert_eq(int(entry["collapsed"]) + int(entry["folded"]), 0, "%s: the forearm and the hand stay whole (%s)" % [pose, bone_name])
	poser.set_pose("rest")


## B2.2: the hands' grip and open poses and the toes' poses in sailor_bones.json exist, name real
## bones and are rotations; the grip closes round a tube of the boom's grip diameter where the list
## says the tube lies in the hand.
const BOOM_GRIP_RADIUS_M: float = 0.0165  # tools/blender/build_rig_models.py BOOM_GRIP_RADIUS
## How far a gripping finger's middle and last joints may lie from the line the builder laid them on
## (the tube's radius, the finger's half thickness and a 2 mm gap: 26.5 mm), and never inside the tube.
const GRIP_JOINT_TOLERANCE_M: float = 0.006


func test_the_hand_and_foot_poses_exist_and_name_real_bones() -> void:
	var hands: Dictionary = _list["hand_poses"]
	var feet: Dictionary = _list["foot_poses"]
	assert_almost_eq(float(hands["tube_radius_m"]), BOOM_GRIP_RADIUS_M, 0.0005, "the grip is made for the boom's grip tube")
	for side: String in ["left", "right"]:
		var suffix: String = "_l" if side == "left" else "_r"
		for pose: String in ["grip", "open"]:
			var rotations: Dictionary = (hands[side] as Dictionary)[pose]
			assert_eq(rotations.size(), 15, "%s %s: the 15 finger and thumb bones" % [side, pose])
			for bone_name: String in rotations:
				assert_true(_skeleton.find_bone(bone_name) >= 0 and bone_name.ends_with(suffix), "%s %s: %s is a bone of that hand" % [side, pose, bone_name])
				assert_almost_eq(_quaternion(rotations[bone_name]).length(), 1.0, 0.001, "%s is a rotation" % bone_name)
		for pose: String in ["flat", "pressed", "lifted"]:
			var toes: Dictionary = (feet[side] as Dictionary)[pose]
			assert_true(toes.has("ball" + suffix), "%s toes %s turn the toe bone" % [side, pose])
	for limit: String in ["up", "down", "roll"]:
		assert_true((feet["ankle_limits_deg"] as Dictionary).has(limit), "the ankle's limit " + limit)
	# The toes bend straight up and down: pressed lowers the tips, lifted raises them, both sides alike.
	var poser: SailorModelPoses = SailorModelPoses.new(_skeleton)
	var tip_heights: Dictionary = {}
	for pose: String in ["flat", "pressed", "lifted"]:
		poser.set_pose("rest")
		for side: String in ["left", "right"]:
			poser.set_local_rotations((feet[side] as Dictionary)[pose])
		poser.apply()
		var globals: Array[Transform3D] = poser.posed_globals()
		var tip_l: Vector3 = globals[_skeleton.find_bone("ball_l")] * Vector3(0.0, 0.0737, 0.0)
		var tip_r: Vector3 = globals[_skeleton.find_bone("ball_r")] * Vector3(0.0, 0.0737, 0.0)
		assert_almost_eq(tip_l.y, tip_r.y, 0.001, "%s: both toes at one height" % pose)
		assert_almost_eq(tip_l.x, -tip_r.x, 0.001, "%s: the toes mirror each other" % pose)
		tip_heights[pose] = tip_l.y
	assert_lt(float(tip_heights["pressed"]), float(tip_heights["flat"]) - 0.01, "pressed toes go down")
	assert_gt(float(tip_heights["lifted"]), float(tip_heights["flat"]) + 0.02, "lifted toes go up")
	poser.set_pose("rest")


func test_the_grip_closes_round_the_boom_s_tube() -> void:
	var hands: Dictionary = _list["hand_poses"]
	var poser: SailorModelPoses = SailorModelPoses.new(_skeleton)
	poser.set_pose("rest")
	for side: String in ["left", "right"]:
		poser.set_local_rotations((hands[side] as Dictionary)["grip"])
	poser.apply()
	var globals: Array[Transform3D] = poser.posed_globals()
	for side: String in ["left", "right"]:
		var suffix: String = "_l" if side == "left" else "_r"
		var entry: Dictionary = hands[side]
		var hand: Transform3D = globals[_skeleton.find_bone("hand" + suffix)]
		var centre: Vector3 = hand * _vector(entry["tube_centre"])
		var axis: Vector3 = (hand.basis * _vector(entry["tube_axis"])).normalized()
		var wanted_m: float = float((entry["finger_line_from_tube_axis_m"] as Dictionary)["index"])
		for finger: String in ["index", "middle", "ring", "pinky"]:
			for joint: String in ["02", "03"]:
				var point: Vector3 = globals[_skeleton.find_bone("%s_%s%s" % [finger, joint, suffix])].origin
				var offset: Vector3 = point - centre
				var from_axis_m: float = (offset - axis * offset.dot(axis)).length()
				assert_almost_eq(from_axis_m, wanted_m, GRIP_JOINT_TOLERANCE_M, "%s %s joint %s: %.1f mm from the tube's axis" % [side, finger, joint, 1000.0 * from_axis_m])
				assert_gt(from_axis_m, BOOM_GRIP_RADIUS_M, "%s %s joint %s is outside the tube" % [side, finger, joint])
		# The tube lies across the hand, and further from the wrist than FigureSkeleton's fist point.
		assert_lt(absf(axis.dot((globals[_skeleton.find_bone("middle_01" + suffix)].origin - hand.origin).normalized())), 0.3,
			"%s: the tube lies across the fingers" % side)
	poser.set_pose("rest")


## B2.1: the race kit. Every part of the list's kit_parts is in the model by its name, of its kind
## (skinned on the skeleton, or rigid under a BoneAttachment3D of its bone), within the budget.
## Wave 3: body and kit together at most 40 000 triangles at full detail (the body has 27 036).
const KIT_MAX_TRIANGLES: int = 12964
const BODY_AND_KIT_MAX_TRIANGLES: int = 40000
const MAX_FILE_BYTES: int = 6 * 1024 * 1024
const LYCRA_SHADER_PATH: String = "res://windsurfer/sailor_lycra.gdshader"


func test_every_kit_part_is_there_of_its_kind_on_its_bone() -> void:
	var kit_parts: Dictionary = _list["kit_parts"]
	var triangles: int = 0
	for part_name: String in kit_parts:
		var entry: Dictionary = kit_parts[part_name]
		var node: MeshInstance3D = _model.find_child(part_name, true, false) as MeshInstance3D
		assert_not_null(node, "the kit part %s is in the model" % part_name)
		if node == null:
			continue
		if bool(entry["skinned"]):
			assert_eq(node.get_parent(), _skeleton, "%s sits on the skeleton (skinned)" % part_name)
			assert_not_null(node.skin, "%s has a skin" % part_name)
		else:
			var attachment: BoneAttachment3D = node.get_parent() as BoneAttachment3D
			assert_not_null(attachment, "%s (rigid) sits under a BoneAttachment3D" % part_name)
			if attachment != null:
				assert_eq(attachment.bone_name, str(entry["bone"]), "%s follows the bone %s" % [part_name, entry["bone"]])
		if part_name != BODY_MESH:
			for surface: int in node.mesh.get_surface_count():
				triangles += (node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_lte(triangles, KIT_MAX_TRIANGLES, "the kit has at most 12 964 triangles (%d)" % triangles)
	var body_triangles: int = (_body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_lte(body_triangles + triangles, BODY_AND_KIT_MAX_TRIANGLES,
		"body and kit together at most 40 000 triangles (%d)" % (body_triangles + triangles))
	assert_gt(triangles, 3000, "the kit is all there (%d triangles)" % triangles)
	var outfits_of_shoes: Array = (kit_parts["Kit_Shoe_L"] as Dictionary)["outfits"]
	assert_false(outfits_of_shoes.has("warm"), "bare feet in the warm outfit")
	var file: FileAccess = FileAccess.open(MODEL_PATH, FileAccess.READ)
	assert_lt(file.get_length(), MAX_FILE_BYTES, "sailor.glb stays under 6 MB (%d bytes)" % file.get_length())


func test_the_lycra_gets_its_shader_with_the_number_by_itself() -> void:
	var lycra: MeshInstance3D = _model.find_child("Kit_Lycra", true, false) as MeshInstance3D
	var material: ShaderMaterial = lycra.mesh.surface_get_material(0) as ShaderMaterial
	assert_not_null(material, "Kit_Lycra's material is a ShaderMaterial (the import's external material)")
	if material != null:
		assert_eq(material.shader.resource_path, LYCRA_SHADER_PATH, "it is the lycra's shader")
		var names: PackedStringArray = PackedStringArray()
		for uniform: Dictionary in material.shader.get_shader_uniform_list():
			names.append(str(uniform["name"]))
		for wanted: String in ["lycra_colour", "number_colour", "race_number"]:
			assert_true(material.shader.code.contains("instance uniform") and material.shader.code.contains(" " + wanted + " "),
				"the lycra has the per-sailor number " + wanted)
	var body_material: ShaderMaterial = _body.mesh.surface_get_material(0) as ShaderMaterial
	assert_true(body_material != null and body_material.shader.resource_path == SUIT_SHADER_PATH, "the body gets the suit's shader by itself")


func test_the_hook_s_mouth_is_where_figure_skeleton_puts_the_hook() -> void:
	var hook: Dictionary = (_list["kit"] as Dictionary)["hook"]
	var pelvis: Vector3 = 0.5 * (_bone_head("thigh_l") + _bone_head("thigh_r"))
	# FigureSkeleton: hook = pelvis - pelvis_basis.z * HOOK_FORWARD_M + pelvis_basis.y * HOOK_UP_M, the
	# pelvis's z axis to the back (+Z in the model, which faces -Z).
	var wanted: Vector3 = pelvis + Vector3(0.0, FigureSkeleton.HOOK_UP_M, -FigureSkeleton.HOOK_FORWARD_M)
	assert_lt(_vector(hook["figure_skeleton_hook"]).distance_to(wanted), 0.001, "the list names FigureSkeleton's hook point")
	# That point lies inside this body's belly, so the hook's mouth is built at its height, straight in
	# front of it, as near as the harness and the bar allow (a few centimetres).
	var mouth: Vector3 = _vector(hook["mouth"])
	assert_almost_eq(mouth.y, wanted.y, 0.001, "the hook's mouth is at the game's hook height")
	assert_almost_eq(mouth.x, 0.0, 0.001, "the hook's mouth is in the middle")
	var ahead_m: float = wanted.z - mouth.z
	assert_true(ahead_m >= 0.0 and ahead_m < 0.08, "the mouth is in front of FigureSkeleton's hook, by %.1f cm" % (100.0 * ahead_m))
	assert_almost_eq(ahead_m, float(hook["mouth_ahead_of_figure_skeleton_m"]), 0.001, "the list says how far")
	wanted = mouth
	# The hook's own geometry reaches the mouth: its round bar's top surface lies there.
	var node: MeshInstance3D = _model.find_child("Kit_Hook", true, false) as MeshInstance3D
	var bone_rest: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone("pelvis"))
	var place: Transform3D = bone_rest * node.transform
	var nearest_m: float = INF
	for surface: int in node.mesh.get_surface_count():
		for vertex: Vector3 in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			nearest_m = minf(nearest_m, (place * vertex).distance_to(wanted))
	assert_lt(nearest_m, 0.012, "the hook's bar passes at the mouth (%.1f mm)" % (1000.0 * nearest_m))


## B3.0: the suit's detail coordinates (CUSTOM0, CUSTOM1) arrive in Godot: the rest place, the limb's
## own length (so the bands hold for any build), the middle joint's share and the way round the limb.
const KIT_PART_SHADER_PATH: String = "res://windsurfer/sailor_kit_part.gdshader"
const DIGIT_ATLAS_PATH: String = "res://assets/models/sailor/race_digits.png"


func test_the_suit_s_detail_coordinates_survive_into_godot() -> void:
	var arrays: Array = _body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var limb: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var custom0: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var custom1: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1]
	assert_eq(custom0.size(), vertices.size() * 4, "every vertex has CUSTOM0 (four numbers)")
	assert_eq(custom1.size(), vertices.size() * 4, "every vertex has CUSTOM1 (four numbers)")
	if custom0.size() != vertices.size() * 4 or custom1.size() != vertices.size() * 4:
		return
	var lengths: Dictionary = _list["lengths"]
	var arm_m: float = float((lengths["upper_arm_r"] as Dictionary)["model_m"]) + float((lengths["forearm_r"] as Dictionary)["model_m"])
	var leg_m: float = float((lengths["thigh_r"] as Dictionary)["model_m"]) + float((lengths["shin_r"] as Dictionary)["model_m"])
	var worst_place_m: float = 0.0
	var outer_leg: int = 0
	for index: int in range(0, vertices.size(), 7):
		var rest: Vector3 = Vector3(custom0[4 * index], custom0[4 * index + 1], custom0[4 * index + 2])
		worst_place_m = maxf(worst_place_m, rest.distance_to(vertices[index]))
		var zone: int = _zone(limb[index])
		var around: Vector2 = Vector2(custom1[4 * index + 1], custom1[4 * index + 2])
		if zone != ZONE_EYE:
			assert_almost_eq(around.length(), 1.0, 0.01, "the way round is a unit direction")
		else:
			# On the eyeballs CUSTOM1 is (forward, outward, up, radius): a unit direction from the middle.
			var from_middle: Vector3 = Vector3(custom1[4 * index], custom1[4 * index + 1], custom1[4 * index + 2])
			assert_almost_eq(from_middle.length(), 1.0, 0.01, "an eye vertex carries its direction from the eyeball's middle")
		if zone == ZONE_ARM:
			assert_almost_eq(custom0[4 * index + 3], arm_m, 0.002, "an arm vertex carries the arm's length")
			assert_almost_eq(custom1[4 * index], 0.3255 / 0.581, 0.01, "and the elbow's share of it")
		elif zone == ZONE_LEG:
			assert_almost_eq(custom0[4 * index + 3], leg_m, 0.002, "a leg vertex carries the leg's length")
			# The outer side of the leg (outward near 1) lies further from the body's middle line.
			if around.x > 0.95:
				outer_leg += 1
				var hip: Vector3 = _bone_head("thigh_r" if vertices[index].x > 0.0 else "thigh_l")
				var knee: Vector3 = _bone_head("calf_r" if vertices[index].x > 0.0 else "calf_l")
				var on_axis: Vector3 = Geometry3D.get_closest_point_to_segment_uncapped(vertices[index], hip, knee)
				assert_gt(absf(vertices[index].x), absf(on_axis.x), "an outer leg vertex is outward of the leg's axis")
	assert_lt(worst_place_m, 0.001, "CUSTOM0 is each vertex's rest place (%.2f mm off at most)" % (1000.0 * worst_place_m))
	assert_gt(outer_leg, 10, "some leg vertices face outward")


## B3.0 and B3.1: every surface of every kit part gets its shader from the import (the kit's parts
## shader, the lycra's, the suit's), and the per-sailor numbers SKELETON.md section 10 lists exist.
func test_every_kit_surface_gets_a_shader_with_the_per_sailor_numbers() -> void:
	var kit_parts: Dictionary = _list["kit_parts"]
	for part_name: String in kit_parts:
		var node: MeshInstance3D = _model.find_child(part_name, true, false) as MeshInstance3D
		if node == null:
			continue
		for surface: int in node.mesh.get_surface_count():
			var material: ShaderMaterial = node.mesh.surface_get_material(surface) as ShaderMaterial
			assert_not_null(material, "%s surface %d has a ShaderMaterial" % [part_name, surface])
	var kit_shader: Shader = load(KIT_PART_SHADER_PATH) as Shader
	for wanted: String in ["helmet_colour", "lens_colour", "shoe_colour", "vest_colour", "harness_colour", "girth_m"]:
		assert_true(kit_shader.code.contains("instance uniform") and kit_shader.code.contains(" " + wanted + " "),
			"the kit's shader has the per-sailor number " + wanted)
	var suit: Shader = load(SUIT_SHADER_PATH) as Shader
	for wanted: String in ["girth_m", "panel_colour"]:
		assert_true(suit.code.contains(" " + wanted + " "), "the suit has the per-sailor number " + wanted)
	assert_false(suit.code.contains("ARM_LENGTH_M"), "the suit's bands take the limb's length from the mesh, not a constant")
	var helmet: MeshInstance3D = _model.find_child("Kit_Helmet", true, false) as MeshInstance3D
	var shell: ShaderMaterial = helmet.mesh.surface_get_material(0) as ShaderMaterial
	assert_eq(int(shell.get_shader_parameter("colour_from")), 1, "the helmet's shell takes the sailor's helmet colour")
	var lycra: MeshInstance3D = _model.find_child("Kit_Lycra", true, false) as MeshInstance3D
	var lycra_material: ShaderMaterial = lycra.mesh.surface_get_material(0) as ShaderMaterial
	var atlas: Texture2D = lycra_material.get_shader_parameter("digit_atlas") as Texture2D
	assert_not_null(atlas, "the lycra draws its number from the digits' atlas")
	if atlas != null:
		assert_eq(atlas.resource_path, DIGIT_ATLAS_PATH, "race_digits.png")
		assert_eq(atlas.get_width(), atlas.get_height() * 10 * 5 / 8, "ten cells 0.625 as wide as high")


## B3.0: the helmet comes down over the back of the head and leaves the face free; it is a shell of
## several parts (ear pads, strap, buckle), not a bowl.
func test_the_helmet_covers_the_back_of_the_head_and_leaves_the_face_free() -> void:
	var helmet: MeshInstance3D = _model.find_child("Kit_Helmet", true, false) as MeshInstance3D
	var bone_rest: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone("head"))
	var place: Transform3D = bone_rest * helmet.transform
	var head_middle: Vector3 = _vector(((_list["joints"] as Dictionary)["head"] as Dictionary)["position"])
	var lowest_back_m: float = INF
	var lowest_front_m: float = INF
	# The shell's outside: its own colour and its second tone (the band along the edge, round 2).
	var shell: PackedVector3Array = PackedVector3Array()
	for surface: int in helmet.mesh.get_surface_count():
		var material: Material = helmet.mesh.surface_get_material(surface)
		if material != null and material.resource_name in ["kit_helmet", "kit_helmet_stripe"]:
			shell.append_array(helmet.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	for vertex: Vector3 in shell:
		var point: Vector3 = place * vertex
		if point.z > head_middle.z + 0.04:
			lowest_back_m = minf(lowest_back_m, point.y - head_middle.y)
		if point.z < head_middle.z - 0.07 and absf(point.x) < 0.03:
			lowest_front_m = minf(lowest_front_m, point.y - head_middle.y)
	assert_lt(lowest_back_m, -0.05, "the shell reaches the nape (%.1f cm below the head's middle)" % (-100.0 * lowest_back_m))
	assert_gt(lowest_front_m, 0.0, "the shell stays above the eyes at the front (%.1f cm above the head's middle)" % (100.0 * lowest_front_m))
	assert_gte(helmet.mesh.get_surface_count(), 5, "shell, liner, trim, ear pads, strap and buckle (%d surfaces)" % helmet.mesh.get_surface_count())


## B3.0 (for track F): where a footstrap lies on the foot, and that the foot and the shoe fit under a
## strap of 5 to 6 cm (bare) and one notch higher with the shoe (a boot adds its sole and upper).
func test_the_foot_fits_under_a_footstrap_where_the_list_says() -> void:
	var straps: Dictionary = (_list["kit"] as Dictionary)["strap"]
	for side: String in ["left", "right"]:
		var strap: Dictionary = straps[side]
		assert_eq(str(strap["bone"]), "foot_l" if side == "left" else "foot_r", "the strap lies on the foot bone")
		var from_ankle_m: float = float(strap["middle_from_ankle_m"])
		assert_true(from_ankle_m > 0.08 and from_ankle_m < 0.13, "its middle is %.1f cm from the ankle along the foot" % (100.0 * from_ankle_m))
		assert_lte(float(strap["bare_foot_top_m"]), 0.06, "the bare foot fits under a 6 cm strap (%.1f cm)" % (100.0 * float(strap["bare_foot_top_m"])))
		assert_lte(float(strap["shoe_top_m"]), 0.07, "the shoe fits under a strap one notch higher (%.1f cm)" % (100.0 * float(strap["shoe_top_m"])))


## B3.1: variety by numbers. The list names four skin tones, colour tables for the parts and three
## builds (a height the whole model is scaled to, a girth that pushes the flesh out without moving a
## joint); the trunk's kit takes the girth with the body, the rest does not.
const IMPORT_PATH: String = "res://assets/models/sailor/sailor.glb.import"


func test_the_list_gives_skin_tones_colours_and_builds() -> void:
	var variety: Dictionary = _list["variety"]
	assert_eq((variety["skin_tones"] as Dictionary).size(), 4, "four skin tones")
	for table: String in ["helmet_colours", "lens_colours", "shoe_colours", "panel_colours", "harness_colours"]:
		assert_gte((variety[table] as Dictionary).size(), 3, "at least three %s" % table)
	var girth_range: Array = variety["girth_m_range"]
	var builds: Dictionary = _list["builds"]
	assert_eq(builds.size(), 3, "three builds")
	for build_name: String in builds:
		var build: Dictionary = builds[build_name]
		var height_m: float = float(build["height_m"])
		var girth_m: float = float(build["girth_m"])
		assert_true(height_m >= 1.65 and height_m <= 1.95, "%s: a racer's height (%.2f m)" % [build_name, height_m])
		assert_true(girth_m >= float(girth_range[0]) and girth_m <= float(girth_range[1]), "%s: girth within the range" % build_name)
	var lean: Dictionary = builds["lean"]
	var big: Dictionary = builds["big"]
	assert_gte(float(big["height_m"]) - float(lean["height_m"]), 0.1, "the builds differ in height by 10 cm or more")
	assert_gte(float(big["girth_m"]) - float(lean["girth_m"]), 0.02, "and in girth by 2 cm or more")
	# The bar and the hook move forward with the belly (rigid), not along their normals.
	var hook: MeshInstance3D = _model.find_child("Kit_Hook", true, false) as MeshInstance3D
	for surface: int in hook.mesh.get_surface_count():
		var hook_material: ShaderMaterial = hook.mesh.surface_get_material(surface) as ShaderMaterial
		assert_eq(hook_material.get_shader_parameter("girth_direction"), Vector3(0.0, 0.0, -1.0), "the hook's surface %d moves forward with the girth" % surface)
	for part_name: String in ["Kit_Vest", "Kit_Harness", "Kit_Helmet", "Kit_Shoe_L"]:
		var node: MeshInstance3D = _model.find_child(part_name, true, false) as MeshInstance3D
		var material: ShaderMaterial = node.mesh.surface_get_material(0) as ShaderMaterial
		# A material that leaves a uniform at its default does not store it (null): the shader's 0.
		var value: Variant = material.get_shader_parameter("girth_share")
		var share: float = 0.0 if value == null else float(value)
		var wanted: float = 1.0 if part_name in ["Kit_Vest", "Kit_Harness"] else 0.0
		assert_almost_eq(share, wanted, 0.001, "%s takes %.0f of the girth" % [part_name, wanted])
	var lycra: Shader = load(LYCRA_SHADER_PATH) as Shader
	assert_true(lycra.code.contains("instance uniform float girth_m"), "the lycra takes the girth too")


## B3.1: the far sailor. Godot's import makes the levels of detail of the body and the kit (measured
## with sailor_model_view --lod=1: 60 % of the triangles at 5 m, 25 % at 15 m); the helmet keeps its
## full mesh (its lower levels collapsed the thin shell and the head read as bare from 40 m).
func test_the_levels_of_detail_are_made_but_not_for_the_helmet() -> void:
	var text: String = FileAccess.get_file_as_string(IMPORT_PATH)
	assert_true(text.contains("meshes/generate_lods=true"), "the import makes levels of detail")
	var helmet_at: int = text.find("\"sailor_Kit_Helmet\": {")
	assert_gt(helmet_at, 0, "the import has the helmet's own mesh options")
	if helmet_at > 0:
		assert_true(text.substr(helmet_at, 240).contains("\"generate/lods\": 2"), "the helmet's levels of detail are off")


## Repair round 1: the sunglasses are a real pair (lenses, frame, temples: more than a band) and are
## not worn unless the game says so (glasses_worn, default 0); the harness rides on the pelvis and the
## lowest spine bone only, never the thighs.
func test_the_glasses_are_worn_only_when_asked_and_the_harness_skips_the_thighs() -> void:
	var glasses: MeshInstance3D = _model.find_child("Kit_Glasses", true, false) as MeshInstance3D
	var triangles: int = 0
	for surface: int in glasses.mesh.get_surface_count():
		triangles += (glasses.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var material: ShaderMaterial = glasses.mesh.surface_get_material(surface) as ShaderMaterial
		assert_true(bool(material.get_shader_parameter("hide_unless_worn")), "the glasses' surface %d hides unless worn" % surface)
	assert_gt(triangles, 300, "a frame with two lenses and temples, not a band (%d triangles)" % triangles)
	var kit_shader: Shader = load(KIT_PART_SHADER_PATH) as Shader
	assert_true(kit_shader.code.contains("instance uniform float glasses_worn : instance_index(6) = 0.0;"), "glasses off by default")
	var harness: MeshInstance3D = _model.find_child("Kit_Harness", true, false) as MeshInstance3D
	var bones_used: Dictionary = {}
	var arrays: Array = harness.mesh.surface_get_arrays(0)
	var bone_ids: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	for index: int in bone_ids.size():
		if weights[index] > 0.0:
			bones_used[harness.skin.get_bind_name(bone_ids[index])] = true
	for bone_name: String in bones_used:
		assert_true(bone_name in ["pelvis", "spine_01"], "the harness follows only the pelvis and spine_01 (%s)" % bone_name)


static func _quaternion(values: Variant) -> Quaternion:
	var list: Array = values as Array
	return Quaternion(float(list[0]), float(list[1]), float(list[2]), float(list[3]))


func _bone_head(name: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(name)).origin


func _zone(limb: Vector2) -> int:
	return clampi(int(floor(limb.y * ZONE_SLOTS)), 0, ZONE_SLOTS - 1)


func _assert_length(model_m: float, game_m: float, what: String) -> void:
	assert_almost_eq(model_m, game_m, LENGTH_TOLERANCE_M, "%s: %.4f m in the model, %.4f m in the game" % [what, model_m, game_m])


static func _vector(values: Variant) -> Vector3:
	var list: Array = values as Array
	return Vector3(float(list[0]), float(list[1]), float(list[2]))
