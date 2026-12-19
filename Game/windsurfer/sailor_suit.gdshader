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
// and (wave 3) its detail coordinates in CUSTOM0 and CUSTOM1 (SKELETON.md, section 7b):
//   CUSTOM0  the vertex's place in the rest pose (x right, y up, z back; metres), the length of its
//            limb (metres; the torso carries the neck's)
//   CUSTOM1  the middle joint's share of the limb (elbow, knee), the way round the limb or trunk as
//            (outward, forward), the distance from its axis (metres)
// so every band and mark below is in metres of this mesh, whatever build it was made for.
// The neoprene covers the torso always, an arm up to sleeve_to, a leg up to leg_to and the neck up to
// collar_to; the rest is skin. The short suit (Sotavento): sleeve_to 0.457, leg_to 0.406; the full
// suit (Silvaplana, open water): 0.974, 0.977 (sailor_bones.json, "outfits").
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

const float ZONE_SLOTS = 8.0;
const int ZONE_TORSO = 0;
const int ZONE_HEAD = 1;
const int ZONE_ARM = 2;
const int ZONE_LEG = 3;
const int ZONE_HAND = 4;
const int ZONE_FOOT = 5;
const int ZONE_EYE = 6;
const int ZONE_NAIL = 7;

// Per sailor: instance uniforms, so one material serves the whole fleet (set with
// MeshInstance3D.set_instance_shader_parameter on Body).
// How far along the arm and the leg the neoprene reaches (0 at the shoulder or hip joint, 1 at the
// wrist or ankle joint). The defaults are the full suit.
instance uniform float sleeve_to : instance_index(0) = 0.974;
instance uniform float leg_to : instance_index(1) = 0.977;
// The suit's accent colour: the bands at the sleeves' and the legs' ends, the stripe down the outer
// thigh and the mark (variety: any strong colour).
instance uniform vec4 accent_colour : source_color, instance_index(2) = vec4(0.78, 0.13, 0.10, 1.0);
// The skin's colour (variety: sailor_bones.json "variety", "skin_tones").
instance uniform vec4 skin_colour : source_color, instance_index(3) = vec4(0.72, 0.50, 0.37, 1.0);
// The build's girth (wave 3, B3.1): the flesh pushed out along its normal by this many metres on the
// trunk, the upper arms and the thighs, less down the forearms and shins, none on the hands, feet and
// head. The joints do not move. Set the same number on Kit_Vest, Kit_Lycra and Kit_Harness. -0.006
// (lean) to +0.012 (heavy); sailor_bones.json "builds".
instance uniform float girth_m : instance_index(4) = 0.0;
// The neoprene's own thickness (round 3, track A: the suit was drawn as the skin with none, while a real
// 3-5 mm suit adds 3-5 mm all round a limb): the arms' neoprene is pushed out this many metres (the legs
// half of it), fading in over the first part of the arm so the sleeve does not run through the vest's
// armhole, and out again over the last stretch before the sleeve's end (a cuff's edge is a small step).
uniform float suit_thickness_m : hint_range(0.0, 0.01) = 0.004;
uniform float wrist_extra_m : hint_range(0.0, 0.01) = 0.003;
// The arm's muscle (round 3, track A: the investigation's upper arm 31 cm and forearm 26 against a strong
// athlete's 33 to 38 and 27 to 30): the biceps and triceps and the forearm's belly are pushed out this much
// (the forearm's 1.3 times), a bell over each, none at the joints; it fades out by +12 mm of girth, as the
// bigger builds have their own muscle.
uniform float arm_bulk_m : hint_range(0.0, 0.01) = 0.002;
// The forearm's belly (stance V1 repair: the review measured the forearm about 28.4 cm round against ANSUR II's
// 31.0 flexed for men of 1.70 to 1.80 m and 80 to 90 kg; +8 % round is +3.6 mm out): pushed out this much in the
// forearm's bell (was 1.3 times arm_bulk_m, 2.6 mm), fading out by +12 mm of girth as arm_bulk_m does. The hand,
// the wrist's joint and the bones do not move.
uniform float forearm_bulk_m : hint_range(0.0, 0.012) = 0.0062;
// The shoulder panel runs down the outside of the upper arm (stance V1 repair, after video 07 at 3.0 s: the grey
// panel over the shoulder reaches about half way down the upper arm on its outer side and meets the armpit on its
// inner side), so the light shoulder stands out from the black sleeve and the arm's line reads: the panel's seam
// lies at this share of the arm (shoulder 0, wrist 1) on the arm's outer line, at the shoulder seam (0.1) on its
// inner line, and between them round the arm (an estimate from the frame).
uniform float shoulder_panel_outer_to : hint_range(0.1, 0.5) = 0.22;
// The chest and back panels' colour (mesh neoprene: research/wetsuit_look.md "chest and back in mesh
// grey"; variety: greys and dark colours).
instance uniform vec4 panel_colour : source_color, instance_index(5) = vec4(0.46, 0.47, 0.49, 1.0);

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
// The seams (flatlock stitching; research/wetsuit_look.md: "thin seam lines along shoulder, side and
// inner arm"): lines a little lighter than the neoprene.
uniform float seam_width_m : hint_range(0.0, 0.01) = 0.003;
uniform float seam_lightness : hint_range(0.0, 0.2) = 0.05;
// The chest-and-shoulder panel (repair round 1, after video 07 at 3.0 s: a grey panel over the chest
// and the shoulders, bounded by seams): everything of the trunk above a line that runs from
// panel_bottom_m at the middle up to panel_armpit_m at the armpits (front and back alike), and the
// shoulder caps of the sleeves down to their seam. panel_top_m and panel_half_width_m are kept (wave 3's
// numbers) but no longer bound it.
uniform float panel_bottom_m = 1.22;
uniform float panel_armpit_m = 1.33;
uniform float panel_armpit_x_m = 0.17;
uniform float panel_top_m = 1.40;
uniform float panel_half_width_m = 0.13;
// The stripe of the accent colour down the outer thigh: its width and how far down the leg it runs
// (research/wetsuit_look.md "one accent stripe per side"; the sizes estimates).
uniform float stripe_width_m = 0.025;
uniform float stripe_length_m = 0.24;
// The knee pads (research/wetsuit_look.md: "a darker oval patch on each knee"; Mystic's hex-tech
// pads): an oval this tall and this wide round the front of the knee, a little rougher, with a fine
// raised hexagon pattern.
uniform float knee_pad_height_m = 0.13;
uniform float knee_pad_width_m = 0.10;
uniform vec4 knee_pad_colour : source_color = vec4(0.012, 0.012, 0.014, 1.0);
uniform float knee_pad_cell_m = 0.008;
// The back zip (research/wetsuit_look.md: "a back-zip line on the back"): from the collar down the
// spine to this height, this wide; its teeth a little lighter.
uniform float zip_bottom_m = 0.98;
uniform float zip_width_m = 0.012;
// The made-up mark (no maker's name or logo; research/wetsuit_look.md "abstract mark about 5 cm on
// upper arm and lower leg"): two stacked waves (mark_mask), this wide, on the outer upper arm and on
// the outer leg just above the suit's end.
uniform float mark_size_m = 0.05;
uniform float mark_on_arm = 0.2;
// How wet the sailor is (0 dry, 1 dripping): the neoprene and the skin get smoother and shinier, and
// a thin film of water (a clear coat, at most water_film of full strength: wet neoprene has a soft
// sheen, not a latex gloss) lies on the neoprene.
// Repair round 1 (the review: "the gloss reads as latex"; real: videos 05 and 07, satin to matt
// neoprene): rougher, a lower specular and a weak, broad water film; wet neoprene is a little darker.
uniform float wetness : hint_range(0.0, 1.0) = 0.85;
uniform float neoprene_dry_roughness : hint_range(0.0, 1.0) = 0.72;
uniform float neoprene_wet_roughness : hint_range(0.0, 1.0) = 0.66;
uniform float neoprene_specular : hint_range(0.0, 1.0) = 0.25;
uniform float wet_darkening : hint_range(0.0, 1.0) = 0.15;
uniform float skin_dry_roughness : hint_range(0.0, 1.0) = 0.6;
uniform float skin_wet_roughness : hint_range(0.0, 1.0) = 0.45;
uniform float water_film : hint_range(0.0, 1.0) = 0.07;
uniform float water_film_roughness : hint_range(0.0, 1.0) = 0.5;
// The iris's colour (one face for all sailors for now).
uniform vec4 eye_colour : source_color = vec4(0.30, 0.22, 0.14, 1.0);
// The eye (repair round 1: the eyeballs were dark slits): the white, the iris and the pupil by the angle
// from the gaze (an eyeball of about 12 mm radius: iris about 5.8 mm round, pupil about 2 mm), a dark
// ring round the iris (real eyes).
uniform vec4 sclera_colour : source_color = vec4(0.86, 0.84, 0.80, 1.0);
uniform float iris_angle_deg = 27.0;
uniform float pupil_angle_deg = 10.0;
uniform vec4 nail_colour : source_color = vec4(0.86, 0.68, 0.60, 1.0);
// The full suit (leg_to above this) comes with the shoes: the feet are drawn this much smaller inside.
uniform float full_suit_leg_to = 0.9;
// The brows (repair round 3; CUSTOM1.x on the head's skin): dark brown, soft-edged.
uniform vec4 brow_colour : source_color = vec4(0.16, 0.11, 0.07, 1.0);
uniform float feet_in_shoes_m = 0.003;

