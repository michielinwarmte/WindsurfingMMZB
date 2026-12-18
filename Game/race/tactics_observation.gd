class_name TacticsObservation
extends RefCounted
## What the slalom brain sees (slalom-spec-1, observation-v1: SPEC.md section 6, 89 numbers) and what
## it chooses from (section 7: eight intents). The brain file's names and version are checked against
## this file when a brain is loaded (BrainLoader), so a brain is only ever sailed with the numbers it
## was trained on.
##
## Two steps, in the game and in the training world (the fork, tools/sail_env/sail_env/windsurf/obs.py):
## first a SITUATION is gathered, a record of plain numbers in the spec frame (TacticsSituation does
## that in the game), then build(situation) turns it into the 89 numbers. This file is the second step
## and nothing else: no node, no physics, no randomness, so a test can feed it a hand-made situation
## and check every number, and the parity test can feed the same situation to both worlds.
##
## The spec frame (SPEC 1.1): positions (east, north) in metres, compass bearings in degrees, the wind
## by the bearing it comes FROM, the wind angle positive when the wind comes from starboard. The
## game's (X, Z) is (east, -north); distances, bearings and wind angles are the same numbers.
##
## The situation record, a Dictionary (angles in degrees, positions as [east, north]; flags may be
## true/false or 1/0):
##   t_s                      the race clock, negative before the gun
##   self                     p, heading_deg, speed_ms, planing, sailing, in_manoeuvre,
##                            since_manoeuvre_s, started, ocs, penalties, tack (+1 starboard, -1 port)
##   driver                   wanted_off_deg, gybe_pending, holding, may_gybe
##   wind_ref                 from_deg, speed_ms: the reference wind R of the race (SPEC 1.4)
##   wind_here                from_deg, speed_ms: the wind at the board without the other sails' shadows
##   wind_ahead_speed_ms      the same wind's speed 150 m up the reference wind from the board
##   course_axis_deg          the course's wind axis, for the judge's "windward"
##   line                     boat, pin, in_dir: the start line (in_dir: the way it is crossed)
##   marks, mark_sides, n_marks   the rounding marks in order (a gate: its middle, side 0)
##   next_mark                the first mark not rounded (n_marks when all are)
##   finish                   [end, end] of the finish line
##   others                   p, heading_deg, speed_ms, sailing, tack, next_mark, present: one entry in
##                            each list per other board (next_mark -1: not started yet)
##   shore                    lake, ahead_m, left_m, right_m (lake false on open water)
##   card                     twa_grid, polar_fast5, k_v, delta_deg, gybe_cost_s, t90_s,
##                            gybe_radius_m, gybe_fall_share, replane_s, gybe_duration_s
## The persona and pressure inputs (70 to 76) are held at 0 in this version.

## The version of the contract. A brain only loads against the version it was trained on.
const SPEC_VERSION: String = "slalom-spec-1"
## How many numbers an observation has.
const SIZE: int = 89
## How many other boards are seen, and how many numbers each has.
const NEIGHBOURS: int = 5
const NEIGHBOUR_WIDTH: int = 8
## Where the first neighbour's numbers start.
const NEIGHBOUR_FIRST: int = 30

## The eight intents of the brain's output, in order (SPEC 7.1): the brain's action names.
enum Intent { HOLD, HEAD_UP_5, HEAD_UP_15, BEAR_AWAY_5, BEAR_AWAY_15, GYBE_NOW, HOLD_BACK, FULL_POWER }
const INTENT_NAMES: PackedStringArray = [
	"hold", "head_up_5", "head_up_15", "bear_away_5", "bear_away_15", "gybe_now", "hold_back", "full_power",
]

