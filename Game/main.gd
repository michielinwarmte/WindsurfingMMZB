class_name SailingScene
extends Node3D
## The sailing scene on open water: the windsurfer, the cameras, the HUD, the pause menu,
## and the keys that are not about sailing (pause, reset, camera, panels). The wind, the
## sea and the start come from the player's settings (GameSettings, ui/game_settings.gd).
##
## It runs on its own (tools/screenshot.sh res://main.tscn, or F6 in the editor), or behind
## the start menu (ui/start_menu.tscn sets start_in_menu): then the autopilot sails, a slow
## orbit camera circles the board, the HUD is hidden and the keys belong to the menu until
## the menu calls start_playing().
##
## Command line options for screenshots and demos (after "--"): --camera=1..4,
## --autopilot=1 (the test autopilot sails a beam reach), --hud=0 (no panel),
## --fall=<seconds> (the sailor is catapulted at that time), --pause=<seconds> (the pause
## menu opens at that time), --page=settings/<tab>|controls|howto (and that page of it).
## --settings=<file.cfg> or --settings=defaults: see ui/game_settings.gd.
## --measure=<seconds>: the frame rate and where the frame's time goes, then quits (FrameBudget).
## --sim.<field>=<n>, --sail.<field>=<n>, --fin.<field>=<n>, --sailor.<field>=<n>: physics numbers for a preview or
## a test (dev/physics_overrides.gd), for example --sim.substeps=12.
## --body=<side>,<back> turns the body on the mouse on (package B) and holds it there by script,
## each from -1 to 1 (MouseBody.side and back; the mouse is then not captured); with it --burst=1
## holds the push's burst (the left mouse button of "Push on the mouse") by script, for screenshots.
## A race course on the water (RACING_PLAN.md, 9A): --course=<name> shows it (t1_loop on the open
## water, placed for the settings' wind; a map scene has its own, see _course_named()), starts the
## board 150 m behind its start line and puts it on the HUD and the mini-map; --lines=1 draws its
## start and finish lines on the water; --course_view=all puts a fixed camera above the whole
## course, --course_view=<mark> (1, 4S, start_boat, ...) one beside that mark (for screenshots);
## --race_type=slalom|course|hybrid|free races the course as that type (Course.RaceType).
## Watching a night's generations race (tools/gens.sh): --behind=<m> --wind=<kt> --blind=1
## --spectate=1 with the race (RaceSetup.read_options()); while spectating Tab and Shift+Tab pick
## the next or the previous board to watch and L follows the leader again (RaceRunner).
## Spectating a LAN race (Documentation/reports/multiplayer/spectate_6nov.md): the lobby's Spectate,
## the menu's Spectate (retire now) / Stay a spectator / Race again (spectate_or_race_again()), and a
## player who finished or joined while a race was on: the camera, the HUD and the sounds follow the
## board watched (_shown_board(): the host's RaceRunner or the guest's RaceMirror picks it).
##
## LAN multiplayer (Documentation/reports/multiplayer/PLAN.md): when the game is a network game
## (Lan.in_game) a NetBoards node shows the other PCs' boards and sends this one's; the host's
## RaceRunner races the other player's board too, the guest's race is a RaceMirror of the host's.
## The game never pauses then (Esc opens the menu, the water goes on), R only puts a fallen sailor
## back on the board (and the host's R restarts the race for everyone), and the wind and the waves
## are the host's for the whole game.
##
## The race director (Documentation/reports/multiplayer/RACE_DIRECTOR.md): in a race the host (or
## the player of a race alone) has a RaceDirector: races follow one another without reloading, and
## the course can change while everyone sails (apply_course(), on every PC). Its lines on the race
## card say when the next countdown begins.
##
## A map scene sails with this script too (maps/silvaplana/sail_silvaplana.gd extends it): the
## map brings its own sun and sky (so Sun is optional), its own wind and start (it overrides
## _build_wind_config() and _start_heading_deg()), and a depth grid for the shore (shore_grid).

const START_MENU_SCENE: String = "res://ui/start_menu.tscn"
## How fast the camera circles the board behind the start menu, radians per second.
const MENU_ORBIT_RATE: float = 0.08
const AGROUND_TEXT: String = "Aground off the shore. R: back to the start"
const OFF_THE_MAP_TEXT: String = "The end of the map. R: back to the start"

## Set by the start menu: the scene is the menu's moving backdrop until start_playing().
@export var start_in_menu: bool = false

## A map's depth grid, for the shore (MAP_SILVAPLANA_PLAN.md, MD6); null on the open water.
## Set by the map scene's script (sail_silvaplana.gd) before the first physics tick.
var shore_grid: TerrainGrid = null

@onready var _windsurfer: WindsurferNode = $Windsurfer
@onready var _camera_rig: CameraRig = $CameraRig
@onready var _hud: Hud = $HUD
## The open water's sun; null in a map scene, which brings the map's own light.
@onready var _sun: DirectionalLight3D = get_node_or_null("Sun")
@onready var _ocean: OceanNode = $Ocean
@onready var _pause_menu: PauseMenu = $PauseMenu

var _in_menu: bool = false
var _fall_at_s: float = -1.0
var _pause_at_s: float = -1.0
var _pause_page: String = ""
## The sea the water was built for (SettingsValues.sea_signature()); when the settings say
## otherwise the water is built again at the next restart.
var _sea_signature: String = ""
## The wind the boards sail in (_wind_signature_of()); in a race a new wind from the settings waits
## for R while this differs from it (ROADMAP RA24).
var _wind_signature: String = ""
## Where the board starts without a course (the scene's usual start spot, game X and Z): a course
## laid for the wind is placed from it, again when the wind turns (_lay_the_course_again()).
var _usual_start: Vector2 = Vector2.ZERO
## The control settings last applied, so closing the settings menu only changes what the
## player changed there (and not a mode they picked with Tab while sailing).
var _applied_mode: PlayerController.Mode = PlayerController.Mode.BEGINNER
var _applied_auto_sheet: bool = true
## The board ran into the shallows (or off the map) and waits for R (_check_shore()).
var _aground: bool = false
## The race course (--course=<name>), or null; and what shows it on the water.
var _course: Course = null
var _course_on_water: CourseOnWater = null
## The gust patches on the water (OpenGustMap, GR2), on the open water only: a map scene draws
## its own picture of its own wind (WindRippleMap).
var _open_gusts: OpenGustMap = null
## The race asked for (the start menu's RaceSetup, or --skippers= on the command line), or null;
## and the node that runs it (RaceRunner).
var _race_setup: RaceSetup = null
var _race_runner: RaceRunner = null
## The sounds; they follow the board the camera follows.
var _audio: GameAudio = null
## LAN multiplayer: the other PCs' boards (null when the game is not a network game); whether the
## menu is open (the game does not pause), and until when a message from the network stays.
var _net: NetBoards = null
## The race director (the host of a race, or the player of a race alone).
var _director: RaceDirector = null
## Gear chosen in the menu during a race, waiting for the race's end (R3).
var _gear_waiting: bool = false
## The race director's view (M; RACE_DIRECTOR.md R5), built the first time it opens.
var _director_view: RaceDirectorView = null
var _net_menu_open: bool = false
var _net_message_until_ms: int = -1
## Package B, the body on the mouse (MouseBody; Settings > Body): --body=<side>,<back> holds the
## body there by script (each -1 to 1; the LAN test and demos), NaN without the option. A screenshot
## run never captures the mouse.
var _body_hold: Vector2 = Vector2(NAN, NAN)
var _screenshot_run: bool = false
## The board being watched whose floating name is hidden (the HUD's title names it; above the board
## it would sit behind the race card at the top of the screen); null for none.
var _unlabelled: WindsurferNode = null
## Watching the AI race on this PC as their race director, with the keys for filming and testing
## (WatchMode); null when racing, and in a LAN game.
var _watch: WatchMode = null


func _enter_tree() -> void:
	# The windsurfer builds its simulation in its _ready(), which runs before this node's:
	# hand it the wind, the sea and the start heading now.
	var windsurfer: WindsurferNode = $Windsurfer
	var settings: SettingsValues = GameSettings.values
	# With a course the board starts behind its start line (RaceCourses.pre_start_spot()), placed
	# from the scene's usual start spot (a map scene sets it before this runs). The race comes
	# first: it may bring its own wind (--wind).
	_usual_start = Vector2(windsurfer.start_position.x, windsurfer.start_position.z)
	_course = _course_from_options(_usual_start)
	windsurfer.wind_config = _build_wind_config()
	_wind_signature = _wind_signature_of(windsurfer.wind_config)
	windsurfer.wave_set_config = settings.build_wave_set_config()
	# The board, sail and fin chosen on the gear page (an unknown id sails the default).
	windsurfer.gear = GearChoice.from_settings(settings)
	windsurfer.fin_stiffness = settings.fin_stiffness
	if _course != null:
		var spot: Vector2 = RaceCourses.pre_start_spot(_course)
		windsurfer.start_position = Vector3(spot.x, 0.0, spot.y)
	windsurfer.start_heading_deg = _start_heading_deg()
	_sea_signature = settings.sea_signature()


