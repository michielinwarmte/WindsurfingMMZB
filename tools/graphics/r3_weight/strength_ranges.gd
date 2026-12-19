extends SceneTree
## Track I add-on: the masthead whip's and the head shake's range on a beam reach over the strong
## chop preset with gusts, at 24 and 30 kt, at weight strength 1, 2 and 3 (the beginner's keys).
## godot --headless --path Game -s <this file>

class Holder extends Node3D:
	var sim: WindsurferSim = null

const DT: float = 1.0 / 60.0


func _initialize() -> void:
	for kt: float in [24.0, 30.0]:
		for strength: float in [1.0, 2.0, 3.0]:
			_run(kt, strength)
	quit()


func _run(kt: float, strength: float) -> void:
	RigFlex.weight_strength = strength
	var settings: SettingsValues = SettingsValues.new()
	settings.waves_enabled = true
	settings.wave_preset = SettingsValues.WavePreset.STRONG_CHOP
	settings.wave_height_scale = 1.0
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), true, true)
	sim.wave_set_config = settings.build_wave_set_config()
	sim.wind_config.speed_kt = kt
	sim.wind_config.gusts_enabled = true
	sim.wind = WindField.new(sim.wind_config)
	sim.set_waves(true)
	sim.reset(Vector3.ZERO, PI)
	var holder: Holder = Holder.new()
	holder.sim = sim
	root.add_child(holder)
	var rig: RigVisuals = RigVisuals.new()
	holder.add_child(rig)
	rig.build(sim.board_config, sim.sail_config, sim.fin_config)
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config)
	var controls: SimControls = SimControls.new()
	var aft: PackedFloat64Array = PackedFloat64Array()
	var shake: PackedFloat64Array = PackedFloat64Array()
	var falls: int = 0
	for i: int in int(30.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			falls += 1
			rig.pose_fallen(1.0, float(sim.fall_side))
			continue
		holder.global_transform = Transform3D(sim.body.basis, sim.body.position)
		var rig_to_board: Basis = sim.body.basis.transposed() * sim.rig.basis
		rig.pose_sailing(rig_to_board * sim.sail.mast_direction(), rig_to_board * sim.sail.boom_direction_local)
		rig.shape_sail(sim.sail, sim.time_s, sim.air_density_kg_m3)
		if sim.time_s >= 8.0:
			aft.append(rig.flex().whip_drawn_m().length())
			shake.append(absf(rad_to_deg(rig.flex().head_shake_drawn_rad())))
	holder.free()
	print("%d kt strength %d: masthead whip SD %.3f m, 99%% %.3f m, most %.3f m | head shake 99%% %.1f deg, most %.1f deg | fallen ticks %d" % [
		int(kt), int(strength), _sd(aft), _pct(aft, 0.99), _pct(aft, 1.0), _pct(shake, 0.99), _pct(shake, 1.0), falls])


func _sd(v: PackedFloat64Array) -> float:
	var m: float = 0.0
	for x: float in v:
		m += x
	m /= maxf(v.size(), 1)
	var s: float = 0.0
	for x: float in v:
		s += (x - m) * (x - m)
	return sqrt(s / maxf(v.size(), 1))


func _pct(v: PackedFloat64Array, p: float) -> float:
	if v.is_empty():
		return 0.0
	var sorted: PackedFloat64Array = v.duplicate()
	sorted.sort()
	return sorted[clampi(int(p * (sorted.size() - 1)), 0, sorted.size() - 1)]
