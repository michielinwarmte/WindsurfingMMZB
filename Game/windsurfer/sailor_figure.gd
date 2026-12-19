class_name SailorFigure
extends Node3D
## The sailor you see. Every physics tick FigureSkeleton (figure_skeleton.gd) works out the
## joints from the simulation's sailor body (PHYSICS_SPEC.md section 7.5): the hips at the
## centre of mass, the feet where they stand, the hands on the boom, with bones of fixed
## length and knees and elbows that bend like real ones. This script builds the body parts
## once and lays them on those joints. It only draws: nothing here feeds back into the
## physics (CLAUDE.md, rule 2).
##
## The limbs are capsules (a cylinder with round ends) of their bone's length, laid from
## joint to joint and never scaled, so they cannot stretch; their round ends make the bends
## at the knees and the elbows look continuous.
##
## The torso is one body: three tapered tubes (belly, ribs, chest) laid end to end along one
## smooth curve of the spine from the pelvis to the shoulders (FigureSkeleton.spine_point),
## turning gradually from the hips' line to the shoulders' line, with a ball at each joint
## between them (as at the knees) so the bends stay closed, a bar across the shoulders and
## the harness belt round the bottom of the belly. A torso is wider than it is deep, so these
## parts are stretched sideways by TORSO_WIDTH.
##
## Everything is in the board's own axes (x starboard, y up, z aft; the bow is -z), because
## the figure is a child of the windsurfer node, which carries the board's transform.
##
## Two bodies on the same joints (graphics overhaul F2.1, 18 December 2026): the detailed body
## (SkinnedSailor: track B's model with fingers and toes, its bones laid on the skeleton, the default)
## or the capsules (the fallback when the model cannot be loaded, the far figure, the tests'
## reference). `detailed` chooses, before build(). The harness lines, the fall and the rise after a
## waterstart are the same for both: the fall carries the whole body as one (a fall that goes limp is
## wave 3).

const WETSUIT: Color = Color(0.07, 0.08, 0.1)
const LYCRA: Color = Color(0.85, 0.13, 0.1)
const SKIN: Color = Color(0.86, 0.66, 0.52)
const BOOTIE: Color = Color(0.04, 0.04, 0.045)
const SOLE: Color = Color(0.45, 0.45, 0.48)
const HARNESS: Color = Color(0.16, 0.2, 0.3)
const HOOK: Color = Color(0.8, 0.8, 0.82)
const CAP: Color = Color(0.98, 0.78, 0.12)
const GLASSES: Color = Color(0.02, 0.02, 0.03)
const LINE: Color = Color(0.1, 0.1, 0.1)

## The torso's pieces along the spine (t = 0 at the pelvis, 1 at the shoulder line): piece
## i runs from TORSO_STATIONS_T[i] to TORSO_STATIONS_T[i + 1], tapering from the radius at
## one station to the next (half the body's depth, front to back, m: a narrow waist, a full
## chest). The chest stops below the shoulder line so that the ball on its top makes the
## top of the shoulders.
const TORSO_NAMES: Array[String] = ["Belly", "Ribs", "Chest"]
const TORSO_STATIONS_T: Array[float] = [0.0, 0.38, 0.68, 0.84]
const TORSO_RADII_M: Array[float] = [0.105, 0.1, 0.118, 0.115]
## How much wider than deep the torso is (a man's chest is about 0.33 m wide and 0.23 m
## deep, his waist about 0.29 m by 0.2 m).
const TORSO_WIDTH: float = 1.42
## The harness belt: around the belly this far up the spine, this much bigger than the belly
## all round, m, and this tall, m.
const BELT_T: float = 0.1
const BELT_MARGIN_M: float = 0.02
const BELT_HEIGHT_M: float = 0.11
## The bar across the shoulders, between the two shoulder balls: its radius, m.
const SHOULDER_BAR_RADIUS_M: float = 0.062

