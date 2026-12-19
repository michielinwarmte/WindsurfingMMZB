extends GutTest
## The rig's weight (graphics overhaul round 3, track I; RigFlex.weigh()): the masthead's whip, the
## head's shake and the leech's tremble after it, springs of the picture's own driven by how the
## physics' rig accelerates and how fast the sail's lift changes. Still sailing gives zero; a kick
## settles within about half a second; a gap snaps; the rig's direction, the boom and the hands stay
## where the physics has them (plan round 3, rule 4).

const DT: float = 1.0 / 60.0


## The node that holds the rig in the game (WindsurferNode): RigFlex.weigh() reads its `sim`.
class Holder extends Node3D:
	var sim: WindsurferSim = null


var _holder: Holder = null
var _rig: RigVisuals = null


func _make(with_waves: bool = false, wind_kt: float = 18.0) -> WindsurferSim:
	var sim: WindsurferSim = WindsurferSim.create_for(EnvironmentConfig.new(), with_waves, true)
	sim.wind_config.speed_kt = wind_kt
	sim.wind = WindField.new(sim.wind_config)
	sim.set_waves(with_waves)
	sim.reset(Vector3.ZERO, PI)
	_holder = Holder.new()
	_holder.sim = sim
	add_child_autofree(_holder)
	_rig = RigVisuals.new()
	_holder.add_child(_rig)
	_rig.build(sim.board_config, sim.sail_config, sim.fin_config)
	return sim


## The rig posed as WindsurferNode poses it: the holder on the board, the physics' mast and boom.
func _pose(sim: WindsurferSim) -> void:
	_holder.global_transform = Transform3D(sim.body.basis, sim.body.position)
	var rig_to_board: Basis = sim.body.basis.transposed() * sim.rig.basis
	_rig.pose_sailing(rig_to_board * sim.sail.mast_direction(), rig_to_board * sim.sail.boom_direction_local)


## One picture tick without stepping the physics: the clock moves on by `ticks` ticks.
func _tick(sim: WindsurferSim, ticks: int = 1) -> void:
	sim.time_s += DT * ticks
	_rig.shape_sail(sim.sail, sim.time_s, sim.air_density_kg_m3)


## A push of the mast foot: `accel` (world, m/s2) for `push_s`, then nothing, ticked `ticks` at a
## time; returns the drawn whip along the drawn mast's aft axis at every call.
func _push(sim: WindsurferSim, accel: Vector3, push_s: float, total_s: float, ticks: int = 1) -> PackedFloat64Array:
	var whips: PackedFloat64Array = PackedFloat64Array()
	var t: float = 0.0
	while t < total_s:
		var pushing: float = clampf((push_s - t) / (DT * ticks), 0.0, 1.0)
		sim.rig.foot_velocity += accel * DT * ticks * pushing
		_tick(sim, ticks)
		t += DT * ticks
		whips.append(_rig.flex().whip_drawn_m().x)
	return whips


func _settle(sim: WindsurferSim) -> void:
	_pose(sim)
	for i: int in 3:
		_tick(sim)


func test_still_sailing_gives_exactly_zero() -> void:
	var sim: WindsurferSim = _make()
	sim.rig.foot_velocity = Vector3(0.0, 0.0, -8.0)
	sim.rig.angular_velocity = Vector3.ZERO
	_settle(sim)
	# (The rig was built before the foot's speed was set: the first tick saw a jump; it fades.)
	for i: int in 200:
		_tick(sim)
	var flex: RigFlex = _rig.flex()
	assert_eq(flex.whip_drawn_m(), Vector2.ZERO, "a rig moving steadily has no whip")
	assert_eq(flex.head_shake_drawn_rad(), 0.0, "and no shake of the head")
	assert_eq(flex.leech_shake, 0.0, "and no tremble lent to the leech")
	assert_almost_eq(_rig.cloth_value("mast_bend_aft_m") * _rig_stretch_x(), RigVisuals.MAST_BEND_AFT_M, 1e-6,
		"the mast's aft bend is the luff curve alone")


func _rig_stretch_x() -> float:
	return _rig._sail_stretch.x


func test_the_masthead_lags_a_push_and_springs_back_within_half_a_second() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var aft: Vector3 = (_rig._mast.global_transform.basis.x).normalized()
	# A shove of 10 m/s2 toward the clew for 0.15 s: the masthead lags forward, then springs back.
	var whips: PackedFloat64Array = _push(sim, aft * 10.0, 0.15, 1.2)
	var least: float = 0.0
	var most: float = 0.0
	for w: float in whips:
		least = minf(least, w)
		most = maxf(most, w)
	assert_lt(least, -0.02, "the masthead lags behind the push (forward): %.3f m" % least)
	assert_gt(most, 0.002, "and springs back past where it rests: %.3f m" % most)
	assert_lt(-least, RigFlex.WHIP_CAP_M, "under the cap")
	# 0.15 s push, then settled within about half a second (under a tenth of the lag).
	var after: int = int((0.15 + 0.6) / DT)
	for k: int in range(after, whips.size()):
		assert_lt(absf(whips[k]), 0.1 * -least, "settled at %.2f s" % (k * DT))


