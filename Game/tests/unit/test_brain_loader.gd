extends GutTest
## The strict door for slalom brains (BrainLoader, SPEC.md 10.2): a valid windsurfing-brain-2 loads and
## answers with eight numbers; every fault of the spec's list refuses it, with a message that says which
## and without a crash; and a brain-1, the old trainers' file, loads as it always did.


func _refused(data: Dictionary, words: String) -> void:
	var brain: NeuralNet = BrainLoader.from_dict(data)
	assert_null(brain, "refused: %s" % words)
	assert_true(BrainLoader.last_problem.to_lower().contains(words.to_lower()), "the message names it ('%s'): %s" % [words, BrainLoader.last_problem])
	assert_push_error(words)


func test_a_valid_brain_loads_and_gives_eight_numbers() -> void:
	var brain: NeuralNet = BrainLoader.from_dict(TacticsTestBrains.dictionary(5))
	assert_not_null(brain)
	assert_eq(BrainLoader.last_problem, "")
	assert_eq(brain.input_count(), 89)
	assert_eq(brain.output_count(), 8)
	assert_eq(brain.format, "windsurfing-brain-2")
	assert_eq(brain.obs_names, TacticsObservation.names())
	assert_eq(brain.action_names, TacticsObservation.INTENT_NAMES)
	assert_true(BrainLoader.is_intent(brain))
	assert_eq(LearnedSkipper.mode_of(brain), LearnedSkipper.ActionMode.INTENT)
	assert_eq(LearnedSkipper.mode_name(LearnedSkipper.ActionMode.INTENT), "intent")
	var answer: PackedFloat32Array = brain.forward(_zeros32(89))
	assert_eq(answer.size(), 8)
	assert_eq(LearnedSkipper.intent_of(answer), 5, "the hand-made brain always says: gybe now")
	# The note is kept as written: how often it decides, the gap between manoeuvres, the hold speed.
	assert_eq(int(brain.meta["decision_ticks"]), 30)
	assert_eq(LearnedSkipper.gap_of(brain), 6.0)
	assert_eq(BrainLoader.hold_speed_of(brain), 3.0)
	assert_false(BrainLoader.is_start_brain(brain))


func _zeros32(count: int) -> PackedFloat32Array:
	var zeros: PackedFloat32Array = PackedFloat32Array()
	zeros.resize(count)
	return zeros