## After a waterstart the figure gets up out of the water over this long (the physics is already
## sailing): from lying back in the water on the windward side of the board, where it swam to
## after the fall, up onto the board (windsurfer.gd passes how far it has got).
const RISE_S: float = 0.9
## Waiting in the water to waterstart: on the windward side of the board, the body lying back this
## far from upright (radians), this far down and out from where the feet stood.
const READY_TILT_RAD: float = 1.2
const READY_DROP_M: float = 0.55
const READY_OUT_M: float = 0.35
## Getting up, the body's parts go from how they lay in the water to the standing pose over this
## share of the rise, not in one tick.
const UNFOLD_SHARE: float = 0.5

## The skeleton the figure is posed from (public so the tests can measure it).
var skeleton: FigureSkeleton
## The detailed body (set before build(); false draws the capsules). After build() it says which body
## the figure has: it falls back to the capsules when the model cannot be loaded.
var detailed: bool = true
## The detailed body, when the figure has it (null with the capsules).
var skinned: SkinnedSailor = null
## Where the board sails (SailorKit.place_of: a spot's id, "silvaplana" or "open") and the outfit the
## detailed body wears there (SailorKit.WARM or COLD), found at build().
var place: String = ""
var outfit: String = ""

## The figure's root, which the fall animates, and its parts.
var _root: Node3D
var _pelvis: MeshInstance3D
var _torso: Array[MeshInstance3D] = []
var _torso_joints: Array[MeshInstance3D] = []
var _shoulder_bar: MeshInstance3D
var _neck: MeshInstance3D
var _head: Node3D
var _harness: MeshInstance3D
var _hook: MeshInstance3D
## The two harness lines (each a node holding its pieces, so it shows or hides as one) and their
## pieces: FigureSkeleton.LINE_POINTS - 1 straight pieces per line, laid through the skeleton's
## points (straight when taut, a curve when slack or hanging).
var _harness_lines: Array[Node3D] = []
var _line_pieces: Array[Array] = [[], []]
var _toes: Array[Node3D] = []
var _thighs: Array[MeshInstance3D] = []
var _shins: Array[MeshInstance3D] = []
var _knees: Array[MeshInstance3D] = []
var _feet: Array[Node3D] = []
var _upper_arms: Array[MeshInstance3D] = []
var _forearms: Array[MeshInstance3D] = []
var _shoulder_balls: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []

# Where the feet were at the last sailing tick: the pivot of a fall.
var _last_feet: Vector3 = Vector3(0.0, 0.06, 0.15)
# Where the figure was in the water at the last fallen tick: where it gets up from.
var _fallen_root: Transform3D = Transform3D.IDENTITY
# The body's parts (the root's children), and how they lay in the water when the waterstart came:
# they unfold from there to the standing pose while the figure gets up.
var _parts: Array[Node3D] = []
var _lying_parts: Array[Transform3D] = []
var _was_fallen: bool = false
var _unfolding: bool = false


## Builds the figure's parts for a sailor of this height: the detailed body or the capsules
## (`detailed`), and the harness lines.
func build(sailor_config: SailorConfig) -> void:
	skeleton = FigureSkeleton.new(sailor_config.height_m)
	_root = Node3D.new()
	_root.name = "Sailor"
	add_child(_root)
	if detailed:
		skinned = SkinnedSailor.new()
		skinned.name = "SkinnedSailor"
		if skinned.build(sailor_config.height_m):
			_root.add_child(skinned)
			# The harness lines end at the model's own hook (sailor_bones.json kit.hook.mouth, 3.9 cm in
			# front of the skeleton's: track B, SKELETON.md), and the hand reaches the boom with the
			# tube in its fingers (the wrist to the grip's tube, 0.106 m, not HAND_RATIO's 0.061 m).
			var hook: Vector3 = skinned.hook_offset()
			if hook != Vector3.INF:
				skeleton.hook_offset = hook
			skeleton.hand_m = skinned.grip_length_m()
			# The outfit by where the board sails (SailorKit, F2.2).
			place = SailorKit.place_of(self)
			outfit = SailorKit.outfit_for(place)
			SailorKit.dress(skinned, outfit)
			# In shoes the feet sit a little less deep in the footstraps (FigureSkeleton.STRAP_FROM_ANKLE_SHOE_M).
			var shoe: Node3D = skinned.model.find_child("Kit_Shoe_L", true, false) as Node3D
			skeleton.wears_shoes = shoe != null and shoe.visible
		else:
			push_warning("SailorFigure: the detailed sailor could not be loaded (%s); drawing the capsules." % SkinnedSailor.MODEL_PATH)
			skinned.free()
			skinned = null
			detailed = false
	if not detailed:
		_build_capsules()
	_build_harness_lines()
	for child: Node in _root.get_children():
		if child is Node3D:
			_parts.append(child as Node3D)