## One name per number, in order (SPEC 6.3, the second column). They go into the brain file.
const NAMES: PackedStringArray = [
	"speed_share", "twa_sin", "twa_cos", "planing", "in_manoeuvre", "since_manoeuvre", "countdown",
	"line_margin_s", "over_line", "line_place", "line_bias", "started", "ocs",
	"next_time_s", "next_bearing_sin", "next_bearing_cos", "next_side", "next_out_twa", "after_time_s",
	"marks_left", "in_zone",
	"shift_sin", "shift_cos", "wind_share", "gust_ahead", "dirty_air",
	"card_gybe_cost_s", "card_t90_s", "card_radius", "card_fall_share",
	"nb1_present", "nb1_forward", "nb1_right", "nb1_heading_sin", "nb1_heading_cos", "nb1_speed_share", "nb1_right_of_way", "nb1_shadows_me",
	"nb2_present", "nb2_forward", "nb2_right", "nb2_heading_sin", "nb2_heading_cos", "nb2_speed_share", "nb2_right_of_way", "nb2_shadows_me",
	"nb3_present", "nb3_forward", "nb3_right", "nb3_heading_sin", "nb3_heading_cos", "nb3_speed_share", "nb3_right_of_way", "nb3_shadows_me",
	"nb4_present", "nb4_forward", "nb4_right", "nb4_heading_sin", "nb4_heading_cos", "nb4_speed_share", "nb4_right_of_way", "nb4_shadows_me",
	"nb5_present", "nb5_forward", "nb5_right", "nb5_heading_sin", "nb5_heading_cos", "nb5_speed_share", "nb5_right_of_way", "nb5_shadows_me",
	"persona_nerve", "persona_aggression", "persona_start_spot", "persona_pressure_response",
	"pressure_place", "pressure_gap_s", "pressure_race_left",
	"polar_up_5", "polar_up_15", "polar_down_5", "polar_down_15",
	"shore_ahead", "shore_left", "shore_right",
	"penalty_owed", "penalty_turning", "wanted_off", "holding", "may_gybe",
]

## The knot, as the game has it (SPEC 1.2).
const KNOT_MS: float = SimMath.KNOT_MS
## The yardstick speed is at least this, m/s (SPEC 3.3); the speed "here" at least this (SPEC 3.3).
const V_REF_LEAST_MS: float = 3.0
const V_HERE_LEAST_MS: float = 1.0
## The wind is sampled this far up the reference wind for "gust ahead" (SPEC 6.2).
const WIND_AHEAD_M: float = 150.0
## The card's winds (kt): the first and the step. The card gives a polar at each of five winds.
const CARD_FIRST_KT: float = 14.0
const CARD_STEP_KT: float = 4.0
## The polar is zero below this angle and reaches the card's first angle at the second (SPEC 3.2).
const POLAR_ZERO_BELOW_DEG: float = 30.0
const POLAR_FIRST_DEG: float = 40.0
## How wide the "just above" and "just below" steps of the polar's shape are (inputs 77 to 80), degrees.
const POLAR_STEP_NEAR_DEG: float = 5.0
const POLAR_STEP_FAR_DEG: float = 15.0
## The shore is looked at this many seconds of sailing ahead (SPEC 6.4).
const SHORE_LOOK_S: float = 30.0
## A shadow is looked for only when the apparent wind of the casting sail is at least this, m/s.
const SHADOW_LEAST_WIND_MS: float = 0.1
## How many marks make "marks_left" 1, and the other scales of SPEC 6.3.
const MARKS_SCALE: float = 7.0
const COUNTDOWN_SCALE_S: float = 60.0
const LINE_MARGIN_SCALE_S: float = 30.0
const OVER_LINE_SCALE_M: float = 50.0
const LINE_BIAS_SCALE_DEG: float = 15.0
const NEXT_TIME_SCALE_S: float = 60.0
const GYBE_COST_SCALE_S: float = 10.0
const T90_SCALE_S: float = 30.0
const GYBE_RADIUS_SCALE_V_REF: float = 5.0
const FALL_SHARE_SCALE: float = 10.0
const NEIGHBOUR_DISTANCE_SCALE_V_REF: float = 10.0
const WANTED_OFF_SCALE_DEG: float = 30.0
const LN10: float = 2.302585092994046

