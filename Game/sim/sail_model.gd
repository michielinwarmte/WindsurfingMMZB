class_name SailModel
extends RefCounted
## The sail: apparent wind, angle of attack, lift and drag, and the point on the rig where
## the force acts (PHYSICS_SPEC.md sections 1 and 2). A two-dimensional model in the
## horizontal plane: the rig stands vertically over the water and the force is horizontal.
##
## The sail side (which side of the board the boom is on) follows the wind with a little
## hysteresis, as a real sail does (section 2.14). The player steers the board through the
## wind to tack; nothing flips the sail by hand.
##
## Boards on threads (F1 no_wait): reading a field of another object, as config.area_m2 or
## rig.basis, takes a global engine lock, and boards stepped side by side on worker threads
## wait for each other there; calling a method of it does not. So compute() reads the rig once
## at its top and uses copies of the config's numbers kept in this model's own fields, taken by
## copy_config(): when the model is made and at the start of every tick (WindsurferSim.step).
## The config is never changed inside a tick, so the copies are the config's numbers. The
## coefficient curves (lift_coefficient(), drag_coefficient()) still read the config itself:
## the autopilot asks them too, from the main thread, outside the simulation's ticks.

var config: SailConfig

## The config's numbers that compute() uses (copy_config()).
var _area_m2: float = 0.0
var _luff_m: float = 0.0
var _boom_m: float = 0.0
var _mast_foot_local: Vector3 = Vector3.ZERO
var _ce_height_fraction: float = 0.0
var _ce_boom_fraction: float = 0.0
var _sheet_angle_in_deg: float = 0.0
var _sheet_angle_out_deg: float = 0.0
var _side_hysteresis_deg: float = 0.0
var _alpha_luff_deg: float = 0.0
var _boom_across_max_deg: float = 0.0
var _min_apparent_wind_ms: float = 0.0
var _twist_pressure_pa: float = 0.0
var _twist_min_factor: float = 0.0
var _twist_peak_share: float = 0.0
var _twist_ce_drop: float = 0.0
var _boom_square_to_mast: bool = false
# The strip sail (SailConfig, "Strip sail"): the switch, the strips with their flow's states,
# what they were cut for, and the steady curves the autopilot asks for.
var _strip_on: bool = false
var _boom_front_aft_m: float = 0.0
var _strips: SailStrips = null
var _strip_area_m2: float = 0.0
var _strip_luff_m: float = 0.0
var _strip_count: int = 0
var _strip_curves: PackedFloat64Array = PackedFloat64Array()
var _backwind_efficiency: float = 1.0

## +1 = boom and clew on the starboard side (port tack), -1 = boom on the port side
## (starboard tack). Starts on starboard tack.
var sail_side: int = -1

# Results of the last compute().
var rake_rad: float = 0.0
## Sideways lean of the mast, positive = mast top toward starboard (the rig tips toward the sailor).
var rig_lean_rad: float = 0.0
var sheet_angle_rad: float = 0.0
var alpha_rad: float = 0.0
var cl: float = 0.0
var cd: float = 0.0
var lift_n: float = 0.0
var drag_n: float = 0.0
var force_world: Vector3 = Vector3.ZERO
var drive_n: float = 0.0
var side_force_n: float = 0.0
var ce_local: Vector3 = Vector3.ZERO
var ce_world: Vector3 = Vector3.ZERO
## Unit vector along the boom from the mast, body axes (toward the clew).
var boom_direction_local: Vector3 = Vector3.BACK
var is_luffing: bool = false
## The wind is on the sail's leeward face: the sail has inverted and pushes the other way.
var is_backwinded: bool = false
## The share of the rigid sail's lift the twisted sail keeps in this wind (twist_factor()):
## 1 in a breath of wind, falling as the top twists open.
var twist_share: float = 1.0
## The strip sail's top batten twist under load (rad); 0 with the strip sail off.
var strip_top_twist_rad: float = 0.0
var apparent_wind_world: Vector3 = Vector3.ZERO
var aws_ms: float = 0.0
var awa_rad: float = 0.0
var true_wind_at_ce_world: Vector3 = Vector3.ZERO
## Torque of the sail force about the centre of mass, in body axes (z = heeling).
var torque_body: Vector3 = Vector3.ZERO


