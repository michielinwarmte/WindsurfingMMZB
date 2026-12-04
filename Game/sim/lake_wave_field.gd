class_name LakeWaveField
extends WaveField
## The water of a lake whose waves grow with the fetch (PHYSICS_SPEC.md 9.17; LakeWaves): the same
## Gerstner surface as WaveField (9.4 to 9.7), made of the lake's trains the physics floats on
## (LakeWaves.physics_count, the longest), with two differences.
##   1. Each train's amplitude comes from the lake's grid, read at the asked point between the four
##      nearest nodes (bilinear), and its steepness is the physical one, k·A (at most pi/7). The
##      lengths, directions and phases are the same over the whole lake.
##   2. Each train has its own phase at the origin (LakeWaves: seeded).
##   3. The trains travel at the speed of the lake's depth, omega^2 = g k tanh(k h) with the lake's
##      reference depth (9.18; deep water for these trains on Silvaplana).
##   4. The water's motion fades below the surface, e^(-k depth) per train (velocity_below(), the
##      fin; 9.18).
##   5. A view of the lake can stand for the water a hull feels (set_footprint()): each train's
##      height averaged over the hull's wet bottom (9.18), so a planing hull bridges the chop
##      shorter than its wet length, as a real one does. The fin, the picture and the telemetry
##      take the lake's own view (no footprint: every factor 1).
##   6. A sea spot's swell trains are bent by the bottom (9.21, SwellRefraction): at the asked point
##      each is the local plane wave of its phase field, its wave vector there (direction and wave
##      number: shorter in the shallows) and its phase there, phase = S(x0) + k(x0) . (x - x0) +
##      phase0 - omega t, with omega its own (2 pi / its period) rather than the lake's dispersion.
##      The rest point lies at most about 0.3 m from the asked point, where this differs from the
##      phase field itself by about 1e-4 rad (k changes over hundreds of metres). The hull's
##      footprint factor keeps the deep-water wave number (the swell is 20 m long at the least, a
##      factor above 0.97).
##   7. On a sea spot the chop rides on the swell (9.22, _chop_on_swell()): the wind trains are higher
##      on the swell's crests and lower in its troughs, so every query that knows its time reads the
##      trains through waves_at(x, z, t).
## The heights change slowly next to a wavelength (nodes 16 m apart), so within one query the
## amplitudes of the asked point are used for the whole solve for the rest point and for the
## answers: the rest point lies at most the sum of the amplitudes (about 0.1 m) away, where the
## amplitudes differ by well under a millimetre. The shader reads the grid at the vertex's rest
## point; the two differ by that same fraction of a millimetre (test_lake_waves.gd).
##
## Every number this reads is its own (copied from the LakeWaves when made, packed arrays shared
## until written): boards stepped side by side on threads take no engine lock here.
##
## The base class's amplitude and steepness arrays hold the trains' values at the last point asked:
## height_at, normal_at, velocity_at and sample_at set them first. displacement_at, normal_at_rest
## and velocity_at_rest used on their own answer with those (call amplitudes_for() first).

var lake: LakeWaves
var phase: PackedFloat64Array = PackedFloat64Array()

