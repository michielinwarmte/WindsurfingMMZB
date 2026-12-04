class_name SwellRefraction
extends RefCounted
## A sea spot's swell bent by the bottom (PHYSICS_SPEC.md 9.21; first Fuerteventura, Sotavento): each
## swell train's phase over the sea's grid, so its crests turn towards the beach and close up in the
## shallows as a real swell's do, and its height carried along its bent rays.
##
## Why: a swell that arrives at an angle to a beach slows down where the water gets shallow, the end
## of a crest in shallower water more than the end in deeper water, so the crest turns until it runs
## nearly parallel to the beach (refraction; Snell's law, sin(theta) / c the same along a ray). Its
## wavelength gets shorter (a 7.1 s swell: 79 m in deep water, 37 m in 3 m, 22 m in 1 m). A train of
## one fixed direction and length cannot do either, and turning a train's direction from place to
## place tears its crests. What does it without tearing is the train's phase as a field, S(x, z):
## the surface is a * sin(S - omega t + phase0), the crests are where S is the same, the wave vector
## at a place is the gradient of S, and |grad S| = k(h) there, the wave number that the train's
## period has in that depth (omega^2 = g k tanh(k h); the period never changes, only the wave number).
## That is the eikonal equation of geometrical optics; its solution is the time of first arrival
## from the deep water (Fermat's principle, which is Snell's law).
##
## The steps, once per swell train, on the grid of the sea's waves (FetchMap: its nodes and depths):
##   1. In deep water (deeper than half the train's deep-water wavelength, where the bottom changes
##      the wave number by less than 0.4 %) the swell is the plane wave from its direction:
##      S = k0 (d . x). These nodes are fixed.
##   2. Everywhere shallower, S from |grad S| = k(h) by fast sweeping (Zhao 2005): Godunov's upwind
##      update ((S - a) / h)^2 + ((S - b) / h)^2 = k^2 with a, b the smaller neighbour in x and in z,
##      repeated in the four sweeping orders until nothing changes. Exact for a plane wave over a flat
##      bottom; on a straight beach it gives Snell's law.
##   3. The rays' spreading: a ray label psi, constant along each ray (grad S . grad psi = 0, the same
##      upwind stencil, the nodes taken in the order of S: Adalsteinsson and Sethian 1999), psi =
##      (the direction across the swell) . x in deep water. Where rays spread, psi changes slowly
##      across them: the ray tubes' width b0 / b = |grad psi| (across the rays). The energy flux
##      E cg b is kept along a ray (no current, no loss), so E / E0 = (cg0 / cg) (b0 / b): shoaling
##      Ks^2 times refraction Kr^2 = |grad psi|. Held below 4 where rays cross (a caustic, where
##      diffraction keeps a real swell finite).
##   4. The height carried along the rays: the share of the open ocean's swell that the island lets
##      through (SwellExposure) at the deep-water node a ray starts from, then at each node
##      a = Hs0 / 4 * sqrt(share * Kr^2) * Ks (Ks with Kweon and Goda's nonlinear part in the last
##      metres, nonlinear_shoaling(), 9.25), at most the breaker index * h / 4 (a set's wave,
##      crest to trough 4 a for the two trains, breaks at the breaker index times the depth: McCowan's
##      0.78, the swell's own, 9.24). A wave that broke has lost that
##      energy: the share it carries on is lowered, so behind the bar the swell stays small and does
##      not grow back in the deeper water of a channel or the lagoon.
##   5. Next to the land the nodes get the phase and wave vector of their water neighbours carried
##      over (no height), so the picture and the physics mix sensible values in the last cell
##      before the shore.
## Between nodes (LakeWaveField, the shader): the phase is the four nodes' own waves carried to the
## point, sum w_i (S_i + 1/2 k_i . (x - x_i)) with the bilinear weights w_i (exact for a phase that
## bends evenly, any quadratic S), the wave vector and the height mixed bilinearly.

const G: float = 9.81
## A train counts as in deep water deeper than this share of its deep-water wavelength (k h = pi:
## its wave number within 0.4 % of deep water's, its group speed within 0.8 %).
const DEEP_SHARE_OF_LENGTH: float = 0.5
## Where rays crowd together the ray tubes' squeeze Kr^2 is held below this (focusing at a caustic
## is infinite in ray theory; diffraction keeps a real one finite: Kr at most 2).
const MAX_SQUEEZE: float = 4.0
## The sweeps stop when no node's phase changed by more than this (rad), or after MAX_ROUNDS rounds
## of the four sweeping orders.
const SWEEP_TOLERANCE_RAD: float = 1e-7
const MAX_ROUNDS: int = 40
## The order of the nodes by their phase: a sort key floor(S * steps) * KEY_NODES + the node's entry
## (exact in a double for up to 2^21 entries and a phase range of 6.7e7 rad).
const KEY_STEPS_PER_RAD: float = 64.0
const KEY_NODES: float = 2097152.0

