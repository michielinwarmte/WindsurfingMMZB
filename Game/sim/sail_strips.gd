class_name SailStrips
extends RefCounted
## The sail cut into strips up the luff that share their downwash, with the top twisting open
## under the wind's load (E01.S24; PHYSICS_SPEC.md 2.18; the plan and the Python reference:
## Documentation/reports/sail_strips/, model/game_model.py computes exactly this).
##
## What a strip is: a slice of the sail square to the straight line from the tack to the head,
## with its own chord, its own wind and its own lift and drag curve. What ties the strips
## together:
##  - the downwash: every strip's lift sheds two trailing vortices that turn the flow at all
##    the others (a lifting line; `downwash` holds each strip's effect on each strip);
##  - the stall: a strip's flow lets go when the angle averaged over its neighbours passes its
##    stall angle (`spread`), and the share of attached flow follows that with a short lag;
##  - the twist: every strip above `twist_start` opens by top x shape, and `top` follows the
##    balance of a hardening spring with the wind's opening moment, with a lag.
##
## One call (solve()): with the stall states held the strips' equations are straight lines in
## their circulation (attached flow's lift rises in a straight line with its angle; a stalled
## strip is a plate in the wind it gets), so one exact solve gives it: the same numbers on every
## PC, one answer in every stance. The dear part of that solve depends on the stall states only
## and is kept between calls until they have moved (solve(), step 0).
##
## Threads: build() reads the config (call it outside the ticks or from copy_config());
## solve() touches only this object's own arrays.

const REFERENCE_SWEEP_DEG: float = 18.0
const SPRING_REFERENCE_RAD: float = 0.0872664625997  # 5 degrees: where twist_stiffness is given
const NODES: int = 6

var count: int = 0
var area_m2: float = 0.0
## The strips' length: the straight line from the tack to the head.
var axis_m: float = 0.0
## The mast foot sits this far below the tack, along the mast.
var foot_to_tack_m: float = 0.0

# Per strip (foot to head).
var eta: PackedFloat64Array = PackedFloat64Array()        # the strip's middle as a share of the axis
var chord: PackedFloat64Array = PackedFloat64Array()
var width: PackedFloat64Array = PackedFloat64Array()
var along_m: PackedFloat64Array = PackedFloat64Array()    # from the mast foot along the mast to the strip's middle
var zero: PackedFloat64Array = PackedFloat64Array()       # zero-lift angle (rad)
var zero_rise: PackedFloat64Array = PackedFloat64Array()  # its rise per metre of luff
var stall: PackedFloat64Array = PackedFloat64Array()      # the angle where half the flow has let go (rad)
var stall_width: PackedFloat64Array = PackedFloat64Array()
var cd0: PackedFloat64Array = PackedFloat64Array()
var camber_moment: PackedFloat64Array = PackedFloat64Array()  # the belly's own moment, over pressure x chord
var shape: PackedFloat64Array = PackedFloat64Array()      # the twist's shape: 0 below twist_start, 1 at the top batten
var shape_rise: PackedFloat64Array = PackedFloat64Array()
# count x count, row = the strip that feels it.
var downwash: PackedFloat64Array = PackedFloat64Array()   # flow's turn at 3/4 chord per unit circulation (with the strip's own 2D part)
var tilt: PackedFloat64Array = PackedFloat64Array()       # flow's turn at the strip's lifting line (the induced drag)
var spread: PackedFloat64Array = PackedFloat64Array()     # whose angles count in a strip's stall state

var slope_per_rad: float = TAU
var plateau: float = 1.5
var plate_drag: float = 1.4
var drag_rise: float = 0.06
var fit_tan_sweep: float = 0.0
var twist_stiffness: float = 139.0
var twist_hardening: float = 1.425
var twist_lag_s: float = 0.2
var stall_lag_chords: float = 1.5
var stall_delay_max: float = 0.1745
var stall_refresh: float = 0.001

# The states.
var gamma: PackedFloat64Array = PackedFloat64Array()      # each strip's circulation (m2/s); an output, not remembered
var attached: PackedFloat64Array = PackedFloat64Array()   # each strip's share of attached flow, 1 to 0
var top_twist_rad: float = 0.0
# True from reset() until the game's first call: that call starts the stall states where the
# wind it finds puts them (force_for_winds()).
var _fresh: bool = true

# One call's inputs (fill before solve()) and outputs.
var v_perp: PackedFloat64Array = PackedFloat64Array()     # the strip's wind square to the mast (m/s)
var angle_geo: PackedFloat64Array = PackedFloat64Array()  # its angle to the untwisted chord in that plane (rad)
var tan_sweep: PackedFloat64Array = PackedFloat64Array()  # the wind along the mast over v_perp
var along_wind_n: PackedFloat64Array = PackedFloat64Array()   # force along the strip's wind (N)
var across_wind_n: PackedFloat64Array = PackedFloat64Array()  # force square to it, toward the lee side (N)
var opening_moment_nm: float = 0.0
## Where along its chord each strip's force acts, from the luff, as a share of the chord: the
## attached part's behind centre_attached (the quarter chord) by the strip's camber moment over
## that part's force, at most at centre_max; the stalled plate's at the plate's centre
## (_plate_centre); the two weighed by their forces square to the chord.
var load_centre: PackedFloat64Array = PackedFloat64Array()
var centre_attached: float = 0.25
var centre_max: float = 0.5
## After steady(): the level force's arm about the vertical through the mast foot (m): how far
## behind the mast foot the sail pulls, as the tunnel's yawing moment measures it.
var steady_yaw_arm_m: float = 0.0