# The grid, copied from the lake.
var _columns: int = 0
var _rows: int = 0
var _x0_m: float = 0.0
var _z0_m: float = 0.0
var _per_cell: float = 1.0
var _grid: PackedFloat32Array = PackedFloat32Array()
## The grid holds every train's amplitude (LakeWaves.band_count a node); the physics reads its first.
var _stride: int = 1
## How much of each train the asker feels (set_footprint()): 1 for the lake's own view; for a
## hull's view, the train's height averaged over its wet bottom.
var footprint_factor: PackedFloat64Array = PackedFloat64Array()
## Per train, for the time last asked (_thetas_at()): its phase at the origin less omega t, so a
## query's passes and answers add only k (d . x) to it. Every sample of a substep asks at one time.
var _theta: PackedFloat64Array = PackedFloat64Array()
var _theta_time: float = NAN
## A sea spot's swell (9.21): which of the trains it is (the first index, how many), each train's
## phase field over the grid (SwellRefraction.waves: the phase without the time, the wave vector x and
## z, three values a node) and its own phase at time 0.
var _swell_first: int = 0
var _swell_trains: int = 0
var _swell_waves: Array[PackedFloat64Array] = []
var _swell_phase0: PackedFloat64Array = PackedFloat64Array()
var _cell_m: float = 1.0
## Per train: the grid's band its amplitude comes from, and the share of the band's amplitude it carries
## (a crest part 1 / sqrt(crest_parts), 9.23; else 1).
var _band_of: PackedInt32Array = PackedInt32Array()
var _part_scale: PackedFloat64Array = PackedFloat64Array()
## Per train, its shape in shallow water at the point last asked (9.27): Abreu's r (0: the sine) and phi.
var _shape_r: PackedFloat64Array = PackedFloat64Array()
var _shape_phi: PackedFloat64Array = PackedFloat64Array()

## The chop's amplitude on the swell is held within these times its own (9.22): far beyond what the
## swell's steepness gives (A K is at most pi/7 for one train), only a guard.
const CHOP_ON_SWELL_LEAST: float = 0.5
const CHOP_ON_SWELL_MOST: float = 1.5


func _init(lake_waves: LakeWaves, water_config: WaterConfig = null) -> void:
	super(null, water_config, 0.0)
	lake = lake_waves
	fades_with_depth = true
	# The wind trains the physics floats on, each as its crest parts (9.23; one part: the train itself),
	# then a sea spot's swell trains.
	var wind_bands: int = mini(lake.physics_count, lake.wind_band_count)
	var parts: int = maxi(lake.crest_parts, 1)
	var part_scale: float = 1.0 / sqrt(float(parts)) if parts > 1 else 1.0
	for band: int in wind_bands:
		for part: int in parts:
			var p: int = band * parts + part
			_add_train(TAU / lake.part_wavelength_m[p] if parts > 1 else lake.wave_number[band], -1.0,
				lake.part_dir_x[p], lake.part_dir_z[p], lake.part_wavelength_m[p], lake.part_phase0[p], band, part_scale)
	for band: int in range(wind_bands, lake.physics_count):
		var swell: int = band - lake.wind_band_count
		_add_train(lake.wave_number[band], lake.swell_omega[swell], lake.dir_x[band], lake.dir_z[band],  # its period, in any depth
			lake.wavelength_m[band], lake.phase0[band], band, 1.0)
	count = k.size()
	# The swell trains' shape in shallow water (9.27, NearshoreWaveShape): Abreu's r and phi per train, set
	# where it is asked (_swell_here()); r = 0 (every other train): the sine.
	_shape_r.resize(count)
	_shape_r.fill(0.0)
	_shape_phi.resize(count)
	_shape_phi.fill(0.0)
	amplitude.resize(count)
	amplitude.fill(0.0)
	steepness.resize(count)
	steepness.fill(0.0)
	footprint_factor.resize(count)
	footprint_factor.fill(1.0)
	_theta.resize(count)
	_theta.fill(0.0)
	_columns = lake.map.columns
	_rows = lake.map.rows
	_x0_m = lake.map.x0_m
	_z0_m = lake.map.z0_m
	_per_cell = 1.0 / lake.map.cell_m
	_grid = lake.amplitudes
	_stride = lake.band_count
	_cell_m = lake.map.cell_m
	if lake.swell_field != null:
		_swell_first = wind_bands * parts
		_swell_trains = clampi(lake.physics_count - lake.wind_band_count, 0, lake.swell_count)
		for s: int in _swell_trains:
			_swell_waves.append(lake.swell_field.waves[s])
			_swell_phase0.append(lake.phase0[lake.wind_band_count + s])


## Where swell train s is among the physics' trains (its bound harmonic is at swell_train(s) +
## the number of swell trains).
func swell_train(s: int) -> int:
	return _swell_first + s