varying flat float zone_code;
varying float limb_coordinate;
varying vec4 rest_place;
varying vec4 limb_detail;


// How much of the build's girth a point takes: all of it on the trunk, the upper arm and the thigh,
// less down the forearm and the shin, none on the hand, the foot and the head.
float girth_share(int zone, float along) {
	if (zone == ZONE_TORSO) {
		return 1.0;
	}
	if (zone == ZONE_ARM) {
		// Round 3, track A (the arms were "way too thin"): the forearm keeps most of the build's girth
		// (0.6 at mid-forearm, was 0.4) and the wrist some (0.1, was 0).
		return 1.0 - 0.5 * smoothstep(0.4, 0.75, along) - 0.4 * smoothstep(0.75, 1.0, along);
	}
	if (zone == ZONE_LEG) {
		return 1.0 - 0.6 * smoothstep(0.35, 0.65, along) - 0.4 * smoothstep(0.75, 1.0, along);
	}
	if (zone == ZONE_HEAD) {
		return 1.0 - smoothstep(0.0, 0.35, along);
	}
	return 0.0;
}


void vertex() {
	// The zone is the same for a whole triangle (flat): a triangle across two zones takes one of
	// them. Where zones meet (shoulder, wrist, hip, ankle, collar) both sides look the same.
	zone_code = UV2.y;
	limb_coordinate = UV2.x;
	rest_place = CUSTOM0;
	limb_detail = CUSTOM1;
	int zone = int(floor(UV2.y * ZONE_SLOTS));
	VERTEX += NORMAL * girth_m * girth_share(zone, UV2.x);
	if (zone == ZONE_ARM) {
		// The wrist is the arm's thinnest part and read as a stick (real 16 to 17.5 cm round, the
		// model 14.4): its bone and the sleeve's cuff add this much, skin or neoprene.
		VERTEX += NORMAL * wrist_extra_m * smoothstep(0.7, 0.97, UV2.x);
	}
	if (zone == ZONE_ARM) {
		float own_muscle = 1.0 - clamp(girth_m / 0.012, 0.0, 1.0);
		float upper_arm_bell = smoothstep(0.1, 0.3, UV2.x) - smoothstep(0.42, 0.52, UV2.x);
		float forearm_bell = smoothstep(0.52, 0.62, UV2.x) - smoothstep(0.75, 0.95, UV2.x);
		VERTEX += NORMAL * own_muscle * (arm_bulk_m * upper_arm_bell + forearm_bulk_m * forearm_bell);
	}
	if (zone == ZONE_ARM && UV2.x < sleeve_to) {
		VERTEX += NORMAL * suit_thickness_m * smoothstep(0.03, 0.2, UV2.x);
	} else if (zone == ZONE_LEG && UV2.x < leg_to) {
		VERTEX += NORMAL * 0.5 * suit_thickness_m;
	}
	// In the full suit the feet are in the neoprene shoes (plan decision D1): drawn feet_in_shoes_m
	// smaller, so no toenail shows through the thin boot (repair round 2). The short suit's bare feet
	// keep their size.
	if ((zone == ZONE_FOOT || zone == ZONE_NAIL) && leg_to > full_suit_leg_to) {
		VERTEX -= NORMAL * feet_in_shoes_m;
	}
}


