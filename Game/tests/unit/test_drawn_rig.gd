extends GutTest
## The drawn rig's flip in a gybe (DrawnRig; graphics overhaul round 2, S1): the physics swaps the
## boom to the other side in one tick, the picture swings it round the nose in the videos' time,
## 0.6 s on the plane and 1.6 s off it (Documentation/reports/video/INDEX.md, "Gybes: the flip"), on
## both tacks, by the simulation's clock, whatever the gap between the frames it is drawn in.

const DT: float = 1.0 / 60.0
## The boom let out on a broad reach, in the board's axes (+z aft).
const PORT_BOOM: Vector3 = Vector3(-0.9, 0.0, 0.44)
const STARBOARD_BOOM: Vector3 = Vector3(0.9, 0.0, 0.44)
const PLANING_SPEED_MS: float = 10.0
const SLOW_SPEED_MS: float = 2.0


## Runs one flip from `from_boom` to `to_boom` at `speed_ms`, drawn every `gap_ticks` ticks, and
## returns [the time the boom swings (s), the time from 10 % to 90 % of the way round (s), the largest
## turn in one drawn frame (rad), the distance from the physics' boom at the end, the whole turn (rad)].
func _flip(from_boom: Vector3, to_boom: Vector3, speed_ms: float, gap_ticks: int) -> Array[float]:
	var rig: DrawnRig = DrawnRig.new()
	rig.update(Vector3.UP, from_boom.normalized(), Basis.IDENTITY, -1.0, speed_ms)
	var dt: float = DT * gap_ticks
	var turned_rad: float = 0.0
	var turns: PackedFloat64Array = PackedFloat64Array()
	var largest_rad: float = 0.0
	var flipping_s: float = 0.0
	for i: int in int(3.0 / dt):
		var before: Vector3 = rig.boom_dir
		rig.update(Vector3.UP, to_boom.normalized(), Basis.IDENTITY, dt, speed_ms)
		var step_rad: float = Vector3(before.x, 0.0, before.z).signed_angle_to(Vector3(rig.boom_dir.x, 0.0, rig.boom_dir.z), Vector3.UP)
		turned_rad += step_rad
		turns.append(turned_rad)
		largest_rad = maxf(largest_rad, absf(step_rad))
		flipping_s += dt if rig.flipping else 0.0
	var whole_rad: float = turned_rad
	var t10: float = -1.0
	var t90: float = -1.0
	for k: int in turns.size():
		var share: float = turns[k] / whole_rad
		if t10 < 0.0 and share >= 0.1:
			t10 = (k + 1) * dt
		if t90 < 0.0 and share >= 0.9:
			t90 = (k + 1) * dt
	return [flipping_s, t90 - t10, largest_rad, rig.boom_dir.distance_to(to_boom.normalized()), absf(whole_rad)]


func test_the_gybe_flip_takes_the_videos_time_on_both_tacks() -> void:
	for pair: Array in [[PORT_BOOM, STARBOARD_BOOM, "port to starboard"], [STARBOARD_BOOM, PORT_BOOM, "starboard to port"]]:
		var planing: Array[float] = _flip(pair[0], pair[1], PLANING_SPEED_MS, 1)
		var slow: Array[float] = _flip(pair[0], pair[1], SLOW_SPEED_MS, 1)
		assert_almost_eq(planing[0], DrawnRig.FLIP_PLANING_S, 2.0 * DT, "%s on the plane: 0.6 s (videos 01, 02)" % pair[2])
		assert_almost_eq(slow[0], DrawnRig.FLIP_SLOW_S, 2.0 * DT, "%s off the plane: 1.6 s (video 03)" % pair[2])
		# Round the nose, not through the tail: well over half a turn.
		assert_gt(planing[4], PI, "%s: the clew goes round the nose" % pair[2])
		# Round 3, G2: let go, whipped over, caught (video 01): 10 % to 90 % of the way in 0.15 to 0.35 s of
		# the 0.6 s flip (round 2's "not a whip" rule is replaced).
		assert_between(planing[1], 0.15, 0.35, "%s: the swing whips over in its middle (%.2f s)" % [pair[2], planing[1]])
		assert_lt(planing[3], 0.01, "%s: it ends where the physics has the boom" % pair[2])
		assert_lt(slow[3], 0.01, "%s off the plane: it ends where the physics has the boom" % pair[2])


func test_the_flip_time_follows_the_board_speed() -> void:
	assert_almost_eq(DrawnRig.gybe_flip_time_s(12.0), DrawnRig.FLIP_PLANING_S, 1e-6, "on the plane")
	assert_almost_eq(DrawnRig.gybe_flip_time_s(1.0), DrawnRig.FLIP_SLOW_S, 1e-6, "stopped")
	var between: float = DrawnRig.gybe_flip_time_s(5.5)
	assert_true(between > DrawnRig.FLIP_PLANING_S and between < DrawnRig.FLIP_SLOW_S, "in between at 5.5 m/s")


func test_the_ease_is_smooth_and_ends_at_both_ends() -> void:
	assert_almost_eq(DrawnRig.flip_ease(0.0), 0.0, 1e-6, "starts at 0")
	assert_almost_eq(DrawnRig.flip_ease(1.0), 1.0, 1e-6, "ends at 1")
	var last: float = 0.0
	var largest_step: float = 0.0
	for i: int in range(1, 101):
		var now: float = DrawnRig.flip_ease(i / 100.0)
		assert_true(now >= last, "never turns back")
		largest_step = maxf(largest_step, now - last)
		last = now
	assert_lt(largest_step, 1.4 / 100.0, "its fastest pace is about 1.33 times the mean")