## One train of the physics: its wave number (rad/m), its angular frequency (rad/s; below 0: the lake's
## dispersion at its reference depth), direction, length, phase at the origin, the grid's band its
## amplitude comes from and the share of that band's amplitude it carries.
func _add_train(wave_k: float, wave_omega: float, direction_x: float, direction_z: float, length_m: float, phase0: float,
		band: int, scale: float) -> void:
	if wave_omega < 0.0:
		wave_omega = WaveField.angular_frequency(wave_k, lake.reference_depth_m)
	k.append(wave_k)
	c.append(wave_omega / wave_k)
	omega.append(wave_omega)
	dir_x.append(direction_x)
	dir_z.append(direction_z)
	wavelength.append(length_m)
	phase.append(phase0)
	_band_of.append(band)
	_part_scale.append(scale)


## The lake's trains keep the direction they were built with: a new wind direction means new lake
## waves (LakeWaves), never turned trains (9.12).
func set_wind_bearing(_wind_from_bearing_deg: float) -> void:
	pass


## Makes this view the water a hull feels: each train's height averaged over the hull's wet bottom,
## length_m along its bow's direction `forward` (x, z) and beam_m across (9.18). The pressure of a
## wave of wave number k under a flat bottom of length l is its mean over that length, which for a
## sine wave is sin(k l / 2) / (k l / 2) (linear theory: the wave's pressure integrated over the
## bottom); a bottom l long is taken as a Gaussian of the same spread, l^2 / 12, so the factor is
## exp(-k^2 s^2 / 2) with s^2 = (l cos a)^2 / 12 + (b sin a)^2 / 12 for a train running at an angle
## a to the bow, smooth and never negative. A wave longer than the bottom is felt nearly whole; a
## wave shorter than it is bridged.
func set_footprint(length_m: float, beam_m: float, forward: Vector2) -> void:
	var length_spread: float = length_m * length_m / 12.0
	var beam_spread: float = beam_m * beam_m / 12.0
	for i: int in count:
		var along: float = forward.x * dir_x[i] + forward.y * dir_z[i]
		var across_squared: float = maxf(1.0 - along * along, 0.0)
		var spread: float = along * along * length_spread + across_squared * beam_spread
		footprint_factor[i] = exp(-0.5 * k[i] * k[i] * spread)


## Sets the trains' amplitudes and steepness to those at a game position (bilinear between the
## grid's nodes; flat off the grid), times the view's footprint factors.
func amplitudes_for(x: float, z: float) -> void:
	var fx: float = (x - _x0_m) * _per_cell
	var fz: float = (z - _z0_m) * _per_cell
	if fx < 0.0 or fz < 0.0 or fx >= _columns - 1.0 or fz >= _rows - 1.0:
		amplitude.fill(0.0)
		steepness.fill(0.0)
		return
	var column: int = int(fx)
	var row: int = int(fz)
	var tx: float = fx - column
	var tz: float = fz - row
	var north: int = (row * _columns + column) * _stride
	var south: int = north + _columns * _stride
	for i: int in count:
		var band: int = _band_of[i]
		var top: float = lerpf(_grid[north + band], _grid[north + _stride + band], tx)
		var bottom: float = lerpf(_grid[south + band], _grid[south + _stride + band], tx)
		var wave_a: float = lerpf(top, bottom, tz) * _part_scale[i] * footprint_factor[i]
		amplitude[i] = wave_a
		steepness[i] = minf(k[i] * wave_a, LakeWaves.MAX_STEEPNESS)
	if _swell_trains > 0:
		_swell_here(x, z, column, row, tx, tz)


