extends SceneTree
## NEXT_PLAN 3e: with the rig held by the arms (SailorConfig.rig_pitch_with_deck below 1), test_planing_wet_area's
## "24 kt 135 deg" case falls (ValidationRun: the game's autopilot holding the angle from rest, flat water, a steady
## wind). This sails that case at the shares 1, 0.25 and 0, and at 100 degrees and on a run to compare, and prints the
## first 8 s every half second (speed, pitch, heel, sheet, stance, the sail's angle of attack) and the fall.
## With -- --nose_down=1 it also sails the shares 0.25 and 0 with SailorConfig.rig_pitch_with_deck_nose_down set to 1
## and 0.5 (the rig welded, or half held, while the nose is below level; a development copy has the field).
## Run: godot --headless --path Game -s <absolute path to this file> [-- --nose_down=1]

const DT: float = 1.0 / 60.0


func _run(wind_kt: float, twa_deg: float, share: float, nose_down: float = -1.0) -> String:
	var sim: WindsurferSim = ValidationRun.make_sim(wind_kt)
	sim.sailor_config = sim.sailor_config.duplicate()
	sim.sailor_config.rig_pitch_with_deck = share
	if nose_down >= 0.0:
		assert("rig_pitch_with_deck_nose_down" in sim.sailor_config, "this Game has no rig_pitch_with_deck_nose_down")
		sim.sailor_config.set("rig_pitch_with_deck_nose_down", nose_down)
	sim._copy_configs()
	sim.reset(Vector3.ZERO, deg_to_rad(ValidationRun.heading_for_twa(twa_deg)))
	var pilot: Autopilot = ValidationRun.make_pilot(sim, twa_deg)
	var controls: SimControls = SimControls.new()
	controls.sheet = 0.0
	var lines: String = "== %.0f kt, TWA %.0f, share %.2f%s\n" % [wind_kt, twa_deg, share, "" if nose_down < 0.0 else ", nose down %.2f" % nose_down]
	var lowest_pitch: float = 0.0
	lines += "   t s  speed  pitch   heel  sheet stance alpha\n"
	var fell_at: float = -1.0
	var kind: String = ""
	for i: int in int(50.0 / DT):
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		var t: Telemetry = sim.telemetry
		if fell_at < 0.0:
			lowest_pitch = minf(lowest_pitch, t.pitch_deg)
		if (i + 1) % 30 == 0 and t.time_s <= 8.01:
			lines += "  %4.1f  %5.2f  %5.1f  %5.1f  %5.2f  %5.2f  %4.1f\n" % [t.time_s, t.speed_ms, t.pitch_deg, t.heel_deg, controls.sheet, sim.stance, t.alpha_deg]
		if fell_at < 0.0 and sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			fell_at = t.time_s
			kind = sim.fall_kind
			lines += "  FELL at %.2f s (%s): speed %.2f, pitch %.1f, heel %.1f\n" % [fell_at, kind, t.speed_ms, t.pitch_deg, t.heel_deg]
	lines += "  after 50 s: speed %.2f m/s%s; lowest pitch before a fall %.1f deg\n" % [sim.telemetry.speed_ms, "" if fell_at >= 0.0 else ", no fall", lowest_pitch]
	return lines


func _init() -> void:
	var out: String = ""
	var nose_down_arms: bool = OS.get_cmdline_user_args().has("--nose_down=1")
	for twa: float in [135.0, 100.0, 170.0]:
		for share: float in [1.0, 0.25, 0.0]:
			out += _run(24.0, twa, share)
		if nose_down_arms:
			for share: float in [0.25, 0.0]:
				for nose_down: float in [1.0, 0.5]:
					out += _run(24.0, twa, share, nose_down)
	print(out)
	quit(0)