static var _shadow: WindShadowConfig = null


## The names of the numbers, in order.
static func names() -> PackedStringArray:
	return NAMES


## The 89 numbers of a situation (SPEC 6.3), as 64-bit floats. The brain's network takes them as
## 32-bit floats (to_float32()).
static func build(sit: Dictionary) -> PackedFloat64Array:
	var me: Dictionary = sit["self"]
	var driver: Dictionary = sit["driver"]
	var card: Dictionary = sit["card"]
	var shore: Dictionary = sit["shore"]
	var t_s: float = float(sit["t_s"])
	var p: Vector2 = vec(me["p"])
	var heading_deg: float = float(me["heading_deg"])
	var speed_ms: float = float(me["speed_ms"])
	var wind_ref: Dictionary = sit["wind_ref"]
	var wind_here: Dictionary = sit["wind_here"]
	var ref_from_deg: float = float(wind_ref["from_deg"])
	var ref_speed_ms: float = float(wind_ref["speed_ms"])
	var here_from_deg: float = float(wind_here["from_deg"])
	var here_speed_ms: float = float(wind_here["speed_ms"])
	var started: bool = _flag(me["started"])
	var forward: Vector2 = dir_of(heading_deg)
	var right: Vector2 = dir_of(heading_deg + 90.0)
	var yardstick: float = v_ref(sit)

	# The wind shadows on this board (input 25 and each neighbour's 7th number), and the speed the
	# board's polar gives here, in the wind it feels.
	var deficits: PackedFloat64Array = shadow_deficits(sit)
	var total_deficit: float = 0.0
	for deficit: float in deficits:
		total_deficit += deficit
	var dirty: float = 1.0 - minf(total_deficit, _shadow_numbers().most_deficit)
	var twa_here_deg: float = absf(wrap180(here_from_deg - heading_deg))
	var v_here: float = maxf(polar_fast(card, twa_here_deg, here_speed_ms * dirty), V_HERE_LEAST_MS)
	var twa_deg: float = wrap180(ref_from_deg - heading_deg)

	# The start line (7 to 10).
	var line: Dictionary = line_frame(sit["line"])
	var d_hat: Vector2 = line["d_hat"]
	var line_length: float = line["length"]
	var n_hat: Vector2 = line["n_hat"]
	var along: Vector2 = p - vec(sit["line"]["pin"])
	var over_m: float = along.dot(n_hat)
	var s_m: float = along.dot(d_hat)
	var cross_speed: float = forward.dot(n_hat)
	var crossing: Vector2 = p + forward * (-over_m / (cross_speed if absf(cross_speed) >= 1e-6 else 1e-6))
	var place: float = s_m / line_length
	if over_m < 0.0 and cross_speed > 0.05:
		place = (crossing - vec(sit["line"]["pin"])).dot(d_hat) / line_length
	var sigma: float = 1.0 if n_hat.dot(dir_of(ref_from_deg + 90.0)) >= 0.0 else -1.0
	var bias_deg: float = wrap180(bearing_of(d_hat) - ref_from_deg) * sigma
	var line_time_s: float = t_line_s(sit, yardstick)

	# The next mark and the leg after it (13 to 20). After the last mark: the finish line.
	var marks: Array = sit["marks"]
	var count: int = int(sit["n_marks"])
	var next_index: int = int(sit["next_mark"])
	var has_mark: bool = next_index < count and not marks.is_empty()
	var finish: Array = sit["finish"]
	var finish_a: Vector2 = vec(finish[0])
	var finish_b: Vector2 = vec(finish[1])
	var finish_middle: Vector2 = 0.5 * (finish_a + finish_b)
	var mark: Vector2 = finish_middle
	var after: Vector2 = finish_middle
	var side: float = 0.0
	if has_mark:
		mark = vec(marks[mini(next_index, marks.size() - 1)])
		side = float(sit["mark_sides"][mini(next_index, marks.size() - 1)])
		if next_index + 1 < count:
			after = vec(marks[mini(next_index + 1, marks.size() - 1)])
	var target: Vector2 = mark
	if not has_mark:
		var line_vec: Vector2 = finish_b - finish_a
		var share: float = clampf((p - finish_a).dot(line_vec) / maxf(line_vec.dot(line_vec), 1e-9), 0.0, 1.0)
		target = finish_a + line_vec * share
	var to_target: Vector2 = target - p
	var target_m: float = to_target.length()
	var target_rel_deg: float = wrap180(bearing_of(to_target) - heading_deg)

	var out: PackedFloat64Array = PackedFloat64Array()
	# Itself (0 to 12).
	out.append(clampf(speed_ms / v_here, 0.0, 2.0))
	out.append(sin(deg_to_rad(twa_deg)))
	out.append(cos(deg_to_rad(twa_deg)))
	out.append(_one(_flag(me["planing"])))
	out.append(_one(_flag(me["in_manoeuvre"])))
	out.append(clampf(float(me["since_manoeuvre_s"]) / maxf(float(card["replane_s"]), 1e-3), 0.0, 2.0))
	out.append(clampf(-t_s / COUNTDOWN_SCALE_S, -1.0, 2.0))
	out.append(0.0 if started else clampf((line_time_s - maxf(-t_s, 0.0)) / LINE_MARGIN_SCALE_S, -2.0, 2.0))
	out.append(0.0 if started else clampf(over_m / OVER_LINE_SCALE_M, -2.0, 2.0))
	out.append(0.0 if started else clampf(place, -1.0, 2.0))
	out.append(0.0 if started else clampf(bias_deg / LINE_BIAS_SCALE_DEG, -2.0, 2.0))
	out.append(_one(started))
	out.append(_one(_flag(me["ocs"])))
	# The next mark and the one after it (13 to 20).
	out.append(clampf(target_m / yardstick / NEXT_TIME_SCALE_S, 0.0, 2.0))
	out.append(sin(deg_to_rad(target_rel_deg)))
	out.append(cos(deg_to_rad(target_rel_deg)))
	out.append(side)
	out.append(wrap180(ref_from_deg - bearing_of(after - mark)) / 180.0 if has_mark else 0.0)
	out.append(clampf((after - mark).length() / yardstick / NEXT_TIME_SCALE_S, 0.0, 2.0) if has_mark else 0.0)
	out.append(clampf(float(count - next_index) / MARKS_SCALE, 0.0, 1.0))
	out.append(_one(has_mark and target_m <= RaceRules.ZONE_M))
	# The wind (21 to 25).
	var shift_deg: float = wrap180(here_from_deg - ref_from_deg)
	out.append(sin(deg_to_rad(shift_deg)))
	out.append(cos(deg_to_rad(shift_deg)))
	out.append(clampf(here_speed_ms / ref_speed_ms, 0.0, 2.0))
	out.append(clampf(float(sit["wind_ahead_speed_ms"]) / ref_speed_ms, 0.0, 2.0))
	out.append(dirty)
	# The board's card (26 to 29).
	out.append(clampf(float(card["gybe_cost_s"]) / GYBE_COST_SCALE_S, 0.0, 2.0))
	out.append(clampf(float(card["t90_s"]) / T90_SCALE_S, 0.0, 2.0))
	out.append(clampf(float(card["gybe_radius_m"]) / (yardstick * GYBE_RADIUS_SCALE_V_REF), 0.0, 2.0))
	out.append(clampf(float(card["gybe_fall_share"]) * FALL_SHARE_SCALE, 0.0, 2.0))
	# The five nearest other boards (30 to 69).
	_append_neighbours(out, sit, p, heading_deg, forward, right, yardstick, deficits)
	# The persona and pressure inputs are held at 0 in this version (70 to 76).
	for k: int in 7:
		out.append(0.0)
	# The shape of the polar round the angle the board sails (77 to 80).
	var felt_ms: float = here_speed_ms * dirty
	out.append(_polar_share(card, maxf(twa_here_deg - POLAR_STEP_NEAR_DEG, 0.0), felt_ms, v_here))
	out.append(_polar_share(card, maxf(twa_here_deg - POLAR_STEP_FAR_DEG, 0.0), felt_ms, v_here))
	out.append(_polar_share(card, minf(twa_here_deg + POLAR_STEP_NEAR_DEG, 180.0), felt_ms, v_here))
	out.append(_polar_share(card, minf(twa_here_deg + POLAR_STEP_FAR_DEG, 180.0), felt_ms, v_here))
	# The shore (81 to 83): seconds of sailing to it, 1 on open water.
	var lake: bool = _flag(shore["lake"])
	for key: String in ["ahead_m", "left_m", "right_m"]:
		out.append(clampf(float(shore[key]) / yardstick / SHORE_LOOK_S, 0.0, 1.0) if lake else 1.0)
	# The penalty and the driver (84 to 88).
	out.append(_one(int(me["penalties"]) > 0))
	out.append(0.0)  # a penalty turn under way: not in this version (SPEC 7.4)
	var sequence: bool = _flag(me["in_manoeuvre"]) or _flag(driver["gybe_pending"])
	var angle_now: float = on_tack_angle(twa_deg, float(me["tack"]))
	out.append(0.0 if sequence else clampf((float(driver["wanted_off_deg"]) - angle_now) / WANTED_OFF_SCALE_DEG, -2.0, 2.0))
	out.append(_one(_flag(driver["holding"])))
	out.append(_one(_flag(driver["may_gybe"])))
	assert(out.size() == SIZE, "TacticsObservation: %d numbers instead of %d" % [out.size(), SIZE])
	return out