## The grid (FetchMap's): this many nodes west to east and north to south, this far apart, the first
## (north-west) one at this game position (north is -Z).
var columns: int = 0
var rows: int = 0
var cell_m: float = 32.0
var x0_m: float = 0.0
var z0_m: float = 0.0
## Per train: its angular frequency (rad/s), its deep-water wave number (rad/m), the direction it
## comes FROM in deep water (degrees), and how many sweeping rounds its phase took.
var train_count: int = 0
var omega: PackedFloat64Array = PackedFloat64Array()
var deep_wave_number: PackedFloat64Array = PackedFloat64Array()
var from_deg: PackedFloat64Array = PackedFloat64Array()
var rounds: PackedInt32Array = PackedInt32Array()
## Per train, per node (row by row from the north), three values a node: the phase without the time
## (rad) and the wave vector's x and z (rad/m). 0 where no wave reaches and nothing is carried over.
var waves: Array[PackedFloat64Array] = []
## Per train, per node: the amplitude (m), before the wind sea's share of the breaking (LakeWaves);
## how far the swell is past breaking there (its height before breaking over the most the depth holds:
## 1 where it starts to break); the ray tubes' squeeze Kr^2.
var amplitude: Array[PackedFloat64Array] = []
var breaking: Array[PackedFloat32Array] = []
var squeeze: Array[PackedFloat32Array] = []

# The four neighbours of every node (the index of a node past the last, `_nodes`, where there is
# none: its phase is INF and it is never done).
var _nodes: int = 0
var _west: PackedInt32Array = PackedInt32Array()
var _east: PackedInt32Array = PackedInt32Array()
var _north: PackedInt32Array = PackedInt32Array()
var _south: PackedInt32Array = PackedInt32Array()


## Bends a swell's trains over a map's bottom. periods_s and from_degs: each train's period (s) and
## the direction it comes FROM in deep water (degrees). hs_offshore_m: the swell's significant height
## out at sea (both trains together). share_at: Callable(x: float, z: float) -> float, the share of
## that swell (0 to 1) that reaches a deep-water point (the island's shelter). breaking_ratio: Hs at
## most this share of the depth (the swell's breaker index: a set's wave, as high as Hs, breaks there).
static func build(map: FetchMap, periods_s: PackedFloat64Array, from_degs: PackedFloat64Array, hs_offshore_m: float,
		share_at: Callable, breaking_ratio: float) -> SwellRefraction:
	var field: SwellRefraction = SwellRefraction.new()
	field.columns = map.columns
	field.rows = map.rows
	field.cell_m = map.cell_m
	field.x0_m = map.x0_m
	field.z0_m = map.z0_m
	field._make_neighbours()
	for t: int in periods_s.size():
		field._add_train(map, periods_s[t], from_degs[t], hs_offshore_m / 4.0, share_at, breaking_ratio)
	return field


## The direction (degrees, FROM) a swell from from_deg arrives from where it starts to feel the bottom
## (9.21): the island's shelter lets only part of the swell's spread through (SwellExposure), so it
## arrives from the energy-weighted mean of the open directions, taken over the deep-water nodes
## next to shallower water (the edge of the deep water, where the bending starts), each weighted by
## the share that reaches it. Only the map's biggest body of water counts: a spot's grid can reach over
## the land to another coast (Sotavento's, over the isthmus to Jandia's Atlantic side, open to the
## north), whose swell is not the spot's. from_deg itself without an exposure or where none arrives.
static func arrival_from_deg(map: FetchMap, exposure: SwellExposure, swell_from_deg: float, period_s: float) -> float:
	if exposure == null:
		return swell_from_deg
	var deep_depth: float = DEEP_SHARE_OF_LENGTH * G * period_s * period_s / TAU
	var main_water: PackedByteArray = _biggest_body_of_water(map)
	var energy: float = 0.0
	var turned: float = 0.0
	for row: int in map.rows:
		for column: int in map.columns:
			var i: int = row * map.columns + column
			if main_water[i] == 0 or map.depth_m[i] < deep_depth or not _next_to_shallow_water(map, column, row, deep_depth):
				continue
			var at: Vector2 = map.node_position(column, row)
			var share: float = exposure.share_at(at.x, at.y, swell_from_deg)
			energy += share
			turned += share * (exposure.arrival_from_deg(at.x, at.y, swell_from_deg) - swell_from_deg)
	return swell_from_deg + turned / energy if energy > 0.0 else swell_from_deg


