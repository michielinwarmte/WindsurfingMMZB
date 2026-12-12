extends SceneTree
## The hull towed through regular waves at a fixed speed, free to rise, fall and pitch: the extra
## drag the waves cost, by wave length. A measuring tool for the science plan's Phase 4d (the hull
## over waves, Documentation/reports/science/hull.md section 5). It changes nothing in the game.
##
## A towing tank tests a planing model in waves this way: the carriage holds the speed and the
## heading, the model is free in heave and pitch, and a load cell reads the towing force. De Luca,
## Pensa and Pigazzini (2023) did so with two planing hulls and found where the extra drag peaks
## and how it grows with the speed and the wave's height. This tool does the same with the game's
## hull alone (no sail, no fin, no rider's balance): a rigid weight rests on the hull at one point,
## the hull is held on its course at the towing speed, level across, and the buoyancy and the hull
## models are run substep by substep exactly as WindsurferSim.step runs them (the same order, the
## same substep, the water taken along shared the same way). The mean of the water's backward
## force over a whole number of waves is the drag; less the drag on flat water it is the extra
## drag of the waves.
##
## What the weight is: a mass of load / g at --at metres ahead of the tail, on the bottom's level
## (so the flat-water answer equals Game/dev/hull_tow.gd's balance), --vcg metres above it, with a
## pitch inertia of mass x (--gyration x board length)^2. De Luca's models had a pitch radius of
## gyration of 0.25 of their waterline length. A rider is not a rigid weight: this is the hull's
## own behaviour, the way a tank sees it, not the sailed board's.
##
## Run from the repo root (Git Bash):
##   tools/godot.sh --path Game --headless -s res://dev/hull_tow_waves.gd -- --speeds_kt=8.6,11 --lengths_m=2.3,3.4,4.6,5.7,6.8,9.1,13.7
##   ... -- --speeds_kt=20 --lengths_m=4,8,12 --ratio=25 --load=700 --at=0.62
## --load: the weight the water carries (N). --at: where it rests, metres ahead of the tail.
## --speeds_kt: the towing speeds. --lengths_m: the wave lengths, crest to crest.
## --ratio: the wave's length over its height (50: the tank's reference steepness), or
## --height_m: one height for every length instead. --from_deg: where the waves come from, measured
##   from the bow (0 = head on, the tank's case; 180 = from behind).
## --gyration, --vcg: see above. --settle_s: the time before the measuring starts (default 8).
## --start=steady (default): for the first half of the settling time the hull's rise, fall and pitch
##   are braked hard, so it finds its balance without a swing, and is then let go. --start=kicked: it
##   is dropped in at 4 degrees of trim and left alone. The two can end differently: a planing hull
##   can run steady and also bounce at the same speed (porpoising).
## --hold_trim=<deg>: the carriage also holds the pitch, at this trim (bow up): the hull can only rise
##   and fall. A hull whose lift follows its depth without a delay cannot keep bouncing that way
##   (Hewitt, Balmforth and McElwaine 2011); this is the check of that. Use --start=kicked with it.
## --calm=1: flat water only, one line per speed: is the hull steady there, or does it bounce by
##   itself, how far and how fast, beside the trim Savitsky's porpoising limit allows for the load
##   (HullModel.critical_trim_deg, Day and Haag's tank tests).
## --waves_measured: how many wave meetings the means are taken over (default 30).
## --substeps=<n>: the substeps in a tick of 1/60 s (the game's SimConfig.substeps, 3), to see whether
##   an answer depends on the size of the time step.
## --series=<file.csv>: also write the last run's time series (time, height, pitch, drag, the water's height).
## --board_file / --board.<field>: another board, as hull_tow.gd.

const KNOT_MS: float = 0.514444
## The game's substep: a physics tick of 1/60 s in SimConfig.substeps parts.
const TICK_S: float = 1.0 / 60.0

var _options: Dictionary[String, String] = {}
var _sim: WindsurferSim
var _load_n: float = 1003.0
var _at_m: float = 0.8
var _vcg_m: float = 0.0
var _gyration: float = 0.25
var _settle_s: float = 8.0
var _waves_measured: int = 30
var _from_deg: float = 0.0
var _series_path: String = ""
var _start_steady: bool = true
var _hold_trim: bool = false
var _hold_trim_deg: float = 0.0

