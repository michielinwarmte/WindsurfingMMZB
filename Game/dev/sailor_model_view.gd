extends Node3D
## A development view of the sailor's detailed body (Game/assets/models/sailor/sailor.glb, built by
## tools/blender/build_sailor.py; the page is Documentation/reports/graphics_overhaul/sailor_model.md):
## the body in its rest pose on a plain sky, through straight-on (orthographic) cameras, from eight
## sides and close on the left hand, the left foot and the head, for each look asked for.
##
## Run it through tools/screenshot.sh (a frame count large enough for every picture):
##   tools/screenshot.sh res://dev/sailor_model_view.tscn .screenshots/sailor/view.png 3000 --settings=defaults
## The pictures land next to that file: sailor_<look>_sides.png (eight sides in a row: front, front
## right, right, back right, back, back left, left, front left) and sailor_<look>_close.png (the hand
## from outside and from the front, the foot from outside and from above, the head from the front and
## from the left).
## Options: --looks=<look>,<look>,... from "clay" (plain grey: the shape), "warm" (the short wetsuit:
## Sotavento) and "cold" (the full wetsuit: Silvaplana and open water); all three by default.
##
## The test poses (task B2.0, Game/dev/sailor_model_view_poses.gd): --poses=all (or a list of
## SailorModelPoses.POSE_NAMES) makes, instead of the sheets above, one sheet per pose and look,
## sailor_pose_<pose>_<look>.png: four views of the whole body (front, left, back, front right from
## above) and four close-ups at that pose's weak spots (POSE_CLOSE_UPS), and prints how the skin
## deformed (collapsed and folded triangles per bone, and the rolls the twist bones took half of).
## The looks default to clay there.