## A sea spot's swell trains at a point (9.21): each the local plane wave of its phase field, the four
## nearest nodes' own waves carried to the point (SwellRefraction.local_wave(), written out: the hull
## asks this about fifty times a substep). Sets the trains' wave number, direction, speed, phase and
## steepness; the trains' times are worked out again on the next ask.
func _swell_here(x: float, z: float, column: int, row: int, tx: float, tz: float) -> void:
	var w_nw: float = (1.0 - tx) * (1.0 - tz)
	var w_ne: float = tx * (1.0 - tz)
	var w_sw: float = (1.0 - tx) * tz
	var w_se: float = tx * tz
	var west_m: float = tx * _cell_m          # from the west nodes to the point
	var east_m: float = (tx - 1.0) * _cell_m  # from the east nodes
	var north_m: float = tz * _cell_m
	var south_m: float = (tz - 1.0) * _cell_m
	var nw: int = (row * _columns + column) * 3
	var sw: int = nw + _columns * 3
	var swell_variance: float = 0.0  # of the water's swell here (not the hull's view), for its shape
	for s: int in _swell_trains:
		var i: int = _swell_first + s
		var values: PackedFloat64Array = _swell_waves[s]
		var kx: float = w_nw * values[nw + 1] + w_ne * values[nw + 4] + w_sw * values[sw + 1] + w_se * values[sw + 4]
		var kz: float = w_nw * values[nw + 2] + w_ne * values[nw + 5] + w_sw * values[sw + 2] + w_se * values[sw + 5]
		var wave_k: float = sqrt(kx * kx + kz * kz)
		if wave_k <= 1e-6:
			amplitude[i] = 0.0
			steepness[i] = 0.0
			continue
		var phase_here: float = (w_nw * (values[nw] + 0.5 * (values[nw + 1] * west_m + values[nw + 2] * north_m))
			+ w_ne * (values[nw + 3] + 0.5 * (values[nw + 4] * east_m + values[nw + 5] * north_m))
			+ w_sw * (values[sw] + 0.5 * (values[sw + 1] * west_m + values[sw + 2] * south_m))
			+ w_se * (values[sw + 3] + 0.5 * (values[sw + 4] * east_m + values[sw + 5] * south_m)))
		k[i] = wave_k
		dir_x[i] = kx / wave_k
		dir_z[i] = kz / wave_k
		c[i] = omega[i] / wave_k
		phase[i] = phase_here + _swell_phase0[s] - (kx * x + kz * z)
		# In shallow water the orbits are flat ellipses (9.24): the water moves sideways a / tanh(k h), more
		# than it rises and falls; tanh(k h) = omega² / (g k) by the dispersion relation, so the train's own
		# wave number says how shallow it is.
		var tanh_kh: float = minf(omega[i] * omega[i] / (G * wave_k), 1.0)
		steepness[i] = minf(wave_k * amplitude[i] / tanh_kh, LakeWaves.MAX_STEEPNESS)
		_shape_r[i] = tanh_kh  # held here until the swell's Hs is known (below)
		var water_a: float = amplitude[i] / footprint_factor[i] if footprint_factor[i] > 0.0 else 0.0
		swell_variance += water_a * water_a / 2.0
	# Its shape in shallow water (9.27): peaked crests, then the front face steep, from the swell's Ursell
	# number here (Hs the two trains', each its own wave number and depth's tanh(kh)).
	var swell_hs: float = 4.0 * sqrt(swell_variance)
	for s: int in _swell_trains:
		var i: int = _swell_first + s
		var tanh_kh: float = _shape_r[i]
		_shape_r[i] = 0.0
		_shape_phi[i] = 0.0
		if swell_hs > 0.0 and tanh_kh > 0.0 and amplitude[i] > 0.0:
			var r_phi: Vector2 = NearshoreWaveShape.r_phi_for(swell_hs, k[i], tanh_kh)
			_shape_r[i] = r_phi.x
			_shape_phi[i] = r_phi.y
	_theta_time = NAN


## The trains at a point and a moment: their amplitudes there (amplitudes_for()), and on a sea spot
## the chop riding on the swell (_chop_on_swell()). Every query that knows its time starts here.
func waves_at(x: float, z: float, t: float) -> void:
	amplitudes_for(x, z)
	if _swell_trains > 0:
		_chop_on_swell(x, z, t)


