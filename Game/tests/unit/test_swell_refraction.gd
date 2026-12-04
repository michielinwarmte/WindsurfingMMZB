extends GutTest
## A sea spot's swell bent by the bottom (SwellRefraction, PHYSICS_SPEC.md 9.21), checked against what
## linear theory says exactly: a plane wave over a flat bottom stays a plane wave; on a straight beach
## that slopes evenly a swell turns by Snell's law (k sin(theta) the same everywhere along the
## beach) and its height changes by shoaling times refraction, sqrt(cos(theta0) / cos(theta)); a wave
## that broke on a bar stays small behind it.

const PERIOD_S: float = 7.1
const G: float = 9.81


## A grid over a beach that runs north-south with the land to the east: the depth falls by `slope`
## per metre towards the west from the waterline at x = 0, down to `deepest_m`; land east of 0.
func _beach(cell_m: float, slope: float, deepest_m: float) -> FetchMap:
	var map: FetchMap = FetchMap.new()
	map.cell_m = cell_m
	map.x0_m = -3000.0
	map.z0_m = -3000.0
	map.columns = int(3200.0 / cell_m) + 1
	map.rows = int(6000.0 / cell_m) + 1
	map.depth_m.resize(map.columns * map.rows)
	for row: int in map.rows:
		for column: int in map.columns:
			var x: float = map.x0_m + column * cell_m
			map.depth_m[row * map.columns + column] = minf(slope * -x, deepest_m)
	return map


## The angle (degrees) between a wave vector and the beach's normal (+x, towards the land).
func _angle_off_normal_deg(kx: float, kz: float) -> float:
	return rad_to_deg(atan2(absf(kz), kx))


func _node(map: FetchMap, x: float, z: float) -> int:
	return int(round((z - map.z0_m) / map.cell_m)) * map.columns + int(round((x - map.x0_m) / map.cell_m))


func _all_one(_x: float, _z: float) -> float:
	return 1.0


func test_the_wave_number_solves_the_dispersion_relation() -> void:
	var omega: float = TAU / PERIOD_S
	for depth: float in [0.3, 1.0, 3.0, 10.0, 40.0, 500.0]:
		var k: float = SwellRefraction.wave_number(omega, depth)
		assert_almost_eq(G * k * tanh(k * depth), omega * omega, 1e-9 * omega * omega, "omega^2 = g k tanh(k h) in %.1f m" % depth)
	assert_almost_eq(SwellRefraction.wave_number(omega, 500.0), omega * omega / G, 1e-12, "deep water: k = omega^2 / g")
	assert_eq(SwellRefraction.wave_number(omega, 0.0), 0.0, "no wave on land")
	# The same shoaling as LakeWaves' (which finds the wave number itself).
	for depth: float in [1.0, 5.0, 20.0]:
		var k: float = SwellRefraction.wave_number(omega, depth)
		assert_almost_eq(SwellRefraction.shoaling(omega, k, depth), LakeWaves.shoaling_coefficient(PERIOD_S, depth), 1e-9)


func test_nonlinear_shoaling_is_kweon_and_godas() -> void:
	# Ks = Ks_linear + 0.0015 (h / L0)^-2.87 (H0' / L0)^1.27 (Kweon and Goda 1996): at h / L0 = 0.02 and
	# H0' / L0 = 0.01 the nonlinear part is 0.0015 x 75170 x 0.002885 = 0.325 (worked by hand); in deep
	# water nothing; growing fast in the last metres.
	assert_almost_eq(SwellRefraction.nonlinear_shoaling(1.2, 1.0, 50.0, 0.5), 1.2 + 0.0015 * pow(0.02, -2.87) * pow(0.01, 1.27), 1e-12)
	assert_almost_eq(SwellRefraction.nonlinear_shoaling(1.2, 1.0, 50.0, 0.5) - 1.2, 0.325, 0.002, "by hand")
	assert_almost_eq(SwellRefraction.nonlinear_shoaling(1.0, 30.0, 50.0, 0.5), 1.0, 1e-4, "deep water: linear theory's")
	assert_eq(SwellRefraction.nonlinear_shoaling(1.0, 1.0, 50.0, 0.0), 1.0, "no wave: nothing")
	# The breaking's inverse: the refracted amplitude that shoals to a given height.
	var r: float = SwellRefraction.refracted_for_height(0.2, 1.2, 1.0, 50.0)
	assert_almost_eq(r * SwellRefraction.nonlinear_shoaling(1.2, 1.0, 50.0, 4.0 * r), 0.2, 1e-9, "r shoals to the height asked")
	var omega: float = TAU / 5.6
	var deep_length: float = TAU * G / (omega * omega)
	var gain: Array[float] = []
	for depth: float in [4.0, 2.0, 1.5, 1.0]:
		var k: float = SwellRefraction.wave_number(omega, depth)
		var linear: float = SwellRefraction.shoaling(omega, k, depth)
		gain.append(SwellRefraction.nonlinear_shoaling(linear, depth, deep_length, 0.42) / linear)
	assert_lt(gain[0], 1.01, "4 m: within a per cent of linear theory")
	assert_gt(gain[3], 1.15, "1 m: well above it")
	gut.p("Sotavento's swell (5.6 s, H0' 0.42 m): the nonlinear part adds %.1f, %.1f, %.1f and %.1f %% at 4, 2, 1.5 and 1 m" % [
		100.0 * (gain[0] - 1.0), 100.0 * (gain[1] - 1.0), 100.0 * (gain[2] - 1.0), 100.0 * (gain[3] - 1.0)])