func _init(sail_config: SailConfig) -> void:
	config = sail_config
	copy_config()


## Copies the config's numbers that compute() uses into this model's own (see the note at the
## top).
func copy_config() -> void:
	_area_m2 = config.area_m2
	_luff_m = config.luff_m
	_boom_m = config.boom_m
	_mast_foot_local = config.mast_foot_local
	_ce_height_fraction = config.ce_height_fraction
	_ce_boom_fraction = config.ce_boom_fraction
	_sheet_angle_in_deg = config.sheet_angle_in_deg
	_sheet_angle_out_deg = config.sheet_angle_out_deg
	_side_hysteresis_deg = config.side_hysteresis_deg
	_alpha_luff_deg = config.alpha_luff_deg
	_boom_across_max_deg = config.boom_across_max_deg
	_min_apparent_wind_ms = config.min_apparent_wind_ms
	_twist_pressure_pa = config.twist_pressure_pa
	_twist_min_factor = config.twist_min_factor
	_twist_peak_share = config.twist_peak_share
	_twist_ce_drop = config.twist_ce_drop
	_boom_square_to_mast = config.boom_square_to_mast
	_strip_on = config.strip_sail
	if _strip_on:
		_backwind_efficiency = config.backwind_efficiency
		# The strips are cut once, and again when the sail's size or their number changes.
		if _strips == null or _strip_area_m2 != _area_m2 or _strip_luff_m != _luff_m or _strip_count != config.strip_count:
			_strip_area_m2 = _area_m2
			_strip_luff_m = _luff_m
			_strip_count = config.strip_count
			_strips = SailStrips.new()
			_strips.build(config)
			_strip_curves = SailStrips.steady_curves(config)
		_boom_front_aft_m = _strips.luff_aft_at(config.boom_height_m)
	else:
		_boom_front_aft_m = 0.0


## Where the boom's front end (the mast at the boom's height) lies along the boom, measured from
## the line the sail's force point is measured from (m). The sail without strips: 0, its force
## point and the boom both start on the mast's line. The strip sail: its strips lie along the
## straight line from the tack to the head, which is the game's mast line, and the real mast
## bows ahead of that line (SailStrips.luff_aft_at()): negative, 0.24 m at the default boom.
## The sim measures the rider's hands along the boom from here.
func boom_front_aft_m() -> float:
	return _boom_front_aft_m


## Puts the sail on the leeward side of a given apparent wind angle, keeping the current
## side when the wind is within the hysteresis band of dead ahead or dead astern.
func update_side(apparent_wind_angle_rad: float) -> void:
	var band: float = deg_to_rad(_side_hysteresis_deg)
	var magnitude: float = absf(apparent_wind_angle_rad)
	if magnitude < band or magnitude > PI - band:
		return
	sail_side = -1 if apparent_wind_angle_rad > 0.0 else 1


## Forces the side (used when the simulation is reset facing a known wind).
func set_side_for_wind(apparent_wind_angle_rad: float) -> void:
	sail_side = -1 if apparent_wind_angle_rad >= 0.0 else 1


