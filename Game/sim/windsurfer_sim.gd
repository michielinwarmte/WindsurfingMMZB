class_name WindsurferSim
extends RefCounted
## The whole windsurfer as one simulation: the hull as a rigid body, the sailor as a body
## of their own standing on it, the rig held between the two, the water under them, the
## wind over them, and the force models that connect them (PHYSICS_SPEC.md).
## step(dt, controls) advances the state; `telemetry` reports what happened. No Nodes:
## tests run this headless and the windsurfer scene copies the state onto the visuals.
##
## Two bodies (section 7.5). `body` is the hull (9 kg, plus the water it drags along).
## `sailor` is the sailor's centre of mass (75 kg). The legs connect them: a spring and
## damper from the posture the sailor wants (stance, lean and hang-back, set by the
## balance reflexes of section 15) to where the body actually is, carrying the weight and
## the pull of the sail into the feet, and giving under a jolt. The rig (8 kg, taken as
## weightless in motion) is held at the mast foot by the hull and at the boom by the hands:
## the sail force splits between the two, and what the hands hold is what the sailor leans
## against. The moments the sailor's body passes to the deck through the feet are worked
## out from where the hands and the feet are, so a sailor in balance sails the board flat
## and an overpowered one heels it, as on the water. The rig stands on the mast foot (a
## joint) and points the way the mast foot and the hands make it (`rig`): it pitches with
## the hull (or follows it a little behind, rig_pitch_follow_s) but does not roll with it, so
## the light hull can roll under the sailor without swinging the sail through the wind.
##
## Boards on threads (F1 no_wait). A race steps every board's simulation on a worker thread,
## side by side. In this engine, reading or writing a field of another object (body.basis,
## sailor_config.mass_kg, hull.heave_added_mass_kg), handing an object to a function's typed
## parameter, comparing an object with null, and making a new object, Array or Dictionary take
## one global engine lock, so the boards wait for each other there (Game/dev/thread_bench.gd);
## calling a method of another object, reading this object's own fields and all arithmetic on
## numbers and vectors take none. So in the substeps:
## - the configs' numbers are copies in this object's own fields, taken at the start of every
##   tick, of reset() and of waterstart() (_copy_configs(); each model copies its own the same
##   way). The configs are never changed inside a tick, so the copies are their numbers;
## - the controls are copied the same way at the start of every tick (_read_controls());
## - each function reads the body's, the sailor's and the models' fields it needs once, at its
##   top, into local variables (nothing changes them inside the function: the forces are only
##   collected), and hands its forces over with method calls (add_force_at(), ride());
## - every Basis a function takes as a parameter or keeps in a local variable comes from one
##   engine-wide pool under a lock too, so the hull's and the rig's axes are asked through their
##   methods (body.to_body(), body.heel_rad(), rig.to_world()), which hand no Basis over.
## The arithmetic is the same, in the same order: the answers are the same to the last bit.

var board_config: BoardConfig
var sail_config: SailConfig
var fin_config: FinConfig
var sailor_config: SailorConfig
var water_config: WaterConfig
## The sea state (Phase 5); null or disabled means flat water.
var wave_set_config: WaveSetConfig = null
## The place this simulation sails in (create_for()); null for the open water's default configs. Only
## its own lake waves are read here (set_waves(), PHYSICS_SPEC.md 9.17).
var environment: EnvironmentConfig = null
var wind_config: WindConfig
var sim_config: SimConfig
## The stance plan's switches (StanceCandidate, PHYSICS_SPEC.md 17.20): this board's own copy of the shared
## instance (StanceCandidate.active()), taken when the simulation is made, so every board gets the same switches
## and boards stepped side by side on threads share no object. Every field is off by default; nothing reads them
## yet (package P0). A package that reads one in the substeps copies it in _copy_configs(), as the configs are.
## (Not `stance`: that is the sailor's posture, below.)
var stance_candidate: StanceCandidate = null

## The hull.
var body: SimRigidBody = SimRigidBody.new()
## The sailor's centre of mass.
var sailor: SailorBody = SailorBody.new()
var mass_model: MassModel
var buoyancy: BuoyancyModel
var hull: HullModel
var fin: FinModel
var sail: SailModel
## Where the rig is and which way it points: on the mast foot, held in the sailor's frame.
var rig: RigFrame = RigFrame.new()
var wind: WindField
var water: WaterSurface
## The water as the hull feels it (the buoyancy grid and the hull model): on a lake's own waves its
## own view of them, each train averaged over the hull's wet bottom (LakeWaveField.set_footprint(),
## PHYSICS_SPEC.md 9.18), so the hull bridges the chop shorter than it; everywhere else the same
## surface as `water`. The fin, the rig in the water, the effects and the telemetry take `water`.
var hull_water: WaterSurface
var telemetry: Telemetry = Telemetry.new()

## Density of the air (kg/m3): 1.225 at sea level; a place brings its own (EnvironmentConfig,
## create_for()). The sail's force and the sailor's windage scale with it.
var air_density_kg_m3: float = 1.225

enum SailorState { SAILING, FALLEN }

var time_s: float = 0.0
## Whether the sailor is on the board or in the water. While the sailor stands on the board
## and balances the sail, the sailor and the rig load the hull through the feet and the mast
## foot; when that balance is lost the sailor and the rig go over (the rig pivots freely at
## the mast foot, so the sail cannot roll the board over) and only the hull is simulated
## until the waterstart.
var sailor_state: SailorState = SailorState.SAILING
## Where the rig leans right now (rad, positive toward starboard), for the mass model.
var _rig_lean_now_rad: float = 0.0
## The pitch the rig is held at (rad, bow up), following the hull's (rig_pitch_follow_s), and
## whether it has been set since the sailor was last put on the board.
var _rig_pitch_rad: float = 0.0
var _rig_pitch_set: bool = false
## The sailor's own acceleration along the deck (m/s2, x toward starboard, y up the mast),
## averaged over balance_feel_time_s: what a hard turn or a slam adds to gravity.
var _felt_push_ms2: float = 0.0
var _felt_lift_ms2: float = 0.0
## The same, averaged over fall_feel_time_s, for the fall checks: a jolt of a few tenths
## of a second (a slam on a wave) is taken by the legs and does not throw a sailor; a push
## that lasts does.
var _fall_push_ms2: float = 0.0
var _fall_lift_ms2: float = 0.0
## The sailor's own acceleration in the world frame, averaged over balance_feel_time_s:
## what sets the apparent gravity the posture is held in.
var _felt_acceleration_world: Vector3 = Vector3.ZERO
## The bank the sailor is working toward (rad, positive = starboard rail down).
var _wanted_bank_rad: float = 0.0
## How far the board heels beyond that bank, away from the sailor, felt over
## lean_feel_time_s (rad, positive = further down on the side away from the sailor). The
## feet hold the bank softly, so the fin's roll moment heels a powered board a few degrees
## past it; the sailor aims the feet that much the other way (_fin_load_bank_rad).
var _felt_heel_beyond_rad: float = 0.0
## Which side the sailor and rig fell to (+1 starboard, -1 port), what kind of fall it
## was ("catapult" to leeward, "fell back" to windward), and for how long.
var fall_side: int = 0
var fall_kind: String = ""
var fallen_for_s: float = 0.0
var _tack_before_fall: float = 1.0
## The sideways weight the controls asked for at the last step (the deliberate part of
## the heel, which is not a loss of balance).
var _asked_lean: float = 0.0
var _asked_across: float = 0.0
## The posture. 0 = standing near the mast foot, 1 = in the back straps: where the feet
## are (they step quickly), and where the body's centre has got to (it follows at a
## walking pace: a body dragged along at the feet's stepping speed, 2 m/s in a tack,
## kicked the hull into a spin with its inertia).
var stance: float = 0.0
var body_stance: float = 0.0
## The stance the rig's pull asks for alone (SailorConfig.stance_balance_share), for the telemetry.
var stance_balance_target: float = 0.0
## The pitch as the sailor feels it for the stance (deg, averaged over SailorConfig.stance_feel_time_s).
var stance_felt_pitch_deg: float = 0.0
## -1 = sailor out to port, +1 = out to starboard.
var lean: float = 0.0
## How far the sailor's weight hangs back behind the feet, metres.
var hang_back_m: float = 0.0
## How far the body has dropped below its posture's height to stay within one body's reach of
## the feet as it hangs back (_keep_within_one_body), metres.
var one_body_drop_m: float = 0.0
## The front foot's couple (PH28, _front_foot_couple_nm): the nose-up moment the rider means
## the feet to pass to the deck by hanging the body further back than the pull in the hands
## holds, the front foot holding it from tipping back in its strap (N m).
var front_foot_couple_nm: float = 0.0
## Weight on a rail: -1 = the feet press the port rail, +1 the starboard rail (the lean the
## controls ask for, taken up at the sailor's pace). This is what banks the board.
var rail_press: float = 0.0
## Trimming with the feet: how far aft (positive) of the stance the feet's pressure is.
var trim_press_m: float = 0.0
## What the rider feels of the board's attitude (SailorConfig.trim_feel_time_s): the pitch
## averaged (degrees, bow up) and its bounce (the pitch rate's RMS, degrees a second).
var felt_trim_deg: float = 0.0
var felt_bounce_dps: float = 0.0
## The rider's own press with the feet in the straps (GP2; SimControls.feet_roll_press and
## feet_pitch_press), where it has got to: each -1 to +1, moved toward what the controls ask at the
## pace of a deliberate weight shift (_move_the_feet_press). The toes against the heels (+ the
## leeward rail down) and the back foot against the front foot (+ the weight on the back strap).
## 0 = the technique alone, as before.
var feet_roll_press: float = 0.0
var feet_pitch_press: float = 0.0
## Where the posture puts the centre of mass, where the feet stand and where the hands hold
## the boom, all in body axes (relative to the board origin). The posture is measured from
## the deck's centreline at the stance (posture_centre_body), at the feet's deck height.
var posture_target_body: Vector3 = Vector3.ZERO
var posture_centre_body: Vector3 = Vector3.ZERO
var feet_body: Vector3 = Vector3.ZERO
var hand_grip_body: Vector3 = Vector3.ZERO
## How far the legs have given along their line (positive = the body sits closer to the
## feet than the posture wants: the knees have bent) and how far the body has swayed from
## the posture across the legs.
var knee_bend_m: float = 0.0
var leg_sway_m: float = 0.0
## The forces of the last substep, world frame: of the rig on the sailor through the hands,
## of the rig on the hull at the mast foot, of the legs on the sailor, of the air on the
## sailor; and the moment the body passes to the deck at the feet.
var hand_force_world: Vector3 = Vector3.ZERO
var mast_foot_force_world: Vector3 = Vector3.ZERO
var leg_force_world: Vector3 = Vector3.ZERO
var windage_force_world: Vector3 = Vector3.ZERO
var feet_moment_world: Vector3 = Vector3.ZERO
## A launch (PH43). The air's push on the dry part of the bottom (_apply_air_under_the_board),
## world frame, its upward part and its pitch moment about the hull's centre of mass (N m,
## positive nose-up). How far the rider has joined the hull in pitch (_launch_coupling: 0 on the
## water, 1 in the air with the feet in the straps) and the pitch inertia that joining adds to
## the hull's (_rider_pitch_inertia_kgm2, kg m2).
var air_force_world: Vector3 = Vector3.ZERO
var air_lift_n: float = 0.0
var air_pitch_nm: float = 0.0
var launch_coupling: float = 0.0
var rider_inertia_kgm2: float = 0.0
## The pitch rate of the rider and the rig themselves (rad/s, positive nose-up): the part of
## them that has not joined the hull (_share_pitch_momentum_with_the_rider).
var rider_pitch_rate_rads: float = 0.0
## The same in roll (SailorConfig.launch_holds_roll): the roll inertia the rider and the rig add
## to the hull's in a launch (kg m2), and their own roll rate (rad/s, about the hull's z axis).
var rider_roll_inertia_kgm2: float = 0.0
var rider_roll_rate_rads: float = 0.0
## The hands' pull as a moment about the feet, body axes (z = roll): the pull the sailor
## has to lean against.
var hand_moment_body: Vector3 = Vector3.ZERO
## The harness line's tension (N): how hard the sailor hangs in it, and the extra pull of
## a jolt (the board rising under the sailor) on top of it.
var harness_tension_n: float = 0.0
var harness_jolt_n: float = 0.0
## The roll moment the body wanted to pass to the deck beyond what the feet can hold
## (feet_moment_max_nm), the force with which it would tip the body, and for how long
## that has been more than the hips can hold.
var feet_moment_excess_nm: float = 0.0
## The same in pitch (PH28, positive nose-up): what the two feet in their straps could not pass
## (_feet_pitch_within_straps).
var feet_pitch_excess_nm: float = 0.0
## How long the feet have passed more pitch moment than the held pull allows (the brief pull's
## time, tip_time_s).
var _front_foot_hard_s: float = 0.0
var _tipping_force_world: Vector3 = Vector3.ZERO
var _tipping_for_s: float = 0.0
## How far the pull has taken the body off its hike, toward the sail (SailorConfig.pull_tips_the_body):
## metres along the hike's own path, 0 in balance. The body's lean is the rider's own (lean) less this.
var pulled_in_m: float = 0.0
## How fast the body is going toward the sail (negative: back out), m/s.
var _pulled_in_ms: float = 0.0
## The body's mass times its acceleration toward the sail, level, in world axes: that much of the pull the
## legs do not pass to the deck while the body is being pulled in (_pulled_toward_the_sail).
var _pulled_in_force_world: Vector3 = Vector3.ZERO
## How long the heel has been past the catapult's limit and the windward tip past the fall
## back's (SailorConfig.catapult_time_s, fall_back_time_s), seconds.
var _over_catapult_s: float = 0.0
var _over_fall_back_s: float = 0.0
## How near the sailor is to falling, as their sense of balance feels it (for the autopilot's
## recovery reflex; nothing in the physics reads them): the heel to leeward as a share of the
## limit the fall check uses now (the catapult's while hanging on the sail, else the standing
## one), the windward tip as a share of its limit (the fall back's, else the standing one), and
## the force tipping the body off its feet as a share of what the hips hold (from 1 on, the tip
## time runs). 0 = in balance, 1 = at the limit.
var lee_fall_share: float = 0.0
var windward_fall_share: float = 0.0
var tipping_share: float = 0.0
## The hull's acceleration under the feet at the last substep (world): what the body's
## inertia pushes back with, and part of what the sense of balance feels. And the force
## that carries the body with the deck (the body's inertia force, reversed).
var _hull_acceleration_at_feet: Vector3 = Vector3.ZERO
var _attachment_force_world: Vector3 = Vector3.ZERO
## The twist about the grip line that one force at the grip cannot supply: the two hands
## take it as a couple and the body passes it to the feet.
var _hand_twist_world: Vector3 = Vector3.ZERO
## Where the hands hold the boom (world), from the last rig balance.
var _hands_world: Vector3 = Vector3.ZERO
## The pull the body has taken up (hands and windage), averaged over hold_feel_time_s,
## and the hands' roll moment about the feet felt the same way (what the lean answers).
var _held_force_world: Vector3 = Vector3.ZERO
var _felt_hand_moment_nm: float = 0.0
var _felt_hand_pitch_moment_nm: float = 0.0
## The posture's horizontal offset from the feet at the last substep (world), for its rate.
var _offset_prev: Vector3 = Vector3.ZERO
var _offset_prev_valid: bool = false
## The net torque on the hull at the last substep (world), for the telemetry's breakdown
## of what turns and heels the board.
var _net_torque_world: Vector3 = Vector3.ZERO

## The configs' numbers the substeps use, copied at the start of every tick (_copy_configs();
## see the note at the top). The sailor's are named as in SailorConfig.
var _gravity_ms2: float = 9.81
var _board_length_m: float = 0.0
var _board_width_m: float = 0.0
var _board_thickness_m: float = 0.0
var _board_residuary_peak_froude: float = 0.0
var _mast_foot_local: Vector3 = Vector3.ZERO
var _boom_height_m: float = 0.0
var _rig_mass_kg: float = 0.0
var _rig_com_height_m: float = 0.0
var _fin_area_m2: float = 0.0
var _fin_span_m: float = 0.0
var _fin_root_local: Vector3 = Vector3.ZERO
var _water_density_kg_m3: float = 0.0
## The mass model's figures for the hull alone (set when it is made, never changed).
var _hull_mass_kg: float = 0.0
var _hull_inertia_body: Basis = Basis.IDENTITY
var _balance_feel_time_s: float = 0.0
var _balance_moment_gain: float = 0.0
var _bank_max_deg: float = 0.0
var _bank_rate_dps: float = 0.0
var _carve_rate_dps: float = 0.0
var _catapult_heel_deg: float = 0.0
var _catapult_min_sail_force_n: float = 0.0
var _catapult_pull_share: float = 0.0
var _catapult_time_s: float = 0.0
var _fall_back_time_s: float = 0.0
var _front_foot_pull_brief_s: float = 0.0
var _fall_back_heel_deg: float = 0.0
var _fall_feel_time_s: float = 0.0
var _feet_moment_max_nm: float = 0.0
var _feet_roll_damping_nms_per_rad: float = 0.0
## SimConfig.implicit_damping: the dampers that cannot overshoot (implicit_spring_damper_nm).
var _implicit_damping: bool = false
var _feet_roll_stiffness_nm_per_rad: float = 0.0
var _fin_load_bank_deg: float = 0.0
var _fin_load_twa_fade_deg: float = 0.0
var _fin_load_twa_max_deg: float = 0.0
var _fin_load_bank_upwind_deg: float = 0.0
var _fin_load_twa_upwind_deg: float = 0.0
var _hand_grip_m: float = 0.0
var _hang_back_max_m: float = 0.0
var _body_reach_share: float = 0.0
var _height_m: float = 0.0
var _harness_hold_max_n: float = 0.0
var _harness_line_damping_ns_m: float = 0.0
var _harness_line_stiffness_n_m: float = 0.0
var _harness_line_m: float = 0.0
var _boom_square_to_mast: bool = false
var _feet_out_from_lean: float = 0.0
var _feet_out_full_lean: float = 0.0
var _hip_force_max_n: float = 0.0
var _pull_tips_the_body: bool = true
var _lean_path_m: float = 1.0
var _lean_height_drop_m: float = 0.0
var _hold_feel_time_s: float = 0.0
var _hump_trim_deg: float = 0.0
## The step back's margin (SailorConfig.hump_step_band_ms) and whether the weight went back over the hump.
var _hump_step_band_ms: float = 0.0
var _hump_stepped: bool = false
var _lean_feel_time_s: float = 0.0
var _lean_max_m: float = 0.0
var _lean_rate_per_s: float = 0.0
var _leg_damping_ratio: float = 0.0
var _leg_natural_frequency_hz: float = 0.0
var _leg_travel_m: float = 0.0
var _sailor_mass_kg: float = 0.0
var _max_rig_lean_deg: float = 0.0
var _rig_pitch_follow_s: float = 0.0
var _rig_pitch_with_deck: float = 1.0
var _rig_pitch_with_deck_nose_down: float = -1.0
var _rig_pitch_hold_from_rad: float = 0.0
var _max_total_rig_lean_deg: float = 0.0
var _nose_dive_ramp_m: float = 0.0
var _pitch_reflex_m_per_rad_s: float = 0.0
var _rail_press_rate_per_s: float = 0.0
var _rig_in_water_drag_m2: float = 0.0
var _rig_tilt_range_deg: float = 0.0
var _running_trim_deg: float = 0.0
var _running_trim_fast_deg: float = 0.0
var _running_trim_fast_speed_ms: float = 0.0
var _running_trim_fastest_speed_ms: float = 0.0
var _running_trim_rough_fast_deg: float = 0.0
var _rough_bounce_from_dps: float = 0.0
var _rough_bounce_full_dps: float = 0.0
var _stance_rate_per_s: float = 0.0
var _stance_aft_rate_per_s: float = 0.0
var _stance_balance_share: float = 0.0
var _stance_dive_from_deg: float = 0.0
var _stance_dive_full_deg: float = 0.0
var _stance_bow_high_deg: float = 0.0
var _stance_feel_time_s: float = 0.0
var _stance_felt_after_flip_s: float = 0.0
var _since_sail_flip_s: float = 1000.0
var _stance_last_sail_side: int = 0
var _stance_travel_m: float = 0.0
var _stance_speed_full_ms: float = 0.0
var _stance_speed_start_ms: float = 0.0
var _standing_fall_heel_deg: float = 0.0
var _step_rate_per_s: float = 0.0
var _tip_time_s: float = 0.0
var _trim_press_band_deg: float = 0.0
var _trim_press_max_m: float = 0.0
# The footstraps in body z (aft positive); INF and -INF when the board has none.
var _back_strap_z_m: float = INF
## The straps' spread along the board (the front strap less the back strap from the tail), 0
## without straps.
var _strap_spread_m: float = 0.0
var _front_foot_pull_held_n: float = 0.0
var _back_foot_push_n: float = 0.0
var _front_foot_pull_brief_n: float = 0.0
var _front_foot_react_dps: float = 0.0
var _feet_press_time_s: float = 0.0
var _feet_press_rail_deg: float = 0.0
var _feet_press_planing_full: float = 0.0
var _feet_press_planing_from: float = 0.0
var _launch_carry_share: float = 0.0
var _launch_load_memory_s: float = 0.0
var _launch_shares_momentum: bool = false
var _launch_holds_roll: bool = false
## What the hull has been carrying lately (N, _remember_hull_load): the yardstick of a launch.
var _hull_load_avg_n: float = 0.0
var _air_lift: bool = false
var _air_lift_slope_factor: float = 0.0
var _air_vortex_lift: float = 0.0
var _air_normal_max: float = 0.0
var _air_centre_from_nose: float = 0.0
var _front_strap_z_m: float = -INF
var _trim_press_rate_ms: float = 0.0
var _trim_feel_time_s: float = 0.0
var _bounce_tolerance_dps: float = 0.0
var _trim_aft_when_spearing: bool = false
var _rough_lift_fade_from_ms: float = 0.0
var _rough_lift_fade_to_ms: float = 0.0
## The trim aim under the hull's bounce limit (SailorConfig.trim_under_bounce_limit, bounce_limit_margin_deg).
var _trim_under_bounce_limit: bool = false
var _bounce_limit_margin_deg: float = 0.0
var _trim_press_release_ms: float = 0.0
var _waterstart_time_s: float = 0.0
var _windage_area_cd_m2: float = 0.0
## What the controls ask for this tick, copied at its start (_read_controls()).
var _controls_sheet: float = 0.0
var _controls_rake: float = 0.0
var _controls_lean: float = 0.0
var _controls_rig_tilt: float = 0.0
var _controls_boom_across: float = 0.0
var _controls_hold_side: int = 0
var _controls_step_forward: float = 0.0
var _controls_balance_reflex: bool = true
var _controls_freeze_fore_aft: bool = false
var _controls_back_foot_push: float = 0.0
var _controls_rail_bank_extra_deg: float = 0.0
var _controls_trim_aim_extra_deg: float = 0.0
var _controls_rig_lean_extra_deg: float = 0.0
var _controls_feet_roll_press: float = 0.0
var _controls_feet_pitch_press: float = 0.0
## The yaw moment of the back foot's push against the fin on the hull this substep, N m, body y
## (positive turns the bow to port); 0 with the control at 0 (_back_foot_yaw_nm).
var back_foot_yaw_nm: float = 0.0