func test_the_second_harmonic_is_stokes() -> void:
	# Stokes' second order: in deep water a2 = k a² / 2; in shallow water it grows fast (the crests rise
	# and the troughs lift), held at a / 4.
	var omega: float = TAU / 5.6
	var a: float = 0.2
	var deep_k: float = omega * omega / G
	assert_almost_eq(SwellRefraction.second_harmonic_m(deep_k, a, 1.0), deep_k * a * a / 2.0, 0.001 * deep_k * a * a, "deep water: k a² / 2")
	var before: float = 0.0
	for depth: float in [20.0, 8.0, 4.0, 2.0]:
		var k: float = SwellRefraction.wave_number(omega, depth)
		var a2: float = SwellRefraction.second_harmonic_m(k, a, tanh(k * depth))
		assert_gt(a2, before, "%.0f m: bigger in shallower water" % depth)
		before = a2
	var k_1m: float = SwellRefraction.wave_number(omega, 0.5)
	assert_almost_eq(SwellRefraction.second_harmonic_m(k_1m, a, tanh(k_1m * 0.5)), a / 4.0, 1e-12, "held at a / 4")


func test_over_a_flat_deep_bottom_the_swell_stays_a_plane_wave() -> void:
	var map: FetchMap = _beach(32.0, 0.0, 0.0)
	map.depth_m.fill(200.0)
	var field: SwellRefraction = SwellRefraction.build(map, PackedFloat64Array([PERIOD_S]), PackedFloat64Array([300.0]), 0.8,
		Callable(self, "_all_one"), 0.6)
	var k0: float = pow(TAU / PERIOD_S, 2.0) / G
	var travel_x: float = sin(deg_to_rad(120.0))
	var travel_z: float = -cos(deg_to_rad(120.0))
	var out: PackedFloat64Array = PackedFloat64Array()
	for at: PackedFloat64Array in [PackedFloat64Array([-2500.0, -1234.5]), PackedFloat64Array([-17.0, 2000.0]), PackedFloat64Array([-1500.3, 7.7])]:
		field.local_wave(0, at[0], at[1], out)
		assert_almost_eq(out[0], k0 * (travel_x * at[0] + travel_z * at[1]), 1e-9, "the phase is k0 (d . x) between the nodes too")
		assert_almost_eq(out[1], k0 * travel_x, 1e-12)
		assert_almost_eq(out[2], k0 * travel_z, 1e-12)
	var middle: int = _node(map, -1500.0, 0.0)
	assert_almost_eq(field.amplitude[0][middle], 0.2, 1e-9, "Hs 0.8 m out at sea: each of the swell's two trains a = Hs / 4")
	assert_almost_eq(field.node_from_deg(0, middle), 300.0, 1e-6, "it comes from where it came from")


func test_on_a_straight_beach_the_swell_turns_by_snells_law() -> void:
	# A beach sloping 1 in 50, the swell from 45 degrees off its normal out at sea (from the north-west,
	# travelling south-east onto a beach facing west). Linear theory: k sin(theta) = k0 sin(theta0),
	# Kr^2 = cos(theta0) / cos(theta), a = a0 Ks Kr. Measured at 10, 5 and 2 m of water, on the game's
	# 32 m cells and on finer 16 m ones.
	for cell: float in [32.0, 16.0]:
		var map: FetchMap = _beach(cell, 0.02, 60.0)
		var field: SwellRefraction = SwellRefraction.build(map, PackedFloat64Array([PERIOD_S]), PackedFloat64Array([315.0]), 0.2,
			Callable(self, "_all_one"), 0.6)
		var omega: float = TAU / PERIOD_S
		var k0: float = omega * omega / G
		for wanted_depth: float in [10.0, 5.0, 2.0]:
			var i: int = _node(map, -wanted_depth / 0.02, 1000.0)
			var depth: float = map.depth_m[i]  # the node's own depth
			var k: float = SwellRefraction.wave_number(omega, depth)
			var theta: float = asin(k0 / k * sin(deg_to_rad(45.0)))
			var kx: float = field.waves[0][3 * i + 1]
			var kz: float = field.waves[0][3 * i + 2]
			var angle: float = _angle_off_normal_deg(kx, kz)
			var squeeze_exact: float = cos(deg_to_rad(45.0)) / cos(theta)
			var shoaled: float = SwellRefraction.nonlinear_shoaling(SwellRefraction.shoaling(omega, k, depth), depth, TAU / k0,
				4.0 * 0.05 * sqrt(squeeze_exact))
			var amplitude_exact: float = 0.05 * shoaled * sqrt(squeeze_exact)
			assert_almost_eq(angle, rad_to_deg(theta), 2.0, "%d m cells, %.1f m deep: the crests turned by Snell's law" % [cell, depth])
			var s: PackedFloat64Array = field.waves[0]
			var slope: Vector2 = Vector2(s[3 * (i + 1)] - s[3 * (i - 1)], s[3 * (i + map.columns)] - s[3 * (i - map.columns)]) / (2.0 * cell)
			gut.p("   the phase's own slope %.4f against k(h) %.4f" % [slope.length(), k])
			assert_almost_eq(field.squeeze[0][i], squeeze_exact, 0.05 * squeeze_exact, "and the rays spread as Snell's law spreads them")
			assert_almost_eq(field.amplitude[0][i], amplitude_exact, 0.04 * amplitude_exact, "the height: shoaling times refraction")
			gut.p("%2d m cells, %4.1f m deep: %4.1f deg off the normal (Snell %4.1f), Kr^2 %.3f (exact %.3f), a %.4f m (exact %.4f), %d rounds" % [
				cell, depth, angle, rad_to_deg(theta), field.squeeze[0][i], squeeze_exact, field.amplitude[0][i], amplitude_exact, field.rounds[0]])


