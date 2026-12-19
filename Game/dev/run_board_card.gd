extends SceneTree
## The board card (SPEC.md sections 3.1 to 3.4): how fast the default board is, how it gets onto
## the plane, turns and gybes, for one wind and one sea. The board is sailed as tools/push_check.sh
## sails it (the beginner controller with the auto-sheet, fed by AiHands), in a steady wind.
## Everything is measured twice, the second time with another length or another moment, and the
## largest difference is written with the block. Nothing in Game/sim/ is changed.
## Use tools/board_card.sh.
##
## Arguments after "--":
##   --wind_kt=18 --sea=flat|chop|lake --out=<block.json>     measure one block
##   --quick=1: short cases, only to see that everything runs (the numbers mean nothing)
##   --merge=<folder of blocks> --out=<board_card.json> [--physics_commit= --game_commit= --measured=]
##
## The cases:
##   polar_slow  150 s holding the angle, below 5 m/s first 70..100 deg; mean from 40 s (second: 180 s, from 60)
##   polar_fast  the same, planing first, for 100 deg and deeper; below 100 the slow value. "Planing
##               first": the board takes its course from fast_from_ms = 0.9 x polar_slow(100), at least
##               5 and at most 9 m/s, and goes back to a reach only below 3.5 m/s (SPEC.md 3.4)
##   onset       from rest at 96..104 deg: the speed when it planes and stays planing 2 s (median of 5)
##   off_plane   planing at 110 deg, hold back to 3.0 m/s: the speed when planing ends (median of 5)
##   accel       held at 3.0 m/s at 100 deg, released: time to planing and to 90 % of the fast polar
##   hold_down   at full speed at 100 deg, hold back: seconds to 4.0 m/s
##   replane     hold back until planing has ended (1 s off), release: seconds until planing again
##   turn        at speed v, full stick for 1.5 s: the mean turn rate from 0.5 to 1.5 s
##   gybe        8 gybes asked at 115 deg, at moments 0.7 s apart
##   fall_down   every fall of every case in the block: the seconds in the water (median)
## Planing "starts" or "ends" only when it has stayed so for 1 s (the onset: 2 s); the time and the
## speed are those of the moment it changed.
## The lake: the lake's wind direction (its Maloja at 14:30) and its own waves, each train at its
## median height over the lake's water, the same everywhere: the cases sail 1 to 3 km in a straight
## line and the lake's own field is calm off the water (from the middle the shore is 400 to 700 m).

const DT: float = 1.0 / 60.0
const WIND_FROM_DEG: float = 270.0
const TWA_DEG: Array[float] = [40.0, 45.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0, 105.0, 110.0, 115.0,
	120.0, 125.0, 130.0, 135.0, 140.0, 150.0, 165.0]
const TURN_SPEEDS_MS: Array[float] = [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0]
const HOLD_MS: float = 3.0
const HOLD_DOWN_TO_MS: float = 4.0
const FAST_FROM_MS: float = 9.0
const SLOW_FROM_MS: float = 5.0
## Only below this does a board that took its course go back to a reach to get going again.
const REACH_AGAIN_MS: float = 3.5
## Planing has started or ended when it has stayed so this long (it can flicker tick by tick).
const PLANING_HELD_S: float = 1.0
const GYBE_ENTRY_TWA_DEG: float = 115.0
## Gybe-only runs (--gybe_only=1) change these: the entry angle and the number of gybes.
var _gybe_entry_deg: float = GYBE_ENTRY_TWA_DEG
var _gybe_count: int = 8
## Nine repeats, 2.3 s apart: the moments are spread over several wave cycles, so each repeat meets other
## waves (session 4's first card had them 0.7 s apart, all inside one wave cycle, and all starting at 0 s).
const REPEATS: int = 9
const MOMENT_S: float = 2.3
## The second pass moves every repeat by half a step.
const SECOND_SHIFT_S: float = 1.15
## A turn rate is the median of five moments per speed, 1.3 s apart.
const TURN_REPEATS: int = 5
const TURN_MOMENT_S: float = 1.3
const LIMIT_S: float = 90.0
const REST_SECONDS: float = 30.0
const REST_CURVE_S: Array[float] = [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 16.0, 20.0, 25.0, 30.0]
const AGREE_SHARE: float = 0.02