## The capsule figure's parts.
func _build_capsules() -> void:
	var s: FigureSkeleton = skeleton
	_pelvis = _add_capsule("Pelvis", 0.1, 2.0 * s.hip_half_m, WETSUIT)
	for piece: int in TORSO_NAMES.size():
		_torso.append(_add_tube(TORSO_NAMES[piece], TORSO_RADII_M[piece], TORSO_RADII_M[piece + 1], _torso_piece_length_m(piece), LYCRA))
	for station: int in TORSO_STATIONS_T.size():
		# The ball at the bottom is in the shorts, under the harness belt.
		var color: Color = WETSUIT if station == 0 else LYCRA
		_torso_joints.append(_add_sphere("TorsoJoint%d" % station, TORSO_RADII_M[station], color))
	_shoulder_bar = _add_capsule("Shoulders", SHOULDER_BAR_RADIUS_M, 2.0 * s.shoulder_half_m, LYCRA)
	_neck = _add_capsule("Neck", 0.05, 0.6 * s.neck_m, SKIN)
	_harness = _add_belt()
	_hook = _add_box("Hook", Vector3(0.12, 0.035, 0.05), HOOK)
	_head = _build_head()
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		var label: String = "Left" if side == FigureSkeleton.LEFT else "Right"
		_thighs.append(_add_capsule("Thigh" + label, 0.075, s.thigh_m, WETSUIT))
		_shins.append(_add_capsule("Shin" + label, 0.055, s.shin_m, WETSUIT))
		_knees.append(_add_sphere("Knee" + label, 0.062, WETSUIT))
		_feet.append(_build_foot("Foot" + label))
		_upper_arms.append(_add_capsule("UpperArm" + label, 0.045, s.upper_arm_m, WETSUIT))
		_forearms.append(_add_capsule("Forearm" + label, 0.037, s.forearm_m, WETSUIT))
		_shoulder_balls.append(_add_sphere("Shoulder" + label, 0.068, LYCRA))
		_hands.append(_add_sphere("Hand" + label, 0.045, SKIN))


## The two harness lines (both bodies have them), each a node holding its pieces.
func _build_harness_lines() -> void:
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		var line: Node3D = Node3D.new()
		line.name = "HarnessLine" + ("Left" if side == FigureSkeleton.LEFT else "Right")
		_root.add_child(line)
		_harness_lines.append(line)
		for piece: int in FigureSkeleton.LINE_POINTS - 1:
			_line_pieces[side].append(VisualMath.add_limb(line, "Piece%d" % piece, 0.007, LINE))