## Computes the sail force for the rig's state: force_world at ce_world. It is not applied
## here: the simulation carries it into the hull at the mast foot and into the sailor at the
## hands (WindsurferSim._apply_rig_forces). torque_body is its torque about the hull's
## centre of mass, in the rig's axes, for reference. The rig frame says where the mast foot
## is, which way the rig points (the axes the sailor holds it in) and how it moves.
## held_side: 0 lets the wind decide which side the sail is on; +1 or -1 is the sailor
## holding the rig on that side (through a tack, until they flip it).
## dt: the time since the last call (s), for the strip sail's flow, which remembers (0: a
## substep of the default tick).
func compute(rig: RigFrame, wind: WindField, sheet: float, rake: float, rho_air: float, rig_lean: float = 0.0, boom_across: float = 0.0, held_side: int = 0, dt: float = 0.0) -> void:
	# The hull's centre of mass, read once (see the note at the top); the rig's axes are asked
	# through its methods (rig.to_body() and so on), which hand no Basis over.
	var rig_position: Vector3 = rig.position
	rake_rad = clampf(rake, -1.0, 1.0) * config.max_rake_rad()
	rig_lean_rad = rig_lean
	# The boom angle on the sail's side; pushed across the centreline it goes negative.
	sheet_angle_rad = lerpf(deg_to_rad(_sheet_angle_out_deg), deg_to_rad(_sheet_angle_in_deg), clampf(sheet, 0.0, 1.0)) \
		- clampf(boom_across, 0.0, 1.0) * deg_to_rad(_boom_across_max_deg)

	# The apparent wind is sampled where the sail is. The side decision uses the point
	# on the mast, which does not depend on the side; the chord offset is added after.
	var ce_height: float = _ce_height_fraction * _luff_m
	var mast_point_local: Vector3 = _mast_foot_local + mast_direction() * ce_height
	var mast_point_world: Vector3 = rig.point_world(mast_point_local)
	true_wind_at_ce_world = wind.velocity_at(mast_point_world)
	var apparent_at_mast: Vector3 = true_wind_at_ce_world - rig.point_velocity(mast_point_world)
	var apparent_h: Vector3 = SimMath.horizontal(apparent_at_mast)
	if held_side != 0:
		sail_side = held_side
	elif apparent_h.length() >= _min_apparent_wind_ms:
		update_side(rig.wind_angle_rad(-apparent_h))

	# Boom direction and the centre of effort (section 2.2 and 2.13), in body axes.
	var chord_local: Vector3 = Vector3(sail_side * sin(sheet_angle_rad), 0.0, cos(sheet_angle_rad))
	boom_direction_local = boom_direction(chord_local)
	ce_local = mast_point_local + boom_direction_local * (_ce_boom_fraction * _boom_m)
	ce_world = rig.point_world(ce_local)

	apparent_wind_world = wind.velocity_at(ce_world) - rig.point_velocity(ce_world)
	var w: Vector3 = SimMath.horizontal(apparent_wind_world)
	aws_ms = w.length()
	if aws_ms < _min_apparent_wind_ms:
		_clear_forces()
		return
	awa_rad = rig.wind_angle_rad(-w)

	# Everything else happens in the horizontal "heading frame": f = bow, r = starboard.
	# A board standing on its nose or tail has no heading frame; then there is no sail force.
	var f: Vector3 = SimMath.horizontal(rig.forward())
	if f.length() < 0.1:
		_clear_forces()
		return
	f = f.normalized()
	var r: Vector3 = f.cross(Vector3.UP)
	var w_hat: Vector3 = w / aws_ms
	var from_hat: Vector3 = -w_hat
	# Unit normal to the chord pointing away from the sail side (toward the windward side):
	# the face the wind should hit. Body axes: (-sail_side * cos, 0, +sin) with z aft, so in
	# the heading frame the aft part is -f. (PHYSICS_SPEC.md 2.2 wrote the x sign wrongly for
	# the boom on the starboard side; the mirror-symmetry test caught it.)
	var n0: Vector3 = r * (-sail_side * cos(sheet_angle_rad)) - f * sin(sheet_angle_rad)
	var sin_alpha: float = clampf(from_hat.dot(n0), -1.0, 1.0)
	alpha_rad = asin(sin_alpha)
	is_luffing = absf(alpha_rad) < deg_to_rad(_alpha_luff_deg)
	is_backwinded = alpha_rad <= -deg_to_rad(_alpha_luff_deg)

	var q: float = 0.5 * rho_air * aws_ms * aws_ms
	if _strip_on:
		_compute_strips(rig, wind, rho_air, dt if dt > 0.0 else 1.0 / 180.0, rig_position, w_hat, f, r, q, mast_point_local)
		return
	twist_share = twist_factor(q)
	cl = lift_coefficient(alpha_rad, q)
	cd = drag_coefficient(cl, alpha_rad, q)
	lift_n = q * _area_m2 * cl
	drag_n = q * _area_m2 * cd
	# Where the force acts on the mast (PH28): eased, the sail's force sits low (the tunnel's
	# Fig. 8d, SailConfig.ce_height_share()), and the twisted top carries less, so the point
	# comes down with both. The wind was sampled at the powered, untwisted centre of effort
	# above; a few tens of centimetres change it by next to nothing, and it keeps the wind's
	# point independent of the wind itself (the angle of attack comes from that wind).
	var height_share: float = config.ce_height_share(rad_to_deg(alpha_rad)) * (1.0 - _twist_ce_drop * (1.0 - twist_share))
	if height_share < 1.0:
		ce_local = _mast_foot_local + mast_direction() * (ce_height * height_share) + boom_direction_local * (_ce_boom_fraction * _boom_m)
		ce_world = rig.point_world(ce_local)

	# Lift: perpendicular to the apparent wind, on the suction side of the sail (section 2.11).
	var force_normal: Vector3 = -signf(alpha_rad) * n0
	if absf(alpha_rad) < 1e-6:
		force_normal = -n0
	var lift_dir: Vector3 = force_normal - force_normal.dot(w_hat) * w_hat
	if lift_dir.length() > 0.1:
		lift_dir = lift_dir.normalized()
	else:
		lift_dir = Vector3.ZERO
		lift_n = 0.0
	# A rig leaned sideways tilts the sail plane, and the lift (perpendicular to the sail)
	# with it: leaned to windward the sail pulls upward as well as to leeward, which is the
	# "lift" windsurfers feel in the harness. The drag stays along the wind.
	lift_dir = lift_dir.rotated(f, rig_lean_rad)
	force_world = lift_dir * lift_n + w_hat * drag_n
	drive_n = force_world.dot(f)
	side_force_n = force_world.dot(r)

	torque_body = rig.to_body((ce_world - rig_position).cross(force_world))