## The wave number (rad/m) of a wave of angular frequency omega_rad_s in water depth_m deep: the root
## of omega^2 = g k tanh(k h) (linear theory), from Fenton and McKee's (1990) explicit approximation
## (within 1.7 %) and three Newton steps. 0 on land.
static func wave_number(omega_rad_s: float, depth_m: float) -> float:
	if depth_m <= 0.0:
		return 0.0
	var deep: float = omega_rad_s * omega_rad_s / G
	if deep * depth_m > 10.0:
		return deep
	var k: float = deep / pow(tanh(pow(deep * depth_m, 0.75)), 2.0 / 3.0)
	for step: int in 3:
		var t: float = tanh(k * depth_m)
		k -= (G * k * t - omega_rad_s * omega_rad_s) / (G * t + G * k * depth_m * (1.0 - t * t))
	return k


## Linear theory's shoaling for a wave of angular frequency omega_rad_s whose wave number in depth_m
## is k: sqrt(cg_deep / cg), at most 2 (LakeWaves.shoaling_coefficient(), with the wave number known).
static func shoaling(omega_rad_s: float, k: float, depth_m: float) -> float:
	var kh: float = k * depth_m
	if kh > 10.0 or k <= 0.0:
		return 1.0
	var group: float = 0.5 * (1.0 + 2.0 * kh / sinh(2.0 * kh)) * omega_rad_s / k
	return minf(sqrt(G / (2.0 * omega_rad_s) / group), 2.0)


## Nonlinear shoaling (9.25): in the last metres before breaking a real wave grows faster than linear
## theory says (Shuto 1974's cnoidal theory, three regimes by the Ursell number). Kweon and Goda (1996)
## fitted Shuto's theory to laboratory measurements on mild slopes in one formula (as Mendes 2023, eq. 16,
## prints it for the steepness, here for the height): Ks = Ks_linear + 0.0015 (h / L0)^-2.87 (H0' / L0)^1.27,
## with L0 the deep-water wavelength and H0' the equivalent deep-water height (refracted, unshoaled). It is
## linear theory's to within a per cent for k0 h above about 0.25 ("Numerical study on regular wave shoaling",
## J. Marine Science and Engineering 8, 334, 2020, which also found it a little low below k0 h = 0.2) and
## grows fast below. Shuto's own curve was found above the measurements (ICCE 1982); this is its refit.
const NONLINEAR_SHOALING_COEFFICIENT: float = 0.0015
const NONLINEAR_SHOALING_DEPTH_POWER: float = -2.87
const NONLINEAR_SHOALING_STEEPNESS_POWER: float = 1.27


## The shoaling coefficient with Kweon and Goda's nonlinear part (see above): `linear` linear theory's,
## in depth_m, for a wave of deep-water length deep_length_m and equivalent deep-water height
## deep_height_m.
static func nonlinear_shoaling(linear: float, depth_m: float, deep_length_m: float, deep_height_m: float) -> float:
	if depth_m <= 0.0 or deep_height_m <= 0.0 or deep_length_m <= 0.0:
		return linear
	return linear + NONLINEAR_SHOALING_COEFFICIENT * pow(depth_m / deep_length_m, NONLINEAR_SHOALING_DEPTH_POWER) \
		* pow(deep_height_m / deep_length_m, NONLINEAR_SHOALING_STEEPNESS_POWER)


## The refracted, unshoaled amplitude r (m) a train needs to be `height_m` high (amplitude) in depth_m with
## the nonlinear shoaling (nonlinear_shoaling() of linear theory's `linear`): r (Ks_linear + c (4 r)^1.27)
## = height_m, c = 0.0015 (h / L0)^-2.87 / L0^1.27; it grows with r, so Newton from r = height_m / Ks_linear
## (the answer without the nonlinear part, never smaller) converges in a few steps.
static func refracted_for_height(height_m: float, linear: float, depth_m: float, deep_length_m: float) -> float:
	if height_m <= 0.0 or linear <= 0.0:
		return 0.0
	var c: float = NONLINEAR_SHOALING_COEFFICIENT * pow(depth_m / deep_length_m, NONLINEAR_SHOALING_DEPTH_POWER) \
		* pow(4.0 / deep_length_m, NONLINEAR_SHOALING_STEEPNESS_POWER)
	var power: float = NONLINEAR_SHOALING_STEEPNESS_POWER
	var r: float = height_m / linear
	for step: int in 30:
		var f: float = r * linear + c * pow(r, 1.0 + power) - height_m
		var df: float = linear + (1.0 + power) * c * pow(r, power)
		var next: float = maxf(r - f / df, 0.0)
		if absf(next - r) < 1e-12:
			return next
		r = next
	return r


