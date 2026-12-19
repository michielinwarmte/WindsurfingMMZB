extends SceneTree
## The stance probe: the one ruler for the sailor's stance (graphics overhaul round 2, rule 2). Builder and
## reviewer measure with this file, so their numbers agree. It began as the round 1 reviewer's probe
## (.sim_output/review/sailor_m3_r1/probe.gd in the lead's folder).
##
## It sails the windsurfer headless the way Game/dev/figure_view.gd does (windsurfer.tscn, its node's
## sail(), step_physics() and after_step() every 1/60 s, the wind from the West, open water) and prints the
## figure's joints at chosen moments. Every angle is given twice:
##   - in space (the skeleton's own joints, board axes), and
##   - as seen in the side picture: the joints projected through figure_view's "side" camera (from windward
##     at the water, about 50 degrees off the bow, as video 08 at 3.0 s). The videos' targets were measured
##     in the picture (research/stance_from_videos.md, line 16), so the targets are judged on these.
##
## Run it (from the repo root; no window opens):
##   tools/godot.sh --headless --no-header --path Game -s res://../tools/graphics/stance_probe.gd -- [options]
## or with the Godot path:
##   "$GODOT" --headless --no-header --path Game -s "$(pwd)/tools/graphics/stance_probe.gd" -- [options]
## Options:
##   --wind=18                  wind speed (kt at 10 m)
##   --tack=starboard           or port
##   --twa=90                   the wind angle the autopilot holds (the player's controller holds its start heading)
##   --controller=autopilot     or fleet: a board built and steered as the race's AI boards are (RaceRunner: own config
##                              copies, a PlayerController with AiHands that hold --twa); or player: the player's own controller sailing hands-off (no key pressed it holds
##                              its heading, player_controller.gd hold_heading), at main.gd's starting push 0.75,
##                              as res://main.tscn without --autopilot=1
##   --times=20                 moments to print (simulation seconds), comma-separated
##   --table=1                  one short row per moment instead of the long print (the reports' tables)
##   --seat=search              round 2's seat worked out from the boom (FigureSkeleton.seat_from_search; off in
##                              the game, which keeps round 1's hand-tuned seat)
##   --ceiling=1                round 2's ceiling held hard (FigureSkeleton.ceiling_hold; off in the game)
##   --manoeuvre=gybe           or tack: the player's controller presses the keys as figure_view does (start 25 s)
##                              and the probe tracks every tick: each joint's worst move per tick, the hands'
##                              worst height over the eyes, the hips' worst distance from the physics' body
##   --gusts=1                  the wind config's gusts on (the reach with gusts)
##   --cost=1                   also the time the board's picture takes a tick (after_step), averaged over the run
##   --every=0.5                with --manoeuvre: also print the hands, the eyes and the hips every this many seconds
##   --sail.<field>=<n>         physics numbers set from the command line as main.tscn takes them (PhysicsOverrides:
##                              --sim., --sail., --fin., --sailor.), for example the raked rig of track P's study:
##                              --sail.strip_sail=1 --sail.max_rake_deg=40. The game's defaults do not change
##   --gear_board=<id> --gear_sail=<id> --gear_fin=<id>
##                              a gear page item as the game builds it (the node's gear: GearChoice.sim_with() in its
##                              _ready(), as main.gd sets the player's gear and RaceRunner a persona's; as
##                              Game/dev/yaw_budget.gd takes them); an unknown or missing id gives that kind's default;
##                              the --sail. and --fin. overrides then change that gear's sail and fin
##   --score=1                  the scoreboard's line (tools/stance/scoreboard.py): "SCORE key=value ..." with the MEDIAN of
##                              each number over every tick from --score_from (15 s) to the last of --times: the
##                              side-picture numbers of _measure() plus the physics' numbers (rake, lean, the body
##                              point, the hang angle, the arm gap, speed, wet length, heel). The arm gap's definition
##                              is _arm_gap() and Documentation/reports/stance/baseline.md
##   --view_yaw=40,55           the side picture again at the videos' own camera angle(s): degrees off square toward the bow
##                              (the videos' side frames were not filmed square: 08 about 40, 05 about 55, lower bounds,
##                              videos_stance.md). Every number of the square side picture is then also given with the suffix
##                              _y<deg> (p_hang_com_deg_y40 ...), plus the boom as a share of the sailor's height
##                              (p_boom_share_y40) and the hips out from the front ankle (p_hips_out_front_y40). The elbows and the
##                              arm to trunk of those pictures are PICTURE angles (the videos' are); the 3D ones stay as
##                              p_elbow_f and p_arm_to_trunk_deg. Without it nothing is added
##   --view_side=windward       the camera's side: windward (as the frames show it) or leeward
##   --stance.<field>=<n>       the stance plan's switches (StanceCandidate, PHYSICS_SPEC.md 17.20), as in the game: on
##                              every board and the player's controller (StanceCandidate.active() reads the command
##                              line when the first board is made)

const DT: float = 1.0 / 60.0
## main.gd's starting push for the player (DEFAULT_PUSH_LEVEL).
const PLAYER_PUSH_LEVEL: float = 0.75
## figure_view.gd's "side" view, in the board's level axes ("windward" x flipped to the sailor's side).
const SIDE_MIDDLE: Vector3 = Vector3(0.6, 0.85, 0.4)
const SIDE_OFFSET: Vector3 = Vector3(3.6, -0.4, -3.0)