var _options: Dictionary[String, String] = {}
var _wind_kt: float = 18.0
var _sea: String = "flat"
## The seconds in the water of every fall in the pass (every board writes into this list).
var _fall_times_s: Array[float] = []
## The second pass shifts the repeats' moments (SECOND_SHIFT_S); 0 in the first.
var _shift_s: float = 0.0
## The speed from which a "planing first" board takes its course: 9 m/s, or less where the
## board cannot do that (90 % of its reaching speed), never less than the slow polar's 5 m/s.
var _fast_from_ms: float = FAST_FROM_MS
var _wind_from_deg: float = WIND_FROM_DEG
## The lake block's waves: each train's median amplitude over the lake's water (worked out once).
var _lake_amplitudes: PackedFloat32Array = PackedFloat32Array()
## The even lake's grid: two nodes this far either side of the origin.
const EVEN_HALF_M: float = 1.0e6


## One board on the water and the hands that sail it.
class Sailed:
	var sim: WindsurferSim
	var controller: PlayerController
	var hands: AiHands
	var controls: SimControls
	## +1 starboard tack, -1 port.
	var side: float = 1.0
	var pointing: bool = false
	var point_from_ms: float = 5.0
	var time_s: float = 0.0
	var fallen_at_s: float = -1.0
	var falls: int = 0
	## The pass's list of the seconds in the water (shared by every board of the pass).
	var fall_log: Array[float] = []

	## One tick holding this wind angle (off the wind, on the present side).
	func step(wanted_twa_deg: float) -> Telemetry:
		var t: Telemetry = sim.telemetry
		if t.speed_ms > point_from_ms:
			pointing = true
		elif t.speed_ms < REACH_AGAIN_MS:
			pointing = false
		var wanted: float = wanted_twa_deg if pointing else clampf(wanted_twa_deg, 70.0, 100.0)
		hands.steer = LearnedSkipper.steer_toward_twa(t.twa_deg, side, wanted)
		return tick()

	## One tick with whatever the hands hold now.
	func tick() -> Telemetry:
		var before: WindsurferSim.SailorState = sim.sailor_state
		if before == WindsurferSim.SailorState.SAILING:
			controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		time_s += DT
		var after: WindsurferSim.SailorState = sim.sailor_state
		if before == WindsurferSim.SailorState.SAILING and after != before:
			falls += 1
			fallen_at_s = time_s
		if after == WindsurferSim.SailorState.SAILING and before != after:
			controller.reset_controls(controls)
			if fallen_at_s >= 0.0:
				fall_log.append(time_s - fallen_at_s)
				fallen_at_s = -1.0
		return sim.telemetry

	func hold(wanted_twa_deg: float, seconds: float) -> void:
		for i: int in int(round(seconds / DT)):
			step(wanted_twa_deg)


func _initialize() -> void:
	_options = _read_user_args()
	if _options.has("merge"):
		_merge()
	else:
		_wind_kt = _options.get("wind_kt", "18").to_float()
		_sea = _options.get("sea", "flat")
		if _sea == "lake":
			var lake: EnvironmentConfig = load(TrainingDrops.LAKE_ENVIRONMENT_PATH)
			_wind_from_deg = lake.map_wind().lake_from_deg(14.5 * 3600.0)
		if _options.get("rest_only", "0") == "1":
			_measure_rest_only()
		elif _options.get("gybe_only", "0") == "1":
			_measure_gybe_only()
		else:
			_measure_block()
	quit()


## Only the gybe block, at another entry angle (session 7's parity test found the card's gybes, entered at 115 deg,
## do not match the gybes a slalom start sails at 125 to 145 deg). The polar speed at the entry angle and the speed from
## which the board takes its course come from the card already measured (--polar_entry_ms=, --fast_from_ms=).
##   --gybe_only=1 --entry=135 --gybes=16 --polar_entry_ms=12.3 --fast_from_ms=9 --wind_kt=22 --out=<file.json>
func _measure_gybe_only() -> void:
	_gybe_entry_deg = _options.get("entry", "115").to_float()
	_gybe_count = _options.get("gybes", "8").to_int()
	_fast_from_ms = _options.get("fast_from_ms", str(FAST_FROM_MS)).to_float()
	_fall_times_s = []
	var gybe: Dictionary = _gybes(_options["polar_entry_ms"].to_float(), 70.0)
	var file: FileAccess = FileAccess.open(_options["out"], FileAccess.WRITE)
	file.store_string(JSON.stringify({"wind_kt": _wind_kt, "sea": _sea, "gybe": gybe}, "\t"))
	file.close()
	print("gybe block %s %s entry %s: %d gybes, fall share %.2f, kept %.2f" % [_wind_kt, _sea, _gybe_entry_deg,
		int(gybe["count"]), float(gybe["fall_share"]), float(gybe["kept_share"])])


