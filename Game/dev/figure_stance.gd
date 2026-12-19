extends SceneTree
## The sailor's stance and the rig he holds, measured the way the videos were (graphics overhaul,
## wave 3 of track F, 19 December 2026). The team found the figure's stance "laughable" next to real
## sailors: this reads the same angles and places off the game's skeleton in real sailing
## (FigureSkeleton.stance_values()) and holds them against the targets of
## research/stance_from_videos.md, and measures the rig as drawn: the mast's rake from the vertical
## seen from the side, its lean to windward seen from ahead, and how high above the deck the hands hold
## the boom.
##
## It sails the windsurfer as the game does (windsurfer.tscn, its node's sail(), step_physics() and
## after_step() every 1/60 s), headless, on the open water of the figure's dev view (figure_view.gd: the
## wind from the West, the autopilot on a beam reach), on both tacks.
##
## Run it (from the repo root):
##   tools/godot.sh --headless --no-header --path Game -s res://dev/figure_stance.gd -- [options]
## Options:
##   --winds=12,18,24    the wind speeds (kt)
##   --tacks=starboard,port
##   --twa=90            the wind angle the autopilot holds
##   --from=15 --seconds=25   record from this time for this long (s)
##   --csv=<file>        also write every case's numbers (p5, median, p95) to this file
##   --body=capsules     the capsule figure instead of the detailed sailor
##   --pilot=player      the player's controller hands-off (beginner mode) instead of the autopilot
##   --gear_board=<id> --gear_sail=<id> --gear_fin=<id>
##                       a gear page item as the game builds it (the node's gear: GearChoice.sim_with() in its
##                       _ready(), as main.gd sets the player's gear and RaceRunner a persona's; as yaw_budget.gd
##                       takes them); an unknown or missing id gives that kind's default
##   --sim.<field>= --sail.<field>= --fin.<field>= --sailor.<field>=
##                       physics numbers, as main.gd hands them to the player's board (PhysicsOverrides); with a
##                       gear they change that gear's sail and fin
##   --stance.<field>=   the stance plan's switches (StanceCandidate, PHYSICS_SPEC.md 17.20), as in the game: on
##                       every board and the player's controller

const DT: float = 1.0 / 60.0

## The targets (research/stance_from_videos.md, the brief's table): [low, high] for each value of
## FigureSkeleton.stance_values(), from the videos (image-plane angles, plus or minus 5 to 8 degrees).
## The rig's rake and lean: research/docs_and_tools.md, section 3 (rake 33 to 36 degrees in videos 08
## and 04, 38 to 41 in 06; lean about 28 degrees in 07).
const TARGETS: Dictionary[String, Vector2] = {
	"mast_rake_deg": Vector2(33.0, 41.0),
	"mast_lean_deg": Vector2(23.0, 29.0),
	"boom_above_deck_m": Vector2(NAN, NAN),
	"hip_height_legs": Vector2(0.2, 0.43),
	"hip_to_feet_legs": Vector2(0.9, 0.96),
	"leg_line_deg": Vector2(12.0, 25.0),
	"thigh_front_deg": Vector2(NAN, NAN),
	"hip_angle_front_deg": Vector2(100.0, 125.0),
	"hip_angle_back_deg": Vector2(100.0, 125.0),
	"trunk_from_vertical_deg": Vector2(5.0, 27.0),
	"knee_front_deg": Vector2(154.0, 173.0),
	"knee_back_deg": Vector2(130.0, 155.0),
	"elbow_front_deg": Vector2(145.0, 169.0),
	"elbow_back_deg": Vector2(115.0, 150.0),
	"hands_above_shoulders_torsos": Vector2(0.03, 0.49),
	"boom_chin_to_nose": Vector2(0.0, 1.0),
	"hands_apart_shoulders": Vector2(1.0, 1.5),
	"line_forearms": Vector2(1.0, 1.4),
	"line_below_level_deg": Vector2(25.0, 30.0),
	"feet_apart_legs": Vector2(0.0, 0.27),
}

var _options: Dictionary[String, String] = {}
var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run_all()
	return false


func _run_all() -> void:
	_options = _read_user_args()
	var gear: GearChoice = _gear()
	if gear != null:
		print("gear: " + gear.names_line())
	for line: String in StanceCandidate.command_line_lines():
		print("stance (every board): ", line)
	var csv: String = _options.get("csv", "")
	for wind_text: String in _options.get("winds", "12,18,24").split(","):
		for tack: String in _options.get("tacks", "starboard,port").split(","):
			_run_case(wind_text.to_float(), tack, csv)
	quit(0)