func _init(board: BoardConfig, sail_cfg: SailConfig, fin_cfg: FinConfig, sailor_cfg: SailorConfig,
		water_cfg: WaterConfig, wind_cfg: WindConfig, sim_cfg: SimConfig, wave_set: WaveSetConfig = null) -> void:
	board_config = board
	sail_config = sail_cfg
	fin_config = fin_cfg
	sailor_config = sailor_cfg
	water_config = water_cfg
	wind_config = wind_cfg
	sim_config = sim_cfg
	wave_set_config = wave_set
	stance_candidate = StanceCandidate.active().board_copy()
	mass_model = MassModel.new(board_config, sail_config, sailor_config)
	buoyancy = BuoyancyModel.new(board_config, water_config)
	hull = HullModel.new(board_config, water_config)
	fin = FinModel.new(fin_config)
	sail = SailModel.new(sail_config)
	wind = WindField.new(wind_config)
	water = FlatWater.new(water_config)
	hull_water = water
	reset(Vector3.ZERO, 0.0)


## Loads the default configuration files: the open water at sea level. with_waves = true
## puts the default wave set on the water (the game); tests and the validation sail on flat
## water unless they ask.
static func create_default(with_waves: bool = false) -> WindsurferSim:
	return create_for(EnvironmentConfig.new(), with_waves)


## Builds the simulation for a place (PHYSICS_REQUESTS_FROM_MAP.md, R1): its air, its water,
## its wind and its waves, and what it leaves empty from the open water's default files. With
## the map's wind on, the wind is the map's own (MapWindField, PHYSICS_SPEC.md 8.10). The board,
## the sail, the fin and the sailor are the default ones everywhere. With own_copies the
## simulation gets its own copies of every config resource (the same values): simulations
## stepped side by side on threads must not share objects (a race's boards, RaceRunner).
static func create_for(environment: EnvironmentConfig, with_waves: bool = false, own_copies: bool = false) -> WindsurferSim:
	var wind_cfg: WindConfig = environment.wind_or_default()
	var configs: Array[Resource] = [
		load("res://config/board_default.tres"), load("res://config/sail_default.tres"),
		load("res://config/fin_default.tres"), load("res://config/sailor_default.tres"),
		environment.water_or_default(), wind_cfg, load("res://config/sim_default.tres"), environment.waves_or_default()]
	if own_copies:
		for i: int in configs.size():
			configs[i] = configs[i].duplicate(true)
		wind_cfg = configs[5]
	var sim: WindsurferSim = WindsurferSim.new(
		configs[0], configs[1], configs[2], configs[3], configs[4], configs[5], configs[6], configs[7])
	sim.air_density_kg_m3 = environment.air_density_kg_m3
	sim.environment = environment
	var map_wind: MapWind = environment.map_wind()
	if map_wind != null:
		sim.wind = MapWindField.new(map_wind, wind_cfg, environment.start_time_of_day_s(), environment.map_wind_height_m)
		# Again, so the sail side and the telemetry come from the map's wind.
		sim.reset(Vector3.ZERO, 0.0)
	sim.set_waves(with_waves)
	return sim


## Puts the wave set on the water (oriented to the base wind of the moment) or takes it
## off. The models never notice: they ask the water surface for heights, normals and
## velocities either way.
## The player's fin made stiffer or softer than the measured one (FinConfig.stiffness_factor; the
## Settings > Sailing slider "Fin stiffness"): on a copy of the fin's numbers, so the AI boards and
## the gear's shared files keep theirs, with the beam worked out again for it.
func set_fin_stiffness(factor: float) -> void:
	fin_config = fin_config.duplicate()
	fin_config.stiffness_factor = maxf(factor, 0.05)
	fin = FinModel.new(fin_config)


func set_waves(enabled: bool) -> void:
	# A place's own waves (Lake Silvaplana's) follow their own switch, place_waves, whatever the
	# open water's sea is set to (9.18: the lake's waves are the standard there).
	var lake_on: bool = wave_set_config != null and wave_set_config.place_waves
	if enabled and wave_set_config != null and (wave_set_config.enable_waves or lake_on):
		var lake: LakeWaves = _place_lake_waves()
		if lake != null:
			water = LakeWaveField.new(lake, water_config)
			hull_water = LakeWaveField.new(lake, water_config)
			_update_hull_footprint(board_config.length_m, board_config.width_m)
			return
		if wave_set_config.enable_waves:
			water = WaveField.new(wave_set_config, water_config, wind_config.from_bearing_deg)
		else:
			water = FlatWater.new(water_config)
	else:
		water = FlatWater.new(water_config)
	hull_water = water


## On a lake's own waves, the hull's view of them follows its wet bottom (9.18): how long it is
## (the planing strips' wet length; the whole board while it floats still or flies) and how wide,
## and which way the bow points. Called before each substep's buoyancy, with the hull's last wet
## bottom (a substep behind, a few millimetres).
func _update_hull_footprint(wet_length_m: float, wet_beam_m: float) -> void:
	var lake_view: LakeWaveField = hull_water as LakeWaveField
	if lake_view == null:
		return
	if wet_length_m < 0.1 or wet_beam_m < 0.05:
		# The copies of the tick (_copy_configs()): no engine lock on a worker thread.
		wet_length_m = _board_length_m
		wet_beam_m = _board_width_m
	var forward: Vector3 = SimMath.horizontal(-body.aft_axis())
	var bow: Vector2 = Vector2(forward.x, forward.z)
	bow = bow.normalized() if bow.length() > 1e-6 else Vector2(0.0, -1.0)
	lake_view.set_footprint(wet_length_m, wet_beam_m, bow)


## The place's own lake waves for this wind, when the wave set asks for them and the place has them
## (9.17); null otherwise (the wave set's waves). Their height times the wave set's multiplier
## (WaveSetConfig.place_height_scale, the settings' "Lake wave height"), or the command line's when
## one is given (--lake_wave_scale=1.5: every tool and the AI's training take it from there).
func _place_lake_waves() -> LakeWaves:
	if environment == null or not wave_set_config.place_waves:
		return null
	var height_scale: float = wave_set_config.place_height_scale
	var given: float = LakeWaves.command_line_scale()
	if given > 0.0:
		height_scale = given
	return environment.lake_waves_for(wind, wind_config, height_scale)


## Whether the water has waves on it.
func has_waves() -> bool:
	return water is WaveField


## Puts the board at rest, level, floating at about its resting depth, pointing along a
## compass heading, with the sail on the leeward side of the current wind and the sailor
## standing on the board.
func reset(origin_xz: Vector3, heading_rad: float) -> void:
	_copy_configs()
	fin.clear_ventilation()
	time_s = 0.0
	sailor_state = SailorState.SAILING
	fall_side = 0
	fall_kind = ""
	fallen_for_s = 0.0
	_felt_push_ms2 = 0.0
	_felt_lift_ms2 = 0.0
	_fall_push_ms2 = 0.0
	_fall_lift_ms2 = 0.0
	_felt_acceleration_world = Vector3.ZERO
	_wanted_bank_rad = 0.0
	_felt_heel_beyond_rad = 0.0
	_rig_lean_now_rad = 0.0
	stance = 0.0
	body_stance = 0.0
	lean = 0.0
	hang_back_m = 0.0
	one_body_drop_m = 0.0
	rail_press = 0.0
	trim_press_m = 0.0
	feet_roll_press = 0.0
	feet_pitch_press = 0.0
	felt_trim_deg = 0.0
	stance_felt_pitch_deg = 0.0
	_stance_last_sail_side = 0
	_since_sail_flip_s = 1000.0
	_hump_stepped = false
	felt_bounce_dps = 0.0
	launch_coupling = 0.0
	rider_inertia_kgm2 = 0.0
	rider_pitch_rate_rads = 0.0
	rider_roll_inertia_kgm2 = 0.0
	rider_roll_rate_rads = 0.0
	_hull_load_avg_n = 0.0
	air_force_world = Vector3.ZERO
	air_lift_n = 0.0
	air_pitch_nm = 0.0
	body = SimRigidBody.new()
	_set_hull_mass_properties()
	# The water's last answers are where the next solves start (WaveField.sample_at); a board
	# put somewhere new starts them from scratch, as a new board does.
	buoyancy.forget_the_sea()
	hull.forget_the_sea()
	# A positive rotation about +Y turns the bow to port, so a compass heading is a negative angle.
	body.basis = Basis(Vector3.UP, -heading_rad)
	body.set_origin_world(Vector3(origin_xz.x, water_config.base_height_m + 0.5 * board_config.thickness_m - _rest_depth_m(), origin_xz.z))
	body.velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	var twa: float = body.wind_angle_rad(wind.from_direction())
	sail.set_side_for_wind(twa)
	_place_sailor()
	_fill_telemetry(SimControls.new())


## How deep the hull floats at rest under the whole weight (board, rig and sailor).
func _rest_depth_m() -> float:
	return mass_model.total_mass_kg / water_config.density_kg_m3 / board_config.volume_m3 * board_config.thickness_m


## Advances the simulation by dt seconds (one physics tick), in fixed substeps.
func step(dt: float, controls: SimControls) -> void:
	# The configs' numbers and the controls, copied once for the tick (see the note at the top).
	_copy_configs()
	_read_controls(controls)
	var substeps: int = maxi(sim_config.substeps, 1)
	var sub_dt: float = dt / substeps
	for i: int in substeps:
		var sailing: bool = sailor_state == SailorState.SAILING
		if sailing:
			_update_sailor(sub_dt)
		wind.step(sub_dt)
		# Gravity on each body: the hull's own, and the sailor's (which reaches the hull
		# through the feet). The rig's weight comes in at the mast foot.
		body.add_force(Vector3(0.0, -_gravity_ms2 * body.mass_kg, 0.0))
		if sailing:
			sailor.add_force(Vector3(0.0, -_gravity_ms2 * sailor.mass_kg, 0.0))
		if hull_water != water:
			var footprint: Vector2 = hull.wet_footprint_m()
			_update_hull_footprint(footprint.x, footprint.y)
		buoyancy.apply(body, hull_water, time_s, _gravity_ms2, sub_dt)
		hull.compute(body, buoyancy, hull_water, time_s, _gravity_ms2, mass_model.total_mass_kg, sub_dt)
		# The water the hull takes along, from the hull's and the fin's last computations, and
		# the hull's mass and inertia with it (what _set_hull_mass_properties() sets).
		var heave_added_mass_kg: float = hull.heave_added_mass_kg
		var inertia_with_water: Basis = _inertia_with_added_water(_hull_inertia_body)
		# A launch (PH43): as the water lets go, the rider's and the rig's pitch inertia join the
		# hull's (_rider_pitch_inertia_kgm2). The water's momentum sharing sees last substep's
		# share, so only water that joins shares the hull's momentum; the rider's share that
		# joins brings the rider's own turning (_share_pitch_momentum_with_the_rider).
		body.take_water_along(heave_added_mass_kg, _with_rider_inertia(inertia_with_water, rider_inertia_kgm2, rider_roll_inertia_kgm2))
		body.set_added_mass_up(heave_added_mass_kg)
		var sway_added_mass_kg: float = _sway_added_mass_kg()
		body.take_water_along_sideways(sway_added_mass_kg)
		body.set_added_mass_sway(sway_added_mass_kg)
		launch_coupling = _launch_coupling() if sailing else 0.0
		_remember_hull_load(sub_dt)
		var joined_before_kgm2: float = rider_inertia_kgm2
		rider_inertia_kgm2 = _rider_pitch_inertia_kgm2(launch_coupling)
		_share_pitch_momentum_with_the_rider(inertia_with_water.x.x, joined_before_kgm2, rider_inertia_kgm2, sub_dt)
		var roll_joined_before_kgm2: float = rider_roll_inertia_kgm2
		rider_roll_inertia_kgm2 = _rider_roll_inertia_kgm2(launch_coupling)
		_share_roll_momentum_with_the_rider(inertia_with_water.z.z, roll_joined_before_kgm2, rider_roll_inertia_kgm2, sub_dt)
		body.set_mass_properties(_hull_mass_kg, _with_rider_inertia(inertia_with_water, rider_inertia_kgm2, rider_roll_inertia_kgm2), Vector3.ZERO)
		fin.compute(body, water, time_s, _water_density_kg_m3, sub_dt)
		_apply_air_under_the_board()
		if sailing:
			_hold_the_rig(sub_dt)
			sail.compute(rig, wind, _controls_sheet, _controls_rake, air_density_kg_m3, _rig_lean_now_rad, _controls_boom_across, _controls_hold_side, sub_dt)
			_apply_rig_forces()
			_apply_windage()
			_apply_leg_forces(sub_dt)
			_attach_sailor_across_the_deck()
			_feel_the_turn(sub_dt)
			sailor.integrate(sub_dt)
		else:
			_apply_rig_in_water_drag(sub_dt)
		_net_torque_world = body.torque_sum()
		body.integrate(sub_dt)
		if sailing:
			_ride_the_hull(sub_dt)
		time_s += sub_dt
		if sailing:
			_check_balance(sub_dt)
		else:
			fallen_for_s += sub_dt
			if fallen_for_s >= _waterstart_time_s:
				waterstart()
	_fill_telemetry(controls)


