extends Node3D
## A development view of the board and the rig (plan Phase 6, "Rig visuals"). The test
## autopilot sails a beam reach for a few seconds, then the windsurfer is frozen and pictures
## are saved from cameras all around it: both sides, the bow, the stern, from above, the
## deck, close-ups of the boom and the mast foot, and the fin from under the water. It also
## prints the frame rate, the GPU time per frame and the number of draw calls.
##
## Run it through tools/screenshot.sh (which saves the last view as well):
##   tools/screenshot.sh res://dev/rig_view.tscn .screenshots/rig/view.png 600 --tack=port
## The pictures land next to that file as rig_<tack>_<view>.png. Options after the frame
## count: --tack=starboard|port (default starboard), --settle=<seconds of sailing, 6>,
## --figure=0 (hide the sailor), --views=port,bow,... (only these views), --flutter=1 (show
## the cloth with no pressure in it, flapping all over, whatever the simulation says; a value
## below 1 shows less, 0.3 is the ripple behind the mast of a sail that is nearly luffing:
## the pictures get "_luff" and the value in their name), --tint=r,g,b (the sail in a race's
## colour, as RaceRunner gives it, 0 to 1 each; the pictures get "_tint"), --gear_board=<id>,
## --gear_sail=<id>, --gear_fin=<id> (a gear page item, Game/gear/: sailed and shown as the game
## does; the pictures get "_gear").
## A gust, as a sequence (graphics overhaul, R1.2 and R1.3: the head falls away, the mast swings,
## the leech trembles): --gust=<extra kt> raises the wind by that much once the settling is over,
## over GUST_RAMP_S, and holds it; --sequence=<s,s,...> captures the views at those times after the
## gust's start (0 is the moment it starts), each time freezing the board for its pictures; the
## pictures get "_g<time>". Each capture prints the rig's drawn flex (rig_flex: ...).
## The cloth's states by the angle of attack, as sequences (R2.1: the luff and the stall show in
## motion, not in a still): --states=sheeted,eased,luffing,stalled (any of them) with
## --state_frames=<n, 4> and --state_every=<s, 0.05> (not --frames and --every: those are
## screenshot.sh's): once the settling is over the board is frozen and the sail's cloth is shaped
## from a copy of its sail with the angle of attack of each state (STATE_ALPHA_DEG; the lift
## and drag from the sail's own curves, the apparent wind kept), stepped on the simulation's clock
## for 0.6 s and then pictured `frames` times `every` seconds apart; the pictures get
## "_<state>_f<n>". The boom stays where it was (the sheet is not changed): it shows the cloth.
## The load view (R2.4): --forces=1 shows the F3 arrows, the legend and the read-out (as in the
## game); --strips=1 sails this board with the strip sail (the dev view's own copy of the configs,
## as rig_ranges.gd does; the game's switch is not touched), so the tufts at the leech show; the
## pictures get "_strips".
## The state "flip" (R2.2) is the sheeted state whose sail goes over to the other side at the first
## picture: no settling, the pictures run through the battens' flip from the bottom up (use
## --state_frames=8 --state_every=0.08 to see all of it; the boom does not swing in this view).
## A real tack or gybe (graphics overhaul wave 3, point 5: the flip in the sailing scene, the boom
## swinging): --manoeuvre=tack|gybe sails with the player's controller instead of the autopilot (the
## keys a player presses, as Game/dev/figure_view.gd and tools/matrix.sh do: Space for a tack; for a
## gybe a 0.6 s bear-away, then Space 2 s after the start), starting at --start (seconds of sailing,
## default 12); then --frames_from=<s, 0> after the start, --frame_count=<n, 16> pictures
## --frame_every=<s, 0.1> apart, each of the views; the pictures get "_<manoeuvre>_<seconds after the
## start>". Each prints the sail's side, the battens' sides and the cloth (rig_flip: ...).

const WINDSURFER_SCENE: PackedScene = preload("res://windsurfer/windsurfer.tscn")
const OCEAN_SCRIPT: Script = preload("res://world/ocean.gd")

