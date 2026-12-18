extends SceneTree
## Makes the picture's table of where the sail's flow has let go (res://windsurfer/sail_stall_table.gd)
## from the strip sail's own steady answers (SailStrips, PHYSICS_SPEC.md 2.18), so that every board
## without the strips' arrays (the sail without strips, the game's default, and every LAN puppet)
## draws the stall by height that the strip sail would have in the same wind and at the same angle
## of attack (graphics overhaul, task R2.1; RigFlex uses the table).
##
##   tools/godot.sh --path Game --headless -s res://dev/make_sail_stall_table.gd
##
## Run it again after a change to the strip sail's numbers in sail_default.tres (its sections, stall
## angles, twist spring). test_rig_visuals.gd checks one row against SailStrips, so a stale table
## shows as a red test.
##
## How: as make_sail_twist_table.gd (the same speeds and angles, SailTwistTable.SPEEDS_MS and
## ANGLES_DEG): the default sail's strips stand as in the wind tunnel and each speed is swept from 0
## degrees of attack up, every angle starting from the one before. After SailStrips.steady() each
## strip's stalled share is 1 - attached; the table keeps the mean of the strips in each third of the
## sail's height (STALL_BANDS: the lower, the middle and the upper third, by the strip's middle eta;
## RigFlex.stalled_by_band()).

const OUT_PATH: String = "res://windsurfer/sail_stall_table.gd"
const SAIL_PATH: String = "res://config/sail_default.tres"
## The heights the table keeps: equal shares of the strips' line from the tack to the head.
const STALL_BANDS: int = 3


func _initialize() -> void:
	var config: SailConfig = load(SAIL_PATH) as SailConfig
	var table: PackedFloat64Array = make_table(config)
	_print_table(table)
	var error: Error = _write(table)
	if error != OK:
		push_error("make_sail_stall_table: could not write %s (error %d)." % [OUT_PATH, error])
		quit(1)
		return
	print("make_sail_stall_table: wrote %s (%d speeds x %d angles x %d bands)." % [
		OUT_PATH, SailTwistTable.SPEEDS_MS.size(), SailTwistTable.ANGLES_DEG.size(), STALL_BANDS])
	quit(0)


## The stalled share of each band (0 attached to 1 stalled), row by row of `speeds_ms`, one
## column per angle of SailTwistTable.ANGLES_DEG, the bands of each cell side by side (lower first).
## Also used by the test that checks the table.
static func make_table(config: SailConfig, speeds_ms: Array[float] = SailTwistTable.SPEEDS_MS) -> PackedFloat64Array:
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var table: PackedFloat64Array = PackedFloat64Array()
	table.resize(speeds_ms.size() * angles.size() * STALL_BANDS)
	var strips: SailStrips = SailStrips.new()
	strips.build(config)
	var rig_back_rad: float = deg_to_rad(SailStrips.CURVE_RIG_BACK_DEG)
	for row: int in speeds_ms.size():
		strips.reset()
		for column: int in angles.size():
			strips.steady(deg_to_rad(angles[column]), rig_back_rad, speeds_ms[row], SailTwistTable.AIR_DENSITY_KG_M3,
				SailStrips.CURVE_ROUNDS, SailStrips.CURVE_BLEND)
			var bands: Vector3 = RigFlex.stalled_by_band(strips.attached, strips.eta)
			var at: int = (row * angles.size() + column) * STALL_BANDS
			for band: int in STALL_BANDS:
				table[at + band] = bands[band]
	return table


func _print_table(table: PackedFloat64Array) -> void:
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var header: String = "speed m/s |"
	for angle: float in angles:
		header += " %11.0f" % angle
	print("The stalled share by band (lower/middle/upper third) by angle of attack (columns, degrees):")
	print(header)
	for row: int in SailTwistTable.SPEEDS_MS.size():
		var line: String = "%8.1f  |" % SailTwistTable.SPEEDS_MS[row]
		for column: int in angles.size():
			var at: int = (row * angles.size() + column) * STALL_BANDS
			line += " %3.1f/%3.1f/%3.1f" % [table[at], table[at + 1], table[at + 2]]
		print(line)


func _write(table: PackedFloat64Array) -> Error:
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var lines: PackedStringArray = PackedStringArray()
	lines.append("class_name SailStallTable")
	lines.append("extends RefCounted")
	lines.append("## MADE BY Game/dev/make_sail_stall_table.gd: do not edit by hand, run that script again (its")
	lines.append("## header says when and how). The strip sail's steady stalled share (1 - attached) in the lower,")
	lines.append("## the middle and the upper third of its height (SailStrips, the default 8.0 standing as in the")
	lines.append("## wind tunnel, rig-back %.0f degrees) by wind speed and angle of attack, at SailTwistTable's" % SailStrips.CURVE_RIG_BACK_DEG)
	lines.append("## speeds and angles (its air and mean chord too): the picture's data for every board without the")
	lines.append("## strips' arrays (RigFlex.table_stall_bands()).")
	lines.append("")
	lines.append("## How many bands each cell holds, the lower third first.")
	lines.append("const BANDS: int = %d" % STALL_BANDS)
	lines.append("## The stalled shares: SailTwistTable.SPEEDS_MS rows of SailTwistTable.ANGLES_DEG cells of BANDS values.")
	lines.append("const STALLED: Array[float] = [")
	for row: int in SailTwistTable.SPEEDS_MS.size():
		var parts: PackedStringArray = PackedStringArray()
		for column: int in angles.size():
			var at: int = (row * angles.size() + column) * STALL_BANDS
			for band: int in STALL_BANDS:
				parts.append("%.3f" % table[at + band])
		lines.append("\t%s,  # %.4f m/s" % [", ".join(parts), SailTwistTable.SPEEDS_MS[row]])
	lines.append("]")
	lines.append("")
	var file: FileAccess = FileAccess.open(OUT_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	file.close()
	return OK
