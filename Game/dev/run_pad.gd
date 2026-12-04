extends SceneTree
## The gamepad's stick sailed on the real physics against the keyboard (backlog E07.S04; Max, 1 December
## 2026: "test them thoroughly"; eight ways were tested here and Max kept the one that steers by degrees,
## with RB held for the short turn). The player's board as the game sets it up (PlayerController in beginner
## mode with the auto-sheet, the night-tuned steering, the recovery reflex, the push at 75 %) on the
## game's open water (waves, the wind's height gradient, gust patches), with a GamepadSteer whose sticks
## this harness moves the way a player would for each job. Falls are real: the sailor waterstarts after
## the sim's own delay. Nothing in Game/sim/ is changed. Use tools/pad_check.sh.
##
## The jobs, each after WARM_S of sailing a starboard beam reach with the stick let go:
##   hold     the stick let go for JOB_S: how far the heading wanders (the heading hold, with the pad on)
##   up45     head up 45 degrees (to a true wind angle of 45)
##   away45   bear away 45 degrees (to 135)
##   short    the short turn: bear away to 150 with RB (Shift on the keyboard) and the stick (key) held
##   trim     the pad's arms (RT) and body (LT) held at fixed values (--trim_arms=, --trim_body=) on a course
##            held (--trim_twas=): what a sail too loose or too tight, and a body not hung out, cost
## The stick's player sheets with RT as a skilled sailor would (to the trim meter's middle,
## PlayerController.sail_trim()) and leaves LT (the weight to the back) to the sailor's own trim; the
## keyboard's player has the auto-sheet. In the trim job LT is the weight to the back.
##   tack     onto port tack: A (Space) with the stick (key) toward the turn
##   gybe     the same round the stern
## Each case prints one line and appends a row to --out (a CSV).
##
## Arguments after "--":
##   [--schemes=keys,stick] [--winds=12,18,24]  (keys: the keyboard, A/D, Shift and Space; stick: the
##      gamepad's left stick, RB and A)
##   [--jobs=hold,up45,away45,short,tack,gybe] [--trim_arms=0.3,0.5,0.7,0.9] [--trim_body=0,0.5,1]
##   [--trim_twas=60,120] [--waves=1] [--gusts=1] [--seed_offset=0] (another start on the same sea and gusts)
##   [--slice=<i>/<n>] [--out=<csv>] [--label=<text>]

const DT: float = 1.0 / 60.0
## The wind from the West: a starboard beam reach heads South.
const WIND_FROM_DEG: float = 270.0
const START_TWA_DEG: float = 90.0
const WARM_S: float = 20.0
const JOB_S: float = 25.0
## A turn counts as there within this many degrees of the true wind angle it was for.
const THERE_DEG: float = 5.0
## The player's hands: a stick pushed over STICK_RAMP_S (a person, not a switch), to STICK_SHARE of
## its throw, let go within LET_GO_DEG of the course (the board then settles by itself).
const STICK_RAMP_S: float = 0.25
const STICK_SHARE: float = 0.7
const LET_GO_DEG: float = 8.0
## The short turn's course (a true wind angle on starboard tack).
const SHORT_TWA_DEG: float = 150.0

var _options: Dictionary[String, String] = {}
## The keyboard's keys this harness holds (the reference column, "keys").
var _keys_down: Dictionary[String, bool] = {}


class PadCase:
	## 0: the gamepad's stick, -1: the keyboard (A/D, Shift and Space; the reference).
	var scheme: int
	var scheme_name: String
	var wind_kt: float
	var job: String
	## The trim job: RT, LT and the true wind angle sailed (90 for the other jobs).
	var arms: float = NAN
	var body: float = NAN
	var twa_deg: float = START_TWA_DEG


class PadResult:
	var falls: int = 0
	var fall_kinds: String = ""
	## The job done (a turn there, a manoeuvre onto port tack and settled, a hold with the heading kept).
	var done: bool = false
	## When the turn got there or the manoeuvre ended, from the job's start (-1: never).
	var time_s: float = -1.0
	## A turn: how far past the course it swung after getting there. A hold: how far the heading wandered.
	var overshoot_deg: float = 0.0
	## The mean miss over the job's last 3 s (true wind angle, or heading for the hold).
	var final_miss_deg: float = 0.0
	## A tack or gybe that was not asked for (a turn job), or the wrong one.
	var unwanted: bool = false
	var speed_end_kt: float = 0.0
	var speed_min_kt: float = 999.0
	var nan: bool = false