## Camera spots in the board's axes (x starboard, y up, z aft; the bow is -z): where the eye
## is and the point it looks at, m, and the field of view, degrees.
const VIEWS: Dictionary[String, Array] = {
	"port": [Vector3(-7.5, 2.4, -0.6), Vector3(0.0, 1.8, 0.3), 50.0],
	"starboard": [Vector3(7.5, 2.4, -0.6), Vector3(0.0, 1.8, 0.3), 50.0],
	# Square to the board and level with the deck, close: the board, its wet part and the
	# sailor fill the picture (for comparing with side views of real boards).
	"port_close": [Vector3(-3.4, 0.8, 0.1), Vector3(0.0, 0.8, 0.1), 50.0],
	"starboard_close": [Vector3(3.4, 0.8, 0.1), Vector3(0.0, 0.8, 0.1), 50.0],
	# A drone above and ahead, a little to windward, looking down at the board (as Max's photo of a
	# sail fully sheeted in, 26 November 2026): where the clew ends against the board shows the sheet.
	"drone_front": [Vector3(1.2, 7.0, -3.6), Vector3(0.0, 0.5, 0.5), 45.0],
	"bow": [Vector3(0.3, 2.2, -8.5), Vector3(0.0, 1.8, 0.0), 50.0],
	"stern": [Vector3(-0.3, 2.6, 8.5), Vector3(0.0, 1.8, 0.0), 50.0],
	"above": [Vector3(0.0, 11.0, 0.6), Vector3(0.0, 0.0, 0.0), 45.0],
	"three_quarter": [Vector3(-5.0, 3.2, -5.5), Vector3(0.0, 1.7, 0.3), 50.0],
	"deck": [Vector3(0.4, 2.6, 2.4), Vector3(0.0, 0.0, -0.1), 45.0],
	"boom": [Vector3(-1.7, 2.1, -1.2), Vector3(0.3, 1.3, 0.2), 45.0],
	"mast_foot": [Vector3(-0.9, 0.75, -1.0), Vector3(0.0, 0.15, -0.1), 40.0],
	"fin": [Vector3(-1.3, -0.9, 1.6), Vector3(0.0, -0.25, 0.8), 45.0],
	# Close on the upper leech from behind, a little to leeward and above, looking along the leech:
	# the loose leech's tremble between the top battens (R1.3). Worked out from the rig's pose (see
	# _leech_spot).
	"leech": [],
	# Looking down the mast from above the masthead: the batten lines show the belly's curve.
	# The spot is worked out from the rig's pose (see _masthead_spot).
	"masthead": [],
	# The real frames' angles (graphics overhaul wave 3, track R: the game's picture next to a real
	# frame from the same angle; research/sail_from_videos.md). Written for the starboard tack (the
	# wind from starboard, the sail to port) and mirrored across on the port tack (_spot).
	# Video 07 at 7.0 s: a drone low ahead of the board, a little to windward: the whole rig, the
	# twist, the head falling off to leeward.
	"ref_ahead": [Vector3(3.0, 1.5, -7.5), Vector3(0.0, 2.35, 0.2), 38.0],
	# Video 07 at 16.5 s: very close ahead of the luff, low: the sleeve and the batten ends.
	"ref_luff": [Vector3(-1.0, 1.2, -2.4), Vector3(0.2, 2.4, 0.2), 55.0],
	# Video 14 at 53.0 s: an FPV drone behind the board and to leeward, above the boom: the whole
	# wing from behind, the leech and the head falling off.
	"ref_behind": [Vector3(-6.0, 3.3, 3.6), Vector3(-0.6, 2.6, 0.5), 44.0],
	# Video 01 at 12.6 s: a drone high on the windward side, a little ahead, looking down on the
	# windward face: the belly's curve along the battens, the head turned off.
	"ref_above": [Vector3(8.5, 8.0, -2.5), Vector3(-0.3, 2.0, 0.6), 40.0],
	# Video 01 at 12.6 to 15.0 s (the gybe): a drone high behind the board, following it: the sail let
	# go, swinging round the mast and filling on the new side. Fixed behind the board (not mirrored on
	# the port tack: the board turns under it in a manoeuvre).
	"high_behind": [Vector3(0.0, 9.0, 8.0), Vector3(0.0, 1.6, -0.6), 45.0],
}
## The angle of attack of each cloth state (--states), degrees: sheeted in (a powered reach), eased
## until the luff goes soft, luffing (under SailConfig.alpha_luff_deg) and stalled (past the strips'
## stall in the lower sail).
const STATE_ALPHA_DEG: Dictionary[String, float] = {"sheeted": 15.0, "eased": 3.5, "luffing": 0.8, "stalled": 34.0, "flip": 15.0}
## How long a state is stepped before its first picture, s.
const STATE_SETTLE_S: float = 0.6
## Views from under the water: the water is hidden for them.
const UNDERWATER_VIEWS: Array[String] = ["fin"]
## How long a gust (--gust) takes to rise to its full strength, s: a gust's front passing the rig.
const GUST_RAMP_S: float = 0.5
## The time step of a manoeuvre's run (--manoeuvre), s: the game's tick.
const MANOEUVRE_DT: float = 1.0 / 60.0