const MODEL: PackedScene = preload("res://assets/models/sailor/sailor.glb")
const BONES_PATH: String = "res://assets/models/sailor/sailor_bones.json"
const SUIT_SHADER_PATH: String = "res://windsurfer/sailor_suit.gdshader"
const PICTURE_SIZE: Vector2i = Vector2i(1280, 720)
## The eight sides: the camera's place round the body in degrees from the front (the sailor faces
## -Z), turning toward his right side.
const SIDES: Array[float] = [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]
## The full body's picture: this many metres of the scene in the picture's height, and the width of
## the strip kept from the middle of each picture (pixels).
const BODY_VIEW_HEIGHT_M: float = 1.9
const SIDE_STRIP_WIDTH: int = 480
## The close-ups: metres in the picture's height, and the square kept from the middle (pixels).
const HAND_VIEW_HEIGHT_M: float = 0.32
const FOOT_VIEW_HEIGHT_M: float = 0.36
const HEAD_VIEW_HEIGHT_M: float = 0.42
const CLOSE_TILE: int = 640
## The foot from above, in front and outside (straight down the leg would hide it).
const FOOT_FROM_ABOVE: Vector3 = Vector3(0.35, -0.6, 0.72)
## The pose sheets: four views of the whole body, each [the camera's place round the body in degrees
## from the front toward his right, its height above level in degrees], in tiles this size.
const POSE_VIEWS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(270.0, 0.0), Vector2(180.0, 0.0), Vector2(45.0, 30.0)]
const POSE_TILE: Vector2i = Vector2i(480, 640)
## A close-up shows only what lies within this many metres in front of its target point, so a leg or
## an arm in front does not hide the joint.
const CLOSE_CLEAR_M: float = 0.45
## Each pose's close-ups: [bone, share of the way from its head to its child's head, the way the camera
## looks (a direction), metres of the scene in the picture's height]. The left side of the body, which
## the sheets see from outside.
const POSE_CLOSE_UPS: Dictionary = {
	"rest": [["upperarm_l", 0.0, Vector3(0.4, -0.6, 0.7), 0.4], ["lowerarm_l", 0.0, Vector3.RIGHT, 0.32],
		["calf_l", 0.0, Vector3.RIGHT, 0.36], ["foot_l", 0.4, Vector3.RIGHT, 0.32]],
	"boom_straight": [["upperarm_l", 0.0, Vector3(0.4, -0.7, 0.6), 0.4], ["upperarm_l", 0.15, Vector3(0.6, 0.8, 0.1), 0.4],
		["lowerarm_l", 0.0, Vector3.RIGHT, 0.32], ["hand_l", 0.0, Vector3(0.2, -0.8, 0.5), 0.3]],
	"boom_bent": [["upperarm_l", 0.0, Vector3(0.4, -0.7, 0.6), 0.4], ["upperarm_l", 0.15, Vector3(0.6, 0.8, 0.1), 0.4],
		["lowerarm_l", 0.0, Vector3.RIGHT, 0.32], ["lowerarm_l", 0.0, Vector3(0.3, -0.3, 1.0), 0.32]],
	"hiked": [["thigh_l", 0.0, Vector3.RIGHT, 0.45], ["pelvis", 0.0, Vector3(0.5, 0.3, -1.0), 0.5],
		["calf_l", 0.0, Vector3.RIGHT, 0.32], ["foot_l", 0.0, Vector3.RIGHT, 0.32]],
	"crouched": [["calf_l", 0.0, Vector3.RIGHT, 0.36], ["calf_l", 0.0, Vector3(0.6, 0.0, -1.0), 0.36],
		["foot_l", 0.0, Vector3(0.6, -0.3, 0.8), 0.32], ["pelvis", 0.0, Vector3(0.4, 0.2, -1.0), 0.55]],
	"twisted": [["neck_01", 0.3, Vector3.BACK, 0.4], ["neck_01", 0.3, Vector3.RIGHT, 0.4],
		["spine_01", 0.0, Vector3.BACK, 0.55], ["upperarm_r", 0.0, Vector3(0.0, -0.5, -1.0), 0.4]],
	"wrist_in": [["lowerarm_l", 0.5, Vector3.RIGHT, 0.36], ["lowerarm_l", 0.5, Vector3.DOWN, 0.36],
		["lowerarm_l", 0.5, Vector3.UP, 0.36], ["hand_l", 0.0, Vector3.BACK, 0.3]],
	"wrist_out": [["lowerarm_l", 0.5, Vector3.RIGHT, 0.36], ["lowerarm_l", 0.5, Vector3.DOWN, 0.36],
		["lowerarm_l", 0.5, Vector3.UP, 0.36], ["hand_l", 0.0, Vector3.BACK, 0.3]],
	"toes": [["foot_l", 0.5, Vector3.RIGHT, 0.32], ["foot_l", 0.5, Vector3.BACK, 0.32],
		["foot_l", 0.5, Vector3.FORWARD, 0.32], ["foot_l", 0.5, Vector3(0.3, -0.6, 0.7), 0.32]],
	"heels": [["foot_l", 0.5, Vector3.RIGHT, 0.32], ["foot_l", 0.5, Vector3.BACK, 0.32],
		["foot_l", 0.5, Vector3.FORWARD, 0.32], ["foot_l", 0.5, Vector3(0.3, -0.6, 0.7), 0.32]],
}
var _camera: Camera3D
var _body: MeshInstance3D
var _joints: Dictionary = {}
## The outfits' shader numbers (sleeve_to, leg_to), from the bone list's "outfits".
var _outfits: Dictionary = {}