var _ws: WindsurferNode
var _opts: Dictionary = {}
var _done: bool = false
var _cost_usec: int = 0
var _cost_ticks: int = 0
## The fleet controller's hands (--controller=fleet): they hold the wind angle --twa as an AI skipper's hands do
## (LearnedSkipper.steer_toward_twa, the stick RaceSkipper's scripted and learned skippers use), the sheet left to the
## controller's auto-sheet, the push at main.gd's 0.75 (estimate: a skipper's own push varies).
var _hands: AiHands = null
var _tack: float = 1.0
var _twa: float = 90.0
## The scoreboard's samples (--score=1): each key's value of every tick from --score_from.
var _score: Dictionary = {}

## The arm gap's definition (the same words in Documentation/reports/stance/baseline.md). Drillis and Contini 1966
## (Biomechanics of human body segments, the standard segment table): shoulder (acromion) height 0.818 of the
## stature, upper arm 0.186, forearm 0.146, hand 0.108. For the sailor's height (SailorConfig.height_m, 1.75 m):
## the shoulders' middle is 1.43 m up the line from the feet's middle through the physics' body point; the arm
## to the wrist is 0.58 m, to the fingertips 0.68 m; ARM_REACH_M 0.62 m is the arm to the grip on the boom
## (the wrist and 0.04 m of the hand: the boom is gripped at the fingers' base). The gap is the distance from the
## shoulders' middle to the hands' middle (the grip on the boom: hand_grip_m along it at boom_height_m, the
## physics' own point sim.hand_grip_body, moved onto the wishbone's windward arm, where the hands hold it: the game's
## own RigVisuals.windward_arm_offset(), 0.285 m out, lean- and sail-side-aware) minus the reach: positive = the hands are further than
## the arms reach. Without the arm's 0.285 m the player's gap reads +0.79 m instead of +0.56 m.
const SHOULDER_HEIGHT_SHARE: float = 0.818
const ARM_REACH_M: float = 0.62
## The video measure's height scale: the ankle-knee-hip-shoulder-eye path is 0.897 of the stature (video_stance.py).
## Source: Drillis and Contini 1966 shares of stature: eye height 0.936 minus ankle height 0.039 = 0.897 (the chain
## taken as straight; video_stance.py uses the same number, so the cm of both are alike).
const EYE_CHAIN_SHARE: float = 0.897
## The numbers a --view_yaw picture adds to the score line (each with its _y<deg> suffix).
const VIEW_KEYS: Array[String] = ["p_hang_com_deg", "p_trunk", "p_hip_f", "p_hip_b", "p_knee_f", "p_knee_b", "p_hips_up_leg", "p_hips_out_leg", "p_hips_out_front",
		"p_elbow_f", "p_elbow_b", "p_arm_to_trunk_deg", "p_hands_over_eyes_deck_cm", "p_hands_over_eyes_body_cm", "p_hands_over_shoulders_torso", "p_boom_share"]


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var p: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			_opts[p[0]] = p[1]
	var twa: float = float(_opts.get("twa", "90"))
	var port: bool = _opts.get("tack", "starboard") == "port"
	FigureSkeleton.seat_from_search = _opts.get("seat", "round1") == "search"
	FigureSkeleton.seat_anchored = _opts.get("seat", "round1") == "anchored"
	FigureSkeleton.ceiling_hold = _opts.get("ceiling", "0") == "1"
	var ws: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	ws.start_heading_deg = 270.0 + twa if port else 270.0 - twa
	ws.autopilot_twa_deg = twa
	# A manoeuvre is sailed by the player's controller (the keys); --manoeuvre=reach presses none and keeps
	# --controller's choice (the reach tracked tick by tick, with --gusts=1 the gusts).
	var manoeuvre_keys: bool = _opts.has("manoeuvre") and _opts["manoeuvre"] != "reach"
	var controller_name: String = _opts.get("controller", "autopilot")
	ws.use_autopilot = not manoeuvre_keys and controller_name == "autopilot"
	if controller_name == "fleet":
		# A board built as RaceRunner builds an AI board (race_runner.gd, the opponents): its own config copies, the
		# controller with AiHands on it (steered below by _tick), no autopilot.
		ws.own_config_copies = true
		ws.stepped_by_runner = true
	ws.detailed_sailor = true
	ws.gear = _gear()
	if ws.gear != null:
		print("gear: " + ws.gear.names_line())
	for line: String in StanceCandidate.command_line_lines():
		print("stance (every board): ", line)
	root.add_child(ws)
	if controller_name == "fleet":
		_hands = AiHands.new()
		_hands.push = PLAYER_PUSH_LEVEL
		ws.hands = _hands
		ws.controller.hands = _hands
		_tack = -1.0 if port else 1.0
		_twa = twa
	_ws = ws


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var ws: WindsurferNode = _ws
	ws.set_physics_process(false)
	var sim: WindsurferSim = ws.sim
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = float(_opts.get("wind", "18"))
	if _opts.get("gusts", "0") == "1":
		sim.wind_config.gusts_enabled = true
	sim.wind = WindField.new(sim.wind_config)
	ws.reset()
	# Physics overrides, as main.gd hands them to the player's board.
	var options: Dictionary[String, String] = {}
	for key: Variant in _opts:
		options[String(key)] = String(_opts[key])
	ws.physics_overrides = PhysicsOverrides.pick(options)
	for line: String in PhysicsOverrides.apply(sim, ws.physics_overrides):
		print("override: ", line)
	if _opts.get("controller", "autopilot") == "player":
		ws.controller.push_level = PLAYER_PUSH_LEVEL
	if _opts.has("manoeuvre"):
		_track(String(_opts["manoeuvre"]), _opts.get("tack", "starboard") == "port")
		quit(0)
		return true
	if _opts.get("table", "0") == "1":
		print(_table_header())
	for t_text: String in String(_opts.get("times", "20")).split(","):
		var until_s: float = float(t_text)
		while sim.time_s < until_s - 0.5 * DT:
			_tick()
			if _opts.get("score", "0") == "1" and sim.time_s >= float(_opts.get("score_from", "15")):
				_collect_score()
		if _opts.get("table", "0") == "1":
			print(_table_row(until_s))
		else:
			_print_pose(until_s)
	if _opts.get("score", "0") == "1":
		_print_score()
	if _opts.get("cost", "0") == "1" and _cost_ticks > 0:
		print("cost: the board's picture (after_step) %.4f ms a tick over %d ticks" % [_cost_usec / 1000.0 / _cost_ticks, _cost_ticks])
	quit(0)
	return true