## The chop riding on the swell (9.22): a short wave on a long one is higher on the long wave's crest and
## lower in its trough, a = a0 (1 + A K sin(theta)) for each long train of amplitude A, wave number K
## and phase theta (its surface A sin(theta)): the long wave's strain does work on the short one
## (Longuet-Higgins and Stewart 1960, the radiation stress). The other half of their result, the short
## waves squeezed shorter on the long crest, is the Gerstner sum's own: the swell moves the chop's rest
## points with its orbits. Each wind train's amplitude times the factor (held between 0.5 and 1.5), its
## steepness k a with it. The swell's amplitude is the water's, not the hull's view of it.
func _chop_on_swell(x: float, z: float, t: float) -> void:
	var factor: float = 1.0
	for s: int in _swell_trains:
		var i: int = _swell_first + s
		if footprint_factor[i] <= 0.0:
			continue
		var swell_amplitude: float = amplitude[i] / footprint_factor[i]
		factor += swell_amplitude * k[i] * sin(k[i] * (dir_x[i] * x + dir_z[i] * z) + phase[i] - omega[i] * t)
	factor = clampf(factor, CHOP_ON_SWELL_LEAST, CHOP_ON_SWELL_MOST)
	for i: int in _swell_first:
		amplitude[i] *= factor
		steepness[i] = minf(k[i] * amplitude[i], LakeWaves.MAX_STEEPNESS)


# height_at, normal_at and velocity_at as WaveField's, with the amplitudes read once (WaveField's
# would read them again through rest_point_at()).
func height_at(x: float, z: float, t: float) -> float:
	waves_at(x, z, t)
	if count == 0:
		return base_height_m
	var rest: Vector2 = rest_point_from(x, z, t, Vector2(x, z))
	return base_height_m + displacement_at(rest.x, rest.y, t).y


## The rest point of the surface point at (x, z), with the amplitudes there (so the _rest functions
## that follow answer for this point).
func rest_point_at(x: float, z: float, t: float) -> Vector2:
	waves_at(x, z, t)
	return super(x, z, t)


func normal_at(x: float, z: float, t: float) -> Vector3:
	waves_at(x, z, t)
	if count == 0:
		return Vector3.UP
	var rest: Vector2 = rest_point_from(x, z, t, Vector2(x, z))
	return normal_at_rest(rest.x, rest.y, t)


func velocity_at(x: float, z: float, t: float) -> Vector3:
	waves_at(x, z, t)
	if count == 0:
		return Vector3.ZERO
	var rest: Vector2 = rest_point_from(x, z, t, Vector2(x, z))
	return velocity_at_rest(rest.x, rest.y, t)


## WaveField.sample_at with the solve written out here (the same sums in the same order, so the
## same answers to the last bit): the hull asks this about fifty times a substep, and every function
## call costs GDScript about as much as a train's arithmetic.
func sample_at(x: float, z: float, time_s: float, samples: PackedFloat64Array, index: int) -> void:
	waves_at(x, z, time_s)
	var at: int = index * SAMPLE_SIZE
	var rest: Vector2 = Vector2(x, z)
	if samples[at + SAMPLE_IS_SET] > 0.5:
		var sideways_x: float = samples[at + SAMPLE_X] - samples[at + SAMPLE_REST_X]
		var sideways_z: float = samples[at + SAMPLE_Z] - samples[at + SAMPLE_REST_Z]
		rest = Vector2(x - sideways_x, z - sideways_z)
	if count == 0:
		write_sample(samples, index, x, z, time_s, rest, base_height_m, Vector3.UP, Vector3.ZERO)
		return
	_thetas_at(time_s)
	for pass_index: int in SOLVE_MAX_ITERATIONS:
		var sideways: Vector2 = Vector2.ZERO
		for i: int in count:
			var wave_k: float = k[i]
			var wave_x: float = dir_x[i]
			var wave_z: float = dir_z[i]
			var horizontal: float = steepness[i] / wave_k * cos(wave_k * (wave_x * rest.x + wave_z * rest.y) + _theta[i])
			sideways.x += wave_x * horizontal
			sideways.y += wave_z * horizontal
		var next: Vector2 = Vector2(x - sideways.x, z - sideways.y)
		var moved: float = next.distance_to(rest)
		rest = next
		if moved < SOLVE_TOLERANCE_M:
			break
	_answers_at_rest(x, z, time_s, rest, samples, index)


