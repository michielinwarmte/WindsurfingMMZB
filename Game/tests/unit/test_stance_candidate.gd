extends GutTest
## The stance switches' home (Documentation/reports/stance/PLAN.md, package P0, step 2; rule 1 of its
## section 5): with every switch of the stance plan off, the game sails bit for bit as at commit 0906d09.
##
## Six short runs, recorded at 0906d09 before StanceCandidate existed: 12, 18 and 24 kt, each sailed once by
## the autopilot (the AI boards' steering) and once by the player's controller hands-off (beginner mode, the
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


func before_each() -> void:
	for action: String in ["steer_left", "steer_right", "tack", "sheet_in", "sheet_out"]:
		if InputMap.has_action(action):
			Input.action_release(action)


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


## One run: a windsurfer node as the game makes it, sailed from rest for RUN_S on a beam reach (starboard tack,
## the wind from the West), by the autopilot or by the player's controller with no keys pressed.
func _run(wind_kt: float, pilot: String) -> PackedFloat64Array:
	var node: WindsurferNode = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	node.effects_wanted = false
	node.detailed_sailor = false
	node.start_heading_deg = 180.0
	node.autopilot_twa_deg = 90.0
	node.use_autopilot = pilot == "autopilot"
	add_child_autofree(node)
	node.set_physics_process(false)
	var sim: WindsurferSim = node.sim
	sim.wind_config = sim.wind_config.duplicate()
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	node.reset()
	var speed_sum: float = 0.0
	var heel_sum: float = 0.0
	while node.sim.time_s < RUN_S:
		node.sail(DT)
		node.step_physics(DT)
		node.after_step()
		speed_sum += node.sim.telemetry.speed_ms
		heel_sum += node.sim.telemetry.heel_deg
	return _fingerprint(node.sim, speed_sum, heel_sum)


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
