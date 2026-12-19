// The sail's look (graphics overhaul, track S): what each part of the sail is made of and how it
// takes the light. Used by sail_cloth.gdshader (the cloth and the luff sleeve) and
// sail_window.gdshader (the cells next to the clear windows) after sail_cloth.gdshaderinc (the
// shape, track R's): both draw the same, so a panel looks the same whichever of the two surfaces
// its cells landed on in the model.
//
// A current slalom race sail (research/sail_from_videos.md, notes_sail.md) is mostly film: clear
// or tinted, with a fine grid of threads laminated in it (x-ply), glossy, see-through square on
// and less so at a glancing angle. Woven cloth (dacron) only where it is needed: the luff sleeve,
// often the luff panel, the head and the foot, the patches at the tack and the clew; it is matt.
//
// The panel picture's alpha says what each pixel is made of (gear_liveries.py and
// build_rig_models.py's draw_sail_panels paint it), in steps from the clearest to the most
// opaque, so that a pixel between two parts (a soft edge, the picture's smaller copies far away)
// is something in between:
//     0  clear film
//    40  film tinted in the sail's own colour (a race's or a gear item's colour replaces it)
//    80  a print on the film's front: keeps its colours, lets some light through, faint from behind
//   120  a print on the back (starboard) side only: seen from the front, faintly and mirrored
//   160  an opaque print on the front (port) side only (numbers, names, logos)
//   200  an opaque print or patch on both sides that keeps its colours (tapes, pockets, patches)
//   228  a print on the front of opaque cloth (a name up the luff panel): nothing shows from behind
//   255  woven cloth in the sail's own colour (tinted as the tinted film)
// The same steps are in tools/blender/gear_liveries.py (CLEAR ... CLOTH) and tested by
// test_sail_look.gd.

