extends "res://dev/pitch_budget.gd"
## The yaw budget of a steady reach (round 2 of the graphics overhaul, track P, the rig rake study,
## 19 December 2026): what turns the whole windsurfer about the vertical, force by force. It changes
## nothing in the game and steers nothing: it is the pitch budget (pitch_budget.gd, same case, same
## options, same print) with one more section.
##
## Why the whole windsurfer: the board, the sailor and the rig move as one in a steady reach, so the
## forces between them (the mast foot, the hands, the feet) cancel in its balance. What sets the rake
## the autopilot needs is only where the outside forces act: the sail's force at its centre of effort,
## the sailor's windage, the fin and the hull's water forces. Section 6 lists them about the hull's
## centre of mass, about its up axis (+ turns the bow to port; on starboard tack, the wind from
## starboard, + is bearing away), and splits the sail's force into its sideways part (which the rake
## moves fore and aft), its forward part (which the lean puts to windward) and the rest.
##
## Run from the repo root (Git Bash):
##   tools/godot.sh --path Game --headless -s res://dev/yaw_budget.gd -- --wind=18 --twa=90
## Options: those of pitch_budget.gd, and --gear_board=<id> --gear_sail=<id> --gear_fin=<id> to sail a
## gear page item as the game builds it (GearChoice.sim_with(), as run_matrix.gd does); the --sail.
## overrides then change that sail.

var _yaw: Dictionary[String, float] = {}
var _yaw_samples: int = 0


func _make_sim() -> WindsurferSim:
	var sim: WindsurferSim = super._make_sim()
	var board_id: String = _options.get("gear_board", "")
	var sail_id: String = _options.get("gear_sail", "")
	var fin_id: String = _options.get("gear_fin", "")
	if board_id == "" and sail_id == "" and fin_id == "":
		return sim
	var gear: GearChoice = GearChoice.from_ids(board_id, sail_id, fin_id)
	print("gear: " + gear.names_line())
	return gear.sim_with(sim)


func _sample_system(sim: WindsurferSim) -> void:
	super._sample_system(sim)
	var body: SimRigidBody = sim.body
	var up: Vector3 = body.up_axis()
	var forward: Vector3 = body.forward()
	var starboard: Vector3 = body.starboard_axis()
	var centre: Vector3 = body.position
	var sail_force: Vector3 = sim.sail.force_world
	var side: Vector3 = starboard * sail_force.dot(starboard)
	var ahead: Vector3 = forward * sail_force.dot(forward)
	var rest: Vector3 = sail_force - side - ahead
	var ce: Vector3 = sim.sail.ce_world - centre
	_add_yaw("sail, sideways part", ce.cross(side).dot(up))
	_add_yaw("sail, forward part", ce.cross(ahead).dot(up))
	_add_yaw("sail, the rest", ce.cross(rest).dot(up))
	_add_yaw("windage", (sim.sailor.position - centre).cross(sim.windage_force_world).dot(up))
	var fin_force: Vector3 = sim.fin.force_world
	var fin_at: Vector3 = sim.fin.cop_world - centre
	_add_yaw("fin, sideways part", fin_at.cross(starboard * fin_force.dot(starboard)).dot(up))
	_add_yaw("fin, the rest", fin_at.cross(fin_force - starboard * fin_force.dot(starboard)).dot(up))
	# The weights: vertical, so nothing about the vertical; but the hull's up axis leans with its trim and
	# heel, and about it the weights' large pitch and roll moments show a small part.
	var g: float = sim._gravity_ms2
	var rig_com: Vector3 = sim.rig.foot_world + sim.rig.to_world(sim.sail.mast_direction() * sim._rig_com_height_m)
	var weights: float = (sim.sailor.position - centre).cross(Vector3(0.0, -g * sim.sailor.mass_kg, 0.0)).dot(up)
	weights += (rig_com - centre).cross(Vector3(0.0, -g * sim._rig_mass_kg, 0.0)).dot(up)
	_add_yaw("weights (the hull's tilt)", weights)
	# The same outside forces about the true vertical (world up), as a check that the frame changes nothing
	# that matters: the sail's and the windage's and the fin's moments about it.
	_add_yaw("V sail", ce.cross(sail_force).dot(Vector3.UP))
	_add_yaw("V windage", (sim.sailor.position - centre).cross(sim.windage_force_world).dot(Vector3.UP))
	_add_yaw("V fin", fin_at.cross(fin_force).dot(Vector3.UP))
	_add_yaw("(back foot couple, internal)", sim.back_foot_yaw_nm)
	_add_yaw("fin side N", fin_force.dot(starboard))
	_add_yaw("hull lateral N", sim.hull.lateral_n)
	_add_yaw("rail grip N", sim.hull.rail_grip_n)
	_add_yaw("ce ahead of fin m", (sim.sail.ce_world - sim.fin.cop_world).dot(forward))
	_add_yaw("ce to windward m", -ce.dot(starboard) * signf(sail_force.dot(starboard)))
	_add_yaw("mast foot ahead of fin m", (sim.rig.foot_world - sim.fin.cop_world).dot(forward))
	_add_yaw("ce behind mast foot m", (sim.rig.foot_world - sim.sail.ce_world).dot(forward))
	_add_yaw("ce along the mast m", (sim.sail.ce_world - sim.rig.foot_world).dot(sim.rig.to_world(sim.sail.mast_direction())))
	_add_yaw("rake deg", sim._controls_rake * sim.sail_config.max_rake_deg)
	_add_yaw("back foot push", sim._controls_back_foot_push)
	_yaw_samples += 1


func _add_yaw(key: String, value: float) -> void:
	_yaw[key] = _yaw.get(key, 0.0) + value


func _print_budget(sim: WindsurferSim, wind_kt: float, twa_deg: float) -> void:
	super._print_budget(sim, wind_kt, twa_deg)
	var n: float = float(maxi(_yaw_samples, 1))
	var stages: float = float(maxi(_samples, 1))
	print("")
	print("6. The whole windsurfer, yaw moment about the hull's centre of mass (N m; + turns the bow to port):")
	var total: float = 0.0
	for key: String in ["sail, sideways part", "sail, forward part", "sail, the rest", "windage", "fin, sideways part", "fin, the rest", "weights (the hull's tilt)"]:
		var value: float = _yaw[key] / n
		total += value
		print("   %-30s %8.1f" % [key, value])
	# The hull's water forces and the buoyancy, as the hull-alone view measured them (section 1).
	var water: float = _stage_yaw[2] / stages
	var buoyancy: float = _stage_yaw[1] / stages
	total += water + buoyancy
	print("   %-30s %8.1f" % ["hull water (section 1)", water])
	print("   %-30s %8.1f" % ["buoyancy (section 1)", buoyancy])
	print("   %-30s %8.1f   (the sailor's and the rig's inertia and the rounding: should be near 0)" % ["sum", total])
	print("   %-30s %8.1f   (inside the windsurfer: not in the sum)" % ["back foot couple", _yaw["(back foot couple, internal)"] / n])
	print("")
	print("7. The levers and forces behind section 6 (means):")
	for key: String in ["V sail", "V windage", "V fin", "fin side N", "hull lateral N", "rail grip N", "ce ahead of fin m", "ce to windward m", "mast foot ahead of fin m", "ce behind mast foot m", "ce along the mast m", "rake deg", "back foot push"]:
		print("   %-30s %8.3f" % [key, _yaw[key] / n])
