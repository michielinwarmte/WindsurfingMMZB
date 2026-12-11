extends SceneTree
## The sail bench: the game's own SailModel.compute() in a wind tunnel's conditions, for the sail
## rebuild (story E01.S24, Documentation/reports/sail_strips/PLAN.md). A board at rest, an even wind
## (no height gradient, no gusts), the rig raked back as in the tunnel, the boom held 15 degrees off
## the centreline and the wind turned for each angle of attack (as the tunnel turned its board: see
## BOOM_DEG). Writes one CSV row per case; Documentation/reports/sail_strips/bench_score.py scores it
## against the papers' digitized points (give it --strips=<csv> to print the strip sail beside the
## sail without strips). Changes nothing in the game.
##
##   tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd [-- --sail=res://config/sail_default.tres] [--out=PATH] [--time=1]
##       [--strips=1] [--strip_count=12] [--foot_drag_kept=1.0]
##
## --strips=1 switches the strip sail on (SailConfig.strip_sail): its flow remembers, so every angle
## is held for SETTLE_S of sailing time before it is read, and each sweep goes from the smallest
## angle up with the same sail (the branch a tunnel's rising sweep is on). --strip_count sets how
## many strips, --foot_drag_kept how much of the foot section's own drag is kept
## (SailConfig.strip_foot_drag_kept).
##
## Cases: the full-size tunnel (Zhang et al. 2025): 4, 6 and 8 m/s at rig-back 18 degrees; the rigid
## model's rig-back sweep (Mok et al. 2023): 6.5, 16.5 and 26.5 degrees at 4 m/s (where the game's
## twist is smallest; the model cannot twist); and the game's own winds beyond the tunnel: 12, 16 and
## 20 m/s of apparent wind at 18 degrees (90 to 245 Pa, where no measurement exists). Angles of attack
## 0 to 80 degrees. With --time=1 it also times compute() (see the end).
## The last two columns (S5): where the force's line goes through the sail, along the boom from the
## mast's line (ce_along_boom_m), and where a pull at one point of the boom would hold the sail
## (balance_on_boom_m): what the rider's hands and harness lines need (_force_on_the_sail()).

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
	if args.get("strips", "0") == "1":
		config.strip_sail = true
		config.strip_count = int(args.get("strip_count", str(config.strip_count)))
		config.strip_foot_drag_kept = float(args.get("foot_drag_kept", str(config.strip_foot_drag_kept)))
	var rows: PackedStringArray = PackedStringArray()
	rows.append("case,wind_ms,q_pa,rigback_deg,alpha_target_deg,alpha_deg,cl,cd,lift_n,drag_n,ce_height_m,ce_along_mast_m,zr_m,twist_share,boom_deg,top_twist_deg,ce_along_boom_m,balance_on_boom_m")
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
## How long the strip sail's flow is given to settle at each angle (s of sailing time), in
## substeps of the game's size.
const SETTLE_S: float = 5.0
const SUBSTEP_S: float = 1.0 / 180.0


func _sweep(rows: PackedStringArray, case_name: String, config: SailConfig, wind_ms: float, rigback_deg: float) -> void:
	var sail: SailModel = SailModel.new(config)
	var rake_input: float = rigback_deg / config.max_rake_deg
	var sheet: float = (config.sheet_angle_out_deg - BOOM_DEG) / (config.sheet_angle_out_deg - config.sheet_angle_in_deg)
	for alpha_target: float in ANGLES_DEG:
		var wind: WindField = _wind_from(wind_ms, BOOM_DEG + alpha_target)
		var body: SimRigidBody = _body()
		var rig: RigFrame = RigFrame.rigid_on(body, config.mast_foot_local)
		var calls: int = int(SETTLE_S / SUBSTEP_S) if config.strip_sail else 1
		for i: int in calls:
			sail.compute(rig, wind, sheet, rake_input, RHO, 0.0, 0.0, -1, SUBSTEP_S)
		var q: float = 0.5 * RHO * wind_ms * wind_ms
		var ce_h: float = sail.ce_local.y - config.mast_foot_local.y
		var along: Vector3 = sail.ce_local - config.mast_foot_local
		var along_mast: float = along.dot(sail.mast_direction())
		# Zr as the tunnel defines it: the level moment about the mast foot over the level force
		# (Zhang's Zr = Mr / Fa). For a level force that is the height of the force's point (the
		# sail without strips); the strip sail's force also has an up or down part.
		var moment: Vector3 = (sail.ce_world - rig.foot_world).cross(sail.force_world)
		var level_force: float = Vector2(sail.force_world.x, sail.force_world.z).length()
		var zr: float = Vector2(moment.x, moment.z).length() / level_force if level_force > 1e-6 else ce_h
		var on_sail: Vector2 = _force_on_the_sail(sail, along, rig.to_body(sail.force_world))
		var balance_on_boom: float = on_sail.y * config.boom_height_m / on_sail.x if on_sail.x > 0.05 else 0.0
		rows.append("%s,%.1f,%.2f,%.1f,%.1f,%.3f,%.4f,%.4f,%.2f,%.2f,%.4f,%.4f,%.4f,%.4f,%.2f,%.2f,%.4f,%.4f" % [
			case_name, wind_ms, q, rigback_deg, alpha_target, rad_to_deg(sail.alpha_rad), sail.cl, sail.cd, sail.lift_n, sail.drag_n,
			ce_h, along_mast, zr, sail.twist_share, rad_to_deg(sail.sheet_angle_rad), rad_to_deg(sail.strip_top_twist_rad),
			on_sail.y, balance_on_boom])


## Where the sail force's line goes through the sail's own surface (the plane of the mast and the
## boom): x metres up the mast from the mast foot, y metres along the boom from the mast. A pull at
## one point of the boom (the harness lines) holds the whole sail, with nothing left for the arms to
## twist, when that point lies on the line from the mast foot through this one: at
## y x boom height / x along the boom (the CSV's balance_on_boom_m).
func _force_on_the_sail(sail: SailModel, point: Vector3, force: Vector3) -> Vector2:
	var mast: Vector3 = sail.mast_direction()
	var boom: Vector3 = sail.boom_direction_local
	var normal: Vector3 = mast.cross(boom).normalized()
	var through: float = force.dot(normal)
	var on_plane: Vector3 = point
	if absf(through) > 1e-6:
		on_plane = point - force * (point.dot(normal) / through)
	# The boom is square to the mast or level (SailConfig.boom_square_to_mast): either way the two
	# shares come from the two directions together.
	var c: float = mast.dot(boom)
	var up: float = on_plane.dot(mast)
	var aft: float = on_plane.dot(boom)
	return Vector2(up - c * aft, aft - c * up) / (1.0 - c * c)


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
			sail.compute(rig, wind, 0.6 + 0.0000001 * float(i % 1000), 0.72, RHO, 0.0, 0.0, -1, SUBSTEP_S)
		var dt: int = Time.get_ticks_usec() - t0
		print("compute(): %.2f microseconds per call (%s wind, %d calls%s)" % [float(dt) / float(n), "the game's gusty, height-graded" if gusts else "an even", n,
			", %d strips" % config.strip_count if config.strip_sail else ""])
