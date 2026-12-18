class_name SkinnedSailor
extends Node3D
## The detailed sailor (graphics overhaul, F2.1): the body of Game/assets/models/sailor/sailor.glb
## (track B; its bones, rest pose and kit names are in
## Documentation/reports/graphics_overhaul/SKELETON.md), its bones laid on FigureSkeleton's joints.
## FigureSkeleton solves the joints once a physics tick; take_pose() works out every bone's pose from
## them then, and every drawn frame _process() sets the bones part way between the last two solved
## poses. Physics interpolation (CLAUDE.md rule 6) draws a node part way between its last two ticks,
## but a bone's pose is not a node's transform: the engine draws a bone where it was last set, so bones
## set once a tick would step at 60 Hz on a faster screen. Nothing here feeds back into the physics.
##
## How each bone is laid (SKELETON.md sections 3 and 6; the same rules as track B's own test poses):
## - The limbs are aimed from joint to joint. The upper arm and the thigh keep the roll their root
##   gives them (the chest, the pelvis): they swing to the elbow or the knee by the shortest turn. The
##   forearm and the shin lie in the elbow's or the knee's hinge (both are hinges). Each twist bone
##   turns about its own length by half the roll between its limb bone and the next (the forearm for
##   the upper arm, the shin for the thigh, the hand for the forearm), so a rolled limb is not wrung
##   at one joint.
## - The spine's bones lie on FigureSkeleton.spine_point(t), turned by spine_basis(); the clavicles
##   ride on the chest (their ends are the shoulder joints); the neck runs from the chest to the head;
##   the head turns by head_basis.
## - The hands: the wrist on the skeleton's wrist, the row of knuckles along what the hand holds, an
##   overhand grip with the thumbs toward each other (research/hands_grip.md), the hand turned a little
##   at the wrist so that the boom lies against the palm; the fingers go from the grip pose to the open
##   pose by FigureSkeleton.hand_open.
## - The feet: the ankle on the skeleton's ankle, turned by foot_basis(); the toes bent at the ball by
##   toe_bend_rad.
## Nothing is scaled: the body was built to the skeleton's lengths at 1.75 m; another height is one
## even scale of this whole node.
##
## Everything is in the board's own axes (x starboard, y up, z aft): this node is a child of the
## figure's root, and the model's own space is the board's (the sailor faces -Z, his right hand on +X).

const MODEL_PATH: String = "res://assets/models/sailor/sailor.glb"
const BONES_PATH: String = "res://assets/models/sailor/sailor_bones.json"
const SUIT_SHADER_PATH: String = "res://windsurfer/sailor_suit.gdshader"
## The body was built for a sailor this tall (sailor_bones.json "height_m"; SailorConfig's default).
const MODEL_HEIGHT_M: float = 1.75
## A twist bone takes this share of the roll between its limb bone and the next (SKELETON.md section 6).
const TWIST_SHARE: float = 0.5
## The middle of the fist is this far from the wrist (FigureSkeleton.HAND_RATIO of 1.75 m), for a model
## without the fist's place in its bone list.
const FIST_FROM_WRIST_M: float = 0.06125
## The boom lies against the palm: its centre this far from the hand's middle line toward the palm
## (half the palm's thickness, about 1.2 cm, and the boom tube's radius, 1.45 cm: BOOM_TUBE_RADIUS in
## tools/blender/build_rig_models.py; the palm's thickness is an estimate).
const GRIP_PALM_DEPTH_M: float = 0.027
## A stand-in for the grip pose until sailor_bones.json has one (track B, B2.2): each finger bent at its
## three joints by these angles (degrees, from the knuckle out), the thumb less. A relaxed hook round a
## 27 mm tube: 60 to 80 degrees at the knuckles, 70 to 90 at the middle joints, 30 to 50 at the tips
## (research/hands_grip.md, "For the animator", item 5, an estimate); the middle of each range.
const STAND_IN_FINGER_CURL_DEG: Array[float] = [70.0, 80.0, 40.0]
const STAND_IN_THUMB_CURL_DEG: Array[float] = [15.0, 25.0, 25.0]
## A hand turns to a new hold (a regrip, the rig's flip, the mast in a tack) at this rate (radians a
## second: about a fifth of a second), not in one tick.
const HAND_TURN_OMEGA: float = 20.0
## A limb bent less than this (the sine of the angle between its two bones, about 2 degrees) has no
## hinge of its own: it keeps the last one.
const STRAIGHT_LIMB_SINE: float = 0.035
## Below this share of a whole the hand's knuckles cannot lie along what it holds (the forearm runs
## along the boom): the row then comes from the palm facing down.
const ROW_ALONG_ARM_MIN: float = 0.2
const ROW_ALONG_ARM_FULL: float = 0.4

const LEFT: int = 0
const RIGHT: int = 1
const SIDE_SUFFIX: Array[String] = ["_l", "_r"]

## The parsed bone list, shared by every sailor (read once).
static var _bone_list: Dictionary = {}
## The suit's material, shared by every sailor (the outfit's numbers are instance uniforms).
static var _suit_material: ShaderMaterial = null

## The body's skeleton and skinned mesh, and the model's root.
var skeleton: Skeleton3D
var body: MeshInstance3D
var model: Node3D
## Far from the camera (WindsurferNode.set_far_away): the fingers and the toes are not posed.
var far_away: bool = false
## Where the hand poses came from: "sailor_bones.json" or "stand-in" (a bend of the fingers of our own).
var hand_poses_source: String = "stand-in"

# Bones by name, and the body's own bones by job (-1 where the model has none).
var _bone_count: int = 0
var _pelvis: int = -1
var _spine: PackedInt32Array = PackedInt32Array()
var _neck: int = -1
var _head: int = -1
var _clavicle: PackedInt32Array = PackedInt32Array([-1, -1])
var _upper_arm: PackedInt32Array = PackedInt32Array([-1, -1])
var _upper_arm_twist: PackedInt32Array = PackedInt32Array([-1, -1])
var _forearm: PackedInt32Array = PackedInt32Array([-1, -1])
var _forearm_twist: PackedInt32Array = PackedInt32Array([-1, -1])
var _hand: PackedInt32Array = PackedInt32Array([-1, -1])
var _thigh: PackedInt32Array = PackedInt32Array([-1, -1])
var _thigh_twist: PackedInt32Array = PackedInt32Array([-1, -1])
var _shin: PackedInt32Array = PackedInt32Array([-1, -1])
var _foot: PackedInt32Array = PackedInt32Array([-1, -1])
var _toes: PackedInt32Array = PackedInt32Array([-1, -1])
## The finger bones of each hand, each chain from the knuckle out.
var _fingers: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
## Bones that only a near board poses (the fingers and the toes).
var _is_detail: PackedByteArray = PackedByteArray()
## Bones the game gives no job (the root): they keep their rest against their parent, parents first.
var _carried: PackedInt32Array = PackedInt32Array()