## The gear of --gear_board=, --gear_sail= and --gear_fin= (GearChoice.from_ids(): a missing id gives that kind's
## default); null without any of them: the default gear of Game/config/, as the AI fleet's boards sail.
func _gear() -> GearChoice:
	var board_id: String = String(_opts.get("gear_board", ""))
	var sail_id: String = String(_opts.get("gear_sail", ""))
	var fin_id: String = String(_opts.get("gear_fin", ""))
	if board_id == "" and sail_id == "" and fin_id == "":
		return null
	return GearChoice.from_ids(board_id, sail_id, fin_id)


## One tick of the game's own loop (WindsurferNode._physics_process), the picture's part timed.
func _tick() -> void:
	if _hands != null:
		_hands.steer = LearnedSkipper.steer_toward_twa(_ws.sim.telemetry.twa_deg, _tack, _twa)
	_ws.sail(DT)
	_ws.step_physics(DT)
	var start: int = Time.get_ticks_usec()
	_ws.after_step()
	_cost_usec += Time.get_ticks_usec() - start
	_cost_ticks += 1


func _figure() -> FigureSkeleton:
	return (_ws.find_child("SailorFigure", true, false) as SailorFigure).skeleton


## The stance's numbers at this moment: in space and in the side picture.
func _measure() -> Dictionary:
	var fig: FigureSkeleton = _figure()
	var sim: WindsurferSim = _ws.sim
	var front: int = fig.front_side()
	var back: int = 1 - front
	var m: Dictionary = {}
	var hands_mid: Vector3 = 0.5 * (fig.hands[0] + fig.hands[1])
	var sh_mid: Vector3 = 0.5 * (fig.shoulders[0] + fig.shoulders[1])
	var hip_mid: Vector3 = 0.5 * (fig.hips[0] + fig.hips[1])
	var ank_mid: Vector3 = 0.5 * (fig.ankles[0] + fig.ankles[1])
	var leg: float = fig.thigh_m + fig.shin_m
	m["speed_kt"] = sim.telemetry.speed_ms / SimMath.KNOT_MS
	m["lean"] = sim.lean
	m["hooked"] = fig.hooked
	# The ceiling: the higher hand against the eyes (the head's middle), along the true vertical.
	m["hand_over_eyes_m"] = fig.hands_over_eyes_m()
	m["hands_mid_minus_head_m"] = hands_mid.y - fig.head.y
	m["hips_up_leg"] = (hip_mid.y - ank_mid.y) / leg
	m["hips_out_leg"] = Vector2(hip_mid.x - ank_mid.x, hip_mid.z - ank_mid.z).length() / leg
	m["trunk_deg"] = rad_to_deg((sh_mid - hip_mid).angle_to(Vector3.UP))
	m["hip_f"] = _angle_3d(fig.shoulders[front], fig.hips[front], fig.knees[front])
	m["hip_b"] = _angle_3d(fig.shoulders[back], fig.hips[back], fig.knees[back])
	m["knee_f"] = _angle_3d(fig.hips[front], fig.knees[front], fig.ankles[front])
	m["knee_b"] = _angle_3d(fig.hips[back], fig.knees[back], fig.ankles[back])
	m["elbow_f"] = _angle_3d(fig.shoulders[front], fig.elbows[front], fig.wrists[front])
	m["elbow_b"] = _angle_3d(fig.shoulders[back], fig.elbows[back], fig.wrists[back])
	m["loop_m"] = fig.hook.distance_to(0.5 * (fig.harness_line_ends[0] + fig.harness_line_ends[1])) if fig.hooked else 0.0
	m["hips_off_com_m"] = fig.pelvis_offset_m
	# The rig as drawn: the mast's rake seen from the side, its lean to windward seen from ahead, the boom's height
	# at the hands over the deck at the feet (FigureSkeleton.stance_values()).
	var sv: Dictionary[String, float] = fig.stance_values()
	m["rake_deg"] = sv["mast_rake_deg"]
	m["lean_deg"] = sv["mast_lean_deg"]
	m["boom_m"] = sv["boom_above_deck_m"]
	# The square picture (what the videos' side frames show) and, for reference, the old camera's.
	_picture_numbers(m, fig, sim, _side_square(), "")
	_picture_numbers(m, fig, sim, _side_projector(fig), "_cam50")
	for yaw_text: String in String(_opts.get("view_yaw", "")).split(",", false):
		_picture_numbers(m, fig, sim, _side_yawed(fig, float(yaw_text)), _yaw_suffix(yaw_text))
	return m