# What force_for_winds() found, in the rig's axes.
var _force: Vector3 = Vector3.ZERO
var _force_point: Vector3 = Vector3.ZERO

# The steady curves (steady_curves()): the angles and pressures of the table.
const CURVE_ANGLES_DEG: Array[float] = [0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0, 22.0, 24.0, 26.0, 28.0, 30.0, 35.0, 40.0, 50.0, 60.0, 75.0, 90.0]
const CURVE_PRESSURES_PA: Array[float] = [0.5, 10.0, 39.0, 88.0, 157.0, 245.0, 400.0, 700.0]
const CURVE_RIG_BACK_DEG: float = 18.0
const CURVE_ROUNDS: int = 150
const CURVE_BLEND: float = 0.15
const CURVE_RHO: float = 1.225
static var _curve_cache: Dictionary[String, PackedFloat64Array] = {}
static var _curve_mutex: Mutex = Mutex.new()

var _wind_along: PackedFloat64Array = PackedFloat64Array()  # the strip's wind direction: its part along the chord (negative: from the leech's side)
var _wind_onto: PackedFloat64Array = PackedFloat64Array()   # and its part onto the sail, both over the wind square to the mast
var _luff_aft_m: PackedFloat64Array = PackedFloat64Array()  # the luff aft of the tack-to-head line at each strip
var _luff_offset_shape: PackedFloat64Array = PackedFloat64Array()  # the traced luff curve, as the config gives it (build())
var _table_ready: bool = false
var _attached_used: PackedFloat64Array = PackedFloat64Array()   # the stall states the equations' table was made for
var _pivot_inverse: PackedFloat64Array = PackedFloat64Array()
var _cos_sweep: PackedFloat64Array = PackedFloat64Array()
var _plate_lift: PackedFloat64Array = PackedFloat64Array()
var _plate_drag: PackedFloat64Array = PackedFloat64Array()
var _plate_centre: PackedFloat64Array = PackedFloat64Array()
var _angle: PackedFloat64Array = PackedFloat64Array()
var _own: PackedFloat64Array = PackedFloat64Array()
var _matrix: PackedFloat64Array = PackedFloat64Array()


## Cuts the strips for this sail and makes the tables. Everything comes from the config's area
## and luff with the one traced shape (SailConfig, "Strip sail").
func build(config: SailConfig) -> void:
	count = maxi(config.strip_count, 2)
	area_m2 = config.area_m2
	axis_m = config.luff_m * config.strip_axis_share
	foot_to_tack_m = config.luff_m * config.strip_foot_to_tack_share
	var mean_chord: float = area_m2 / axis_m
	var chord_table: Array[float] = config.strip_chord_shape
	var offset_table: Array[float] = config.strip_luff_offset_shape
	for array: PackedFloat64Array in [eta, chord, width, along_m, zero, zero_rise, stall, stall_width, cd0, camber_moment, shape,
			shape_rise, gamma, attached, v_perp, angle_geo, tan_sweep, along_wind_n, across_wind_n, load_centre, _luff_aft_m, _wind_along, _wind_onto, _attached_used, _pivot_inverse, _cos_sweep, _plate_lift, _plate_drag, _plate_centre, _angle, _own]:
		array.resize(count)
	for array: PackedFloat64Array in [downwash, tilt, spread, _matrix]:
		array.resize(count * count)

	_luff_offset_shape = PackedFloat64Array(offset_table)
	var offset_m: PackedFloat64Array = PackedFloat64Array()
	offset_m.resize(count)
	for i: int in count:
		var e0: float = float(i) / count
		var e1: float = float(i + 1) / count
		eta[i] = 0.5 * (e0 + e1)
		# The strip's chord is the mean over the strip, so that chord x width is its true area.
		var sum: float = 0.0
		for k: int in 8:
			sum += _table(chord_table, e0 + (e1 - e0) * (k + 0.5) / 8.0)
		chord[i] = sum / 8.0 * mean_chord
		width[i] = (e1 - e0) * axis_m
		offset_m[i] = _table(offset_table, eta[i]) * axis_m
		along_m[i] = foot_to_tack_m + eta[i] * axis_m
		_luff_aft_m[i] = offset_m[i]
		# The section numbers are given at six heights (the middles of six equal shares of the
		# luff); a strip takes its own between them, and the end ones' beyond them.
		var x: float = clampf(eta[i] * NODES - 0.5, 0.0, NODES - 1.0)
		var k0: int = mini(int(floor(x)), NODES - 2)
		var t: float = x - k0
		zero[i] = deg_to_rad(lerpf(config.strip_zero_lift_deg[k0], config.strip_zero_lift_deg[k0 + 1], t))
		stall[i] = deg_to_rad(lerpf(config.strip_stall_deg[k0], config.strip_stall_deg[k0 + 1], t))
		stall_width[i] = deg_to_rad(lerpf(config.strip_stall_width_deg[k0], config.strip_stall_width_deg[k0 + 1], t))
		# The foot's own drag is the open foot's of the hanging model: how much of it a sail on
		# its board keeps is SailConfig.strip_foot_drag_kept (1: all of it, as fitted).
		var cd0_below: float = config.strip_cd0[k0] * (config.strip_foot_drag_kept if k0 == 0 else 1.0)
		cd0[i] = lerpf(cd0_below, config.strip_cd0[k0 + 1], t)
		camber_moment[i] = lerpf(config.strip_camber_moment[k0], config.strip_camber_moment[k0 + 1], t)
		var start: float = config.strip_twist_start
		shape[i] = pow(maxf((eta[i] - start) / (config.strip_twist_top - start), 0.0), config.strip_twist_power)
	_rise(zero, zero_rise)
	_rise(shape, shape_rise)

	slope_per_rad = config.strip_slope_per_rad
	plateau = config.strip_plateau
	plate_drag = config.strip_plate_drag
	drag_rise = config.strip_drag_rise
	fit_tan_sweep = tan(deg_to_rad(config.strip_fit_rig_back_deg))
	# The spring's stiffness is the 8.0's; other sizes take it in proportion to their area: the
	# opening moment goes as pressure x area x chord, so the same twist then comes at a pressure
	# that falls with the square root of the area (an estimate, SailConfig).
	twist_stiffness = config.strip_twist_stiffness_nm_per_rad * area_m2 / config.strip_twist_stiffness_area_m2
	twist_hardening = config.strip_twist_hardening
	twist_lag_s = config.strip_twist_lag_s
	centre_attached = config.strip_load_centre_attached
	centre_max = config.strip_load_centre_max
	stall_lag_chords = config.strip_stall_lag_chords
	stall_delay_max = deg_to_rad(config.strip_stall_delay_max_deg)
	stall_refresh = config.strip_stall_refresh

	# Whose angles count in a strip's stall state: a bell over the distance up the luff,
	# strip_stall_reach_chords of the strip's own chord wide.
	for i: int in count:
		var total: float = 0.0
		for j: int in count:
			var d: float = (eta[i] - eta[j]) * axis_m / (config.strip_stall_reach_chords * chord[i])
			spread[i * count + j] = exp(-0.5 * d * d) * width[j]
			total += spread[i * count + j]
		for j: int in count:
			spread[i * count + j] /= total
	_make_downwash(chord_table, offset_table, mean_chord, offset_m, config.strip_over_the_sea, config.strip_deck_above_water_m)
	reset()


