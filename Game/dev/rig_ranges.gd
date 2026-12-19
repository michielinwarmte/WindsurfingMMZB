extends SceneTree
## The rig's drawn quantities in real sailing (graphics overhaul, rule 12 of the plan): the
## beginner's controller sails the game's physics headless, as tools/matrix.sh does, and the rig's
## picture (RigVisuals, with its real models and shaders) is shaped every tick as the game shapes
## it. Prints, per case, the least, the middle and the most of each drawn quantity, so a mapping
## that never leaves its rest value shows.
##
##   tools/godot.sh --path Game --headless -s res://dev/rig_ranges.gd [-- --only=reach,tack]
##
## The cases: a beam reach in gusts at 12, 18 and 24 kt (40 s, the first 10 s left out), the 18 kt
## reach over the default waves (chop), the 18 kt reach with the strip sail on (the picture then
## draws the strips' own twist; the table's twist for the same state is printed beside it), and a
## tack and a gybe at 18 kt (the whole run). The columns: the head's twist (degrees), the masthead
## to leeward (m), the mast to leeward 1.8 m above the boom (m, video 07's check height, R2.0), the
## upper leech's slack (0 to 1, it trembles: eased) and its opening (0 to 1, still: wave 3), the flutter (0 to 1), the belly's depth over the rigged depth, the
## luff's ripple and hollow (0 to 1) and the most stall drawn in any third (0 to 1; R2.1), the
## battens' spread in the flip (the most less the least batten side, 0 steady to 2; R2.2); then the
## apparent wind (m/s), its pressure (Pa), the angle of attack (degrees) and the load, lift over
## area (Pa).

const DT: float = 1.0 / 60.0
## How many columns are printed, and the first of them that is the physics' own (aws, q, alpha,
## load: printed with one decimal).
const COLUMNS: int = 15
const FIRST_PHYSICS_COLUMN: int = 11

var _only: String = ""


## One case: its name, the wind, gusts, waves, the strip sail, its length and what the player's
## keys do (as run_matrix.gd's cases).
class Case:
	var name: String = ""
	var wind_kt: float = 18.0
	var waves: bool = false
	var strips: bool = false
	var seconds: float = 40.0
	var record_from_s: float = 10.0
	var press: String = "none"
	var press_from_s: float = 0.0
	var press_until_s: float = 0.0
	var space_at_s: float = -1.0

	func _init(case_name: String, kt: float, length_s: float, from_s: float) -> void:
		name = case_name
		wind_kt = kt
		seconds = length_s
		record_from_s = from_s


func _cases() -> Array[Case]:
	var cases: Array[Case] = []
	for kt: float in [12.0, 18.0, 24.0]:
		cases.append(Case.new("reach_%d" % int(kt), kt, 40.0, 10.0))
	var chop: Case = Case.new("reach_18_chop", 18.0, 40.0, 10.0)
	chop.waves = true
	cases.append(chop)
	var strips: Case = Case.new("reach_18_strips", 18.0, 40.0, 10.0)
	strips.strips = true
	cases.append(strips)
	var tack: Case = Case.new("tack_18", 18.0, 48.0, 0.0)
	tack.space_at_s = 25.0
	cases.append(tack)
	var gybe: Case = Case.new("gybe_18", 18.0, 45.0, 0.0)
	gybe.press = "steer_left"
	gybe.press_from_s = 25.0
	gybe.press_until_s = 27.0
	gybe.space_at_s = 30.0
	cases.append(gybe)
	return cases


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	print("Rig ranges: least / middle / most over each case (gusts on; reaches from 10 s, manoeuvres the whole run)")
	print("%-16s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-17s | %-14s | %-14s | %-14s | %-14s | falls" % [
		"case", "head twist deg", "mast lee m", "mast 1.8 m lee m", "leech slack", "leech open", "flutter", "belly depth", "luff ripple",
		"luff hollow", "stall (most)", "flip spread", "aws m/s", "q Pa", "alpha deg", "load Pa"])
	for c: Case in _cases():
		if _only != "" and not _wanted(c.name):
			continue
		_run(c)
	quit(0)


func _wanted(case_name: String) -> bool:
	for part: String in _only.split(","):
		if case_name.contains(part):
			return true
	return false


