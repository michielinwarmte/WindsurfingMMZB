// The sail cloth and the luff sleeve: the shape comes from sail_cloth.gdshaderinc (belly,
// twist, flutter), the look from sail_look.gdshaderinc: the panel picture drawn by
// tools/blender/build_rig_models.py (res://assets/models/sail_panels.png) or a brand's by
// tools/blender/gear_liveries.py says where the sail is clear film, tinted film, print or woven
// cloth, and a race's tint (sail_colour in the include).
// Drawn from both sides and see-through where it is film: blended over what is behind it. The
// opaque parts (cloth, prints, the sleeve) are drawn into the depth first (depth_prepass_alpha),
// so they hide what is behind them, cast shadows and sort with the other see-through things; the
// sea is drawn before the sail (ocean.gd, render_priority), so the film shows it.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

#include "res://windsurfer/sail_cloth.gdshaderinc"
#include "res://windsurfer/sail_look.gdshaderinc"

// The sleeve has no panels: one colour, and its normal is the tube's own.
uniform bool is_sleeve = false;
uniform vec3 sleeve_color : source_color = vec3(0.831, 0.110, 0.133);
// Kept for the gear view and older materials that set them; the look's own numbers are in
// sail_look.gdshaderinc.
uniform float roughness_value = 0.55;
uniform float translucency = 0.35;


void vertex() {
	bend_sail(VERTEX, NORMAL, UV, UV2, !is_sleeve);
}


void fragment() {
	if (is_sleeve) {
		vec3 sleeve_backlight;
		sleeve_look(sleeve_color, UV, UV2, ALBEDO, ROUGHNESS, SPECULAR, sleeve_backlight);
		BACKLIGHT = sleeve_backlight;
	} else {
		float alpha;
		vec3 backlight;
		sail_look(texture(panel_texture, UV), UV, UV2, NORMAL, VIEW, FRONT_FACING, ALBEDO, alpha, ROUGHNESS, SPECULAR, backlight);
		ALPHA = alpha;
		BACKLIGHT = backlight;
	}
	look_f0 = 0.16 * SPECULAR * SPECULAR;
}


// The light on the sail: diffuse from the front, the glow through the film from behind, the glare
// (sail_light in sail_look.gdshaderinc).
void light() {
	sail_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR, ATTENUATION, ROUGHNESS, BACKLIGHT, SPECULAR_AMOUNT, DIFFUSE_LIGHT, SPECULAR_LIGHT);
}