func _ready() -> void:
	# This node, the cameras, the HUD and the menus keep running while the game is paused;
	# the windsurfer (the physics) stops.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_screenshot_run = _user_option("screenshot") != ""
	_windsurfer.process_mode = Node.PROCESS_MODE_PAUSABLE
	# The Silvaplana map's sun (maps/silvaplana/silvaplana.tscn): mid-July, 15:00 summer time, in
	# the south-west (azimuth 225 degrees), 59 degrees up, so both scenes have the same light.
	# The lake scene has no sun of its own here (the map brings it), hence the null check.
	if _sun != null:
		_sun.rotation_degrees = Vector3(-59.0, -45.0, 0.0)
	_build_the_water()
	_add_open_gusts()
	# Which gear the player's board sails, on the F1 panel and in the terminal: the names chosen on
	# the gear page, then the numbers the simulation sails.
	_hud.gear_text = _windsurfer.gear.names_line() + "\n" + Hud.gear_line(_windsurfer.sim)
	print(_hud.gear_text)
	_show_course()
	_start_network()
	_start_race_runner()
	_apply_start_settings()
	_pause_menu.resume_requested.connect(_set_paused.bind(false))
	_pause_menu.restart_requested.connect(_on_restart_requested)
	_pause_menu.settings_closed.connect(apply_settings_live)
	_pause_menu.start_menu_requested.connect(_go_to_start_menu)
	_pause_menu.gear_closed.connect(_on_gear_closed)
	_pause_menu.spectate_requested.connect(_on_spectate_requested)
	if start_in_menu:
		_enter_menu_mode()
	_apply_command_line_options()
	# The sounds (audio/game_audio.gd): they follow the windsurfer's telemetry every frame.
	_audio = GameAudio.create(_windsurfer, _camera_rig, func() -> bool: return _in_menu)
	add_child(_audio)


func _exit_tree() -> void:
	# Leaving the sailing scene (the start menu, quitting): the mouse is free again.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## The body on the mouse (package B): while the mouse is captured its movement is the sailor's body,
## unless the look key (the right mouse button, or C) is held, which turns the orbit camera instead;
## and its wheel and left button are the push (push_with_the_mouse()).
## _input, not _unhandled_input: no part of the HUD may take the movement first.
func _input(event: InputEvent) -> void:
	# Which was used last, the gamepad or the keyboard: the keys along the bottom follow it.
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if event is InputEventJoypadButton or (motion != null and absf(motion.axis_value) > 0.5):
		_pad_in_use = true
	elif event is InputEventKey:
		_pad_in_use = false
	var body: MouseBody = _windsurfer.controller.body
	if body == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton:
		push_with_the_mouse(event as InputEventMouseButton)
		return
	if not (event is InputEventMouseMotion) or Input.is_action_pressed("camera_look"):
		return
	# Screen pixels: the same hand movement on any window size.
	body.move((event as InputEventMouseMotion).screen_relative)


## The push on the mouse (Settings > Body > Push on the mouse; MouseBody.push_on_mouse), called only
## while the mouse is the body's (captured: sailing, not in a menu, not spectating, not behind the
## autopilot): a notch of the wheel up is a step more push, down a step less, and the left button held
## is the burst to 100 %. The wheel no longer zooms the orbit camera then, unless the look key (the
## right mouse button, or C) is held. Returns whether the push took the button.
func push_with_the_mouse(button: InputEventMouseButton) -> bool:
	var body: MouseBody = _windsurfer.controller.body
	if body == null or body.push_on_mouse == MouseBody.PushOnMouse.OFF:
		return false
	var index: MouseButton = button.button_index
	if index == MOUSE_BUTTON_WHEEL_UP or index == MOUSE_BUTTON_WHEEL_DOWN:
		if Input.is_action_pressed("camera_look"):
			return false
		if button.pressed:
			# A smooth-scrolling wheel sends parts of a notch (the event's factor); 0 means a whole one.
			var notches: float = button.factor if button.factor > 0.0 else 1.0
			body.wheel(notches if index == MOUSE_BUTTON_WHEEL_UP else -notches)
		get_viewport().set_input_as_handled()
		return true
	if index == MOUSE_BUTTON_LEFT and body.push_on_mouse == MouseBody.PushOnMouse.WHEEL_AND_BUTTON:
		body.hold_burst(button.pressed)
		get_viewport().set_input_as_handled()
		return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	# Behind the start menu, and while paused, the menus have the keys; a watched race frozen with P
	# (WatchMode) is paused without a menu, and its keys go on.
	var frozen: bool = _watch != null and _watch.frozen
	if _in_menu or (get_tree().paused and not frozen) or _net_menu_open:
		return
	if _director_view != null and _director_view.is_open:
		# The race director's view has the keys and the mouse (M or Esc closes it).
		_director_view.handle_input(event)
		return
	if _watch != null and _watch.handle_input(event):
		# Watching the AI race: the filming and testing keys (WatchMode).
		get_viewport().set_input_as_handled()
		return
	var pressed_key: InputEventKey = event as InputEventKey
	if pressed_key != null and pressed_key.pressed and not pressed_key.echo and pressed_key.physical_keycode == KEY_M:
		open_race_director()
	elif event.is_action_pressed("pause"):
		_set_paused(true)
	elif _is_spectating() and event.is_action_pressed("toggle_mode"):
		# Tab: the next board in race order; Shift+Tab the previous one.
		var key: InputEventWithModifiers = event as InputEventWithModifiers
		step_watched(-1 if key != null and key.shift_pressed else 1)
	elif _is_spectating() and event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_L:
		_watch_the_leader()
	elif event.is_action_pressed("reset"):
		if _windsurfer.is_fallen() and not _aground:
			_windsurfer.waterstart_now()
		elif _net != null:
			_net_reset()
		else:
			_restart_run()
	elif event.is_action_pressed("toggle_hud"):
		_hud.toggle_detail()
	elif event.is_action_pressed("camera_1"):
		_camera_rig.set_mode(CameraRig.Mode.FOLLOW)
	elif event.is_action_pressed("camera_2"):
		_camera_rig.set_mode(CameraRig.Mode.ORBIT)
	elif event.is_action_pressed("camera_3"):
		_camera_rig.set_mode(CameraRig.Mode.TOP_DOWN)
	elif event.is_action_pressed("camera_4"):
		_camera_rig.set_mode(CameraRig.Mode.FREE)
	elif event.is_action_pressed("camera_next"):
		# The gamepad's Y: follow, orbit, top-down, free, and round again.
		_camera_rig.set_mode(wrapi(_camera_rig.mode + 1, 0, CameraRig.Mode.DIRECTED) as CameraRig.Mode)


func _physics_process(_delta: float) -> void:
	_check_shore()
	_record_tick()


## The session recorder (7 November 2026, Max's play-test: what the real game does, not a harness):
## off unless the game is started with --record=<file.csv>; while sailing (not in a menu) it writes the
## telemetry row (Telemetry.csv_header) plus what the controller decides and the keys held. The first line
## holds the settings. Since 3 December 2026 (the tail-lift research, Max: "record every input") every
## physics tick (60 a second), with the gamepad's raw sticks, triggers and buttons and what the controller made
## of them, and the whole windsurfer's pitch budget (PitchTerms); --record_label=<text> names the condition.
var _record_file: FileAccess = null
var _record_path: String = ""
var _record_ticks: int = 0


func _record_tick() -> void:
	if _record_path == "":
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with("--record="):
				_record_path = arg.trim_prefix("--record=")
		if _record_path == "":
			_record_path = "-"
	if _record_path == "-" or _in_menu or _windsurfer == null or _windsurfer.sim == null:
		return
	_record_ticks += 1
	var c: PlayerController = _windsurfer.controller
	var t: Telemetry = _windsurfer.sim.telemetry
	if _record_file == null:
		_record_file = FileAccess.open(_record_path, FileAccess.WRITE)
		if _record_file == null:
			_record_path = "-"
			return
		var s: SettingsValues = GameSettings.values
		_record_file.store_line("# settings: night_tuning=%s recovery_reflex=%s balance_stance=%s mode=%s auto_sheet=%s autopilot=%s body=%s" % [s.night_tuning, s.recovery_reflex, s.balance_stance, c.mode, c.auto_sheet, _windsurfer.use_autopilot, c.body != null])
		_record_file.store_line("# condition: %s; wind %.1f kt from %.0f, gusts %s, waves %s (preset %d, height x%.2f), lake wind x%.2f; gear %s / %s / %s; pad autopilot share %.2f; build %s" % [_record_label(), s.wind_speed_kt, s.wind_from_deg, s.gusts_enabled, s.waves_enabled, s.wave_preset, s.wave_height_scale, s.lake_wind_scale, s.gear_board, s.gear_sail, s.gear_fin, c.pad_autopilot_share, ProjectSettings.get_setting("application/config/version", "")])
		_record_file.store_line(Telemetry.csv_header() + ",c_wanted_rate_dps,c_held_heading_deg,c_turn_key,c_push_now,c_push_level,c_reflex,c_player_steered,c_head_up_deg,c_manoeuvre,ctl_rake,ctl_rig_tilt,ctl_lean,ctl_back_foot,ctl_sheet,body_side,body_back,keys," + _pad_header() + "," + PitchTerms.header())
	var keys: PackedStringArray = []
	for action: String in ["steer_left", "steer_right", "steer_sharp", "tack", "sheet_in", "sheet_out", "push_more", "push_less", "rake_back", "rake_forward"]:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			keys.append(action)
	var ctl: SimControls = _windsurfer.controls
	_record_file.store_line(t.to_csv_row() + ",%.3f,%.2f,%.2f,%.3f,%.3f,%.3f,%s,%.2f,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%s" % [
		c.wanted_rate_dps, c.held_heading_deg, c._turn_key, c.push_now if not is_nan(c.push_now) else -1.0,
		c.push_level if not is_nan(c.push_level) else -1.0, c.reflex_strength(), c._player_steered, c._plane_head_up_now_deg(t),
		c.manoeuvre, ctl.rake, ctl.rig_tilt, ctl.lean, ctl.back_foot_push, ctl.sheet,
		c.body.side if c.body != null else 0.0, c.body.back if c.body != null else 0.0, " ".join(keys)] + "," + _pad_row(c) + "," + PitchTerms.row(_windsurfer.sim))
	if _record_ticks % 30 == 0:
		_record_file.flush()