# The rest pose (model space), from the skeleton.
var _parents: PackedInt32Array = PackedInt32Array()
var _rest_global: Array[Transform3D] = []
var _rest_local: Array[Transform3D] = []
# The rest pose's frames as FigureSkeleton would build them from the rest joints, transposed (so
# frame_now * rest_t is the turn from the rest): the pelvis, the chest, each spine bone's piece of the
# spine, the head, each hand (the knuckles' row, along the hand, the third), each foot.
var _pelvis_rest_t: Basis = Basis.IDENTITY
var _chest_rest_t: Basis = Basis.IDENTITY
var _head_rest_t: Basis = Basis.IDENTITY
var _spine_rest_t: Array[Basis] = []
var _hand_rest_t: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _foot_rest_t: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
# Where each spine bone sits along FigureSkeleton's spine (t of its head and of the next bone's), and
# how far its head is from that point of the rest spine (model space).
var _spine_t: PackedFloat64Array = PackedFloat64Array()
var _spine_t_next: PackedFloat64Array = PackedFloat64Array()
var _spine_offset: PackedVector3Array = PackedVector3Array()
# Offsets from a joint at rest: the neck's and the clavicles' heads from the middle of the shoulders,
# the head bone's head from the middle of the head, each twist bone's head from its limb bone's.
var _neck_offset: Vector3 = Vector3.ZERO
var _clavicle_offset: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _head_offset: Vector3 = Vector3.ZERO
var _upper_arm_twist_offset: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _forearm_twist_offset: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _thigh_twist_offset: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
# The rest pose's limb directions and hinges: the upper arm, the forearm, the thigh, the shin; the
# elbow's and the knee's hinge axis (the lower bone's own x axis, the way it bends); the lower bones'
# frames on their hinge, transposed; the neck's direction.
var _rest_upper_arm_dir: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _rest_thigh_dir: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _rest_elbow_hinge: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _rest_knee_hinge: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _forearm_rest_t: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _shin_rest_t: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]
var _rest_neck_dir: Vector3 = Vector3.UP
# The hands at rest: the knuckles' row (from the little finger to the index) and the boom's centre in
# the grip (from the wrist).
var _rest_row: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _rest_grip_offset: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
# The toes lift when the toe bone turns about its x axis this way (+1 or -1).
var _toe_lift_sign: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])
# The fingers' grip and open poses: each bone's turn from its rest, in its own axes (identity for the
# other bones).
var _grip_turn: Array[Quaternion] = []
var _open_turn: Array[Quaternion] = []
# Where the model's own hook is, in the pelvis's axes (FigureSkeleton.hook_offset); INF without one.
var _hook_offset: Vector3 = Vector3.INF

# This tick's bones in model space, then each bone's pose against its parent: the new one, the
# current and previous solved ones (drawn between), the one last drawn, and the one held when the
# body was in the water (it unfolds from there after a waterstart).
var _global: Array[Transform3D] = []
var _new_rotation: Array[Quaternion] = []
var _new_position: PackedVector3Array = PackedVector3Array()
var _rotation: Array[Quaternion] = []
var _position: PackedVector3Array = PackedVector3Array()
var _previous_rotation: Array[Quaternion] = []
var _previous_position: PackedVector3Array = PackedVector3Array()
var _shown_rotation: Array[Quaternion] = []
var _shown_position: PackedVector3Array = PackedVector3Array()
var _lying_rotation: Array[Quaternion] = []
var _lying_position: PackedVector3Array = PackedVector3Array()
# The last hinge of each elbow and knee (kept while the limb is straight), each hand's turn (it turns to
# a new hold over HAND_TURN_OMEGA), the twist bones' last rolls (unwrapped, so a roll past 180 degrees
# does not flip), the knuckles' row of each hand.
var _elbow_hinge: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _knee_hinge: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _hand_turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _row: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _rolls: PackedFloat64Array = PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
# The drawing between ticks: solved poses so far, physics ticks since the last solved pose, the ticks
# between the last two, frames drawn since, the engine's physics frame at this board's last tick.
var _has_pose: bool = false
var _ticks_since_pose: int = 0
var _gap_ticks: int = 1
var _frames_since_pose: int = 0
var _last_tick_frame: int = 0
# Model units per board metre (1 for a 1.75 m sailor).
var _to_model: float = 1.0
## The time spent in this sailor's bones (microseconds, summed): at the ticks (take_pose) and in the
## frames (_process), and the counts, for the cost measurements (take_cost_us()).
var _us_ticks: int = 0
var _us_frames: int = 0
var _ticks_counted: int = 0
var _frames_counted: int = 0


## Loads the body for a sailor of this height. Returns false (and holds nothing) if the model or one of
## the bones the game needs is missing: the figure then draws its capsules.
func build(height_m: float) -> bool:
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	var list: Dictionary = bone_list()
	if scene == null or list.is_empty():
		return false
	model = scene.instantiate() as Node3D
	model.name = "DetailedBody"
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	body = model.find_child("Body", true, false) as MeshInstance3D
	if skeleton == null or body == null or not _find_bones(list):
		remove_child(model)
		model.free()
		model = null
		return false
	var model_height_m: float = float(list.get("height_m", MODEL_HEIGHT_M))
	scale = Vector3.ONE * (height_m / model_height_m)
	_to_model = model_height_m / height_m
	body.set_surface_override_material(0, suit_material())
	# Kit parts on one bone (the helmet, the glasses, the hook) follow their bone through a
	# BoneAttachment3D, which the bones' own drawing between ticks already moves smoothly.
	for attachment: Node in model.find_children("*", "BoneAttachment3D", true, false):
		(attachment as Node3D).physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_read_rest(list)
	_read_hand_poses(list)
	_read_hook(list)
	_make_buffers()
	return true


## The parsed sailor_bones.json (empty if it cannot be read), read once for every sailor.
static func bone_list() -> Dictionary:
	if _bone_list.is_empty() and FileAccess.file_exists(BONES_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(BONES_PATH))
		if parsed is Dictionary:
			_bone_list = parsed
	return _bone_list


## The suit's shader material (track B's sailor_suit.gdshader), one for the whole fleet.
static func suit_material() -> ShaderMaterial:
	if _suit_material == null:
		_suit_material = ShaderMaterial.new()
		_suit_material.shader = load(SUIT_SHADER_PATH) as Shader
	return _suit_material


## Where the model's own hook is, in the pelvis's axes, in metres for this sailor; Vector3.INF if the
## model has none yet (FigureSkeleton keeps its own then).
func hook_offset() -> Vector3:
	return _hook_offset if _hook_offset == Vector3.INF else _hook_offset / _to_model


## Another physics tick went by without a new pose (a race poses far boards on some ticks only:
## WindsurferNode.after_step(false)): the bones carry on toward the last solved pose over the longer gap.
func tick_without_pose() -> void:
	_ticks_since_pose += 1
	_last_tick_frame = Engine.get_physics_frames()


