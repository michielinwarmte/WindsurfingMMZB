extends SceneTree
## Times the sea's queries (WaveField) and a whole board's physics tick on the waves, so the
## cost of the sea is on record before and after a change to it (AI_FLEET_PLAN.md, D2: "The
## sea query, measured"). Use tools/sea_bench.sh.
##
## 1. The queries on 20 000 random points of the default sea, microseconds each:
##    - height_at alone;
##    - the height, the normal and the velocity as the hull asked them until F1 (three
##      queries, each with its own fixed-point solve for the rest point);
##    - one solve, then the three answers at that rest point (the _rest functions);
##    - one displacement_at, which is one sum over the waves.
##    It also checks that the two ways give the same height.
## 2. A board's physics per tick: WindsurferSim with the default waves on a beam reach with
##    the autopilot (as tools/simulate.sh beam_reach sets it up), 600 ticks of 1/60 s after
##    600 ticks to get it sailing; the same on flat water, so the sea's share shows.
## 3. The same with eight boards stepped side by side on threads, as a race steps them: the
##    time of a tick for all of them. GDScript on threads waits wherever the engine takes a
##    lock (an object looked up in its global table), so a change that is cheaper on one
##    board can still be dearer on eight. This is the editor engine; the game's release
##    engine scales better, but the same way.
##
## 4. With --lake=<n>: the same on Lake Silvaplana's own waves (LakeWaveField, PHYSICS_SPEC.md 9.17)
##    with the physics on its n longest trains (2 in the game; 4 for all of them), the points round
##    the start spot, the board on its beam reach there in the map's wind at 14:30; "flat" is then
##    the lake with flat water. --lake=old: the lake with the waves it had before (the default set,
##    Lake waves off), the "before" of the lake's own waves.
##
## 5. With --spot=<spot.tres>: the same on a sea spot's own sea (its environment, its water level, its
##    start and heading; Fuerteventura, Sotavento: res://maps/sotavento/spot.tres), the physics on all its
##    trains; --crest_parts=1|3 sets its wind trains' short-crested parts (PHYSICS_SPEC.md 9.23).
##
## Arguments after "--": [--points=20000] [--ticks=600] [--boards=8] [--lake=2|4|old] [--spot=<spot.tres> [--crest_parts=1|3]]

const DT: float = 1.0 / 60.0

var _sims: Array[WindsurferSim] = []
var _scenarios: Array[SimScenario] = []
## --lake: how many trains the physics floats on (0: the open sea, no lake; -1: the lake with its
## old waves, the default set).
var _lake_trains: int = 0
var _lake_environment: EnvironmentConfig = null
const LAKE_ENVIRONMENT_PATH: String = "res://maps/silvaplana/environment_silvaplana.tres"
## The lake scene's start spot (game x, z) and heading (SilvaplanaSailing).
const LAKE_START: Vector2 = Vector2(380.0, -910.0)
const LAKE_HEADING_DEG: float = 132.0
## Where the board starts on the lake or the spot (game x, z) and its heading (--spot: the spot's).
var _start: Vector2 = LAKE_START
var _heading_deg: float = LAKE_HEADING_DEG


