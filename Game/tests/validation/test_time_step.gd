extends GutTest
## The answer must not depend on the time step (the tail fix, phase 1: Documentation/reports/tail_fix/FIX_PLAN.md,
## section 5, row 1; PHYSICS_SPEC.md 17.15). With SimConfig.implicit_damping on, a board riding short on its tail (the
## state real slalom boards sail in, and the one the game's 3 substeps could not hold: it fell within four frames)
## sails the same at 3 substeps as at 12, and so does the game's own trim. If a later change makes a force overshoot
## again, these runs part and this test says so.
##
## 18 kt beam reach, flat water, a steady wind, 40 s from rest, judged on the last 10 s (the reach check's case).

const WIND_KT: float = 18.0
const TWA_DEG: float = 100.0
const RUN_S: float = 40.0
const JUDGED_S: float = 10.0
const DT: float = 1.0 / 60.0
const GAME_SUBSTEPS: int = 3
const FINE_SUBSTEPS: int = 12
## The two steps may differ by this share in speed and in wet length.
const SAME_WITHIN: float = 0.02
## A steady board's pitch swings less than this over the judged seconds, degrees.
const STEADY_PITCH_SD_DEG: float = 0.3


## The settled numbers of one run.
class Settled:
	var speed_ms: float = 0.0
	var wet_length_m: float = 0.0
	var pitch_deg: float = 0.0
	var pitch_sd_deg: float = 0.0
	var fell: bool = false


## Sails the case. tail_riding: the rider holds the nose up (the trim aimed for 4 degrees, the front foot pulling
## 450 N), which puts the board on about 0.45 m of wet length; otherwise the game's own rider.
func _run(substeps: int, tail_riding: bool, implicit: bool = true) -> Settled:
	var sim: WindsurferSim = ValidationRun.make_sim(WIND_KT)
	sim.sim_config = sim.sim_config.duplicate()
	sim.sim_config.substeps = substeps
	sim.sim_config.implicit_damping = implicit
	sim.sailor_config = sim.sailor_config.duplicate()
	if tail_riding:
		sim.sailor_config.running_trim_deg = 4.0
		sim.sailor_config.running_trim_fast_deg = 4.0
		sim.sailor_config.front_foot_pull_held_n = 450.0
	sim.reset(Vector3.ZERO, deg_to_rad(ValidationRun.heading_for_twa(TWA_DEG)))
	var pilot: Autopilot = ValidationRun.make_pilot(sim, TWA_DEG)
	var controls: SimControls = SimControls.new()
	controls.sheet = 0.0
	var result: Settled = Settled.new()
	var steps: int = int(RUN_S / DT)
	var judged_from: int = steps - int(JUDGED_S / DT)
	var pitches: PackedFloat64Array = PackedFloat64Array()
	for i: int in steps:
		pilot.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			result.fell = true
		if i < judged_from:
			continue
		var t: Telemetry = sim.telemetry
		pitches.append(t.pitch_deg)
		result.speed_ms += t.speed_ms
		result.wet_length_m += t.wetted_length_m
	var count: float = maxf(float(pitches.size()), 1.0)
	result.speed_ms /= count
	result.wet_length_m /= count
	var mean: float = 0.0
	for p: float in pitches:
		mean += p / count
	var squares: float = 0.0
	for p: float in pitches:
		squares += (p - mean) * (p - mean) / count
	result.pitch_deg = mean
	result.pitch_sd_deg = sqrt(squares)
	return result


func _assert_the_same(game: Settled, fine: Settled, what: String) -> void:
	gut.p("%s: %d substeps %.2f m/s on %.2f m (pitch %.2f, swing %.2f)%s; %d substeps %.2f m/s on %.2f m (pitch %.2f, swing %.2f)%s" % [
		what, GAME_SUBSTEPS, game.speed_ms, game.wet_length_m, game.pitch_deg, game.pitch_sd_deg, " FELL" if game.fell else "",
		FINE_SUBSTEPS, fine.speed_ms, fine.wet_length_m, fine.pitch_deg, fine.pitch_sd_deg, " FELL" if fine.fell else ""])
	assert_false(game.fell, what + ": no fall at the game's step")
	assert_false(fine.fell, what + ": no fall at the fine step")
	assert_almost_eq(game.speed_ms, fine.speed_ms, SAME_WITHIN * fine.speed_ms, what + ": the same speed")
	assert_almost_eq(game.wet_length_m, fine.wet_length_m, SAME_WITHIN * fine.wet_length_m, what + ": the same wet length")
	assert_lt(game.pitch_sd_deg, STEADY_PITCH_SD_DEG, what + ": steady at the game's step")


func test_riding_on_the_tail_is_the_same_at_three_substeps_as_at_twelve() -> void:
	var game: Settled = _run(GAME_SUBSTEPS, true)
	var fine: Settled = _run(FINE_SUBSTEPS, true)
	_assert_the_same(game, fine, "riding on the tail")
	assert_lt(fine.wet_length_m, 0.7, "the case does ride on its tail (under 0.7 m wet)")


func test_the_games_own_trim_is_the_same_at_three_substeps_as_at_twelve() -> void:
	var game: Settled = _run(GAME_SUBSTEPS, false)
	var fine: Settled = _run(FINE_SUBSTEPS, false)
	_assert_the_same(game, fine, "the game's own trim")