func _ready() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_add_world()
	var sailor: Node3D = MODEL.instantiate() as Node3D
	add_child(sailor)
	_body = sailor.find_child("Body", true, false) as MeshInstance3D
	var bone_list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BONES_PATH)) as Dictionary
	_joints = bone_list["joints"]
	_outfits = bone_list["outfits"]
	var screenshot: String = options.get("screenshot", "")
	var out_dir: String = screenshot.get_base_dir() if screenshot != "" else "user://"
	if options.has("poses"):
		await _capture_poses(options, out_dir, screenshot)
		get_tree().quit(0)
		return
	var looks: PackedStringArray = options.get("looks", "clay,warm,cold").split(",")
	var first: Image = null
	for look: String in looks:
		_dress(look)
		var sides: Image = await _capture_sides()
		sides.save_png(out_dir.path_join("sailor_%s_sides.png" % look))
		var close: Image = await _capture_close_ups()
		close.save_png(out_dir.path_join("sailor_%s_close.png" % look))
		print("sailor_model_view: saved the %s pictures in %s" % [look, out_dir])
		if first == null:
			first = sides
	if screenshot != "" and first != null:
		first.save_png(screenshot)
	print("sailor_model_view: done")
	get_tree().quit(0)


## Puts the look's material on the body: plain grey, or the suit's shader with the outfit's numbers.
func _dress(look: String) -> void:
	if look == "clay" or not _outfits.has(look):
		var clay: StandardMaterial3D = StandardMaterial3D.new()
		clay.albedo_color = Color(0.72, 0.72, 0.74)
		clay.roughness = 0.7
		_body.set_surface_override_material(0, clay)
		return
	var suit: ShaderMaterial = ShaderMaterial.new()
	suit.shader = load(SUIT_SHADER_PATH) as Shader
	_body.set_surface_override_material(0, suit)
	var outfit: Dictionary = _outfits[look]
	for parameter: String in ["sleeve_to", "leg_to"]:
		_body.set_instance_shader_parameter(parameter, float(outfit[parameter]))


## The eight sides in a row, each a strip from the middle of its picture.
func _capture_sides() -> Image:
	var sheet: Image = Image.create(SIDE_STRIP_WIDTH * SIDES.size(), PICTURE_SIZE.y, false, Image.FORMAT_RGBA8)
	var middle: Vector3 = Vector3(0.0, 0.5 * BODY_VIEW_HEIGHT_M - 0.06, 0.0)
	var strip: Rect2i = Rect2i((PICTURE_SIZE.x - SIDE_STRIP_WIDTH) / 2, 0, SIDE_STRIP_WIDTH, PICTURE_SIZE.y)
	for index: int in SIDES.size():
		var angle_rad: float = deg_to_rad(SIDES[index])
		# The camera stands at this angle round the body and looks at its middle.
		var place: Vector3 = Vector3(sin(angle_rad), 0.0, -cos(angle_rad))
		var picture: Image = await _picture(-place, Vector3.UP, middle, BODY_VIEW_HEIGHT_M)
		sheet.blit_rect(picture, strip, Vector2i(index * SIDE_STRIP_WIDTH, 0))
	return sheet


## The close-ups in two rows of three: hand outside, hand front, foot outside; foot above, head
## front, head left.
func _capture_close_ups() -> Image:
	var hand: Vector3 = _joint("wrist_left").lerp(_bone_head("middle_01_l"), 1.4)
	var foot: Vector3 = _joint("ankle_left").lerp(_joint("toes_left"), 0.45) + Vector3.UP * 0.03
	var head: Vector3 = _joint("head")
	var shots: Array[Array] = [
		[Vector3.RIGHT, Vector3.UP, hand, HAND_VIEW_HEIGHT_M],
		[Vector3.BACK, Vector3.UP, hand, HAND_VIEW_HEIGHT_M],
		[Vector3.RIGHT, Vector3.UP, foot, FOOT_VIEW_HEIGHT_M],
		[FOOT_FROM_ABOVE, Vector3.UP, foot, FOOT_VIEW_HEIGHT_M],
		[Vector3.BACK, Vector3.UP, head, HEAD_VIEW_HEIGHT_M],
		[Vector3.RIGHT, Vector3.UP, head, HEAD_VIEW_HEIGHT_M],
	]
	var sheet: Image = Image.create(CLOSE_TILE * 3, CLOSE_TILE * 2, false, Image.FORMAT_RGBA8)
	var square: Rect2i = Rect2i((PICTURE_SIZE.x - PICTURE_SIZE.y) / 2, 0, PICTURE_SIZE.y, PICTURE_SIZE.y)
	for index: int in shots.size():
		var shot: Array = shots[index]
		var picture: Image = await _picture(shot[0] as Vector3, shot[1] as Vector3, shot[2] as Vector3, shot[3] as float)
		var tile: Image = picture.get_region(square)
		tile.resize(CLOSE_TILE, CLOSE_TILE, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i((index % 3) * CLOSE_TILE, (index / 3) * CLOSE_TILE))
	return sheet


