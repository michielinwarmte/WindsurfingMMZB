class_name FigureStraps
extends RefCounted
## The board's four footstraps as the board's model has them (graphics overhaul, wave 3 of track F,
## 19 December 2026): where each strap's middle is, how high the pad is under it, which way a foot
## points through it and how high the strap's inside is. The sailor's feet go under these straps
## (FigureSkeleton._place_feet): the team saw the feet beside the straps and asked for them in.
##
## Read once, when the board is built, from the "Footstraps" mesh of the board's model (track R's
## tools/blender/build_rig_models.py and build_gear_models.py; read here, never changed). Each strap is a
## padded arch screwed down at both ends; the line between its screws runs about along the board, turned
## a little toward the rail (10 degrees at the front, 18 at the back on every board of the builders),
## and a foot goes under it from the rail, the toes toward the board's middle, square to that line.
## Without a model (a test's skeleton alone) the straps come from BoardConfig's numbers and the
## builders' angles. Everything is in the board's own axes (x starboard, y up, z aft; the bow is -z).

## The order of the four straps.
const PORT_FRONT: int = 0
const PORT_BACK: int = 1
const STARBOARD_FRONT: int = 2
const STARBOARD_BACK: int = 3
## The arch's top above the pad under its middle: the arch's line 0.065 m up and the padding's half
## thickness on top, 0.013 m (build_rig_models.py: STRAP_HEIGHT, the strap's scales); the inside of the
## arch is 0.052 m above the pad.
const STRAP_TOP_ABOVE_PAD_M: float = 0.078
const STRAP_INSIDE_M: float = 0.052
## For the straps from BoardConfig: the strap's line turned toward the rail by these angles (the
## builders' STRAPS) and the pad's thickness (PAD_THICK).
const FRONT_STRAP_TURN_DEG: float = 10.0
const BACK_STRAP_TURN_DEG: float = 18.0
const PAD_THICK_M: float = 0.007

## The middle of each strap on the pad (y: the pad's top under the strap's middle), the way a foot
## points through it (horizontal, toward the board's middle, square to the strap's line), the inside's
## height above the pad, and the rail's distance from the centreline at the strap (m).
var middles: PackedVector3Array = PackedVector3Array()
var foot_dirs: PackedVector3Array = PackedVector3Array()
var inside_m: PackedFloat64Array = PackedFloat64Array()
var rail_out_m: PackedFloat64Array = PackedFloat64Array()
## "model" when read from the board's model, "config" from BoardConfig's numbers.
var source: String = ""


## The strap for the windward side (+1 starboard, -1 port), front or back.
static func index_of(windward: float, front: bool) -> int:
	if windward > 0.0:
		return STARBOARD_FRONT if front else STARBOARD_BACK
	return PORT_FRONT if front else PORT_BACK


## The straps of a board's model: `footstraps` is its "Footstraps" mesh, `hull` its "Hull" (for the
## rail; may be null), `to_board` the transform from the meshes' space to the board's axes. Falls back
## to BoardConfig's numbers if a strap cannot be found in the mesh.
static func from_model(footstraps: MeshInstance3D, hull: MeshInstance3D, to_board: Transform3D, board: BoardConfig) -> FigureStraps:
	var fallback: FigureStraps = from_config(board)
	if footstraps == null or footstraps.mesh == null:
		return fallback
	var points: PackedVector3Array = _mesh_points(footstraps.mesh, to_board)
	var hull_points: PackedVector3Array = _mesh_points(hull.mesh, to_board) if hull != null and hull.mesh != null else PackedVector3Array()
	var straps: FigureStraps = FigureStraps.new()
	straps.source = "model"
	var half_length: float = 0.5 * board.length_m
	var middle_z: float = half_length - 0.5 * (board.front_strap_from_tail_m + board.back_strap_from_tail_m)
	for strap: int in 4:
		var starboard: bool = strap >= STARBOARD_FRONT
		var front: bool = strap == PORT_FRONT or strap == STARBOARD_FRONT
		var mine: PackedVector3Array = PackedVector3Array()
		for p: Vector3 in points:
			if (p.x > 0.0) == starboard and (p.z < middle_z) == front:
				mine.append(p)
		if mine.size() < 8:
			return fallback
		var top: float = -INF
		var sum: Vector3 = Vector3.ZERO
		for p: Vector3 in mine:
			top = maxf(top, p.y)
			sum += p
		var centre: Vector3 = sum / float(mine.size())
		var line: Vector3 = _long_axis(mine, centre)
		# The foot goes in from the rail: toward the middle of the board, square to the strap's line.
		var across: Vector3 = Vector3(line.z, 0.0, -line.x)
		if across.x * signf(centre.x) > 0.0:
			across = -across
		straps.middles.append(Vector3(centre.x, top - STRAP_TOP_ABOVE_PAD_M, centre.z))
		straps.foot_dirs.append(across.normalized())
		straps.inside_m.append(STRAP_INSIDE_M)
		straps.rail_out_m.append(_rail_out(hull_points, centre.z, starboard, fallback.rail_out_m[strap]))
	return straps


