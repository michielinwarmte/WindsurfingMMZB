extends SceneTree
## The clash probe: does the drawn sail, mast or boom pass through the sailor's body? It is the gate of
## graphics overhaul round 3 (PLAN_ROUND3.md, rule 2): no body part deeper than 3 cm inside the mast, the
## boom or the cloth at any tick of the gybe at 12, 18 and 24 kt on both tacks. Builder and reviewer
## measure with this file. It began as the round 2 reviewer's probe
## (.sim_output/review/joined_r2/clash_probe.gd in the lead's folder); the measuring is unchanged.
##
## It sails the windsurfer headless the way tools/graphics/stance_probe.gd does (windsurfer.tscn, its
## node's sail(), step_physics() and after_step() every 1/60 s), a tack or gybe with the player's keys,
## and every --every seconds measures, in the windsurfer's axes, body capsules (bone segments with a
## radius: head 0.11 m, torso 0.15, upper arm 0.05, forearm 0.04, thigh 0.08, shin 0.055) against:
##   - the sail cloth: the cloth mesh's vertices as built (the shader's belly, twist and flutter are NOT
##     applied, so depths are about plus or minus 5 cm); a body point counts as through the cloth when it
##     lies over the cloth (a vertex within 0.18 m in the cloth's plane) and nearer the cloth's plane than
##     its radius;
##   - the mast (radius 0.03) and the boom's two arms (radius 0.025): segment to segment. The forearms
##     against the boom are skipped (the hands hold it).
## A depth under 2 cm is not printed.
##
## Run it (from the repo root; no window opens):
##   "$GODOT" --headless --no-header --path Game -s "$(pwd)/tools/graphics/clash_probe.gd" -- [options]
## Options:
##   --wind=18                   wind speed (kt at 10 m)
##   --tack=starboard            or port
##   --manoeuvre=gybe            gybe, tack or reach (a gybe and a tack are always sailed with the keys)
##   --controller=autopilot      or player (reach only)
##   --start=25                  when the manoeuvre's keys are pressed (s)
##   --from=25 --to=37           the stretch measured (s)
##   --every=0.1                 the step between measurements (s); 0.0167 measures every tick
## Output: one line per measurement, then "worst <rod>/<part> <depth> m at t <s>" per pair, then
## "deepest <part> <depth> m at t <s> (<rod>)" per body part, then "gate 0.03 PASS|FAIL <depth>".

const DT: float = 1.0 / 60.0
const PLAYER_PUSH_LEVEL: float = 0.75
## The gate (PLAN_ROUND3.md, rule 2): no part deeper than this.
const GATE_M: float = 0.03
## A depth under this is not counted (the capsules are rough).
const PRINT_MIN_M: float = 0.02
var _ws: WindsurferNode
var _opts: Dictionary = {}
var _done: bool = false


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var p: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			_opts[p[0]] = p[1]
	var twa: float = 90.0
	var port: bool = _opts.get("tack", "starboard") == "port"
	var ws: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	ws.start_heading_deg = 270.0 + twa if port else 270.0 - twa
	ws.autopilot_twa_deg = twa
	var keys: bool = _opts.has("manoeuvre") and _opts["manoeuvre"] != "reach"
	ws.use_autopilot = not keys and _opts.get("controller", "autopilot") != "player"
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
	if _opts.get("controller", "autopilot") == "player" or _opts.has("manoeuvre"):
		ws.controller.push_level = PLAYER_PUSH_LEVEL
	var manoeuvre: String = _opts.get("manoeuvre", "reach")
	var port: bool = _opts.get("tack", "starboard") == "port"
	var start_s: float = float(_opts.get("start", "25"))
	var from_s: float = float(_opts.get("from", "25"))
	var to_s: float = float(_opts.get("to", "37"))
	var every_s: float = float(_opts.get("every", "0.1"))
	var next_s: float = from_s
	var worst: Dictionary = {}
	var deepest: Dictionary = {}
	print("case %s kt %s %s %s" % [_opts.get("wind", "18"), _opts.get("tack", "starboard"), _opts.get("controller", "autopilot"), manoeuvre])
	while sim.time_s < to_s:
		_press_keys(manoeuvre, port, start_s, sim.time_s)
		ws.sail(DT)
		ws.step_physics(DT)
		ws.after_step()
		if sim.time_s >= next_s - 0.5 * DT:
			next_s += every_s
			var hits: Array = measure()
			var line: String = ""
			for h: Array in hits:
				line += " | %s through %s %.2f m" % [h[0], h[1], h[2]]
				var key: String = "%s/%s" % [h[0], h[1]]
				if h[2] > float(worst.get(key, [0.0, 0.0])[0]):
					worst[key] = [h[2], sim.time_s]
				if h[2] > float(deepest.get(h[1], [0.0, 0.0, ""])[0]):
					deepest[h[1]] = [h[2], sim.time_s, h[0]]
			print("  t %.2f %s speed %.1f kt%s" % [sim.time_s, ws.controller.manoeuvre_name(), sim.telemetry.speed_ms / SimMath.KNOT_MS, line if line != "" else " | clear"])
			if _opts.get("joints", "0") == "1":
				_print_joints()
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	Input.action_release("tack")
	for k: String in worst:
		print("worst %s %.2f m at t %.2f" % [k, worst[k][0], worst[k][1]])
	var max_depth: float = 0.0
	for part: String in deepest:
		print("deepest %s %.3f m at t %.2f (%s)" % [part, deepest[part][0], deepest[part][1], deepest[part][2]])
		max_depth = maxf(max_depth, float(deepest[part][0]))
	if deepest.is_empty():
		print("deepest none")
	print("gate %.2f %s %.3f" % [GATE_M, "PASS" if max_depth <= GATE_M else "FAIL", max_depth])
	quit(0)
	return true


