extends SceneTree
## The small-motion test of the time step (the tail fix, phase 1: Documentation/reports/tail_fix/FIX_PLAN.md).
## It changes nothing in the game. It sails a case to a steady state at a fine step, then stops the clock and asks the
## game's own water models one question at a time: how does the water's force on the hull change when the hull is a
## little higher, a little more bow-up, moving up a little, or pitching a little? From those answers (the water's
## stiffness and damping in heave and pitch), the hull's mass with the water it takes along, and the legs' spring,
## tools/tail_fix/step_stability.py works out whether one step of the game's arithmetic makes a small bounce grow or
## die, for each number of substeps. It also asks the same with the hull lifted a few millimetres: riding short on
## the tail, the water the hull takes along (most of its inertia) goes as the wet part shortens.
##
## Run from the repo root:
##   tools/godot.sh --path Game --headless -s res://dev/step_stability.gd -- --wind=18 --twa=100 [--settle=45]
##     [--sim.substeps=12] [--lifts_mm=0,2,5,10] [--gear_board= --gear_sail= --gear_fin=]
##     [--sailor.<field>= --sail.<field>= --board.<field>= --fin.<field>= --pilot.<field>=]
## It prints one line "STABILITY {json}" per lift; pipe the output into tools/tail_fix/step_stability.py.

const DT: float = 1.0 / 60.0
## The sizes of the nudges: small enough to stay on the local slope, large enough to be above rounding.
const NUDGE_HEIGHT_M: float = 0.0005
const NUDGE_PITCH_RAD: float = 0.0005
const NUDGE_SPEED_MS: float = 0.01
const NUDGE_RATE_RAD_S: float = 0.01

var _options: Dictionary[String, String] = {}


func _initialize() -> void:
	_options = _read_user_args()
	var wind_kt: float = _options.get("wind", "18").to_float()
	var scenario: SimScenario = (load("res://dev/scenarios/beam_reach.gd") as GDScript).new()
	scenario.wind_kt = wind_kt
	scenario.pilot.target_twa_deg = _options.get("twa", "100").to_float()
	var sim: WindsurferSim = _make_sim()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	scenario.pilot.sail = sim.sail
	scenario.pilot.sailor = sim.sailor_config
	_apply_overrides({"pilot": scenario.pilot, "sailor": sim.sailor_config, "sail": sim.sail_config})
	sim.wind_config.height_gradient_enabled = false
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.set_waves(false)
	sim.reset(Vector3.ZERO, deg_to_rad(scenario.start_heading_deg))
	scenario.setup(sim)
	var steps: int = int(_options.get("settle", "45").to_float() / DT)
	for i: int in steps:
		scenario.update(sim, DT)
		sim.step(DT, scenario.controls)
	if sim.sailor_state != WindsurferSim.SailorState.SAILING:
		print("STABILITY_FELL ", sim.fall_kind)
		quit(1)
		return
	for lift_text: String in _options.get("lifts_mm", "0,2,5,10").split(","):
		_measure(sim, lift_text.to_float() * 0.001)
	print("STEP_STABILITY_OK")
	quit(0)