## Only the start from rest (session 9: the card's timings are from a board held at 3 m/s and let go, but a board that
## starts from rest in a slalom start gets going faster at 18 and 24 kt, so the fork's time constants need both).
## The board lies at 100 deg off the wind with full power (nothing held), five times at different moments of the sea.
## It writes the seconds to 3 and to 5 m/s, to the plane (held PLANING_HELD_S) and to 0.9 of the polar at 100 deg
## (--polar_100_ms=), and the speed every 2 s up to 20 s (median of the repeats).
##   --rest_only=1 --polar_100_ms=13.9 --wind_kt=18 --sea=flat --out=<file.json>
func _measure_rest_only() -> void:
	var polar_100: float = _options["polar_100_ms"].to_float()
	var to_3: Array[float] = []
	var to_5: Array[float] = []
	var to_plane: Array[float] = []
	var to_90: Array[float] = []
	var at_s: Array = []
	for i: int in REST_CURVE_S.size():
		at_s.append([] as Array[float])
	# On a flat sea every start is the same, so one is enough; on waves the board lies (held to 0.3 m/s) for some seconds
	# first so the starts fall at different moments of the sea.
	for k: int in (1 if _sea == "flat" else 5):
		var board: Sailed = _new_board(100.0)
		var wait_s: float = k * MOMENT_S
		if wait_s > 0.0:
			board.hands.hold_speed_ms = 0.3
			board.hold(100.0, wait_s)
			board.hands.hold_speed_ms = 0.0
		var start_s: float = board.time_s
		var found_3: float = -1.0
		var found_5: float = -1.0
		var found_plane: float = -1.0
		var found_90: float = -1.0
		var planing_since: float = -1.0
		var next_curve: int = 0
		# --driver=1: the board is steered the way the learned skipper's intent driver does it (what a start brain gets),
		# one decision every 0.5 s, "full power" first and then "hold".
		var driver: LearnedSkipper.Driver = null
		if _options.get("driver", "0") == "1":
			driver = LearnedSkipper.Driver.new(board.hands, LearnedSkipper.ActionMode.INTENT)
		var ticks: int = 0
		while board.time_s - start_s < REST_SECONDS:
			var t: Telemetry
			if driver == null:
				t = board.step(100.0)
			else:
				if ticks % 30 == 0:
					driver.decide_intent(TacticsObservation.Intent.FULL_POWER if ticks == 0 else TacticsObservation.Intent.HOLD, board.sim.telemetry, false)
				driver.steer(board.sim.telemetry, false, DT)
				t = board.tick()
				ticks += 1
			var elapsed: float = board.time_s - start_s
			if found_3 < 0.0 and t.speed_ms >= 3.0:
				found_3 = elapsed
			if found_5 < 0.0 and t.speed_ms >= 5.0:
				found_5 = elapsed
			if found_90 < 0.0 and t.speed_ms >= 0.9 * polar_100:
				found_90 = elapsed
			if not t.is_planing:
				planing_since = -1.0
			elif planing_since < 0.0:
				planing_since = board.time_s
			if found_plane < 0.0 and planing_since >= 0.0 and board.time_s - planing_since >= PLANING_HELD_S:
				found_plane = planing_since - start_s
			if next_curve < REST_CURVE_S.size() and elapsed >= REST_CURVE_S[next_curve]:
				(at_s[next_curve] as Array[float]).append(t.speed_ms)
				next_curve += 1
		_keep(to_3, found_3)
		_keep(to_5, found_5)
		_keep(to_plane, found_plane)
		_keep(to_90, found_90)
	var curve: Array[float] = []
	for values: Array[float] in at_s:
		curve.append(_median(values))
	var rest: Dictionary = {"t_3_s": _median(to_3), "t_5_s": _median(to_5), "t_onset_s": _median(to_plane),
		"t90_s": _median(to_90), "curve_s": REST_CURVE_S, "curve_ms": curve}
	var file: FileAccess = FileAccess.open(_options["out"], FileAccess.WRITE)
	file.store_string(JSON.stringify({"wind_kt": _wind_kt, "sea": _sea, "rest": rest}, "\t"))
	file.close()
	print("rest block %s %s: to 3 m/s %s s, to 5 m/s %s s, plane %s s, 90 %% %s s, speed at 8 s %.2f" % [_wind_kt, _sea,
		rest["t_3_s"], rest["t_5_s"], rest["t_onset_s"], rest["t90_s"], curve[3]])


