class_name BrainLoader
extends RefCounted
## The door every brain goes through (SPEC.md 10.2, plan 4.6). A brain-1 file (the old trainers') loads
## as it always did. A brain-2 file (`windsurfing-brain-2`, the slalom brain trained in the fork) is read
## strictly: every one of these is an error, and the brain is refused (null, never sailed), with a
## message that says which:
##   - the format is neither windsurfing-brain-1 nor windsurfing-brain-2;
##   - the note's "actions" is not "intent";
##   - the note's "spec" is not TacticsObservation.SPEC_VERSION;
##   - "obs_names" are not exactly TacticsObservation.names() (the same names, the same order, 89);
##   - "action_names" are not exactly the eight intents of SPEC 7.1;
##   - the first layer does not take 89 numbers, or the last does not give 8;
##   - one forward pass on zeros does not give eight finite numbers.
## A brain-2 never goes through NeuralNet.select_inputs() (which fills a missing input with zero): a
## brain with the wrong numbers is not "mostly right", it is wrong.
##
## A "start" brain (note part "start") sails until the race clock reaches START_PART_END_S, then hands its
## board to the one its note names (after_start: "rule:<character>" or "brain:<name>", SPEC 10.3).

const FORMAT_1: String = "windsurfing-brain-1"
const FORMAT_2: String = "windsurfing-brain-2"
## The action mode a slalom brain is read in.
const INTENT_MODE: String = "intent"
## The note's keys.
const PART_KEY: String = "part"
const AFTER_START_KEY: String = "after_start"
const HOLD_SPEED_KEY: String = "hold_speed_ms"
## The parts a brain's note may name: all of the race, or the start only.
const PART_RACE: String = "race"
const PART_START: String = "start"
## A start brain's board goes to its successor when the race clock reaches this, seconds (the end of
## what it was trained on: the start's score is taken at +30 s, SPEC 5.7, 10.3).
const START_PART_END_S: float = 30.0
## Who takes over a start brain's board when its note does not say: the all-rounder's rule skipper.
const DEFAULT_AFTER_START: String = "rule:allrounder"
## The hold-back speed when the note does not say, m/s (SPEC 7.1).
const DEFAULT_HOLD_SPEED_MS: float = 3.0

## The reason the last brain was refused (for the tests and the tools), "" when it was not.
static var last_problem: String = ""


## A brain read from a file, or null (with an error that says why).
static func load_file(path: String) -> NeuralNet:
	last_problem = ""
	if not FileAccess.file_exists(path):
		return _refuse("no brain file at %s." % path)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return _refuse("%s is not a brain file (not a JSON object)." % path)
	return from_dict(parsed, path)


## A brain from its dictionary, or null (with an error that says why). `source` (a file's path) is
## named in the error.
static func from_dict(data: Dictionary, source: String = "") -> NeuralNet:
	last_problem = ""
	var where: String = "" if source.is_empty() else "%s: " % source
	var problem: String = problem_with(data)
	if not problem.is_empty():
		return _refuse(where + problem)
	var brain: NeuralNet = NeuralNet.from_dict(data)
	if brain == null:
		return _refuse(where + "the layers do not make a network (see the error above).")
	if str(data.get("format", "")) == FORMAT_2:
		var forward_problem: String = forward_problem_of(brain)
		if not forward_problem.is_empty():
			return _refuse(where + forward_problem)
	return brain