## The amplitude (m) of a wave's bound second harmonic, Stokes' second order (Dean and Dalrymple 1991,
## ch. 11): a2 = (k a² / 4) cosh(kh) (2 + cosh(2 kh)) / sinh³(kh) for a wave of wave number k and
## amplitude a in water where tanh(kh) = tanh_kh (k a² / 2 in deep water; growing fast as the water
## gets shallow), at most a / 4: beyond it the wave would show a second crest in its trough, which a
## real wave there does not (it is past Stokes' theory, a cnoidal wave).
static func second_harmonic_m(k: float, a: float, tanh_kh: float) -> float:
	if a <= 0.0 or k <= 0.0:
		return 0.0
	var kh: float = atanh(clampf(tanh_kh, 1e-6, 0.9999))
	var shape: float = cosh(kh) * (2.0 + cosh(2.0 * kh)) / pow(sinh(kh), 3.0)
	return minf(0.25 * k * a * a * shape, 0.25 * a)


## One train's phase, wave vector and wave number at a game position, into out (3 values: the phase
## without the time, rad; the wave vector's x and z, rad/m): the four nearest nodes' own waves carried
## to the point (see the top of this file). Zeros off the grid.
func local_wave(train: int, x: float, z: float, out: PackedFloat64Array) -> void:
	out.resize(3)
	var fx: float = (x - x0_m) / cell_m
	var fz: float = (z - z0_m) / cell_m
	if fx < 0.0 or fz < 0.0 or fx >= columns - 1.0 or fz >= rows - 1.0:
		out.fill(0.0)
		return
	var column: int = int(fx)
	var row: int = int(fz)
	var tx: float = fx - column
	var tz: float = fz - row
	var values: PackedFloat64Array = waves[train]
	var nw: int = (row * columns + column) * 3
	var sw: int = nw + columns * 3
	var w_nw: float = (1.0 - tx) * (1.0 - tz)
	var w_ne: float = tx * (1.0 - tz)
	var w_sw: float = (1.0 - tx) * tz
	var w_se: float = tx * tz
	var west_m: float = tx * cell_m          # from the west nodes to the point
	var east_m: float = (tx - 1.0) * cell_m  # from the east nodes
	var north_m: float = tz * cell_m
	var south_m: float = (tz - 1.0) * cell_m
	out[0] = w_nw * (values[nw] + 0.5 * (values[nw + 1] * west_m + values[nw + 2] * north_m)) \
		+ w_ne * (values[nw + 3] + 0.5 * (values[nw + 4] * east_m + values[nw + 5] * north_m)) \
		+ w_sw * (values[sw] + 0.5 * (values[sw + 1] * west_m + values[sw + 2] * south_m)) \
		+ w_se * (values[sw + 3] + 0.5 * (values[sw + 4] * east_m + values[sw + 5] * south_m))
	out[1] = w_nw * values[nw + 1] + w_ne * values[nw + 4] + w_sw * values[sw + 1] + w_se * values[sw + 4]
	out[2] = w_nw * values[nw + 2] + w_ne * values[nw + 5] + w_sw * values[sw + 2] + w_se * values[sw + 5]


## The direction (degrees, FROM, as the wind) a train arrives from at node i (0 where none does).
func node_from_deg(train: int, i: int) -> float:
	var kx: float = waves[train][3 * i + 1]
	var kz: float = waves[train][3 * i + 2]
	if kx == 0.0 and kz == 0.0:
		return 0.0
	# The wave travels along (kx, kz); it comes from the opposite bearing (north is -z, east +x).
	return fposmod(rad_to_deg(atan2(-kx, kz)), 360.0)


# ---------------------------------------------------------------- building

func _make_neighbours() -> void:
	_nodes = columns * rows
	_west.resize(_nodes)
	_east.resize(_nodes)
	_north.resize(_nodes)
	_south.resize(_nodes)
	for row: int in rows:
		for column: int in columns:
			var i: int = row * columns + column
			_west[i] = i - 1 if column > 0 else _nodes
			_east[i] = i + 1 if column < columns - 1 else _nodes
			_north[i] = i - columns if row > 0 else _nodes
			_south[i] = i + columns if row < rows - 1 else _nodes