func _measure_block() -> void:
	var first: Dictionary = _measure(false)
	print("first pass done")
	var second: Dictionary = _measure(true)
	var worst: Dictionary = {"share": 0.0, "field": "", "by_family": {}, "missing": []}
	for field: String in ["polar_fast_ms", "polar_slow_ms", "planing_onset_ms", "off_plane_speed_ms",
			"t_onset_s", "t90_from_slow_s", "t_hold_down_s", "replane_s", "turn_up_dps", "turn_down_dps"]:
		_compare(field, first[field], second[field], worst)
	for field: String in ["duration_s", "swept_deg", "radius_m", "kept_share"]:
		_compare("gybe." + field, first["gybe"][field], second["gybe"][field], worst)
	first["repeat"] = {"max_difference_share": worst["share"], "field": worst["field"],
		"passed": worst["share"] <= AGREE_SHARE, "by_family": worst["by_family"],
		"missing_in_one_pass": worst["missing"], "second": second}
	var file: FileAccess = FileAccess.open(_options["out"], FileAccess.WRITE)
	file.store_string(JSON.stringify(first, "\t"))
	file.close()
	print("block %s %s: largest difference %.1f %% (%s)" % [_wind_kt, _sea, 100.0 * worst["share"], worst["field"]])


## The difference between the two passes of every number, as a share of the first (never dividing by
## less than 1, in the number's own unit). Kept per field in worst["by_field"]. A value missing in one
## pass only ("the case did not happen") is listed apart in worst["missing"] and is not counted as a
## difference: the single field that differs most is in worst["field"].
func _compare(field: String, a: Variant, b: Variant, worst: Dictionary) -> void:
	if a is Array:
		for i: int in (a as Array).size():
			_compare("%s[%d]" % [field, i], a[i], b[i], worst)
		return
	if a == null and b == null:
		return
	if a == null or b == null:
		(worst["missing"] as Array).append(field)
		return
	var share: float = absf(float(a) - float(b)) / maxf(absf(float(a)), 1.0)
	var family: String = field.split("[")[0]
	var by_family: Dictionary = worst["by_family"]
	by_family[family] = maxf(float(by_family.get(family, 0.0)), share)
	if share > worst["share"]:
		worst["share"] = share
		worst["field"] = field