var _windsurfer: WindsurferNode
var _camera: Camera3D
var _ocean: Node3D
var _tack: String = "starboard"


func _ready() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_add_world()
	var tack: String = options.get("tack", "starboard")
	_tack = tack
	_windsurfer = WINDSURFER_SCENE.instantiate() as WindsurferNode
	# The wind blows from the West: sailing South puts it on the right (starboard tack),
	# sailing North on the left (port tack). The autopilot holds a beam reach.
	_windsurfer.start_heading_deg = 0.0 if tack == "port" else 180.0
	_windsurfer.use_autopilot = true
	var strips: bool = options.get("strips", "0") == "1"
	if strips:
		_windsurfer.own_config_copies = true
	var gear_wanted: bool = options.has("gear_board") or options.has("gear_sail") or options.has("gear_fin")
	if gear_wanted:
		_windsurfer.gear = GearChoice.from_ids(options.get("gear_board", ""), options.get("gear_sail", ""), options.get("gear_fin", ""))
		print(_windsurfer.gear.names_line())
	# Another wind speed than the default's (--wind_kt=24): the pictures get "_<speed>kt".
	if options.has("wind_kt"):
		var wind: WindConfig = (load("res://config/wind_default.tres") as WindConfig).duplicate()
		wind.speed_kt = options["wind_kt"].to_float()
		_windsurfer.wind_config = wind
	add_child(_windsurfer)
	if strips:
		_windsurfer.sim.sail_config.strip_sail = true
		_windsurfer.sim.sail.copy_config()
	# The autopilot at a push level (--push=0.5), as main.gd's --push with --autopilot=1: the
	# auto-sheet eases the sail below full push. The pictures get "_push<level>".
	if options.has("push"):
		var level: float = PushDial.level_of(options["push"])
		_windsurfer.controller.push_level = level
		_windsurfer.autopilot_push_level = level
	_ocean.call("setup", _windsurfer.sim, _camera)
	if options.get("figure", "1") == "0":
		_windsurfer.get_node("SailorFigure").visible = false
	var tinted: bool = options.has("tint")
	if tinted:
		var rgb: PackedFloat64Array = options["tint"].split_floats(",")
		_windsurfer.set_sail_colour(Color(rgb[0], rgb[1], rgb[2]))
	var views: PackedStringArray = PackedStringArray(VIEWS.keys())
	if options.has("views"):
		views = options["views"].split(",")
	var screenshot: String = options.get("screenshot", "")
	var out_dir: String = screenshot.get_base_dir() if screenshot != "" else "user://"
	var flutter: float = options.get("flutter", "0").to_float()
	var suffix: String = ("_tint" if tinted else "") + ("_gear" if gear_wanted else "") + ("_strips" if strips else "")
	if options.has("wind_kt"):
		suffix += "_%skt" % options["wind_kt"]
	if options.has("push"):
		suffix += "_push%s" % options["push"]
	if options.has("gust"):
		var times: PackedFloat64Array = options.get("sequence", "0,0.25,0.5,1,2").split_floats(",")
		_capture_gust(options.get("settle", "6").to_float(), options["gust"].to_float(), times, views, out_dir, tack, suffix)
		return
	if options.has("manoeuvre"):
		_capture_manoeuvre(options, views, out_dir, tack, suffix)
		return
	if options.has("states"):
		_capture_states(options.get("settle", "6").to_float(), options["states"].split(","), options.get("state_frames", "4").to_int(),
			options.get("state_every", "0.05").to_float(), views, out_dir, tack, suffix)
		return
	_capture_views(options.get("settle", "6").to_float(), views, out_dir, tack, flutter, suffix)


