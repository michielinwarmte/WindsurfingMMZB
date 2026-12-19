extends GutTest
## The stance switches' home (Documentation/reports/stance/PLAN.md, package P0, step 2; rule 1 of its
## section 5): with every switch of the stance plan off, the game sails bit for bit as at commit 0906d09.
##
## Six short runs, recorded at 0906d09 before StanceCandidate existed: 12, 18 and 24 kt, each sailed once by
## the autopilot (the steering of the dev tools' boards; the race's AI boards steer through a PlayerController with
## AiHands, not the autopilot) and once by the player's controller hands-off (beginner mode, the
## auto-sheet on, no keys), the windsurfer node made and stepped the way the game makes and steps it
## (windsurfer.tscn: its _ready() builds the simulation and its sail(), step_physics() and after_step()
## run every 1/60 s), from rest on a beam reach on the game's open water. Each run gives its final state
## and two sums over every tick; the numbers are compared as their exact bits.
##
## To record them again (only at a commit that is meant to sail as 0906d09): empty RECORDED_AT_0906D09, run
## `tools/test.sh unit -gselect=test_stance_candidate`, and copy the printed lines in.

const DT: float = 1.0 / 60.0
## How long each run sails, seconds from rest.
const RUN_S: float = 8.0
const WINDS_KT: Array[float] = [12.0, 18.0, 24.0]
const PILOTS: Array[String] = ["autopilot", "player"]
## What each number of a run is (the order of _fingerprint()).
const NAMES: PackedStringArray = [
	"time_s", "position.x", "position.y", "position.z", "speed_ms", "heading_deg", "heel_deg", "pitch_deg",
	"rake", "rig_tilt", "rig_lean_deg", "sheet", "lean", "harness_tension_n", "sailor_state",
	"sailor.position.x", "sailor.position.y", "sailor.position.z", "sum of speed_ms over the ticks",
	"sum of heel_deg over the ticks"]

## The six runs at commit 0906d09: each case's numbers (NAMES) as the hex of their 64-bit floats.
const RECORDED_AT_0906D09: Dictionary[String, String] = {
	"12 kt autopilot": "7b88888888082040000000a0e8dbf33f00000040a472c1bf0000008050fc304000000020132f0640fc86c29c1e806640bdc5c94b7c47c6bfb6019a4bd35c134025e13dde3c53d5bf86480d36dc1d7e3ff06055d8804b1640b8e0b2ca2687e13f707714067c68cb3f1f5dfa37060b76400000000000000000000000400352f03f000000e0f421e73f000000c0f368304000700db7090290409aaff0ad8a4976c0",
	"12 kt player": "7b88888888082040000000a006360340000000609addc3bf000000e0eadb304000000060770b0740900934b29f3f6640c9338573702fa03f1724d42c64c70b4011d4fb25c7ccb3bf11d4fb25c7ccb33ffb09155a8ba81c406a69bc618007e13f6c08b78f82cdc83f798bbad6278676400000000000000000000000c02863014000000060aa23e73f00000080ad5e304000f0a1a67101904008a1453e577c71c0",
	"18 kt autopilot": "7b88888888082040000000e0b43e1640000000a08b07c23f00000020c2b14440000000401d0124403b3d69d4d26f654008bae5fcae6101c0cd6c44ed576d014057e9b6b74bebce3faf0148e3b444d3bff3ca41204d562940ad4611acf711eb3f8c527e8276cceb3fd0eb3326b61186400000000000000000000000603f3c1240000000e0bdeee93f000000007b594440009009a70ba3a3408700d34a68258ac0",
	"18 kt player": "7b88888888082040000000c0bec81940000000e0351cba3f0000008006fa4140000000e0159a234099327e6037d5654005058b3e9fd501c0de87c563f14bee3fac87b5ea675ed13fac87b5ea675ed1bf3af46df3a9632740388c33e84728eb3f99cd49c96580e93f4d633663b332864000000000000000000000006077f71540000000005388e73f00000040ed91414000b031742e29a140f94d477fe54485c0",
	"24 kt autopilot": "7b888888880820400000002041981840000000c0e366a03f00000080e1624b40000000e0619429402641a0b89f61654017d5d1bcec27febfbb18b76cf9f6f43fc258f34ddc28d03f5bfe82960c9dd4bf07992f3d4f64274087c88939355ce83f68f4b3446d61eb3f1bd7732c80e38540000000000000000000000060e3641440000000a0a846e53f000000e06bed4a4000601436c6e7a94011ef14ce2f5b8ec0",
	"24 kt player": "7b888888880820400000008023e91b40000000c01bd6973f0000008023b3484000000080776828408b7237c4d1d865405a9847beff4701c063b86d2d6c10f23f1f4a8ee03652cf3f1f4a8ee03652cfbfc0c8ab8f95622940ec1cf07d7e02e83f3ba647fa48cde93f080d434716ce84400000000000000000000000606b0b184000000020abdbe43f00000020783d4840008099207d71a740655925286dc488c0",
}

