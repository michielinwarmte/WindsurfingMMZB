class_name FinModel
extends RefCounted
## The fin: an underwater wing under the tail (PHYSICS_SPEC.md section 4). When the board
## slips sideways the water meets the fin at a small angle and the fin pushes back toward
## the wind, which is what turns the sail's sideways push into forward motion. The force
## acts at the fin's centre of pressure, so it also rolls and yaws the board by geometry.
##
## The fin bends (U2, section 4 "The fin bends"). It is a beam clamped in the fin box and
## loaded by its own lift. It bends toward the side its lift points, most at the slender tip,
## and each bent piece of fin pushes square to itself: partly sideways, partly up toward the
## deck. The beam is worked out once, when the fin is made (_prepare_bend); each step only
## scales it by the lift (_bend), because a beam's bend is proportional to its load.
##
## Boards on threads (F1 no_wait): reading a field of another object, as config.area_m2 or
## body.basis, takes a global engine lock, and boards stepped side by side on worker threads
## wait for each other there; calling a method of it does not. So compute() asks the body for
## its axes through its methods (body.to_body(), which hands no Basis over: see SimRigidBody)
## and uses copies of the config's numbers kept in this model's own fields, taken by copy_config(): when the model is made and at the start of every tick
## (WindsurferSim.step). The config is never changed inside a tick, so the copies are the
## config's numbers. The coefficient curves (lift_coefficient(), drag_coefficient()) still
## read the config itself: the telemetry and the tests ask them too.

## The fin is cut into this many strips along the span for the beam.
const BEND_STRIPS: int = 20
## Gravity for the submergence Froude number of the ventilation's washout (m/s^2).
const GRAVITY_MS2: float = 9.81
## The strip loads: how far each strip's bend moves toward the bend its loads ask for, per step. The fin's
## own bending is tens of hertz, far faster than the board, so it follows in a few substeps; the half step
## keeps the loop load -> bend -> twist -> load from ringing.
const STRIP_BEND_RELAX: float = 0.5

var config: FinConfig

## The config's numbers that compute() and _bend() use (copy_config()).
var _area_m2: float = 0.0
var _span_m: float = 0.0
var _root_local: Vector3 = Vector3.ZERO
var _min_speed_ms: float = 0.0
var _stall_peak_deg: float = 0.0
var _bends: bool = false
var _max_bend_deg: float = 0.0
var _ventilates: bool = false
var _vent_inception_deg: float = 0.0
var _vent_rough_drop_deg: float = 0.0
var _vent_path_depth_m: float = 0.0
var _vent_lift_ratio: float = 1.0
var _vent_inception_chords: float = 0.0
var _vent_washout_chords: float = 0.0
var _vent_washout_cl_fn2: float = 0.0
var _mean_chord_m: float = 0.0
# The strip loads (E01.S22, FinConfig.strip_loads) and the lift curve's numbers they read 20 times a step.
var _strip_loads: bool = false
var _rake_rad: float = 0.0
var _bend_twist_share: float = 1.0
var _cop_span_fraction: float = 0.4
var _cl_slope: float = 0.0
var _cl_linear_end_deg: float = 0.0
var _cl_bump: float = 0.0
var _cl_drop_end_deg: float = 0.0
var _cl_post_fraction: float = 0.0
var _cl_deep_deg: float = 0.0
var _cl_deep: float = 0.0
var _cl_min: float = 0.0

# The beam, worked out once in _prepare_bend().
## S in EI(y) = S * c(y)^4: the fin's bending stiffness is this scale times the chord to the
## fourth power (N/m^2), set so that the beam repeats the flex test.
var stiffness_scale: float = 0.0
## Each strip's share of the lift (elliptic from the root; the shares add up to 1).
var strip_share: PackedFloat64Array = PackedFloat64Array()
## Each strip's slope (its turn away from straight down) per newton of lift (rad/N).
var strip_slope_per_n: PackedFloat64Array = PackedFloat64Array()
## The tip's slope and its sideways movement per newton of lift (rad/N and m/N).
var tip_slope_per_n: float = 0.0
var tip_deflection_per_n: float = 0.0
## The beam's bending stiffness at each strip edge (N m^2; _prepare_bend), for the bend under the strips' loads.
var _edge_stiffness: PackedFloat64Array = PackedFloat64Array()
var _edge_moments: PackedFloat64Array = PackedFloat64Array()
## The strip loads' state (FinConfig.strip_loads): each strip's bend tilt (rad, toward the load side, 0 or
## more), its sideways movement (m), and its lift along its own normal (N, + toward the load side). The tilt
## and the movement carry from one step to the next: the bend follows the loads (STRIP_BEND_RELAX).
var strip_theta: PackedFloat64Array = PackedFloat64Array()
var strip_deflection_m: PackedFloat64Array = PackedFloat64Array()
var strip_lift_n: PackedFloat64Array = PackedFloat64Array()

