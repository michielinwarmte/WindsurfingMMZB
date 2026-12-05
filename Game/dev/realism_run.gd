extends SceneTree
## The realism suite's runner (tools/realism.sh; Documentation/reports/tail_fix/REALISM_SUITE.md).
## Michiel, 5 December 2026: "It should not only be about falls, but about realism how the board acts.
## Really try to get this correct by comparing the video analysis to the game. Setup a proper test suite."
##
## It sails ONE case the way the game sails it and writes every tick down, so the board's behaviour can be
## measured the way the videos were (tools/realism/measure.py does the measuring). It changes nothing in
## the game.
##
## The sailor is the player's own: PlayerController in beginner mode as main.gd sets it up (the night-tuned
## steering, the recovery reflex, the push at 75 %).
##   --rider=pad     (default) with a gamepad whose triggers and sticks this script holds
##   --rider=keys    the keyboard's player: the auto-sheet trims the sail; of the presses below only "body" works
##                   (the body on the mouse, pulled back or pushed forward)
##   RT (the arms)   kept as a skilled player keeps it (at the trim meter's middle), or held: --arms=<0..1>
##   --hold=<share>  the skilled arms let the sail out when it pulls more than this share of what the body's weight
##                   and the feet balance (1 = exactly the balance; without it the arms follow the trim meter only)
##   --pilot.<field>=<number>   a number of the auto-sheet's pilot (the keyboard's player)
##   --press=<what>:<amount>:<from_s>:<until_s>[;<what>:...]   a trigger or a stick pressed for a while
##       what = lt     LT, the weight to the back (0 to 1)
##              body   the right stick, the body fore and aft (+1 all the weight on the back foot, -1 the front)
##              arms   RT held at this value (0 the sail let out, 1 all the way in)
##              steer  the left stick sideways (-1 to +1)
##       the seconds count from the end of the warm-up; the amount is reached over HAND_RAMP_S (a person's hand)
## The water:  --sea=flat | open (the open water's waves) | spot (a sea spot's own sea)
##   --settings=<file.cfg>   on the open water: a saved settings file's wind (its strength, gusts or none), its
##                        waves (the preset and the heights) and its gear, as the game itself would start with
##                        that file; --wind and --gear_... still win over it
##   --spot=<spot.tres>   which spot (default Fuerteventura, Sotavento)
##   --tack=out|in        at a spot: sailing out from the beach, or back in (the same course, the other tack)
##   --start_out_m=<m>    at a spot: this much further out than the spot's start (along the way out)
## The wind:   --wind=<kt at 10 m> (default 20), with the height gradient and the gust patches the game has
##             (--gusts=0: a steady wind)
## The course: --twa=<the true wind angle held, default 100>
## The gear:   --gear_board= --gear_sail= --gear_fin= (gear page ids; none: the default gear), and every
##             --sim. --sail. --fin. --sailor. override the game itself reads (--sailor.mass_kg=90), and
##             --board.<field>= for a number of the board that is not its shape
## The time:   --warm=60 (sailed, not written), --seconds=40 (written), --seed_offset=<n> (another part of
##             the same sea and gusts)
## Output:     --trace=<csv>: every tick of the written part: the telemetry's own columns and EXTRA_COLUMNS.
##             One line on the screen.

const DT: float = 1.0 / 60.0
const DEFAULT_SPOT: String = "res://maps/sotavento/spot.tres"
## The wind on the open water comes from the West (as tools/pad_check.sh has it).
const OPEN_WIND_FROM_DEG: float = 270.0
## How long a hand takes to press a trigger or push a stick all the way.
const HAND_RAMP_S: float = 0.3
## How quickly the skilled player's RT follows the trim meter (run_pad.gd's own number).
const SKILLED_ARMS_GAIN: float = 0.07
## --hold: how fast the arms let the sail out per newton metre of pull the body cannot balance, per tick.
const HOLD_EASE_PER_NM: float = 0.0001

## What this script adds to the telemetry's columns:
##   job_s           seconds since the warm-up ended
##   lt, rt, stick_y, steer   what the hands hold on the pad
##   tail_depth_m    how deep the bottom at the tail is under the water there (negative: clear of the water)
##   nose_depth_m    the same for the bottom at the nose
##   tail_y_m, nose_y_m   the height of those two points in the world (the still water is at 0 on the open water)
##   pitch_rate_dps, roll_rate_dps   how fast the hull turns nose-up and rolls, degrees per second
##   up_speed_ms     the hull's speed straight up
##   trim_press_m    how far behind the stance the sailor's own trim has put the feet's pressure
##   wet_area_m2     the bottom's wet area by the hull's sample points (0: the hull is in the air)
##   board_length_m  the board's length (the same on every tick: the measuring needs it for the pivot)
const EXTRA_COLUMNS: String = "job_s,lt,rt,stick_y,steer,tail_depth_m,nose_depth_m,tail_y_m,nose_y_m,pitch_rate_dps,roll_rate_dps,up_speed_ms,trim_press_m,wet_area_m2,board_length_m,pitch_excess_nm,pull_share,harness_n_per_kg"