func test_the_whip_is_sane_at_1_2_and_8_tick_gaps() -> void:
	var peaks: Array[float] = []
	for ticks: int in [1, 2, 8]:
		var sim: WindsurferSim = _make()
		_settle(sim)
		var aft: Vector3 = (_rig._mast.global_transform.basis.x).normalized()
		var whips: PackedFloat64Array = _push(sim, aft * 10.0, 0.16, 1.5, ticks)
		var least: float = 0.0
		for w: float in whips:
			least = minf(least, w)
		peaks.append(-least)
		assert_lt(absf(whips[whips.size() - 1]), 0.01, "%d-tick gaps: settles" % ticks)
	assert_almost_eq(peaks[1], peaks[0], 0.3 * peaks[0], "2-tick gaps lag about as far as 1: %s" % str(peaks))
	assert_almost_eq(peaks[2], peaks[0], 0.5 * peaks[0], "8-tick gaps lag about as far as 1: %s" % str(peaks))


func test_a_gap_over_half_a_second_and_a_fall_put_it_at_rest() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var aft: Vector3 = (_rig._mast.global_transform.basis.x).normalized()
	_push(sim, aft * 10.0, 0.1, 0.12)
	assert_ne(_rig.flex().whip_drawn_m(), Vector2.ZERO, "a push bends")
	sim.time_s += 0.6
	_rig.shape_sail(sim.sail, sim.time_s, sim.air_density_kg_m3)
	assert_eq(_rig.flex().whip_drawn_m(), Vector2.ZERO, "after a gap: at rest")
	_push(sim, aft * 10.0, 0.1, 0.12)
	sim.sailor_state = WindsurferSim.SailorState.FALLEN
	_rig.pose_fallen(0.5, 1.0)
	assert_eq(_rig.flex().whip_drawn_m(), Vector2.ZERO, "a fallen sailor's rig: at rest")
	assert_eq(_rig.flex().head_shake_drawn_rad(), 0.0, "no shake")


func test_a_fast_change_of_lift_shakes_the_head_and_settles_but_not_while_flipping() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var flex: RigFlex = _rig.flex()
	var mast: Node3D = _rig._mast
	var lift: float = 560.0
	sim.sail.lift_n = lift
	for i: int in 5:
		sim.time_s += DT
		flex.weigh(_holder, mast, 1.0, sim.sail_config.mast_m, false)
	# The lift falls by a third in 0.1 s (a slam's dip, 24 kt: 641 to 275 N).
	var peak: float = 0.0
	var values: PackedFloat64Array = PackedFloat64Array()
	for i: int in 60:
		if i < 6:
			sim.sail.lift_n -= 30.0
		sim.time_s += DT
		flex.weigh(_holder, mast, 1.0, sim.sail_config.mast_m, false)
		values.append(flex.head_shake_drawn_rad())
		peak = maxf(peak, absf(flex.head_shake_drawn_rad()))
	assert_gt(rad_to_deg(peak), 1.0, "the head shakes: %.2f deg" % rad_to_deg(peak))
	assert_lt(rad_to_deg(peak), RigFlex.SHAKE_CAP_DEG, "under the cap")
	assert_gt(flex.leech_shake, -1.0)
	for k: int in range(int(0.65 / DT), values.size()):
		assert_lt(absf(values[k]), 0.15 * peak, "settled at %.2f s" % (k * DT))
	# The same dip while the sail flips: no kick.
	var sim2: WindsurferSim = _make()
	_settle(sim2)
	var flex2: RigFlex = _rig.flex()
	sim2.sail.lift_n = lift
	for i: int in 5:
		sim2.time_s += DT
		flex2.weigh(_holder, _rig._mast, 1.0, sim2.sail_config.mast_m, true)
	for i: int in 30:
		if i < 6:
			sim2.sail.lift_n -= 30.0
		sim2.time_s += DT
		flex2.weigh(_holder, _rig._mast, 1.0, sim2.sail_config.mast_m, true)
		assert_eq(flex2.head_shake_drawn_rad(), 0.0, "no kick while the sail flips")


func test_the_leech_trembles_after_a_shake_and_dies_out() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var flex: RigFlex = _rig.flex()
	flex.head_shake_rad = deg_to_rad(5.0)
	sim.time_s += DT
	flex.weigh(_holder, _rig._mast, 1.0, sim.sail_config.mast_m, true)
	assert_gt(flex.leech_shake, 0.3, "a shaken head lends the leech a tremble")
	var start: float = flex.leech_shake
	flex.head_shake_rad = 0.0
	flex.head_shake_rate = 0.0
	for i: int in int(0.3 / DT):
		sim.time_s += DT
		flex.weigh(_holder, _rig._mast, 1.0, sim.sail_config.mast_m, true)
	assert_lt(flex.leech_shake, 0.1 * start, "and it dies in about 0.3 s")