## Forgets the flow: no circulation, attached everywhere, no twist.
func reset() -> void:
	for i: int in count:
		gamma[i] = 0.0
		attached[i] = 1.0
		load_centre[i] = centre_attached
		along_wind_n[i] = 0.0
		across_wind_n[i] = 0.0
	top_twist_rad = 0.0
	opening_moment_nm = 0.0
	_fresh = true
	_table_ready = false


## One call. Fill v_perp, angle_geo and tan_sweep first; reads along_wind_n, across_wind_n after.
## rho: air density. dt: the time since the last call (s). lift_scale: a factor on the lift (the
## luff's fade near zero angle, the backed sail's efficiency). fixed_blend > 0: both states move
## that share of the way to their balance instead of by their lags (steady()). refresh: how far
## any strip's stall state may have moved before the equations take the new states (below).
## The same steps as GameSail.call() of the Python reference (which refreshes every call).
func solve(rho: float, dt: float, lift_scale: float = 1.0, fixed_blend: float = 0.0, refresh: float = 0.0) -> void:
	var n: int = count
	var top: float = top_twist_rad
	# 0. The equations' table depends on the stall states only (not on the wind, the angles or
	# the twist), and working it out is the dear part of a call. So the equations use a copy of
	# the stall states, taken anew (and the table worked out again) when any strip's state has
	# moved more than `refresh` away from its copy. Between two copies the flow is the exact
	# answer for stall states at most `refresh` old.
	var stale: bool = not _table_ready
	if not stale:
		for i: int in n:
			if absf(attached[i] - _attached_used[i]) > refresh:
				stale = true
				break
	if stale:
		for i: int in n:
			_attached_used[i] = attached[i]
		_make_table()
		_table_ready = true
	# 1. With the stall states held, the strips' circulation follows from straight-line equations:
	#   circulation = 1/2 wind x chord x (f x slope x (own angle + downwash / wind - zero) + (1 - f) x plate lift)
	# The attached part meets the wind turned by the neighbours' downwash; the stalled part is a
	# plate at the angle between the wind and its cloth and takes the wind as it comes.
	for i: int in n:
		var c: float = chord[i]
		var t: float = tan_sweep[i]
		var twist: float = top * shape[i]
		# What the attached flow's angle is short of the untwisted, fitted sail's: the twist, and
		# the rake-and-twist term (a raked sail's wind runs partly up the luff and meets a surface
		# that falls away higher up; the fitted zero-lift angles hold it at the fit's rig-back).
		var own: float = angle_geo[i] - twist - ((t - fit_tan_sweep) * zero_rise[i] + t * top * shape_rise[i]) * 0.75 * c
		_own[i] = own
		# A stalled strip's force goes by the true angle between the wind and its surface and by
		# the whole wind, not by the cosine rule (hence the division).
		var cos_sweep: float = 1.0 / sqrt(1.0 + t * t)
		_cos_sweep[i] = cos_sweep
		var plate: float = atan(tan(clampf(angle_geo[i] - twist, -1.55, 1.55)) * cos_sweep)
		var sine: float = sin(plate)
		var plate_force: float = sine / (0.56 + 0.44 * absf(sine)) / (cos_sweep * cos_sweep)
		_plate_lift[i] = plateau * plate_force * cos(plate)
		_plate_drag[i] = plate_drag * plate_force * sine
		# Where a stalled plate's force acts on its chord, from the leading edge: the
		# free-streamline result (Kirchhoff, Rayleigh 1876; Lamb, Hydrodynamics, art. 77):
		# 0.31 of the chord edge-on, 0.38 at 30 degrees, the middle square to the wind.
		_plate_centre[i] = 0.5 - 0.75 * cos(plate) / (4.0 + PI * absf(sine))
		var f: float = _attached_used[i]
		gamma[i] = 0.5 * v_perp[i] * c * (f * slope_per_rad * (own - zero[i]) + (1.0 - f) * _plate_lift[i])
	_solve_with_table()
	# 2. The angles the attached flow meets with that circulation: from the strip's own equation
	# where it has attached flow to speak of, from the downwash table where it has next to none.
	for i: int in n:
		var f: float = _attached_used[i]
		if f > 0.01:
			_angle[i] = zero[i] + (gamma[i] / (0.5 * v_perp[i] * chord[i]) - (1.0 - f) * _plate_lift[i]) / (f * slope_per_rad)
		else:
			var wash: float = 0.0
			var row: int = i * n
			for j: int in n:
				wash += downwash[row + j] * gamma[j]
			_angle[i] = _own[i] + wash / v_perp[i]

	# 3. The forces, the stall states and the twist's moment.
	var stall_fixed: bool = fixed_blend > 0.0
	var moment: float = 0.0
	for i: int in n:
		var row: int = i * n
		var f: float = _attached_used[i]
		var v: float = v_perp[i]
		var c: float = chord[i]
		# The angle averaged over the neighbours (for the stall state) and the turn the trailing
		# vortices give the flow at the strip (for the attached lift's tilt), in one pass.
		var felt: float = 0.0
		var turn: float = 0.0
		for j: int in n:
			felt += spread[row + j] * _angle[j]
			turn += tilt[row + j] * gamma[j]
		# The force's parts along the strip's wind and square to it toward the lee side. The
		# attached part: lift square to the local flow (the wind turned by the angle the trailing
		# vortices turn it by at the strip; negative: downwash), drag along it. The stalled part:
		# a plate's, across and along the wind as it comes.
		var pressure: float = 0.5 * rho * v * v * c * width[i]
		var along: float = pressure * (1.0 - f) * _plate_drag[i]
		var across: float = pressure * (1.0 - f) * _plate_lift[i] * lift_scale
		# Each part's force square to the strip's chord: only that has an arm along the chord.
		var cos_own: float = cos(_own[i])
		var sin_own: float = sin(_own[i])
		var square_plate: float = across * cos_own + along * sin_own
		var square_attached: float = 0.0
		if f > 1e-9:
			var induced: float = turn / v * lift_scale
			var attached_lift: float = slope_per_rad * (_angle[i] - zero[i]) * lift_scale
			var attached_drag: float = cd0[i] + drag_rise * attached_lift * attached_lift
			var cos_i: float = cos(induced)
			var sin_i: float = sin(induced)
			var attached_along: float = pressure * f * (attached_drag * cos_i - attached_lift * sin_i)
			var attached_across: float = pressure * f * (attached_lift * cos_i + attached_drag * sin_i)
			along += attached_along
			across += attached_across
			square_attached = attached_across * cos_own + attached_along * sin_own
		along_wind_n[i] = along
		across_wind_n[i] = across
		# Where the strip's force acts on its chord. The attached part's: behind the quarter
		# chord by the belly's own moment (the same at every angle below the stall) over that
		# part's force, so the further aft the less the strip carries, and never behind
		# centre_max (SailConfig.strip_camber_moment has the source). A sail that flaps at next
		# to no angle has no set belly: the moment fades with the lift (lift_scale). The stalled
		# plate's part: at the plate's centre. The two are weighed by their sizes.
		var size_attached: float = absf(square_attached) + 1e-12
		var size_plate: float = absf(square_plate)
		var attached_at: float = centre_attached + minf(camber_moment[i] * lift_scale * f * pressure / size_attached, centre_max - centre_attached)
		load_centre[i] = (attached_at * size_attached + _plate_centre[i] * size_plate) / (size_attached + size_plate)
		# The moment that opens the sail: each part's force square to the chord times its arm
		# from the luff, weighted by the twist's shape.
		if shape[i] > 0.0:
			moment += shape[i] * c * (attached_at * square_attached + _plate_centre[i] * square_plate)
		# The stall state follows the angle averaged over the neighbours (as the plate's true
		# angle) with its lag; but the lag holds the flow on by stall_delay_max at most: further
		# past the stall than that it lets go at once.
		var felt_true: float = atan(tan(clampf(felt, -1.55, 1.55)) * _cos_sweep[i])
		var balance: float = 1.0 / (1.0 + exp(clampf((felt_true - stall[i]) / stall_width[i], -60.0, 60.0)))
		var blend: float = fixed_blend if stall_fixed else 1.0 - exp(-dt * v / (stall_lag_chords * c))
		var state: float = attached[i]
		var next: float = state + (balance - state) * blend
		if next > balance:
			# (The limit lies above the balance, so it can only bind on a state above the balance.)
			next = minf(next, 1.0 / (1.0 + exp(clampf((felt_true - stall_delay_max - stall[i]) / stall_width[i], -60.0, 60.0))))
		attached[i] = next
	opening_moment_nm = moment
	# The twist follows the hardening spring's answer to the moment:
	#   stiffness x top x (top / 5 deg)^(hardening - 1) = moment.
	var top_balance: float = 0.0
	if moment > 0.0 and twist_stiffness > 0.0:
		top_balance = SPRING_REFERENCE_RAD * pow(moment / (twist_stiffness * SPRING_REFERENCE_RAD), 1.0 / twist_hardening)
	var twist_blend: float = fixed_blend if stall_fixed else 1.0 - exp(-dt / maxf(twist_lag_s, 1e-4))
	top_twist_rad = top + (top_balance - top) * twist_blend