func _phase_of_wave(i: int) -> float:
	return phase[i]


## Each train's phase at the origin less omega t, for time t (kept until another time is asked).
func _thetas_at(t: float) -> void:
	if t == _theta_time:
		return
	_theta_time = t
	for i: int in count:
		_theta[i] = phase[i] - omega[i] * t


## WaveField.rest_point_from with the trains' times worked out once for all the passes.
func rest_point_from(x: float, z: float, t: float, start: Vector2) -> Vector2:
	if count == 0:
		return Vector2(x, z)
	_thetas_at(t)
	var rest: Vector2 = start
	for pass_index: int in SOLVE_MAX_ITERATIONS:
		var sideways: Vector2 = _sideways_at_thetas(rest.x, rest.y)
		var next: Vector2 = Vector2(x - sideways.x, z - sideways.y)
		var moved: float = next.distance_to(rest)
		rest = next
		if moved < SOLVE_TOLERANCE_M:
			break
	return rest


## The sideways displacement at a rest point, with the trains' times already in _theta.
func _sideways_at_thetas(rest_x: float, rest_z: float) -> Vector2:
	var sideways: Vector2 = Vector2.ZERO
	for i: int in count:
		var wave_k: float = k[i]
		var wave_x: float = dir_x[i]
		var wave_z: float = dir_z[i]
		var horizontal: float = steepness[i] / wave_k * cos(wave_k * (wave_x * rest_x + wave_z * rest_z) + _theta[i])
		sideways.x += wave_x * horizontal
		sideways.y += wave_z * horizontal
	return sideways


## The highest crest at a game position: the sum of the trains' amplitudes there (the AI's sea
## height, RaceObservation.sea_height_m()).
func crest_height_at(x: float, z: float) -> float:
	amplitudes_for(x, z)
	var total: float = 0.0
	for i: int in count:
		total += amplitude[i]
	return total


## As WaveField.displacement_at, with each train's own phase.
func displacement_at(rest_x: float, rest_z: float, t: float) -> Vector3:
	_thetas_at(t)
	var displacement: Vector3 = Vector3.ZERO
	for i: int in count:
		var wave_phase: float = k[i] * (dir_x[i] * rest_x + dir_z[i] * rest_z) + _theta[i]
		var horizontal: float = steepness[i] / k[i] * cos(wave_phase)
		displacement.x += dir_x[i] * horizontal
		displacement.z += dir_z[i] * horizontal
		var rise: float = sin(wave_phase)
		if _shape_r[i] > 0.0:  # a swell train's shape in shallow water (9.27)
			rise = NearshoreWaveShape.at(wave_phase, _shape_r[i], _shape_phi[i]).x
		displacement.y += amplitude[i] * rise
	return displacement


func _sideways_displacement_at(rest_x: float, rest_z: float, t: float) -> Vector2:
	_thetas_at(t)
	return _sideways_at_thetas(rest_x, rest_z)


func normal_at_rest(rest_x: float, rest_z: float, t: float) -> Vector3:
	_thetas_at(t)
	var tangent_x: Vector3 = Vector3(1.0, 0.0, 0.0)
	var tangent_z: Vector3 = Vector3(0.0, 0.0, 1.0)
	for i: int in count:
		var wave_phase: float = k[i] * (dir_x[i] * rest_x + dir_z[i] * rest_z) + _theta[i]
		var sin_phase: float = sin(wave_phase)
		var cos_phase: float = cos(wave_phase)
		var rise_slope: float = cos_phase  # d(rise) / d(phase): the sine's cosine, or the shape's (9.27)
		if _shape_r[i] > 0.0:
			rise_slope = NearshoreWaveShape.at(wave_phase, _shape_r[i], _shape_phi[i]).y
		tangent_x.x -= dir_x[i] * dir_x[i] * steepness[i] * sin_phase
		tangent_x.y += amplitude[i] * k[i] * dir_x[i] * rise_slope
		tangent_x.z -= dir_x[i] * dir_z[i] * steepness[i] * sin_phase
		tangent_z.x -= dir_x[i] * dir_z[i] * steepness[i] * sin_phase
		tangent_z.y += amplitude[i] * k[i] * dir_z[i] * rise_slope
		tangent_z.z -= dir_z[i] * dir_z[i] * steepness[i] * sin_phase
	return tangent_z.cross(tangent_x).normalized()


