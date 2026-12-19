// The sail cloth's shape in the game, shared by sail_cloth.gdshader (the cloth and the luff
// sleeve) and sail_window.gdshader (the clear windows). RigVisuals (rig_visuals.gd) sets the
// instance uniforms from the simulation every physics tick (shape_sail).
//
// The mesh is res://assets/models/sail.glb (tools/blender/build_rig_models.py): the flat sail
// in its own frame, x along the boom from the mast (m), y up the mast from the mast foot (m),
// z across the sail. UV.x = u, the fraction of the way from the luff to the leech (or the
// foot) along a batten line; UV.y = 1 - v, where v runs from the tack (0) to the head (1);
// UV2.x = the length of that batten line (the chord), m.
//
// These bend the flat cloth:
// - the belly: a sail is cut with a curved profile. Its depth is `camber` times the chord
//   (about 7 %, a few per cent more with the load: RigFlex.belly_depth_share), deepest about a
//   quarter of the way back from the mast with a long flat run to the leech: the profile measured
//   on the 8.0 in the wind tunnel (Zhang et al. 2025, Fig. 5c, the 3rd batten; RigVisuals
//   DRAFT_POSITION, ENTRY_POWER, EXIT_POWER), the same at every angle and wind there (Fig. 5a: the
//   deepest point moves by millimetres). It bulges to the leeward side (`belly_side`);
// - the luff (R2.1, from the angle of attack: RigFlex): the cloth just behind the mast goes soft
//   and ripples as the sail is eased toward luffing (`luff_ripple`), and once it luffs the wind
//   meets it on its leeward face and pushes the front of the belly in (`luff_hollow`);
// - flutter (`flutter`, 0 to 1, from the pressure in the sail: RigVisuals.flutter_for): with no
//   pressure left the whole cloth flaps, most at the free leech;
// - the stall by height (R2.1, `stall_low`, `stall_mid`, `stall_high`: the lower, the middle and
//   the upper third, from the strips' attached flow or the table of their steady answers): where
//   the flow has let go, the cloth at the leech trembles, further in than a loose leech;
// - twist: the top of the sail opens to leeward under load (RigFlex, from the physics: the strip
//   sail's twist or its steady answer). As the strip sail has it, each batten section turns about
//   the mast as one piece: none below `twist_start_v` of the luff (above the boom, so the boom's
//   chord and the foot stay where the sheet holds them), then growing on a straight line up the
//   luff to `twist_head_rad` at the head;
// - the loose leech (wave 3: the twist and the loose leech are one thing): the top panels fall away
//   to leeward with the twist's curve, steepest at the top; when the head has twisted off
//   (`leech_open`, RigFlex) the loose cloth between the top battens falls away a little further toward
//   the free edge, still; the leech trembles by centimetres only when the sail is eased toward
//   luffing (`leech_slack`), most at the free edge, none on a batten line.
// - the flip (R2.2): while the sail goes over, each batten's belly is on its own side
//   (`batten_side`, RigVisuals: the lowest batten first, each with a snap), the cloth between two
//   battens in between.
// Then the whole cloth moves with the mast's bend (mast_bend.gdshaderinc).

#include "res://windsurfer/mast_bend.gdshaderinc"