## 1 for each node of the map's biggest body of water (the most water nodes joined side by side), 0
## for the rest.
static func _biggest_body_of_water(map: FetchMap) -> PackedByteArray:
	var nodes: int = map.columns * map.rows
	var body: PackedInt32Array = PackedInt32Array()
	body.resize(nodes)
	body.fill(-1)
	var biggest: int = -1
	var biggest_size: int = 0
	var bodies: int = 0
	var queue: PackedInt32Array = PackedInt32Array()
	for start: int in nodes:
		if body[start] >= 0 or map.depth_m[start] <= 0.0:
			continue
		# Flood this body of water from `start`.
		queue.resize(0)
		queue.append(start)
		body[start] = bodies
		var head: int = 0
		while head < queue.size():
			var i: int = queue[head]
			head += 1
			var column: int = i % map.columns
			for other: int in [i - 1 if column > 0 else -1, i + 1 if column < map.columns - 1 else -1, i - map.columns, i + map.columns]:
				if other >= 0 and other < nodes and body[other] < 0 and map.depth_m[other] > 0.0:
					body[other] = bodies
					queue.append(other)
		if queue.size() > biggest_size:
			biggest_size = queue.size()
			biggest = bodies
		bodies += 1
	var main: PackedByteArray = PackedByteArray()
	main.resize(nodes)
	for i: int in nodes:
		main[i] = 1 if body[i] == biggest and biggest >= 0 else 0
	return main


static func _next_to_shallow_water(map: FetchMap, column: int, row: int, deep_depth: float) -> bool:
	for step: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var c: int = column + step.x
		var r: int = row + step.y
		if c < 0 or r < 0 or c >= map.columns or r >= map.rows:
			continue
		var depth: float = map.depth_m[r * map.columns + c]
		if depth > 0.0 and depth < deep_depth:
			return true
	return false


func _node_x(i: int) -> float:
	return x0_m + (i % columns) * cell_m


func _node_z(i: int) -> float:
	return z0_m + int(i / float(columns)) * cell_m


## One train: steps 1 to 5 of the top of this file.
func _add_train(map: FetchMap, period_s: float, train_from_deg: float, offshore_amplitude_m: float, share_at: Callable,
		breaking_ratio: float) -> void:
	var w: float = TAU / period_s
	var k0: float = w * w / G
	# The direction the train travels (x, z), in doubles (a Vector2 holds single precision, which would
	# put micro-radians of error into a phase of hundreds of radians).
	var bearing: float = deg_to_rad(train_from_deg + 180.0)
	var travel_x: float = sin(bearing)
	var travel_z: float = -cos(bearing)
	# Step 1: the wave number everywhere, and the deep water's plane wave. With no water deep enough
	# (not a sea spot), the deepest water stands for it.
	var deep_depth: float = DEEP_SHARE_OF_LENGTH * TAU / k0
	var deepest: float = 0.0
	for depth: float in map.depth_m:
		deepest = maxf(deepest, depth)
	deep_depth = minf(deep_depth, deepest)
	var k_node: PackedFloat64Array = PackedFloat64Array()
	k_node.resize(_nodes)
	k_node.fill(0.0)
	var phase: PackedFloat64Array = PackedFloat64Array()
	phase.resize(_nodes + 1)
	phase.fill(INF)
	var fixed: PackedByteArray = PackedByteArray()
	fixed.resize(_nodes + 1)
	fixed.fill(0)
	var active: PackedInt32Array = PackedInt32Array()
	for i: int in _nodes:
		var depth: float = map.depth_m[i]
		if depth <= 0.0:
			continue
		k_node[i] = SwellRefraction.wave_number(w, depth)
		if depth >= deep_depth:
			phase[i] = k0 * (travel_x * _node_x(i) + travel_z * _node_z(i))
			fixed[i] = 1
		else:
			active.append(i)
	# Step 2: the phase in the shallower water.
	rounds.append(_sweep(active, k_node, phase))
	# Steps 3 and 4 take the nodes in the order of their phase.
	var order: PackedInt32Array = _order_by_phase(active, phase)
	var psi: PackedFloat64Array = PackedFloat64Array()
	psi.resize(_nodes + 1)
	psi.fill(0.0)
	var done: PackedByteArray = fixed.duplicate()
	for i: int in _nodes:
		if fixed[i] == 1:
			psi[i] = -travel_z * _node_x(i) + travel_x * _node_z(i)  # across the swell
	_carry_along_rays(order, active, phase, done, psi)
	var wave_values: PackedFloat64Array = _wave_vectors(k_node, phase, fixed, k0, travel_x, travel_z)
	var squeezes: PackedFloat32Array = _squeezes(active, phase, psi, done, wave_values, fixed)
	var amplitudes: PackedFloat64Array = PackedFloat64Array()
	amplitudes.resize(_nodes)
	amplitudes.fill(0.0)
	var breakings: PackedFloat32Array = PackedFloat32Array()
	breakings.resize(_nodes)
	breakings.fill(0.0)
	_carry_heights(map, order, active, phase, fixed, w, k_node, squeezes, offshore_amplitude_m, share_at, breaking_ratio,
		amplitudes, breakings)
	# Step 5: the phase carried over to the nodes next to the water.
	_carry_over_to_the_shore(wave_values, phase)
	train_count += 1
	omega.append(w)
	deep_wave_number.append(k0)
	from_deg.append(train_from_deg)
	waves.append(wave_values)
	amplitude.append(amplitudes)
	breaking.append(breakings)
	squeeze.append(squeezes)