## The straps from BoardConfig's numbers (no model): the middles where the config has them, on a pad
## on the deck at the board's middle height (the physics' feet height), turned by the builders' angles.
static func from_config(board: BoardConfig) -> FigureStraps:
	var straps: FigureStraps = FigureStraps.new()
	straps.source = "config"
	var half_length: float = 0.5 * board.length_m
	for strap: int in 4:
		var starboard: bool = strap >= STARBOARD_FRONT
		var front: bool = strap == PORT_FRONT or strap == STARBOARD_FRONT
		var out_m: float = board.front_strap_out_m if front else board.back_strap_out_m
		var from_tail_m: float = board.front_strap_from_tail_m if front else board.back_strap_from_tail_m
		var outboard: float = 1.0 if starboard else -1.0
		var turn: float = deg_to_rad(FRONT_STRAP_TURN_DEG if front else BACK_STRAP_TURN_DEG)
		straps.middles.append(Vector3(outboard * out_m, 0.5 * board.thickness_m + PAD_THICK_M, half_length - from_tail_m))
		# Square to a line turned toward the rail by `turn`: the toes inboard and that much forward.
		straps.foot_dirs.append(Vector3(-outboard * cos(turn), 0.0, -sin(turn)))
		straps.inside_m.append(STRAP_INSIDE_M)
		straps.rail_out_m.append(0.5 * board.width_at(from_tail_m))
	return straps


## Every vertex of a mesh, in the board's axes.
static func _mesh_points(mesh: Mesh, to_board: Transform3D) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for p: Vector3 in vertices:
			out.append(to_board * p)
	return out


## The strap's line seen from above: the long axis of its points (an arch 0.17 m long, 0.056 m wide),
## from the spread of the points about their middle; pointing toward the bow.
static func _long_axis(points: PackedVector3Array, centre: Vector3) -> Vector3:
	var xx: float = 0.0
	var zz: float = 0.0
	var xz: float = 0.0
	for p: Vector3 in points:
		var d: Vector3 = p - centre
		xx += d.x * d.x
		zz += d.z * d.z
		xz += d.x * d.z
	# The direction of the larger spread: the angle of the main axis of a 2 x 2 spread matrix.
	var angle: float = 0.5 * atan2(2.0 * xz, xx - zz)
	var axis: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	return -axis if axis.z > 0.0 else axis


## The rail's distance from the centreline near a strap: the hull's widest point within 3 cm of it, fore
## and aft.
static func _rail_out(hull_points: PackedVector3Array, z: float, starboard: bool, fallback: float) -> float:
	var widest: float = 0.0
	for p: Vector3 in hull_points:
		if absf(p.z - z) < 0.03 and (p.x > 0.0) == starboard:
			widest = maxf(widest, absf(p.x))
	return widest if widest > 0.05 else fallback