func _initialize() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	_lake_trains = -1 if options.get("lake", "0") == "old" else options.get("lake", "0").to_int()
	if options.has("spot"):
		_set_up_spot(options)
	elif _lake_trains != 0:
		_lake_environment = (load(LAKE_ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
		_lake_environment.lake_waves = _lake_environment.lake_waves.duplicate()
		_lake_environment.lake_waves.physics_trains = maxi(_lake_trains, 0)
		if _lake_trains > 0:
			print("Lake Silvaplana's own waves, the physics on its %d longest trains" % _lake_trains)
		else:
			print("Lake Silvaplana with its old waves (the default set)")
	var n: int = options.get("points", "20000").to_int()
	var ticks: int = options.get("ticks", "600").to_int()
	_time_the_queries(n)
	var waves_ms: float = _time_a_board(true, ticks)
	var flat_ms: float = _time_a_board(false, ticks)
	print("a board's physics per tick (%d ticks of 1/60 s on a beam reach, after %d to get going): %.3f ms with the waves, %.3f ms on flat water, the sea %.3f ms" % [
		ticks, ticks, waves_ms, flat_ms, waves_ms - flat_ms])
	var boards: int = options.get("boards", "8").to_int()
	print("%d boards with the waves side by side on threads: %.3f ms per tick for all of them" % [boards, _time_boards_side_by_side(boards, ticks)])
	quit(0)


## --spot: the spot's sea (its environment at its water level, the physics on all its trains), its start
## and heading; --crest_parts sets the wind trains' short-crested parts.
func _set_up_spot(options: Dictionary[String, String]) -> void:
	var spot: Spot = load(options["spot"])
	_lake_environment = (load(spot.environment_path) as EnvironmentConfig).duplicate()
	_lake_environment.water_level_m = spot.water_level_m
	_lake_environment.lake_waves = _lake_environment.lake_waves.duplicate()
	if options.has("crest_parts"):
		_lake_environment.lake_waves.crest_parts = options["crest_parts"].to_int()
	_lake_trains = 4
	var at: Vector3 = spot.start_position()
	_start = Vector2(at.x, at.z)
	_heading_deg = spot.start_heading_deg
	print("%s's own sea, %d crest parts a wind train" % [spot.display_name, _lake_environment.lake_waves.crest_parts])


func _default_sea() -> WaveField:
	if _lake_trains != 0:
		var sim: WindsurferSim = _lake_sim(true)
		return sim.water as WaveField
	var waves: WaveSetConfig = load("res://config/waves_default.tres")
	var water: WaterConfig = load("res://config/water_default.tres")
	return WaveField.new(waves, water, 270.0)


## A simulation on the lake at its start spot, with the lake's own waves or flat water.
func _lake_sim(with_waves: bool) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_for(_lake_environment, false, true)
	sim.wave_set_config = sim.wave_set_config.duplicate(true)
	sim.wave_set_config.place_waves = _lake_trains > 0
	sim.set_waves(with_waves)
	sim.reset(Vector3(_start.x, 0.0, _start.y), deg_to_rad(_heading_deg))
	return sim


func _random_points(n: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var centre: Vector2 = _start if _lake_trains != 0 else Vector2.ZERO
	for i: int in n:
		points.append(centre + Vector2(rng.randf_range(-50.0, 50.0), rng.randf_range(-50.0, 50.0)))
	return points


func _time_the_queries(n: int) -> void:
	var field: WaveField = _default_sea()
	var points: PackedVector2Array = _random_points(n)
	var t: float = 12.3
	var sink: float = 0.0  # every answer is added here, so nothing can be skipped

	var t0: int = Time.get_ticks_usec()
	for p: Vector2 in points:
		sink += field.height_at(p.x, p.y, t)
	var height_us: float = float(Time.get_ticks_usec() - t0) / n

	t0 = Time.get_ticks_usec()
	for p: Vector2 in points:
		sink += field.height_at(p.x, p.y, t)
		sink += field.normal_at(p.x, p.y, t).y
		sink += field.velocity_at(p.x, p.y, t).x
	var three_us: float = float(Time.get_ticks_usec() - t0) / n

	t0 = Time.get_ticks_usec()
	for p: Vector2 in points:
		var rest: Vector2 = field.rest_point_at(p.x, p.y, t)
		sink += field.displacement_at(rest.x, rest.y, t).y
		sink += field.normal_at_rest(rest.x, rest.y, t).y
		sink += field.velocity_at_rest(rest.x, rest.y, t).x
	var once_us: float = float(Time.get_ticks_usec() - t0) / n

	t0 = Time.get_ticks_usec()
	for p: Vector2 in points:
		sink += field.displacement_at(p.x, p.y, t).y
	var displacement_us: float = float(Time.get_ticks_usec() - t0) / n

	# Do the two ways agree? The same rest point gives the same answers.
	var worst_mm: float = 0.0
	for i: int in mini(200, n):
		var p: Vector2 = points[i]
		var rest: Vector2 = field.rest_point_at(p.x, p.y, t)
		var h1: float = field.height_at(p.x, p.y, t)
		var h2: float = field.displacement_at(rest.x, rest.y, t).y + field.base_height_m
		worst_mm = maxf(worst_mm, absf(h1 - h2) * 1000.0)

	print("sea queries, microseconds each (%d waves, %d points): height_at %.2f; height+normal+velocity as the hull asked them %.2f; one solve then the three _rest answers %.2f; one displacement_at (one wave sum) %.2f; worst height difference between the two ways %.3f mm (sink %.1f)" % [
		field.count, n, height_us, three_us, once_us, displacement_us, worst_mm, sink])
	_time_the_sample(field, points, t)


## The one-pass sample (WaveField.sample_at, F1): cold, as the first question at a point,
## and warm, as the hull asks it: the same point of the hull a substep (1/180 s) ago was
## 4 cm away (a board at 7 m/s). Then how far the warm answers are from the three queries'.
func _time_the_sample(field: WaveField, points: PackedVector2Array, t: float) -> void:
	var n: int = points.size()
	var sink: float = 0.0
	var one: PackedFloat64Array = WaterSurface.new_samples(1)
	var t0: int = Time.get_ticks_usec()
	for p: Vector2 in points:
		WaterSurface.forget_samples(one)
		field.sample_at(p.x, p.y, t, one, 0)
		sink += WaterSurface.sample_height(one, 0) + WaterSurface.sample_normal(one, 0).y + WaterSurface.sample_velocity(one, 0).x
	var cold_us: float = float(Time.get_ticks_usec() - t0) / n

	var substep_s: float = 1.0 / 180.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 2
	var samples: PackedFloat64Array = WaterSurface.new_samples(n)
	for i: int in n:
		var angle: float = rng.randf_range(0.0, TAU)
		field.sample_at(points[i].x - 0.04 * cos(angle), points[i].y - 0.04 * sin(angle), t - substep_s, samples, i)
	t0 = Time.get_ticks_usec()
	for i: int in n:
		field.sample_at(points[i].x, points[i].y, t, samples, i)
		sink += WaterSurface.sample_height(samples, i) + WaterSurface.sample_normal(samples, i).y + WaterSurface.sample_velocity(samples, i).x
	var warm_us: float = float(Time.get_ticks_usec() - t0) / n

	var worst_height_mm: float = 0.0
	var worst_normal: float = 0.0
	var worst_velocity_ms: float = 0.0
	for i: int in mini(2000, n):
		var p: Vector2 = points[i]
		worst_height_mm = maxf(worst_height_mm, absf(WaterSurface.sample_height(samples, i) - field.height_at(p.x, p.y, t)) * 1000.0)
		worst_normal = maxf(worst_normal, WaterSurface.sample_normal(samples, i).distance_to(field.normal_at(p.x, p.y, t)))
		worst_velocity_ms = maxf(worst_velocity_ms, WaterSurface.sample_velocity(samples, i).distance_to(field.velocity_at(p.x, p.y, t)))
	print("the one-pass sample, microseconds each: cold %.2f, warm (the point 4 cm away a substep ago) %.2f; warm against the three queries, at worst: height %.5f mm, normal %.7f, velocity %.7f m/s (sink %.1f)" % [
		cold_us, warm_us, worst_height_mm, worst_normal, worst_velocity_ms, sink])


## Milliseconds of physics per tick of one board, the way tools/simulate.sh beam_reach sails.
func _time_a_board(with_waves: bool, ticks: int) -> float:
	_add_board(with_waves)
	var sim: WindsurferSim = _sims[0]
	var scenario: SimScenario = _scenarios[0]
	for i: int in ticks:
		_step_board(0)
	var physics_us: int = 0
	for i: int in ticks:
		scenario.update(sim, DT)
		var t0: int = Time.get_ticks_usec()
		sim.step(DT, scenario.controls)
		physics_us += Time.get_ticks_usec() - t0
	print("  %s: %.2f m/s, planing ratio %.2f after %.0f s" % [
		"waves" if with_waves else "flat", sim.telemetry.speed_ms, sim.telemetry.planing_ratio, sim.time_s])
	_sims.clear()
	_scenarios.clear()
	return float(physics_us) / 1000.0 / float(ticks)


## Milliseconds per tick for that many boards on the waves, each tick stepped side by side on
## the engine's worker threads (one task per board), after as many ticks to get them going.
func _time_boards_side_by_side(boards: int, ticks: int) -> float:
	for i: int in boards:
		_add_board(true)
	for i: int in ticks:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_step_board, boards))
	var t0: int = Time.get_ticks_usec()
	for i: int in ticks:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_step_board, boards))
	var us: int = Time.get_ticks_usec() - t0
	_sims.clear()
	_scenarios.clear()
	return float(us) / 1000.0 / float(ticks)