## The pose sheets (--poses=...): for each pose and look, four views of the whole body and four
## close-ups, and the skin's numbers printed.
func _capture_poses(options: Dictionary[String, String], out_dir: String, screenshot: String) -> void:
	var poser: SailorModelPoses = SailorModelPoses.new(_body.get_parent() as Skeleton3D)
	var wanted: String = options.get("poses", "all")
	var poses: PackedStringArray = SailorModelPoses.POSE_NAMES if wanted == "all" else wanted.split(",")
	var looks: PackedStringArray = options.get("looks", "clay").split(",")
	var first: Image = null
	for pose: String in poses:
		poser.set_pose(pose)
		_print_skin_numbers(pose, poser)
		for look: String in looks:
			_dress(look)
			var sheet: Image = await _capture_pose_sheet(pose, poser)
			sheet.save_png(out_dir.path_join("sailor_pose_%s_%s.png" % [pose, look]))
			if first == null:
				first = sheet
	if screenshot != "" and first != null:
		first.save_png(screenshot)
	print("sailor_model_view: done")


## Four views of the whole posed body in a row, and the pose's four close-ups below them.
func _capture_pose_sheet(pose: String, poser: SailorModelPoses) -> Image:
	var points: PackedVector3Array = poser.skinned_vertices(_body)
	var bounds: AABB = AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		bounds = bounds.expand(point)
	var middle: Vector3 = bounds.get_center()
	var reach_m: float = bounds.size.length()
	var sheet: Image = Image.create(POSE_TILE.x * 4, POSE_TILE.y * 2, false, Image.FORMAT_RGBA8)
	var strip: Rect2i = Rect2i((PICTURE_SIZE.x - PICTURE_SIZE.y * POSE_TILE.x / POSE_TILE.y) / 2, 0,
		PICTURE_SIZE.y * POSE_TILE.x / POSE_TILE.y, PICTURE_SIZE.y)
	for index: int in POSE_VIEWS.size():
		var around_rad: float = deg_to_rad(POSE_VIEWS[index].x)
		var above_rad: float = deg_to_rad(POSE_VIEWS[index].y)
		var place: Vector3 = Vector3(sin(around_rad) * cos(above_rad), sin(above_rad), -cos(around_rad) * cos(above_rad))
		var picture: Image = await _picture(-place, Vector3.UP, middle, reach_m * 0.82)
		var tile: Image = picture.get_region(strip)
		tile.resize(POSE_TILE.x, POSE_TILE.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, POSE_TILE), Vector2i(index * POSE_TILE.x, 0))
	var close_ups: Array = POSE_CLOSE_UPS.get(pose, POSE_CLOSE_UPS["rest"])
	var skeleton: Skeleton3D = poser.skeleton
	for index: int in close_ups.size():
		var shot: Array = close_ups[index]
		var bone_index: int = skeleton.find_bone(str(shot[0]))
		var head: Vector3 = skeleton.get_bone_global_pose(bone_index).origin
		var children: PackedInt32Array = skeleton.get_bone_children(bone_index)
		var target: Vector3 = head
		if children.size() > 0 and float(shot[1]) > 0.0:
			target = head.lerp(skeleton.get_bone_global_pose(_main_child(skeleton, bone_index)).origin, float(shot[1]))
		var direction: Vector3 = (shot[2] as Vector3).normalized()
		var up: Vector3 = Vector3.UP if absf(direction.y) < 0.9 else Vector3.BACK
		var picture: Image = await _picture(direction, up, target, float(shot[3]), CLOSE_CLEAR_M)
		var tile: Image = picture.get_region(strip)
		tile.resize(POSE_TILE.x, POSE_TILE.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, POSE_TILE), Vector2i(index * POSE_TILE.x, POSE_TILE.y))
	return sheet