// How much light each kind stops when looked at square on (the rest shows what is behind):
// clear monofilm lets about 85 % through (polyester film, two faces of about 6 % reflection
// each, a light grey tint: estimate); a light tinted film about 60 % (video 14 at 53 s: the sailor,
// the boom and the sea show through the lower panels, the sky through the tinted upper ones; video
// 07: the sailor's arm through the pink film: estimate); a print on film (screen-printed ink) about
// 40 %.
const float CLEAR_FILM_OPACITY = 0.16;
const float TINTED_FILM_OPACITY = 0.4;
const float FILM_PRINT_OPACITY = 0.62;
// A darker dye stops more light: a tinted film's opacity rises from TINTED_FILM_OPACITY (a light
// tint: brightness over 0.2 in linear light, pink, orange, aqua) to DARK_FILM_OPACITY (black or
// navy smoke film, about a third through) as its colour darkens (estimate).
const float DARK_FILM_OPACITY = 0.68;
const float LIGHT_TINT_FROM = 0.2;
// The film's reflection straight on (Schlick's R0 for polyester, refractive index about 1.64).
const float FILM_REFLECTANCE = 0.06;
// The x-ply's threads (research: a criss-cross of polyester or aramid threads between two film
// layers, windsurf.co.uk "Essentials of windsurfing sail materials"; video 07 at 16.5 s shows them
// close up as fine diagonal lines in the pink film): their spacing, width and angle to the battens.
// The numbers are estimates read from that frame.
const float THREAD_SPACING_M = 0.009;
const float THREAD_WIDTH_M = 0.0009;
const float THREAD_ANGLE_RAD = 1.05;
// How much a thread lightens the film it crosses, and how much light it stops.
const float THREAD_CONTRAST = 0.3;
const float THREAD_OPACITY = 0.5;
// The woven cloth's ripstop squares (a heavier thread every few millimetres): spacing, width,
// how much they darken. Estimates; seen only close up.
const float RIPSTOP_SPACING_M = 0.006;
const float RIPSTOP_WIDTH_M = 0.0008;
const float RIPSTOP_CONTRAST = 0.08;
// How rough each surface is (0 a mirror, 1 matt) and how strongly it reflects: the film is glossy
// (the sun's glare runs over it as the sail moves), prints (ink, vinyl, pocket cloth) nearly matt,
// woven cloth matt.
const float FILM_ROUGHNESS = 0.13;
const float PRINT_ROUGHNESS = 0.75;
const float CLOTH_ROUGHNESS = 0.8;
const float FILM_SPECULAR = 0.5;
const float PRINT_SPECULAR = 0.25;
const float CLOTH_SPECULAR = 0.25;
// The sun behind the sail (sail_light): the light that comes through the film lights it up in its
// own colour (video 07 at 7 s: the pink film glows, the luff panel and the pockets stay dark). How
// much of the light coming through is scattered toward the eye, per kind: a tinted film or a print
// on film glows, clear film a little (most of the light goes straight through it), cloth and opaque
// prints hardly (they let little through). Look numbers, held against video 07 at 7 s.
const float FILM_GLOW = 2.2;
const float CLEAR_GLOW = 0.5;
const float CLOTH_GLOW = 0.08;
// A print on one side seen from the other side, through the film: how much of the near side's
// contrast is left (about a quarter to a third: the far side's number on video 14 at 53 s), and how
// soft it is (the picture's smaller copy, `PRINT_THROUGH_BLUR` steps down: a few centimetres);
// a print on cloth does not show through (what it lies on: `PRINT_UNDER_BLUR` steps down, some 20 cm).
const float PRINT_THROUGH_CONTRAST = 0.3;
const float PRINT_THROUGH_BLUR = 4.0;
const float PRINT_UNDER_BLUR = 6.5;
// The film's own colour by the light falling on it: lit as brightly as this share of an opaque
// cloth of its colour, however see-through it is (its albedo raised by FILM_OWN_LIGHT / alpha, at
// most FILM_OWN_LIGHT_MAX times): a red film over dark water stays red, an orange one orange,
// and clear film reads light and silvery from above. Look numbers, held against v07 at 7 s,
// v14 at 53 s and v01's gybe from above.
const float FILM_OWN_LIGHT = 0.62;
const float FILM_OWN_LIGHT_MAX = 2.2;
// The luff sleeve is a band of dark woven cloth on every sail (video 07 at 16.5 s: navy): its
// colour is the model's, darkened to at most this brightness (linear light), keeping its hue.
const float SLEEVE_MAX_BRIGHTNESS = 0.035;

// The surface's reflectance straight on for the sun's glare in sail_light: the shaders' fragment()
// sets it from SPECULAR as the engine does (0.16 x specular^2; a varying may only be set there).
varying float look_f0;


// The material of a pixel, decoded from the picture's alpha (0 to 1).
struct SailMaterial {
	float opacity;      // how much light it stops square on, 0 to 1
	float own;          // how much of it is the sail's own colour (tinted by a race's colour)
	float cloth;        // how much of it is woven cloth (matt, ripstop) rather than film or print
	float film;         // how much of it is film (glossy, threads)
	float clear;        // how much of it is clear film
	float back_only;    // a print on the back side only
	float front_only;   // a print on the front side only (also every print on the film)
	float cloth_print;  // a print on the front of opaque cloth
};


// 1 near `code` (picture alpha in steps of 0 to 255), falling to 0 half way to the next steps.
float near_code(float value, float code, float half_gap) {
	return 1.0 - smoothstep(0.55 * half_gap, half_gap, abs(value - code));
}