func _measure(second: bool) -> Dictionary:
	_fall_times_s = []
	var block: Dictionary = {"wind_kt": _wind_kt, "sea": _sea}
	_shift_s = SECOND_SHIFT_S if second else 0.0
	var seconds: float = 300.0 if second else 240.0
	var from_s: float = 150.0 if second else 120.0
	if _quick():
		seconds = 12.0
		from_s = 8.0
	var slow: Array = []
	var fast: Array = []
	var share_slow: Array = []
	var share_fast: Array = []
	for twa: float in TWA_DEG:
		var s: Vector2 = _polar(twa, SLOW_FROM_MS, seconds, from_s)
		slow.append(s.x)
		share_slow.append(s.y)
	_fast_from_ms = clampf(0.9 * slow[TWA_DEG.find(100.0)], SLOW_FROM_MS, FAST_FROM_MS)
	for i: int in TWA_DEG.size():
		var f: Vector2 = Vector2(slow[i], share_slow[i])
		if TWA_DEG[i] >= 100.0:
			f = _polar(TWA_DEG[i], _fast_from_ms, seconds, from_s)
		fast.append(f.x)
		share_fast.append(f.y)
	block["polar_slow_ms"] = slow
	block["polar_fast_ms"] = fast
	block["planing_share_slow"] = share_slow
	block["planing_share_fast"] = share_fast
	block["fast_from_ms"] = _fast_from_ms
	block["best_reach_twa_deg"] = _best_reach(fast)

	var settle_s: float = 70.0 if second else 60.0
	if _quick():
		settle_s = 15.0
	var polar_100: float = fast[TWA_DEG.find(100.0)]
	var polar_entry: float = fast[TWA_DEG.find(GYBE_ENTRY_TWA_DEG)]
	var onset: Array[float] = []
	var onset_runs: int = 0
	for heading: float in [96.0, 98.0, 100.0, 102.0, 104.0]:
		_keep(onset, _onset(heading + (0.5 if second else 0.0), onset_runs * 2.0 * MOMENT_S + _shift_s))
		onset_runs += 1
	block["planing_onset_ms"] = _median(onset)

	var off_plane: Array[float] = []
	var from_speed: Array[float] = []
	var t_onset: Array[float] = []
	var t90: Array[float] = []
	var hold_down: Array[float] = []
	var replane: Array[float] = []
	for k: int in (1 if _quick() else REPEATS):
		var moment: float = k * MOMENT_S + _shift_s

		var board: Sailed = _planing_board(110.0, settle_s + moment)
		if board.sim.telemetry.is_planing:
			board.hands.hold_speed_ms = HOLD_MS
			_keep(off_plane, _until_planing(board, 110.0, false).y)

		board = _new_board()
		board.hands.hold_speed_ms = HOLD_MS
		board.hold(100.0, (50.0 if second else 40.0) + moment)
		from_speed.append(board.sim.telemetry.speed_ms)
		board.hands.hold_speed_ms = 0.0
		var start_s: float = board.time_s
		var onset_at: float = -1.0
		var t90_at: float = -1.0
		var planing_since: float = -1.0
		while board.time_s - start_s < LIMIT_S and (onset_at < 0.0 or t90_at < 0.0):
			var t: Telemetry = board.step(100.0)
			if not t.is_planing:
				planing_since = -1.0
			elif planing_since < 0.0:
				planing_since = board.time_s
			if onset_at < 0.0 and t.is_planing and board.time_s - planing_since >= PLANING_HELD_S:
				onset_at = planing_since - start_s
			if t90_at < 0.0 and t.speed_ms >= 0.9 * polar_100:
				t90_at = board.time_s - start_s
		_keep(t_onset, onset_at)
		_keep(t90, t90_at)

		board = _planing_board(100.0, settle_s + moment)
		board.hands.hold_speed_ms = HOLD_MS
		start_s = board.time_s
		while board.time_s - start_s < LIMIT_S:
			if board.step(100.0).speed_ms <= HOLD_DOWN_TO_MS:
				hold_down.append(board.time_s - start_s)
				break

		board = _planing_board(100.0, settle_s + moment)
		if board.sim.telemetry.is_planing:
			board.hands.hold_speed_ms = HOLD_MS
			if _until_planing(board, 100.0, false).x >= 0.0:
				board.hands.hold_speed_ms = 0.0
				_keep(replane, _until_planing(board, 100.0, true).x)
	block["off_plane_speed_ms"] = _median(off_plane)
	block["accel_twa_deg"] = 100.0
	block["accel_from_ms"] = _median(from_speed)
	block["t_onset_s"] = _median(t_onset)
	block["t90_from_slow_s"] = _median(t90)
	block["t_hold_down_s"] = _median(hold_down)
	block["replane_s"] = _median(replane)
	block["turn_up_dps"] = _turn_rates(1.0, 120.0, settle_s)
	block["turn_down_dps"] = _turn_rates(-1.0, 70.0, settle_s)
	block["gybe"] = _gybes(polar_entry, settle_s)
	block["fall_down_s"] = _median(_fall_times_s)
	return block


func _quick() -> bool:
	return _options.get("quick", "0") == "1"


func _new_board(heading_twa_deg: float = 100.0) -> Sailed:
	var board: Sailed = Sailed.new()
	board.sim = _make_sim()
	board.controller = PlayerController.new()
	board.hands = AiHands.new()
	board.controller.hands = board.hands
	board.controller.set_sail(board.sim.sail, board.sim.sailor_config, board.sim.air_density_kg_m3)
	board.controls = SimControls.new()
	board.controller.reset_controls(board.controls)
	board.fall_log = _fall_times_s
	board.sim.reset(Vector3.ZERO, deg_to_rad(fposmod(_wind_from_deg - clampf(heading_twa_deg, 70.0, 104.5), 360.0)))
	return board


## A board that got onto the plane first (from 9 m/s it takes its course) and settled.
func _planing_board(twa_deg: float, seconds: float) -> Sailed:
	var board: Sailed = _new_board()
	board.point_from_ms = _fast_from_ms
	board.hold(twa_deg, seconds)
	return board


