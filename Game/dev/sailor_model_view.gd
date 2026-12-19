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
## The looks default to clay there. With --kit_close=1 the close-ups are the kit's: the head, the
## left hand, the left foot and the harness (task B2.1).
## --hands=1 and --feet=1 (task B2.2): the hands' grip (on bars of the boom's grip) and open pose, and
## the toes' poses on a deck under a strap-sized band: sailor_hands_<look>.png, sailor_feet_<look>.png.
## The warm and cold looks show their outfit's kit parts (sailor_bones.json, kit_parts); clay hides them.
## --variety=1 (task B3.1): twelve sailors side by side, each with its own colours, skin tone, build
## and outfit from the bone list's "variety" and "builds" (VARIETY_LOOKS): sailor_variety_front.png and
## sailor_variety_back.png. --lod=1: the triangles drawn of one sailor in full kit at 5, 15, 40 and 100
## m through a perspective camera, with Godot's automatic levels of detail on and off (printed, and
## saved as sailor_lod.txt).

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
const HARNESS_VIEW_HEIGHT_M: float = 0.5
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
## The view's racer: the lycra's colour and number (any; the game sets its own).
const LYCRA_COLOUR: Color = Color(0.95, 0.75, 0.05)
const RACE_NUMBER: int = 27
## The kit's close-ups in the pose sheets (--kit_close=1): the head from the front, the left hand and
## the left foot from outside, the harness from the front.
const KIT_CLOSE_UPS: Array = [["head", 0.0, Vector3.BACK, 0.42], ["hand_l", 0.4, Vector3.RIGHT, 0.32],
	["foot_l", 0.4, Vector3.RIGHT, 0.32], ["pelvis", 0.6, Vector3(0.25, 0.0, 1.0), 0.5]]
var _camera: Camera3D
## The model as loaded, and its body.
var _sailor: Node3D
var _body: MeshInstance3D
var _joints: Dictionary = {}
## The outfits' shader numbers (sleeve_to, leg_to), from the bone list's "outfits".
var _outfits: Dictionary = {}
## The whole bone list (sailor_bones.json), for the hands'' and the feet'' poses.
var _bone_list: Dictionary = {}

## The twelve sailors of the variety sheet: [outfit, race number, lycra colour, helmet, lens, accent
## colour, panels, skin tone, build, shoes, harness] (colours by their names in the list's "variety",
## the lycra and the accent as colours here: any colour works for those).
const VARIETY_LOOKS: Array = [
	["cold", 27, Color(0.95, 0.77, 0.05), "graphite", "blue", Color(0.80, 0.12, 0.10), "mesh grey", "tan", "medium", "black", "black"],
	["warm", 3, Color(0.80, 0.08, 0.08), "orange", "gold", Color(0.92, 0.92, 0.90), "charcoal", "brown", "lean", "black", "graphite"],
	["cold", 14, Color(0.10, 0.30, 0.80), "red", "red", Color(0.10, 0.75, 0.85), "navy", "light", "big", "navy", "navy"],
	["warm", 88, Color(0.20, 0.68, 0.22), "black", "green", Color(0.95, 0.80, 0.10), "mesh grey", "dark", "medium", "black", "black"],
	["cold", 51, Color(0.92, 0.92, 0.90), "blue", "dark", Color(0.10, 0.30, 0.85), "steel blue", "tan", "lean", "graphite", "navy"],
	["warm", 9, Color(0.95, 0.50, 0.05), "white", "blue", Color(0.05, 0.05, 0.06), "charcoal", "brown", "big", "black", "black"],
	["cold", 62, Color(0.85, 0.20, 0.55), "yellow", "gold", Color(0.85, 0.20, 0.55), "mesh grey", "dark", "medium", "black", "graphite"],
	["warm", 70, Color(0.05, 0.05, 0.06), "lime", "green", Color(0.60, 0.85, 0.12), "charcoal", "light", "medium", "black", "black"],
	["cold", 33, Color(0.10, 0.70, 0.80), "graphite", "red", Color(0.95, 0.45, 0.05), "navy", "brown", "big", "black", "navy"],
	["warm", 45, Color(0.45, 0.20, 0.70), "red", "blue", Color(0.45, 0.20, 0.70), "mesh grey", "tan", "lean", "black", "graphite"],
	["cold", 7, Color(0.70, 0.90, 0.10), "navy", "gold", Color(0.05, 0.08, 0.30), "steel blue", "dark", "lean", "navy", "black"],
	["warm", 99, Color(0.50, 0.50, 0.52), "orange", "dark", Color(0.95, 0.42, 0.06), "charcoal", "light", "big", "black", "navy"],
]
## The variety sheet: the sailors this far apart, four to a picture, turned this far toward the
## camera's right (a three-quarter view).
## The racers of the sheet who wear sunglasses (about one in four, as on the water).
const VARIETY_GLASSES: Array[int] = [1, 5, 10]
const VARIETY_SPACING_M: float = 0.95
const VARIETY_TURN_DEG: float = 30.0
## The level-of-detail table: these distances (metres), a perspective camera of this vertical field
## of view (the game's chase camera is about 50 to 75 degrees).
const LOD_DISTANCES_M: Array[float] = [5.0, 15.0, 40.0, 100.0]
const LOD_FOV_DEG: float = 60.0
const LOD_TILE: int = 360