func _initialize() -> void:
	_options = _read_user_args()
	var cases: Array[PadCase] = _build_cases()
	var slice: PackedStringArray = _options.get("slice", "0/1").split("/")
	var first: int = slice[0].to_int()
	var every: int = maxi(slice[1].to_int(), 1)
	var out: String = _options.get("out", "")
	for i: int in cases.size():
		if i % every != first:
			continue
		var case: PadCase = cases[i]
		var r: PadResult = _run_case(case)
		print(_format(case, r))
		if out != "":
			_append_row(out, _csv_header(), _csv_row(case, r))
	quit(0)


func _build_cases() -> Array[PadCase]:
	var names: PackedStringArray = _options.get("schemes", "keys,stick").split(",")
	var winds: PackedStringArray = _options.get("winds", "12,18,24").split(",")
	var jobs: PackedStringArray = _options.get("jobs", "hold,up45,away45,short,tack,gybe").split(",")
	var cases: Array[PadCase] = []
	for name: String in names:
		var scheme: int = -1 if name == "keys" else (0 if name == "stick" else -2)
		if scheme == -2:
			push_error("unknown scheme " + name)
			continue
		for wind: String in winds:
			for job: String in jobs:
				if job == "trim":
					cases.append_array(_trim_cases(scheme, name, wind.to_float()))
					continue
				var c: PadCase = PadCase.new()
				c.scheme = scheme
				c.scheme_name = name
				c.wind_kt = wind.to_float()
				c.job = job
				cases.append(c)
	return cases


## The trim job's cases: every RT, LT and course asked for (the stick only).
func _trim_cases(scheme: int, name: String, wind_kt: float) -> Array[PadCase]:
	var cases: Array[PadCase] = []
	if scheme < 0:
		return cases
	for twa: String in _options.get("trim_twas", "60,120").split(","):
		for arms: String in _options.get("trim_arms", "0.3,0.5,0.7,0.9").split(","):
			for body: String in _options.get("trim_body", "0,0.5,1").split(","):
				var c: PadCase = PadCase.new()
				c.scheme = scheme
				c.scheme_name = name
				c.wind_kt = wind_kt
				c.job = "trim"
				c.twa_deg = twa.to_float()
				c.arms = arms.to_float()
				c.body = body.to_float()
				cases.append(c)
	return cases