// Which way the belly bulges: +1 toward the sail's +z, -1 toward -z. RigVisuals moves it
// smoothly through 0 (a flat sail) when the sail goes over to the other side.
instance uniform float belly_side : instance_index(0) = -1.0;
// Draft depth over chord (SailConfig.camber), less while the sail luffs.
instance uniform float camber : instance_index(1) = 0.1;
// How far the head is turned to leeward of the boom-level chord, rad (RigFlex.head_twist_rad).
instance uniform float twist_head_rad : instance_index(2) = 0.2;
// 0 = a sail with pressure in it (no movement), 1 = no pressure at all (flapping).
instance uniform float flutter : instance_index(3) = 0.0;
// The ripples' phase, rad: RigVisuals advances it with the simulation clock.
instance uniform float flutter_phase_rad : instance_index(4) = 0.0;
// (Indices 5 and 6 are the mast's bend, mast_bend.gdshaderinc.)
// How slack the upper leech is: 0 a tight membrane, 1 fully slack (RigFlex.leech_slack).
instance uniform float leech_slack : instance_index(7) = 0.0;
// The leech's tremble's phase, rad (RigFlex.leech_phase_rad, advanced with the simulation clock).
instance uniform float leech_phase_rad : instance_index(8) = 0.0;
// The cloth behind the mast: how soft (a ripple, 0 to 1) and how hollow (pushed in, 0 to 1)
// (RigFlex.luff_ripple, luff_hollow, from the angle of attack).
instance uniform float luff_ripple : instance_index(9) = 0.0;
instance uniform float luff_hollow : instance_index(10) = 0.0;
// How much of the flow has let go in the lower, the middle and the upper third (RigFlex.stall_bands).
instance uniform float stall_low : instance_index(11) = 0.0;
instance uniform float stall_mid : instance_index(12) = 0.0;
instance uniform float stall_high : instance_index(13) = 0.0;
// How far the upper leech has opened (RigFlex.leech_open, 0 to 1): the head twisted further than the
// sail meets the wind, the loose cloth of the top panels falls away to leeward between the battens.
// Still: a loaded sail does not tremble (wave 3).
instance uniform float leech_open : instance_index(14) = 0.0;

// The sail's colours, for sail_cloth.gdshader and sail_window.gdshader: the panel picture
// (sail_panels.png) and a race's sail colour. The picture's alpha says what each part is:
// 1 the sail's own red cloth (a race's colour replaces it), about 0.75 a printed graphic that
// keeps its colours (the flag, the black and white stripe), about 0.55 a print on the front
// only (the side the mesh faces, +z: the sail's port side; its sail number) and about 0.35 on
// the back only (the starboard side's number, drawn mirrored), 0 clear film.
uniform sampler2D panel_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// A race's sail colour (RigVisuals.tint_sail); white keeps the sail as it is.
uniform vec3 sail_tint : source_color = vec3(1.0, 1.0, 1.0);
// The cloth's own colour (the sail_cloth material in sail.glb): how light or dark a part of the
// cloth is next to it, so a tinted batten pocket stays darker than the panel around it.
uniform vec3 main_colour : source_color = vec3(0.769, 0.071, 0.094);

