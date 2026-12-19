extends GutTest
## The load view (graphics overhaul R2.4): the F3 arrows of the sailor's forces beside the board's,
## the read-out, and the strip sail's tufts at the leech. Each arrow's length and direction against
## its field, on both tacks.

const WINDSURFER_SCENE: PackedScene = preload("res://windsurfer/windsurfer.tscn")
const MPN: float = ForceArrows.METRES_PER_NEWTON


## A windsurfer on starboard (heading 180, the wind from the West) or port tack (heading 0), its own
## copies of the configs (a test may change them), sailed a second with the autopilot's sheet.
func _sailing(heading_deg: float, strips: bool = false) -> WindsurferNode:
	var windsurfer: WindsurferNode = WINDSURFER_SCENE.instantiate() as WindsurferNode
	windsurfer.start_heading_deg = heading_deg
	windsurfer.own_config_copies = true
	add_child_autofree(windsurfer)
	if strips:
		windsurfer.sim.sail_config.strip_sail = true
		windsurfer.sim.sail.copy_config()
	windsurfer.controls.sheet = 0.8
	for i: int in 90:
		windsurfer.sim.step(1.0 / 60.0, windsurfer.controls)
	var effects: WindsurferEffects = windsurfer.get_node("Effects") as WindsurferEffects
	effects.set_forces_visible(true)
	(windsurfer.get_node("Rig") as RigVisuals).shape_sail(windsurfer.sim.sail, windsurfer.sim.time_s)
	effects.update(windsurfer.sim)
	return windsurfer


func test_each_sailor_arrow_is_its_field() -> void:
	for heading: float in [180.0, 0.0]:
		var windsurfer: WindsurferNode = _sailing(heading)
		var sim: WindsurferSim = windsurfer.sim
		var arrows: ForceArrows = (windsurfer.get_node("Effects") as WindsurferEffects).force_arrows()
		assert_gt(sim.hand_force_world.length(), 20.0, "The sail pulls (heading %.0f)" % heading)
		var hands: Vector3 = sim.body.point_world(sim.hand_grip_body)
		var expected: Dictionary[String, Array] = {
			"hands": [hands, sim.hand_force_world],
			"harness": [sim.sailor.position, WindsurferEffects.harness_line_force(hands, sim.sailor.position, sim.harness_tension_n)],
			"legs": [sim.body.point_world(sim.feet_body), sim.leg_force_world],
			"mast foot": [sim.rig.foot_world, sim.mast_foot_force_world],
		}
		for force_name: String in expected:
			var at: Vector3 = expected[force_name][0]
			var force: Vector3 = expected[force_name][1]
			var drawn: Vector3 = arrows.arrow_vector(force_name)
			assert_almost_eq(drawn.distance_to(force * MPN), 0.0, 1e-5, "%s: the field at 1 m per 500 N (heading %.0f)" % [force_name, heading])
			if drawn.length() > 0.02:
				var foot: Vector3 = arrows.arrow_tip(force_name) - drawn
				assert_almost_eq(foot.distance_to(at), 0.0, 2e-3, "%s: drawn from where it acts (heading %.0f)" % [force_name, heading])
		# The harness line pulls the sailor toward the boom's grip, by its tension.
		var line: Vector3 = arrows.arrow_vector("harness")
		assert_almost_eq(line.length(), sim.harness_tension_n * MPN, 1e-6, "The tension's size")
		if line.length() > 0.0:
			assert_gt(line.normalized().dot((hands - sim.sailor.position).normalized()), 0.999, "Along the line to the grip")
		# The rig's pull on the sailor points to the sail's side (the boom's), on either tack.
		assert_eq(signf(SimMath.to_body(sim.body.basis, sim.hand_force_world).x), float(sim.sail.sail_side),
			"The hands are pulled to the sail's side (heading %.0f)" % heading)
		# The mast foot takes what the hands do not: across and along, the sail's force less the hands'
		# (the rig's weight is straight down).
		var level: Vector3 = sim.sail.force_world - sim.hand_force_world - sim.mast_foot_force_world
		assert_almost_eq(Vector2(level.x, level.z).length(), 0.0, 1e-3, "The rig's balance (heading %.0f)" % heading)


func test_the_legend_names_every_arrow_and_the_readout_the_trim_bounce_and_rig() -> void:
	var windsurfer: WindsurferNode = _sailing(180.0)
	var arrows: ForceArrows = (windsurfer.get_node("Effects") as WindsurferEffects).force_arrows()
	var names: Array[String] = []
	for entry: Array in ForceArrows.FORCES:
		names.append(entry[0])
	for force_name: String in ["sail", "fin", "buoyancy", "planing", "drag", "weight", "hands", "harness", "legs", "mast foot"]:
		assert_has(names, force_name, "In the legend: %s" % force_name)
	var text: String = arrows.readout_text()
	var sim: WindsurferSim = windsurfer.sim
	assert_string_contains(text, "trim %.1f deg" % sim.hull.trim_deg)
	assert_string_contains(text, "felt bounce %.0f deg/s" % sim.felt_bounce_dps)
	var rig: RigVisuals = windsurfer.get_node("Rig") as RigVisuals
	assert_string_contains(text, "head twist %.1f deg" % rad_to_deg(rig.cloth_value("twist_head_rad")))
	assert_string_contains(text, "leech slack %.2f" % rig.cloth_value("leech_slack"))
	assert_string_contains(text, "masthead %.2f m" % absf(rig.cloth_value("mast_bend_across_m")))