# Results of the last compute().
var slip_rad: float = 0.0
var cl: float = 0.0
var cd: float = 0.0
var lift_n: float = 0.0
var drag_n: float = 0.0
var force_world: Vector3 = Vector3.ZERO
var cop_world: Vector3 = Vector3.ZERO
var is_stalled: bool = false
var immersed_fraction: float = 1.0
var in_water: bool = false
# The bend under the last lift: the tip's slope (rad) and sideways movement (m), and the
# shares of the lift that push sideways (in the stiff fin's lift direction) and up (along the
# board's +y).
var bend_tip_rad: float = 0.0
var bend_tip_m: float = 0.0
var side_share: float = 1.0
var up_share: float = 0.0
# Ventilation (PH6, FinConfig.ventilates): the share of the fin the air has reached, 0 (wetted) to 1
# (fully ventilated), moving toward 1 or 0 as ventilating says; it is the fin's state between ticks.
var ventilated_share: float = 0.0
var ventilating: bool = false
## The slip it would start ventilating at, this tick (deg; for the telemetry: the warning's margin).
var vent_inception_deg: float = 0.0


func _init(fin_config: FinConfig) -> void:
	config = fin_config
	copy_config()
	_prepare_bend()


## Copies the config's numbers that compute() and _bend() use into this model's own (see the
## note at the top).
func copy_config() -> void:
	_area_m2 = config.area_m2
	_span_m = config.span_m
	_root_local = config.root_local
	_min_speed_ms = config.min_speed_ms
	_stall_peak_deg = config.stall_peak_deg
	_bends = config.bends
	_max_bend_deg = config.max_bend_deg
	_ventilates = config.ventilates
	_vent_inception_deg = config.stall_peak_deg + config.vent_inception_over_stall_deg
	_vent_rough_drop_deg = config.vent_rough_drop_deg
	_vent_path_depth_m = config.vent_path_depth_m
	_vent_lift_ratio = config.vent_lift_ratio
	_vent_inception_chords = config.vent_inception_chords
	_vent_washout_chords = config.vent_washout_chords
	_vent_washout_cl_fn2 = config.vent_washout_cl_fn2
	_mean_chord_m = config.area_m2 / config.span_m if config.span_m > 0.0 else 0.0
	_strip_loads = config.strip_loads
	_rake_rad = deg_to_rad(config.strip_rake_deg)
	_bend_twist_share = config.strip_bend_twist_share
	_cop_span_fraction = config.cop_span_fraction
	_cl_slope = lift_slope_per_rad()
	_cl_linear_end_deg = config.stall_linear_end_deg
	_cl_bump = config.stall_bump_cl
	_cl_drop_end_deg = config.stall_drop_end_deg
	_cl_post_fraction = config.post_stall_fraction
	_cl_deep_deg = config.deep_stall_deg
	_cl_deep = config.deep_stall_cl
	_cl_min = config.min_cl


