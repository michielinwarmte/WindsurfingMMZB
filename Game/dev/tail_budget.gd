extends SceneTree
## The tail-lift probe (3 December 2026, Max's research: Documentation/reports/fin_tail/RESEARCH_PLAN.md).
## It changes nothing in the game. It sails one case on a reach and sweeps the sheet in steps, and at each
## step it measures what rocks the board's nose up or down, force by force, about the point where the water
## carries the hull (the centre of the water's push). Max: "when planing the tail of the board lifts up ...
## sheeting fully makes it worse"; "maybe the sail is pushing really hard down".
##
## It runs the game's own WindsurferSim.step and reads each model's force afterwards (the last substep's),
## so it cannot drift from the game the way a copy of the step would.
##
## Two ways to sail each step of the sweep (Max: "first the physics than the control of the physics"; "you
## can test if the autopilot is the problem"):
##   --mode=fixed      the sheet forced to the step's value and the feet's trim press and stance held
##                     (_freeze_the_feet), or the whole weight pressed onto the back strap (--body=back).
##   --mode=autopilot  the sheet forced to the step's value; the sailor's trim by feel free.
##   In both the autopilot keeps steering (rake, rig tilt, lean, back foot's push: logged): a windsurfer
##   left unsteered yawed off within half a second and fell. The body balances the boom's pull and the roll.
## First, both: --settle seconds of the autopilot alone on its own sheet (the row "own").
##
## Run from the repo root (Git Bash):
##   tools/godot.sh --path Game --headless -s res://dev/tail_budget.gd -- --wind=24 --twa=100 --out=<file.csv>
## Options: --wind=18 --twa=100 --water=flat|sea --wave_time_s=0 --mode=fixed|autopilot
##   --body=auto|back (back: the rider's whole weight pressed onto the back strap, Max's stance: "almost
##   all on the back foot") --levels=0.5,0.6,0.7,0.8,0.9,1.0 --settle=30 --hold=8 --measure=5
##   --levels=own (the own sheet held for --hold more seconds) --sweep_substeps=<n> (the physics worked out n times
##   per tick from the sweep on; the settle uses --sim.substeps) --trace=<csv> --trace_every=<ticks> (6)
##   --gradient=1 (the wind changes with height as in the game, --wind is then at 10 m; without it --wind is the wind
##   at the sail)
##   --gear_board= --gear_sail= --gear_fin= (gear page ids; none = the default gear) --tag=<text>
##   and --sailor.<field>= --pilot.<field>= --sail.<field>= --board.<field>= --fin.<field>= --sim.<field>=
## Output: one CSV row per sweep step (--out), and a short table on the screen. Positions are metres
## forward of the tail; a positive pitch moment lifts the bow.

const DT: float = 1.0 / 60.0

## The columns measured at each step, averaged over the step's measuring window.
const COLUMNS: PackedStringArray = [
	"speed", "pitch", "pitch_sd", "trim", "wet_len", "wet_front", "x_push",
	"m_sail", "m_fin", "m_air", "m_windage", "m_sailor_w", "m_hull_w", "m_rig_w", "m_sum",
	"fin_up", "fin_lift", "fin_slip", "fin_bend_tip_mm", "x_fin", "fin_lever",
	"sail_up", "sail_fwd", "sail_side", "x_ce", "z_ce", "air_up",
	"mast_down", "mast_fwd", "x_mast", "harness", "hands_up", "legs_down", "x_feet",
	"feet_pitch", "feet_excess", "x_sailor", "z_sailor", "x_com", "trim_press", "hang_back",
	"heel_lee", "rake", "rig_lean", "sheet", "twa", "planing_lift", "buoyancy", "friction",
]

var _options: Dictionary[String, String] = {}
var _sums: Dictionary[String, float] = {}
var _count: int = 0
var _fell: bool = false
var _fall_kind: String = ""
## Set once the state has blown up (_blown_up); never reset: the case stops.
var _blew_up: bool = false
var _nan: bool = false