## The numbers as the brain's network takes them.
static func to_float32(numbers: PackedFloat64Array) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(numbers.size())
	for i: int in numbers.size():
		result[i] = numbers[i]
	return result


# ---------------------------------------------------------------- the helpers of SPEC 3.3 and 6.4

## The yardstick for every time and distance input (SPEC 3.3): the planing-first polar at the angle
## of the leg the board is on, in the reference wind, at least 3 m/s. The leg is from the start line's
## middle to mark 1 before mark 1 is rounded, then from the last mark rounded to the next target (a
## mark, or the finish line's middle).
static func v_ref(sit: Dictionary) -> float:
	var next_index: int = int(sit["next_mark"])
	var count: int = int(sit["n_marks"])
	var marks: Array = sit["marks"]
	var line: Dictionary = sit["line"]
	var from: Vector2 = 0.5 * (vec(line["boat"]) + vec(line["pin"]))
	if next_index > 0 and not marks.is_empty():
		from = vec(marks[mini(next_index - 1, marks.size() - 1)])
	var finish: Array = sit["finish"]
	var to: Vector2 = 0.5 * (vec(finish[0]) + vec(finish[1]))
	if next_index < count and not marks.is_empty():
		to = vec(marks[mini(next_index, marks.size() - 1)])
	var wind_ref: Dictionary = sit["wind_ref"]
	var leg_deg: float = absf(wrap180(float(wind_ref["from_deg"]) - bearing_of(to - from)))
	return maxf(polar_fast(sit["card"], leg_deg, float(wind_ref["speed_ms"])), V_REF_LEAST_MS)