## The strip sail's force (SailStrips; PHYSICS_SPEC.md 2.18): the apparent wind at three heights
## on the sail, turned into the rig's axes; each strip's wind, lift and drag there; one total
## force at the point that carries the strips' moment about the mast foot. The side, the boom's
## direction, alpha_rad and the wind at the centre of effort are compute()'s, as for the sail
## without strips.
func _compute_strips(rig: RigFrame, wind: WindField, rho_air: float, dt: float, rig_position: Vector3, w_hat: Vector3, f: Vector3, r: Vector3,
		q: float, mast_point_local: Vector3) -> void:
	var strips: SailStrips = _strips
	var mast: Vector3 = mast_direction()
	# The strips lie square to the mast: the boom's direction with its part along the mast removed.
	var aft: Vector3 = (boom_direction_local - mast * boom_direction_local.dot(mast)).normalized()
	# The side the wind should blow toward (the lee side): square to mast and chord, on the side
	# opposite to compute()'s windward normal.
	var lee: Vector3 = mast.cross(aft)
	if lee.dot(Vector3(sail_side * cos(sheet_angle_rad), 0.0, -sin(sheet_angle_rad))) < 0.0:
		lee = -lee
	# The wind where the sail is: at the lowest and the highest strip, and at the centre of
	# effort between them (compute() sampled that one).
	var chord_offset: Vector3 = boom_direction_local * (_ce_boom_fraction * _boom_m)
	var low_world: Vector3 = rig.point_world(_mast_foot_local + mast * strips.lowest_along_m() + chord_offset)
	var top_world: Vector3 = rig.point_world(_mast_foot_local + mast * strips.highest_along_m() + chord_offset)
	var air_low: Vector3 = rig.to_body(wind.velocity_at(low_world) - rig.point_velocity(low_world))
	var air_mid: Vector3 = rig.to_body(apparent_wind_world)
	var air_top: Vector3 = rig.to_body(wind.velocity_at(top_world) - rig.point_velocity(top_world))
	# The sail's own angle of attack at the centre of effort. Backwinded (the wind on the lee
	# face) the strips are mirrored and keep backwind_efficiency of their lift; within alpha_luff
	# of zero the sail flaps and the lift fades, as for the sail without strips.
	# (The angle is measured from the chord's line either way, so a wind along the chord from
	# the leech's side fades too.)
	var onto_sail: float = air_mid.dot(lee)
	var lift_scale: float = luff_factor(atan2(absf(onto_sail), absf(air_mid.dot(aft))))
	if onto_sail < 0.0:
		lee = -lee
		lift_scale *= _backwind_efficiency
	strips.force_for_winds(air_low, air_mid, air_top, (mast_point_local - _mast_foot_local).dot(mast), mast, aft, lee, rho_air, dt, lift_scale)
	force_world = rig.to_world(strips.total_force())
	ce_local = _mast_foot_local + strips.force_point()
	ce_world = rig.point_world(ce_local)
	strip_top_twist_rad = strips.top_twist()
	twist_share = 1.0
	# Lift and drag as the rest of the game reads them: the force's parts along the apparent
	# wind at the centre of effort and square to it.
	drag_n = force_world.dot(w_hat)
	lift_n = (force_world - w_hat * drag_n).length()
	cl = lift_n / (q * _area_m2)
	cd = drag_n / (q * _area_m2)
	drive_n = force_world.dot(f)
	side_force_n = force_world.dot(r)
	torque_body = rig.to_body((ce_world - rig_position).cross(force_world))