## One press of a trigger or a stick.
class Press:
	var what: String = ""
	var amount: float = 0.0
	var from_s: float = 0.0
	var until_s: float = 0.0

	## How far the hand has got at job_s: up over HAND_RAMP_S, down again as quickly.
	func value_at(job_s: float) -> float:
		var up: float = clampf((job_s - from_s) / HAND_RAMP_S, 0.0, 1.0)
		var down: float = clampf((until_s - job_s) / HAND_RAMP_S, 0.0, 1.0)
		return amount * minf(up, down)


var _options: Dictionary[String, String] = {}
var _presses: Array[Press] = []


func _initialize() -> void:
	_options = _read_user_args()
	_presses = _read_presses(_options.get("press", ""))
	var sim: WindsurferSim = _make_sim()
	if sim == null:
		quit(1)
		return
	_sail(sim)
	quit(0)


## Sails the case and writes the trace.
func _sail(sim: WindsurferSim) -> void:
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	# The player's board as main.gd sets it up with the default settings.
	controller.push_level = 0.75
	controller.use_night_tuning(true)
	controller.reflex_on = true
	var with_pad: bool = _options.get("rider", "pad") == "pad"
	var pad: GamepadSteer = GamepadSteer.new()
	pad.from_input = false
	pad.connected = with_pad
	controller.pad = pad
	# The pad's LT and right stick act through the body, which the game gives a board with a pad; the
	# keyboard's player has the body on the mouse.
	var body: MouseBody = MouseBody.new()
	controller.body = body
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	pad.arms = 0.6
	pad.body = 0.0

	var warm_s: float = _options.get("warm", "60").to_float()
	var seconds: float = _options.get("seconds", "40").to_float()
	var held_arms: float = _options.get("arms", "-1").to_float()
	var hold_share: float = _options.get("hold", "-1").to_float()
	for key: String in _options:
		if key.begins_with("pilot."):
			controller.pilot_overrides[key.trim_prefix("pilot.")] = _options[key].to_float()
	var trace: FileAccess = _open_trace()
	var previous_state: WindsurferSim.SailorState = sim.sailor_state
	var falls: int = 0
	var fall_kinds: String = ""
	var nan: bool = false
	var steps: int = int((warm_s + seconds) / DT)
	for i: int in steps:
		var t: Telemetry = sim.telemetry
		var job_s: float = i * DT - warm_s
		# The hands: RT as a skilled player (or held), everything else let go, then the presses of the moment.
		pad.left = Vector2.ZERO
		pad.right = Vector2.ZERO
		pad.body = 0.0
		if not with_pad:
			pass
		elif held_arms >= 0.0:
			pad.arms = held_arms
		else:
			# --hold=<share>: a rider who lets the sail out as soon as it pulls more than this share of what
			# the body's weight and the feet balance (the pull beyond that is feet_moment_excess_nm).
			var over_nm: float = 0.0
			if hold_share >= 0.0:
				var allowed_nm: float = (hold_share - 1.0) * sim.sailor_config.mass_kg * 9.81 * 0.8
				over_nm = t.feet_moment_excess_nm * controller.tack_sign(t) - allowed_nm
			var trim: float = controller.sail_trim(t)
			if over_nm > 0.0:
				pad.arms = clampf(pad.arms - over_nm * HOLD_EASE_PER_NM, 0.0, 1.0)
			elif not is_nan(trim):
				pad.arms = clampf(pad.arms - trim * SKILLED_ARMS_GAIN, 0.0, 1.0)
		for press: Press in _presses:
			var value: float = press.value_at(job_s)
			if job_s < press.from_s or job_s > press.until_s:
				continue
			match press.what:
				"lt":
					pad.body = value
				"body":
					if with_pad:
						pad.right = Vector2(pad.right.x, value)
					else:
						# The mouse pulled back (or pushed forward) this far.
						body.back = value
				"arms":
					pad.arms = value
				"steer":
					pad.left = Vector2(value, 0.0)
		if sim.sailor_state == WindsurferSim.SailorState.SAILING:
			controller.update(t, controls, DT)
		sim.step(DT, controls)
		t = sim.telemetry
		if sim.sailor_state == WindsurferSim.SailorState.SAILING and previous_state == WindsurferSim.SailorState.FALLEN:
			controller.reset_controls(controls)
		var fell_now: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN and previous_state == WindsurferSim.SailorState.SAILING
		previous_state = sim.sailor_state
		if is_nan(t.speed_ms) or is_nan(t.position.y):
			nan = true
			break
		if job_s < 0.0:
			continue
		if fell_now:
			falls += 1
			fall_kinds += ("+" if fall_kinds != "" else "") + sim.fall_kind
		if trace != null:
			trace.store_line(t.to_csv_row() + "," + _extra_row(sim, pad, job_s))
	if trace != null:
		trace.close()
	var t_end: Telemetry = sim.telemetry
	print("%s  %s  wind %.0f kt  twa %.0f  %s  falls %d %s  end: %.1f kn, pitch %+.1f, wet %.2f m%s" % [
		_options.get("tag", "case"), _options.get("sea", "open"), _options.get("wind", "20").to_float(),
		_options.get("twa", "100").to_float(), _gear_text(), falls, fall_kinds, t_end.speed_ms * 1.943844,
		t_end.pitch_deg, t_end.wetted_length_m, "  NaN" if nan else ""])