## The player's keys: a gybe steers downwind for 0.6 s from --start and presses the tack key 2 s later;
## a tack presses the tack key at --start.
func _press_keys(manoeuvre: String, port: bool, start_s: float, now: float) -> void:
	if manoeuvre != "gybe" and manoeuvre != "tack":
		return
	var space_s: float = start_s if manoeuvre == "tack" else start_s + 2.0
	if manoeuvre == "gybe":
		if now >= start_s and now < start_s + 0.6:
			Input.action_press("steer_right" if port else "steer_left")
		else:
			Input.action_release("steer_left")
			Input.action_release("steer_right")
	if now >= space_s and now < space_s + 0.1:
		Input.action_press("tack")
	else:
		Input.action_release("tack")


## With --joints=1: the drawn mast (its direction and where it passes at 1.0 m up) and the body's joints,
## board axes (x right, y up, z aft), m, relative to the mast foot.
func _print_joints() -> void:
	var fig: FigureSkeleton = (_ws.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var rig: RigVisuals = _ws.get_node("Rig") as RigVisuals
	var foot: Vector3 = _ws.sim.sail_config.mast_foot_local
	var md: Vector3 = rig._last_mast_dir
	var at_1m: Vector3 = md * (1.0 / maxf(md.y, 0.1))
	var drawn: DrawnRig = _ws.get("_drawn_rig") as DrawnRig
	if drawn != null:
		var level: Basis = DrawnRig.level_basis(_ws.sim.body.basis)
		var to_level: Basis = level.transposed() * _ws.sim.body.basis
		var ml: Vector3 = to_level * md
		print("      flip %s %.2f of %.2f s | mast level (%.2f %.2f %.2f) | board pitch %.1f heel %.1f deg" % [
			"nose" if drawn.flipping_round_nose() else ("tail" if drawn.flipping else "-"), drawn.flip_progress(),
			drawn.flip_time_s(), ml.x, ml.y, ml.z, rad_to_deg(_ws.sim.body.basis.get_euler().x), rad_to_deg(_ws.sim.body.basis.get_euler().z)])
	print("      boom dir (%.2f %.2f %.2f)" % [rig._last_boom_dir.x, rig._last_boom_dir.y, rig._last_boom_dir.z])
	print("      mast dir (%.2f %.2f %.2f) at 1 m (%.2f %.2f) | pelvis %s neck %s head %s | knee L %s R %s | ankle L %s R %s | wrist L %s R %s" % [
		md.x, md.y, md.z, at_1m.x, at_1m.z, _v(fig.pelvis - foot), _v(fig.neck - foot), _v(fig.head - foot),
		_v(fig.knees[0] - foot), _v(fig.knees[1] - foot), _v(fig.ankles[0] - foot), _v(fig.ankles[1] - foot),
		_v(fig.wrists[0] - foot), _v(fig.wrists[1] - foot)])


func _v(p: Vector3) -> String:
	return "(%.2f %.2f %.2f)" % [p.x, p.y, p.z]


func _to_ws(n: Node) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	while n != null and n != _ws:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Closest distance between two segments (sampled finely: robust and simple).
static func seg_dist(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var best: float = INF
	for i: int in 11:
		var a: Vector3 = p1.lerp(q1, i / 10.0)
		var ab: Vector3 = q2 - p2
		var t: float = clampf((a - p2).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		best = minf(best, a.distance_to(p2 + ab * t))
	return best


## The clashes now: [rod or "sail cloth", body part, depth m] for every depth over PRINT_MIN_M.
func measure() -> Array:
	var fig: FigureSkeleton = (_ws.find_child("SailorFigure", true, false) as SailorFigure).skeleton
	var rig: RigVisuals = _ws.get_node("Rig") as RigVisuals
	var cfg: SailConfig = _ws.sim.sail_config
	# Body capsules: name, from, to, radius (m).
	var caps: Array = [
		["head", fig.head, fig.head, 0.11],
		["torso", fig.neck, fig.pelvis, 0.15],
		["upper arm L", fig.shoulders[0], fig.elbows[0], 0.05], ["upper arm R", fig.shoulders[1], fig.elbows[1], 0.05],
		["forearm L", fig.elbows[0], fig.wrists[0], 0.04], ["forearm R", fig.elbows[1], fig.wrists[1], 0.04],
		["thigh L", fig.hips[0], fig.knees[0], 0.08], ["thigh R", fig.hips[1], fig.knees[1], 0.08],
		["shin L", fig.knees[0], fig.ankles[0], 0.055], ["shin R", fig.knees[1], fig.ankles[1], 0.055],
	]
	var hits: Array = []
	# The mast and the boom's arms, as drawn.
	var mast_dir: Vector3 = rig._last_mast_dir
	var boom_dir: Vector3 = rig._last_boom_dir
	var foot: Vector3 = cfg.mast_foot_local
	var top: Vector3 = foot + mast_dir * cfg.mast_m
	var boom_root: Vector3 = foot + mast_dir * cfg.boom_height_m
	var clew: Vector3 = boom_root + boom_dir * cfg.boom_m
	var side: Vector3 = boom_dir.cross(mast_dir).normalized() * RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M
	var rods: Array = [["mast", foot, top, 0.03], ["boom arm A", boom_root + side * 0.6, clew, 0.025], ["boom arm B", boom_root - side * 0.6, clew, 0.025]]
	for c: Array in caps:
		var name: String = c[0]
		for r: Array in rods:
			if String(r[0]).begins_with("boom") and name.begins_with("forearm"):
				continue
			var d: float = seg_dist(c[1], c[2], r[1], r[2]) - float(c[3]) - float(r[3])
			if d < -PRINT_MIN_M:
				hits.append([r[0], name, -d])
	# The cloth.
	var cloth: MeshInstance3D = rig.sail_cloth()
	if cloth != null and cloth.mesh != null:
		var t: Transform3D = _to_ws(cloth)
		var verts: PackedVector3Array = cloth.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var n: Vector3 = (t.basis * Vector3(0, 0, 1)).normalized()
		var ws_verts: PackedVector3Array = PackedVector3Array()
		ws_verts.resize(verts.size())
		for i: int in verts.size():
			ws_verts[i] = t * verts[i]
		for c: Array in caps:
			var worst_depth: float = 0.0
			for k: int in 5:
				var p: Vector3 = (c[1] as Vector3).lerp(c[2], k / 4.0)
				var best_plane: float = INF
				var best_normal: float = INF
				for v: Vector3 in ws_verts:
					var dv: Vector3 = p - v
					var dn: float = dv.dot(n)
					var dp: float = (dv - n * dn).length()
					if dp < best_plane:
						best_plane = dp
						best_normal = absf(dn)
				if best_plane < 0.18:
					worst_depth = maxf(worst_depth, float(c[3]) - best_normal)
			if worst_depth > PRINT_MIN_M:
				hits.append(["sail cloth", c[0], worst_depth])
	return hits