func _initialize() -> void:
	_options = _read_user_args()
	var wind_kt: float = _options.get("wind", "18").to_float()
	var twa_deg: float = _options.get("twa", "100").to_float()
	var mode: String = _options.get("mode", "fixed")
	var settle_s: float = _options.get("settle", "30").to_float()
	var hold_s: float = _options.get("hold", "8").to_float()
	var measure_s: float = _options.get("measure", "5").to_float()
	# "up" (the default): from the autopilot's own sheet to fully in, in --steps steps (Max's case: sheeting
	# in). Easing below the own sheet drops the power under a hung-out sailor, who falls in to windward
	# (the smoke runs of 3 Dec), so that is only swept when asked with a list.
	var levels_text: String = _options.get("levels", "up")
	var levels: PackedFloat64Array = PackedFloat64Array() if levels_text == "up" or levels_text == "own" else _number_list(levels_text)

	var scenario: SimScenario = (load("res://dev/scenarios/beam_reach.gd") as GDScript).new()
	scenario.wind_kt = wind_kt
	scenario.pilot.target_twa_deg = twa_deg
	var sim: WindsurferSim = _make_sim()
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	scenario.pilot.sail = sim.sail
	scenario.pilot.sailor = sim.sailor_config
	_apply_overrides({"pilot": scenario.pilot, "sailor": sim.sailor_config, "sail": sim.sail_config})
	# A steady wind (no gradient, gusts or shifts), as the reach check and the pitch budget sail. So --wind is the
	# wind at the sail. --gradient=1 keeps the game's own change of the wind with height: --wind is then the wind at
	# 10 m, as the game's settings and a forecast have it, and the sail (its centre 2 to 3 m up) meets about 0.87 of it
	# (the tail fix, 4 December 2026: Max's gear chart is in forecast winds).
	sim.wind_config.height_gradient_enabled = _options.get("gradient", "0") == "1"
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.set_waves(_options.get("water", "flat") == "sea")
	sim.reset(Vector3.ZERO, deg_to_rad(scenario.start_heading_deg))
	# Another start time puts the board on another part of the same sea (waves only).
	sim.time_s = _options.get("wave_time_s", "0").to_float()
	scenario.setup(sim)

	var rows: Array[String] = []
	var header: String = "tag,mode,body,water,wind_kt,twa_deg,wave_time_s,gear,level,fell,fall_kind,nan,samples," + ",".join(COLUMNS)
	_open_trace()
	var case_text: String = "%s,%s,%s,%s,%.0f,%.0f,%s,%s" % [_options.get("tag", ""), mode, _options.get("body", "auto"),
		_options.get("water", "flat"), wind_kt, twa_deg, _options.get("wave_time_s", "0"), _gear_text()]

	# 1. The autopilot alone on its own sheet; its controls over the last measure_s are the fixed ones.
	var settled: SimControls = SimControls.new()
	settled.sheet = 0.0  # a new SimControls starts at 0.5; here it is a sum
	var settled_count: int = 0
	_reset_sums()
	var steps: int = int(settle_s / DT)
	for i: int in steps:
		scenario.update(sim, DT)
		sim.step(DT, scenario.controls)
		_trace(sim, scenario.controls, i)
		if _blown_up(sim):
			break
		if i >= steps - int(measure_s / DT):
			_sample(sim, scenario.controls)
			settled_count += 1
			_add_controls(settled, scenario.controls)
	rows.append(case_text + ",own," + _row_text())
	_finish_controls(settled, settled_count)
	if levels_text == "up":
		var step_count: int = maxi(_options.get("steps", "4").to_int(), 1)
		for k: int in step_count:
			levels.append(lerpf(settled.sheet, 1.0, float(k + 1) / step_count))
	elif levels_text == "own":
		# The autopilot's own sheet held for one more step of --hold seconds (the time-step research: with
		# --sweep_substeps the calculation's step changes while everything else stays).
		levels.append(settled.sheet)
	# --sweep_substeps=<n>: from here on the physics is worked out n times per tick (the settle used --sim.substeps).
	if _options.has("sweep_substeps"):
		sim.sim_config.substeps = maxi(_options["sweep_substeps"].to_int(), 1)

	# 2. The sweep. In both modes the autopilot keeps steering (the rake, the rig's tilt, the lean, the back
	# foot's push): without it the board yawed off within half a second and fell (3 Dec smoke runs; a
	# windsurfer cannot hold a line without constant small steering, in the game or on the water). The sheet
	# is forced to the step's value in both. The fixed mode also holds the feet's trim press and the stance
	# where they are (or presses the whole weight onto the back strap, --body=back).
	if mode == "fixed":
		_freeze_the_feet(sim)
		if _options.get("body", "auto") == "back":
			scenario.controls.feet_pitch_press = 1.0
	var step_index: int = steps
	# The sheet moves to each step's value at a sailor's pace, not in a jump (a jump from the settled
	# sheet dropped the power at once and the hung-out sailor fell: the smoke run of 3 Dec).
	var sheet_now: float = settled.sheet
	var sheet_rate: float = _options.get("sheet_rate", "0.05").to_float()
	for level: float in levels:
		if _blew_up:
			break
		_reset_sums()
		var level_steps: int = int(hold_s / DT)
		for i: int in level_steps:
			sheet_now = move_toward(sheet_now, level, sheet_rate * DT)
			step_index += 1
			scenario.update(sim, DT)
			scenario.controls.sheet = sheet_now
			if mode == "fixed" and _options.get("body", "auto") == "back":
				scenario.controls.feet_pitch_press = 1.0
			sim.step(DT, scenario.controls)
			_trace(sim, scenario.controls, step_index)
			if _blown_up(sim):
				break
			if i >= level_steps - int(measure_s / DT):
				_sample(sim, scenario.controls)
		rows.append(case_text + ",%.2f," % level + _row_text())
		if _blew_up:
			break

	_write(header, rows)
	if _trace_file != null:
		_trace_file.close()
	print(header)
	for row: String in rows:
		print(row)
	print("TAIL_BUDGET_OK")
	quit(0)