## Keeps the pose the body has now, to unfold from after a waterstart (SailorFigure: the body lay in the
## water in this pose).
func hold_lying_pose() -> void:
	for i: int in _bone_count:
		_lying_rotation[i] = _rotation[i]
		_lying_position[i] = _position[i]


## A new pose from the skeleton just solved: every bone's place, kept as the pose the frames now draw
## toward. `unfold_share` below 1 blends it with the pose held in the water (hold_lying_pose()), for
## the waterstart's rise.
func take_pose(s: FigureSkeleton, unfold_share: float = 1.0) -> void:
	var start_us: int = Time.get_ticks_usec()
	var snapped: bool = s.last_step_s < 0.0 or not _has_pose
	_lay_bones(s, snapped)
	for i: int in _bone_count:
		if far_away and _is_detail[i] == 1 and _has_pose:
			continue
		var parent: int = _parents[i]
		var local: Transform3D = _global[i] if parent < 0 else _global[parent].inverse() * _global[i]
		var turn: Quaternion = local.basis.get_rotation_quaternion()
		var place: Vector3 = local.origin
		if unfold_share < 1.0:
			turn = _lying_rotation[i].slerp(turn, unfold_share)
			place = _lying_position[i].lerp(place, unfold_share)
		_new_rotation[i] = turn
		_new_position[i] = place
	_shift_poses(snapped)
	if snapped:
		apply_pose(1.0)
	_us_ticks += Time.get_ticks_usec() - start_us
	_ticks_counted += 1


## The solved poses move on: the new one becomes the one drawn toward, and the one drawn from is the old
## one (or, when this pose came sooner than the last gap, where the frames had got to: a board that went
## from every eighth tick to every tick does not jump). Snapped: drawn at once.
func _shift_poses(snapped: bool) -> void:
	var interval: int = _ticks_since_pose + 1
	var from_shown: bool = not snapped and interval < _gap_ticks and _frames_since_pose > 0
	for i: int in _bone_count:
		if far_away and _is_detail[i] == 1 and _has_pose:
			continue
		if snapped:
			_previous_rotation[i] = _new_rotation[i]
			_previous_position[i] = _new_position[i]
		elif from_shown:
			_previous_rotation[i] = _shown_rotation[i]
			_previous_position[i] = _shown_position[i]
		else:
			_previous_rotation[i] = _rotation[i]
			_previous_position[i] = _position[i]
		_rotation[i] = _new_rotation[i]
		_position[i] = _new_position[i]
	_gap_ticks = 1 if snapped else interval
	_ticks_since_pose = 0
	_frames_since_pose = 0
	_last_tick_frame = Engine.get_physics_frames()
	_has_pose = true


func _process(_delta: float) -> void:
	if not _has_pose:
		return
	var start_us: int = Time.get_ticks_usec()
	_frames_since_pose += 1
	apply_pose(share_now())
	_us_frames += Time.get_ticks_usec() - start_us
	_frames_counted += 1


## How far the drawn frame is from the previous solved pose to the current one (0 to 1): as far as the
## engine draws nodes between their last two physics ticks, stretched over the ticks between the two
## poses (2 or 8 for a far board). 1 without physics interpolation, and when this board has had no tick
## for more than one physics frame (stopped: it rests on the last pose instead of going back and forth).
func share_now() -> float:
	if not is_physics_interpolated_and_enabled():
		return 1.0
	if Engine.get_physics_frames() - _last_tick_frame > 1:
		return 1.0
	var ticks: float = float(_ticks_since_pose) + Engine.get_physics_interpolation_fraction()
	return clampf(ticks / float(_gap_ticks), 0.0, 1.0)


## Sets every bone `share` of the way from the previous solved pose to the current one (a far board's
## fingers and toes stay as they are). No allocation: quaternions and vectors are values.
func apply_pose(share: float) -> void:
	for i: int in _bone_count:
		if far_away and _is_detail[i] == 1:
			continue
		var turn: Quaternion = _previous_rotation[i].slerp(_rotation[i], share)
		var place: Vector3 = _previous_position[i].lerp(_position[i], share)
		if turn == _shown_rotation[i] and place == _shown_position[i]:
			continue
		_shown_rotation[i] = turn
		_shown_position[i] = place
		skeleton.set_bone_pose_rotation(i, turn)
		skeleton.set_bone_pose_position(i, place)


## The time spent in the bones since the last call, microseconds on average: x at a tick (take_pose), y
## in a frame (_process); the counting starts again.
func take_cost_us() -> Vector2:
	var cost: Vector2 = Vector2(float(_us_ticks) / maxf(float(_ticks_counted), 1.0), float(_us_frames) / maxf(float(_frames_counted), 1.0))
	_us_ticks = 0
	_us_frames = 0
	_ticks_counted = 0
	_frames_counted = 0
	return cost


# --- What the tests and the tools read -------------------------------------------------------------


## A bone's index by its name (-1 if the model has none).
func bone_index(bone_name: String) -> int:
	return skeleton.find_bone(bone_name) if skeleton != null else -1


func bone_count() -> int:
	return _bone_count


## The physics ticks between the last two solved poses (the frames draw between them over that long).
func gap_ticks() -> int:
	return _gap_ticks


## A bone's pose against its parent as solved this tick (rotation), and as it was the tick before.
func solved_rotation(index: int) -> Quaternion:
	return _rotation[index]


func previous_rotation(index: int) -> Quaternion:
	return _previous_rotation[index]


## This tick's place of a bone, in the board's axes (metres; its origin is the bone's head).
func target_global(index: int) -> Transform3D:
	var place: Transform3D = _global[index]
	return Transform3D(place.basis, place.origin / _to_model)


## Where a bone is drawn now (the skeleton's own pose), in the board's axes.
func drawn_global(index: int) -> Transform3D:
	var place: Transform3D = skeleton.get_bone_global_pose(index)
	return Transform3D(place.basis, place.origin / _to_model)


## Whether a bone is one only a near board poses (a finger or a toe).
func is_detail_bone(index: int) -> bool:
	return _is_detail[index] == 1


## The body's own bones by job, for the tests: [pelvis, spine..., neck, head, then per side the
## clavicle, upper arm and its twist, forearm and its twist, hand, thigh and its twist, shin, foot, toes].
func main_bones() -> PackedInt32Array:
	var bones: PackedInt32Array = PackedInt32Array([_pelvis])
	bones.append_array(_spine)
	bones.append_array(PackedInt32Array([_neck, _head]))
	for side: int in [LEFT, RIGHT]:
		bones.append_array(PackedInt32Array([_clavicle[side], _upper_arm[side], _upper_arm_twist[side], _forearm[side],
			_forearm_twist[side], _hand[side], _thigh[side], _thigh_twist[side], _shin[side], _foot[side], _toes[side]]))
	return bones