## The game's call: the sail's force for the apparent wind at three heights, everything in the
## rig's axes. wind_low, wind_mid, wind_top: the air's velocity relative to the sail at the
## lowest strip, at mid_along_m from the mast foot along the mast, and at the top strip; each
## strip takes its own straight between them. mast: the unit vector up the mast; aft: square to
## it, from the luff toward the leech; lee: square to both, toward the side the sail's belly is
## on. Read the result with total_force() and force_point().
func force_for_winds(wind_low: Vector3, wind_mid: Vector3, wind_top: Vector3, mid_along_m: float, mast: Vector3, aft: Vector3, lee: Vector3,
		rho: float, dt: float, lift_scale: float) -> void:
	var n: int = count
	var low_m: float = along_m[0]
	var top_m: float = along_m[n - 1]
	var mid_m: float = clampf(mid_along_m, low_m + 0.01, top_m - 0.01)
	# Each strip's wind: its size square to the mast, its angle to the chord in that plane, and
	# how much of it runs up the mast. A wind from the leech's side (a sail turned past square to
	# the wind) meets the cloth at the same angle as one from the luff's side would: the angle
	# is folded back (as the sail without strips does), and the force's directions below follow
	# the wind as it really blows.
	for i: int in n:
		var s: float = along_m[i]
		var air: Vector3
		if s <= mid_m:
			air = wind_low.lerp(wind_mid, (s - low_m) / (mid_m - low_m))
		else:
			air = wind_mid.lerp(wind_top, (s - mid_m) / (top_m - mid_m))
		var along_chord: float = air.dot(aft)
		var onto_sail: float = air.dot(lee)
		var v: float = maxf(sqrt(along_chord * along_chord + onto_sail * onto_sail), 0.1)
		v_perp[i] = v
		angle_geo[i] = atan2(onto_sail, absf(along_chord))
		tan_sweep[i] = clampf(air.dot(mast) / v, -5.0, 5.0)
		_wind_along[i] = along_chord / v
		_wind_onto[i] = onto_sail / v
	if _fresh:
		_start_stall_states()
		_fresh = false
	solve(rho, dt, lift_scale, 0.0, stall_refresh)
	# The strips' forces, each at its load centre on the chord: the total, its moment about the
	# mast foot, and the middle of the load.
	var force: Vector3 = Vector3.ZERO
	var moment: Vector3 = Vector3.ZERO
	var middle: Vector3 = Vector3.ZERO
	var weight: float = 0.0
	for i: int in n:
		# Along the strip's wind (as it really blows), and square to it with its lee part positive.
		var c: float = _wind_along[i]
		var s: float = _wind_onto[i]
		var along_dir: Vector3 = aft * c + lee * s
		var across_dir: Vector3 = lee * absf(c) - aft * (s if c >= 0.0 else -s)
		var strip_force: Vector3 = along_dir * along_wind_n[i] + across_dir * across_wind_n[i]
		var arm: Vector3 = mast * along_m[i] + aft * (_luff_aft_m[i] + load_centre[i] * chord[i])
		force += strip_force
		moment += arm.cross(strip_force)
		var size: float = strip_force.length()
		middle += arm * size
		weight += size
	_force = force
	# One force at one point has the strips' total and (all but a small twisting part about the
	# force's own line) their moment: the point on the force's line nearest the middle of the load.
	var size_squared: float = force.length_squared()
	if size_squared < 1e-9 or weight < 1e-9:
		_force_point = mast * mid_m
		return
	middle /= weight
	var on_line: Vector3 = force.cross(moment) / size_squared
	var direction: Vector3 = force / sqrt(size_squared)
	_force_point = on_line + direction * direction.dot(middle - on_line)