func _make_sim() -> WindsurferSim:
	var environment: EnvironmentConfig = EnvironmentConfig.new()
	if _sea == "lake":
		environment = load(TrainingDrops.LAKE_ENVIRONMENT_PATH)
	var sim: WindsurferSim = WindsurferSim.create_for(environment, _sea == "chop", true)
	var wind: WindConfig = sim.wind_config
	wind.speed_kt = _wind_kt
	wind.from_bearing_deg = _wind_from_deg
	wind.height_gradient_enabled = true
	wind.gusts_enabled = false
	wind.gust_patches = false
	wind.shifts_enabled = false
	sim.wind = WindField.new(wind)
	if _sea == "lake":
		sim.wave_set_config = TrainingDrops.lake_sea()
		sim.set_waves(true)
		_even_lake_waves(sim)
	return sim


## The lake's waves the same everywhere: each train at its median amplitude over the lake's water
## nodes, on a grid of two nodes far apart (the lake's directions, lengths and phases stay). Written
## into the board's two views of the water only; nothing in Game/sim/ changes.
func _even_lake_waves(sim: WindsurferSim) -> void:
	var view: LakeWaveField = sim.water as LakeWaveField
	assert(view != null, "the lake's waves are not there (Git LFS?)")
	var lake: LakeWaves = view.lake
	var bands: int = lake.band_count
	if _lake_amplitudes.is_empty():
		_lake_amplitudes.resize(bands)
		for band: int in bands:
			var heights: Array[float] = []
			for i: int in lake.map.depth_m.size():
				if lake.map.depth_m[i] > 0.0:
					heights.append(lake.amplitudes[i * bands + band])
			_lake_amplitudes[band] = float(_median(heights))
		print("lake waves from %.0f deg, amplitude by train (m): %s" % [_wind_from_deg, _lake_amplitudes])
	var grid: PackedFloat32Array = PackedFloat32Array()
	for node: int in 4:
		grid.append_array(_lake_amplitudes)
	for field: LakeWaveField in [view, sim.hull_water as LakeWaveField]:
		field._columns = 2
		field._rows = 2
		field._x0_m = -EVEN_HALF_M
		field._z0_m = -EVEN_HALF_M
		field._per_cell = 0.5 / EVEN_HALF_M
		field._grid = grid


## (mean speed while sailing, share of that time planing) from from_s to the end.
func _polar(twa_deg: float, point_from_ms: float, seconds: float, from_s: float) -> Vector2:
	var board: Sailed = _new_board(twa_deg)
	board.point_from_ms = point_from_ms
	var sum: float = 0.0
	var samples: int = 0
	var planing: int = 0
	for i: int in int(round(seconds / DT)):
		var t: Telemetry = board.step(twa_deg)
		if i * DT >= from_s and board.sim.sailor_state == WindsurferSim.SailorState.SAILING:
			sum += t.speed_ms
			samples += 1
			planing += 1 if t.is_planing else 0
	if samples == 0:
		return Vector2.ZERO
	return Vector2(sum / samples, float(planing) / samples)


func _best_reach(polar: Array) -> float:
	var best_deg: float = 90.0
	var best: float = -INF
	for a: int in range(90, 166):
		var down: float = _at(polar, float(a)) * -cos(deg_to_rad(float(a)))
		if down > best:
			best = down
			best_deg = float(a)
	return best_deg


## The polar at an angle between the grid's (straight lines between them).
func _at(polar: Array, twa_deg: float) -> float:
	for i: int in range(1, TWA_DEG.size()):
		if twa_deg <= TWA_DEG[i]:
			return lerpf(polar[i - 1], polar[i], inverse_lerp(TWA_DEG[i - 1], TWA_DEG[i], twa_deg))
	return polar[polar.size() - 1]


## The speed at which the board has been planing for 2 s, sailing off from rest. It first waits
## wait_s at slow speed, so each run meets other waves (the water's clock runs on).
func _onset(heading_twa_deg: float, wait_s: float) -> float:
	var board: Sailed = _new_board(heading_twa_deg)
	if wait_s > 0.0:
		board.hands.hold_speed_ms = 1.0
		board.hold(heading_twa_deg, wait_s)
		board.hands.hold_speed_ms = 0.0
	var start_s: float = board.time_s
	var since_s: float = -1.0
	var speed_ms: float = -1.0
	while board.time_s - start_s < LIMIT_S:
		var t: Telemetry = board.step(heading_twa_deg)
		if not t.is_planing:
			since_s = -1.0
			continue
		if since_s < 0.0:
			since_s = board.time_s
			speed_ms = t.speed_ms
		if board.time_s - since_s >= 2.0:
			return speed_ms
	return -1.0


