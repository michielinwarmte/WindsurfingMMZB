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
## The two wetsuits as the suit's shader numbers (sleeve_to, leg_to: how far along the arm and the
## leg the neoprene reaches). Short: sleeves to about 6 cm above the elbow, legs to about 8 cm above
## the knee (research/wetsuit_look.md, an estimate). Full: to just above the wrist and the ankle
## bones (about 1.5 and 2 cm above the joints).
const LOOKS: Dictionary[String, Dictionary] = {
	"warm": {"sleeve_to": 0.457, "leg_to": 0.406},
	"cold": {"sleeve_to": 0.974, "leg_to": 0.977},
}

var _camera: Camera3D
var _body: MeshInstance3D
var _joints: Dictionary = {}


func _ready() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_add_world()
	var sailor: Node3D = MODEL.instantiate() as Node3D
	add_child(sailor)
	_body = sailor.find_child("Body", true, false) as MeshInstance3D
	_joints = (JSON.parse_string(FileAccess.get_file_as_string(BONES_PATH)) as Dictionary)["joints"]
	var screenshot: String = options.get("screenshot", "")
	var out_dir: String = screenshot.get_base_dir() if screenshot != "" else "user://"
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
	if look == "clay" or not LOOKS.has(look) or not ResourceLoader.exists(SUIT_SHADER_PATH):
		var clay: StandardMaterial3D = StandardMaterial3D.new()
		clay.albedo_color = Color(0.72, 0.72, 0.74)
		clay.roughness = 0.7
		_body.set_surface_override_material(0, clay)
		return
	var suit: ShaderMaterial = ShaderMaterial.new()
	suit.shader = load(SUIT_SHADER_PATH) as Shader
	_body.set_surface_override_material(0, suit)
	var numbers: Dictionary = LOOKS[look]
	for parameter: String in numbers:
		_body.set_instance_shader_parameter(parameter, numbers[parameter])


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


## Points the straight-on camera along `direction` at `middle`, `height` metres of the scene in the
## picture's height, and returns the picture.
func _picture(direction: Vector3, up: Vector3, middle: Vector3, height: float) -> Image:
	_camera.size = height
	_camera.global_transform = Transform3D(Basis.looking_at(direction, up), middle - direction * 20.0)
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
