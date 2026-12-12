extends SceneTree
## The pump bench: the game's own SailModel.compute() with the rig swung to and fro in an even
## wind, for the science plan's Phase 3 (Documentation/reports/science/pumping.md). A board at
## rest, the boom held 15 degrees off the centreline, the rig raked back 18 degrees and the wind
## turned for each mean angle of attack, as in the sail bench (sail_bench.gd). Changes nothing in
## the game.
##
##   tools/godot.sh --headless --path Game -s res://dev/pump_bench.gd [-- --sail=res://config/sail_default.tres] [--out=PATH]
##       [--wind=6] [--amplitudes=3,6] [--rates=0.5,0.75,1,1.25,1.5] [--angles=10,15,20,30] [--lag_chords=1.5] [--delay_deg=10]
##
## Two motions, each through the amplitude given and at the rate given (cycles per second):
##   rock   the mast tipped to windward and back about the mast foot (SimControls' rig lean): the
##          motion Mok, Zhou and Zhang (2026) rocked their rigid wing through in a wind tunnel;
##   sheet  the boom pulled in and let out about the mast.
## Three sails:
##   today      the sail of the game as it sails today: only the rig's place changes, the sail does
##              not feel its own motion (WindsurferSim._hold_the_rig() turns the rig frame with the
##              hull's yaw and pitch only, so the lean's and the sheet's own speeds never reach the
##              sail's wind);
##   moved      the same sail with the rig's own motion in its wind (the rig frame's turning rate
##              set to the swing's): the force of the moment, with no memory of the flow;
##   strips     the strip sail (SailConfig.strip_sail) with the rig's own motion in each strip's
##              wind: its strips remember how much of their flow is attached (strip_stall_lag_chords,
##              strip_stall_delay_max_deg).
## Per case the bench settles for SETTLE_CYCLES cycles and averages CYCLES more. The CSV has, as
## coefficients over 0.5 x rho x wind^2 x area: the mean force across the wind (lift), along it
## (drag) and up; the power the swing takes against the air (the sail force's moment about the mast
## foot times the swing's rate, only the parts of the cycle where the sailor must push, over
## 0.5 x rho x wind^3 x area, as Mok's C_P,in,+ve); and the largest moment about the mast foot.
## amplitude 0 is the sail held still.

const RHO: float = 1.225
const BOOM_DEG: float = 15.0
const RIG_BACK_DEG: float = 18.0
const SUBSTEP_S: float = 1.0 / 180.0
const SETTLE_CYCLES: int = 4
const CYCLES: int = 4
const SETTLE_STILL_S: float = 5.0