## The suffix of a --view_yaw picture's keys: "40" gives "_y40", "37.5" gives "_y37.5".
static func _yaw_suffix(yaw_text: String) -> String:
	return "_y" + ("%.2f" % float(yaw_text)).rstrip("0").rstrip(".")


func _view_yaws() -> PackedStringArray:
	return String(_opts.get("view_yaw", "")).split(",", false)


## The side picture at the videos' camera angle: orthographic, the camera `yaw` degrees off square toward the bow, on the
## windward side (or leeward with --view_side=leeward), level. The picture's horizontal is aft x cos(yaw) + the camera's
## side x sin(yaw) (videos_stance.md, "The side frames' camera angle"); aft is the board's +z, windward the side the
## sailor hangs to (-facing_side), as _side_projector takes it. yaw 0 is _side_square().
func _side_yawed(fig: FigureSkeleton, yaw_deg: float) -> Callable:
	var windward: float = -signf(fig.facing_side) if fig.facing_side != 0.0 else 1.0
	var camera_side: float = windward if _opts.get("view_side", "windward") != "leeward" else -windward
	var c: float = cos(deg_to_rad(yaw_deg))
	var s: float = sin(deg_to_rad(yaw_deg))
	return func(p: Vector3) -> Vector2:
		return Vector2(p.z * c + camera_side * p.x * s, p.y)