## dt: the substep, for the ventilation's spreading (0: the ventilated share stays where it is).
func compute(body: SimRigidBody, surface: WaterSurface, time_s: float, rho_water: float, dt: float = 0.0) -> void:
	cop_world = body.point_world(config.cop_local())
	# The part of the span that is in the water: all of it with the root under the surface,
	# less when the tail has lifted and the root is in the air (a tack with the sailor's
	# weight forward, a bounce). The force scales with the immersed area.
	var root_world: Vector3 = body.point_world(_root_local)
	var root_depth: float = surface.depth_at(root_world, time_s)
	immersed_fraction = clampf((root_depth + _span_m) / _span_m, 0.0, 1.0)
	in_water = immersed_fraction > 0.0
	if not in_water:
		_clear()
		return

	# The flow the fin sees: its own motion (including the board's rotation) minus the water's, at
	# the centre of pressure's depth: under waves the water's orbital motion fades with depth,
	# e^(-k depth) per wave (PHYSICS_SPEC.md 9.18; on the wave set's sea the surface's, as before).
	var cop_depth: float = root_depth + (root_world.y - cop_world.y)
	var v_rel: Vector3 = body.point_velocity(cop_world) - surface.velocity_below(cop_world.x, cop_world.z, cop_depth, time_s)
	var v_body: Vector3 = body.to_body(v_rel)
	var v_plane: Vector3 = Vector3(v_body.x, 0.0, v_body.z)  # flow in the fin's plane
	var speed: float = v_plane.length()
	if speed < _min_speed_ms:
		_clear()
		return

	slip_rad = SimMath.slip_angle_rad(v_plane)
	var cl_wetted: float = lift_coefficient(slip_rad)
	# The drag stays the wetted fin's (the sources disagree on which way ventilation moves it).
	cd = drag_coefficient(cl_wetted, slip_rad)
	is_stalled = rad_to_deg(absf(slip_rad)) > _stall_peak_deg
	ventilate(rad_to_deg(absf(slip_rad)), speed, immersed_fraction * _span_m, root_depth, absf(cl_wetted), dt)
	cl = cl_wetted * (1.0 - ventilated_share * (1.0 - _vent_lift_ratio))

	var q: float = 0.5 * rho_water * speed * speed
	drag_n = q * _area_m2 * immersed_fraction * cd
	if _strip_loads:
		_strip_forces(body, surface, time_s, rho_water, root_world, root_depth, v_plane / speed, q)
		return
	lift_n = q * _area_m2 * immersed_fraction * absf(cl)

	# Drag along the flow; lift perpendicular to it, against the slip. A stiff fin's lift lies
	# in the board's plane; the bent fin turns a part of it up toward the deck (_bend).
	var flow_dir: Vector3 = v_plane / speed
	var lift_dir: Vector3 = signf(slip_rad) * Vector3(flow_dir.z, 0.0, -flow_dir.x)
	_bend(lift_n)
	var force_body: Vector3 = lift_dir * (lift_n * side_share) + Vector3.UP * (lift_n * up_share) - flow_dir * drag_n
	force_world = body.to_world(force_body)
	body.add_force_at(cop_world, force_world)


# --- Strip loads: the fin answers the forces on it (E01.S22, FinConfig.strip_loads) -----------------
#
# Max, 3 December 2026: "the fin needs to react to the forces actually on it, not only by speed". The
# whole-fin model works the lift out once, from one slip at the centre of pressure, spreads it over the span
# in a fixed elliptic shape, and the bend that follows never changes the flow. Here each strip meets the
# water on its own: the board's speed and its roll, pitch and heave at that strip, less the water's own
# motion at its depth. Its angle to that flow is measured square to the strip as it is bent (a strip tilted
# by theta sees cos(theta) of the sideways flow, and sin(theta) of any up or down flow: a tail rising
# through the water unloads a bent fin, a tail dropping loads it), less the wash-out of a raked blade's bend.
# Each strip carries its elliptic share of what the whole fin would carry at that angle (so a straight stiff
# fin in steady flow carries exactly the whole-fin model's lift), pushes square to itself, and the beam bends
# under those loads, carried to the next step.


