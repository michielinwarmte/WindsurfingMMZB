class_name LakeWaves
extends RefCounted
## A lake's waves, grown by its wind over its fetch (PHYSICS_SPEC.md 9.17; PH44; the research,
## Documentation/reports/waves/wave_system_research.md section 1). Built once for the lake's mean
## wind of the moment (its direction and its speed) and then never changed: LakeWaveField (the
## physics) and the water shader (the picture) both read it.
##
## The steps, at every node of a grid over the lake (FetchMap):
##   1. the fetch: the open water upwind, the SPM's nine rays 6 degrees apart, cosine-weighted;
##   2. the wind along the fetch: the lake's mean wind at 10 m times the local wind's mean along
##      the rays (the map's pattern and the lee under the shore, not the gusts);
##   3. the significant height Hs and the peak period Tp from the fetch law (SPM 1984, or CEM 2002
##      as a switch), at most 0.6 of the depth in the shallows;
##   4. the JONSWAP spectrum with that Hs and Tp (peak enhancement 3.3), cut into octave bands
##      around a few fixed wavelengths: each band's share of the spectrum's energy gives the
##      amplitude of one Gerstner wave train of that length (a² / 2 = its energy).
## The trains keep one length, direction and phase over the whole lake, so their crests run on
## without a jump; only their heights change from node to node, slowly next to a wavelength (the
## nodes are 16 m apart, the longest train 8 m), as a Gerstner wave with a slowly changing envelope.
## Near the upwind shore the peak is shorter than every train, so the water there carries almost
## nothing but the picture's ripples; downwind the peak moves to the longer trains.
## A sea spot's swell (9.20, 9.21) comes after the wind sea's trains: two trains that arrive from where
## the island lets the swell through and are bent by the bottom (SwellRefraction: each a phase field,
## turning towards the beach and closing up in the shallows, its height carried along its rays).

const G: float = 9.81
## A real wave breaks when it gets steeper than k·A = pi/7 (Michell 1893; WindWaves).
const MAX_STEEPNESS: float = PI / 7.0
## The JONSWAP spectrum's width around the peak (Hasselmann et al. 1973): 0.07 below the peak
## frequency, 0.09 above.
const SIGMA_BELOW: float = 0.07
const SIGMA_ABOVE: float = 0.09
## The table of the spectrum's shape (see _shape_up_to()): steps of the frequency over the peak
## frequency, up to this; above it the shape's tail is s^-5 to within 0.01 %.
const SHAPE_STEP: float = 0.002
const SHAPE_END: float = 12.0
## The wind's push on a short wave: its energy grows at (0.04 ± 0.02) (u*/c)² ω (Plant 1982, as
## Polnikov's review quotes it; the research, wave_system_research.md 1.5).
const PLANT_GROWTH: float = 0.04
## How much more wind the look train's growth with the wind is measured at (a 10 % step).
const GROWTH_STEP: float = 1.1
## The command line's wave-height multiplier (scale_from_arguments()), for the autopilot's training
## on higher waves: --lake_wave_scale=1.5.
const SCALE_ARGUMENT: String = "--lake_wave_scale="

var config: LakeWavesConfig
## The wind the waves were built for: where it comes from (degrees) and its speed at 10 m (m/s),
## the lake's mean.
var from_deg: float = 0.0
var wind_10m_ms: float = 0.0
## The grid, its nodes' fetch, wind and depth (FetchMap).
var map: FetchMap