## One case: the board sailed from rest on a reach, the values collected while sailing hooked in with the
## feet in the straps.
func _run_case(wind_kt: float, tack: String, csv: String) -> void:
	var twa: float = _options.get("twa", "90").to_float()
	var ws: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	ws.start_heading_deg = 270.0 + twa if tack == "port" else 270.0 - twa
	ws.autopilot_twa_deg = twa
	# --pilot=player: the player's controller hands-off (beginner, auto-sheet on, no keys, no mouse body),
	# as Max's round 1 launchers start it (control_mode=0); the rig rake study, 19 December 2026.
	ws.use_autopilot = _options.get("pilot", "autopilot") != "player"
	ws.effects_wanted = false
	ws.detailed_sailor = _options.get("body", "detailed") != "capsules"
	ws.gear = _gear()
	root.add_child(ws)
	ws.set_physics_process(false)
	var sim: WindsurferSim = ws.sim
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	ws.reset()
	# Physics numbers from the command line, as main.gd hands them to the player's board (kept through a change of
	# gear); the --stance. switches already reached this board and its controller when they were made.
	ws.physics_overrides = PhysicsOverrides.pick(_options)
	for line: String in PhysicsOverrides.apply(sim, ws.physics_overrides):
		print("override: ", line)
	var skeleton: FigureSkeleton = (ws.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var from_s: float = _options.get("from", "15").to_float()
	var until_s: float = from_s + _options.get("seconds", "25").to_float()
	var values: Dictionary[String, PackedFloat64Array] = {}
	var ticks: int = 0
	var counted: int = 0
	while sim.time_s < until_s:
		ws.sail(DT)
		ws.step_physics(DT)
		ws.after_step()
		if sim.time_s < from_s:
			continue
		ticks += 1
		if sim.sailor_state != WindsurferSim.SailorState.SAILING or not skeleton.hooked or not skeleton.in_straps:
			continue
		counted += 1
		var row: Dictionary[String, float] = skeleton.stance_values()
		row["sim.lean"] = absf(sim.lean)
		row["sim.rig_lean_deg"] = absf(sim.telemetry.rig_lean_deg)
		row["sim.rake_deg"] = sim.telemetry.rake * sim.sail_config.max_rake_deg
		row["sim.harness_n"] = sim.harness_tension_n
		row["speed_kt"] = sim.telemetry.speed_ms / SimMath.KNOT_MS
		for key: String in row:
			if not values.has(key):
				values[key] = PackedFloat64Array()
			values[key].append(row[key])
	print("")
	print("=== %d kt, %s tack, TWA %d: %d of %d ticks hooked in with the feet in the straps" % [
		int(wind_kt), tack, int(twa), counted, ticks])
	print("  %-30s %9s %9s %9s   %s" % ["value", "p5", "median", "p95", "target (videos)"])
	for key: String in values:
		var sorted: PackedFloat64Array = values[key].duplicate()
		sorted.sort()
		var p5: float = _percentile(sorted, 0.05)
		var median: float = _percentile(sorted, 0.5)
		var p95: float = _percentile(sorted, 0.95)
		var target: Vector2 = TARGETS.get(key, Vector2(NAN, NAN))
		var verdict: String = ""
		if not is_nan(target.x):
			verdict = "%.2f .. %.2f %s" % [target.x, target.y, "ok" if median >= target.x and median <= target.y else "OUT"]
		print("  %-30s %9.3f %9.3f %9.3f   %s" % [key, p5, median, p95, verdict])
		if csv != "":
			_append(csv, "wind_kt,tack,value,p5,median,p95,target_low,target_high",
				"%d,%s,%s,%.4f,%.4f,%.4f,%.3f,%.3f" % [int(wind_kt), tack, key, p5, median, p95, target.x, target.y])
	ws.queue_free()
	root.remove_child(ws)


## The gear of --gear_board=, --gear_sail= and --gear_fin= (GearChoice.from_ids(): a missing id gives that kind's
## default); null without any of them: the default gear of Game/config/, as the AI fleet's boards sail.
func _gear() -> GearChoice:
	var board_id: String = _options.get("gear_board", "")
	var sail_id: String = _options.get("gear_sail", "")
	var fin_id: String = _options.get("gear_fin", "")
	if board_id == "" and sail_id == "" and fin_id == "":
		return null
	return GearChoice.from_ids(board_id, sail_id, fin_id)


static func _percentile(sorted: PackedFloat64Array, share: float) -> float:
	if sorted.is_empty():
		return NAN
	return sorted[clampi(int(share * float(sorted.size() - 1)), 0, sorted.size() - 1)]


func _append(path: String, header: String, row: String) -> void:
	var exists: bool = FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return
	if exists:
		file.seek_end()
	else:
		file.store_line(header)
	file.store_line(row)
	file.close()


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			options[parts[0]] = parts[1] if parts.size() > 1 else "1"
	return options