## The strips' forces on the hull, the drag at the centre of pressure as the whole-fin model has it, and the
## bend under the loads. flow_dir: the fin's motion in its plane at the centre of pressure (unit, body
## axes); q_cop: the dynamic pressure there (for the telemetry's lift coefficient).
func _strip_forces(body: SimRigidBody, surface: WaterSurface, time_s: float, rho_water: float, root_world: Vector3, root_depth: float, flow_dir: Vector3, q_cop: float) -> void:
	var span: float = _span_m
	var step: float = span / BEND_STRIPS
	# The load side: where the water pushes the fin at its centre of pressure (the whole-fin model's lift).
	var side: float = signf(slip_rad) * -1.0 if slip_rad != 0.0 else 1.0
	# The water's own motion at the root, the middle and the tip, read once and blended along the span
	# (a wave sum for every strip would be twenty).
	var mid_world: Vector3 = body.point_world(_root_local + Vector3(0.0, -0.5 * span, 0.0))
	var tip_world: Vector3 = body.point_world(_root_local + Vector3(0.0, -span, 0.0))
	var water_root: Vector3 = surface.velocity_below(root_world.x, root_world.z, maxf(root_depth, 0.0), time_s)
	var water_mid: Vector3 = surface.velocity_below(mid_world.x, mid_world.z, maxf(root_depth + 0.5 * span, 0.0), time_s)
	var water_tip: Vector3 = surface.velocity_below(tip_world.x, tip_world.z, maxf(root_depth + span, 0.0), time_s)
	var vent_factor: float = 1.0 - ventilated_share * (1.0 - _vent_lift_ratio)
	var sin_rake: float = sin(_rake_rad)
	var tan_rake: float = tan(_rake_rad)
	var body_position: Vector3 = body.position
	var force_body: Vector3 = Vector3.ZERO
	var torque_world: Vector3 = Vector3.ZERO
	var total: float = 0.0
	var side_sum: float = 0.0
	var up_sum: float = 0.0
	var weighted_point: Vector3 = Vector3.ZERO
	for i: int in BEND_STRIPS:
		var s: float = (float(i) + 0.5) / BEND_STRIPS
		var y: float = s * span
		strip_lift_n[i] = 0.0
		if root_depth + y <= 0.0:
			continue  # this strip is out of the water
		var theta: float = strip_theta[i]
		# The strip's normal toward the load side, tilted up by its bend (on either side the up part points
		# to the deck: the fin bends toward its load).
		var normal: Vector3 = Vector3(side * cos(theta), sin(theta), 0.0)
		var point_body: Vector3 = _root_local + Vector3(side * strip_deflection_m[i], -y, (y - _cop_span_fraction * span) * tan_rake)
		var point: Vector3 = body.point_world(point_body)
		var water: Vector3 = water_root.lerp(water_mid, 2.0 * s) if s < 0.5 else water_mid.lerp(water_tip, 2.0 * s - 1.0)
		var meets: Vector3 = body.to_body(water - body.point_velocity(point))  # the water as this strip meets it
		var square: float = meets.dot(normal)
		var along: float = maxf(absf(meets.z), 0.01)
		var alpha: float = atan2(square, along) - _bend_twist_share * theta * sin_rake
		var q: float = 0.5 * rho_water * (square * square + meets.z * meets.z)
		var lift: float = q * _area_m2 * strip_share[i] * _strip_cl(alpha) * vent_factor
		strip_lift_n[i] = lift
		var force_strip: Vector3 = normal * lift
		force_body += force_strip
		torque_world += (point - body_position).cross(body.to_world(force_strip))
		total += absf(lift)
		side_sum += lift * cos(theta)
		up_sum += lift * sin(theta)
		weighted_point += point * absf(lift)
	var drag_world: Vector3 = body.to_world(-flow_dir * drag_n)
	torque_world += (cop_world - body_position).cross(drag_world)
	force_world = body.to_world(force_body) + drag_world
	body.add_force_at(body_position, force_world)  # at the centre of mass: no moment from this call
	body.add_torque(torque_world)
	lift_n = total
	side_share = side_sum / total if total > 0.0 else 1.0
	up_share = up_sum / total if total > 0.0 else 0.0
	if total > 0.0:
		cop_world = weighted_point / total
	cl = total / (q_cop * _area_m2) if q_cop > 0.0 else 0.0
	_bend_from_strips(step)


## The beam under the strips' loads: the bending moment at each strip edge is each strip beyond it, its lift
## times its distance from the edge; the slopes and the movement as for the whole-fin bend; each strip's tilt
## moves STRIP_BEND_RELAX of the way there, capped where the linear beam stops being right.
func _bend_from_strips(step: float) -> void:
	if not _bends or _edge_stiffness.is_empty():
		strip_theta.fill(0.0)
		strip_deflection_m.fill(0.0)
		bend_tip_rad = 0.0
		bend_tip_m = 0.0
		return
	for j: int in BEND_STRIPS + 1:
		var edge_y: float = j * step
		var moment: float = 0.0
		for i: int in range(j, BEND_STRIPS):
			moment += strip_lift_n[i] * ((float(i) + 0.5) * step - edge_y)
		_edge_moments[j] = moment
	var slopes: PackedFloat64Array = beam_slopes(_edge_moments, _edge_stiffness, step)
	var deflections: PackedFloat64Array = beam_deflections(slopes, step)
	var cap: float = deg_to_rad(_max_bend_deg)
	for i: int in BEND_STRIPS:
		var wanted: float = clampf(0.5 * (slopes[i] + slopes[i + 1]), 0.0, cap)
		strip_theta[i] = lerpf(strip_theta[i], wanted, STRIP_BEND_RELAX)
		var moved: float = maxf(0.5 * (deflections[i] + deflections[i + 1]), 0.0)
		strip_deflection_m[i] = lerpf(strip_deflection_m[i], moved, STRIP_BEND_RELAX)
	bend_tip_rad = strip_theta[BEND_STRIPS - 1]
	bend_tip_m = strip_deflection_m[BEND_STRIPS - 1]


