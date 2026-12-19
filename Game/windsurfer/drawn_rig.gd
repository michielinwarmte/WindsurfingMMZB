class_name DrawnRig
extends RefCounted
## The rig as it is drawn, one step behind the physics' rig (sailor polish, 6 November 2026). Two
## things looked wrong when the rig was drawn exactly where the simulation holds it:
## - In the chop the physics' rig (RigFrame) jitters from one tick to the next: at 24 kt on the
##   lake the mast's top moved 27 cm in one tick a hundredth of the time (figure_motion.gd's
##   measurement), and the hands on the boom shook with it.
## - When the sail changes sides the physics turns the boom over in one tick (SailModel.sail_side
##   flips): in a gybe the clew jumped 4.4 m from one side to the other.
## So the drawn mast and boom follow the physics' through a critically damped spring (VisualMath.
## spring_vector): the tick-to-tick jitter goes, the real swings of the rig (the sheeting, the rig
## pulled to windward, a second or so) stay. The spring works in the board's level frame (its
## heading, not its heel and pitch), so the rig stays upright in the world as the board rolls
## under it, as the physics means. And when the sail changes sides the boom swings across round
## the mast: in a tack through the back of the board (the sail is sheeted in, the clew passes over
## the tail), in a gybe through the front (the rig flip: the clew goes round the nose), in the
## videos' time: 0.6 s on the plane to 1.6 s off it (FLIP_PLANING_S, FLIP_SLOW_S). The picture shows
## the change later than the physics makes it and ends where the physics has the rig; it never
## holds the rig anywhere the physics does not put it (round 2, rule 7). It only draws: nothing
## here feeds back into the physics (CLAUDE.md, rule 2).

## How quickly the drawn rig follows the physics' (radians a second: a jump is followed within
## about a fifth of a second; the tick-to-tick jitter, 30 times a second, is gone).
const FOLLOW_OMEGA: float = 22.0
## The drawn mast and boom turn at most this fast (radians a second). The physics' rig can turn in
## one tick: at a tack's flip the beginner's helm swings the rake from full back to full forward
## at once (PlayerController, the rake follows the tack), which moved the mast's top 3.6 m in a
## fifth of a second even through the spring. A sailor throws a rig across in about half a second.
const MAST_MAX_RATE_RAD_S: float = 2.5
const BOOM_MAX_RATE_RAD_S: float = 4.0
## A change of sides: the boom on the other side of the board by at least this much (the x of its
## direction in the board's axes) and this far round from where it is drawn.
const FLIP_SIDE_X: float = 0.1
const FLIP_MIN_RAD: float = 0.5
## A swing through the tail (a boom sheeted in near the centreline) goes round at this rate (radians
## a second), taking at least FLIP_MIN_S.
const FLIP_RATE_RAD_S: float = 5.0
const FLIP_MIN_S: float = 0.35
## The gybe's rig flip, round the nose, takes as long as in the videos (graphics overhaul round 2,
## S1; Documentation/reports/video/INDEX.md, "Gybes: the flip"): 0.6 s on the plane (videos 01 and
## 02, frames at 0.1 s steps in sail_ref/v01_gybe_12.6-15.0_every0.1.png: the rig starts over at
## 13.8 s and stands on the new side at 14.4 s), 1.6 s with the board off the plane (video 03). In
## between it follows the board's speed at the flip: FLIP_PLANING_SPEED_MS is about where a slalom
## board planes (15 kt), FLIP_SLOW_SPEED_MS a board stopped in a gybe (the game's lake gybe at 18 kt
## flips at 2.9 m/s). The two speeds are ESTIMATES; the two times are measured.
const FLIP_PLANING_S: float = 0.6
const FLIP_SLOW_S: float = 1.6
const FLIP_PLANING_SPEED_MS: float = 8.0
const FLIP_SLOW_SPEED_MS: float = 3.0
## A tack's swing through the tail speeds up over the first FLIP_RAMP_SHARE of the time, goes round at
## an even pace and slows over the last FLIP_RAMP_SHARE (flip_ease). ESTIMATE.
const FLIP_RAMP_SHARE: float = 0.25
## The gybe's swing round the nose is let go, whipped over and caught (round 3, G2; video 01 at 0.1 s
## steps, sail_ref/v01_gybe_12.6-15.0_every0.1.png: slow while he lets go, over in 0.2 to 0.3 s, slow at
## the catch). The pace follows a tanh of this steepness (whip_ease): about 60 % of the turn in the middle
## 0.25 s of a 0.6 s flip and 80 % in the middle 0.26 s; its fastest pace is 2.5 times the mean. ESTIMATE
## fitted to those frames.
const WHIP_STEEPNESS: float = 5.0
## Through the gybe's flip the drawn mast is carried near upright, leaning forward by this much, and the
## sail turns round it there (round 3, G1; video 01: the front hand carries the mast forward and across).
## The physics throws its rake from about 25 degrees forward to 25 back in one tick at the swap
## (PlayerController); a mast drawn there lay over the sailor through the whole swing. ESTIMATE from the
## frames (the mast pushed out ahead of him by an arm's length as the sail turns, 15 to 20 degrees
## forward of upright, then near upright as it fills).
const GYBE_CARRY_FORWARD_RAD: float = 0.3
## From this share of the flip's time the carried mast goes to the physics' mast, one way only, and is
## on it when the flip ends (PLAN_ROUND3.md, rule 3: no lurch at the catch, no drift after it).
const GYBE_MAST_RETURN_FROM: float = 0.5
## A boom within this angle of the board's tail swings across through the tail (a tack); further
## out, through the nose (a gybe's rig flip).
const TACK_SWING_MAX_RAD: float = 0.9