// The belly's profile (RigVisuals sets these from DRAFT_POSITION, ENTRY_POWER, EXIT_POWER): where it
// is deepest, as a fraction of the chord from the luff, and the powers of its rise from the luff
// and its fall to the leech.
uniform float draft_position = 0.26;
uniform float entry_power = 1.45;
uniform float exit_power = 1.15;
// The belly's depth up the sail (RigVisuals.depth_share_at): `camber` (the deepest, round the boom
// where the battens have cams) up to the share `deep_to_v` of the luff, then flatter on a smooth
// curve to `head_depth_share` of it at the head.
uniform float deep_to_v = 0.3;
uniform float head_depth_share = 0.5;
// Where the twist starts, as a share v of the luff from the tack to the head: the strip sail's
// SailConfig.strip_twist_start (0.31), its clew, a little above the boom (whose v is about 0.26).
uniform float twist_start_v = 0.31;
// The twist's shape above twist_start_v (RigFlex.twist_shape): at a share s of the way to the head,
// (1 - w) s + w s^3 of the head's twist, w = twist_top_weight: it steepens over the top panels.
uniform float twist_top_weight = 0.8;
// The opened leech's extra turn at the head at full opening, rad, from open_twist_from_v up on a
// smoothstep (RigFlex.LEECH_OPEN_TWIST_DEG, LEECH_OPEN_FROM_V).
uniform float open_twist_rad = 0.14;
uniform float open_twist_from_v = 0.6;
// The heights of the luff's tack and head in the model's axes, m (the drawn luff, along which v
// runs; RigVisuals sets them). The boom's height is no longer used by the twist (kept for the
// gear view, which sets it).
uniform float tack_height_m = 0.19;
uniform float head_height_m = 4.58;
uniform float boom_height_m = 1.4;
// Size of the ripple behind the mast, m, how far back it reaches (a fraction of the chord),
// the size of the flap at the leech per metre of chord (up to 1.2 m) when the sail has no
// pressure at all, and the length of the waves along the cloth, m.
uniform float luff_ripple_amplitude_m = 0.03;
uniform float luff_ripple_reach = 0.35;
// How far back from the mast the luffing sail's hollow reaches, as a fraction of the chord (a look
// number: the "bubble" behind the mast).
uniform float luff_hollow_reach = 0.3;
// The tremble at the leech where the flow has let go, m (a look number).
uniform float stall_tremble_m = 0.04;
uniform float flap_amplitude_m = 0.06;
uniform float flutter_wavelength_m = 0.9;
// The loose leech: its tremble at full slack at the free edge, m; how far in from the leech it
// reaches, m (about the short leech battens' length); where up the luff it starts and is full (v:
// from batten #3, the leech goes loose between the battens 2 and 3 and above, research/
// sail_flex_look.md); the length of its ripples along the cloth, m. Look numbers.
uniform float leech_tremble_m = 0.03;
uniform float leech_reach_m = 0.35;
uniform float leech_from_v = 0.6;
uniform float leech_full_v = 0.82;
uniform float leech_wavelength_m = 0.4;
// The opened leech (leech_open): how far the free edge falls away to leeward half way between two
// battens at full opening, m (a look number: "light soft folds only between battens", research/
// sail_from_videos.md; repair round 1: 0.05 m read as a jagged leech close up); from leech_from_v to
// full at leech_full_v up the luff, over leech_reach_m in.
uniform float leech_open_m = 0.025;
// The full battens' lines, as v from the top batten down (RigVisuals.BATTEN_V): the cloth is held
// there and, at the leech, by the short batten half way between two of the upper six.
uniform float batten_v[7];
// The flip (R2.2): while `battens_flipping`, each batten's belly side (-1 to +1), the lowest batten
// (batten_v[6]) first, the top batten (batten_v[0]) seventh, the head last (RigVisuals
// .batten_sides()); otherwise the whole cloth takes belly_side.
uniform bool battens_flipping = false;
uniform float batten_side[8];


// How round the belly's top is at the draft (graphics overhaul repair round 2): the measured
// profile's powers (1 - t^1.15 aft of the draft) bend infinitely sharply at the draft, so every
// batten seen at a slant showed a corner there ("a dog-leg at a third of the chord"). Each side's
// t^p becomes ((t^2 + r^2)^(p/2) - r^p) / ((1 + r^2)^(p/2) - r^p): the same at the ends, round at
// the top. RigVisuals.DRAFT_ROUND, the same; within 0.05 of the tunnel's figure at its nine points.
const float DRAFT_ROUND = 0.12;


// t^p with a round start (see DRAFT_ROUND), and its slope.
float round_power(float t, float p) {
	float r2 = DRAFT_ROUND * DRAFT_ROUND;
	float start = pow(DRAFT_ROUND, p);
	return (pow(t * t + r2, 0.5 * p) - start) / (pow(1.0 + r2, 0.5 * p) - start);
}


float round_power_slope(float t, float p) {
	float r2 = DRAFT_ROUND * DRAFT_ROUND;
	float start = pow(DRAFT_ROUND, p);
	return p * t * pow(t * t + r2, 0.5 * p - 1.0) / (pow(1.0 + r2, 0.5 * p) - start);
}


