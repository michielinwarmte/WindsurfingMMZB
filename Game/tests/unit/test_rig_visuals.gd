extends GutTest
## The equipment's 3D models (res://assets/models/, built by tools/blender/build_rig_models.py)
## and RigVisuals, which poses them: each model has the size, place and orientation of the
## configured equipment, the rig poses where the simulation says without errors, and the
## sail's belly goes to the leeward side.

const BOARD_PATH: String = "res://assets/models/board.glb"
const FIN_PATH: String = "res://assets/models/fin.glb"
const MAST_PATH: String = "res://assets/models/mast.glb"
const SAIL_PATH: String = "res://assets/models/sail.glb"
const BOOM_PATH: String = "res://assets/models/boom.glb"

# The configs the models are built from (build_rig_models.py reads the defaults). The models
# were rebuilt for the JP SL 72 and the 8.0 in PH16 step 17, on Max's PC with Blender.
var board_config: BoardConfig = preload("res://config/board_default.tres")
var sail_config: SailConfig = preload("res://config/sail_default.tres")
var fin_config: FinConfig = preload("res://config/fin_default.tres")
var sailor_config: SailorConfig = preload("res://config/sailor_default.tres")


# --- The models --------------------------------------------------------------------------

func test_board_has_the_configured_size() -> void:
	var box: AABB = _bounds(_points(BOARD_PATH, "Hull"))
	assert_almost_eq(box.size.z, board_config.length_m, 0.03, "Length along z")
	assert_almost_eq(box.size.x, board_config.width_m, 0.02, "Width along x")
	assert_almost_eq(box.position.y, -0.5 * board_config.thickness_m, 0.005, "The bottom")
	# In the middle, not the highest point: a scoop rocker lifts the nose's deck above it, and
	# already lifts the bottom under the middle (1 cm on the JP SL 72).
	var middle: float = 0.5 * board_config.length_m
	var deck_middle: float = -0.5 * board_config.thickness_m + board_config.bottom_rise_m(middle) + board_config.thickness_at(middle)
	assert_almost_eq(_highest_y(_points(BOARD_PATH, "Hull"), -0.02, 0.02), deck_middle, 0.005, "The deck in the middle")
	assert_almost_eq(box.get_center().z, 0.0, 0.01, "Centred on the board's origin")


func test_board_points_its_bow_to_minus_z() -> void:
	var hull: PackedVector3Array = _points(BOARD_PATH, "Hull")
	var half: float = 0.5 * board_config.length_m
	# The nose rocker lifts the bottom near the bow; the tail is squared off (a slalom tail is
	# narrow, but it ends in a transom), the nose closes to a point.
	assert_gt(_lowest_y(hull, -half, -half + 0.3), _lowest_y(hull, half - 0.3, half) + 0.03, "The nose (at -z) rises")
	assert_gt(_widest_x(hull, half - 0.005, half), 0.05, "The tail (at +z) ends in a transom, at least 10 cm wide")
	assert_lt(_widest_x(hull, -half, -half + 0.005), 0.04, "The nose (at -z) closes to a point, under 8 cm wide over its last 5 mm")


func test_footstraps_stand_where_they_are_configured() -> void:
	# Max's Patrik 115 (BoardConfig): the middle of each back strap over the fin box's front
	# screw, the front straps 0.59 m ahead; 0.15 and 0.25 m out from the centreline.
	assert_eq(board_config.back_strap_from_tail_m, board_config.fin_box_front_screw_from_tail_m, "The back straps' middle over the fin box's front screw")
	var straps: PackedVector3Array = _points(BOARD_PATH, "Footstraps")
	var half: float = 0.5 * board_config.length_m
	var middle_z: float = half - 0.5 * (board_config.back_strap_from_tail_m + board_config.front_strap_from_tail_m)
	for strap: Array in [[1.0, board_config.back_strap_from_tail_m, board_config.back_strap_out_m],
			[-1.0, board_config.back_strap_from_tail_m, board_config.back_strap_out_m],
			[1.0, board_config.front_strap_from_tail_m, board_config.front_strap_out_m],
			[-1.0, board_config.front_strap_from_tail_m, board_config.front_strap_out_m]]:
		var back: bool = strap[1] == board_config.back_strap_from_tail_m
		var mine: PackedVector3Array = PackedVector3Array()
		for p: Vector3 in straps:
			if signf(p.x) == strap[0] and (p.z > middle_z) == back:
				mine.append(p)
		var box: AABB = _bounds(mine)
		var centre: Vector3 = box.get_center()
		assert_almost_eq(half - centre.z, strap[1], 0.01, "A strap's middle %.3f m from the tail" % strap[1])
		assert_almost_eq(absf(centre.x), strap[2], 0.01, "and %.2f m out" % strap[2])


func test_deck_is_at_the_mast_foot_height() -> void:
	var foot: Vector3 = sail_config.mast_foot_local
	var deck_y: float = _highest_y(_points(BOARD_PATH, "Hull"), foot.z - 0.03, foot.z + 0.03)
	assert_almost_eq(deck_y, foot.y, 0.003, "The mast foot stands on the deck")


func test_fin_hangs_down_with_its_leading_edge_forward() -> void:
	var fin: PackedVector3Array = _points(FIN_PATH)
	var box: AABB = _bounds(fin)
	assert_almost_eq(-box.position.y, fin_config.span_m, 0.01, "Span below the root")
	assert_lt(box.end.y, 0.03, "Only a little of the root goes up into the board")
	# A swept fin: the tip's leading edge is behind the root's (aft is +z).
	var root_front: float = _front_z(fin, -0.02, 0.1)
	var tip_front: float = _front_z(fin, -fin_config.span_m, -fin_config.span_m + 0.04)
	assert_gt(tip_front, root_front + 0.05, "The fin sweeps back")
	assert_lt(box.size.x, 0.03, "A thin foil")


func test_mast_runs_up_from_the_foot() -> void:
	var box: AABB = _bounds(_points(MAST_PATH))
	assert_almost_eq(box.position.y, 0.0, 0.005, "The joint starts at the mast foot")
	assert_almost_eq(box.end.y, sail_config.mast_m, 0.01, "Mast length")
	assert_lt(box.size.x, 0.1, "Thin")
	assert_lt(box.size.z, 0.1, "Thin")


func test_sail_spans_the_luff_and_reaches_the_clew_at_the_boom() -> void:
	var cloth: PackedVector3Array = _points(SAIL_PATH, "SailCloth", "sail_cloth")
	var box: AABB = _bounds(cloth)
	assert_between(box.end.y, sail_config.mast_m - 0.1, sail_config.mast_m, "The head near the mast top")
	assert_lt(box.position.y, 0.3, "The foot comes down near the deck")
	assert_almost_eq(box.size.z, 0.0, 0.001, "Flat: the shader bends it")
	var clew: Vector3 = Vector3(sail_config.boom_m, sail_config.boom_height_m, 0.0)
	assert_lt(_nearest_distance(cloth, clew), 0.01, "A corner of the cloth at the clew")
	# The roach the battens hold out may reach a little behind the clew (the 8.0's, after its
	# foot is down to the deck: about 0.08 m; build_rig_models.py, FOOT_DEPTH and ROACH).
	assert_almost_eq(box.end.x, sail_config.boom_m, 0.1, "Nothing much behind the clew")


func test_sail_has_about_the_configured_area() -> void:
	var area_m2: float = _surface_area(SAIL_PATH, "SailCloth", ["sail_cloth", "sail_window"])
	assert_almost_eq(area_m2, sail_config.area_m2, 0.1 * sail_config.area_m2, "Sail area")


func test_sail_has_the_surfaces_and_chords_the_shader_needs() -> void:
	var mesh: Mesh = _mesh(SAIL_PATH, "SailCloth")
	var names: Array[String] = []
	for surface: int in mesh.get_surface_count():
		names.append(mesh.surface_get_material(surface).resource_name)
	assert_has(names, "sail_cloth")
	assert_has(names, "sail_window")
	assert_has(names, "sail_sleeve")
	# UV2.x holds each batten line's chord: at the clew, the boom's length.
	var arrays: Array = mesh.surface_get_arrays(names.find("sail_cloth"))
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	assert_eq(uv2.size(), vertices.size(), "Every vertex has a chord")
	var clew_index: int = _nearest_index(vertices, Vector3(sail_config.boom_m, sail_config.boom_height_m, 0.0))
	assert_almost_eq(uv2[clew_index].x, sail_config.boom_m, 0.02, "The chord at the boom")


## The luff sleeve is a wing's nose (graphics overhaul wave 3, track R, point 1): round round the
## mast, about 10 cm thick and a hand and a half to two hands deep at the boom (build_rig_models.py
## sleeve_section), narrower toward the head, its nose ahead of the mast. The default sail and a
## brand sail (both from the same builder).
func test_the_sleeve_is_wide_and_round_at_the_boom_and_narrows_to_the_head() -> void:
	var brand: SailConfig = (load("res://gear/sails/point9_slalom_7_8.tres") as GearItem).config as SailConfig
	var sails: Dictionary[String, float] = {
		SAIL_PATH: sail_config.boom_height_m, "res://assets/models/gear/point9/point9_slalom_7_8.glb": brand.boom_height_m,
	}
	for path: String in sails:
		var sleeve: PackedVector3Array = _points(path, "SailCloth", "sail_sleeve")
		var boom_y: float = sails[path]
		var top_y: float = _bounds(sleeve).end.y
		var low: AABB = _bounds(_points_between(sleeve, boom_y - 0.08, boom_y + 0.08))
		var high: AABB = _bounds(_points_between(sleeve, top_y - 0.55, top_y - 0.35))
		assert_between(low.size.z, 0.085, 0.12, "%s: about 10 cm thick at the boom" % path)
		assert_between(low.end.x - low.position.x, 0.15, 0.32, "%s: a hand and a half to two hands (and more) deep at the boom" % path)
		assert_lt(low.position.x, -0.0245, "%s: its nose is ahead of the mast's front" % path)
		assert_lt(high.size.z, 0.75 * low.size.z, "%s: thinner toward the head" % path)
		assert_lt(high.end.x, low.end.x, "%s: and shallower" % path)
		# Round: at the mast's centre (x = 0) it is still at least 80 % of its greatest thickness.
		var at_mast: float = 0.0
		for p: Vector3 in _points_between(sleeve, boom_y - 0.08, boom_y + 0.08):
			if absf(p.x) < 0.012:
				at_mast = maxf(at_mast, absf(p.z))
		assert_gt(2.0 * at_mast, 0.8 * low.size.z, "%s: round at the mast, not a thin tube with a fin" % path)