func test_a_tuft_streams_attached_and_flaps_let_go() -> void:
	var stream: Vector3 = Vector3(0.3, 0.0, 1.0).normalized()
	for phase: float in [0.0, 1.0, 2.5]:
		assert_almost_eq(ForceArrows.tuft_direction(stream, 1.0, phase).distance_to(stream), 0.0, 1e-6, "Attached: along the flow")
	var flapped: Vector3 = ForceArrows.tuft_direction(stream, 0.0, PI / 2.0)
	assert_almost_eq(flapped.angle_to(stream), ForceArrows.TUFT_FLAP_RAD, 1e-4, "Let go: swung by the full flap")
	assert_almost_eq(ForceArrows.tuft_direction(stream, 0.5, PI / 2.0).angle_to(stream), 0.5 * ForceArrows.TUFT_FLAP_RAD, 1e-4, "Half let go, half the swing")


func test_tufts_sit_on_the_leech_with_the_strips_on_only() -> void:
	for heading: float in [180.0, 0.0]:
		var plain: WindsurferNode = _sailing(heading)
		var plain_arrows: ForceArrows = (plain.get_node("Effects") as WindsurferEffects).force_arrows()
		assert_eq(plain_arrows.tuft_lines().size(), 0, "No strips, no tufts")
		var windsurfer: WindsurferNode = _sailing(heading, true)
		var arrows: ForceArrows = (windsurfer.get_node("Effects") as WindsurferEffects).force_arrows()
		var count: int = windsurfer.sim.sail_config.strip_count
		var lines: PackedVector3Array = arrows.tuft_lines()
		assert_eq(lines.size(), 2 * count, "A tuft per strip (heading %.0f)" % heading)
		# Each root on the drawn leech: behind the mast by most of the chord at its height, and in order
		# up the sail.
		var rig: RigVisuals = windsurfer.get_node("Rig") as RigVisuals
		var mast_foot: Vector3 = rig.global_transform * windsurfer.sim.sail_config.mast_foot_local
		for i: int in count:
			var root: Vector3 = lines[2 * i]
			assert_almost_eq((lines[2 * i + 1] - root).length(), ForceArrows.TUFT_LENGTH_M, 1e-4, "Its length")
			if i > 0:
				assert_gt(root.y, lines[2 * i - 2].y, "Up the leech in order")
			assert_gt(Vector2(root.x - mast_foot.x, root.z - mast_foot.z).length(), 0.5, "Out at the leech, not at the mast")
		# The tuft at the leech streams aft of the leech, away from the mast.
		var mid: int = count / 2
		var out: Vector3 = lines[2 * mid] - mast_foot
		out.y = 0.0
		var along: Vector3 = lines[2 * mid + 1] - lines[2 * mid]
		along.y = 0.0
		assert_gt(along.normalized().dot(out.normalized()), 0.5, "Streaming on away from the mast (heading %.0f)" % heading)


## Wave 3, point 4: the red streamer at the masthead shows only in the F3 view (a slalom race sail
## carries none), and there it hangs from the drawn masthead (the mast bent back and to leeward), not
## from the physics' straight mast's top, which lies most of a metre ahead of it: so it no longer
## floats loose above the head. Both tacks.
func test_the_masthead_streamer_is_on_the_drawn_masthead_in_the_f3_view_only() -> void:
	for heading: float in [180.0, 0.0]:
		var windsurfer: WindsurferNode = _sailing(heading)
		var effects: WindsurferEffects = windsurfer.get_node("Effects") as WindsurferEffects
		var rig: RigVisuals = windsurfer.get_node("Rig") as RigVisuals
		var telltale: Telltale = effects.telltale()
		assert_true(telltale.visible, "Shown with the force view (heading %.0f)" % heading)
		var drawn: Vector3 = rig.global_transform * rig.masthead_point()
		assert_almost_eq(telltale.global_position.distance_to(drawn), 0.0, 0.01, "On the drawn masthead (heading %.0f)" % heading)
		var sim: WindsurferSim = windsurfer.sim
		var straight: Vector3 = sim.rig.foot_world + sim.rig.basis * sim.sail.mast_direction() * sim.sail_config.mast_m
		assert_gt(straight.distance_to(drawn), 0.5, "The physics' straight mast's top is far from the drawn one (heading %.0f)" % heading)
		effects.set_forces_visible(false)
		assert_false(telltale.visible, "Hidden in the game's own view (heading %.0f)" % heading)
		effects.update(sim)
		assert_false(telltale.visible, "and stays hidden (heading %.0f)" % heading)