func _capture_views(settle_s: float, views: PackedStringArray, out_dir: String, tack: String, flutter: float,
		tint_suffix: String) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_place_camera(VIEWS["three_quarter"])
	await get_tree().create_timer(settle_s, true, true).timeout
	_print_performance()
	# Freeze the windsurfer where it is, so every view shows the same moment.
	_windsurfer.process_mode = Node.PROCESS_MODE_DISABLED
	var t: Telemetry = _windsurfer.telemetry()
	print("rig_view: %s tack, %.1f kt, sail side %d, boom %.0f deg, alpha %.1f deg, heel %.1f deg" % [
		tack, t.speed_kt, t.sail_side, t.sail_angle_deg, t.alpha_deg, t.heel_deg])
	print("rig_view: sheet %.2f, TWA %.0f deg, AWA %.1f deg, apparent %.1f kt, rig lean %.1f deg, rake %.1f deg" % [
		t.sheet, t.twa_deg, t.awa_deg, t.aws_kt, t.rig_lean_deg, t.rake * _windsurfer.sim.sail_config.max_rake_deg])
	_print_flex("frozen")
	var suffix: String = tint_suffix
	if flutter > 0.0:
		suffix += "_luff" if flutter == 1.0 else "_luff%.1f" % flutter
		# As RigVisuals.shape_sail does: a luffing sail loses most of its belly.
		var cloth: MeshInstance3D = (_windsurfer.get_node("Rig") as RigVisuals).sail_cloth()
		cloth.set_instance_shader_parameter("flutter", flutter)
		# The ripple behind the mast that the small flutter values showed before R2.1 (now from the
		# angle of attack, RigFlex.luff_ripple), so --flutter=0.3 still shows it.
		cloth.set_instance_shader_parameter("luff_ripple", smoothstep(0.0, 0.35, flutter))
		cloth.set_instance_shader_parameter("camber", RigVisuals.drawn_camber(_windsurfer.sim.sail_config) * (1.0 - 0.6 * flutter))
	for view: String in views:
		if not VIEWS.has(view):
			push_warning("rig_view: no view called '%s'." % view)
			continue
		_ocean.visible = not UNDERWATER_VIEWS.has(view)
		_place_camera(_spot(view))
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var path: String = out_dir.path_join("rig_%s_%s%s.png" % [tack, view, suffix])
		get_viewport().get_texture().get_image().save_png(path)
		print("rig_view: saved ", path)
	print("rig_view: done")