## Copies the configs' numbers into this object's own fields, and has every model copy its own
## (see the note at the top): at the start of every tick, of reset() and of waterstart().
func _copy_configs() -> void:
	mass_model.copy_config()
	buoyancy.copy_config()
	hull.copy_config()
	fin.copy_config()
	sail.copy_config()
	wind.copy_config()
	_gravity_ms2 = sim_config.gravity_ms2
	_implicit_damping = sim_config.implicit_damping
	_board_length_m = board_config.length_m
	_board_width_m = board_config.width_m
	_board_thickness_m = board_config.thickness_m
	_board_residuary_peak_froude = board_config.residuary_peak_froude
	_back_strap_z_m = 0.5 * board_config.length_m - board_config.back_strap_from_tail_m if board_config.back_strap_from_tail_m > 0.0 else INF
	_front_strap_z_m = 0.5 * board_config.length_m - board_config.front_strap_from_tail_m if board_config.front_strap_from_tail_m > 0.0 else -INF
	var both_straps: bool = board_config.back_strap_from_tail_m > 0.0 and board_config.front_strap_from_tail_m > 0.0
	_strap_spread_m = board_config.front_strap_from_tail_m - board_config.back_strap_from_tail_m if both_straps else 0.0
	_mast_foot_local = sail_config.mast_foot_local
	_boom_height_m = sail_config.boom_height_m
	_rig_mass_kg = sail_config.rig_mass_kg
	_rig_com_height_m = sail_config.rig_com_height_m
	_fin_area_m2 = fin_config.area_m2
	_fin_span_m = fin_config.span_m
	_fin_root_local = fin_config.root_local
	_water_density_kg_m3 = water_config.density_kg_m3
	_hull_mass_kg = mass_model.hull_mass_kg
	_hull_inertia_body = mass_model.hull_inertia_body
	_balance_feel_time_s = sailor_config.balance_feel_time_s
	_balance_moment_gain = sailor_config.balance_moment_gain
	_bank_max_deg = sailor_config.bank_max_deg
	_bank_rate_dps = sailor_config.bank_rate_dps
	_carve_rate_dps = sailor_config.carve_rate_dps
	_catapult_heel_deg = sailor_config.catapult_heel_deg
	_catapult_min_sail_force_n = sailor_config.catapult_min_sail_force_n
	_catapult_pull_share = sailor_config.catapult_pull_share
	_catapult_time_s = sailor_config.catapult_time_s
	_fall_back_time_s = sailor_config.fall_back_time_s
	_front_foot_pull_brief_s = sailor_config.front_foot_pull_brief_s
	_fall_back_heel_deg = sailor_config.fall_back_heel_deg
	_fall_feel_time_s = sailor_config.fall_feel_time_s
	_feet_moment_max_nm = sailor_config.feet_moment_max_nm
	_feet_roll_damping_nms_per_rad = sailor_config.feet_roll_damping_nms_per_rad
	_feet_roll_stiffness_nm_per_rad = sailor_config.feet_roll_stiffness_nm_per_rad
	_fin_load_bank_deg = sailor_config.fin_load_bank_deg
	_fin_load_twa_fade_deg = sailor_config.fin_load_twa_fade_deg
	_fin_load_twa_max_deg = sailor_config.fin_load_twa_max_deg
	_fin_load_bank_upwind_deg = sailor_config.fin_load_bank_upwind_deg
	_fin_load_twa_upwind_deg = sailor_config.fin_load_twa_upwind_deg
	# The hands' place along the boom is measured from the mast. The strip sail's line (and the
	# rig's axes with it) is the straight line from the tack to the head; the mast, and the
	# boom's front end on it, bow ahead of that line (SailModel.boom_front_aft_m(): nothing for
	# the sail without strips).
	_hand_grip_m = sailor_config.hand_grip_m + sail.boom_front_aft_m()
	_hang_back_max_m = sailor_config.hang_back_max_m
	_body_reach_share = sailor_config.body_reach_share
	_height_m = sailor_config.height_m
	_harness_hold_max_n = sailor_config.harness_hold_max_n
	_harness_line_damping_ns_m = sailor_config.harness_line_damping_ns_m
	_harness_line_stiffness_n_m = sailor_config.harness_line_stiffness_n_m
	_harness_line_m = sailor_config.harness_line_m
	_boom_square_to_mast = sail_config.boom_square_to_mast
	_feet_out_from_lean = sailor_config.feet_out_from_lean
	_feet_out_full_lean = sailor_config.feet_out_full_lean
	_hip_force_max_n = sailor_config.hip_force_max_n
	_pull_tips_the_body = sailor_config.pull_tips_the_body
	# One unit of lean moves the centre of mass this far: lean_max_m out and lean_height_drop_m down.
	_lean_path_m = Vector2(sailor_config.lean_max_m, sailor_config.lean_height_drop_m).length()
	_lean_height_drop_m = sailor_config.lean_height_drop_m
	_hold_feel_time_s = sailor_config.hold_feel_time_s
	_hump_trim_deg = sailor_config.hump_trim_deg
	_hump_step_band_ms = sailor_config.hump_step_band_ms
	_lean_feel_time_s = sailor_config.lean_feel_time_s
	_lean_max_m = sailor_config.lean_max_m
	_lean_rate_per_s = sailor_config.lean_rate_per_s
	_leg_damping_ratio = sailor_config.leg_damping_ratio
	_leg_natural_frequency_hz = sailor_config.leg_natural_frequency_hz
	_leg_travel_m = sailor_config.leg_travel_m
	_sailor_mass_kg = sailor_config.mass_kg
	_max_rig_lean_deg = sailor_config.max_rig_lean_deg
	_rig_pitch_follow_s = sailor_config.rig_pitch_follow_s
	_rig_pitch_with_deck = sailor_config.rig_pitch_with_deck
	_rig_pitch_with_deck_nose_down = sailor_config.rig_pitch_with_deck_nose_down
	_rig_pitch_hold_from_rad = deg_to_rad(sailor_config.rig_pitch_hold_from_deg)
	_max_total_rig_lean_deg = sailor_config.max_total_rig_lean_deg
	_nose_dive_ramp_m = sailor_config.nose_dive_ramp_m
	_pitch_reflex_m_per_rad_s = sailor_config.pitch_reflex_m_per_rad_s
	_rail_press_rate_per_s = sailor_config.rail_press_rate_per_s
	_rig_in_water_drag_m2 = sailor_config.rig_in_water_drag_m2
	_rig_tilt_range_deg = sailor_config.rig_tilt_range_deg
	_running_trim_deg = sailor_config.running_trim_deg
	_running_trim_fast_deg = sailor_config.running_trim_fast_deg
	_running_trim_fast_speed_ms = sailor_config.running_trim_fast_speed_ms
	_running_trim_fastest_speed_ms = sailor_config.running_trim_fastest_speed_ms
	_running_trim_rough_fast_deg = sailor_config.running_trim_rough_fast_deg
	_rough_bounce_from_dps = sailor_config.rough_bounce_from_dps
	_rough_bounce_full_dps = sailor_config.rough_bounce_full_dps
	_stance_rate_per_s = sailor_config.stance_rate_per_s
	_stance_aft_rate_per_s = sailor_config.stance_aft_rate_per_s
	_stance_balance_share = sailor_config.stance_balance_share
	_stance_dive_from_deg = sailor_config.stance_dive_from_deg
	_stance_dive_full_deg = sailor_config.stance_dive_full_deg
	_stance_bow_high_deg = sailor_config.stance_bow_high_deg
	_stance_feel_time_s = sailor_config.stance_feel_time_s
	_stance_felt_after_flip_s = sailor_config.stance_felt_after_flip_s
	_stance_travel_m = absf(sailor_config.stance_planing_z_m - sailor_config.stance_rest_z_m)
	_stance_speed_full_ms = sailor_config.stance_speed_full_ms
	_stance_speed_start_ms = sailor_config.stance_speed_start_ms
	_standing_fall_heel_deg = sailor_config.standing_fall_heel_deg
	_step_rate_per_s = sailor_config.step_rate_per_s
	_tip_time_s = sailor_config.tip_time_s
	_front_foot_pull_held_n = sailor_config.front_foot_pull_held_n
	_back_foot_push_n = sailor_config.back_foot_push_n
	_front_foot_pull_brief_n = sailor_config.front_foot_pull_brief_n
	_front_foot_react_dps = sailor_config.front_foot_react_dps
	_feet_press_time_s = sailor_config.feet_press_time_s
	_feet_press_rail_deg = sailor_config.feet_press_rail_deg
	_feet_press_planing_full = sailor_config.feet_press_planing_full
	_feet_press_planing_from = sailor_config.feet_press_planing_from
	_launch_carry_share = sailor_config.launch_carry_share
	_launch_load_memory_s = sailor_config.launch_load_memory_s
	_launch_shares_momentum = sailor_config.launch_shares_momentum
	_launch_holds_roll = sailor_config.launch_holds_roll
	_air_lift = board_config.air_lift
	_air_lift_slope_factor = board_config.air_lift_slope_factor
	_air_vortex_lift = board_config.air_vortex_lift
	_air_normal_max = board_config.air_normal_max
	_air_centre_from_nose = board_config.air_centre_from_nose
	_trim_press_band_deg = sailor_config.trim_press_band_deg
	_trim_press_max_m = sailor_config.trim_press_max_m
	_trim_press_rate_ms = sailor_config.trim_press_rate_ms
	_trim_feel_time_s = sailor_config.trim_feel_time_s
	_bounce_tolerance_dps = sailor_config.bounce_tolerance_dps
	_trim_aft_when_spearing = sailor_config.trim_aft_when_spearing
	_rough_lift_fade_from_ms = sailor_config.rough_lift_fade_from_ms
	_rough_lift_fade_to_ms = sailor_config.rough_lift_fade_to_ms
	_trim_under_bounce_limit = sailor_config.trim_under_bounce_limit
	_bounce_limit_margin_deg = sailor_config.bounce_limit_margin_deg
	_trim_press_release_ms = sailor_config.trim_press_release_ms
	_waterstart_time_s = sailor_config.waterstart_time_s
	_windage_area_cd_m2 = sailor_config.windage_area_cd_m2


## Copies what the controls ask for, at the start of a tick (the controller sets them before the
## tick and nothing changes them during it).
func _read_controls(controls: SimControls) -> void:
	_controls_sheet = controls.sheet
	_controls_rake = controls.rake
	_controls_lean = controls.lean
	_controls_rig_tilt = controls.rig_tilt
	_controls_boom_across = controls.boom_across
	_controls_hold_side = controls.hold_side
	_controls_step_forward = controls.step_forward
	_controls_balance_reflex = controls.balance_reflex
	_controls_freeze_fore_aft = controls.freeze_fore_aft
	_controls_back_foot_push = controls.back_foot_push
	_controls_rail_bank_extra_deg = controls.rail_bank_extra_deg
	_controls_trim_aim_extra_deg = controls.trim_aim_extra_deg
	_controls_rig_lean_extra_deg = controls.rig_lean_extra_deg
	_controls_feet_roll_press = controls.feet_roll_press
	_controls_feet_pitch_press = controls.feet_pitch_press


## The hull's mass and inertia, with the water it drags along (the added inertias of the
## last hull computation). The hull box is centred on the board origin. The sailor's mass
## is not in here: across the deck the body is carried by the force that keeps it on its
## posture (_attach_sailor_across_the_deck), which is what lets the hull and the sailor
## turn about their common centre of mass, out near the sailor.
func _set_hull_mass_properties() -> void:
	body.set_mass_properties(mass_model.hull_mass_kg, _inertia_with_added_water(mass_model.hull_inertia_body), Vector3.ZERO)


## A sailor keeps the board upright only as long as their weight can balance the sail's
## pull; the mast foot is a joint and passes no roll moment to the board. So when the board
## heels past what a standing person can recover, it is the sailor who goes, not the board:
## over the sail to leeward when overpowered (a catapult), backwards into the water to
## windward when the pull vanished while hiked out. dt is the substep, for the times a heel
## past a limit has to last (catapult_time_s, fall_back_time_s).
func _check_balance(dt: float) -> void:
	var twa: float = body.wind_angle_rad(wind.from_direction())
	var tack: float = 1.0 if twa >= 0.0 else -1.0
	# Heel is positive with the starboard rail down; on starboard tack leeward is port.
	var leeward_heel: float = -_fall_heel_rad() * tack
	# A sailor who presses the leeward rail on purpose (carving into a gybe) banks the
	# board that far by choice; only the heel beyond that is a loss of balance.
	var deliberate: float = maxf(-_wanted_bank_rad * tack, 0.0)
	# Hanging on a pulling sail, the sailor is levered over it (catapult) or dropped behind
	# it (fell back) at modest heels. Standing with a sail that pulls little, they ride the
	# heel with their knees and only fall off a board tipped a long way.
	# A backed sail is pushed with the arms from a standing position, not hung on.
	var hanging: bool = absf(sail.side_force_n) > _catapult_min_sail_force_n and _asked_across <= 0.0
	var standing_limit: float = deg_to_rad(_standing_fall_heel_deg)
	# Falling to windward: the board (or the push of a fast bear-away) tips the sailor to
	# windward and the sail's pull is not enough to hold them. The pull on the hands tilts
	# the apparent gravity the sailor hangs in toward leeward by atan(pull / weight), so a
	# sailor hanging on a pulling sail rides out a fling that would drop a standing one.
	var pull_on_hands: float = SimMath.horizontal(hand_force_world).length()
	var held_by_the_sail: float = atan2(pull_on_hands, _sailor_mass_kg * _gravity_ms2)
	var windward_tip: float = -leeward_heel - held_by_the_sail
	# A catapult needs a pull the body cannot lean against (catapult_pull_share of the weight;
	# 0: any pull a hanging sailor feels), and the heel past the limit for catapult_time_s; the
	# fall back the tip past its limit for fall_back_time_s (0: at once).
	var pulled_over: bool = hanging and pull_on_hands >= _catapult_pull_share * _sailor_mass_kg * _gravity_ms2
	var catapult_limit: float = deg_to_rad(_catapult_heel_deg) + deliberate
	var fall_back_limit: float = deg_to_rad(_fall_back_heel_deg)
	_over_catapult_s = _over_catapult_s + dt if pulled_over and leeward_heel > catapult_limit else 0.0
	_over_fall_back_s = _over_fall_back_s + dt if hanging and windward_tip > fall_back_limit else 0.0
	lee_fall_share = maxf(leeward_heel, 0.0) / maxf(catapult_limit if hanging else standing_limit + deliberate, 1e-3)
	windward_fall_share = maxf(windward_tip, 0.0) / maxf(fall_back_limit if hanging else standing_limit, 1e-3)
	# The body itself: when the feet cannot pass the moment of the sail's pull or of the
	# weight to the deck, the body tips off its posture, and past posture_sway_max_m it
	# is gone: toward the sail (a catapult) or away from it (fell back).
	if pulled_in_m > 0.0 and pulled_in_m >= absf(lean) * _lean_path_m:
		# Pulled upright by a sail the weight could not hold, and still pulled: over it.
		_fall(int(-tack), "tipped over", tack)
	elif _tipping_for_s > _tip_time_s:
		# The excess is positive when the body is tipped to port.
		var to_leeward: bool = feet_moment_excess_nm * tack > 0.0
		# Tipped in pitch more than in roll (PH28): forward, over the boom, or back.
		if absf(feet_pitch_excess_nm) > absf(feet_moment_excess_nm):
			to_leeward = feet_pitch_excess_nm < 0.0
		if to_leeward:
			_fall(int(-tack), "tipped over", tack)
		else:
			_fall(int(tack), "tipped back", tack)
	elif pulled_over and leeward_heel > catapult_limit and _over_catapult_s >= _catapult_time_s:
		_fall(int(-tack), "catapult", tack)
	elif hanging and windward_tip > fall_back_limit and _over_fall_back_s >= _fall_back_time_s:
		_fall(int(tack), "fell back", tack)
	elif leeward_heel > standing_limit:
		_fall(int(-tack), "fell off", tack)
	elif windward_tip > standing_limit:
		_fall(int(tack), "fell off", tack)


## Makes the sailor fall now, as if they slipped: to leeward ("catapult") or to windward
## ("fell back"). For demos, screenshots and tests.
func force_fall(kind: String) -> void:
	if sailor_state != SailorState.SAILING:
		return
	var twa: float = body.wind_angle_rad(wind.from_direction())
	var tack: float = 1.0 if twa >= 0.0 else -1.0
	_fall(int(-tack) if kind == "catapult" else int(tack), kind, tack)


## The sailor and the rig leave the board. The rig floats on its own and the sailor swims,
## so from here only the hull is simulated, keeping the speed it had.
func _fall(side: int, kind: String, tack: float) -> void:
	sailor_state = SailorState.FALLEN
	fall_side = side
	fall_kind = kind
	fallen_for_s = 0.0
	_tack_before_fall = tack
	stance = 0.0
	body_stance = 0.0
	lean = 0.0
	hang_back_m = 0.0
	one_body_drop_m = 0.0
	rail_press = 0.0
	trim_press_m = 0.0
	feet_roll_press = 0.0
	feet_pitch_press = 0.0
	# In the water the rider feels nothing of the board: what was felt of its attitude and its
	# bounce goes with the fall (else the rider climbed back on still feeling the fall's bounce).
	felt_trim_deg = 0.0
	stance_felt_pitch_deg = 0.0
	_stance_last_sail_side = 0
	_since_sail_flip_s = 1000.0
	_hump_stepped = false
	felt_bounce_dps = 0.0
	knee_bend_m = 0.0
	leg_sway_m = 0.0
	sail.clear()
	_clear_sailor_forces()


## Back on the board: level, at rest, across the wind on the tack the sailor fell from,
## where the board has drifted to. The sail starts eased (the caller resets its controls).
func waterstart() -> void:
	_copy_configs()
	sailor_state = SailorState.SAILING
	fallen_for_s = 0.0
	stance = 0.0
	body_stance = 0.0
	lean = 0.0
	hang_back_m = 0.0
	one_body_drop_m = 0.0
	rail_press = 0.0
	trim_press_m = 0.0
	feet_roll_press = 0.0
	feet_pitch_press = 0.0
	felt_trim_deg = 0.0
	stance_felt_pitch_deg = 0.0
	_stance_last_sail_side = 0
	_since_sail_flip_s = 1000.0
	_hump_stepped = false
	felt_bounce_dps = 0.0
	_felt_push_ms2 = 0.0
	_felt_lift_ms2 = 0.0
	_fall_push_ms2 = 0.0
	_fall_lift_ms2 = 0.0
	_felt_acceleration_world = Vector3.ZERO
	_wanted_bank_rad = 0.0
	_felt_heel_beyond_rad = 0.0
	_rig_lean_now_rad = 0.0
	var origin: Vector3 = body.origin_world()
	var heading_rad: float = wind.current_from_bearing_rad - _tack_before_fall * PI / 2.0
	body.basis = Basis(Vector3.UP, -heading_rad)
	body.set_origin_world(Vector3(origin.x, water_config.base_height_m + 0.5 * board_config.thickness_m - _rest_depth_m(), origin.z))
	body.velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	sail.set_side_for_wind(body.wind_angle_rad(wind.from_direction()))
	_place_sailor()


## Stands the sailor on the board in the current posture, moving with it, holding nothing.
func _place_sailor() -> void:
	_set_posture()
	_rig_pitch_set = false
	_hold_the_rig()
	sailor.mass_kg = _sailor_mass_kg
	var at: Vector3 = body.point_world(posture_target_body)
	sailor.place(at, body.point_velocity(at))
	knee_bend_m = 0.0
	leg_sway_m = 0.0
	_clear_sailor_forces()


func _clear_sailor_forces() -> void:
	hand_force_world = Vector3.ZERO
	harness_tension_n = 0.0
	harness_jolt_n = 0.0
	mast_foot_force_world = Vector3.ZERO
	leg_force_world = Vector3.ZERO
	windage_force_world = Vector3.ZERO
	feet_moment_world = Vector3.ZERO
	hand_moment_body = Vector3.ZERO
	feet_moment_excess_nm = 0.0
	feet_pitch_excess_nm = 0.0
	front_foot_couple_nm = 0.0
	_front_foot_hard_s = 0.0
	_tipping_for_s = 0.0
	_tipping_force_world = Vector3.ZERO
	pulled_in_m = 0.0
	_pulled_in_ms = 0.0
	_pulled_in_force_world = Vector3.ZERO
	_over_catapult_s = 0.0
	_over_fall_back_s = 0.0
	lee_fall_share = 0.0
	windward_fall_share = 0.0
	tipping_share = 0.0
	_hull_acceleration_at_feet = Vector3.ZERO
	_attachment_force_world = Vector3.ZERO
	_offset_prev_valid = false
	_hand_twist_world = Vector3.ZERO
	_held_force_world = Vector3.ZERO
	_felt_hand_moment_nm = 0.0
	_felt_hand_pitch_moment_nm = 0.0


## The rig in the water pulls on the mast foot like a sea anchor, from the moment the
## sailor lets go (the sail is on the water within a fraction of a second at speed).
## A sea anchor on a 9 kg board at 10 m/s would stop it within one step, so the drag is
## integrated implicitly: over the step, quadratic drag takes the point's speed from v to
## v / (1 + k v dt / m), never past zero, with m the effective mass of the mast foot.
func _apply_rig_in_water_drag(dt: float) -> void:
	var foot: Vector3 = body.point_world(_mast_foot_local)
	# The speed at the mast foot itself, where the force acts and where m_eff below is taken:
	# measured at the water below the foot, a board thrown up in the air and spinning had the
	# spin times that drop in it, the drag answered it at the foot, spun the board faster, and
	# the step ran away to infinity (a 24 kt catapult in waves, PH16 step 16).
	var v: Vector3 = SimMath.horizontal(body.point_velocity(foot) - water.velocity_at(foot.x, foot.z, time_s))
	var speed: float = v.length()
	if speed < 0.01:
		return
	var direction: Vector3 = v / speed
	var k: float = 0.5 * _water_density_kg_m3 * _rig_in_water_drag_m2
	# The rig in the water moves with the water under the mast foot, but it pulls on the
	# board through the mast foot, a joint: a force there and no moment. (Applied at the
	# water surface below the foot, as until Session 39, a board thrown clear of the water
	# after a catapult got the drag on a lever of half a metre and was spun over in the air.)
	var m_eff: float = body.effective_mass_at(foot, direction)
	var speed_after: float = speed / (1.0 + k * speed * dt / m_eff)
	var impulse: float = m_eff * (speed - speed_after)
	body.add_force_at(foot, -direction * impulse / dt)


## The bank a sailor who leans this much wants: the bank of a coordinated turn at
## lean times carve_rate_dps at this speed, atan(v w / g), at most bank_max_deg. At rest
## it is nothing (a lean at rest is just a lean), at planing speed a full lean is a carve.
func _bank_for_turn(lean_asked: float, forward_speed: float) -> float:
	var turn_rate: float = lean_asked * deg_to_rad(_carve_rate_dps)
	var bank: float = atan2(maxf(forward_speed, 0.0) * turn_rate, _gravity_ms2)
	var limit: float = deg_to_rad(_bank_max_deg)
	return clampf(bank, -limit, limit)


