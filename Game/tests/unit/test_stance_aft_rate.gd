extends GutTest
## The step back toward the straps at its own rate (SailorConfig.stance_aft_rate_per_s, NEXT_PLAN.md step 3b,
## 13 December 2026, Documentation/reports/science/PROGRESS_OTHER_PC.md step 9): with the hull's dry-transom
## drag on, a board at its hump speed in 12 kt cycled every 2.5 s (the weight all the way back in a second,
## the bow up to 9 to 14 degrees, the board slowing, the weight forward again). The switch slows only the
## move aft of the rest stance; 0 (the default) is the stance as before.

const DT: float = 1.0 / 60.0


## A start from rest in a steady wind on flat water at a true wind angle, the player's controller with
## the auto-sheet held on the angle by AiHands. Returns the fastest the stance moved aft (per second, while
## at or aft of the rest stance), the fastest it moved forward (per second) and the speed at the end (m/s).
## (The forward rate is not asserted: a flat-water start goes aft only.)
func _start(wind_kt: float, twa_deg: float, seconds: float, aft_rate_per_s: float) -> Vector3:
	# The sim's own copies of the configs, so the switch set here does not reach the shared resources.
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), false, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind_config.from_bearing_deg = 270.0
	sim.wind_config.gusts_enabled = false
	sim.wind_config.shifts_enabled = false
	sim.wind = WindField.new(sim.wind_config)
	sim.sailor_config.stance_aft_rate_per_s = aft_rate_per_s
	var controller: PlayerController = PlayerController.new()
	var hands: AiHands = AiHands.new()
	controller.hands = hands
	controller.set_sail(sim.sail, sim.sailor_config, sim.air_density_kg_m3)
	var controls: SimControls = SimControls.new()
	controller.reset_controls(controls)
	sim.reset(Vector3.ZERO, deg_to_rad(fposmod(270.0 - twa_deg, 360.0)))
	var fastest_aft: float = 0.0
	var fastest_forward: float = 0.0
	for i: int in int(seconds / DT):
		hands.steer = LearnedSkipper.steer_toward_twa(sim.telemetry.twa_deg, 1.0, twa_deg)
		if sim.sailor_state == WindsurferSim.SailorState.SAILING:
			controller.update(sim.telemetry, controls, DT)
		var before: float = sim.stance
		sim.step(DT, controls)
		var rate: float = (sim.stance - before) / DT
		if before >= 0.0:
			fastest_aft = maxf(fastest_aft, rate)
		fastest_forward = maxf(fastest_forward, -rate)
	return Vector3(fastest_aft, fastest_forward, sim.telemetry.speed_ms)


func test_off_by_default() -> void:
	assert_almost_eq(SailorConfig.new().stance_aft_rate_per_s, 0.0, 1e-9, "off in the script")
	var shipped: SailorConfig = load("res://config/sailor_default.tres") as SailorConfig
	assert_almost_eq(shipped.stance_aft_rate_per_s, 0.0, 1e-9, "off in the shipped sailor")


func test_off_the_weight_goes_aft_at_the_stance_rate() -> void:
	var off: Vector3 = _start(12.0, 90.0, 20.0, 0.0)
	var rate: float = SailorConfig.new().stance_rate_per_s
	assert_almost_eq(off.x, rate, 0.02, "with the switch off the weight goes aft at stance_rate_per_s (%.2f a second)" % off.x)


func test_on_the_weight_goes_aft_no_faster_than_asked() -> void:
	var on: Vector3 = _start(12.0, 90.0, 20.0, 0.5)
	assert_lt(on.x, 0.5 + 0.01, "aft no faster than 0.5 of the stance a second (%.2f)" % on.x)
	assert_gt(on.x, 0.4, "and it does go aft (%.2f a second)" % on.x)
	assert_gt(on.z, 2.0, "and the board sails (%.2f m/s at the end)" % on.z)
