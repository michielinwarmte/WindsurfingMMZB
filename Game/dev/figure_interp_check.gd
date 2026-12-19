extends SceneTree
## Does the screen show the sailor smoothly between physics ticks? (sailor polish, 6 November 2026;
## the detailed sailor's bones, graphics overhaul F2.1.) The physics runs 60 times a second; a monitor at
## 120 or 144 Hz draws two or more frames per tick. With physics interpolation on (project setting
## physics/common/physics_interpolation, CLAUDE.md rule 6) the engine draws every node part way between
## its last two ticks' places, but not a skeleton's bones: SkinnedSailor sets them itself every frame.
## This sails the windsurfer in the normal game loop at up to 240 frames a second and, every frame after
## everything else has run, reads where the bones themselves are drawn (the skeleton's bone poses,
## through the skeleton's interpolated transform) in the board's interpolated axes. A bone drawn between
## the ticks moves a little every frame; one set once a tick stays put for the tick and then jumps.
##
## It fails (exit code 1) when a bone takes one place for the whole tick too often, or when one frame
## carries most of a tick's movement too often (the bone steps at 60 Hz), or when a bone jumps in one
## frame further than STEP_LIMIT_M.
##
## Run it (from the repo root):
##   tools/godot.sh --headless --no-header --path Game -s res://dev/figure_interp_check.gd [-- --body=capsules]
## --body=capsules checks the capsule figure's parts instead (nodes, which the engine interpolates);
## --bones_once_a_tick sets the bones once a tick only (SkinnedSailor.draw_between_ticks off), to see the
## check fail as it should.

## The bones read (the detailed body), and the capsule parts at the same places (--body=capsules).
const BONES: PackedStringArray = ["hand_r", "lowerarm_r", "foot_r", "head", "pelvis", "index_02_r", "ball_r"]
const PARTS: PackedStringArray = ["HandRight", "FootRight", "Head", "Belly"]
const SECONDS: float = 8.0
## The ticks counted: after the start's settling, and only those in which the bone moved this much.
const SETTLE_S: float = 2.0
const MOVED_MIN_M: float = 0.002
## A tick fails when the bone took one place in all its frames, or when one frame carried more than
## this share of the tick's movement (drawn between the ticks, each of about four frames carries a
## quarter; uneven frame times give more). The check fails when more than this share of the counted
## ticks of a bone fail.
const ONE_FRAME_SHARE_MAX: float = 0.75
const FAILED_TICKS_MAX_SHARE: float = 0.1
## No bone moves further than this in one frame (a jump you would see).
const STEP_LIMIT_M: float = 0.05


## Reads the drawn places after every other node's frame (process_priority high: SkinnedSailor has set
## the bones by then).
class Reader extends Node:
	var check: Variant = null

	func _process(_delta: float) -> void:
		check.read_frame()


var _windsurfer: WindsurferNode
var _figure: SailorFigure
var _names: PackedStringArray = PackedStringArray()
var _bones: PackedInt32Array = PackedInt32Array()
var _started: bool = false
var _frames: int = 0
var _start_ms: int = 0
var _last_tick: int = -1
## Per thing read: its place in the last frame, its steps in the current tick (their sum, the largest,
## how many moved), and the counts.
var _last_place: PackedVector3Array = PackedVector3Array()
var _tick_path_m: PackedFloat64Array = PackedFloat64Array()
var _tick_largest_m: PackedFloat64Array = PackedFloat64Array()
var _tick_places: PackedInt32Array = PackedInt32Array()
var _ticks_counted: PackedInt32Array = PackedInt32Array()
var _ticks_one_place: PackedInt32Array = PackedInt32Array()
var _ticks_one_frame: PackedInt32Array = PackedInt32Array()
var _largest_step_m: PackedFloat64Array = PackedFloat64Array()
var _frames_in_tick: int = 0


func _process(_delta: float) -> bool:
	if not _started:
		_start()
		return false
	if Time.get_ticks_msec() - _start_ms > int(SECONDS * 1000.0):
		quit(_report())
	return false


func _start() -> void:
	_started = true
	Engine.max_fps = 240
	var capsules: bool = "--body=capsules" in OS.get_cmdline_user_args()
	SkinnedSailor.draw_between_ticks = not "--bones_once_a_tick" in OS.get_cmdline_user_args()
	SkinnedSailor.measure_cost = true
	_windsurfer = (load("res://windsurfer/windsurfer.tscn") as PackedScene).instantiate() as WindsurferNode
	_windsurfer.use_autopilot = true
	_windsurfer.effects_wanted = false
	_windsurfer.detailed_sailor = not capsules
	root.add_child(_windsurfer)
	_figure = _windsurfer.find_child("SailorFigure", true, false) as SailorFigure
	_names = PARTS if _figure.skinned == null else BONES
	for thing: String in _names:
		_bones.append(_figure.skinned.bone_index(thing) if _figure.skinned != null else -1)
	var count: int = _names.size()
	_last_place.resize(count)
	_tick_path_m.resize(count)
	_tick_largest_m.resize(count)
	_tick_places.resize(count)
	_ticks_counted.resize(count)
	_ticks_one_place.resize(count)
	_ticks_one_frame.resize(count)
	_largest_step_m.resize(count)
	var reader: Reader = Reader.new()
	reader.check = self
	reader.process_priority = 1000
	root.add_child(reader)
	_start_ms = Time.get_ticks_msec()
	print("figure_interp_check: %s, physics interpolation on: %s, ticks per second %d" % [
		"the detailed sailor's bones" if _figure.skinned != null else "the capsule figure's parts", physics_interpolation,
		Engine.physics_ticks_per_second])