## Loading the fin (SailorConfig.fin_load_bank_deg): a sailor in the back straps (the
## stance, which goes there with the planing speed) who hangs out to one side lets the board
## heel the other way, the leeward rail down, by up to that angle times the hike, and not
## while the controls ask for a turn (that bank is the turn's). The angle is the board's
## heel, as seen on the water, and the sailor holds it: the feet's reflex holds the board
## at the bank it aims for only as stiffly as the ankles are (feet_roll_stiffness_nm_per_rad),
## so a steady roll moment, the fin's above all, heels the board past it. The sailor feels
## that (_felt_heel_beyond_rad) and aims the feet that much further the other way, until
## the heel is the one wanted: the felt heel beyond adds up the heel's error over
## lean_feel_time_s. Where the fin heels the board more than wanted, that means the heels
## pressing the windward rail down, as far as the feet's reflex reaches: from its full
## moment one way to its full moment the other (2 feet_moment_max_nm over the stiffness),
## a target beyond which only winds up. _apply_leg_forces keeps what the feet pass within
## feet_moment_max_nm, so a board the feet cannot hold heels further and is not held. The
## lean is positive with the weight out to starboard, so the bank is to port: negative.
## The bank wanted depends on the point of sail (U2 and PH28, _rail_bank_deg_by_point_of_sail):
## more toward the wind, fin_load_bank_deg across it, a flat board off it, which the feet
## then hold flat against the fin's roll the same way.
func _fin_load_bank_rad(asked: float) -> float:
	var in_the_straps: float = clampf(stance, 0.0, 1.0)
	var not_turning: float = 1.0 - clampf(absf(asked), 0.0, 1.0)
	var planing_stance: float = absf(clampf(lean, -1.0, 1.0)) * in_the_straps * not_turning
	# The rider's own rail on top of the technique's (SimControls.rail_bank_extra_deg, PH3).
	var aim_deg: float = _rail_bank_deg_by_point_of_sail()
	if _controls_rail_bank_extra_deg != 0.0:
		aim_deg += _controls_rail_bank_extra_deg
	var aim: float = deg_to_rad(aim_deg) * planing_stance
	var feet_reach: float = 2.0 * _feet_moment_max_nm / _feet_roll_stiffness_nm_per_rad * planing_stance
	# The rider's own press (GP2, _pressed_bank_rad): the toes turn the board further to leeward,
	# the heels back toward flat, and the feet press on past that bank while the board stays short of it.
	var furthest: float = aim
	if feet_roll_press != 0.0:
		aim += _pressed_bank_rad()
		furthest = aim + _pressed_reach_rad()
	return -signf(lean) * clampf(aim - _felt_heel_beyond_rad, aim - feet_reach, furthest)


## The bank by point of sail (U2): how much of fin_load_bank_deg the sailor wants on this
## course: all of it up to fin_load_twa_max_deg less fin_load_twa_fade_deg, none from
## fin_load_twa_max_deg on, fading linearly between so nothing jumps. A sailor rails the
## board to load the fin when powered up across or toward the wind, and keeps it flat off
## the wind. The wind angle is the true wind the sail met a moment ago (what the sailor
## feels and sees on the water, not the pilot's target), the same on either tack.
func _rail_share_by_point_of_sail() -> float:
	var twa_deg: float = absf(rad_to_deg(body.wind_angle_rad(_felt_true_wind_from())))
	var flat_from: float = _fin_load_twa_max_deg
	var fade: float = _fin_load_twa_fade_deg
	if fade <= 0.0:
		return 1.0 if twa_deg < flat_from else 0.0
	return clampf((flat_from - twa_deg) / fade, 0.0, 1.0)


## The leeward rail's bank wanted on this course, in degrees (PH28, Max's answer 3): toward
## the wind fin_load_bank_upwind_deg up to fin_load_twa_upwind_deg, falling linearly to
## fin_load_bank_deg at a beam reach (90 degrees: the wind across the board); from there
## fin_load_bank_deg faded off the wind by _rail_share_by_point_of_sail (flat downwind).
func _rail_bank_deg_by_point_of_sail() -> float:
	var across_deg: float = _fin_load_bank_deg * _rail_share_by_point_of_sail()
	if _fin_load_bank_upwind_deg <= 0.0:
		return across_deg
	var twa_deg: float = absf(rad_to_deg(body.wind_angle_rad(_felt_true_wind_from())))
	var toward_the_wind: float = clampf((90.0 - twa_deg) / maxf(90.0 - _fin_load_twa_upwind_deg, 1.0), 0.0, 1.0)
	return lerpf(across_deg, _fin_load_bank_upwind_deg, toward_the_wind)


## Where the true wind comes from as the sailor feels it: the air at the sail on the last
## step (a map's local wind), or the mean wind before the sail has met any.
func _felt_true_wind_from() -> Vector3:
	var at_sail: Vector3 = sail.true_wind_at_ce_world
	return -at_sail if at_sail.length_squared() > 1e-6 else wind.from_direction()


## The trim by speed (U2): the trim the feet's press aims for while planing. A sailor
## keeps the weight back for the trim that lifts the board free, and moves it forward as
## the board gets faster, because a planing board at speed tail-walks (bounces) with too
## much trim: running_trim_deg up to running_trim_fast_speed_ms, falling linearly to
## running_trim_fast_deg at running_trim_fastest_speed_ms. The two trims are this hull's
## own measured steadiness, less a margin (SailorConfig, PHYSICS_SPEC.md section 14).
## Since 4 December 2026 the fast board's trim is the high one on smooth water and the low one in rough water
## (SailorConfig.running_trim_rough_fast_deg, by the pitching the rider feels).
func _running_trim_target_deg(forward_speed: float) -> float:
	var fast_deg: float = lerpf(_running_trim_fast_deg, _running_trim_rough_fast_deg, _rough_share())
	var aim: float = lerpf(_running_trim_deg, fast_deg, _fast_trim_share(forward_speed))
	# Under the hull's own bounce limit (SailorConfig.trim_under_bounce_limit; off: as before).
	if _trim_under_bounce_limit:
		aim = minf(aim, hull.bounce_limit_deg - _bounce_limit_margin_deg)
	return aim


## How rough the ride feels: 0 up to rough_bounce_from_dps of felt pitching, 1 from rough_bounce_full_dps.
func _rough_share() -> float:
	var span: float = _rough_bounce_full_dps - _rough_bounce_from_dps
	if _rough_bounce_full_dps <= 0.0 or span <= 0.0:
		return 0.0
	return clampf((felt_bounce_dps - _rough_bounce_from_dps) / span, 0.0, 1.0)


## How far into the fast trim the board is: 0 up to running_trim_fast_speed_ms, 1 from
## running_trim_fastest_speed_ms, linear between: where this hull starts to tail-walk with the
## slow speeds' trim (_running_trim_target_deg; trim_aft_when_spearing fades out the same way).
func _fast_trim_share(forward_speed: float) -> float:
	var slow: float = _running_trim_fast_speed_ms
	var span: float = _running_trim_fastest_speed_ms - slow
	return clampf((forward_speed - slow) / span, 0.0, 1.0) if span > 0.0 else (1.0 if forward_speed >= slow else 0.0)


## How far the bounce holds a rider whose board rides with its nose low (SailorConfig.trim_aft_when_spearing's fade
## with speed): 0 = the low nose is lifted, bumps or not; 1 = the bounce holds the rider where they stand. On smooth
## water the fade follows the trim aim's band (_fast_trim_share). In rough water (_rough_share) it runs from
## rough_lift_fade_from_ms to rough_lift_fade_to_ms instead: there the waves shake the board, not a porpoise, so the
## low nose is lifted up to the speed where the waves start to launch the board (rough_lift_fade_to_ms 0 = the
## smooth water's band in rough water too, as before 4 December 2026).
func _bounce_holds_share(forward_speed: float) -> float:
	var smooth: float = _fast_trim_share(forward_speed)
	if _rough_lift_fade_to_ms <= 0.0:
		return smooth
	var span: float = _rough_lift_fade_to_ms - _rough_lift_fade_from_ms
	var rough: float = clampf((forward_speed - _rough_lift_fade_from_ms) / span, 0.0, 1.0) if span > 0.0 else (1.0 if forward_speed >= _rough_lift_fade_to_ms else 0.0)
	return lerpf(smooth, rough, _rough_share())


## The trim the feet press for: the technique's by speed, plus what the rider asks on top
## (SimControls.trim_aim_extra_deg, PH3: the push slider's "more trim"; 0 = the technique's).
func _trim_aim_deg(forward_speed: float) -> float:
	var aim: float = _running_trim_target_deg(forward_speed)
	if _controls_trim_aim_extra_deg != 0.0:
		aim += _controls_trim_aim_extra_deg
	return aim


## Feels how far the board heels past the bank the sailor works toward, on the side away
## from the sailor (_felt_heel_beyond_rad).
func _feel_the_rail(dt: float) -> void:
	var away: float = -signf(lean)
	var beyond: float = (body.heel_rad() - _wanted_bank_rad) * away
	_felt_heel_beyond_rad = lerpf(_felt_heel_beyond_rad, beyond, clampf(dt / _lean_feel_time_s, 0.0, 1.0))


## The heel the sailor feels: the board's heel less the bank that the turn asks for. In a
## turn the water pushes the board sideways (v times the yaw rate) and gravity plus that
## push, the apparent gravity, is what a standing person balances against, as a cyclist
## leans into a bend. A board banked into its turn by exactly atan(v w / g) feels level;
## that is the bank of a carved turn, and a sailor neither fights it nor falls off it.
func _felt_heel_rad() -> float:
	return _apparent_heel_rad(_felt_push_ms2, _felt_lift_ms2)


## The felt heel for the fall checks, with the slower push (fall_feel_time_s).
func _fall_heel_rad() -> float:
	return _apparent_heel_rad(_fall_push_ms2, _fall_lift_ms2)


## The apparent gravity is gravity less the body's own acceleration (a plumb line held
## by the sailor hangs along it); the felt heel is its angle from the deck's normal.
func _apparent_heel_rad(push_ms2: float, lift_ms2: float) -> float:
	var gravity_body: Vector3 = body.to_body(Vector3(0.0, -_gravity_ms2, 0.0))
	var apparent_x: float = gravity_body.x - push_ms2
	var apparent_down: float = -(gravity_body.y - lift_ms2)
	return atan2(apparent_x, maxf(apparent_down, 0.1))


## Updates the felt acceleration: the acceleration the sailor's body is about to get from
## the forces of this step, in deck axes, averaged over balance_feel_time_s (the sense of
## balance does not follow a quick wobble). It is the sailor's own acceleration, through
## the legs: a board that skids round on a stalled fin turns without pushing its sailor
## sideways, and a slam that the legs take up is hardly felt. Called with the step's
## forces on the sailor collected.
func _feel_the_turn(dt: float) -> void:
	# Across the deck the body is accelerated with the hull under its feet: by the hull's
	# own acceleration, its turn and its yaw, not by its roll and pitch (the light hull
	# twitches in roll at a hundred radians per second squared under a slam; that moves
	# the feet a few millimetres, which the ankles take, and throws nobody). Up and down
	# the body is accelerated by its own forces on its legs.
	# The hull's state, read once (see the note at the top).
	var angular_velocity: Vector3 = body.angular_velocity
	var feet_world: Vector3 = body.point_world(feet_body)
	var r: Vector3 = feet_world - body.position
	var up: Vector3 = body.up_axis()
	var alpha_yaw: Vector3 = up * body.angular_acceleration().dot(up)
	_hull_acceleration_at_feet = body.linear_acceleration() + alpha_yaw.cross(r) + angular_velocity.cross(angular_velocity.cross(r))
	var acceleration_world: Vector3 = SimMath.horizontal(_hull_acceleration_at_feet)
	acceleration_world.y = sailor.acceleration_now().y
	var acceleration_body: Vector3 = body.to_body(acceleration_world)
	var blend: float = clampf(dt / maxf(_balance_feel_time_s, dt), 0.0, 1.0)
	_felt_push_ms2 = lerpf(_felt_push_ms2, acceleration_body.x, blend)
	_felt_lift_ms2 = lerpf(_felt_lift_ms2, acceleration_body.y, blend)
	var slow_blend: float = clampf(dt / maxf(_fall_feel_time_s, dt), 0.0, 1.0)
	_fall_push_ms2 = lerpf(_fall_push_ms2, acceleration_body.x, slow_blend)
	_fall_lift_ms2 = lerpf(_fall_lift_ms2, acceleration_body.y, slow_blend)
	_felt_acceleration_world = _felt_acceleration_world.lerp(acceleration_world, blend)


## The frame the sailor stands in: up along the apparent gravity (gravity less the body's
## own felt acceleration, the plumb line in the sailor's hand), x across the board squared
## to that, z aft. The posture is held in this frame, not the deck's: a standing person
## stays upright when the floor tilts under them, and leans into a turn with its push.
func _posture_frame() -> Basis:
	# Only the sideways push counts, and no more than 0.6 g of it (a 31 degree lean): a
	# hull dropping away faster than gravity for a moment must not turn the frame over.
	var push: Vector3 = SimMath.horizontal(_felt_acceleration_world).limit_length(0.6 * _gravity_ms2)
	var apparent_gravity: Vector3 = Vector3(0.0, -_gravity_ms2, 0.0) - push
	return _frame_with_up(-apparent_gravity.normalized())


## Puts the rig on the mast foot, pointing the way the mast foot and the hands make it
## (RigFrame): with the hull's heading and pitch, but upright in roll, leaned and raked
## from there as the controls ask. The rig turns with the hull's yaw and pitch rates, not
## its roll rate. (Held in the apparent gravity like the posture, every sideways jolt of the hull
## leaned the rig, the sail's force swung with it and pushed the hull again, and the board
## wobbled in yaw at about 1 Hz on flat water.) The pitch can follow the hull's with a lag
## of rig_pitch_follow_s (PH16; off: Max, 30 October 2026): a mast foot is a joint, and a board
## bouncing under the rig does not pitch it.
func _hold_the_rig(dt: float = 0.0) -> void:
	# The hull's state, read once (see the note at the top).
	var angular_velocity: Vector3 = body.angular_velocity
	var forward: Vector3 = body.forward()
	# The pitch the rig is held at follows the hull's with a lag (rig_pitch_follow_s): the
	# mast foot is a joint, and a board pitching quickly under the rig does not pitch it. Put
	# on the board (and with no lag), the rig takes the hull's pitch at once.
	var hull_pitch: float = body.pitch_rad()
	var level: Vector3 = SimMath.horizontal(forward)
	# The share of the hull's pitch the rig takes: rig_pitch_with_deck, or its own share while the nose
	# is below level (rig_pitch_with_deck_nose_down, when set).
	var share: float = _rig_pitch_with_deck
	if hull_pitch < 0.0 and _rig_pitch_with_deck_nose_down >= 0.0:
		share = _rig_pitch_with_deck_nose_down
	if share < 1.0:
		# The arms hold the rig's pitch (rig_pitch_with_deck: the sailor stands upright to gravity and holds the
		# boom, and the mast foot is a joint): the rig takes only that share of the hull's pitch, turned back
		# about the deck's across axis (well defined even on a board standing on its tail), and the same share
		# of the hull's pitch rate. The lag (rig_pitch_follow_s) is not used with it.
		# Within rig_pitch_hold_from_deg of level the rig follows the hull as if welded; the arms hold only
		# the pitch beyond it (and the rate, while beyond it).
		var across_deck: Vector3 = body.starboard_axis()
		var held_pitch: float = signf(hull_pitch) * maxf(absf(hull_pitch) - _rig_pitch_hold_from_rad, 0.0)
		if _rig_pitch_hold_from_rad <= 0.0:
			held_pitch = hull_pitch
		var turned_back: float = (1.0 - share) * held_pitch
		forward = forward.rotated(across_deck, -turned_back)
		if _rig_pitch_hold_from_rad <= 0.0 or absf(hull_pitch) > _rig_pitch_hold_from_rad:
			var deck_pitch_rate: float = angular_velocity.dot(across_deck)
			angular_velocity -= across_deck * (deck_pitch_rate * (1.0 - share))
		_rig_pitch_rad = hull_pitch - turned_back
		_rig_pitch_set = true
	elif _rig_pitch_follow_s > 0.0 and _rig_pitch_set and dt > 0.0 and level.length() > 0.2:
		var held: float = lerpf(_rig_pitch_rad, hull_pitch, clampf(dt / _rig_pitch_follow_s, 0.0, 1.0))
		var held_rate: float = (held - _rig_pitch_rad) / dt
		_rig_pitch_rad = held
		# The rig points along the hull's heading at the held pitch, and turns with the
		# held pitch's rate instead of the hull's (about the level across axis; + lifts the
		# bow).
		var heading: Vector3 = level.normalized()
		var across: Vector3 = heading.cross(Vector3.UP)
		angular_velocity += across * (held_rate - angular_velocity.dot(across))
		forward = heading * cos(held) + Vector3.UP * sin(held)
	else:
		_rig_pitch_rad = hull_pitch
		_rig_pitch_set = true
	var z: Vector3 = -forward
	var x: Vector3 = Vector3.UP.cross(z)
	if x.length() < 0.2:
		# Standing on its nose or tail: no heading to speak of; keep the deck's across.
		x = body.starboard_axis()
	x = x.normalized()
	var rig_basis: Basis = Basis(x, z.cross(x), z)
	var spin: Vector3 = angular_velocity - forward * angular_velocity.dot(forward)
	rig.hold_on_hull(body, _mast_foot_local, rig_basis, spin)


## A frame with the given up and the hull's heading: x across the board squared to up,
## z aft.
func _frame_with_up(up: Vector3) -> Basis:
	var across: Vector3 = body.starboard_axis()
	var x: Vector3 = across - up * across.dot(up)
	if x.length() < 0.2:
		x = body.aft_axis().cross(up)
	x = x.normalized()
	return Basis(x, up, x.cross(up))


## Where the feet stand and where the posture puts the centre of mass: the mass model's
## posture (lean, stance, hang-back), taken from the deck at the stance on the centreline
## in the apparent-gravity frame. The feet follow the body out to the rail, but never get
## ahead of it (a sailor whose feet are outboard of their weight falls inboard) and never
## further than the lean the sailor means to have; the rail press shifts them without
## moving the body: the legs angle instead.
func _set_posture() -> void:
	# The weight goes with the trim press (U1.3): pressing the back foot is the body's
	# weight moving over the back foot, so the centre of mass shifts with the feet's
	# pressure, and the hang-back is measured from there. (Until U1.3 the press moved only
	# the point where the legs push: the body stayed ahead of it, the feet had to hold it
	# from tipping forward, and that came out as a bow-down moment at the feet, -117 N·m on
	# the 18 kt beam reach: the front foot pressing, the very opposite of the technique.)
	# With the rider's own press (GP2), the weight is where the feet press it (_feet_pressure_point_m;
	# the technique's trim_press_m without it).
	var press_m: float = _feet_pressure_point_m()
	# The lean the body has: the rider's own, less what the pull has taken (_pulled_toward_the_sail).
	var lean_now: float = lean_with_the_pull()
	mass_model.update(body_stance, lean_now, hang_back_m + press_m, one_body_drop_m, _rig_lean_now_rad)
	# The mass model's answer, read once (see the note at the top).
	var sailor_position_body: Vector3 = mass_model.sailor_position_body
	var body_lean: float = body.to_body(sailor.position - body.origin_world()).x / _lean_max_m
	var feet_lean: float = body_lean
	if absf(lean_now) < absf(body_lean) or signf(lean_now) != signf(body_lean):
		feet_lean = lean_now if signf(lean_now) == signf(body_lean) else 0.0
	feet_body = mass_model.feet_position_body(stance, feet_lean, rail_press, press_m)
	# The body stands at its own stance (the feet may have stepped ahead of it), plus the
	# trim press: the posture hangs from the feet's pressure point.
	posture_centre_body = Vector3(0.0, feet_body.y, sailor_position_body.z - hang_back_m)
	var from_centre: Vector3 = sailor_position_body - posture_centre_body
	var target_world: Vector3 = body.point_world(posture_centre_body) + _posture_frame() * from_centre
	posture_target_body = body.to_body(target_world - body.origin_world())


## The lean the body has: the rider's own lean, less what a pull beyond the body's balance has taken
## (pulled_in_m along the hike's path, _lean_path_m to a unit of lean), down to upright and no further.
func lean_with_the_pull() -> float:
	if pulled_in_m <= 0.0:
		return lean
	return lean - signf(lean) * minf(pulled_in_m / _lean_path_m, absf(lean))