func _points_between(points: PackedVector3Array, y_from: float, y_to: float) -> PackedVector3Array:
	var result: PackedVector3Array = PackedVector3Array()
	for p: Vector3 in points:
		if p.y >= y_from and p.y <= y_to:
			result.append(p)
	return result


func test_boom_reaches_from_the_mast_to_the_clew() -> void:
	var box: AABB = _bounds(_points(BOOM_PATH))
	assert_between(box.position.x, -0.25, -0.1, "The boom head in front of the mast")
	assert_gt(box.end.x, sail_config.boom_m + 0.1, "The tail end behind the clew")
	assert_between(box.end.z, 0.25, 0.31, "A wishbone 0.5 to 0.6 m wide")
	assert_almost_eq(box.position.z, -box.end.z, 0.001, "Symmetric")


func test_boom_arm_width_at_the_grip_matches_rig_visuals() -> void:
	var grip: PackedVector3Array = _points(BOOM_PATH, "Boom", "boom_grip")
	var widest: float = 0.0
	for p: Vector3 in grip:
		if absf(p.x - sailor_config.hand_grip_m) < 0.02:
			widest = maxf(widest, absf(p.z))
	assert_almost_eq(widest, RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M + 0.0165, 0.01, "Arm centre plus the grip's radius")


func test_harness_lines_hang_under_the_grip() -> void:
	var hose: AABB = _bounds(_points(BOOM_PATH, "Boom", "harness_hose"))
	assert_lt(hose.position.y, -0.2, "They hang down")
	assert_almost_eq(hose.get_center().x, sailor_config.hand_grip_m, 0.05, "Centred on the hands")


# --- Posing the rig ----------------------------------------------------------------------

func test_board_and_fin_sit_in_board_axes() -> void:
	var rig: RigVisuals = _rig()
	assert_eq((rig.get_node("Board") as Node3D).transform, Transform3D.IDENTITY)
	assert_eq((rig.get_node("Fin") as Node3D).position, fin_config.root_local)


func test_rig_poses_where_the_simulation_says() -> void:
	var rig: RigVisuals = _rig()
	var foot: Vector3 = sail_config.mast_foot_local
	for pose: Array[Vector3] in _poses():
		var mast_dir: Vector3 = pose[0]
		var boom_dir: Vector3 = pose[1]
		rig.pose_sailing(mast_dir, boom_dir)
		var sail: Node3D = rig.get_node("Sail") as Node3D
		var boom: Node3D = rig.get_node("Sail/Boom") as Node3D
		var mast: Node3D = rig.get_node("Mast") as Node3D
		assert_true(sail.transform.is_finite() and mast.transform.is_finite(), "No NaN")
		var clew: Vector3 = sail.transform * Vector3(sail_config.boom_m, sail_config.boom_height_m, 0.0)
		var expected_clew: Vector3 = foot + mast_dir * sail_config.boom_height_m + boom_dir * sail_config.boom_m
		assert_almost_eq(clew, expected_clew, Vector3.ONE * 1e-4, "The clew at the boom's end")
		var boom_head: Vector3 = (sail.transform * boom.transform).origin
		assert_almost_eq(boom_head, foot + mast_dir * sail_config.boom_height_m, Vector3.ONE * 1e-4, "The boom on the mast")
		var mast_top: Vector3 = mast.transform * Vector3(0.0, sail_config.mast_m, 0.0)
		assert_almost_eq(mast_top, foot + mast_dir * sail_config.mast_m, Vector3.ONE * 1e-4, "The mast along mast_dir")


func test_belly_bulges_to_the_side_the_boom_is_on() -> void:
	var rig: RigVisuals = _rig()
	for sail_side: int in [-1, 1]:
		var boom_dir: Vector3 = Vector3(sail_side * sin(deg_to_rad(20.0)), 0.0, cos(deg_to_rad(20.0)))
		rig.pose_sailing(Vector3.UP, boom_dir)
		var sail_z: Vector3 = (rig.get_node("Sail") as Node3D).transform.basis.z
		var belly: Vector3 = sail_z * RigVisuals.belly_side_for(sail_side, false)
		assert_eq(signf(belly.x), float(sail_side), "Leeward: the boom's side (sail side %d)" % sail_side)
		var backwinded: Vector3 = sail_z * RigVisuals.belly_side_for(sail_side, true)
		assert_eq(signf(backwinded.x), -float(sail_side), "Backwinded: pushed inside out")


func test_shape_sail_follows_the_simulation() -> void:
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.sail_side = 1
	_set_alpha(sail, 15.0)
	sail.aws_ms = 9.0
	sail.lift_n = 600.0
	rig.shape_sail(sail, 0.0)
	assert_eq(rig.cloth_value("belly_side"), -1.0, "Starts on the leeward side at once")
	assert_almost_eq(rig.cloth_value("flutter"), 0.0, 1e-6, "No flutter at 15 degrees")
	var load_pa: float = 0.5 * RigVisuals.STANDARD_AIR_KG_M3 * 81.0 * RigVisuals.sail_load(sail.cl, sail.cd)
	assert_almost_eq(rig.cloth_value("camber"), RigVisuals.drawn_camber(sail_config) * RigFlex.belly_depth_for(load_pa), 1e-6, "Full belly, a little deeper with the load (R2.1)")
	var steady_head: float = RigFlex.steady_top_twist_rad(sail_config, 9.0, deg_to_rad(15.0), RigVisuals.STANDARD_AIR_KG_M3) * RigFlex.head_share(sail_config)
	assert_almost_eq(rig.cloth_value("twist_head_rad"), steady_head, 1e-6, "The strip sail's steady twist, at once on the first tick")
	assert_lt(rig.cloth_value("mast_bend_across_m"), -0.1, "The mast bends to leeward with the belly, past its set")
	assert_gt(rig.cloth_value("mast_bend_aft_m"), 0.0, "The masthead falls back")
	# Luffing: the flutter builds up and the belly goes slack.
	_set_alpha(sail, 0.0)
	for i: int in 30:
		rig.shape_sail(sail, 0.1 * (i + 1))
	assert_almost_eq(rig.cloth_value("flutter"), 1.0, 1e-6, "Luffing hard")
	assert_lt(rig.cloth_value("camber"), 0.5 * RigVisuals.drawn_camber(sail_config), "Slack")
	# The sail goes over: the belly crosses smoothly, not in one tick.
	sail.sail_side = -1
	rig.shape_sail(sail, 3.1)
	assert_between(rig.cloth_value("belly_side"), -1.0, 0.99, "Still on its way")
	for i: int in 10:
		rig.shape_sail(sail, 3.2 + 0.1 * i)
	assert_eq(rig.cloth_value("belly_side"), 1.0, "On the new leeward side")


func test_windward_arm_is_on_the_side_the_wind_comes_from() -> void:
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	var time_s: float = 0.0
	for sail_side: int in [-1, 1]:
		sail.sail_side = sail_side
		var boom_dir: Vector3 = Vector3(sail_side * sin(deg_to_rad(20.0)), 0.0, cos(deg_to_rad(20.0)))
		rig.pose_sailing(Vector3.UP, boom_dir)
		for i: int in 15:  # 1.5 s: the belly has gone over
			time_s += 0.1
			rig.shape_sail(sail, time_s)
		var offset: Vector3 = rig.windward_arm_offset()
		assert_eq(signf(offset.x), -float(sail_side), "Windward is away from the boom's side")
		assert_almost_eq(offset.length(), RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M, 1e-4)


