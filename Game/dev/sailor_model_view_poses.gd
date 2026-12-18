class_name SailorModelPoses
extends RefCounted
## The test poses of the sailor's detailed body (graphics overhaul, track B, task B2.0): a sailor on
## the boom, hiked, crouched, twisted, the wrist rolled, on the toes and on the heels, set as bone
## rotations on the body's Skeleton3D. They exist so the body can be seen bent before the game drives
## it (track F lays the bones on FigureSkeleton's joints in its own code; nothing here is used there).
##
## How a pose is made, the way SKELETON.md (section 6) tells the game to do it:
## - the trunk: the pelvis turned, the chest's extra turn shared over the three spine bones, the
##   head's turn shared between the neck and the head;
## - an arm or a leg: the hand's or the foot's target reached by two bones (the elbow or the knee
##   pushed toward a pole); the upper arm and the thigh keep the roll their root (the chest, the
##   pelvis) gives them; the forearm and the shin lie in the elbow's or the knee's hinge; each twist
##   bone turns about its own length by TWIST_SHARE of the roll between its limb bone and the next;
## - the hand: the way it points and the way the palm faces; the foot: its pitch, and the toes' bend.
##
## Directions and points are in the model's space: +Y up, the sailor faces -Z, his right hand on +X.
## `bake_stats()` measures how the skin deforms in the posed body (collapsed and folded triangles,
## per bone), so a pose is checked by numbers as well as by eye.

const POSE_NAMES: PackedStringArray = [
	"rest", "boom_straight", "boom_bent", "hiked", "crouched", "twisted", "wrist_in", "wrist_out", "toes", "heels",
]
## The twist bones turn by this share of the roll between their limb bone and the next (SKELETON.md,
## section 6: half, the usual choice of game rigs; an estimate).
const TWIST_SHARE: float = 0.5
## How the chest's extra turn is shared up the spine (spine_01, spine_02, spine_03 take this much of
## it), and the head's between the neck and the head (an estimate: the lower spine bends least).
const SPINE_SHARES: Array[float] = [0.25, 0.6, 1.0]
const NECK_SHARE: float = 0.4
## The middle of the fist from the wrist (FigureSkeleton's HAND_RATIO x 1.75 m).
const HAND_M: float = 0.06125
## The bar of the boom poses at chin height: the middle of the head (1.619 m) less about 0.1 m.
const CHIN_HEIGHT_M: float = 1.52
## A triangle that keeps less than this share of its rest area has collapsed; one whose face turns
## more than 90 degrees against the bone that carries it has folded over.
const COLLAPSED_AREA_SHARE: float = 0.25
## The hiked pose's ankles: this far toward pointed against the shin (an estimate: the deck under a
## hiked sailor is not level to his body, and 47 degrees, a level deck, is near the ankle's limit).
const HIKED_ANKLE_POINTED_DEG: float = 30.0

var skeleton: Skeleton3D
var _rest_global: Array[Transform3D] = []
var _rest_local: Array[Transform3D] = []
## The turn (in model space) of each bone set by the pose, from its rest; a bone that has none turns
## with its parent.
var _turns: Dictionary[int, Basis] = {}
## Local rotations set straight from a list (the hands' and the toes' poses of sailor_bones.json):
## bone -> its whole rotation against its parent, as Skeleton3D.set_bone_pose_rotation takes it.
var _locals: Dictionary[int, Quaternion] = {}
## The roll each twist bone was given half of in the last pose (degrees; the numbers to report).
var rolls_deg: Dictionary[String, float] = {}
## Each bone's turn as last worked out (its own or its parent's).
var _effective: Array[Basis] = []
## The bones, parents before children.
var _order: PackedInt32Array = PackedInt32Array()


func _init(target: Skeleton3D) -> void:
	skeleton = target
	for index: int in skeleton.get_bone_count():
		_rest_global.append(skeleton.get_bone_global_rest(index))
		_rest_local.append(skeleton.get_bone_rest(index))
		_effective.append(Basis.IDENTITY)
	for root: int in skeleton.get_parentless_bones():
		_add_in_order(root)


