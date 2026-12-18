class_name FigureBodyCues
extends RefCounted
## What the physics' body says about the figure's joints (graphics overhaul, track F, task F1.1 and
## F1.2, 18 December 2026). The simulation's sailor is a point of mass on springy legs that hangs
## in a harness and holds a boom (PHYSICS_SPEC.md section 7.5); the figure's hips already sit at
## that point (FigureSkeleton._place_pelvis). The fields read here say HOW the body got there and
## what it carries: how far the knees have given, how far the body hangs back and drops, whether
## the sail has pulled it in, how hard the hands and the harness pull, how the feet press, how
## near a fall it is and whether it is in the air. This turns them into a few eased numbers that
## the skeleton shares out over its joints. It moves nothing by itself: the hips are not moved by
## these fields a second time (they move the centre of mass already).
##
## Every field read here is a plain number or vector of WindsurferSim or its telemetry, so it
## reaches a LAN puppet (BoardSnapshot copies every script variable of those parts). Time is the
## simulation's (dt from FigureSkeleton._time_step): a negative dt (the first pose, a reset, a gap
## over half a second) puts every number straight on its target.
##
## The numbers that tune the look are named below with where they come from; an estimate says so.
## Each one's range in real sailing is in Documentation/reports/graphics_overhaul/notes_figure.md.

## The knees' give the figure draws at most (m). The physics' legs travel 0.25 m before their stop
## (SailorConfig.leg_travel_m); its centre of mass alternates by a few centimetres a tick at 24 kt
## (sailor_polish_6nov.md, section 8), which the hips' spring filters.
const KNEE_BEND_MAX_M: float = 0.25
## Hanging back this far behind the feet the arms are fully long (m). Estimate: in real sailing at
## 18 to 24 kt the physics hangs the body back 0.1 to 0.4 m (notes_figure.md, the range table),
## and a sailor hanging back that far from the boom has straight arms (boards.co.uk, "Speed and
## control": arms nearly straight in the harness).
const HANG_BACK_LONG_ARMS_M: float = 0.3
## Pulled in this far toward the sail the arms are as bent as standing (m). Estimate, from the
## physics: pulled_in_m reaches 0.1 to 0.3 m just before a catapult (notes_figure.md).
const PULLED_IN_FULL_M: float = 0.25
## The arms' own share of the rig's pull at which they are fully at work (N). Estimate: video 07's
## harness takes 780 N of an 85 kg rider's pull (research/docs_and_tools.md, section 3); a person
## holds about a third of that steadily with bent arms.
const ARMS_FULL_LOAD_N: float = 300.0
## Below this pull in the hands there is nothing to work against (N), the arms are easy.
const ARMS_EASY_LOAD_N: float = 40.0
## The near-fall shares: the body starts to counter at the first share of the limit and counters
## fully at the second (estimate: the physics' fall needs the share at 1 for tip_time_s; a sailor
## feels it coming from about half way).
const BRACE_FROM_SHARE: float = 0.5
const BRACE_FULL_SHARE: float = 1.0
## In the air: PH43's launch coupling runs from 0 (the hull carrying) to 1 (the kit in the air). In
## the lake's chop at 24 kt it is above 0.5 on a third of the ticks (the hull skips from crest to
## crest, notes_figure.md): that is the knees' work, not a jump. So the legs tuck only when the kit
## has been in the air for a while: the coupling above AIR_COUPLING for longer than AIR_FROM_S, fully
## from AIR_FULL_S (estimates: video 01's jump is 2.35 s in the air, research/docs_and_tools.md,
## section 3; a skip over a chop crest a tenth of a second).
const AIR_COUPLING: float = 0.7
const AIR_FROM_S: float = 0.2
const AIR_FULL_S: float = 0.5
## The harness line's jolt that gives a full twitch (N): harness_jolt_n (the line's rope, which is
## off in the game: SailorConfig.harness_line_stiffness_n_m is 0, so this is 0) or the line's tension
## rising faster than JOLT_RATE_FROM_N_S (the board rising under the sailor jerks the line), fully at
## JOLT_RATE_FULL_N_S (estimates; the tension's rate in real sailing is in notes_figure.md).
const JOLT_FULL_N: float = 300.0
const JOLT_RATE_FROM_N_S: float = 1500.0
const JOLT_RATE_FULL_N_S: float = 4000.0
## The twitch dies away over this long (s) after the jolt is gone (estimate: a stiff PU line).
const JOLT_DECAY_S: float = 0.15