## The drawn mast and boom, unit vectors in the board's axes, and whether the boom is swinging
## across now.
var mast_dir: Vector3 = Vector3.UP
var boom_dir: Vector3 = Vector3.BACK
var flipping: bool = false

# The state in the level frame (the board's heading, upright).
var _mast_level: Vector3 = Vector3.UP
var _mast_speed: Vector3 = Vector3.ZERO
var _boom_level: Vector3 = Vector3.BACK
var _boom_speed: Vector3 = Vector3.ZERO
var _has_pose: bool = false
# The swing across: the boom's start round the mast (its angle from the mast's forward, and its rise
# off the square), the angle to go round the mast (signed), how long it takes and how far it has got;
# whether it goes round the nose (a gybe), and where the mast was when it started (level frame).
var _flip_start_angle_rad: float = 0.0
var _flip_start_rise_rad: float = 0.0
var _flip_angle_rad: float = 0.0
var _flip_time_s: float = 0.0
var _flip_progress: float = 0.0
var _flip_round_nose: bool = false
var _flip_mast_start: Vector3 = Vector3.UP
# The board's speed this tick, m/s.
var _speed_ms: float = FLIP_PLANING_SPEED_MS


## Draws the rig exactly where the physics has it from now on (a reset, a waterstart).
func snap() -> void:
	_has_pose = false
	flipping = false


## One tick: the physics' mast and boom directions in the board's axes, the board's orientation in
## the world, the time since the last tick (by the simulation's clock; negative, or a gap over half
## a second: put straight where the physics has it), and the board's speed (m/s), which sets how
## long a gybe's rig flip takes.
func update(physics_mast: Vector3, physics_boom: Vector3, board_basis: Basis, dt: float,
		board_speed_ms: float = FLIP_PLANING_SPEED_MS) -> void:
	_speed_ms = board_speed_ms
	var level: Basis = level_basis(board_basis)
	# From the board's axes to the level frame and back.
	var to_level: Basis = level.transposed() * board_basis
	var mast_target: Vector3 = (to_level * physics_mast).normalized()
	var boom_target: Vector3 = (to_level * physics_boom).normalized()
	if not _has_pose or dt < 0.0 or dt > 0.5:
		_mast_level = mast_target
		_boom_level = boom_target
		_mast_speed = Vector3.ZERO
		_boom_speed = Vector3.ZERO
		flipping = false
		_has_pose = true
	else:
		# Through a gybe's flip the mast is carried (_gybe_mast, set with the boom); otherwise it follows.
		if not (flipping and _flip_round_nose):
			var mast_state: PackedVector3Array = VisualMath.spring_vector(_mast_level, _mast_speed, mast_target, FOLLOW_OMEGA, dt)
			var mast_now: Vector3 = _limited_turn(_mast_level, mast_state[0].normalized(), MAST_MAX_RATE_RAD_S * dt)
			_mast_speed = mast_state[1] if mast_now.is_equal_approx(mast_state[0].normalized()) else (mast_now - _mast_level) / dt
			_mast_level = mast_now
		_follow_boom(boom_target, physics_boom, to_level, dt, mast_target)
	var to_board: Basis = to_level.transposed()
	mast_dir = (to_board * _mast_level).normalized()
	boom_dir = (to_board * _boom_level).normalized()