## The lake's wave trains, longest first: length (m), wave number (rad/m), the unit direction it
## travels (x, z), and its phase at the origin at time 0 (rad). The physics floats on the first
## physics_count of them; the picture draws the others as shading only (LakeWavesConfig).
var band_count: int = 0
var physics_count: int = 0
## Of the bands: the wind sea's (first, the config's wavelengths) and a sea spot's swell trains after
## them (9.20; 0 on every lake). The physics floats on the swell when it floats on every wind train.
var wind_band_count: int = 0
var swell_count: int = 0
## A sea spot's swell bent by the bottom (9.21): the direction it arrives from where it starts to feel
## the bottom (degrees, FROM: the island lets only part of its spread through), each train's angular
## frequency (rad/s; its period never changes, only its wavelength), and each train's phase, wave
## vector and height over the grid (SwellRefraction). The swell trains' wavelength_m, wave_number and
## dir_x, dir_z are deep water's, from the arrival direction.
var swell_arrival_from_deg: float = 0.0
## The swell's significant height out at sea (or off the spot) for this wind (swell_height_for(), 9.28), m.
var swell_hs_offshore_m: float = 0.0
var swell_omega: PackedFloat64Array = PackedFloat64Array()
var swell_field: SwellRefraction = null
## Per node: how far the swell is past breaking there (1 where it breaks; SwellRefraction.breaking, the
## larger of the two trains'), for the measurements and the picture's white water.
var swell_surf: PackedFloat32Array = PackedFloat32Array()
var wavelength_m: PackedFloat64Array = PackedFloat64Array()
var wave_number: PackedFloat64Array = PackedFloat64Array()
var dir_x: PackedFloat64Array = PackedFloat64Array()
var dir_z: PackedFloat64Array = PackedFloat64Array()
var phase0: PackedFloat64Array = PackedFloat64Array()
## The picture's own shorter train (config.look_wavelength_m): direction (x, z) and phase.
var look_dir: Vector2 = Vector2(0.0, -1.0)
var look_phase0: float = 0.0
## The wind trains' short-crested parts (9.23; config.crest_parts): how many each train is made of, and
## per part, train by train (the train's first part is the train itself), its direction (x, z), its
## length (m) and its phase at the origin at time 0 (rad). Each part carries 1 / crest_parts of its
## train's energy (its amplitude the train's over sqrt(crest_parts)). With 1 part: the trains themselves.
var crest_parts: int = 1
var part_dir_x: PackedFloat64Array = PackedFloat64Array()
var part_dir_z: PackedFloat64Array = PackedFloat64Array()
var part_wavelength_m: PackedFloat64Array = PackedFloat64Array()
var part_phase0: PackedFloat64Array = PackedFloat64Array()
## Each part's spread off its train's direction (radians), for the measurements.
var part_turn_rad: PackedFloat64Array = PackedFloat64Array()

## Per node, row by row from the north: the trains' amplitudes (band_count values a node, in the
## trains' order), m.
var amplitudes: PackedFloat32Array = PackedFloat32Array()
## Per node, four values for the picture: the look train's amplitude (m), how much it grows with the
## wind there (d ln A / d ln U: the growth law and the spectrum at 10 % more wind), Hs (m) and Tp (s).
var look_data: PackedFloat32Array = PackedFloat32Array()
## How fast the look train answers a change of the wind, s: the e-folding time of its energy under
## the wind's push, 1 / (0.04 (u*/c)² ω) (Plant 1982, as Polnikov's review quotes it; u* from the
## CEM's drag, c and ω the train's in deep water; the research, 1.5), at the lake's mean wind. How
## fast it dies when the gust has passed is not measured: the same time is used (an estimate).
var look_response_s: float = 0.0
## The largest sum of the physics' trains' amplitudes anywhere: the highest crest possible.
var max_total_amplitude_m: float = 0.0
## The depth the trains travel in (omega^2 = g k tanh(k h), 9.18): LakeWavesConfig's, or when that
## is 0 the median depth of the lake's nodes, m.
var reference_depth_m: float = 0.0
## How many nodes had a train held at the breaking steepness k a = pi/7 (only with a height scale
## far above the growth law's; for the report).
var held_at_breaking: int = 0

## The spectrum's shape added up from 0 (see _shape_up_to()), shared by every lake.
static var _shape_table: PackedFloat64Array = PackedFloat64Array()
static var _shape_table_gamma: float = -1.0

## The picture's textures, made the first time the water asks (main thread only).
var _textures: Dictionary[String, Texture2D] = {}
## The spot's swell exposure while the waves are built (null on a lake: the swell, if any, open).
var _exposure: SwellExposure = null
## The seeded generator of the trains' phases while the waves are built (the crest parts draw theirs
## after every train's, so a sea without them keeps every phase it had).
var _phases: RandomNumberGenerator = null

## Nodes with less sea than this (Hs, m) are left out of the typical peak (the calm shore band).
const PEAK_MIN_HS_M: float = 0.01
## The crest parts (9.23), after the train itself (u = 0): the spreading's quantiles u (the middle of the
## outer thirds) and how much longer each is than its train (the picture's parts' stretches, LakeLook).
const CREST_SIDE_QUANTILES: Array[float] = [-2.0 / 3.0, 2.0 / 3.0]
const CREST_SIDE_STRETCH: Array[float] = [1.15, 0.87]


