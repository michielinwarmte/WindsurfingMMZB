extends Node3D
## A development view of the sail's look (graphics overhaul, track S): the same angles as the
## real frames the sail is judged against (research/sail_from_videos.md), with the sun where it
## was. The test autopilot sails a beam reach, then the windsurfer is frozen and a picture is saved
## per shot. It also prints the frame rate and the GPU time per frame.
##
## Run it through tools/screenshot.sh:
##   tools/screenshot.sh res://dev/sail_look_view.tscn .screenshots/sail/x/look.png 3000 \
##       --resolution=1280x960 --shots=behind_lee,luff_close [--gear_sail=<id>] [--tack=port]
## Options: --shots=<names of SHOTS> (default all), --gear_sail=<id> (a brand sail from the gear
## table; default the game's own sail), --tack=starboard|port, --wind_kt=<kt, 18>, --settle=<s, 6>,
## --figure=0 (no sailor), --prefix=<file name start, "look">. The pictures land next to the
## screenshot file as <prefix>_<shot>.png.
##
## A shot is given in the board's axes turned so that +x is always the leeward side (the sail's
## belly side), y up, z aft: the eye, the point looked at (m) and the field of view (degrees),
## and where the sun is, as its height over the horizon and its bearing from the bow toward the
## leeward side (degrees). So a shot shows the same side of the sail on both tacks.

const WINDSURFER_SCENE: PackedScene = preload("res://windsurfer/windsurfer.tscn")
const OCEAN_SCRIPT: Script = preload("res://world/ocean.gd")

## Each shot: [eye, target, field of view, sun height deg, sun bearing deg from the bow to leeward].
const SHOTS: Dictionary[String, Array] = {
	# Video 14 at 53 s (v14_t53.0_sail_behind_crop.png): an FPV drone behind the board, above it and
	# a little to leeward, the whole sail from behind with the sailor at its foot; hazy sun, high.
	"behind_lee": [Vector3(3.9, 3.3, 2.1), Vector3(0.9, 2.7, 0.5), 66.0, 55.0, 30.0],
	# The windward side with the sun behind the sail (video 07 at 7 s, v07_t7.0_full.png): low and
	# ahead of the board on the windward side, the sailor in front of the sail, the sun shining
	# through the cloth toward the camera.
	"windward_backlit": [Vector3(-4.6, 1.1, -1.6), Vector3(0.3, 2.3, 0.6), 58.0, 32.0, 120.0],
	# Close on the luff from ahead (video 07 at 16.5 s, v07_t16.5_sail_crop.png): the sleeve, the
	# luff panel and the first film panels a metre or two above the boom, sun behind the sail.
	"luff_close": [Vector3(0.45, 2.0, -1.9), Vector3(0.25, 3.3, 0.4), 50.0, 32.0, 150.0],
	# The same side as behind_lee but with the sun in front of the sail (lit from the camera's side).
	"behind_lee_frontlit": [Vector3(6.2, 4.4, 4.6), Vector3(0.8, 2.6, 0.9), 50.0, 40.0, 100.0],
	# Square on the leeward face from a little aft: the panels, the battens and the sailor through it.
	"lee_square": [Vector3(5.5, 2.6, 1.0), Vector3(0.3, 2.4, 0.3), 50.0, 50.0, 30.0],
}

var _windsurfer: WindsurferNode
var _camera: Camera3D
var _ocean: Node3D
var _sun: DirectionalLight3D


func _ready() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_add_world()
	var tack: String = options.get("tack", "starboard")
	_windsurfer = WINDSURFER_SCENE.instantiate() as WindsurferNode
	# The wind blows from the West: sailing South puts it on the right (starboard tack), North on
	# the left (port tack); the autopilot holds a beam reach (as rig_view.gd).
	_windsurfer.start_heading_deg = 0.0 if tack == "port" else 180.0
	_windsurfer.use_autopilot = true
	if options.has("gear_sail"):
		_windsurfer.gear = GearChoice.from_ids("", options["gear_sail"], "")
		print(_windsurfer.gear.names_line())
	var wind: WindConfig = (load("res://config/wind_default.tres") as WindConfig).duplicate()
	wind.speed_kt = options.get("wind_kt", "18").to_float()
	_windsurfer.wind_config = wind
	add_child(_windsurfer)
	_ocean.call("setup", _windsurfer.sim, _camera)
	if options.get("figure", "1") == "0":
		_windsurfer.get_node("SailorFigure").visible = false
	var shots: PackedStringArray = PackedStringArray(SHOTS.keys())
	if options.has("shots"):
		shots = options["shots"].split(",")
	var screenshot: String = options.get("screenshot", "")
	var out_dir: String = screenshot.get_base_dir() if screenshot != "" else "user://"
	_capture(options.get("settle", "6").to_float(), shots, out_dir, options.get("prefix", "look"))


