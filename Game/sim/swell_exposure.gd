class_name SwellExposure
extends RefCounted
## How much of an ocean swell reaches each part of a sea spot (PHYSICS_SPEC.md 9.20): on a coarse grid
## over the spot's map, for every direction the swell can come from, the share of its energy that
## arrives from the open ocean over water, its directions spread as a real swell's are
## (cos^40((theta - theta0) / 2)), worked out once from the region's bathymetry
## (tools/map/spot_sea.py, the spot's sea.json, "swell_exposure"). Fuerteventura, Sotavento: the
## North Atlantic's N to NW swell 0 (the island is in the way), the trade wind's NE swell about 0.2,
## the ENE 0.47, the E to S about 1.
##
## Also the direction the energy that gets through comes from (9.21, "mean_offset_deg"): where the
## island hides the middle of a swell's spread, only its sides arrive. At Sotavento the trade swell
## from 36 degrees out in the channel arrives from about 70 degrees (the ENE), as the coastal study's
## model finds the waves there (Marrero-Rodriguez et al. 2021: from the ENE and NE).

var cell_m: float = 200.0
var x0_m: float = 0.0
var z0_m: float = 0.0
var columns: int = 0
var rows: int = 0
var direction_step_deg: float = 10.0
## Per direction, the shares (0 to 255) row by row from the north.
var shares: Array[PackedByteArray] = []
## Per direction, the offset (degrees) of the arriving energy's direction from the swell's own, row by
## row from the north (empty when the file has none: then the swell arrives from its own direction).
var mean_offsets: Array[PackedInt32Array] = []


## Reads the exposure from a spot's sea.json; null when the file has none.
static func load_from(json_path: String) -> SwellExposure:
	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not info is Dictionary or not (info as Dictionary).has("swell_exposure"):
		push_error("SwellExposure: no swell_exposure in %s" % json_path)
		return null
	var data: Dictionary = (info as Dictionary)["swell_exposure"]
	var exposure: SwellExposure = SwellExposure.new()
	exposure.cell_m = float(data["cell_m"])
	exposure.x0_m = float(data["x0_m"])
	exposure.z0_m = float(data["z0_m"])
	exposure.columns = int(data["columns"])
	exposure.rows = int(data["rows"])
	exposure.direction_step_deg = float(data["direction_step_deg"])
	for values: Array in data["exposure_255"]:
		exposure.shares.append(PackedByteArray(values))
	if data.has("mean_offset_deg"):
		for values: Array in data["mean_offset_deg"]:
			exposure.mean_offsets.append(PackedInt32Array(values))
	return exposure


## The share (0 to 1) of a swell from from_deg that reaches a game position: between the four nearest
## nodes and the two nearest directions; at the grid's edge the edge's value.
func share_at(x: float, z: float, from_deg: float) -> float:
	var at: float = fposmod(from_deg, 360.0) / direction_step_deg
	var below: int = floori(at) % shares.size()
	var above: int = (below + 1) % shares.size()
	var t: float = at - floorf(at)
	return lerpf(_share_in(shares[below], x, z), _share_in(shares[above], x, z), t)


## The direction (degrees, FROM) the energy of a swell from from_deg that reaches a game position
## comes from: from_deg plus the arriving energy's mean offset there (the offsets of the four nearest
## nodes and the two nearest directions, each weighted by the energy it carries). from_deg itself
## where none arrives, or when the file has no offsets.
func arrival_from_deg(x: float, z: float, from_deg: float) -> float:
	if mean_offsets.is_empty():
		return from_deg
	var at: float = fposmod(from_deg, 360.0) / direction_step_deg
	var below: int = floori(at) % shares.size()
	var above: int = (below + 1) % shares.size()
	var t: float = at - floorf(at)
	# Each table's offsets are from its own direction (the one below from_deg and the one above): turned
	# into offsets from from_deg first.
	var below_shift: float = -t * direction_step_deg
	var above_shift: float = (1.0 - t) * direction_step_deg
	var low: Vector2 = _weighted_offset_in(below, x, z, below_shift) * (1.0 - t)
	var high: Vector2 = _weighted_offset_in(above, x, z, above_shift) * t
	var energy: float = low.x + high.x
	if energy <= 0.0:
		return from_deg
	return from_deg + (low.y + high.y) / energy


func _share_in(values: PackedByteArray, x: float, z: float) -> float:
	var fx: float = clampf((x - x0_m) / cell_m, 0.0, columns - 1.001)
	var fz: float = clampf((z - z0_m) / cell_m, 0.0, rows - 1.001)
	var column: int = int(fx)
	var row: int = int(fz)
	var tx: float = fx - column
	var tz: float = fz - row
	var north: float = lerpf(values[row * columns + column], values[row * columns + column + 1], tx)
	var south: float = lerpf(values[(row + 1) * columns + column], values[(row + 1) * columns + column + 1], tx)
	return lerpf(north, south, tz) / 255.0


## Between the four nearest nodes of one direction's tables: (the energy, the energy times the offset
## plus `shift`, degrees).
func _weighted_offset_in(direction: int, x: float, z: float, shift: float) -> Vector2:
	var fx: float = clampf((x - x0_m) / cell_m, 0.0, columns - 1.001)
	var fz: float = clampf((z - z0_m) / cell_m, 0.0, rows - 1.001)
	var column: int = int(fx)
	var row: int = int(fz)
	var tx: float = fx - column
	var tz: float = fz - row
	var weights: PackedFloat64Array = [(1.0 - tx) * (1.0 - tz), tx * (1.0 - tz), (1.0 - tx) * tz, tx * tz]
	var nodes: PackedInt32Array = [row * columns + column, row * columns + column + 1, (row + 1) * columns + column, (row + 1) * columns + column + 1]
	var result: Vector2 = Vector2.ZERO
	for corner: int in 4:
		var energy: float = weights[corner] * shares[direction][nodes[corner]] / 255.0
		result += Vector2(energy, energy * (mean_offsets[direction][nodes[corner]] + shift))
	return result