## How far the lowest and the highest strip's middles are from the mast foot, along the mast (m).
func lowest_along_m() -> float:
	return along_m[0]


func highest_along_m() -> float:
	return along_m[count - 1]


## The first call after reset(): a sail that meets the wind already past its stall (pulled up
## out of the water square to the wind) has no attached flow to lose, so each strip's stall
## state starts at its balance for the angle the wind arrives at, not at "attached" (which
## would give it, for the lag's length, the lift of a wing at an angle no wing flies at).
func _start_stall_states() -> void:
	var n: int = count
	for i: int in n:
		_angle[i] = angle_geo[i] - (tan_sweep[i] - fit_tan_sweep) * zero_rise[i] * 0.75 * chord[i]
	for i: int in n:
		var felt: float = 0.0
		var row: int = i * n
		for j: int in n:
			felt += spread[row + j] * _angle[j]
		var cos_sweep: float = 1.0 / sqrt(1.0 + tan_sweep[i] * tan_sweep[i])
		var felt_true: float = atan(tan(clampf(felt, -1.55, 1.55)) * cos_sweep)
		attached[i] = 1.0 / (1.0 + exp(clampf((felt_true - stall[i]) / stall_width[i], -60.0, 60.0)))


## How far the luff (the mast) lies aft of the strips' straight line from the tack to the head, at
## a height along the mast from the mast foot (m). Negative: the mast bows AHEAD of that line, as
## the traced luff curve does everywhere between the tack and the head (0.24 m at the boom of the
## default 8.0). What hangs on the mast (the boom's front end, and so the rider's hands) is
## measured from there; the strips' force point is measured from the straight line.
func luff_aft_at(along_from_foot_m: float) -> float:
	var last: int = _luff_offset_shape.size() - 1
	if last < 1 or axis_m <= 0.0:
		return 0.0
	var x: float = clampf((along_from_foot_m - foot_to_tack_m) / axis_m, 0.0, 1.0) * last
	var k: int = mini(int(floor(x)), last - 1)
	return lerpf(_luff_offset_shape[k], _luff_offset_shape[k + 1], x - k) * axis_m


## The strips' total force (N, the rig's axes) from the last force_for_winds().
func total_force() -> Vector3:
	return _force


## Where that force acts, from the mast foot (m, the rig's axes).
func force_point() -> Vector3:
	return _force_point