func _run_case(case: PadCase) -> PadResult:
	var sim: WindsurferSim = _make_sim(case.wind_kt)
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	# The player's board as main.gd sets it up with the default settings.
	controller.push_level = 0.75
	controller.use_night_tuning(true)
	controller.reflex_on = true
	var pad: GamepadSteer = GamepadSteer.new()
	pad.from_input = false
	pad.connected = case.scheme >= 0
	controller.pad = pad
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	sim.reset(Vector3.ZERO, deg_to_rad(_heading_for(case.twa_deg, 1.0)))
	# --seed_offset=<n>: another part of the same sea and of the same gust patches (the water's and the wind's clocks
	# start n x 37 s and n x 53 s on), so a case can be sailed more than once (4 December 2026: the header named the
	# option, nothing read it).
	var seed_offset: float = _options.get("seed_offset", "0").to_float()
	if seed_offset != 0.0:
		sim.time_s = 37.0 * seed_offset
		sim.wind.time_s = 53.0 * seed_offset
	# The pad's LT (the weight to the back) acts through the body, which the game gives a board with a pad.
	if pad.connected:
		controller.body = MouseBody.new()
	pad.arms = 0.6
	pad.body = 0.0

	var r: PadResult = PadResult.new()
	var previous_state: WindsurferSim.SailorState = sim.sailor_state
	var steps: int = int((WARM_S + JOB_S) / DT)
	var job_heading_deg: float = NAN
	var was_in_manoeuvre: bool = false
	var manoeuvres_started: int = 0
	var reached_at_s: float = -1.0
	var misses: PackedFloat32Array = PackedFloat32Array()
	var a_was_down: bool = false
	for i: int in steps:
		var t: Telemetry = sim.telemetry
		var job_s: float = i * DT - WARM_S
		var a_down: bool = false
		pad.left = Vector2.ZERO
		_wanted_keys.clear()
		if job_s >= 0.0:
			if is_nan(job_heading_deg):
				job_heading_deg = t.heading_deg
			a_down = _hands(case, pad, controller, t, job_s, reached_at_s >= 0.0)
		if case.job == "trim" and job_s >= 0.0:
			pad.arms = case.arms
			pad.body = case.body
		elif pad.connected:
			_skilled_arms(pad, controller, t)
		_press_keys()
		# A: pressed for one update (the input map's "tack", as the pad's A button sends it).
		if a_down and not a_was_down:
			Input.action_press("tack")
		elif not a_down and a_was_down:
			Input.action_release("tack")
		a_was_down = a_down
		if sim.sailor_state == WindsurferSim.SailorState.SAILING:
			controller.update(t, controls, DT)
		sim.step(DT, controls)
		t = sim.telemetry
		if sim.sailor_state == WindsurferSim.SailorState.SAILING and previous_state == WindsurferSim.SailorState.FALLEN:
			controller.reset_controls(controls)
		var fell_now: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN and previous_state == WindsurferSim.SailorState.SAILING
		previous_state = sim.sailor_state
		if is_nan(t.speed_ms) or is_nan(t.position.y):
			r.nan = true
			break
		if job_s < 0.0:
			continue
		if fell_now:
			r.falls += 1
			r.fall_kinds += ("+" if r.fall_kinds != "" else "") + sim.fall_kind
		var in_manoeuvre: bool = controller.manoeuvre != PlayerController.Manoeuvre.NONE
		if in_manoeuvre and not was_in_manoeuvre:
			manoeuvres_started += 1
		if was_in_manoeuvre and not in_manoeuvre and r.time_s < 0.0 and (case.job == "tack" or case.job == "gybe"):
			r.time_s = job_s
		was_in_manoeuvre = in_manoeuvre
		var speed_kt: float = t.speed_ms * 1.943844
		if job_s > 3.0:
			r.speed_min_kt = minf(r.speed_min_kt, speed_kt)
		var miss: float = _miss_deg(case, t, job_heading_deg)
		if case.job == "up45" or case.job == "away45" or case.job == "short":
			if reached_at_s < 0.0 and absf(miss) <= THERE_DEG:
				reached_at_s = job_s
				r.time_s = job_s
			if reached_at_s >= 0.0:
				# Past the course in the turn's direction: heading up past 45 is a smaller angle.
				var past: float = -miss if case.job == "up45" else miss
				r.overshoot_deg = maxf(r.overshoot_deg, past)
		elif case.job == "hold":
			r.overshoot_deg = maxf(r.overshoot_deg, absf(miss))
		if _options.get("trace", "0") == "1" and i % 30 == 0:
			# --trace=1: every half second of the job, what the board and the hands do.
			print("  %5.1f s  twa %+6.1f  awa %+6.1f  speed %4.1f kt  RT %.2f  sheet %.2f  ease %.2f  alpha %5.1f  trim %+.2f  lean %.2f  LT %.2f  heel %+5.1f" % [
				job_s, t.twa_deg, t.awa_deg, speed_kt, pad.arms, controls.sheet, controller.ease, t.alpha_deg,
				controller.sail_trim(t), t.lean, pad.body, t.heel_deg])
		if job_s >= JOB_S - 3.0:
			misses.append(absf(miss))
			r.speed_end_kt += speed_kt
	_wanted_keys.clear()
	_press_keys()
	if a_was_down:
		Input.action_release("tack")
	var tail: float = float(maxi(misses.size(), 1))
	r.speed_end_kt /= tail
	var total: float = 0.0
	for m: float in misses:
		total += m
	r.final_miss_deg = total / tail
	var t_end: Telemetry = sim.telemetry
	match case.job:
		"hold":
			r.done = r.overshoot_deg <= 10.0 and r.falls == 0
			r.unwanted = manoeuvres_started > 0
		"up45", "away45", "short":
			r.done = reached_at_s >= 0.0 and r.final_miss_deg <= 8.0
			r.unwanted = manoeuvres_started > 0
		"trim":
			r.done = r.falls == 0
			r.unwanted = manoeuvres_started > 0
		"tack", "gybe":
			var on_port: bool = t_end.twa_deg < 0.0 and absf(t_end.twa_deg) >= 30.0 and absf(t_end.twa_deg) <= 160.0
			r.done = on_port and manoeuvres_started >= 1 and sim.sailor_state == WindsurferSim.SailorState.SAILING
			r.unwanted = manoeuvres_started > 1
	return r