// 1 inside the last `width` of the covered part (a band at the end of a sleeve), 0 elsewhere.
float end_band(float coordinate, float end, float width) {
	return step(end - width, coordinate) * step(coordinate, end);
}


// 1 on a line of width `width` where `distance` (the same units) is 0, softened over one pixel.
float line_mask(float distance, float width) {
	float soft = max(fwidth(distance), 1e-5);
	return 1.0 - smoothstep(0.5 * width - soft, 0.5 * width + soft, abs(distance));
}


// The made-up mark at a point of its own square (metres, its middle at 0, x along the limb): two
// stacked waves, the lower one longer (our own; no maker's mark looks like it that we know of).
float mark_mask(vec2 p, float size) {
	float d = 1e3;
	for (int index = 0; index < 2; index++) {
		float offset = (float(index) - 0.5) * 0.36 * size;
		float half_length = (index == 0 ? 0.5 : 0.36) * size;
		float wave = offset + 0.09 * size * sin(p.y / size * 9.0);
		float stroke = abs(p.x - wave) - 0.075 * size;
		d = min(d, max(stroke, abs(p.y) - half_length));
	}
	float soft = max(fwidth(d), 1e-5);
	return 1.0 - smoothstep(-soft, soft, d);
}


// A fine raised hexagon pattern (the knee pad's grip): 1 on the cells' rims, 0 in their middles.
float hex_rims(vec2 p, float cell) {
	vec2 q = p / cell;
	vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(q, r) - 0.5 * r;
	vec2 b = mod(q - 0.5 * r, r) - 0.5 * r;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 h = abs(g);
	float edge = max(dot(h, normalize(vec2(1.0, 1.7320508))), h.x);
	return smoothstep(0.38, 0.48, edge);
}