## More runs, added in package P1 before any of its code (P0's physics reviewer: the six runs above miss the race
## fleet's steering, the port tack and other gear). Recorded at commit fa54a89, whose Game/ sails as 0906d09:
## - "fleet": a board built as RaceRunner builds an AI board (race_runner.gd: its own config copies, stepped by the
##   runner, a PlayerController with AiHands on it), the hands holding TWA 90 as an AI skipper's do
##   (LearnedSkipper.steer_toward_twa), the push 0.75, the sheet left to the controller's auto-sheet;
## - "port": the same beam reach on port tack (heading 0, the wind from the West);
## - "97_5.7": the 97 l slalom board with the 5.7 sail (GearChoice.from_ids, as a persona's gear is built).
## Same fingerprint and the same rule: to record again, empty this table at a commit that sails as 0906d09.
const MORE_CASES: Array[String] = ["18 kt fleet", "18 kt player port", "24 kt player 97_5.7", "24 kt fleet 97_5.7 port"]
const MORE_RECORDED_AT_0906D09: Dictionary[String, String] = {
	"18 kt fleet": "7b88888888082040000000606f2f1540000000204c66b33f000000a044b4414000000040cce122408a773d4c163366401b26789f771e0240cebad80ac38c11409b9269a7c206c93f9b9269a7c206c9bfd2d09cc035c83040c2e6edd9740aeb3fd55d621f37fdec3fd4a80ee490bb8940000000000000000000000000df531140000000400ffce53f000000409166414000b0b38c03d2a0402a3f99ce94356fc0",
	"18 kt player port": "7b888888880820400000000098941b4000000000ef2fc03f000000403a1643c0000000009ede2340bd18e34c21181d407716a0abdc0601403b8a37be88a200409e8cd24dd340d73f9e8cd24dd340d73f162701b5cbf223c09430f94999b8ea3f3eda71749340ecbf5eff5a827799854000000000000000000000004020ad1740000000e00107e93f0000008080c642c00010a3834c3aa240b7a92a0df7238540",
	"24 kt player 97_5.7": "7b888888880820400000004084b31a40000000e056a1b33f00000060fe66444000000000b4f926407d12b6e44aa2654069503b147726febff6934c62b8fcfa3ff982d3d649f7d33ff982d3d649f7d3bf5132845b22102340e7d210881ebde93fcdba6c2b085be93fd91e6e1e34b08440000000000000000000000040fc2217400000004088b6e83f000000c0a409444000d006c7a66da3402b3a6132ce3289c0",
	"24 kt fleet 97_5.7 port": "7b8888888808204000000000f5001740000000a0f077be3f000000c07dbc45c000000040d08f25409b5ac28b140e0240a558208af32f17c0d2630b67e1122240b00de7ae3a78c23fb00de7ae3a78c23f2c395e031ded20c0a25204badc54e73f9a62eed18c7de0bfc2890698ee6182400000000000000000000000a041901440000000c008a7e73f00000000f16945c000301221449aa4406a8433ababab7540",
}
## The fleet's push (stance_probe.gd's --controller=fleet; main.gd's starting push for the player): an estimate of
## a skipper's push.
const FLEET_PUSH: float = 0.75
## How long the rake-first test sails from rest, seconds: long enough for the reach to settle.
const SETTLED_S: float = 20.0


