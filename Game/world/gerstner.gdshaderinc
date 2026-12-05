// The Gerstner waves of res://sim/wave_field.gd (plan decision D5), for every shader that lies
// on the water: the water itself (res://world/water.gdshader) and the wake behind the board
// (res://world/effects/wake_foam.gdshader), so the wake rides exactly on the waves you see.
// The displacement of PHYSICS_SPEC.md 9.4 and the exact normal of 9.6a. Change one, change
// the other: wave_field.gd and this file must always compute the same surface.
//
// The parameters come from WaveField.shader_parameters() (ocean.gd sets them), and the clock
// is the simulation's, never the engine's.

// Per wave: travel direction (x, z), steepness, wavelength in m. An empty slot has amplitude 0.
uniform vec4 wave_a = vec4(0.0, -1.0, 0.0, 10.0);
uniform vec4 wave_b = vec4(0.0, -1.0, 0.0, 10.0);
uniform vec4 wave_c = vec4(0.0, -1.0, 0.0, 10.0);
uniform vec4 wave_d = vec4(0.0, -1.0, 0.0, 10.0);
uniform vec4 wave_amplitudes = vec4(0.0);
// The simulation clock (never the engine clock): set every frame by the ocean node.
uniform float water_time_s = 0.0;

const float G = 9.81;
// The depth the waves travel in, m (0: deep water): WaveField.angular_frequency() (PHYSICS_SPEC.md
// 9.18), omega^2 = g k tanh(k h).
uniform float wave_depth_m = 0.0;

// A wave's angular frequency from its wave number, in the water's depth (WaveField.angular_frequency()).
// tanh's argument is held at 10 (tanh(10) = 1 - 4e-9): a graphics card may work tanh out from
// exponentials, which overflow to infinity / infinity for a short wave in deep water.
float wave_omega(float k) {
	return wave_depth_m > 0.0 ? sqrt(G * k * tanh(min(k * wave_depth_m, 10.0))) : sqrt(G * k);
}

// Accumulates one wave: the displacement of 9.4, the tangent vectors of 9.6a and the
// rendering-only crest factor. `rest` is the world (x, z) of the undisplaced vertex.
void gerstner(vec4 wave, float amplitude, vec2 rest, float t, inout vec3 displacement, inout vec3 tangent_x, inout vec3 tangent_z, inout float crest, inout float total_steepness) {
	if (amplitude <= 0.0) {
		return;
	}
	vec2 d = wave.xy;
	float s = wave.z;
	float k = 2.0 * PI / max(wave.w, 0.5);
	float omega = wave_omega(k);
	float phase = k * dot(d, rest) - omega * t;
	float sp = sin(phase);
	float cp = cos(phase);
	float horizontal = s / k * cp;
	displacement += vec3(d.x * horizontal, amplitude * sp, d.y * horizontal);
	tangent_x += vec3(-d.x * d.x * s * sp, amplitude * k * d.x * cp, -d.x * d.y * s * sp);
	tangent_z += vec3(-d.x * d.y * s * sp, amplitude * k * d.y * cp, -d.y * d.y * s * sp);
	crest += s * sp;
	total_steepness += s;
}