func test_the_battens_flip_from_the_bottom_up_each_with_a_snap() -> void:
	# R2.2: each batten crosses in BATTEN_SNAP_S, the next one up starting when the one below is half
	# over; all eight (seven battens and the head) within the videos' 0.6 s, and not at once.
	var tick: float = 1.0 / 60.0
	for from_side: int in [1, -1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = from_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 12.0
		rig.shape_sail(sail, 0.0, 1.225)
		var old_side: float = RigVisuals.belly_side_for(from_side, false)
		for side: float in rig.batten_sides():
			assert_eq(side, old_side, "All on one side before")
		assert_false(rig.battens_flipping())
		sail.sail_side = -from_side
		rig.pose_sailing(Vector3.UP, Vector3(-from_side * sin(deg_to_rad(20.0)), 0.0, cos(deg_to_rad(20.0))))
		var count: int = RigVisuals.BATTEN_V.size() + 1
		var started: Array[float] = []
		var done: Array[float] = []
		started.resize(count)
		started.fill(-1.0)
		done.resize(count)
		done.fill(-1.0)
		var previous: PackedFloat32Array = rig.batten_sides().duplicate()
		var material: ShaderMaterial = rig.sail_cloth().get_surface_override_material(0) as ShaderMaterial
		var seen_flipping: bool = false
		var time_s: float = 0.0
		for i: int in 60:
			time_s += tick
			rig.shape_sail(sail, time_s, 1.225)
			seen_flipping = seen_flipping or bool(material.get_shader_parameter("battens_flipping"))
			var sides: PackedFloat32Array = rig.batten_sides()
			for k: int in count:
				assert_lt(absf(sides[k] - previous[k]), 2.0 / RigVisuals.BATTEN_SNAP_S * tick + 1e-4, "A snap, not a jump")
				if started[k] < 0.0 and sides[k] != old_side:
					started[k] = time_s
				if done[k] < 0.0 and sides[k] == -old_side:
					done[k] = time_s
			previous = sides.duplicate()
		assert_true(seen_flipping, "The cloth's materials hear of the flip")
		assert_false(bool(material.get_shader_parameter("battens_flipping")), "And of its end")
		for k: int in count:
			assert_almost_eq(done[k] - started[k], RigVisuals.BATTEN_SNAP_S, 1.5 * tick, "Batten %d snaps over" % k)
			if k > 0:
				assert_almost_eq(started[k] - started[k - 1], RigVisuals.BATTEN_SNAP_S * RigVisuals.BATTEN_CHAIN_SHARE, 1.5 * tick,
					"Batten %d starts after the one below" % k)
		assert_between(done[count - 1], 0.45, 0.6, "The head over within the videos' 0.6 s, not at once: %.2f s" % done[count - 1])
		var arm: Vector3 = rig.windward_arm_offset()
		assert_eq(signf(arm.x), float(from_side), "The hands' side changed over (steady again)")
		assert_almost_eq(arm.length(), RigVisuals.BOOM_ARM_HALF_WIDTH_AT_GRIP_M, 1e-4, "windward_arm_offset as before")
	# A flip that turns back half way runs back down without a jump.
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.sail_side = 1
	_set_alpha(sail, 15.0)
	sail.aws_ms = 12.0
	rig.shape_sail(sail, 0.0, 1.225)
	sail.sail_side = -1
	var time_s: float = 0.0
	for i: int in 12:
		time_s += tick
		rig.shape_sail(sail, time_s, 1.225)
	sail.sail_side = 1
	var previous: PackedFloat32Array = rig.batten_sides().duplicate()
	for i: int in 60:
		time_s += tick
		rig.shape_sail(sail, time_s, 1.225)
		for k: int in previous.size():
			assert_lt(absf(rig.batten_sides()[k] - previous[k]), 2.0 / RigVisuals.BATTEN_SNAP_S * tick + 1e-4, "No jump turning back")
		previous = rig.batten_sides().duplicate()
	assert_false(rig.battens_flipping(), "Back on the first side")


## Wave 3, point 5: in a gybe the sail is let go and goes soft and nearly flat while the drawn boom
## swings round the mast, and fills on the new side with its battens going over (bottom up) only as
## the boom comes round; if the boom never comes, the battens go over after FLIP_HOLD_MAX_S. Both
## tacks.
func test_in_a_gybe_the_sail_goes_soft_until_the_boom_comes_round() -> void:
	for old_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = old_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 12.0
		var out: float = deg_to_rad(85.0)
		var old_boom: Vector3 = Vector3(float(old_side) * sin(out), 0.0, cos(out))
		var new_boom: Vector3 = Vector3(-float(old_side) * sin(out), 0.0, cos(out))
		rig.pose_sailing(Vector3.UP, old_boom)
		rig.shape_sail(sail, 0.0, 1.225)
		var full_camber: float = rig.cloth_value("camber")
		var old_belly: float = rig.batten_sides()[0]
		# The physics flips the sail; the drawn boom is still out on the old side.
		sail.sail_side = -old_side
		var time_s: float = 0.0
		for i: int in 18:
			time_s += 1.0 / 60.0
			rig.shape_sail(sail, time_s, 1.225)
		assert_eq(rig.batten_sides()[0], old_belly, "The battens wait for the boom (old side %d)" % old_side)
		assert_gt(rig.flip_soft(), 0.9, "Let go: soft in 0.3 s")
		assert_lt(rig.cloth_value("camber"), 0.4 * full_camber, "Nearly flat")
		assert_gt(rig.cloth_value("flutter"), 0.5, "Flapping gently")
		# The boom comes round: the battens go over from the bottom up, and the cloth fills.
		rig.pose_sailing(Vector3.UP, new_boom)
		for i: int in 6:
			time_s += 1.0 / 60.0
			rig.shape_sail(sail, time_s, 1.225)
		assert_ne(rig.batten_sides()[0], old_belly, "The lowest batten goes over as the boom comes round")
		assert_eq(rig.batten_sides()[7], old_belly, "The head last")
		for i: int in 60:
			time_s += 1.0 / 60.0
			rig.shape_sail(sail, time_s, 1.225)
		for side: float in rig.batten_sides():
			assert_eq(side, -old_belly, "All over a second later")
		assert_eq(rig.flip_soft(), 0.0, "Filled again")
		assert_almost_eq(rig.cloth_value("camber"), full_camber, 0.002, "Full depth again")
		# A flip whose boom never comes round goes over after FLIP_HOLD_MAX_S.
		sail.sail_side = old_side
		rig.pose_sailing(Vector3.UP, new_boom)
		var waited_s: float = 0.0
		while rig.batten_sides()[0] == -old_belly and waited_s < 2.0:
			time_s += 1.0 / 60.0
			waited_s += 1.0 / 60.0
			rig.shape_sail(sail, time_s, 1.225)
		assert_almost_eq(waited_s, RigVisuals.FLIP_HOLD_MAX_S, 0.05, "Not held for ever (old side %d)" % old_side)


func test_fall_lays_the_rig_on_the_water() -> void:
	var rig: RigVisuals = _rig()
	rig.pose_sailing(Vector3.UP, Vector3(0.3, 0.0, 0.95).normalized())
	for side: float in [-1.0, 1.0]:
		rig.pose_fallen(0.5, side)
		var mast: Node3D = rig.get_node("Mast") as Node3D
		assert_true(mast.transform.is_finite(), "No NaN half way down")
		rig.pose_fallen(1.0, side)
		var top: Vector3 = mast.transform * Vector3(0.0, sail_config.mast_m, 0.0)
		assert_lt(top.y, sail_config.mast_foot_local.y + 0.3, "The mast lies down")
		assert_eq(signf(top.x), side, "On the side of the fall")
		assert_true((rig.get_node("Sail") as Node3D).transform.is_finite(), "No NaN")


func test_flutter_follows_the_pressure_in_the_sail() -> void:
	var sail: SailModel = SailModel.new(sail_config)
	sail.aws_ms = 9.0
	# A sail with lift in it is a taut membrane: no flutter at any normal angle of attack,
	# on either side, and none on a run where the stalled sail is pushed full by the drag.
	for alpha_deg: float in [6.0, 10.0, 15.0, 18.0, 30.0, 90.0, -10.0]:
		_set_alpha(sail, alpha_deg)
		assert_eq(RigVisuals.flutter_for(sail), 0.0, "No flutter at %.0f degrees" % alpha_deg)
	# Nearly luffing: only a little (the shader keeps it to a ripple behind the mast).
	_set_alpha(sail, 3.5)
	assert_between(RigVisuals.flutter_for(sail), 0.05, 0.35, "A ripple in the luff at 3.5 degrees")
	# No pressure at all: the whole cloth flaps.
	for alpha_deg: float in [0.0, 0.5, -0.5]:
		_set_alpha(sail, alpha_deg)
		assert_gt(RigVisuals.flutter_for(sail), 0.9, "Flapping at %.1f degrees" % alpha_deg)
	# In a breath of air the cloth just hangs.
	sail.aws_ms = 0.3
	assert_lt(RigVisuals.flutter_for(sail), 0.15, "Hangs in no wind")


func test_flutter_for_load() -> void:
	assert_eq(RigVisuals.flutter_for_load(0.0), 1.0)
	assert_eq(RigVisuals.flutter_for_load(RigVisuals.FLUTTER_FULL_LOAD), 1.0)
	assert_eq(RigVisuals.flutter_for_load(RigVisuals.FLUTTER_NONE_LOAD), 0.0)
	assert_eq(RigVisuals.flutter_for_load(1.2), 0.0)
	assert_between(RigVisuals.flutter_for_load(0.3), 0.01, 0.99)
	assert_almost_eq(RigVisuals.sail_load(0.6, 0.8), 1.0, 1e-6, "Lift and drag together")


func test_flutter_flaps_faster_in_more_wind() -> void:
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	var phase_steps: Array[float] = []
	for aws_ms: float in [5.0, 10.0]:
		sail.aws_ms = aws_ms
		rig.shape_sail(sail, 10.0)
		var before: float = rig.cloth_value("flutter_phase_rad")
		rig.shape_sail(sail, 10.05)
		phase_steps.append(fposmod(rig.cloth_value("flutter_phase_rad") - before, TAU))
	assert_almost_eq(phase_steps[1], 2.0 * phase_steps[0], 1e-4, "Twice the wind, twice the flapping")


# --- The twist from the physics (R1.1) ----------------------------------------------------

func test_twist_is_the_strip_sails_steady_answer_with_the_strips_off() -> void:
	# The game's default sail has no strips: the picture draws the twist the strip sail has in the
	# same wind at the same angle (SailTwistTable), carried on up the straight line to the head.
	# At 14 m/s of apparent wind (120 Pa, about an 18 kt reach on the plane) and 15 degrees: video
	# 07's head twist is about 20 degrees (16 to 26) at about 130 Pa (sail_flex.py).
	assert_false(RigFlex.strips_on(SailModel.new(sail_config)), "The default sail has no strips")
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 14.0
		rig.shape_sail(sail, 0.0, 1.225)
		var head_deg: float = rad_to_deg(rig.cloth_value("twist_head_rad"))
		assert_between(head_deg, 16.0, 26.0, "Video 07's band (sail side %d): %.1f degrees" % [sail_side, head_deg])
		var top_deg: float = RigFlex.table_top_twist_deg(14.0, 15.0)
		assert_almost_eq(head_deg, top_deg * RigFlex.head_share(sail_config), 1e-3, "The top batten's carried to the head")
		assert_eq(rig.cloth_value("belly_side"), -float(sail_side), "Opens to leeward: the shader turns it to the belly's side")
		assert_false(rig.flex().from_strips)
	# The top batten (0.97 of the luff) on the twist's curve from strip_twist_start (0.31) to the head.
	assert_almost_eq(RigFlex.head_share(sail_config), 1.0 / RigFlex.twist_shape(0.66 / 0.69), 1e-6)


## Wave 3, point 3: the twist's amount is the physics' (the top batten keeps it), its shape the
## frames': slow above the boom, steepening over the top panels, so the head falls away as a curve.
func test_the_twist_steepens_over_the_top_panels() -> void:
	assert_eq(RigFlex.twist_shape(0.0), 0.0, "None at strip_twist_start")
	assert_almost_eq(RigFlex.twist_shape(1.0), 1.0, 1e-6, "The head's at the head")
	var top_share: float = (sail_config.strip_twist_top - sail_config.strip_twist_start) / (1.0 - sail_config.strip_twist_start)
	assert_almost_eq(RigFlex.twist_shape(top_share) * RigFlex.head_share(sail_config), 1.0, 1e-6, "The top batten keeps the physics' twist")
	assert_between(RigFlex.twist_shape(0.5), 0.15, 0.25, "The middle about a fifth of the head's (the straight line gave a half)")
	var last_step: float = 0.0
	for i: int in 10:
		var step: float = RigFlex.twist_shape(0.1 * (i + 1)) - RigFlex.twist_shape(0.1 * i)
		assert_gt(step, last_step, "Steeper and steeper toward the head")
		last_step = step
	var material: ShaderMaterial = _rig().sail_cloth().get_surface_override_material(0) as ShaderMaterial
	assert_eq(material.get_shader_parameter("twist_top_weight"), RigFlex.TWIST_TOP_WEIGHT, "Given to the shader")


func test_twist_grows_with_the_wind_and_the_angle_and_thin_air_twists_less() -> void:
	var previous: float = -1.0
	for aws_ms: float in [4.0, 8.0, 12.0, 16.0, 20.0]:
		var twist: float = RigFlex.steady_top_twist_rad(sail_config, aws_ms, deg_to_rad(14.0), 1.225)
		assert_gt(twist, previous, "More wind, more twist (%.0f m/s)" % aws_ms)
		previous = twist
	assert_gt(RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(16.0), 1.225),
		RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(10.0), 1.225), "A bigger angle, more twist")
	assert_lt(RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(14.0), 1.0),
		RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(14.0), 1.225), "The lake's thin air presses less")
	assert_almost_eq(RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(-14.0), 1.225),
		RigFlex.steady_top_twist_rad(sail_config, 12.0, deg_to_rad(14.0), 1.225), 1e-9, "Backwinded: the same size")
	assert_almost_eq(RigFlex.steady_top_twist_rad(sail_config, 0.0, 0.3, 1.225), 0.0, 1e-9, "No wind, no twist")