func _capture(settle_s: float, shots: PackedStringArray, out_dir: String, prefix: String) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_place(SHOTS["behind_lee"])
	await get_tree().create_timer(settle_s, true, true).timeout
	_windsurfer.process_mode = Node.PROCESS_MODE_DISABLED
	var t: Telemetry = _windsurfer.telemetry()
	print("sail_look_view: %.1f kt, sail side %d, boom %.0f deg, alpha %.1f deg, AWA %.1f deg, apparent %.1f kt" % [
		t.speed_kt, t.sail_side, t.sail_angle_deg, t.alpha_deg, t.awa_deg, t.aws_kt])
	for shot: String in shots:
		if not SHOTS.has(shot):
			push_warning("sail_look_view: no shot called '%s'." % shot)
			continue
		_place(SHOTS[shot])
		# A few frames for the shadows and the measured time to settle on this view.
		for i: int in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_print_performance(shot)
		var path: String = out_dir.path_join("%s_%s.png" % [prefix, shot])
		get_viewport().get_texture().get_image().save_png(path)
		print("sail_look_view: saved ", path)
	print("sail_look_view: done")


## +1 when the leeward side is the board's +x (starboard), -1 when it is -x: the wind from
## starboard puts the sail's belly to port.
func _lee_sign() -> float:
	return -1.0 if _windsurfer.telemetry().twa_deg >= 0.0 else 1.0


## A point of a shot (x to leeward) in the board's axes.
func _to_board(point: Vector3) -> Vector3:
	return Vector3(point.x * _lee_sign(), point.y, point.z)


## Puts the camera and the sun where a shot has them.
func _place(shot: Array) -> void:
	var board: Transform3D = _windsurfer.global_transform
	var eye: Vector3 = board * _to_board(shot[0] as Vector3)
	var target: Vector3 = board * _to_board(shot[1] as Vector3)
	_camera.fov = shot[2] as float
	_camera.global_transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
	_camera.reset_physics_interpolation()
	var height: float = deg_to_rad(shot[3] as float)
	var bearing: float = deg_to_rad(shot[4] as float)
	# Toward the sun, in the shot's axes: the bow is -z, leeward +x.
	var to_sun: Vector3 = Vector3(sin(bearing) * cos(height), sin(height), -cos(bearing) * cos(height))
	var to_sun_world: Vector3 = (board.basis * _to_board(to_sun)).normalized()
	_sun.global_transform = Transform3D(Basis.looking_at(-to_sun_world, Vector3.UP if absf(to_sun_world.y) < 0.99 else Vector3.FORWARD), Vector3.ZERO)


func _print_performance(shot: String) -> void:
	var viewport: RID = get_viewport().get_viewport_rid()
	print("sail_look_view: %s: %.0f fps, GPU %.2f ms and CPU %.2f ms per frame, %d draw calls, %d primitives" % [
		shot, Engine.get_frames_per_second(),
		RenderingServer.viewport_get_measured_render_time_gpu(viewport),
		RenderingServer.viewport_get_measured_render_time_cpu(viewport),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## The sky, the sun (with shadows), the camera and the water, as rig_view.gd has them.
func _add_world() -> void:
	var sky_material: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.47, 0.82)
	sky_material.sky_horizon_color = Color(0.68, 0.8, 0.9)
	sky_material.ground_bottom_color = Color(0.06, 0.2, 0.33)
	sky_material.ground_horizon_color = Color(0.68, 0.8, 0.9)
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	add_child(_sun)

	_camera = Camera3D.new()
	add_child(_camera)
	_camera.make_current()

	_ocean = Node3D.new()
	_ocean.name = "Ocean"
	_ocean.set_script(OCEAN_SCRIPT)
	add_child(_ocean)


## Turns arguments like --tack=port into {"tack": "port"}.
func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