## The top batten's twist under load (rad).
func top_twist() -> float:
	return top_twist_rad


## The strip sail's steady lift and drag coefficients for a config, as a table by angle of attack
## (CURVE_ANGLES_DEG) and the wind's dynamic pressure (CURVE_PRESSURES_PA), for the code that asks
## "what would the sail give at this angle" (the autopilot). The sail stands as in the wind tunnel
## (rig-back CURVE_RIG_BACK_DEG); each pressure is swept from 0 degrees up, every angle starting
## from the one before. Made once per different sail and kept. Layout: the lift values, row by
## row of pressure, then the drag values the same way.
static func steady_curves(config: SailConfig) -> PackedFloat64Array:
	var key: String = str([config.area_m2, config.luff_m, config.strip_count, config.strip_axis_share, config.strip_foot_to_tack_share,
		config.strip_chord_shape, config.strip_luff_offset_shape, config.strip_zero_lift_deg, config.strip_stall_deg,
		config.strip_stall_width_deg, config.strip_cd0, config.strip_foot_drag_kept, config.strip_slope_per_rad, config.strip_plateau, config.strip_plate_drag,
		config.strip_drag_rise, config.strip_stall_reach_chords, config.strip_load_centre_attached, config.strip_camber_moment, config.strip_load_centre_max, config.strip_over_the_sea, config.strip_deck_above_water_m,
		config.strip_fit_rig_back_deg, config.strip_twist_stiffness_nm_per_rad,
		config.strip_twist_stiffness_area_m2, config.strip_twist_hardening, config.strip_twist_power, config.strip_twist_start,
		config.strip_twist_top])
	_curve_mutex.lock()
	if not _curve_cache.has(key):
		var angles: int = CURVE_ANGLES_DEG.size()
		var pressures: int = CURVE_PRESSURES_PA.size()
		var table: PackedFloat64Array = PackedFloat64Array()
		table.resize(2 * angles * pressures)
		var sail: SailStrips = SailStrips.new()
		sail.build(config)
		for p: int in pressures:
			sail.reset()
			var speed: float = sqrt(2.0 * CURVE_PRESSURES_PA[p] / CURVE_RHO)
			for a: int in angles:
				var answer: Vector3 = sail.steady(deg_to_rad(CURVE_ANGLES_DEG[a]), deg_to_rad(CURVE_RIG_BACK_DEG), speed, CURVE_RHO, CURVE_ROUNDS, CURVE_BLEND)
				table[p * angles + a] = answer.x
				table[(pressures + p) * angles + a] = answer.y
		_curve_cache[key] = table
	var curves: PackedFloat64Array = _curve_cache[key]
	_curve_mutex.unlock()
	return curves


## A value from steady_curves(): part 0 = lift, 1 = drag; straight between the table's angles and
## pressures, the end rows beyond them.
static func curve_at(curves: PackedFloat64Array, part: int, angle_deg: float, q_pa: float) -> float:
	var angles: int = CURVE_ANGLES_DEG.size()
	var pressures: int = CURVE_PRESSURES_PA.size()
	var a: int = 0
	while a < angles - 2 and angle_deg > CURVE_ANGLES_DEG[a + 1]:
		a += 1
	var ta: float = clampf((angle_deg - CURVE_ANGLES_DEG[a]) / (CURVE_ANGLES_DEG[a + 1] - CURVE_ANGLES_DEG[a]), 0.0, 1.0)
	var p: int = 0
	while p < pressures - 2 and q_pa > CURVE_PRESSURES_PA[p + 1]:
		p += 1
	var tp: float = clampf((q_pa - CURVE_PRESSURES_PA[p]) / (CURVE_PRESSURES_PA[p + 1] - CURVE_PRESSURES_PA[p]), 0.0, 1.0)
	var row: int = (part * pressures + p) * angles + a
	var low: float = lerpf(curves[row], curves[row + 1], ta)
	var high: float = lerpf(curves[row + angles], curves[row + angles + 1], ta)
	return lerpf(low, high, tp)


## The sail in a steady, even wind in the wind tunnels' stance (raked back in its own plane, the
## whole turned about the vertical): solve() repeated `rounds` times from the present states.
## Returns the lift and drag coefficients over the area and the whole wind (x = lift, y = drag)
## and the force's height above the mast foot (z), as the tunnels define them, each strip's force
## at its load centre on the chord; steady_yaw_arm_m holds the level force's arm behind the mast
## foot.
func steady(aoa_rad: float, rig_back_rad: float, speed_ms: float, rho: float, rounds: int, blend: float) -> Vector3:
	var along_mast: float = sin(rig_back_rad) * cos(aoa_rad)
	var square: float = sqrt(1.0 - along_mast * along_mast)
	for i: int in count:
		v_perp[i] = speed_ms * square
		angle_geo[i] = atan2(sin(aoa_rad), cos(rig_back_rad) * cos(aoa_rad))
		tan_sweep[i] = along_mast / square
	for _round: int in rounds:
		solve(rho, 0.0, 1.0, blend)
	# To the tunnel's axes: x downwind, y to the lee side, z up.
	var mast: Vector3 = Vector3(sin(rig_back_rad) * cos(aoa_rad), -sin(rig_back_rad) * sin(aoa_rad), cos(rig_back_rad))
	var chord_dir: Vector3 = Vector3(cos(rig_back_rad) * cos(aoa_rad), -cos(rig_back_rad) * sin(aoa_rad), -sin(rig_back_rad))
	var wind_dir: Vector3 = (Vector3(1.0, 0.0, 0.0) - mast * mast.x).normalized()
	var across_dir: Vector3 = mast.cross(wind_dir)
	if across_dir.dot(Vector3(sin(aoa_rad), cos(aoa_rad), 0.0)) < 0.0:
		across_dir = -across_dir
	var force: Vector3 = Vector3.ZERO
	var moment: Vector3 = Vector3.ZERO
	for i: int in count:
		var strip_force: Vector3 = wind_dir * along_wind_n[i] + across_dir * across_wind_n[i]
		force += strip_force
		var aft_m: float = _luff_aft_m[i] + load_centre[i] * chord[i]
		moment += (mast * along_m[i] + chord_dir * aft_m).cross(strip_force)
	var q_area: float = 0.5 * rho * speed_ms * speed_ms * area_m2
	var level_force: float = sqrt(force.x * force.x + force.y * force.y)
	var height: float = sqrt(moment.x * moment.x + moment.y * moment.y) / level_force if level_force > 1e-9 else 0.0
	steady_yaw_arm_m = absf(moment.z) / level_force if level_force > 1e-9 else 0.0
	return Vector3(force.y / q_area, force.x / q_area, height)


