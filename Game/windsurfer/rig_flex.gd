class_name RigFlex
extends RefCounted
## How the rig gives under the sail's load, for the picture only (graphics overhaul, wave 1, tasks
## R1.1 to R1.3; Documentation/reports/graphics_overhaul/sources_rig.md has every mapping with its
## source). RigVisuals owns one, calls update() from shape_sail() and hands the results to the
## cloth's and the mast's shaders. Nothing here feeds back into the physics (CLAUDE.md, rule 2).
##
## Three things move with the load:
## - the twist (R1.1): the top of the sail opens to leeward. With the strip sail on, the picture
##   draws the strip sail's own twist (SailModel.strip_top_twist_rad). With it off (the game's
##   default), the twist the strip sail would have in the same wind and at the same angle of attack:
##   its steady answer from a table (SailTwistTable, made by Game/dev/make_sail_twist_table.gd),
##   eased with the strip sail's own lag (SailConfig.strip_twist_lag_s, 0.2 s). The shape up the sail
##   is the strip sail's: none below SailConfig.strip_twist_start of the luff (above the boom, so
##   the boom's chord and the foot never move), then straight up to the head.
## - the mast to leeward (R1.2): the wind tunnel's law (Zhang et al. 2025, Fig. 7): the masthead
##   stands about 0.11 m to leeward with no load (the rigged mast's set) and moves out 2.2 to
##   2.6 mm more per pascal of load (the apparent wind's pressure times the lift coefficient, which
##   is the lift over the area). A short, damped spring follows that, so a gust or a landing shows.
##   Up the mast it has the shape of a beam on two supports, the foot's joint and the boom
##   (mast_bend_share(), R2.0): the part above the boom leans and curves.
## - the loose leech (R1.3, wave 3): when the head has twisted off (turned further than the sail's
##   angle of attack, so the head spills the wind: strong wind, a gust) the top panels turn off a
##   little further and the loose cloth between the top battens falls away, still (leech_open); only
##   when the sail is eased toward luffing does the leech tremble by centimetres (leech_slack).
## And from wave 2 (R2.1): the belly's depth breathes a few per cent with the load (the tunnel's
## Fig. 5d), the cloth behind the mast goes soft and then hollow by the angle of attack, and the
## flow's stall shows by thirds of the height (the strips' own, or the table of their steady answers).

# --- The twist (R1.1) ---------------------------------------------------------------------
## The most head twist drawn, degrees. A guard for a sail turned square to the wind on a run (the
## strip sail's steady answer past the stall); sailing to windward and on a reach stays far below.
const TWIST_HEAD_MAX_DEG: float = 40.0
## The twist's shape up the sail (graphics overhaul wave 3, point 3: "the twist and the loose leech
## are one thing"). The amount is the physics' (the top batten's twist, above); the shape is the
## frames': in video 14 at 52 to 54.5 s and video 07 at 7.0 s the top two or three panels fall away to
## leeward as one smooth curve while the sail below stays nearly as sheeted (research/
## sail_from_videos.md, b and c). So the twist grows slowly above strip_twist_start and steepens over
## the top panels: at a share s of the way from strip_twist_start to the head, (1 - w) s + w s^3 of the
## head's, w = TWIST_TOP_WEIGHT (the strip sail's own shape is the straight line, w = 0). The top
## batten keeps the physics' twist (head_share()). w is an ESTIMATE read off the frames: the middle
## of the sail twists about a fifth of the head's, where the straight line gave a half, and the top
## two or three panels take most of it.
const TWIST_TOP_WEIGHT: float = 0.8

# --- The mast to leeward (R1.2) -------------------------------------------------------------
## The masthead's sideways set with almost no load, m: 109 to 112 mm off the plane of the sail's
## lower part (Zhang et al. 2025, Fig. 7, the HGO 8.0 rigged in the wind tunnel; Documentation/
## reports/sail_strips/data/zhang_fig7_masthead_deflection.csv). The battens' push on the mast.
const MAST_SET_M: float = 0.11
## How much further the masthead moves to leeward per pascal of load (pressure x lift
## coefficient), m: 2.2 to 2.6 mm (the same figure, outhaul on; RESEARCH.md, section 2), the middle
## of that. Measured up to about 40 Pa of load; a bending beam stays straight-line elastic, so the
## game's 50 to 150 Pa take the same rate (an extrapolation).
const MAST_LEE_M_PER_PA: float = 0.0024
## The most drawn to leeward at the masthead, m: a guard only (a catapult's spike of lift).
const MAST_LEE_MAX_M: float = 0.6
## The loaded mast's swing, Hz, and its damping ratio: ESTIMATES. No measurement was found (a web
## search on 18 December 2026 found none for a windsurf mast). A cantilever's first mode,
## f = 1.875^2 / (2 pi) x sqrt(EI / (m L^4)), with the mast above the boom (L = 3.8 m), a race
## mast's bending stiffness EI of about 3700 N m2 (a mid-span bend of some 0.15 m under 30 kg over
## 4.5 m, the IMCS test) and some 1.5 kg per metre of mast, sleeve and cloth gives about 2 Hz; the
## sail's air damps it strongly (0.4: a gust's step overshoots by about a quarter).
const MAST_SPRING_HZ: float = 2.0
const MAST_SPRING_DAMPING: float = 0.4
## The spring is stepped in pieces no longer than this, s, so it is stable at any tick.
const SPRING_SUBSTEP_S: float = 1.0 / 120.0