## The board's planing-first polar at an angle off the wind and a wind speed (SPEC 3.2, 9.4): the
## card's five winds interpolated at the wind, then the angle (zero below 30 degrees, a straight rise to
## the value at 40, linear between the card's angles, the last value beyond the last angle).
static func polar_fast(card: Dictionary, angle_deg: float, wind_ms: float) -> float:
	var grid: Array = card["twa_grid"]
	var five: Array = card["polar_fast5"]
	var position: float = (clampf(wind_ms / KNOT_MS, CARD_FIRST_KT, CARD_FIRST_KT + CARD_STEP_KT * (five.size() - 1)) - CARD_FIRST_KT) / CARD_STEP_KT
	var low: int = clampi(floori(position), 0, five.size() - 2)
	var share: float = position - float(low)
	var a: float = clampf(absf(angle_deg) - float(card["delta_deg"]), 0.0, 180.0)
	var edge: float = clampf(a, float(grid[0]), float(grid[grid.size() - 1]))
	# Between the two grid angles the angle falls in.
	var last_angle: int = grid.size() - 1
	var k: int = 0
	while k < last_angle - 1 and edge > float(grid[k + 1]):
		k += 1
	var span: float = float(grid[k + 1]) - float(grid[k])
	var along: float = (edge - float(grid[k])) / span if span > 0.0 else 0.0
	var at_low: float = (1.0 - share) * float(five[low][k]) + share * float(five[low + 1][k])
	var at_high: float = (1.0 - share) * float(five[low][k + 1]) + share * float(five[low + 1][k + 1])
	var inside: float = (1.0 - along) * at_low + along * at_high
	return float(card["k_v"]) * inside * clampf((a - POLAR_ZERO_BELOW_DEG) / (POLAR_FIRST_DEG - POLAR_ZERO_BELOW_DEG), 0.0, 1.0)