func test_twist_follows_a_gust_with_the_strip_sails_lag() -> void:
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.sail_side = -1
	_set_alpha(sail, 14.0)
	sail.aws_ms = 11.0
	rig.shape_sail(sail, 0.0, 1.225)
	var before: float = rig.cloth_value("twist_head_rad")
	sail.aws_ms = 15.0
	var after: float = RigFlex.steady_top_twist_rad(sail_config, 15.0, deg_to_rad(14.0), 1.225) * RigFlex.head_share(sail_config)
	var lag_s: float = sail_config.strip_twist_lag_s
	assert_almost_eq(lag_s, 0.2, 1e-9, "The strip sail's lag")
	var time_s: float = 0.0
	for i: int in 4:  # one lag in four ticks
		time_s += 0.05
		rig.shape_sail(sail, time_s, 1.225)
	var share: float = (rig.cloth_value("twist_head_rad") - before) / (after - before)
	assert_almost_eq(share, 1.0 - exp(-1.0), 1e-4, "After one lag, 63 % of the way: the head falls away in the gust")
	for i: int in 40:
		time_s += 0.05
		rig.shape_sail(sail, time_s, 1.225)
	assert_almost_eq(rig.cloth_value("twist_head_rad"), after, 1e-4, "Settled")
	# The gust passes and the head comes back as fast.
	sail.aws_ms = 11.0
	for i: int in 4:
		time_s += 0.05
		rig.shape_sail(sail, time_s, 1.225)
	assert_almost_eq((after - rig.cloth_value("twist_head_rad")) / (after - before), 1.0 - exp(-1.0), 1e-4, "And comes back")
	# A board not posed for a second (out of view) takes the new shape at once.
	sail.aws_ms = 15.0
	rig.shape_sail(sail, time_s + 1.0, 1.225)
	assert_almost_eq(rig.cloth_value("twist_head_rad"), after, 1e-6, "Snapped after a long gap")


func test_twist_with_the_strips_on_is_the_strip_sails_own() -> void:
	var config: SailConfig = _strip_config()
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(config)
		assert_true(RigFlex.strips_on(sail))
		sail.sail_side = sail_side
		_set_alpha(sail, 14.0)
		sail.aws_ms = 14.0
		sail.strip_top_twist_rad = deg_to_rad(17.3)
		rig.shape_sail(sail, 0.0, 1.225)
		var top_drawn_deg: float = rad_to_deg(rig.cloth_value("twist_head_rad") / RigFlex.head_share(config))
		assert_almost_eq(top_drawn_deg, 17.3, 0.5, "The strip sail's top batten twist (sail side %d)" % sail_side)
		assert_true(rig.flex().from_strips)
		# It is not eased again: the strips' own twist already lags.
		sail.strip_top_twist_rad = deg_to_rad(21.0)
		rig.shape_sail(sail, 1.0 / 60.0, 1.225)
		assert_almost_eq(rad_to_deg(rig.flex().top_twist_rad), 21.0, 1e-4, "Drawn as the strips have it, every tick")


func test_the_table_and_the_strip_sail_agree_on_the_same_state() -> void:
	# The two ways to the drawn twist side by side: the strip sail stepped in an even wind
	# (SailModel.compute(), its top batten's twist) and the table read at that sail's own apparent
	# wind and angle of attack. In the wind tunnel's stance (rig-back 18 degrees, the boom on the
	# centreline) they are the same steady answer: within half a degree. In a sailing stance (less
	# rake, the boom out) the strips feel the rake; the table keeps the tunnel's.
	var tunnel: SailConfig = _strip_config()
	tunnel.max_rake_deg = 18.0
	tunnel.sheet_angle_in_deg = 0.0
	for case: Vector2 in [Vector2(8.0, 12.0), Vector2(12.0, 15.0), Vector2(16.0, 10.0)]:
		var sail: SailModel = SailModel.new(tunnel)
		_settle(sail, _constant_wind(case.x, case.y), 1.0, 1.0)
		var table_deg: float = rad_to_deg(RigFlex.steady_top_twist_rad(tunnel, sail.aws_ms, sail.alpha_rad, 1.225))
		assert_almost_eq(table_deg, rad_to_deg(sail.strip_top_twist_rad), 0.5,
			"Tunnel stance, %.0f m/s at %.0f degrees: table %.2f, strips %.2f" % [case.x, case.y, table_deg, rad_to_deg(sail.strip_top_twist_rad)])
	var sailing: SailConfig = _strip_config()
	var boom_deg: float = 30.0
	var sheet: float = (sailing.sheet_angle_out_deg - boom_deg) / (sailing.sheet_angle_out_deg - sailing.sheet_angle_in_deg)
	for speed: float in [10.0, 14.0]:
		var sail: SailModel = SailModel.new(sailing)
		_settle(sail, _constant_wind(speed, 45.0), sheet, 0.4)
		var table_deg: float = rad_to_deg(RigFlex.steady_top_twist_rad(sailing, sail.aws_ms, sail.alpha_rad, 1.225))
		assert_almost_eq(table_deg, rad_to_deg(sail.strip_top_twist_rad), 2.5,
			"Sailing stance, %.0f m/s at %.1f degrees: table %.2f, strips %.2f" % [speed, rad_to_deg(sail.alpha_rad), table_deg, rad_to_deg(sail.strip_top_twist_rad)])


func test_the_table_is_the_strip_sails_answer_today() -> void:
	# A stale table (the strip sail's numbers changed since make_sail_twist_table.gd ran) shows
	# here: one row made again now, against the table's.
	var maker: GDScript = load("res://dev/make_sail_twist_table.gd") as GDScript
	var speeds: Array[float] = [14.0]
	var row: PackedFloat64Array = maker.call("make_table", sail_config, speeds)
	var index: int = SailTwistTable.SPEEDS_MS.find(14.0)
	var width: int = SailTwistTable.ANGLES_DEG.size()
	assert_gt(index, 0)
	for column: int in width:
		assert_almost_eq(row[column], SailTwistTable.TOP_TWIST_DEG[index * width + column], 0.01,
			"14 m/s, %.0f degrees: run make_sail_twist_table.gd again if this fails" % SailTwistTable.ANGLES_DEG[column])
	assert_almost_eq(SailTwistTable.MEAN_CHORD_M, sail_config.area_m2 / (sail_config.luff_m * sail_config.strip_axis_share), 1e-3)


func test_another_sail_twists_by_its_own_chord() -> void:
	# The table is the 8.0's; the 6.5 is read at the pressure times its mean chord over the 8.0's
	# (RigFlex.steady_top_twist_rad()). Against the 6.5's own strips in the tunnel's stance.
	var small: SailConfig = (load("res://config/sail_6_5.tres") as SailConfig).duplicate()
	small.strip_sail = true
	var strips: SailStrips = SailStrips.new()
	strips.build(small)
	for case: Vector2 in [Vector2(10.0, 12.0), Vector2(15.0, 14.0)]:
		strips.reset()
		var aoa: float = deg_to_rad(case.y)
		for angle_deg: float in [0.0, 4.0, 8.0]:
			strips.steady(deg_to_rad(angle_deg), deg_to_rad(SailStrips.CURVE_RIG_BACK_DEG), case.x, 1.225, 150, 0.15)
		strips.steady(aoa, deg_to_rad(SailStrips.CURVE_RIG_BACK_DEG), case.x, 1.225, 150, 0.15)
		var own_deg: float = rad_to_deg(strips.top_twist_rad)
		var table_deg: float = rad_to_deg(RigFlex.steady_top_twist_rad(small, case.x, aoa, 1.225))
		assert_almost_eq(table_deg, own_deg, 1.0, "The 6.5 at %.0f m/s and %.0f degrees: table %.2f, its strips %.2f" % [case.x, case.y, table_deg, own_deg])


func test_a_puppet_draws_the_same_twist() -> void:
	# A LAN puppet is a simulation that is never stepped: the travelled fields are written into it
	# (BoardSnapshot). Its picture must twist the sail as the sailing board's does, with the strips
	# off and on (the switch travels as the sail's own copy, whatever the puppet PC's config says).
	for strips: bool in [false, true]:
		var sailing: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
		sailing.sail_config.strip_sail = strips
		var puppet: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
		sailing.reset(Vector3.ZERO, PI)
		puppet.reset(Vector3.ZERO, PI)
		var rig_sailing: RigVisuals = _rig()
		var rig_puppet: RigVisuals = _rig()
		var controls: SimControls = SimControls.new()
		controls.sheet = 0.7
		var worst: float = 0.0
		var most: float = 0.0
		for tick: int in 180:
			sailing.step(1.0 / 60.0, controls)
			BoardSnapshot.capture(sailing).apply(puppet)
			rig_sailing.shape_sail(sailing.sail, sailing.time_s, sailing.air_density_kg_m3)
			rig_puppet.shape_sail(puppet.sail, puppet.time_s, puppet.air_density_kg_m3)
			worst = maxf(worst, absf(rig_sailing.cloth_value("twist_head_rad") - rig_puppet.cloth_value("twist_head_rad")))
			most = maxf(most, rig_sailing.cloth_value("twist_head_rad"))
		assert_eq(RigFlex.strips_on(puppet.sail), strips, "The switch travelled (strips %s)" % strips)
		assert_gt(rad_to_deg(most), 3.0, "The sail twisted (strips %s)" % strips)
		assert_lt(rad_to_deg(worst), 0.05, "The puppet draws the same twist (strips %s): worst %.4f degrees" % [strips, rad_to_deg(worst)])