# --- The loose leech (R1.3) -----------------------------------------------------------------
## How far the head has twisted off: the head's twist less the sail's angle of attack, degrees. At
## 0 the head stands edge-on to the apparent wind (it is turned as far as the boom meets the wind),
## beyond it the head spills the wind and the leech there has no pressure to hold it. The leech is
## slack from LEECH_SLACK_FROM_DEG to fully slack at LEECH_SLACK_FULL_DEG: LOOK NUMBERS. In real
## sailing (rig_ranges.gd) a 12 kt reach is far below 0 (nothing moves), 18 kt about 3 (a little),
## 24 kt and a gust's peak 4 to 6 (more). A sail trimmed with a loose leech wrinkles between the top
## battens, more in strong wind and in gusts (research/sail_flex_look.md, sections 1 and 2).
const LEECH_SLACK_FROM_DEG: float = 0.0
const LEECH_SLACK_FULL_DEG: float = 8.0
## The sail's load coefficient (RigVisuals.sail_load) at and above which the leech is held tight by
## the pressure (kept for the tests and the record: wave 3 drives the tremble by the angle of attack,
## LEECH_SOFT_FROM_DEG, because in strong wind the physics' twist lowers the load coefficient of a
## sail that is still fully loaded, and a loaded sail does not tremble). A look number.
const LEECH_TAUT_LOAD: float = 0.75
## Below this angle of attack the eased sail's leech loses its pressure and trembles, degrees, full
## where the physics' sail luffs (SailConfig.alpha_luff_deg); the leech goes a little before the luff
## (RigFlex.LUFF_SOFT_FROM_DEG, 5). A look number.
const LEECH_SOFT_FROM_DEG: float = 6.0
## How much further the top panels turn off when the head has fully twisted off (leech_open 1),
## degrees at the head, from LEECH_OPEN_FROM_V of the luff up on a smooth curve: the loose leech of the
## top panels falling away like a flag of the same cloth (video 14 at 53 and 54.5 s). A look number.
const LEECH_OPEN_TWIST_DEG: float = 8.0
const LEECH_OPEN_FROM_V: float = 0.6
## The leech's tremble follows the flag's rule as the flutter does (RigVisuals.FLAP_HZ_PER_MS): a
## nearly constant Strouhal number, frequency x length / wind speed, 0.2 to 0.3 (Virot et al. 2013),
## here 0.25 over the free cloth between the battens at the leech, about the short leech battens'
## length (0.35 m, build_rig_models.py SHORT_BATTEN_M).
const LEECH_STROUHAL: float = 0.25
const LEECH_PANEL_M: float = 0.35
## The fastest tremble drawn, Hz: the picture's shape changes once per physics tick (60 Hz), and
## much above a seventh of that a ripple reads as noise. A look limit.
const LEECH_TREMBLE_MAX_HZ: float = 8.0
## How fast the slack comes and goes, per second (as RigVisuals.FLUTTER_RATE).
const LEECH_SLACK_RATE: float = 3.0
## A time step at or above this is a jump (the first tick, a reset, a board not posed for a long
## while): everything takes its shape at once, s (as drawn_rig.gd's snap).
const SNAP_FROM_S: float = 0.5

# --- The belly by the load (R2.1) ----------------------------------------------------------
## How much deeper the belly gets per pascal of load (the pressure across the cloth: the wind's
## pressure times the load coefficient), as a share of the rigged depth: Zhang et al. 2025, Fig. 5d
## (the 3rd batten's greatest depth over its chord, outhaul on): 6.32 % at 1 degree of attack, 6.45
## at 16.5 degrees in 6 m/s and 6.58 % in 8 m/s, which is about 0.0009 of the depth per Pa between 10
## and 50 Pa. The cams and the battens hold the profile: an eased sail keeps its belly (6.3 % at 1
## degree), so the load adds only these few per cent. Measured up to about 50 Pa; the game's 60 to
## 150 Pa take the same rate (an extrapolation), capped at BELLY_LOAD_MAX_PA.
const BELLY_DEPTH_PER_PA: float = 0.0009
const BELLY_LOAD_MAX_PA: float = 150.0

# --- The luff by the angle of attack (R2.1) -------------------------------------------------
## Below this angle of attack the cloth behind the mast goes soft (a ripple there), degrees, full at
## the angle where the physics' sail starts to luff (SailConfig.alpha_luff_deg, 2 degrees). 5 degrees
## is where the sail's load coefficient falls through RigVisuals.FLUTTER_NONE_LOAD (0.45: the luff
## starts to collapse, on the tunnel's curve, PH28): the same place the old load rule put it, now
## from the angle the physics has.
const LUFF_SOFT_FROM_DEG: float = 5.0
## How fast the luff's ripple and hollow come and go, per second (as RigVisuals.FLUTTER_RATE).
const LUFF_RATE: float = 3.0

# --- The stall by height (R2.1) --------------------------------------------------------------
## A height's stalled share (1 - the strips' attached) is drawn from STALL_DRAW_FROM (nothing
## below: a working sail's strips sit at 0.9 to 1 attached, the logistic's tail) to full at
## STALL_DRAW_FULL. Look numbers.
const STALL_DRAW_FROM: float = 0.2
const STALL_DRAW_FULL: float = 0.7