## Where the rig leans sideways: it hangs toward the sailor with the lean (the sailor pulls
## it over), and the arms tilt it further or back within their reach (the controls' tilt of
## this tick).
func _rig_lean_rad() -> float:
	# The rider leans the rig further to windward when powered (SimControls.rig_lean_extra_deg,
	# PH3: the push slider's lean; 0 = the config's max_rig_lean_deg).
	var max_lean_deg: float = _max_rig_lean_deg
	if _controls_rig_lean_extra_deg != 0.0:
		max_lean_deg += _controls_rig_lean_extra_deg
	# The body's lean as it is: a body pulled up by the sail takes the rig with it.
	var lean_now: float = lean_with_the_pull()
	var hanging: float = lean_now * deg_to_rad(max_lean_deg)
	# Hooked in on a short line (harness_line_m), the body holds the boom within the line's
	# length: the rig leans out with the hike as far as that takes, blending in as the sailor
	# hooks in.
	if _harness_line_m > 0.0 and lean_now != 0.0:
		var side: float = signf(lean_now)
		var hooked: float = smoothstep(_feet_out_from_lean, _feet_out_full_lean, absf(lean_now))
		var held: float = maxf(absf(hanging), _line_held_lean_rad(side))
		hanging = side * lerpf(absf(hanging), held, hooked)
	var tilted: float = clampf(_controls_rig_tilt, -1.0, 1.0) * deg_to_rad(_rig_tilt_range_deg)
	var limit: float = deg_to_rad(_max_total_rig_lean_deg)
	return clampf(hanging + tilted, -limit, limit)


## The rig's lean toward the sailor's side (side: +1 starboard) at which the harness line's
## point on the boom (hand_grip_m along it, boom_height_m up the mast) comes within
## harness_line_m of the body's centre of mass: the smallest such lean, or the one that comes
## closest if none up to max_total_rig_lean_deg does. In the rig's axes from the mast foot, at
## the rake and the boom's angle of the last substep. As the rig leans over the line's point
## moves out and down toward a hiked body and then past it, so the gap has one low point: found
## by golden section, and the lean where the gap first closes to the line by bisection.
func _line_held_lean_rad(side: float) -> float:
	var com: Vector3 = rig.to_body(sailor.position - rig.foot_world)
	var rake: float = sail.rake_rad
	var chord: Vector3 = Vector3(sail.sail_side * sin(sail.sheet_angle_rad), 0.0, cos(sail.sheet_angle_rad))
	if _line_gap_m(0.0, com, rake, chord) <= _harness_line_m:
		return 0.0
	var ratio: float = 0.618034
	var lo: float = 0.0
	var hi: float = deg_to_rad(_max_total_rig_lean_deg)
	for i: int in 16:
		var a: float = hi - ratio * (hi - lo)
		var b: float = lo + ratio * (hi - lo)
		if _line_gap_m(side * a, com, rake, chord) < _line_gap_m(side * b, com, rake, chord):
			hi = b
		else:
			lo = a
	var closest: float = 0.5 * (lo + hi)
	if _line_gap_m(side * closest, com, rake, chord) > _harness_line_m:
		return closest
	lo = 0.0
	hi = closest
	for i: int in 12:
		var mid: float = 0.5 * (lo + hi)
		if _line_gap_m(side * mid, com, rake, chord) > _harness_line_m:
			lo = mid
		else:
			hi = mid
	return hi


## The distance from the harness line's point on the boom to the centre of mass (rig axes,
## from the mast foot) with the rig leaned by lean_rad: the mast as SailModel.mast_direction()
## points it, the boom along the level chord, or square to that mast (SailModel.boom_direction).
func _line_gap_m(lean_rad: float, com: Vector3, rake: float, chord: Vector3) -> float:
	var mast: Vector3 = Vector3(sin(lean_rad), cos(lean_rad) * cos(rake), cos(lean_rad) * sin(rake))
	var boom: Vector3 = chord
	if _boom_square_to_mast:
		boom = (chord - mast * chord.dot(mast)).normalized()
	return (mast * _boom_height_m + boom * _hand_grip_m - com).length()


## The sailor's own movements: stepping back as the board accelerates, and leaning to
## balance. Both are rate-limited to what a person can do. They set the posture: where
## the feet stand and where the body's centre is held over them.
func _update_sailor(dt: float) -> void:
	# The controls are this tick's copies (see the note at the top).
	var forward_speed: float = -body.to_body(body.velocity).z
	var stance_target: float = smoothstep(_stance_speed_start_ms, _stance_speed_full_ms, forward_speed)
	# Balancing the rig's pull (SailorConfig.stance_balance_share): the forward pull on the hands,
	# a boom's height up, against the weight moved from the rest stance to the straps.
	# The pull's moment as a share of the weight shift from the rest stance to the straps.
	var pull_share: float = 0.0
	if _stance_travel_m > 0.0:
		var pull_forward: float = maxf(-body.to_body(hand_force_world).z, 0.0)
		pull_share = pull_forward * _boom_height_m / (_sailor_mass_kg * _gravity_ms2 * _stance_travel_m)
	stance_balance_target = clampf(_stance_balance_share * pull_share, 0.0, 1.0)
	stance_target = maxf(stance_target, stance_balance_target)
	# Felt: the nose driven down by the rig's pull sends the weight back at any speed
	# (SailorConfig.stance_dive_from_deg); a board settling as it slows, the sail eased, does not (a
	# sailor steps forward then), so the felt part fades in with the pull (a share of 0.15 to 0.5).
	# What the sailor feels of the pitch: averaged over stance_feel_time_s, so a nose dive of a second
	# or two is felt and the waves' bobbing (1 to 2 Hz) hardly moves the weight.
	if sail.sail_side != _stance_last_sail_side:
		# The first look after a reset or a water start is not a flip.
		if _stance_last_sail_side != 0:
			_since_sail_flip_s = 0.0
		_stance_last_sail_side = sail.sail_side
	else:
		_since_sail_flip_s += dt
	var pitch_now_deg: float = rad_to_deg(body.pitch_rad())
	stance_felt_pitch_deg = lerpf(stance_felt_pitch_deg, pitch_now_deg, clampf(dt / _stance_feel_time_s, 0.0, 1.0)) if _stance_feel_time_s > 0.0 else pitch_now_deg
	if _stance_dive_full_deg > _stance_dive_from_deg:
		var nose_down_deg: float = -stance_felt_pitch_deg
		var felt: float = clampf((nose_down_deg - _stance_dive_from_deg) / (_stance_dive_full_deg - _stance_dive_from_deg), 0.0, 1.0)
		# Getting going on a course, not in a manoeuvre: in a tack or a gybe the nose dips and the sail
		# fills again with the board slow, and a step back there (or less of the step round the mast)
		# threw the sailor off in the lake suite's turns. So not while stepping, and not for
		# stance_felt_after_flip_s after the sail went across.
		var in_manoeuvre: bool = _controls_step_forward > 0.0 or _since_sail_flip_s < _stance_felt_after_flip_s
		if not in_manoeuvre:
			stance_target = maxf(stance_target, felt * smoothstep(0.15, 0.5, pull_share))
	# Through the hump the weight goes aft as long as the bow is below the hump attitude
	# (SailorConfig.hump_trim_deg), and stays there once the bow is up: a sailor steps back
	# until the nose lifts and does not walk forward again while the board climbs onto the
	# plane. (Until Session 39 the stance followed the bow in proportion, so the sailor
	# walked forward as soon as the bow began to rise and pressed it down again mid-hump.)
	var hump_speed: float = _board_residuary_peak_froude * sqrt(_gravity_ms2 * _board_length_m)
	# With a margin (SailorConfig.hump_step_band_ms), once back the weight stays back down to the hump speed less
	# the band; 0: only above the hump speed, as before.
	if forward_speed > hump_speed:
		_hump_stepped = true
	elif forward_speed < hump_speed - _hump_step_band_ms:
		_hump_stepped = false
	if forward_speed > hump_speed or (_hump_step_band_ms > 0.0 and _hump_stepped):
		var bow_deg: float = rad_to_deg(body.pitch_rad())
		var bow_low: bool = bow_deg < _hump_trim_deg
		# A board standing on its tail (the bow more than stance_bow_high_deg above hump_trim_deg) lets
		# the weight forward again, to what the speed and the pull ask for: a sailor does not hold the
		# weight back while the tail drags (the realism audit B, 7 November 2026; 0: held as before).
		var bow_high: bool = _stance_bow_high_deg > 0.0 and stance_felt_pitch_deg > _hump_trim_deg + _stance_bow_high_deg
		if not bow_high:
			stance_target = maxf(stance_target, 1.0 if bow_low else stance)
	# In a tack the sailor steps round the front of the mast instead, and quickly, but only
	# as far as the nose allows: a board still carrying speed buries its nose under a sailor
	# who steps forward too early, so the sailor stops stepping (and backs off) as the
	# bottom at the nose sinks toward deck depth, where the water would come over the nose.
	var stepping: bool = _controls_step_forward > 0.0
	var nose_depth: float = buoyancy.point_depths_m[buoyancy.bow_centre_index]
	var nose_room: float = clampf((_board_thickness_m - nose_depth) / _nose_dive_ramp_m, 0.0, 1.0)
	stance_target = lerpf(stance_target, -1.0, clampf(_controls_step_forward, 0.0, 1.0) * nose_room)
	var stance_rate: float = _step_rate_per_s if stepping else _stance_rate_per_s
	# Moving aft toward the straps may be slower than moving forward (SailorConfig.stance_aft_rate_per_s; 0: the
	# same rate both ways). From the rest stance aft only: coming back from the step round the mast is not slowed.
	if not stepping and _stance_aft_rate_per_s > 0.0 and stance_target > stance and stance >= 0.0:
		stance_rate = minf(stance_rate, _stance_aft_rate_per_s)
	if not _controls_freeze_fore_aft:
		stance = move_toward(stance, stance_target, stance_rate * dt)
		body_stance = move_toward(body_stance, stance, _stance_rate_per_s * dt)
	# Trimming with the feet over the hump: the back foot presses when the bow is below
	# hump_trim_deg, the front foot when it is above (nothing below hump speed, where the
	# stance does the work; nothing while stepping round the mast in a tack).
	var trimming: bool = forward_speed > hump_speed and not stepping and _controls_balance_reflex
	_move_the_feet_press(trimming, clampf(_controls_lean, -1.0, 1.0), dt)
	if _trim_feel_time_s > 0.0:
		_trim_by_feel(trimming, forward_speed, dt)
	else:
		var press_target: float = 0.0
		if trimming:
			# Only as far as the board is planing: standing on the tail of a board that has
			# dropped off the plane sinks the stern and rears the nose.
			# The trim aimed for falls with the speed (_running_trim_target_deg).
			var trim_target_deg: float = _trim_aim_deg(forward_speed)
			press_target = clampf((trim_target_deg - rad_to_deg(body.pitch_rad())) / _trim_press_band_deg, -1.0, 1.0) * _trim_press_max_m * clampf(hull.planing_ratio, 0.0, 1.0)
		if not _controls_freeze_fore_aft:
			var rate_ms: float = _trim_press_rate_ms
			if feet_pitch_press != 0.0:
				rate_ms *= _technique_share(feet_pitch_press)
			trim_press_m = move_toward(trim_press_m, press_target, rate_ms * dt)
	trim_press_m = _press_within_straps(trim_press_m)
	front_foot_couple_nm = _front_foot_couple_nm(trimming, forward_speed)

	var asked: float = clampf(_controls_lean, -1.0, 1.0)
	_asked_lean = asked
	_asked_across = _controls_boom_across
	# The lean the controls ask for is weight on a rail: the feet press it (rail_press),
	# which banks the board, and a banked planing board carves. The bank that asks for
	# is the one a coordinated turn at carve_rate_dps (times the lean) needs at this
	# speed, atan(v w / g), capped at bank_max_deg: the fall checks allow that much heel
	# on purpose. The body itself is leaned to balance, not to bank.
	rail_press = move_toward(rail_press, asked, _rail_press_rate_per_s * dt)
	var lean_target: float = asked
	if _controls_balance_reflex:
		_feel_the_rail(dt)
		var bank_target: float = _bank_for_turn(asked, forward_speed) + _fin_load_bank_rad(asked)
		_wanted_bank_rad = move_toward(_wanted_bank_rad, bank_target, deg_to_rad(_bank_rate_dps) * dt)
		# The sailor leans against the pull in the hands: the hands' moment about the feet
		# (positive = the body is being pulled over to port) is answered by moving the
		# weight to starboard (positive lean) until the weight's moment about the feet
		# matches it: the centre of mass at (moment / weight) outboard of the feet.
		var weight_n: float = _sailor_mass_kg * _gravity_ms2
		var feed_forward: float = _balance_moment_gain * (_felt_hand_moment_nm / weight_n + feet_body.x) / _lean_max_m
		# A body the pull has taken part of the way in (pulled_in_m) leans out that much more to stand where
		# the weight balances the pull: without it the rider followed the eased sail in and went over.
		if pulled_in_m > 0.0:
			feed_forward += signf(lean) * pulled_in_m / _lean_path_m
		lean_target = clampf(feed_forward, -1.0, 1.0)
	else:
		_wanted_bank_rad = 0.0
	lean = move_toward(lean, lean_target, _lean_rate_per_s * dt)

	# The boom pulls the sailor forward; the sailor leans back until their weight balances
	# the pull about the feet (the same balance as the sideways lean, fore and aft). A
	# positive moment about the starboard axis tips the body's top aft, so a forward pull
	# at the hands is a negative one, answered by the weight that far behind the feet.
	var weight_n: float = _sailor_mass_kg * _gravity_ms2
	# Beyond that, the front foot's couple: the body hangs further back and the front foot, pulling
	# up in its strap, holds it there (_front_foot_couple_nm).
	var hang_target: float = clampf((-_balance_moment_gain * _felt_hand_pitch_moment_nm + front_foot_couple_nm) / weight_n, 0.0, _hang_back_max_m)
	# Pitch reflex: when the nose rises fast the sailor moves their weight forward, and back
	# when it drops. This is how a sailor stops a planing board from porpoising. (On a
	# pitched deck the body stands square to gravity by itself: the posture is held in the
	# apparent gravity, so the weight stays over the feet and does not push the low end
	# further down.)
	if _controls_balance_reflex:
		var pitch_rate: float = body.angular_velocity_body().x
		hang_target = clampf(hang_target - _pitch_reflex_m_per_rad_s * pitch_rate, -0.3, _hang_back_max_m)
	if not _controls_freeze_fore_aft:
		hang_back_m = move_toward(hang_back_m, hang_target, _lean_rate_per_s * _hang_back_max_m * dt)
	# One body: the hike and the hang-back together reach no further than the body is long.
	_keep_within_one_body()

	# The posture: where the body's centre is held and where the feet stand. The rig's own
	# mass leans with the rig.
	_rig_lean_now_rad = _rig_lean_rad()
	_set_posture()


## One body (PH28, P2.1): the centre of mass is one body's reach from the feet
## (body_reach_share of the height: 0.57, Gourlay & Martellotta 2011) and no further. A body
## hanging back from its feet pivots about them, so it drops as it hangs back: the posture's
## height comes down (one_body_drop_m) as far as it must to keep the centre of mass within
## reach, but no lower than the full hike's height (the hips about 0.5 m above the deck, the
## photos of riders at full power). So the level distance from the feet, across and aft
## together, reaches at most what one body reaches at that lowest height (0.86 m on the
## default sailor: the full hike's own outboard reach). A body hiked out and hanging back at
## the same time shares that between the two: when they ask for more, both are scaled down by
## the same share, so the body leans the way the two pulls ask, as far as it reaches. (Until
## PH28 the hike and the hang-back were added as if each had the body's whole reach: at 24 kt
## on the broad reach the centre of mass sat 0.89 m out, 0.51 m back and 0.42 m up, 1.11 m
## from the feet and 0.24 m behind the tail: Documentation/reports/ph28/hull_balance.md,
## section 12. A first version kept the standing height while hanging back, which left a body
## not hiked out only 0.35 m of hang-back: the 24 kt broad reach then ploughed nose-down at
## 4.5 m/s from the start: Documentation/reports/ph28/rider_feet_body.md, step B.)
func _keep_within_one_body() -> void:
	var reach: float = _body_reach_share * _height_m
	var lowest_m: float = mass_model.com_above_feet_m(1.0)
	var out_max: float = sqrt(maxf(reach * reach - lowest_m * lowest_m, 0.0))
	if mass_model.com_out_from_feet_m(lean, hang_back_m) > out_max:
		# The largest share of the hike and the hang-back that keeps the level distance within
		# reach, by bisection (the distance is not simply monotonic in the share: the feet step
		# out to the rail as the hike grows); 12 steps place it within 0.03 %.
		var lo: float = 0.0
		var hi: float = 1.0
		for i: int in 12:
			var mid: float = 0.5 * (lo + hi)
			if mass_model.com_out_from_feet_m(lean * mid, hang_back_m * mid) <= out_max:
				lo = mid
			else:
				hi = mid
		lean *= lo
		hang_back_m *= lo
	# The body drops as far as one body needs at this level distance.
	var out: float = mass_model.com_out_from_feet_m(lean, hang_back_m)
	var height_within_reach: float = sqrt(maxf(reach * reach - out * out, 0.0))
	one_body_drop_m = maxf(mass_model.com_above_feet_m(lean) - height_within_reach, 0.0)


## The front foot's couple (PH28, P1.1): the rider pulls up with the front foot in its strap and
## presses the back foot, a nose-up moment through the feet. A couple between the feet is
## internal to the windsurfer: with the weight standing still, what the front foot lifts the
## rider's body gets back, and the board's trim cannot change. What the pull does is hold the
## body from tipping back when it hangs behind the back foot further than the pull in the hands
## alone holds it, so that is how it is built: the body hangs this moment over its weight
## further back (_update_sailor), and the feet pass the moment to the deck (_apply_leg_forces,
## within _feet_pitch_within_straps). The rider uses it in the straps and over the hump (the
## trim press's "trimming"), while the board rides below the trim aimed for, in proportion to
## how far below in the trim press's bands (the same aim and band as _trim_by_feel), up to the
## held pull times the straps' spread. No number of its own but the pull (Max's).
func _front_foot_couple_nm(trimming: bool, forward_speed: float) -> float:
	if not trimming or stance < 1.0 or _strap_spread_m <= 0.0:
		return 0.0
	var felt_deg: float = felt_trim_deg if _trim_feel_time_s > 0.0 else rad_to_deg(body.pitch_rad())
	var below_aim: float = clampf((_trim_aim_deg(forward_speed) - felt_deg) / _trim_press_band_deg, 0.0, 1.0)
	# The rider's own press (GP2): pressing the back foot, the front foot pulls up in its strap at
	# least as hard as they press; pressing the front foot, the technique's pull for its trim stands
	# aside as far as they press (the nose is meant to go down). The pull on a nose drop below stays.
	if feet_pitch_press > 0.0:
		below_aim = maxf(below_aim, feet_pitch_press)
	elif feet_pitch_press < 0.0:
		below_aim *= _technique_share(feet_pitch_press)
	# The nose dropping fast (off a crest, PH43): the front foot pulls up at once, in proportion
	# to the nose-down rate up to front_foot_react_dps, whatever the felt trim says. 0 = off.
	var dropping: float = 0.0
	if _front_foot_react_dps > 0.0:
		dropping = clampf(-rad_to_deg(body.angular_velocity_body().x) / _front_foot_react_dps, 0.0, 1.0)
	return maxf(below_aim, dropping) * _front_foot_pull_held_n * _strap_spread_m


## The pitch part of the feet's moment (PH28): two feet in their straps pass a nose-up moment as
## far as all the weight on the back foot (the legs' force times the back strap's distance behind
## the feet's pressure point) and the front foot's pull in its strap (times the straps' spread)
## reach; nose-down as far as all the weight on the front foot and the back foot's pull. Beyond
## the held pull the straps hold up to the brief pull for tip_time_s at a time, as the hips do;
## what is left is the feet_pitch_excess_nm, which tips the body. Out of the straps the feet
## stand where they like and pass it all, as before PH28.
func _feet_pitch_within_straps(pitch_nm: float, legs_force: Vector3, dt: float) -> float:
	if stance < 1.0 or _strap_spread_m <= 0.0:
		_front_foot_hard_s = 0.0
		return pitch_nm
	var weight_on_feet: float = maxf(legs_force.dot(body.up_axis()), 0.0)
	var held_nm: float = _front_foot_pull_held_n * _strap_spread_m
	var brief_nm: float = maxf(_front_foot_pull_brief_n, _front_foot_pull_held_n) * _strap_spread_m
	var nose_up_held: float = weight_on_feet * maxf(_back_strap_z_m - feet_body.z, 0.0) + held_nm
	var nose_down_held: float = weight_on_feet * maxf(feet_body.z - _front_strap_z_m, 0.0) + held_nm
	if pitch_nm > nose_up_held or -pitch_nm > nose_down_held:
		_front_foot_hard_s += dt
	else:
		_front_foot_hard_s = 0.0
	var brief_extra: float = brief_nm - held_nm if _front_foot_hard_s <= _front_foot_pull_brief_s else 0.0
	return clampf(pitch_nm, -(nose_down_held + brief_extra), nose_up_held + brief_extra)


