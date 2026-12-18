shader_type spatial;
// The sailor's skin and wetsuit, on the detailed body (Game/assets/models/sailor/sailor.glb, built by
// tools/blender/build_sailor.py). Track B owns this file; the figure's code (track F) uses it and sets
// the per-sailor numbers below.
//
// ONE mesh serves the short and the full wetsuit: each vertex carries its zone and its limb
// coordinate in UV2 (Documentation/reports/graphics_overhaul/SKELETON.md, section 7):
//   UV2.x  along an arm 0 at the shoulder joint to 1 at the wrist joint, along a leg 0 at the hip
//          joint to 1 at the ankle joint, up the neck 0 at its base to 1 at the middle of the head;
//   UV2.y  the zone, (zone + 0.5) / 8: 0 torso, 1 neck and head, 2 arm, 3 leg, 4 hand, 5 foot,
//          6 eyeballs, 7 nails.
// The neoprene covers the torso always, an arm up to sleeve_to, a leg up to leg_to and the neck up to
// collar_to; the rest is skin. The short suit (Sotavento): sleeve_to 0.457, leg_to 0.406; the full
// suit (Silvaplana, open water): 0.974, 0.977 (sailor_bones.json, "outfits").
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

const float ZONE_SLOTS = 8.0;
const int ZONE_TORSO = 0;
const int ZONE_HEAD = 1;
const int ZONE_ARM = 2;
const int ZONE_LEG = 3;
const int ZONE_EYE = 6;
const int ZONE_NAIL = 7;
// The limbs' lengths of the 1.75 m body (FigureSkeleton: shoulder to wrist 0.332 H, hip to ankle
// 0.491 H; the neck's base to the middle of the head in the model), to turn the bands' widths in
// metres into shares of the limb.
const float ARM_LENGTH_M = 0.581;
const float LEG_LENGTH_M = 0.859;
const float NECK_LENGTH_M = 0.133;

// Per sailor: instance uniforms, so one material serves the whole fleet (set with
// MeshInstance3D.set_instance_shader_parameter on Body).
// How far along the arm and the leg the neoprene reaches (0 at the shoulder or hip joint, 1 at the
// wrist or ankle joint). The defaults are the full suit.
instance uniform float sleeve_to : instance_index(0) = 0.974;
instance uniform float leg_to : instance_index(1) = 0.977;
// The suit's accent colour: the contrast bands at the sleeves' and the legs' ends (a number for each racer's
// variety later).
instance uniform vec4 accent_colour : source_color, instance_index(2) = vec4(0.78, 0.13, 0.10, 1.0);
// The skin's colour: a sailor's tan (an estimate; varied per racer later).
instance uniform vec4 skin_colour : source_color, instance_index(3) = vec4(0.72, 0.50, 0.37, 1.0);

// Neoprene: near black (research/wetsuit_look.md: sides and arms black).
uniform vec4 neoprene_colour : source_color = vec4(0.024, 0.025, 0.028, 1.0);
// The collar's band: smooth neoprene a little lighter than the suit (research/wetsuit_look.md: "a
// lighter smooth band" at the neck).
uniform vec4 collar_colour : source_color = vec4(0.09, 0.095, 0.10, 1.0);
// The collar reaches this share up the neck, about 3 cm at the front (research/wetsuit_look.md: a
// band about 3 to 4 cm high, an estimate); its plane slopes up to the back as a collar does.
uniform float collar_to : hint_range(0.0, 1.0) = 0.2;
// The contrast bands at the sleeves', the legs' and the collar's ends (about 2 cm at the cuffs, 1.5 cm
// at the collar: research/wetsuit_look.md, estimates).
uniform float cuff_band_m : hint_range(0.0, 0.1) = 0.02;
uniform float collar_band_m : hint_range(0.0, 0.1) = 0.02;
// A thin seam where a sleeve meets the body's panels: a line a little lighter than the neoprene
// (flatlock stitching; research/wetsuit_look.md).
uniform float seam_width_m : hint_range(0.0, 0.01) = 0.003;
uniform float seam_lightness : hint_range(0.0, 0.2) = 0.05;
// How wet the sailor is (0 dry, 1 dripping): the neoprene and the skin get smoother and shinier, and
// a thin film of water (a clear coat, at most water_film of full strength: wet neoprene has a soft
// sheen, not a latex gloss) lies on the neoprene.
uniform float wetness : hint_range(0.0, 1.0) = 0.85;
uniform float neoprene_dry_roughness : hint_range(0.0, 1.0) = 0.62;
uniform float neoprene_wet_roughness : hint_range(0.0, 1.0) = 0.45;
uniform float skin_dry_roughness : hint_range(0.0, 1.0) = 0.6;
uniform float skin_wet_roughness : hint_range(0.0, 1.0) = 0.45;
uniform float water_film : hint_range(0.0, 1.0) = 0.35;
uniform float water_film_roughness : hint_range(0.0, 1.0) = 0.22;
uniform vec4 eye_colour : source_color = vec4(0.10, 0.07, 0.05, 1.0);
uniform vec4 nail_colour : source_color = vec4(0.86, 0.68, 0.60, 1.0);

