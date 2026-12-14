extends GutTest
## How much of the board's pitch the rig takes (SailorConfig.rig_pitch_with_deck, NEXT_PLAN.md step 3e,
## 14 December 2026, Documentation/reports/science/PROGRESS_OTHER_PC.md step 9): the AI's start falls were
## boards standing up on their tails at a near standstill, and a stopped board tipped 30 degrees nose up kept
## climbing while the rig, welded to the deck in pitch, leaned back with it. The sailor stands upright to
## gravity and holds the boom; the mast foot is a joint. 1 (the default) is the rig as before.

const DT: float = 1.0 / 60.0


## The default gear standing still on flat water at a true wind angle of 100 degrees (no controller: the
## sailor's own technique), settled for 3 s, then tipped nose up by tip_deg with the rig placed on it at once.
func _tipped(wind_kt: float, tip_deg: float, with_deck: float) -> WindsurferSim:
	# The sim's own copies of the configs, so the switch set here does not reach the shared resources.
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.sailor_config.rig_pitch_with_deck = with_deck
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