## How quickly the numbers follow (critically damped springs, radians a second; a step is followed
## within about 4 / omega seconds). The loads and the press at the hips' own rate (FigureSkeleton
## BODY_OMEGA, about 2 Hz): the body shows what the physics does over a quarter of a second and
## not its tick-to-tick jitter. The near-fall: a sailor reacts within a third of a second and
## comes back over about half a second (two springs: up and down).
const LOAD_OMEGA: float = 14.0
const PRESS_OMEGA: float = 10.0
const BRACE_UP_OMEGA: float = 12.0
const BRACE_DOWN_OMEGA: float = 7.0
const AIR_OMEGA: float = 12.0

## The physics' knee give, clamped (m): positive = the knees have bent, the body sits lower than
## its posture wants (WindsurferSim.knee_bend_m). Not eased: the hips' spring eases it, as it does
## the centre of mass it is part of.
var knee_bend_m: float = 0.0
## How far the body hangs back from the boom (0 to 1 of HANG_BACK_LONG_ARMS_M) and how far the
## sail has pulled it in (0 to 1 of PULLED_IN_FULL_M), eased.
var hang_back_share: float = 0.0
var pulled_in_share: float = 0.0
## The one-body drop of a body hanging back (m, WindsurferSim.one_body_drop_m), eased.
var drop_m: float = 0.0
## The rig's pull on the body (N): all of it, the part the harness line carries and the part the
## arms carry (the rest), eased; and the arms' work as a share (0 easy, 1 fully at work).
var pull_n: float = 0.0
var harness_n: float = 0.0
var arms_n: float = 0.0
var arms_work: float = 0.0
## The feet: the toes against the heels (+1 all on the toes, the leeward rail; -1 on the heels) and
## the weight on the back foot (0 all on the front foot, 1 all on the back foot), eased.
var toes_press: float = 0.0
var back_foot_share: float = 0.5
## The near-falls (0 in balance, 1 countering fully), eased: over the sail (a catapult coming),
## back to windward, and off the feet sideways.
var brace_lee: float = 0.0
var brace_windward: float = 0.0
var brace_tip: float = 0.0
## In the air (0 on the water, 1 fully tucked), eased; and how long the kit has been in the air (s).
var airborne: float = 0.0
var air_time_s: float = 0.0
## The harness line's twitch (0 still, 1 a full jolt) and its phase (radians); how fast the line's
## eased tension rises (N/s, the jolt's second source).
var jolt: float = 0.0
var jolt_phase_rad: float = 0.0
var tension_rate_n_s: float = 0.0
## The feet's roll moment as the physics passes it to the deck (Telemetry.toes_share, + the toes),
## eased: not drawn (it swings from -1 to +1 tick by tick), kept for the range table.
var toes_moment: float = 0.0

var _hang: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _pulled: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _drop: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _pull: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _harness: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _arms: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _toes: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _back_foot: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _lee: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _windward: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _tip: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _air: FigureSkeleton.Spring = FigureSkeleton.Spring.new()
var _toes_moment: FigureSkeleton.Spring = FigureSkeleton.Spring.new()


## One tick. `leeward` is the side the sail is on (+1 starboard, -1 port: the side the body faces),
## `hooked` whether the figure hangs in its harness (FigureSkeleton.hooked of the last tick), `dt`
## the simulation's time since the last pose (negative: straight on the targets).
func read(sim: WindsurferSim, leeward: float, hooked: bool, dt: float) -> void:
	knee_bend_m = clampf(sim.knee_bend_m, -KNEE_BEND_MAX_M, KNEE_BEND_MAX_M)
	hang_back_share = clampf(_hang.follow(clampf(sim.hang_back_m / HANG_BACK_LONG_ARMS_M, 0.0, 1.0), LOAD_OMEGA, dt), 0.0, 1.0)
	pulled_in_share = clampf(_pulled.follow(clampf(sim.pulled_in_m / PULLED_IN_FULL_M, 0.0, 1.0), LOAD_OMEGA, dt), 0.0, 1.0)
	drop_m = maxf(_drop.follow(maxf(sim.one_body_drop_m, 0.0), LOAD_OMEGA, dt), 0.0)
	var harness_before_n: float = harness_n
	_read_loads(sim, hooked, dt)
	_read_feet(sim, leeward, dt)
	_read_near_falls(sim, dt)
	_read_air(sim, dt)
	_read_jolt(sim, harness_before_n, dt)


## In the air: the time the launch coupling has stayed above AIR_COUPLING, and the tuck from it.
func _read_air(sim: WindsurferSim, dt: float) -> void:
	if dt < 0.0 or sim.launch_coupling < AIR_COUPLING:
		air_time_s = 0.0
	else:
		air_time_s += dt
	var tuck: float = smoothstep(AIR_FROM_S, AIR_FULL_S, air_time_s)
	airborne = clampf(_air.follow(tuck, AIR_OMEGA, dt), 0.0, 1.0)