func _run(c: Case) -> void:
	for action: String in ["steer_left", "steer_right", "tack"]:
		Input.action_release(action)
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), c.waves, true)
	sim.sail_config.strip_sail = c.strips
	sim.wind_config.speed_kt = c.wind_kt
	sim.wind_config.gusts_enabled = true
	sim.wind = WindField.new(sim.wind_config)
	sim.set_waves(c.waves)
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config)
	var controls: SimControls = SimControls.new()
	sim.reset(Vector3.ZERO, PI)  # heading South, the wind from the West: a beam reach on starboard
	var rig: RigVisuals = RigVisuals.new()
	root.add_child(rig)
	rig.build(sim.board_config, sim.sail_config, sim.fin_config)

	var columns: Array[PackedFloat64Array] = []
	for i: int in COLUMNS:
		columns.append(PackedFloat64Array())
	var gaps: PackedFloat64Array = PackedFloat64Array()
	var falls: int = 0
	var was_fallen: bool = false
	var space_done: bool = false
	for i: int in int(c.seconds / DT):
		var now_s: float = sim.time_s
		if c.press != "none":
			if now_s >= c.press_from_s and now_s < c.press_until_s:
				Input.action_press(c.press)
			else:
				Input.action_release(c.press)
		if c.space_at_s >= 0.0 and now_s >= c.space_at_s and not space_done:
			Input.action_press("tack")
			space_done = true
		elif space_done:
			Input.action_release("tack")
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		var fallen: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN
		if fallen:
			if not was_fallen:
				falls += 1
			was_fallen = true
			rig.pose_fallen(1.0, float(sim.fall_side))
			continue
		was_fallen = false
		rig.shape_sail(sim.sail, sim.time_s, sim.air_density_kg_m3)
		if sim.time_s < c.record_from_s:
			continue
		var sail: SailModel = sim.sail
		var q_pa: float = 0.5 * sim.air_density_kg_m3 * sail.aws_ms * sail.aws_ms
		var values: Array[float] = [
			rad_to_deg(rig.cloth_value("twist_head_rad")), rig.flex().mast_lee_m,
			rig.mast_lee_at_m(sim.sail_config.boom_height_m + 1.8),
			rig.cloth_value("leech_slack"), rig.cloth_value("leech_open"), rig.cloth_value("flutter"), rig.flex().belly_depth_share,
			rig.cloth_value("luff_ripple"), rig.cloth_value("luff_hollow"),
			maxf(rig.cloth_value("stall_low"), maxf(rig.cloth_value("stall_mid"), rig.cloth_value("stall_high"))),
			_spread_of(rig.batten_sides()), sail.aws_ms, q_pa, rad_to_deg(sail.alpha_rad),
			absf(sail.lift_n) / sim.sail_config.area_m2]
		for k: int in values.size():
			columns[k].append(values[k])
		if c.strips:
			var table_head: float = RigFlex.steady_top_twist_rad(sim.sail_config, sail.aws_ms, sail.alpha_rad, sim.air_density_kg_m3) * RigFlex.head_share(sim.sail_config)
			gaps.append(rad_to_deg(table_head) - values[0])
	rig.queue_free()
	var line: String = "%-16s" % c.name
	for k: int in columns.size():
		line += " | " + _spread(columns[k], 1 if k < 1 or k >= FIRST_PHYSICS_COLUMN else 3)
	print(line + " | %d" % falls)
	if c.strips and not gaps.is_empty():
		var middle: Array[float] = _least_middle_most(gaps)
		print("%-16s   the table's head twist minus the strips' on the same state, degrees: least %.2f, middle %.2f, most %.2f" % [
			"", middle[0], middle[1], middle[2]])
	_print_near(c.name, columns[0], columns[FIRST_PHYSICS_COLUMN + 1], 110.0, 150.0)


## The head twist's mean where the pressure lies in a band (the done-when's "near 130 Pa").
func _print_near(case_name: String, twist: PackedFloat64Array, pressure: PackedFloat64Array, low_pa: float, high_pa: float) -> void:
	var total: float = 0.0
	var count: int = 0
	for i: int in twist.size():
		if pressure[i] >= low_pa and pressure[i] <= high_pa:
			total += twist[i]
			count += 1
	if count > 0:
		print("%-16s   head twist where q is %.0f to %.0f Pa: mean %.1f degrees over %d ticks" % [case_name, low_pa, high_pa, total / count, count])


## The most less the least of the battens' sides: 0 when the belly is all on one side.
func _spread_of(sides: PackedFloat32Array) -> float:
	var least: float = 1.0
	var most: float = -1.0
	for side: float in sides:
		least = minf(least, side)
		most = maxf(most, side)
	return maxf(most - least, 0.0)


func _spread(values: PackedFloat64Array, decimals: int) -> String:
	if values.is_empty():
		return "-".rpad(14)
	var three: Array[float] = _least_middle_most(values)
	if is_nan(three[0]):
		return "n/a".rpad(14)
	var format: String = "%%.%df" % decimals
	return ("%s %s %s" % [format % three[0], format % three[1], format % three[2]]).rpad(14)


func _least_middle_most(values: PackedFloat64Array) -> Array[float]:
	var sorted: PackedFloat64Array = values.duplicate()
	sorted.sort()
	return [sorted[0], sorted[int(sorted.size() / 2.0)], sorted[sorted.size() - 1]]