## The figure while sailing, from the simulation's sailor body. `boom_dir` and `mast_dir` are the
## boom's and the mast's directions in the board's axes as the rig is drawn (DrawnRig; a zero
## mast_dir takes the simulation's own), `rig_flipping` whether the drawn boom is swinging across;
## `grip_offset` moves the hands from the boom's centre line onto the windward arm of the wishbone
## (zero without a rig). `raised` is how far the figure has got up after a waterstart (1: standing).
func pose_sailing(sim: WindsurferSim, boom_dir: Vector3, grip_offset: Vector3 = Vector3.ZERO, mast_dir: Vector3 = Vector3.ZERO,
		rig_flipping: bool = false, raised: float = 1.0) -> void:
	# Getting up out of the water: from where it lay to standing, the body solved as standing.
	_root.transform = Transform3D.IDENTITY if raised >= 1.0 else _fallen_root.interpolate_with(Transform3D.IDENTITY, smoothstep(0.0, 1.0, raised))
	if _was_fallen:
		_was_fallen = false
		_unfolding = raised < 1.0
		_lying_parts.clear()
		for part: Node3D in _parts:
			_lying_parts.append(part.transform)
		if skinned != null:
			skinned.hold_lying_pose()
	var s: FigureSkeleton = skeleton
	s.grip_offset_body = grip_offset
	s.solve(sim, boom_dir, mast_dir, rig_flipping)
	if skinned != null:
		# The detailed body unfolds from how it lay in the water as the capsules do (_unfold).
		skinned.take_pose(s, _unfold_share(raised) if _unfolding else 1.0)
	else:
		_place_capsules(s)
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		# The harness lines: from the boom to the hook, taut while the sailor hangs in them; the loop
		# hanging from the boom when not hooked in.
		_harness_lines[side].visible = true
		_lay_line(side, s)
	_last_feet = s.feet_centre
	if _unfolding:
		_unfold(raised)


## The figure's root transform (the fall and the rise after a waterstart move it): from the body's own
## axes into the board's.
func root_transform() -> Transform3D:
	return _root.transform


## A physics tick went by without a new pose (a race's far boards: WindsurferNode.after_step(false)).
func tick_without_pose() -> void:
	if skinned != null:
		skinned.tick_without_pose()


## Far from the camera (WindsurferNode.set_far_away): the detailed body does not pose its fingers and toes,
## and sets its bones once a tick instead of every drawn frame (a few pixels tall, the steps do not show).
func set_far_away(far: bool) -> void:
	if skinned != null:
		skinned.far_away = far
		skinned.set_process(not far)


## The race's colour on the race lycra (the detailed body's; the capsule figure keeps its own colours).
func set_lycra_colour(colour: Color) -> void:
	if skinned != null:
		SailorKit.set_lycra_colour(skinned, colour)


## The racer's own look (SailorKit.dress_racer: a race number, the kit's colours, glasses or not), steady
## for `racer_seed`. What it chose ({} for the capsule figure).
func dress_racer(racer_seed: int) -> Dictionary:
	if skinned == null:
		return {}
	var look: Dictionary = SailorKit.dress_racer(skinned, racer_seed)
	# The hook's mouth moves forward with the girth (SKELETON.md, repair round 2: kit.hook.mouth + (0, 0,
	# -girth_m) in model space), so the harness lines still end in it.
	var hook: Vector3 = skinned.hook_offset()
	if hook != Vector3.INF:
		skeleton.hook_offset = hook + Vector3(0.0, 0.0, -float(look.get("girth_m", 0.0)))
	return look


## The capsules on the skeleton's joints.
func _place_capsules(s: FigureSkeleton) -> void:
	# The pelvis lies across the hips; the torso follows the spine up to the shoulders.
	_place_between(_pelvis, s.hips[FigureSkeleton.LEFT], s.hips[FigureSkeleton.RIGHT])
	_place_torso(s)
	_place_between(_shoulder_bar, s.shoulders[FigureSkeleton.LEFT], s.shoulders[FigureSkeleton.RIGHT])
	_place_from(_neck, s.neck, s.head, 0.6 * s.neck_m)
	_head.transform = Transform3D(s.head_basis, s.head)
	var belt_basis: Basis = s.spine_basis(0.0, TORSO_STATIONS_T[1])
	_harness.transform = Transform3D(_wider(belt_basis), s.spine_point(BELT_T))
	var hook_basis: Basis = s.pelvis_basis
	_hook.transform = Transform3D(hook_basis, s.hook)
	for side: int in [FigureSkeleton.LEFT, FigureSkeleton.RIGHT]:
		_place_from(_thighs[side], s.hips[side], s.knees[side], s.thigh_m)
		_place_from(_shins[side], s.knees[side], s.ankles[side], s.shin_m)
		_knees[side].position = s.knees[side]
		_pose_foot(side, s)
		_place_from(_upper_arms[side], s.shoulders[side], s.elbows[side], s.upper_arm_m)
		_place_from(_forearms[side], s.elbows[side], s.wrists[side], s.forearm_m)
		_shoulder_balls[side].position = s.shoulders[side]
		_hands[side].position = s.hands[side]


