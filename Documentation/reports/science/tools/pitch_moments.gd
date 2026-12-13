extends SceneTree
## NEXT_PLAN 3e: which moment keeps a stopped board nose up? A copy of WindsurferSim.step's substep loop with the
## hull's pitch torque (about the starboard axis, + nose up) read after each stage, averaged over a second.

const DT: float = 1.0 / 60.0
const STAGES: Array[String] = ["gravity", "buoyancy", "hull", "fin", "air", "rig", "windage", "legs", "attach"]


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


func _pitch(sim: WindsurferSim) -> float:
	return sim.body.torque_sum().dot(sim.body.starboard_axis())


## One tick of WindsurferSim.step (as of 14 December 2026), the stages' pitch torques added to sums.
func _tick(sim: WindsurferSim, controls: SimControls, sums: Dictionary[String, float]) -> void:
	sim._copy_configs()
	sim._read_controls(controls)
	var substeps: int = maxi(sim.sim_config.substeps, 1)
	var sub_dt: float = DT / substeps
	for i: int in substeps:
		var sailing: bool = sim.sailor_state == WindsurferSim.SailorState.SAILING
		if sailing:
			sim._update_sailor(sub_dt)
		sim.wind.step(sub_dt)
		var before: float = _pitch(sim)
		sim.body.add_force(Vector3(0.0, -sim._gravity_ms2 * sim.body.mass_kg, 0.0))
		if sailing:
			sim.sailor.add_force(Vector3(0.0, -sim._gravity_ms2 * sim.sailor.mass_kg, 0.0))
		before = _add(sim, sums, "gravity", before)
		if sim.hull_water != sim.water:
			var footprint: Vector2 = sim.hull.wet_footprint_m()
			sim._update_hull_footprint(footprint.x, footprint.y)
		sim.buoyancy.apply(sim.body, sim.hull_water, sim.time_s, sim._gravity_ms2, sub_dt)
		before = _add(sim, sums, "buoyancy", before)
		sim.hull.compute(sim.body, sim.buoyancy, sim.hull_water, sim.time_s, sim._gravity_ms2, sim.mass_model.total_mass_kg, sub_dt)
		before = _add(sim, sums, "hull", before)
		var heave_added_mass_kg: float = sim.hull.heave_added_mass_kg
		var inertia_with_water: Basis = sim._inertia_with_added_water(sim._hull_inertia_body)
		sim.body.take_water_along(heave_added_mass_kg, sim._with_rider_inertia(inertia_with_water, sim.rider_inertia_kgm2, sim.rider_roll_inertia_kgm2))
		sim.body.set_added_mass_up(heave_added_mass_kg)
		var sway_added_mass_kg: float = sim._sway_added_mass_kg()
		sim.body.take_water_along_sideways(sway_added_mass_kg)
		sim.body.set_added_mass_sway(sway_added_mass_kg)
		sim.launch_coupling = sim._launch_coupling() if sailing else 0.0
		sim._remember_hull_load(sub_dt)
		var joined_before_kgm2: float = sim.rider_inertia_kgm2
		sim.rider_inertia_kgm2 = sim._rider_pitch_inertia_kgm2(sim.launch_coupling)
		sim._share_pitch_momentum_with_the_rider(inertia_with_water.x.x, joined_before_kgm2, sim.rider_inertia_kgm2, sub_dt)
		var roll_joined_before_kgm2: float = sim.rider_roll_inertia_kgm2
		sim.rider_roll_inertia_kgm2 = sim._rider_roll_inertia_kgm2(sim.launch_coupling)
		sim._share_roll_momentum_with_the_rider(inertia_with_water.z.z, roll_joined_before_kgm2, sim.rider_roll_inertia_kgm2, sub_dt)
		sim.body.set_mass_properties(sim._hull_mass_kg, sim._with_rider_inertia(inertia_with_water, sim.rider_inertia_kgm2, sim.rider_roll_inertia_kgm2), Vector3.ZERO)
		before = _pitch(sim)
		sim.fin.compute(sim.body, sim.water, sim.time_s, sim._water_density_kg_m3, sub_dt)
		before = _add(sim, sums, "fin", before)
		sim._apply_air_under_the_board()
		before = _add(sim, sums, "air", before)
		if sailing:
			sim._hold_the_rig(sub_dt)
			sim.sail.compute(sim.rig, sim.wind, sim._controls_sheet, sim._controls_rake, sim.air_density_kg_m3, sim._rig_lean_now_rad, sim._controls_boom_across, sim._controls_hold_side, sub_dt)
			sim._apply_rig_forces()
			before = _add(sim, sums, "rig", before)
			sim._apply_windage()
			before = _add(sim, sums, "windage", before)
			sim._apply_leg_forces(sub_dt)
			before = _add(sim, sums, "legs", before)
			sim._attach_sailor_across_the_deck()
			before = _add(sim, sums, "attach", before)
			sim._feel_the_turn(sub_dt)
			sim.sailor.integrate(sub_dt)
		else:
			sim._apply_rig_in_water_drag(sub_dt)
		sim._net_torque_world = sim.body.torque_sum()
		sim.body.integrate(sub_dt)
		if sailing:
			sim._ride_the_hull(sub_dt)
		sim.time_s += sub_dt
		if sailing:
			sim._check_balance(sub_dt)
		else:
			sim.fallen_for_s += sub_dt
			if sim.fallen_for_s >= sim._waterstart_time_s:
				sim.waterstart()
	sums["n"] = sums.get("n", 0.0) + substeps
	sim._fill_telemetry(controls)