## True once the board's state is no longer finite (a numerical blow-up: an infinite spin, seen on race gear in
## waves at 24-30 kt with the old fin too, sim_rigid_body.gd integrate). The case stops there, marked nan,
## instead of crawling on with a warning every step until the pool's timeout (3 Dec night, blocks 1 and 3).
func _blown_up(sim: WindsurferSim) -> bool:
	var spin: float = sim.body.angular_velocity.length()
	var blown: bool = is_nan(spin) or is_inf(spin) or is_nan(sim.body.position.y) or is_inf(sim.body.position.y)
	if blown:
		_nan = true
		_blew_up = true
	return blown


## The fixed mode's sailor: the feet's trim press held where it is and the stance held (SailorConfig's rates
## are copied every tick, so this takes at once). The press normally sits at its reach (trim_press_max_m
## times the planing share), so the reach is lifted out of the way, or a dip in the planing share snaps the
## weight forward and holds it there (3 Dec smoke run). The body still balances the boom's pull (the
## hang-back): SimControls.freeze_fore_aft froze that too, a statue whose feet cannot hold the pull, and it
## fell off. The anti-porpoise pitch reflex stays on unless --pitch_reflex=0.
func _freeze_the_feet(sim: WindsurferSim) -> void:
	sim.sailor_config.trim_press_rate_ms = 0.0
	sim.sailor_config.trim_press_release_ms = 0.0
	sim.sailor_config.trim_press_max_m = 5.0
	sim.sailor_config.stance_rate_per_s = 0.0
	if _options.get("pitch_reflex", "1") == "0":
		sim.sailor_config.pitch_reflex_m_per_rad_s = 0.0


# --- The trace: the telemetry row ten times a second (--trace=<file.csv>) ---------------------------

var _trace_file: FileAccess = null
## A trace row every this many ticks (--trace_every=, 6 = ten rows a second; 1 = every tick).
var _trace_every: int = 6


func _open_trace() -> void:
	var path: String = _options.get("trace", "")
	if path == "":
		return
	_trace_every = maxi(_options.get("trace_every", "6").to_int(), 1)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	_trace_file = FileAccess.open(path, FileAccess.WRITE)
	if _trace_file != null:
		_trace_file.store_line(Telemetry.csv_header() + ",ctl_sheet,ctl_rake,ctl_lean,ctl_rig_tilt,ctl_back_foot,trim_press_m,hang_back_m")


func _trace(sim: WindsurferSim, controls: SimControls, step_index: int) -> void:
	if _trace_file == null or step_index % _trace_every != 0:
		return
	_trace_file.store_line(sim.telemetry.to_csv_row() + ",%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f" % [controls.sheet, controls.rake,
		controls.lean, controls.rig_tilt, controls.back_foot_push, sim.trim_press_m, sim.hang_back_m])


func _reset_sums() -> void:
	_sums.clear()
	for key: String in COLUMNS:
		_sums[key] = 0.0
	_sums["pitch_sq"] = 0.0
	_count = 0
	_fell = false
	_fall_kind = ""
	_nan = false