## lift_coefficient() from this model's own copies of the curve's numbers (copy_config()), for the strips:
## the same curve, without twenty reads of the config a step (each a global engine lock on a worker thread).
func _strip_cl(slip: float) -> float:
	var a_deg: float = rad_to_deg(absf(slip))
	var cl_linear_end: float = _cl_slope * deg_to_rad(_cl_linear_end_deg)
	var cl_max: float = cl_linear_end + _cl_bump
	var value: float
	if a_deg < _cl_linear_end_deg:
		value = _cl_slope * absf(slip)
	elif a_deg < _stall_peak_deg:
		value = cl_linear_end + _cl_bump * (a_deg - _cl_linear_end_deg) / (_stall_peak_deg - _cl_linear_end_deg)
	elif a_deg < _cl_drop_end_deg:
		value = lerpf(cl_max, _cl_post_fraction * cl_max, (a_deg - _stall_peak_deg) / (_cl_drop_end_deg - _stall_peak_deg))
	elif a_deg < _cl_deep_deg:
		value = lerpf(_cl_post_fraction * cl_max, _cl_deep, (a_deg - _cl_drop_end_deg) / (_cl_deep_deg - _cl_drop_end_deg))
	else:
		value = maxf(_cl_deep * cos(deg_to_rad(2.0 * (a_deg - _cl_deep_deg))), _cl_min)
	return value * signf(slip)


# --- Ventilation: the spin-out (PH6, PHYSICS_SPEC.md section 4, "Ventilation") ----------------
#
# Air drawn from the surface down the fin's low-pressure side. It starts (ventilating) past the
# inception slip when the air has a path (the tail loose, or the root near the surface), spreads
# down the fin in a few chord lengths of travel, cuts the lift to vent_lift_ratio of the wetted
# fin's, and stays until the fin is nearly unloaded (Breslin's line). With ventilates off nothing
# here does anything: the share stays 0 and the lift is the wetted fin's, exactly as before.


## One substep of ventilation: whether the fin is ventilating, and the share the air has reached.
## slip_deg the slip's size, speed_ms the flow in the fin's plane, immersed_span_m the span in the
## water, root_depth_m the root below the surface (negative: out), cl_wetted the wetted fin's lift
## coefficient's size at this slip, dt the substep (0: the share does not move).
func ventilate(slip_deg: float, speed_ms: float, immersed_span_m: float, root_depth_m: float, cl_wetted: float, dt: float) -> void:
	if not _ventilates:
		ventilated_share = 0.0
		ventilating = false
		vent_inception_deg = 0.0
		return
	var tail_loose: bool = immersed_span_m < _span_m
	var air_path: bool = tail_loose or root_depth_m < _vent_path_depth_m
	vent_inception_deg = _vent_inception_deg - (_vent_rough_drop_deg if tail_loose else 0.0)
	if air_path and slip_deg > vent_inception_deg:
		ventilating = true
	elif ventilating and cl_wetted * submergence_froude_squared(speed_ms, immersed_span_m) < _vent_washout_cl_fn2:
		ventilating = false
	if dt <= 0.0 or speed_ms <= 0.0 or _mean_chord_m <= 0.0:
		return
	var chords: float = _vent_inception_chords if ventilating else _vent_washout_chords
	var time_constant_s: float = chords * _mean_chord_m / speed_ms
	var target: float = 1.0 if ventilating else 0.0
	ventilated_share = lerpf(ventilated_share, target, 1.0 - exp(-dt / maxf(time_constant_s, 1e-6)))


## The submergence Froude number squared, U^2 / (g h), h the span in the water (at least a centimetre).
static func submergence_froude_squared(speed_ms: float, immersed_span_m: float) -> float:
	return speed_ms * speed_ms / (GRAVITY_MS2 * maxf(immersed_span_m, 0.01))


## The slip below which a ventilated fin washes out at this speed with this span in the water (deg):
## where the wetted lift coefficient times the Froude number squared meets the washout line. Found
## by bisection on the lift curve (for the tests and the telemetry; the sim uses ventilate()).
func washout_slip_deg(speed_ms: float, immersed_span_m: float) -> float:
	var needed_cl: float = config.vent_washout_cl_fn2 / submergence_froude_squared(speed_ms, immersed_span_m)
	var lo: float = 0.0
	var hi: float = config.stall_peak_deg
	if absf(lift_coefficient(deg_to_rad(hi))) <= needed_cl:
		return hi
	for i: int in 40:
		var mid: float = 0.5 * (lo + hi)
		if absf(lift_coefficient(deg_to_rad(mid))) < needed_cl:
			lo = mid
		else:
			hi = mid
	return 0.5 * (lo + hi)