SailMaterial sail_material(float alpha) {
	float code = alpha * 255.0;
	SailMaterial m;
	// From the clearest to the opaque, straight between the steps.
	if (code < 40.0) {
		m.opacity = mix(CLEAR_FILM_OPACITY, TINTED_FILM_OPACITY, code / 40.0);
	} else if (code < 80.0) {
		m.opacity = mix(TINTED_FILM_OPACITY, FILM_PRINT_OPACITY, (code - 40.0) / 40.0);
	} else {
		m.opacity = mix(FILM_PRINT_OPACITY, 1.0, clamp((code - 80.0) / 40.0, 0.0, 1.0));
	}
	m.clear = near_code(code, 0.0, 20.0);
	m.film = 1.0 - smoothstep(60.0, 100.0, code);
	m.cloth = smoothstep(238.0, 250.0, code);
	// A print on the cloth's front, also where it blends with the cloth far away (between 228
	// and 255): it shows from the front only.
	m.cloth_print = smoothstep(208.0, 222.0, code) * (1.0 - smoothstep(242.0, 254.0, code));
	m.own = max(near_code(code, 40.0, 20.0), m.cloth);
	m.back_only = near_code(code, 120.0, 20.0);
	// The front's prints: the one-side opaque prints and the prints on the film (graphics, names).
	m.front_only = max(near_code(code, 160.0, 20.0), near_code(code, 80.0, 20.0));
	return m;
}


// Brightness of a colour (Rec. 709 weights).
float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}


// How much light a film tinted in a colour of this brightness (linear, 0 to 1) stops square on.
float tinted_film_opacity(float brightness) {
	return mix(DARK_FILM_OPACITY, TINTED_FILM_OPACITY, smoothstep(0.0, LIGHT_TINT_FROM, brightness));
}


// The sail's own colour where the picture shows it, in a race's (or a gear item's) colour: as
// light or dark as the picture is there compared with the cloth's own colour (so a darker seam
// stays darker). A white tint, or the cloth's own colour (a brand sail is given its own colour as
// its tint, RigVisuals.build), keeps the picture.
vec3 own_colour(vec3 picture) {
	if (sail_tint.r + sail_tint.g + sail_tint.b > 2.999 || distance(sail_tint, main_colour) < 0.004) {
		return picture;
	}
	float shade = luma(picture) / max(luma(main_colour), 0.02);
	return sail_tint * clamp(shade, 0.0, 2.0);
}


// How much of a pixel a family of thin parallel lines covers (0 to 1): `along` is the distance
// across the lines, m; the lines `spacing` apart and `width` wide. Smooth edges at any size; where
// a pixel spans more than about half the spacing the lines blur into their mean cover (far away
// the grid is a soft sheen, not a flicker).
float line_cover(float along, float spacing, float width) {
	float pixel = max(fwidth(along), 1e-6);
	float from_line = abs(fract(along / spacing + 0.5) - 0.5) * spacing;
	float sharp = 1.0 - smoothstep(0.5 * width - 0.5 * pixel, 0.5 * width + 0.5 * pixel, from_line);
	// Far away the blurred threads show as a faint sheen: half their mean cover (look number).
	float mean = 0.5 * width / spacing;
	return mix(sharp, mean, smoothstep(0.2 * spacing, 0.6 * spacing, pixel));
}


// The x-ply's threads at a point of the cloth (s along the batten line, t up the luff, m): two
// families of lines crossing in diamonds.
float thread_cover(float s, float t) {
	float c = cos(THREAD_ANGLE_RAD);
	float n = sin(THREAD_ANGLE_RAD);
	float a = line_cover(s * c + t * n, THREAD_SPACING_M, THREAD_WIDTH_M);
	float b = line_cover(s * c - t * n, THREAD_SPACING_M, THREAD_WIDTH_M);
	return max(a, b);
}


// The woven cloth's ripstop squares, along and across the batten lines.
float ripstop_cover(float s, float t) {
	return max(line_cover(s, RIPSTOP_SPACING_M, RIPSTOP_WIDTH_M), line_cover(t, RIPSTOP_SPACING_M, RIPSTOP_WIDTH_M));
}


// How much of the light from behind gets through at this view: square on 1 - opacity; at a
// glancing view less, as the light's path through the tinted film grows (1 / cos) and the
// film's faces reflect more (Schlick).
float sail_transmission(float opacity, float cos_view) {
	float c = clamp(cos_view, 0.0, 1.0);
	float reflected = FILM_REFLECTANCE + (1.0 - FILM_REFLECTANCE) * pow(1.0 - c, 5.0);
	return pow(max(1.0 - opacity, 0.0), 1.0 / max(c, 0.2)) * (1.0 - reflected);
}