func test_the_twist_starts_above_the_boom() -> void:
	# Max, 26 November 2026: more twist must not make the sail look eased. The twist starts at the
	# strip sail's strip_twist_start of the luff, above the boom-level chord (the clew's batten
	# line), so the boom's chord and the foot stay where the sheet holds them.
	var rig: RigVisuals = _rig()
	var mesh: Mesh = rig.sail_cloth().mesh
	var material: ShaderMaterial = rig.sail_cloth().get_surface_override_material(0) as ShaderMaterial
	var start_v: float = float(material.get_shader_parameter("twist_start_v"))
	assert_almost_eq(start_v, sail_config.strip_twist_start, 1e-6)
	var surface: int = 0
	for i: int in mesh.get_surface_count():
		if mesh.surface_get_material(i).resource_name == "sail_cloth":
			surface = i
	var arrays: Array = mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var clew: int = _nearest_index(vertices, Vector3(sail_config.boom_m, sail_config.boom_height_m, 0.0))
	var clew_v: float = 1.0 - uv[clew].y
	assert_lt(clew_v, start_v - 0.03, "The clew's batten line (v %.3f) turns not at all" % clew_v)
	var boom_v: float = (sail_config.boom_height_m - RigVisuals.SAIL_TACK_IN_MODEL_M) / (sail_config.mast_m - RigVisuals.SAIL_HEAD_BELOW_MAST_TOP_M - RigVisuals.SAIL_TACK_IN_MODEL_M)
	assert_lt(boom_v, start_v - 0.03, "Nor the luff at the boom (v %.3f)" % boom_v)


# --- The mast bends with the load (R1.2) ---------------------------------------------------

func test_mast_bends_to_leeward_by_the_wind_tunnels_law() -> void:
	# Zhang et al. 2025, Fig. 7: the masthead about 0.11 m to leeward with no load (the rigged
	# mast's set) and 2.2 to 2.6 mm further per pascal of load (pressure x lift coefficient, the
	# lift over the area).
	var area: float = sail_config.area_m2
	assert_almost_eq(RigFlex.mast_lee_target_m(0.0, area), 0.11, 0.003, "The set with no load")
	var rate: float = (RigFlex.mast_lee_target_m(100.0 * area, area) - RigFlex.mast_lee_target_m(0.0, area)) / 100.0
	assert_between(rate, 0.0022, 0.0026, "m per pascal of load")
	assert_almost_eq(RigFlex.mast_lee_target_m(-80.0 * area, area), RigFlex.mast_lee_target_m(80.0 * area, area), 1e-9, "The size of the lift")
	assert_eq(RigFlex.mast_lee_target_m(1e6, area), RigFlex.MAST_LEE_MAX_M, "A guard on a spike")
	# On the rig, both tacks: to the belly's side, the tube and the cloth the same.
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 13.0
		sail.lift_n = 75.0 * area  # the 18 kt reach's load (rig_ranges.gd)
		rig.shape_sail(sail, 0.0, 1.225)
		var across: float = rig.cloth_value("mast_bend_across_m")
		assert_almost_eq(absf(across), 0.11 + 0.0024 * 75.0, 1e-6, "0.29 m at the masthead (sail side %d)" % sail_side)
		assert_eq(signf(across), rig.cloth_value("belly_side"), "To leeward, the belly's side")
		var tube: float = float(rig.get_node("Mast").find_child("Mast", true, false).get_instance_shader_parameter("mast_bend_across_m"))
		assert_almost_eq(tube, across, 1e-6, "The tube bends with the cloth")


func test_mast_swings_after_a_gust_and_settles() -> void:
	# A damped spring (2 Hz, damping 0.4: estimates): a gust's step in the load overshoots by about
	# a quarter of the step, its peak half a swing later, and it settles within two seconds.
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.sail_side = -1
	_set_alpha(sail, 15.0)
	sail.aws_ms = 12.0
	sail.lift_n = 400.0
	rig.shape_sail(sail, 0.0, 1.225)
	var before: float = rig.flex().mast_lee_m
	sail.lift_n = 1000.0
	var after: float = RigFlex.mast_lee_target_m(1000.0, sail_config.area_m2)
	var peak: float = before
	var peak_s: float = 0.0
	var time_s: float = 0.0
	for i: int in 180:
		time_s += 1.0 / 60.0
		rig.shape_sail(sail, time_s, 1.225)
		if rig.flex().mast_lee_m > peak:
			peak = rig.flex().mast_lee_m
			peak_s = time_s
	var zeta: float = RigFlex.MAST_SPRING_DAMPING
	var overshoot: float = exp(-PI * zeta / sqrt(1.0 - zeta * zeta))
	assert_almost_eq((peak - after) / (after - before), overshoot, 0.03, "Overshoots by about a quarter")
	assert_almost_eq(peak_s, 0.5 / (RigFlex.MAST_SPRING_HZ * sqrt(1.0 - zeta * zeta)), 0.04, "Its peak half a swing on")
	assert_almost_eq(rig.flex().mast_lee_m, after, 0.01 * (after - before), "Settled after three seconds")
	# Steps of 8 ticks (a board out of view) stay sane, and a long gap snaps.
	sail.lift_n = 400.0
	for i: int in 30:
		time_s += 8.0 / 60.0
		rig.shape_sail(sail, time_s, 1.225)
		assert_between(rig.flex().mast_lee_m, 0.0, RigFlex.MAST_LEE_MAX_M, "Sane with long steps")
	sail.lift_n = 1000.0
	rig.shape_sail(sail, time_s + 2.0, 1.225)
	assert_eq(rig.flex().mast_lee_m, after, "Snapped after a long gap")


func test_mast_bend_has_the_shape_of_a_beam_on_two_supports() -> void:
	# R2.0: pinned at the foot, held at the boom, the sail's load on the overhang above. The closed
	# form against the beam solved by numbers: an even load, a load falling with the chord to 0.4 at
	# the head, and that with a share of the lower sail's load on the luff below the boom.
	var boom: float = sail_config.boom_height_m
	var mast: float = sail_config.mast_m
	assert_eq(RigFlex.mast_bend_share(0.0, boom, mast), 0.0, "No sideways move at the foot's joint")
	assert_almost_eq(RigFlex.mast_bend_share(boom, boom, mast), 0.0, 1e-9, "Nor at the boom")
	assert_almost_eq(RigFlex.mast_bend_share(mast, boom, mast), 1.0, 1e-9, "All of it at the masthead")
	# No kink at the boom: the slope just below equals the slope just above.
	var h: float = 1e-4
	var below: float = (RigFlex.mast_bend_share(boom, boom, mast) - RigFlex.mast_bend_share(boom - h, boom, mast)) / h
	var above: float = (RigFlex.mast_bend_share(boom + h, boom, mast) - RigFlex.mast_bend_share(boom, boom, mast)) / h
	assert_almost_eq(below, above, 0.002, "The same slope on both sides of the boom")
	assert_gt(above, 0.05, "It leans at the boom (a clamp would not)")
	var least_below: float = 0.0
	for i: int in range(1, 30):
		least_below = minf(least_below, RigFlex.mast_bend_share(boom * i / 30.0, boom, mast))
	assert_between(least_below, -0.03, -0.02, "The part under the boom bows the other way, a little")
	var previous: float = 0.0
	for i: int in range(1, 21):
		var y: float = RigFlex.mast_bend_share(boom + (mast - boom) * i / 20.0, boom, mast)
		assert_gt(y, previous, "Further up, further over")
		previous = y
	var chord_falling: Callable = func(x: float) -> float: return 1.0 - 0.6 * (x - boom) / (mast - boom) if x > boom else 0.0
	var with_lower_sail: Callable = func(x: float) -> float:
		return chord_falling.call(x) if x > boom else 0.3 * maxf(0.0, (x - 0.19) / (boom - 0.19))
	for load: Callable in [func(x: float) -> float: return 1.0 if x > boom else 0.0, chord_falling, with_lower_sail]:
		var solved: PackedFloat64Array = _beam_on_two_supports(load, boom, mast, 2000)
		for j: int in range(0, 2001, 50):
			var x: float = mast * j / 2000.0
			assert_almost_eq(RigFlex.mast_bend_share(x, boom, mast), solved[j], 0.01, "The solved beam at %.2f m" % x)
	# Video 07's check height, 1.8 m above the boom: 0.38 of the masthead's (wave 1's clamp: 0.33).
	assert_almost_eq(RigFlex.mast_bend_share(boom + 1.8, boom, mast), 0.381, 0.002, "Over a third of the masthead's there")
	# The rig draws it: the masthead as the wind tunnel's law, the rest by the shape, both tacks.
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 13.0
		sail.lift_n = 75.0 * sail_config.area_m2
		rig.shape_sail(sail, 0.0, 1.225)
		assert_almost_eq(rig.mast_lee_at_m(mast), rig.flex().mast_lee_m, 1e-9, "The masthead's (side %d)" % sail_side)
		assert_almost_eq(rig.mast_lee_at_m(boom + 1.8), 0.381 * 0.29, 0.002, "0.11 m at 1.8 m above the boom")
		var material: ShaderMaterial = rig.sail_cloth().get_surface_override_material(0) as ShaderMaterial
		assert_eq(float(material.get_shader_parameter("mast_foot_height_m")), 0.0, "The 8.0's foot at its model's origin")


## A beam on two supports by numbers: pinned at 0 and at `boom_m`, free to `mast_m`, under the
## load `load` (per metre, its shape only), stiffness even. The bending moment from the forces
## beyond each point (the load, and the boom's reaction from the moments about the foot), the
## curvature that moment over the stiffness, added up twice, the slope chosen so the boom stays put.
## Returns the sideways move at n + 1 even points from the foot as a share of the masthead's.
func _beam_on_two_supports(load: Callable, boom_m: float, mast_m: float, n: int) -> PackedFloat64Array:
	var dx: float = mast_m / n
	var w: PackedFloat64Array = PackedFloat64Array()
	var moment_about_foot: float = 0.0
	for i: int in n + 1:
		w.append(float(load.call(i * dx)))
		moment_about_foot += w[i] * i * dx * dx
	var boom_reaction: float = moment_about_foot / boom_m
	# The moment of the load beyond x about x: (the load's moment about the foot) - x (the load),
	# both summed from the masthead down.
	var bending: PackedFloat64Array = PackedFloat64Array()
	bending.resize(n + 1)
	var load_beyond: float = 0.0
	var moment_beyond: float = 0.0
	for i: int in range(n, -1, -1):
		var x: float = i * dx
		load_beyond += w[i] * dx
		moment_beyond += w[i] * x * dx
		var m: float = moment_beyond - x * load_beyond
		if x < boom_m:
			m -= boom_reaction * (boom_m - x)
		bending[i] = m
	var slope: float = 0.0
	var y: PackedFloat64Array = PackedFloat64Array([0.0])
	for i: int in range(1, n + 1):
		slope += 0.5 * (bending[i] + bending[i - 1]) * dx
		y.append(y[i - 1] + slope * dx)
	var boom_index: int = roundi(boom_m / dx)
	var tilt: float = y[boom_index] / (boom_index * dx)
	for i: int in n + 1:
		y[i] -= tilt * i * dx
	var top: float = y[n]
	for i: int in n + 1:
		y[i] /= top
	return y


# --- The loose leech (R1.3) -------------------------------------------------------------

