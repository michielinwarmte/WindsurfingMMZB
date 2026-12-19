extends GutTest
## The sail's look (graphics overhaul, track S; Game/windsurfer/sail_look.gdshaderinc and its numbers
## in SailLook): the shader and the panel pictures' builders use the same material steps; a film
## lets more through square on than at a glancing angle; and every sail's picture is built as a
## race sail is: mostly film, a clear window, an opaque luff panel behind the sleeve, a sail number
## printed on each side.

const SHADER_INCLUDE: String = "res://windsurfer/sail_look.gdshaderinc"
const LIVERIES: String = "../tools/blender/gear_liveries.py"
const RIG_MODELS: String = "../tools/blender/build_rig_models.py"
const DEFAULT_PANELS: String = "res://assets/models/sail_panels.png"
const TABLE_PATH: String = "res://assets/models/gear/gear_set.json"
## The share of a picture's pixels that are film (clear, tinted or printed on): a race sail's body is
## film, cloth only at the luff, the head and the foot (research/sail_from_videos.md). The picture's
## rows are evenly spaced up the luff, so the narrow head counts as much as the wide foot: the share
## of the sail's area is higher than this.
const MIN_FILM_SHARE: float = 0.33
## The first columns of the picture (from the luff), under the sleeve and the luff panel: opaque.
const LUFF_COLUMNS_SHARE: float = 0.08
const MIN_LUFF_OPAQUE: float = 0.9


func test_the_shader_has_the_same_numbers() -> void:
	var text: String = FileAccess.get_file_as_string(SHADER_INCLUDE)
	var wanted: Dictionary[String, float] = {
		"CLEAR_FILM_OPACITY": SailLook.CLEAR_FILM_OPACITY, "TINTED_FILM_OPACITY": SailLook.TINTED_FILM_OPACITY,
		"FILM_PRINT_OPACITY": SailLook.FILM_PRINT_OPACITY, "FILM_REFLECTANCE": SailLook.FILM_REFLECTANCE,
		"DARK_FILM_OPACITY": SailLook.DARK_FILM_OPACITY, "LIGHT_TINT_FROM": SailLook.LIGHT_TINT_FROM,
		"PRINT_THROUGH_CONTRAST": SailLook.PRINT_THROUGH_CONTRAST,
	}
	for name: String in wanted:
		var found: RegExMatch = RegEx.create_from_string("const float %s = ([0-9.]+);" % name).search(text)
		assert_not_null(found, "the shader has %s" % name)
		if found != null:
			assert_almost_eq(found.get_string(1).to_float(), wanted[name], 1e-6, name)
	for step: int in SailLook.STEPS:
		var line: RegExMatch = RegEx.create_from_string("\\n//\\s+%d  [a-z]" % step).search(text)
		assert_not_null(line, "the shader's table names the step %d" % step)


func test_the_builders_paint_the_same_steps() -> void:
	var main_steps: Array[int] = [SailLook.CLEAR_FILM, SailLook.TINTED_FILM, SailLook.FILM_PRINT, SailLook.BACK_PRINT,
		SailLook.FRONT_PRINT, SailLook.PRINT, SailLook.CLOTH]
	var steps: String = ", ".join(main_steps.map(func(s: int) -> String: return str(s)))
	var liveries: String = FileAccess.get_file_as_string(LIVERIES)
	assert_true(liveries.contains("FILM, TINTED, FILM_PRINT, BACK_PRINT, FRONT_PRINT, PRINT, OWN = " + steps),
		"gear_liveries.py has the steps %s" % steps)
	var rig_models: String = FileAccess.get_file_as_string(RIG_MODELS)
	assert_true(rig_models.contains("CLEAR_FILM, TINTED_FILM, FILM_PRINT, BACK, FRONT, SOLID, CLOTH = " + steps),
		"build_rig_models.py's draw_sail_panels has the steps %s" % steps)
	assert_true(liveries.contains("CLOTH_PRINT = %d" % SailLook.CLOTH_PRINT), "gear_liveries.py's print on cloth")
	assert_true(rig_models.contains("ON_CLOTH = %d" % SailLook.CLOTH_PRINT), "draw_sail_panels' print on cloth")


func test_more_opaque_up_the_steps() -> void:
	var previous: float = -1.0
	for step: int in range(0, 256, 5):
		var opacity: float = SailLook.opacity_of(step)
		assert_true(opacity >= previous, "opacity does not fall from step %d" % step)
		previous = opacity
	assert_almost_eq(SailLook.opacity_of(SailLook.CLEAR_FILM), SailLook.CLEAR_FILM_OPACITY, 1e-6)
	assert_almost_eq(SailLook.opacity_of(SailLook.TINTED_FILM), SailLook.TINTED_FILM_OPACITY, 1e-6)
	assert_almost_eq(SailLook.opacity_of(SailLook.FILM_PRINT), SailLook.FILM_PRINT_OPACITY, 1e-6)
	for step: int in [SailLook.BACK_PRINT, SailLook.FRONT_PRINT, SailLook.PRINT, SailLook.CLOTH_PRINT, SailLook.CLOTH]:
		assert_eq(SailLook.opacity_of(step), 1.0, "step %d is opaque" % step)
		assert_false(SailLook.is_film(step), "step %d is not film" % step)
	for step: int in [SailLook.CLEAR_FILM, SailLook.TINTED_FILM, SailLook.FILM_PRINT]:
		assert_true(SailLook.is_film(step), "step %d is film" % step)