## Builds a lake's waves. depth_at and speed_factor_at as in FetchMap.build(); area: where to look
## for the lake (game x, z of the north-west corner and the size). wind_from_deg and wind_10m_ms:
## the lake's mean wind.
## far: a sea spot's open water beyond the area (FarFetch, 9.19); exposure: how much of an ocean
## swell reaches each part of it (SwellExposure, 9.20); both null for a lake.
static func build(lake_config: LakeWavesConfig, depth_at: Callable, area: Rect2, wind_from_deg: float, wind_ms: float,
		speed_factor_at: Callable, far: FarFetch = null, exposure: SwellExposure = null) -> LakeWaves:
	var lake: LakeWaves = LakeWaves.new()
	lake.config = lake_config
	lake.from_deg = wind_from_deg
	lake.wind_10m_ms = wind_ms
	lake.map = FetchMap.build(depth_at, area, lake_config.cell_m, wind_from_deg, speed_factor_at,
		lake_config.ray_count, lake_config.ray_spacing_deg, far)
	lake.reference_depth_m = lake_config.reference_depth_m if lake_config.reference_depth_m > 0.0 else lake.map.median_depth_m()
	lake._exposure = exposure
	lake._set_up_bands()
	lake._fill_nodes()
	lake._set_up_crest_parts()
	lake.look_response_s = lake.look_response_time_s(wind_ms)
	lake._phases = null
	return lake


## The typical peak frequency (rad/s): 2 pi / the median peak period over the nodes with some sea (the
## spreading's reference for the crest parts here and the picture's parts, LakeLook).
func typical_peak_omega() -> float:
	var heights: PackedFloat32Array = look_values(2)
	var periods: PackedFloat32Array = look_values(3)
	var chosen: PackedFloat32Array = PackedFloat32Array()
	for i: int in periods.size():
		if heights[i] >= PEAK_MIN_HS_M and periods[i] > 0.0:
			chosen.append(periods[i])
	if chosen.is_empty():
		return TAU / 1.0
	chosen.sort()
	return TAU / chosen[chosen.size() / 2]


## The trains' amplitudes at a game position, between the four nearest nodes (bilinear), into `out`
## (band_count values). 0 off the grid.
func amplitudes_at(x: float, z: float, out: PackedFloat64Array) -> void:
	out.resize(band_count)
	var fx: float = (x - map.x0_m) / map.cell_m
	var fz: float = (z - map.z0_m) / map.cell_m
	if fx < 0.0 or fz < 0.0 or fx >= map.columns - 1.0 or fz >= map.rows - 1.0:
		out.fill(0.0)
		return
	var column: int = int(fx)
	var row: int = int(fz)
	var tx: float = fx - column
	var tz: float = fz - row
	var north: int = (row * map.columns + column) * band_count
	var south: int = north + map.columns * band_count
	for i: int in band_count:
		var top: float = lerpf(amplitudes[north + i], amplitudes[north + band_count + i], tx)
		var bottom: float = lerpf(amplitudes[south + i], amplitudes[south + band_count + i], tx)
		out[i] = lerpf(top, bottom, tz)


## The significant height (m), the peak period (s) and the fetch (m) at a game position (bilinear;
## for the measurements).
func sea_at(x: float, z: float) -> Vector3:
	var values: Vector3 = Vector3(0.0, 0.0, map.value_at(map.fetch_m, x, z))
	for part: int in 2:
		values[part] = map.value_at(look_values(2 + part), x, z)
	return values


## One of the four look values of every node (0 the look train's amplitude, 1 its growth with the
## wind, 2 Hs, 3 Tp), as one array (for the measurements).
func look_values(which: int) -> PackedFloat32Array:
	var one: PackedFloat32Array = PackedFloat32Array()
	one.resize(map.columns * map.rows)
	for i: int in one.size():
		one[i] = look_data[4 * i + which]
	return one


