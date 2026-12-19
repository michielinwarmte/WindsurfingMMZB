shader_type spatial;
// The race lycra over the impact vest (Kit_Lycra of Game/assets/models/sailor/sailor.glb, built by
// tools/blender/sailor_kit.py), with the racer's number on the chest and on the back. Track B owns
// this file; the figure's code (track F) sets the per-sailor numbers below and does not edit it.
// The material Game/assets/models/sailor/kit_lycra.tres uses it, and the glb's import gives Kit_Lycra
// that material by itself.
//
// The mesh carries in UV: x = 0.5 + the point's distance to the sailor's right (metres, rest pose),
// y = half its height above the soles (metres, rest pose); in UV2.x: 0 on the front, 1 on the back.
// The digits (wave 3, B3.0) come from race_digits.png (tools/blender/sailor_digits.py: a bold, plain
// lettering of our own drawn with Pillow, ten cells 0.625 as wide as high): two digits side by side,
// or one for numbers below 10. Without the atlas the old seven-bar digits are drawn. The number is
// black on a light lycra and white on a dark one, unless the game sets number_colour (alpha 1).
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Per sailor: instance uniforms (MeshInstance3D.set_instance_shader_parameter on Kit_Lycra).
instance uniform vec4 lycra_colour : source_color, instance_index(0) = vec4(0.95, 0.75, 0.05, 1.0);
// The number's colour; with alpha below 0.5 (the default) it is chosen from the lycra's: black or white.
instance uniform vec4 number_colour : source_color, instance_index(1) = vec4(0.04, 0.04, 0.05, 0.0);
// 0 to 99; below 0 no number.
instance uniform int race_number : instance_index(2) = 7;
// The build's girth (metres; the same number as on Body): the lycra moves out with the trunk.
instance uniform float girth_m : instance_index(3) = 0.0;

// The digits' atlas (race_digits.png, set in kit_lycra.tres) and its cell's width over its height.
uniform sampler2D digit_atlas : hint_default_black, filter_linear_mipmap, repeat_disable;
const float DIGIT_CELL_ASPECT = 0.625;
// The gap between two digits of the atlas, as a share of their height (the cells have margins).
uniform float atlas_digit_gap = 0.02;
// A lycra lighter than this (its luminance) gets a black number, a darker one a white number.
uniform float light_lycra_luminance = 0.3;

// Where the number sits (metres, rest pose): its middle's height above the soles and the digits'
// height, on the chest and on the back (a race bib's big back number and smaller front one; the sizes
// an estimate: research/impact_vest_lycra.md found no rule for clothing numbers).
uniform float front_number_height_m = 1.30;
uniform float front_digit_m = 0.10;
uniform float back_number_height_m = 1.27;
uniform float back_digit_m = 0.16;
// The seven-bar digits' shape (used only without the atlas), as shares of its height: its width, the
// bars' thickness, the gap between digits.
uniform float digit_width = 0.6;
uniform float bar_thickness = 0.15;
uniform float digit_gap = 0.18;
// Wet stretch fabric: a soft sheen (estimate).
uniform float wet_roughness : hint_range(0.0, 1.0) = 0.55;

varying vec2 body_uv;
varying flat float back_side;

// The seven bars of each digit as bits, a (top) b (top right) c (bottom right) d (bottom) e (bottom
// left) f (top left) g (middle), a = 64 down to g = 1.
const int SEGMENTS[10] = int[](126, 48, 109, 121, 51, 91, 95, 112, 127, 123);


void vertex() {
	body_uv = UV;
	back_side = UV2.x;
	VERTEX += NORMAL * girth_m;
}


// 1 inside digit `digit` of the atlas at point p (in the digit's own box: x 0..DIGIT_CELL_ASPECT, y 0
// at the bottom to 1 at the top), else 0. `p_dx`, `p_dy`: p's change to the next pixel, taken where p
// is smooth (outside any branch), so the mip level is right at the number's and the digits' edges.
float atlas_mask(int digit, vec2 p, vec2 p_dx, vec2 p_dy) {
	vec2 to_uv = vec2(1.0 / (10.0 * DIGIT_CELL_ASPECT), -1.0);
	vec2 cell = clamp(p, vec2(0.0), vec2(DIGIT_CELL_ASPECT, 1.0));
	vec2 uv = vec2(float(clamp(digit, 0, 9)) / 10.0, 1.0) + cell * to_uv;
	float value = textureGrad(digit_atlas, uv, p_dx * to_uv, p_dy * to_uv).r;
	return smoothstep(0.38, 0.62, value);
}