# One run's results (filled by _run).
var _mean_drag_n: float = 0.0
var _mean_friction_n: float = 0.0
var _mean_pitch_deg: float = 0.0
var _pitch_swing_deg: float = 0.0
var _heave_swing_m: float = 0.0
var _bow_acceleration_g: float = 0.0
var _centre_acceleration_g: float = 0.0
var _dry_share: float = 0.0
var _meeting_hz: float = 0.0
var _mean_wet_length_m: float = 0.0
var _pitch_hz: float = 0.0
var _mean_critical_trim_deg: float = 0.0
var _mean_lift_n: float = 0.0
var _mean_buoyancy_n: float = 0.0


func _initialize() -> void:
	_options = _read_user_args()
	_load_n = _options.get("load", "1003").to_float()
	_at_m = _options.get("at", "0.8").to_float()
	_vcg_m = _options.get("vcg", "0").to_float()
	_gyration = _options.get("gyration", "0.25").to_float()
	_settle_s = _options.get("settle_s", "8").to_float()
	_waves_measured = _options.get("waves_measured", "30").to_int()
	_from_deg = _options.get("from_deg", "0").to_float()
	_series_path = _options.get("series", "")
	_start_steady = _options.get("start", "steady") != "kicked"
	_hold_trim = _options.has("hold_trim")
	_hold_trim_deg = _options.get("hold_trim", "0").to_float()
	var speeds_kt: PackedFloat64Array = _number_list(_options.get("speeds_kt", "8.6,11"))
	var lengths_m: PackedFloat64Array = _number_list(_options.get("lengths_m", "2.3,3.4,4.6,5.7,6.8,9.1,13.7"))
	var ratio: float = _options.get("ratio", "50").to_float()
	var fixed_height_m: float = _options.get("height_m", "0").to_float()
	_make_sim()
	var board: BoardConfig = _sim.board_config
	var gravity: float = _sim.sim_config.gravity_ms2
	print("Hull tow in waves: %.0f N (%.1f kg) resting %.2f m ahead of the tail, %.2f m above the bottom; pitch radius of gyration %.2f of the length (%.1f kg m2); the board %.2f m long, %.2f m wide; waves from %.0f degrees off the bow" % [
		_load_n, _load_n / gravity, _at_m, _vcg_m, _gyration, _pitch_inertia_kgm2(), board.length_m, board.width_m, _from_deg])
	if _options.get("calm", "0") == "1":
		_calm_table(speeds_kt)
		quit(0)
		return
	for speed_kt: float in speeds_kt:
		var speed_ms: float = speed_kt * KNOT_MS
		_run(speed_ms, 0.0, 0.0)
		var calm_drag_n: float = _mean_drag_n
		print("")
		print("%.1f kn (%.2f m/s; Froude number on the board's length %.2f): flat water: drag %.1f N (friction %.1f), trim %.2f deg +- %.2f, wet length %.2f m%s" % [
			speed_kt, speed_ms, speed_ms / sqrt(gravity * board.length_m), calm_drag_n, _mean_friction_n, _mean_pitch_deg, _pitch_swing_deg, _mean_wet_length_m,
			"  (it bounces by itself on flat water: the extra drag below is against that)" if _pitch_swing_deg > 0.25 else ""])
		print("wave L  L/board  height | meets Hz (theory) | drag N  extra N  extra %  sigma | friction | trim  pitch+-  heave+-  | bow g  centre g | dry %")
		for length_m: float in lengths_m:
			var height_m: float = fixed_height_m if fixed_height_m > 0.0 else length_m / ratio
			_run(speed_ms, length_m, height_m)
			var extra_n: float = _mean_drag_n - calm_drag_n
			# The usual non-dimensional extra drag: over rho g amplitude^2 width^2 / length.
			var amplitude_m: float = 0.5 * height_m
			var sigma: float = extra_n / (_sim.water_config.density_kg_m3 * gravity * amplitude_m * amplitude_m * board.width_m * board.width_m / board.length_m)
			var wave_number: float = TAU / length_m
			var theory_hz: float = absf(sqrt(gravity * wave_number) + wave_number * speed_ms * cos(deg_to_rad(_from_deg))) / TAU
			print("%6.2f  %6.2f  %6.3f | %5.2f    (%5.2f)  | %6.1f  %6.1f  %6.1f  %6.2f | %6.1f   | %5.2f  %5.2f   %6.3f  | %5.2f  %5.2f    | %4.1f" % [
				length_m, length_m / board.length_m, height_m, _meeting_hz, theory_hz, _mean_drag_n, extra_n, 100.0 * extra_n / calm_drag_n, sigma,
				_mean_friction_n, _mean_pitch_deg, _pitch_swing_deg, _heave_swing_m, _bow_acceleration_g, _centre_acceleration_g, 100.0 * _dry_share])
	print("")
	print("meets Hz: how often the hull meets a wave, counted from the water's height under the weight (theory: deep-water waves met at the towing speed). drag: the mean backward force of the water. extra: less the flat-water drag. sigma: the extra drag over rho g amplitude^2 width^2 / length. trim: the mean pitch, bow up. pitch+-, heave+-: half the swing from lowest to highest (deg, m; the heave at the weight). bow g, centre g: the root mean square of the vertical acceleration half a board length ahead of the weight and at the weight, in g. dry %: the share of the time the bottom is out of the water.")
	quit(0)


