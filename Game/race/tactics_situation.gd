class_name TacticsSituation
extends RefCounted
## The first step of the slalom brain's eyes (SPEC.md 6.1, 6.2): gathers, from the game's race and the
## board's telemetry, the situation record that TacticsObservation.build() turns into the 89 numbers.
## The record is plain numbers in the spec frame (east, north), so the same record can be written as
## JSON and given to the training world (parity test 1, SPEC 12.3). The record's layout is in
## tactics_observation.gd.
##
## The game's (X, Z) becomes (east, north) = (X, -Z); compass bearings, distances and wind angles are the
## same in both. Only the gathering differs between the two worlds; the numbers are made by one function.


## What the board sees now. `card` is the board's card for the reference wind (TacticsCard.record()),
## `driver` the intent driver's state (LearnedSkipper.Driver.record()), `others` the other boards
## (others_of()), `shore` the lake's lookout (null on open water), `penalties` the board's penalties owed
## (RaceRules.penalties(); 0 without the rules).
static func gather(telemetry: Telemetry, race: RaceSim, index: int, wind: WindField, card: Dictionary,
		driver: Dictionary, since_manoeuvre_s: float, in_manoeuvre: bool, others: Dictionary, shore: ShoreLookout,
		penalties: int = 0) -> Dictionary:
	var here: Vector2 = Vector2(telemetry.position.x, telemetry.position.z)
	var ref_from_deg: float = telemetry.wind_from_bearing_deg
	var ref_speed_ms: float = telemetry.tws_10m_kt * SimMath.KNOT_MS
	var wind_ref: Dictionary = {"from_deg": ref_from_deg, "speed_ms": ref_speed_ms}
	# The wind at the board and 150 m up the reference wind from it, without the other sails' shadows.
	var wind_here: Dictionary = local_wind(wind, here, wind_ref)
	var ahead_point: Vector2 = here + Course.direction_of(ref_from_deg) * TacticsObservation.WIND_AHEAD_M
	var wind_ahead: Dictionary = local_wind(wind, ahead_point, wind_ref)

	var steps: Array[RaceStep] = race.steps()
	var start: RaceStep = steps[0]
	var marks: Array = []
	var sides: Array = []
	for step: RaceStep in steps:
		if step.kind != RaceStep.Kind.MARK and step.kind != RaceStep.Kind.GATE:
			continue
		marks.append(to_pair(step.target()))
		match step.side:
			CourseMark.Rounding.PORT:
				sides.append(-1.0)
			CourseMark.Rounding.STARBOARD:
				sides.append(1.0)
			_:
				sides.append(0.0)
	var finish: RaceStep = steps[steps.size() - 1]
	var step_index: int = race.next_step_index(index)
	var in_dir: Vector2 = start.in_dir

	var situation: Dictionary = {
		"t_s": race.clock_s(),
		"self": {
			"p": to_pair(here),
			"heading_deg": telemetry.heading_deg,
			"speed_ms": telemetry.speed_ms,
			"planing": telemetry.is_planing,
			"sailing": telemetry.sailor_state == WindsurferSim.SailorState.SAILING,
			"in_manoeuvre": in_manoeuvre,
			"since_manoeuvre_s": since_manoeuvre_s,
			"started": step_index > 0,
			"ocs": race.is_ocs(index),
			"penalties": penalties,
			"tack": 1.0 if telemetry.twa_deg >= 0.0 else -1.0,
		},
		"driver": driver,
		"wind_ref": wind_ref,
		"wind_here": wind_here,
		"wind_ahead_speed_ms": float(wind_ahead["speed_ms"]),
		"course_axis_deg": race.course.axis_deg,
		"line": {"boat": to_pair(start.points[0]), "pin": to_pair(start.points[1]), "in_dir": [in_dir.x, -in_dir.y]},
		"marks": marks,
		"mark_sides": sides,
		"n_marks": marks.size(),
		"next_mark": clampi(step_index - 1, 0, marks.size()),
		"finish": [to_pair(finish.points[0]), to_pair(finish.points[1])],
		"others": others,
		"shore": {"lake": false, "ahead_m": 0.0, "left_m": 0.0, "right_m": 0.0},
		"card": card,
	}
	# The shore is looked at as far as 30 s of sailing at the yardstick speed (SPEC 6.4).
	if shore != null:
		var look_m: float = TacticsObservation.SHORE_LOOK_S * TacticsObservation.v_ref(situation)
		situation["shore"] = {
			"lake": true,
			"ahead_m": shore.water_ahead_m(here, telemetry.heading_deg, look_m),
			"left_m": shore.water_ahead_m(here, telemetry.heading_deg - 90.0, look_m),
			"right_m": shore.water_ahead_m(here, telemetry.heading_deg + 90.0, look_m),
		}
	return situation