## The condition's name from --record_label=<text> (the launcher's), or "" (for the recording's first lines).
func _record_label() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--record_label="):
			return arg.trim_prefix("--record_label=")
	return ""


## The gamepad's columns: connected, the raw axes (before the dead zones), the sticks and triggers as the
## controller reads them (GamepadSteer), the turn asked, and the pressed buttons as a bitmask (bit n = Godot's
## JoyButton n: 0 A, 1 B, 2 X, 3 Y, 4 back, 6 start, 9 LB, 10 RB, 11-14 the D-pad up/down/left/right).
func _pad_header() -> String:
	return "pad_connected,pad_lx_raw,pad_ly_raw,pad_rx_raw,pad_ry_raw,pad_lt_raw,pad_rt_raw,pad_left_x,pad_left_y,pad_right_x,pad_right_y,pad_arms,pad_body,pad_turn,pad_buttons"


func _pad_row(c: PlayerController) -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return "0,0,0,0,0,0,0,0,0,0,0,0,0,0,0"
	var device: int = pads[0]
	var buttons: int = 0
	for b: int in 21:
		if Input.is_joy_button_pressed(device, b as JoyButton):
			buttons |= 1 << b
	var pad: GamepadSteer = c.pad
	return "1,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%d" % [
		Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y),
		Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y),
		Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT), Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT),
		pad.left.x if pad != null else 0.0, pad.left.y if pad != null else 0.0,
		pad.right.x if pad != null else 0.0, pad.right.y if pad != null else 0.0,
		pad.arms if pad != null else 0.0, pad.body if pad != null else 0.0, pad.turn if pad != null else 0.0, buttons]


func _process(delta: float) -> void:
	_update_mouse_capture()
	if _in_menu:
		_camera_rig.orbit_azimuth_rad += MENU_ORBIT_RATE * delta
		return
	if _fall_at_s >= 0.0 and _windsurfer.sim.time_s >= _fall_at_s:
		_fall_at_s = -1.0
		_windsurfer.sim.force_fall("catapult")
	if _pause_at_s >= 0.0 and _windsurfer.sim.time_s >= _pause_at_s:
		_pause_at_s = -1.0
		_set_paused(true)
		if _pause_page != "":
			_pause_menu.open_page(_pause_page)
	# The board on the screen: the player's, or while spectating the board being watched.
	var shown: WindsurferNode = _shown_board()
	_hide_the_watched_boards_name(shown)
	_camera_rig.set_target(shown)
	if _audio != null:
		_audio.follow(shown)
	_hud.update_from(shown.telemetry(), shown.controller, _camera_rig.mode_name(), shown.use_autopilot)
	_update_pad(shown)
	_follow_the_open_gusts(shown)
	if _race_runner != null:
		_hud.set_other_boards(_race_runner.other_positions())
	elif _net != null and _net.mirror != null:
		_hud.set_other_boards(_net.mirror.other_positions())
	elif _net != null:
		_hud.set_other_boards(_net.puppet_positions())
	if _director != null:
		RaceDirector.show_on_card(_race_runner.hud, RaceDirector.notice_lines(_director.info(), true, _race_runner.race))
	if _gear_waiting:
		_take_chosen_gear_when_allowed()
	if _net_message_until_ms >= 0 and Time.get_ticks_msec() > _net_message_until_ms:
		_net_message_until_ms = -1
		_hud.set_message("")


## Whether the player watches: a race is on with the player's board parked off the water
## (--spectate=1, or in a LAN race a spectator, a player who retired or finished, a late joiner).
func _is_spectating() -> bool:
	if _race_runner != null:
		return _race_runner.player_parked
	return _net != null and _net.mirror != null and _net.mirror.watching()


## The board on the screen: the player's, or while the player watches the board being watched.
func _shown_board() -> WindsurferNode:
	if _race_runner != null:
		return _race_runner.followed_node()
	if _net != null and _net.mirror != null:
		return _net.mirror.followed_node()
	return _windsurfer


## The watched board's floating name hidden, the one watched before shown again.
func _hide_the_watched_boards_name(shown: WindsurferNode) -> void:
	var watched: WindsurferNode = shown if shown != _windsurfer else null
	if watched == _unlabelled:
		return
	if _unlabelled != null and is_instance_valid(_unlabelled):
		var old_label: Node3D = _unlabelled.get_node_or_null("NameLabel") as Node3D
		if old_label != null:
			old_label.visible = true
	_unlabelled = watched
	var label: Node3D = watched.get_node_or_null("NameLabel") as Node3D if watched != null else null
	if label != null:
		label.visible = false


## Tab (+1) and Shift+Tab (-1) while watching: the next or the previous board in race order.
func step_watched(by: int) -> void:
	if _race_runner != null:
		_race_runner.step_followed(by)
	elif _net != null and _net.mirror != null:
		_net.mirror.step_followed(by)


## L while watching: the camera follows the leader again.
func _watch_the_leader() -> void:
	if _race_runner != null:
		_race_runner.follow_leader()
	elif _net != null and _net.mirror != null:
		_net.mirror.follow_leader()


## Whether the player has chosen to stay a spectator (the next starts leave them out).
func _stays_spectator() -> bool:
	if _race_runner != null:
		return _race_runner.stays_spectator
	return _net != null and _net.mirror != null and _net.mirror.stays_spectator


## Whether this PC's player is in the race under way (from the countdown until they finish or retire).
func _racing_now() -> bool:
	if _race_runner != null:
		var race: RaceSim = _race_runner.race
		return race != null and not _race_runner.spectating and race.phase() != RaceSim.Phase.FINISHED \
			and not race.is_finished(0) and not race.is_retired(0)
	if _net != null and _net.mirror != null:
		var mirror: RaceMirror = _net.mirror
		var index: int = mirror.my_index()
		return mirror.race != null and index >= 0 and mirror.race.phase() != RaceSim.Phase.FINISHED \
			and not mirror.race.is_finished(index) and not mirror.race.is_retired(index)
	return false


## The LAN menu's spectate entry, as the moment has it: "Spectate" while sailing (retiring from the race
## under way), "Stay a spectator" while watching (the next start would take the board back), "Race
## again at the next start" for a player who stays one.
func spectate_entry_text() -> String:
	if not _is_spectating():
		return "Spectate (retire from this race)" if _racing_now() else "Spectate"
	if not _stays_spectator():
		return "Stay a spectator (also the next races)"
	return "Race again at the next start"


## The menu's spectate entry, chosen: done, and back to the race.
func _on_spectate_requested() -> void:
	spectate_or_race_again()
	_set_paused(false)


## The menu's spectate entry chosen (spectate_6nov.md): spectate now (a board in the race under way
## retires; it races again at the next start), stay a spectator, or race again from the next start.
func spectate_or_race_again() -> void:
	var watcher: Object = _race_runner if _race_runner != null else (_net.mirror if _net != null else null)
	if watcher == null:
		return
	if not _is_spectating():
		watcher.call("spectate_now")
		show_net_message("Spectating: Tab another board, L the leader. You race again at the next start (Esc: stay a spectator).", 6.0)
	elif not _stays_spectator():
		watcher.call("set_stays_spectator", true)
		show_net_message("You stay a spectator. Esc: Race again at the next start.", 5.0)
	else:
		watcher.call("set_stays_spectator", false)
		show_net_message("You race again from the next start.", 5.0)


## The start menu's "Sail on open water": the board goes back to the start and the player
## gets the keys, the HUD and the camera from the settings.
func start_playing() -> void:
	_in_menu = false
	_windsurfer.use_autopilot = false
	_camera_rig.camera.h_offset = 0.0
	_hud.visible = true
	_restart_run()
	_apply_start_settings()
	# A key still held from the menu (Space, Enter) must not count as a press in the game.
	for action: String in ["tack", "toggle_mode", "toggle_autosheet", "reset", "pause"]:
		Input.action_release(action)


## After the settings menu closes: the new wind blows at once (with its gusts and shifts),
## a changed control mode or auto-sheet applies at once, and a new sea (the waves, or the wind
## direction they line up with) goes under the board at once too, so the waves never keep
## running with a wind you no longer sail in (Max, 2 November 2026). Behind the start menu the
## run restarts instead. In a race the new wind and the new sea wait for R, and then every board
## takes them at once, with the course laid again for a turned wind (ROADMAP RA24): a race is
## sailed in the conditions it started in, the same for the whole fleet.
func apply_settings_live() -> void:
	var settings: SettingsValues = GameSettings.values
	_keep_the_water_at_the_draw_distance()
	if _net != null:
		# A network game sails the host's wind and waves to the end (LAN multiplayer, D11).
		_apply_control_settings()
		if _sun != null:
			_sun.shadow_enabled = settings.shadow_quality > 0
		return
	_apply_wind_settings_live()
	if settings.control_mode != _applied_mode or settings.auto_sheet != _applied_auto_sheet:
		_apply_control_settings()
	_apply_body_settings()
	_apply_manoeuvre_settings()
	if _sun != null:
		_sun.shadow_enabled = settings.shadow_quality > 0
	if settings.sea_signature() != _sea_signature:
		if _in_menu:
			_restart_run()
		elif _race_runner == null:
			# The surface changes by a few centimetres under the board, as a restart would do.
			_rebuild_sea()
	_pause_menu.set_note(_waiting_for_restart_text())


## What the player changed that only a restart brings (empty when nothing).
func _waiting_for_restart_text() -> String:
	var settings: SettingsValues = GameSettings.values
	var waiting: Array[String] = []
	if _new_wind_waits():
		waiting.append("the new wind")
	if settings.sea_signature() != _sea_signature:
		waiting.append("the new waves")
	if not is_equal_approx(_start_heading_deg(), _windsurfer.start_heading_deg):
		waiting.append("the new start heading")
	if waiting.is_empty():
		return ""
	return "Restart (R) to sail with %s." % " and ".join(waiting)