## The bone at each of FigureSkeleton's joints, by joint name (the joint is the bone's head): "pelvis",
## and per side ("_l", "_r") "shoulder", "elbow", "wrist", "hip", "knee", "ankle".
func joint_bone(joint: String, side: int) -> int:
	match joint:
		"pelvis":
			return _pelvis
		"shoulder":
			return _upper_arm[side]
		"elbow":
			return _forearm[side]
		"wrist":
			return _hand[side]
		"hip":
			return _thigh[side]
		"knee":
			return _shin[side]
		"ankle":
			return _foot[side]
	return -1


## Where the boom's centre lies in this hand's grip this tick (board axes, m).
func grip_centre(side: int) -> Vector3:
	var hand: int = _hand[side]
	var place: Transform3D = _global[hand] * _rest_global[hand].inverse()
	return place * (_rest_global[hand].origin + _rest_grip_offset[side]) / _to_model


## Where a spine bone's head should be on FigureSkeleton's spine this tick (board axes), for the tests:
## spine_point(t) and the bone's rest offset from the spine, turned with it.
func spine_bone_joint(s: FigureSkeleton, spine_index: int) -> Vector3:
	var frame: Basis = s.spine_basis(_spine_t[spine_index], _spine_t_next[spine_index])
	return s.spine_point(_spine_t[spine_index]) + frame * (_spine_rest_t[spine_index] * _spine_offset[spine_index]) / _to_model


func spine_bones() -> PackedInt32Array:
	return _spine


# --- Laying the bones on the skeleton's joints ------------------------------------------------------


## Every bone's place this tick (model space), from the skeleton's joints.
func _lay_bones(s: FigureSkeleton, snapped: bool) -> void:
	var k: float = _to_model
	var pelvis_turn: Basis = s.pelvis_basis * _pelvis_rest_t
	var chest_turn: Basis = s.chest_basis * _chest_rest_t
	var head_turn: Basis = s.head_basis * _head_rest_t
	_set_global(_pelvis, pelvis_turn, s.pelvis * k)
	for index: int in _spine.size():
		var frame: Basis = s.spine_basis(_spine_t[index], _spine_t_next[index]) * _spine_rest_t[index]
		_set_global(_spine[index], frame, s.spine_point(_spine_t[index]) * k + frame * _spine_offset[index])
	var neck_point: Vector3 = s.neck * k
	_set_global(_head, head_turn, s.head * k + head_turn * _head_offset)
	_lay_neck(neck_point + chest_turn * _neck_offset, chest_turn, head_turn)
	for side: int in [LEFT, RIGHT]:
		_set_global(_clavicle[side], chest_turn, neck_point + chest_turn * _clavicle_offset[side])
		_lay_arm(s, side, chest_turn, snapped)
		_lay_leg(s, side, pelvis_turn, snapped)
		if not far_away or snapped:
			_lay_fingers(side, s.hand_open[side])
	for bone: int in _carried:
		var parent: int = _parents[bone]
		_global[bone] = _rest_global[bone] if parent < 0 else _global[parent] * _rest_local[bone]


func _set_global(bone: int, turn: Basis, origin: Vector3) -> void:
	_global[bone] = Transform3D(turn * _rest_global[bone].basis, origin)


## The neck from its base (on the chest) toward the head bone's head, rolled half way between the
## chest's turn and the head's.
func _lay_neck(base: Vector3, chest_turn: Basis, head_turn: Basis) -> void:
	var to_head: Vector3 = _global[_head].origin - base
	var middle: Basis = Basis(Quaternion(chest_turn).slerp(Quaternion(head_turn), 0.5))
	var turn: Basis = middle
	if to_head.length() > 1e-4:
		turn = Basis(Quaternion(middle * _rest_neck_dir, to_head.normalized())) * middle
	_set_global(_neck, turn, base)


## An arm: the upper arm swung from the chest's roll to the elbow, the forearm in the elbow's hinge, the
## upper arm's twist bone half the roll between them, the hand round what it holds, the forearm's twist
## bone half the roll between the forearm and the hand.
func _lay_arm(s: FigureSkeleton, side: int, chest_turn: Basis, snapped: bool) -> void:
	var k: float = _to_model
	var shoulder: Vector3 = s.shoulders[side] * k
	var elbow: Vector3 = s.elbows[side] * k
	var wrist: Vector3 = s.wrists[side] * k
	var upper_dir: Vector3 = _direction(shoulder, elbow, chest_turn * _rest_upper_arm_dir[side])
	var upper_turn: Basis = Basis(Quaternion(chest_turn * _rest_upper_arm_dir[side], upper_dir)) * chest_turn
	var lower_dir: Vector3 = _direction(elbow, wrist, upper_dir)
	var hinge: Vector3 = _hinge(upper_dir, lower_dir, upper_turn * _rest_elbow_hinge[side], _elbow_hinge[side], snapped)
	_elbow_hinge[side] = hinge
	var lower_turn: Basis = _frame(lower_dir, hinge) * _forearm_rest_t[side]
	_set_global(_upper_arm[side], upper_turn, shoulder)
	_set_global(_forearm[side], lower_turn, elbow)
	var roll: float = _unwrapped_roll(0 + side, upper_turn * _rest_elbow_hinge[side], hinge, upper_dir, snapped)
	_set_global(_upper_arm_twist[side], Basis(upper_dir, TWIST_SHARE * roll) * upper_turn, shoulder + upper_turn * _upper_arm_twist_offset[side])
	var hand_turn: Basis = _lay_hand(s, side, wrist, lower_dir, snapped)
	var hand_roll: float = _unwrapped_roll(2 + side, lower_turn * _rest_row[side], hand_turn * _rest_row[side], lower_dir, snapped)
	_set_global(_forearm_twist[side], Basis(lower_dir, TWIST_SHARE * hand_roll) * lower_turn, elbow + lower_turn * _forearm_twist_offset[side])


## A leg: the thigh swung from the pelvis's roll to the knee, the shin in the knee's hinge, the thigh's
## twist bone half the roll between them; the foot on foot_basis at the ankle, the toes bent at the ball.
func _lay_leg(s: FigureSkeleton, side: int, pelvis_turn: Basis, snapped: bool) -> void:
	var k: float = _to_model
	var hip: Vector3 = s.hips[side] * k
	var knee: Vector3 = s.knees[side] * k
	var ankle: Vector3 = s.ankles[side] * k
	var upper_dir: Vector3 = _direction(hip, knee, pelvis_turn * _rest_thigh_dir[side])
	var upper_turn: Basis = Basis(Quaternion(pelvis_turn * _rest_thigh_dir[side], upper_dir)) * pelvis_turn
	var lower_dir: Vector3 = _direction(knee, ankle, upper_dir)
	var hinge: Vector3 = _hinge(upper_dir, lower_dir, upper_turn * _rest_knee_hinge[side], _knee_hinge[side], snapped)
	_knee_hinge[side] = hinge
	var lower_turn: Basis = _frame(lower_dir, hinge) * _shin_rest_t[side]
	_set_global(_thigh[side], upper_turn, hip)
	_set_global(_shin[side], lower_turn, knee)
	var roll: float = _unwrapped_roll(4 + side, upper_turn * _rest_knee_hinge[side], hinge, upper_dir, snapped)
	_set_global(_thigh_twist[side], Basis(upper_dir, TWIST_SHARE * roll) * upper_turn, hip + upper_turn * _thigh_twist_offset[side])
	var foot_turn: Basis = s.foot_basis(side) * _foot_rest_t[side]
	_set_global(_foot[side], foot_turn, ankle)
	if not far_away or snapped:
		var toes: int = _toes[side]
		var bend: Basis = Basis(Vector3.RIGHT, _toe_lift_sign[side] * s.toe_bend_rad[side])
		_global[toes] = _global[_foot[side]] * Transform3D(_rest_local[toes].basis * bend, _rest_local[toes].origin)