func _add(sim: WindsurferSim, sums: Dictionary[String, float], stage: String, before: float) -> float:
	var now: float = _pitch(sim)
	sums[stage] = sums.get(stage, 0.0) + (now - before)
	return now


func _case(wind_kt: float, gear: bool, tip_deg: float) -> void:
	var sim: WindsurferSim = _sim(wind_kt, gear)
	var controls: SimControls = SimControls.new()
	sim.reset(Vector3.ZERO, deg_to_rad(fposmod(270.0 - 100.0, 360.0)))
	for i: int in 180:
		sim.step(DT, controls)
	sim.body.basis = Basis(sim.body.starboard_axis(), deg_to_rad(tip_deg)) * sim.body.basis
	sim.body.angular_velocity = Vector3.ZERO
	print("wind %4.1f kt %s tip %4.1f" % [wind_kt, "gear 122" if gear else "default ", tip_deg])
	var head: String = "   t  pitch  subm  sailor_z sailor_y  feet_z |"
	for stage: String in STAGES:
		head += " %8s" % stage
	print(head + "    total")
	for second: int in 12:
		var sums: Dictionary[String, float] = {}
		for i: int in 60:
			_tick(sim, controls, sums)
			if sim.sailor_state != WindsurferSim.SailorState.SAILING:
				break
		var n: float = maxf(sums.get("n", 1.0), 1.0)
		var t: Telemetry = sim.telemetry
		var line: String = "%4d %6.1f %5.2f %8.2f %8.2f %7.2f |" % [second + 1, t.pitch_deg, t.submersion_ratio,
			t.sailor_position_body.z, t.sailor_position_body.y, t.feet_body.z]
		var total: float = 0.0
		for stage: String in STAGES:
			var v: float = sums.get(stage, 0.0) / n
			total += v
			line += " %8.0f" % v
		print(line + " %8.0f" % total)
		if sim.sailor_state != WindsurferSim.SailorState.SAILING:
			print("  FELL")
			break


func _initialize() -> void:
	_case(0.0, false, 30.0)
	_case(16.0, false, 30.0)
	_case(0.0, true, 30.0)
	_case(16.0, true, 30.0)
	quit()