## The board's heading as a frame: its forward direction made level, y straight up.
static func level_basis(board_basis: Basis) -> Basis:
	var aft: Vector3 = board_basis.z
	aft.y = 0.0
	if aft.length() < 1e-4:
		aft = board_basis.y.cross(board_basis.x)
		aft.y = 0.0
	aft = aft.normalized()
	var right: Vector3 = Vector3.UP.cross(aft).normalized()
	return Basis(right, Vector3.UP, aft)


## The boom: following the physics' through the spring, or swinging across round the mast when the
## sail has changed sides.
func _follow_boom(boom_target: Vector3, physics_boom: Vector3, to_level: Basis, dt: float,
		mast_target: Vector3) -> void:
	var drawn_board: Vector3 = to_level.transposed() * _boom_level
	var other_side: bool = signf(physics_boom.x) != signf(drawn_board.x) and absf(physics_boom.x) > FLIP_SIDE_X
	if not flipping and other_side and _boom_level.angle_to(boom_target) > FLIP_MIN_RAD:
		_start_flip(boom_target)
	if flipping:
		_flip_progress = minf(_flip_progress + dt / _flip_time_s, 1.0)
		if _flip_round_nose:
			_mast_level = gybe_mast(_flip_mast_start, mast_target, _flip_progress)
			_mast_speed = Vector3.ZERO
		var eased: float = flip_progress_eased()
		# Round the mast as it is drawn now (in a gybe it is carried while the boom goes round).
		var target_rise: float = asin(clampf(boom_target.dot(_mast_level), -1.0, 1.0))
		var round_the_mast: Vector3 = boom_round_mast(_mast_level, _flip_start_angle_rad + _flip_angle_rad * eased,
				lerpf(_flip_start_rise_rad, target_rise, eased))
		# The last part blends onto the physics' boom (its dip and its angle of the moment).
		_boom_level = round_the_mast.slerp(boom_target, smoothstep(0.75, 1.0, _flip_progress)).normalized()
		_boom_speed = Vector3.ZERO
		if _flip_progress >= 1.0:
			flipping = false
		return
	var boom_state: PackedVector3Array = VisualMath.spring_vector(_boom_level, _boom_speed, boom_target, FOLLOW_OMEGA, dt)
	var boom_now: Vector3 = _limited_turn(_boom_level, boom_state[0].normalized(), BOOM_MAX_RATE_RAD_S * dt)
	_boom_speed = boom_state[1] if boom_now.is_equal_approx(boom_state[0].normalized()) else (boom_now - _boom_level) / dt
	_boom_level = boom_now


## A direction turned from `from` toward `to` by at most `max_rad`.
static func _limited_turn(from: Vector3, to: Vector3, max_rad: float) -> Vector3:
	var angle: float = from.angle_to(to)
	if angle <= max_rad or angle < 1e-6:
		return to
	return from.slerp(to, max_rad / angle).normalized()


## Starts the swing across: round the mast through the tail (a tack, the boom near the
## centreline) or through the nose (a gybe's rig flip, the boom well out).
func _start_flip(boom_target: Vector3) -> void:
	flipping = true
	_flip_progress = 0.0
	_flip_mast_start = _mast_level
	_flip_start_angle_rad = angle_round_mast(_mast_level, _boom_level)
	_flip_start_rise_rad = asin(clampf(_boom_level.dot(_mast_level), -1.0, 1.0))
	var axis: Vector3 = _mast_level
	var from_flat: Vector3 = (_boom_level - axis * _boom_level.dot(axis)).normalized()
	var to_flat: Vector3 = (boom_target - axis * boom_target.dot(axis)).normalized()
	var short_way: float = from_flat.signed_angle_to(to_flat, axis)
	# The short way round passes the tail when both ends are aft of the mast's line across the
	# board; the boom of a tack is within TACK_SWING_MAX_RAD of the tail.
	var aft_now: float = from_flat.angle_to(Vector3.BACK)
	var through_tail: bool = aft_now < TACK_SWING_MAX_RAD
	var mid_way: Vector3 = from_flat.rotated(axis, 0.5 * short_way)
	var short_passes_tail: bool = mid_way.z > 0.0
	var angle: float = short_way
	if through_tail != short_passes_tail:
		angle = short_way - signf(short_way) * TAU
	_flip_angle_rad = angle
	_flip_round_nose = not through_tail
	if through_tail:
		_flip_time_s = maxf(absf(angle) / FLIP_RATE_RAD_S, FLIP_MIN_S)
	else:
		_flip_time_s = gybe_flip_time_s(_speed_ms)