// How far a point is outside a rounded bar (negative inside): a box round `centre` of half size `half`.
float bar_distance(vec2 p, vec2 centre, vec2 half_size) {
	vec2 d = abs(p - centre) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}


// 1 inside digit `digit` at point p (in the digit's own box: x 0..digit_width, y 0..1), else 0.
float digit_mask(int digit, vec2 p, float edge) {
	float w = bar_thickness;
	float half_w = 0.5 * w;
	float right = digit_width - half_w;
	vec2 across = vec2(0.5 * digit_width - w, half_w);
	vec2 upright = vec2(half_w, 0.25 - 0.5 * half_w);
	float d = 1e3;
	int bits = SEGMENTS[clamp(digit, 0, 9)];
	if ((bits & 64) != 0) { d = min(d, bar_distance(p, vec2(0.5 * digit_width, 1.0 - half_w), across)); }
	if ((bits & 32) != 0) { d = min(d, bar_distance(p, vec2(right, 0.75 - 0.25 * half_w), upright)); }
	if ((bits & 16) != 0) { d = min(d, bar_distance(p, vec2(right, 0.25 + 0.25 * half_w), upright)); }
	if ((bits & 8) != 0) { d = min(d, bar_distance(p, vec2(0.5 * digit_width, half_w), across)); }
	if ((bits & 4) != 0) { d = min(d, bar_distance(p, vec2(half_w, 0.25 + 0.25 * half_w), upright)); }
	if ((bits & 2) != 0) { d = min(d, bar_distance(p, vec2(half_w, 0.75 - 0.25 * half_w), upright)); }
	if ((bits & 1) != 0) { d = min(d, bar_distance(p, vec2(0.5 * digit_width, 0.5), across)); }
	return 1.0 - smoothstep(-edge, edge, d);
}


// 1 where the number is drawn at the body point (across_m to the reader's right, height_m above the
// soles), for a number of digit height `digit_m` centred at `centre_m`.
float number_mask(float across_m, float height_m, float centre_m, float digit_m) {
	int count = race_number < 10 ? 1 : 2;
	bool atlas = textureSize(digit_atlas, 0).x > 16;
	float width = atlas ? DIGIT_CELL_ASPECT : digit_width;
	float gap = atlas ? atlas_digit_gap : digit_gap;
	float total = float(count) * width + float(count - 1) * gap;
	vec2 p = vec2(across_m / digit_m + 0.5 * total, (height_m - centre_m) / digit_m + 0.5);
	vec2 p_dx = dFdx(p);
	vec2 p_dy = dFdy(p);
	float inside = step(0.0, p.y) * step(p.y, 1.0) * step(0.0, p.x) * step(p.x, total) * step(0.0, float(race_number));
	float edge = max(fwidth(p.y), 0.002);
	if (atlas) {
		if (count == 1) {
			return inside * atlas_mask(race_number, p, p_dx, p_dy);
		}
		float tens = atlas_mask(race_number / 10, p, p_dx, p_dy) * step(p.x, width + 0.5 * gap);
		float ones = atlas_mask(race_number % 10, p - vec2(width + gap, 0.0), p_dx, p_dy) * step(width + 0.5 * gap, p.x);
		return inside * max(tens, ones);
	}
	if (count == 1) {
		return inside * digit_mask(race_number, p, edge);
	}
	float tens = digit_mask(race_number / 10, p, edge);
	float ones = digit_mask(race_number % 10, p - vec2(width + gap, 0.0), edge);
	return inside * max(tens, ones);
}


void fragment() {
	float across_m = body_uv.x - 0.5;
	float height_m = 2.0 * body_uv.y;
	// Seen from behind, the sailor's right is the reader's right; from the front, his left.
	float back = number_mask(across_m, height_m, back_number_height_m, back_digit_m);
	float front = number_mask(-across_m, height_m, front_number_height_m, front_digit_m);
	float mask = back_side > 0.5 ? back : front;
	vec3 ink = number_colour.rgb;
	if (number_colour.a < 0.5) {
		float luminance = dot(lycra_colour.rgb, vec3(0.2126, 0.7152, 0.0722));
		ink = luminance > light_lycra_luminance ? vec3(0.03, 0.03, 0.035) : vec3(0.92, 0.92, 0.9);
	}
	ALBEDO = mix(lycra_colour.rgb, ink, mask);
	ROUGHNESS = wet_roughness;
	SPECULAR = 0.4;
}