func _ready() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_add_world()
	var sailor: Node3D = MODEL.instantiate() as Node3D
	add_child(sailor)
	_sailor = sailor
	_body = sailor.find_child("Body", true, false) as MeshInstance3D
	var bone_list: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BONES_PATH)) as Dictionary
	_joints = bone_list["joints"]
	_outfits = bone_list["outfits"]
	_bone_list = bone_list
	var screenshot: String = options.get("screenshot", "")
	var out_dir: String = screenshot.get_base_dir() if screenshot != "" else "user://"
	if options.has("poses"):
		await _capture_poses(options, out_dir, screenshot)
		get_tree().quit(0)
		return
	if options.has("variety"):
		await _capture_variety(out_dir)
		get_tree().quit(0)
		return
	if options.has("lod"):
		await _measure_lod(out_dir)
		get_tree().quit(0)
		return
	if options.has("hands") or options.has("feet"):
		if options.has("hands"):
			await _capture_hands(options, out_dir)
		if options.has("feet"):
			await _capture_feet(options, out_dir)
		print("sailor_model_view: done")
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


## Puts the look's material on the body (plain grey, or the suit's shader with the outfit's numbers)
## and shows the outfit's kit parts (none in clay), by the bone list's kit_parts.
func _dress(look: String) -> void:
	var kit_parts: Dictionary = _bone_list.get("kit_parts", {})
	for part_name: String in kit_parts:
		var part: Node3D = _sailor.find_child(part_name, true, false) as Node3D
		if part == null or part == _body:
			continue
		part.visible = look != "clay" and ((kit_parts[part_name] as Dictionary)["outfits"] as Array).has(look)
		if part_name == "Kit_Glasses" and part is MeshInstance3D:
			# --glasses=1 shows the sunglasses (the game's default: not worn).
			(part as MeshInstance3D).set_instance_shader_parameter("glasses_worn", 1.0 if _read_user_args().has("glasses") else 0.0)
		if part_name == "Kit_Lycra" and part is MeshInstance3D:
			var lycra: MeshInstance3D = part as MeshInstance3D
			lycra.set_instance_shader_parameter("lycra_colour", LYCRA_COLOUR)
			lycra.set_instance_shader_parameter("race_number", RACE_NUMBER)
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


## The variety sheet (--variety=1, B3.1): twelve sailors in a row, each dressed by apply_look(), from
## the front three-quarter and from behind, four sailors a picture, three pictures side by side.
func _capture_variety(out_dir: String) -> void:
	_sailor.visible = false
	var sailors: Array[Node3D] = []
	for index: int in VARIETY_LOOKS.size():
		var sailor: Node3D = MODEL.instantiate() as Node3D
		add_child(sailor)
		sailor.position = Vector3((index - 0.5 * (VARIETY_LOOKS.size() - 1)) * VARIETY_SPACING_M, 0.0, 0.0)
		apply_look(sailor, VARIETY_LOOKS[index] as Array, _bone_list)
		var glasses: MeshInstance3D = sailor.find_child("Kit_Glasses", true, false) as MeshInstance3D
		glasses.set_instance_shader_parameter("glasses_worn", 1.0 if VARIETY_GLASSES.has(index) else 0.0)
		sailors.append(sailor)
	for side: String in ["front", "back"]:
		var turn_deg: float = VARIETY_TURN_DEG if side == "front" else 180.0 + VARIETY_TURN_DEG
		for sailor: Node3D in sailors:
			sailor.rotation_degrees = Vector3(0.0, turn_deg, 0.0)
		# The window's picture may be smaller than asked (the screen's scale): take its own size, and
		# make each picture just wide enough for four sailors.
		var probe: Image = await _picture(Vector3.FORWARD, Vector3.UP, Vector3.ZERO, 2.0)
		var size: Vector2i = probe.get_size()
		var height_m: float = maxf(2.15, 4.0 * VARIETY_SPACING_M * float(size.y) / float(size.x))
		var sheet: Image = Image.create(size.x * 3, size.y, false, Image.FORMAT_RGBA8)
		for tile: int in 3:
			# The camera looks at their fronts (along +Z), so the row runs right to left on the picture.
			var middle_x: float = -(tile * 4 + 1.5 - 0.5 * (VARIETY_LOOKS.size() - 1)) * VARIETY_SPACING_M
			var picture: Image = await _picture(Vector3(0.0, -0.08, 1.0).normalized(), Vector3.UP, Vector3(middle_x, 0.97, 0.0), height_m)
			sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, size), Vector2i(tile * size.x, 0))
		sheet.save_png(out_dir.path_join("sailor_variety_%s.png" % side))
	print("sailor_model_view: saved the variety sheets in %s" % out_dir)