## The mast through a gybe's flip at this share of its time (level frame): from where it was at the swap
## (`start`) it is carried to near upright and a little forward (GYBE_CARRY_FORWARD_RAD) by the middle of
## the swing, and from GYBE_MAST_RETURN_FROM on it goes to the physics' mast (`physics`) one way only,
## on it when the flip ends.
static func gybe_mast(start: Vector3, physics: Vector3, progress: float) -> Vector3:
	var carried: Vector3 = Vector3(0.0, cos(GYBE_CARRY_FORWARD_RAD), -sin(GYBE_CARRY_FORWARD_RAD))
	if progress < GYBE_MAST_RETURN_FROM:
		return start.slerp(carried, smoothstep(0.0, GYBE_MAST_RETURN_FROM, progress)).normalized()
	var back: float = flip_ease(inverse_lerp(GYBE_MAST_RETURN_FROM, 1.0, progress))
	return carried.slerp(physics, back).normalized()


## The forward direction square to `mast` (the reference the boom's angle round the mast is taken from).
static func _mast_forward(mast: Vector3) -> Vector3:
	var forward: Vector3 = Vector3.FORWARD - mast * mast.dot(Vector3.FORWARD)
	return forward.normalized() if forward.length() > 1e-4 else Vector3.RIGHT


## The boom's angle round `mast` from its forward (radians, signed round the mast).
static func angle_round_mast(mast: Vector3, boom: Vector3) -> float:
	var flat: Vector3 = boom - mast * boom.dot(mast)
	if flat.length() < 1e-4:
		return 0.0
	return _mast_forward(mast).signed_angle_to(flat.normalized(), mast)


## The boom at `angle_rad` round `mast` from its forward, risen `rise_rad` off square to the mast.
static func boom_round_mast(mast: Vector3, angle_rad: float, rise_rad: float) -> Vector3:
	var flat: Vector3 = _mast_forward(mast).rotated(mast, angle_rad)
	return (flat * cos(rise_rad) + mast * sin(rise_rad)).normalized()


## How far round the swing now under way is (0 to 1): a gybe's whip (whip_ease), a tack's even swing
## (flip_ease).
func flip_progress_eased() -> float:
	return whip_ease(_flip_progress) if _flip_round_nose else flip_ease(_flip_progress)


## The share of the flip's time gone (0 to 1; 0 when the boom is not swinging across).
func flip_progress() -> float:
	return _flip_progress if flipping else 0.0


## Whether the swing now under way is a gybe's flip round the nose.
func flipping_round_nose() -> bool:
	return flipping and _flip_round_nose


## How far round a gybe's swing is (0 to 1) at this share of its time: let go, whipped over, caught
## (WHIP_STEEPNESS; a tanh scaled to run from 0 to 1).
static func whip_ease(progress: float) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	var half: float = tanh(0.5 * WHIP_STEEPNESS)
	return 0.5 + 0.5 * tanh(WHIP_STEEPNESS * (p - 0.5)) / half


## How long a gybe's rig flip takes at this board speed (m/s): FLIP_PLANING_S on the plane,
## FLIP_SLOW_S off it, in a straight line between.
static func gybe_flip_time_s(board_speed_ms: float) -> float:
	var planing: float = clampf(inverse_lerp(FLIP_SLOW_SPEED_MS, FLIP_PLANING_SPEED_MS, board_speed_ms), 0.0, 1.0)
	return lerpf(FLIP_SLOW_S, FLIP_PLANING_S, planing)


## How far round the swing is (0 to 1) at this share of its time: an even pace between a speeding up
## and a slowing down of FLIP_RAMP_SHARE each (the pace's curve is a trapezoid).
static func flip_ease(progress: float) -> float:
	var p: float = clampf(progress, 0.0, 1.0)
	var ramp: float = FLIP_RAMP_SHARE
	var top_pace: float = 1.0 / (1.0 - ramp)
	if p < ramp:
		return 0.5 * top_pace * p * p / ramp
	if p > 1.0 - ramp:
		var left: float = 1.0 - p
		return 1.0 - 0.5 * top_pace * left * left / ramp
	return top_pace * (p - 0.5 * ramp)


## How long the swing now under way takes, s (0 when the boom is not swinging across).
func flip_time_s() -> float:
	return _flip_time_s if flipping else 0.0
