class_name TacticsTestBrains
extends RefCounted
## Hand-made slalom brains for the tests (windsurfing-brain-2, SPEC.md 10.1). The training world's
## export_brain.py writes the real ones; these are tiny networks made here, with every weight 0 and one
## bias set, so that the brain always picks the same intent whatever it sees, and a test knows what it
## will do. They are made as dictionaries in the file's layout, so they go through the same strict door.


## A brain-2 whose answer is always `intent` (-1: all outputs equal, the lowest index wins: hold).
## `note` entries are added to (or replace) the default note.
static func dictionary(intent: int = 0, note: Dictionary = {}) -> Dictionary:
	var hidden: int = 6
	var first_weights: Array = []
	for o: int in hidden:
		first_weights.append(_zeros(TacticsObservation.SIZE))
	var last_weights: Array = []
	var last_biases: Array = []
	for o: int in TacticsObservation.INTENT_NAMES.size():
		last_weights.append(_zeros(hidden))
		last_biases.append(1.0 if o == intent else 0.0)
	var meta: Dictionary = {
		"actions": "intent", "spec": TacticsObservation.SPEC_VERSION, "part": "race", "after_start": "rule:allrounder",
		"decision_ticks": 30, "manoeuvre_gap_s": 6.0, "hold_speed_ms": 3.0, "persona_inputs": false, "pressure_inputs": false,
		"run": "hand-made for the tests",
	}
	meta.merge(note, true)
	var scale: Array = []
	scale.resize(TacticsObservation.SIZE)
	scale.fill(1.0)
	# Built by hand, not Array(constant): the compiler makes one array of a constant, and the tests change these.
	var action_names: Array = []
	for name: String in TacticsObservation.INTENT_NAMES:
		action_names.append(name)
	var obs_names: Array = []
	for name: String in TacticsObservation.names():
		obs_names.append(name)
	return {
		"format": "windsurfing-brain-2",
		"meta": meta,
		"action_names": action_names,
		"obs_names": obs_names,
		"obs_scale": scale,
		"layers": [
			{"act": "tanh", "b": _zeros(hidden), "w": first_weights},
			{"act": "linear", "b": last_biases, "w": last_weights},
		],
	}


## The same, read through the strict door (null if it is refused).
static func brain(intent: int = 0, note: Dictionary = {}) -> NeuralNet:
	return BrainLoader.from_dict(dictionary(intent, note))


static func _zeros(count: int) -> Array:
	var list: Array = []
	list.resize(count)
	list.fill(0.0)
	return list