## Flat water only: one line per speed, from both starts.
func _calm_table(speeds_kt: PackedFloat64Array) -> void:
	var board: BoardConfig = _sim.board_config
	var gravity: float = _sim.sim_config.gravity_ms2
	print("flat water, each speed from both starts (steady: braked to its balance, then let go; kicked: dropped in at 4 degrees)")
	print("kt     Fn(L) | start   | trim   pitch+-  bounce Hz  heave+-  | drag N  lift  buoy | limit trim | verdict")
	for speed_kt: float in speeds_kt:
		var speed_ms: float = speed_kt * KNOT_MS
		for steady: bool in [true, false]:
			_start_steady = steady
			_run(speed_ms, 0.0, 0.0)
			var verdict: String = "steady"
			if _dry_share > 0.0:
				verdict = "leaves the water (%.0f %% of the time dry)" % (100.0 * _dry_share)
			elif _pitch_swing_deg > 0.25 or (_hold_trim and _heave_swing_m > 0.005):
				verdict = "bounces"
			print("%5.1f  %4.2f  | %-7s | %5.2f  %6.2f   %6.2f     %6.3f  | %6.1f  %4.0f  %4.0f | %6.2f     | %s" % [
				speed_kt, speed_ms / sqrt(gravity * board.length_m), "steady" if steady else "kicked", _mean_pitch_deg, _pitch_swing_deg,
				_pitch_hz if _pitch_swing_deg > 0.25 else 0.0, _heave_swing_m, _mean_drag_n, _mean_lift_n, _mean_buoyancy_n, _mean_critical_trim_deg, verdict])
	print("trim: the mean pitch, bow up (deg). pitch+-, heave+-: half the swing from lowest to highest over the measured time. bounce Hz: how often the pitch swings. limit trim: the trim above which Savitsky's porpoising limit says a planing hull with this load bounces (the mean over the run of HullModel.critical_trim_deg).")


## The game's default sim, with the board's overrides (as hull_tow.gd).
func _make_sim() -> void:
	_sim = WindsurferSim.create_default()
	var board: BoardConfig = _sim.board_config.duplicate() as BoardConfig
	var changed: bool = false
	if _options.has("board_file"):
		board = (load(_options["board_file"]) as BoardConfig).duplicate() as BoardConfig
		changed = true
	for key: String in _options:
		if key.begins_with("board.") and key.substr(6) in board:
			var current: Variant = board.get(key.substr(6))
			var number: float = _options[key].to_float()
			board.set(key.substr(6), (number != 0.0) if current is bool else (int(number) if current is int else number))
			changed = true
	if changed:
		_sim = WindsurferSim.new(board, _sim.sail_config, _sim.fin_config, _sim.sailor_config,
			_sim.water_config, _sim.wind_config, _sim.sim_config, _sim.wave_set_config)


func _pitch_inertia_kgm2() -> float:
	var radius_m: float = _gyration * _sim.board_config.length_m
	return _load_n / _sim.sim_config.gravity_ms2 * radius_m * radius_m


## One regular wave on the water (a trochoid, as Game/dev/run_reach.gd's --wave), or flat water for
## a height of 0. The hull moves toward the north (-z); the wave comes from --from_deg off the bow.
func _set_the_water(length_m: float, height_m: float) -> void:
	if height_m <= 0.0:
		_sim.set_waves(false)
		return
	var wave: GerstnerWaveConfig = GerstnerWaveConfig.new()
	wave.group = GerstnerWaveConfig.Group.CHOP
	wave.wavelength_m = length_m
	wave.amplitude_m = 0.5 * height_m
	wave.steepness = wave.wave_number() * wave.amplitude_m
	wave.direction_offset_deg = 0.0
	var waves: Array[GerstnerWaveConfig] = []
	waves.append(wave)
	var wave_set: WaveSetConfig = WaveSetConfig.new()
	wave_set.enable_waves = true
	wave_set.waves = waves
	_sim.wave_set_config = wave_set
	_sim.wind_config.from_bearing_deg = _from_deg
	_sim.set_waves(true)