## Fast sweeping (step 2): the active nodes in the four orders (rows down and up, columns east and
## west) until no phase changes by more than SWEEP_TOLERANCE_RAD. Returns the number of rounds.
func _sweep(active: PackedInt32Array, k_node: PackedFloat64Array, phase: PackedFloat64Array) -> int:
	var count: int = active.size()
	if count == 0:
		return 0
	# The active nodes row by row from the north, west to east (order 0; backwards: order 3), and row by
	# row with each row east to west (order 1; backwards: order 2).
	var rows_reversed: PackedInt32Array = PackedInt32Array()
	var start: int = 0
	while start < count:
		var row: int = int(active[start] / float(columns))
		var finish: int = start
		while finish < count and int(active[finish] / float(columns)) == row:
			finish += 1
		for j: int in range(finish - 1, start - 1, -1):
			rows_reversed.append(active[j])
		start = finish
	var step_cost: PackedFloat64Array = PackedFloat64Array()
	step_cost.resize(_nodes)
	for i: int in active:
		step_cost[i] = k_node[i] * cell_m
	var done_rounds: int = 0
	while done_rounds < MAX_ROUNDS:
		var changed: float = 0.0
		changed = maxf(changed, _sweep_once(active, false, step_cost, phase))
		changed = maxf(changed, _sweep_once(rows_reversed, false, step_cost, phase))
		changed = maxf(changed, _sweep_once(rows_reversed, true, step_cost, phase))
		changed = maxf(changed, _sweep_once(active, true, step_cost, phase))
		done_rounds += 1
		if changed < SWEEP_TOLERANCE_RAD:
			break
	return done_rounds


## One sweep through `nodes` (backwards when asked): Godunov's upwind update of each node's phase from
## its smaller neighbour in x (a) and in z (b), the step's cost f = k h. Returns the largest change.
func _sweep_once(nodes: PackedInt32Array, backwards: bool, step_cost: PackedFloat64Array, phase: PackedFloat64Array) -> float:
	var changed: float = 0.0
	var count: int = nodes.size()
	for j: int in count:
		var i: int = nodes[count - 1 - j] if backwards else nodes[j]
		var a: float = minf(phase[_west[i]], phase[_east[i]])
		var b: float = minf(phase[_north[i]], phase[_south[i]])
		if b < a:
			var swap: float = a
			a = b
			b = swap
		if a == INF:
			continue
		var f: float = step_cost[i]
		var next: float = a + f
		var gap: float = b - a
		if gap < f:
			next = 0.5 * (a + b + sqrt(2.0 * f * f - gap * gap))
		var before: float = phase[i]
		if next < before:
			phase[i] = next
			changed = maxf(changed, before - next)
	return changed


## The active nodes the waves reached, in the order of their phase (the deep water's first).
func _order_by_phase(active: PackedInt32Array, phase: PackedFloat64Array) -> PackedInt32Array:
	var lowest: float = INF
	for i: int in active:
		lowest = minf(lowest, phase[i])
	var keys: PackedFloat64Array = PackedFloat64Array()
	for j: int in active.size():
		var value: float = phase[active[j]]
		if value < INF:
			keys.append(floorf((value - lowest) * KEY_STEPS_PER_RAD) * KEY_NODES + j)
	keys.sort()
	var order: PackedInt32Array = PackedInt32Array()
	order.resize(keys.size())
	for n: int in keys.size():
		order[n] = int(fmod(keys[n], KEY_NODES))
	return order


## Carries a value along the rays (steps 3 and 4): each node in the order of the phase takes the
## mean of its upwind neighbours' values, weighted by how much of the phase it gained from each
## (grad S . grad v = 0 with the upwind stencil). `values` holds the deep water's; every node done gets
## one.
func _carry_along_rays(order: PackedInt32Array, active: PackedInt32Array, phase: PackedFloat64Array, done: PackedByteArray,
		values: PackedFloat64Array) -> void:
	for n: int in order.size():
		var i: int = active[order[n]]
		var upwind: Vector4 = _upwind(i, phase, done)
		var x_node: int = int(upwind.x)
		var z_node: int = int(upwind.z)
		var total: float = upwind.y + upwind.w
		if total > 0.0:
			values[i] = (upwind.y * values[x_node] + upwind.w * values[z_node]) / total
		else:
			values[i] = _any_done_neighbour(i, done, values)
		done[i] = 1