## Sets one of POSE_NAMES on the skeleton.
func set_pose(pose_name: String) -> void:
	_turns.clear()
	_locals.clear()
	rolls_deg.clear()
	match pose_name:
		"boom_straight":
			_pose_on_the_boom(165.0, 0.0)
		"boom_bent":
			_pose_on_the_boom(90.0, 0.0)
		"hiked":
			_pose_hiked()
		"crouched":
			_pose_crouched()
		"twisted":
			_pose_twisted()
		"wrist_in":
			_pose_wrist_rolled(90.0)
		"wrist_out":
			_pose_wrist_rolled(-90.0)
		"toes":
			_pose_standing(-35.0, 35.0)
		"heels":
			_pose_standing(20.0, 15.0)
	apply()


## Writes the turns on the skeleton as each bone's pose (its rotation against its parent; the bones
## keep their rest places against their parents, so no length changes).
func apply() -> void:
	var globals: Array[Transform3D] = posed_globals()
	skeleton.reset_bone_poses()
	for index: int in _order:
		var parent: int = skeleton.get_bone_parent(index)
		var local_basis: Basis = globals[index].basis
		if parent >= 0:
			local_basis = globals[parent].basis.inverse() * globals[index].basis
		skeleton.set_bone_pose_rotation(index, Quaternion(local_basis.orthonormalized()))
		skeleton.set_bone_pose_position(index, _rest_local[index].origin)
	skeleton.force_update_all_bone_transforms()


## Every bone's place and turn in model space under the turns set so far.
func posed_globals() -> Array[Transform3D]:
	var globals: Array[Transform3D] = []
	globals.resize(_rest_global.size())
	for index: int in _order:
		var parent: int = skeleton.get_bone_parent(index)
		var turn: Basis = Basis.IDENTITY if parent < 0 else _effective[parent]
		if _turns.has(index):
			turn = _turns[index]
		if _locals.has(index) and parent >= 0:
			var placed: Basis = (globals[parent].basis * Basis(_locals[index])).orthonormalized()
			turn = placed * _rest_global[index].basis.inverse()
		_effective[index] = turn
		var turned: Basis = (turn * _rest_global[index].basis).orthonormalized()
		if parent < 0:
			globals[index] = Transform3D(turned, _rest_global[index].origin)
		else:
			globals[index] = Transform3D(turned, globals[parent] * _rest_local[index].origin)
	return globals


## Sets bones' local rotations straight from a list: {bone name: [x, y, z, w]} (a hand's grip or open
## pose, a toe pose of sailor_bones.json), on top of the pose set so far. Call apply() after.
func set_local_rotations(rotations: Dictionary) -> void:
	for bone_name: String in rotations:
		var q: Array = rotations[bone_name]
		_locals[bone(bone_name)] = Quaternion(float(q[0]), float(q[1]), float(q[2]), float(q[3])).normalized()


func rest_basis(index: int) -> Basis:
	return _rest_global[index].basis


func bone(bone_name: String) -> int:
	return skeleton.find_bone(bone_name)


func rest_head(bone_name: String) -> Vector3:
	return _rest_global[bone(bone_name)].origin


func posed_head(bone_name: String) -> Vector3:
	return posed_globals()[bone(bone_name)].origin


# --- The poses -------------------------------------------------------------------------------------


## Both hands on a bar at chin height a shoulder's width apart, overhand (palm down), the elbows bent
## to `elbow_deg` (180 = straight) and pointing down and out; the hands rolled `hand_roll_deg` about
## the forearm from palm-down (the wrist test).
func _pose_on_the_boom(elbow_deg: float, hand_roll_deg: float) -> void:
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var shoulder: Vector3 = rest_head("upperarm_" + side)
		var reach_m: float = _reach(side, elbow_deg)
		var height_m: float = CHIN_HEIGHT_M - 0.03 - shoulder.y
		var wrist: Vector3 = shoulder + Vector3(0.0, height_m, -sqrt(reach_m * reach_m - height_m * height_m))
		var pole: Vector3 = Vector3(0.6 * outward, -1.0, 0.1)
		_place_arm(side, wrist, pole, Vector3(0.0, -0.3, -1.0), Vector3.DOWN, hand_roll_deg)