func velocity_at_rest(rest_x: float, rest_z: float, t: float) -> Vector3:
	_thetas_at(t)
	var velocity: Vector3 = Vector3.ZERO
	for i: int in count:
		var wave_phase: float = k[i] * (dir_x[i] * rest_x + dir_z[i] * rest_z) + _theta[i]
		var forward: float = steepness[i] * c[i] * sin(wave_phase)
		velocity.x += dir_x[i] * forward
		velocity.z += dir_z[i] * forward
		var rise_slope: float = cos(wave_phase)
		if _shape_r[i] > 0.0:  # 9.27
			rise_slope = NearshoreWaveShape.at(wave_phase, _shape_r[i], _shape_phi[i]).y
		velocity.y -= amplitude[i] * omega[i] * rise_slope
	return velocity


## As WaveField._answers_at_rest, with each train's own phase.
func _answers_at_rest(x: float, z: float, t: float, rest: Vector2, samples: PackedFloat64Array, index: int) -> void:
	_thetas_at(t)
	var rest_x: float = rest.x
	var rest_z: float = rest.y
	var displacement: Vector3 = Vector3.ZERO  # only its vertical part, the height, is needed
	var tangent_x: Vector3 = Vector3(1.0, 0.0, 0.0)
	var tangent_z: Vector3 = Vector3(0.0, 0.0, 1.0)
	var velocity: Vector3 = Vector3.ZERO
	for i: int in count:
		var wave_k: float = k[i]
		var wave_x: float = dir_x[i]
		var wave_z: float = dir_z[i]
		var wave_a: float = amplitude[i]
		var wave_s: float = steepness[i]
		var wave_omega: float = omega[i]
		var wave_phase: float = wave_k * (wave_x * rest_x + wave_z * rest_z) + _theta[i]
		var sin_phase: float = sin(wave_phase)
		var cos_phase: float = cos(wave_phase)
		# The rise and fall: the sine, or a swell train's shape in shallow water (9.27).
		var rise: float = sin_phase
		var rise_slope: float = cos_phase
		if _shape_r[i] > 0.0:
			var shaped: Vector2 = NearshoreWaveShape.at(wave_phase, _shape_r[i], _shape_phi[i])
			rise = shaped.x
			rise_slope = shaped.y
		displacement.y += wave_a * rise
		var cross_term: float = wave_x * wave_z * wave_s * sin_phase
		tangent_x.x -= wave_x * wave_x * wave_s * sin_phase
		tangent_x.y += wave_a * wave_k * wave_x * rise_slope
		tangent_x.z -= cross_term
		tangent_z.x -= cross_term
		tangent_z.y += wave_a * wave_k * wave_z * rise_slope
		tangent_z.z -= wave_z * wave_z * wave_s * sin_phase
		var forward: float = wave_s * c[i] * sin_phase
		velocity.x += wave_x * forward
		velocity.z += wave_z * forward
		velocity.y -= wave_a * wave_omega * rise_slope
	var normal: Vector3 = tangent_z.cross(tangent_x).normalized()
	write_sample(samples, index, x, z, t, rest, base_height_m + displacement.y, normal, velocity)


## WaveField._velocity_at_rest_below (the fin's water) with a swell train's shape in shallow water (9.27).
func _velocity_at_rest_below(rest_x: float, rest_z: float, t: float, depth_m: float) -> Vector3:
	_thetas_at(t)
	var velocity: Vector3 = Vector3.ZERO
	for i: int in count:
		var wave_phase: float = k[i] * (dir_x[i] * rest_x + dir_z[i] * rest_z) + _theta[i]
		var fade: float = exp(-k[i] * depth_m)
		var forward: float = steepness[i] * c[i] * sin(wave_phase) * fade
		velocity.x += dir_x[i] * forward
		velocity.z += dir_z[i] * forward
		var rise_slope: float = cos(wave_phase)
		if _shape_r[i] > 0.0:
			rise_slope = NearshoreWaveShape.at(wave_phase, _shape_r[i], _shape_phi[i]).y
		velocity.y -= amplitude[i] * omega[i] * rise_slope * fade
	return velocity