// The look of one point of the sail: its colour, how see-through it is and how it takes the
// light. `picture` is the panel picture there, `uv` and `uv2` the mesh's (UV.x from the luff to
// the leech, UV.y = 1 - v, UV2.x the batten line's length, m), `normal` and `view` the surface
// normal and the direction to the eye (the same space; the normal may face either way), and
// `front_facing` whether the eye sees the mesh's front (+z, the sail's port side).
void sail_look(vec4 picture, vec2 uv, vec2 uv2, vec3 normal, vec3 view, bool front_facing,
		out vec3 albedo, out float alpha, out float roughness, out float specular, out vec3 backlight) {
	// A smaller copy of the picture here: what is a few centimetres around (for a print seen from
	// behind). Read for every point, so the picture's sizes are chosen the same way everywhere.
	vec4 soft_picture = texture(panel_texture, uv, PRINT_THROUGH_BLUR);
	// What a print lies on, from a still smaller copy (some 20 cm around): cloth or film.
	vec4 under_picture = texture(panel_texture, uv, PRINT_UNDER_BLUR);
	SailMaterial m = sail_material(picture.a);
	// A print seen from the side it is not printed on is seen through the film it is printed on:
	// the sail's own tinted film over it, the print soft (the smaller copy) and a third of its
	// contrast; as see-through as that film.
	float other_side = front_facing ? m.back_only : m.front_only;
	if (other_side > 0.0) {
		vec3 film_colour = own_colour(main_colour);
		vec3 through = mix(film_colour, soft_picture.rgb, PRINT_THROUGH_CONTRAST);
		float through_opacity = mix(tinted_film_opacity(luma(film_colour)), m.opacity, PRINT_THROUGH_CONTRAST);
		// On opaque cloth nothing shows through: the cloth's own colour, opaque.
		float on_cloth = smoothstep(200.0, 235.0, under_picture.a * 255.0);
		through = mix(through, film_colour, on_cloth);
		through_opacity = mix(through_opacity, 1.0, on_cloth);
		picture.rgb = mix(picture.rgb, through, other_side);
		m.opacity = mix(m.opacity, through_opacity, other_side);
		m.film = mix(m.film, 1.0 - on_cloth, other_side);
		m.cloth = mix(m.cloth, on_cloth, other_side);
		m.own = mix(m.own, 0.0, other_side);
	}
	// A print on the front of opaque cloth, seen from behind: only the cloth.
	if (!front_facing && m.cloth_print > 0.0) {
		picture.rgb = mix(picture.rgb, main_colour, m.cloth_print);
		m.own = max(m.own, m.cloth_print);
		m.cloth = max(m.cloth, m.cloth_print);
	}
	vec3 colour = mix(picture.rgb, own_colour(picture.rgb), m.own);

	// Where the point is on the cloth, m: along the batten line and up the luff.
	float s = clamp(uv.x, 0.0, 1.0) * max(uv2.x, 0.0);
	float t = (1.0 - uv.y) * max(head_height_m - tack_height_m, 0.5);
	// The tinted film's opacity by its dye's darkness (before the threads lighten it).
	float tinted = near_code(picture.a * 255.0, 40.0, 20.0);
	float base_opacity = mix(m.opacity, tinted_film_opacity(luma(colour)), tinted);
	float threads = thread_cover(s, t) * m.film;
	colour = mix(colour, mix(colour, vec3(0.92, 0.92, 0.9), THREAD_CONTRAST), threads);
	float ripstop = ripstop_cover(s, t) * m.cloth;
	colour *= 1.0 - RIPSTOP_CONTRAST * ripstop;

	float opacity = clamp(base_opacity + THREAD_OPACITY * threads * (1.0 - base_opacity), 0.0, 1.0);
	float cos_view = abs(dot(normalize(normal), normalize(view)));
	alpha = 1.0 - sail_transmission(opacity, cos_view);
	// The film's own lit colour (the blend multiplies what it reflects by alpha: raise it back).
	float own_light = mix(1.0, clamp(FILM_OWN_LIGHT / max(alpha, 0.05), 1.0, FILM_OWN_LIGHT_MAX), m.film);
	albedo = colour * own_light;
	float print = clamp(1.0 - m.film - m.cloth, 0.0, 1.0);
	roughness = m.film * FILM_ROUGHNESS + print * PRINT_ROUGHNESS + m.cloth * CLOTH_ROUGHNESS + 0.15 * threads;
	specular = m.film * FILM_SPECULAR + print * PRINT_SPECULAR + m.cloth * CLOTH_SPECULAR;
	// The glow with the sun behind (sail_light): as much as comes through (1 - opacity square on),
	// scattered toward the eye by kind; divided by the alpha the blend multiplies it with, so a more
	// see-through film does not glow less for being blended.
	float glow = mix(mix(FILM_GLOW, CLEAR_GLOW, m.clear), CLOTH_GLOW, smoothstep(0.9, 1.0, opacity));
	backlight = vec3(glow * (1.0 - opacity * 0.85) / max(alpha, 0.15) / own_light);
}