## The picture numbers through one projector: `at` maps a board-axes point to the image plane (y up); `suffix` is
## "" for the square picture (compared with the videos) and "_cam50" for the old camera's. The elbows and the arm to
## the trunk are the skeleton's true 3D angles in the square picture (a picture foreshortens them).
func _picture_numbers(m: Dictionary, fig: FigureSkeleton, sim: WindsurferSim, at: Callable, suffix: String) -> void:
	var front: int = fig.front_side()
	var back: int = 1 - front
	var s_sh: Vector2 = 0.5 * ((at.call(fig.shoulders[0]) as Vector2) + (at.call(fig.shoulders[1]) as Vector2))
	var s_hip: Vector2 = 0.5 * ((at.call(fig.hips[0]) as Vector2) + (at.call(fig.hips[1]) as Vector2))
	var s_ank: Vector2 = 0.5 * ((at.call(fig.ankles[0]) as Vector2) + (at.call(fig.ankles[1]) as Vector2))
	var s_wr: Vector2 = 0.5 * ((at.call(fig.wrists[0]) as Vector2) + (at.call(fig.wrists[1]) as Vector2))
	var s_leg: float = 0.0
	for side: int in 2:
		s_leg += 0.5 * ((at.call(fig.hips[side]) as Vector2).distance_to(at.call(fig.knees[side])) + (at.call(fig.knees[side]) as Vector2).distance_to(at.call(fig.ankles[side])))
	var trunk: Vector2 = s_sh - s_hip
	m["p_trunk" + suffix] = rad_to_deg(atan2(absf(trunk.x), trunk.y))
	m["p_hips_up_leg" + suffix] = (s_hip.y - s_ank.y) / s_leg
	m["p_hips_out_leg" + suffix] = absf(s_hip.x - s_ank.x) / s_leg
	m["p_hip_f" + suffix] = _angle_2d(at.call(fig.shoulders[front]), at.call(fig.hips[front]), at.call(fig.knees[front]))
	m["p_hip_b" + suffix] = _angle_2d(at.call(fig.shoulders[back]), at.call(fig.hips[back]), at.call(fig.knees[back]))
	m["p_knee_f" + suffix] = _angle_2d(at.call(fig.hips[front]), at.call(fig.knees[front]), at.call(fig.ankles[front]))
	m["p_knee_b" + suffix] = _angle_2d(at.call(fig.hips[back]), at.call(fig.knees[back]), at.call(fig.ankles[back]))
	m["p_elbow_f" + suffix] = _angle_2d(at.call(fig.shoulders[front]), at.call(fig.elbows[front]), at.call(fig.wrists[front]))
	m["p_elbow_b" + suffix] = _angle_2d(at.call(fig.shoulders[back]), at.call(fig.elbows[back]), at.call(fig.wrists[back]))
	m["p_hands_over_shoulders_torso" + suffix] = (s_wr.y - s_sh.y) / maxf(trunk.length(), 1e-4)
	# The three columns measured as tools/stance/video_stance.py measures the video frames (Documentation/reports/stance/
	# videos_stance.md): the deck's line is the board's aft axis through the front ankle, seen in the picture.
	var s_ank_f: Vector2 = at.call(fig.ankles[front])
	var s_knee_f: Vector2 = at.call(fig.knees[front])
	var s_hip_f: Vector2 = at.call(fig.hips[front])
	var s_hands: Vector2 = 0.5 * ((at.call(fig.hands[0]) as Vector2) + (at.call(fig.hands[1]) as Vector2))
	var s_eye: Vector2 = at.call(fig.head)
	var deck_t: Vector2 = ((at.call(fig.ankles[front] + Vector3(0.0, 0.0, 1.0)) as Vector2) - s_ank_f).normalized()
	if deck_t.dot(s_sh - s_ank_f) < 0.0:
		deck_t = -deck_t
	var deck_n: Vector2 = Vector2(-deck_t.y, deck_t.x)
	if deck_n.y < 0.0:
		deck_n = -deck_n
	# (1) the hang in the side picture: the front ankle to the body's centre of mass (the physics' body point, in the
	# picture), from the deck's normal, + toward the sailor's side.
	var com_body: Vector3 = SimMath.to_body(sim.body.basis, sim.sailor.position - sim.body.origin_world())
	var s_com: Vector2 = at.call(com_body)
	var to_com: Vector2 = s_com - s_ank_f
	m["p_hang_com_deg" + suffix] = rad_to_deg(atan2(to_com.dot(deck_t), to_com.dot(deck_n)))
	# (2) the arm to the trunk: the angle at the shoulders' middle, hips' middle to hands' middle.
	m["p_arm_to_trunk_deg" + suffix] = _angle_2d(s_hip, s_sh, s_hands)
	# (3) the hands over the eyes along the trunk's axis (hips to shoulders), in cm at 1.75 m: the height in the picture
	# is the front leg's ankle-knee-hip path plus hips to shoulders plus shoulders to the head, divided by 0.897.
	var path: float = s_ank_f.distance_to(s_knee_f) + s_knee_f.distance_to(s_hip_f) + s_hip_f.distance_to(s_sh) + s_sh.distance_to(s_eye)
	var cm_per_unit: float = 100.0 * 1.75 / (path / EYE_CHAIN_SHARE)
	var axis: Vector2 = trunk.normalized()
	m["p_hands_over_eyes_deck_cm" + suffix] = (deck_n.dot(s_hands) - deck_n.dot(s_eye)) * cm_per_unit
	m["p_hands_over_eyes_body_cm" + suffix] = (axis.dot(s_hands - s_sh) - axis.dot(s_eye - s_sh)) * cm_per_unit
	# The boom's height over the deck (the hands' middle above the deck line at the front ankle, as the videos' deck mark) as a
	# share of the sailor's height in the picture, and the hips out from the FRONT ankle over the front leg's length (the
	# videos' own "hips out (leg)").
	m["p_boom_share" + suffix] = deck_n.dot(s_hands - s_ank_f) / (path / EYE_CHAIN_SHARE)
	var front_leg: float = s_ank_f.distance_to(s_knee_f) + s_knee_f.distance_to(s_hip_f)
	m["p_hips_out_front" + suffix] = absf(deck_t.dot(s_hip - s_ank_f)) / front_leg
	if suffix == "":
		m["p_elbow_f"] = m["elbow_f"]
		m["p_elbow_b"] = m["elbow_b"]
		var sh3: Vector3 = 0.5 * (fig.shoulders[0] + fig.shoulders[1])
		m["p_arm_to_trunk_deg"] = _angle_3d(0.5 * (fig.hips[0] + fig.hips[1]), sh3, 0.5 * (fig.hands[0] + fig.hands[1]))


## The square side picture: orthographic along the board's own sideways axis (x), the deck line the board's fore-and-aft
## axis (z) running across the picture, up (y) up. Points are in board axes, as the skeleton's are.
func _side_square() -> Callable:
	return func(p: Vector3) -> Vector2:
		return Vector2(p.z, p.y)


## The old picture, "cam50": a point of the skeleton (board axes) to the side picture (image plane, y up), through figure_view's
## "side" camera, which is level (the board's heading only) and aimed at a fixed place by the board.
func _side_projector(fig: FigureSkeleton) -> Callable:
	var board: Transform3D = _ws.global_transform
	var windward: float = -signf(fig.facing_side) if fig.facing_side != 0.0 else 1.0
	var middle: Vector3 = Vector3(SIDE_MIDDLE.x * windward, SIDE_MIDDLE.y, SIDE_MIDDLE.z)
	var offset: Vector3 = Vector3(SIDE_OFFSET.x * windward, SIDE_OFFSET.y, SIDE_OFFSET.z)
	var yaw: Basis = Basis(Vector3.UP, board.basis.get_euler().y)
	var target: Vector3 = board.origin + yaw * middle
	var eye: Vector3 = target + yaw * offset
	var camera: Transform3D = Transform3D(Basis.IDENTITY, eye).looking_at(target, Vector3.UP)
	var to_camera: Transform3D = camera.affine_inverse()
	return func(p: Vector3) -> Vector2:
		var c: Vector3 = to_camera * (board * p)
		var depth: float = maxf(-c.z, 1e-3)
		return Vector2(c.x / depth, c.y / depth)