## The feet's pressure stays between the footstraps (BoardConfig.back_strap_from_tail_m and
## front_strap_from_tail_m): the press goes no further aft than all the weight on the back
## strap, and, once the stance is in the straps, no further forward than all of it on the
## front strap. A stance still forward of the front straps (by the mast) is not held back.
func _press_within_straps(press_m: float) -> float:
	var stance_z: float = mass_model.stance_z_m(stance)
	var aft_limit: float = maxf(_back_strap_z_m - stance_z, 0.0)
	var forward_limit: float = minf(_front_strap_z_m - stance_z, 0.0) if stance_z > _front_strap_z_m else -INF
	return clampf(press_m, forward_limit, aft_limit)


## Trimming by feel (SailorConfig.trim_feel_time_s): the rider feels the board's attitude and
## its bounce over a second or two. While planing, the weight keeps moving aft (slowly, at
## trim_press_rate_ms) as long as the board rides below the trim aimed for, and forward when it
## rides above it (quickly, at trim_press_release_ms) or starts to chatter (the bounce felt
## beyond bounce_tolerance_dps, at the slow rate; with the nose low a bouncing board keeps the
## weight going aft, SailorConfig.trim_aft_when_spearing). The press
## reaches as far as trim_press_max_m times the share of the weight the hull planes on, as the
## press of the moment does. Off the plane (or stepping in a tack) it goes back to nothing at
## once (trim_press_release_ms: the rider steps off the tail).
func _trim_by_feel(trimming: bool, forward_speed: float, dt: float) -> void:
	var blend: float = clampf(dt / _trim_feel_time_s, 0.0, 1.0)
	var pitch_rate_dps: float = rad_to_deg(body.angular_velocity_body().x)
	felt_trim_deg = lerpf(felt_trim_deg, rad_to_deg(body.pitch_rad()), blend)
	felt_bounce_dps = sqrt(lerpf(felt_bounce_dps * felt_bounce_dps, pitch_rate_dps * pitch_rate_dps, blend))
	if _controls_freeze_fore_aft:
		return
	# In the air (a launch, PH43: the rider has joined the hull) the press holds where it is: a
	# rider off a crest moves no weight along the board until it lands.
	if launch_coupling > 0.0:
		return
	if not trimming:
		trim_press_m = move_toward(trim_press_m, 0.0, _trim_press_release_ms * dt)
		return
	var reach_m: float = _trim_press_max_m * clampf(hull.planing_ratio, 0.0, 1.0)
	var aim: float = clampf((_trim_aim_deg(forward_speed) - felt_trim_deg) / _trim_press_band_deg, -1.0, 1.0)
	var chatter: float = clampf((felt_bounce_dps - _bounce_tolerance_dps) / _bounce_tolerance_dps, 0.0, 1.0)
	# Easing off on a chatter wins over the aim while the board rides at or above the trim aimed
	# for: a board that porpoises with its nose up goes forward. Riding well below the aim (a band
	# or more), a chattering board is spearing with its nose low, the wet front swinging into the
	# nose rocker, and a rider who walks forward then drives the nose in (PH16 step 17: Max's own
	# setup bounced at 1.8 Hz between -4 and +2.7 degrees of pitch with the rider walking forward,
	# and sailed steady once the rider stopped). There the chatter only stops the creep aft.
	var push: float = aim * (1.0 - chatter) - chatter * clampf(1.0 - aim, 0.0, 1.0)
	# The low nose lifted (SailorConfig.trim_aft_when_spearing, E01.S08 T10): below the aim the
	# bounce's say fades out as the nose gets further below it, and a band or more below the
	# weight keeps going aft, bumps or not. In chop the waves alone shake the board far past the
	# tolerance, and a rider who held still there left the bent fin's push holding the tail up
	# and the nose in the water. At the aim (aim 0) both rules give -chatter: forward. Only at
	# the slow speeds' trim: it fades out over the band where the aim falls (_fast_trim_share),
	# and from there the bounce holds the rider as before. Faster, on the open sea's waves at 24
	# to 30 kt, the nose lifted this way launched the board off the waves and it fell.
	if _trim_aft_when_spearing and aim > 0.0:
		var low_nose_push: float = aim - chatter * (1.0 - aim)
		push = lerpf(low_nose_push, push, _bounce_holds_share(forward_speed))
	# The rider's own press (GP2): the technique's search, the chatter's easing off included, stands
	# aside as far as the rider presses (_feet_pressure_point_m puts the weight where they press).
	if feet_pitch_press != 0.0:
		push *= _technique_share(feet_pitch_press)
	# Onto the tail slowly, searching; off it quickly when the nose rides above the aim (a board
	# heading up into a tack slows with its nose rising, and a rider still on the tail rears it).
	var rate: float = _trim_press_release_ms if aim < 0.0 else _trim_press_rate_ms
	trim_press_m = clampf(trim_press_m + push * rate * dt, -reach_m, reach_m)


# --- The feet's press (GP2) ---------------------------------------------------------------------
# The rider's own press with the feet in the straps (SimControls.feet_roll_press and feet_pitch_press;
# the body on the mouse, package B; PHYSICS_SPEC.md section 7.5, "The feet's press"). The feet stay
# where they are; what changes is how they press: the toes against the heels (the feet's roll moment)
# and the back foot against the front foot (the weight between the straps). With nothing pressed
# every function here leaves the technique exactly as it was.

## The feet's press in the telemetry (Telemetry.feet_roll_press, feet_pitch_press, toes_share and
## back_foot_share): what the rider presses, and how the feet press now, whoever asks.
func _fill_feet_telemetry(t: Telemetry) -> void:
	t.feet_roll_press = feet_roll_press
	t.feet_pitch_press = feet_pitch_press
	# The roll part of the feet's moment is about the aft axis, positive lifting the starboard rail:
	# with the sailor out to starboard that puts the leeward (port) rail down, the toes.
	var roll_nm: float = body.to_body(feet_moment_world).z
	t.toes_share = clampf(roll_nm * signf(lean) / _feet_moment_max_nm, -1.0, 1.0) if _feet_moment_max_nm > 0.0 else 0.0
	var spread: float = _back_strap_z_m - _front_strap_z_m
	t.back_foot_share = clampf((feet_body.z - _front_strap_z_m) / spread, 0.0, 1.0) if is_finite(spread) and spread > 0.0 else 0.5
	t.feet_press_reach = clampf(stance, 0.0, 1.0) * _planing_share() if sailor_state == SailorState.SAILING else 0.0


## Moves feet_roll_press and feet_pitch_press toward what the controls ask, at the pace of a deliberate
## weight shift: from the middle to an end in feet_press_time_s. They act only with the feet in the
## straps (the stance), planing (_planing_share; and the trim press's "trimming": not stepping round
## the mast) and the toes and the heels also not while the controls ask for a turn (that bank is the
## turn's, as the fin's load is in _fin_load_bank_rad); the weight between the feet holds where it is
## in the air. Elsewhere they go back to the middle at the same pace. Nothing asked and nothing
## pressed: nothing happens.
func _move_the_feet_press(trimming: bool, asked: float, dt: float) -> void:
	if _controls_feet_roll_press == 0.0 and _controls_feet_pitch_press == 0.0 and feet_roll_press == 0.0 and feet_pitch_press == 0.0:
		return
	var in_the_straps: float = clampf(stance, 0.0, 1.0) * _planing_share() if trimming else 0.0
	var not_turning: float = 1.0 - clampf(absf(asked), 0.0, 1.0)
	var roll_wanted: float = clampf(_controls_feet_roll_press, -1.0, 1.0) * in_the_straps * not_turning
	var pitch_wanted: float = clampf(_controls_feet_pitch_press, -1.0, 1.0) * in_the_straps
	# In the air (a launch, PH43) the weight stays where it is along the board, as the technique's does.
	if launch_coupling > 0.0:
		pitch_wanted = feet_pitch_press
	var step: float = dt / maxf(_feet_press_time_s, dt)
	feet_roll_press = move_toward(feet_roll_press, roll_wanted, step)
	feet_pitch_press = move_toward(feet_pitch_press, pitch_wanted, step)


## How far the board planes, for the feet's press: 1 from feet_press_planing_full of the weight on the
## planing lift, 0 at feet_press_planing_from and below (the hump, where pressing the tail rears the nose).
func _planing_share() -> float:
	var span: float = _feet_press_planing_full - _feet_press_planing_from
	if span <= 0.0:
		return 1.0 if hull.planing_ratio >= _feet_press_planing_full else 0.0
	return clampf((hull.planing_ratio - _feet_press_planing_from) / span, 0.0, 1.0)


## How much of the technique's own correction is left while the rider presses this hard: all of it
## in the middle, none at a full press. The rider who presses has taken that job over.
static func _technique_share(press: float) -> float:
	return 1.0 - clampf(absf(press), 0.0, 1.0)


## Where the feet's pressure is along the board, metres aft of the stance: the technique's own
## (trim_press_m, the search for the trim aimed for), moved toward the back strap as the rider presses
## the back foot or toward the front strap with the front foot, all the way at a full press (all the
## weight on that strap). The weight goes with it, as with the technique's press (U1.3: the posture
## hangs from the feet's pressure point), so the press is a pitch moment of the weight on the feet
## times how far it moves: about 850 N over 0.6 m between the straps of Max's board.
func _feet_pressure_point_m() -> float:
	if feet_pitch_press == 0.0:
		return trim_press_m
	var strap_m: float
	if feet_pitch_press > 0.0:
		# As far aft as the straps let the pressure go (on a board without straps, the press's reach).
		strap_m = minf(_press_within_straps(INF), _trim_press_max_m)
	else:
		strap_m = maxf(_press_within_straps(-INF), -_trim_press_max_m)
	return lerpf(trim_press_m, strap_m, absf(feet_pitch_press))


## The toes against the heels (_fin_load_bank_rad, while feet_roll_press is not 0): the rotation of
## the ankles turns the board feet_roll_press times feet_press_rail_deg further to leeward (the toes)
## or back toward flat and beyond (the heels) than the technique's own bank, radians. Not scaled by the
## hike, as the technique's bank is: the rider presses on purpose with the feet in the straps, however
## far the body hangs out (the hike's scaling muted the first build's rail to a fifth on a broad
## reach, gp2_mouse_body.md section 7). The feet's reflex then holds the board there with all the
## roll moment they have (feet_moment_max_nm, what the body's balance leaves), as it holds the
## technique's bank.
func _pressed_bank_rad() -> float:
	return deg_to_rad(feet_roll_press * _feet_press_rail_deg)


## The pressure of the toes (_fin_load_bank_rad): while the board stays short of the bank they turn it
## to (the fin or the water holding it up), the feet aim further, as far as their reflex reaches (from
## its full moment one way to its full moment the other, as the technique's own correction of a board
## heeled past its bank does the other way): the feet press harder, up to all their roll moment on the
## toes. The heels have that already: the technique's correction aims further to windward when the
## board heels past the bank.
func _pressed_reach_rad() -> float:
	return 2.0 * _feet_moment_max_nm / _feet_roll_stiffness_nm_per_rad * maxf(feet_roll_press, 0.0)


## The water the fin carries when it moves broadside: a flat plate of chord c moving
## normal to itself carries rho pi c^2 / 4 per metre of span (Newman, Marine Hydrodynamics,
## 1977, table 4.3, a = c / 2); the hull bottom is a wall at its root, a mirror, so the
## two-dimensional value holds along the span. 2.8 kg for the 38 cm fin: about a third of
## the board's own mass, and the one part of the water around the hull that is still
## there when the hull skims. Times the part of the span under water.
func _fin_added_mass_kg() -> float:
	var chord: float = _fin_area_m2 / maxf(_fin_span_m, 0.01)
	return _water_density_kg_m3 * PI * chord * chord / 4.0 * _fin_span_m * fin.immersed_fraction


## All the water that moves with the hull sideways: its immersed sides and the fin.
func _sway_added_mass_kg() -> float:
	return hull.sway_added_mass_kg + _fin_added_mass_kg()


## The inertia of the hull plus the water it drags along when it turns (yaw), pitches and
## rolls (the wet bottom's added inertias, from the last hull computation).
func _inertia_with_added_water(base: Basis) -> Basis:
	var inertia: Basis = base
	inertia.x = Vector3(inertia.x.x + hull.pitch_added_inertia_kgm2, inertia.x.y, inertia.x.z)
	var fin_lever: float = _fin_root_local.z - body.com_offset_body.z
	var yaw_added: float = hull.yaw_added_inertia_kgm2 + _fin_added_mass_kg() * fin_lever * fin_lever
	inertia.y = Vector3(inertia.y.x, inertia.y.y + yaw_added, inertia.y.z)
	inertia.z = Vector3(inertia.z.x, inertia.z.y, inertia.z.z + hull.roll_added_inertia_kgm2)
	return inertia


## A launch (PH43, SailorConfig.launch_carry_share): how far board and rider go as one in pitch.
## 0 while the hull carries at least launch_carry_share of what it has been carrying lately
## (_hull_load_avg_n: in steady planing the rig and the fin carry up to two thirds of the
## weight, so the hull's own recent load is the yardstick, not the weight), rising to 1 where
## the hull carries nothing (the kit in the air), times how far the feet are in the straps (the
## stance). 0 with the option off, and before the hull has carried anything.
func _launch_coupling() -> float:
	if _launch_carry_share <= 0.0 or _hull_load_avg_n < 50.0:
		return 0.0
	var carried: float = maxf(hull.hull_load_n, 0.0) / _hull_load_avg_n
	var in_the_straps: float = clampf(stance, 0.0, 1.0)
	return in_the_straps * clampf(1.0 - carried / _launch_carry_share, 0.0, 1.0)


## What the hull has been carrying lately: its load averaged over launch_load_memory_s (a
## first-order lag), the yardstick of _launch_coupling. While the kit is in the air the memory
## holds (the lift that let go is not forgotten within the flight).
func _remember_hull_load(dt: float) -> void:
	if _launch_load_memory_s <= 0.0:
		_hull_load_avg_n = maxf(hull.hull_load_n, 0.0)
		return
	if launch_coupling > 0.0:
		return
	var blend: float = clampf(dt / _launch_load_memory_s, 0.0, 1.0)
	_hull_load_avg_n = lerpf(_hull_load_avg_n, maxf(hull.hull_load_n, 0.0), blend)


## The pitch inertia the rider and the rig add to the hull's at this coupling (kg m2): the
## whole windsurfer's about its centre of mass (MassModel.inertia_body, with the posture of the
## moment) less the hull's own, times the coupling. On the water (coupling 0) nothing: the hull
## answers the legs as before.
func _rider_pitch_inertia_kgm2(coupling: float) -> float:
	if coupling <= 0.0:
		return 0.0
	var whole_kit: float = mass_model.inertia_body.x.x
	return coupling * maxf(whole_kit - _hull_inertia_body.x.x, 0.0)


## Two bodies that lock together share their angular momentum (5 December 2026,
## SailorConfig.launch_shares_momentum, PHYSICS_SPEC.md 17.19). The hull with its water
## (hull_kgm2, pitch) turns at its own rate; the rider and the rig turn at theirs
## (rider_pitch_rate_rads). When more of the rider joins (joined_now above joined_before, kg m2),
## the part that joins brings its own momentum and the pair goes on at the shared rate:
##   rate = ((hull + joined_before) * hull's rate + (joined_now - joined_before) * rider's rate)
##          / (hull + joined_now)
## A 3.4 kg m2 hull flicked nose-down over a crest and joined by 70 kg m2 turning slowly goes on
## slowly. When a part lets go again (the landing) it keeps the rate it had, the hull's, and
## the hull keeps its own: nothing changes for the hull, and the free part's rate becomes the
## mix of what was free and what came loose. The free part follows the hull as the legs pass the
## hull's turning on: a first-order lag at the legs' own frequency (1 / (2 pi f), 0.2 s at
## 0.8 Hz). With the option off the rider's rate is not kept and the hull's rate is untouched
## (PH43 as it was).
func _share_pitch_momentum_with_the_rider(hull_kgm2: float, joined_before_kgm2: float, joined_now_kgm2: float, dt: float) -> void:
	if not _launch_shares_momentum:
		rider_pitch_rate_rads = 0.0
		return
	var omega_body: Vector3 = body.angular_velocity_body()
	var hull_rate_rads: float = omega_body.x
	if joined_now_kgm2 > joined_before_kgm2:
		var joining_kgm2: float = joined_now_kgm2 - joined_before_kgm2
		var turning_kgm2: float = hull_kgm2 + joined_before_kgm2
		hull_rate_rads = (turning_kgm2 * hull_rate_rads + joining_kgm2 * rider_pitch_rate_rads) / (turning_kgm2 + joining_kgm2)
		omega_body.x = hull_rate_rads
		body.angular_velocity = body.basis * omega_body
	elif joined_now_kgm2 < joined_before_kgm2:
		var free_before_kgm2: float = maxf(_rider_pitch_inertia_kgm2(1.0) - joined_before_kgm2, 0.0)
		var loose_kgm2: float = joined_before_kgm2 - joined_now_kgm2
		rider_pitch_rate_rads = (free_before_kgm2 * rider_pitch_rate_rads + loose_kgm2 * hull_rate_rads) / (free_before_kgm2 + loose_kgm2)
	if _leg_natural_frequency_hz <= 0.0:
		rider_pitch_rate_rads = hull_rate_rads
		return
	var follow_time_s: float = 1.0 / (TAU * _leg_natural_frequency_hz)
	rider_pitch_rate_rads = lerpf(rider_pitch_rate_rads, hull_rate_rads, clampf(dt / follow_time_s, 0.0, 1.0))


## The roll inertia the rider and the rig add to the hull's at this coupling (kg m2,
## SailorConfig.launch_holds_roll): the whole windsurfer's about its centre of mass, with the
## rider hung out where they are, less the hull's own, times the coupling. Nothing with the
## option off, and nothing on the water.
func _rider_roll_inertia_kgm2(coupling: float) -> float:
	if not _launch_holds_roll or coupling <= 0.0:
		return 0.0
	return coupling * maxf(mass_model.inertia_body.z.z - _hull_inertia_body.z.z, 0.0)


## The same sharing of momentum as in pitch, about the board's long axis (the body's z).
## Always shared: this rule is new, there is no older behaviour to keep.
func _share_roll_momentum_with_the_rider(hull_kgm2: float, joined_before_kgm2: float, joined_now_kgm2: float, dt: float) -> void:
	if not _launch_holds_roll:
		rider_roll_rate_rads = 0.0
		return
	var omega_body: Vector3 = body.angular_velocity_body()
	var hull_rate_rads: float = omega_body.z
	if joined_now_kgm2 > joined_before_kgm2:
		var joining_kgm2: float = joined_now_kgm2 - joined_before_kgm2
		var turning_kgm2: float = hull_kgm2 + joined_before_kgm2
		hull_rate_rads = (turning_kgm2 * hull_rate_rads + joining_kgm2 * rider_roll_rate_rads) / (turning_kgm2 + joining_kgm2)
		omega_body.z = hull_rate_rads
		body.angular_velocity = body.basis * omega_body
	elif joined_now_kgm2 < joined_before_kgm2:
		var whole_kgm2: float = maxf(mass_model.inertia_body.z.z - _hull_inertia_body.z.z, 0.0)
		var free_before_kgm2: float = maxf(whole_kgm2 - joined_before_kgm2, 0.0)
		var loose_kgm2: float = joined_before_kgm2 - joined_now_kgm2
		rider_roll_rate_rads = (free_before_kgm2 * rider_roll_rate_rads + loose_kgm2 * hull_rate_rads) / (free_before_kgm2 + loose_kgm2)
	if _leg_natural_frequency_hz <= 0.0:
		rider_roll_rate_rads = hull_rate_rads
		return
	var follow_time_s: float = 1.0 / (TAU * _leg_natural_frequency_hz)
	rider_roll_rate_rads = lerpf(rider_roll_rate_rads, hull_rate_rads, clampf(dt / follow_time_s, 0.0, 1.0))