## A node's upwind neighbours: the smaller-phase neighbour in x and in z, and how much phase the node
## gained from each (0 when that neighbour is not done or not smaller). (x node, its weight, z node,
## its weight).
func _upwind(i: int, phase: PackedFloat64Array, done: PackedByteArray) -> Vector4:
	var x_node: int = _west[i] if phase[_west[i]] <= phase[_east[i]] else _east[i]
	var z_node: int = _north[i] if phase[_north[i]] <= phase[_south[i]] else _south[i]
	var x_weight: float = maxf(phase[i] - phase[x_node], 0.0) if done[x_node] == 1 else 0.0
	var z_weight: float = maxf(phase[i] - phase[z_node], 0.0) if done[z_node] == 1 else 0.0
	return Vector4(x_node, x_weight, z_node, z_weight)


func _any_done_neighbour(i: int, done: PackedByteArray, values: PackedFloat64Array) -> float:
	var total: float = 0.0
	var count: int = 0
	for other: int in [_west[i], _east[i], _north[i], _south[i]]:
		if done[other] == 1:
			total += values[other]
			count += 1
	return total / count if count > 0 else 0.0


## The wave vector at every node the waves reached: its direction from the phase's slope (central
## differences where both neighbours have a phase, one-sided at the edge of the water), its length the
## wave number of the depth there; the deep water's plane wave exactly. Three values a node (the
## phase, the wave vector's x and z), zeros where no wave reaches.
func _wave_vectors(k_node: PackedFloat64Array, phase: PackedFloat64Array, fixed: PackedByteArray, k0: float,
		travel_x: float, travel_z: float) -> PackedFloat64Array:
	var values: PackedFloat64Array = PackedFloat64Array()
	values.resize(_nodes * 3)
	values.fill(0.0)
	for i: int in _nodes:
		if phase[i] == INF:
			continue
		values[3 * i] = phase[i]
		var kx: float = k0 * travel_x
		var kz: float = k0 * travel_z
		if fixed[i] == 0:
			var slope_x: float = _difference(phase, i, _west[i], _east[i]) / cell_m
			var slope_z: float = _difference(phase, i, _north[i], _south[i]) / cell_m
			var slope: float = sqrt(slope_x * slope_x + slope_z * slope_z)
			if slope > 0.0:
				kx = slope_x / slope * k_node[i]
				kz = slope_z / slope * k_node[i]
		values[3 * i + 1] = kx
		values[3 * i + 2] = kz
	return values


## The slope (x, z) of a field at node i, from the neighbours that have a value (< INF): central
## differences where both have one, one-sided where one has.
func _slope(i: int, field: PackedFloat64Array) -> Vector2:
	return Vector2(_difference(field, i, _west[i], _east[i]), _difference(field, i, _north[i], _south[i])) / cell_m


func _difference(field: PackedFloat64Array, i: int, before: int, after: int) -> float:
	var has_before: bool = field[before] < INF
	var has_after: bool = field[after] < INF
	if has_before and has_after:
		return 0.5 * (field[after] - field[before])
	if has_after:
		return field[after] - field[i]
	if has_before:
		return field[i] - field[before]
	return 0.0


## The ray tubes' squeeze Kr^2 = |grad psi| across the rays at every active node the waves reached
## (step 3); 1 in the deep water.
func _squeezes(active: PackedInt32Array, phase: PackedFloat64Array, psi: PackedFloat64Array, done: PackedByteArray,
		wave_values: PackedFloat64Array, fixed: PackedByteArray) -> PackedFloat32Array:
	var squeezes: PackedFloat32Array = PackedFloat32Array()
	squeezes.resize(_nodes)
	squeezes.fill(0.0)
	for i: int in _nodes:
		if fixed[i] == 1:
			squeezes[i] = 1.0
	# psi where it is known, INF elsewhere, for the slopes.
	var known: PackedFloat64Array = PackedFloat64Array()
	known.resize(_nodes + 1)
	known.fill(INF)
	for i: int in _nodes:
		if done[i] == 1:
			known[i] = psi[i]
	for i: int in active:
		if phase[i] == INF:
			continue
		var slope: Vector2 = _slope(i, known)
		var along: Vector2 = Vector2(wave_values[3 * i + 1], wave_values[3 * i + 2])
		if along.length_squared() > 0.0:
			along = along.normalized()
			slope -= along * slope.dot(along)
		squeezes[i] = minf(slope.length(), MAX_SQUEEZE)
	return squeezes