static func _angle_3d(a: Vector3, middle: Vector3, b: Vector3) -> float:
	return rad_to_deg((a - middle).angle_to(b - middle))


static func _angle_2d(a: Vector2, middle: Vector2, b: Vector2) -> float:
	return rad_to_deg(absf((a - middle).angle_to(b - middle))) if a != middle and b != middle else 0.0


func _table_header() -> String:
	return "| case | t s | kt | hand over eyes m | hips off com m | space: trunk, hip f/b, knee f/b, elbow f/b, hips up/out leg | side picture: trunk, hip f/b, knee f/b, elbow f/b, hips up/out leg, hands over shoulders torso | loop m | rake, lean deg; boom at the hands m |"


func _table_row(t: float) -> String:
	var m: Dictionary = _measure()
	var case_name: String = "%s kt %s %s%s%s" % [_opts.get("wind", "18"), _opts.get("tack", "starboard"), _opts.get("controller", "autopilot"), (" search" if _opts.get("seat", "") == "search" else "") + (" ceiling" if _opts.get("ceiling", "0") == "1" else ""), " raked" if _opts.has("sail.strip_sail") else ""]
	return "| %s | %.1f | %.1f | %+.2f | %.2f | %.0f, %.0f/%.0f, %.0f/%.0f, %.0f/%.0f, %.2f/%.2f | %.0f, %.0f/%.0f, %.0f/%.0f, %.0f/%.0f, %.2f/%.2f, %+.2f | %.2f | %.0f, %.0f; %.2f |" % [
		case_name, t, m["speed_kt"], m["hand_over_eyes_m"], m["hips_off_com_m"],
		m["trunk_deg"], m["hip_f"], m["hip_b"], m["knee_f"], m["knee_b"], m["elbow_f"], m["elbow_b"], m["hips_up_leg"], m["hips_out_leg"],
		m["p_trunk"], m["p_hip_f"], m["p_hip_b"], m["p_knee_f"], m["p_knee_b"], m["p_elbow_f"], m["p_elbow_b"], m["p_hips_up_leg"], m["p_hips_out_leg"],
		m["p_hands_over_shoulders_torso"], m["loop_m"], m["rake_deg"], m["lean_deg"], m["boom_m"]]


func _print_pose(t: float) -> void:
	var m: Dictionary = _measure()
	var fig: FigureSkeleton = _figure()
	var sim: WindsurferSim = _ws.sim
	print("t %.1f wind %d speed %.1f kt lean %.2f stance %.2f hooked %s harness %.0f N controller %s" % [t, int(sim.wind_config.speed_kt), m["speed_kt"], sim.lean, sim.stance, fig.hooked, sim.harness_tension_n, _opts.get("controller", "autopilot")])
	print("  the higher hand over the eyes %+.2f m (the ceiling: <= 0); hands' middle minus head centre (board y) %+.2f m; hips %.2f m off the physics' body" % [m["hand_over_eyes_m"], m["hands_mid_minus_head_m"], m["hips_off_com_m"]])
	print("  space: trunk %.0f; hip front %.0f back %.0f; knee front %.0f back %.0f; elbow front %.0f back %.0f; hips %.2f leg up, %.2f out" % [m["trunk_deg"], m["hip_f"], m["hip_b"], m["knee_f"], m["knee_b"], m["elbow_f"], m["elbow_b"], m["hips_up_leg"], m["hips_out_leg"]])
	print("  side picture: trunk %.0f; hip front %.0f back %.0f; knee front %.0f back %.0f; elbow front %.0f back %.0f; hips %.2f leg up, %.2f out; hands %+.2f torso over the shoulders" % [m["p_trunk"], m["p_hip_f"], m["p_hip_b"], m["p_knee_f"], m["p_knee_b"], m["p_elbow_f"], m["p_elbow_b"], m["p_hips_up_leg"], m["p_hips_out_leg"], m["p_hands_over_shoulders_torso"]])
	print("  as the videos were measured: hang %.0f (front ankle to the physics' body point, from the deck's normal); arm to trunk %.0f; hands over the eyes along the trunk %+.0f cm" % [m["p_hang_com_deg"], m["p_arm_to_trunk_deg"], m["p_hands_over_eyes_body_cm"]])
	for yaw_text: String in _view_yaws():
		var y: String = _yaw_suffix(yaw_text)
		print("  at the videos' camera, %s degrees off square (%s): hang %.0f; trunk %.0f; hip f/b %.0f/%.0f; knee f/b %.0f/%.0f; hips %.2f up, %.2f out (both ankles), %.2f out (front ankle); elbow f %.0f (picture; 3D %.0f); arm to trunk %.0f (picture; 3D %.0f); hands over the eyes %+.0f cm (deck) %+.0f cm (trunk); boom %.2f of the height" % [
			yaw_text, _opts.get("view_side", "windward"), m["p_hang_com_deg" + y], m["p_trunk" + y], m["p_hip_f" + y], m["p_hip_b" + y], m["p_knee_f" + y], m["p_knee_b" + y],
			m["p_hips_up_leg" + y], m["p_hips_out_leg" + y], m["p_hips_out_front" + y], m["p_elbow_f" + y], m["p_elbow_f"], m["p_arm_to_trunk_deg" + y], m["p_arm_to_trunk_deg"],
			m["p_hands_over_eyes_deck_cm" + y], m["p_hands_over_eyes_body_cm" + y], m["p_boom_share" + y]])
	print("  harness loop %.2f m below the boom; hook height %.2f m" % [m["loop_m"], fig.hook.y])
	print("  the rig as drawn: rake %.0f, lean %.0f degrees; the boom at the hands %.2f m over the deck" % [m["rake_deg"], m["lean_deg"], m["boom_m"]])
	# Where things are, board axes as (outboard to windward, up, aft), m: the physics' body point (its centre of
	# mass) against the figure's hips, shoulders and eyes.
	var out_sign: float = signf(sim.lean) if sim.lean != 0.0 else 1.0
	var flip: Callable = func(p: Vector3) -> String: return "(%+.2f, %.2f, %+.2f)" % [p.x * out_sign, p.y, p.z]
	var com: Vector3 = SimMath.to_body(sim.body.basis, sim.sailor.position - sim.body.origin_world())
	print("  points (out, up, aft): physics' body %s feet %s hands %s %s | figure hips %s shoulders %s eyes %s; the hips %.2f m from the physics' body point (%.2f m inboard of it)" % [
		flip.call(com), flip.call(sim.feet_body), flip.call(fig.hands[0]), flip.call(fig.hands[1]), flip.call(fig.pelvis), flip.call(fig.neck), flip.call(fig.head), fig.pelvis.distance_to(com), (com.x - fig.pelvis.x) * out_sign])


