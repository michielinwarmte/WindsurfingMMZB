extends Node3D
## Development view of the sailor figure: sails the simulation (fast, without drawing),
## stops at chosen moments and saves a contact sheet of the figure from six cameras at each
## one, so the pose can be checked against a real windsurfer. Nothing here is part of the
## game.
##
## Run it with (from the repo root; a window opens for a few seconds):
##   tools/godot.sh --path Game --resolution 1280x720 --audio-driver Dummy res://dev/figure_view.tscn -- <options>
## Options:
##   --wind=18          wind speed (kt at 10 m), from the West
##   --twa=90           wind angle the autopilot holds (degrees)
##   --tack=starboard   or port
##   --times=8          moments to capture (seconds of simulation time), comma-separated
##   --manoeuvre=tack   or gybe: the player's controller sails instead of the autopilot and
##                      starts the manoeuvre at --start (default 25 s); --times are then
##                      seconds after the start
##   --fall=1           a catapult at --start; --times are seconds after it
##   --views=close,stern  only these views (default all six); also close-ups for the detailed sailor:
##                      hands, hands_above, front_hand, feet, front_foot, shoulders
##   --body=capsules    draw the capsule figure instead of the detailed sailor
##   --zoom=2.5         bring the cameras this many times closer (to look at the torso)
##   --sequence=bow     instead of six views per moment, one view (bow, stern, windward,
##                      leeward, close, top, or high: above the starboard quarter, which
##                      does not change sides in a manoeuvre) at each of up to six moments
##   --out=<prefix>     where to save: <prefix>_<moment>.png, or <prefix>_<view>.png for a
##                      sequence (default ../.screenshots/figure)
##   --screenshot=<file> also save the first sheet there (lets tools/screenshot.sh run it)
##   --force=lee_fall_share:0.95,launch_coupling:1   after every physics step, before the figure
##                      is posed, set these fields of the simulation (the physics' own values are
##                      overwritten for the picture only: a near fall or a jump made to happen, to
##                      see what the figure draws from it; it proves the mapping, not that the game
##                      gets there). From --force_from to --force_until seconds after --start
##                      (defaults 1 and 2); --times are then seconds after the start
##   --label=<text>     a line of text on every view (what the picture shows)
##   --controller=player  the player's own controller sails hands-off instead of the autopilot (no key
##                      pressed it holds its start heading), at main.gd's starting push 0.75: what the player
##                      sees in res://main.tscn without --autopilot=1 (graphics overhaul round 2, rule 3).
##                      A key typed while the window is open reaches it: take such a run again
##   --controller=fleet  a board built and steered as the race's AI boards are (RaceRunner: own config copies, a
##                      PlayerController with AiHands holding --twa by LearnedSkipper.steer_toward_twa, push 0.75),
##                      as tools/graphics/stance_probe.gd's --controller=fleet (stance package P1)
##   --sail.<field>=<n> physics numbers from the command line as main.tscn takes them (PhysicsOverrides: --sim.,
##                      --sail., --fin., --sailor.), e.g. track P's raked rig --sail.strip_sail=1 --sail.max_rake_deg=40
##   --seat=search --ceiling=1  round 2's trial seat worked out from the boom and the hard ceiling (off in the
##                      game: FigureSkeleton.seat_from_search, ceiling_hold)
##   --single=1         save every view of every moment as its own picture at the window's full size
##                      (<prefix>_<view>_<moment>.png), with no text on it: for the sheets that put a
##                      real frame beside the game's (tools/figure/real_vs_game.sh). Views made for
##                      those (wave 3 of track F, 19 December 2026): side (from windward at the
##                      water, as video 08 at 3.0 s), ahead (from ahead, a little to leeward, about
##                      head high, as video 07 at 3.0 s), feet_side, feet_ahead (the feet close, as
##                      the feet sheets of the research), feet_top and feet_below (under the rail)

const DT: float = 1.0 / 60.0
## main.gd's starting push for the player (DEFAULT_PUSH_LEVEL), for --controller=player (the manoeuvres keep
## round 1's way, the push unset, so their pictures stay comparable).
const PLAYER_PUSH_LEVEL: float = 0.75
const VIEW_WIDTH: int = 640
const VIEW_HEIGHT: int = 360
## The cameras: name, where the camera is (board axes, metres, "windward" x is flipped to
## the sailor's side), and how far up the camera looks at the sailor's chest.
const VIEWS: Array[String] = ["bow", "stern", "windward", "leeward", "close", "top"]
## --controller=fleet: the AI skipper's hands, the tack and the wind angle they hold.
var _fleet_hands: AiHands = null
var _fleet_tack: float = 1.0
var _fleet_twa: float = 90.0