# --- Weight (round 3, track I: Max, 19 December 2026, "mast and loose leech should also move when
# mass inertia, so when you hit waves the sail moves accordingly") -------------------------------
# Springs of the picture's own, driven by how the physics' rig accelerates (RigFrame.foot_velocity
# and angular_velocity, the hull's own yaw and pitch, differenced over sim.time_s) and by how fast
# the sail's lift changes (SailModel.lift_n). They bend the mast's top, twist the head and shake the
# leech; they never move the rig's direction, the boom or the hands (plan round 3, rule 4). Still
# sailing gives exactly zero. Sources: sources_r3_weight.md.
## The masthead's lag per m/s2 of the rig's acceleration across the mast, m per m/s2: ESTIMATE
## (.sim_output/inertia/INVESTIGATION.md item 1 in -graphics-rig): the mast above the boom as a
## cantilever loaded by its own mass, 1.5 kg/m x L^4 / (8 EI) with L = 3.2 m and EI 3700 N m2.
const WHIP_M_PER_MS2: float = 0.005
## The most the whip bends the masthead, m: a soft cap (tanh) so a one-tick spike of the
## differenced acceleration cannot throw it further than a mast bends under a hard landing. ESTIMATE.
const WHIP_CAP_M: float = 0.25
## The head's shake: a spring on the head's twist, Hz and damping ratio: ESTIMATES (the top panels'
## cloth and battens against the leech's tension; the investigation's first guess).
const SHAKE_HZ: float = 3.0
const SHAKE_DAMPING: float = 0.3
## How far the head twists per unit of the lift's relative rate (the lift's change per second over
## the lift), degrees per (1/s): a load that rises fast throws the head off, one that falls lets it
## close, and the spring overshoots and settles. A LOOK NUMBER (no measurement exists).
const SHAKE_DEG_PER_LIFT_RATE: float = 0.6
## How far the head twists per m/s2 of the masthead's acceleration across the sail (the head's cloth
## lags its mast), degrees per m/s2. A LOOK NUMBER.
const SHAKE_DEG_PER_MS2: float = 0.2
## The most extra twist the shake draws, degrees (soft cap).
const SHAKE_CAP_DEG: float = 6.0
## Below this lift the relative rate is taken over this, N (a slack sail has no leech to shake).
const SHAKE_LIFT_FLOOR_N: float = 150.0
## The leech's tremble after a shake: full at this much head shake, degrees, and fading with this
## time constant, s (so it dies in about 0.3 s): LOOK NUMBERS. The tremble is today's (leech_slack's
## phase at the Strouhal rate), only its size is lent.
const LEECH_SHAKE_FULL_DEG: float = 4.0
const LEECH_SHAKE_MAX: float = 0.6
const LEECH_SHAKE_FADE_S: float = 0.1
# The same in radians and radians per second, worked out once (21 boards a tick).
const WHIP_OMEGA: float = TAU * MAST_SPRING_HZ
const SHAKE_OMEGA: float = TAU * SHAKE_HZ
const SHAKE_RAD_PER_LIFT_RATE: float = SHAKE_DEG_PER_LIFT_RATE * PI / 180.0
const SHAKE_RAD_PER_MS2: float = SHAKE_DEG_PER_MS2 * PI / 180.0
const SHAKE_CAP_RAD: float = SHAKE_CAP_DEG * PI / 180.0
const LEECH_SHAKE_FULL_RAD: float = LEECH_SHAKE_FULL_DEG * PI / 180.0
## The weight's springs are stepped in pieces no longer than this, s: one physics tick. Stable and
## close (omega x step 0.31 at SHAKE_HZ, under the 2 where the step method goes unstable), and half
## the cost of SPRING_SUBSTEP_S for 21 boards.
const WEIGHT_SUBSTEP_S: float = 1.0 / 60.0
## Below these the weight's springs are at rest (exactly zero): m, rad and the tremble's share.
const REST_WHIP_M: float = 1e-4
const REST_SHAKE_RAD: float = 2e-4
const REST_LEECH: float = 1e-3

## The weight's strength, for dev views only: `--weight=<x>` after `--` on the command line scales
## the whip's and the shake's drive (0 off, as before round 3; 1 as built, the game's; 2, 3 ...), for
## before-and-after pictures of the same run (tools/screenshot.sh passes it on). The caps stay.
static var weight_strength: float = _strength_from_command_line()


static func _strength_from_command_line() -> float:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--weight="):
			return maxf(arg.trim_prefix("--weight=").to_float(), 0.0)
	return 1.0

## The weight's state (weigh()): the masthead's whip, m, along the drawn mast's aft axis (x, toward
## the clew) and across the sail (y, along the sail's normal, the cloth's +z), and its rate, m/s.
var mast_whip_m: Vector2 = Vector2.ZERO
var mast_whip_rate_ms: Vector2 = Vector2.ZERO
## The masthead's acceleration across the mast the physics' rig gives it, m/s2 (x aft, y across),
## last tick, for tests and the run's ranges.
var rig_accel_ms2: Vector2 = Vector2.ZERO
## The head's extra twist from the shake, rad (to leeward positive, as head_twist_rad), its rate,
## and the leech's tremble lent by it (0 to LEECH_SHAKE_MAX).
var head_shake_rad: float = 0.0
var head_shake_rate: float = 0.0
var leech_shake: float = 0.0
var _weight_time_s: float = NAN
var _last_head_velocity: Vector3 = Vector3.ZERO
var _last_lift_n: float = 0.0