## Puts the board back at the start; builds the water again first if the waves changed. In a race
## the wind and the waves that waited for R come now, for every board (RA24).
func _restart_run() -> void:
	var settings: SettingsValues = GameSettings.values
	var new_sea: bool = settings.sea_signature() != _sea_signature or _new_wind_waits()
	if new_sea and _race_runner != null:
		_lay_the_course_again()
	_windsurfer.start_heading_deg = _start_heading_deg()
	if new_sea:
		_rebuild_sea()
	_windsurfer.reset()
	if _race_runner != null:
		if new_sea:
			# The AI boards take the player's new wind and waves (each its own copy, as at the start).
			_race_runner.give_the_fleet_the_sea_of(_windsurfer)
		_race_runner.restart()
	_set_aground(false)
	_pause_menu.set_note("")


## Whether the settings' wind differs from the wind the boards sail in: in a race it waits for R
## (outside a race it blows at once, so this is false there).
func _new_wind_waits() -> bool:
	return _race_runner != null and _wind_signature_of(_build_wind_config()) != _wind_signature


## The numbers of a wind that the settings can change, as one text, to see whether it changed
## (empty for a map's own wind: _build_wind_config() returns null there).
static func _wind_signature_of(config: WindConfig) -> String:
	if config == null:
		return ""
	return "%.2f kt from %.1f / gusts %s %.3f %.2f s / shifts %s %.2f deg %.2f s" % [config.speed_kt, config.from_bearing_deg,
		config.gusts_enabled, config.gust_intensity, config.gust_period_s, config.shifts_enabled, config.max_shift_deg, config.shift_period_s]


## A race's course laid again at R when the wind it was laid for has turned (RA24): the open water's
## T1 and iQFOiL templates are placed for the settings' wind (_course_named()); a saved course, and
## every course on the lake (whose wind is the map's), stays where it is.
func _lay_the_course_again() -> void:
	if _race_setup == null or _course == null:
		return
	var laid: Course = _course_named(_race_setup.course_name, _usual_start)
	if laid == null or is_equal_approx(laid.axis_deg, _course.axis_deg):
		return
	_course = laid
	if _course_on_water != null:
		remove_child(_course_on_water)
		_course_on_water.queue_free()
		_course_on_water = null
	_show_course()
	_race_runner.lay_course(_course, shore_grid)


## A new wind and wave set from the settings, for the physics and for the water you see.
func _rebuild_sea() -> void:
	var settings: SettingsValues = GameSettings.values
	var wind: WindConfig = _build_wind_config()
	_windsurfer.set_sea(wind, settings.build_wave_set_config())
	_sea_signature = settings.sea_signature()
	if wind != null:
		_wind_signature = _wind_signature_of(wind)
	_water_again()


## The water you see built again (new waves, or another draw distance), with the course's lines and
## the gust patches on it again.
func _water_again() -> void:
	_build_the_water()
	_put_course_lines_on_the_waves()
	if _open_gusts != null:
		_open_gusts.put_on_water(_ocean)


## The water you see, for the board's sea; on the open water its wave mesh as wide as the draw
## distance says (Settings > Graphics; DrawDistance.open_waves_m(): 400 m at Normal, as before). The
## lake's mesh is its own (OceanNode.LAKE_RINGS). OceanNode.setup() adds new water meshes, so the old
## ones go first. (They are plain meshes without scripts, so they can be freed at once.)
func _build_the_water() -> void:
	for child: Node in _ocean.get_children():
		child.free()
	_ocean.near_size_m = DrawDistance.open_waves_m()
	_ocean.setup(_windsurfer.sim, _camera_rig.camera)


## Settings > Graphics > Draw distance changed while sailing on the open water: the waves' mesh again.
func _keep_the_water_at_the_draw_distance() -> void:
	if _windsurfer.sim.water is LakeWaveField or is_equal_approx(_ocean.near_size_m, DrawDistance.open_waves_m()):
		return
	_water_again()


## The settings that set up a run: the controls, the camera, the HUD panel, the shadows.
func _apply_start_settings() -> void:
	var settings: SettingsValues = GameSettings.values
	# The player's push slider starts at "planing with little risk" (Max: easy to just go).
	if is_nan(_windsurfer.controller.push_level):
		_windsurfer.controller.push_level = DEFAULT_PUSH_LEVEL
	_apply_control_settings()
	_camera_rig.set_mode(settings.start_camera)
	# In a race the racing block takes the panel's place (F1 brings the panel back).
	_hud.set_detail_visible(settings.show_hud_panel and _race_runner == null and (_net == null or _net.mirror == null))
	_hud.sailor_view = settings.sailor_view
	_camera_rig.follow_close = settings.camera_close
	if _sun != null:
		_sun.shadow_enabled = settings.shadow_quality > 0


## The wind the board sails in: the settings' wind, or a race's own (--wind: a steady wind of that
## strength from the settings' direction, no gusts or shifts, as the brains were trained). A map
## scene has its own (sail_silvaplana.gd).
func _build_wind_config() -> WindConfig:
	var config: WindConfig = GameSettings.values.build_wind_config()
	if _race_setup != null and _race_setup.wind_kt > 0.0:
		config.speed_kt = _race_setup.wind_kt
		config.gusts_enabled = false
		config.shifts_enabled = false
	return config


## The start heading: the settings' one, or with a course a beam reach behind its start line
## (RaceCourses.pre_start_heading_deg()). A map scene has its own (sail_silvaplana.gd).
func _start_heading_deg() -> float:
	if _course != null:
		return RaceCourses.pre_start_heading_deg(_course)
	return GameSettings.values.start_heading_deg


## The settings' wind blows at once, with its gusts and shifts. A map scene keeps its own wind.
## In a race it waits for R (_restart_run()): the AI boards sail their own copies of the wind, and
## the course is laid to it, so the whole fleet and the course take a new wind together (RA24).
func _apply_wind_settings_live() -> void:
	if _race_runner != null:
		return
	if _race_setup != null and _race_setup.wind_kt > 0.0:
		return  # the race's own wind (--wind) stays
	var settings: SettingsValues = GameSettings.values
	var wind: WindField = _windsurfer.sim.wind
	settings.apply_wind_to(wind.config)
	wind.set_wind(deg_to_rad(settings.wind_from_deg), settings.wind_speed_kt * SimMath.KNOT_MS)
	_wind_signature = _wind_signature_of(_build_wind_config())


## The shore on a map (MD6): where the water under the board is shallower than the fin plus a
## margin, or off the map, the board has run aground. The simulation stops and R takes the board
## back to the start. No collision physics: nothing pushes on the board (rule 2).
func _check_shore() -> void:
	if shore_grid == null or _aground or _in_menu:
		return
	var at: Vector3 = _windsurfer.sim.body.origin_world()
	if not ShoreCheck.is_aground(shore_grid, at, _windsurfer.sim.fin_config.span_m):
		return
	_set_aground(true)
	_hud.set_message(AGROUND_TEXT if shore_grid.contains(at.x, at.z) else OFF_THE_MAP_TEXT)


## Stops the board (the simulation no longer steps), or lets it sail again.
func _set_aground(aground: bool) -> void:
	_aground = aground
	_windsurfer.set_physics_process(not aground)
	if not aground:
		_hud.set_message("")


func is_aground() -> bool:
	return _aground


func _apply_control_settings() -> void:
	var settings: SettingsValues = GameSettings.values
	# set_mode() also sets the auto-sheet to the mode's default, so the setting comes after.
	_windsurfer.controller.set_mode(settings.control_mode)
	_windsurfer.controller.auto_sheet = settings.auto_sheet
	_apply_manoeuvre_settings()
	_applied_mode = settings.control_mode
	_applied_auto_sheet = settings.auto_sheet
	_apply_body_settings()


## The interactive tacks and gybes (Settings > Sailing; PlayerController): each part on or off.
func _apply_manoeuvre_settings() -> void:
	var settings: SettingsValues = GameSettings.values
	var controller: PlayerController = _windsurfer.controller
	controller.turn_follows_key = settings.manoeuvre_turn_with_keys
	controller.body_in_manoeuvres = settings.manoeuvre_body_carves
	controller.flip_on_cue = settings.manoeuvre_flip_on_cue
	# The recovery reflex on the player's board only by the setting (off by default: with the body on
	# the mouse it eased the sail on a reach, 6 November 2026); the AI fleet's controllers keep their own.
	controller.reflex_on = settings.recovery_reflex
	# The night training's steering numbers (7 November 2026) on the player's board only.
	controller.use_night_tuning(settings.night_tuning)
	# The balance stance (the physics realism audit, 7 November 2026) on the player's board, to test.
	_windsurfer.use_balance_stance(settings.balance_stance)


## Package B, the body on the mouse (MouseBody; Settings > Body, ROADMAP GP2): on or off, Max's
## choices (GD7) and the level, the last on the player's own copy of the sailor's config. A body
## already there keeps its place when a setting changes. --body=<side>,<back> turns it on, held there.
func _apply_body_settings() -> void:
	var settings: SettingsValues = GameSettings.values
	var controller: PlayerController = _windsurfer.controller
	_apply_pad_settings()
	var held: bool = not is_nan(_body_hold.x)
	# The gamepad's right stick is a body too (Settings > Sailing > Gamepad body), with a pad connected.
	var on_pad: bool = settings.pad_body and not Input.get_connected_joypads().is_empty()
	if not (settings.mouse_body or held or on_pad):
		controller.body = null
	else:
		if controller.body == null:
			controller.body = MouseBody.new()
		controller.body.configure(settings)
		controller.body.on_mouse = settings.mouse_body or held
		if held:
			controller.body.scripted = true
			controller.body.side = clampf(_body_hold.x, -1.0, 1.0)
			controller.body.back = clampf(_body_hold.y, -1.0, 1.0)
	_windsurfer.use_body_level(controller.body)
	_update_mouse_capture()