@onready var _camera: Camera3D = $Camera
@onready var _label: Label = $Overlay/Label
@onready var _ocean: OceanNode = $Ocean

var _windsurfer: WindsurferNode
var _options: Dictionary[String, String] = {}
var _fall_done: bool = false


func _ready() -> void:
	_options = _read_user_args()
	FigureSkeleton.seat_from_search = _options.get("seat", "round1") == "search"
	FigureSkeleton.seat_anchored = _options.get("seat", "round1") == "anchored"
	FigureSkeleton.ceiling_hold = _options.get("ceiling", "0") == "1"
	# The figure is posed by hand below; the engine's smoothing between ticks would blur it.
	get_tree().physics_interpolation = false
	var twa: float = _options.get("twa", "90").to_float()
	var port: bool = _options.get("tack", "starboard") == "port"
	_windsurfer = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	# The wind comes from the West (270): starboard tack has it over the right side.
	_windsurfer.start_heading_deg = 270.0 + twa if port else 270.0 - twa
	_windsurfer.autopilot_twa_deg = twa
	var controller_name: String = _options.get("controller", "autopilot")
	_windsurfer.use_autopilot = not _options.has("manoeuvre") and controller_name == "autopilot"
	if controller_name == "fleet":
		# A board built as RaceRunner builds an AI board (race_runner.gd): its own config copies, AiHands on its controller.
		_windsurfer.own_config_copies = true
		_windsurfer.stepped_by_runner = true
	_windsurfer.detailed_sailor = _options.get("body", "detailed") != "capsules"
	add_child(_windsurfer)
	_windsurfer.set_physics_process(false)
	if controller_name == "fleet":
		_fleet_hands = AiHands.new()
		_fleet_hands.push = PLAYER_PUSH_LEVEL
		_windsurfer.hands = _fleet_hands
		_windsurfer.controller.hands = _fleet_hands
		_fleet_tack = -1.0 if port else 1.0
		_fleet_twa = twa
	var sim: WindsurferSim = _windsurfer.sim
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = _options.get("wind", "18").to_float()
	sim.wind = WindField.new(sim.wind_config)
	_windsurfer.reset()
	# Physics numbers from the command line (--sail.<field>=<n> and the other PhysicsOverrides groups), as main.gd
	# hands them to the player's board: for the picture of a candidate change; the game's defaults do not change.
	_windsurfer.physics_overrides = PhysicsOverrides.pick(_options)
	for line: String in PhysicsOverrides.apply(sim, _windsurfer.physics_overrides):
		print("override: ", line)
	if _options.get("controller", "autopilot") == "player":
		_windsurfer.controller.push_level = PLAYER_PUSH_LEVEL
	_ocean.setup(sim, _camera)
	_run()


func _run() -> void:
	var start_s: float = _options.get("start", "25").to_float()
	var relative: bool = _options.has("manoeuvre") or _options.has("fall") or _options.has("force")
	var times: PackedFloat64Array = PackedFloat64Array()
	for part: String in _options.get("times", "8").split(","):
		times.append(part.to_float() + (start_s if relative else 0.0))
	times.sort()
	var out_prefix: String = _options.get("out", ProjectSettings.globalize_path("res://").path_join("../.screenshots/figure"))
	DirAccess.make_dir_recursive_absolute(out_prefix.get_base_dir())
	if _options.has("sequence"):
		await _save_sequence(times, start_s, relative, out_prefix)
	else:
		await _save_moments(times, start_s, relative, out_prefix)
	get_tree().quit(0)


## One sheet of six views for each moment.
func _save_moments(times: PackedFloat64Array, start_s: float, relative: bool, out_prefix: String) -> void:
	var first: bool = true
	for moment_s: float in times:
		_sail_until(moment_s, start_s)
		var views: PackedStringArray = _options.get("views", ",".join(VIEWS)).split(",")
		if _options.get("single", "0") == "1":
			for view_name: String in views:
				var picture: Image = await _render_view(view_name, moment_s, true)
				var path: String = "%s_%s_%s.png" % [out_prefix, view_name, _moment_name(moment_s, start_s, relative)]
				_save(picture, path)
				_write_image_angles(path.get_basename() + "_angles.txt", view_name)
				first = false
			continue
		var sheet: Image = _new_sheet(views.size())
		for index: int in views.size():
			var view: Image = await _render_view(views[index], moment_s)
			_put_on_sheet(sheet, view, index)
		var path: String = "%s_%s.png" % [out_prefix, _moment_name(moment_s, start_s, relative)]
		_save(sheet, path, first)
		first = false