## What update() worked out, for RigVisuals and the tests.
## The top batten's twist (rad): the strip sail's own, or the table's eased by the lag.
var top_twist_rad: float = 0.0
## The twist at the head, the drawn quantity (rad): the top batten's carried on up the straight
## line to the head (head_share()).
var head_twist_rad: float = 0.0
## Whether the twist came from the strip sail (true) or from the table (false).
var from_strips: bool = false
## How far the masthead is drawn to leeward, m (positive; RigVisuals gives it the belly's side), and
## how fast it moves, m/s.
var mast_lee_m: float = MAST_SET_M
var mast_lee_rate_ms: float = 0.0
## How far the upper leech has opened (0 to 1, wave 3): the head twisted further than the sail meets
## the wind, so the loose cloth of the top panels falls away to leeward between the battens, still
## (a loaded sail does not tremble).
var leech_open: float = 0.0
## How slack the leech is as the sail is eased toward luffing, 0 (tight) to 1: there it trembles;
## and the tremble's phase (rad).
var leech_slack: float = 0.0
var leech_phase_rad: float = 0.0
## The belly's depth over the rigged depth (1 with no load, a few per cent more loaded; R2.1).
var belly_depth_share: float = 1.0
## The cloth behind the mast (R2.1): how soft it is (0 to 1, a ripple there) and how hollow (0 to 1,
## pushed in from the leeward side once the sail luffs).
var luff_ripple: float = 0.0
var luff_hollow: float = 0.0
## How much of the flow has let go in the lower, the middle and the upper third of the sail (x, y,
## z: 0 attached to 1 stalled, as drawn: STALL_DRAW_FROM to STALL_DRAW_FULL of the stalled share),
## and whether it came from the strips' own arrays (the board that holds them) or from the table.
var stall_bands: Vector3 = Vector3.ZERO
var stall_from_strips: bool = false
# The stalled shares before the drawing's thresholds, eased (the table's path).
var _stalled_share: Vector3 = Vector3.ZERO


## One tick of the picture: `sail` the simulation's sail, `air_density_kg_m3` its air, `dt` the
## time since the last update by the simulation's clock (at or above SNAP_FROM_S: take the shape at
## once), `flutter` the cloth's flutter now (0 to 1: a flapping sail is drawn by the flutter, not by
## the leech).
func update(sail: SailModel, air_density_kg_m3: float, dt: float, flutter: float) -> void:
	var snap: bool = dt >= SNAP_FROM_S
	_update_twist(sail, air_density_kg_m3, dt, snap)
	_update_mast(sail, dt, snap)
	_update_leech(sail, dt, snap, flutter)
	_update_belly(sail, air_density_kg_m3, dt, snap)
	_update_luff(sail, dt, snap)
	_update_stall(sail, air_density_kg_m3, dt, snap)


## One tick of the weight (round 3, track I), from RigVisuals._set_cloth. `holder` is the node that
## holds the rig (the windsurfer, whose `sim` is read as RigVisuals._air_density() does; none, or a
## sailor who has fallen: everything at rest), `mast` the drawn mast (its world axes: x toward the
## clew square to the mast, y up the mast, z along the sail's normal), `belly_side` the leeward side
## along that normal, `mast_m` the masthead's height above the foot, `quiet` true while the sail
## flips or is slack (the lift jumps there in one tick: no kick to the head). Eased by sim.time_s;
## a gap of SNAP_FROM_S or more, or the clock going back, puts everything at rest.
func weigh(holder: Node, mast: Node3D, belly_side: float, mast_m: float, quiet: bool) -> void:
	var sim: WindsurferSim = holder.get("sim") as WindsurferSim if holder != null else null
	if sim == null or weight_strength <= 0.0 or sim.sailor_state == WindsurferSim.SailorState.FALLEN:
		_rest_weight(NAN)
		return
	# The drawn mast's axes in the world: the holder stands on the board (WindsurferNode puts it at
	# the body's place each tick) and the rig at its origin, so the board's basis times the mast's
	# own (cheaper than global_transform, which the moving board makes dirty every tick).
	var axes: Basis = sim.body.basis * mast.transform.basis
	var mast_up: Vector3 = axes.y.normalized()
	var head_velocity: Vector3 = sim.rig.foot_velocity + sim.rig.angular_velocity.cross(mast_up * mast_m)
	var lift_n: float = absf(sim.sail.lift_n)
	var dt: float = sim.time_s - _weight_time_s
	if is_nan(_weight_time_s) or dt < 0.0 or dt >= SNAP_FROM_S:
		_rest_weight(sim.time_s)
	elif dt > 0.0:
		var accel: Vector3 = (head_velocity - _last_head_velocity) / dt
		# The mast's x and z are unit vectors (RigVisuals._pose_rig); only its y is stretched.
		rig_accel_ms2 = Vector2(accel.dot(axes.x), accel.dot(axes.z))
		var lift_rate: float = (lift_n - _last_lift_n) / dt / maxf(lift_n, SHAKE_LIFT_FLOOR_N)
		# The springs over `dt`: the whip toward the lag the acceleration asks for, the head's shake
		# toward the twist the lift's rate and the masthead's sideways acceleration ask for (none while
		# `quiet`), the leech's tremble lent by the shake (written out here: one call less per board).
		var whip_omega: float = WHIP_OMEGA
		var shake_omega: float = SHAKE_OMEGA
		var strength: float = weight_strength
		var whip_target: Vector2 = -WHIP_M_PER_MS2 * strength * rig_accel_ms2
		# (A tick of exactly one substep is one, not two by rounding.)
		var steps: int = maxi(1, ceili(dt / WEIGHT_SUBSTEP_S - 1e-6))
		var h: float = dt / steps
		# The head's cloth lags its masthead: the masthead thrown to leeward leaves the head to windward.
		# The masthead's own whip is taken from the step before (one substep late: invisible).
		var side: float = signf(belly_side)
		var lift_twist: float = 0.0 if quiet else SHAKE_RAD_PER_LIFT_RATE * strength * lift_rate
		var accel_twist: float = 0.0 if quiet else -SHAKE_RAD_PER_MS2 * strength * side
		var whip_accel: Vector2 = Vector2.ZERO
		for i: int in steps:
			var shake_target: float = lift_twist + accel_twist * (rig_accel_ms2.y + whip_accel.y)
			whip_accel = whip_omega * whip_omega * (whip_target - mast_whip_m) - 2.0 * MAST_SPRING_DAMPING * whip_omega * mast_whip_rate_ms
			mast_whip_rate_ms += whip_accel * h
			mast_whip_m += mast_whip_rate_ms * h
			var shake_accel: float = shake_omega * shake_omega * (shake_target - head_shake_rad) - 2.0 * SHAKE_DAMPING * shake_omega * head_shake_rate
			head_shake_rate += shake_accel * h
			head_shake_rad += head_shake_rate * h
		var whip_bound: float = 2.0 * WHIP_CAP_M
		mast_whip_m = mast_whip_m.clamp(Vector2(-whip_bound, -whip_bound), Vector2(whip_bound, whip_bound))
		head_shake_rad = clampf(head_shake_rad, -2.0 * SHAKE_CAP_RAD, 2.0 * SHAKE_CAP_RAD)
		var tremble: float = minf(absf(head_shake_rad) / LEECH_SHAKE_FULL_RAD, 1.0) * LEECH_SHAKE_MAX
		leech_shake = maxf(tremble, leech_shake * exp(-dt / LEECH_SHAKE_FADE_S))
		# At rest is exactly at rest: below a tenth of a millimetre and a hundredth of a degree the
		# springs stop (an exponential fade never reaches zero by itself).
		if mast_whip_m.length() < REST_WHIP_M and mast_whip_rate_ms.length() < REST_WHIP_M * whip_omega:
			mast_whip_m = Vector2.ZERO
			mast_whip_rate_ms = Vector2.ZERO
		if absf(head_shake_rad) < REST_SHAKE_RAD and absf(head_shake_rate) < REST_SHAKE_RAD * shake_omega:
			head_shake_rad = 0.0
			head_shake_rate = 0.0
		if leech_shake < REST_LEECH:
			leech_shake = 0.0
	_weight_time_s = sim.time_s
	_last_head_velocity = head_velocity
	_last_lift_n = lift_n