## Tows the hull at a speed over one wave (or flat water) and fills the results.
func _run(speed_ms: float, length_m: float, height_m: float) -> void:
	_set_the_water(length_m, height_m)
	var body: SimRigidBody = _sim.body
	var board: BoardConfig = _sim.board_config
	var hull: HullModel = _sim.hull
	var buoyancy: BuoyancyModel = _sim.buoyancy
	var water: WaterSurface = _sim.hull_water
	var gravity: float = _sim.sim_config.gravity_ms2
	var mass_kg: float = _load_n / gravity
	var sub_dt: float = TICK_S / float(maxi(_options.get("substeps", str(_sim.sim_config.substeps)).to_int(), 1))
	# The rigid weight: where it sits in the board, and its inertia (only the pitch matters: the
	# other turns are held).
	var com_offset: Vector3 = Vector3(0.0, -0.5 * board.thickness_m + _vcg_m, 0.5 * board.length_m - _at_m)
	var pitch_inertia: float = _pitch_inertia_kgm2()
	var inertia: Basis = Basis(Vector3(pitch_inertia, 0.0, 0.0), Vector3(0.0, 10.0 * pitch_inertia, 0.0), Vector3(0.0, 0.0, 10.0 * pitch_inertia))
	body.basis = Basis(Vector3.RIGHT, deg_to_rad(_hold_trim_deg if _hold_trim else 4.0))
	body.set_mass_properties(mass_kg, inertia, com_offset)
	body.set_origin_world(Vector3(0.0, 0.02, 0.0))
	body.velocity = Vector3(0.0, 0.0, -speed_ms)
	body.angular_velocity = Vector3.ZERO
	body.internal_velocity = Vector3.ZERO
	body.set_added_mass_up(0.0)
	body.set_added_mass_sway(0.0)
	body.clear_forces()
	hull.forget_the_sea()

	# How long the measuring takes: a whole number of wave meetings (flat water: 6 s).
	var meeting_s: float = 0.0
	if height_m > 0.0:
		var wave_number: float = TAU / length_m
		meeting_s = TAU / absf(sqrt(gravity * wave_number) + wave_number * speed_ms * cos(deg_to_rad(_from_deg)))
	var measure_s: float = float(_waves_measured) * meeting_s if meeting_s > 0.0 else 12.0
	var steps_settle: int = int(round(_settle_s / sub_dt))
	var steps_measure: int = int(round(measure_s / sub_dt))
	# The steady start: the rise, fall and pitch braked for the first half of the settling time.
	var steps_braked: int = steps_settle / 2 if _start_steady else 0
	var pitches: PackedFloat64Array = PackedFloat64Array()
	var sum_critical_trim: float = 0.0
	var sum_lift: float = 0.0
	var sum_buoyancy: float = 0.0

	var bow_local: Vector3 = com_offset + Vector3(0.0, 0.0, -0.5 * board.length_m)
	var sum_drag: float = 0.0
	var sum_friction: float = 0.0
	var sum_pitch: float = 0.0
	var sum_wet_length: float = 0.0
	var pitch_low: float = INF
	var pitch_high: float = -INF
	var heave_low: float = INF
	var heave_high: float = -INF
	var sum_bow_acc2: float = 0.0
	var sum_centre_acc2: float = 0.0
	var dry_steps: int = 0
	var up_crossings: int = 0
	var first_crossing_s: float = -1.0
	var last_crossing_s: float = -1.0
	var water_before_m: float = 0.0
	var bow_speed_before: float = 0.0
	var centre_speed_before: float = 0.0
	var series: PackedStringArray = PackedStringArray()
	if _series_path != "":
		series.append("time_s,height_m,pitch_deg,drag_n,water_m,lift_n,buoyancy_n,wet_length_m")
	var time_s: float = 0.0
	for step: int in steps_settle + steps_measure:
		# One substep, in WindsurferSim.step's order: the weight, the buoyancy, the hull, the water
		# taken along, then the motion.
		body.add_force(Vector3(0.0, -gravity * mass_kg, 0.0))
		buoyancy.apply(body, water, time_s, gravity, sub_dt)
		hull.compute(body, buoyancy, water, time_s, gravity, mass_kg, sub_dt)
		var inertia_with_water: Basis = inertia
		inertia_with_water.x = Vector3(pitch_inertia + hull.pitch_added_inertia_kgm2, 0.0, 0.0)
		body.take_water_along(hull.heave_added_mass_kg, inertia_with_water)
		body.set_added_mass_up(hull.heave_added_mass_kg)
		body.set_mass_properties(mass_kg, inertia_with_water, com_offset)
		# The carriage: it takes the water's whole fore-and-aft and sideways force (the fore-and-aft
		# part is the drag it reads) and every turn but the pitch.
		var force: Vector3 = body._force_sum
		var torque: Vector3 = body.torque_sum()
		var drag_n: float = force.z
		body.clear_forces()
		body.add_force(Vector3(0.0, force.y, 0.0))
		body.add_torque(Vector3(0.0 if _hold_trim else torque.x, 0.0, 0.0))
		body.integrate(sub_dt)
		body.velocity = Vector3(0.0, body.velocity.y, -speed_ms)
		body.angular_velocity = Vector3(0.0 if _hold_trim else body.angular_velocity.x, 0.0, 0.0)
		body.position = Vector3(0.0, body.position.y, body.position.z)
		if step < steps_braked:
			body.velocity = Vector3(0.0, 0.97 * body.velocity.y, -speed_ms)
			body.angular_velocity = Vector3(0.97 * body.angular_velocity.x, 0.0, 0.0)
		time_s += sub_dt

		var bow_speed: float = body.point_velocity(body.point_world(bow_local)).y
		var centre_speed: float = body.velocity.y
		if step >= steps_settle:
			sum_drag += drag_n
			sum_friction += hull.friction_n
			var pitch_deg: float = rad_to_deg(body.pitch_rad())
			sum_pitch += pitch_deg
			pitches.append(pitch_deg)
			sum_critical_trim += hull.critical_trim_deg
			sum_lift += hull.planing_lift_n
			sum_buoyancy += buoyancy.buoyancy_force_n
			sum_wet_length += hull.wetted_length_m
			pitch_low = minf(pitch_low, pitch_deg)
			pitch_high = maxf(pitch_high, pitch_deg)
			heave_low = minf(heave_low, body.position.y)
			heave_high = maxf(heave_high, body.position.y)
			var bow_acc: float = (bow_speed - bow_speed_before) / sub_dt
			var centre_acc: float = (centre_speed - centre_speed_before) / sub_dt
			sum_bow_acc2 += bow_acc * bow_acc
			sum_centre_acc2 += centre_acc * centre_acc
			if not buoyancy.is_floating:
				dry_steps += 1
			# The wave meetings, counted where the water under the weight rises through its mean.
			var water_m: float = water.height_at(body.position.x, body.position.z, time_s)
			if step > steps_settle and water_before_m < 0.0 and water_m >= 0.0:
				up_crossings += 1
				if first_crossing_s < 0.0:
					first_crossing_s = time_s
				last_crossing_s = time_s
			water_before_m = water_m
			if _series_path != "":
				series.append("%.4f,%.4f,%.3f,%.2f,%.4f,%.1f,%.1f,%.3f" % [time_s, body.position.y, pitch_deg, drag_n, water_m, hull.planing_lift_n, buoyancy.buoyancy_force_n, hull.wetted_length_m])
		bow_speed_before = bow_speed
		centre_speed_before = centre_speed

	var count: float = float(maxi(steps_measure, 1))
	_mean_drag_n = sum_drag / count
	_mean_friction_n = sum_friction / count
	_mean_pitch_deg = sum_pitch / count
	_mean_wet_length_m = sum_wet_length / count
	_mean_critical_trim_deg = sum_critical_trim / count
	_mean_lift_n = sum_lift / count
	_mean_buoyancy_n = sum_buoyancy / count
	# How often the pitch swings: its upward crossings of its own mean.
	var crossings: int = 0
	var first_step: int = -1
	var last_step: int = -1
	for i: int in range(1, pitches.size()):
		if pitches[i - 1] < _mean_pitch_deg and pitches[i] >= _mean_pitch_deg:
			crossings += 1
			if first_step < 0:
				first_step = i
			last_step = i
	_pitch_hz = float(crossings - 1) / (float(last_step - first_step) * sub_dt) if crossings > 1 else 0.0
	_pitch_swing_deg = 0.5 * (pitch_high - pitch_low)
	_heave_swing_m = 0.5 * (heave_high - heave_low)
	_bow_acceleration_g = sqrt(sum_bow_acc2 / count) / gravity
	_centre_acceleration_g = sqrt(sum_centre_acc2 / count) / gravity
	_dry_share = float(dry_steps) / count
	_meeting_hz = float(up_crossings - 1) / (last_crossing_s - first_crossing_s) if up_crossings > 1 else 0.0
	if _series_path != "":
		var file: FileAccess = FileAccess.open(_series_path, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(series) + "\n")
			file.close()


func _number_list(text: String) -> PackedFloat64Array:
	var values: PackedFloat64Array = PackedFloat64Array()
	for part: String in text.split(",", false):
		values.append(part.to_float())
	return values


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