## The gamepad (GamepadSteer; backlog E07.S04) on the player's board: the dead zone and the rumble from
## the settings.
func _apply_pad_settings() -> void:
	var settings: SettingsValues = GameSettings.values
	var controller: PlayerController = _windsurfer.controller
	if controller.pad == null:
		controller.pad = GamepadSteer.new()
		Input.joy_connection_changed.connect(_on_pad_connection_changed)
	controller.pad.dead_zone = settings.pad_dead_zone
	controller.pad_autopilot_share = settings.pad_autopilot_share
	controller.pad.rumble_on = settings.pad_rumble


## A pad plugged in or out: the right stick's body comes or goes with it.
func _on_pad_connection_changed(_device: int, _connected: bool) -> void:
	_apply_body_settings()


## A message from the gamepad in the middle of the screen for PAD_MESSAGE_MS.
const PAD_MESSAGE_MS: int = 5000
var _pad_message: String = ""
var _pad_message_until_ms: int = -1


func _show_pad_message(text: String) -> void:
	_pad_message = text
	_pad_message_until_ms = Time.get_ticks_msec() + PAD_MESSAGE_MS
	_hud.set_message(text)


## Whether the gamepad was used last (its buttons along the bottom), and the gamepad's frame: its message
## timed out, its buttons along the bottom, the strength and the speed's trend on the push gauge, the rumble.
var _pad_in_use: bool = false
## The speed's trend: the speed last frame and the smoothed acceleration (TREND_SMOOTH_S).
const TREND_SMOOTH_S: float = 0.8
var _trend_speed_ms: float = NAN
var _trend_ms2: float = 0.0


func _update_pad(shown: WindsurferNode) -> void:
	var pad: GamepadSteer = _windsurfer.controller.pad
	if _pad_message_until_ms >= 0 and Time.get_ticks_msec() > _pad_message_until_ms:
		_pad_message_until_ms = -1
		if _hud.message() == _pad_message:
			_hud.set_message("")
	if pad == null:
		return
	var on_pad: bool = _pad_in_use and pad.connected and shown == _windsurfer and not _windsurfer.use_autopilot
	_hud.set_pad(on_pad)
	var controller: PlayerController = _windsurfer.controller
	var t: Telemetry = _windsurfer.sim.telemetry
	var sailing: bool = on_pad and not get_tree().paused
	# The arms and the body (RT and LT): the sail's trim, the sheet, the weight to the back and the back foot's share.
	var trim: float = controller.sail_trim(t) if shown == _windsurfer and not _windsurfer.use_autopilot else NAN
	_hud.set_sail(trim, pad.arms, _windsurfer.controls.sheet, pad.body, t.back_foot_share, t.feet_press_reach >= BodyGauge.PRESS_REACHES,
		controller.ease, controller.pad_autopilot_share)
	# Faster or slower: the board's acceleration, smoothed over TREND_SMOOTH_S, on the push gauge.
	var dt: float = get_process_delta_time()
	if not is_nan(_trend_speed_ms) and dt > 0.0:
		var acceleration: float = (t.speed_ms - _trend_speed_ms) / dt
		_trend_ms2 = lerpf(_trend_ms2, acceleration, 1.0 - exp(-dt / TREND_SMOOTH_S))
	_trend_speed_ms = t.speed_ms
	_hud.set_trend(_trend_ms2 if on_pad and not get_tree().paused and not _windsurfer.is_fallen() else NAN)
	pad.rumble(maxf(t.lee_fall_share, t.windward_fall_share) if sailing else 0.0, sailing and _windsurfer.is_fallen(),
		t.tws_at_sail_kt if sailing else NAN)


## The mouse is captured (hidden, its movement the body's) while the body is on and the player
## sails; it is free in every menu (Esc, the start menu, a network game's menu), while spectating,
## behind the autopilot, for a body held by script, and in headless and screenshot runs.
func _update_mouse_capture() -> void:
	var body: MouseBody = _windsurfer.controller.body
	var director_open: bool = _director_view != null and _director_view.is_open
	var wanted: bool = body != null and body.on_mouse and not body.scripted and not _in_menu and not get_tree().paused and not director_open 		and not _net_menu_open and not _is_spectating() and not _windsurfer.use_autopilot 		and not _screenshot_run and DisplayServer.get_name() != "headless"
	var captured: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if body != null and not wanted and not body.scripted:
		# The mouse is not the body's (a menu, the autopilot): no burst held, no notch waiting, so a
		# button let go behind a menu cannot leave the push at 100 %.
		body.let_go_of_the_push()
	if wanted and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		# The body starts in the middle, and the capture's own jump is not a hand movement.
		body.captured()
	elif captured and not wanted:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Behind the start menu: the autopilot sails, the camera circles, no HUD.
func _enter_menu_mode() -> void:
	_in_menu = true
	_windsurfer.use_autopilot = true
	_hud.visible = false
	_camera_rig.set_mode(CameraRig.Mode.ORBIT)
	_camera_rig.orbit_distance_m = 12.0
	_camera_rig.orbit_elevation_rad = 0.22
	# Shift the picture so the board sails to the right of the menu, not behind it.
	_camera_rig.camera.h_offset = -2.6


func _set_paused(paused: bool) -> void:
	if _net != null:
		_set_net_menu_open(paused)
		return
	get_tree().paused = paused
	if paused:
		_pause_menu.open(_waiting_for_restart_text())
		_offer_gear_change()
	else:
		_pause_menu.close()
	_update_mouse_capture()


func _on_restart_requested() -> void:
	if _net != null and _race_runner != null:
		# The host's restart: a new start for everyone.
		if _director != null:
			_director.everyone_to_the_line()
		else:
			_race_runner.restart()
		_set_aground(false)
	else:
		_restart_run()
	_set_paused(false)


func _go_to_start_menu() -> void:
	if _net != null:
		Lan.leave()
	get_tree().paused = false
	get_tree().change_scene_to_file(START_MENU_SCENE)


func _apply_command_line_options() -> void:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	if _in_menu:
		return
	if options.has("director"):
		# --director=<s>: the race director's view opens that many seconds in (screenshots, checks).
		get_tree().create_timer(maxf(options["director"].to_float(), 0.0)).timeout.connect(open_race_director)
	if options.has("camera"):
		var index: int = clampi(options["camera"].to_int() - 1, 0, 3)
		_camera_rig.set_mode(index as CameraRig.Mode)
	if options.get("autopilot", "0") == "1":
		_windsurfer.use_autopilot = true
	if options.get("hud", "1") == "0":
		_hud.set_detail_visible(false)
	if options.has("fall"):
		_fall_at_s = options["fall"].to_float()
	if options.has("pause"):
		_pause_at_s = options["pause"].to_float()
		_pause_page = options.get("page", "")
	if _course_on_water != null:
		_course_on_water.set_lines_visible(options.get("lines", "0") == "1")
		if options.has("course_view"):
			_look_at_the_course(options["course_view"])
	if options.has("measure"):
		_measure_frame_rate(options["measure"].to_float())
	_apply_pilot_options(options)
	# --sim.<field>=, --sail.<field>=, --fin.<field>=, --sailor.<field>=: physics numbers for a preview or a test
	# (PhysicsOverrides), on the player's board, kept through a change of gear.
	_windsurfer.physics_overrides = PhysicsOverrides.pick(options)
	for line: String in PhysicsOverrides.apply(_windsurfer.sim, _windsurfer.physics_overrides):
		print("Physics override: ", line)
	# --stance.<field>=: the stance plan's switches (StanceCandidate, PHYSICS_SPEC.md 17.20) for every board, the
	# player's and the AI boards', and the player's controller. The shared instance read them from the command line
	# itself before the first board was made (the player's board is made before these options are read); here they
	# are only written to the log.
	for line: String in StanceCandidate.command_line_lines():
		print("Stance switch (every board): ", line)
	if options.has("pad_fake"):
		# --pad_fake=<x>,<y>[,<RT>,<LT>]: a pretend gamepad for screenshots and checks (no pad needed): its
		# buttons along the bottom, the left stick held at x, y (-1 to 1, y down), the triggers pressed so far.
		var fake: PackedStringArray = options["pad_fake"].split(",")
		var pad: GamepadSteer = _windsurfer.controller.pad
		pad.from_input = false
		pad.connected = true
		if fake.size() >= 2:
			pad.left = Vector2(fake[0].to_float(), fake[1].to_float())
		if fake.size() >= 4:
			pad.arms = clampf(fake[2].to_float(), 0.0, 1.0)
			pad.body = clampf(fake[3].to_float(), 0.0, 1.0)
		_pad_in_use = true
	if options.has("body"):
		# --body=<side>,<back>: the body on the mouse held there by script (MouseBody, -1 to 1 each).
		var parts: PackedStringArray = options["body"].split(",")
		_body_hold = Vector2(parts[0].to_float(), parts[1].to_float() if parts.size() > 1 else 0.0)
		_apply_body_settings()
		# --burst=1: the push's burst held by script too (the left mouse button; for screenshots).
		if options.get("burst", "0") == "1":
			_windsurfer.controller.body.hold_burst(true)
		print(_windsurfer.controller.body_text())


## The push slider from the command line (Documentation/reports/push_slider/PLAN.md;
## tools/play_push.sh):
##   --push=<level>  0 to 1, a percentage, or eased / neutral / pushed (PushDial.level_of): the
##     player's slider starts there (W and S move it; without the option it starts at
##     DEFAULT_PUSH_LEVEL), and with --autopilot=1 the board's own autopilot sails at it;
##   --pilot.<field>=<n>  one of the auto-sheet pilot's numbers (Autopilot), on top of the slider.
## The slider's line is printed and the F1 panel shows it live.
const DEFAULT_PUSH_LEVEL: float = 0.75