## Clears the ventilation (a board put somewhere new: WindsurferSim.reset).
func clear_ventilation() -> void:
	ventilated_share = 0.0
	ventilating = false


func _clear() -> void:
	slip_rad = 0.0
	cl = 0.0
	cd = 0.0
	lift_n = 0.0
	drag_n = 0.0
	force_world = Vector3.ZERO
	is_stalled = false
	_bend(0.0)
	strip_theta.fill(0.0)
	strip_deflection_m.fill(0.0)
	strip_lift_n.fill(0.0)


## Lift per radian for a finite wing: 2 pi AR / (AR + 2), with the hull acting as an end plate.
func lift_slope_per_rad() -> float:
	var ar: float = config.effective_aspect_ratio()
	return 2.0 * PI * ar / (ar + 2.0)


## Signed lift coefficient: linear, then a slower rise to the peak, a stall drop, a fade
## toward a flat plate, and a floor (section 4.4, continuous at every breakpoint).
func lift_coefficient(slip: float) -> float:
	var a_deg: float = rad_to_deg(absf(slip))
	var slope: float = lift_slope_per_rad()
	var cl_linear_end: float = slope * deg_to_rad(config.stall_linear_end_deg)
	var cl_max: float = cl_linear_end + config.stall_bump_cl
	var value: float
	if a_deg < config.stall_linear_end_deg:
		value = slope * absf(slip)
	elif a_deg < config.stall_peak_deg:
		value = cl_linear_end + config.stall_bump_cl * (a_deg - config.stall_linear_end_deg) / (config.stall_peak_deg - config.stall_linear_end_deg)
	elif a_deg < config.stall_drop_end_deg:
		value = lerpf(cl_max, config.post_stall_fraction * cl_max, (a_deg - config.stall_peak_deg) / (config.stall_drop_end_deg - config.stall_peak_deg))
	elif a_deg < config.deep_stall_deg:
		value = lerpf(config.post_stall_fraction * cl_max, config.deep_stall_cl, (a_deg - config.stall_drop_end_deg) / (config.deep_stall_deg - config.stall_drop_end_deg))
	else:
		value = maxf(config.deep_stall_cl * cos(deg_to_rad(2.0 * (a_deg - config.deep_stall_deg))), config.min_cl)
	return value * signf(slip)


## Profile drag plus induced drag (quadratic in lift) plus a small viscous term (section 4.5),
## plus the drag of a flat plate once the flow comes from the side: a fin swept sideways
## through the water (a drifting or spinning board) resists like a plate, with a drag
## coefficient of about 1.2 when square to the flow.
func drag_coefficient(lift_coeff: float, slip: float = 0.0) -> float:
	var induced: float = lift_coeff * lift_coeff / (PI * config.effective_aspect_ratio() * config.oswald_e)
	var plate: float = config.cd_plate * sin(slip) * sin(slip)
	# The flat plate's drag is the separated flow's: past the stall (Viterna and Corrigan 1982, the post-stall
	# model); below it the foil's drag is its profile and induced drag (Hoerner, Fluid-Dynamic Drag). Until
	# 7 November 2026 it was added at every slip: upwind (slip about 5 deg) a third of the fin's drag (the
	# physics realism audit). cd_plate_post_stall false (the default for now): at every slip, as before.
	if config.cd_plate_post_stall:
		plate *= smoothstep(config.stall_peak_deg, config.stall_peak_deg + config.cd_plate_blend_deg, rad_to_deg(absf(slip)))
	return config.cd_profile + induced + config.cd_profile * absf(lift_coeff) * config.cd_viscous_factor + plate


# --- The bending fin (section 4, "The fin bends") ---------------------------------------
#
# The beam is described at the 21 edges of its 20 strips, from the root (edge 0, clamped in
# the fin box) to the tip (edge 20); y is the distance below the root. For a load on the fin,
# the bending moment M(y) is what the load beyond y does about y. The beam curves by M / EI
# there; its slope is that curvature added up from the root, and its sideways movement (the
# deflection) is the slope added up from the root (an Euler-Bernoulli cantilever).