varying flat float zone_code;
varying float limb_coordinate;


void vertex() {
	// The zone is the same for a whole triangle (flat): a triangle across two zones takes one of
	// them. Where zones meet (shoulder, wrist, hip, ankle, collar) both sides look the same.
	zone_code = UV2.y;
	limb_coordinate = UV2.x;
}


// 1 inside the last `width` of the covered part (a band at the end of a sleeve), 0 elsewhere.
float end_band(float coordinate, float end, float width) {
	return step(end - width, coordinate) * step(coordinate, end);
}


void fragment() {
	int zone = int(floor(zone_code * ZONE_SLOTS));
	float covered_to = 1.0;
	float band_width = 0.0;
	float seam_at = -1.0;
	if (zone == ZONE_ARM) {
		covered_to = sleeve_to;
		band_width = cuff_band_m / ARM_LENGTH_M;
		// The shoulder seam, where the sleeve is sewn to the body's panels.
		seam_at = 0.1;
	} else if (zone == ZONE_LEG) {
		covered_to = leg_to;
		band_width = cuff_band_m / LEG_LENGTH_M;
	} else if (zone == ZONE_HEAD || zone == ZONE_TORSO) {
		// The torso takes the collar's band too: a triangle of the torso can reach up into the band
		// where it meets the neck (its top vertices carry the neck's coordinate).
		covered_to = collar_to;
		band_width = collar_band_m / NECK_LENGTH_M;
	} else {
		covered_to = -1.0;
	}
	bool neoprene = zone == ZONE_TORSO || limb_coordinate < covered_to;
	vec3 colour;
	if (zone == ZONE_EYE) {
		colour = eye_colour.rgb;
		ROUGHNESS = 0.08;
		SPECULAR = 0.6;
	} else if (zone == ZONE_NAIL) {
		colour = nail_colour.rgb;
		ROUGHNESS = 0.3;
		SPECULAR = 0.5;
	} else if (neoprene) {
		colour = neoprene_colour.rgb;
		float length_m = zone == ZONE_ARM ? ARM_LENGTH_M : (zone == ZONE_LEG ? LEG_LENGTH_M : NECK_LENGTH_M);
		if (seam_at > 0.0 && abs(limb_coordinate - seam_at) < 0.5 * seam_width_m / length_m) {
			colour += vec3(seam_lightness);
		}
		if (band_width > 0.0) {
			vec3 band_colour = (zone == ZONE_ARM || zone == ZONE_LEG) ? accent_colour.rgb : collar_colour.rgb;
			colour = mix(colour, band_colour, end_band(limb_coordinate, covered_to, band_width));
		}
		ROUGHNESS = mix(neoprene_dry_roughness, neoprene_wet_roughness, wetness);
		SPECULAR = 0.5;
		CLEARCOAT = water_film * wetness;
		CLEARCOAT_ROUGHNESS = water_film_roughness;
	} else {
		colour = skin_colour.rgb;
		ROUGHNESS = mix(skin_dry_roughness, skin_wet_roughness, wetness);
		SPECULAR = 0.35;
	}
	ALBEDO = colour;
}
