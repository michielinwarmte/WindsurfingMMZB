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


## The race lycra in a colour (the race's colour of this board's sail: WindsurferNode.set_sail_colour);
## nothing when the model has no lycra.
static func set_lycra_colour(body: SkinnedSailor, colour: Color) -> void:
	var lycra: GeometryInstance3D = body.model.find_child(LYCRA_PART, true, false) as GeometryInstance3D
	if lycra != null:
		lycra.set_instance_shader_parameter(LYCRA_COLOUR_UNIFORM, colour)