## Sails on until planing has been on (or off) for PLANING_HELD_S. Returns (the seconds to the
## moment it changed, the speed then), or (-1, -1) when it did not within the limit.
func _until_planing(board: Sailed, twa_deg: float, wanted: bool) -> Vector2:
	var start_s: float = board.time_s
	var since_s: float = -1.0
	var speed_ms: float = -1.0
	while board.time_s - start_s < LIMIT_S:
		var t: Telemetry = board.step(twa_deg)
		if t.is_planing != wanted:
			since_s = -1.0
			continue
		if since_s < 0.0:
			since_s = board.time_s
			speed_ms = t.speed_ms
		if board.time_s - since_s >= PLANING_HELD_S:
			return Vector2(since_s - start_s, speed_ms)
	return Vector2(-1.0, -1.0)


## direction +1 heads up, -1 bears away (starboard tack). A speed the wind cannot give copies the
## nearest measured one.
func _turn_rates(direction: float, twa_deg: float, settle_s: float) -> Array:
	var rates: Array = []
	for speed_ms: float in TURN_SPEEDS_MS:
		var samples: Array[float] = []
		for k: int in (1 if _quick() else TURN_REPEATS):
			var rate: float = _turn_rate_once(direction, twa_deg, speed_ms, settle_s + k * TURN_MOMENT_S + _shift_s)
			if rate >= 0.0:
				samples.append(rate)
		rates.append(_median(samples))
	var last: Variant = null
	for i: int in rates.size():
		if rates[i] == null:
			rates[i] = last
		last = rates[i]
	for i: int in range(rates.size() - 1, -1, -1):
		if rates[i] == null:
			rates[i] = last
		last = rates[i]
	return rates


## Degrees of wind angle turned in 1 s at about this speed, or -1 when the board cannot hold it.
func _turn_rate_once(direction: float, twa_deg: float, speed_ms: float, settle_s: float) -> float:
	var board: Sailed = _new_board()
	board.point_from_ms = minf(speed_ms - 0.5, _fast_from_ms)
	board.hands.hold_speed_ms = speed_ms
	board.hold(twa_deg, settle_s)
	if board.sim.telemetry.speed_ms < speed_ms - 1.5 or board.sim.sailor_state != WindsurferSim.SailorState.SAILING:
		return -1.0
	board.hands.hold_speed_ms = 0.0 if speed_ms >= 10.0 else speed_ms
	board.hands.steer = direction
	var twa_at_half: float = 0.0
	for i: int in int(round(1.5 / DT)):
		board.tick()
		if i == int(round(0.5 / DT)):
			twa_at_half = board.sim.telemetry.twa_deg
	return absf(wrapf(board.sim.telemetry.twa_deg - twa_at_half, -180.0, 180.0))


