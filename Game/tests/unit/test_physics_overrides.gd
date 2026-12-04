extends GutTest
## PhysicsOverrides (dev/physics_overrides.gd): physics numbers set from the command line for a preview or a test
## (the tail fix's preview, 4 December 2026). Without such an option nothing changes.


func _sim() -> WindsurferSim:
	# Own copies of every config, so a number set here does not leak into another test.
	return WindsurferSim.create_for(EnvironmentConfig.new(), false, true)


func test_pick_takes_only_the_physics_groups() -> void:
	var options: Dictionary[String, String] = {
		"camera": "2", "pilot.hike_share": "1.2", "sim.substeps": "12", "sail.twist_peak_share": "1.0",
		"sailor.front_foot_pull_held_n": "250", "fin.bends": "0", "board.air_lift": "0",
	}
	var picked: Dictionary[String, String] = PhysicsOverrides.pick(options)
	assert_eq(picked.size(), 4, "the sim, the sail, the fin and the sailor; not the camera, the pilot or the board")
	assert_true(picked.has("sim.substeps"))
	assert_false(picked.has("board.air_lift"), "a changed board needs a new simulation: not offered")


func test_nothing_asked_changes_nothing() -> void:
	var sim: WindsurferSim = _sim()
	var substeps: int = sim.sim_config.substeps
	var lines: PackedStringArray = PhysicsOverrides.apply(sim, {})
	assert_eq(lines.size(), 0)
	assert_eq(sim.sim_config.substeps, substeps)


func test_apply_sets_a_whole_number_a_number_and_a_switch() -> void:
	var sim: WindsurferSim = _sim()
	var overrides: Dictionary[String, String] = {
		"sim.substeps": "12", "sailor.front_foot_pull_held_n": "250", "fin.bends": "0",
	}
	var lines: PackedStringArray = PhysicsOverrides.apply(sim, overrides)
	assert_eq(lines.size(), 3, "one line per number set")
	assert_eq(sim.sim_config.substeps, 12)
	assert_almost_eq(sim.sailor_config.front_foot_pull_held_n, 250.0, 1e-9)
	assert_false(sim.fin_config.bends)


func test_the_numbers_act_on_the_next_tick() -> void:
	# The models copy their configs at the start of every tick: 12 substeps of 1/720 s add up to the same 1/60 s.
	var sim: WindsurferSim = _sim()
	PhysicsOverrides.apply(sim, {"sim.substeps": "12"})
	var before_s: float = sim.time_s
	sim.step(1.0 / 60.0, SimControls.new())
	assert_almost_eq(sim.time_s - before_s, 1.0 / 60.0, 1e-9)


func test_an_unknown_number_is_reported_and_skipped() -> void:
	var sim: WindsurferSim = _sim()
	var lines: PackedStringArray = PhysicsOverrides.apply(sim, {"sail.no_such_number": "1"})
	assert_eq(lines.size(), 0)
	assert_push_error_count(1)
