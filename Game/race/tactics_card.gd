class_name TacticsCard
extends RefCounted
## The board card as the game reads it (slalom-spec-1, SPEC.md section 3): the measured speeds and
## gybe numbers of the default board in Game/config/board_card.json. Only what the brain's inputs
## use is read here: the planing-first polar (every speed target of the inputs) and the five
## numbers of inputs 5 and 26 to 29 (replane time, gybe cost, 90 % time, gybe radius, fall share)
## plus the gybe's duration (the time to the line).
##
## The fork (tools/sail_env/sail_env/windsurf/card.py) fills the gaps of the card before it uses it,
## and the game must give the brain the same numbers, so this class does the same two things:
##  1. in the chop and lake seas the replane time (the only noisy number the inputs use) is the median
##     over the sea's five winds (the card of 18 December 2026 is provisional: those blocks are noisy);
##  2. a number the card does not have (null) is the median of the same number over the other winds of
##     the same sea, else over every block.
## If the card is measured again and the fork's rules change, this file must change with them: parity
## test 1 (SPEC 12.3) shows it.

const PATH: String = "res://config/board_card.json"
const FORMAT: String = "windsurfing-board-card-1"
const SEAS: PackedStringArray = ["flat", "chop", "lake"]
## The winds of the card's blocks, knots: the first and the step (the blocks are 4 kt apart).
const FIRST_WIND_KT: float = 14.0
const WIND_STEP_KT: float = 4.0
const WIND_BLOCKS: int = 5
const ANGLES: int = 18
## The seas whose timing numbers are noisy in the provisional card (smoothed by their median).
const NOISY_SEAS: PackedStringArray = ["chop", "lake"]
## The gybe's duration is at least this, seconds (the fork's own floor).
const LEAST_GYBE_S: float = 0.5

## The card's angles, degrees (18 of them).
var twa_grid: PackedFloat64Array = PackedFloat64Array()
## For each sea, its five blocks (14 to 30 kt) with the gaps filled.
var _blocks: Dictionary[String, Array] = {}

static var _default: TacticsCard = null
static var _tried: bool = false


## The card the game ships with (read once). Null, with one error, when the file is missing or broken.
static func default() -> TacticsCard:
	if _default == null and not _tried:
		_tried = true
		_default = load_file(PATH)
	return _default


## A card from a file; null (with an error) if it cannot be read or is not a card.
static func load_file(path: String) -> TacticsCard:
	if not FileAccess.file_exists(path):
		push_error("TacticsCard: no board card at %s." % path)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("TacticsCard: %s is not a board card (not a JSON object)." % path)
		return null
	return from_dict(parsed)


## A card from its dictionary (SPEC 3.1); null (with an error) if it breaks the schema.
static func from_dict(data: Dictionary) -> TacticsCard:
	if str(data.get("format", "")) != FORMAT:
		push_error("TacticsCard: the card's format is '%s', not %s." % [str(data.get("format", "")), FORMAT])
		return null
	var grid: Array = data.get("twa_deg", [])
	if grid.size() != ANGLES:
		push_error("TacticsCard: twa_deg must have %d angles." % ANGLES)
		return null
	var card: TacticsCard = TacticsCard.new()
	for angle: Variant in grid:
		card.twa_grid.append(float(angle))
	# Each sea's five blocks, in the order of the winds.
	var source: Array = data.get("blocks", [])
	for sea: String in SEAS:
		var list: Array = []
		for k: int in WIND_BLOCKS:
			var found: Dictionary = {}
			for entry: Variant in source:
				var block: Dictionary = entry
				if str(block.get("sea", "")) == sea and is_equal_approx(float(block.get("wind_kt", -1.0)), FIRST_WIND_KT + WIND_STEP_KT * k):
					found = block.duplicate(true)
			if found.is_empty():
				push_error("TacticsCard: no block for %s at %.0f kt." % [sea, FIRST_WIND_KT + WIND_STEP_KT * k])
				return null
			var polar: Array = found.get("polar_fast_ms", [])
			if polar.size() != ANGLES:
				push_error("TacticsCard: %s %.0f kt: polar_fast_ms needs %d numbers." % [sea, FIRST_WIND_KT + WIND_STEP_KT * k, ANGLES])
				return null
			if not found.get("gybe") is Dictionary:
				push_error("TacticsCard: %s %.0f kt has no gybe block." % [sea, FIRST_WIND_KT + WIND_STEP_KT * k])
				return null
			list.append(found)
		card._blocks[sea] = list
	card._fill()
	return card