## A value from a table of even steps from 0 to 1, straight between the entries.
static func _table(table: Array[float], share: float) -> float:
	var last: int = table.size() - 1
	var x: float = clampf(share, 0.0, 1.0) * last
	var k: int = mini(int(floor(x)), last - 1)
	return lerpf(table[k], table[k + 1], x - k)


## The rise of `values` per metre up the luff (strips of equal width): between the neighbours,
## and at the two ends from the end to its one neighbour.
func _rise(values: PackedFloat64Array, out: PackedFloat64Array) -> void:
	var step: float = axis_m / count
	for i: int in count:
		if i == 0:
			out[i] = (values[1] - values[0]) / step
		elif i == count - 1:
			out[i] = (values[i] - values[i - 1]) / step
		else:
			out[i] = (values[i + 1] - values[i - 1]) / (2.0 * step)


## The equations' table for the stall states in _attached_used:
##   (1 - 1/2 chord x f x slope x downwash) x circulation = right-hand side,
## worked out into the form that solves any right-hand side quickly (the rows eliminated once,
## each row's multipliers kept in the places they cleared). Plain elimination without row swaps:
## the table is 1 on the diagonal plus (f x slope x chord / 2) times the downwash table's
## negative, whose own-strip entries are positive and the largest of their rows (a strip's own
## trailing vortices answer its circulation first), so no pivot comes near zero.
func _make_table() -> void:
	var n: int = count
	for i: int in n:
		var k: float = 0.5 * chord[i] * _attached_used[i] * slope_per_rad
		var row: int = i * n
		for j: int in n:
			_matrix[row + j] = -k * downwash[row + j]
		_matrix[row + i] += 1.0
	for k: int in n:
		var pivot_row: int = k * n
		var inverse: float = 1.0 / _matrix[pivot_row + k]
		_pivot_inverse[k] = inverse
		for i: int in range(k + 1, n):
			var row: int = i * n
			var factor: float = _matrix[row + k] * inverse
			_matrix[row + k] = factor
			if factor == 0.0:
				continue
			for j: int in range(k + 1, n):
				_matrix[row + j] -= factor * _matrix[pivot_row + j]


## Solves the table for the right-hand side in `gamma`; the answer lands in `gamma`.
func _solve_with_table() -> void:
	var n: int = count
	for i: int in range(1, n):
		var row: int = i * n
		var sum: float = gamma[i]
		for j: int in i:
			sum -= _matrix[row + j] * gamma[j]
		gamma[i] = sum
	for i: int in range(n - 1, -1, -1):
		var row: int = i * n
		var sum: float = gamma[i]
		for j: int in range(i + 1, n):
			sum -= _matrix[row + j] * gamma[j]
		gamma[i] = sum * _pivot_inverse[i]