void fragment() {
	int zone = int(floor(zone_code * ZONE_SLOTS));
	// The limb's length in metres, from the mesh (the torso carries the neck's, for the collar).
	float length_m = max(rest_place.w, 0.05);
	float along_m = limb_coordinate * length_m;
	float outward = limb_detail.y;
	float forward = limb_detail.z;
	float radius_m = max(limb_detail.w, 0.01);
	float covered_to = 1.0;
	float band_width = 0.0;
	float seam_at = -1.0;
	if (zone == ZONE_ARM) {
		covered_to = sleeve_to;
		band_width = cuff_band_m / length_m;
		// The shoulder seam, where the sleeve is sewn to the body's panels: down the outside of the upper arm
		// (shoulder_panel_outer_to), at 0.1 on the inside.
		seam_at = 0.1 + (shoulder_panel_outer_to - 0.1) * clamp(0.5 + 0.5 * outward, 0.0, 1.0);
	} else if (zone == ZONE_LEG) {
		covered_to = leg_to;
		band_width = cuff_band_m / length_m;
	} else if (zone == ZONE_HEAD || zone == ZONE_TORSO) {
		// The torso takes the collar's band too: a triangle of the torso can reach up into the band
		// where it meets the neck (its top vertices carry the neck's coordinate).
		covered_to = collar_to;
		band_width = collar_band_m / length_m;
	} else {
		covered_to = -1.0;
	}
	bool neoprene = zone == ZONE_TORSO || limb_coordinate < covered_to;
	vec3 colour;
	if (zone == ZONE_EYE) {
		// CUSTOM1 on the eyeballs: the direction from the eyeball's middle, (forward, outward, up).
		float from_gaze_deg = degrees(acos(clamp(limb_detail.x, -1.0, 1.0)));
		float soft = max(fwidth(from_gaze_deg), 0.5);
		float iris = 1.0 - smoothstep(iris_angle_deg - soft, iris_angle_deg + soft, from_gaze_deg);
		float pupil = 1.0 - smoothstep(pupil_angle_deg - soft, pupil_angle_deg + soft, from_gaze_deg);
		float ring = smoothstep(iris_angle_deg - 6.0, iris_angle_deg, from_gaze_deg) * iris;
		colour = mix(sclera_colour.rgb, eye_colour.rgb * (1.0 - 0.6 * ring), iris);
		colour = mix(colour, vec3(0.02), pupil);
		ROUGHNESS = 0.08;
		SPECULAR = 0.6;
	} else if (zone == ZONE_NAIL) {
		colour = nail_colour.rgb;
		ROUGHNESS = 0.3;
		SPECULAR = 0.5;
	} else if (neoprene) {
		colour = neoprene_colour.rgb;
		float roughness_add = 0.0;
		// The way round, in metres of surface from the outer line of the limb or the trunk's side.
		float around_m = atan(forward, outward) * radius_m;
		float seams = 0.0;
		if (seam_at > 0.0) {
			seams = max(seams, line_mask((limb_coordinate - seam_at) * length_m, seam_width_m));
		}
		if (zone == ZONE_ARM) {
			// The seam down the inner arm, and the mark on the outer upper arm.
			float inner_m = atan(forward, -outward) * radius_m;
			seams = max(seams, line_mask(inner_m, seam_width_m) * step(seam_at, limb_coordinate));
			// The sleeve's cap above its shoulder seam is part of the panel (the mark lies over it).
			colour = mix(colour, panel_colour.rgb, step(limb_coordinate, seam_at));
			vec2 mark_p = vec2(along_m - mark_on_arm * length_m, around_m);
			colour = mix(colour, accent_colour.rgb, mark_mask(mark_p, mark_size_m));
		} else if (zone == ZONE_LEG) {
			// The side seam down the outer leg with the accent stripe beside it at the top, the inner
			// seam, the knee pad (only where the suit covers the knee) and the mark above the suit's end.
			seams = max(seams, line_mask(around_m, seam_width_m));
			float inner_m = atan(forward, -outward) * radius_m;
			seams = max(seams, line_mask(inner_m, seam_width_m));
			float stripe = line_mask(around_m - 0.6 * stripe_width_m, stripe_width_m) * (1.0 - step(stripe_length_m, along_m));
			colour = mix(colour, accent_colour.rgb, stripe);
			float knee_m = along_m - limb_detail.x * length_m;
			float front_m = atan(outward, forward) * radius_m;
			vec2 pad = vec2(front_m / (0.5 * knee_pad_width_m), knee_m / (0.5 * knee_pad_height_m));
			float pad_mask = (1.0 - smoothstep(0.92, 1.0, length(pad))) * step(limb_detail.x + 0.5 * knee_pad_height_m / length_m, covered_to);
			colour = mix(colour, knee_pad_colour.rgb, pad_mask);
			colour += vec3(0.025) * pad_mask * hex_rims(vec2(front_m, knee_m), knee_pad_cell_m);
			roughness_add += 0.15 * pad_mask;
			float mark_along = min(covered_to - 0.12, 0.82) * length_m;
			vec2 mark_p = vec2(along_m - mark_along, around_m - 2.0 * stripe_width_m);
			colour = mix(colour, accent_colour.rgb, mark_mask(mark_p, mark_size_m) * step(stripe_length_m + 0.05, mark_along));
		} else if (zone == ZONE_TORSO) {
			// The chest-and-shoulder panel of mesh neoprene with its seam, the side seams and the back zip.
			float height_m = rest_place.y;
			float across_m = abs(rest_place.x);
			float line_m = panel_bottom_m + (panel_armpit_m - panel_bottom_m) * pow(clamp(across_m / panel_armpit_x_m, 0.0, 1.0), 1.6);
			float panel = step(line_m, height_m);
			colour = mix(colour, panel_colour.rgb, panel);
			roughness_add -= 0.05 * panel;
			seams = max(seams, line_mask(height_m - line_m, seam_width_m));
			seams = max(seams, line_mask(asin(clamp(forward, -1.0, 1.0)) * radius_m, seam_width_m) * step(0.5, abs(outward)) * (1.0 - panel));
			float zip = line_mask(rest_place.x, zip_width_m) * step(zip_bottom_m, height_m) * step(forward, -0.6);
			colour = mix(colour, vec3(0.012), zip);
			colour += vec3(0.06) * zip * line_mask(rest_place.x, 0.25 * zip_width_m) * step(0.5, fract(height_m / 0.004));
		}
		colour += vec3(seam_lightness) * seams;
		if (band_width > 0.0) {
			vec3 band_colour = (zone == ZONE_ARM || zone == ZONE_LEG) ? accent_colour.rgb : collar_colour.rgb;
			colour = mix(colour, band_colour, end_band(limb_coordinate, covered_to, band_width));
		}
		colour *= 1.0 - wet_darkening * wetness;
		ROUGHNESS = clamp(mix(neoprene_dry_roughness, neoprene_wet_roughness, wetness) + roughness_add, 0.0, 1.0);
		SPECULAR = neoprene_specular;
		CLEARCOAT = water_film * wetness;
		CLEARCOAT_ROUGHNESS = water_film_roughness;
	} else {
		colour = skin_colour.rgb;
		if (zone == ZONE_HEAD) {
			colour = mix(colour, brow_colour.rgb, 0.9 * smoothstep(0.15, 0.55, limb_detail.x));
		}
		ROUGHNESS = mix(skin_dry_roughness, skin_wet_roughness, wetness);
		SPECULAR = 0.3;
	}
	ALBEDO = colour;
}
