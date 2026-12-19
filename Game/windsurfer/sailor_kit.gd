class_name SailorKit
extends RefCounted
## What the detailed sailor wears (graphics overhaul F2.2; the team's decision D1 of 18 December 2026):
## the race kit (helmet, sunglasses, impact vest, race lycra, harness with spreader bar and hook) in two
## outfits by the spot's water. Warm (Sotavento, about 21 degrees): the short wetsuit and bare feet.
## Cold (Lake Silvaplana and the open water, about 15 degrees): the full wetsuit and neoprene shoes.
##
## The figure finds out by itself where it sails: it walks up from its own node to the sailing scene
## and asks it. A spot's scene (SpotSailing) holds its Spot, whose `id` names it; the lake's scene is a
## SilvaplanaSailing; anything else is the open water. Every board is a node under the sailing scene
## (the player's is in the scene file, a race adds the AI boards beside it, LAN multiplayer adds its
## puppets to the scene), so this holds for all of them, with nothing changed under Game/maps/ or
## Game/race/.
##
## The outfit sets the wetsuit's two numbers on the body's shader (`sleeve_to`, `leg_to`, from
## sailor_bones.json "outfits") and shows the kit parts that belong to it (sailor_bones.json
## "kit_parts": each part's outfits), found by their Kit_* names (SKELETON.md section 8); a part that is
## not in the model is skipped. The lycra takes the race's colour (set_lycra_colour).

const WARM: String = "warm"
const COLD: String = "cold"
## The outfit by the spot's id; a spot not in the table, the lake and the open water wear the cold one
## (water temperatures: Sotavento about 21 degrees, Silvaplana about 15: PLAN.md decision D1).
const OUTFIT_BY_SPOT: Dictionary[String, String] = {"sotavento": WARM}
const DEFAULT_OUTFIT: String = COLD
## The names of the places that are not a Spot resource (yet).
const LAKE: String = "silvaplana"
const OPEN_WATER: String = "open"
## The wetsuit's numbers when the bone list has none (SKELETON.md section 7).
const FALLBACK_SLEEVE_TO: Dictionary[String, float] = {"warm": 0.457, "cold": 0.974}
const FALLBACK_LEG_TO: Dictionary[String, float] = {"warm": 0.406, "cold": 0.977}
## The lycra's part and its colour's instance uniform (sailor_lycra.gdshader).
const LYCRA_PART: String = "Kit_Lycra"
const LYCRA_COLOUR_UNIFORM: String = "lycra_colour"


## Where `node` sails: the spot's id ("sotavento"), LAKE, or OPEN_WATER.
static func place_of(node: Node) -> String:
	var at: Node = node
	while at != null:
		var spot: Variant = at.get("spot")
		if spot is Spot and (spot as Spot).id != "":
			return (spot as Spot).id
		# By the script's class name, so the figure does not load the lake's scripts.
		var script: Script = at.get_script() as Script
		if script != null and script.get_global_name() == &"SilvaplanaSailing":
			return LAKE
		at = at.get_parent()
	return OPEN_WATER


## The outfit for a place (WARM or COLD).
static func outfit_for(place: String) -> String:
	return OUTFIT_BY_SPOT.get(place, DEFAULT_OUTFIT)


## Dresses the detailed body in an outfit: the wetsuit's reach on the body's shader, and each kit part
## shown when it belongs to the outfit, hidden when not. Parts the model does not have are skipped.
static func dress(body: SkinnedSailor, outfit: String) -> void:
	var list: Dictionary = SkinnedSailor.bone_list()
	var outfits: Dictionary = list.get("outfits", {})
	var numbers: Dictionary = outfits.get(outfit, {})
	body.body.set_instance_shader_parameter("sleeve_to", float(numbers.get("sleeve_to", FALLBACK_SLEEVE_TO.get(outfit, 0.974))))
	body.body.set_instance_shader_parameter("leg_to", float(numbers.get("leg_to", FALLBACK_LEG_TO.get(outfit, 0.977))))
	var parts: Dictionary = list.get("kit_parts", {})
	for part_name: String in parts:
		if not part_name.begins_with("Kit_"):
			continue
		var part: Node3D = body.model.find_child(part_name, true, false) as Node3D
		if part == null:
			continue
		var worn_in: Array = (parts[part_name] as Dictionary).get("outfits", [WARM, COLD])
		part.visible = outfit in worn_in