## What this script adds to a tick's row (EXTRA_COLUMNS).
## The hands' pull as a share of what the body balances: the pull's moment about the feet over the weight at
## its lever from the feet plus the most the feet pass to the deck. Over 1 the sail pulls more than a sailor holds.
func _pull_share(sim: WindsurferSim) -> float:
	var t: Telemetry = sim.telemetry
	var lever_m: float = absf(t.sailor_position_body.x - t.feet_body.x)
	var balance_nm: float = sim.sailor_config.mass_kg * 9.81 * lever_m + sim.sailor_config.feet_moment_max_nm
	return absf(t.heeling_torque_nm) / maxf(balance_nm, 1.0)


func _extra_row(sim: WindsurferSim, pad: GamepadSteer, job_s: float) -> String:
	var buoyancy: BuoyancyModel = sim.buoyancy
	var tail: Vector3 = sim.body.point_world(buoyancy.sample_points[buoyancy.tail_centre_index])
	var nose: Vector3 = sim.body.point_world(buoyancy.sample_points[buoyancy.bow_centre_index])
	var turning: Vector3 = sim.body.angular_velocity_body()
	var numbers: PackedFloat64Array = [
		job_s, pad.body, pad.arms, pad.right.y, pad.left.x,
		buoyancy.point_depths_m[buoyancy.tail_centre_index], buoyancy.point_depths_m[buoyancy.bow_centre_index],
		tail.y, nose.y,
		rad_to_deg(turning.x), rad_to_deg(turning.z), sim.body.velocity.y,
		sim.trim_press_m, buoyancy.wetted_area_m2, sim.board_config.length_m, sim.feet_pitch_excess_nm,
		_pull_share(sim), sim.harness_tension_n / sim.sailor_config.mass_kg]
	var parts: PackedStringArray = PackedStringArray()
	for number: float in numbers:
		parts.append("%.5f" % number)
	return ",".join(parts)


func _open_trace() -> FileAccess:
	var path: String = _options.get("trace", "")
	if path == "":
		return null
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return null
	file.store_line(Telemetry.csv_header() + "," + EXTRA_COLUMNS)
	return file