func _gybes(polar_entry_ms: float, settle_s: float) -> Dictionary:
	var values: Dictionary = {}
	for key: String in ["duration_s", "swept_deg", "radius_m", "kept_share", "slowest_ms", "cost_s",
			"kept_share_planing", "kept_share_off_plane"]:
		var empty: Array[float] = []
		values[key] = empty
	var done: int = 0
	var off_plane: int = 0
	var fell: int = 0
	var not_planing_at_entry: int = 0
	for k: int in (2 if _quick() else _gybe_count):
		var board: Sailed = _planing_board(_gybe_entry_deg, settle_s + k * MOMENT_S + _shift_s)
		if not board.sim.telemetry.is_planing:
			not_planing_at_entry += 1
		var entry_ms: float = board.sim.telemetry.speed_ms
		var falls_before: int = board.falls
		var start_s: float = board.time_s
		var heading_deg: float = board.sim.telemetry.heading_deg
		var swept_deg: float = 0.0
		var path_m: float = 0.0
		var slowest_ms: float = entry_ms
		var began: bool = false
		var ended: bool = false
		board.hands.tack = true
		while board.time_s - start_s < 30.0:
			board.hands.steer = 0.0
			var t: Telemetry = board.tick()
			swept_deg += absf(wrapf(t.heading_deg - heading_deg, -180.0, 180.0))
			heading_deg = t.heading_deg
			path_m += t.speed_ms * DT
			slowest_ms = minf(slowest_ms, t.speed_ms)
			var turning: bool = board.controller.manoeuvre != PlayerController.Manoeuvre.NONE
			began = began or turning
			if began and not turning:
				ended = true
				break
		if not began:
			continue
		done += 1
		var exit_ms: float = board.sim.telemetry.speed_ms
		var kept: float = exit_ms / maxf(entry_ms, 0.1)
		var planing_out: bool = board.sim.telemetry.is_planing
		values["duration_s"].append(board.time_s - start_s)
		values["swept_deg"].append(swept_deg)
		values["radius_m"].append(path_m / maxf(deg_to_rad(swept_deg), 0.1))
		values["kept_share"].append(kept)
		values["slowest_ms"].append(slowest_ms)
		off_plane += 0 if planing_out and ended else 1
		values["kept_share_planing" if planing_out else "kept_share_off_plane"].append(kept)
		# Back up to speed on the new side (the cost stops there); a fall counts until 5 s after
		# the turn. A board not back within the limit is counted at the limit.
		board.side = -1.0
		var turn_end_s: float = board.time_s
		var falls_by_5s: int = board.falls
		var back_s: float = -1.0
		while board.time_s - start_s < LIMIT_S:
			var t: Telemetry = board.step(_gybe_entry_deg)
			if back_s < 0.0:
				path_m += t.speed_ms * DT
				if t.speed_ms >= 0.9 * polar_entry_ms:
					back_s = board.time_s - start_s
			if board.time_s - turn_end_s <= 5.0:
				falls_by_5s = board.falls
			elif back_s >= 0.0:
				break
		fell += 1 if falls_by_5s > falls_before else 0
		var cost_until_s: float = back_s if back_s >= 0.0 else board.time_s - start_s
		values["cost_s"].append(cost_until_s - path_m / maxf(polar_entry_ms, 1.0))
	var gybe: Dictionary = {"entry_twa_deg": _gybe_entry_deg, "count": done, "not_planing_at_entry": not_planing_at_entry,
		"off_plane_share": float(off_plane) / maxi(done, 1), "fall_share": float(fell) / maxi(done, 1)}
	for key: String in values:
		gybe[key] = _median(values[key])
	return gybe


## A negative value means "did not happen within the limit" and is left out.
func _keep(list: Array[float], value: float) -> void:
	if value >= 0.0:
		list.append(value)


## The median, or null when nothing was measured.
func _median(list: Array[float]) -> Variant:
	if list.is_empty():
		return null
	var sorted: Array[float] = list.duplicate()
	sorted.sort()
	var middle: int = sorted.size() / 2
	if sorted.size() % 2 == 1:
		return sorted[middle]
	return 0.5 * (sorted[middle - 1] + sorted[middle])


## All blocks of a folder into one card.
func _merge() -> void:
	var folder: String = _options["merge"]
	var blocks: Array = []
	var worst: float = 0.0
	var passed: bool = true
	var by_family: Dictionary = {}
	var missing_total: int = 0
	for name: String in DirAccess.get_files_at(folder):
		if not name.ends_with(".json"):
			continue
		var block: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(name)))
		worst = maxf(worst, block["repeat"]["max_difference_share"])
		passed = passed and block["repeat"]["passed"]
		for family: String in block["repeat"]["by_family"]:
			by_family[family] = maxf(float(by_family.get(family, 0.0)), float(block["repeat"]["by_family"][family]))
		missing_total += (block["repeat"]["missing_in_one_pass"] as Array).size()
		block.erase("repeat")
		blocks.append(block)
	var seas: Array[String] = ["flat", "chop", "lake"]
	blocks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if seas.find(a["sea"]) != seas.find(b["sea"]):
			return seas.find(a["sea"]) < seas.find(b["sea"])
		return a["wind_kt"] < b["wind_kt"])
	var card: Dictionary = {
		"format": "windsurfing-board-card-1",
		"spec": "slalom-spec-1",
		"physics_commit": _options.get("physics_commit", ""),
		"game_commit": _options.get("game_commit", ""),
		"measured": _options.get("measured", ""),
		"command": "tools/board_card.sh",
		"gear": {"board": "default", "sail": "default", "fin": "default", "sailor": "default"},
		"repeat": {"max_difference_share": worst, "passed": passed, "by_family": by_family,
			"missing_in_one_pass": missing_total},
		"twa_deg": TWA_DEG,
		"turn_speeds_ms": TURN_SPEEDS_MS,
		"blocks": blocks,
	}
	var file: FileAccess = FileAccess.open(_options["out"], FileAccess.WRITE)
	file.store_string(JSON.stringify(card, "\t"))
	file.close()
	print("%d blocks merged; largest difference between the two passes %.1f %%" % [blocks.size(), 100.0 * worst])


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