## The player's hands on the pad for this job and scheme, at job_s seconds into it: the left stick set on
## pad.left, and whether A is held. there: a turn job has reached its course.
func _hands(case: PadCase, pad: GamepadSteer, controller: PlayerController, t: Telemetry, job_s: float, there: bool) -> bool:
	match case.job:
		"hold":
			return false
		"up45", "away45", "short":
			_turn_hands(case, pad, t, job_s, there)
			return false
		"tack", "gybe":
			return _manoeuvre_hands(case, pad, controller, t, job_s)
	return false


## A turn to a true wind angle of 45 (up), 135 (away) or 150 with the short turn (short) on starboard tack:
## the key, or the stick pushed sideways, until near the course, then let go; the short turn with Shift or
## RB held and the stick at full lock.
func _turn_hands(case: PadCase, pad: GamepadSteer, t: Telemetry, job_s: float, there: bool) -> void:
	var up: bool = case.job == "up45"
	var short: bool = case.job == "short"
	var wanted_twa: float = 45.0 if up else (SHORT_TWA_DEG if short else 135.0)
	var turn_right: float = 1.0 if up else -1.0  # heading up on starboard tack is a right turn
	var off_deg: float = absf(t.twa_deg - wanted_twa)
	var ramp: float = clampf(job_s / STICK_RAMP_S, 0.0, 1.0)
	if there or off_deg <= LET_GO_DEG:
		return
	_wanted_keys["steer_sharp"] = short
	if case.scheme < 0:
		_wanted_keys["steer_right" if turn_right > 0.0 else "steer_left"] = true
	else:
		pad.left = Vector2(turn_right * (1.0 if short else STICK_SHARE) * ramp, 0.0)


## A tack or gybe onto port tack: A (Space) with the stick (the key) toward the turn, held into the turn for
## 2 s. Returns whether A is held.
func _manoeuvre_hands(case: PadCase, pad: GamepadSteer, controller: PlayerController, t: Telemetry, job_s: float) -> bool:
	var turn_right: float = 1.0 if case.job == "tack" else -1.0
	if job_s < 2.0:
		if case.scheme < 0:
			_wanted_keys["steer_right" if turn_right > 0.0 else "steer_left"] = true
		else:
			pad.left = Vector2(turn_right * STICK_SHARE * clampf(job_s / STICK_RAMP_S, 0.0, 1.0), 0.0)
	return job_s >= 0.1 and job_s < 0.2


## The stick's player on RT: a skilled sailor keeping the sail at the trim meter's middle (the trim drives
## the most), LT let go (the sailor's own trim). In a tack or gybe the auto-sheet trims; RT stays.
func _skilled_arms(pad: GamepadSteer, controller: PlayerController, t: Telemetry) -> void:
	var trim: float = controller.sail_trim(t)
	if not is_nan(trim):
		pad.arms = clampf(pad.arms - trim * SKILLED_ARMS_GAIN, 0.0, 1.0)
	pad.body = 0.0


## How quickly the skilled player's RT follows the trim meter: a share of the miss each tick (the whole
## miss in about a quarter of a second).
const SKILLED_ARMS_GAIN: float = 0.07


## The keys wanted this update (the keyboard column), pressed and released through the Input singleton.
var _wanted_keys: Dictionary[String, bool] = {}


func _press_keys() -> void:
	for action: String in ["steer_left", "steer_right", "steer_sharp"]:
		var want: bool = _wanted_keys.get(action, false)
		if want != _keys_down.get(action, false):
			if want:
				Input.action_press(action)
			else:
				Input.action_release(action)
			_keys_down[action] = want