## The look train's response time (see look_response_s) for a wind (m/s at 10 m).
func look_response_time_s(wind_ms: float) -> float:
	var k: float = TAU / config.look_wavelength_m
	var omega: float = sqrt(G * k)
	var c: float = omega / k
	var u_star: float = WindWaves.friction_velocity_ms(wind_ms)
	var rate: float = PLANT_GROWTH * (u_star / c) * (u_star / c) * omega
	return 1.0 / rate if rate > 0.0 else INF


## The growth law's significant height (m) and peak period (s) for a wind (m/s at 10 m) over a
## fetch (m), deep water.
func height_and_period(wind_ms: float, fetch_m: float) -> Vector2:
	if config.growth_law == LakeWavesConfig.GrowthLaw.CEM:
		return Vector2(WindWaves.significant_height_cem_m(wind_ms, fetch_m), WindWaves.peak_period_cem_s(wind_ms, fetch_m))
	return Vector2(WindWaves.significant_height_m(wind_ms, fetch_m), WindWaves.peak_period_s(wind_ms, fetch_m))


## The amplitude (m) of a train of length `length_m` (one octave of the spectrum around it) in a sea
## of significant height hs_m and peak period tp_s: the train's energy a² / 2 is its octave's share
## of the spectrum's energy m0 = (Hs / 4)². depth_m: the water the waves travel in (0: deep).
static func band_amplitude_m(length_m: float, hs_m: float, tp_s: float, gamma: float = 3.3, depth_m: float = 0.0) -> float:
	if hs_m <= 0.0 or tp_s <= 0.0:
		return 0.0
	var share: float = band_share(length_m / sqrt(2.0), length_m * sqrt(2.0), tp_s, gamma, depth_m)
	return hs_m * sqrt(share / 8.0)


## The wave-height multiplier given on the command line (--lake_wave_scale=1.5), or -1 when none is.
static func scale_from_arguments(arguments: PackedStringArray) -> float:
	for argument: String in arguments:
		if argument.begins_with(SCALE_ARGUMENT):
			return argument.trim_prefix(SCALE_ARGUMENT).to_float()
	return -1.0


## This run's command-line multiplier (scale_from_arguments() of the Godot run's user arguments).
static func command_line_scale() -> float:
	return scale_from_arguments(OS.get_cmdline_user_args())


## The share of a JONSWAP spectrum's energy between two wavelengths (deep water), for a peak period.
## The spectrum (Hasselmann et al. 1973; the three-parameter form of SINTEF's SIMA documentation):
##   S(ω) = α g² ω⁻⁵ exp(−1.25 (ωp/ω)⁴) γ^r,  r = exp(−(ω − ωp)² / (2 σ² ωp²))
## With s = ω / ωp the shape is s⁻⁵ exp(−1.25 s⁻⁴) γ^r(s) times a constant; the share is the shape
## added up over the band divided by the whole. The wavelengths become frequencies by deep water's
## ω² = g·k·tanh(k·h) (deep water's ω² = g·k for depth_m 0).
static func band_share(short_m: float, long_m: float, tp_s: float, gamma: float = 3.3, depth_m: float = 0.0) -> float:
	var peak: float = TAU / tp_s
	var low: float = WaveField.angular_frequency(TAU / long_m, depth_m) / peak
	var high: float = WaveField.angular_frequency(TAU / short_m, depth_m) / peak
	return (_shape_up_to(high, gamma) - _shape_up_to(low, gamma)) / _shape_up_to(INF, gamma)


# ---------------------------------------------------------------- building

func _set_up_bands() -> void:
	band_count = mini(config.wavelengths_m.size(), WaveSetConfig.MAX_WAVES)
	physics_count = clampi(config.physics_trains, 0, band_count)
	var downwind_deg: float = from_deg + 180.0
	for i: int in band_count:
		var length: float = maxf(config.wavelengths_m[i], WindWaves.MIN_WAVELENGTH_M)
		var offset: float = config.offsets_deg[i] if i < config.offsets_deg.size() else 0.0
		var direction: Vector2 = WaveField.direction_for_bearing(downwind_deg + offset)
		wavelength_m.append(length)
		wave_number.append(TAU / length)
		dir_x.append(direction.x)
		dir_z.append(direction.y)
	# The phases at the origin at time 0: random, from a fixed seed (the research's stage 1), so the
	# crests do not all meet in one place, and every PC of a LAN game and every run gets the same
	# sea. Godot's generator (PCG32) gives the same numbers for the same seed on every PC.
	var phases: RandomNumberGenerator = RandomNumberGenerator.new()
	phases.seed = config.phase_seed
	for i: int in band_count:
		phase0.append(phases.randf() * TAU)
	look_dir = WaveField.direction_for_bearing(downwind_deg + config.look_offset_deg)
	look_phase0 = phases.randf() * TAU
	wind_band_count = band_count
	_set_up_swell(phases)
	_phases = phases