## The water's answers with the hull lifted by lift_m (0: where it sails), printed as one line.
func _measure(sim: WindsurferSim, lift_m: float) -> void:
	var body: SimRigidBody = sim.body
	var position: Vector3 = body.position
	var basis: Basis = body.basis
	var velocity: Vector3 = body.velocity
	var spin: Vector3 = body.angular_velocity
	var up: Vector3 = Vector3.UP
	# A turn about the starboard axis lifts the bow: the pitch's own axis.
	var axis: Vector3 = body.starboard_axis()
	body.position = position + up * lift_m
	var base_position: Vector3 = body.position

	var here: PackedFloat64Array = _water(sim)
	# What the hull's inertia is at this height: the water it takes along, as the game's step works it out.
	var mass_kg: float = body.mass_kg + sim.hull.heave_added_mass_kg
	var inertia_kgm2: float = sim._hull_inertia_body.x.x + sim.hull.pitch_added_inertia_kgm2
	var wet_m: float = sim.hull.wetted_length_m
	var lift_n: float = sim.hull.planing_lift_n
	var push_from_tail_m: float = 0.5 * sim.board_config.length_m - sim.hull.cop_local.z

	# Stiffness: the force lost per metre the hull rises and per radian the bow rises (two-sided nudges).
	body.position = base_position + up * NUDGE_HEIGHT_M
	var higher: PackedFloat64Array = _water(sim)
	body.position = base_position - up * NUDGE_HEIGHT_M
	var lower: PackedFloat64Array = _water(sim)
	body.position = base_position
	body.basis = Basis(axis, NUDGE_PITCH_RAD) * basis
	var bow_up: PackedFloat64Array = _water(sim)
	body.basis = Basis(axis, -NUDGE_PITCH_RAD) * basis
	var bow_down: PackedFloat64Array = _water(sim)
	body.basis = basis
	# Damping: the force lost per m/s the hull rises and per rad/s the bow rises.
	body.velocity = velocity + up * NUDGE_SPEED_MS
	var rising: PackedFloat64Array = _water(sim)
	body.velocity = velocity - up * NUDGE_SPEED_MS
	var sinking: PackedFloat64Array = _water(sim)
	body.velocity = velocity
	body.angular_velocity = spin + axis * NUDGE_RATE_RAD_S
	var pitching_up: PackedFloat64Array = _water(sim)
	body.angular_velocity = spin - axis * NUDGE_RATE_RAD_S
	var pitching_down: PackedFloat64Array = _water(sim)
	body.angular_velocity = spin

	# The feet: where the legs press, as a lever on the pitch (how far the deck under the feet rises per radian of
	# bow-up pitch; negative behind the hull's centre), and the legs' spring and damper.
	var feet_world: Vector3 = body.point_world(sim.feet_body)
	var feet_lever_m: float = axis.cross(feet_world - body.position).dot(up)
	var omega_leg: float = TAU * sim.sailor_config.leg_natural_frequency_hz
	var sailor_kg: float = sim.sailor.mass_kg
	# The mass a push at the feet meets: the hull with its water, as the legs' damper sees it.
	var mass_at_feet_kg: float = 1.0 / (1.0 / mass_kg + feet_lever_m * feet_lever_m / inertia_kgm2)

	var line: Dictionary = {
		"lift_mm": lift_m * 1000.0, "speed_ms": sim.telemetry.speed_ms, "pitch_deg": rad_to_deg(body.pitch_rad()),
		"wet_m": wet_m, "planing_lift_n": lift_n, "push_from_tail_m": push_from_tail_m,
		"hull_kg": body.mass_kg, "hull_inertia_kgm2": sim._hull_inertia_body.x.x,
		"mass_kg": mass_kg, "inertia_kgm2": inertia_kgm2, "mass_at_feet_kg": mass_at_feet_kg,
		# The roll inertia a torque about the hull's long axis meets, with the water of the wet part (what the feet's
		# roll reflex has to stop: PHYSICS_SPEC.md 17.15).
		"roll_inertia_kgm2": sim._hull_inertia_body.z.z + sim.hull.roll_added_inertia_kgm2, "hull_roll_inertia_kgm2": sim._hull_inertia_body.z.z,
		"force_up_n": here[0], "moment_nm": here[1],
		# [heave row: per m, per rad], [pitch row: per m, per rad]: the force the water takes away.
		"k": [[-(higher[0] - lower[0]) / (2.0 * NUDGE_HEIGHT_M), -(bow_up[0] - bow_down[0]) / (2.0 * NUDGE_PITCH_RAD)],
			[-(higher[1] - lower[1]) / (2.0 * NUDGE_HEIGHT_M), -(bow_up[1] - bow_down[1]) / (2.0 * NUDGE_PITCH_RAD)]],
		"c": [[-(rising[0] - sinking[0]) / (2.0 * NUDGE_SPEED_MS), -(pitching_up[0] - pitching_down[0]) / (2.0 * NUDGE_RATE_RAD_S)],
			[-(rising[1] - sinking[1]) / (2.0 * NUDGE_SPEED_MS), -(pitching_up[1] - pitching_down[1]) / (2.0 * NUDGE_RATE_RAD_S)]],
		"feet_lever_m": feet_lever_m, "sailor_kg": sailor_kg,
		"leg_k": sailor_kg * omega_leg * omega_leg, "leg_c": 2.0 * sim.sailor_config.leg_damping_ratio * sailor_kg * omega_leg,
	}
	print("STABILITY ", JSON.stringify(line))
	body.position = position
	body.basis = basis
	body.velocity = velocity
	body.angular_velocity = spin
	_water(sim)