## Everything of the weight at rest (a fall, a reset, a gap), the clock at `time_s`.
func _rest_weight(time_s: float) -> void:
	mast_whip_m = Vector2.ZERO
	mast_whip_rate_ms = Vector2.ZERO
	rig_accel_ms2 = Vector2.ZERO
	head_shake_rad = 0.0
	head_shake_rate = 0.0
	leech_shake = 0.0
	_weight_time_s = time_s


## The masthead's whip as drawn, m (x aft, y across along the sail's normal): the state under a soft
## cap of WHIP_CAP_M.
func whip_drawn_m() -> Vector2:
	return Vector2(WHIP_CAP_M * tanh(mast_whip_m.x / WHIP_CAP_M), WHIP_CAP_M * tanh(mast_whip_m.y / WHIP_CAP_M))


## The head's extra twist as drawn, rad: the shake under a soft cap of SHAKE_CAP_DEG.
func head_shake_drawn_rad() -> float:
	return SHAKE_CAP_RAD * tanh(head_shake_rad / SHAKE_CAP_RAD)


func _update_belly(sail: SailModel, air_density_kg_m3: float, dt: float, snap: bool) -> void:
	var load_pa: float = 0.5 * air_density_kg_m3 * sail.aws_ms * sail.aws_ms * RigVisuals.sail_load(sail.cl, sail.cd)
	var target: float = belly_depth_for(load_pa)
	var lag_s: float = maxf(sail.config.strip_twist_lag_s, 1e-3)
	var share: float = 1.0 if snap else 1.0 - exp(-dt / lag_s)
	belly_depth_share += (target - belly_depth_share) * share


func _update_luff(sail: SailModel, dt: float, snap: bool) -> void:
	var air: float = clampf(sail.aws_ms / 3.0, 0.0, 1.0)
	var alpha_deg: float = rad_to_deg(sail.alpha_rad)
	var luff_deg: float = sail.config.alpha_luff_deg
	var ripple_target: float = luff_ripple_for(alpha_deg, luff_deg) * air
	var hollow_target: float = luff_hollow_for(alpha_deg, luff_deg, sail.is_luffing) * air
	luff_ripple = ripple_target if snap else move_toward(luff_ripple, ripple_target, LUFF_RATE * dt)
	luff_hollow = hollow_target if snap else move_toward(luff_hollow, hollow_target, LUFF_RATE * dt)