func _apply_pilot_options(options: Dictionary[String, String]) -> void:
	var overrides: Dictionary[String, float] = _windsurfer.controller.pilot_overrides
	var push_text: String = options.get("push", options.get("dial", ""))
	if push_text != "":
		var level: float = PushDial.level_of(push_text)
		_windsurfer.controller.push_level = level
		_windsurfer.autopilot_push_level = level
		print(PushDial.describe(level, PushDial.default_curve()))
	for key: String in options:
		if not key.begins_with("pilot."):
			continue
		var field: String = key.trim_prefix("pilot.")
		if field in _windsurfer.controller.auto_sheet_pilot:
			overrides[field] = options[key].to_float()
		else:
			push_error("The autopilot has no number '%s'." % field)


# ---------------------------------------------------------------- the race course (RACING_PLAN.md, 9A)

## Whether this scene is a spot's own sailing scene (SpotSailing says yes).
func _is_a_spot() -> bool:
	return false


## The course asked for with --course=<name>, placed for this scene; null without the option, or
## when there is no such course (it says so).
func _course_from_options(usual_start: Vector2) -> Course:
	# The start menu's race first; else the command line's course, raced when it names skippers.
	_race_setup = RaceSetup.take()
	if _race_setup == null and not _user_option("spot").is_empty() and not _is_a_spot():
		# --spot=<name>: the start menu is about to open that spot's scene, and the command line's
		# course and skippers are for it (this scene is only the picture behind the menu).
		return null
	var course_name: String = _race_setup.course_name if _race_setup != null else _user_option("course")
	if course_name.is_empty():
		return null
	if _race_setup == null and not _user_option("skippers").is_empty():
		var prestart: String = _user_option("prestart")
		_race_setup = RaceSetup.race(course_name, _user_option("skippers").split(","), maxi(_user_option("laps").to_int(), 1),
			prestart.to_float() if not prestart.is_empty() else RaceSetup.DEFAULT_PRESTART_S)
		_race_setup.opponent_effects = _user_option("opponent_effects") == "1"
		_race_setup.threads = RaceSetup.threads_from_option(_user_option("threads"))
		_race_setup.read_options()
	if _race_setup == null and _user_option("time_trial") == "1":
		# A time trial from the command line (GP4): the course alone, against the best kept for it.
		var trial_prestart: String = _user_option("prestart")
		_race_setup = RaceSetup.race(course_name, PackedStringArray(), 1,
			trial_prestart.to_float() if not trial_prestart.is_empty() else RaceSetup.DEFAULT_PRESTART_S)
		_race_setup.time_trial = true
	var found: Course = _course_named(course_name, usual_start)
	if found == null:
		push_warning("No course called \"%s\" in this scene. The open water has %s; Lake Silvaplana has %s and the courses saved in %s." % [
			course_name, RaceCourses.T1_NAME, RaceCourses.T2_NAME, RaceCourses.SAVED_FOLDER])
	elif not _user_option("race_type").is_empty():
		# --race_type=slalom|course|hybrid|free: the course raced as that type (Course.RaceType).
		found.race_type = Course.race_type_from_name(_user_option("race_type"))
	return found


## A course by name for this scene. The open water knows T1, placed for the settings' wind with the
## middle of its start line 150 m upwind of the usual start, so the board starts that far behind it;
## any iQFOiL template the same way (template:O2, template:PD3@60: RaceCourses.template_named()); and
## courses saved in game metres. A map scene knows its own (sail_silvaplana.gd).
func _course_named(course_name: String, usual_start: Vector2) -> Course:
	var wind_from_deg: float = GameSettings.values.wind_from_deg
	var start_middle: Vector2 = usual_start + Course.direction_of(wind_from_deg) * RaceCourses.PRE_START_BEHIND_M
	if course_name == RaceCourses.T1_NAME:
		return RaceCourses.t1_loop(wind_from_deg, start_middle)
	if course_name.begins_with("template:"):
		return RaceCourses.template_named(course_name, wind_from_deg, start_middle)
	return RaceCourses.load_named(course_name, null)


## The course on the water, and its name and marks on the HUD.
func _show_course() -> void:
	if _course == null:
		return
	_course_on_water = CourseOnWater.new()
	_course_on_water.name = "CourseOnWater"
	add_child(_course_on_water)
	_course_on_water.build(_course, _water_height_at, _water_clock, _true_wind_at)
	_put_course_lines_on_the_waves()
	_hud.show_course(_course)


## The lines on the water ride the same waves as the water (again after new water is built).
func _put_course_lines_on_the_waves() -> void:
	if _course_on_water == null:
		return
	var parameters: Dictionary[String, Variant] = {}
	var field: WaveField = _windsurfer.sim.water as WaveField
	if field != null:
		parameters = field.shader_parameters()
	_course_on_water.set_wave_parameters(parameters, _windsurfer.sim.water_config.base_height_m)


## The height of the water you see, for the course's buoys: the simulation's water, asked each
## time because new waves bring new water (_rebuild_sea()).
func _water_height_at(x: float, z: float, time_s: float) -> float:
	return _windsurfer.sim.water.height_at(x, z, time_s)


func _water_clock() -> float:
	return _windsurfer.sim.time_s


## The true wind for the boats' flags: the wind over the whole water at a height, as the flag at
## the start shows it (windsurfer/effects.gd). Not WindField.velocity_at(): on a map that asks the
## map's wind, which remembers the last spot it was asked for the simulation, and asking it here
## would change what the simulation gets (rule 2).
func _true_wind_at(at: Vector3) -> Vector3:
	var wind: WindField = _windsurfer.sim.wind
	return -wind.from_direction() * wind.speed_at_height(at.y)


## --course_view: a fixed camera for screenshots. "all": straight above the whole course, north up,
## high enough to see all of it. "start": up high behind the start line, on the side where the
## board waits, looking across the line at the course. A mark's name (start_boat for "start
## boat"): beside that mark, across the wind, so its flag is seen side on (a boat a little from
## behind, to see its deck). "<view>@<m>" (start@50, start_pin@20, 1@50): from that far away at a
## sailor's eye height (2 m above the water), as a sailor sees it coming. "start_top": straight above
## the start line and where the boards wait before it (on a slalom the row upwind of the boat).
func _look_at_the_course(view: String) -> void:
	var camera: Camera3D = _camera_rig.camera
	var across: Vector2 = Course.direction_of(_course.axis_deg + 90.0)
	var downwind: Vector2 = -Course.direction_of(_course.axis_deg)
	var away_m: float = view.get_slice("@", 1).to_float() if view.contains("@") else 0.0
	view = view.get_slice("@", 0)
	if away_m > 0.0:
		var looked_at: Vector2 = _course.start_middle()
		var from_side: Vector2 = (RaceCourses.pre_start_spot(_course) - looked_at).normalized()
		if view != "start":
			var target: CourseMark = _course.mark(view.replace("_", " "))
			if target == null:
				push_warning("--course_view: the course has no mark called \"%s\"." % view)
				return
			looked_at = target.position
			from_side = downwind.rotated(deg_to_rad(35.0))
		var sailor_eye: Vector2 = looked_at + from_side * away_m
		camera.global_position = Vector3(sailor_eye.x, 2.0, sailor_eye.y)
		camera.look_at(Vector3(looked_at.x, 1.2, looked_at.y), Vector3.UP)
		_camera_rig.set_process(false)
		return
	if view == "all" or view == "start_top":
		var box: Rect2 = _course.bounds().grow(80.0)
		if view == "start_top":
			# Straight above the start: its line and where the boards wait (RaceCourses.wait_spot()).
			box = Rect2(_course.mark(CourseMark.START_BOAT).position, Vector2.ZERO).expand(_course.mark(CourseMark.START_PIN).position)
			for share: float in [0.0, 1.0]:
				box = box.expand(RaceCourses.wait_spot(_course, share, RaceSetup.new().wait_behind_m()))
			box = box.grow(40.0)
		var window: Vector2 = get_viewport().get_visible_rect().size
		# The camera's fov is from the top of the picture to the bottom; across it sees more.
		var half_view: float = tan(deg_to_rad(camera.fov * 0.5))
		var height_m: float = maxf(box.size.y, box.size.x * window.y / window.x) * 0.5 / half_view
		var centre: Vector2 = box.get_center()
		camera.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(centre.x, height_m, centre.y))
	elif view == "start":
		var middle: Vector2 = _course.start_middle()
		var behind: Vector2 = (RaceCourses.pre_start_spot(_course) - middle).normalized()
		var eye: Vector2 = middle + behind * 50.0
		camera.global_position = Vector3(eye.x, 18.0, eye.y)
		camera.look_at(Vector3(middle.x, 0.0, middle.y) - Vector3(behind.x, 0.0, behind.y) * 40.0, Vector3.UP)
	else:
		var mark: CourseMark = _course.mark(view.replace("_", " "))
		if mark == null:
			push_warning("--course_view: the course has no mark called \"%s\"." % view)
			return
		var eye: Vector2 = mark.position + across * 9.0
		var eye_height_m: float = 2.5
		if mark.is_boat():
			eye = mark.position + across * 14.0 + downwind * 9.0
			eye_height_m = 5.0
		camera.global_position = Vector3(eye.x, eye_height_m, eye.y)
		camera.look_at(Vector3(mark.position.x, 1.0, mark.position.y), Vector3.UP)
	_camera_rig.set_process(false)


## The value of a command line option --name=value after "--" ("" when it is not given).
static func _user_option(option: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % option):
			return arg.get_slice("=", 1)
	return ""