func test_weight_never_moves_the_rig_the_boom_or_the_hands() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var sail_before: Transform3D = _rig._sail.transform
	var mast_before: Transform3D = _rig._mast.transform
	var arm_before: Vector3 = _rig.windward_arm_offset()
	var aft: Vector3 = (_rig._mast.global_transform.basis.x).normalized()
	_push(sim, aft * 30.0 + Vector3.UP * 20.0, 0.2, 0.3)
	assert_ne(_rig.flex().whip_drawn_m(), Vector2.ZERO, "the mast bends")
	assert_eq(_rig._sail.transform, sail_before, "the sail's frame (the boom) stays the physics'")
	assert_eq(_rig._mast.transform, mast_before, "the mast's direction stays the physics'")
	assert_eq(_rig.windward_arm_offset(), arm_before, "the hands' place on the boom stays")


## A real reach over the default waves, the beginner's keys, as tools/matrix.sh sails it: each
## spring leaves its rest value. Prints the ranges for the report.
func _reach(wind_kt: float, heading_rad: float) -> Dictionary:
	var sim: WindsurferSim = _make(true, wind_kt)
	sim.wind_config.gusts_enabled = false
	sim.reset(Vector3.ZERO, heading_rad)
	var controller: PlayerController = PlayerController.new()
	controller.set_sail(sim.sail, sim.sailor_config)
	var controls: SimControls = SimControls.new()
	var aft: PackedFloat64Array = PackedFloat64Array()
	var across: PackedFloat64Array = PackedFloat64Array()
	var shake: PackedFloat64Array = PackedFloat64Array()
	var leech: PackedFloat64Array = PackedFloat64Array()
	for i: int in int(22.0 / DT):
		controller.update(sim.telemetry, controls, DT)
		sim.step(DT, controls)
		if sim.sailor_state == WindsurferSim.SailorState.FALLEN:
			_rig.pose_fallen(1.0, float(sim.fall_side))
			continue
		_pose(sim)
		_rig.shape_sail(sim.sail, sim.time_s, sim.air_density_kg_m3)
		if sim.time_s < 8.0:
			continue
		var whip: Vector2 = _rig.flex().whip_drawn_m()
		aft.append(whip.x)
		across.append(whip.y)
		shake.append(rad_to_deg(_rig.flex().head_shake_drawn_rad()))
		leech.append(_rig.flex().leech_shake)
	var result: Dictionary = {"aft": _spread(aft), "across": _spread(across), "shake": _spread(shake), "leech": _spread(leech)}
	gut.p("reach %d kt heading %.2f: whip aft m %s, across m %s, head shake deg %s, leech tremble %s" % [
		int(wind_kt), heading_rad, str(result["aft"]), str(result["across"]), str(result["shake"]), str(result["leech"])])
	return result


## [SD, least, most] of a list.
func _spread(values: PackedFloat64Array) -> Array[float]:
	var mean: float = 0.0
	var least: float = INF
	var most: float = -INF
	for v: float in values:
		mean += v
		least = minf(least, v)
		most = maxf(most, v)
	mean /= maxf(values.size(), 1)
	var square: float = 0.0
	for v: float in values:
		square += (v - mean) * (v - mean)
	return [snappedf(sqrt(square / maxf(values.size(), 1)), 0.0001), snappedf(least, 0.0001), snappedf(most, 0.0001)]


func test_on_a_reach_over_waves_at_18_and_24_kt_every_spring_leaves_rest_on_both_tacks() -> void:
	for case: Array in [[18.0, PI], [18.0, 0.0], [24.0, PI]]:
		var result: Dictionary = _reach(case[0], case[1])
		assert_gt(result["aft"][0], 0.005, "%d kt: the masthead whips fore and aft" % int(case[0]))
		assert_lt(maxf(-result["aft"][1], result["aft"][2]), RigFlex.WHIP_CAP_M, "within the cap")
		assert_gt(result["shake"][0], 0.05, "%d kt: the head shakes" % int(case[0]))
		assert_lt(maxf(-result["shake"][1], result["shake"][2]), RigFlex.SHAKE_CAP_DEG, "within the cap")


func test_the_weight_costs_little_per_board() -> void:
	var sim: WindsurferSim = _make()
	_settle(sim)
	var flex: RigFlex = _rig.flex()
	var mast: Node3D = _rig._mast
	var runs: int = 8000
	# The loop's own work (the clock and the foot's speed moved on) timed alone, then with weigh().
	var start_us: int = Time.get_ticks_usec()
	for i: int in runs:
		sim.time_s += DT
		sim.rig.foot_velocity.z += 0.01 * sin(i * 0.3)
	var loop_us: int = Time.get_ticks_usec() - start_us
	start_us = Time.get_ticks_usec()
	for i: int in runs:
		sim.time_s += DT
		sim.rig.foot_velocity.z += 0.01 * sin(i * 0.3)
		flex.weigh(_holder, mast, 1.0, sim.sail_config.mast_m, false)
	var per_board_us: float = float(Time.get_ticks_usec() - start_us - loop_us) / runs
	gut.p("weigh(): %.2f us per board per tick, %.3f ms for 21 boards" % [per_board_us, per_board_us * 21.0 / 1000.0])
	assert_lt(per_board_us * 21.0 / 1000.0, 0.05, "21 boards under 0.05 ms a tick")