func test_leech_is_still_on_a_loaded_sail() -> void:
	# A powered sail whose head still meets the wind (its twist less than the angle of attack): the
	# leech is a taut membrane, on both tacks.
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 16.0)
		sail.aws_ms = 9.0
		rig.shape_sail(sail, 0.0, 1.225)
		assert_lt(rad_to_deg(rig.cloth_value("twist_head_rad")), 16.0, "The head still meets the wind")
		assert_eq(rig.cloth_value("leech_slack"), 0.0, "Still (sail side %d)" % sail_side)
		assert_eq(rig.cloth_value("leech_open"), 0.0, "Not opened (sail side %d)" % sail_side)


func test_leech_opens_still_when_the_head_twists_off() -> void:
	# Strong wind at a smaller angle (24 kt on the plane, eased: rig_ranges.gd): the head twists
	# further than the sail meets the wind and spills it; the loose cloth of the top panels falls
	# away, still: a loaded sail does not tremble (wave 3, point 3), on both tacks.
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 12.0)
		sail.aws_ms = 16.0
		rig.shape_sail(sail, 0.0, 1.225)
		var off_deg: float = rad_to_deg(rig.cloth_value("twist_head_rad")) - 12.0
		assert_gt(off_deg, 2.0, "Twisted off by %.1f degrees" % off_deg)
		var open: float = rig.cloth_value("leech_open")
		assert_almost_eq(open, RigFlex.leech_open_for(off_deg, 16.0, 0.0), 1e-6)
		assert_between(open, 0.3, 0.98, "Opened (sail side %d): %.2f" % [sail_side, open])
		assert_eq(rig.cloth_value("leech_slack"), 0.0, "Loaded: no tremble (sail side %d)" % sail_side)
	assert_eq(RigFlex.leech_open_for(RigFlex.LEECH_SLACK_FULL_DEG, 12.0, 0.0), 1.0, "Fully open")
	assert_eq(RigFlex.leech_open_for(-3.0, 12.0, 0.0), 0.0, "Head loaded: closed")
	assert_eq(RigFlex.leech_open_for(6.0, 0.0, 0.0), 0.0, "No wind")


func test_leech_trembles_only_when_eased_and_the_flutter_takes_over() -> void:
	var luff_deg: float = sail_config.alpha_luff_deg
	assert_gt(RigFlex.leech_slack_for(4.5, luff_deg, 10.0, 0.0), 0.1, "Eased: the leech loses its pressure first")
	assert_gt(RigFlex.leech_slack_for(-4.5, luff_deg, 10.0, 0.0), 0.1, "Backwinded the same")
	assert_eq(RigFlex.leech_slack_for(4.5, luff_deg, 10.0, 1.0), 0.0, "Flapping all over: drawn by the flutter, not the leech")
	assert_eq(RigFlex.leech_slack_for(1.0, luff_deg, 0.0, 0.0), 0.0, "No wind, nothing trembles")
	assert_eq(RigFlex.leech_slack_for(12.0, luff_deg, 14.0, 0.0), 0.0, "Loaded: nothing trembles")
	# A 24 kt reach (rig_ranges.gd): the physics' twist lowers the load coefficient to about 0.55,
	# but the sail meets the wind at 14 degrees: loaded, still (wave 1 trembled it there).
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	_set_alpha(sail, 13.9)
	sail.aws_ms = 14.2
	rig.shape_sail(sail, 0.0, 1.225)
	assert_eq(rig.cloth_value("leech_slack"), 0.0, "The 24 kt reach does not tremble")


func test_leech_opens_in_a_gust_and_closes_after() -> void:
	# In a gust the head falls away with the twist's lag and the leech opens; when the gust has
	# passed it comes back. Nothing trembles all along (the sail stays loaded).
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.sail_side = -1
	_set_alpha(sail, 15.0)
	sail.aws_ms = 10.0
	rig.shape_sail(sail, 0.0, 1.225)
	assert_eq(rig.cloth_value("leech_open"), 0.0, "Before the gust")
	sail.aws_ms = 17.0
	var time_s: float = 0.0
	var open_at: Array[float] = []
	for i: int in 60:
		time_s += 1.0 / 60.0
		rig.shape_sail(sail, time_s, 1.225)
		open_at.append(rig.cloth_value("leech_open"))
		assert_eq(rig.cloth_value("leech_slack"), 0.0, "No tremble in the gust")
	assert_lt(open_at[0], 0.05, "Not at once: the head lags")
	assert_gt(open_at[59], 0.2, "Open a second into the gust: %.2f" % open_at[59])
	sail.aws_ms = 10.0
	for i: int in 120:
		time_s += 1.0 / 60.0
		rig.shape_sail(sail, time_s, 1.225)
	assert_eq(rig.cloth_value("leech_open"), 0.0, "Closed again after the gust")


func test_leech_trembles_by_the_strouhal_rule() -> void:
	assert_almost_eq(RigFlex.leech_tremble_hz(7.0), 0.25 * 7.0 / 0.35, 1e-6, "St x wind / panel")
	assert_eq(RigFlex.leech_tremble_hz(30.0), RigFlex.LEECH_TREMBLE_MAX_HZ, "Capped for the 60 Hz tick")
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.aws_ms = 7.0
	rig.shape_sail(sail, 10.0, 1.225)
	var before: float = rig.cloth_value("leech_phase_rad")
	rig.shape_sail(sail, 10.05, 1.225)
	assert_almost_eq(fposmod(rig.cloth_value("leech_phase_rad") - before, TAU), TAU * 5.0 * 0.05, 1e-4, "5 Hz at 7 m/s")


func test_the_battens_the_leech_trembles_between_are_the_sails() -> void:
	# The grid's rows run along the full battens (build_rig_models.py): each of BATTEN_V is a row
	# of the default sail's cloth, the top batten first.
	var mesh: Mesh = _mesh(SAIL_PATH, "SailCloth")
	var vs: Array[float] = []
	for surface: int in mesh.get_surface_count():
		if mesh.surface_get_material(surface).resource_name != "sail_cloth":
			continue
		for uv: Vector2 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
			vs.append(1.0 - uv.y)
	for i: int in RigVisuals.BATTEN_V.size():
		var batten: float = RigVisuals.BATTEN_V[i]
		var nearest: float = 1.0
		for v: float in vs:
			nearest = minf(nearest, absf(v - batten))
		assert_lt(nearest, 0.002, "Batten #%d's line at v %.3f is a row of the cloth" % [i + 1, batten])
		if i > 0:
			assert_lt(batten, RigVisuals.BATTEN_V[i - 1], "Top first")
	var material: ShaderMaterial = _rig().sail_cloth().get_surface_override_material(0) as ShaderMaterial
	assert_eq((material.get_shader_parameter("batten_v") as PackedFloat32Array).size(), 7, "Given to the shader")


# --- The belly and the luff by the angle of attack (R2.1) -----------------------------------

## Wave 3, point 2: deepest low down, flatter toward the head; the depth drawn is the flying
## shape's (between the tunnel's 3rd batten and the frames), not the physics' one number.
func test_the_belly_is_deepest_low_down_and_flatter_toward_the_head() -> void:
	assert_almost_eq(RigVisuals.depth_share_at(0.1), 1.0, 1e-6, "Full depth where the battens have cams")
	assert_almost_eq(RigVisuals.depth_share_at(RigVisuals.DEEP_TO_V), 1.0, 1e-6, "Full up to DEEP_TO_V")
	assert_almost_eq(RigVisuals.depth_share_at(1.0), RigVisuals.HEAD_DEPTH_SHARE, 1e-6, "The head")
	var last: float = 1.0
	for i: int in 11:
		var share: float = RigVisuals.depth_share_at(0.3 + 0.07 * i)
		assert_true(share <= last + 1e-6, "Flatter all the way up")
		last = share
	var drawn: float = RigVisuals.drawn_camber(sail_config)
	assert_between(drawn, 0.09, 0.11, "About 10 %% of the chord round the boom on the 8.0 (%.3f)" % drawn)
	# The tunnel's 3rd batten from the foot (the drawn luff's v 0.40): 6.3 to 7.6 %; the frames read
	# 12 to 15 % low down. The picture sits between the two there.
	var third: float = drawn * RigVisuals.depth_share_at(0.401)
	assert_between(third, 0.076, 0.12, "Between the tunnel and the eye at the tunnel's batten (%.3f)" % third)
	assert_between(drawn * RigVisuals.depth_share_at(1.0), 0.04, 0.055, "Nearly flat at the head")
	var material: ShaderMaterial = _rig().sail_cloth().get_surface_override_material(0) as ShaderMaterial
	assert_eq(material.get_shader_parameter("deep_to_v"), RigVisuals.DEEP_TO_V, "Given to the shader")
	assert_eq(material.get_shader_parameter("head_depth_share"), RigVisuals.HEAD_DEPTH_SHARE, "Given to the shader")


## Wave 3, repair round 1 ("one batten is one dark line"): the battens are the printed pockets;
## only their tips stand out of the cloth, short and at the leech: from at most 3 cm inside it to at
## most 3.5 cm past it, none on the top batten (its end is the head's corner), never near the luff or
## past the head. The default sail (six full and five short) and a brand sail (six), and the rig gives
## them the cloth's shader with their own round normal.
func test_only_the_battens_tips_stand_out_at_the_leech() -> void:
	var brand: SailConfig = (load("res://gear/sails/point9_slalom_7_8.tres") as GearItem).config as SailConfig
	var sails: Dictionary[String, Array] = {
		SAIL_PATH: [sail_config, 11], "res://assets/models/gear/point9/point9_slalom_7_8.glb": [brand, 6],
	}
	for path: String in sails:
		var config: SailConfig = sails[path][0]
		var mesh: Mesh = _mesh(path, "SailCloth")
		var cloth_top: float = _bounds(_points(path, "SailCloth", "sail_cloth")).end.y
		var tip_rows: Dictionary[float, bool] = {}
		for surface: int in mesh.get_surface_count():
			if mesh.surface_get_material(surface).resource_name != "sail_batten":
				continue
			var arrays: Array = mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var uv2s: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
			for i: int in vertices.size():
				var chord: float = maxf(uv2s[i].x, 0.01)
				assert_between((uvs[i].x - 1.0) * chord, -0.032, 0.036, "%s: at the leech (%.3f m from it)" % [path, (uvs[i].x - 1.0) * chord])
				assert_lt(vertices[i].y, cloth_top - 0.05, "%s: below the head" % path)
				assert_gt(vertices[i].x, 0.3, "%s: nowhere near the luff" % path)
				if (uvs[i].x - 1.0) * chord > 0.02:
					tip_rows[snappedf(uvs[i].y, 0.001)] = true
		# Each tip's end stands past the leech, on its batten's row.
		assert_eq(tip_rows.size(), sails[path][1], "%s: one tip per batten but the top one" % path)
	var rig: RigVisuals = _rig()
	var found: bool = false
	for surface: int in rig.sail_cloth().mesh.get_surface_count():
		if rig.sail_cloth().mesh.surface_get_material(surface).resource_name == "sail_batten":
			var material: ShaderMaterial = rig.sail_cloth().get_surface_override_material(surface) as ShaderMaterial
			assert_not_null(material, "The tips have a material")
			assert_true(material.get_shader_parameter("is_sleeve"), "One colour and their own round normal")
			found = true
	assert_true(found, "The rig finds the tips")