## The hull's inertia with the rider's shares added: pitch (the x axis, across the board) and
## roll (the z axis, along it).
func _with_rider_inertia(base: Basis, pitch_extra_kgm2: float, roll_extra_kgm2: float) -> Basis:
	var inertia: Basis = _with_rider_pitch_inertia(base, pitch_extra_kgm2)
	if roll_extra_kgm2 <= 0.0:
		return inertia
	inertia.z = Vector3(inertia.z.x, inertia.z.y, inertia.z.z + roll_extra_kgm2)
	return inertia


## The hull's inertia with the rider's pitch share added (the x axis, across the board).
func _with_rider_pitch_inertia(base: Basis, extra_kgm2: float) -> Basis:
	if extra_kgm2 <= 0.0:
		return base
	var inertia: Basis = base
	inertia.x = Vector3(inertia.x.x + extra_kgm2, inertia.x.y, inertia.x.z)
	return inertia


## The air under the board (PH43, BoardConfig.air_lift). The apparent wind meets the dry part of
## the bottom, from the wet front (the transom, out of the water) to the nose, at the angle the
## board's pitch and the nose rocker's mean slope give, and pushes square to it. The dry part is
## a plate of low aspect ratio (its width squared over its area): the normal force coefficient
## is Kp sin(a) cos(a) + Kv sin(a)^2 (Polhamus 1966), Kp the slender wing's pi AR / 2 (Jones
## 1946) times air_lift_slope_factor, Kv air_vortex_lift, capped at air_normal_max (a plate
## square to the flow). It acts air_centre_from_nose of the dry part's length behind the nose
## (0.4: a low-aspect-ratio plate's centre of pressure, an estimate). On a board flying
## nose-high off a crest at 20 m/s of apparent wind it is tens of newtons up and ahead of the centre of mass,
## so nose-up; on the water, at 1 to 2 degrees of trim, a few newtons. Nothing when the air
## flows away from the bottom (the deck side is not modelled).
func _apply_air_under_the_board() -> void:
	air_force_world = Vector3.ZERO
	air_lift_n = 0.0
	air_pitch_nm = 0.0
	if not _air_lift:
		return
	var wet_front_m: float = hull.wetted_aft_m + hull.wetted_length_m if hull.wetted_length_m > 0.0 else 0.0
	var dry_m: float = _board_length_m - wet_front_m
	if dry_m < 0.05:
		return
	var middle_m: float = wet_front_m + 0.5 * dry_m
	# The dry part's area (Simpson's rule on the bottom's width) and its mean slope.
	var area_m2: float = dry_m * (board_config.bottom_width_at(wet_front_m) + 4.0 * board_config.bottom_width_at(middle_m) + board_config.bottom_width_at(_board_length_m)) / 6.0
	if area_m2 < 0.01:
		return
	var slope: float = (board_config.bottom_rise_m(_board_length_m) - board_config.bottom_rise_m(wet_front_m)) / dry_m
	# Out of the bottom into the air: down, and a little forward where the rocker rises.
	var normal_world: Vector3 = body.to_world(Vector3(0.0, -1.0, -slope).normalized())
	var centre_m: float = _board_length_m - _air_centre_from_nose * dry_m
	var centre_body: Vector3 = Vector3(0.0, -0.5 * _board_thickness_m + board_config.bottom_rise_m(centre_m), 0.5 * _board_length_m - centre_m)
	var centre_world: Vector3 = body.point_world(centre_body)
	var air: Vector3 = wind.velocity_at(centre_world) - body.point_velocity(centre_world)
	var speed: float = air.length()
	if speed < 0.5:
		return
	var into: float = -air.dot(normal_world)  # the air's speed into the bottom's face
	if into <= 0.0:
		return
	var along: float = sqrt(maxf(speed * speed - into * into, 0.0))
	var alpha: float = atan2(into, along)
	var aspect: float = board_config.bottom_width_at(middle_m) * board_config.bottom_width_at(middle_m) / area_m2
	var cn: float = _air_lift_slope_factor * 0.5 * PI * aspect * sin(alpha) * cos(alpha) + _air_vortex_lift * sin(alpha) * sin(alpha)
	cn = minf(cn, _air_normal_max)
	var q: float = 0.5 * air_density_kg_m3 * speed * speed
	air_force_world = -normal_world * (q * area_m2 * cn)
	body.add_force_at(centre_world, air_force_world)
	air_lift_n = air_force_world.y
	air_pitch_nm = body.to_body((centre_world - body.position).cross(air_force_world)).x


## The rig is held at the mast foot (a joint: force, no moment) and at the boom by the
## hands and the harness line. Taken as weightless in motion (8 kg against the sailor's
## 75), it is in balance at every instant: the moment of the sail force and of the rig's
## weight about the mast foot is what the hands hold. A force at the grip balances it
## only across the grip line r (from the mast foot to the grip): H_perp = (M x r) / |r|^2;
## along r the sailor may pull or push as they like (that only loads the mast), and the
## part of the moment about r itself, which no force there can supply, is the twist the
## two hands take as a couple and pass through the body to the feet.
##
## The pull along r is the harness. Hooked in, the sailor hangs in a line from the hips
## to the boom, and lets it carry as much of the pull as its direction allows, the arms
## taking only what is left: the line's tension T along d (from the hips to the grip) and
## the pull s along r are the least-squares fit of T d to H_perp + s r. With the hips
## below and outboard of the boom the line pulls upward: the harness carries a good part
## of the sailor's weight, the feet go light, and the rig presses the mast foot down (the
## mast foot pressure every windsurfer feels, which holds the nose down at speed). With
## the line slack (T would be negative) the arms hold the rig and nothing changes. What
## is left of the sail force and the rig's weight goes into the hull at the mast foot.
func _apply_rig_forces() -> void:
	# The rig's and the sail's state, read once (see the note at the top).
	var foot_world: Vector3 = rig.foot_world
	var sail_force: Vector3 = sail.force_world
	var mast_dir: Vector3 = sail.mast_direction()
	# From the mast foot to the grip, along the rig's own axes (the sailor's frame).
	var grip: Vector3 = rig.to_world(mast_dir * _boom_height_m + sail.boom_direction_local * _hand_grip_m)
	_hands_world = foot_world + grip
	hand_grip_body = body.to_body(_hands_world - body.origin_world())
	var rig_weight: Vector3 = Vector3(0.0, -_gravity_ms2 * _rig_mass_kg, 0.0)
	var rig_com: Vector3 = rig.to_world(mast_dir * _rig_com_height_m)
	var moment: Vector3 = (sail.ce_world - foot_world).cross(sail_force) + rig_com.cross(rig_weight)
	var grip_length_squared: float = maxf(grip.length_squared(), 0.01)
	var hand_perp: Vector3 = moment.cross(grip) / grip_length_squared
	_hand_twist_world = grip * (moment.dot(grip) / grip_length_squared)
	var along_grip: float = 0.0
	harness_tension_n = 0.0
	var line: Vector3 = foot_world + grip - sailor.position
	if line.length() > 0.3:
		var r_hat: Vector3 = grip / sqrt(grip_length_squared)
		var d_hat: Vector3 = line.normalized()
		var c: float = r_hat.dot(d_hat)
		if 1.0 - c * c > 0.05:
			harness_tension_n = maxf(hand_perp.dot(d_hat) / (1.0 - c * c), 0.0)
			along_grip = c * harness_tension_n
	hand_force_world = hand_perp + grip * (along_grip / sqrt(grip_length_squared))
	mast_foot_force_world = sail_force + rig_weight - hand_force_world
	body.add_force_at(foot_world, mast_foot_force_world)
	sailor.add_force(hand_force_world)


## Air drag of the sailor's body, on the sailor. Small but real: it is what keeps a sail's
## lift-to-drag ratio near what sailors actually get.
func _apply_windage() -> void:
	windage_force_world = Vector3.ZERO
	var apparent: Vector3 = wind.velocity_at(sailor.position) - sailor.velocity
	var speed: float = apparent.length()
	if speed < 0.1:
		return
	var drag: float = 0.5 * air_density_kg_m3 * _windage_area_cd_m2 * speed * speed
	windage_force_world = apparent / speed * drag
	sailor.add_force(windage_force_world)


## The legs, between the feet on the deck and the body's centre of mass. Across the deck
## the body rides the hull (its mass is in the hull's sideways and yaw inertia, see
## _set_hull_mass_properties, and _ride_the_hull keeps it on the posture). Up and down
## the legs are a spring and damper at leg_natural_frequency_hz (the knees) with a soft
## stop at the end of their travel: what the board does under the feet (a wave, a slam)
## the knees take, and the body hardly moves. The steady loads, the weight and the pull
## the body has taken up (hold_feel_time_s), the legs carry outright, as a person braced
## against a pull does; across the deck the pull goes straight through.
##
## The deck gets the same force back at the feet, and a moment. A point mass carries no
## moment, so the steady loads on the body (the weight the legs hold, the pull at the
## boom, the body's own inertia as the hull accelerates under it, the hands' twist) have
## to balance about the centre of mass, and what is left over is what the feet pass to
## the deck. With it goes the toes-and-heels reflex that holds the board at the bank the
## sailor wants (feet_roll_stiffness_nm_per_rad). In roll the feet can pass at most
## feet_moment_max_nm; the rest would tip the body sideways, which the hips, the knees
## and the arms on the boom can hold up to hip_force_max_n (and the harness line more):
## tipped harder than that for longer than tip_time_s, the sailor goes. A sailor in
## balance passes nothing beyond where the feet stand; an overpowered one heels the
## board a little, then goes over the sail.
func _apply_leg_forces(dt: float) -> void:
	# The sailor's and the hull's state, read once (see the note at the top).
	var m: float = sailor.mass_kg
	var sailor_position: Vector3 = sailor.position
	var sailor_velocity: Vector3 = sailor.velocity
	var g: float = _gravity_ms2
	var weight: Vector3 = Vector3(0.0, -g * m, 0.0)
	var feet_world: Vector3 = body.point_world(feet_body)
	var target_world: Vector3 = body.point_world(posture_target_body)

	# The pull taken up by the body: at once across the deck, over hold_feel_time_s in
	# the vertical. The lean answers the pull averaged over lean_feel_time_s.
	var pull: Vector3 = hand_force_world + windage_force_world
	var blend: float = clampf(dt / maxf(_hold_feel_time_s, dt), 0.0, 1.0)
	_held_force_world = _held_force_world.lerp(pull, blend)
	var lean_blend: float = clampf(dt / maxf(_lean_feel_time_s, dt), 0.0, 1.0)
	_felt_hand_moment_nm = lerpf(_felt_hand_moment_nm, hand_moment_body.z, lean_blend)
	_felt_hand_pitch_moment_nm = lerpf(_felt_hand_pitch_moment_nm, hand_moment_body.x, lean_blend)
	var hold: Vector3 = Vector3(-pull.x, g * m - _held_force_world.y, -pull.z)

	# The knees: the spring and damper in the vertical, posture minus body, with the
	# damper on the body's speed relative to the deck under the feet, held to the
	# impulse that would bring the two to the same speed (the exact result for a damper
	# integrated implicitly: the hull end is light). The legs run from the feet, so their
	# length is the body's height above the feet, not above the deck's centreline: when
	# the hull rolls and the windward rail rises under the feet, the legs are pressed and
	# press the rail back down (the legs' roll stiffness, k times the rail offset squared).
	var feet_above_centre: float = feet_world.y - body.point_world(posture_centre_body).y
	var along: float = target_world.y + feet_above_centre - sailor_position.y
	var omega_leg: float = TAU * _leg_natural_frequency_hz
	var k_leg: float = m * omega_leg * omega_leg
	var c_leg: float = 2.0 * _leg_damping_ratio * m * omega_leg
	var spring_n: float = k_leg * along
	if absf(along) > _leg_travel_m:
		spring_n += 10.0 * k_leg * (along - signf(along) * _leg_travel_m)
	var relative_v: float = body.point_velocity(feet_world).y - sailor_velocity.y
	var knees: Vector3 = Vector3(0.0, spring_n + _damper_force(c_leg, relative_v, feet_world, Vector3.UP, dt), 0.0)

	# The moment the legs' force leaves about the centre of mass, which the feet pass to
	# the deck, plus the toes-and-heels reflex holding the bank. The legs' force here is
	# the hold and the knees, plus the body's height times the force that carries it with
	# the deck (the last substep's: the body's inertia at its height above the deck, the
	# part of that lever the attachment does not apply itself).
	var hands_world: Vector3 = _hands_world
	var com_from_feet: Vector3 = sailor_position - feet_world
	var legs_force: Vector3 = hold + knees
	var height_lever: Vector3 = Vector3(0.0, -com_from_feet.y, 0.0).cross(_attachment_force_world)
	var moment_to_deck: Vector3 = (-com_from_feet).cross(legs_force) + height_lever + (hands_world - sailor_position).cross(hand_force_world) + _hand_twist_world
	var roll_axis: Vector3 = body.aft_axis()
	var heel_error: float = body.heel_rad() - _wanted_bank_rad
	var heel_rate: float = -body.angular_velocity_body().z
	# A positive torque about the aft axis lifts the starboard rail (less heel).
	var reflex: float = _feet_roll_stiffness_nm_per_rad * heel_error + _feet_roll_damping_nms_per_rad * heel_rate
	# The body's balance comes first; the bank is held with what the feet have left.
	var feet_max: float = _feet_moment_max_nm
	var residual: float = moment_to_deck.dot(roll_axis)
	var residual_passed: float = clampf(residual, -feet_max, feet_max)
	# What the feet cannot pass (as before), and what the pull does with it: the body goes toward the sail.
	feet_moment_excess_nm = residual - residual_passed
	if _pull_tips_the_body:
		# The steady part alone: the pull in the hands against the weight the legs hold. What a slam adds for
		# a moment (the knees' spring, the hull jumping under the feet) the hips ride out, as before.
		var steady_to_deck: Vector3 = (-com_from_feet).cross(hold) + (hands_world - sailor_position).cross(hand_force_world) + _hand_twist_world
		residual_passed = _pulled_toward_the_sail(steady_to_deck.dot(roll_axis), residual, feet_max, com_from_feet, roll_axis, dt)
	if _implicit_damping:
		# Worked out from the heel and the roll rate the hull will have at the end of the step: on its tail the hull
		# has under 1 kg m2 of roll inertia, and the plain form's 600 N m s/rad threw it back and forth each step.
		# What else rolls the hull this step: the water, the fin and the rig so far, the legs' force at the feet and
		# the body's balance through them. A torque about the aft axis lifts the starboard rail: less heel.
		var others_nm: float = body.torque_sum().dot(roll_axis) + residual_passed + (feet_world - body.position).cross(-legs_force).dot(roll_axis)
		reflex = implicit_spring_damper_nm(_feet_roll_stiffness_nm_per_rad, _feet_roll_damping_nms_per_rad, heel_error, heel_rate,
			-others_nm, body.inertia_about(roll_axis), dt)
	var roll_passed: float = residual_passed + clampf(reflex, -feet_max - residual_passed, feet_max - residual_passed)
	# In pitch the feet pass what the straps hold (PH28; until then all of it).
	var across_axis: Vector3 = body.starboard_axis()
	var pitch_residual: float = moment_to_deck.dot(across_axis)
	var pitch_passed: float = _feet_pitch_within_straps(pitch_residual, legs_force, dt)
	feet_pitch_excess_nm = pitch_residual - pitch_passed
	# What the feet cannot pass would tip the body about them: a force across the leg
	# line at the centre of mass, excess / leg length. The hips hold it up to hip_max;
	# more than that for longer than a jolt and the body goes.
	var leg_length: float = maxf(com_from_feet.length(), 0.3)
	var leg_dir: Vector3 = com_from_feet / leg_length
	var lever: float = maxf(1.0 - leg_dir.dot(roll_axis) * leg_dir.dot(roll_axis), 0.3)
	_tipping_force_world = roll_axis.cross(leg_dir) * (feet_moment_excess_nm / (leg_length * lever))
	var pitch_lever: float = maxf(1.0 - leg_dir.dot(across_axis) * leg_dir.dot(across_axis), 0.3)
	_tipping_force_world += across_axis.cross(leg_dir) * (feet_pitch_excess_nm / (leg_length * pitch_lever))
	var hip_max: float = _hip_force_max_n + _harness_hold_max_n * clampf(absf(lean), 0.0, 1.0)
	tipping_share = _tipping_force_world.length() / maxf(hip_max, 1.0)
	if _tipping_force_world.length() > hip_max:
		_tipping_for_s += dt
	else:
		_tipping_for_s = 0.0

	# A body speeding up toward the sail is not held against that part of the pull: the deck feels the pull
	# less the body's mass times its acceleration.
	leg_force_world = hold + knees + _pulled_in_force_world
	feet_moment_world = moment_to_deck + roll_axis * (roll_passed - residual) + across_axis * (pitch_passed - pitch_residual)
	# The back foot against the fin (PH35): the sideways hold enters the hull at the foot the rider
	# chooses, a yaw couple on the hull and nothing else (_back_foot_yaw_nm).
	back_foot_yaw_nm = _back_foot_yaw_nm(hold)
	if back_foot_yaw_nm != 0.0:
		feet_moment_world += body.up_axis() * back_foot_yaw_nm
	sailor.add_force(leg_force_world)
	body.add_force_at(feet_world, -leg_force_world)
	body.add_torque(feet_moment_world)
	hand_moment_body = body.to_body((hands_world - feet_world).cross(hand_force_world))
	_pull_the_harness_line(hands_world, target_world, dt)

	knee_bend_m = along
	leg_sway_m = 0.0


## The back foot against the fin (PH35, the push slider; sailor_controls_plan.md P1.2 and P4.1).
## The sailor's sideways hold against the sail's pull goes into the hull through the feet at the
## feet's pressure point, which the trim press puts at the back strap once the board planes: all
## of it is on the back foot there already. What a rider in the straps can add is the two feet
## pushing against each other sideways: the back foot pressing to leeward against its strap
## harder than the hold asks and the front foot pulling to windward in its strap by the same
## amount (or the reverse). That is a pure yaw couple on the hull and nothing else: the force
## balance, the body's posture, the heel and the trim are untouched. With the back foot the tail
## goes to leeward and the bow to windward, and to keep the course the rig goes forward, so the
## sail's side force acts further ahead, the rails carry less of it and the fin, under the back
## foot, carries more: its angle of attack rises and with it its lift and the upward part of its
## lift (the bend, the heel). Too far and the fin stalls (the soft spin-out of today; PH6 is the
## sudden one). The bound is what a strap holds a foot pulling sideways: back_foot_push_n
## (SailorConfig, 150 N held, the same estimate as the front foot's upward pull), times the
## straps' spread: 88.5 N m on Max's board at a full push (SimControls.back_foot_push, -1 the
## front foot to +1 the back foot), and only as far as the feet are in the straps (the stance).
## The couple's sense follows the pull: the back foot pushes the way the sail pulls, to
## leeward, so on either tack a positive push turns the bow to windward. Positive turns the bow
## to port. With nothing to push against (no pull) or the control at 0: nothing, bit for bit.
func _back_foot_yaw_nm(hold_world: Vector3) -> float:
	var push: float = clampf(_controls_back_foot_push, -1.0, 1.0)
	if push == 0.0 or _strap_spread_m <= 0.0:
		return 0.0
	var pull_x: float = -body.to_body(hold_world).x  # the hull's share of the hold, to leeward
	if absf(pull_x) < 1.0:
		return 0.0
	var in_the_straps: float = clampf(stance, 0.0, 1.0)
	return signf(pull_x) * push * _back_foot_push_n * _strap_spread_m * in_the_straps