## The highest crest the lake can have anywhere.
func total_amplitude_m() -> float:
	return lake.max_total_amplitude_m


## The lake's waves as the shader wants them (9.17): wave_a to wave_d are (direction x, direction z,
## phase at the origin, wavelength) of all the lake's trains, lake_envelope their amplitudes per
## node, lake_shape_trains how many of them (the first) the physics floats on and the picture shows
## as shape (the rest as shading only), lake_grid where the nodes lie (x and z of the first,
## 1 / their spacing), lake_grid_size how many, and the picture's own short train (lake_look_band,
## lake_look_data). lake_waves_on switches the shader from wave_a to wave_d's own amplitudes to the
## grid's.
func shader_parameters() -> Dictionary[String, Variant]:
	var parameters: Dictionary[String, Variant] = {}
	var names: Array[String] = ["wave_a", "wave_b", "wave_c", "wave_d"]
	for slot: int in WaveSetConfig.MAX_WAVES:
		if slot < lake.wind_band_count:
			parameters[names[slot]] = Vector4(lake.dir_x[slot], lake.dir_z[slot], lake.phase0[slot], lake.wavelength_m[slot])
		else:
			parameters[names[slot]] = Vector4(0.0, -1.0, 0.0, 10.0)
	parameters["wave_amplitudes"] = Vector4.ZERO
	parameters["base_height_m"] = base_height_m
	parameters["wave_depth_m"] = lake.reference_depth_m
	parameters["lake_waves_on"] = true
	parameters["lake_shape_trains"] = lake.physics_count
	# The wind trains' short-crested parts (9.23): wave_a to wave_d are each train's first part (the
	# train itself); lake_crest_side its others, two a train, (direction x, direction z, phase at the
	# origin, wavelength); each part carries 1 / lake_crest_parts of its train's energy.
	parameters["lake_crest_parts"] = lake.crest_parts
	var sides: PackedVector4Array = PackedVector4Array()
	for band: int in WaveSetConfig.MAX_WAVES:
		for side: int in 2:
			var p: int = band * lake.crest_parts + 1 + side
			if lake.crest_parts > 1 and band < lake.wind_band_count:
				sides.append(Vector4(lake.part_dir_x[p], lake.part_dir_z[p], lake.part_phase0[p], lake.part_wavelength_m[p]))
			else:
				sides.append(Vector4(0.0, -1.0, 0.0, 10.0))
	parameters["lake_crest_side"] = sides
	parameters["lake_grid"] = Vector4(_x0_m, _z0_m, _per_cell, 0.0)
	parameters["lake_grid_size"] = Vector2i(_columns, _rows)
	parameters["lake_look_band"] = Vector4(lake.look_dir.x, lake.look_dir.y, lake.look_phase0, lake.config.look_wavelength_m)
	# A sea spot's swell (9.20, 9.21): its two trains' angular frequencies and phases at time 0; their
	# phase fields, wave vectors and amplitudes per node in lake_swell_a and lake_swell_b, how far past
	# breaking in lake_swell_surf.
	parameters["lake_swell_on"] = lake.swell_count > 0
	# The picture's white water breaks the swell's waves at the physics' breaker index (9.24).
	parameters["surf_breaker_index"] = lake.config.swell_breaker_index
	if lake.swell_count >= 2:
		parameters["swell_omega"] = Vector2(lake.swell_omega[0], lake.swell_omega[1])
		parameters["swell_phase0"] = Vector2(lake.phase0[lake.wind_band_count], lake.phase0[lake.wind_band_count + 1])
	var textures: Dictionary[String, Texture2D] = lake.textures()
	for key: String in textures:
		parameters[key] = textures[key]
	return parameters