func _initialize() -> void:
	var args: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var sail_path: String = args.get("sail", "res://config/sail_default.tres")
	var out_path: String = args.get("out", "res://../.sim_output/pump_bench/pump.csv")
	var wind_ms: float = float(args.get("wind", "6"))
	var amplitudes: Array[float] = _floats(args.get("amplitudes", "3,6"))
	var rates: Array[float] = _floats(args.get("rates", "0.5,0.75,1,1.25,1.5"))
	var angles: Array[float] = _floats(args.get("angles", "10,15,20,30"))
	var base: SailConfig = (load(sail_path) as SailConfig).duplicate()
	base.max_rake_deg = maxf(base.max_rake_deg, 30.0)
	var strip_config: SailConfig = base.duplicate()
	strip_config.strip_sail = true
	strip_config.strip_stall_lag_chords = float(args.get("lag_chords", str(strip_config.strip_stall_lag_chords)))
	strip_config.strip_stall_delay_max_deg = float(args.get("delay_deg", str(strip_config.strip_stall_delay_max_deg)))
	var mean_chord: float = base.area_m2 / base.luff_m
	var rows: PackedStringArray = PackedStringArray()
	rows.append("motion,sail,wind_ms,alpha_deg,amplitude_deg,rate_hz,reduced_frequency,cl,cd,cup,cp_in_positive,peak_moment_nm,mean_moment_nm")
	for alpha: float in angles:
		for sail_name: String in ["today", "strips"]:
			rows.append(_case("still", sail_name, strip_config if sail_name == "strips" else base, wind_ms, alpha, 0.0, 0.0, mean_chord))
		for motion: String in ["rock", "sheet"]:
			for amplitude: float in amplitudes:
				for rate: float in rates:
					for sail_name: String in ["today", "moved", "strips"]:
						rows.append(_case(motion, sail_name, strip_config if sail_name == "strips" else base, wind_ms, alpha, amplitude, rate, mean_chord))
	var abs_out: String = ProjectSettings.globalize_path(out_path) if out_path.begins_with("res://") else out_path
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f: FileAccess = FileAccess.open(abs_out, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	print("pump bench: %d cases at %.1f m/s, mean chord %.2f m, strip lag %.2f chords, delay %.1f deg -> %s" % [
		rows.size() - 1, wind_ms, mean_chord, strip_config.strip_stall_lag_chords, strip_config.strip_stall_delay_max_deg, abs_out])
	quit()


func _floats(text: String) -> Array[float]:
	var out: Array[float] = []
	for part: String in text.split(",", false):
		out.append(float(part))
	return out


## One case: the CSV row.
func _case(motion: String, sail_name: String, config: SailConfig, wind_ms: float, alpha_deg: float, amplitude_deg: float, rate_hz: float,
		mean_chord: float) -> String:
	var sail: SailModel = SailModel.new(config)
	var wind_config: WindConfig = WindConfig.new()
	wind_config.speed_kt = wind_ms / SimMath.KNOT_MS
	wind_config.from_bearing_deg = BOOM_DEG + alpha_deg
	wind_config.height_gradient_enabled = false
	wind_config.gusts_enabled = false
	wind_config.shifts_enabled = false
	var wind: WindField = WindField.new(wind_config)
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(92.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.97, 0.0))
	var rig: RigFrame = RigFrame.rigid_on(body, config.mast_foot_local)
	var rake_input: float = RIG_BACK_DEG / config.max_rake_deg
	var rake_rad: float = deg_to_rad(RIG_BACK_DEG)
	var sheet_span_deg: float = config.sheet_angle_out_deg - config.sheet_angle_in_deg
	var amplitude: float = deg_to_rad(amplitude_deg)
	var moving: bool = amplitude > 0.0 and rate_hz > 0.0
	var omega: float = TAU * rate_hz
	var feels_motion: bool = sail_name != "today"
	# The wind's own axes: along it, and across it toward the lee side (the sail is held on the
	# port side, the wind comes over the starboard bow), both level.
	var wind_at: Vector3 = wind.velocity_at(rig.foot_world + Vector3(0.0, 2.0, 0.0))
	var along_wind: Vector3 = SimMath.horizontal(wind_at).normalized()
	var across_wind: Vector3 = Vector3.UP.cross(along_wind)
	if across_wind.x > 0.0:
		across_wind = -across_wind
	var steps_settle: int = int(round(float(SETTLE_CYCLES) / rate_hz / SUBSTEP_S)) if moving else int(SETTLE_STILL_S / SUBSTEP_S)
	var steps_read: int = int(round(float(CYCLES) / rate_hz / SUBSTEP_S)) if moving else 1
	var sum_lift: float = 0.0
	var sum_drag: float = 0.0
	var sum_up: float = 0.0
	var sum_power: float = 0.0
	var sum_moment: float = 0.0
	var peak_moment: float = 0.0
	for i: int in steps_settle + steps_read:
		var t: float = (float(i) + 0.5) * SUBSTEP_S
		var swing: float = amplitude * sin(omega * t) if moving else 0.0
		var swing_rate: float = amplitude * omega * cos(omega * t) if moving else 0.0
		var lean: float = 0.0
		var boom_deg: float = BOOM_DEG
		# The rig's turning rate (the board lies still with its axes along the world's: x to
		# starboard, y up, z aft).
		var turning: Vector3 = Vector3.ZERO
		if motion == "rock":
			# SailModel.mast_direction(): the raked mast tipped toward starboard by the lean. At small
			# leans that is a turn about the level-across-the-mast line in the board's centre plane.
			lean = swing
			turning = Vector3(0.0, sin(rake_rad), -cos(rake_rad)) * swing_rate
		elif motion == "sheet":
			# The boom's angle off the centreline swings about the mast; the sail is on the port
			# side, so letting out turns it about the mast against the mast's own direction.
			boom_deg = BOOM_DEG + rad_to_deg(swing)
			turning = -Vector3(0.0, cos(rake_rad), sin(rake_rad)) * swing_rate
		rig.angular_velocity = turning if feels_motion else Vector3.ZERO
		var sheet: float = (config.sheet_angle_out_deg - boom_deg) / sheet_span_deg
		sail.compute(rig, wind, sheet, rake_input, RHO, lean, 0.0, -1, SUBSTEP_S)
		if i < steps_settle:
			continue
		var force: Vector3 = sail.force_world
		sum_lift += force.dot(across_wind)
		sum_drag += force.dot(along_wind)
		sum_up += force.y
		# The moment the air puts on the rig about the mast foot, and the power the sailor puts in
		# against it: positive while the rig is moved against the air's moment.
		var moment: Vector3 = (sail.ce_world - rig.foot_world).cross(force)
		sum_power += maxf(-moment.dot(turning), 0.0)
		sum_moment += moment.length()
		peak_moment = maxf(peak_moment, moment.length())
	var n: float = float(steps_read)
	var q_area: float = 0.5 * RHO * wind_ms * wind_ms * config.area_m2
	return "%s,%s,%.2f,%.1f,%.1f,%.2f,%.3f,%.4f,%.4f,%.4f,%.4f,%.1f,%.1f" % [
		motion, sail_name, wind_ms, alpha_deg, amplitude_deg, rate_hz, PI * rate_hz * mean_chord / wind_ms,
		sum_lift / n / q_area, sum_drag / n / q_area, sum_up / n / q_area, sum_power / n / (q_area * wind_ms), peak_moment, sum_moment / n]