## The hand: on the wrist, along the wrist-to-fist line, its knuckles' row along what it holds; then
## turned at the wrist so the boom's centre (on the palm's side) lies on that line; turned toward a new
## hold over HAND_TURN_OMEGA. Returns the hand's turn from its rest.
func _lay_hand(s: FigureSkeleton, side: int, wrist: Vector3, forearm_dir: Vector3, snapped: bool) -> Basis:
	var along: Vector3 = _direction(wrist, s.hands[side] * _to_model, forearm_dir)
	var row: Vector3 = _knuckle_row(s, side, along)
	var turn: Basis = Basis(row, along, row.cross(along)) * _hand_rest_t[side]
	var grip: Vector3 = turn * _rest_grip_offset[side]
	if grip.length() > 1e-4:
		turn = Basis(Quaternion(grip.normalized(), along)) * turn
	var wanted: Quaternion = turn.get_rotation_quaternion()
	var dt: float = s.last_step_s
	if snapped or dt < 0.0:
		_hand_turn[side] = wanted
	else:
		_hand_turn[side] = _hand_turn[side].slerp(wanted, 1.0 - exp(-HAND_TURN_OMEGA * dt))
	var hand_turn: Basis = Basis(_hand_turn[side])
	_set_global(_hand[side], hand_turn, wrist)
	return hand_turn


## The way the hand's knuckles run (from the little finger to the index: the thumb's side), square to
## the hand's length: along what it holds. On the boom an overhand grip with the thumbs toward each other
## (research/hands_grip.md): the front hand's thumb toward the clew, the back hand's toward the mast; on
## the mast the thumb up; a free hand's thumb toward the other hand. When the forearm runs along what the
## hand holds the row comes from the palm facing down instead (blended, so it never flips).
func _knuckle_row(s: FigureSkeleton, side: int, along: Vector3) -> Vector3:
	var grips: FigureHands = s.grips
	var wanted: Vector3
	match grips.holds[side]:
		FigureHands.Hold.BOOM:
			wanted = grips.boom_dir * (1.0 if _thumb_toward_clew(s, side) else -1.0)
		FigureHands.Hold.MAST:
			wanted = grips.mast_dir
		_:
			wanted = s.chest_basis.x * (-1.0 if side == RIGHT else 1.0)
	var row: Vector3 = wanted - along * wanted.dot(along)
	var across_share: float = smoothstep(ROW_ALONG_ARM_MIN, ROW_ALONG_ARM_FULL, row.length())
	if across_share < 1.0:
		# The palm faces down: for the right hand the row is along x down, for the left hand down x along.
		var down: Vector3 = Vector3.DOWN - along * Vector3.DOWN.dot(along)
		var from_palm: Vector3 = along.cross(down) if side == RIGHT else down.cross(along)
		if from_palm.length() < 1e-3:
			from_palm = _row[side] - along * _row[side].dot(along)
		row = from_palm.normalized().lerp(row.normalized() if row.length() > 1e-4 else Vector3.ZERO, across_share)
	if row.length() < 1e-4:
		row = Vector3.RIGHT - along * along.x
	row = row.normalized()
	_row[side] = row
	return row


## Whether this hand's thumb points toward the clew: toward the other hand when both hold the boom (the
## front hand's toward the clew), toward the mast when the other hand is on it, else the front hand's.
func _thumb_toward_clew(s: FigureSkeleton, side: int) -> bool:
	var other: int = 1 - side
	match s.grips.holds[other]:
		FigureHands.Hold.BOOM:
			var gap_m: float = s.grips.along_m[other] - s.grips.along_m[side]
			if absf(gap_m) > 0.05:
				return gap_m > 0.0
		FigureHands.Hold.MAST:
			return false
	return side == s.front_side()


## The fingers between the grip pose (hand_open 0) and the open pose (1).
func _lay_fingers(side: int, hand_open: float) -> void:
	var open: float = 0.0 if hand_open < 0.001 else (1.0 if hand_open > 0.999 else hand_open)
	for bone: int in _fingers[side]:
		var bend: Quaternion = _grip_turn[bone].slerp(_open_turn[bone], open)
		var rest: Transform3D = _rest_local[bone]
		_global[bone] = _global[_parents[bone]] * Transform3D(rest.basis * Basis(bend), rest.origin)


## The direction from `from` to `to`, or `fallback` when they are on top of each other.
static func _direction(from: Vector3, to: Vector3, fallback: Vector3) -> Vector3:
	var line: Vector3 = to - from
	return line.normalized() if line.length() > 1e-6 else fallback.normalized()


## A hinge's axis (the elbow, the knee): square to its two bones, the way they bend. A limb that is
## nearly straight keeps the last axis (`last`), or the one its root carries from the rest (`carried`)
## on the first pose.
static func _hinge(upper_dir: Vector3, lower_dir: Vector3, carried: Vector3, last: Vector3, snapped: bool) -> Vector3:
	var axis: Vector3 = upper_dir.cross(lower_dir)
	if axis.length() > STRAIGHT_LIMB_SINE:
		return axis.normalized()
	var kept: Vector3 = carried if snapped or last == Vector3.ZERO else last
	axis = kept - upper_dir * kept.dot(upper_dir)
	return axis.normalized() if axis.length() > 1e-4 else carried.normalized()


## The roll about `axis` from `from_dir` to `to_dir` (radians), continued from the last one of the same
## twist bone (slot), so a roll past half a turn goes on instead of flipping round.
func _unwrapped_roll(slot: int, from_dir: Vector3, to_dir: Vector3, axis: Vector3, snapped: bool) -> float:
	var roll: float = _roll_between(from_dir, to_dir, axis)
	if not snapped:
		roll = _rolls[slot] + angle_difference(_rolls[slot], roll)
	_rolls[slot] = roll
	return roll