## The wind trains' short-crested parts (9.23): the train itself first (its own direction, length and
## phase), then with 3 parts one turned each way by the measured spreading of wind waves at the
## spreading's quantiles -2/3 and +2/3 (the middles of the outer thirds of its energy), with the
## spreading for the part's frequency against the sea's typical peak (Donelan-Banner: about 20 to 25
## degrees near the peak, wider for longer and shorter waves), a little longer and shorter than the train,
## their phases the generator's next numbers.
func _set_up_crest_parts() -> void:
	crest_parts = 3 if config.crest_parts >= 3 else 1
	var peak_omega: float = typical_peak_omega() if crest_parts > 1 else 0.0
	for band: int in wind_band_count:
		_add_part(band, 0.0, 1.0, phase0[band])
		for side: int in crest_parts - 1:
			var length: float = wavelength_m[band] * CREST_SIDE_STRETCH[side]
			var spread_beta: float = DirectionalSpread.beta(WaveField.angular_frequency(TAU / length, reference_depth_m) / peak_omega)
			_add_part(band, DirectionalSpread.angle(CREST_SIDE_QUANTILES[side], spread_beta), CREST_SIDE_STRETCH[side], _phases.randf() * TAU)
	if crest_parts > 1:
		_highest_crest_with_parts()


## The highest crest possible (max_total_amplitude_m) with the crest parts: a train's parts meeting in
## phase reach sqrt(crest_parts) times the train's amplitude (each carries 1 / sqrt(crest_parts) of it).
func _highest_crest_with_parts() -> void:
	var gain: float = sqrt(float(crest_parts))
	var wind_bands: int = mini(physics_count, wind_band_count)
	max_total_amplitude_m = 0.0
	for i: int in map.columns * map.rows:
		var total: float = 0.0
		for band: int in physics_count:
			total += amplitudes[i * band_count + band] * (gain if band < wind_bands else 1.0)
		max_total_amplitude_m = maxf(max_total_amplitude_m, total)


func _add_part(band: int, turn_rad: float, stretch: float, phase: float) -> void:
	var direction: Vector2 = Vector2(dir_x[band], dir_z[band]).rotated(turn_rad)
	part_dir_x.append(direction.x if turn_rad != 0.0 else dir_x[band])
	part_dir_z.append(direction.y if turn_rad != 0.0 else dir_z[band])
	part_wavelength_m.append(wavelength_m[band] * stretch)
	part_phase0.append(phase)
	part_turn_rad.append(turn_rad)


## A sea spot's swell (9.20, 9.21): two trains after the wind sea's, of the periods T (1 -+ spread / 2),
## their phases the generator's next numbers (so the wind sea's and the look train's phases stay what
## they were). They arrive from where the island lets the swell through (SwellRefraction.
## arrival_from_deg(): at Sotavento the trade swell from 36 degrees arrives from about 70), spread a
## little apart, and are bent by the bottom from there (SwellRefraction.build()); their lengths and
## directions here are deep water's.
func _set_up_swell(phases: RandomNumberGenerator) -> void:
	swell_count = 0
	if config.swell_hs_m <= 0.0:
		return
	swell_arrival_from_deg = config.swell_from_deg
	if not config.swell_at_spot:
		swell_arrival_from_deg = SwellRefraction.arrival_from_deg(map, _exposure, config.swell_from_deg, config.swell_period_s)
	var periods: PackedFloat64Array = PackedFloat64Array()
	var froms: PackedFloat64Array = PackedFloat64Array()
	for k: int in 2:
		var side: float = -1.0 if k == 0 else 1.0
		var period: float = config.swell_period_s * (1.0 + side * config.swell_period_spread / 2.0)
		var length: float = G * period * period / TAU
		var from: float = swell_arrival_from_deg + side * config.swell_direction_spread_deg / 2.0
		var direction: Vector2 = WaveField.direction_for_bearing(from + 180.0)
		wavelength_m.append(length)
		wave_number.append(TAU / length)
		dir_x.append(direction.x)
		dir_z.append(direction.y)
		phase0.append(phases.randf() * TAU)
		swell_omega.append(TAU / period)
		periods.append(period)
		froms.append(from)
		swell_count += 1
	band_count += swell_count
	if physics_count == wind_band_count:
		physics_count = band_count
	swell_hs_offshore_m = swell_height_for(config, wind_10m_ms)
	swell_field = SwellRefraction.build(map, periods, froms, swell_hs_offshore_m, _swell_share_at, config.swell_breaker_index)


