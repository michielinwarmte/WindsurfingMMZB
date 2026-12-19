shader_type spatial;
// The sailor's kit parts other than the body and the lycra (Game/assets/models/sailor/sailor.glb, built
// by tools/blender/sailor_kit.py): the helmet, the glasses, the shoes, the vest, the harness, the
// spreader bar and its hook. Track B owns this file; the figure's code (track F) sets the per-sailor
// numbers below on each part (MeshInstance3D.set_instance_shader_parameter) and does not edit it.
//
// One shader for every surface of these parts: each material (Game/assets/models/sailor/kit_*.tres,
// put in place of the glb's own by its import settings) says which per-sailor colour it takes, if any
// (`colour_from`), and its own look. Wave 3 (B3.1): colours per sailor as shader numbers.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Per sailor (instance uniforms, one material for the whole fleet). Set each on the part that wears
// it: helmet_colour on Kit_Helmet, lens_colour on Kit_Glasses, shoe_colour on Kit_Shoe_L and _R,
// vest_colour on Kit_Vest, harness_colour on Kit_Harness, girth_m on Kit_Vest, Kit_Harness and
// Kit_Hook (the same number as on Body and Kit_Lycra). Sensible ranges in SKELETON.md, section 10.
instance uniform vec4 helmet_colour : source_color, instance_index(0) = vec4(0.92, 0.92, 0.90, 1.0);
instance uniform vec4 lens_colour : source_color, instance_index(1) = vec4(0.02, 0.03, 0.05, 1.0);
instance uniform vec4 shoe_colour : source_color, instance_index(2) = vec4(0.022, 0.023, 0.026, 1.0);
instance uniform vec4 vest_colour : source_color, instance_index(3) = vec4(0.10, 0.11, 0.12, 1.0);
instance uniform vec4 harness_colour : source_color, instance_index(4) = vec4(0.035, 0.037, 0.045, 1.0);
// The build's girth (metres, -0.006 to +0.012): the trunk's parts move out along their normals with
// the body (Body's girth_m), so the vest and the harness stay on it. 0 on every other part.
instance uniform float girth_m : instance_index(5) = 0.0;
// Whether the sailor wears sunglasses (repair round 1): 0 (the default) hides Kit_Glasses, 1 shows it.
// Most slalom racers race without (the review, after the videos): about one in four.
instance uniform float glasses_worn : instance_index(6) = 0.0;
// The helmet's band along its lower edge (repair round 3: real racers' helmets are mostly white or
// bright and glossy, often with a band of another colour). With alpha below 0.5 (the default) it is
// chosen from the helmet's colour: near black on a light helmet, a darker shade on a coloured one.
instance uniform vec4 helmet_band_colour : source_color, instance_index(7) = vec4(0.05, 0.05, 0.06, 0.0);

// Which per-sailor colour this surface takes: 0 none (base_colour), 1 the helmet's, 2 the lens's,
// 3 the shoes', 4 the vest's, 5 the harness's, 6 the helmet's band.
uniform int colour_from : hint_range(0, 6) = 0;
uniform vec4 base_colour : source_color = vec4(0.5, 0.5, 0.5, 1.0);
// A shade of the sailor's colour (the helmet's second tone: 0.45 of its colour, toward black).
uniform float colour_scale : hint_range(0.0, 2.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.5;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float specular : hint_range(0.0, 1.0) = 0.5;
// A wet film on the part (a clear coat, as on the wetsuit), and how much of the girth it takes (1 on
// the vest and the harness, which lie on the trunk).
uniform float clearcoat : hint_range(0.0, 1.0) = 0.0;
uniform float girth_share : hint_range(0.0, 1.0) = 0.0;
// The spreader bar and the hook are rigid on the pelvis: they move as a whole with the belly, along
// this direction of their mesh (its own space is the model's: (0, 0, -1) is forward), instead of
// swelling along their normals (repair round 2: the big build's belly would swallow them).
uniform vec3 girth_direction = vec3(0.0);
// A mirror lens: the colour shows in the reflection, the lens itself stays dark (sports glasses),
// darker at the top (a gradient lens; UV.y runs from the lens's top 0 to its bottom 1).
uniform bool mirror_lens = false;
// The glasses' surfaces: drawn only when glasses_worn is 1 (otherwise every vertex goes to one point,
// so nothing is drawn and nothing costs a pixel).
uniform bool hide_unless_worn = false;

varying float lens_down;


void vertex() {
	vec3 push = length(girth_direction) > 0.5 ? girth_direction : NORMAL;
	VERTEX += push * girth_m * girth_share;
	lens_down = UV.y;
	if (hide_unless_worn && glasses_worn < 0.5) {
		VERTEX = vec3(0.0);
	}
}


vec3 own_colour() {
	if (colour_from == 1) {
		return helmet_colour.rgb;
	} else if (colour_from == 2) {
		return lens_colour.rgb;
	} else if (colour_from == 3) {
		return shoe_colour.rgb;
	} else if (colour_from == 4) {
		return vest_colour.rgb;
	} else if (colour_from == 5) {
		return harness_colour.rgb;
	} else if (colour_from == 6) {
		if (helmet_band_colour.a >= 0.5) {
			return helmet_band_colour.rgb;
		}
		float light = dot(helmet_colour.rgb, vec3(0.2126, 0.7152, 0.0722));
		return light > 0.45 ? vec3(0.04, 0.04, 0.05) : helmet_colour.rgb * 0.4;
	}
	return base_colour.rgb;
}


void fragment() {
	vec3 colour = own_colour() * colour_scale;
	ROUGHNESS = roughness;
	if (mirror_lens) {
		// A dark lens with a tinted mirror coat: the tint grows toward glancing angles.
		float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float glance = pow(1.0 - facing, 2.0);
		float shade = mix(0.55, 1.0, clamp(lens_down, 0.0, 1.0));
		ALBEDO = mix(vec3(0.015), colour, (0.3 + 0.5 * glance) * shade);
		METALLIC = 0.8;
		SPECULAR = 0.9;
	} else {
		ALBEDO = colour;
		METALLIC = metallic;
		SPECULAR = specular;
		CLEARCOAT = clearcoat;
		CLEARCOAT_ROUGHNESS = 0.25;
	}
}
