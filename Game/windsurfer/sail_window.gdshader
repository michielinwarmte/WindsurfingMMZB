// The cells of the sail next to its clear windows (the model gives them their own surface). Drawn
// exactly as the rest of the cloth (sail_cloth.gdshader): the panel picture says where the film is
// clear, tinted, printed or woven (sail_look.gdshaderinc), so a window's edge falls where the
// picture has it, not on the model's cells. It bends with the cloth around it
// (sail_cloth.gdshaderinc).
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha;

#include "res://windsurfer/sail_cloth.gdshaderinc"
#include "res://windsurfer/sail_look.gdshaderinc"

// Kept for the gear view and older materials that set them; the look's own numbers are in
// sail_look.gdshaderinc.
uniform vec4 tint : source_color = vec4(0.80, 0.86, 0.92, 0.25);
uniform float translucency = 0.35;


void vertex() {
	bend_sail(VERTEX, NORMAL, UV, UV2, true);
}


void fragment() {
	float alpha;
	vec3 backlight;
	sail_look(texture(panel_texture, UV), UV, UV2, NORMAL, VIEW, FRONT_FACING, ALBEDO, alpha, ROUGHNESS, SPECULAR, backlight);
	ALPHA = alpha;
	BACKLIGHT = backlight;
}