## The start line's frame (SPEC 6.4): d_hat from the pin to the boat, its length, and n_hat square to it
## on the course side (the side the line is crossed toward).
static func line_frame(line: Dictionary) -> Dictionary:
	var boat: Vector2 = vec(line["boat"])
	var pin: Vector2 = vec(line["pin"])
	var along: Vector2 = boat - pin
	var length: float = maxf(along.length(), 1e-6)
	var d_hat: Vector2 = along / length
	var normal: Vector2 = dir_of(bearing_of(d_hat) + 90.0)
	var n_hat: Vector2 = normal if normal.dot(vec(line["in_dir"])) >= 0.0 else -normal
	return {"d_hat": d_hat, "length": length, "n_hat": n_hat}


## An estimate of the time to the start line, seconds (SPEC 6.4): straight lines, no beat. Its only
## duty is to be the same in both worlds and in the reward's potential.
static func t_line_s(sit: Dictionary, yardstick: float) -> float:
	var me: Dictionary = sit["self"]
	if _flag(me["started"]):
		return 0.0
	var card: Dictionary = sit["card"]
	var frame: Dictionary = line_frame(sit["line"])
	var along: Vector2 = vec(me["p"]) - vec(sit["line"]["pin"])
	var over_m: float = along.dot(frame["n_hat"])
	var s_m: float = along.dot(frame["d_hat"])
	var beyond_m: float = maxf(maxf(0.0, -s_m), s_m - float(frame["length"]))
	var lag_s: float = (float(card["t90_s"]) / LN10) * (1.0 - clampf(float(me["speed_ms"]) / yardstick, 0.0, 1.0))
	if over_m < 0.0:
		return sqrt(over_m * over_m + beyond_m * beyond_m) / yardstick + lag_s
	return (2.0 * over_m + beyond_m) / yardstick + 2.0 * float(card["gybe_duration_s"]) + lag_s


## The angle off the wind on the tack the board is on (SPEC 4.4): the wind angle times the tack, plus
## 360 past dead downwind (by the lee), as LearnedSkipper.steer_toward_twa() reads it.
static func on_tack_angle(twa_deg: float, tack: float) -> float:
	var angle: float = twa_deg * tack
	if angle < -90.0:
		angle += 360.0
	return angle