## Forgets the last forces (the rig is in the water).
func clear() -> void:
	_clear_forces()
	if _strips != null:
		_strips.reset()
	strip_top_twist_rad = 0.0


func _clear_forces() -> void:
	alpha_rad = 0.0
	cl = 0.0
	cd = 0.0
	lift_n = 0.0
	drag_n = 0.0
	force_world = Vector3.ZERO
	drive_n = 0.0
	side_force_n = 0.0
	is_luffing = true
	is_backwinded = false
	twist_share = 1.0
	torque_body = Vector3.ZERO


## Signed boom angle for the visuals: positive when the clew is to starboard.
func sail_angle_rad() -> float:
	return sail_side * sheet_angle_rad


## Unit vector along the mast in body axes: raked back by rake_rad, tipped sideways by
## rig_lean_rad (positive toward starboard).
func mast_direction() -> Vector3:
	return Vector3(sin(rig_lean_rad), cos(rig_lean_rad) * cos(rake_rad), cos(rig_lean_rad) * sin(rake_rad))


## The boom's direction in body axes for a level chord (the boom's angle in the board's frame):
## the chord itself, or with SailConfig.boom_square_to_mast the chord turned square to the mast
## (raked back, the boom points aft and down).
func boom_direction(chord_level: Vector3) -> Vector3:
	if not _boom_square_to_mast:
		return chord_level
	var mast: Vector3 = mast_direction()
	return (chord_level - mast * chord_level.dot(mast)).normalized()