## The bend under a lift of `lift` newtons. The beam is linear, so each strip turns by the lift
## times its turn per newton, capped where the linear beam stops being right. A strip turned
## by theta pushes square to itself: cos(theta) of its share sideways and sin(theta) of it up.
## On either tack the fin bends toward its lift, so the up part always points to the deck.
func _bend(lift: float) -> void:
	side_share = 1.0
	up_share = 0.0
	bend_tip_rad = 0.0
	bend_tip_m = 0.0
	if not _bends or lift <= 0.0:
		return
	var cap: float = deg_to_rad(_max_bend_deg)
	var side: float = 0.0
	for i: int in BEND_STRIPS:
		var theta: float = minf(lift * strip_slope_per_n[i], cap)
		side += strip_share[i] * cos(theta)
		up_share += strip_share[i] * sin(theta)
	side_share = side
	bend_tip_rad = minf(lift * tip_slope_per_n, cap)
	# The tip's movement stops where its angle does: beyond the cap the linear beam is wrong, and
	# a tip drawn further (a load spike in chop: 2 000 N would draw 220 mm, more than half the
	# fin) is a rubber fin on screen (PH43; the force is unchanged, the movement is reported only).
	var lift_at_cap: float = cap / tip_slope_per_n if tip_slope_per_n > 0.0 else lift
	bend_tip_m = minf(lift, lift_at_cap) * tip_deflection_per_n


## Works out the beam once for this fin: the stiffness scale from the flex test, then each
## strip's slope and the tip's movement under one newton of lift spread elliptically.
func _prepare_bend() -> void:
	strip_share = elliptic_shares(BEND_STRIPS)
	strip_slope_per_n.resize(BEND_STRIPS)
	strip_slope_per_n.fill(0.0)
	strip_theta.resize(BEND_STRIPS)
	strip_theta.fill(0.0)
	strip_deflection_m.resize(BEND_STRIPS)
	strip_deflection_m.fill(0.0)
	strip_lift_n.resize(BEND_STRIPS)
	strip_lift_n.fill(0.0)
	_edge_moments.resize(BEND_STRIPS + 1)
	_edge_moments.fill(0.0)
	_edge_stiffness = PackedFloat64Array()
	if not config.bends:
		return
	stiffness_scale = calibrated_stiffness_scale()
	var step: float = config.span_m / BEND_STRIPS
	var stiffness: PackedFloat64Array = edge_stiffness(config.span_m, config.root_chord_m(), stiffness_scale)
	_edge_stiffness = stiffness
	var slopes: PackedFloat64Array = beam_slopes(elliptic_moments_per_n(config.span_m), stiffness, step)
	var deflections: PackedFloat64Array = beam_deflections(slopes, step)
	for i: int in BEND_STRIPS:
		strip_slope_per_n[i] = 0.5 * (slopes[i] + slopes[i + 1])  # at the strip's middle
	tip_slope_per_n = slopes[BEND_STRIPS]
	tip_deflection_per_n = deflections[BEND_STRIPS]


## The stiffness scale S that makes the beam repeat the flex test. The test fin's beam is
## worked out with S = 1; the deflection goes as 1 / S, so S is that deflection at the load
## point over the measured one. A fin of another size keeps this S: the same material.
func calibrated_stiffness_scale() -> float:
	var span: float = config.flex_test_span_m
	var step: float = span / BEND_STRIPS
	var root_chord: float = config.root_chord_for_m(span, config.flex_test_area_m2)
	var moments: PackedFloat64Array = point_load_moments(span, config.flex_test_load_n, config.flex_test_position)
	var slopes: PackedFloat64Array = beam_slopes(moments, edge_stiffness(span, root_chord, 1.0), step)
	var deflection_with_s1: float = value_at(beam_deflections(slopes, step), config.flex_test_position)
	return config.stiffness_factor * deflection_with_s1 / config.flex_test_deflection_m


## How far this fin's load point moves under `load_n` hung at span fraction `position` (m):
## a flex test done on this fin, with its own stiffness.
func point_load_deflection_m(load_n: float, position: float) -> float:
	var step: float = config.span_m / BEND_STRIPS
	var stiffness: PackedFloat64Array = edge_stiffness(config.span_m, config.root_chord_m(), stiffness_scale)
	var slopes: PackedFloat64Array = beam_slopes(point_load_moments(config.span_m, load_n, position), stiffness, step)
	return value_at(beam_deflections(slopes, step), position)


## The bending stiffness EI = S * c^4 at each strip edge (N m^2). A thin section's second
## moment of area goes as its chord times its thickness cubed, and the thickness is a fixed
## share of the chord: so c^4, with that share, the section's constant and the material in S.
func edge_stiffness(span: float, root_chord: float, scale: float) -> PackedFloat64Array:
	var stiffness: PackedFloat64Array = PackedFloat64Array()
	for j: int in BEND_STRIPS + 1:
		var chord: float = root_chord * config.chord_shape(float(j) / BEND_STRIPS)
		stiffness.append(scale * pow(chord, 4.0))
	return stiffness