## How much of the wind each other board's shadow takes at this board (SPEC 4.7), a number of the
## wind each (0 to 0.075), one per other board. The shadow is a straight cone along each sail's
## apparent wind; the game's real shadows (a trail) are not used here, so both worlds agree.
static func shadow_deficits(sit: Dictionary) -> PackedFloat64Array:
	var others: Dictionary = sit["others"]
	var positions: Array = others["p"]
	var result: PackedFloat64Array = PackedFloat64Array()
	var config: WindShadowConfig = _shadow_numbers()
	var p: Vector2 = vec(sit["self"]["p"])
	var wind_ref: Dictionary = sit["wind_ref"]
	var air: Vector2 = float(wind_ref["speed_ms"]) * dir_of(float(wind_ref["from_deg"]) + 180.0)
	var tan_spread: float = tan(deg_to_rad(config.spread_deg))
	for j: int in positions.size():
		result.append(0.0)
		if not _flag(_of(others, "present", j, 1)) or not _flag(_of(others, "sailing", j, 1)):
			continue
		var heading_deg: float = float(others["heading_deg"][j])
		var apparent: Vector2 = air - float(others["speed_ms"][j]) * dir_of(heading_deg)
		if apparent.length() < SHADOW_LEAST_WIND_MS:
			continue
		var apparent_deg: float = bearing_of(apparent)
		var toward_stern: float = wrap180(heading_deg + 180.0 - apparent_deg)
		var axis_deg: float = apparent_deg + signf(toward_stern) * minf(config.stern_bend_deg, absf(toward_stern))
		var rel: Vector2 = p - vec(positions[j])
		var down_m: float = rel.dot(dir_of(axis_deg))
		var side_m: float = absf(rel.dot(dir_of(axis_deg + 90.0)))
		if down_m <= 0.0 or down_m >= config.length_m:
			continue
		var width_m: float = config.half_width_m + down_m * tan_spread
		if side_m >= width_m:
			continue
		var strength: float = 1.0
		if down_m > config.full_until_m:
			strength = 1.0 - (down_m - config.full_until_m) / (config.length_m - config.full_until_m)
		var share: float = side_m / width_m
		result[j] = config.deficit * strength * (1.0 - share * share)
	return result


## Whether this board must keep clear of other board j by the rules as they stand now, at any distance
## apart (SPEC 5.6; RaceRules.who_keeps_clear()): port keeps clear of starboard; on the same tack,
## overlapped, the windward board keeps clear, and not overlapped the board clear astern keeps clear;
## and at a mark both sail to, within the zone, the outside board (rule 18: the one further from the mark).
static func must_keep_clear(sit: Dictionary, j: int) -> bool:
	var me: Dictionary = sit["self"]
	var others: Dictionary = sit["others"]
	if not _flag(me["sailing"]) or not _flag(_of(others, "sailing", j, 1)):
		return false
	var my_tack: float = float(me["tack"])
	var their_tack: float = float(others["tack"][j])
	if (my_tack >= 0.0) != (their_tack >= 0.0):
		return my_tack < 0.0
	var mine: Vector2 = vec(me["p"])
	var theirs: Vector2 = vec(others["p"][j])
	var hull_m: float = RaceRules.HULL_M
	var me_astern: bool = (mine - theirs).dot(dir_of(float(others["heading_deg"][j]))) < -hull_m
	var they_astern: bool = (theirs - mine).dot(dir_of(float(me["heading_deg"]))) < -hull_m
	if me_astern or they_astern:
		# Not overlapped: the board clear astern keeps clear (rule 12; two boards sailing away from each
		# other are each astern of the other's heading line, and RaceRules says the first one keeps clear).
		return me_astern
	var mark: Vector2 = _shared_mark(sit, j)
	if mark.is_finite() and mine.distance_to(mark) <= RaceRules.ZONE_M and theirs.distance_to(mark) <= RaceRules.ZONE_M:
		return mine.distance_to(mark) > theirs.distance_to(mark)
	return (mine - theirs).dot(dir_of(float(sit["course_axis_deg"]))) > 0.0


# ---------------------------------------------------------------- small things

static func wrap180(angle_deg: float) -> float:
	return fposmod(angle_deg + 180.0, 360.0) - 180.0


## The unit vector (east, north) of a compass bearing.
static func dir_of(bearing_deg: float) -> Vector2:
	var radians: float = deg_to_rad(bearing_deg)
	return Vector2(sin(radians), cos(radians))