// The belly's profile along a batten line: 0 at the luff and at the leech, 1 at the draft
// (RigVisuals.belly_profile(), the same).
float belly_profile(float u) {
	if (u < draft_position) {
		float a = clamp(1.0 - u / draft_position, 0.0, 1.0);
		return 1.0 - round_power(a, entry_power);
	}
	float b = clamp((u - draft_position) / (1.0 - draft_position), 0.0, 1.0);
	return 1.0 - round_power(b, exit_power);
}


// The profile's slope per unit of u.
float belly_profile_slope(float u) {
	if (u < draft_position) {
		float a = clamp(1.0 - u / draft_position, 0.0, 1.0);
		return round_power_slope(a, entry_power) / draft_position;
	}
	float span = 1.0 - draft_position;
	float b = clamp((u - draft_position) / span, 0.0, 1.0);
	return -round_power_slope(b, exit_power) / span;
}


// Which side the belly is on at the height v: belly_side, or while the sail goes over, the side
// of the battens above and below (straight between them; below the lowest batten its side, above
// the top batten toward the head's).
float side_at(float v) {
	if (!battens_flipping) {
		return belly_side;
	}
	if (v <= batten_v[6]) {
		return batten_side[0];
	}
	for (int k = 0; k < 6; k++) {
		float lower = batten_v[6 - k];
		float upper = batten_v[5 - k];
		if (v <= upper) {
			return mix(batten_side[k], batten_side[k + 1], (v - lower) / max(upper - lower, 0.001));
		}
	}
	return mix(batten_side[6], batten_side[7], clamp((v - batten_v[0]) / max(1.0 - batten_v[0], 0.001), 0.0, 1.0));
}


// How much of the flow has let go at the height v: the three thirds' values, each at its third's
// middle, blended between.
float stall_at(float v) {
	if (v < 0.5) {
		return mix(stall_low, stall_mid, smoothstep(1.0 / 6.0, 0.5, v));
	}
	return mix(stall_mid, stall_high, smoothstep(0.5, 5.0 / 6.0, v));
}


// How free the leech's cloth is at the height v: 0 on a batten line, 1 half way between two
// battens (a full one and the short leech batten half way to the next); above the top batten, free
// between it and the head.
float between_battens(float v) {
	if (v > batten_v[0]) {
		return sin(PI * clamp((v - batten_v[0]) / max(1.0 - batten_v[0], 0.01), 0.0, 1.0));
	}
	for (int i = 0; i < 5; i++) {
		float upper = batten_v[i];
		float lower = batten_v[i + 1];
		if (v <= upper && v > lower) {
			float half_gap = max(0.5 * (upper - lower), 0.005);
			float from = v > lower + half_gap ? lower + half_gap : lower;
			return sin(PI * clamp((v - from) / half_gap, 0.0, 1.0));
		}
	}
	return 0.0;
}