func _update_stall(sail: SailModel, air_density_kg_m3: float, dt: float, snap: bool) -> void:
	stall_from_strips = strips_on(sail) and sail._strips != null and sail._strips.attached.size() > 0
	if stall_from_strips:
		# The strips' own flow, which already lags (SailStrips.solve()): drawn as it is.
		_stalled_share = stalled_by_band(sail._strips.attached, sail._strips.eta)
	else:
		var target: Vector3 = steady_stalled_bands(sail.config, sail.aws_ms, sail.alpha_rad, air_density_kg_m3)
		# The strips' own lag (SailStrips.solve()): stall_lag_chords mean chords of the wind's travel.
		var mean_chord_m: float = sail.config.area_m2 / maxf(sail.config.luff_m * sail.config.strip_axis_share, 0.1)
		var lag_s: float = sail.config.strip_stall_lag_chords * mean_chord_m / maxf(sail.aws_ms, 1.0)
		var share: float = 1.0 if snap else 1.0 - exp(-dt / maxf(lag_s, 1e-3))
		_stalled_share += (target - _stalled_share) * share
	for band: int in 3:
		stall_bands[band] = stall_drawn(_stalled_share[band])


## The stalled shares before the drawing's thresholds (x lower, y middle, z upper third), for tests.
func stalled_shares() -> Vector3:
	return _stalled_share


func _update_twist(sail: SailModel, air_density_kg_m3: float, dt: float, snap: bool) -> void:
	from_strips = strips_on(sail)
	if from_strips:
		# The strip sail's twist already lags the load (SailStrips.solve()): drawn as it is.
		top_twist_rad = sail.strip_top_twist_rad
	else:
		var target: float = steady_top_twist_rad(sail.config, sail.aws_ms, sail.alpha_rad, air_density_kg_m3)
		var lag_s: float = maxf(sail.config.strip_twist_lag_s, 1e-3)
		var share: float = 1.0 if snap else 1.0 - exp(-dt / lag_s)
		top_twist_rad += (target - top_twist_rad) * share
	var head_max: float = deg_to_rad(TWIST_HEAD_MAX_DEG)
	head_twist_rad = clampf(top_twist_rad * head_share(sail.config), 0.0, head_max)


func _update_mast(sail: SailModel, dt: float, snap: bool) -> void:
	var target: float = mast_lee_target_m(sail.lift_n, sail.config.area_m2)
	if snap:
		mast_lee_m = target
		mast_lee_rate_ms = 0.0
		return
	# A damped spring toward the target: x'' = w^2 (target - x) - 2 zeta w x'.
	var omega: float = TAU * MAST_SPRING_HZ
	var steps: int = maxi(1, ceili(dt / SPRING_SUBSTEP_S))
	var h: float = dt / steps
	for i: int in steps:
		var acceleration: float = omega * omega * (target - mast_lee_m) - 2.0 * MAST_SPRING_DAMPING * omega * mast_lee_rate_ms
		mast_lee_rate_ms += acceleration * h
		mast_lee_m += mast_lee_rate_ms * h
	mast_lee_m = clampf(mast_lee_m, 0.0, MAST_LEE_MAX_M)


func _update_leech(sail: SailModel, dt: float, snap: bool, flutter: float) -> void:
	var twisted_off_deg: float = rad_to_deg(head_twist_rad) - rad_to_deg(absf(sail.alpha_rad))
	var open_target: float = leech_open_for(twisted_off_deg, sail.aws_ms, flutter)
	leech_open = open_target if snap else move_toward(leech_open, open_target, LEECH_SLACK_RATE * dt)
	var target: float = leech_slack_for(rad_to_deg(sail.alpha_rad), sail.config.alpha_luff_deg, sail.aws_ms, flutter)
	leech_slack = target if snap else move_toward(leech_slack, target, LEECH_SLACK_RATE * dt)
	leech_phase_rad = fposmod(leech_phase_rad + TAU * leech_tremble_hz(sail.aws_ms) * dt, TAU)


## Whether the sail is the strip sail (SailConfig.strip_sail), read from the sail's own state: the
## model's copy of the switch, which travels to a LAN puppet with the rest of the state
## (BoardSnapshot), where the config is the other PC's own copy. SailModel has no public getter for
## it (a wish in physics_requests_rig.md), so its field is read here, read only.
static func strips_on(sail: SailModel) -> bool:
	return sail._strip_on


## The twist at the head over the twist at the top batten: the top batten sits at strip_twist_top of
## the luff (a share of the straight line from the tack to the head), so at twist_shape() of its share
## from strip_twist_start to the head, and the head at 1.
static func head_share(config: SailConfig) -> float:
	var span: float = maxf(1.0 - config.strip_twist_start, 0.05)
	var top_share: float = clampf((config.strip_twist_top - config.strip_twist_start) / span, 0.05, 1.0)
	return 1.0 / twist_shape(top_share)


## The twist's share of the head's at a share `s` (0 to 1) of the way from strip_twist_start to the
## head: (1 - w) s + w s^3 (TWIST_TOP_WEIGHT; the same in sail_cloth.gdshaderinc).
static func twist_shape(s: float) -> float:
	var share: float = clampf(s, 0.0, 1.0)
	return (1.0 - TWIST_TOP_WEIGHT) * share + TWIST_TOP_WEIGHT * share * share * share


## The strip sail's steady twist of its top batten (rad) in an even wind of `aws_ms` meeting the
## sail at `alpha_rad`, from SailTwistTable. The table is the default 8.0's; another sail of the same
## traced shape twists as the 8.0 does at the pressure times its own mean chord over the 8.0's: the
## opening moment grows as pressure x area x chord and the spring's stiffness as the area
## (SailStrips.build()), so their ratio goes as pressure x chord. A backwinded sail twists the same
## way to its own leeward side (the angle's size is used).
static func steady_top_twist_rad(config: SailConfig, aws_ms: float, alpha_rad: float, air_density_kg_m3: float) -> float:
	var mean_chord_m: float = config.area_m2 / maxf(config.luff_m * config.strip_axis_share, 0.1)
	var pressure_pa: float = 0.5 * air_density_kg_m3 * aws_ms * aws_ms * mean_chord_m / SailTwistTable.MEAN_CHORD_M
	var table_speed_ms: float = sqrt(2.0 * pressure_pa / SailTwistTable.AIR_DENSITY_KG_M3)
	return deg_to_rad(table_top_twist_deg(table_speed_ms, rad_to_deg(absf(alpha_rad))))