# ---------------------------------------------------------------- the race (RACING_PLAN.md, 9A and 9B)

## The start menu's race on open water: the course goes on the water, the board behind its start
## line, the opponents beside it, and the player gets the keys (start_playing()).
func start_race(setup: RaceSetup) -> void:
	_race_setup = setup
	var usual: Vector2 = Vector2(_windsurfer.start_position.x, _windsurfer.start_position.z)
	_course = _course_named(setup.course_name, usual)
	if _course == null:
		push_warning("No course called \"%s\": sailing without a race." % setup.course_name)
		_race_setup = null
		start_playing()
		return
	var spot: Vector2 = RaceCourses.pre_start_spot(_course)
	_windsurfer.start_position = Vector3(spot.x, 0.0, spot.y)
	_usual_start = usual
	if setup.wind_kt > 0.0:
		# The race's own wind (--wind); the opponents take the player's.
		_windsurfer.set_sea(_build_wind_config(), null)
	_wind_signature = _wind_signature_of(_build_wind_config())
	_show_course()
	start_playing()
	_start_race_runner()
	# The command-line options (--measure, --camera, ...) apply to the race, not to the menu's backdrop.
	_apply_command_line_options()


## A start signal of the race (SO3): the horn, the start watch's beep or the gun, to the sounds.
func _on_race_start_signal(kind: RaceStartSignals.Kind) -> void:
	if _audio != null:
		_audio.play_race_signal(kind)


## The race (RaceRunner), when one is asked for and its course is on the water.
func _start_race_runner() -> void:
	if _race_setup == null or _course == null or _race_runner != null:
		return
	# The start's horns, beeps and gun (SO3), made now with the rest of the race's setup.
	SoundBank.shared().make_start_sounds()
	if _net != null and Lan.is_guest():
		# The guest shows the host's race (LAN multiplayer, D8).
		if _net.mirror == null:
			_net.start_mirror(_course, _race_setup, _hud)
			_net.mirror.start_signal.connect(_on_race_start_signal)
		return
	_race_runner = RaceRunner.new()
	_race_runner.name = "RaceRunner"
	_race_runner.start_signal.connect(_on_race_start_signal)
	if _net != null:
		_race_runner.remote_players = _net.remote_players()
		_race_runner.remote_names = _net.remote_names()
		# Spectating a LAN race: the lobby's choice, and a player who finished watches the others.
		_race_runner.stays_spectator = Lan.i_spectate()
		_race_runner.watch_after_finish = true
	add_child(_race_runner)
	_race_runner.setup_race(_course, _windsurfer, _race_setup, _hud)
	if _net != null:
		_net.attach_runner(_race_runner)
	_add_race_director()
	_add_watch_mode()


## The race director for this race (RACE_DIRECTOR.md): the next race after this one, the live
## course; its line on the HUD. Also while the player watches (a LAN host who spectates, and the
## watcher of an AI race on this PC: Max, 10 November 2026, "where I'm the race director").
func _add_race_director() -> void:
	if _director != null:
		return
	_director = RaceDirector.new()
	add_child(_director)
	_director.setup(_race_runner, self)
	_director.course_published.connect(_on_course_published)
	if _net != null:
		_net.director = _director


## Watching the AI race on this PC (the Race page's "You: Watch", --spectate=1; not in a LAN game):
## the keys for filming and testing (WatchMode).
func _add_watch_mode() -> void:
	if _watch != null or _net != null or not _race_runner.spectating:
		return
	_watch = WatchMode.new()
	add_child(_watch)
	_watch.setup(self, _race_runner, _hud, _camera_rig)
	# An event week watched as a broadcast (--event=<schedule>; EventBroadcast): heat after heat
	# from a ladder of 64 on this race's boards.
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--event="):
			var event: EventBroadcast = EventBroadcast.new()
			event.name = "EventBroadcast"
			add_child(event)
			event.setup(_race_runner, _hud, arg.get_slice("=", 1), _watch)


## Whether the race director's view is open (M).
func director_view_open() -> bool:
	return _director_view != null and _director_view.is_open


## The start and finish lines drawn on the water (--lines=1; the TV camera's line shots, TvCamera).
func show_course_lines(shown: bool) -> void:
	if _course_on_water != null:
		_course_on_water.set_lines_visible(shown)


func course_lines_shown() -> bool:
	return _course_on_water != null and _course_on_water.lines_visible


## The faint grid on the water on or off (the TV camera hides it: TvCamera).
func show_water_grid(shown: bool) -> void:
	_ocean.set_grid_hidden(not shown)


## A new race from the start, as R (WatchMode's Shift+R, after it asked for the same dice).
func restart_race() -> void:
	_restart_run()


## M: the race director's view (the host of a race, or a race alone; RACE_DIRECTOR.md R5). The
## board races on the autopilot meanwhile; M or Esc closes it.
func open_race_director() -> void:
	if _director == null:
		if _net != null and _net.mirror != null:
			show_net_message("The host is the race director.", 3.0)
		return
	if _director_view == null:
		_director_view = RaceDirectorView.new()
		add_child(_director_view)
		_director_view.setup(_director, self, _windsurfer)
	_director_view.open()
	_hud.visible = false
	_update_mouse_capture()


func close_race_director() -> void:
	if _director_view == null or not _director_view.is_open:
		return
	_director_view.close()
	_hud.visible = true
	_update_mouse_capture()


## The map's configuration (Swiss coordinates; null on the open water). The lake overrides it.
func map_config() -> MapConfig:
	return null


## The map's wind field of the simulation (null on the open water). The lake overrides it.
func map_wind_field() -> MapWindField:
	return null


## The race director's course went into this PC's race: to the guests too.
func _on_course_published(course: Course) -> void:
	if _net != null:
		_net.send_course(course)


## The course as the race director has it now (null without a course).
func live_course() -> Course:
	return _course


## A changed course (the race director's, on any PC; R6): on the water, on the minimap and in the
## race (only the marks' places during a race). Keeps the course object it is given.
func apply_course(new_course: Course) -> void:
	_course = new_course
	if _course_on_water != null and _course_on_water.has_method("set_course"):
		_course_on_water.call("set_course", new_course)
	else:
		if _course_on_water != null:
			remove_child(_course_on_water)
			_course_on_water.queue_free()
			_course_on_water = null
		_show_course()
	_hud.show_course(new_course)
	if _race_runner != null:
		_race_runner.update_course(new_course, shore_grid)
	if _net != null and _net.mirror != null:
		_net.mirror.update_course(new_course)
	if _user_option("lan_report") != "":
		# For the LAN check (tools/lan_test.sh): the race type and where every mark is now, on this PC.
		var marks: PackedStringArray = PackedStringArray()
		for mark: CourseMark in new_course.marks:
			marks.append("%s %.2f %.2f" % [mark.id.replace(" ", "_"), mark.position.x, mark.position.y])
		print("COURSE type=%s, %s" % [Course.race_type_name(new_course.race_type), ", ".join(marks)])


# ---------------------------------------------------------------- LAN multiplayer

## In a network game: the node that shows the other PCs' boards and sends this one's.
func _start_network() -> void:
	if not Lan.in_game or _net != null or _in_menu:
		return
	_net = NetBoards.new()
	add_child(_net)
	_net.setup(self, _windsurfer)
	_pause_menu.set_network_game(Lan.is_host() and Lan.game.race)


## R in a network game (not after a fall): free sailing, back to this player's start; in a race the
## host's R starts it again for everyone, the guest's only takes a board off the shore.
func _net_reset() -> void:
	if not Lan.game.race:
		_restart_run()
	elif _race_runner != null:
		if _director != null:
			_director.everyone_to_the_line()
		else:
			_race_runner.restart()
		_set_aground(false)
	elif _aground:
		_windsurfer.reset()
		_set_aground(false)
	else:
		show_net_message("The host restarts the race. R after a fall puts you back on the board.", 3.0)


## A network game's menu: it opens without pausing (the other PC sails on), and the sailor holds a
## steady course meanwhile (still hands instead of the keys).
func _set_net_menu_open(open: bool) -> void:
	_net_menu_open = open
	_windsurfer.controller.hands = AiHands.new() if open else null
	if open:
		_pause_menu.open("A network game: the water goes on while this menu is open.")
		_offer_gear_change()
		# Spectating a LAN race (spectate_6nov.md): the entry says what it does now.
		var offered: bool = _net != null and Lan.game.race and (_race_runner != null or _net.mirror != null)
		_pause_menu.set_spectate_choice(offered, spectate_entry_text())
	else:
		_pause_menu.close()
	_update_mouse_capture()


# ---------------------------------------------------------------- gear between starts (RACE_DIRECTOR.md R3)

## Whether this PC's board may change gear now: not while a race it sails in is under way (from the
## gun to the race's end); free sailing, the countdown and the time between races are fine.
func _gear_change_allowed() -> bool:
	if _race_runner != null:
		return _race_runner.race == null or _race_runner.race.phase() != RaceSim.Phase.RACING or _race_runner.spectating
	if _net != null and _net.mirror != null:
		var mirror: RaceMirror = _net.mirror
		return mirror.race == null or mirror.my_index() < 0 or mirror.race.phase() != RaceSim.Phase.RACING
	return true


## The menu's Change gear, shown in a network game and in a race (elsewhere the start menu's Gear
## page chooses the gear for the next run), and whether it may be chosen now.
func _offer_gear_change() -> void:
	var shown: bool = _net != null or _race_runner != null
	_pause_menu.set_gear_choice(shown, _gear_change_allowed())


## The gear page closed: the board takes the chosen gear now, or when the race under way is over.
func _on_gear_closed() -> void:
	_gear_waiting = _wanted_gear_differs()
	_take_chosen_gear_when_allowed()