## The swell's significant height out at sea (or off the spot) for a wind of wind_ms at 10 m (9.28):
## swell_hs_m at swell_reference_kt, swell_hs_per_kt more for each knot more, at least a fifth of it.
static func swell_height_for(swell_config: LakeWavesConfig, wind_ms: float) -> float:
	var grown: float = swell_config.swell_hs_m + swell_config.swell_hs_per_kt * (wind_ms / SimMath.KNOT_MS - swell_config.swell_reference_kt)
	return maxf(grown, 0.2 * swell_config.swell_hs_m)


## The share of the swell out at sea that reaches a deep-water point (the island's shelter, 9.20); all
## of it when the swell is given as it is off the spot (swell_at_spot).
func _swell_share_at(x: float, z: float) -> float:
	if config.swell_at_spot or _exposure == null:
		return 1.0
	return _exposure.share_at(x, z, config.swell_from_deg)


## Every node's waves (steps 2 to 4 of the top of this file).
func _fill_nodes() -> void:
	var nodes: int = map.columns * map.rows
	amplitudes.resize(nodes * band_count)
	amplitudes.fill(0.0)
	look_data.resize(nodes * 4)
	look_data.fill(0.0)
	swell_surf.resize(nodes if swell_count > 0 else 0)
	swell_surf.fill(0.0)
	max_total_amplitude_m = 0.0
	for i: int in nodes:
		var depth: float = map.depth_m[i]
		if depth <= 0.0:
			continue
		var fetch: float = map.fetch_m[i]
		var sea: Vector2 = height_and_period(wind_10m_ms * map.wind_factor[i], fetch)
		var hs: float = sea.x
		var tp: float = sea.y
		# A sea spot's swell here (9.20, 9.21): out at sea, through the island's shelter, bent and shoaled
		# by the bottom, broken where the depth cannot hold it.
		var swell_hs: float = _swell_height_at(i)
		# Shallow water: the waves break until Hs is at most this share of the depth (all trains
		# lowered alike; with a swell, the total of the wind sea and the swell, sqrt(Hs_w² + Hs_s²), and
		# the share the energy-weighted mean of the wind sea's rule and the swell's own breaker index, 9.24).
		var total_hs: float = sqrt(hs * hs + swell_hs * swell_hs) if swell_hs > 0.0 else hs
		var ratio: float = config.depth_limited_height_ratio
		if swell_hs > 0.0:
			ratio = (config.depth_limited_height_ratio * hs * hs + config.swell_breaker_index * swell_hs * swell_hs) / (total_hs * total_hs)
		var depth_factor: float = 1.0
		if total_hs > 0.0:
			depth_factor = minf(1.0, ratio * depth / total_hs)
		var scale: float = depth_factor * config.height_scale
		var total: float = 0.0
		for band: int in wind_band_count:
			var amplitude: float = band_amplitude_m(wavelength_m[band], hs, tp, config.peak_enhancement, reference_depth_m) * scale
			# A wave steeper than k·a = pi/7 breaks (H/L = 1/7: coastalwiki; Michell 1893): only a
			# height scale far above the law's reaches it, and the train is held there.
			if wave_number[band] * amplitude > MAX_STEEPNESS:
				amplitude = MAX_STEEPNESS / wave_number[band]
				held_at_breaking += 1
			amplitudes[i * band_count + band] = amplitude
			if band < physics_count:
				total += amplitude
		# The swell's two trains (SwellRefraction): each at most the breaking steepness at its wave number
		# here (shorter in the shallows than in deep water).
		for k: int in swell_count:
			var band: int = wind_band_count + k
			var local_k: float = Vector2(swell_field.waves[k][3 * i + 1], swell_field.waves[k][3 * i + 2]).length()
			var amplitude: float = swell_field.amplitude[k][i] * scale
			if local_k > 0.0:
				amplitude = minf(amplitude, MAX_STEEPNESS / local_k)
			amplitudes[i * band_count + band] = amplitude
			swell_surf[i] = maxf(swell_surf[i], swell_field.breaking[k][i])
			if band < physics_count:
				total += amplitude
		max_total_amplitude_m = maxf(max_total_amplitude_m, total)
		var look: float = band_amplitude_m(config.look_wavelength_m, hs, tp, config.peak_enhancement, reference_depth_m) * scale
		look_data[4 * i] = look
		look_data[4 * i + 1] = _look_growth(look, wind_10m_ms * map.wind_factor[i], fetch, depth)
		look_data[4 * i + 2] = hs * scale
		look_data[4 * i + 3] = tp