func test_a_wave_that_broke_on_a_bar_stays_small_behind_it() -> void:
	# Straight in onto a beach with a bar: deep water, the bar's crest 0.5 m under the water 400 m out,
	# a trough 3 m deep behind it, then the beach. A 1 m swell breaks on the bar (Hs at most 0.6 of the
	# depth); in the trough it is what came over the bar, not the 1 m swell grown back.
	var map: FetchMap = _beach(16.0, 0.02, 60.0)
	for row: int in map.rows:
		for column: int in map.columns:
			var x: float = map.x0_m + column * map.cell_m
			var i: int = row * map.columns + column
			if x > -600.0 and x < 0.0:
				var bar: float = 0.5 + 2.5 * clampf((absf(x + 400.0) - 24.0) / 80.0, 0.0, 1.0)
				map.depth_m[i] = minf(map.depth_m[i], bar) if x < -400.0 else minf(bar, 3.0 * clampf(-x / 120.0, 0.0, 1.0))
	var field: SwellRefraction = SwellRefraction.build(map, PackedFloat64Array([PERIOD_S]), PackedFloat64Array([270.0]), 1.0,
		Callable(self, "_all_one"), 0.6)
	var on_bar: int = _node(map, -400.0, 0.0)
	var in_trough: int = _node(map, -200.0, 0.0)
	assert_almost_eq(map.depth_m[on_bar], 0.5, 0.01)
	assert_almost_eq(map.depth_m[in_trough], 3.0, 0.01)
	assert_gt(field.breaking[0][on_bar], 0.999, "the swell breaks on the bar (breaking all the way up its face: held at 1)")
	assert_almost_eq(field.amplitude[0][on_bar], 0.6 * 0.5 / 4.0, 1e-6, "held at the most 0.5 m of water holds")
	var unbroken: float = 0.25 * SwellRefraction.shoaling(TAU / PERIOD_S, SwellRefraction.wave_number(TAU / PERIOD_S, 3.0), 3.0)
	assert_lt(field.amplitude[0][in_trough], 0.5 * unbroken, "behind the bar much smaller than a swell that never broke")
	assert_lt(field.breaking[0][in_trough], 1.0, "and no longer breaking in the trough")
	gut.p("on the bar a %.3f m (ratio %.1f); in the trough a %.3f m (unbroken it would be %.3f m)" % [
		field.amplitude[0][on_bar], field.breaking[0][on_bar], field.amplitude[0][in_trough], unbroken])


func test_the_phase_is_smooth_between_the_nodes() -> void:
	# Over the sloping beach the phase from the four nodes' own waves runs on without a jump at the
	# cells' edges: along a line across the beach, every 0.5 m, the phase grows by about k * 0.5 m.
	var map: FetchMap = _beach(32.0, 0.02, 60.0)
	var field: SwellRefraction = SwellRefraction.build(map, PackedFloat64Array([PERIOD_S]), PackedFloat64Array([300.0]), 0.2,
		Callable(self, "_all_one"), 0.6)
	var out: PackedFloat64Array = PackedFloat64Array()
	field.local_wave(0, -1000.0, 1000.0, out)
	var before: float = out[0]
	var before_kx: float = out[1]
	var worst: float = 0.0
	var worst_x: float = 0.0
	var x: float = -1000.0
	while x < -60.0:
		x += 0.5
		field.local_wave(0, x, 1000.0, out)
		var expected: float = 0.5 * (out[1] + before_kx) * 0.5  # the wave vector's x times the step
		var misfit: float = absf((out[0] - before) - expected)
		if misfit > worst:
			worst = misfit
			worst_x = x
		before = out[0]
		before_kx = out[1]
	assert_lt(worst, 0.03, "no step in the phase anywhere along the line (rad)")
	gut.p("the largest misfit of a 0.5 m step's phase: %.5f rad, at x = %.1f m (%.2f m deep)" % [worst, worst_x, -0.02 * worst_x])