## Dresses one sailor: the outfit's parts shown, and every per-sailor number of SKELETON.md section 10
## set from `look` (VARIETY_LOOKS' order) and the bone list's "variety" and "builds".
static func apply_look(sailor: Node3D, look: Array, bone_list: Dictionary) -> void:
	var outfit: String = str(look[0])
	var variety: Dictionary = bone_list["variety"]
	var build: Dictionary = (bone_list["builds"] as Dictionary)[str(look[8])]
	var model_height_m: float = float(bone_list["height_m"])
	sailor.scale = Vector3.ONE * (float(build["height_m"]) / model_height_m)
	var girth_m: float = float(build["girth_m"])
	var kit_parts: Dictionary = bone_list["kit_parts"]
	for part_name: String in kit_parts:
		var part: MeshInstance3D = sailor.find_child(part_name, true, false) as MeshInstance3D
		if part == null:
			continue
		part.visible = ((kit_parts[part_name] as Dictionary)["outfits"] as Array).has(outfit)
		if part_name in ["Body", "Kit_Lycra", "Kit_Vest", "Kit_Harness", "Kit_Hook"]:
			part.set_instance_shader_parameter("girth_m", girth_m)
	var body: MeshInstance3D = sailor.find_child("Body", true, false) as MeshInstance3D
	var outfit_numbers: Dictionary = (bone_list["outfits"] as Dictionary)[outfit]
	body.set_instance_shader_parameter("sleeve_to", float(outfit_numbers["sleeve_to"]))
	body.set_instance_shader_parameter("leg_to", float(outfit_numbers["leg_to"]))
	body.set_instance_shader_parameter("skin_colour", _named_colour(variety, "skin_tones", str(look[7])))
	body.set_instance_shader_parameter("accent_colour", look[5] as Color)
	body.set_instance_shader_parameter("panel_colour", _named_colour(variety, "panel_colours", str(look[6])))
	var lycra: MeshInstance3D = sailor.find_child("Kit_Lycra", true, false) as MeshInstance3D
	lycra.set_instance_shader_parameter("lycra_colour", look[2] as Color)
	lycra.set_instance_shader_parameter("race_number", int(look[1]))
	var by_part: Dictionary = {"Kit_Helmet": ["helmet_colour", "helmet_colours", look[3]],
		"Kit_Glasses": ["lens_colour", "lens_colours", look[4]], "Kit_Shoe_L": ["shoe_colour", "shoe_colours", look[9]],
		"Kit_Shoe_R": ["shoe_colour", "shoe_colours", look[9]], "Kit_Harness": ["harness_colour", "harness_colours", look[10]]}
	for part_name: String in by_part:
		var entry: Array = by_part[part_name]
		var part: MeshInstance3D = sailor.find_child(part_name, true, false) as MeshInstance3D
		part.set_instance_shader_parameter(str(entry[0]), _named_colour(variety, str(entry[1]), str(entry[2])))


static func _named_colour(variety: Dictionary, table: String, name: String) -> Color:
	var values: Array = (variety[table] as Dictionary)[name]
	return Color(float(values[0]), float(values[1]), float(values[2]))