## The arms forward as on the boom with the elbows nearly straight, each hand rolled `roll_deg` about
## its forearm from the roll the forearm itself has (no wrist bend): the forearm's twist bone is asked
## for exactly that roll. Plus is the same way on both arms in the arm's own frame (the hinge's).
func _pose_wrist_rolled(roll_deg: float) -> void:
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var shoulder: Vector3 = rest_head("upperarm_" + side)
		var reach_m: float = _reach(side, 165.0)
		var height_m: float = CHIN_HEIGHT_M - 0.03 - shoulder.y
		var wrist: Vector3 = shoulder + Vector3(0.0, height_m, -sqrt(reach_m * reach_m - height_m * height_m))
		var pole: Vector3 = Vector3(0.6 * outward, -1.0, 0.1)
		var limb: Dictionary = _limb_turns("upperarm_" + side, "lowerarm_" + side, "hand_" + side, wrist, pole, _arm_rest_pole(side))
		var forearm_dir: Vector3 = limb["lower_dir"]
		var forearm_turn: Basis = limb["middle_turn"]
		var roll_rad: float = deg_to_rad(roll_deg * outward)
		_turns[bone("hand_" + side)] = Basis(forearm_dir, roll_rad) * forearm_turn
		rolls_deg["lowerarm_twist_" + side] = rad_to_deg(roll_rad)
		_turns[bone("lowerarm_twist_" + side)] = Basis(forearm_dir, TWIST_SHARE * roll_rad) * forearm_turn


## Hanging in the harness (video 08 at 2.8 s, research/docs_and_tools.md): the trunk leaning back 20
## degrees, the hips bent to 102 degrees between trunk and thigh, the knees to 129 degrees; the feet
## pressing on the deck, the ankles 30 degrees toward pointed (an estimate: the deck under a hiked
## sailor is not level to his body); the arms long to a boom at shoulder height; the head looking ahead.
func _pose_hiked() -> void:
	var lean_back: Basis = Basis(Vector3.RIGHT, deg_to_rad(20.0))
	_bend_trunk(lean_back, Basis.IDENTITY)
	_turn_head(Basis(Vector3.RIGHT, deg_to_rad(-20.0)))
	var trunk_from_up_deg: float = -20.0
	var thigh_from_up_deg: float = trunk_from_up_deg + 102.0
	var shin_from_up_deg: float = thigh_from_up_deg + (180.0 - 129.0)
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var hip: Vector3 = rest_head("thigh_" + side)
		var knee: Vector3 = hip + _sagittal(thigh_from_up_deg) * _length("thigh_" + side, "calf_" + side) + Vector3(0.04 * outward, 0.0, 0.0)
		var ankle: Vector3 = knee + _sagittal(shin_from_up_deg) * _length("calf_" + side, "foot_" + side) + Vector3(0.02 * outward, 0.0, 0.0)
		# The shin leans (180 - shin_from_up_deg) from upright with the ankle in front of the knee: a foot
		# at its rest pitch would be pointed that much; it is pointed HIKED_ANKLE_POINTED_DEG.
		var foot_pointed_deg: float = HIKED_ANKLE_POINTED_DEG - (180.0 - shin_from_up_deg)
		_place_leg(side, ankle, Vector3(0.2 * outward, 1.0, -0.3), _foot_pitched(side, foot_pointed_deg), 0.0)
		var shoulder: Vector3 = posed_head("upperarm_" + side)
		var wrist: Vector3 = Vector3(0.25 * outward, shoulder.y, shoulder.z - 0.54)
		_place_arm(side, wrist, Vector3(0.6 * outward, -1.0, 0.2), Vector3.ZERO, Vector3.DOWN, 0.0)


