extends SceneTree
## NEXT_PLAN 3e: the AI's start falls come with the board standing on its tail (83 to 90 degrees of pitch) at under
## 1.5 kt. A board at rest with the sailor standing at the rest stance, tipped nose up: does it come back level?
## Prints the pitch every second for 20 s.

const DT: float = 1.0 / 60.0


func _sim(wind_kt: float, gear: bool) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	if gear:
		sim = GearChoice.from_ids("forbidden_slalom_122", "point9_slalom_8_8", "typhoon_fins_slalom_38").sim_with(sim)
	return sim


func _case(wind_kt: float, gear: bool, tip_deg: float, twa_deg: float) -> String:
	var sim: WindsurferSim = _sim(wind_kt, gear)
	var controls: SimControls = SimControls.new()
	sim.reset(Vector3.ZERO, deg_to_rad(fposmod(270.0 - twa_deg, 360.0)))
	for i: int in 180:
		sim.step(DT, controls)
	var level_deg: float = rad_to_deg(sim.body.pitch_rad())
	sim.body.basis = Basis(sim.body.starboard_axis(), deg_to_rad(tip_deg)) * sim.body.basis
	sim.body.angular_velocity = Vector3.ZERO
	var line: String = "wind %4.1f kt %s tip %4.1f: level %5.1f |" % [wind_kt, "gear 122" if gear else "default ", tip_deg, level_deg]
	for i: int in int(20.0 / DT):
		sim.step(DT, controls)
		if (i + 1) % 60 == 0:
			line += " %5.1f" % rad_to_deg(sim.body.pitch_rad())
		if sim.sailor_state != WindsurferSim.SailorState.SAILING and not line.ends_with("FELL"):
			line += " FELL"
	line += " | stance %.2f subm %.2f speed %.2f" % [sim.stance, sim.telemetry.submersion_ratio, sim.telemetry.speed_ms]
	return line


func _initialize() -> void:
	for gear: bool in [false, true]:
		for wind: float in [0.0, 16.0]:
			for tip: float in [10.0, 20.0, 30.0]:
				print(_case(wind, gear, tip, 100.0))
	quit()