## The triangles drawn (--lod=1, B3.1): one sailor in the cold outfit (every part but none hidden
## that the cold outfit wears), seen from the front-right a little from above through a perspective
## camera at each distance, with the automatic levels of detail on (the viewport's default threshold)
## and off (threshold 0: always the full meshes). Prints the table and saves sailor_lod.txt.
func _measure_lod(out_dir: String) -> void:
	_dress("cold")
	_body.set_surface_override_material(0, null)
	var camera: Camera3D = Camera3D.new()
	camera.fov = LOD_FOV_DEG
	camera.near = 0.05
	camera.far = 400.0
	add_child(camera)
	camera.make_current()
	var lines: PackedStringArray = PackedStringArray(["distance_m,triangles_lod_on,triangles_lod_off,share,height_px"])
	var aim: Vector3 = Vector3(0.0, 1.0, 0.0)
	var from_dir: Vector3 = Vector3(0.5, 0.25, -1.0).normalized()
	var viewport_height: float = float(get_viewport().get_visible_rect().size.y)
	# A check sheet: the sailor at each distance, levels of detail on (top row) and off (bottom row),
	# cut round him and enlarged to LOD_TILE pixels high.
	var sheet: Image = Image.create(LOD_TILE * LOD_DISTANCES_M.size(), LOD_TILE * 2, false, Image.FORMAT_RGBA8)
	for distance_m: float in LOD_DISTANCES_M:
		camera.global_transform = Transform3D(Basis.looking_at(-from_dir, Vector3.UP), aim + from_dir * distance_m)
		var counts: Array[int] = []
		for threshold: float in [1.0, 0.0]:
			get_viewport().mesh_lod_threshold = threshold
			for frame: int in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			counts.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			var picture: Image = get_viewport().get_texture().get_image()
			picture.convert(Image.FORMAT_RGBA8)
			# The camera aims at the sailor's middle, so he stands in the middle of the picture.
			var side_px: int = maxi(8, int(picture.get_height() * 2.1 / (2.0 * distance_m * tan(deg_to_rad(0.5 * LOD_FOV_DEG)))))
			var centre: Vector2i = picture.get_size() / 2
			var crop: Image = picture.get_region(Rect2i(centre.x - side_px / 2, centre.y - side_px / 2, side_px, side_px))
			crop.resize(LOD_TILE, LOD_TILE, Image.INTERPOLATE_NEAREST)
			var row: int = 0 if threshold > 0.0 else 1
			sheet.blit_rect(crop, Rect2i(0, 0, LOD_TILE, LOD_TILE), Vector2i(LOD_DISTANCES_M.find(distance_m) * LOD_TILE, row * LOD_TILE))
		var height_px: float = viewport_height * 1.75 / (2.0 * distance_m * tan(deg_to_rad(0.5 * LOD_FOV_DEG)))
		lines.append("%.0f,%d,%d,%.3f,%.0f" % [distance_m, counts[0], counts[1], float(counts[0]) / maxf(float(counts[1]), 1.0), height_px])
	get_viewport().mesh_lod_threshold = 1.0
	sheet.save_png(out_dir.path_join("sailor_lod.png"))
	var file: FileAccess = FileAccess.open(out_dir.path_join("sailor_lod.txt"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	for line: String in lines:
		print("lod: ", line)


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


## The close-ups in two rows of four: hand outside, hand front, foot outside, foot above; head
## front, head left, the harness from the front, the harness from the left.
func _capture_close_ups() -> Image:
	var hand: Vector3 = _joint("wrist_left").lerp(_bone_head("middle_01_l"), 1.4)
	var foot: Vector3 = _joint("ankle_left").lerp(_joint("toes_left"), 0.45) + Vector3.UP * 0.03
	var head: Vector3 = _joint("head")
	var harness: Vector3 = _joint("pelvis") + Vector3(0.0, 0.06, 0.0)
	var shots: Array[Array] = [
		[Vector3.RIGHT, Vector3.UP, hand, HAND_VIEW_HEIGHT_M],
		[Vector3.BACK, Vector3.UP, hand, HAND_VIEW_HEIGHT_M],
		[Vector3.RIGHT, Vector3.UP, foot, FOOT_VIEW_HEIGHT_M],
		[FOOT_FROM_ABOVE, Vector3.UP, foot, FOOT_VIEW_HEIGHT_M],
		[Vector3.BACK, Vector3.UP, head, HEAD_VIEW_HEIGHT_M],
		[Vector3.RIGHT, Vector3.UP, head, HEAD_VIEW_HEIGHT_M],
		[Vector3.BACK, Vector3.UP, harness, HARNESS_VIEW_HEIGHT_M],
		[Vector3.RIGHT, Vector3.UP, harness, HARNESS_VIEW_HEIGHT_M],
	]
	var sheet: Image = Image.create(CLOSE_TILE * 4, CLOSE_TILE * 2, false, Image.FORMAT_RGBA8)
	var square: Rect2i = Rect2i((PICTURE_SIZE.x - PICTURE_SIZE.y) / 2, 0, PICTURE_SIZE.y, PICTURE_SIZE.y)
	for index: int in shots.size():
		var shot: Array = shots[index]
		var picture: Image = await _picture(shot[0] as Vector3, shot[1] as Vector3, shot[2] as Vector3, shot[3] as float)
		var tile: Image = picture.get_region(square)
		tile.resize(CLOSE_TILE, CLOSE_TILE, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), Vector2i((index % 4) * CLOSE_TILE, (index / 4) * CLOSE_TILE))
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
	if _read_user_args().has("kit_close"):
		close_ups = KIT_CLOSE_UPS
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


## The hands' sheet (--hands=1, task B2.2), per look: the arms as on the boom with both hands in the
## bone list's grip, a bar of the boom's grip at each hand's tube place (hand_poses.<side>.tube_centre,
## tube_axis); the left hand from outside, above, below, in front and inside, the right hand from
## outside; then the open hands from outside and above. Saved as sailor_hands_<look>.png.
func _capture_hands(options: Dictionary[String, String], out_dir: String) -> void:
	var poser: SailorModelPoses = SailorModelPoses.new(_body.get_parent() as Skeleton3D)
	var hand_poses: Dictionary = _bone_list["hand_poses"]
	for look: String in options.get("looks", "clay").split(","):
		_dress(look)
		var sheet: Image = Image.create(POSE_TILE.x * 4, POSE_TILE.y * 2, false, Image.FORMAT_RGBA8)
		var tile_index: int = 0
		for hand_pose: String in ["grip", "open"]:
			poser.set_pose("boom_straight")
			for side: String in ["left", "right"]:
				poser.set_local_rotations((hand_poses[side] as Dictionary)[hand_pose])
			poser.apply()
			var bars: Array[Node3D] = []
			if hand_pose == "grip":
				bars = _add_grip_bars(poser, hand_poses)
			var globals: Array[Transform3D] = poser.posed_globals()
			var left_hand: Transform3D = globals[poser.bone("hand_l")]
			var right_hand: Transform3D = globals[poser.bone("hand_r")]
			var left_middle: Vector3 = left_hand * _vector((hand_poses["left"] as Dictionary)["tube_centre"])
			var right_middle: Vector3 = right_hand * _vector((hand_poses["right"] as Dictionary)["tube_centre"])
			var shots: Array[Array] = [[Vector3.RIGHT, left_middle], [Vector3.DOWN, left_middle], [Vector3.UP, left_middle],
				[Vector3.BACK, left_middle], [Vector3.LEFT, left_middle], [Vector3.LEFT, right_middle]]
			if hand_pose == "open":
				shots = [[Vector3.RIGHT, left_middle], [Vector3.DOWN, left_middle]]
			for shot: Array in shots:
				var direction: Vector3 = shot[0] as Vector3
				var up: Vector3 = Vector3.UP if absf(direction.y) < 0.9 else Vector3.FORWARD
				var picture: Image = await _picture(direction, up, shot[1] as Vector3, HAND_VIEW_HEIGHT_M * 0.8, 0.12)
				_blit_tile(sheet, picture, tile_index)
				tile_index += 1
			for bar: Node3D in bars:
				bar.queue_free()
		sheet.save_png(out_dir.path_join("sailor_hands_%s.png" % look))
	poser.set_pose("rest")


## A bar of the boom's grip (its radius from the bone list) through each gripping hand's tube place.
func _add_grip_bars(poser: SailorModelPoses, hand_poses: Dictionary) -> Array[Node3D]:
	var bars: Array[Node3D] = []
	var globals: Array[Transform3D] = poser.posed_globals()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.17, 0.19)
	material.roughness = 0.5
	for side: String in ["left", "right"]:
		var hand: Transform3D = globals[poser.bone("hand_l" if side == "left" else "hand_r")]
		var entry: Dictionary = hand_poses[side]
		var cylinder: CylinderMesh = CylinderMesh.new()
		cylinder.top_radius = float(hand_poses["tube_radius_m"])
		cylinder.bottom_radius = cylinder.top_radius
		cylinder.height = 0.24
		var bar: MeshInstance3D = MeshInstance3D.new()
		bar.mesh = cylinder
		bar.material_override = material
		var axis: Vector3 = (hand.basis * _vector(entry["tube_axis"])).normalized()
		var across: Vector3 = axis.cross(Vector3.UP).normalized()
		bar.transform = Transform3D(Basis(across, axis, across.cross(axis)), hand * _vector(entry["tube_centre"]))
		add_child(bar)
		bars.append(bar)
	return bars