## The strips' effect on each other, for one reference stance: the sail edge-on to a wind that
## meets the mast REFERENCE_SWEEP_DEG off square. Each strip is a horseshoe vortex: a bound piece
## parallel to the mast at the strip's quarter chord, two legs that run along the sail (square to
## the mast) to one line behind the whole leech and from there downwind for ever. Because the
## legs first run along the sail, the table hardly changes with the real stance, so one table
## serves every rake and angle (measured against the full model: within 1 % of the lift below 12
## degrees, 2 to 3 % at 18; over the sea 2 to 4.5 % low in lift and within 3 % in lift over drag
## from rig-back 5 to 18). In that stance everything lies in one plane (x downwind, z up), and
## every vortex piece turns the flow square to it.
## The sea (over_sea): the water's surface, deck_above_water_m under the board's top at the mast
## foot, lets no air through. That is the same as a second sail mirrored in it, and what the
## mirrored strips do at a point is what the real ones do at that point's own mirror image; so
## each table entry gets a second part, read at the mirrored point. The legs of the lowest
## strips, which run along the raked sail and so sink, stop 2 cm above the deck and run on level
## from there: the wake leaves the sail's foot, which lies on the deck, not under it (and a leg
## that crossed the water would cross its own mirror image).
## The pieces' formula: Phillips and Snyder (2000), J. Aircraft 37(4), eq. 5; Katz and Plotkin.
func _make_downwash(chord_table: Array[float], offset_table: Array[float], mean_chord: float, offset_m: PackedFloat64Array,
		over_sea: bool, deck_above_water_m: float) -> void:
	var n: int = count
	var sweep: float = deg_to_rad(REFERENCE_SWEEP_DEG)
	var mast: Vector2 = Vector2(sin(sweep), cos(sweep))          # (x, z), from the tack
	var aft: Vector2 = Vector2(cos(sweep), -sin(sweep))
	# The board's top at the mast foot and the water under it, as heights in this plane.
	var deck_z: float = -foot_to_tack_m * cos(sweep)
	var sea_z: float = deck_z - deck_above_water_m
	var turn_line: float = 0.0
	for k: int in 201:
		var e: float = k / 200.0
		turn_line = maxf(turn_line, _table(offset_table, e) * axis_m + _table(chord_table, e) * mean_chord)
	turn_line *= 1.05
	var upper: PackedVector2Array = PackedVector2Array()
	var lower: PackedVector2Array = PackedVector2Array()
	var upper_turn: PackedVector2Array = PackedVector2Array()
	var lower_turn: PackedVector2Array = PackedVector2Array()
	var control: PackedVector2Array = PackedVector2Array()
	for i: int in n:
		var luff_point: Vector2 = mast * (eta[i] * axis_m) + aft * offset_m[i]
		var quarter: Vector2 = luff_point + aft * (0.25 * chord[i])
		lower.append(quarter - mast * (0.5 * width[i]))
		upper.append(quarter + mast * (0.5 * width[i]))
		control.append(luff_point + aft * (0.75 * chord[i]))
		# How far along the sail each leg runs before it turns downwind: to the turn line, or
		# over the sea to the deck if it comes there first (but always past its own bound piece).
		var run_lower: float = turn_line
		var run_upper: float = turn_line
		if over_sea and aft.y < 0.0:
			var past_bound: float = offset_m[i] + 0.25 * chord[i] + 1e-3
			var lower_start_z: float = mast.y * (float(i) / n * axis_m)
			var upper_start_z: float = mast.y * (float(i + 1) / n * axis_m)
			run_lower = minf(turn_line, maxf((lower_start_z - (deck_z + 0.02)) / -aft.y, past_bound))
			run_upper = minf(turn_line, maxf((upper_start_z - (deck_z + 0.02)) / -aft.y, past_bound))
		lower_turn.append(mast * (float(i) / n * axis_m) + aft * run_lower)
		upper_turn.append(mast * (float(i + 1) / n * axis_m) + aft * run_upper)
	for i: int in n:
		var wake_point: Vector2 = 0.5 * (upper_turn[i] + lower_turn[i])
		var control_mirrored: Vector2 = Vector2(control[i].x, 2.0 * sea_z - control[i].y)
		var wake_mirrored_z: float = 2.0 * sea_z - wake_point.y
		for j: int in n:
			var wash: float = _horseshoe(control[i], upper_turn[j], upper[j], lower[j], lower_turn[j])
			# Far downwind each horseshoe is just its two legs; half of what they do there is what
			# they do at the lifting line (Munk): the induced drag follows from it.
			var turn: float = _far_legs(wake_point.y, upper_turn[j].y, lower_turn[j].y)
			if over_sea:
				wash += _horseshoe(control_mirrored, upper_turn[j], upper[j], lower[j], lower_turn[j])
				turn += _far_legs(wake_mirrored_z, upper_turn[j].y, lower_turn[j].y)
			downwash[i * n + j] = wash / (4.0 * PI)
			tilt[i * n + j] = 0.5 * turn / (2.0 * PI)
		# The strip's own two-dimensional part at 3/4 chord.
		downwash[i * n + i] += 1.0 / (PI * chord[i])


## One strip's horseshoe vortex of unit strength, seen from `point`: in from far downwind to the
## upper turn point, along the sail to the bound piece's upper end, down it, back along the sail
## to the lower turn point and away downwind (without the 1 / 4 pi).
static func _horseshoe(point: Vector2, upper_turn: Vector2, upper: Vector2, lower: Vector2, lower_turn: Vector2) -> float:
	var r_ut: Vector2 = point - upper_turn
	var r_u: Vector2 = point - upper
	var r_l: Vector2 = point - lower
	var r_lt: Vector2 = point - lower_turn
	return _leg_out(r_lt) - _leg_out(r_ut) + _piece(r_ut, r_u) + _piece(r_u, r_l) + _piece(r_l, r_lt)


## The same horseshoe far downwind, where it is just its two legs, endless both ways: what they
## do at the height z (without the 1 / 2 pi). A leg at the point's own height does nothing there
## (over the sea the lowest strips' legs all run along the deck, at one height; Vector2 holds
## single-precision numbers, so "the same height" is taken as within a hundredth of a millimetre).
static func _far_legs(z: float, upper_turn_z: float, lower_turn_z: float) -> float:
	var z_lower: float = z - lower_turn_z
	var z_upper: float = z - upper_turn_z
	var turn: float = 0.0
	if absf(z_lower) > 1e-5:
		turn -= 1.0 / z_lower
	if absf(z_upper) > 1e-5:
		turn += 1.0 / z_upper
	return turn


## A straight vortex piece of unit strength from point 1 to point 2, both in the (x, z) plane:
## what it does square to the plane at a point r1 and r2 away from its ends (without the 1 / 4 pi).
static func _piece(r1: Vector2, r2: Vector2) -> float:
	var n1: float = r1.length()
	var n2: float = r2.length()
	var denominator: float = n1 * n2 * (n1 * n2 + r1.dot(r2))
	var scale: float = maxf(n1 * n2, 1e-12)
	if absf(denominator) < 1e-10 * scale * scale:
		return 0.0
	return (n1 + n2) * (r1.y * r2.x - r1.x * r2.y) / denominator


## A vortex of unit strength leaving a point and running downwind (+x) for ever.
static func _leg_out(r: Vector2) -> float:
	var n: float = r.length()
	return -r.y / maxf(n * (n - r.x), 1e-12)
