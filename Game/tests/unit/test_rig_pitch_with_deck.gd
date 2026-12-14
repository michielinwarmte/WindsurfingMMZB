extends GutTest
## How much of the board's pitch the rig takes (SailorConfig.rig_pitch_with_deck, NEXT_PLAN.md step 3e,
## 14 December 2026, Documentation/reports/science/PROGRESS_OTHER_PC.md step 9): the AI's start falls were
## boards standing up on their tails at a near standstill, and a stopped board tipped 30 degrees nose up kept
## climbing while the rig, welded to the deck in pitch, leaned back with it. The sailor stands upright to
## gravity and holds the boom; the mast foot is a joint. 1 (the default) is the rig as before.

const DT: float = 1.0 / 60.0


## The default gear standing still on flat water at a true wind angle of 100 degrees (no controller: the
## sailor's own technique), settled for 3 s, then tipped nose up by tip_deg with the rig placed on it at once.
func _tipped(wind_kt: float, tip_deg: float, with_deck: float, nose_down: float = -1.0, hold_from_deg: float = 0.0) -> WindsurferSim:
	# The sim's own copies of the configs, so the switch set here does not reach the shared resources.
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.sailor_config.rig_pitch_with_deck = with_deck
	sim.sailor_config.rig_pitch_with_deck_nose_down = nose_down
	sim.sailor_config.rig_pitch_hold_from_deg = hold_from_deg
	var controls: SimControls = SimControls.new()
	sim.reset(Vector3.ZERO, deg_to_rad(fposmod(270.0 - 100.0, 360.0)))
	for i: int in 180:
		sim.step(DT, controls)
	sim.body.basis = Basis(sim.body.starboard_axis(), deg_to_rad(tip_deg)) * sim.body.basis
	sim.body.angular_velocity = Vector3.ZERO
	sim._rig_pitch_set = false
	sim._hold_the_rig()
	return sim


## The rig's own pitch in the world, degrees, bow up (its frame's forward is -z).
func _rig_pitch_deg(sim: WindsurferSim) -> float:
	return rad_to_deg(asin(clampf(-sim.rig.basis.z.normalized().y, -1.0, 1.0)))


func _run(sim: WindsurferSim, seconds: float) -> void:
	var controls: SimControls = SimControls.new()
	for i: int in int(seconds / DT):
		sim.step(DT, controls)


func test_off_by_default() -> void:
	assert_almost_eq(SailorConfig.new().rig_pitch_with_deck, 1.0, 1e-9, "off in the script")
	var shipped: SailorConfig = load("res://config/sailor_default.tres") as SailorConfig
	assert_almost_eq(shipped.rig_pitch_with_deck, 1.0, 1e-9, "off in the shipped sailor")


func test_off_the_rig_takes_the_boards_pitch() -> void:
	var sim: WindsurferSim = _tipped(0.0, 20.0, 1.0)
	_run(sim, 0.2)
	var hull_deg: float = sim.telemetry.pitch_deg
	assert_gt(hull_deg, 10.0, "the board still nose up (%.1f degrees)" % hull_deg)
	assert_almost_eq(_rig_pitch_deg(sim), hull_deg, 0.5, "the rig pitched with the board (%.1f against %.1f)" % [_rig_pitch_deg(sim), hull_deg])


func test_on_the_arms_hold_the_rig_upright() -> void:
	var sim: WindsurferSim = _tipped(0.0, 20.0, 0.0)
	_run(sim, 0.2)
	var hull_deg: float = sim.telemetry.pitch_deg
	assert_gt(hull_deg, 10.0, "the board still nose up (%.1f degrees)" % hull_deg)
	assert_almost_eq(_rig_pitch_deg(sim), 0.0, 1.0, "the rig upright while the board is at %.1f (%.1f)" % [hull_deg, _rig_pitch_deg(sim)])


func test_on_a_stopped_board_tipped_nose_up_comes_back() -> void:
	for tip: float in [30.0, 45.0]:
		var sim: WindsurferSim = _tipped(16.0, tip, 0.0)
		_run(sim, 15.0)
		assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "still on the board after a %.0f degree tip" % tip)
		assert_lt(sim.telemetry.pitch_deg, 3.0, "back level after a %.0f degree tip (%.1f)" % [tip, sim.telemetry.pitch_deg])


## The nose-down share (SailorConfig.rig_pitch_with_deck_nose_down): the arms hold the rig against a nose that
## rises, not against one that dives, where the sail's pull takes the rig forward with the deck. A start from
## rest at 24 kt on a broad reach dives the nose at once; with the rig held the board pitchpoled, welded it came
## back (Documentation/reports/science/tools/broad_from_rest.gd, 14 December 2026).
func test_nose_down_share_off_by_default() -> void:
	assert_lt(SailorConfig.new().rig_pitch_with_deck_nose_down, 0.0, "off in the script (below 0: the same as rig_pitch_with_deck)")
	var shipped: SailorConfig = load("res://config/sailor_default.tres") as SailorConfig
	assert_lt(shipped.rig_pitch_with_deck_nose_down, 0.0, "off in the shipped sailor")