## Crouched low: the knees bent to 80 degrees, the shins 30 degrees forward of upright with the feet
## flat (so the ankles bend 30 degrees), the trunk leaning forward over the knees, the hands low on a
## boom in front, the head up.
func _pose_crouched() -> void:
	_bend_trunk(Basis(Vector3.RIGHT, deg_to_rad(-35.0)), Basis(Vector3.RIGHT, deg_to_rad(-10.0)))
	_turn_head(Basis(Vector3.RIGHT, deg_to_rad(35.0)))
	var shin_from_up_deg: float = 30.0
	var thigh_from_knee_deg: float = 180.0 + shin_from_up_deg + 80.0
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var hip: Vector3 = rest_head("thigh_" + side)
		var knee: Vector3 = hip - _sagittal(thigh_from_knee_deg) * _length("thigh_" + side, "calf_" + side) + Vector3(0.05 * outward, 0.0, 0.0)
		var ankle: Vector3 = knee - _sagittal(shin_from_up_deg) * _length("calf_" + side, "foot_" + side)
		_place_leg(side, ankle, Vector3(0.1 * outward, 0.2, -1.0), _rest_foot_along(side), 0.0)
		var shoulder: Vector3 = posed_head("upperarm_" + side)
		var wrist: Vector3 = shoulder + Vector3(0.05 * outward, -0.12, -0.44)
		_place_arm(side, wrist, Vector3(0.6 * outward, -1.0, 0.3), Vector3.ZERO, Vector3.DOWN, 0.0)


## The chest turned 40 degrees against the hips (to his left) and the head 70 degrees further, the
## hands on the boom in front of the chest.
func _pose_twisted() -> void:
	var chest_turn: Basis = Basis(Vector3.UP, deg_to_rad(40.0))
	_bend_trunk(Basis.IDENTITY, chest_turn)
	_turn_head(Basis(Vector3.UP, deg_to_rad(70.0)))
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var shoulder: Vector3 = posed_head("upperarm_" + side)
		var wrist: Vector3 = shoulder + chest_turn * Vector3(0.0, 0.05, -0.50)
		_place_arm(side, wrist, chest_turn * Vector3(0.6 * outward, -1.0, 0.1), Vector3.ZERO, Vector3.DOWN, 0.0)


## Standing with straight legs, the foot pitched `foot_pitch_deg` from its rest (minus: the heel up,
## on the toes; plus: the toes up, on the heels) and the toes bent `toe_bend_deg` up against the foot.
func _pose_standing(foot_pitch_deg: float, toe_bend_deg: float) -> void:
	for side: String in ["l", "r"]:
		var outward: float = -1.0 if side == "l" else 1.0
		var along: Vector3 = Basis(Vector3.RIGHT, deg_to_rad(foot_pitch_deg)) * _rest_foot_along(side)
		_place_leg(side, rest_head("foot_" + side), Vector3(0.1 * outward, 0.0, -1.0), along, toe_bend_deg)


# --- The parts of the body ------------------------------------------------------------------------------


## The pelvis turned by `pelvis_turn`, and the chest by `chest_turn` more (in the pelvis's own frame),
## shared up the spine.
func _bend_trunk(pelvis_turn: Basis, chest_turn: Basis) -> void:
	_turns[bone("pelvis")] = pelvis_turn
	var spine_names: PackedStringArray = ["spine_01", "spine_02", "spine_03"]
	for index: int in spine_names.size():
		var share: Basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(chest_turn), SPINE_SHARES[index]))
		_turns[bone(spine_names[index])] = pelvis_turn * share


## The head turned by `head_turn` against the chest, shared between the neck and the head.
func _turn_head(head_turn: Basis) -> void:
	posed_globals()
	var chest: Basis = _effective[bone("spine_03")]
	_turns[bone("neck_01")] = chest * Basis(Quaternion.IDENTITY.slerp(Quaternion(head_turn), NECK_SHARE))
	_turns[bone("head")] = chest * head_turn


