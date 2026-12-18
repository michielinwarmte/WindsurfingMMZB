extends SceneTree
## Makes the picture's table of the sail's twist (res://windsurfer/sail_twist_table.gd) from the
## strip sail's own steady answers (SailStrips, PHYSICS_SPEC.md 2.18), so that the sail without
## strips (the game's default) is drawn with the twist the strip sail would have in the same wind
## and at the same angle of attack (graphics overhaul, task R1.1; RigFlex uses the table).
##
##   tools/godot.sh --path Game --headless -s res://dev/make_sail_twist_table.gd
##
## Run it again after a change to the strip sail's numbers in sail_default.tres (the twist's
## spring, shape or sections). test_rig_visuals.gd checks one row of the table against SailStrips,
## so a stale table shows as a red test.
##
## How: the default sail's strips stand as in the wind tunnel (rig-back
## SailStrips.CURVE_RIG_BACK_DEG) in an even wind of each speed of SPEEDS_MS, and each speed is
## swept from 0 degrees of angle of attack up through SailStrips.CURVE_ANGLES_DEG, every angle
## starting from the one before (as SailStrips.steady_curves() does). The top batten's twist after
## SailStrips.steady() is the table's value. It prints the table beside the wind tunnel's law
## (twist = 0.097 x angle x wind speed - 2, degrees and m/s; Documentation/reports/sail_strips/
## RESEARCH.md, section 2) and video 07's head twist (about 20 degrees at about 130 Pa).

const OUT_PATH: String = "res://windsurfer/sail_twist_table.gd"
const SAIL_PATH: String = "res://config/sail_default.tres"
## The table's wind speeds, m/s, at the standard air of SailTwistTable.AIR_DENSITY_KG_M3: rows close
## together where sailing happens. The twist grows about in step with the wind speed (the tunnel's
## law), so a table by speed is close to straight between its rows.
const SPEEDS_MS: Array[float] = [0.5, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0, 22.0, 25.0, 30.0]
const AIR_DENSITY_KG_M3: float = 1.225
const ROUNDS: int = SailStrips.CURVE_ROUNDS
const BLEND: float = SailStrips.CURVE_BLEND


func _initialize() -> void:
	var config: SailConfig = load(SAIL_PATH) as SailConfig
	var table: PackedFloat64Array = make_table(config)
	var mean_chord_m: float = config.area_m2 / (config.luff_m * config.strip_axis_share)
	_print_table(table)
	var error: Error = _write(table, mean_chord_m)
	if error != OK:
		push_error("make_sail_twist_table: could not write %s (error %d)." % [OUT_PATH, error])
		quit(1)
		return
	print("make_sail_twist_table: wrote %s (%d speeds x %d angles, mean chord %.4f m)." % [
		OUT_PATH, SPEEDS_MS.size(), SailStrips.CURVE_ANGLES_DEG.size(), mean_chord_m])
	quit(0)


## The top batten's steady twist (degrees) for a sail, row by row of SPEEDS_MS, one column per
## angle of SailStrips.CURVE_ANGLES_DEG. Also used by the test that checks the table.
static func make_table(config: SailConfig, speeds_ms: Array[float] = SPEEDS_MS) -> PackedFloat64Array:
	var angles: Array[float] = SailStrips.CURVE_ANGLES_DEG
	var table: PackedFloat64Array = PackedFloat64Array()
	table.resize(speeds_ms.size() * angles.size())
	var strips: SailStrips = SailStrips.new()
	strips.build(config)
	var rig_back_rad: float = deg_to_rad(SailStrips.CURVE_RIG_BACK_DEG)
	for row: int in speeds_ms.size():
		strips.reset()
		for column: int in angles.size():
			strips.steady(deg_to_rad(angles[column]), rig_back_rad, speeds_ms[row], AIR_DENSITY_KG_M3, ROUNDS, BLEND)
			table[row * angles.size() + column] = rad_to_deg(strips.top_twist_rad)
	return table


func _print_table(table: PackedFloat64Array) -> void:
	var angles: Array[float] = SailStrips.CURVE_ANGLES_DEG
	var header: String = "speed m/s  q Pa  |"
	for angle: float in angles:
		header += " %5.0f" % angle
	print("The top batten's steady twist (degrees) by angle of attack (columns, degrees):")
	print(header)
	for row: int in SPEEDS_MS.size():
		var speed: float = SPEEDS_MS[row]
		var line: String = "%8.1f %6.1f |" % [speed, 0.5 * AIR_DENSITY_KG_M3 * speed * speed]
		for column: int in angles.size():
			line += " %5.1f" % table[row * angles.size() + column]
		print(line)
	print("The wind tunnel's law at the same points (0.097 x angle x speed - 2), up to its 8 m/s and beyond:")
	for speed: float in [4.0, 8.0, 14.6]:
		var line: String = "%8.1f        |" % speed
		for angle: float in angles:
			line += " %5.1f" % (0.097 * angle * speed - 2.0) if angle <= 20.0 else "     -"
		print(line)


func _write(table: PackedFloat64Array, mean_chord_m: float) -> Error:
	var angles: Array[float] = SailStrips.CURVE_ANGLES_DEG
	var lines: PackedStringArray = PackedStringArray()
	lines.append("class_name SailTwistTable")
	lines.append("extends RefCounted")
	lines.append("## MADE BY Game/dev/make_sail_twist_table.gd: do not edit by hand, run that script again (its")
	lines.append("## header says when and how). The strip sail's steady twist of its top batten (SailStrips, the")
	lines.append("## default 8.0 standing as in the wind tunnel, rig-back %.0f degrees) by wind speed and angle of" % SailStrips.CURVE_RIG_BACK_DEG)
	lines.append("## attack: the picture's data for the sail without strips (RigFlex.steady_top_twist_rad()).")
	lines.append("")
	lines.append("## The air the speeds are for, kg/m3.")
	lines.append("const AIR_DENSITY_KG_M3: float = %s" % _number(AIR_DENSITY_KG_M3))
	lines.append("## The table's sail's mean chord (area over the strips' length), m: another sail's twist is read at")
	lines.append("## the pressure times its own mean chord over this (RigFlex.steady_top_twist_rad()).")
	lines.append("const MEAN_CHORD_M: float = %s" % _number(mean_chord_m))
	lines.append("## The rows' wind speeds, m/s.")
	lines.append("const SPEEDS_MS: Array[float] = %s" % _list(PackedFloat64Array(SPEEDS_MS), "%s"))
	lines.append("## The columns' angles of attack, degrees.")
	lines.append("const ANGLES_DEG: Array[float] = %s" % _list(PackedFloat64Array(angles), "%s"))
	lines.append("## The top batten's twist, degrees: SPEEDS_MS rows of ANGLES_DEG columns, the first row first.")
	lines.append("const TOP_TWIST_DEG: Array[float] = [")
	for row: int in SPEEDS_MS.size():
		var parts: PackedStringArray = PackedStringArray()
		for column: int in angles.size():
			parts.append("%.3f" % table[row * angles.size() + column])
		lines.append("\t%s,  # %s m/s" % [", ".join(parts), _number(SPEEDS_MS[row])])
	lines.append("]")
	lines.append("")
	var file: FileAccess = FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	file.close()
	return OK


static func _number(value: float) -> String:
	return "%.4f" % value


static func _list(values: PackedFloat64Array, format: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: float in values:
		parts.append(_number(value) if format == "%s" else format % value)
	return "[" + ", ".join(parts) + "]"