## The other boards for the record. With the judge (RaceRules) every board's heading, speed, tack and
## whether its sail is up are known; without it only where the others are and how they move (game X, Z
## and m/s in X, Z, as set_others() gives them): the heading is then the direction of the motion, the
## tack follows from it and every board is taken to be sailing. Boards the race has not started yet have
## next_mark -1. `blind` leaves the list empty: the skipper sees no one.
static func others_of(race: RaceSim, index: int, rules: RaceRules, positions: PackedVector2Array,
		velocities: PackedVector2Array, ref_from_deg: float, blind: bool) -> Dictionary:
	var found: Dictionary = {"p": [], "heading_deg": [], "speed_ms": [], "sailing": [], "tack": [], "next_mark": [], "present": []}
	if blind:
		return found
	var marks_count: int = 0
	for step: RaceStep in race.steps():
		if step.kind == RaceStep.Kind.MARK or step.kind == RaceStep.Kind.GATE:
			marks_count += 1
	if rules != null:
		for j: int in mini(rules.board_count(), race.board_count()):
			if j == index:
				continue
			var heading_deg: float = rules.board_heading_deg(j)
			_add_other(found, race.board_position(j), heading_deg, rules.board_speed_ms(j), rules.is_sailing(j),
					rules.board_tack(j), _next_mark_of(race, j, marks_count))
		return found
	for k: int in positions.size():
		var velocity: Vector2 = velocities[k] if k < velocities.size() else Vector2.ZERO
		# The motion in the spec frame is (east, north) = (X, -Z).
		var heading_deg: float = TacticsObservation.bearing_of(Vector2(velocity.x, -velocity.y))
		var tack: float = 1.0 if TacticsObservation.wrap180(ref_from_deg - heading_deg) >= 0.0 else -1.0
		_add_other(found, positions[k], heading_deg, velocity.length(), true, tack, -1)
	return found


## The wind at a game point (X, Z) at the height the wind is quoted at, without the other sails'
## shadows: the shadowed wind over the shadow factor (the factor is a number, so this undoes it
## without touching the physics). {from_deg, speed_ms}; the reference wind where there is no field.
static func local_wind(wind: WindField, point: Vector2, fallback: Dictionary) -> Dictionary:
	if wind == null:
		return fallback.duplicate()
	var at: Vector3 = Vector3(point.x, RaceObservation.WIND_PROBE_HEIGHT_M, point.y)
	var flow: Vector3 = wind.velocity_at(at)
	if wind.disturbance != null:
		var factor: float = wind.disturbance.factor_at(at, flow)
		if factor > 1e-3:
			flow /= factor
	var speed_ms: float = Vector2(flow.x, flow.z).length()
	if speed_ms < 1e-3:
		return fallback.duplicate()
	# The air moves along (X, Z); in the spec frame (X, -Z). It comes from the opposite bearing.
	return {"from_deg": TacticsObservation.bearing_of(Vector2(-flow.x, flow.z)), "speed_ms": speed_ms}


## The sea block of the card for a board's simulation (SPEC 3.2): the lake's when it sails a map's wind,
## else chop when the sim has waves, else flat.
static func sea_of(sim: WindsurferSim) -> String:
	if sim != null and sim.wind is MapWindField:
		return "lake"
	if sim != null and sim.has_waves():
		return "chop"
	return "flat"


## A game position as the record's [east, north].
static func to_pair(point: Vector2) -> Array:
	return [point.x, -point.y]


# ---------------------------------------------------------------- inside

static func _add_other(found: Dictionary, position: Vector2, heading_deg: float, speed_ms: float, sailing: bool,
		tack: float, next_mark: int) -> void:
	(found["p"] as Array).append(to_pair(position))
	(found["heading_deg"] as Array).append(heading_deg)
	(found["speed_ms"] as Array).append(speed_ms)
	(found["sailing"] as Array).append(sailing)
	(found["tack"] as Array).append(tack)
	(found["next_mark"] as Array).append(next_mark)
	(found["present"] as Array).append(true)


## The mark board j sails to: its step less the start, or -1 while it has not crossed the start line.
static func _next_mark_of(race: RaceSim, j: int, marks_count: int) -> int:
	var step_index: int = race.next_step_index(j)
	return -1 if step_index <= 0 else mini(step_index - 1, marks_count)