## One arm to `wrist` (model space), the elbow pushed toward `pole`; the hand pointing `hand_along`
## (zero: in line with the forearm) with the palm facing `palm`, then rolled `hand_roll_deg` about the
## forearm.
func _place_arm(side: String, wrist: Vector3, pole: Vector3, hand_along: Vector3, palm: Vector3, hand_roll_deg: float) -> void:
	var upper: String = "upperarm_" + side
	var lower: String = "lowerarm_" + side
	var hand: String = "hand_" + side
	var limb: Dictionary = _limb_turns(upper, lower, hand, wrist, pole, _arm_rest_pole(side))
	var forearm_dir: Vector3 = limb["lower_dir"]
	var along: Vector3 = forearm_dir if hand_along == Vector3.ZERO else hand_along.normalized()
	var palm_now: Vector3 = Basis(forearm_dir, deg_to_rad(hand_roll_deg)) * palm
	var rest_along: Vector3 = (rest_head("middle_01_" + side) - rest_head(hand)).normalized()
	var rest_palm: Vector3 = _rest_palm(side)
	var hand_turn: Basis = _frame(along, palm_now) * _frame(rest_along, rest_palm).transposed()
	_turns[bone(hand)] = hand_turn
	# The forearm's twist bone: its share of the hand's roll about the forearm.
	var forearm_turn: Basis = limb["middle_turn"]
	var roll_rad: float = _roll_between(forearm_turn * rest_palm, hand_turn * rest_palm, forearm_dir)
	rolls_deg["lowerarm_twist_" + side] = rad_to_deg(roll_rad)
	_turns[bone("lowerarm_twist_" + side)] = Basis(forearm_dir, TWIST_SHARE * roll_rad) * forearm_turn


## One leg to `ankle` (model space), the knee pushed toward `pole`, the foot along `foot_along` with
## its sole level across, the toes bent `toe_bend_deg` up against the foot.
func _place_leg(side: String, ankle: Vector3, pole: Vector3, foot_along: Vector3, toe_bend_deg: float) -> void:
	var thigh: String = "thigh_" + side
	var shin: String = "calf_" + side
	var foot: String = "foot_" + side
	_limb_turns(thigh, shin, foot, ankle, pole, Vector3.FORWARD)
	var rest_along: Vector3 = _rest_foot_along(side)
	var foot_turn: Basis = _frame(foot_along.normalized(), Vector3.RIGHT) * _frame(rest_along, Vector3.RIGHT).transposed()
	_turns[bone(foot)] = foot_turn
	_turns[bone("ball_" + side)] = Basis(Vector3.RIGHT, deg_to_rad(toe_bend_deg)) * foot_turn


## Turns a two-bone limb (root bone, middle bone, end bone) so the end bone's head reaches `target`,
## the middle joint pushed toward `pole`. The root bone keeps the roll its parent gives it (it only
## swings); the middle bone lies in the hinge; the root bone's twist bone takes TWIST_SHARE of the
## roll between the two. `rest_pole` is the way the middle joint points in the rest pose. Returns
## {"middle_turn": Basis, "lower_dir": the middle bone's direction now}.
func _limb_turns(root_name: String, middle_name: String, end_name: String, target: Vector3, pole: Vector3,
		rest_pole: Vector3) -> Dictionary:
	var globals: Array[Transform3D] = posed_globals()
	var root_index: int = bone(root_name)
	var parent_turn: Basis = _effective[skeleton.get_bone_parent(root_index)]
	var root: Vector3 = globals[root_index].origin
	var upper_m: float = _length(root_name, middle_name)
	var lower_m: float = _length(middle_name, end_name)
	var middle: Vector3 = _two_bone(root, target, upper_m, lower_m, pole)
	var end: Vector3 = middle + (target - middle).normalized() * lower_m
	# The rest directions and hinge axis, then the same now.
	var rest_upper: Vector3 = (rest_head(middle_name) - rest_head(root_name)).normalized()
	var rest_lower: Vector3 = (rest_head(end_name) - rest_head(middle_name)).normalized()
	var rest_hinge: Vector3 = _hinge(rest_upper, rest_pole)
	var upper_dir: Vector3 = (middle - root).normalized()
	var lower_dir: Vector3 = (end - middle).normalized()
	var hinge: Vector3 = _hinge(upper_dir, pole)
	var root_turn: Basis = Basis(Quaternion(parent_turn * rest_upper, upper_dir)) * parent_turn
	var middle_turn: Basis = _frame(lower_dir, hinge) * _frame(rest_lower, rest_hinge).transposed()
	_turns[root_index] = root_turn
	_turns[bone(middle_name)] = middle_turn
	var twist_name: String = root_name.left(-2) + "_twist_" + root_name.right(1)
	var roll_rad: float = _roll_between(root_turn * rest_hinge, hinge, upper_dir)
	rolls_deg[twist_name] = rad_to_deg(roll_rad)
	_turns[bone(twist_name)] = Basis(upper_dir, TWIST_SHARE * roll_rad) * root_turn
	return {"middle_turn": middle_turn, "lower_dir": lower_dir}