func test_film_is_more_see_through_square_on_than_glancing() -> void:
	for step: int in [SailLook.CLEAR_FILM, SailLook.TINTED_FILM, SailLook.FILM_PRINT]:
		var opacity: float = SailLook.opacity_of(step)
		var square_on: float = SailLook.transmission(opacity, 1.0)
		var at_60: float = SailLook.transmission(opacity, 0.5)
		var glancing: float = SailLook.transmission(opacity, 0.15)
		assert_true(square_on > at_60 and at_60 > glancing, "step %d: %.2f > %.2f > %.2f" % [step, square_on, at_60, glancing])
	# The sailor shows through the film square on (video 14 at 53 s, the repair round of 19 December
	# 2026): well through clear film, 55 to 65 % through a light tint, about a third through smoke.
	assert_gt(SailLook.transmission(SailLook.CLEAR_FILM_OPACITY, 1.0), 0.75, "clear film")
	assert_between(SailLook.transmission(SailLook.TINTED_FILM_OPACITY, 1.0), 0.55, 0.65, "a light tint")
	assert_between(SailLook.transmission(SailLook.DARK_FILM_OPACITY, 1.0), 0.28, 0.36, "smoke film")
	assert_eq(SailLook.transmission(1.0, 1.0), 0.0, "cloth hides what is behind")


func test_every_sail_is_built_as_a_race_sail() -> void:
	var paths: Array[String] = [DEFAULT_PANELS]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE_PATH))
	for entry: Variant in parsed as Array:
		var item: Dictionary = entry as Dictionary
		if item.get("kind", "") == "sail":
			paths.append(str((item["files"] as Dictionary)["panels"]))
	assert_eq(paths.size(), 37, "the default sail and the 36 brand sails")
	for path: String in paths:
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		assert_not_null(image, path)
		if image == null:
			continue
		var counts: Dictionary[String, int] = _count_steps(image)
		var total: float = float(image.get_width() * image.get_height())
		assert_gt(counts["film"] / total, MIN_FILM_SHARE, "%s: mostly film (%.2f)" % [path, counts["film"] / total])
		assert_gt(counts["clear"], 0, "%s: has clear film" % path)
		assert_gt(counts["back"], 0, "%s: a sail number printed on the back" % path)
		assert_gt(counts["front"], 0, "%s: a sail number printed on the front" % path)
		assert_gt(counts["luff_opaque"] / float(counts["luff"]), MIN_LUFF_OPAQUE, "%s: opaque behind the sleeve" % path)
		assert_gt(counts["near_step"] / total, 0.99, "%s: every pixel near a step (soft edges aside)" % path)


## Counts a picture's pixels by step (every 4th row and column is enough).
func _count_steps(image: Image) -> Dictionary[String, int]:
	var counts: Dictionary[String, int] = {"film": 0, "clear": 0, "back": 0, "front": 0, "luff": 0, "luff_opaque": 0, "near_step": 0}
	var luff_columns: int = int(LUFF_COLUMNS_SHARE * image.get_width())
	for y: int in range(0, image.get_height(), 4):
		for x: int in range(0, image.get_width(), 4):
			var step: float = image.get_pixel(x, y).a * 255.0
			if SailLook.is_film(step):
				counts["film"] += 16
			if step < 20.0:
				counts["clear"] += 16
			if absf(step - SailLook.BACK_PRINT) <= 12.0:
				counts["back"] += 16
			if absf(step - SailLook.FRONT_PRINT) <= 12.0:
				counts["front"] += 16
			if x < luff_columns:
				counts["luff"] += 1
				if not SailLook.is_film(step):
					counts["luff_opaque"] += 1
			for s: int in SailLook.STEPS:
				if absf(step - s) <= 12.0:
					counts["near_step"] += 16
					break
	return counts


func test_a_darker_tint_stops_more_light() -> void:
	assert_almost_eq(SailLook.tinted_film_opacity(1.0), SailLook.TINTED_FILM_OPACITY, 1e-6, "a white tint")
	assert_almost_eq(SailLook.tinted_film_opacity(0.0), SailLook.DARK_FILM_OPACITY, 1e-6, "black smoke film")
	var previous: float = 2.0
	for i: int in 11:
		var opacity: float = SailLook.tinted_film_opacity(i / 10.0)
		assert_true(opacity <= previous, "brighter, more see-through (%.1f)" % (i / 10.0))
		previous = opacity
	# An orange and a pink film count as light tints (linear brightness 0.19 and 0.5).
	assert_lt(SailLook.tinted_film_opacity(0.19), 0.42, "orange")
	assert_almost_eq(SailLook.tinted_film_opacity(0.5), SailLook.TINTED_FILM_OPACITY, 1e-6, "pink")
	# A print seen through the film keeps a quarter to a third of its contrast.
	assert_between(SailLook.PRINT_THROUGH_CONTRAST, 0.25, 0.34, "a print from behind")