func _wanted_gear_differs() -> bool:
	var wanted: GearChoice = GearChoice.from_settings(GameSettings.values)
	var sailed: GearChoice = _windsurfer.gear if _windsurfer.gear != null else GearChoice.defaults()
	return wanted.board.id() != sailed.board.id() or wanted.sail.id() != sailed.sail.id() or wanted.fin.id() != sailed.fin.id()


## The chosen gear onto this PC's board where it is (WindsurferNode.change_gear()), and to the other
## PCs (a new keyframe; the lobby's list), once no race it sails in is under way.
func _take_chosen_gear_when_allowed() -> void:
	if not _gear_waiting:
		return
	if not _gear_change_allowed():
		show_net_message("Your new gear comes when this race is over.", 4.0)
		return
	_gear_waiting = false
	_windsurfer.fin_stiffness = GameSettings.values.fin_stiffness
	_windsurfer.change_gear(GearChoice.from_settings(GameSettings.values))
	_hud.gear_text = _windsurfer.gear.names_line() + "\n" + Hud.gear_line(_windsurfer.sim)
	_apply_body_settings()
	if _net != null:
		_net.own_gear_changed()
		Lan.update_me(true)
	show_net_message("Now sailing: %s" % _windsurfer.gear.names_line(), 4.0)
	print("Gear changed: %s" % _windsurfer.gear.names_line())


## A line on the HUD from the network (the other player left, ...) for a few seconds.
func show_net_message(text: String, seconds: float) -> void:
	_hud.set_message(text)
	_net_message_until_ms = Time.get_ticks_msec() + roundi(seconds * 1000.0)


## --measure=<seconds>: the frame rate without vsync, the frame on average and at worst, and how
## much of a frame the physics and the rest take, over that many seconds after a warm-up; then
## quits. For finding frame drops (a race with four boards, Session 51). Also how long the graphics
## card takes to draw a frame, which the frame rate hides while the processor is the slower one.
func _measure_frame_rate(seconds: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var viewport_rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport_rid, true)
	var budget: FrameBudget = FrameBudget.new()
	budget.name = "FrameBudget"
	add_child(budget)
	for i: int in 180:
		await get_tree().process_frame
	var frames: int = 0
	var worst_ms: float = 0.0
	var physics_ms: float = 0.0
	var process_ms: float = 0.0
	var gpu_ms: float = 0.0
	var render_cpu_ms: float = 0.0  # the processor's drawing of the main view
	var setup_cpu_ms: float = 0.0  # the processor's frame setup for drawing
	var draw_calls: float = 0.0
	var objects: float = 0.0
	var primitives: float = 0.0
	budget.reset()
	_windsurfer.cost_text()  # the warm-up's numbers are dropped
	if _race_runner != null:
		_race_runner.cost_text()
		_race_runner.opponents_cost_text()
	var start_us: int = Time.get_ticks_usec()
	var last_us: int = start_us
	while (Time.get_ticks_usec() - start_us) / 1e6 < seconds:
		await get_tree().process_frame
		var now_us: int = Time.get_ticks_usec()
		worst_ms = maxf(worst_ms, (now_us - last_us) / 1000.0)
		last_us = now_us
		physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid)
		render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid)
		setup_cpu_ms += RenderingServer.get_frame_setup_time_cpu()
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		frames += 1
	var total_s: float = (Time.get_ticks_usec() - start_us) / 1e6
	_print_frame_budget(budget, frames, total_s, [render_cpu_ms, setup_cpu_ms, gpu_ms], [draw_calls, objects, primitives])
	# The boards sailing: the player's (unless parked by --spectate) and the AI boards.
	var boards: int = (0 if _is_spectating() else 1) + (_race_runner.opponents.size() if _race_runner != null else 0)
	print("Measured %.0f s with %d boards: %.0f fps; a frame %.1f ms on average, %.1f ms at worst; physics %.1f ms and the rest %.1f ms of a frame" % [
		total_s, boards, frames / total_s, 1000.0 * total_s / frames, worst_ms, physics_ms / frames, process_ms / frames])
	print("  the graphics card: %.2f ms a frame" % (gpu_ms / frames))
	print("  the player's board: %s" % _windsurfer.cost_text())
	if _race_runner != null and not _race_runner.opponents.is_empty():
		# One line for the whole fleet, not one per board.
		print("  the AI boards: %s" % _race_runner.opponents_cost_text())
	if _race_runner != null:
		print("  the race runner: %s" % _race_runner.cost_text())
	get_tree().quit()


## --measure's budget lines (FrameBudget): the main thread's frame split into the physics ticks,
## the frame's scripts, the processor's drawing and the rest (the engine, and waiting for the
## graphics card), each on average per frame; then the draw calls the processor hands the card.
## The line above it ("physics ... and the rest") is Godot's own monitor: the worst tick and the
## worst frame of each second, not an average.
func _print_frame_budget(budget: FrameBudget, frames: int, total_s: float, times_ms: Array[float], counts: Array[float]) -> void:
	var frame_ms: float = 1000.0 * total_s / frames
	var physics_ms: float = budget.physics_us / 1000.0 / frames
	var scripts_ms: float = budget.process_us / 1000.0 / frames
	var drawing_ms: float = times_ms[0] / frames
	var setup_ms: float = times_ms[1] / frames
	var rest_ms: float = frame_ms - physics_ms - scripts_ms - drawing_ms - setup_ms
	print("  the budget of a %.2f ms frame (main thread, averages): physics ticks %.2f (%.2f ticks a frame, %.2f ms a tick), the frame's scripts %.2f, the processor's drawing %.2f, its frame setup %.2f, the rest (engine, waiting) %.2f; the graphics card %.2f" % [
		frame_ms, physics_ms, float(budget.physics_ticks) / frames, budget.physics_us / 1000.0 / maxi(budget.physics_ticks, 1),
		scripts_ms, drawing_ms, setup_ms, rest_ms, times_ms[2] / frames])
	print("  drawn a frame: %.0f draw calls, %.0f objects, %.0f thousand triangles" % [
		counts[0] / frames, counts[1] / frames, counts[2] / frames / 1000.0])


## The gust patches on the water (OpenGustMap, GR2): the open water's wind drawn around the
## board, where the physics feels it. A map scene draws its own (WindRippleMap over the lake),
## so it gets none here.
func _add_open_gusts() -> void:
	if _windsurfer.sim.wind is MapWindField:
		return
	_open_gusts = OpenGustMap.new()
	_open_gusts.name = "GustPicture"
	add_child(_open_gusts)
	_open_gusts.setup()
	_open_gusts.follow(_windsurfer.sim.wind, _windsurfer.sim.telemetry.position)
	_open_gusts.put_on_water(_ocean)
	if not _user_option("check-gusts").is_empty():
		_check_open_gusts(maxi(_user_option("check-gusts").to_int(), 10))


## Every frame: the patches of the moment around the board on the screen.
func _follow_the_open_gusts(shown: WindsurferNode) -> void:
	if _open_gusts == null:
		return
	# The gusts of this PC's own wind field, which keeps the race's clock also while its board is off
	# the water (another PC's board shown here is never stepped: its field's clock stands still).
	_open_gusts.follow(_windsurfer.sim.wind, shown.sim.telemetry.position)
	_open_gusts.move_on_water(_ocean)


## --check-gusts=<frames>: switches the gust patches on at the settings' strength, waits that many
## frames (at least 10), reads the gust picture
## back from the graphics card and compares it, every 8th pixel, with WindField.velocity_at() for
## the same moment (as the picture's red channel: the wind relative to the mean, to the shader's
## contrast, halved, in 8-bit steps of 0.004). Prints the result and quits.
func _check_open_gusts(frames: int) -> void:
	const GUST_CONTRAST: float = 2.0  # open_gusts.gdshader's contrast
	var wind: WindField = _windsurfer.sim.wind
	wind.config.gusts_enabled = true
	wind.config.gust_patches = true
	wind.set_wind(wind.current_from_bearing_rad, wind.config.speed_ms())
	for i: int in frames:
		await get_tree().process_frame
	var image: Image = _open_gusts.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path("res://../.screenshots/gust_picture.png"))  # the picture itself, to look at
	var area: Rect2 = _open_gusts.area_xz
	var pixels: int = image.get_width()
	var worst: float = 0.0
	var lowest: float = INF
	var highest: float = 0.0
	for column: int in range(0, pixels, 8):
		for row: int in range(0, pixels, 8):
			var at: Vector3 = Vector3(area.position.x + (column + 0.5) / pixels * area.size.x, wind.config.reference_height_m,
				area.position.y + (row + 0.5) / pixels * area.size.y)
			var ratio: float = wind.velocity_at(at).length() / wind.speed_at_height(at.y)
			var expected: float = clampf(pow(ratio, GUST_CONTRAST) / 2.0, 0.0, 1.0)
			var drawn: float = image.get_pixel(column, row).r
			worst = maxf(worst, absf(drawn - expected))
			lowest = minf(lowest, 2.0 * drawn)
			highest = maxf(highest, 2.0 * drawn)
	print("Gust picture at %.1f s: largest difference from WindField %.4f (one 8-bit step is 0.0039); ripples x%.2f to x%.2f over %.0f m" % [
		wind.time_s, worst, lowest, highest, area.size.x])
	var near: ShaderMaterial = _ocean.near_material()
	print("The water holds: area %s, picture %s; the field: patches %s, spread %.3f, pattern %s, time %.2f s, travel %.1f m" % [near.get_shader_parameter("wind_ripple_map_area"), near.get_shader_parameter("wind_ripple_map"), wind.uses_patches(), wind.patch_spread_share(), wind.pattern(), wind.time_s, wind.travel_m])
	get_tree().quit()