func test_nose_down_share_the_rig_follows_a_diving_board() -> void:
	var sim: WindsurferSim = _tipped(0.0, -20.0, 0.0, 1.0)
	_run(sim, 0.2)
	var hull_deg: float = sim.telemetry.pitch_deg
	assert_lt(hull_deg, -10.0, "the board still nose down (%.1f degrees)" % hull_deg)
	assert_almost_eq(_rig_pitch_deg(sim), hull_deg, 0.5, "the rig pitched down with the board (%.1f against %.1f)" % [_rig_pitch_deg(sim), hull_deg])
	var held: WindsurferSim = _tipped(0.0, -20.0, 0.0)
	_run(held, 0.2)
	assert_almost_eq(_rig_pitch_deg(held), 0.0, 1.0, "without the nose-down share the rig stays upright (%.1f)" % _rig_pitch_deg(held))


func test_nose_down_share_keeps_the_nose_up_hold() -> void:
	var sim: WindsurferSim = _tipped(0.0, 20.0, 0.0, 1.0)
	_run(sim, 0.2)
	var hull_deg: float = sim.telemetry.pitch_deg
	assert_gt(hull_deg, 10.0, "the board still nose up (%.1f degrees)" % hull_deg)
	assert_almost_eq(_rig_pitch_deg(sim), 0.0, 1.0, "the rig upright while the board is at %.1f (%.1f)" % [hull_deg, _rig_pitch_deg(sim)])


## The game's autopilot from rest at 24 kt, 170 degrees (ValidationRun, flat water, a steady wind): the nose dives
## at once. Held at 0.25 the board pitchpoled within 1 s; with the nose-down share at 1 it comes back.
func test_nose_down_share_a_dive_from_rest_comes_back() -> void:
	for nose_down: float in [-1.0, 1.0]:
		var sim: WindsurferSim = ValidationRun.make_sim(24.0)
		sim.sailor_config = sim.sailor_config.duplicate()
		sim.sailor_config.rig_pitch_with_deck = 0.25
		sim.sailor_config.rig_pitch_with_deck_nose_down = nose_down
		sim._copy_configs()
		sim.reset(Vector3.ZERO, deg_to_rad(ValidationRun.heading_for_twa(170.0)))
		var pilot: Autopilot = ValidationRun.make_pilot(sim, 170.0)
		var controls: SimControls = SimControls.new()
		for i: int in int(4.0 / DT):
			pilot.update(sim.telemetry, controls, DT)
			sim.step(DT, controls)
		var fell: bool = sim.sailor_state == WindsurferSim.SailorState.FALLEN
		if nose_down < 0.0:
			assert_true(fell, "held at 0.25 without the nose-down share the board pitchpoles (the case this share is for)")
		else:
			assert_false(fell, "with the nose-down share at 1 the board comes back from the dive")


func test_hold_from_off_by_default() -> void:
	assert_almost_eq(SailorConfig.new().rig_pitch_hold_from_deg, 0.0, 1e-9, "off in the script (held from level)")
	var shipped: SailorConfig = load("res://config/sailor_default.tres") as SailorConfig
	assert_almost_eq(shipped.rig_pitch_hold_from_deg, 0.0, 1e-9, "off in the shipped sailor")


## Within rig_pitch_hold_from_deg the rig takes the board's pitch as if welded (sailing trims 2 to 5 degrees).
func test_hold_from_the_rig_follows_a_small_pitch() -> void:
	var sim: WindsurferSim = _tipped(0.0, 4.0, 0.0, -1.0, 8.0)
	var hull_deg: float = rad_to_deg(sim.body.pitch_rad())
	assert_almost_eq(_rig_pitch_deg(sim), hull_deg, 0.2, "the rig pitched with the board within the band (%.2f against %.2f)" % [_rig_pitch_deg(sim), hull_deg])
	var held: WindsurferSim = _tipped(0.0, 4.0, 0.0)
	assert_almost_eq(_rig_pitch_deg(held), 0.0, 0.2, "held from level, the rig stays upright (%.2f)" % _rig_pitch_deg(held))


## Beyond it the arms hold the rest: a board tipped 20 degrees with the band at 8 and the share 0 leaves
## the rig at 8 degrees.
func test_hold_from_holds_the_pitch_beyond() -> void:
	var sim: WindsurferSim = _tipped(0.0, 20.0, 0.0, -1.0, 8.0)
	var hull_deg: float = rad_to_deg(sim.body.pitch_rad())
	assert_gt(hull_deg, 15.0, "the board tipped nose up (%.1f degrees)" % hull_deg)
	assert_almost_eq(_rig_pitch_deg(sim), 8.0, 0.3, "the rig at the band's edge (%.2f, the board at %.1f)" % [_rig_pitch_deg(sim), hull_deg])


## A stopped board tipped 30 degrees nose up in 16 kt still comes back with the band at 8 and the share 0.25
## (welded it keeps climbing: test_on_a_stopped_board_tipped_nose_up_comes_back).
func test_hold_from_a_tipped_board_still_comes_back() -> void:
	var sim: WindsurferSim = _tipped(16.0, 30.0, 0.25, 1.0, 8.0)
	_run(sim, 15.0)
	assert_eq(sim.sailor_state, WindsurferSim.SailorState.SAILING, "still on the board")
	assert_lt(sim.telemetry.pitch_deg, 3.0, "back level (%.1f degrees)" % sim.telemetry.pitch_deg)