## Drawn every 1, 2 or 8 ticks the flip takes the same time by the simulation's clock and ends in the
## same place; no frame turns the boom further than the pace allows for its gap.
func test_the_flip_is_sane_at_tick_gaps() -> void:
	for gap: int in [1, 2, 8]:
		var planing: Array[float] = _flip(PORT_BOOM, STARBOARD_BOOM, PLANING_SPEED_MS, gap)
		assert_almost_eq(planing[0], DrawnRig.FLIP_PLANING_S, gap * DT + 1e-6, "gap %d: 0.6 s by the clock" % gap)
		assert_lt(planing[3], 0.01, "gap %d: ends where the physics has the boom" % gap)
		# The swing's pace at most 4 times its mean, times the gap (the whip's fastest is 3 times the mean,
		# round 3 G2; the boom also turns with the carried mast).
		var allowed_rad: float = 4.0 * planing[4] / DrawnRig.FLIP_PLANING_S * gap * DT + 0.02
		assert_lt(planing[2], allowed_rad, "gap %d: no frame jumps (%.2f rad)" % [gap, planing[2]])


## Round 3, G1 (PLAN_ROUND3.md rule 3): through a gybe's flip the drawn mast does not jump to the physics'
## new rake (thrown from 25 degrees forward to 25 back at the swap): it is carried near upright and forward,
## goes to the physics' mast from the middle of the swing one way only, and is within 2 degrees of it when the
## flip ends, with no lurch then and no drift after; on both tacks, at 1, 2 and 8 tick gaps, planing and slow.
func test_the_gybe_mast_is_carried_and_ends_on_the_physics_mast() -> void:
	var forward_mast: Vector3 = Vector3(0.0, cos(deg_to_rad(25.0)), -sin(deg_to_rad(25.0)))
	var back_mast: Vector3 = Vector3(0.0, cos(deg_to_rad(25.0)), sin(deg_to_rad(25.0)))
	for pair: Array in [[PORT_BOOM, STARBOARD_BOOM], [STARBOARD_BOOM, PORT_BOOM]]:
		for speed_ms: float in [PLANING_SPEED_MS, SLOW_SPEED_MS]:
			for gap: int in [1, 2, 8]:
				var rig: DrawnRig = DrawnRig.new()
				var dt: float = DT * gap
				rig.update(forward_mast, (pair[0] as Vector3).normalized(), Basis.IDENTITY, -1.0, speed_ms)
				var label: String = "%s kt-ish %.0f m/s gap %d" % ["port" if pair[0] == PORT_BOOM else "stb", speed_ms, gap]
				var most_back_deg: float = 0.0
				var last_angle: float = INF
				var turned_back: bool = false
				var was_flipping: bool = false
				for i: int in int(2.5 / dt):
					rig.update(back_mast, (pair[1] as Vector3).normalized(), Basis.IDENTITY, dt, speed_ms)
					if rig.flipping:
						was_flipping = true
						if rig.flip_progress() < DrawnRig.GYBE_MAST_RETURN_FROM:
							most_back_deg = maxf(most_back_deg, rad_to_deg(atan2(rig.mast_dir.z, rig.mast_dir.y)))
						else:
							var angle: float = rig.mast_dir.angle_to(back_mast)
							turned_back = turned_back or angle > last_angle + 1e-4
							last_angle = angle
					elif was_flipping:
						assert_lt(rad_to_deg(rig.mast_dir.angle_to(back_mast)), 2.0, "%s: on the physics' mast when the flip ends" % label)
						was_flipping = false
				assert_lt(most_back_deg, 1.0, "%s: never raked back over the sailor while the sail turns (%.1f deg)" % [label, most_back_deg])
				assert_false(turned_back, "%s: the mast goes to the physics' one way only" % label)
				assert_lt(rad_to_deg(rig.mast_dir.angle_to(back_mast)), 1.0, "%s: no drift after the flip" % label)


## A gap of more than half a second, or a reset, puts the boom straight where the physics has it.
func test_a_long_gap_snaps() -> void:
	var rig: DrawnRig = DrawnRig.new()
	rig.update(Vector3.UP, PORT_BOOM.normalized(), Basis.IDENTITY, -1.0, PLANING_SPEED_MS)
	rig.update(Vector3.UP, STARBOARD_BOOM.normalized(), Basis.IDENTITY, DT, PLANING_SPEED_MS)
	assert_true(rig.flipping, "the flip starts")
	rig.update(Vector3.UP, STARBOARD_BOOM.normalized(), Basis.IDENTITY, 0.6, PLANING_SPEED_MS)
	assert_false(rig.flipping, "a gap over 0.5 s ends it")
	assert_lt(rig.boom_dir.distance_to(STARBOARD_BOOM.normalized()), 1e-4, "on the physics' boom")
	rig.update(Vector3.UP, PORT_BOOM.normalized(), Basis.IDENTITY, DT, PLANING_SPEED_MS)
	rig.snap()
	rig.update(Vector3.UP, PORT_BOOM.normalized(), Basis.IDENTITY, DT, PLANING_SPEED_MS)
	assert_lt(rig.boom_dir.distance_to(PORT_BOOM.normalized()), 1e-4, "a reset snaps")