## What is wrong with a brain file's data, in a sentence; "" when nothing is. Looks at the format and,
## for a brain-2, at everything the list above says except the forward pass.
static func problem_with(data: Dictionary) -> String:
	var format: String = str(data.get("format", ""))
	if format != FORMAT_1 and format != FORMAT_2:
		return "the format is '%s', not %s or %s." % [format, FORMAT_1, FORMAT_2]
	if format == FORMAT_1:
		return ""
	var note: Variant = data.get("meta", {})
	if not note is Dictionary:
		return "a brain-2 needs a note (meta)."
	var meta: Dictionary = note
	if str(meta.get("actions", "")) != INTENT_MODE:
		return "the action mode is '%s', not '%s'." % [str(meta.get("actions", "")), INTENT_MODE]
	if str(meta.get("spec", "")) != TacticsObservation.SPEC_VERSION:
		return "the brain was trained on spec '%s', this game is %s." % [str(meta.get("spec", "")), TacticsObservation.SPEC_VERSION]
	var obs_names: PackedStringArray = _names_of(data.get("obs_names", []))
	var wanted: PackedStringArray = TacticsObservation.names()
	if obs_names.size() != wanted.size():
		return "the brain has %d observation names, this game's observation has %d." % [obs_names.size(), wanted.size()]
	for i: int in wanted.size():
		if obs_names[i] != wanted[i]:
			return "observation name %d is '%s' in the brain but '%s' in this game." % [i, obs_names[i], wanted[i]]
	var action_names: PackedStringArray = _names_of(data.get("action_names", []))
	if action_names != TacticsObservation.INTENT_NAMES:
		return "the brain's action names %s are not the intents %s." % [str(action_names), str(TacticsObservation.INTENT_NAMES)]
	var layers: Array = data.get("layers", [])
	if layers.is_empty():
		return "the brain has no layers."
	var first_rows: Array = _rows_of(layers[0])
	if first_rows.is_empty() or not first_rows[0] is Array or (first_rows[0] as Array).size() != wanted.size():
		return "the first layer must take %d numbers." % wanted.size()
	var last_rows: Array = _rows_of(layers[layers.size() - 1])
	if last_rows.size() != TacticsObservation.INTENT_NAMES.size():
		return "the last layer must give %d numbers, it gives %d." % [TacticsObservation.INTENT_NAMES.size(), last_rows.size()]
	var scale: Array = data.get("obs_scale", [])
	if not scale.is_empty() and scale.size() != wanted.size():
		return "obs_scale has %d numbers, not %d." % [scale.size(), wanted.size()]
	if str(meta.get(PART_KEY, PART_RACE)) == PART_START:
		var after: String = str(meta.get(AFTER_START_KEY, DEFAULT_AFTER_START))
		if not (after.begins_with("rule:") or after.begins_with("brain:")) or after.get_slice(":", 1).is_empty():
			return "after_start is '%s': it must be rule:<character> or brain:<name>." % after
	return ""


## One forward pass on zeros: what is wrong with a brain-2's network, "" when it gives eight finite numbers.
static func forward_problem_of(brain: NeuralNet) -> String:
	if brain.input_count() != TacticsObservation.SIZE:
		return "the network takes %d numbers, not %d." % [brain.input_count(), TacticsObservation.SIZE]
	var zeros: PackedFloat32Array = PackedFloat32Array()
	zeros.resize(TacticsObservation.SIZE)
	var answer: PackedFloat32Array = brain.forward(zeros)
	if answer.size() != TacticsObservation.INTENT_NAMES.size():
		return "a forward pass gives %d numbers, not %d." % [answer.size(), TacticsObservation.INTENT_NAMES.size()]
	for value: float in answer:
		if is_nan(value) or is_inf(value):
			return "a forward pass gives a number that is not finite."
	return ""


## Whether a brain is a slalom brain (read in the intent mode).
static func is_intent(brain: NeuralNet) -> bool:
	return brain != null and str(brain.meta.get("actions", "")) == INTENT_MODE


## Whether a brain sails only the start and then hands its board over (SPEC 10.3).
static func is_start_brain(brain: NeuralNet) -> bool:
	return is_intent(brain) and str(brain.meta.get(PART_KEY, PART_RACE)) == PART_START


## Who takes over a start brain's board: "rule:<character>" or "brain:<name>".
static func after_start_of(brain: NeuralNet) -> String:
	return str(brain.meta.get(AFTER_START_KEY, DEFAULT_AFTER_START))


## The hold-back speed of a slalom brain, m/s: its note's, else 3.0.
static func hold_speed_of(brain: NeuralNet) -> float:
	if brain == null or not brain.meta.has(HOLD_SPEED_KEY):
		return DEFAULT_HOLD_SPEED_MS
	return maxf(float(brain.meta[HOLD_SPEED_KEY]), 0.0)


# ---------------------------------------------------------------- inside

## The rows of weights of a layer's data ([] if it is not a layer).
static func _rows_of(layer: Variant) -> Array:
	if not layer is Dictionary:
		return []
	var rows: Variant = (layer as Dictionary).get("w", [])
	return rows if rows is Array else []


static func _names_of(value: Variant) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	if value is Array:
		for entry: Variant in value:
			names.append(str(entry))
	return names


static func _refuse(problem: String) -> NeuralNet:
	last_problem = problem
	push_error("BrainLoader: %s" % problem)
	return null