## A turn whose y axis runs along `y_dir`, its x axis toward `x_hint` (made square to y).
static func _frame(y_dir: Vector3, x_hint: Vector3) -> Basis:
	var y: Vector3 = y_dir.normalized()
	var x: Vector3 = x_hint - y * x_hint.dot(y)
	x = x.normalized() if x.length() > 1e-6 else y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## The roll (radians) from `from_dir` to `to_dir` about `axis`, both seen square to the axis.
static func _roll_between(from_dir: Vector3, to_dir: Vector3, axis: Vector3) -> float:
	var a: Vector3 = from_dir - axis * from_dir.dot(axis)
	var b: Vector3 = to_dir - axis * to_dir.dot(axis)
	if a.length() < 1e-6 or b.length() < 1e-6:
		return 0.0
	return a.signed_angle_to(b, axis)


# --- The model's bones and rest pose ----------------------------------------------------------------


## Finds the bones by their names in SKELETON.md. False if one the game lays is missing.
func _find_bones(list: Dictionary) -> bool:
	_bone_count = skeleton.get_bone_count()
	_pelvis = skeleton.find_bone("pelvis")
	_neck = skeleton.find_bone("neck_01")
	_head = skeleton.find_bone("head")
	var needed: PackedInt32Array = PackedInt32Array([_pelvis, _neck, _head])
	_spine = PackedInt32Array()
	for bone_name: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(bone_name))
	needed.append_array(_spine)
	for side: int in [LEFT, RIGHT]:
		var suffix: String = SIDE_SUFFIX[side]
		_clavicle[side] = skeleton.find_bone("clavicle" + suffix)
		_upper_arm[side] = skeleton.find_bone("upperarm" + suffix)
		_upper_arm_twist[side] = skeleton.find_bone("upperarm_twist" + suffix)
		_forearm[side] = skeleton.find_bone("lowerarm" + suffix)
		_forearm_twist[side] = skeleton.find_bone("lowerarm_twist" + suffix)
		_hand[side] = skeleton.find_bone("hand" + suffix)
		_thigh[side] = skeleton.find_bone("thigh" + suffix)
		_thigh_twist[side] = skeleton.find_bone("thigh_twist" + suffix)
		_shin[side] = skeleton.find_bone("calf" + suffix)
		_foot[side] = skeleton.find_bone("foot" + suffix)
		_toes[side] = skeleton.find_bone("ball" + suffix)
		needed.append_array(PackedInt32Array([_clavicle[side], _upper_arm[side], _upper_arm_twist[side], _forearm[side],
			_forearm_twist[side], _hand[side], _thigh[side], _thigh_twist[side], _shin[side], _foot[side], _toes[side]]))
		_fingers[side] = PackedInt32Array()
	var chains: Dictionary = list.get("fingers", {})
	for chain_name: String in chains:
		var side: int = RIGHT if chain_name.ends_with("_r") else LEFT
		for bone_name: Variant in chains[chain_name]:
			var bone: int = skeleton.find_bone(str(bone_name))
			if bone >= 0:
				_fingers[side].append(bone)
	for bone: int in needed:
		if bone < 0:
			return false
	_is_detail.resize(_bone_count)
	_is_detail.fill(0)
	var has_job: PackedByteArray = PackedByteArray()
	has_job.resize(_bone_count)
	has_job.fill(0)
	for bone: int in needed:
		has_job[bone] = 1
	for side: int in [LEFT, RIGHT]:
		_is_detail[_toes[side]] = 1
		# The chains are laid from the knuckle out: parents first.
		_fingers[side] = _parents_first(_fingers[side])
		for bone: int in _fingers[side]:
			_is_detail[bone] = 1
			has_job[bone] = 1
	var carried: PackedInt32Array = PackedInt32Array()
	for bone: int in _bone_count:
		if has_job[bone] == 0:
			carried.append(bone)
	_carried = _parents_first(carried)
	return true


## The bones in an order where every bone comes after its parent (by how deep each is in the tree).
func _parents_first(bones: PackedInt32Array) -> PackedInt32Array:
	var ordered: PackedInt32Array = PackedInt32Array()
	var depth: int = 0
	while ordered.size() < bones.size() and depth < 64:
		for bone: int in bones:
			if _depth_of(bone) == depth:
				ordered.append(bone)
		depth += 1
	return ordered


func _depth_of(bone: int) -> int:
	var depth: int = 0
	var parent: int = skeleton.get_bone_parent(bone)
	while parent >= 0:
		depth += 1
		parent = skeleton.get_bone_parent(parent)
	return depth


## The rest pose and its frames, built the way FigureSkeleton builds them from its joints, so the body in
## its rest pose would be laid exactly on itself.
func _read_rest(list: Dictionary) -> void:
	_parents.resize(_bone_count)
	_rest_global.resize(_bone_count)
	_rest_local.resize(_bone_count)
	for i: int in _bone_count:
		_parents[i] = skeleton.get_bone_parent(i)
		_rest_global[i] = skeleton.get_bone_global_rest(i)
		_rest_local[i] = skeleton.get_bone_rest(i)
	var pelvis: Vector3 = _head_of(_pelvis)
	var shoulders: PackedVector3Array = PackedVector3Array([_head_of(_upper_arm[LEFT]), _head_of(_upper_arm[RIGHT])])
	var neck: Vector3 = 0.5 * (shoulders[LEFT] + shoulders[RIGHT])
	var ankles_middle: Vector3 = 0.5 * (_head_of(_foot[LEFT]) + _head_of(_foot[RIGHT]))
	var joints: Dictionary = list.get("joints", {})
	var head_centre: Vector3 = _joint_position(joints, "head", _head_of(_head))
	# The spine is straight at rest (no arch): from the pelvis to the middle of the shoulders.
	var spine_line: Vector3 = (neck - pelvis).normalized()
	var chest_rest: Basis = _frame(spine_line, Vector3.RIGHT)
	_chest_rest_t = chest_rest.transposed()
	var legs_up: Vector3 = (pelvis - ankles_middle).normalized()
	var pelvis_rest: Basis = _frame((legs_up + spine_line).normalized(), Vector3.RIGHT)
	_pelvis_rest_t = pelvis_rest.transposed()
	_head_rest_t = _head_frame(chest_rest).transposed()
	_read_spine(list, pelvis, neck, spine_line, pelvis_rest, chest_rest)
	_neck_offset = _head_of(_neck) - neck
	_head_offset = _head_of(_head) - head_centre
	_rest_neck_dir = (_head_of(_head) - _head_of(_neck)).normalized()
	for side: int in [LEFT, RIGHT]:
		_clavicle_offset[side] = _head_of(_clavicle[side]) - neck
		_read_limbs(side)
		_read_hand(side, joints)
		var foot_forward: Vector3 = _head_of(_toes[side]) - _head_of(_foot[side])
		foot_forward.y = 0.0
		foot_forward = foot_forward.normalized()
		_foot_rest_t[side] = Basis(foot_forward.cross(Vector3.UP).normalized(), Vector3.UP, -foot_forward).transposed()
		# A turn about the toe bone's x axis by +a sends its tip toward its z axis: up if z points up.
		var toe_z: Vector3 = _rest_global[_toes[side]].basis.z
		_toe_lift_sign[side] = 1.0 if toe_z.y > 0.0 else -1.0