## The middle joint of a two-bone chain from `root` toward `target` (bones `a` and `b` long), pushed
## toward `pole`. Out of reach, the chain lies straight toward the target.
static func _two_bone(root: Vector3, target: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var to_target: Vector3 = target - root
	var reach_m: float = clampf(to_target.length(), absf(a - b) + 0.001, a + b - 0.0001)
	var direction: Vector3 = to_target.normalized()
	var along_m: float = (a * a + reach_m * reach_m - b * b) / (2.0 * reach_m)
	var out_m: float = sqrt(maxf(a * a - along_m * along_m, 0.0))
	var side: Vector3 = (pole - direction * pole.dot(direction)).normalized()
	return root + direction * along_m + side * out_m


## The hinge axis of a limb whose upper bone points `upper_dir` and whose middle joint points toward
## `pole` (square to both).
static func _hinge(upper_dir: Vector3, pole: Vector3) -> Vector3:
	return upper_dir.cross(pole - upper_dir * pole.dot(upper_dir)).normalized()


## A turn with its y axis along `y_dir` and its x axis toward `x_hint` (made square).
static func _frame(y_dir: Vector3, x_hint: Vector3) -> Basis:
	var y: Vector3 = y_dir.normalized()
	var x: Vector3 = (x_hint - y * x_hint.dot(y)).normalized()
	return Basis(x, y, x.cross(y))


## The roll (radians) from `from_dir` to `to_dir` about `axis`, both seen square to the axis.
static func _roll_between(from_dir: Vector3, to_dir: Vector3, axis: Vector3) -> float:
	var a: Vector3 = from_dir - axis * from_dir.dot(axis)
	var b: Vector3 = to_dir - axis * to_dir.dot(axis)
	return a.signed_angle_to(b, axis)


## The way the elbow points in the rest pose: from the shoulder-wrist line to the elbow.
func _arm_rest_pole(side: String) -> Vector3:
	var shoulder: Vector3 = rest_head("upperarm_" + side)
	var elbow: Vector3 = rest_head("lowerarm_" + side)
	var line: Vector3 = (rest_head("hand_" + side) - shoulder).normalized()
	var offset: Vector3 = elbow - shoulder
	return offset - line * offset.dot(line)


## The palm's facing in the rest hand: square to the hand's length and its knuckles' row, out of the
## palm (the row runs from the little finger to the index; the right hand is the mirror image).
func _rest_palm(side: String) -> Vector3:
	var along: Vector3 = (rest_head("middle_01_" + side) - rest_head("hand_" + side)).normalized()
	var row: Vector3 = rest_head("index_01_" + side) - rest_head("pinky_01_" + side)
	var palm: Vector3 = along.cross(row).normalized()
	return palm if side == "l" else -palm


## The foot's length (ankle to the ball of the foot) in the rest pose.
func _rest_foot_along(side: String) -> Vector3:
	return (rest_head("ball_" + side) - rest_head("foot_" + side)).normalized()


## The rest foot pitched `pointed_deg` (positive: the toes down, pointed).
func _foot_pitched(side: String, pointed_deg: float) -> Vector3:
	return Basis(Vector3.RIGHT, deg_to_rad(-pointed_deg)) * _rest_foot_along(side)


## The shoulder-to-wrist reach with the elbow bent to `elbow_deg` (180 = straight).
func _reach(side: String, elbow_deg: float) -> float:
	var a: float = _length("upperarm_" + side, "lowerarm_" + side)
	var b: float = _length("lowerarm_" + side, "hand_" + side)
	return sqrt(a * a + b * b - 2.0 * a * b * cos(deg_to_rad(elbow_deg)))


## The distance between two bones' heads in the rest pose.
func _length(from_bone: String, to_bone: String) -> float:
	return rest_head(from_bone).distance_to(rest_head(to_bone))


## A direction in the body's middle plane, `from_up_deg` from straight up toward the front (-Z).
static func _sagittal(from_up_deg: float) -> Vector3:
	var angle_rad: float = deg_to_rad(from_up_deg)
	return Vector3(0.0, cos(angle_rad), -sin(angle_rad))


func _add_in_order(index: int) -> void:
	_order.append(index)
	for child: int in skeleton.get_bone_children(index):
		_add_in_order(child)


# --- Measuring the skin --------------------------------------------------------------------------------


## The body's vertices in the current pose, skinned the way the graphics card does it (each vertex
## moved by its four bones' turns, blended by its weights: linear blend skinning) from this poser's own
## bone places, so the numbers do not wait for the engine's next skeleton update.
func skinned_vertices(body: MeshInstance3D) -> PackedVector3Array:
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bone_slots: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var globals: Array[Transform3D] = posed_globals()
	var skin: Skin = body.skin
	# Each bind's move: from the rest (the bind pose takes a rest point into the bone's own space)
	# to where the bone is now.
	var moves: Array[Transform3D] = []
	for bind: int in skin.get_bind_count():
		var index: int = bone(str(skin.get_bind_name(bind)))
		if index < 0:
			index = skin.get_bind_bone(bind)
		moves.append(globals[index] * skin.get_bind_pose(bind))
	var posed: PackedVector3Array = PackedVector3Array()
	posed.resize(vertices.size())
	for vertex: int in vertices.size():
		var point: Vector3 = Vector3.ZERO
		for slot: int in 4:
			var weight: float = weights[vertex * 4 + slot]
			if weight > 0.0:
				point += weight * (moves[bone_slots[vertex * 4 + slot]] * vertices[vertex])
		posed[vertex] = point
	return posed


## How the skin deforms in the current pose, against the rest mesh. Per bone (the bone that carries
## most of a triangle's first corner): the triangles that collapsed (less than COLLAPSED_AREA_SHARE of
## their rest area) and those that folded over (their face turned more than 90 degrees against that
## bone's own turn), and the smallest area share. Returns
## {bone name: {"triangles", "collapsed", "folded", "smallest_share"}}.
func skin_stats(body: MeshInstance3D) -> Dictionary:
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var rest_vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var posed_vertices: PackedVector3Array = skinned_vertices(body)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var bone_slots: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var skin: Skin = body.skin
	var globals: Array[Transform3D] = posed_globals()
	var stats: Dictionary = {}
	for corner: int in range(0, indices.size(), 3):
		var a: int = indices[corner]
		var b: int = indices[corner + 1]
		var c: int = indices[corner + 2]
		var rest_normal: Vector3 = (rest_vertices[b] - rest_vertices[a]).cross(rest_vertices[c] - rest_vertices[a])
		var posed_normal: Vector3 = (posed_vertices[b] - posed_vertices[a]).cross(posed_vertices[c] - posed_vertices[a])
		var rest_area: float = rest_normal.length()
		if rest_area <= 1e-12:
			continue
		var strongest: int = 0
		for slot: int in 4:
			if weights[a * 4 + slot] > weights[a * 4 + strongest]:
				strongest = slot
		var bind: int = bone_slots[a * 4 + strongest]
		var index: int = bone(str(skin.get_bind_name(bind)))
		if index < 0:
			index = skin.get_bind_bone(bind)
		var bone_name: String = skeleton.get_bone_name(index)
		var turn: Basis = globals[index].basis * rest_basis(index).inverse()
		var share: float = posed_normal.length() / rest_area
		var entry: Dictionary = stats.get(bone_name, {"triangles": 0, "collapsed": 0, "folded": 0, "smallest_share": 1.0})
		entry["triangles"] = int(entry["triangles"]) + 1
		if share < COLLAPSED_AREA_SHARE:
			entry["collapsed"] = int(entry["collapsed"]) + 1
		if posed_normal.dot(turn * rest_normal) < 0.0:
			entry["folded"] = int(entry["folded"]) + 1
			# Where (in the rest pose) the folded triangles lie, for finding the weights to mend.
			var places: PackedVector3Array = entry.get("folded_at", PackedVector3Array())
			places.append((rest_vertices[a] + rest_vertices[b] + rest_vertices[c]) / 3.0)
			entry["folded_at"] = places
		entry["smallest_share"] = minf(float(entry["smallest_share"]), share)
		stats[bone_name] = entry
	return stats