// All four waves at the rest point `rest` at the simulation time: how far the surface point
// moved, the surface's two directions along x and z (their cross product is the normal), the
// sum of steepness x sin(phase) (the slope at a crest) and the total steepness.
void wave_surface(vec2 rest, out vec3 displacement, out vec3 tangent_x, out vec3 tangent_z, out float crest, out float total_steepness) {
	displacement = vec3(0.0);
	tangent_x = vec3(1.0, 0.0, 0.0);
	tangent_z = vec3(0.0, 0.0, 1.0);
	crest = 0.0;
	total_steepness = 0.0;
	gerstner(wave_a, wave_amplitudes.x, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner(wave_b, wave_amplitudes.y, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner(wave_c, wave_amplitudes.z, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner(wave_d, wave_amplitudes.w, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
}

// ---------------------------------------------------------------------------------------------
// A lake's own waves (PHYSICS_SPEC.md 9.17; res://sim/lake_wave_field.gd, res://sim/lake_waves.gd):
// with lake_waves_on, wave_a to wave_d are the lake's trains as (direction x, direction z, phase at
// the origin, wavelength), and each train's amplitude comes from the lake's grid (lake_envelope, one
// texel per node, RGBA = the four trains), read with texelFetch and mixed between the four nearest
// nodes exactly as LakeWaveField.amplitudes_for() does; the steepness is the physical one, k·A, at
// most pi/7. The physics floats on the first lake_shape_trains trains (the longest): only those
// move the surface (water_surface(); the water shader draws the others as shading). The physics
// reads the grid at the asked point, this at the vertex's rest point: they differ by a fraction of
// a millimetre (the heights change over 16 m, a rest point moves about 0.1 m at most).
uniform bool lake_waves_on = false;
uniform int lake_shape_trains = 4;
// The wind trains' short-crested parts (PHYSICS_SPEC.md 9.23; LakeWaves.crest_parts): with 3, wave_a to
// wave_d are each train's first part (the train itself) and lake_crest_side its two others, two a train
// in the trains' order, as (direction x, direction z, phase at the origin, wavelength); each part carries
// 1 / lake_crest_parts of its train's energy. 1: the trains alone, as before.
uniform int lake_crest_parts = 1;
uniform vec4 lake_crest_side[8];
uniform sampler2D lake_envelope : filter_nearest, repeat_disable;
// x and z of the first node, 1 / the nodes' spacing; the number of nodes west to east, north to south.
uniform vec4 lake_grid = vec4(0.0, 0.0, 1.0, 0.0);
uniform ivec2 lake_grid_size = ivec2(0);

// A sea spot's swell bent by the bottom (PHYSICS_SPEC.md 9.20, 9.21; LakeWaves, SwellRefraction): two
// long trains after the wind sea's. Each node holds a train's phase without the time (rad), its wave
// vector there (x, z, rad/m: it turns towards the beach and gets longer in the shallows) and its
// amplitude (m), in lake_swell_a and lake_swell_b (RGBA); each node's depth (red) and how far past
// breaking the swell is there (green) in lake_swell_surf. swell_omega: each train's angular frequency
// (rad/s), swell_phase0 its phase at time 0. Off on every lake (lake_swell_on false), so a lake's water
// is what it was.
uniform bool lake_swell_on = false;
uniform vec2 swell_omega = vec2(1.0);
uniform vec2 swell_phase0 = vec2(0.0);
uniform sampler2D lake_swell_a : filter_nearest, repeat_disable;
uniform sampler2D lake_swell_b : filter_nearest, repeat_disable;
uniform sampler2D lake_swell_surf : filter_nearest, repeat_disable;

// The four trains' amplitudes at a world (x, z): bilinear between the four nearest nodes, 0 off the
// grid (LakeWaveField.amplitudes_for()).
vec4 lake_amplitudes(vec2 xz) {
	vec2 f = (xz - lake_grid.xy) * lake_grid.z;
	if (f.x < 0.0 || f.y < 0.0 || f.x >= float(lake_grid_size.x - 1) || f.y >= float(lake_grid_size.y - 1)) {
		return vec4(0.0);
	}
	ivec2 node = ivec2(f);
	vec2 t = f - vec2(node);
	vec4 north = mix(texelFetch(lake_envelope, node, 0), texelFetch(lake_envelope, node + ivec2(1, 0), 0), t.x);
	vec4 south = mix(texelFetch(lake_envelope, node + ivec2(0, 1), 0), texelFetch(lake_envelope, node + ivec2(1, 1), 0), t.x);
	return mix(north, south, t.y);
}

// One swell train at a world (x, z): (its phase without the time, its wave vector x and z, its
// amplitude), 0 off the grid. The phase is the four nearest nodes' own waves carried to the point,
// each node's phase plus half its wave vector times the way from the node (exact for a phase that
// bends evenly); the wave vector and the amplitude mixed bilinearly; as LakeWaveField._swell_here().
vec4 lake_swell_train(sampler2D train, vec2 xz) {
	vec2 f = (xz - lake_grid.xy) * lake_grid.z;
	if (f.x < 0.0 || f.y < 0.0 || f.x >= float(lake_grid_size.x - 1) || f.y >= float(lake_grid_size.y - 1)) {
		return vec4(0.0);
	}
	ivec2 node = ivec2(f);
	vec2 t = f - vec2(node);
	vec2 from_nw = t / lake_grid.z;          // the way from the north-west node to the point, m
	vec2 from_se = (t - 1.0) / lake_grid.z;  // and from the south-east node
	vec4 nw = texelFetch(train, node, 0);
	vec4 ne = texelFetch(train, node + ivec2(1, 0), 0);
	vec4 sw = texelFetch(train, node + ivec2(0, 1), 0);
	vec4 se = texelFetch(train, node + ivec2(1, 1), 0);
	nw.x += 0.5 * dot(nw.yz, from_nw);
	ne.x += 0.5 * dot(ne.yz, vec2(from_se.x, from_nw.y));
	sw.x += 0.5 * dot(sw.yz, vec2(from_nw.x, from_se.y));
	se.x += 0.5 * dot(se.yz, from_se);
	return mix(mix(nw, ne, t.x), mix(sw, se, t.x), t.y);
}

// The swell arriving at a world (x, z), for the surf (PHYSICS_SPEC.md 9.26): each train's amplitude, the
// largest of the four nearest nodes'. The grid's last cell before the shore mixes the land's nothing into
// the bilinear amplitude, which would hide the surf the depth makes; a surf zone begins where the
// arriving wave is too high for the depth. 0 off the grid.
vec2 lake_swell_arriving(vec2 xz) {
	vec2 f = (xz - lake_grid.xy) * lake_grid.z;
	if (f.x < 0.0 || f.y < 0.0 || f.x >= float(lake_grid_size.x - 1) || f.y >= float(lake_grid_size.y - 1)) {
		return vec2(0.0);
	}
	ivec2 node = ivec2(f);
	float a = max(max(texelFetch(lake_swell_a, node, 0).w, texelFetch(lake_swell_a, node + ivec2(1, 0), 0).w),
		max(texelFetch(lake_swell_a, node + ivec2(0, 1), 0).w, texelFetch(lake_swell_a, node + ivec2(1, 1), 0).w));
	float b = max(max(texelFetch(lake_swell_b, node, 0).w, texelFetch(lake_swell_b, node + ivec2(1, 0), 0).w),
		max(texelFetch(lake_swell_b, node + ivec2(0, 1), 0).w, texelFetch(lake_swell_b, node + ivec2(1, 1), 0).w));
	return vec2(a, b);
}

// The grid's depth (x, m; land 0 or less) and how far past breaking the swell is (y) at a world (x, z),
// bilinear; deep water (1000 m) off the grid.
vec2 lake_swell_surf_at(vec2 xz) {
	vec2 f = (xz - lake_grid.xy) * lake_grid.z;
	if (f.x < 0.0 || f.y < 0.0 || f.x >= float(lake_grid_size.x - 1) || f.y >= float(lake_grid_size.y - 1)) {
		return vec2(1000.0, 0.0);
	}
	ivec2 node = ivec2(f);
	vec2 t = f - vec2(node);
	vec2 north = mix(texelFetch(lake_swell_surf, node, 0).rg, texelFetch(lake_swell_surf, node + ivec2(1, 0), 0).rg, t.x);
	vec2 south = mix(texelFetch(lake_swell_surf, node + ivec2(0, 1), 0).rg, texelFetch(lake_swell_surf, node + ivec2(1, 1), 0).rg, t.x);
	return mix(north, south, t.y);
}

// One lake train, as gerstner() but with its own phase and the physical steepness, scaled by
// `weight` (the share of the train the mesh shows as shape: 1 near the camera, less where the mesh's
// cells are too big for it; water.gdshader adds the rest as shading).
void gerstner_lake(vec4 wave, float amplitude, float weight, vec2 rest, float t, inout vec3 displacement, inout vec3 tangent_x, inout vec3 tangent_z, inout float crest, inout float total_steepness) {
	if (amplitude <= 0.0 || weight <= 0.0) {
		return;
	}
	vec2 d = wave.xy;
	float k = 2.0 * PI / max(wave.w, 0.5);
	float omega = wave_omega(k);
	float a = amplitude * weight;
	float s = min(k * amplitude, PI / 7.0) * weight;
	float phase = k * dot(d, rest) - omega * t + wave.z;
	float sp = sin(phase);
	float cp = cos(phase);
	float horizontal = s / k * cp;
	displacement += vec3(d.x * horizontal, a * sp, d.y * horizontal);
	tangent_x += vec3(-d.x * d.x * s * sp, a * k * d.x * cp, -d.x * d.y * s * sp);
	tangent_z += vec3(-d.x * d.y * s * sp, a * k * d.y * cp, -d.y * d.y * s * sp);
	crest += s * sp;
	total_steepness += s;
}

// A wave's shape in shallow water (PHYSICS_SPEC.md 9.27; NearshoreWaveShape, which explains it): Abreu et
// al.'s (2010) r and phi from the Ursell number (3/8) Hs k / (kh)³ by Ruessink et al.'s (2012) fit.
vec2 nearshore_r_phi(float hs, float k, float tanh_kh) {
	float kh = atanh(clamp(tanh_kh, 1e-6, 0.9999));
	float ur = 0.375 * hs * k / (kh * kh * kh);
	if (ur <= 0.0) {
		return vec2(0.0);
	}
	float b_total = 0.857 / (1.0 + exp((-0.471 - log(ur) / log(10.0)) / 0.297));
	float psi = radians(-90.0 + 90.0 * tanh(0.815 / pow(ur, 0.672)));
	float b = sqrt(2.0) * b_total / sqrt(2.0 * b_total * b_total + 9.0);
	return vec2(2.0 * b / (1.0 + b * b), -psi - 0.5 * PI);
}

// The shape at phase theta (the sine's own: crest at pi/2 for r = 0): (f, df / dtheta), f(theta) = A(pi -
// theta) with Abreu's A(x).
vec2 nearshore_shape(float theta, float r, float phi) {
	float x = PI - theta;
	float root = sqrt(1.0 - r * r);
	float lift = r * sin(phi) / (1.0 + root);
	float below = 1.0 - r * cos(x + phi);
	float top = sin(x) + lift;
	return vec2(root * top / below, -root * (cos(x) * below - top * r * sin(x + phi)) / (below * below));
}

// One swell train (lake_swell_train()) as a Gerstner wave: the local plane wave of its phase field, its
// own angular frequency and phase at time 0. In shallow water (9.24) its orbits are flat ellipses, the
// water moving sideways a / tanh(kh) (tanh(kh) = omega² / (g k): the train's own wave number says how
// shallow it is), so its steepness for the sideways motion is k a / tanh(kh), at most pi/7; and (9.27)
// it rises and falls by the nearshore shape for the swell's Hs here (swell_hs): peaked crests, then its
// front face steep, then the bore's sawtooth. As LakeWaveField.
void gerstner_swell(vec4 train, float omega, float phase0, float t, float swell_hs, inout vec3 displacement, inout vec3 tangent_x, inout vec3 tangent_z, inout float crest, inout float total_steepness) {
	float a = train.w;
	float k = length(train.yz);
	if (a <= 0.0 || k <= 1e-6) {
		return;
	}
	vec2 d = train.yz / k;
	float tanh_kh = min(omega * omega / (G * k), 1.0);
	float s = min(k * a / tanh_kh, PI / 7.0);
	float phase = train.x + phase0 - omega * t;
	float sp = sin(phase);
	float cp = cos(phase);
	vec2 shape = vec2(sp, cp);
	vec2 r_phi = nearshore_r_phi(swell_hs, k, tanh_kh);
	if (r_phi.x > 0.0) {
		shape = nearshore_shape(phase, r_phi.x, r_phi.y);
	}
	float horizontal = s / k * cp;
	displacement += vec3(d.x * horizontal, a * shape.x, d.y * horizontal);
	tangent_x += vec3(-d.x * d.x * s * sp, a * k * d.x * shape.y, -d.x * d.y * s * sp);
	tangent_z += vec3(-d.x * d.y * s * sp, a * k * d.y * shape.y, -d.y * d.y * s * sp);
	crest += s * sp;
	total_steepness += s;
}

// The chop riding on the swell (PHYSICS_SPEC.md 9.22; LakeWaveField._chop_on_swell()): the factor on the
// wind trains' amplitudes where the two swell trains are `here_a` and `here_b` (lake_swell_train()), at
// time t: 1 + A K sin(theta) for each, higher on the swell's crests, lower in its troughs (Longuet-Higgins
// and Stewart 1960), held between 0.5 and 1.5.
float lake_chop_on_swell(vec4 here_a, vec4 here_b, float t) {
	float factor = 1.0;
	factor += here_a.w * length(here_a.yz) * sin(here_a.x + swell_phase0.x - swell_omega.x * t);
	factor += here_b.w * length(here_b.yz) * sin(here_b.x + swell_phase0.y - swell_omega.y * t);
	return clamp(factor, 0.5, 1.5);
}

// The same at a world (x, z) now: 1 without a swell.
float lake_chop_factor(vec2 rest) {
	if (!lake_swell_on) {
		return 1.0;
	}
	return lake_chop_on_swell(lake_swell_train(lake_swell_a, rest), lake_swell_train(lake_swell_b, rest), water_time_s);
}

// The lake's four trains at a rest point, each scaled by its weight (vec4(1.0): all of it), and the
// swell's own share of `crest` (its trains' steepness times the sine of their phase): the wind's
// whitecaps leave it out (PHYSICS_SPEC.md 9.26), since the swell breaks by its own rule (the water
// shader's surf), and in the shallows its sideways steepness k a / tanh(kh) grows large without the wave
// breaking. lake_wave_surface() below without that share.
void lake_wave_surface_parts(vec2 rest, vec4 weights, out vec3 displacement, out vec3 tangent_x, out vec3 tangent_z, out float crest, out float total_steepness, out float swell_crest) {
	swell_crest = 0.0;
	displacement = vec3(0.0);
	tangent_x = vec3(1.0, 0.0, 0.0);
	tangent_z = vec3(0.0, 0.0, 1.0);
	crest = 0.0;
	total_steepness = 0.0;
	vec4 amplitudes = lake_amplitudes(rest);
	// A sea spot's swell (long enough for any of the mesh's cells, so always all of it), and the chop
	// riding on it.
	vec4 swell_here_a = vec4(0.0);
	vec4 swell_here_b = vec4(0.0);
	if (lake_swell_on) {
		swell_here_a = lake_swell_train(lake_swell_a, rest);
		swell_here_b = lake_swell_train(lake_swell_b, rest);
		amplitudes *= lake_chop_on_swell(swell_here_a, swell_here_b, water_time_s);
	}
	// Each wind train as its short-crested parts (9.23; one part: the train itself).
	if (lake_crest_parts > 1) {
		amplitudes *= inversesqrt(float(lake_crest_parts));
		for (int side = 0; side < 2; side++) {
			gerstner_lake(lake_crest_side[side], amplitudes.x, weights.x, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
			gerstner_lake(lake_crest_side[2 + side], amplitudes.y, weights.y, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
			gerstner_lake(lake_crest_side[4 + side], amplitudes.z, weights.z, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
			gerstner_lake(lake_crest_side[6 + side], amplitudes.w, weights.w, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
		}
	}
	gerstner_lake(wave_a, amplitudes.x, weights.x, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner_lake(wave_b, amplitudes.y, weights.y, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner_lake(wave_c, amplitudes.z, weights.z, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	gerstner_lake(wave_d, amplitudes.w, weights.w, rest, water_time_s, displacement, tangent_x, tangent_z, crest, total_steepness);
	if (lake_swell_on) {
		float before_swell = crest;
		float swell_hs = 4.0 * sqrt(0.5 * (swell_here_a.w * swell_here_a.w + swell_here_b.w * swell_here_b.w));
		gerstner_swell(swell_here_a, swell_omega.x, swell_phase0.x, water_time_s, swell_hs, displacement, tangent_x, tangent_z, crest, total_steepness);
		gerstner_swell(swell_here_b, swell_omega.y, swell_phase0.y, water_time_s, swell_hs, displacement, tangent_x, tangent_z, crest, total_steepness);
		swell_crest = crest - before_swell;
	}
}

// The lake's trains at a rest point (lake_wave_surface_parts() without the swell's share of the crest).
void lake_wave_surface(vec2 rest, vec4 weights, out vec3 displacement, out vec3 tangent_x, out vec3 tangent_z, out float crest, out float total_steepness) {
	float swell_crest;
	lake_wave_surface_parts(rest, weights, displacement, tangent_x, tangent_z, crest, total_steepness, swell_crest);
}

// 1 for each lake train that moves the surface (the physics' trains), 0 for the others.
vec4 lake_shape_mask() {
	return vec4(lessThan(vec4(0.0, 1.0, 2.0, 3.0), vec4(float(lake_shape_trains))));
}

// The surface any shader on the water rides: the lake's trains the physics floats on, or the wave
// set's.
void water_surface(vec2 rest, out vec3 displacement, out vec3 tangent_x, out vec3 tangent_z, out float crest, out float total_steepness) {
	if (lake_waves_on) {
		lake_wave_surface(rest, lake_shape_mask(), displacement, tangent_x, tangent_z, crest, total_steepness);
	} else {
		wave_surface(rest, displacement, tangent_x, tangent_z, crest, total_steepness);
	}
}