## The harness line as a rope between the hips and the boom. Its length is what the
## posture gives it; hooked in, it pulls the body toward the boom when the boom has moved
## further away than that (the board rising under the sailor) and does nothing when the
## boom is closer (the board dropping away). The pull goes into the rig and so into the
## hull at the mast foot. The steady part of the sailor's hanging weight is already in
## the rig balance (_apply_rig_forces); this is only the jolt.
func _pull_the_harness_line(hands_world: Vector3, target_world: Vector3, dt: float) -> void:
	harness_jolt_n = 0.0
	# A line without stiffness is not there (the rope is off, section 7.5): its damper on
	# its own acted as a rigid strut against the boom rising and jolted the body with up
	# to 700 N when the board was kicked up at rest.
	if harness_tension_n <= 0.0 or _harness_line_stiffness_n_m <= 0.0:
		return
	var line: Vector3 = hands_world - sailor.position
	var length: float = line.length()
	var rest: float = (hands_world - target_world).length()
	if length < 0.05 or length <= rest:
		return
	var direction: Vector3 = line / length
	var separating: float = (body.point_velocity(hands_world) - sailor.velocity).dot(direction)
	var pull: float = _harness_line_stiffness_n_m * (length - rest)
	if separating > 0.0:
		pull += _damper_force(_harness_line_damping_ns_m, separating, hands_world, direction, dt)
	harness_jolt_n = pull
	sailor.add_force(direction * pull)
	body.add_force_at(body.point_world(_mast_foot_local), -direction * pull)



## The pull the body cannot balance (SailorConfig.pull_tips_the_body, 5 December 2026). steady_nm is the roll
## moment the feet would have to pass to the deck for the body to stay as it is against the sail's pull and
## its own weight (positive: the body is being tipped to port); residual_nm the same with what a slam adds for
## a moment (the knees' spring, the hull jumping under the feet). The feet pass at most feet_max_nm either
## way. Hiked out against the sail, what is left of a steady pull toward the sail has nothing to hold it: the
## body's mass speeds up along the hike's path,
##   a = (toward - feet_max) x (how much of a turn about the feet the path is) / (mass x distance from the feet)
## and pulled_in_m grows: the body comes up and in (lean_with_the_pull), its weight's lever shrinks, and the
## pull wins faster still, as on the water. When the feet hold again (the sail eased, a gust gone) the rider
## brings the body back out with what the feet have to spare, no faster than their own pace (a critically
## damped return at 4 x lean_rate_per_s, which settles in about the time a full lean takes). Returns the
## moment the feet pass for the body's balance: all they can while it is pulled in, the residual itself in
## balance (as before), and a little more while they push the body back out.
##
## Only for a body hiked out against the pull (the feet out on the rail, feet_out_from_lean): standing by the
## mast the old rule stands (the hips' hold for tip_time_s), and so it does for a slam's jolt, for a body
## tipped back, away from the sail, and in pitch.
func _pulled_toward_the_sail(steady_nm: float, residual_nm: float, feet_max_nm: float, com_from_feet: Vector3, roll_axis: Vector3, dt: float) -> float:
	_pulled_in_force_world = Vector3.ZERO
	var side: float = signf(lean)
	if absf(lean) <= _feet_out_from_lean:
		pulled_in_m = 0.0
		_pulled_in_ms = 0.0
		return clampf(residual_nm, -feet_max_nm, feet_max_nm)
	# A body hiked to starboard (side +1) is pulled toward the sail by a moment that tips it to port.
	var toward_nm: float = steady_nm * side
	# The way the centre of mass goes when the body is pulled in: across the deck toward the board and up,
	# along the hike's path. A turn about the feet moves it across the leg line; the path takes this share.
	var across: Vector3 = SimMath.horizontal(body.starboard_axis()).normalized()
	var path: Vector3 = (-side * _lean_max_m * across + Vector3.UP * _lean_height_drop_m) / _lean_path_m
	var turn: Vector3 = roll_axis.cross(com_from_feet) * side
	var arm_m: float = maxf(turn.length(), 0.3)
	var share: float = clampf(path.dot(turn) / arm_m, 0.3, 1.0)
	var mass_arm: float = sailor.mass_kg * arm_m / share
	# With the feet doing all they can against it. Negative: the feet hold the body, with this to spare.
	var free_ms2: float = (toward_nm - feet_max_nm) / mass_arm
	var accel: float = free_ms2
	if free_ms2 < 0.0:
		var omega: float = 4.0 * _lean_rate_per_s
		accel = maxf(-omega * omega * pulled_in_m - 2.0 * omega * _pulled_in_ms, free_ms2)
	_pulled_in_ms += accel * dt
	pulled_in_m += _pulled_in_ms * dt
	if pulled_in_m <= 0.0:
		# Back on the hike: nothing more to bring back.
		pulled_in_m = 0.0
		if _pulled_in_ms < 0.0:
			_pulled_in_ms = 0.0
			accel = maxf(accel, 0.0)
	_pulled_in_force_world = -side * across * (sailor.mass_kg * accel * _lean_max_m / _lean_path_m)
	return clampf(residual_nm - accel * mass_arm * side, -feet_max_nm, feet_max_nm)


## Across the deck the body goes with the deck under its feet: the force that makes the
## body's horizontal acceleration the same as the feet's is found from the hull's
## response to it and applied to both: F on the body, -F on the hull. The hull feels it
## at the deck under the body's mass: the body's horizontal offset from the feet (hiked
## out, hanging back) is a lever on the hull's yaw and pitch, which is what lets a hull
## with a sailor hiked out a metre to windward turn about their common centre of mass,
## near the sailor, not about the hull's own (a lumped sailor at the hull's centre made
## the board seven times too sluggish in yaw). The body's height above the deck is a
## lever too, but that one goes through the ankles (_apply_leg_forces), bounded: put
## here, a metre of lever on a hull with next to no roll inertia blew up.
##   a_feet = A - B F,  m a_sailor = F (the other horizontal forces on the body cancel in
##   the hold),  a_sailor = a_feet  =>  (I + m B) F = m A
## with A the feet's acceleration from the forces collected so far and B the 2 x 2
## horizontal mobility of the feet for a force at the deck under the body.
func _attach_sailor_across_the_deck() -> void:
	var m: float = sailor.mass_kg
	var feet_world: Vector3 = body.point_world(feet_body)
	var under_body: Vector3 = feet_world + SimMath.horizontal(sailor.position - feet_world)
	var a: Vector3 = SimMath.horizontal(body.acceleration_at(feet_world))
	var ex: Vector3 = Vector3.RIGHT
	var ez: Vector3 = Vector3.BACK
	var bxx: float = 1.0 + m * body.mobility(feet_world, under_body, ex, ex)
	var bxz: float = m * body.mobility(feet_world, under_body, ex, ez)
	var bzx: float = m * body.mobility(feet_world, under_body, ez, ex)
	var bzz: float = 1.0 + m * body.mobility(feet_world, under_body, ez, ez)
	var det: float = bxx * bzz - bxz * bzx
	if absf(det) < 1e-9:
		return
	var fx: float = (bzz * m * a.x - bxz * m * a.z) / det
	var fz: float = (-bzx * m * a.x + bxx * m * a.z) / det
	_attachment_force_world = Vector3(fx, 0.0, fz)
	sailor.add_force(_attachment_force_world)
	body.add_force_at(under_body, -_attachment_force_world)


## The body rides the hull across the deck: after the hull has moved, the body's
## horizontal position and speed are those of its posture (the deck under the feet plus
## the posture's own, slow moves). Up and down it is on its legs.
func _ride_the_hull(dt: float) -> void:
	var feet_world: Vector3 = body.point_world(feet_body)
	var target_world: Vector3 = body.point_world(posture_target_body)
	var offset: Vector3 = SimMath.horizontal(target_world - feet_world)
	# The posture's own moves are at the sailor's pace (lean_rate_per_s of lean_max_m, a
	# walking pace); a jump of the frame is a jump, not a speed. Faster than that, a body
	# moved into the apparent gravity of a turn kicked the hull round with its inertia,
	# the push grew, and the board spun up to 100 degrees a second at a tack's entry.
	var offset_rate: Vector3 = Vector3.ZERO
	if _offset_prev_valid:
		offset_rate = ((offset - _offset_prev) / dt).limit_length(_lean_rate_per_s * _lean_max_m)
	_offset_prev = offset
	_offset_prev_valid = true
	var v_target: Vector3 = SimMath.horizontal(body.point_velocity(feet_world)) + offset_rate
	sailor.ride(target_world.x, target_world.z, v_target.x, v_target.z)


## A spring and a damper on one of the hull's turns (k newton metres per radian away from where it should be, c per
## radian per second), worked out from the angle and the rate the hull will have at the end of the step instead of
## the ones it has now (a linearly implicit step, SimConfig.implicit_damping). The rate at the end of the step, with
## I the inertia the torque meets and others_nm what else turns the hull this step (positive the way the angle grows):
##   rate' = (rate + dt (others - k angle) / I) / (1 + (c dt + k dt^2) / I)
##   torque = k (angle + dt rate') + c rate'
## With a fine step this is the plain k angle + c rate. With a damper that is strong for the inertia it is what holds
## the turn still against the other torques within the step and no more, so the hull cannot be thrown past rest and
## back (the exact result for a damper integrated implicitly, as _damper_force has it for the legs).
static func implicit_spring_damper_nm(k: float, c: float, angle: float, rate: float, others_nm: float, inertia: float, dt: float) -> float:
	var i: float = maxf(inertia, 1e-9)
	var rate_then: float = (rate + dt * (others_nm - k * angle) / i) / (1.0 + (c * dt + k * dt * dt) / i)
	return k * (angle + dt * rate_then) + c * rate_then


## A damper's force c v along a direction, held to what would bring the sailor and the
## hull point to the same speed within the step: m_reduced v / dt, with the reduced mass
## of the two ends (1 / m_sailor + 1 / m_hull_effective at the feet).
func _damper_force(c: float, relative_speed: float, feet_world: Vector3, direction: Vector3, dt: float) -> float:
	var m_hull: float = body.effective_mass_at(feet_world, direction)
	var m_reduced: float = 1.0 / (1.0 / sailor.mass_kg + 1.0 / maxf(m_hull, 0.1))
	var force: float = c * relative_speed
	var limit: float = m_reduced * absf(relative_speed) / dt
	return clampf(force, -limit, limit)


func _fill_telemetry(controls: SimControls) -> void:
	var t: Telemetry = telemetry
	t.time_s = time_s
	t.position = body.origin_world()
	var v_h: Vector3 = SimMath.horizontal(body.velocity)
	t.speed_ms = v_h.length()
	t.speed_kmh = t.speed_ms * 3.6
	t.speed_kt = t.speed_ms / SimMath.KNOT_MS
	t.heading_deg = rad_to_deg(SimMath.heading_rad(body.basis))
	t.pitch_deg = rad_to_deg(body.pitch_rad())
	t.heel_deg = rad_to_deg(body.heel_rad())
	t.yaw_rate_dps = rad_to_deg(body.angular_velocity_body().y)
	t.leeway_deg = rad_to_deg(SimMath.slip_angle_rad(body.to_body(v_h)))

	var from_true: Vector3 = wind.from_direction()
	t.wind_from_bearing_deg = rad_to_deg(wind.current_from_bearing_rad)
	t.tws_10m_kt = wind.speed_at_height(wind.config.reference_height_m) / SimMath.KNOT_MS
	t.tws_at_sail_kt = sail.true_wind_at_ce_world.length() / SimMath.KNOT_MS
	t.twa_deg = rad_to_deg(body.wind_angle_rad(from_true))
	# The wind the sail meets comes from where the air at the sail comes from (a map's local
	# wind); before the sail has been computed, the mean wind.
	var at_sail: Vector3 = sail.true_wind_at_ce_world
	t.twa_at_sail_deg = rad_to_deg(body.wind_angle_rad(-at_sail)) if at_sail.length_squared() > 1e-6 else t.twa_deg
	t.vmg_ms = v_h.dot(from_true)
	t.aws_kt = sail.aws_ms / SimMath.KNOT_MS
	t.awa_deg = rad_to_deg(sail.awa_rad)

	t.sail_side = sail.sail_side
	t.sheet = controls.sheet
	t.rake = controls.rake
	t.rig_tilt = controls.rig_tilt
	t.boom_across = controls.boom_across
	t.is_backwinded = sail.is_backwinded
	t.rig_lean_deg = rad_to_deg(sail.rig_lean_rad)
	t.sail_angle_deg = rad_to_deg(sail.sail_angle_rad())
	t.alpha_deg = rad_to_deg(sail.alpha_rad)
	t.sail_lift_n = sail.lift_n
	t.sail_drag_n = sail.drag_n
	t.drive_n = sail.drive_n
	t.side_force_n = sail.side_force_n
	t.is_luffing = sail.is_luffing
	t.ce_local = sail.ce_local

	t.fin_slip_deg = rad_to_deg(fin.slip_rad)
	t.fin_lift_n = fin.lift_n
	t.fin_drag_n = fin.drag_n
	t.fin_stalled = fin.is_stalled
	t.fin_immersed = fin.immersed_fraction
	t.fin_ventilated_share = fin.ventilated_share
	# How much the fin lifts the kit: the world-upward part of its force (U2).
	t.fin_up_n = fin.force_world.y
	# Its load: the lift coefficient as a share of the peak, the coefficient at the stall angle.
	var fin_cl_peak: float = absf(fin.lift_coefficient(deg_to_rad(fin_config.stall_peak_deg)))
	t.fin_load_share = absf(fin.cl) / fin_cl_peak if fin_cl_peak > 0.0 else 0.0
	# The tilt of the fin's lift out of the board's plane, toward the deck: atan2 of its part
	# along the board's up axis over its part in the board's plane. The drag lies in the plane
	# too, along the flow and square to the lift, so it is taken out of the plane's part. A
	# stiff fin has no part along the up axis: zero.
	var fin_force_body: Vector3 = body.to_body(fin.force_world)
	var fin_in_plane_sq: float = fin_force_body.x * fin_force_body.x + fin_force_body.z * fin_force_body.z
	var fin_side_n: float = sqrt(maxf(fin_in_plane_sq - fin.drag_n * fin.drag_n, 0.0))
	t.fin_tilt_deg = rad_to_deg(atan2(fin_force_body.y, fin_side_n)) if fin.lift_n > 0.0 else 0.0
	# The bent tip's angle (U2, section 4 "The fin bends"): zero for a stiff fin.
	t.fin_bend_tip_deg = rad_to_deg(fin.bend_tip_rad)

	t.buoyancy_n = buoyancy.buoyancy_force_n
	t.submersion_ratio = buoyancy.submersion_ratio
	t.wetted_area_m2 = buoyancy.wetted_area_m2
	t.planing_lift_n = hull.planing_lift_n
	t.planing_ratio = hull.planing_ratio
	t.wetted_length_m = hull.wetted_length_m
	t.wetted_aft_m = hull.wetted_aft_m
	t.friction_area_m2 = hull.friction_area_m2
	t.wet_front_m = hull.wetted_aft_m + hull.wetted_length_m
	t.spray_root_factor = hull.spray_root_factor
	t.heave_added_mass_kg = hull.heave_added_mass_kg
	# The heeling moment the sailor has to hold: the hands' pull about the feet (what the
	# autopilot trims the sheet to).
	t.heeling_torque_nm = hand_moment_body.z
	t.planing_cop_z_m = hull.cop_local.z
	# The hull's origin is the middle of the board and body z points aft, so the tail is at
	# z = +length / 2.
	t.push_centre_m = 0.5 * board_config.length_m - hull.cop_local.z
	t.bow_immersion_m = buoyancy.point_depths_m[buoyancy.bow_centre_index]
	t.felt_trim_deg = felt_trim_deg
	t.felt_bounce_dps = felt_bounce_dps
	t.is_planing = hull.planing_ratio > 0.5
	t.trim_deg = hull.trim_deg
	t.hull_friction_n = hull.friction_n
	t.hull_residuary_n = hull.residuary_n
	t.hull_lateral_n = hull.lateral_n
	t.hull_resistance_n = hull.resistance_n
	t.bow_drag_n = hull.bow_drag_n
	t.rail_grip_n = hull.rail_grip_n
	t.rail_yaw_nm = hull.rail_yaw_nm
	var origin: Vector3 = body.origin_world()
	t.water_height_m = water.height_at(origin.x, origin.z, time_s)

	t.sailor_state = sailor_state
	t.fall_kind = fall_kind
	t.waterstart_in_s = maxf(_waterstart_time_s - fallen_for_s, 0.0) if sailor_state == SailorState.FALLEN else 0.0
	t.stance = stance
	t.wanted_bank_deg = rad_to_deg(_wanted_bank_rad)
	t.felt_push_ms2 = _felt_push_ms2
	t.felt_heel_deg = rad_to_deg(_felt_heel_rad())
	t.lean = lean
	t.rail_press = rail_press
	t.pitch_rate_dps = rad_to_deg(body.angular_velocity_body().x)
	t.back_foot_push = _controls_back_foot_push
	t.back_foot_yaw_nm = back_foot_yaw_nm
	t.trim_aim_deg = _trim_aim_deg(-body.to_body(body.velocity).z)
	t.air_lift_n = air_lift_n
	t.air_pitch_nm = air_pitch_nm
	t.launch_coupling = launch_coupling
	t.pitch_inertia_kgm2 = body.inertia_body.x.x
	t.hang_back_m = hang_back_m
	t.knee_bend_m = knee_bend_m
	t.leg_sway_m = leg_sway_m
	t.sailor_position_body = body.to_body(sailor.position - origin)
	t.posture_target_body = posture_target_body
	t.feet_body = feet_body
	t.hand_grip_body = hand_grip_body
	t.com_offset_body = mass_model.com_offset_body
	t.total_mass_kg = mass_model.total_mass_kg
	t.hand_force_n = hand_force_world.length()
	t.hand_force_body = body.to_body(hand_force_world)
	t.hand_force_up_n = hand_force_world.y
	t.mast_foot_force_up_n = mast_foot_force_world.y
	var foot_arm: Vector3 = body.point_world(sail_config.mast_foot_local) - body.position
	var feet_arm: Vector3 = body.point_world(feet_body) - body.position
	t.pitch_from_mast_foot_nm = body.to_body(foot_arm.cross(mast_foot_force_world)).x
	var under_arm: Vector3 = feet_arm + SimMath.horizontal(sailor.position - body.point_world(feet_body))
	t.pitch_from_feet_force_nm = body.to_body(feet_arm.cross(-leg_force_world) + under_arm.cross(-_attachment_force_world)).x
	t.pitch_from_feet_moment_nm = body.to_body(feet_moment_world).x
	t.attachment_x_n = _attachment_force_world.x
	t.attachment_z_n = _attachment_force_world.z
	t.harness_tension_n = harness_tension_n
	t.foot_force_n = leg_force_world.length()
	t.mast_foot_force_n = mast_foot_force_world.length()
	t.feet_moment_roll_nm = body.to_body(feet_moment_world).z
	t.hand_moment_roll_nm = hand_moment_body.z
	t.feet_moment_excess_nm = feet_moment_excess_nm
	t.lee_fall_share = lee_fall_share
	t.windward_fall_share = windward_fall_share
	t.tipping_share = tipping_share
	t.pulled_in_m = pulled_in_m
	_fill_feet_telemetry(t)
	# What turns (yaw) and heels (roll) the hull, by source: the fin, the rig at the mast
	# foot, the sailor through the feet, and the water on the hull (everything else).
	var centre: Vector3 = body.position
	var fin_torque: Vector3 = (fin.cop_world - centre).cross(fin.force_world)
	var rig_torque: Vector3 = (body.point_world(sail_config.mast_foot_local) - centre).cross(mast_foot_force_world)
	var feet_world: Vector3 = body.point_world(feet_body)
	var under_body: Vector3 = feet_world + SimMath.horizontal(sailor.position - feet_world)
	var sailor_torque: Vector3 = (feet_world - centre).cross(-leg_force_world) + (under_body - centre).cross(-_attachment_force_world) + feet_moment_world
	var water_torque: Vector3 = _net_torque_world - fin_torque - rig_torque - sailor_torque
	var fin_body: Vector3 = body.to_body(fin_torque)
	var rig_body: Vector3 = body.to_body(rig_torque)
	var sailor_body_t: Vector3 = body.to_body(sailor_torque)
	var water_body: Vector3 = body.to_body(water_torque)
	var net_body: Vector3 = body.to_body(_net_torque_world)
	t.yaw_fin_nm = fin_body.y
	t.yaw_rig_nm = rig_body.y
	t.yaw_sailor_nm = sailor_body_t.y
	t.yaw_water_nm = water_body.y
	t.yaw_net_nm = net_body.y
	t.roll_fin_nm = fin_body.z
	t.roll_rig_nm = rig_body.z
	t.roll_sailor_nm = sailor_body_t.z
	t.roll_water_nm = water_body.z
	t.roll_net_nm = net_body.z