## One sample after a step: every force's pitch moment about the water's push, and the numbers behind it.
func _sample(sim: WindsurferSim, controls: SimControls) -> void:
	var t: Telemetry = sim.telemetry
	if sim.sailor_state != WindsurferSim.SailorState.SAILING:
		if not _fell:
			_fall_kind = sim.fall_kind
		_fell = true
		return
	if is_nan(t.speed_ms) or is_nan(t.pitch_deg):
		_nan = true
		return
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
	var m_sail: float = (sim.sail.ce_world - push).cross(sail_force).dot(pitch_axis)
	var m_fin: float = (sim.fin.cop_world - push).cross(sim.fin.force_world).dot(pitch_axis)
	# The air under the board: its moment about the hull's centre of mass, moved to the push.
	var m_air: float = sim.air_pitch_nm + (body.position - push).cross(sim.air_force_world).dot(pitch_axis)
	var m_windage: float = (sim.sailor.position - push).cross(sim.windage_force_world).dot(pitch_axis)
	var m_sailor_w: float = (sim.sailor.position - push).cross(Vector3(0.0, -g * sim.sailor.mass_kg, 0.0)).dot(pitch_axis)
	var m_hull_w: float = (body.position - push).cross(Vector3(0.0, -g * sim._hull_mass_kg, 0.0)).dot(pitch_axis)
	var m_rig_w: float = (rig_com - push).cross(Vector3(0.0, -g * sim._rig_mass_kg, 0.0)).dot(pitch_axis)
	var tack: float = signf(t.twa_deg) if t.twa_deg != 0.0 else 1.0
	var x_push: float = _from_tail(sim, push)
	var x_fin: float = _from_tail(sim, sim.fin.cop_world)
	_add("speed", t.speed_ms)
	_add("pitch", t.pitch_deg)
	_sums["pitch_sq"] += t.pitch_deg * t.pitch_deg
	_add("trim", t.trim_deg)
	_add("wet_len", hull.wetted_length_m)
	_add("wet_front", hull.wetted_aft_m + hull.wetted_length_m)
	_add("x_push", x_push)
	_add("m_sail", m_sail)
	_add("m_fin", m_fin)
	_add("m_air", m_air)
	_add("m_windage", m_windage)
	_add("m_sailor_w", m_sailor_w)
	_add("m_hull_w", m_hull_w)
	_add("m_rig_w", m_rig_w)
	_add("m_sum", m_sail + m_fin + m_air + m_windage + m_sailor_w + m_hull_w + m_rig_w)
	_add("fin_up", sim.fin.force_world.dot(Vector3.UP))
	_add("fin_lift", sim.fin.lift_n)
	_add("fin_slip", absf(rad_to_deg(sim.fin.slip_rad)))
	_add("fin_bend_tip_mm", sim.fin.bend_tip_m * 1000.0)
	_add("x_fin", x_fin)
	_add("fin_lever", x_push - x_fin)
	_add("sail_up", sail_force.dot(up))
	_add("sail_fwd", sail_force.dot(forward))
	_add("sail_side", absf(sail_force.dot(pitch_axis)))
	_add("x_ce", _from_tail(sim, sim.sail.ce_world))
	_add("z_ce", _height(sim, sim.sail.ce_world))
	_add("air_up", sim.air_force_world.dot(Vector3.UP))
	_add("mast_down", -sim.mast_foot_force_world.dot(up))
	_add("mast_fwd", sim.mast_foot_force_world.dot(forward))
	_add("x_mast", _from_tail(sim, sim.rig.foot_world))
	_add("harness", sim.harness_tension_n)
	_add("hands_up", sim.hand_force_world.dot(up))
	_add("legs_down", sim.leg_force_world.dot(up))
	_add("x_feet", _from_tail(sim, body.point_world(sim.feet_body)))
	_add("feet_pitch", sim.feet_moment_world.dot(pitch_axis))
	_add("feet_excess", sim.feet_pitch_excess_nm)
	_add("x_sailor", _from_tail(sim, sim.sailor.position))
	_add("z_sailor", _height(sim, sim.sailor.position))
	_add("x_com", _from_tail(sim, system_com))
	_add("trim_press", sim.trim_press_m)
	_add("hang_back", sim.hang_back_m)
	# The heel as the leeward rail down (positive) or the windward rail down (negative).
	_add("heel_lee", -t.heel_deg * tack)
	_add("rake", controls.rake)
	_add("rig_lean", rad_to_deg(sim._rig_lean_now_rad))
	_add("sheet", controls.sheet)
	_add("twa", absf(t.twa_deg))
	_add("planing_lift", hull.planing_lift_n)
	_add("buoyancy", sim.buoyancy.buoyancy_force_n)
	_add("friction", hull.friction_n)
	_count += 1