## The water's force on the hull where it is now: the buoyancy, the hull's own forces (the planing strips, the
## friction, the rest) and the fin, as the game's step calls them. Returns [the force up, the moment that lifts the
## bow], about the hull's own centre. The clamps that depend on the step are asked at the game's own 1/180 s.
func _water(sim: WindsurferSim) -> PackedFloat64Array:
	var body: SimRigidBody = sim.body
	var sub_dt: float = DT / 3.0
	body.clear_forces()
	sim.buoyancy.apply(body, sim.hull_water, sim.time_s, sim._gravity_ms2, sub_dt)
	sim.hull.compute(body, sim.buoyancy, sim.hull_water, sim.time_s, sim._gravity_ms2, sim.mass_model.total_mass_kg, sub_dt)
	sim.fin.compute(body, sim.water, sim.time_s, sim._water_density_kg_m3, 0.0)
	var force: Vector3 = body._force_sum
	var torque: Vector3 = body.torque_sum()
	body.clear_forces()
	return PackedFloat64Array([force.dot(Vector3.UP), torque.dot(body.starboard_axis())])


## The default open-water simulation, built again on copies with any --board., --fin. or --sim. overrides and the
## gear asked for (as Game/dev/tail_budget.gd does).
func _make_sim() -> WindsurferSim:
	var base: WindsurferSim = WindsurferSim.create_default(false)
	var board: BoardConfig = base.board_config
	var sail: SailConfig = base.sail_config
	var fin: FinConfig = base.fin_config
	if _options.has("gear_board") or _options.has("gear_sail") or _options.has("gear_fin"):
		var gear: GearChoice = GearChoice.from_ids(_options.get("gear_board", ""), _options.get("gear_sail", ""), _options.get("gear_fin", ""))
		board = gear.board_config()
		sail = gear.sail_config()
		fin = gear.fin_config()
	board = board.duplicate() as BoardConfig
	sail = sail.duplicate() as SailConfig
	fin = fin.duplicate() as FinConfig
	var sim_config: SimConfig = base.sim_config.duplicate() as SimConfig
	var sailor: SailorConfig = base.sailor_config.duplicate() as SailorConfig
	_apply_overrides({"board": board, "fin": fin, "sim": sim_config})
	var sim: WindsurferSim = WindsurferSim.new(board, sail, fin, sailor, base.water_config, base.wind_config,
		sim_config, base.wave_set_config)
	sim.air_density_kg_m3 = base.air_density_kg_m3
	return sim


## Sets every --<group>.<field>=<number> option whose group is in `targets`.
func _apply_overrides(targets: Dictionary) -> void:
	for key: String in _options:
		var parts: PackedStringArray = key.split(".", true, 1)
		if parts.size() != 2 or not targets.has(parts[0]):
			continue
		var target: Object = targets[parts[0]]
		if not (parts[1] in target):
			push_error("No field '%s' to override." % key)
			continue
		var current: Variant = target.get(parts[1])
		var number: float = _options[key].to_float()
		target.set(parts[1], (number != 0.0) if current is bool else (int(number) if current is int else number))


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