## The board on its water, in its wind, on its course: flat or open water as tools/pad_check.sh has it,
## or a sea spot's own sea as the spot's sailing scene has it (spot_sailing.gd).
func _make_sim() -> WindsurferSim:
	var sea: String = _options.get("sea", "open")
	var wind_kt: float = _options.get("wind", "20").to_float()
	var twa_deg: float = _options.get("twa", "100").to_float()
	var sim: WindsurferSim
	var start: Vector3 = Vector3.ZERO
	var wind_from_deg: float = OPEN_WIND_FROM_DEG
	# +1: the wind over the starboard side.
	var tack: float = 1.0
	if sea == "spot":
		var spot: Spot = load(_options.get("spot", DEFAULT_SPOT))
		if spot == null:
			push_error("No spot at %s" % _options.get("spot", DEFAULT_SPOT))
			return null
		var environment: EnvironmentConfig = (load(spot.environment_path) as EnvironmentConfig).duplicate()
		environment.water_level_m = spot.water_level_m
		environment.start_hour = spot.start_hour
		sim = WindsurferSim.create_for(environment, false, true)
		sim.wave_set_config.place_waves = true
		wind_from_deg = spot.wind_from_deg
		# The way out is the spot's own start heading; the tack that sails it, and the other one back in.
		var out_tack: float = 1.0 if wrapf(wind_from_deg - spot.start_heading_deg, -180.0, 180.0) > 0.0 else -1.0
		tack = out_tack if _options.get("tack", "out") == "out" else -out_tack
		var out_rad: float = deg_to_rad(spot.start_heading_deg)
		var further_m: float = _options.get("start_out_m", "0").to_float()
		start = spot.start_position() + Vector3(sin(out_rad), 0.0, -cos(out_rad)) * further_m
	else:
		sim = WindsurferSim.create_for(EnvironmentConfig.new(), sea == "open", true)
	var wind: WindConfig = sim.wind_config
	var gear: GearChoice = null
	var settings: SettingsValues = _settings()
	if settings != null and sea != "spot":
		# The saved settings' wind, waves and gear, as main.gd starts the open water with them.
		settings.apply_wind_to(wind)
		wind_from_deg = wind.from_bearing_deg
		wind.height_gradient_enabled = true
		wind.gust_patches = true
		if _options.has("wind"):
			wind.speed_kt = wind_kt
			settings.wind_speed_kt = wind_kt
		if _options.has("gusts"):
			wind.gusts_enabled = _options["gusts"] == "1"
		sim.wave_set_config = settings.build_wave_set_config()
		gear = GearChoice.from_settings(settings)
	else:
		wind.speed_kt = wind_kt
		wind.from_bearing_deg = wind_from_deg
		wind.height_gradient_enabled = true
		wind.gusts_enabled = _options.get("gusts", "1") == "1"
		wind.gust_patches = true
		wind.gust_intensity = 0.2
		wind.gust_period_s = 8.0
		wind.shifts_enabled = false
	sim.wind = WindField.new(wind)
	# The sea is built for the wind that blows (a spot's sea grows with it).
	sim.set_waves(sea != "flat")
	var gear_wanted: bool = _options.has("gear_board") or _options.has("gear_sail") or _options.has("gear_fin")
	if gear_wanted:
		gear = GearChoice.from_ids(_options.get("gear_board", ""), _options.get("gear_sail", ""), _options.get("gear_fin", ""))
	if gear != null:
		sim = gear.sim_with(sim)
		# sim_with() keeps the open water's waves only: a spot's own sea is put back here.
		sim.set_waves(sea != "flat")
	# The same reader as the game's own (--sim.<field>= too).
	PhysicsOverrides.apply(sim, PhysicsOverrides.pick(_options))
	_apply_board_numbers(sim)
	sim.reset(start, deg_to_rad(fposmod(wind_from_deg - twa_deg * tack, 360.0)))
	# --seed_offset=<n>: another part of the same sea and of the same gust patches.
	var seed_offset: float = _options.get("seed_offset", "0").to_float()
	if seed_offset != 0.0:
		sim.time_s = 37.0 * seed_offset
		sim.wind.time_s = 53.0 * seed_offset
	return sim


## --board.<field>=<number>: a number of the board the hull copies every tick (its lag, its air lift, its
## suction: not its shape, which the hull's grid was built from), set on this board's own copy.
func _apply_board_numbers(sim: WindsurferSim) -> void:
	var changed: bool = false
	for key: String in _options:
		if not key.begins_with("board."):
			continue
		if not changed:
			sim.board_config = sim.board_config.duplicate()
			changed = true
		var field: String = key.substr(6)
		if not (field in sim.board_config):
			push_error("No board number '%s' to set." % key)
			continue
		var current: Variant = sim.board_config.get(field)
		var number: float = _options[key].to_float()
		sim.board_config.set(field, (number != 0.0) if current is bool else (int(number) if current is int else number))
	if changed:
		sim.hull.board = sim.board_config
		sim.buoyancy.board = sim.board_config


## --settings=<file.cfg>: the saved settings read from that file (null: none asked for).
func _settings() -> SettingsValues:
	var path: String = _options.get("settings", "")
	if path == "":
		return null
	var settings: SettingsValues = SettingsValues.new()
	if settings.load_file(path) != OK:
		push_error("Cannot read the settings file %s" % path)
		return null
	return settings


func _gear_text() -> String:
	var ids: PackedStringArray = PackedStringArray()
	for key: String in ["gear_board", "gear_sail", "gear_fin"]:
		if _options.has(key):
			ids.append(_options[key])
	return "default gear" if ids.is_empty() else "+".join(ids)


## --press=<what>:<amount>:<from_s>:<until_s>[;...]
func _read_presses(text: String) -> Array[Press]:
	var presses: Array[Press] = []
	for item: String in text.split(";", false):
		var parts: PackedStringArray = item.split(":")
		if parts.size() != 4:
			push_error("--press needs what:amount:from_s:until_s, got '%s'" % item)
			continue
		var press: Press = Press.new()
		press.what = parts[0]
		press.amount = parts[1].to_float()
		press.from_s = parts[2].to_float()
		press.until_s = parts[3].to_float()
		presses.append(press)
	return presses


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