## Getting up after a waterstart: each part goes from how it lay in the water toward the standing
## pose just worked out, over the first UNFOLD_SHARE of the rise.
func _unfold(raised: float) -> void:
	var share: float = _unfold_share(raised)
	if share >= 1.0 or raised >= 1.0:
		_unfolding = false
		return
	for i: int in _parts.size():
		_parts[i].transform = _lying_parts[i].interpolate_with(_parts[i].transform, share)


## How far the body has unfolded from how it lay in the water (0 to 1) when it has got `raised` of the
## way up.
func _unfold_share(raised: float) -> float:
	return 1.0 if raised >= 1.0 else smoothstep(0.0, 1.0, raised / UNFOLD_SHARE)


## The fall on screen: the figure keeps its last pose and goes over as one, pivoting about
## its feet onto its side, carried toward the landing with a little arc: over the sail in
## a catapult (landing beyond the mast top), or backwards beside the board when falling to
## windward. `eased` runs from 0 to 1 as the fall progresses. Then `swim` (0 to 1) brings it from
## where it landed to the windward side of the board, lying back in the water ready to waterstart
## (it gets up from there: pose_sailing's `raised`).
func pose_fallen(sim: WindsurferSim, eased: float, swim: float = 0.0) -> void:
	var side: float = float(sim.fall_side)
	var over: bool = sim.fall_kind == "catapult" or sim.fall_kind == "tipped over"
	var reach: float = sim.sail_config.mast_m + 1.0 if over else 1.8
	var landing: Vector3 = Vector3(side * reach, -0.9, 0.0)
	var arc: float = (1.5 if over else 0.3) * sin(PI * eased)
	var pivot: Vector3 = _last_feet
	var tip: Basis = Basis(Vector3.BACK, -side * eased * 0.5 * PI)
	var carried: Vector3 = landing * eased + Vector3(0.0, arc, 0.0)
	var fallen: Transform3D = Transform3D(tip, pivot - tip * pivot + carried)
	if swim > 0.0:
		fallen = fallen.interpolate_with(_ready_in_water(), smoothstep(0.0, 1.0, swim))
	_root.transform = fallen
	_fallen_root = fallen
	_was_fallen = true
	_harness_lines[0].visible = false
	_harness_lines[1].visible = false


## Waiting in the water to waterstart: lying back on the windward side of the board, the feet
## toward where they stood.
func _ready_in_water() -> Transform3D:
	var windward: float = skeleton.windward_side()
	var tip: Basis = Basis(Vector3.BACK, -windward * READY_TILT_RAD)
	var pivot: Vector3 = _last_feet
	return Transform3D(tip, pivot - tip * pivot + Vector3(windward * READY_OUT_M, -READY_DROP_M, 0.0))