// The sun and the other lights on the sail (called from light() of both sail shaders): diffuse
// light from the front (Lambert) and the light that comes through the film from behind (the glow,
// `backlight` from sail_look: the engine's own backlight would also brighten a front-lit film at a
// slant); the sun's glare on the film (GGX, the engine's model, with the film's reflectance). The
// engine multiplies the diffuse light by the albedo afterwards, so the glow is in the film's colour.
void sail_light(vec3 normal, vec3 light_dir, vec3 view, vec3 light_colour, float attenuation, float roughness,
		vec3 backlight, float specular_amount, inout vec3 diffuse_light, inout vec3 specular_light) {
	float n_dot_l = dot(normal, light_dir);
	vec3 light_rgb = light_colour * attenuation;
	diffuse_light += light_rgb * max(n_dot_l, 0.0) / PI;
	diffuse_light += light_rgb * max(-n_dot_l, 0.0) / PI * backlight;
	if (n_dot_l > 0.0) {
		vec3 half_dir = normalize(light_dir + view);
		float n_dot_h = max(dot(normal, half_dir), 0.0);
		float n_dot_v = max(dot(normal, view), 0.001);
		float a = max(roughness * roughness, 0.002);
		float a2 = a * a;
		float d_term = n_dot_h * n_dot_h * (a2 - 1.0) + 1.0;
		float distribution = a2 / (PI * d_term * d_term);
		float visibility = 0.5 / (n_dot_l * (n_dot_v * (1.0 - a) + a) + n_dot_v * (n_dot_l * (1.0 - a) + a));
		float fresnel = look_f0 + (1.0 - look_f0) * pow(1.0 - clamp(dot(half_dir, view), 0.0, 1.0), 5.0);
		specular_light += light_rgb * n_dot_l * distribution * visibility * fresnel * specular_amount;
	}
}


// The luff sleeve (and the battens' rods, which the rig gives the same material): dark woven
// cloth in the model's colour, its ripstop by the sleeve's own (u, v).
void sleeve_look(vec3 sleeve_colour, vec2 uv, vec2 uv2, out vec3 albedo, out float roughness, out float specular,
		out vec3 backlight) {
	float t = (1.0 - uv.y) * max(head_height_m - tack_height_m, 0.5);
	float s = clamp(uv.x, 0.0, 1.0) * max(uv2.x, 0.0);
	vec3 colour = own_colour(sleeve_colour);
	colour *= min(1.0, SLEEVE_MAX_BRIGHTNESS / max(luma(colour), 0.0001));
	colour *= 1.0 - RIPSTOP_CONTRAST * ripstop_cover(s, t);
	albedo = colour;
	roughness = CLOTH_ROUGHNESS;
	specular = CLOTH_SPECULAR;
	backlight = vec3(CLOTH_GLOW);
}