func _add(key: String, value: float) -> void:
	_sums[key] += value


## The means of the measuring window as CSV text (fell, nan, samples, then the columns).
func _row_text() -> String:
	var n: float = float(maxi(_count, 1))
	var parts: PackedStringArray = PackedStringArray()
	parts.append("1" if _fell else "0")
	parts.append(_fall_kind.replace(",", ";"))
	parts.append("1" if _nan else "0")
	parts.append(str(_count))
	var mean_pitch: float = _sums["pitch"] / n
	for key: String in COLUMNS:
		var value: float = _sums[key] / n
		if key == "pitch_sd":
			value = sqrt(maxf(_sums["pitch_sq"] / n - mean_pitch * mean_pitch, 0.0))
		parts.append("%.4f" % value)
	return ",".join(parts)


func _add_controls(sum: SimControls, c: SimControls) -> void:
	sum.sheet += c.sheet
	sum.rake += c.rake
	sum.lean += c.lean
	sum.rig_tilt += c.rig_tilt
	sum.back_foot_push += c.back_foot_push
	sum.feet_roll_press += c.feet_roll_press
	sum.feet_pitch_press += c.feet_pitch_press


func _finish_controls(sum: SimControls, count: int) -> void:
	var n: float = float(maxi(count, 1))
	sum.sheet /= n
	sum.rake /= n
	sum.lean /= n
	sum.rig_tilt /= n
	sum.back_foot_push /= n
	sum.feet_roll_press /= n
	sum.feet_pitch_press /= n


## Metres forward of the tail along the hull, of a world point.
func _from_tail(sim: WindsurferSim, point: Vector3) -> float:
	var local: Vector3 = sim.body.to_body(point - sim.body.origin_world())
	return 0.5 * sim.board_config.length_m - local.z


## Metres up from the bottom of the hull, of a world point.
func _height(sim: WindsurferSim, point: Vector3) -> float:
	var local: Vector3 = sim.body.to_body(point - sim.body.origin_world())
	return local.y + 0.5 * sim.board_config.thickness_m


func _gear_text() -> String:
	var ids: PackedStringArray = PackedStringArray()
	for key: String in ["gear_board", "gear_sail", "gear_fin"]:
		if _options.has(key):
			ids.append(_options[key])
	return "default" if ids.is_empty() else "+".join(ids)


## The simulation: the default gear, or the gear page's items (--gear_board/--gear_sail/--gear_fin), built
## on copies with any --board. --fin. --sim. override, so what the constructor builds (the buoyancy grid, the
## fin's beam) has the overridden shape too.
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


## Sets every --<group>.<field>=<number> option whose group is in `targets` (as run_reach.gd does).
func _apply_overrides(targets: Dictionary) -> bool:
	var changed: bool = false
	for key: String in _options:
		var parts: PackedStringArray = key.split(".", true, 1)
		if parts.size() != 2 or not targets.has(parts[0]):
			continue
		var target: Object = targets[parts[0]]
		if not (parts[1] in target):
			push_error("No field '%s' to override." % key)
			continue
		var current: Variant = target.get(parts[1])
		if current is Vector3:
			var xyz: PackedStringArray = _options[key].split(",")
			if xyz.size() != 3:
				push_error("'%s' needs x,y,z." % key)
				continue
			target.set(parts[1], Vector3(xyz[0].to_float(), xyz[1].to_float(), xyz[2].to_float()))
			changed = true
			continue
		var number: float = _options[key].to_float()
		target.set(parts[1], (number != 0.0) if current is bool else (int(number) if current is int else number))
		changed = true
	return changed


func _write(header: String, rows: Array[String]) -> void:
	var path: String = _options.get("out", "")
	if path == "":
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return
	file.store_line(header)
	for row: String in rows:
		file.store_line(row)
	file.close()


func _number_list(text: String) -> PackedFloat64Array:
	var numbers: PackedFloat64Array = PackedFloat64Array()
	for part: String in text.split(",", false):
		numbers.append(part.to_float())
	return numbers


func _read_user_args() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			options[parts[0]] = parts[1]
	return options