func test_the_belly_has_the_tunnels_profile() -> void:
	# Zhang et al. 2025, Fig. 5c (the 3rd batten at 16.5 degrees, outhaul on), read at nine points
	# as a share of its greatest depth.
	var read: Array[Vector2] = [Vector2(0.1, 0.52), Vector2(0.2, 0.87), Vector2(0.26, 1.0), Vector2(0.4, 0.87),
		Vector2(0.5, 0.73), Vector2(0.6, 0.59), Vector2(0.7, 0.45), Vector2(0.8, 0.31), Vector2(0.9, 0.14)]
	for point: Vector2 in read:
		assert_almost_eq(RigVisuals.belly_profile(point.x), point.y, 0.06, "The figure at %.2f of the chord" % point.x)
	assert_eq(RigVisuals.belly_profile(0.0), 0.0, "Nothing at the luff")
	assert_almost_eq(RigVisuals.belly_profile(1.0), 0.0, 1e-9, "Nor at the leech")
	assert_almost_eq(RigVisuals.belly_profile(RigVisuals.DRAFT_POSITION), 1.0, 1e-9, "Deepest at the draft")
	# Round at the draft (repair round 2): the slope changes smoothly across it, no corner.
	var step: float = 0.005
	var before: float = (RigVisuals.belly_profile(RigVisuals.DRAFT_POSITION) - RigVisuals.belly_profile(RigVisuals.DRAFT_POSITION - step)) / step
	var after: float = (RigVisuals.belly_profile(RigVisuals.DRAFT_POSITION + step) - RigVisuals.belly_profile(RigVisuals.DRAFT_POSITION)) / step
	assert_lt(absf(after - before), 0.3, "No corner at the draft (slopes %.2f and %.2f)" % [before, after])
	var shader: String = FileAccess.get_file_as_string("res://windsurfer/sail_cloth.gdshaderinc")
	assert_true(shader.contains("const float DRAFT_ROUND = %s;" % str(RigVisuals.DRAFT_ROUND)), "The shader rounds it the same")
	var material: ShaderMaterial = _rig().sail_cloth().get_surface_override_material(0) as ShaderMaterial
	assert_almost_eq(float(material.get_shader_parameter("draft_position")), RigVisuals.DRAFT_POSITION, 1e-6, "Given to the shader")
	assert_almost_eq(float(material.get_shader_parameter("exit_power")), RigVisuals.EXIT_POWER, 1e-6)


func test_the_belly_deepens_a_little_with_the_load() -> void:
	# Fig. 5d: 6.32 % at 1 degree, 6.58 % at 16.5 degrees in 8 m/s (about 47 Pa of load): 4 % deeper.
	assert_eq(RigFlex.belly_depth_for(0.0), 1.0, "The rigged depth with no load")
	assert_almost_eq(RigFlex.belly_depth_for(47.0), 6.58 / 6.32, 0.01, "The tunnel's step")
	assert_eq(RigFlex.belly_depth_for(1e5), RigFlex.belly_depth_for(RigFlex.BELLY_LOAD_MAX_PA), "Capped")
	for sail_side: int in [-1, 1]:
		var rig: RigVisuals = _rig()
		var sail: SailModel = SailModel.new(sail_config)
		sail.sail_side = sail_side
		_set_alpha(sail, 15.0)
		sail.aws_ms = 14.0
		rig.shape_sail(sail, 0.0, 1.225)
		var load_pa: float = 0.5 * 1.225 * 14.0 * 14.0 * RigVisuals.sail_load(sail.cl, sail.cd)
		assert_almost_eq(rig.cloth_value("camber"), RigVisuals.drawn_camber(sail_config) * RigFlex.belly_depth_for(load_pa), 1e-6,
			"%.0f Pa: %.1f %% deeper (sail side %d)" % [load_pa, 100.0 * (RigFlex.belly_depth_for(load_pa) - 1.0), sail_side])
		assert_between(rig.cloth_value("camber") / RigVisuals.drawn_camber(sail_config), 1.05, 1.12, "A few per cent on an 18 kt reach")
		# Eased with the twist's lag: 63 % of a step after 0.2 s.
		var before: float = rig.flex().belly_depth_share
		sail.aws_ms = 7.0
		var target: float = RigFlex.belly_depth_for(0.5 * 1.225 * 49.0 * RigVisuals.sail_load(sail.cl, sail.cd))
		for i: int in 12:
			rig.shape_sail(sail, (i + 1) / 60.0, 1.225)
		assert_almost_eq((before - rig.flex().belly_depth_share) / (before - target), 1.0 - exp(-1.0), 0.02, "The lag")


func test_the_luff_goes_soft_then_hollow_by_the_angle_of_attack() -> void:
	# Sheeted in: still. Eased to 3.5 degrees: soft behind the mast. Luffing (under the physics'
	# alpha_luff_deg, 2): soft and hollow. On both tacks, and a backwinded sail luffs as well.
	var luff_deg: float = sail_config.alpha_luff_deg
	for sail_side: int in [-1, 1]:
		var cases: Array[Vector3] = [Vector3(15.0, 0.0, 0.0), Vector3(3.5, 0.5, 0.0), Vector3(1.0, 1.0, 0.5), Vector3(-1.0, 1.0, 0.5),
			Vector3(0.0, 1.0, 1.0)]
		for case: Vector3 in cases:
			var rig: RigVisuals = _rig()
			var sail: SailModel = SailModel.new(sail_config)
			sail.sail_side = sail_side
			_set_alpha(sail, case.x)
			sail.is_luffing = absf(case.x) < luff_deg
			sail.aws_ms = 10.0
			rig.shape_sail(sail, 0.0, 1.225)
			assert_almost_eq(rig.cloth_value("luff_ripple"), case.y, 0.16, "Soft at %.1f degrees (side %d)" % [case.x, sail_side])
			assert_almost_eq(rig.cloth_value("luff_hollow"), case.z, 0.02, "Hollow at %.1f degrees (side %d)" % [case.x, sail_side])
	# Not from the load alone: a sail at 15 degrees whose load is small (a lull) keeps its luff; the
	# whole sail flaps only for no pressure at all (the flutter, from the load).
	var rig: RigVisuals = _rig()
	var sail: SailModel = SailModel.new(sail_config)
	sail.alpha_rad = deg_to_rad(15.0)
	sail.cl = 0.05
	sail.cd = 0.05
	sail.aws_ms = 10.0
	rig.shape_sail(sail, 0.0, 1.225)
	assert_eq(rig.cloth_value("luff_ripple"), 0.0, "The angle says the luff is full")
	assert_gt(rig.cloth_value("flutter"), 0.9, "No pressure: the whole cloth flaps")
	# No wind, nothing moves.
	assert_eq(RigFlex.luff_hollow_for(0.5, luff_deg, false), 0.0, "Not luffing, not hollow")


func test_the_stall_by_height_from_the_strips_and_from_the_table_agree() -> void:
	# The board that holds the strips draws each third's stall from their attached flow; every other
	# board from the table of the strips' steady answers. In the wind tunnel's stance, on the same
	# settled state, the two are close.
	var tunnel: SailConfig = _strip_config()
	tunnel.max_rake_deg = 18.0
	tunnel.sheet_angle_in_deg = 0.0
	for case: Vector2 in [Vector2(13.0, 15.0), Vector2(13.0, 33.0), Vector2(17.0, 40.0)]:
		var sail: SailModel = SailModel.new(tunnel)
		_settle(sail, _constant_wind(case.x, case.y), 1.0, 1.0)
		var rig: RigVisuals = _rig()
		rig.shape_sail(sail, 0.0, 1.225)
		assert_true(rig.flex().stall_from_strips, "From the strips' own arrays")
		var strips_bands: Vector3 = rig.flex().stalled_shares()
		var table_bands: Vector3 = RigFlex.steady_stalled_bands(tunnel, sail.aws_ms, sail.alpha_rad, 1.225)
		for band: int in 3:
			assert_almost_eq(table_bands[band], strips_bands[band], 0.15,
				"%.0f m/s at %.1f degrees, third %d: table %.2f, strips %.2f" % [case.x, rad_to_deg(sail.alpha_rad), band, table_bands[band], strips_bands[band]])
	# The same state on a board without the strips: the table, eased with the strips' lag.
	var plain: SailModel = SailModel.new(sail_config)
	plain.sail_side = 1
	_set_alpha(plain, 35.0)
	plain.aws_ms = 13.0
	var rig: RigVisuals = _rig()
	rig.shape_sail(plain, 0.0, 1.225)
	assert_false(rig.flex().stall_from_strips)
	var expected: Vector3 = RigFlex.steady_stalled_bands(sail_config, 13.0, deg_to_rad(35.0), 1.225)
	assert_almost_eq(rig.cloth_value("stall_low"), RigFlex.stall_drawn(expected.x), 1e-6, "The lower third stalls first")
	assert_gt(rig.cloth_value("stall_low"), rig.cloth_value("stall_high"), "The twisted-off head stays attached longest")
	# A working sail draws no stall.
	_set_alpha(plain, 15.0)
	rig.shape_sail(plain, 10.0, 1.225)
	assert_eq(Vector3(rig.cloth_value("stall_low"), rig.cloth_value("stall_mid"), rig.cloth_value("stall_high")), Vector3.ZERO, "Attached at 15 degrees")


func test_the_stall_table_is_the_strip_sails_answer_today() -> void:
	var maker: GDScript = load("res://dev/make_sail_stall_table.gd") as GDScript
	var speeds: Array[float] = [14.0]
	var row: PackedFloat64Array = maker.call("make_table", sail_config, speeds)
	var index: int = SailTwistTable.SPEEDS_MS.find(14.0)
	var cells: int = SailTwistTable.ANGLES_DEG.size() * SailStallTable.BANDS
	for k: int in cells:
		assert_almost_eq(row[k], SailStallTable.STALLED[index * cells + k], 0.01,
			"14 m/s, cell %d: run make_sail_stall_table.gd again if this fails" % k)


func _strip_config() -> SailConfig:
	var config: SailConfig = sail_config.duplicate() as SailConfig
	config.strip_sail = true
	return config