## The feet's sheet (--feet=1, task B2.2), per look: standing, the toes flat, pressed and lifted (the
## bone list's foot_poses) on a flat deck under a band the size of a footstrap over the forefoot; the
## left foot from outside and from in front and above for each. Saved as sailor_feet_<look>.png.
func _capture_feet(options: Dictionary[String, String], out_dir: String) -> void:
	var poser: SailorModelPoses = SailorModelPoses.new(_body.get_parent() as Skeleton3D)
	var foot_poses: Dictionary = _bone_list["foot_poses"]
	var deck: MeshInstance3D = _box(Vector3(0.9, 0.03, 0.7), Vector3(0.0, -0.015, -0.05), Color(0.85, 0.85, 0.8))
	for look: String in options.get("looks", "clay").split(","):
		_dress(look)
		var sheet: Image = Image.create(POSE_TILE.x * 4, POSE_TILE.y * 2, false, Image.FORMAT_RGBA8)
		var tile_index: int = 0
		for toe_pose: String in ["flat", "pressed", "lifted", "flat"]:
			poser.set_pose("rest")
			for side: String in ["left", "right"]:
				poser.set_local_rotations(((foot_poses[side] as Dictionary)[toe_pose]) as Dictionary)
			poser.apply()
			var straps: Array[Node3D] = [_strap_over(poser, "l"), _strap_over(poser, "r")]
			var foot: Vector3 = poser.posed_head("foot_l").lerp(poser.posed_head("ball_l"), 0.6)
			var views: Array[Vector3] = [Vector3.RIGHT, Vector3(0.3, -0.6, 0.7)]
			if tile_index == 6:
				views = [Vector3(0.0, -0.45, 1.0), Vector3(-0.7, -0.3, 0.6)]
			for direction: Vector3 in views:
				var up: Vector3 = Vector3.UP if absf(direction.normalized().y) < 0.9 else Vector3.FORWARD
				var picture: Image = await _picture(direction.normalized(), up, foot, FOOT_VIEW_HEIGHT_M, 0.3)
				_blit_tile(sheet, picture, tile_index)
				tile_index += 1
			for strap: Node3D in straps:
				strap.queue_free()
		sheet.save_png(out_dir.path_join("sailor_feet_%s.png" % look))
	deck.queue_free()
	poser.set_pose("rest")