## The torso's pieces, each laid from station to station on the spine's curve and turned
## with it, and the balls at the stations.
func _place_torso(s: FigureSkeleton) -> void:
	for piece: int in _torso.size():
		var t_from: float = TORSO_STATIONS_T[piece]
		var t_to: float = TORSO_STATIONS_T[piece + 1]
		var bottom: Vector3 = s.spine_point(t_from)
		var top: Vector3 = s.spine_point(t_to)
		# An arched back makes the curve a few millimetres longer than straight: the tube
		# follows, so the pieces always meet.
		var stretch: float = bottom.distance_to(top) / _torso_piece_length_m(piece)
		var basis: Basis = _wider(s.spine_basis(t_from, t_to)).scaled_local(Vector3(1.0, stretch, 1.0))
		_torso[piece].transform = Transform3D(basis, 0.5 * (bottom + top))
	for station: int in _torso_joints.size():
		var t: float = TORSO_STATIONS_T[station]
		var around: Basis = s.spine_basis(maxf(t - 0.1, 0.0), minf(t + 0.1, 1.0))
		_torso_joints[station].transform = Transform3D(_wider(around), s.spine_point(t))


## The length of a torso piece along a straight back, m.
func _torso_piece_length_m(piece: int) -> float:
	return (TORSO_STATIONS_T[piece + 1] - TORSO_STATIONS_T[piece]) * skeleton.torso_m


## A torso part's orientation, stretched sideways: the body is wider than it is deep.
func _wider(basis: Basis) -> Basis:
	return basis.scaled_local(Vector3(TORSO_WIDTH, 1.0, 1.0))


## A capsule of fixed `length` (between the centres of its round ends) laid from `from`
## toward `toward`. Its length never changes, so the bone does not stretch.
func _place_from(node: MeshInstance3D, from: Vector3, toward: Vector3, length: float) -> void:
	var direction: Vector3 = toward - from
	if direction.length() < 1e-5:
		direction = Vector3.UP
	direction = direction.normalized()
	node.transform = Transform3D(VisualMath.basis_with_up(direction), from + direction * (0.5 * length))