## The gust's sequence (--gust, --sequence): sails `settle_s`, then raises the wind by `extra_kt`
## over GUST_RAMP_S and captures the views at each of `times` (s after the gust's start).
func _capture_gust(settle_s: float, extra_kt: float, times: PackedFloat64Array, views: PackedStringArray, out_dir: String,
		tack: String, suffix: String) -> void:
	_place_camera(VIEWS["three_quarter"])
	await get_tree().create_timer(settle_s, true, true).timeout
	var sim: WindsurferSim = _windsurfer.sim
	var from_rad: float = deg_to_rad(sim.wind_config.from_bearing_deg)
	var base_ms: float = sim.wind_config.speed_kt * SimMath.KNOT_MS
	var start_s: float = sim.time_s
	print("rig_view: gust of %+.1f kt on %.1f kt at %.2f s" % [extra_kt, sim.wind_config.speed_kt, start_s])
	for at_s: float in times:
		while sim.time_s < start_s + at_s:
			var share: float = clampf((sim.time_s - start_s) / GUST_RAMP_S, 0.0, 1.0)
			sim.wind.set_wind(from_rad, base_ms + share * extra_kt * SimMath.KNOT_MS)
			await get_tree().physics_frame
		_windsurfer.process_mode = Node.PROCESS_MODE_DISABLED
		_print_flex("%+.2f s" % at_s)
		for view: String in views:
			if not VIEWS.has(view):
				continue
			_ocean.visible = not UNDERWATER_VIEWS.has(view)
			_place_camera(_spot(view))
			for i: int in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path: String = out_dir.path_join("rig_%s_%s%s_g%.2f.png" % [tack, view, suffix, at_s])
			get_viewport().get_texture().get_image().save_png(path)
			print("rig_view: saved ", path)
		_windsurfer.process_mode = Node.PROCESS_MODE_INHERIT
	print("rig_view: done")


## The cloth's states (--states): the board frozen, its sail copied with each state's angle of
## attack, the cloth shaped from the copy on the simulation's clock, `frames` pictures `every_s`
## apart per view.
func _capture_states(settle_s: float, states: PackedStringArray, frames: int, every_s: float, views: PackedStringArray,
		out_dir: String, tack: String, suffix: String) -> void:
	_place_camera(VIEWS["three_quarter"])
	await get_tree().create_timer(settle_s, true, true).timeout
	_windsurfer.process_mode = Node.PROCESS_MODE_DISABLED
	var sim: WindsurferSim = _windsurfer.sim
	var rig: RigVisuals = _windsurfer.get_node("Rig") as RigVisuals
	var clock_s: float = sim.time_s
	for state: String in states:
		if not STATE_ALPHA_DEG.has(state):
			push_warning("rig_view: no state called '%s'." % state)
			continue
		var sail: SailModel = _state_sail(sim, STATE_ALPHA_DEG[state])
		clock_s += 2.0  # a jump: the cloth takes the state's shape at once, then moves on the clock
		rig.shape_sail(sail, clock_s, sim.air_density_kg_m3)
		if state == "flip":
			sail.sail_side = -sail.sail_side
		else:
			for i: int in roundi(STATE_SETTLE_S * 60.0):
				clock_s += 1.0 / 60.0
				rig.shape_sail(sail, clock_s, sim.air_density_kg_m3)
		print("rig_state: %s alpha %.1f deg, cl %.2f, cd %.2f | luff ripple %.2f, hollow %.2f, flutter %.2f, stall %.2f/%.2f/%.2f, belly %.4f" % [
			state, STATE_ALPHA_DEG[state], sail.cl, sail.cd, rig.cloth_value("luff_ripple"), rig.cloth_value("luff_hollow"),
			rig.cloth_value("flutter"), rig.cloth_value("stall_low"), rig.cloth_value("stall_mid"), rig.cloth_value("stall_high"),
			rig.cloth_value("camber")])
		for frame: int in frames:
			for view: String in views:
				if not VIEWS.has(view):
					continue
				_ocean.visible = not UNDERWATER_VIEWS.has(view)
				_place_camera(_spot(view))
				for k: int in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var path: String = out_dir.path_join("rig_%s_%s%s_%s_f%d.png" % [tack, view, suffix, state, frame])
				get_viewport().get_texture().get_image().save_png(path)
				print("rig_view: saved ", path)
			if state == "flip":
				print("rig_state: flip frame %d, battens' sides (lowest first) %s" % [frame, rig.batten_sides()])
			for i: int in maxi(1, roundi(every_s * 60.0)):
				clock_s += 1.0 / 60.0
				rig.shape_sail(sail, clock_s, sim.air_density_kg_m3)
	print("rig_view: done")