## The share of the rigid sail's lift the sail keeps at this dynamic pressure of the apparent
## wind (Pa), because its top twists open under load (PH28; SailConfig, "Twist under load"):
## 1 / (1 + q / twist_pressure_pa) at every pressure, the fitted formula (Max, 30 October
## 2026: no floor beyond the tunnel's data). twist_min_factor is a numerical guard far below
## any sailing pressure. 1 with the twist off.
func twist_factor(q_pa: float) -> float:
	if _strip_on:
		# The strip sail: how much of its lift's slope (4 to 10 degrees) is left at this pressure.
		var still: float = SailStrips.curve_at(_strip_curves, 0, 10.0, 0.0) - SailStrips.curve_at(_strip_curves, 0, 4.0, 0.0)
		return (SailStrips.curve_at(_strip_curves, 0, 10.0, q_pa) - SailStrips.curve_at(_strip_curves, 0, 4.0, q_pa)) / still
	if _twist_pressure_pa <= 0.0:
		return 1.0
	return maxf(1.0 / (1.0 + q_pa / _twist_pressure_pa), _twist_min_factor)


## Size of the lift coefficient against the angle of attack: the legacy curve made
## continuous, with the luff fade within alpha_luff of zero (section 2.7 and 2.9). The
## direction of the force is decided in compute(): a backwinded sail (negative angle) pushes
## the other way with backwind_efficiency of the lift, as an inverted cambered sail does.
## q_pa is the apparent wind's dynamic pressure: the twisted sail keeps twist_factor() of the
## rigid curve below the stall and less of a loss at and past the peak (twist_peak_share).
## Without it (0) the curve is the rigid sail's.
func lift_coefficient(alpha: float, q_pa: float = 0.0) -> float:
	if _strip_on:
		# The strip sail's steady answer (SailStrips.steady_curves()), with the same luff fade and
		# backwinded share as its force in compute().
		return SailStrips.curve_at(_strip_curves, 0, rad_to_deg(absf(alpha)), q_pa) * luff_factor(alpha) * (_backwind_efficiency if alpha < 0.0 else 1.0)
	var a_deg: float = rad_to_deg(absf(alpha))
	var slope: float = lift_slope_per_rad()
	var alpha_zero_lift: float = -deg_to_rad(config.zero_lift_deg_per_camber * config.camber)
	var share: float = twist_factor(q_pa)
	# The twisted sail stalls later (SailConfig.twist_stall_shift_deg): the curve's corners move
	# up together, the slope stays.
	var shift_deg: float = 0.0
	if config.twist_stall_shift_deg > 0.0:
		var share_at_start: float = twist_factor(config.twist_stall_shift_from_pa) if config.twist_stall_shift_from_pa > 0.0 else 1.0
		shift_deg = config.twist_stall_shift_deg * maxf(share_at_start - share, 0.0)
	var linear_end_deg: float = config.cl_linear_end_deg + shift_deg
	var peak_deg: float = config.cl_peak_deg + shift_deg
	var stall_end_deg: float = config.cl_stall_end_deg + shift_deg
	var cl_linear_end: float = slope * (deg_to_rad(linear_end_deg) - alpha_zero_lift)
	var cl_max: float = cl_linear_end + config.cl_transition_gain
	var value: float
	if a_deg < linear_end_deg:
		value = slope * (deg_to_rad(a_deg) - alpha_zero_lift)
	elif a_deg < peak_deg:
		value = cl_linear_end + config.cl_transition_gain * (a_deg - linear_end_deg) / (peak_deg - linear_end_deg)
	elif a_deg < stall_end_deg:
		value = lerpf(cl_max, config.stall_retention * cl_max, (a_deg - peak_deg) / (stall_end_deg - peak_deg))
	elif a_deg < config.cl_deep_stall_deg:
		value = lerpf(config.stall_retention * cl_max, config.deep_stall_cl, (a_deg - stall_end_deg) / maxf(config.cl_deep_stall_deg - stall_end_deg, 1.0))
	else:
		value = config.deep_stall_cl * cos(deg_to_rad(a_deg - config.cl_deep_stall_deg))
	var backwinded: float = config.backwind_efficiency if alpha < 0.0 else 1.0
	if share < 1.0:
		var toward_peak: float = clampf((a_deg - linear_end_deg) / (peak_deg - linear_end_deg), 0.0, 1.0)
		var peak_share: float = 1.0 - (1.0 - share) * _twist_peak_share
		# Beyond the tunnel (SailConfig.twist_peak_hold_from_pa): the give-back near the peak faded out by
		# twist_peak_fade_to_pa (candidate C), or else held at the size it had at the tunnel's top.
		var hold_pa: float = config.twist_peak_hold_from_pa
		var fade_to_pa: float = config.twist_peak_fade_to_pa
		if hold_pa > 0.0 and q_pa > hold_pa:
			if fade_to_pa > hold_pa:
				var faded: float = lerpf(_twist_peak_share, 1.0, clampf((q_pa - hold_pa) / (fade_to_pa - hold_pa), 0.0, 1.0))
				peak_share = 1.0 - (1.0 - share) * faded
			else:
				var share_held: float = twist_factor(hold_pa)
				peak_share = share + (1.0 - (1.0 - share_held) * _twist_peak_share) - share_held
		share = lerpf(share, peak_share, toward_peak)
	return value * luff_factor(alpha) * backwinded * share