## A capsule laid between two points whose distance is fixed by the skeleton (the hips).
func _place_between(node: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	_place_from(node, a, b, (b - a).length())


## A foot on the deck under its ankle (FigureSkeleton.foot_grounds), pointing where the skeleton
## points it and tilted by its pitch and roll (FigureSkeleton.foot_basis); the toes bend up at the
## ball of the foot by toe_bend_rad, so they stay flat on the deck when the heel lifts.
func _pose_foot(side: int, s: FigureSkeleton) -> void:
	_feet[side].transform = Transform3D(s.foot_basis(side), s.foot_grounds[side])
	var toes: Node3D = _toes[side]
	toes.transform = Transform3D(Basis(Vector3.RIGHT, s.toe_bend_rad[side]), toes.position)


## A harness line through the skeleton's points, one straight piece between each two.
func _lay_line(side: int, s: FigureSkeleton) -> void:
	var pieces: Array = _line_pieces[side]
	for piece: int in pieces.size():
		if piece + 1 < FigureSkeleton.LINE_POINTS:
			VisualMath.lay_rod(pieces[piece] as MeshInstance3D, s.harness_line_point(side, piece), s.harness_line_point(side, piece + 1))


## The foot: the bootie and its sole from the heel to the ball of the foot, and the toes beyond the
## ball as a part of their own that bends there. Local -z is toward the toes, the origin on the deck
## under the ankle (the ankle about a quarter of the foot from the heel).
func _build_foot(node_name: String) -> Node3D:
	var foot: Node3D = Node3D.new()
	foot.name = node_name
	_root.add_child(foot)
	var length: float = skeleton.foot_length_m
	var heel_z: float = FigureSkeleton.HEEL_BEHIND_SHARE * length
	var ball_z: float = -FigureSkeleton.BALL_AHEAD_SHARE * length
	var toe_z: float = -(1.0 - FigureSkeleton.HEEL_BEHIND_SHARE) * length
	var rear_length: float = heel_z - ball_z
	var rear_middle: float = 0.5 * (heel_z + ball_z)
	VisualMath.add_box(foot, "Bootie", Vector3(0.1, 0.075, rear_length), Vector3(0.0, 0.055, rear_middle), BOOTIE)
	VisualMath.add_box(foot, "Sole", Vector3(0.11, 0.02, rear_length + 0.005), Vector3(0.0, 0.01, rear_middle + 0.0025), SOLE)
	var toes: Node3D = Node3D.new()
	toes.name = "Toes"
	toes.position = Vector3(0.0, 0.0, ball_z)
	foot.add_child(toes)
	var toes_length: float = ball_z - toe_z
	VisualMath.add_box(toes, "Bootie", Vector3(0.1, 0.05, toes_length), Vector3(0.0, 0.045, -0.5 * toes_length), BOOTIE)
	VisualMath.add_box(toes, "Sole", Vector3(0.11, 0.02, toes_length + 0.005), Vector3(0.0, 0.01, -0.5 * toes_length - 0.0025), SOLE)
	_toes.append(toes)
	return foot


## The head: a skull, a cap with its brim forward, sunglasses and a nose, so you can see
## which way the sailor looks. Local -z is the way the face looks.
func _build_head() -> Node3D:
	var head: Node3D = Node3D.new()
	head.name = "Head"
	_root.add_child(head)
	var skull: MeshInstance3D = MeshInstance3D.new()
	skull.name = "Skull"
	var skull_mesh: SphereMesh = SphereMesh.new()
	skull_mesh.radius = 0.105
	skull_mesh.height = 0.23
	skull.mesh = skull_mesh
	skull.material_override = VisualMath.plain_material(SKIN)
	head.add_child(skull)
	var cap: MeshInstance3D = MeshInstance3D.new()
	cap.name = "Cap"
	var cap_mesh: SphereMesh = SphereMesh.new()
	cap_mesh.radius = 0.112
	cap_mesh.height = 0.112
	cap_mesh.is_hemisphere = true
	cap.mesh = cap_mesh
	cap.position = Vector3(0.0, 0.025, 0.0)
	cap.material_override = VisualMath.plain_material(CAP)
	head.add_child(cap)
	VisualMath.add_box(head, "Brim", Vector3(0.17, 0.014, 0.11), Vector3(0.0, 0.03, -0.14), CAP)
	VisualMath.add_box(head, "Glasses", Vector3(0.16, 0.035, 0.03), Vector3(0.0, 0.0, -0.095), GLASSES)
	VisualMath.add_box(head, "Nose", Vector3(0.025, 0.045, 0.04), Vector3(0.0, -0.035, -0.105), SKIN)
	return head


func _add_capsule(node_name: String, radius: float, length: float, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var capsule: CapsuleMesh = CapsuleMesh.new()
	capsule.radius = radius
	# A capsule's height includes both round ends.
	capsule.height = length + 2.0 * radius
	instance.mesh = capsule
	instance.material_override = VisualMath.plain_material(color)
	_root.add_child(instance)
	return instance


func _add_sphere(node_name: String, radius: float, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = radius
	sphere.height = 2.0 * radius
	instance.mesh = sphere
	instance.material_override = VisualMath.plain_material(color)
	_root.add_child(instance)
	return instance


## The harness belt: a short tube round the bottom of the belly (made round here, stretched
## sideways like the belly when it is placed).
func _add_belt() -> MeshInstance3D:
	var radius: float = TORSO_RADII_M[0] + BELT_MARGIN_M
	return _add_tube("Harness", radius, radius, BELT_HEIGHT_M, HARNESS)


## A tube along its y axis, `length` long, from `bottom_radius` to `top_radius`, open at
## both ends (the balls at the torso's joints close it).
func _add_tube(node_name: String, bottom_radius: float, top_radius: float, length: float, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	var tube: CylinderMesh = CylinderMesh.new()
	tube.bottom_radius = bottom_radius
	tube.top_radius = top_radius
	tube.height = length
	tube.cap_top = false
	tube.cap_bottom = false
	instance.mesh = tube
	instance.material_override = VisualMath.plain_material(color)
	_root.add_child(instance)
	return instance


func _add_box(node_name: String, size: Vector3, color: Color) -> MeshInstance3D:
	return VisualMath.add_box(_root, node_name, size, Vector3.ZERO, color)