## The compass heading with this true wind angle on a tack (+1 starboard).
static func _heading_for(twa_deg: float, tack: float) -> float:
	return fposmod(WIND_FROM_DEG - twa_deg * tack, 360.0)


## How far off the job's aim the board is now: the true wind angle against the turn's (signed: more
## than it is +), or the heading against the one at the start (the hold); 0 for a manoeuvre.
func _miss_deg(case: PadCase, t: Telemetry, job_heading_deg: float) -> float:
	match case.job:
		"up45":
			return t.twa_deg - 45.0
		"away45":
			return t.twa_deg - 135.0
		"short":
			return t.twa_deg - SHORT_TWA_DEG
		"hold":
			return wrapf(t.heading_deg - job_heading_deg, -180.0, 180.0)
		"tack":
			return absf(t.twa_deg) - 45.0 if t.twa_deg < 0.0 else 0.0
		"gybe":
			return absf(t.twa_deg) - 135.0 if t.twa_deg < 0.0 else 0.0
	return 0.0


func _make_sim(wind_kt: float) -> WindsurferSim:
	var waves: bool = _options.get("waves", "1") == "1"
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), waves, true)
	var wind: WindConfig = sim.wind_config
	wind.speed_kt = wind_kt
	wind.from_bearing_deg = WIND_FROM_DEG
	wind.height_gradient_enabled = true
	wind.gusts_enabled = _options.get("gusts", "1") == "1"
	wind.gust_patches = true
	wind.gust_intensity = 0.2
	wind.gust_period_s = 8.0
	wind.shifts_enabled = false
	sim.wind = WindField.new(wind)
	_apply_physics_overrides(sim)
	return sim


## --sim.<field>=, --sail.<field>=, --fin.<field>= and --sailor.<field>= set on this board's own config copies (the models copy their
## configs every tick). Until 4 December 2026 the header named them but nothing applied them: a run with them sailed the
## defaults (the tail-lift night's block 13 came out identical for A and B).
func _apply_physics_overrides(sim: WindsurferSim) -> void:
	# The same reader as the game's own (--sim.<field>= too: the time step).
	PhysicsOverrides.apply(sim, PhysicsOverrides.pick(_options))


func _format(c: PadCase, r: PadResult) -> String:
	var trim: String = " RT %.1f LT %.1f TWA %3.0f" % [c.arms, c.body, c.twa_deg] if c.job == "trim" else ""
	return "%-8s %2.0f kt %-7s %-4s falls %d%s  t %5.1f s  over %5.1f  miss %5.1f  speed %4.1f kt (min %4.1f)%s%s" % [
		c.scheme_name, c.wind_kt, c.job, "OK" if r.done else "NO", r.falls,
		(" (" + r.fall_kinds + ")") if r.fall_kinds != "" else "", r.time_s, r.overshoot_deg, r.final_miss_deg,
		r.speed_end_kt, r.speed_min_kt if r.speed_min_kt < 900.0 else 0.0,
		"  UNWANTED MANOEUVRE" if r.unwanted else "", "  NAN" if r.nan else ""] + trim


func _csv_header() -> String:
	return "label,arms,body,twa_deg,scheme,wind_kt,job,done,falls,fall_kinds,time_s,overshoot_deg,final_miss_deg,unwanted,speed_end_kt,speed_min_kt,nan"


func _csv_row(c: PadCase, r: PadResult) -> String:
	return "%s,%.2f,%.2f,%.0f,%s,%.0f,%s,%d,%d,%s,%.2f,%.2f,%.2f,%d,%.2f,%.2f,%d" % [
		_options.get("label", ""), c.arms, c.body, c.twa_deg, c.scheme_name, c.wind_kt, c.job, int(r.done), r.falls, r.fall_kinds,
		r.time_s, r.overshoot_deg, r.final_miss_deg, int(r.unwanted), r.speed_end_kt,
		r.speed_min_kt if r.speed_min_kt < 900.0 else 0.0, int(r.nan)]


func _append_row(path: String, header: String, row: String) -> void:
	var exists: bool = FileAccess.file_exists(path)
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if file == null:
		push_error("cannot write " + path)
		return
	if exists:
		file.seek_end()
	else:
		file.store_line(header)
	file.store_line(row)


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