## The child that continues a bone's chain (the first child that is not a twist bone).
func _main_child(skeleton: Skeleton3D, bone_index: int) -> int:
	for child: int in skeleton.get_bone_children(bone_index):
		if not skeleton.get_bone_name(child).contains("twist"):
			return child
	return skeleton.get_bone_children(bone_index)[0]


## The pose's skin numbers: the bones with collapsed or folded triangles, and the twist bones' rolls.
func _print_skin_numbers(pose: String, poser: SailorModelPoses) -> void:
	var stats: Dictionary = poser.skin_stats(_body)
	var lines: PackedStringArray = PackedStringArray()
	var total_collapsed: int = 0
	var total_folded: int = 0
	for bone_name: String in stats:
		var entry: Dictionary = stats[bone_name]
		total_collapsed += int(entry["collapsed"])
		total_folded += int(entry["folded"])
		if int(entry["collapsed"]) > 0 or int(entry["folded"]) > 0 or float(entry["smallest_share"]) < 0.4:
			lines.append("%s %d/%d collapsed, %d folded, smallest %.2f" % [bone_name, entry["collapsed"],
				entry["triangles"], entry["folded"], entry["smallest_share"]])
	print("pose %s: %d collapsed, %d folded triangles in all" % [pose, total_collapsed, total_folded])
	for line: String in lines:
		print("  ", line)
	# --folds_of=<bone>: where that bone's folded triangles lie in the rest pose (the weights to mend).
	var folds_of: String = _read_user_args().get("folds_of", "")
	if stats.has(folds_of):
		print("  folded at (rest): ", (stats[folds_of] as Dictionary).get("folded_at", PackedVector3Array()))
	var rolls: PackedStringArray = PackedStringArray()
	for twist: String in poser.rolls_deg:
		rolls.append("%s %.0f" % [twist, poser.rolls_deg[twist]])
	print("  rolls (deg): ", ", ".join(rolls))


## Points the straight-on camera along `direction` at `middle`, `height` metres of the scene in the
## picture's height, and returns the picture. With `clear_m` above zero only what lies within that
## many metres in front of `middle` is drawn.
func _picture(direction: Vector3, up: Vector3, middle: Vector3, height: float, clear_m: float = 0.0) -> Image:
	_camera.size = height
	var distance_m: float = 20.0
	_camera.near = 0.1 if clear_m <= 0.0 else distance_m - clear_m
	_camera.global_transform = Transform3D(Basis.looking_at(direction, up), middle - direction * distance_m)
	for frame: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	picture.convert(Image.FORMAT_RGBA8)
	return picture


func _joint(name: String) -> Vector3:
	return _vector((_joints[name] as Dictionary)["position"])


func _bone_head(name: String) -> Vector3:
	var skeleton: Skeleton3D = _body.get_parent() as Skeleton3D
	return skeleton.get_bone_global_rest(skeleton.find_bone(name)).origin


## A plain sky, a sun from the front left and above and a softer light from behind, and the
## straight-on camera (as gear_view.gd).
func _add_world() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.80, 0.86, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.88, 0.92)
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40.0, -150.0, 0.0)
	sun.light_energy = 1.2
	add_child(sun)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, 40.0, 0.0)
	fill.light_energy = 0.5
	add_child(fill)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.1
	_camera.far = 60.0
	add_child(_camera)
	_camera.make_current()


static func _vector(values: Variant) -> Vector3:
	var list: Array = values as Array
	return Vector3(float(list[0]), float(list[1]), float(list[2]))


## Turns arguments like --looks=a,b into {"looks": "a,b"}.
func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