## A sea spot's swell's significant height at node i (9.20, 9.21): Hs = 4 sqrt(a1² / 2 + a2² / 2) from its
## trains' amplitudes there (SwellRefraction: the island's shelter, refraction, shoaling, breaking);
## 0 without a swell.
func _swell_height_at(i: int) -> float:
	var variance: float = 0.0
	for k: int in swell_count:
		var a: float = swell_field.amplitude[k][i]
		variance += a * a / 2.0
	return 4.0 * sqrt(variance)


## Linear theory's shoaling: a wave of period_s that came from deep water is sqrt(cg_deep / cg) times
## as high in water depth_m deep (the energy flux E cg is kept; cg = n c, n = (1 + 2kh / sinh 2kh) / 2,
## omega² = g k tanh(k h); Dean and Dalrymple 1991, ch. 4). At most 2 (it has broken long before).
static func shoaling_coefficient(period_s: float, depth_m: float) -> float:
	if depth_m <= 0.0 or period_s <= 0.0:
		return 1.0
	var omega: float = TAU / period_s
	var k: float = omega * omega / G  # deep water's, then Newton on omega² = g k tanh(k h)
	for step: int in 30:
		var t: float = tanh(k * depth_m)
		var f: float = G * k * t - omega * omega
		var df: float = G * t + G * k * depth_m * (1.0 - t * t)
		var next: float = k - f / df
		if absf(next - k) < 1e-9 * k:
			k = next
			break
		k = next
	var kh: float = k * depth_m
	if kh > 10.0:
		return 1.0
	var n: float = 0.5 * (1.0 + 2.0 * kh / sinh(2.0 * kh))
	var group: float = n * omega / k
	var deep_group: float = G / (2.0 * omega)
	return minf(sqrt(deep_group / group), 2.0)


## The swell's significant height at a game position, from its trains' amplitudes there (0 without a
## swell): Hs = 4 sqrt(a1² / 2 + a2² / 2).
func swell_height_at(x: float, z: float) -> float:
	if swell_count == 0:
		return 0.0
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(band_count)
	amplitudes_at(x, z, out)
	var variance: float = 0.0
	for k: int in swell_count:
		var a: float = out[wind_band_count + k]
		variance += a * a / 2.0
	return 4.0 * sqrt(variance)


## How much the look train grows with the wind at a node: d ln A / d ln U, from the same growth law
## and spectrum at 10 % more wind (0 where there is none).
func _look_growth(look_m: float, wind_ms: float, fetch_m: float, depth_m: float) -> float:
	if look_m <= 0.0:
		return 0.0
	var more: Vector2 = height_and_period(wind_ms * GROWTH_STEP, fetch_m)
	var depth_factor: float = minf(1.0, config.depth_limited_height_ratio * depth_m / more.x) if more.x > 0.0 else 1.0
	var look_more: float = band_amplitude_m(config.look_wavelength_m, more.x, more.y, config.peak_enhancement, reference_depth_m) * depth_factor * config.height_scale
	if look_more <= 0.0:
		return 0.0
	return log(look_more / look_m) / log(GROWTH_STEP)


# ---------------------------------------------------------------- the spectrum's shape