## The compass bearing of a vector (east, north), 0 to 360.
static func bearing_of(v: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(v.x, v.y)), 360.0)


## A position record [east, north] as a vector.
static func vec(pair: Variant) -> Vector2:
	var list: Array = pair
	return Vector2(float(list[0]), float(list[1]))


## The shadow's numbers (the game's default file, read once).
static func _shadow_numbers() -> WindShadowConfig:
	if _shadow == null:
		_shadow = load("res://config/wind_shadow_default.tres") as WindShadowConfig
	return _shadow


static func _flag(value: Variant) -> bool:
	return bool(value)


static func _one(flag: bool) -> float:
	return 1.0 if flag else 0.0


## An entry of the others' lists, or a default when the list is missing.
static func _of(others: Dictionary, key: String, j: int, default: Variant) -> Variant:
	if not others.has(key):
		return default
	var list: Array = others[key]
	return list[j] if j < list.size() else default


## The polar at an angle over the polar here, 0 to 2 (inputs 77 to 80).
static func _polar_share(card: Dictionary, angle_deg: float, wind_ms: float, v_here: float) -> float:
	return clampf(polar_fast(card, angle_deg, wind_ms) / v_here, 0.0, 2.0)


## The mark both this board and board j sail to, as a point, when it is a rounding mark (not a gate)
## and both have started; Vector2.INF otherwise.
static func _shared_mark(sit: Dictionary, j: int) -> Vector2:
	var me: Dictionary = sit["self"]
	var others: Dictionary = sit["others"]
	if not _flag(me["started"]) or not others.has("next_mark"):
		return Vector2.INF
	var theirs: int = int(others["next_mark"][j])
	var count: int = int(sit["n_marks"])
	if theirs < 0 or theirs != int(sit["next_mark"]) or theirs >= count:
		return Vector2.INF
	if float(sit["mark_sides"][theirs]) == 0.0:
		return Vector2.INF
	return vec(sit["marks"][theirs])


## The five nearest other boards, eight numbers each (30 to 69): nearest first, centre to centre, ties
## by the lower index; fewer boards: zeros.
static func _append_neighbours(out: PackedFloat64Array, sit: Dictionary, p: Vector2, heading_deg: float,
		forward: Vector2, right: Vector2, yardstick: float, deficits: PackedFloat64Array) -> void:
	var others: Dictionary = sit["others"]
	var positions: Array = others["p"]
	var order: Array[int] = []
	for j: int in positions.size():
		if _flag(_of(others, "present", j, 1)):
			order.append(j)
	order.sort_custom(func(a: int, b: int) -> bool:
		var da: float = p.distance_to(vec(positions[a]))
		var db: float = p.distance_to(vec(positions[b]))
		return da < db or (da == db and a < b))
	var config: WindShadowConfig = _shadow_numbers()
	for slot: int in NEIGHBOURS:
		if slot >= order.size():
			for k: int in NEIGHBOUR_WIDTH:
				out.append(0.0)
			continue
		var j: int = order[slot]
		var offset: Vector2 = vec(positions[j]) - p
		var turn_deg: float = wrap180(float(others["heading_deg"][j]) - heading_deg)
		out.append(1.0)
		out.append(clampf(offset.dot(forward) / yardstick / NEIGHBOUR_DISTANCE_SCALE_V_REF, -2.0, 2.0))
		out.append(clampf(offset.dot(right) / yardstick / NEIGHBOUR_DISTANCE_SCALE_V_REF, -2.0, 2.0))
		out.append(sin(deg_to_rad(turn_deg)))
		out.append(cos(deg_to_rad(turn_deg)))
		out.append(clampf(float(others["speed_ms"][j]) / yardstick, 0.0, 2.0))
		out.append(_one(must_keep_clear(sit, j)))
		out.append(clampf(deficits[j] / config.deficit, 0.0, 1.0))