## Each spine bone's place along FigureSkeleton's spine (its t, from the bone list), its piece's frame at
## rest and its head's offset from the straight rest spine.
func _read_spine(list: Dictionary, pelvis: Vector3, neck: Vector3, spine_line: Vector3, pelvis_rest: Basis, chest_rest: Basis) -> void:
	var shares: Dictionary = list.get("spine_bones_t", {})
	var names: Array[String] = ["spine_01", "spine_02", "spine_03"]
	_spine_t.resize(names.size())
	_spine_t_next.resize(names.size())
	_spine_offset.resize(names.size())
	_spine_rest_t.resize(names.size())
	for index: int in names.size():
		var bone: int = _spine[index]
		var head: Vector3 = _head_of(bone)
		# By height, if the list does not say.
		var t: float = float(shares.get(names[index], (head.y - pelvis.y) / maxf(neck.y - pelvis.y, 0.1)))
		_spine_t[index] = t
		_spine_offset[index] = head - pelvis.lerp(neck, t)
	for index: int in names.size():
		_spine_t_next[index] = _spine_t[index + 1] if index + 1 < names.size() else 1.0
		# FigureSkeleton.spine_basis on the straight rest spine: up along it, the right side turned from
		# the pelvis's toward the chest's.
		var t_middle: float = 0.5 * (_spine_t[index] + _spine_t_next[index])
		var turned: Basis = Basis(Quaternion(pelvis_rest).slerp(Quaternion(chest_rest), t_middle))
		_spine_rest_t[index] = _frame(spine_line, turned.x).transposed()


## FigureSkeleton's head_basis at rest: the neck up between the chest's up and the world's, looking ahead.
static func _head_frame(chest_rest: Basis) -> Basis:
	var up: Vector3 = (chest_rest.y + Vector3.UP).normalized()
	var look: Vector3 = Vector3.FORWARD
	var back: Vector3 = -(look - up * look.dot(up)).normalized()
	var right: Vector3 = up.cross(back).normalized()
	return Basis(right, back.cross(right), back)


## An arm's and a leg's rest directions, hinges and twist bones.
func _read_limbs(side: int) -> void:
	var shoulder: Vector3 = _head_of(_upper_arm[side])
	var elbow: Vector3 = _head_of(_forearm[side])
	var wrist: Vector3 = _head_of(_hand[side])
	_rest_upper_arm_dir[side] = (elbow - shoulder).normalized()
	var forearm_dir: Vector3 = (wrist - elbow).normalized()
	_rest_elbow_hinge[side] = _rest_hinge(_rest_upper_arm_dir[side], forearm_dir, _forearm[side])
	_forearm_rest_t[side] = _frame(forearm_dir, _rest_elbow_hinge[side]).transposed()
	_upper_arm_twist_offset[side] = _head_of(_upper_arm_twist[side]) - shoulder
	_forearm_twist_offset[side] = _head_of(_forearm_twist[side]) - elbow
	var hip: Vector3 = _head_of(_thigh[side])
	var knee: Vector3 = _head_of(_shin[side])
	var ankle: Vector3 = _head_of(_foot[side])
	_rest_thigh_dir[side] = (knee - hip).normalized()
	var shin_dir: Vector3 = (ankle - knee).normalized()
	_rest_knee_hinge[side] = _rest_hinge(_rest_thigh_dir[side], shin_dir, _shin[side])
	_shin_rest_t[side] = _frame(shin_dir, _rest_knee_hinge[side]).transposed()
	_thigh_twist_offset[side] = _head_of(_thigh_twist[side]) - hip


## A hinge's axis at rest: the lower bone's own x axis (the rig's bending axis), the way the limb's rest
## bend turns (the knee is bent only about 7 degrees at rest, too little to take the axis from).
func _rest_hinge(upper_dir: Vector3, lower_dir: Vector3, lower_bone: int) -> Vector3:
	var axis: Vector3 = _rest_global[lower_bone].basis.x
	axis = axis - lower_dir * axis.dot(lower_dir)
	axis = axis.normalized()
	return axis if axis.dot(upper_dir.cross(lower_dir)) >= 0.0 else -axis


## A hand at rest: its frame (the knuckles' row, along the hand, the third), the palm's facing and where
## the boom's centre lies in the grip (the middle of the fist, GRIP_PALM_DEPTH_M toward the palm).
func _read_hand(side: int, joints: Dictionary) -> void:
	var suffix: String = SIDE_SUFFIX[side]
	var wrist: Vector3 = _head_of(_hand[side])
	var middle_knuckle: Vector3 = _bone_head_or(skeleton.find_bone("middle_01" + suffix), wrist + _rest_global[_hand[side]].basis.y * 0.1)
	var joint_name: String = "hand_left" if side == LEFT else "hand_right"
	var fist: Vector3 = _joint_position(joints, joint_name, wrist + (middle_knuckle - wrist).normalized() * FIST_FROM_WRIST_M)
	var along: Vector3 = (fist - wrist).normalized()
	var index_knuckle: Vector3 = _bone_head_or(skeleton.find_bone("index_01" + suffix), wrist)
	var little_knuckle: Vector3 = _bone_head_or(skeleton.find_bone("pinky_01" + suffix), wrist)
	var row: Vector3 = index_knuckle - little_knuckle
	row = (row - along * row.dot(along)).normalized()
	if row.length() < 0.5:
		row = Vector3.RIGHT if side == LEFT else Vector3.LEFT
	_rest_row[side] = row
	_hand_rest_t[side] = Basis(row, along, row.cross(along)).transposed()
	var palm: Vector3 = palm_facing(side, along, row)
	_rest_grip_offset[side] = fist - wrist + palm * GRIP_PALM_DEPTH_M


## The way a palm faces, from the hand's length (wrist to fingers) and its knuckles' row (little finger to
## index): the right hand's palm is row x along, the left hand's (its mirror image) along x row.
static func palm_facing(side: int, along: Vector3, row: Vector3) -> Vector3:
	return (row.cross(along) if side == RIGHT else along.cross(row)).normalized()


