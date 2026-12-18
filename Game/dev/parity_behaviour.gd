extends SceneTree
## Parity test 3, the game's half (SPEC.md 12.3): the real board sailed from a drop by a scripted string of intents
## through the intent driver (LearnedSkipper.Driver, with no brain: the intents come from a file), a steady wind, no
## waves, no gusts. A row of time, position (east, north), heading, speed and planing every 0.5 s goes to a CSV;
## tools/parity/parity_behaviour.py sails the same string in the fork's board and compares.
##   tools/godot.sh --headless --path Game -s res://dev/parity_behaviour.gd -- --script=<file.json> --wind_kt=18 \
##       [--sea=flat|lake] [--heading_off=100] [--out=<file.csv>]
## The script file is {"intents": [8 numbers of SPEC 7.1 per decision, one every 0.5 s]}. The board starts at the
## origin at rest, its bow `heading_off` degrees off a wind from 270 degrees (on starboard tack).

const DT: float = 1.0 / 60.0
const DECISION_TICKS: int = 30
const WIND_FROM_DEG: float = 270.0


func _initialize() -> void:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(options.get("script", "")))
	if not parsed is Dictionary:
		push_error("parity_behaviour: no script file")
		quit(2)
		return
	var intents: Array = (parsed as Dictionary)["intents"]
	var wind_kt: float = options.get("wind_kt", "18").to_float()
	var heading_off_deg: float = options.get("heading_off", "100").to_float()
	var lake: bool = options.get("sea", "flat") == "lake"
	var wind_from_deg: float = WIND_FROM_DEG
	var environment: EnvironmentConfig = EnvironmentConfig.new()
	if lake:
		environment = load(TrainingDrops.LAKE_ENVIRONMENT_PATH)
		wind_from_deg = environment.map_wind().lake_from_deg(14.5 * 3600.0)
	# The board as the card was measured (run_board_card.gd _make_sim()): its own copies of the configs, a steady wind.
	var sim: WindsurferSim = WindsurferSim.create_for(environment, false, true)
	var wind: WindConfig = sim.wind_config
	wind.speed_kt = wind_kt
	wind.from_bearing_deg = wind_from_deg
	wind.height_gradient_enabled = true
	wind.gusts_enabled = false
	wind.gust_patches = false
	wind.shifts_enabled = false
	sim.wind = WindField.new(wind)
	var controller: PlayerController = PlayerController.new()
	var hands: AiHands = AiHands.new()
	controller.hands = hands
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	sim.reset(Vector3.ZERO, deg_to_rad(fposmod(wind_from_deg - heading_off_deg, 360.0)))
	var driver: LearnedSkipper.Driver = LearnedSkipper.Driver.new(hands, LearnedSkipper.ActionMode.INTENT)

	var rows: PackedStringArray = PackedStringArray(["t_s,east_m,north_m,heading_deg,speed_ms,planing,twa_deg,wanted_off_deg,manoeuvre,sailing"])
	var was_fallen: bool = false
	var falls: int = 0
	var total_ticks: int = intents.size() * DECISION_TICKS
	for tick: int in total_ticks + 1:
		var t: Telemetry = sim.telemetry
		var in_manoeuvre: bool = controller.manoeuvre != PlayerController.Manoeuvre.NONE
		var sailing: bool = t.sailor_state == WindsurferSim.SailorState.SAILING
		if tick % DECISION_TICKS == 0:
			rows.append("%.2f,%.4f,%.4f,%.4f,%.4f,%d,%.3f,%.2f,%d,%d" % [tick * DT, t.position.x, -t.position.z, t.heading_deg, t.speed_ms,
					1 if t.is_planing else 0, t.twa_deg, driver.wanted_off_deg, 1 if in_manoeuvre else 0, 1 if sailing else 0])
			var decision: int = floori(float(tick) / float(DECISION_TICKS))
			if decision < intents.size() and sailing:
				driver.decide_intent(int(intents[decision]), t, in_manoeuvre)
			elif not sailing:
				driver.drop_pending()
		if tick == total_ticks:
			break
		if sailing:
			driver.steer(t, in_manoeuvre, DT)
			controller.update(t, controls, DT)
		var fallen: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN
		sim.step(DT, controls)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN and not fallen:
			falls += 1
		if was_fallen and sim.sailor_state == WindsurferSim.SailorState.SAILING:
			controller.reset_controls(controls)
			hands.tack = false
		was_fallen = sim.sailor_state == WindsurferSim.SailorState.FALLEN
	var file: FileAccess = FileAccess.open(options.get("out", "parity_behaviour.csv"), FileAccess.WRITE)
	file.store_string("\n".join(rows) + "\n")
	file.close()
	print("PARITY_BEHAVIOUR %d rows, %d falls, wind %.0f kt from %.0f deg" % [rows.size() - 1, falls, wind_kt, wind_from_deg])
	quit()