// Bends a vertex of the flat sail into its sailing shape. With `shape_normal` the normal is
// worked out from the bent shape (the cloth); without, the mesh's own normal only turns with
// the twist (the sleeve, which is a tube).
void bend_sail(inout vec3 vertex, inout vec3 normal, vec2 uv, vec2 uv2, bool shape_normal) {
	float u = clamp(uv.x, 0.0, 1.0);
	float v = 1.0 - uv.y;
	float chord = max(uv2.x, 0.0);

	// The belly, deepest low down and flatter toward the head as real sails are cut. `slope` is how
	// fast the offset grows along the batten line, per metre (u grows by 1 / chord per m).
	float side_here = side_at(v);
	float depth_ratio = camber * (1.0 - (1.0 - head_depth_share) * smoothstep(deep_to_v, 1.0, v));
	// A luffing sail's front is pushed in: the profile turns over to windward behind the mast
	// (`turn` 1 - 2 x the hollow's share there), the rest of the belly stays.
	float in_hollow = clamp(u / luff_hollow_reach, 0.0, 1.0);
	float turn = 1.0 - 2.0 * luff_hollow * (1.0 - in_hollow * in_hollow * (3.0 - 2.0 * in_hollow));
	float turn_slope = u < luff_hollow_reach ? 2.0 * luff_hollow * 6.0 * in_hollow * (1.0 - in_hollow) / luff_hollow_reach : 0.0;
	float profile = belly_profile(u);
	float offset = side_here * depth_ratio * chord * profile * turn;
	float slope = side_here * depth_ratio * (belly_profile_slope(u) * turn + profile * turn_slope);

	// Flutter: waves run back from the luff. The first part of the flutter is a ripple in
	// the front of the sail only (none at the mast, where the sleeve holds the cloth); the
	// rest is the whole cloth flapping, growing toward the leech. `size` is the waves'
	// height at this point, `size_slope` how fast it changes per unit of u.
	float k = TAU / flutter_wavelength_m;
	float phase = k * u * chord - flutter_phase_rad + 6.0 * v;
	float luff_part = luff_ripple_amplitude_m * luff_ripple;
	float flap_part = flap_amplitude_m * min(chord, 1.2) * smoothstep(0.35, 1.0, flutter);
	float in_reach = clamp(u / luff_ripple_reach, 0.0, 1.0);
	float size = luff_part * sin(PI * in_reach) + flap_part * u * u;
	float size_slope = flap_part * 2.0 * u;
	if (u < luff_ripple_reach) {
		size_slope += luff_part * PI / luff_ripple_reach * cos(PI * in_reach);
	}
	offset += size * sin(phase);
	slope += size_slope / max(chord, 0.05) * sin(phase) + size * k * cos(phase);

	// The opened leech (wave 3): between the battens of the top panels the loose cloth falls away to
	// leeward toward the free edge, still; a smooth hollow from leech_reach_m in out to the edge.
	if (leech_open > 0.0) {
		float open_reach = leech_reach_m * 1.6;
		float open_t = clamp((1.0 - u) * chord / open_reach, 0.0, 1.0);
		float open_edge = (1.0 - open_t) * (1.0 - open_t);
		float open_edge_slope = 2.0 * (1.0 - open_t) / open_reach;
		float open_size = side_here * leech_open_m * leech_open * smoothstep(leech_from_v, leech_full_v, v) * between_battens(v);
		offset += open_size * open_edge;
		slope += open_size * open_edge_slope;
	}

	// The loose leech, and the leech where the flow has let go: a tremble running out to the free
	// edge, most there, none `reach` in (further in where the flow has let go). `edge_slope` is how
	// fast the edge's share grows per metre along the batten line.
	float stall_here = stall_at(v);
	if (leech_slack > 0.0 || stall_here > 0.0) {
		float reach = leech_reach_m * (1.0 + stall_here);
		float from_leech_m = (1.0 - u) * chord;
		float t = clamp(from_leech_m / reach, 0.0, 1.0);
		float edge = 1.0 - t * t * (3.0 - 2.0 * t);
		float edge_slope = 6.0 * t * (1.0 - t) / reach;
		float free_cloth = between_battens(v);
		float slack_size = leech_tremble_m * leech_slack * smoothstep(leech_from_v, leech_full_v, v) * free_cloth;
		float stall_size = stall_tremble_m * stall_here * (0.5 + 0.5 * free_cloth);
		float leech_size = max(slack_size, stall_size);
		float leech_k = TAU / leech_wavelength_m;
		float leech_phase = leech_phase_rad + leech_k * (u * chord) + 11.0 * v;
		offset += leech_size * edge * sin(leech_phase);
		slope += leech_size * (edge_slope * sin(leech_phase) + edge * leech_k * cos(leech_phase));
	}

	// Ahead of the mast's centre (the sleeve's round nose, all at u = 0) the belly's line runs on
	// straight at the cloth's entry angle: the nose points along the cloth that leaves it, with no
	// crease in the sleeve at the mast (the mast stays inside: the nose is 4 mm clear of it in front
	// and more on the sides).
	if (vertex.x < 0.0) {
		offset += slope * vertex.x;
	}
	// Past the leech (a batten's tip, u over 1) the batten runs on straight at the cloth's exit angle.
	if (uv.x > 1.0) {
		offset += slope * (uv.x - 1.0) * chord;
	}

	// Twist about the mast (the y axis): each batten line (a row of constant v) turns as one piece,
	// none below twist_start_v, then in a straight line up the luff to the full twist at the head.
	// `angle_per_m` is how fast it grows per metre up the luff (for the normal).
	float twist_span = max(1.0 - twist_start_v, 0.05);
	float twist_s = clamp(max(v - twist_start_v, 0.0) / twist_span, 0.0, 1.0);
	float twist_share = (1.0 - twist_top_weight) * twist_s + twist_top_weight * twist_s * twist_s * twist_s;
	float angle = side_here * twist_head_rad * twist_share;
	float luff_len = max(head_height_m - tack_height_m, 0.5);
	float angle_per_m = 0.0;
	if (v > twist_start_v) {
		float share_slope = (1.0 - twist_top_weight) + 3.0 * twist_top_weight * twist_s * twist_s;
		angle_per_m = side_here * twist_head_rad * share_slope / (twist_span * luff_len);
	}
	// The opened leech: the top panels turn off a little further as one piece with their battens.
	if (leech_open > 0.0 && v > open_twist_from_v) {
		float open_span = max(1.0 - open_twist_from_v, 0.05);
		float open_s = clamp((v - open_twist_from_v) / open_span, 0.0, 1.0);
		angle += side_here * leech_open * open_twist_rad * open_s * open_s * (3.0 - 2.0 * open_s);
		angle_per_m += side_here * leech_open * open_twist_rad * 6.0 * open_s * (1.0 - open_s) / (open_span * luff_len);
	}
	float c = cos(angle);
	float s = sin(angle);
	float z = vertex.z + offset;
	vec3 bent = vec3(vertex.x * c - z * s, vertex.y, vertex.x * s + z * c);

	if (shape_normal) {
		// The surface's two directions (along the batten, up the mast); the normal is
		// square to both.
		vec3 along_batten = vec3(c - slope * s, 0.0, s + slope * c);
		vec3 up_mast = vec3(-bent.z * angle_per_m, 1.0, bent.x * angle_per_m);
		normal = normalize(cross(along_batten, up_mast));
	} else {
		// The sleeve: its own round normal, sheared as the belly shears the cloth (the offset across
		// grows by `slope` per metre back), so its shading runs on into the cloth's at the seam,
		// then turned with the twist.
		vec3 sheared = normalize(vec3(normal.x - slope * normal.z, normal.y, normal.z));
		normal = vec3(sheared.x * c - sheared.z * s, sheared.y, sheared.x * s + sheared.z * c);
	}
	// The whole sail moves with the bent mast.
	vertex = bent + mast_bend(vertex.y);
}


// The colour of a part of the sail with the race's tint: where the picture shows the sail's own
// cloth (alpha 1), the tint takes the place of the red, as light or dark as the red was there;
// prints and clear film keep their colours. With a white tint nothing changes.
vec3 sail_colour(vec3 picture, float alpha) {
	if (sail_tint.r + sail_tint.g + sail_tint.b > 2.999) {
		return picture;
	}
	float shade = picture.r / max(main_colour.r, 0.05);
	return mix(picture, sail_tint * shade, smoothstep(0.85, 0.97, alpha));
}


// A print on one side of the sail only (the sail numbers) seen from the other side: it shows
// through the cloth faintly, mirrored, as on a real sail.
vec3 print_seen_through(vec3 colour, float alpha, bool front_facing) {
	float front_only = smoothstep(0.45, 0.5, alpha) * (1.0 - smoothstep(0.62, 0.67, alpha));
	float back_only = smoothstep(0.25, 0.3, alpha) * (1.0 - smoothstep(0.42, 0.47, alpha));
	float other_side = front_facing ? back_only : front_only;
	return mix(colour, sail_colour(main_colour, 1.0), 0.75 * other_side);
}