## The grip and the open hand poses: from the bone list when track B has put them there (B2.2), else
## our stand-in grip (each finger bent at its joints toward the palm) and the rest hand as the open one.
func _read_hand_poses(list: Dictionary) -> void:
	_grip_turn.resize(_bone_count)
	_open_turn.resize(_bone_count)
	_grip_turn.fill(Quaternion.IDENTITY)
	_open_turn.fill(Quaternion.IDENTITY)
	var grip: Dictionary = read_hand_pose(list, "grip")
	var open: Dictionary = read_hand_pose(list, "open")
	if not grip.is_empty():
		hand_poses_source = "sailor_bones.json"
		_fill_turns(_grip_turn, grip)
		_fill_turns(_open_turn, open)
		return
	hand_poses_source = "stand-in"
	for side: int in [LEFT, RIGHT]:
		var suffix: String = SIDE_SUFFIX[side]
		var hand_basis: Basis = _rest_global[_hand[side]].basis
		var wrist: Vector3 = _head_of(_hand[side])
		var along: Vector3 = (_bone_head_or(skeleton.find_bone("middle_01" + suffix), wrist + hand_basis.y) - wrist).normalized()
		var palm: Vector3 = palm_facing(side, along, _rest_row[side])
		for bone: int in _fingers[side]:
			var bone_name: String = skeleton.get_bone_name(bone)
			var joint: int = clampi(bone_name.substr(bone_name.find("_0") + 2, 1).to_int() - 1, 0, 2)
			var angles: Array[float] = STAND_IN_THUMB_CURL_DEG if bone_name.begins_with("thumb") else STAND_IN_FINGER_CURL_DEG
			# A turn about the bone's own x axis by +a sends its tip toward its z axis: toward the palm if
			# z faces the palm's way.
			var toward_palm: float = 1.0 if _rest_global[bone].basis.z.dot(palm) > 0.0 else -1.0
			_grip_turn[bone] = Quaternion(Vector3.RIGHT, toward_palm * deg_to_rad(angles[joint]))


## Puts each named bone's turn of a pose into `turns`.
func _fill_turns(turns: Array[Quaternion], pose: Dictionary) -> void:
	for bone_name: String in pose:
		var bone: int = skeleton.find_bone(bone_name)
		if bone >= 0:
			turns[bone] = pose[bone_name] as Quaternion


## A hand pose from the bone list, as {bone name: its turn from the rest, in its own axes}. Track B's
## B2.2 puts the grip and the open pose there; the format is read loosely, since it was not fixed when
## this was written: the poses under "hand_poses" (or "poses", or "hands"), each named with "grip" or
## "open" in its name, the bones in it possibly grouped per hand one level deeper; a bone's turn as a
## quaternion [x, y, z, w], as Euler angles in degrees [x, y, z], or as a dictionary with one of these
## under "quaternion", "rotation" or "euler_deg". Empty when there is none.
static func read_hand_pose(list: Dictionary, pose_name: String) -> Dictionary:
	var found: Dictionary = {}
	for key: String in ["hand_poses", "poses", "hands"]:
		var poses: Variant = list.get(key, null)
		if poses is Dictionary:
			for name_in_list: String in (poses as Dictionary):
				var entry: Variant = (poses as Dictionary)[name_in_list]
				if pose_name in name_in_list.to_lower() and entry is Dictionary:
					_collect_turns(entry as Dictionary, found)
		if not found.is_empty():
			break
	return found


## The bones' turns in a pose's dictionary, one level of grouping (per hand) allowed.
static func _collect_turns(entry: Dictionary, into: Dictionary) -> void:
	for key: Variant in entry:
		var value: Variant = entry[key]
		var turn: Variant = _turn_of(value)
		if turn != null:
			into[str(key)] = turn
		elif value is Dictionary:
			for inner: Variant in (value as Dictionary):
				var inner_turn: Variant = _turn_of((value as Dictionary)[inner])
				if inner_turn != null:
					into[str(inner)] = inner_turn


## A turn written as [x, y, z, w], as [x, y, z] degrees, or as a dictionary holding one of these; null
## for anything else.
static func _turn_of(value: Variant) -> Variant:
	if value is Dictionary:
		for key: String in ["quaternion", "rotation", "euler_deg", "degrees"]:
			if (value as Dictionary).has(key):
				return _turn_of((value as Dictionary)[key])
		return null
	if value is Array:
		var numbers: Array = value as Array
		if numbers.size() == 4:
			return Quaternion(float(numbers[0]), float(numbers[1]), float(numbers[2]), float(numbers[3])).normalized()
		if numbers.size() == 3:
			var euler: Vector3 = Vector3(float(numbers[0]), float(numbers[1]), float(numbers[2]))
			return Quaternion.from_euler(euler * (PI / 180.0))
	return null


## The model's own hook (track B's Kit_Hook, B2.1), if the bone list has its place: "hook" (or the hook
## part's entry) with a "position" in model space; kept in the pelvis's axes.
func _read_hook(list: Dictionary) -> void:
	var place: Variant = null
	var hook: Variant = list.get("hook", null)
	if hook is Dictionary:
		place = (hook as Dictionary).get("position", (hook as Dictionary).get("mouth", null))
	var joints: Dictionary = list.get("joints", {})
	if place == null and joints.get("hook", null) is Dictionary:
		place = (joints["hook"] as Dictionary).get("position", null)
	var parts: Dictionary = list.get("kit_parts", {})
	if place == null and parts.get("Kit_Hook", null) is Dictionary:
		var part: Dictionary = parts["Kit_Hook"]
		for key: String in ["hook_position", "mouth", "position"]:
			if part.has(key):
				place = part[key]
				break
	if place is Array and (place as Array).size() == 3:
		var point: Vector3 = Vector3(float(place[0]), float(place[1]), float(place[2]))
		_hook_offset = _pelvis_rest_t * (point - _head_of(_pelvis))


## Every pose buffer holds the rest pose to start with (as the skeleton does).
func _make_buffers() -> void:
	_global.resize(_bone_count)
	for buffer: Array[Quaternion] in [_new_rotation, _rotation, _previous_rotation, _shown_rotation, _lying_rotation]:
		buffer.resize(_bone_count)
	_new_position.resize(_bone_count)
	_position.resize(_bone_count)
	_previous_position.resize(_bone_count)
	_shown_position.resize(_bone_count)
	_lying_position.resize(_bone_count)
	for i: int in _bone_count:
		_global[i] = _rest_global[i]
		var turn: Quaternion = _rest_local[i].basis.get_rotation_quaternion()
		var origin: Vector3 = _rest_local[i].origin
		_new_rotation[i] = turn
		_rotation[i] = turn
		_previous_rotation[i] = turn
		_shown_rotation[i] = turn
		_lying_rotation[i] = turn
		_new_position[i] = origin
		_position[i] = origin
		_previous_position[i] = origin
		_shown_position[i] = origin
		_lying_position[i] = origin


func _head_of(bone: int) -> Vector3:
	return _rest_global[bone].origin


func _bone_head_or(bone: int, fallback: Vector3) -> Vector3:
	return _rest_global[bone].origin if bone >= 0 else fallback


static func _joint_position(joints: Dictionary, joint_name: String, fallback: Vector3) -> Vector3:
	var entry: Variant = joints.get(joint_name, null)
	if entry is Dictionary and (entry as Dictionary).get("position", null) is Array:
		var values: Array = (entry as Dictionary)["position"]
		return Vector3(float(values[0]), float(values[1]), float(values[2]))
	return fallback