## Per-tick tracking through a manoeuvre: the keys as figure_view presses them (start 25 s), every joint's
## worst move per tick, the hands' worst height over the eyes and the hips' worst distance from the
## physics' body.
func _track(manoeuvre: String, port: bool) -> void:
	var sim: WindsurferSim = _ws.sim
	var fig: FigureSkeleton = _figure()
	var start_s: float = float(_opts.get("start", "25"))
	var last: Dictionary = {}
	var worst: Dictionary = {}
	var worst_hand: Array = [-INF, 0.0]
	var worst_off: Array = [0.0, 0.0]
	while sim.time_s < start_s + 12.0:
		var now: float = sim.time_s
		var space_s: float = start_s if manoeuvre == "tack" else start_s + 2.0
		if manoeuvre == "gybe":
			if now >= start_s and now < start_s + 0.6:
				Input.action_press("steer_right" if port else "steer_left")
			else:
				Input.action_release("steer_left")
				Input.action_release("steer_right")
		if manoeuvre != "reach" and now >= space_s and now < space_s + 0.1:
			Input.action_press("tack")
		else:
			Input.action_release("tack")
		_tick()
		var every_s: float = float(_opts.get("every", "0"))
		if every_s > 0.0 and now >= start_s and fmod(sim.time_s - start_s + 0.5 * DT, every_s) < DT:
			print("  t %.2f %s: hands %.2f/%.2f m and eyes %.2f m over the deck (ankles %.2f); the higher hand over the eyes %+.2f m; hips %.2f m over the deck, %.2f m off the physics' body; trunk %.0f; seat %.2f; hooked %s; free hand %s" % [sim.time_s, _ws.controller.manoeuvre_name(), fig.hands[0].y, fig.hands[1].y, fig.head.y, 0.5 * (fig.ankles[0].y + fig.ankles[1].y), fig.hands_over_eyes_m(), fig.pelvis.y, fig.pelvis_offset_m, rad_to_deg((fig.neck - fig.pelvis).angle_to(Vector3.UP)), fig.seat, fig.hooked, _free_hand_text(fig)])
		var joints: Dictionary = {"pelvis": fig.pelvis, "head": fig.head, "hand0": fig.hands[0], "hand1": fig.hands[1], "knee0": fig.knees[0], "knee1": fig.knees[1], "elbow0": fig.elbows[0], "elbow1": fig.elbows[1]}
		if now >= start_s - 1.0:
			if fig.hands_over_eyes_m() > float(worst_hand[0]):
				worst_hand = [fig.hands_over_eyes_m(), now]
			if fig.pelvis_offset_m > float(worst_off[0]):
				worst_off = [fig.pelvis_offset_m, now]
			for k: String in joints:
				if last.has(k):
					var d: float = (joints[k] as Vector3).distance_to(last[k])
					if d > float(worst.get(k, [0.0, 0.0])[0]):
						worst[k] = [d, now]
		last = joints
	print("%s %s kt %s: the higher hand over the eyes at worst %+.3f m at t %.2f; hips at worst %.2f m off the physics' body at t %.2f" % [manoeuvre, _opts.get("wind", "18"), "port" if port else "starboard", worst_hand[0], worst_hand[1], worst_off[0], worst_off[1]])
	for k: String in worst:
		print("  worst %s %.3f m/tick at t %.2f" % [k, worst[k][0], worst[k][1]])