## Near zero angle of attack the luff collapses and the sail flaps: the lift fades out
## within alpha_luff of zero on either side.
func luff_factor(alpha: float) -> float:
	var a: float = absf(alpha)
	var alpha_luff: float = deg_to_rad(config.alpha_luff_deg)
	if a < alpha_luff:
		return a / alpha_luff
	return 1.0


## Parasitic, induced, separation and flat-plate drag, capped at cd_max (section 2.8). The
## induced drag follows the lift handed in (the twisted sail's, when q_pa is given), and the
## separation drag of a twisted sail falls by its twist_factor(): its top meets the wind at a
## smaller angle (in the tunnel the drag at 20 degrees fell 39 % from 4 to 8 m/s; PH28).
func drag_coefficient(lift_coeff: float, alpha: float, q_pa: float = 0.0) -> float:
	if _strip_on:
		# The strip sail's steady drag at this angle and pressure (its own lift's induced drag is in it).
		return SailStrips.curve_at(_strip_curves, 1, rad_to_deg(absf(alpha)), q_pa)
	var a_deg: float = rad_to_deg(absf(alpha))
	# The induced drag sees the aspect ratio with the deck's end-plate effect.
	var induced: float = lift_coeff * lift_coeff / (PI * config.aspect_ratio() * config.oswald_e)
	var separation: float = 0.0
	if a_deg > config.cd_separation_start_deg:
		var x: float = (a_deg - config.cd_separation_start_deg) / config.cd_separation_span_deg
		separation = config.cd_separation_gain * x * x * twist_factor(q_pa)
	var form: float = 0.0
	if a_deg > config.cl_deep_stall_deg:
		form = config.cd_form_gain * sin(deg_to_rad(a_deg))
	return minf(config.cd_parasitic + induced + separation + form, config.cd_max)


## Lift per radian of angle of attack for this sail's aspect ratio (section 2.4).
func lift_slope_per_rad() -> float:
	if _strip_on:
		# The strip sail's steady slope between 4 and 10 degrees in next to no wind.
		return (SailStrips.curve_at(_strip_curves, 0, 10.0, 0.0) - SailStrips.curve_at(_strip_curves, 0, 4.0, 0.0)) / deg_to_rad(6.0)
	# The geometric aspect ratio: the lift curve of section 2 is the measured one of a sail
	# in a wind tunnel, which the deck's end plate (config.aspect_ratio()) must not inflate;
	# that end plate only cuts the induced drag.
	var ar: float = config.geometric_aspect_ratio()
	return 2.0 * PI * ar / (ar + 2.0) * config.lift_slope_factor