## The rig's pull on the body and who carries it. The physics hangs the body in a line from the hips
## to the grip and lets the line carry as much of the pull as its direction allows (harness_tension_n
## along that line, WindsurferSim._apply_rig_forces); the arms carry what is left of hand_force_world.
## A figure that is not hooked in carries all of it in its arms.
func _read_loads(sim: WindsurferSim, hooked: bool, dt: float) -> void:
	var pull: Vector3 = sim.hand_force_world
	var grip_world: Vector3 = sim.body.point_world(sim.hand_grip_body)
	var line: Vector3 = grip_world - sim.sailor.position
	var line_dir: Vector3 = line.normalized() if line.length() > 1e-3 else Vector3.UP
	var in_line: float = maxf(sim.harness_tension_n, 0.0) if hooked else 0.0
	var arms: Vector3 = pull - line_dir * in_line
	pull_n = maxf(_pull.follow(pull.length(), LOAD_OMEGA, dt), 0.0)
	harness_n = maxf(_harness.follow(in_line, LOAD_OMEGA, dt), 0.0)
	arms_n = maxf(_arms.follow(arms.length(), LOAD_OMEGA, dt), 0.0)
	arms_work = clampf((arms_n - ARMS_EASY_LOAD_N) / (ARMS_FULL_LOAD_N - ARMS_EASY_LOAD_N), 0.0, 1.0)


## The feet's press. The toes against the heels: the rail the feet press (rail_press, +1 the
## starboard rail) is the toes when it is the leeward rail (the sailor faces the sail, the toes point
## to leeward), plus the rider's own toes-and-heels press (feet_roll_press, + the toes). The weight
## between the feet: where the feet's pressure point is between the straps (Telemetry.back_foot_share,
## from feet_body, which the trim press and the rider's back-foot press move).
func _read_feet(sim: WindsurferSim, leeward: float, dt: float) -> void:
	var toes: float = clampf(sim.rail_press * signf(leeward) + sim.feet_roll_press, -1.0, 1.0)
	toes_press = clampf(_toes.follow(toes, PRESS_OMEGA, dt), -1.0, 1.0)
	var back: float = clampf(sim.telemetry.back_foot_share, 0.0, 1.0)
	back_foot_share = clampf(_back_foot.follow(back, PRESS_OMEGA, dt), 0.0, 1.0)
	toes_moment = _toes_moment.follow(clampf(sim.telemetry.toes_share, -1.0, 1.0), PRESS_OMEGA, dt)


## How near each kind of fall is, as how hard the body counters it (0 to 1): the physics' shares of
## the fall limits (WindsurferSim.lee_fall_share, windward_fall_share, tipping_share), counted from
## BRACE_FROM_SHARE. Quick to come, slower to go.
func _read_near_falls(sim: WindsurferSim, dt: float) -> void:
	brace_lee = _follow_brace(_lee, _brace_of(sim.lee_fall_share), dt)
	brace_windward = _follow_brace(_windward, _brace_of(sim.windward_fall_share), dt)
	brace_tip = _follow_brace(_tip, _brace_of(sim.tipping_share), dt)


static func _brace_of(share: float) -> float:
	return smoothstep(BRACE_FROM_SHARE, BRACE_FULL_SHARE, share)


static func _follow_brace(spring: FigureSkeleton.Spring, target: float, dt: float) -> float:
	var omega: float = BRACE_UP_OMEGA if target > spring.value else BRACE_DOWN_OMEGA
	return clampf(spring.follow(target, omega, dt), 0.0, 1.0)


## The harness line's twitch: a jolt (the board rising under the sailor pulls the line: harness_jolt_n,
## or the line's eased tension rising fast) sets it at once; it dies away over JOLT_DECAY_S. The phase
## runs on with the simulation's time. `harness_before_n` is the eased tension of the last tick.
func _read_jolt(sim: WindsurferSim, harness_before_n: float, dt: float) -> void:
	var kick: float = clampf(sim.harness_jolt_n / JOLT_FULL_N, 0.0, 1.0)
	if dt < 0.0:
		jolt = kick
		jolt_phase_rad = 0.0
		tension_rate_n_s = 0.0
		return
	if dt > 0.0:
		tension_rate_n_s = (harness_n - harness_before_n) / dt
	kick = maxf(kick, smoothstep(JOLT_RATE_FROM_N_S, JOLT_RATE_FULL_N_S, tension_rate_n_s))
	jolt = maxf(kick, jolt * exp(-dt / JOLT_DECAY_S))
	jolt_phase_rad = fposmod(jolt_phase_rad + TAU * FigureSkeleton.LINE_TWITCH_HZ * dt, TAU)
