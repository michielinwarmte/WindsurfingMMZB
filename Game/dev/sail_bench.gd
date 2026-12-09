extends SceneTree
## The sail bench: the game's own SailModel.compute() in a wind tunnel's conditions, for the sail
## rebuild (story E01.S24, Documentation/reports/sail_strips/PLAN.md). A board at rest, an even wind
## from abeam (no height gradient, no gusts), the rig raked back as in the tunnel; the boom set for
## each angle of attack. Writes one CSV row per case; Documentation/reports/sail_strips/bench_score.py
## scores it against the papers' digitized points. Changes nothing in the game.
##
##   tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd [-- --sail=res://config/sail_default.tres] [--out=PATH] [--time=1]
##
## Cases: the full-size tunnel (Zhang et al. 2025): 4, 6 and 8 m/s at rig-back 18 degrees; the rigid
## model's rig-back sweep (Mok et al. 2023): 6.5, 16.5 and 26.5 degrees at 4 m/s (where the game's
## twist is smallest; the model cannot twist); and the game's own winds beyond the tunnel: 12, 16 and
## 20 m/s of apparent wind at 18 degrees (90 to 245 Pa, where no measurement exists). Angles of attack
## 0 to 80 degrees. With --time=1 it also times compute() (see the end).

const ANGLES_DEG: Array[float] = [0.0, 1.3, 3.0, 5.3, 6.0, 8.7, 9.0, 10.0, 12.2, 15.0, 16.5, 18.0, 20.0, 23.0, 25.0, 28.0, 33.0, 38.0, 45.0, 53.0, 60.0, 73.0, 80.0]
const RHO: float = 1.225


func _initialize() -> void:
	var args: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var sail_path: String = args.get("sail", "res://config/sail_default.tres")
	var out_path: String = args.get("out", "res://../.sim_output/sail_bench/bench.csv")
	var config: SailConfig = (load(sail_path) as SailConfig).duplicate()
	# The rigid model's largest rig-back (26.5 degrees) is past the game's stop (25): let the bench reach it.
	config.max_rake_deg = maxf(config.max_rake_deg, 30.0)
	var rows: PackedStringArray = PackedStringArray()
	rows.append("case,wind_ms,q_pa,rigback_deg,alpha_target_deg,alpha_deg,cl,cd,lift_n,drag_n,ce_height_m,ce_along_mast_m,zr_m,twist_share,boom_deg")
	for wind_ms: float in [4.0, 6.0, 8.0]:
		_sweep(rows, "tunnel", config, wind_ms, 18.0)
	for rigback: float in [6.5, 16.5, 26.5]:
		_sweep(rows, "rigback", config, 4.0, rigback)
	for wind_ms: float in [12.0, 16.0, 20.0]:
		_sweep(rows, "game_winds", config, wind_ms, 18.0)
	var abs_out: String = ProjectSettings.globalize_path(out_path) if out_path.begins_with("res://") else out_path
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f: FileAccess = FileAccess.open(abs_out, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	print("sail bench: %d cases -> %s" % [rows.size() - 1, abs_out])
	if args.get("time", "0") == "1":
		_time_compute(config)
	quit()


func _wind(speed_ms: float, gusts: bool) -> WindField:
	return _wind_from(speed_ms, 90.0, gusts)


func _wind_from(speed_ms: float, from_deg: float, gusts: bool = false) -> WindField:
	var wc: WindConfig = WindConfig.new()
	wc.speed_kt = speed_ms / SimMath.KNOT_MS
	wc.from_bearing_deg = from_deg
	wc.height_gradient_enabled = gusts
	wc.gusts_enabled = gusts
	wc.shifts_enabled = false
	return WindField.new(wc)


func _body() -> SimRigidBody:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(92.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.97, 0.0))
	return body


## The boom held at BOOM_DEG off the centreline on the port side and the wind turned to give each
## angle of attack: from (BOOM_DEG + alpha) degrees on starboard (the sim's angle is the boom's
## chord; the tunnel's the section 0.67 m up, below the boom; both the bottom of the sail). In an
## even wind on a board at rest only the angle between the wind and the boom matters for the force,
## but not for its height: with the boom square to the raked mast the force's point drops by its
## distance along the boom x sin(rake) x cos(boom angle). The tunnel held the boom fixed on the
## board and turned the whole board (Zhang et al. 2025, section 2.2); its top-view sketch (Fig. 2b)
## shows the boom about 15 degrees off the board's centreline (a sketch, not a stated number), a
## sailing trim; so 15 here.
const BOOM_DEG: float = 15.0


func _sweep(rows: PackedStringArray, case_name: String, config: SailConfig, wind_ms: float, rigback_deg: float) -> void:
	var sail: SailModel = SailModel.new(config)
	var rake_input: float = rigback_deg / config.max_rake_deg
	var sheet: float = (config.sheet_angle_out_deg - BOOM_DEG) / (config.sheet_angle_out_deg - config.sheet_angle_in_deg)
	for alpha_target: float in ANGLES_DEG:
		var wind: WindField = _wind_from(wind_ms, BOOM_DEG + alpha_target)
		var body: SimRigidBody = _body()
		sail.compute(RigFrame.rigid_on(body, config.mast_foot_local), wind, sheet, rake_input, RHO, 0.0, 0.0, -1)
		var q: float = 0.5 * RHO * wind_ms * wind_ms
		var ce_h: float = sail.ce_local.y - config.mast_foot_local.y
		var along: Vector3 = sail.ce_local - config.mast_foot_local
		var along_mast: float = along.dot(sail.mast_direction())
		# Zr as the tunnel defines it: the rolling moment over the aerodynamic force (Mr = |F| x height
		# of the force's line above the board for a horizontal force): the force's height.
		rows.append("%s,%.1f,%.2f,%.1f,%.1f,%.3f,%.4f,%.4f,%.2f,%.2f,%.4f,%.4f,%.4f,%.4f,%.2f" % [
			case_name, wind_ms, q, rigback_deg, alpha_target, rad_to_deg(sail.alpha_rad), sail.cl, sail.cd, sail.lift_n, sail.drag_n,
			ce_h, along_mast, ce_h, sail.twist_share, rad_to_deg(sail.sheet_angle_rad)])


## The cost of one compute() call: a calm even wind (the cheapest) and the game's own wind with its
## height gradient and gust pattern (what a board meets), on one thread. The strip sail's budget is
## set against this (PLAN.md, "CPU").
func _time_compute(config: SailConfig) -> void:
	for gusts: bool in [false, true]:
		var sail: SailModel = SailModel.new(config)
		var wind: WindField = _wind(9.0, gusts)
		var body: SimRigidBody = _body()
		var rig: RigFrame = RigFrame.rigid_on(body, config.mast_foot_local)
		var n: int = 200000
		var t0: int = Time.get_ticks_usec()
		for i: int in n:
			sail.compute(rig, wind, 0.6 + 0.0000001 * float(i % 1000), 0.72, RHO, 0.0, 0.0, -1)
		var dt: int = Time.get_ticks_usec() - t0
		print("compute(): %.2f microseconds per call (%s wind, %d calls)" % [float(dt) / float(n), "the game's gusty, height-graded" if gusts else "an even", n])