## A real tack or gybe (--manoeuvre): the windsurfer stepped here tick by tick as the game does
## (WindsurferNode.sail, step_physics, after_step), with the player's keys; pictures of the views at
## the frames' times. The camera stays in the board's axes, so the rig's swing shows against the board.
func _capture_manoeuvre(options: Dictionary[String, String], views: PackedStringArray, out_dir: String, tack: String,
		suffix: String) -> void:
	var manoeuvre: String = options["manoeuvre"]
	var start_s: float = options.get("start", "12").to_float()
	var frames_from_s: float = options.get("frames_from", "0").to_float()
	var count: int = options.get("frame_count", "16").to_int()
	var every_s: float = options.get("frame_every", "0.1").to_float()
	_windsurfer.use_autopilot = false
	_windsurfer.set_physics_process(false)
	get_tree().physics_interpolation = false
	var sim: WindsurferSim = _windsurfer.sim
	var rig: RigVisuals = _windsurfer.get_node("Rig") as RigVisuals
	for frame: int in count:
		var at_s: float = start_s + frames_from_s + every_s * frame
		while sim.time_s < at_s - 0.5 * MANOEUVRE_DT:
			_press_keys(manoeuvre, sim.time_s, start_s, tack)
			_windsurfer.sail(MANOEUVRE_DT)
			_windsurfer.step_physics(MANOEUVRE_DT)
			_windsurfer.after_step()
		var t: Telemetry = _windsurfer.telemetry()
		print("rig_flip: %s %+.2f s  sail side %d, boom %.0f deg, alpha %.1f deg, %.1f kt | belly %.2f, battens %s, flutter %.2f, luff %.2f/%.2f, camber %.3f" % [
			manoeuvre, sim.time_s - start_s, t.sail_side, t.sail_angle_deg, t.alpha_deg, t.speed_kt, rig.cloth_value("belly_side"),
			rig.batten_sides(), rig.cloth_value("flutter"), rig.cloth_value("luff_ripple"), rig.cloth_value("luff_hollow"),
			rig.cloth_value("camber")])
		for view: String in views:
			if not VIEWS.has(view):
				continue
			_ocean.visible = not UNDERWATER_VIEWS.has(view)
			_place_camera(_spot(view))
			for k: int in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var path: String = out_dir.path_join("rig_%s_%s%s_%s_%.2f.png" % [tack, view, suffix, manoeuvre, sim.time_s - start_s])
			get_viewport().get_texture().get_image().save_png(path)
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	print("rig_view: done")


## The keys a player would press for a manoeuvre (as figure_view.gd and tools/matrix.sh): Space for a
## tack at the start; for a gybe a short bear-away first (away from the wind: to port on the starboard
## tack), then Space 2 s after the start.
func _press_keys(manoeuvre: String, now: float, start_s: float, tack: String) -> void:
	var space_s: float = start_s if manoeuvre == "tack" else start_s + 2.0
	if manoeuvre == "gybe":
		if now >= start_s and now < start_s + 0.6:
			Input.action_press("steer_left" if tack != "port" else "steer_right")
		else:
			Input.action_release("steer_left")
			Input.action_release("steer_right")
	if now >= space_s and now < space_s + 0.1:
		Input.action_press("tack")
	else:
		Input.action_release("tack")


## A copy of the simulation's sail at another angle of attack: its side and apparent wind kept, the
## lift and drag coefficients from the sail's own curves at that angle, the lift from them.
func _state_sail(sim: WindsurferSim, alpha_deg: float) -> SailModel:
	var sail: SailModel = SailModel.new(sim.sail_config)
	sail.sail_side = sim.sail.sail_side
	sail.aws_ms = sim.sail.aws_ms
	sail.alpha_rad = deg_to_rad(alpha_deg)
	var q_pa: float = 0.5 * sim.air_density_kg_m3 * sail.aws_ms * sail.aws_ms
	sail.cl = sail.lift_coefficient(sail.alpha_rad, q_pa)
	sail.cd = sail.drag_coefficient(sail.cl, sail.alpha_rad, q_pa)
	sail.lift_n = q_pa * sim.sail_config.area_m2 * sail.cl
	sail.is_luffing = absf(alpha_deg) < sim.sail_config.alpha_luff_deg
	return sail