func before_each() -> void:
	for action: String in ["steer_left", "steer_right", "tack", "sheet_in", "sheet_out"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	# The shared switches from the game's file (and this process's command line, which sets none of them).
	StanceCandidate.forget_active()


func after_each() -> void:
	StanceCandidate.forget_active()


## Every board's simulation and controller made in the runs below carries the game file's switches, all off.
func test_with_every_switch_off_the_boards_sail_exactly_as_at_0906d09() -> void:
	var printed: PackedStringArray = PackedStringArray()
	for wind_kt: float in WINDS_KT:
		for pilot: String in PILOTS:
			var key: String = _key(wind_kt, pilot)
			var numbers: PackedFloat64Array = _run(wind_kt, pilot)
			var hex: String = numbers.to_byte_array().hex_encode()
			printed.append("\t\"%s\": \"%s\"," % [key, hex])
			print("%s: %s" % [key, _readable(numbers)])
			if RECORDED_AT_0906D09.is_empty():
				continue
			var recorded: PackedFloat64Array = RECORDED_AT_0906D09[key].hex_decode().to_float64_array()
			assert_eq(hex, RECORDED_AT_0906D09[key], "%s sails exactly as at 0906d09" % key)
			if hex != RECORDED_AT_0906D09[key]:
				print("  recorded: %s" % _readable(recorded))
	if RECORDED_AT_0906D09.is_empty():
		print("RECORDED_AT_0906D09:\n%s" % "\n".join(printed))
		fail_test("the numbers recorded at 0906d09 are not filled in yet")
	# The race fleet's steering, the port tack and the 97 l board with the 5.7 sail (MORE_CASES).
	var more_printed: PackedStringArray = PackedStringArray()
	for key: String in MORE_CASES:
		var numbers: PackedFloat64Array = _run_case(key)
		var hex: String = numbers.to_byte_array().hex_encode()
		more_printed.append("\t\"%s\": \"%s\"," % [key, hex])
		print("%s: %s" % [key, _readable(numbers)])
		if MORE_RECORDED_AT_0906D09.is_empty():
			continue
		assert_eq(hex, MORE_RECORDED_AT_0906D09[key], "%s sails exactly as at 0906d09" % key)
		if hex != MORE_RECORDED_AT_0906D09[key]:
			print("  recorded: %s" % _readable(MORE_RECORDED_AT_0906D09[key].hex_decode().to_float64_array()))
	if MORE_RECORDED_AT_0906D09.is_empty():
		print("MORE_RECORDED_AT_0906D09:\n%s" % "\n".join(more_printed))
		fail_test("the more runs recorded at 0906d09 are not filled in yet")


## The game's file holds every switch off (a bool false, a number at the class's own neutral default), and the
## shared instance made from it has them off too.
func test_the_game_file_has_every_switch_off() -> void:
	var file: StanceCandidate = load(StanceCandidate.FILE) as StanceCandidate
	assert_not_null(file, "Game/config/stance_candidate.tres loads as a StanceCandidate")
	var neutral: StanceCandidate = StanceCandidate.new()
	var fields: int = 0
	for property: Dictionary in neutral.get_property_list():
		if not (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var field: String = property["name"]
		fields += 1
		assert_eq(file.get(field), neutral.get(field), "the file's %s is the class's neutral default" % field)
		if neutral.get(field) is bool:
			assert_false(neutral.get(field) as bool, "the switch %s is off by default" % field)
		assert_eq(StanceCandidate.active().get(field), neutral.get(field), "the shared %s is off" % field)
	assert_gt(fields, 0, "the class has its switches")
	assert_false(file.player_rake_first, "P1's switch is off in the game's file")


## A switch set on the shared instance (as the command line's --stance.player_rake_first=1 sets it) reaches the
## player's board, an AI board made as a race makes one, a simulation made as a training race makes one, and the
## player's controller; each board's copy is its own; with the shared one put back, the next board is off again.
func test_a_switch_on_the_shared_instance_reaches_every_board_and_the_players_controller() -> void:
	var candidate: StanceCandidate = StanceCandidate.new()
	var lines: PackedStringArray = candidate.set_from({"stance.player_rake_first": "1", "sail.max_rake_deg": "40"})
	assert_eq(lines.size(), 1, "only the stance group is read: %s" % str(lines))
	assert_true(candidate.player_rake_first, "--stance.player_rake_first=1 turns the switch on")
	StanceCandidate.use(candidate)
	# The player's board, as main.tscn makes it (its own config copies, no skipper).
	var player: WindsurferNode = _board(true, null)
	assert_true(player.sim.stance_candidate.player_rake_first, "the player's board's simulation has the switch on")
	assert_true(player.controller.stance_candidate.player_rake_first, "the player's controller has the switch on")
	# An AI board as RaceRunner makes one (race_runner.gd, the opponents): its own config copies, a persona's gear
	# (GearChoice.sim_with() makes its simulation again in _ready()), AiHands on its controller.
	var gear: GearChoice = GearChoice.from_ids("pj_new_sealand_slalom_97", "gg_sails_slalom_5_7", "")
	var ai: WindsurferNode = _board(true, gear)
	ai.hands = AiHands.new()
	ai.controller.hands = ai.hands
	assert_true(ai.sim.stance_candidate.player_rake_first, "an AI board on a persona's gear has the switch on")
	assert_true(ai.controller.stance_candidate.player_rake_first, "an AI board's controller has the switch on")
	# A simulation as a training race makes one (race_env.gd: WindsurferSim.create_for(..., own copies)).
	var bare: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), true, true)
	assert_true(bare.stance_candidate.player_rake_first, "a simulation made by create_for() has the switch on")
	# Each its own copy: boards on threads share no object.
	assert_ne(player.sim.stance_candidate, candidate, "the board's copy is its own, not the shared instance")
	assert_ne(player.sim.stance_candidate, ai.sim.stance_candidate, "two boards do not share their copy")
	assert_ne(player.sim.stance_candidate, player.controller.stance_candidate, "the simulation and the controller do not share it")
	# The game's file again: a board made now has the switch off.
	StanceCandidate.forget_active()
	assert_false(WindsurferSim.create_default().stance_candidate.player_rake_first, "with the file's switches the board is off")
	assert_false(PlayerController.new().stance_candidate.player_rake_first, "with the file's switches the controller is off")


