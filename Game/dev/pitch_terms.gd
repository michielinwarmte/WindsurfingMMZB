class_name PitchTerms
extends RefCounted
## The whole windsurfer's pitch budget at this instant, for the session recorder (Game/main.gd, --record=), as
## the tail-lift probe (Game/dev/tail_budget.gd) works it out: each external force's pitch moment about the
## centre of the water's push on the hull (+ lifts the bow), and the numbers behind it. Reads the simulation's
## last substep; changes nothing. Max's tail-lift research, 3 December 2026 (Documentation/reports/fin_tail/).


static func header() -> String:
	return ",".join(PackedStringArray(["pb_x_push", "pb_wet_front", "pb_m_sail", "pb_m_fin", "pb_m_air", "pb_m_windage",
		"pb_m_sailor_w", "pb_m_hull_w", "pb_m_rig_w", "pb_sail_fwd_n", "pb_sail_up_n", "pb_sail_side_n", "pb_x_ce", "pb_z_ce",
		"pb_x_fin", "pb_fin_lever", "pb_x_sailor", "pb_z_sailor", "pb_x_com", "pb_mast_down_n", "pb_hands_up_n",
		"pb_legs_down_n", "pb_feet_pitch_nm", "pb_feet_pitch_excess_nm", "pb_feet_roll_excess_nm", "pb_trim_press_m",
		"pb_hang_back_m", "pb_rig_lean_deg"]))


static func row(sim: WindsurferSim) -> String:
	var body: SimRigidBody = sim.body
	var hull: HullModel = sim.hull
	var g: float = sim._gravity_ms2
	var pitch_axis: Vector3 = body.starboard_axis()
	var up: Vector3 = body.up_axis()
	var forward: Vector3 = body.forward()
	var push: Vector3 = body.point_world(hull.cop_local) if hull.planing_normal_force_n > 0.0 else body.position
	var rig_com: Vector3 = sim.rig.foot_world + sim.rig.to_world(sim.sail.mast_direction() * sim._rig_com_height_m)
	var total_mass: float = sim._hull_mass_kg + sim.sailor.mass_kg + sim._rig_mass_kg
	var system_com: Vector3 = (body.position * sim._hull_mass_kg + sim.sailor.position * sim.sailor.mass_kg + rig_com * sim._rig_mass_kg) / total_mass
	var sail_force: Vector3 = sim.sail.force_world
	var x_push: float = _from_tail(sim, push)
	var x_fin: float = _from_tail(sim, sim.fin.cop_world)
	var values: PackedFloat64Array = PackedFloat64Array([
		x_push,
		hull.wetted_aft_m + hull.wetted_length_m,
		(sim.sail.ce_world - push).cross(sail_force).dot(pitch_axis),
		(sim.fin.cop_world - push).cross(sim.fin.force_world).dot(pitch_axis),
		sim.air_pitch_nm + (body.position - push).cross(sim.air_force_world).dot(pitch_axis),
		(sim.sailor.position - push).cross(sim.windage_force_world).dot(pitch_axis),
		(sim.sailor.position - push).cross(Vector3(0.0, -g * sim.sailor.mass_kg, 0.0)).dot(pitch_axis),
		(body.position - push).cross(Vector3(0.0, -g * sim._hull_mass_kg, 0.0)).dot(pitch_axis),
		(rig_com - push).cross(Vector3(0.0, -g * sim._rig_mass_kg, 0.0)).dot(pitch_axis),
		sail_force.dot(forward),
		sail_force.dot(up),
		absf(sail_force.dot(pitch_axis)),
		_from_tail(sim, sim.sail.ce_world),
		_height(sim, sim.sail.ce_world),
		x_fin,
		x_push - x_fin,
		_from_tail(sim, sim.sailor.position),
		_height(sim, sim.sailor.position),
		_from_tail(sim, system_com),
		-sim.mast_foot_force_world.dot(up),
		sim.hand_force_world.dot(up),
		sim.leg_force_world.dot(up),
		sim.feet_moment_world.dot(pitch_axis),
		sim.feet_pitch_excess_nm,
		sim.feet_moment_excess_nm,
		sim.trim_press_m,
		sim.hang_back_m,
		rad_to_deg(sim._rig_lean_now_rad),
	])
	var parts: PackedStringArray = PackedStringArray()
	for value: float in values:
		parts.append("%.3f" % value)
	return ",".join(parts)


## Metres forward of the tail along the hull, of a world point.
static func _from_tail(sim: WindsurferSim, point: Vector3) -> float:
	var local: Vector3 = sim.body.to_body(point - sim.body.origin_world())
	return 0.5 * sim.board_config.length_m - local.z


## Metres up from the bottom of the hull, of a world point.
static func _height(sim: WindsurferSim, point: Vector3) -> float:
	var local: Vector3 = sim.body.to_body(point - sim.body.origin_world())
	return local.y + 0.5 * sim.board_config.thickness_m