## Step 4: the share of the swell each node gets carried along the rays from the deep water, the
## height there, and the breaking (its energy lost).
func _carry_heights(map: FetchMap, order: PackedInt32Array, active: PackedInt32Array, phase: PackedFloat64Array,
		fixed: PackedByteArray, w: float, k_node: PackedFloat64Array, squeezes: PackedFloat32Array, offshore_amplitude_m: float,
		share_at: Callable, breaking_ratio: float, amplitudes: PackedFloat64Array, breakings: PackedFloat32Array) -> void:
	var share: PackedFloat64Array = PackedFloat64Array()
	share.resize(_nodes + 1)
	share.fill(0.0)
	var deep_length_m: float = TAU * G / (w * w)
	var done: PackedByteArray = fixed.duplicate()
	for i: int in _nodes:
		if fixed[i] == 0:
			continue
		share[i] = clampf(share_at.call(_node_x(i), _node_z(i)), 0.0, 1.0)
		var depth: float = map.depth_m[i]
		var deep_amplitude: float = offshore_amplitude_m * sqrt(share[i]) * SwellRefraction.shoaling(w, k_node[i], depth)
		_set_height(i, deep_amplitude, breaking_ratio * depth / 4.0, share, amplitudes, breakings)
	for n: int in order.size():
		var i: int = active[order[n]]
		var upwind: Vector4 = _upwind(i, phase, done)
		var total: float = upwind.y + upwind.w
		if total > 0.0:
			share[i] = (upwind.y * share[int(upwind.x)] + upwind.w * share[int(upwind.z)]) / total
		else:
			share[i] = _any_done_neighbour(i, done, share)
		done[i] = 1
		var depth: float = map.depth_m[i]
		# Refracted but not yet shoaled: the train's amplitude as if in deep water, and its swell's
		# equivalent deep-water height H0' (the two trains, 4 a), for the nonlinear shoaling (9.25).
		var refracted: float = offshore_amplitude_m * sqrt(share[i] * squeezes[i])
		var linear: float = SwellRefraction.shoaling(w, k_node[i], depth)
		var unbroken: float = refracted * SwellRefraction.nonlinear_shoaling(linear, depth, deep_length_m, 4.0 * refracted)
		var cap: float = breaking_ratio * depth / 4.0
		breakings[i] = unbroken / cap if cap > 0.0 else 0.0
		if unbroken <= cap:
			amplitudes[i] = unbroken
			continue
		# It breaks: the energy it carries on is what leaves it exactly at the most the depth holds. The
		# nonlinear shoaling grows with the height itself, so that is solved for, not scaled.
		amplitudes[i] = cap
		var held: float = SwellRefraction.refracted_for_height(cap, linear, depth, deep_length_m)
		share[i] *= (held / refracted) * (held / refracted) if refracted > 0.0 else 0.0


## A node's height: the unbroken one, or the most the depth holds (cap) when it is more; then the
## share the ray carries on is lowered by the energy the breaking took.
func _set_height(i: int, unbroken: float, cap: float, share: PackedFloat64Array, amplitudes: PackedFloat64Array,
		breakings: PackedFloat32Array) -> void:
	var ratio: float = unbroken / cap if cap > 0.0 else 0.0
	breakings[i] = ratio
	if ratio > 1.0:
		amplitudes[i] = cap
		share[i] /= ratio * ratio
	else:
		amplitudes[i] = unbroken


## Step 5: nodes without a wave (land, and water no wave reaches) next to nodes with one get their
## neighbours' waves carried over (the phase moved on by the wave vector), twice, so every cell that
## touches the water mixes sensible phases. No height.
func _carry_over_to_the_shore(wave_values: PackedFloat64Array, phase: PackedFloat64Array) -> void:
	var has_wave: PackedByteArray = PackedByteArray()
	has_wave.resize(_nodes + 1)
	has_wave.fill(0)
	for i: int in _nodes:
		if phase[i] < INF:
			has_wave[i] = 1
	for pass_index: int in 2:
		var filled: PackedInt32Array = PackedInt32Array()
		for i: int in _nodes:
			if has_wave[i] == 1:
				continue
			var total: Vector3 = Vector3.ZERO
			var count: int = 0
			for other: int in [_west[i], _east[i], _north[i], _south[i]]:
				if has_wave[other] == 0:
					continue
				var kx: float = wave_values[3 * other + 1]
				var kz: float = wave_values[3 * other + 2]
				var carried: float = wave_values[3 * other] + kx * (_node_x(i) - _node_x(other)) + kz * (_node_z(i) - _node_z(other))
				total += Vector3(carried, kx, kz)
				count += 1
			if count == 0:
				continue
			total /= count
			wave_values[3 * i] = total.x
			wave_values[3 * i + 1] = total.y
			wave_values[3 * i + 2] = total.z
			filled.append(i)
		for i: int in filled:
			has_wave[i] = 1
