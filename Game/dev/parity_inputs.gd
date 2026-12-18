extends SceneTree
## Parity test 1, the game's half (SPEC.md 12.3): a headless slalom race of three learned boards (the
## intent mode, a brain from a file), the racing rules and the wind shadows on, and a "frozen situation" taken
## from each board every few seconds: the situation record the board gathered (SPEC 6.2) and the 89 numbers
## the game made from it. The Python half (tools/parity/parity_inputs.py) gives every record to the fork's
## obs.py and compares the 89 numbers.
##
## Use tools/parity/run_parity.sh, or by hand:
##   tools/godot.sh --headless --path Game -s res://dev/parity_inputs.gd -- --brain=<file> --out=<file.json> \
##       [--map=open|lake] [--wind_kt=18] [--course=template:PD3@50] [--time=14:30] [--prestart=60] [--seconds=40] \
##       [--every_s=8] [--name=open18] [--seed=1]
##
## Every board is a LearnedSkipper with the brain (a "race" brain, so nobody hands over at +30 s). A sample is
## taken at the first decision of a board once the race clock has passed the board's next sampling time; the
## times are spread from the start of the countdown to `seconds` after the gun, so situations before the gun,
## at the gun and after it are all there.

const RunRace = preload("res://dev/run_race.gd")

const DT: float = 1.0 / 60.0


func _initialize() -> void:
	var options: Dictionary[String, String] = _read_user_args()
	var brain: NeuralNet = BrainLoader.load_file(options.get("brain", ""))
	if brain == null:
		quit(2)
		return
	var lake_map: bool = options.get("map", "open") == "lake"
	var wind_kt: float = options.get("wind_kt", "18").to_float()
	var prestart_s: float = options.get("prestart", "60").to_float()
	var after_gun_s: float = options.get("seconds", "40").to_float()
	var every_s: float = options.get("every_s", "8").to_float()
	var seed_value: int = options.get("seed", "1").to_int()
	var count: int = options.get("boards", "3").to_int()
	var course_name: String = options.get("course", "iq_pd3" if lake_map else "template:PD3@50")
	if lake_map:
		RunRace._lake = load(RunRace.LAKE_ENVIRONMENT_PATH)
		var clock: PackedStringArray = options.get("time", "14:30").split(":")
		RunRace._lake_time_s = clock[0].to_float() * 3600.0 + (clock[1].to_float() * 60.0 if clock.size() > 1 else 0.0)
		wind_kt = RunRace._lake.map_wind().moment(RunRace._lake_time_s).lake_speed_ms / SimMath.KNOT_MS
	var course: Course = RunRace.course_named(course_name)
	if course == null:
		quit(2)
		return
	var race: RaceSim = RaceSim.new(course, 1, prestart_s)
	race.time_limit_s = 1200.0
	var area: SailingArea = RunRace.sailing_area_for(course_name, course)
	# The boards are made with the all-rounder's character (the harness sets the board up), then each gets a
	# learned skipper in its place.
	var who: PackedStringArray = PackedStringArray()
	for i: int in count:
		who.append("allrounder")
	var entries: Array[RunRace.Entry] = RunRace.make_entries(race, course, who, wind_kt, 50.0, seed_value, "line", area, 0, -1.0, false, 1.0)
	if entries.is_empty():
		quit(2)
		return
	var lookout: ShoreLookout = null
	if lake_map:
		var bottom: TerrainGrid = RunRace._lake.depth_grid()
		if bottom == null:
			bottom = TerrainGrid.load_from(RunRace.SHORE_GRID_PATH)
		lookout = ShoreLookout.for_lake(bottom, course.start_middle())
	for entry: RunRace.Entry in entries:
		entry.skipper = null
	RunRace.give_shadows(entries, true)
	var rules: RaceRules = RunRace.give_rules(entries, race, course)
	var skippers: Array[LearnedSkipper] = []
	for i: int in entries.size():
		var learned: LearnedSkipper = LearnedSkipper.new()
		learned.brain = brain
		learned.brain_name = "parity"
		learned.sailing_area = area
		learned.random_seed = seed_value + i
		learned.rules = rules
		learned.shore = lookout
		learned.setup(entries[i].sim, entries[i].controller, entries[i].hands, race, i)
		entries[i].skipper = learned
		entries[i].name = "board%d" % (i + 1)
		skippers.append(learned)
	race.start_in(0.0)

	# The samples. Board i is first sampled after i * every_s / count seconds, so the boards are not all caught at
	# the same moment, then every `every_s` seconds.
	var samples: Array[Dictionary] = []
	var next_at_s: Array[float] = []
	var seen_t_s: Array[float] = []
	for i: int in entries.size():
		next_at_s.append(-prestart_s + 1.0 + every_s * float(i) / float(entries.size()))
		seen_t_s.append(-INF)
	var ticks: int = roundi((prestart_s + after_gun_s) / DT)
	for tick: int in ticks:
		RunRace.step_race(race, entries, false, rules)
		for i: int in skippers.size():
			var skipper: LearnedSkipper = skippers[i]
			if skipper.last_situation.is_empty():
				continue
			var t_s: float = float(skipper.last_situation["t_s"])
			if t_s == seen_t_s[i]:
				continue
			seen_t_s[i] = t_s
			if t_s < next_at_s[i]:
				continue
			next_at_s[i] += every_s
			samples.append({
				"scenario": options.get("name", "scenario"), "board": i, "t_s": t_s, "intent": skipper.last_intent,
				"situation": skipper.last_situation.duplicate(true), "observation": Array(skipper.last_observation),
			})
	var wind_text: String = "%.2f kt" % wind_kt
	print("PARITY_INPUTS %s: %d situations, %s, course %s, %d boards" % [options.get("name", "scenario"), samples.size(), wind_text, course.name, count])
	var file: FileAccess = FileAccess.open(options.get("out", "parity_inputs.json"), FileAccess.WRITE)
	if file == null:
		push_error("parity_inputs: cannot write %s" % options.get("out", ""))
		quit(2)
		return
	file.store_string(JSON.stringify({"scenario": options.get("name", "scenario"), "wind_kt": wind_kt, "map": options.get("map", "open"),
			"course": course.name, "samples": samples}))
	file.close()
	quit()


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