## One view at up to six moments, on one sheet.
func _save_sequence(times: PackedFloat64Array, start_s: float, relative: bool, out_prefix: String) -> void:
	var view_name: String = _options["sequence"]
	var sheet: Image = _new_sheet(mini(times.size(), 6))
	for index: int in mini(times.size(), 6):
		_sail_until(times[index], start_s)
		var view: Image = await _render_view(view_name, times[index])
		_put_on_sheet(sheet, view, index)
	_save(sheet, "%s_%s.png" % [out_prefix, view_name], true)


## The stance's angles in the picture (the image plane, as research/stance_from_videos.md measured the
## videos with a body tracker: .sim_output/stance_ref_angles.py in the lead's folder), from the
## skeleton's joints seen through this view's camera, written next to the picture and printed.
func _write_image_angles(path: String, view_name: String) -> void:
	var figure: FigureSkeleton = (_windsurfer.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var board: Transform3D = _windsurfer.global_transform
	var at: Callable = func(p: Vector3) -> Vector2: return _camera.unproject_position(board * p)
	var shoulders: Vector2 = 0.5 * (at.call(figure.shoulders[0]) + at.call(figure.shoulders[1]))
	var hips: Vector2 = 0.5 * (at.call(figure.hips[0]) + at.call(figure.hips[1]))
	var ankles: Vector2 = 0.5 * (at.call(figure.ankles[0]) + at.call(figure.ankles[1]))
	var wrists: Vector2 = 0.5 * (at.call(figure.wrists[0]) + at.call(figure.wrists[1]))
	var trunk: Vector2 = shoulders - hips
	var leg_px: float = 0.0
	for side: int in 2:
		leg_px += 0.5 * ((at.call(figure.hips[side]) as Vector2).distance_to(at.call(figure.knees[side])) + (at.call(figure.knees[side]) as Vector2).distance_to(at.call(figure.ankles[side])))
	var front: int = figure.front_side()
	var lines: PackedStringArray = PackedStringArray()
	lines.append("view %s (image plane, the research's measures)" % view_name)
	lines.append("trunk from vertical %.0f, body line ankles->shoulders to horizontal %.0f" % [
		rad_to_deg(atan2(absf(trunk.x), -trunk.y)), rad_to_deg(atan2(absf((shoulders - ankles).y), absf((shoulders - ankles).x)))])
	lines.append("hip height over ankles %.2f leg, hip to mid ankle across %.2f leg" % [(ankles.y - hips.y) / leg_px, absf(hips.x - ankles.x) / leg_px])
	for side: int in [front, 1 - front]:
		var name_of: String = "front" if side == front else "back"
		lines.append("%s: hip %.0f knee %.0f elbow %.0f" % [name_of,
			_angle_2d(at.call(figure.shoulders[side]), at.call(figure.hips[side]), at.call(figure.knees[side])),
			_angle_2d(at.call(figure.hips[side]), at.call(figure.knees[side]), at.call(figure.ankles[side])),
			_angle_2d(at.call(figure.shoulders[side]), at.call(figure.elbows[side]), at.call(figure.wrists[side]))])
	lines.append("hands mid above shoulder-mid by %.2f torso" % ((shoulders.y - wrists.y) / trunk.length()))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	print("  ", " | ".join(lines))


static func _angle_2d(a: Vector2, middle: Vector2, b: Vector2) -> float:
	return rad_to_deg(absf((a - middle).angle_to(b - middle))) if a != middle and b != middle else 0.0


func _save(sheet: Image, path: String, first: bool = false) -> void:
	sheet.save_png(path)
	print("Saved ", path)
	if first and _options.has("screenshot"):
		sheet.save_png(_options["screenshot"])


## Steps the simulation (and the figure, so its smoothing sees every tick) up to `until_s`.
func _sail_until(until_s: float, start_s: float) -> void:
	var sim: WindsurferSim = _windsurfer.sim
	var manoeuvre: String = _options.get("manoeuvre", "")
	while sim.time_s < until_s - 0.5 * DT:
		var now: float = sim.time_s
		if manoeuvre != "":
			_press_keys(manoeuvre, now, start_s)
		if _options.has("fall") and now >= start_s and not _fall_done:
			sim.force_fall("catapult")
			_fall_done = true
		# The game's own tick (WindsurferNode._physics_process), with the forced fields set between
		# the physics and the picture.
		if _fleet_hands != null:
			_fleet_hands.steer = LearnedSkipper.steer_toward_twa(sim.telemetry.twa_deg, _fleet_tack, _fleet_twa)
		_windsurfer.sail(DT)
		_windsurfer.step_physics(DT)
		_force_fields(sim, start_s)
		_windsurfer.after_step()


## --force: the fields set for the picture between --force_from and --force_until (seconds after
## --start).
func _force_fields(sim: WindsurferSim, start_s: float) -> void:
	if not _options.has("force"):
		return
	var from_s: float = start_s + _options.get("force_from", "1").to_float()
	var until_s: float = start_s + _options.get("force_until", "2").to_float()
	if sim.time_s < from_s or sim.time_s > until_s:
		return
	for pair: String in _options["force"].split(","):
		var parts: PackedStringArray = pair.split(":")
		if parts.size() == 2:
			sim.set(parts[0], parts[1].to_float())


## The keys a player would press for a manoeuvre, as tools/matrix.sh does: Space for a tack
## at the start; for a gybe a short bear-away first, then Space.
func _press_keys(manoeuvre: String, now: float, start_s: float) -> void:
	var space_s: float = start_s if manoeuvre == "tack" else start_s + 2.0
	if manoeuvre == "gybe":
		if now >= start_s and now < start_s + 0.6:
			Input.action_press("steer_left" if _options.get("tack", "starboard") != "port" else "steer_right")
		else:
			Input.action_release("steer_left")
			Input.action_release("steer_right")
	if now >= space_s and now < space_s + 0.1:
		Input.action_press("tack")
	else:
		Input.action_release("tack")


## A blank sheet for `count` views, two to a row.
func _new_sheet(count: int) -> Image:
	var rows: int = maxi((count + 1) / 2, 1)
	return Image.create(2 * VIEW_WIDTH, rows * VIEW_HEIGHT, false, Image.FORMAT_RGBA8)


func _put_on_sheet(sheet: Image, view: Image, index: int) -> void:
	sheet.blit_rect(view, Rect2i(0, 0, VIEW_WIDTH, VIEW_HEIGHT), Vector2i((index % 2) * VIEW_WIDTH, (index / 2) * VIEW_HEIGHT))


## Renders one view, with its name and the state of the simulation written on it (`full_size`: at the
## window's size, without the text).
func _render_view(view: String, moment_s: float, full_size: bool = false) -> Image:
	_place_camera(view)
	_label.text = "" if full_size else "%s   %s" % [view, _status_line(moment_s)]
	var sail: GeometryInstance3D = _windsurfer.find_child("Sail", true, false) as GeometryInstance3D
	if sail != null:
		sail.transparency = 0.85 if view == "leeward" else 0.0
	for frame: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	if not full_size:
		image.resize(VIEW_WIDTH, VIEW_HEIGHT, Image.INTERPOLATE_LANCZOS)
	return image


## Puts the camera for one view, in the board's axes, aimed at the sailor's middle.
func _place_camera(view: String) -> void:
	var board: Transform3D = _windsurfer.global_transform
	var figure: FigureSkeleton = (_windsurfer.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var windward: float = -signf(figure.facing_side) if figure.facing_side != 0.0 else 1.0
	var middle: Vector3 = figure.pelvis.lerp(figure.neck, 0.5)
	var offset: Vector3 = Vector3.ZERO
	# The close-ups of the detailed sailor (graphics overhaul F2.1) look at the hands on the boom, the
	# feet in the straps or the shoulders, from close by.
	var front: int = figure.front_side()
	match view:
		"hands":
			middle = figure.hands[0].lerp(figure.hands[1], 0.5)
			offset = Vector3(0.75 * windward, 0.35, -0.55)
		"hands_above":
			middle = figure.hands[0].lerp(figure.hands[1], 0.5)
			offset = Vector3(0.35 * windward, 0.8, 0.2)
		"front_hand":
			middle = figure.hands[front]
			offset = Vector3(0.25 * windward, 0.12, -0.32)
		"feet":
			middle = figure.feet_centre + Vector3.UP * 0.12
			offset = Vector3(1.0 * windward, 0.45, 0.25)
		"front_foot":
			middle = figure.foot_grounds[front] + Vector3.UP * 0.06
			offset = Vector3(0.45 * windward, 0.3, -0.2)
		"shoulders":
			middle = figure.neck
			offset = Vector3(0.9 * windward, 0.35, 0.7)
		# The views of the real frames (wave 3): video 08 at 3.0 s is filmed from windward at the
		# water's level, square to the board, the whole lower rig in the picture; video 07 at 3.0 s from
		# a drone ahead of the bow, a little to leeward and about head high; the feet sheets close by
		# the front foot, low.
		"side":
			# Video 08 comes toward the camera and passes it to windward: at 3.0 s it is about 50 degrees
			# off the bow on the windward side (the sheet of the whole clip, research sheet08.png).
			middle = Vector3(0.6 * windward, 0.85, 0.4)
			offset = Vector3(3.6 * windward, -0.4, -3.0)
		"ahead":
			middle = Vector3(0.45 * windward, 0.8, 0.2)
			offset = Vector3(-0.8 * windward, 0.4, -3.8)
		"feet_side":
			middle = figure.foot_grounds[front].lerp(figure.foot_grounds[1 - front], 0.35) + Vector3.UP * 0.1
			# From windward ahead of the beam, as video 08 sees the front foot in profile.
			offset = Vector3(0.95 * windward, 0.12, -0.8)
		"feet_ahead":
			middle = figure.foot_grounds[front] + Vector3.UP * 0.06
			offset = Vector3(-0.25 * windward, 0.22, -1.2)
		"feet_top":
			middle = figure.foot_grounds[front] + Vector3.UP * 0.05
			offset = Vector3(0.15 * windward, 0.75, 0.05)
		"feet_below":
			middle = figure.foot_grounds[front] + Vector3.UP * 0.03
			offset = Vector3(0.75 * windward, -0.14, -0.25)
	match view:
		"bow":
			offset = Vector3(0.6 * windward, 0.5, -4.2)
		"stern":
			offset = Vector3(0.6 * windward, 0.6, 4.2)
		"windward":
			offset = Vector3(4.2 * windward, 0.4, 0.3)
		"leeward":
			offset = Vector3(-4.2 * windward, 0.5, 0.3)
		"close":
			offset = Vector3(1.6 * windward, 0.5, -1.6)
		"top":
			offset = Vector3(0.3 * windward, 4.5, 0.6)
		"high":
			# Fixed to the starboard quarter, above: does not jump sides in a manoeuvre.
			offset = Vector3(2.6, 2.6, 2.6)
	offset /= maxf(_options.get("zoom", "1").to_float(), 0.1)
	# Level cameras: the board's heading, not its heel and pitch.
	var yaw: Basis = Basis(Vector3.UP, board.basis.get_euler().y)
	var target: Vector3 = board * middle
	if view == "side" or view == "ahead":
		# Aimed at a place by the board, not on the body: the body moving must not move the picture.
		target = board.origin + yaw * middle
	var eye: Vector3 = target + yaw * offset
	var up: Vector3 = yaw * Vector3.FORWARD if view == "top" else Vector3.UP
	_camera.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(target, up)


func _status_line(moment_s: float) -> String:
	var sim: WindsurferSim = _windsurfer.sim
	var t: Telemetry = sim.telemetry
	var figure: FigureSkeleton = (_windsurfer.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var line: String = "t %.1f s  wind %d kt  speed %.1f kt  TWA %.0f  lean %.2f  stance %.2f" % [
		moment_s, int(sim.wind_config.speed_kt), t.speed_ms / SimMath.KNOT_MS, t.twa_deg, sim.lean, sim.stance]
	line += "\nharness %.0f N %s  hips %.2f m off the centre of mass  %s %s" % [
		sim.harness_tension_n, "hooked in" if figure.hooked else "unhooked", figure.pelvis_offset_m,
		_windsurfer.controller.manoeuvre_name(), "FALLEN" if _windsurfer.is_fallen() else ""]
	# What the figure reads from the physics' body (FigureBodyCues).
	var cues: FigureBodyCues = figure.cues
	line += "\nknee give %+.3f m  arms %.2f (work %.2f)  toes %+.2f  brace %.2f/%.2f/%.2f  air %.2f" % [
		cues.knee_bend_m, figure.arm_extension, cues.arms_work, cues.toes_press, cues.brace_lee,
		cues.brace_windward, cues.brace_tip, cues.airborne]
	if _options.has("label"):
		line += "\n" + _options["label"]
	return line


func _moment_name(moment_s: float, start_s: float, relative: bool) -> String:
	var shown: float = moment_s - start_s if relative else moment_s
	return "t%05.1f" % shown


## Turns arguments like --wind=18 into {"wind": "18"}.
func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