## The table's twist (degrees) at a wind speed (m/s, the table's air) and an angle of attack
## (degrees): straight between its rows and columns, held at its ends. Below the first row it falls
## straight to none in no wind.
static func table_top_twist_deg(speed_ms: float, alpha_deg: float) -> float:
	var speeds: Array[float] = SailTwistTable.SPEEDS_MS
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var values: Array[float] = SailTwistTable.TOP_TWIST_DEG
	var row: int = _cell(speeds, speed_ms)
	var column: int = _cell(angles, alpha_deg)
	var row_share: float = clampf((speed_ms - speeds[row]) / (speeds[row + 1] - speeds[row]), 0.0, 1.0)
	var column_share: float = clampf((alpha_deg - angles[column]) / (angles[column + 1] - angles[column]), 0.0, 1.0)
	var width: int = angles.size()
	var low: float = lerpf(values[row * width + column], values[row * width + column + 1], column_share)
	var high: float = lerpf(values[(row + 1) * width + column], values[(row + 1) * width + column + 1], column_share)
	var twist_deg: float = lerpf(low, high, row_share)
	if speed_ms < speeds[0]:
		twist_deg *= maxf(speed_ms, 0.0) / speeds[0]
	return twist_deg


## The masthead's place to leeward the load asks for, m: the set plus the tunnel's rate times the
## load in pascal (the lift over the area: the pressure times the lift coefficient).
static func mast_lee_target_m(lift_n: float, area_m2: float) -> float:
	var load_pa: float = absf(lift_n) / maxf(area_m2, 0.1)
	return minf(MAST_SET_M + MAST_LEE_M_PER_PA * load_pa, MAST_LEE_MAX_M)


## The mast's sideways bend at `height_m` above the mast foot as a share of the masthead's (R2.0).
## A mast is not clamped at the boom: it stands on a joint at its foot, free to turn, and is held
## sideways at the boom (by the boom, the sailor's arms and the harness), and the sail loads the
## part above the boom. That is a beam on two supports with its top overhanging, under an even
## load on the overhang (stiffness even along the mast; Roark's simple beam with an overhang). With
## r = (foot to boom) / (boom to masthead):
## - above the boom, at a share s of the way to the masthead: (4 r s + s^2 (6 - 4 s + s^2)) / (4 r + 3).
##   The 4 r s is the lean (the beam turns at the boom), the rest the curve of a beam clamped there
##   (wave 1's shape, which this becomes when r goes to 0);
## - below it, at a share t of the way up from the foot: -2 r^2 t (1 - t^2) / (4 r + 3), a small bow
##   the other way (2.7 % of the masthead's at most on the 8.0), with no kink at the boom.
## A load that falls toward the head with the chord, or a share of the sail's load on the luff
## below the boom, changes it by under 0.01 of the masthead's at every height (a test solves the
## beam by numbers). The same formula is in mast_bend.gdshaderinc (the tube and the cloth bend
## together).
static func mast_bend_share(height_m: float, boom_height_m: float, mast_m: float) -> float:
	var span_m: float = maxf(boom_height_m, 0.01)
	var overhang_m: float = maxf(mast_m - boom_height_m, 0.01)
	var r: float = span_m / overhang_m
	if height_m <= boom_height_m:
		var t: float = clampf(height_m / span_m, 0.0, 1.0)
		return -2.0 * r * r * t * (1.0 - t * t) / (4.0 * r + 3.0)
	var s: float = clampf((height_m - boom_height_m) / overhang_m, 0.0, 1.0)
	return (4.0 * r * s + s * s * (6.0 - 4.0 * s + s * s)) / (4.0 * r + 3.0)


## How far the upper leech has opened (0 to 1, still: wave 3): the further the head has twisted off
## (`twisted_off_deg`, its twist less the angle of attack), the more the loose cloth of the top panels
## falls away between the battens; none in no wind, none where the whole cloth flaps.
static func leech_open_for(twisted_off_deg: float, aws_ms: float, flutter: float) -> float:
	var twisted_off: float = smoothstep(LEECH_SLACK_FROM_DEG, LEECH_SLACK_FULL_DEG, twisted_off_deg)
	var air: float = clampf(aws_ms / 3.0, 0.0, 1.0)
	return twisted_off * air * (1.0 - clampf(flutter, 0.0, 1.0))


## How slack the leech is as the sail is eased (0 to 1, it trembles): from LEECH_SOFT_FROM_DEG of
## attack down to where the physics' sail luffs (`luff_deg`) the leech loses its pressure; none on a
## loaded sail (wave 3: a loaded sail does not tremble), none in no wind, and none where the whole
## cloth flaps (`flutter` 1, drawn by the flutter). The angle's size counts (backwinded as well).
static func leech_slack_for(alpha_deg: float, luff_deg: float, aws_ms: float, flutter: float) -> float:
	var eased: float = 1.0 - smoothstep(luff_deg, maxf(LEECH_SOFT_FROM_DEG, luff_deg + 0.5), absf(alpha_deg))
	var air: float = clampf(aws_ms / 3.0, 0.0, 1.0)
	return eased * air * (1.0 - clampf(flutter, 0.0, 1.0))