## Which hand is free (FigureHands.Hold.FREE, through the rig's flip) and its height over the deck.
func _free_hand_text(fig: FigureSkeleton) -> String:
	for side: int in 2:
		if fig.grips.holds[side] == FigureHands.Hold.FREE or (fig.grips.is_reaching(side) and fig.grips.holds[side] == FigureHands.Hold.FREE):
			return "%d at %.2f m (the flip %.2f s)" % [side, fig.hands[side].y, fig.rig_flip_time_s]
	return "none"


## The shoulders' middle, the hands' middle and the arm gap in the board's body axes (see ARM_REACH_M's note).
func _arm_gap() -> Dictionary:
	var sim: WindsurferSim = _ws.sim
	var com: Vector3 = SimMath.to_body(sim.body.basis, sim.sailor.position - sim.body.origin_world())
	var feet: Vector3 = sim.feet_body
	var along: Vector3 = (com - feet).normalized()
	var shoulders: Vector3 = feet + along * SHOULDER_HEIGHT_SHARE * sim.sailor_config.height_m
	# The simulation's grip is on the boom's centre line; the hands hold the wishbone's windward arm (the game's own
	# RigVisuals.windward_arm_offset(), as WindsurferNode hands it to the figure).
	var hands: Vector3 = sim.hand_grip_body + (_ws.get("_rig") as RigVisuals).windward_arm_offset()
	var d: float = shoulders.distance_to(hands)
	return {"com": com, "feet": feet, "shoulders": shoulders, "hands": hands, "shoulder_hand_m": d, "gap_m": d - ARM_REACH_M * sim.sailor_config.height_m / 1.75}


## One tick's numbers for the scoreboard: _measure() (the picture) and the physics' own.
func _collect_score() -> void:
	var m: Dictionary = _measure()
	var sim: WindsurferSim = _ws.sim
	var g: Dictionary = _arm_gap()
	var out_sign: float = signf(sim.lean) if sim.lean != 0.0 else 1.0
	var com: Vector3 = g["com"]
	var feet_w: Vector3 = sim.body.point_world(g["feet"])
	var com_w: Vector3 = sim.body.point_world(com)
	var row: Dictionary = {
		"rake_deg": m["rake_deg"], "lean_deg": m["lean_deg"], "boom_m": m["boom_m"],
		"sim_rake_deg": sim.telemetry.rake * sim.sail_config.max_rake_deg, "sim_rig_lean_deg": absf(sim.telemetry.rig_lean_deg),
		"body_out_m": com.x * out_sign, "body_up_m": com.y, "body_aft_m": com.z,
		"hang_deg": rad_to_deg((com_w - feet_w).angle_to(Vector3.UP)),
		"shoulder_hand_m": g["shoulder_hand_m"], "arm_gap_m": g["gap_m"],
		"lean_share": absf(sim.lean), "speed_kt": m["speed_kt"], "wet_len_m": sim.telemetry.wetted_length_m, "heel_deg": absf(sim.telemetry.heel_deg),
		"harness_n": sim.harness_tension_n,
		"p_hand_over_eyes_m": m["hand_over_eyes_m"], "p_hands_mid_minus_head_m": m["hands_mid_minus_head_m"],
		"p_elbow_f": m["p_elbow_f"], "p_elbow_b": m["p_elbow_b"], "p_hips_up_leg": m["p_hips_up_leg"], "p_hips_out_leg": m["p_hips_out_leg"],
		"p_trunk": m["p_trunk"], "p_hands_over_shoulders_torso": m["p_hands_over_shoulders_torso"],
		"p_hang_com_deg_cam50": m["p_hang_com_deg_cam50"], "p_trunk_cam50": m["p_trunk_cam50"], "p_hips_up_leg_cam50": m["p_hips_up_leg_cam50"], "p_hips_out_leg_cam50": m["p_hips_out_leg_cam50"], "p_hands_over_eyes_deck_cm": m["p_hands_over_eyes_deck_cm"], "p_hip_f": m["p_hip_f"], "p_hip_b": m["p_hip_b"], "p_knee_f": m["p_knee_f"], "p_knee_b": m["p_knee_b"], "p_hang_com_deg": m["p_hang_com_deg"], "p_arm_to_trunk_deg": m["p_arm_to_trunk_deg"], "p_hands_over_eyes_body_cm": m["p_hands_over_eyes_body_cm"],
		"hooked": 1.0 if m["hooked"] else 0.0, "hips_off_com_m": m["hips_off_com_m"],
	}
	for yaw_text: String in _view_yaws():
		var y: String = _yaw_suffix(yaw_text)
		for k: String in VIEW_KEYS:
			row[k + y] = m[k + y]
	for k: String in row:
		var list: PackedFloat64Array = _score.get(k, PackedFloat64Array())
		list.append(float(row[k]))
		_score[k] = list


func _print_score() -> void:
	var parts: PackedStringArray = PackedStringArray()
	var n: int = 0
	for k: String in _score:
		var sorted: PackedFloat64Array = (_score[k] as PackedFloat64Array).duplicate()
		n = sorted.size()
		sorted.sort()
		parts.append("%s=%.4f" % [k, sorted[n / 2]])
	print("SCORE ticks=%d %s" % [n, " ".join(parts)])