## The card's numbers for the situation record (obs.py's `card`): the sea's polar at every one of the
## card's winds, and the five numbers at the reference wind, all as measured (the draw factors of the
## fork's training are 1 in the game).
func record(sea: String, reference_wind_ms: float) -> Dictionary:
	var blocks: Array = _blocks.get(sea, _blocks["chop"])
	var polars: Array = []
	for block: Dictionary in blocks:
		var row: Array = []
		for value: Variant in block["polar_fast_ms"]:
			row.append(float(value))
		polars.append(row)
	var grid: Array = []
	for angle: float in twa_grid:
		grid.append(angle)
	return {
		"twa_grid": grid,
		"polar_fast5": polars,
		"k_v": 1.0,
		"delta_deg": 0.0,
		"gybe_cost_s": _at_wind(blocks, "gybe", "cost_s", reference_wind_ms),
		"t90_s": _at_wind(blocks, "", "t90_from_slow_s", reference_wind_ms),
		"gybe_radius_m": _at_wind(blocks, "gybe", "radius_m", reference_wind_ms),
		"gybe_fall_share": minf(_at_wind(blocks, "gybe", "fall_share", reference_wind_ms), 1.0),
		"replane_s": _at_wind(blocks, "", "replane_s", reference_wind_ms),
		"gybe_duration_s": maxf(_at_wind(blocks, "gybe", "duration_s", reference_wind_ms), LEAST_GYBE_S),
	}


# ---------------------------------------------------------------- inside

## The number `name` (of the block, or of its gybe block when `group` is "gybe") at a wind, linear
## between the two nearest blocks; the first block below 14 kt and the last above 30 kt.
func _at_wind(blocks: Array, group: String, name: String, wind_ms: float) -> float:
	var position: float = (clampf(wind_ms / SimMath.KNOT_MS, FIRST_WIND_KT, FIRST_WIND_KT + WIND_STEP_KT * (WIND_BLOCKS - 1)) - FIRST_WIND_KT) / WIND_STEP_KT
	var low: int = clampi(floori(position), 0, WIND_BLOCKS - 2)
	var share: float = position - float(low)
	var a: float = _value(blocks[low], group, name)
	var b: float = _value(blocks[low + 1], group, name)
	return (1.0 - share) * a + share * b


static func _value(block: Dictionary, group: String, name: String) -> float:
	var source: Dictionary = block if group.is_empty() else block[group]
	return float(source[name])


## The two rules of the class's header, for the numbers the inputs use.
func _fill() -> void:
	for sea: String in SEAS:
		var blocks: Array = _blocks[sea]
		if NOISY_SEAS.has(sea):
			var middle: float = _median_of(blocks, "", "replane_s")
			for block: Dictionary in blocks:
				block["replane_s"] = middle
		for block: Dictionary in blocks:
			_fill_null(block, "", "t90_from_slow_s", blocks)
			_fill_null(block, "", "replane_s", blocks)
			for name: String in ["duration_s", "radius_m", "fall_share", "cost_s"]:
				_fill_null(block, "gybe", name, blocks)


## A null number of a block: the median over the sea's blocks, else over every block of the card.
func _fill_null(block: Dictionary, group: String, name: String, sea_blocks: Array) -> void:
	var target: Dictionary = block if group.is_empty() else block["gybe"]
	if target.get(name) != null:
		return
	var middle: float = _median_of(sea_blocks, group, name)
	if is_nan(middle):
		var every: Array = []
		for sea: String in SEAS:
			every.append_array(_blocks[sea])
		middle = _median_of(every, group, name)
	target[name] = middle if not is_nan(middle) else 0.0


## The median of a number over some blocks, ignoring the nulls; NAN when there is none.
static func _median_of(blocks: Array, group: String, name: String) -> float:
	var values: PackedFloat64Array = PackedFloat64Array()
	for block: Dictionary in blocks:
		var source: Dictionary = block if group.is_empty() else block["gybe"]
		if source.get(name) != null:
			values.append(float(source[name]))
	if values.is_empty():
		return NAN
	values.sort()
	var count: int = values.size()
	var half: int = count >> 1
	if count % 2 == 1:
		return values[half]
	return 0.5 * (values[half - 1] + values[half])