## The belly's depth over the rigged depth at a load (the pressure across the cloth, Pa): the
## tunnel's few per cent per 100 Pa (BELLY_DEPTH_PER_PA), the load capped at BELLY_LOAD_MAX_PA.
static func belly_depth_for(load_pa: float) -> float:
	return 1.0 + BELLY_DEPTH_PER_PA * clampf(load_pa, 0.0, BELLY_LOAD_MAX_PA)


## How soft the cloth behind the mast is (0 to 1) at an angle of attack (degrees; its size counts,
## a backwinded sail luffs from the other side): none from LUFF_SOFT_FROM_DEG up, full at the
## angle where the physics' sail luffs (`luff_deg`, SailConfig.alpha_luff_deg) and below.
static func luff_ripple_for(alpha_deg: float, luff_deg: float) -> float:
	return 1.0 - smoothstep(luff_deg, maxf(LUFF_SOFT_FROM_DEG, luff_deg + 0.5), absf(alpha_deg))


## How hollow the cloth behind the mast is (0 to 1): once the physics says the sail luffs
## (SailModel.is_luffing: the angle of attack under alpha_luff_deg), the wind meets the luff on its
## leeward face and pushes the front of the belly in, more as the angle falls to nothing.
static func luff_hollow_for(alpha_deg: float, luff_deg: float, is_luffing: bool) -> float:
	if not is_luffing:
		return 0.0
	return 1.0 - smoothstep(0.0, maxf(luff_deg, 0.1), absf(alpha_deg))


## The strip sail's steady stalled share in the lower, the middle and the upper third (x, y, z, 0 to
## 1) in an even wind of `aws_ms` at `alpha_rad`, from SailStallTable, read at the same speed as the
## twist (the pressure times the mean chord over the 8.0's, steady_top_twist_rad()).
static func steady_stalled_bands(config: SailConfig, aws_ms: float, alpha_rad: float, air_density_kg_m3: float) -> Vector3:
	var mean_chord_m: float = config.area_m2 / maxf(config.luff_m * config.strip_axis_share, 0.1)
	var pressure_pa: float = 0.5 * air_density_kg_m3 * aws_ms * aws_ms * mean_chord_m / SailTwistTable.MEAN_CHORD_M
	var table_speed_ms: float = sqrt(2.0 * pressure_pa / SailTwistTable.AIR_DENSITY_KG_M3)
	return table_stall_bands(table_speed_ms, rad_to_deg(absf(alpha_rad)))


## The stall table's three bands at a wind speed (m/s, the table's air) and an angle of attack
## (degrees): straight between its rows and columns, held at its ends.
static func table_stall_bands(speed_ms: float, alpha_deg: float) -> Vector3:
	var speeds: Array[float] = SailTwistTable.SPEEDS_MS
	var angles: Array[float] = SailTwistTable.ANGLES_DEG
	var values: Array[float] = SailStallTable.STALLED
	var bands: int = SailStallTable.BANDS
	var row: int = _cell(speeds, speed_ms)
	var column: int = _cell(angles, alpha_deg)
	var row_share: float = clampf((speed_ms - speeds[row]) / (speeds[row + 1] - speeds[row]), 0.0, 1.0)
	var column_share: float = clampf((alpha_deg - angles[column]) / (angles[column + 1] - angles[column]), 0.0, 1.0)
	var width: int = angles.size()
	var result: Vector3 = Vector3.ZERO
	for band: int in bands:
		var low: float = lerpf(values[(row * width + column) * bands + band], values[(row * width + column + 1) * bands + band], column_share)
		var high: float = lerpf(values[((row + 1) * width + column) * bands + band], values[((row + 1) * width + column + 1) * bands + band], column_share)
		result[band] = lerpf(low, high, row_share)
	return result


## The mean stalled share (1 - attached) of the strips in each third of the sail's height, by each
## strip's middle (eta, its share of the line from the tack to the head): x the lower third, y the
## middle, z the upper. On the board that has the strips, every tick; and for the stall table
## (Game/dev/make_sail_stall_table.gd).
static func stalled_by_band(attached: PackedFloat64Array, eta: PackedFloat64Array) -> Vector3:
	var sums: Vector3 = Vector3.ZERO
	var counts: Vector3 = Vector3.ZERO
	for i: int in mini(attached.size(), eta.size()):
		var band: int = clampi(int(eta[i] * 3.0), 0, 2)
		sums[band] += 1.0 - attached[i]
		counts[band] += 1.0
	var result: Vector3 = Vector3.ZERO
	for band: int in 3:
		result[band] = sums[band] / counts[band] if counts[band] > 0.0 else 0.0
	return result


## How much of a height's stall is drawn (0 to 1) from its stalled share.
static func stall_drawn(stalled_share: float) -> float:
	return smoothstep(STALL_DRAW_FROM, STALL_DRAW_FULL, stalled_share)


## How fast the slack leech trembles, Hz: the Strouhal rule over the free panel, capped.
static func leech_tremble_hz(aws_ms: float) -> float:
	return minf(LEECH_STROUHAL * maxf(aws_ms, 0.0) / LEECH_PANEL_M, LEECH_TREMBLE_MAX_HZ)


## The cell of a rising list a value falls in: the index of its lower end (0 to size - 2).
static func _cell(list: Array[float], value: float) -> int:
	var index: int = 0
	while index < list.size() - 2 and value > list[index + 1]:
		index += 1
	return index
