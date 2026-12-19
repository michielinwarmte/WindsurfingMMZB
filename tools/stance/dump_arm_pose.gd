extends SceneTree
## Dumps the detailed sailor's bone pose (every bone, global, board axes, metres) as JSON for
## tools/stance/arm_girth.py (stance package V1 step 1). Sails a beam reach, as stance_probe.gd does
## (the same board, wind from the West, open water), and writes the pose of the last solved tick.
## The arm's bones (clavicle, upperarm, upperarm_twist, lowerarm, lowerarm_twist, hand; _l and _r) are
## the ones the girth script reads; the others are dumped too so Blender poses the whole body.
## Each bone: "rest" and "pose" as [m00..m22 row-major basis, x, y, z] (Transform3D: basis rows then origin).
##
##   tools/godot.sh --headless --no-header --path Game -s res://../tools/stance/dump_arm_pose.gd -- \
##       --controller=autopilot --wind=18 --time=20 --out=<file.json>
## Options: --controller=autopilot|player (player = the player's controller hands-off at push 0.75; the
## race fleet's boards stand as his does), --wind=18, --time=20 (s; the probe's measuring window starts
## at 15 s), --twa=90, --tack=starboard|port, --out=<path>.

const DT: float = 1.0 / 60.0
const PLAYER_PUSH_LEVEL: float = 0.75

var _opts: Dictionary = {}
var _ws: WindsurferNode
var _done: bool = false


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var p: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			_opts[p[0]] = p[1]
	var twa: float = float(_opts.get("twa", "90"))
	var port: bool = _opts.get("tack", "starboard") == "port"
	var ws: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	ws.start_heading_deg = 270.0 + twa if port else 270.0 - twa
	ws.autopilot_twa_deg = twa
	ws.use_autopilot = _opts.get("controller", "autopilot") == "autopilot"
	ws.detailed_sailor = true
	root.add_child(ws)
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
	sim.wind = WindField.new(sim.wind_config)
	ws.reset()
	if _opts.get("controller", "autopilot") == "player":
		ws.controller.push_level = PLAYER_PUSH_LEVEL
	var until_s: float = float(_opts.get("time", "20"))
	while sim.time_s < until_s - 0.5 * DT:
		ws.sail(DT)
		ws.step_physics(DT)
		ws.after_step()
	var fig: SailorFigure = ws.find_child("SailorFigure", true, false) as SailorFigure
	var sk: SkinnedSailor = fig.skinned
	if sk == null:
		printerr("no detailed sailor")
		quit(1)
		return true
	var bones: Dictionary = {}
	for i: int in sk.bone_count():
		var n: String = sk.skeleton.get_bone_name(i)
		bones[n] = {"rest": _flat(sk.skeleton.get_bone_global_rest(i)), "pose": _flat(sk.target_global(i))}
	var out: Dictionary = {"controller": _opts.get("controller", "autopilot"), "wind_kt": float(_opts.get("wind", "18")),
		"time_s": sim.time_s, "speed_kt": sim.telemetry.speed_kt if "speed_kt" in sim.telemetry else -1.0, "bones": bones}
	var path: String = String(_opts.get("out", "arm_pose.json"))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("wrote ", path, " bones ", bones.size(), " t ", sim.time_s)
	quit(0)
	return true


func _flat(t: Transform3D) -> Array:
	var b: Basis = t.basis
	return [b.x.x, b.y.x, b.z.x, b.x.y, b.y.y, b.z.y, b.x.z, b.y.z, b.z.z, t.origin.x, t.origin.y, t.origin.z]