## Each strip's share of a lift spread elliptically from the root: l(y) goes as
## sqrt(1 - (y/L)^2), with the hull as the end plate (the root is the middle of the mirrored
## wing). The shares are the exact areas under that curve, so they add up to 1.
static func elliptic_shares(strips: int) -> PackedFloat64Array:
	var shares: PackedFloat64Array = PackedFloat64Array()
	for i: int in strips:
		shares.append(_ellipse_area(float(i + 1) / strips) - _ellipse_area(float(i) / strips))
	return shares


## The bending moment at each strip edge for one newton of lift spread elliptically (N m per
## N): each strip beyond the edge, its share times its distance from the edge. A strip's lift
## acts at its own centroid (worked out exactly), so the root's moment is 4 L / (3 pi).
static func elliptic_moments_per_n(span: float) -> PackedFloat64Array:
	var moments: PackedFloat64Array = PackedFloat64Array()
	for j: int in BEND_STRIPS + 1:
		var y: float = span * j / BEND_STRIPS
		var moment: float = 0.0
		for i: int in range(j, BEND_STRIPS):
			var share: float = _ellipse_area(float(i + 1) / BEND_STRIPS) - _ellipse_area(float(i) / BEND_STRIPS)
			var first_moment: float = span * (_ellipse_moment(float(i + 1) / BEND_STRIPS) - _ellipse_moment(float(i) / BEND_STRIPS))
			moment += first_moment - share * y  # the share times (its centroid - y)
		moments.append(moment)
	return moments


## The bending moment at each strip edge for a point load at span fraction `position` (N m):
## the load times its distance beyond the edge, and nothing beyond the load.
static func point_load_moments(span: float, load_n: float, position: float) -> PackedFloat64Array:
	var moments: PackedFloat64Array = PackedFloat64Array()
	for j: int in BEND_STRIPS + 1:
		var y: float = span * j / BEND_STRIPS
		moments.append(load_n * maxf(position * span - y, 0.0))
	return moments


## The slope at each strip edge (rad): the curvature M / EI added up from the clamped root,
## where the slope is zero (the trapezoid rule). Where the chord, and so EI, is zero (the very
## tip) there is no moment either, and no curvature.
static func beam_slopes(moments: PackedFloat64Array, stiffness: PackedFloat64Array, step: float) -> PackedFloat64Array:
	var slopes: PackedFloat64Array = PackedFloat64Array([0.0])
	for j: int in BEND_STRIPS:
		var curvature_here: float = moments[j] / stiffness[j] if stiffness[j] > 0.0 else 0.0
		var curvature_next: float = moments[j + 1] / stiffness[j + 1] if stiffness[j + 1] > 0.0 else 0.0
		slopes.append(slopes[j] + step * 0.5 * (curvature_here + curvature_next))
	return slopes


## The sideways movement at each strip edge (m): the slope added up from the root, which does
## not move (the trapezoid rule).
static func beam_deflections(slopes: PackedFloat64Array, step: float) -> PackedFloat64Array:
	var deflections: PackedFloat64Array = PackedFloat64Array([0.0])
	for j: int in BEND_STRIPS:
		deflections.append(deflections[j] + step * 0.5 * (slopes[j] + slopes[j + 1]))
	return deflections


## A value at span fraction `position`, read between the two strip edges around it.
static func value_at(values: PackedFloat64Array, position: float) -> float:
	var at: float = clampf(position, 0.0, 1.0) * BEND_STRIPS
	var j: int = mini(floori(at), BEND_STRIPS - 1)
	return lerpf(values[j], values[j + 1], at - j)


## The share of an elliptic load between the root and span fraction x: (4 / pi) times the
## area under sqrt(1 - x^2) from 0 to x, which is 1 at the tip.
static func _ellipse_area(x: float) -> float:
	return 2.0 / PI * (x * sqrt(maxf(0.0, 1.0 - x * x)) + asin(minf(x, 1.0)))


## The first moment of that share about the root, in span lengths: (4 / pi) times the
## integral of x * sqrt(1 - x^2) from 0 to x.
static func _ellipse_moment(x: float) -> float:
	return 4.0 / (3.0 * PI) * (1.0 - pow(maxf(0.0, 1.0 - x * x), 1.5))