## A board on a beam reach as tools/simulate.sh beam_reach sets it up, with its own copies of
## the config files (boards stepped side by side must not share objects).
func _add_board(with_waves: bool) -> void:
	var scenario: SimScenario = load("res://dev/scenarios/beam_reach.gd").new()
	if _lake_trains != 0:
		# The map's wind and the lake's waves; the pilot holds a beam reach as on the open sea.
		var lake_sim: WindsurferSim = _lake_sim(with_waves)
		scenario.pilot.sail = lake_sim.sail
		scenario.pilot.sailor = lake_sim.sailor_config
		scenario.setup(lake_sim)
		_sims.append(lake_sim)
		_scenarios.append(scenario)
		return
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), with_waves, true)
	sim.wind_config.speed_kt = scenario.wind_kt
	sim.wind = WindField.new(sim.wind_config)
	scenario.pilot.sail = sim.sail
	scenario.pilot.sailor = sim.sailor_config
	sim.set_waves(with_waves)
	sim.reset(Vector3.ZERO, deg_to_rad(scenario.start_heading_deg))
	scenario.setup(sim)
	_sims.append(sim)
	_scenarios.append(scenario)


func _step_board(index: int) -> void:
	_scenarios[index].update(_sims[index], DT)
	_sims[index].step(DT, _scenarios[index].controls)


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