## Whether a kit part is in the model and shown (for the tests and the pictures).
static func is_worn(body: SkinnedSailor, part_name: String) -> bool:
	var part: Node3D = body.model.find_child(part_name, true, false) as Node3D
	return part != null and part.is_visible_in_tree()


## Each racer's own look (wave 3, 19 December 2026; the join's review: "every lycra shows the number 7"):
## a race number, the kit's colours from track B's tables (sailor_bones.json "variety": helmet, lens, shoe,
## harness, the suit's panels, the skin), the girth, and sunglasses on about one racer in four (track B, SKELETON.md
## repair round 1: most race without them). Drawn by a random generator seeded with a number steady for
## the board (WindsurferNode._racer_seed: its name above the mast or its sail's colour), so a board keeps
## its look all race long and on every PC.
const GLASSES_SHARE: float = 0.25
const RACE_NUMBER_MAX: int = 99
## The kit's colours: the shader number on each part, and the table in "variety" it is drawn from.
const COLOUR_PARTS: Array[Array] = [
	["Kit_Helmet", "helmet_colour", "helmet_colours"],
	["Kit_Glasses", "lens_colour", "lens_colours"],
	["Kit_Shoe_L", "shoe_colour", "shoe_colours"],
	["Kit_Shoe_R", "shoe_colour", "shoe_colours"],
	["Kit_Harness", "harness_colour", "harness_colours"],
	["Body", "panel_colour", "panel_colours"],
	["Body", "skin_colour", "skin_tones"],
]
## The parts the girth widens (SKELETON.md section 11 and repair round 2: the same number on all five; the
## hook's bar and mouth move forward by it).
const GIRTH_PARTS: Array[String] = ["Body", "Kit_Lycra", "Kit_Vest", "Kit_Harness", "Kit_Hook"]


## Dresses the detailed body as the racer `racer_seed` (see GLASSES_SHARE above). Returns what it chose (for the
## tests and the pictures): "race_number", "glasses", "girth_m" and each colour table's pick by name.
static func dress_racer(body: SkinnedSailor, racer_seed: int) -> Dictionary:
	var variety: Dictionary = SkinnedSailor.bone_list().get("variety", {})
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = racer_seed
	var chosen: Dictionary = {}
	var race_number: int = 1 + posmod(racer_seed, RACE_NUMBER_MAX)
	_set_on(body, LYCRA_PART, "race_number", race_number)
	chosen["race_number"] = race_number
	var picks: Dictionary = {}
	for entry: Array in COLOUR_PARTS:
		var table_name: String = entry[2]
		var table: Dictionary = variety.get(table_name, {})
		if table.is_empty():
			continue
		if not picks.has(table_name):
			var names: Array = table.keys()
			names.sort()
			picks[table_name] = names[rng.randi_range(0, names.size() - 1)]
		var rgb: Array = table[picks[table_name]]
		_set_on(body, entry[0], entry[1], Color(float(rgb[0]), float(rgb[1]), float(rgb[2])))
	chosen.merge(picks)
	var glasses: bool = rng.randf() < GLASSES_SHARE
	_set_on(body, "Kit_Glasses", "glasses_worn", 1.0 if glasses else 0.0)
	chosen["glasses"] = glasses
	var girth_range: Array = variety.get("girth_m_range", [0.0, 0.0])
	var girth_m: float = rng.randf_range(float(girth_range[0]), float(girth_range[1]))
	for part_name: String in GIRTH_PARTS:
		_set_on(body, part_name, "girth_m", girth_m)
	chosen["girth_m"] = girth_m
	return chosen


## Sets an instance shader number on a part of the model, when the part is there.
static func _set_on(body: SkinnedSailor, part_name: String, uniform: String, value: Variant) -> void:
	var part: GeometryInstance3D = body.model.find_child(part_name, true, false) as GeometryInstance3D
	if part != null:
		part.set_instance_shader_parameter(uniform, value)


## The race lycra in a colour (the race's colour of this board's sail: WindsurferNode.set_sail_colour);
## nothing when the model has no lycra.
static func set_lycra_colour(body: SkinnedSailor, colour: Color) -> void:
	var lycra: GeometryInstance3D = body.model.find_child(LYCRA_PART, true, false) as GeometryInstance3D
	if lycra != null:
		lycra.set_instance_shader_parameter(LYCRA_COLOUR_UNIFORM, colour)