## The command line's words: --stance.<field>=<n> is the group StanceCandidate reads, other groups are left to
## PhysicsOverrides; PhysicsOverrides knows the group too and sets one board's own copy only.
func test_the_stance_group_of_the_command_line() -> void:
	var options: Dictionary[String, String] = {"stance.player_rake_first": "1", "sailor.mass_kg": "80", "wind": "18"}
	var picked: Dictionary[String, String] = PhysicsOverrides.pick(options)
	assert_true(picked.has("stance.player_rake_first"), "PhysicsOverrides picks the stance group")
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	var other: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	var set_lines: PackedStringArray = PhysicsOverrides.apply(sim, {"stance.player_rake_first": "1"})
	assert_eq(set_lines.size(), 1, "one line for the one switch: %s" % str(set_lines))
	assert_true(sim.stance_candidate.player_rake_first, "PhysicsOverrides sets this board's own copy")
	assert_false(other.stance_candidate.player_rake_first, "and no other board's")
	assert_false(StanceCandidate.active().player_rake_first, "nor the shared instance")
	var shared_lines: PackedStringArray = StanceCandidate.apply_options(options)
	assert_eq(shared_lines.size(), 1, "apply_options() sets the shared instance's stance switches only")
	assert_true(StanceCandidate.active().player_rake_first, "apply_options() turns the shared switch on")
	assert_true(WindsurferSim.create_default().stance_candidate.player_rake_first, "a board made afterwards has it on")


## Package P1: with player_rake_first on, the PlayerController's course hold leaves the rig's windward lean to the body
## (the rig tilted little), on the player's board and on a board of the race fleet (AiHands, the same helm), on
## starboard and port tack; the steady helm goes into the rake instead. Half the share gives about half the tilt.
## SETTLED_S from rest: the 8 s of the bit-for-bit runs are the getting-going, not the settled reach.
func test_rake_first_leans_the_rig_with_the_body_on_the_players_and_the_fleets_board() -> void:
	var cases: Array[String] = ["18 kt player", "18 kt fleet", "18 kt player port"]
	var off: Dictionary[String, PackedFloat64Array] = {}
	for key: String in cases:
		off[key] = _run_case(key, SETTLED_S)
	var candidate: StanceCandidate = StanceCandidate.new()
	candidate.player_rake_first = true
	StanceCandidate.use(candidate)
	for key: String in cases:
		var on: PackedFloat64Array = _run_case(key, SETTLED_S)
		var tack: float = -1.0 if key.ends_with("port") else 1.0
		# NAMES: rake 8, rig_tilt 9, rig_lean_deg 10 (positive to windward on starboard tack).
		print("%s: off rake %.3f tilt %.3f lean %.1f deg; on rake %.3f tilt %.3f lean %.1f deg" % [key, off[key][8], off[key][9], off[key][10] * tack, on[8], on[9], on[10] * tack])
		assert_lt(absf(on[9]), 0.5 * absf(off[key][9]), "%s: the rig is tilted less than half as much" % key)
		assert_gt(on[10] * tack, off[key][10] * tack + 4.0, "%s: the rig leans at least 4 degrees further to windward" % key)
		assert_gt(on[8], off[key][8], "%s: the rake carries the steady helm" % key)
	candidate.player_rake_first_share = 0.5
	var half: PackedFloat64Array = _run_case("18 kt player", SETTLED_S)
	var full: PackedFloat64Array = off["18 kt player"]
	print("18 kt player, share 0.5: rake %.3f tilt %.3f lean %.1f deg" % [half[8], half[9], half[10]])
	assert_between(half[10], full[10], full[10] + 20.0, "share 0.5: the lean between off and full")