## The rig's drawn flex now (RigFlex), with the sail's load, for the record of a sequence.
func _print_flex(label: String) -> void:
	var rig: RigVisuals = _windsurfer.get_node("Rig") as RigVisuals
	var flex: RigFlex = rig.flex()
	var sail: SailModel = _windsurfer.sim.sail
	print("rig_flex: %s  head twist %.1f deg, mast to leeward %.3f m, leech open %.2f, slack %.2f | aws %.1f m/s, alpha %.1f deg, lift %.0f N" % [
		label, rad_to_deg(flex.head_twist_rad), flex.mast_lee_m, rig.cloth_value("leech_open"), rig.cloth_value("leech_slack"),
		sail.aws_ms, rad_to_deg(sail.alpha_rad), sail.lift_n])


## Puts the camera at a view's spot, in the board's axes, keeping the picture level.
func _place_camera(spot: Array) -> void:
	var board: Transform3D = _windsurfer.global_transform
	var eye: Vector3 = board * (spot[0] as Vector3)
	var target: Vector3 = board * (spot[1] as Vector3)
	_camera.fov = spot[2] as float
	_camera.global_transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
	_camera.reset_physics_interpolation()


## A view's camera spot: the fixed ones, or the ones worked out from the rig's pose. The real
## frames' views ("ref_...") are written for the starboard tack and mirrored on the port tack.
func _spot(view: String) -> Array:
	if view == "masthead":
		return _masthead_spot()
	if view == "leech":
		return _leech_spot()
	if view.begins_with("ref_") and _tack == "port":
		var eye: Vector3 = VIEWS[view][0]
		var target: Vector3 = VIEWS[view][1]
		return [Vector3(-eye.x, eye.y, eye.z), Vector3(-target.x, target.y, target.z), VIEWS[view][2]]
	return VIEWS[view]


## Behind the upper leech, to leeward and above, looking along it toward the luff, in the board's
## axes: from the sail's own frame (x along the boom, y up the mast, z across, the belly's side).
func _leech_spot() -> Array:
	var rig: RigVisuals = _windsurfer.get_node("Rig") as RigVisuals
	var sail: Node3D = rig.get_node("Sail") as Node3D
	var lee: float = signf(rig.cloth_value("belly_side"))
	var to_board: Transform3D = rig.transform * sail.transform
	return [to_board * Vector3(3.6, 5.6, 1.4 * lee), to_board * Vector3(1.0, 4.3, 0.0), 26.0]


## Above the masthead, looking down the mast to the boom, in the board's axes.
func _masthead_spot() -> Array:
	var sail: Node3D = _windsurfer.get_node("Rig/Sail") as Node3D
	var mast_dir: Vector3 = sail.transform.basis.y.normalized()
	var foot: Vector3 = sail.transform.origin
	return [foot + mast_dir * 8.0 + Vector3(0.0, 0.0, -0.8), foot + mast_dir * 1.4 + Vector3(0.0, 0.0, 0.8), 40.0]


func _print_performance() -> void:
	var viewport: RID = get_viewport().get_viewport_rid()
	print("rig_view: %.0f fps, GPU %.2f ms and CPU %.2f ms per frame, %d draw calls, %d objects, %d primitives" % [
		Engine.get_frames_per_second(),
		RenderingServer.viewport_get_measured_render_time_gpu(viewport),
		RenderingServer.viewport_get_measured_render_time_cpu(viewport),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


## The sky, the sun (with shadows), the camera and the water, as in the main scene.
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

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	add_child(sun)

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