## One frame: where each thing is drawn, in the board's drawn axes.
func read_frame() -> void:
	if _figure == null:
		return
	_frames += 1
	var tick: int = Engine.get_physics_frames()
	var settled: bool = _windsurfer.sim.time_s > SETTLE_S
	if tick != _last_tick:
		if _last_tick >= 0 and settled:
			_close_tick()
		_last_tick = tick
		_frames_in_tick = 0
	# Each frame's step belongs to the tick it lands in: the step into a tick's first frame (where a
	# bone set once a tick jumps) and the steps between its frames.
	var board: Transform3D = _windsurfer.get_global_transform_interpolated().affine_inverse()
	for i: int in _names.size():
		var place: Vector3 = board * _drawn_place(i)
		if _frames_in_tick == 0:
			_tick_path_m[i] = 0.0
			_tick_largest_m[i] = 0.0
			_tick_places[i] = 0
		if _frames > 1:
			var step_m: float = place.distance_to(_last_place[i])
			_tick_path_m[i] += step_m
			_tick_largest_m[i] = maxf(_tick_largest_m[i], step_m)
			if step_m > 1e-5:
				_tick_places[i] += 1
			if settled:
				_largest_step_m[i] = maxf(_largest_step_m[i], step_m)
		_last_place[i] = place
	_frames_in_tick += 1


## Where a thing is drawn: a bone through the skeleton's drawn transform, a capsule part as a node.
func _drawn_place(i: int) -> Vector3:
	if _figure.skinned != null:
		var skeleton: Skeleton3D = _figure.skinned.skeleton
		return skeleton.get_global_transform_interpolated() * skeleton.get_bone_global_pose(_bones[i]).origin
	return (_figure.find_child(_names[i], true, false) as Node3D).get_global_transform_interpolated().origin


## A tick is over (it had two frames or more): did each thing move in more than one of its frames, and
## was its movement spread over them?
func _close_tick() -> void:
	if _frames_in_tick < 2:
		return
	for i: int in _names.size():
		if _tick_path_m[i] < MOVED_MIN_M:
			continue
		_ticks_counted[i] += 1
		if _tick_places[i] < 2:
			_ticks_one_place[i] += 1
		elif _tick_largest_m[i] > ONE_FRAME_SHARE_MAX * _tick_path_m[i]:
			_ticks_one_frame[i] += 1


## Prints the counts; returns the exit code (0 smooth, 1 a failure).
func _report() -> int:
	var seconds: float = (Time.get_ticks_msec() - _start_ms) / 1000.0
	print("figure_interp_check: %d frames in %.1f s (%.0f a second)" % [_frames, seconds, _frames / seconds])
	# What the picture costs (for the notes): the board's visuals per tick (take_cost_ms().z, which holds
	# the bones' laying at the tick) and the bones' drawing in a frame.
	var cost: Vector3 = _windsurfer.take_cost_ms()
	var line: String = "figure_interp_check: the board's visuals %.3f ms a tick" % cost.z
	if _figure.skinned != null:
		var bones_us: Vector2 = _figure.skinned.take_cost_us()
		line += "; the bones %.3f ms at a tick and %.3f ms in a frame" % [bones_us.x / 1000.0, bones_us.y / 1000.0]
	print(line)
	var failed: bool = false
	for i: int in _names.size():
		var counted: int = maxi(_ticks_counted[i], 1)
		var bad: int = _ticks_one_place[i] + _ticks_one_frame[i]
		var ok: bool = float(bad) / float(counted) <= FAILED_TICKS_MAX_SHARE and _largest_step_m[i] <= STEP_LIMIT_M and _ticks_counted[i] > 0
		print("  %-11s %s: %d ticks with movement; one place for the whole tick in %d, one frame carrying over %.0f %% of it in %d; the largest step in a frame %.4f m (limit %.2f)" % [
			_names[i], "ok  " if ok else "FAIL", _ticks_counted[i], _ticks_one_place[i], 100.0 * ONE_FRAME_SHARE_MAX, _ticks_one_frame[i],
			_largest_step_m[i], STEP_LIMIT_M])
		failed = failed or not ok
	print("figure_interp_check: %s" % ("FAILED" if failed else "passed"))
	return 1 if failed else 0