func test_the_file_written_and_read_again_is_the_same_brain() -> void:
	var brain: NeuralNet = TacticsTestBrains.brain(2)
	var path: String = "user://test_brain_loader_roundtrip.json"
	assert_eq(brain.save(path), OK)
	var again: NeuralNet = BrainLoader.load_file(path)
	assert_not_null(again)
	assert_eq(again.format, "windsurfing-brain-2", "saved as the format it was read as")
	assert_eq(again.meta["spec"], TacticsObservation.SPEC_VERSION)
	assert_eq(again.obs_names, TacticsObservation.names())
	assert_eq(LearnedSkipper.intent_of(again.forward(_zeros32(89))), 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_a_wrong_format_is_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["format"] = "windsurfing-brain-3"
	_refused(data, "format")
	data.erase("format")
	_refused(data, "format")


func test_a_wrong_action_mode_is_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["meta"]["actions"] = "twa"
	_refused(data, "action mode")
	data["meta"].erase("actions")
	_refused(data, "action mode")


func test_a_wrong_spec_version_is_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["meta"]["spec"] = "slalom-spec-2"
	_refused(data, "spec")
	data["meta"].erase("spec")
	_refused(data, "spec")


func test_a_wrong_observation_name_is_refused_and_the_message_says_which() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["obs_names"][12] = "ocs_early"
	_refused(data, "observation name 12")
	# Two names swapped (right names, wrong order) is as wrong.
	data = TacticsTestBrains.dictionary()
	var names: Array = data["obs_names"]
	var first: Variant = names[3]
	names[3] = names[4]
	names[4] = first
	_refused(data, "observation name 3")


func test_a_wrong_number_of_observation_names_is_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	(data["obs_names"] as Array).pop_back()
	_refused(data, "88 observation names")
	data = TacticsTestBrains.dictionary()
	(data["obs_names"] as Array).append("extra")
	_refused(data, "90 observation names")
	data = TacticsTestBrains.dictionary()
	data.erase("obs_names")
	_refused(data, "0 observation names")


func test_wrong_intent_names_are_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["action_names"][5] = "tack_now"
	_refused(data, "action names")
	data = TacticsTestBrains.dictionary()
	(data["action_names"] as Array).pop_back()
	_refused(data, "action names")
	data = TacticsTestBrains.dictionary()
	data["action_names"] = ["steer", "sheet", "tack"]
	_refused(data, "action names")


func test_a_network_of_the_wrong_size_is_refused() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	for row: Array in data["layers"][0]["w"]:
		row.pop_back()
	_refused(data, "first layer")
	data = TacticsTestBrains.dictionary()
	(data["layers"][1]["w"] as Array).pop_back()
	(data["layers"][1]["b"] as Array).pop_back()
	_refused(data, "last layer")
	data = TacticsTestBrains.dictionary()
	data["layers"] = []
	_refused(data, "no layers")
	data = TacticsTestBrains.dictionary()
	data["obs_scale"] = [1.0, 1.0]
	_refused(data, "obs_scale")


func test_a_network_that_does_not_give_numbers_is_refused_by_the_forward_pass() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["layers"][1]["b"][2] = NAN
	_refused(data, "not finite")


func test_a_start_brain_must_name_who_takes_over() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary(0, {"part": "start", "after_start": "somebody"})
	_refused(data, "after_start")
	var brain: NeuralNet = BrainLoader.from_dict(TacticsTestBrains.dictionary(0, {"part": "start", "after_start": "brain:next_one"}))
	assert_not_null(brain)
	assert_true(BrainLoader.is_start_brain(brain))
	assert_eq(BrainLoader.after_start_of(brain), "brain:next_one")
	var plain: NeuralNet = BrainLoader.from_dict(TacticsTestBrains.dictionary(0, {"part": "start"}))
	assert_eq(BrainLoader.after_start_of(plain), "rule:allrounder", "the default: the all-rounder's rule skipper")


func test_a_brain_2_is_refused_by_the_networks_own_reader_too() -> void:
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["meta"]["spec"] = "slalom-spec-9"
	assert_null(NeuralNet.from_dict(data))
	assert_push_error("refused")


func test_a_missing_or_broken_file_is_refused_without_a_crash() -> void:
	assert_null(BrainLoader.load_file("user://there_is_no_such_brain.json"))
	assert_push_error("no brain file")
	var path: String = "user://test_brain_loader_broken.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("[1, 2, 3]")
	file.close()
	assert_null(BrainLoader.load_file(path))
	assert_push_error("not a brain file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_the_old_brains_load_as_they_did_and_sail_the_old_way() -> void:
	var brain: NeuralNet = BrainLoader.load_file("res://race/brains/s1_best.json")
	assert_not_null(brain)
	assert_eq(brain.format, "windsurfing-brain-1")
	assert_false(BrainLoader.is_intent(brain))
	assert_ne(LearnedSkipper.mode_of(brain), LearnedSkipper.ActionMode.INTENT)
	# A brain-1 file with another name for its format is refused only through the loader; NeuralNet reads on as ever.
	var data: Dictionary = brain.to_dict()
	data["format"] = "something-else"
	assert_null(BrainLoader.from_dict(data))
	assert_push_error("format")
	assert_not_null(NeuralNet.from_dict(data))
	# And the door the game uses for "brain:<name>" gives the same.
	assert_not_null(Skippers.make("brain:s1_best"))


func test_a_start_brain_through_the_game_door_needs_a_successor_that_exists() -> void:
	var skipper: LearnedSkipper = LearnedSkipper.new()
	skipper.brain_name = "hand_made"
	skipper.brain = TacticsTestBrains.brain(0, {"part": "start", "after_start": "rule:allrounder"})
	assert_true(skipper.prepare_successor(), "the all-rounder's sheet exists")
	assert_true(skipper._successor is Skipper)
	var nobody: LearnedSkipper = LearnedSkipper.new()
	nobody.brain_name = "hand_made"
	nobody.brain = TacticsTestBrains.brain(0, {"part": "start", "after_start": "rule:nobody_of_that_name"})
	assert_false(nobody.prepare_successor())
	assert_push_error("no such skipper")
	assert_push_error("No skipper called")
	# Skipped over itself.
	var itself: LearnedSkipper = LearnedSkipper.new()
	itself.brain_name = "hand_made"
	itself.brain = TacticsTestBrains.brain(0, {"part": "start", "after_start": "brain:hand_made"})
	assert_false(itself.prepare_successor())
	assert_push_error("names itself")


func test_a_slalom_brain_decides_twice_a_second_with_or_without_the_note() -> void:
	var skipper: LearnedSkipper = LearnedSkipper.new()
	skipper.brain = TacticsTestBrains.brain(0)
	assert_eq(skipper.decision_ticks, 30)
	var data: Dictionary = TacticsTestBrains.dictionary()
	data["meta"].erase("decision_ticks")
	data["meta"].erase("manoeuvre_gap_s")
	var bare: LearnedSkipper = LearnedSkipper.new()
	bare.brain = BrainLoader.from_dict(data)
	assert_eq(bare.decision_ticks, LearnedSkipper.INTENT_DECISION_TICKS, "30 ticks: 0.5 s")
	assert_eq(bare.manoeuvre_gap_s, 6.0, "and the 6 s between manoeuvres of SPEC 7.3")


func test_a_brain_the_training_worlds_exporter_wrote_is_accepted() -> void:
	# fixtures/exported_start_brain.json: made on 18 December 2026 by `python -m sail_env.windsurf.export_brain
	# --intent 5 --part start -o ...`, the file the fork writes (SPEC 10.1): a tiny network that always says "gybe now".
	var brain: NeuralNet = BrainLoader.load_file("res://tests/unit/fixtures/exported_start_brain.json")
	assert_not_null(brain, "the exporter's file goes through the strict door: %s" % BrainLoader.last_problem)
	if brain == null:
		return
	assert_eq(brain.format, "windsurfing-brain-2")
	assert_eq(brain.obs_names, TacticsObservation.names())
	assert_true(BrainLoader.is_start_brain(brain))
	assert_eq(BrainLoader.after_start_of(brain), "rule:allrounder")
	assert_eq(brain.input_count(), 89)
	assert_eq(brain.output_count(), 8)
	assert_eq(LearnedSkipper.intent_of(brain.forward(_zeros32(89))), TacticsObservation.Intent.GYBE_NOW)
	assert_eq(int(brain.meta["decision_ticks"]), 30)