## A band the size of a footstrap (4.5 cm wide, 1.2 cm thick; research/feet_straps.md: the slalom foot
## shows only its toes past the strap; the sizes an estimate) across one foot, just behind the toes'
## base, on top of the foot. The band is flat and the instep rises under it toward the ankle.
func _strap_over(poser: SailorModelPoses, side: String) -> MeshInstance3D:
	var ball: Vector3 = poser.posed_head("ball_" + side)
	# Centred 1.2 cm behind the ball of the foot (the toes' base): the toes show past it.
	var middle_z: float = ball.z + 0.012
	var top_y: float = 0.0
	for point: Vector3 in poser.skinned_vertices(_body):
		# The foot's height under the band's centre line: a padded strap presses in at its back edge.
		if absf(point.z - middle_z) < 0.006 and absf(point.x - ball.x) < 0.065 and point.y < 0.15:
			top_y = maxf(top_y, point.y)
	return _box(Vector3(0.13, 0.012, 0.045), Vector3(ball.x, top_y + 0.008, middle_z), Color(0.1, 0.12, 0.2))


func _box(size: Vector3, centre: Vector3, colour: Color) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 0.8
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.material_override = material
	node.position = centre
	add_child(node)
	return node


## Puts a picture's middle strip into the sheet's tile `index` (four tiles a row).
func _blit_tile(sheet: Image, picture: Image, index: int) -> void:
	var width: int = PICTURE_SIZE.y * POSE_TILE.x / POSE_TILE.y
	var tile: Image = picture.get_region(Rect2i((PICTURE_SIZE.x - width) / 2, 0, width, PICTURE_SIZE.y))
	tile.resize(POSE_TILE.x, POSE_TILE.y, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(tile, Rect2i(Vector2i.ZERO, POSE_TILE), Vector2i((index % 4) * POSE_TILE.x, (index / 4) * POSE_TILE.y))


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