## The JONSWAP shape s⁻⁵ exp(−1.25 s⁻⁴) γ^r(s) added up from s = 0 to s (s = ω / ωp), from a table
## made once (steps of 0.002, the trapezium rule), with the s⁻⁵ tail added in closed form above its
## end: the sum from s to infinity of s⁻⁵ is 1 / (4 s⁴).
static func _shape_up_to(s: float, gamma: float) -> float:
	if _shape_table.is_empty() or _shape_table_gamma != gamma:
		_make_shape_table(gamma)
	var last: int = _shape_table.size() - 1
	var tail_from_end: float = 1.0 / (4.0 * pow(SHAPE_END, 4.0))
	if is_inf(s):
		return _shape_table[last] + tail_from_end
	if s >= SHAPE_END:
		return _shape_table[last] + tail_from_end - 1.0 / (4.0 * pow(s, 4.0))
	if s <= 0.0:
		return 0.0
	var f: float = s / SHAPE_STEP
	var i: int = mini(int(f), last - 1)
	return lerpf(_shape_table[i], _shape_table[i + 1], f - i)


static func _make_shape_table(gamma: float) -> void:
	var steps: int = int(round(SHAPE_END / SHAPE_STEP))
	var table: PackedFloat64Array = PackedFloat64Array()
	table.resize(steps + 1)
	table[0] = 0.0
	var before: float = 0.0
	for i: int in range(1, steps + 1):
		var now: float = _shape(i * SHAPE_STEP, gamma)
		table[i] = table[i - 1] + 0.5 * (before + now) * SHAPE_STEP
		before = now
	_shape_table = table
	_shape_table_gamma = gamma


## The JONSWAP shape at s = ω / ωp.
static func _shape(s: float, gamma: float) -> float:
	if s < 0.2:
		return 0.0  # exp(-1.25 / 0.0016) = 0 to every digit a double has
	var sigma: float = SIGMA_BELOW if s <= 1.0 else SIGMA_ABOVE
	var r: float = exp(-(s - 1.0) * (s - 1.0) / (2.0 * sigma * sigma))
	return pow(s, -5.0) * exp(-1.25 * pow(s, -4.0)) * pow(gamma, r)


# ---------------------------------------------------------------- for the picture

## The physics trains' amplitudes as a picture, one pixel per node (RGBA = the first four trains),
## and the look data (R the look train, G its growth with the wind, B Hs, A Tp): the water shader reads both with
## texelFetch, at exactly the nodes the physics reads. Made once, on the main thread.
func textures() -> Dictionary[String, Texture2D]:
	if _textures.is_empty():
		var four: PackedFloat32Array = PackedFloat32Array()
		var nodes: int = map.columns * map.rows
		four.resize(nodes * 4)
		four.fill(0.0)
		for i: int in nodes:
			for band: int in mini(wind_band_count, 4):
				four[4 * i + band] = amplitudes[i * band_count + band]
		_textures["lake_envelope"] = _texture_of(four)
		# A sea spot's swell (9.20, 9.21): a picture per train, its phase (without the time), its wave
		# vector (x, z) and its amplitude at each node; and each node's depth (red) and how far past
		# breaking the swell is there (green), where the picture's white water may be (the shader's
		# breaking itself is from the depth under each pixel).
		if swell_count > 0:
			var names: Array[String] = ["lake_swell_a", "lake_swell_b"]
			for k: int in swell_count:
				var train: PackedFloat32Array = PackedFloat32Array()
				train.resize(nodes * 4)
				var values: PackedFloat64Array = swell_field.waves[k]
				for i: int in nodes:
					train[4 * i] = values[3 * i]
					train[4 * i + 1] = values[3 * i + 1]
					train[4 * i + 2] = values[3 * i + 2]
					train[4 * i + 3] = amplitudes[i * band_count + wind_band_count + k]
				_textures[names[k]] = _texture_of(train)
			var surf: PackedFloat32Array = PackedFloat32Array()
			surf.resize(nodes * 4)
			surf.fill(0.0)
			for i: int in nodes:
				surf[4 * i] = map.depth_m[i]
				surf[4 * i + 1] = swell_surf[i]
			_textures["lake_swell_surf"] = _texture_of(surf)
		_textures["lake_look_data"] = _texture_of(look_data)
	return _textures


func _texture_of(values: PackedFloat32Array) -> ImageTexture:
	var image: Image = Image.create_from_data(map.columns, map.rows, false, Image.FORMAT_RGBAF, values.to_byte_array())
	return ImageTexture.create_from_image(image)