## A windsurfer node as the game makes one, ready (its simulation built in _ready()), not stepped by itself.
func _board(own_copies: bool, gear: GearChoice) -> WindsurferNode:
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = false
	node.own_config_copies = own_copies
	node.gear = gear
	add_child_autofree(node)
	node.set_physics_process(false)
	return node


## One run: a windsurfer node as the game makes it, sailed from rest for RUN_S on a beam reach (starboard tack,
## the wind from the West), by the autopilot or by the player's controller with no keys pressed.
func _run(wind_kt: float, pilot: String, port: bool = false, gear: GearChoice = null, run_s: float = RUN_S) -> PackedFloat64Array:
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = false
	node.start_heading_deg = 0.0 if port else 180.0
	node.autopilot_twa_deg = 90.0
	node.use_autopilot = pilot == "autopilot"
	var hands: AiHands = null
	if pilot == "fleet":
		# As RaceRunner builds an AI board: its own config copies, stepped by the runner, AiHands on the controller.
		node.stepped_by_runner = true
		node.own_config_copies = true
	node.gear = gear
	add_child_autofree(node)
	node.set_physics_process(false)
	if pilot == "fleet":
		hands = AiHands.new()
		hands.push = FLEET_PUSH
		node.hands = hands
		node.controller.hands = hands
	var tack: float = -1.0 if port else 1.0
	var sim: WindsurferSim = node.sim
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	node.reset()
	var speed_sum: float = 0.0
	var heel_sum: float = 0.0
	while node.sim.time_s < run_s:
		if hands != null:
			hands.steer = LearnedSkipper.steer_toward_twa(node.sim.telemetry.twa_deg, tack, 90.0)
		node.sail(DT)
		node.step_physics(DT)
		node.after_step()
		speed_sum += node.sim.telemetry.speed_ms
		heel_sum += node.sim.telemetry.heel_deg
	return _fingerprint(node.sim, speed_sum, heel_sum)


## One of MORE_CASES: "<wind> kt <pilot>[ <gear>][ port]", the gear "97_5.7" the 97 l slalom board with the 5.7 sail.
func _run_case(key: String, run_s: float = RUN_S) -> PackedFloat64Array:
	var words: PackedStringArray = key.split(" ")
	var gear: GearChoice = null
	if words.has("97_5.7"):
		gear = GearChoice.from_ids("pj_new_sealand_slalom_97", "gg_sails_slalom_5_7", "")
	return _run(float(words[0]), words[2], words.has("port"), gear, run_s)


static func _fingerprint(sim: WindsurferSim, speed_sum: float, heel_sum: float) -> PackedFloat64Array:
	var t: Telemetry = sim.telemetry
	return PackedFloat64Array([
		sim.time_s, t.position.x, t.position.y, t.position.z, t.speed_ms, t.heading_deg, t.heel_deg, t.pitch_deg,
		t.rake, t.rig_tilt, t.rig_lean_deg, t.sheet, sim.lean, sim.harness_tension_n, float(sim.sailor_state),
		sim.sailor.position.x, sim.sailor.position.y, sim.sailor.position.z, speed_sum, heel_sum])


static func _key(wind_kt: float, pilot: String) -> String:
	return "%d kt %s" % [int(wind_kt), pilot]


static func _readable(numbers: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for i: int in numbers.size():
		parts.append("%s %.6f" % [NAMES[i], numbers[i]])
	return ", ".join(parts)