func _constant_wind(speed_ms: float, from_bearing_deg: float) -> WindField:
	var config: WindConfig = WindConfig.new()
	config.speed_kt = speed_ms / SimMath.KNOT_MS
	config.from_bearing_deg = from_bearing_deg
	config.height_gradient_enabled = false
	config.gusts_enabled = false
	config.shifts_enabled = false
	return WindField.new(config)


## SailModel.compute() repeated until a strip sail's flow has settled (4 s), the board at rest
## heading North (as test_sail_strips.gd does).
func _settle(sail: SailModel, wind: WindField, sheet: float, rake: float) -> void:
	var body: SimRigidBody = SimRigidBody.new()
	body.set_mass_properties(92.0, Basis.IDENTITY.scaled(Vector3(50.0, 6.0, 46.0)), Vector3(0.0, 0.97, 0.0))
	var rig: RigFrame = RigFrame.rigid_on(body, sail.config.mast_foot_local)
	for i: int in 720:
		sail.compute(rig, wind, sheet, rake, 1.225, 0.0, 0.0, 0, 1.0 / 180.0)


## Gives the sail the simulation's lift and drag coefficients at an angle of attack.
func _set_alpha(sail: SailModel, alpha_deg: float) -> void:
	sail.alpha_rad = deg_to_rad(alpha_deg)
	sail.cl = sail.lift_coefficient(sail.alpha_rad)
	sail.cd = sail.drag_coefficient(sail.cl, sail.alpha_rad)



# --- The bending fin (U2) ----------------------------------------------------------------

func test_fin_bend_shape_is_the_simulations_beam() -> void:
	var shape: Array[PackedFloat32Array] = RigVisuals.fin_bend_shape(fin_config)
	var edges: int = FinModel.BEND_STRIPS + 1
	assert_eq(shape[0].size(), edges, "One value per strip edge")
	assert_eq(shape[1].size(), edges)
	assert_almost_eq(shape[0][0], 0.0, 1e-6, "The root is clamped: it does not move")
	assert_almost_eq(shape[1][0], 0.0, 1e-6, "Nor turn")
	assert_almost_eq(shape[0][edges - 1], 1.0, 1e-6, "The tip moves by the tip's deflection")
	for j: int in edges - 1:
		assert_gt(shape[0][j + 1], shape[0][j], "Further out, further over (edge %d)" % (j + 1))
	# The simulation's own beam, with its calibrated stiffness, has the same shape: the shape
	# does not depend on the stiffness scale.
	var fin: FinModel = FinModel.new(fin_config)
	var span: float = fin_config.span_m
	var step: float = span / FinModel.BEND_STRIPS
	var stiffness: PackedFloat64Array = fin.edge_stiffness(span, fin_config.root_chord_m(), fin.stiffness_scale)
	var deflections: PackedFloat64Array = FinModel.beam_deflections(FinModel.beam_slopes(FinModel.elliptic_moments_per_n(span), stiffness, step), step)
	for j: int in edges:
		assert_almost_eq(shape[0][j] * fin.tip_deflection_per_n, deflections[j], 1e-9, "Edge %d" % j)
	# The slope is the shape's own derivative (the trapezoid rule between the edges).
	for j: int in edges - 1:
		var mean_slope: float = 0.5 * (shape[1][j] + shape[1][j + 1])
		assert_almost_eq(mean_slope / FinModel.BEND_STRIPS, shape[0][j + 1] - shape[0][j], 1e-5, "Slope, strip %d" % j)


func test_fin_bends_toward_its_lift() -> void:
	var rig: RigVisuals = _rig()
	assert_true(rig.fin_mesh().material_override is ShaderMaterial, "The fin has the bending shader")
	var fin: FinModel = FinModel.new(fin_config)
	fin.bend_tip_m = 0.059
	# The board heading East (its bow, -z, along world +x): its starboard (+x) is world +z.
	var board_basis: Basis = Basis(Vector3.UP, deg_to_rad(-90.0))
	for side: float in [-1.0, 1.0]:
		var lift_in_board: Vector3 = Vector3(side * 480.0, 40.0, 25.0)  # lift, a bit up, drag aft
		fin.force_world = board_basis * lift_in_board
		rig.bend_fin(fin, board_basis)
		assert_almost_eq(rig.fin_tip_deflection_m(), side * 0.059, 1e-9, "The tip toward the lift (side %+.0f)" % side)
		var material: ShaderMaterial = rig.fin_mesh().material_override as ShaderMaterial
		assert_almost_eq(float(material.get_shader_parameter("tip_deflection_m")), side * 0.059, 1e-6, "Given to the shader")
	# No lift, no bend.
	fin.bend_tip_m = 0.0
	fin.force_world = Vector3.ZERO
	rig.bend_fin(fin, board_basis)
	assert_eq(rig.fin_tip_deflection_m(), 0.0)


func test_fin_keeps_its_look_and_takes_the_configured_span() -> void:
	var rig: RigVisuals = _rig()
	var material: ShaderMaterial = rig.fin_mesh().material_override as ShaderMaterial
	var imported: BaseMaterial3D = rig.fin_mesh().mesh.surface_get_material(0) as BaseMaterial3D
	assert_eq(material.get_shader_parameter("albedo"), imported.albedo_color, "The model's colour")
	assert_almost_eq(float(material.get_shader_parameter("roughness_value")), imported.roughness, 1e-6, "Its shine")
	assert_almost_eq((rig.get_node("Fin") as Node3D).scale.y, 1.0, 0.03, "The default fin is the model's size")
	# A 44 cm fin from the command line: the 38 cm model is drawn down to 44 cm.
	var long_fin: FinConfig = fin_config.duplicate() as FinConfig
	long_fin.span_m = 0.44
	long_fin.area_m2 = 0.0411
	var long_rig: RigVisuals = RigVisuals.new()
	add_child_autofree(long_rig)
	long_rig.build(board_config, sail_config, long_fin)
	var tip_y: float = (long_rig.get_node("Fin") as Node3D).scale.y * long_rig.fin_mesh().get_aabb().position.y
	assert_almost_eq(tip_y, -0.44, 0.002, "The tip 44 cm below the root")

# --- Helpers -----------------------------------------------------------------------------

func _rig() -> RigVisuals:
	var rig: RigVisuals = RigVisuals.new()
	add_child_autofree(rig)
	rig.build(board_config, sail_config, fin_config)
	return rig


## Mast and boom directions in board axes: upright, raked back, raked forward and leaning,
## the boom on either side and sheeted in or out.
func _poses() -> Array[Array]:
	var poses: Array[Array] = []
	for rake_deg: float in [0.0, 20.0, -15.0]:
		for lean_deg: float in [0.0, -25.0]:
			for boom_deg: float in [-60.0, -12.0, 12.0, 60.0]:
				var rake: float = deg_to_rad(rake_deg)
				var lean: float = deg_to_rad(lean_deg)
				var mast_dir: Vector3 = Vector3(sin(lean), cos(lean) * cos(rake), cos(lean) * sin(rake))
				var boom_dir: Vector3 = Vector3(sin(deg_to_rad(boom_deg)), 0.0, cos(deg_to_rad(boom_deg)))
				var pose: Array[Vector3] = [mast_dir, boom_dir]
				poses.append(pose)
	return poses


func _mesh(path: String, node_name: String) -> Mesh:
	var root: Node = (load(path) as PackedScene).instantiate()
	var mesh: Mesh = (root.find_child(node_name, true, false) as MeshInstance3D).mesh
	root.free()
	return mesh


## Every vertex of a model's meshes in the model's own axes, optionally only one mesh node
## and one material.
func _points(path: String, node_name: String = "", material_name: String = "") -> PackedVector3Array:
	var root: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	var points: PackedVector3Array = PackedVector3Array()
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		if node_name != "" and node.name != node_name:
			continue
		var to_root: Transform3D = _transform_to(node as Node3D, root)
		var mesh: Mesh = (node as MeshInstance3D).mesh
		for surface: int in mesh.get_surface_count():
			if material_name != "" and mesh.surface_get_material(surface).resource_name != material_name:
				continue
			var vertices: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				points.append(to_root * vertex)
	root.free()
	assert_gt(points.size(), 0, "%s has vertices (%s %s)" % [path, node_name, material_name])
	return points


## The area of some surfaces of one mesh node, m2.
func _surface_area(path: String, node_name: String, material_names: Array[String]) -> float:
	var mesh: Mesh = _mesh(path, node_name)
	var area: float = 0.0
	for surface: int in mesh.get_surface_count():
		if not material_names.has(mesh.surface_get_material(surface).resource_name):
			continue
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, indices.size(), 3):
			var a: Vector3 = vertices[indices[i]]
			area += 0.5 * (vertices[indices[i + 1]] - a).cross(vertices[indices[i + 2]] - a).length()
	return area


func _transform_to(node: Node3D, root: Node3D) -> Transform3D:
	var result: Transform3D = Transform3D.IDENTITY
	var current: Node3D = node
	while current != root and current != null:
		result = current.transform * result
		current = current.get_parent() as Node3D
	return result


func _bounds(points: PackedVector3Array) -> AABB:
	var box: AABB = AABB(points[0], Vector3.ZERO)
	for p: Vector3 in points:
		box = box.expand(p)
	return box


func _lowest_y(points: PackedVector3Array, z_from: float, z_to: float) -> float:
	var lowest: float = INF
	for p: Vector3 in points:
		if p.z >= z_from and p.z <= z_to:
			lowest = minf(lowest, p.y)
	return lowest


func _highest_y(points: PackedVector3Array, z_from: float, z_to: float) -> float:
	var highest: float = -INF
	for p: Vector3 in points:
		if p.z >= z_from and p.z <= z_to:
			highest = maxf(highest, p.y)
	return highest


func _widest_x(points: PackedVector3Array, z_from: float, z_to: float) -> float:
	var widest: float = 0.0
	for p: Vector3 in points:
		if p.z >= z_from and p.z <= z_to:
			widest = maxf(widest, absf(p.x))
	return widest


## The most forward z among the points between two heights.
func _front_z(points: PackedVector3Array, y_from: float, y_to: float) -> float:
	var front: float = INF
	for p: Vector3 in points:
		if p.y >= y_from and p.y <= y_to:
			front = minf(front, p.z)
	return front


func _nearest_index(points: PackedVector3Array, target: Vector3) -> int:
	var best: int = 0
	for i: int in points.size():
		if points[i].distance_to(target) < points[best].distance_to(target):
			best = i
	return best


func _nearest_distance(points: PackedVector3Array, target: Vector3) -> float:
	return points[_nearest_index(points, target)].distance_to(target)
