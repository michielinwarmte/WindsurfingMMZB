class_name Telemetry
extends RefCounted
## A snapshot of the simulation after a step, for the HUD, the tests and the scenario CSV.
## Everything a human reads is in display units here (degrees, km/h, knots); the physics
## inside the models stays in SI units.

var time_s: float = 0.0

# Motion
var position: Vector3 = Vector3.ZERO
var speed_ms: float = 0.0
var speed_kmh: float = 0.0
var speed_kt: float = 0.0
var vmg_ms: float = 0.0
var heading_deg: float = 0.0
var pitch_deg: float = 0.0
## The pitch rate, degrees a second, positive nose rising: what a rider feels as the bounce.
var pitch_rate_dps: float = 0.0
var heel_deg: float = 0.0
var yaw_rate_dps: float = 0.0
var leeway_deg: float = 0.0

# Wind
var tws_10m_kt: float = 0.0
var tws_at_sail_kt: float = 0.0
var twa_deg: float = 0.0
## The true wind angle of the wind at the sail itself (its centre of effort), degrees. On
## open water it is twa_deg. On a map twa_deg is measured from the lake's mean wind, which
## near a shore can come from 15 degrees elsewhere than the wind the sail meets; this one is
## the wind the sailor feels, for the decisions about the sail in a tack.
var twa_at_sail_deg: float = 0.0
var aws_kt: float = 0.0
var awa_deg: float = 0.0
var wind_from_bearing_deg: float = 0.0

# Sail
var sail_side: int = -1
var sheet: float = 0.0
var rake: float = 0.0
var rig_tilt: float = 0.0
var boom_across: float = 0.0
var is_backwinded: bool = false
var rig_lean_deg: float = 0.0
var sail_angle_deg: float = 0.0
var alpha_deg: float = 0.0
var sail_lift_n: float = 0.0
var sail_drag_n: float = 0.0
var drive_n: float = 0.0
var side_force_n: float = 0.0
## The roll torque of the sail and of the fin together about the centre of mass (N m,
## body axes): what the sailor's weight has to balance. The fin's side force under the
## board heels it the same way as the sail's above it.
var heeling_torque_nm: float = 0.0
var is_luffing: bool = false
var ce_local: Vector3 = Vector3.ZERO

# Fin
var fin_slip_deg: float = 0.0
var fin_lift_n: float = 0.0
var fin_drag_n: float = 0.0
var fin_stalled: bool = false
var fin_immersed: float = 1.0
## How much of the fin the air has reached (FinModel.ventilated_share: 0 wetted, 1 fully ventilated;
## always 0 with FinConfig.ventilates off).
var fin_ventilated_share: float = 0.0
## The world-upward part of the fin's force (N): how much the fin lifts the kit. A stiff
## fin's force lies in the board's plane, so it points up only as far as the board heels
## (the leeward rail down); a bent fin's force also tilts toward the deck with the bend (U2).
var fin_up_n: float = 0.0
## The fin's lift coefficient as a share of its peak, where it stalls (spins out): 1 = at
## the stall. Past the stall the coefficient falls again; fin_stalled says which side it is.
var fin_load_share: float = 0.0
## How far the fin's lift is tilted out of the board's plane toward the deck by the fin's
## bend (degrees). Zero for a stiff fin.
var fin_tilt_deg: float = 0.0
## The angle the fin's tip has turned through under the bend (degrees). Zero for a stiff fin.
var fin_bend_tip_deg: float = 0.0

# Hull and water
var buoyancy_n: float = 0.0
var submersion_ratio: float = 0.0
var wetted_area_m2: float = 0.0
var planing_lift_n: float = 0.0
var planing_ratio: float = 0.0
## Where the planing force acts, in body axes (z aft), for debugging the balance of a turn.
var planing_cop_z_m: float = 0.0
## Depth of the bottom at the nose below the surface (negative = the nose is clear).
var bow_immersion_m: float = 0.0
var wetted_length_m: float = 0.0
var wetted_aft_m: float = 0.0
## The area the hull's skin friction acts on (m2): the planing wet span times its mean width,
## or the buoyancy grid's wetted_area_m2 when that is larger. This is the area that costs speed.
var friction_area_m2: float = 0.0
## The front of the wet part of the bottom, measured forward from the tail (m).
var wet_front_m: float = 0.0
## The centre of the water's planing push, measured forward from the tail (m).
var push_centre_m: float = 0.0
var spray_root_factor: float = 1.0
var heave_added_mass_kg: float = 0.0
var is_planing: bool = false
var trim_deg: float = 0.0
var hull_friction_n: float = 0.0
var hull_residuary_n: float = 0.0
var hull_lateral_n: float = 0.0
var bow_drag_n: float = 0.0
## Sideways force of the rails' edges in a skid, and its yaw moment (HullModel).
var rail_grip_n: float = 0.0
var rail_yaw_nm: float = 0.0
## Height of the water surface under the hull's origin (the still level on flat water).
var water_height_m: float = 0.0
## What the rider feels of the board (WindsurferSim.felt_trim_deg and felt_bounce_dps): the pitch
## averaged (degrees, bow up) and the bounce (the pitch rate's RMS, deg/s).
var felt_trim_deg: float = 0.0
var felt_bounce_dps: float = 0.0
var hull_resistance_n: float = 0.0

# Sailor and mass
## 0 = sailing, 1 = in the water after a fall; what kind of fall, and the time to the waterstart.
var sailor_state: int = 0
var fall_kind: String = ""
var waterstart_in_s: float = 0.0
var stance: float = 0.0
var lean: float = 0.0
## The bank the sailor is deliberately holding (degrees, positive = starboard rail down).
var wanted_bank_deg: float = 0.0
## The sideways push the sailor feels (m/s2, toward starboard), see WindsurferSim.
var felt_push_ms2: float = 0.0
## The heel the sailor feels: the board's heel less the bank a coordinated turn would need
## for the push they feel (degrees, positive = tipped toward starboard).
var felt_heel_deg: float = 0.0
var hang_back_m: float = 0.0
var knee_bend_m: float = 0.0
## Where the sailor's centre of mass actually is, and where the posture wants it (body axes).
var sailor_position_body: Vector3 = Vector3.ZERO
var posture_target_body: Vector3 = Vector3.ZERO
var feet_body: Vector3 = Vector3.ZERO
var hand_grip_body: Vector3 = Vector3.ZERO
var com_offset_body: Vector3 = Vector3.ZERO
var total_mass_kg: float = 0.0
## The sailor body (section 7.5): the pull of the rig on the hands (N, and its body-axis
## components), the force the legs carry into the feet, the force at the mast foot, the
## roll moment the body passes to the deck at the feet (all of it, and the hands' share),
## and how far the body has swayed from its posture across the legs.
var hand_force_n: float = 0.0
var hand_force_body: Vector3 = Vector3.ZERO
## World-vertical parts of the hand force on the sailor and the mast-foot force on the hull.
var hand_force_up_n: float = 0.0
var mast_foot_force_up_n: float = 0.0
## Pitch moments on the hull about its centre of mass (body x axis, positive = bow up),
## from the mast foot force, the feet's force and the moment the body passes down.
var pitch_from_mast_foot_nm: float = 0.0
var pitch_from_feet_force_nm: float = 0.0
var pitch_from_feet_moment_nm: float = 0.0
## The force that carries the body with the deck (world x and z).
var attachment_x_n: float = 0.0
var attachment_z_n: float = 0.0
## The harness line's tension.
var harness_tension_n: float = 0.0
## The yaw and roll moments on the hull by source (body axes, N m): the fin, the rig at
## the mast foot, the sailor through the feet, the water on the hull, and the net.
var yaw_fin_nm: float = 0.0
var yaw_rig_nm: float = 0.0
var yaw_sailor_nm: float = 0.0
var yaw_water_nm: float = 0.0
var yaw_net_nm: float = 0.0
var roll_fin_nm: float = 0.0
var roll_rig_nm: float = 0.0
var roll_sailor_nm: float = 0.0
var roll_water_nm: float = 0.0
var roll_net_nm: float = 0.0
var foot_force_n: float = 0.0
var mast_foot_force_n: float = 0.0
var feet_moment_roll_nm: float = 0.0
var hand_moment_roll_nm: float = 0.0
var feet_moment_excess_nm: float = 0.0
## How near the sailor is to falling (WindsurferSim.lee_fall_share, windward_fall_share,
## tipping_share): 0 in balance, 1 at the fall check's limit.
var lee_fall_share: float = 0.0
var windward_fall_share: float = 0.0
var tipping_share: float = 0.0
## How far the sail's pull has taken the body off its hike, toward the sail (metres along the hike's path;
## WindsurferSim.pulled_in_m): 0 in balance, the whole hike when the sailor goes over.
var pulled_in_m: float = 0.0
## Weight on a rail (-1 port, +1 starboard): where the feet press.
var rail_press: float = 0.0
var leg_sway_m: float = 0.0
## The back foot against the fin (PH35): the control (-1 the front foot to +1 the back foot) and
## the yaw moment it put on the hull (N m, positive turns the bow to port); the trim the feet
## press for (degrees, the technique's by speed plus the rider's extra).
var back_foot_push: float = 0.0
var back_foot_yaw_nm: float = 0.0
var trim_aim_deg: float = 0.0
## A launch (PH43): the air's push on the dry bottom, its upward part (N) and its pitch moment
## (N m, positive nose-up); how far the rider has joined the hull in pitch (0 on the water, 1
## in the air in the straps); the hull's pitch inertia with the water and the rider (kg m2).
var air_lift_n: float = 0.0
var air_pitch_nm: float = 0.0
var launch_coupling: float = 0.0
var pitch_inertia_kgm2: float = 0.0
## The feet (GP2, the feet's press): the rider's own press where it has got to (-1 to +1 each:
## the toes against the heels, + the leeward rail down; the back foot against the front foot, + the
## weight back), how the feet press now, whoever asks (the technique's reflex and balance, or the
## rider): the roll moment they pass as a share of the most they can (+1 all of it on the toes, the
## leeward rail down; -1 all on the heels), and where their pressure is between the straps (0 all
## the weight on the front strap, 1 all on the back strap; 0.5 without straps).
var feet_roll_press: float = 0.0
var feet_pitch_press: float = 0.0
var toes_share: float = 0.0
var back_foot_share: float = 0.5
## How far the rider's press reaches the board now: 1 planing in the straps, 0 out of them or below
## planing (WindsurferSim._planing_share); the body gauge says "works" from a half.
var feet_press_reach: float = 0.0


## The column names of to_csv_row(), in the same order.
static func csv_header() -> String:
	return "time_s,x,y,z,speed_ms,speed_kmh,vmg_ms,heading_deg,pitch_deg,heel_deg,yaw_rate_dps,leeway_deg," \
		+ "tws_at_sail_kt,twa_deg,aws_kt,awa_deg,sail_side,sheet,rake,sail_angle_deg,alpha_deg," \
		+ "sail_lift_n,sail_drag_n,drive_n,side_force_n,fin_slip_deg,fin_lift_n,fin_drag_n," \
		+ "buoyancy_n,submersion_ratio,wetted_area_m2,planing_lift_n,planing_ratio,trim_deg," \
		+ "hull_friction_n,hull_residuary_n,hull_lateral_n,stance,lean,hang_back_m,knee_bend_m," \
		+ "wetted_length_m,wetted_aft_m,spray_root_factor,heave_added_mass_kg,rig_tilt,rig_lean_deg,sailor_state,boom_across,fin_immersed," \
		+ "bow_immersion_m,planing_cop_z_m,fall_kind,wanted_bank_deg,felt_push_ms2,felt_heel_deg,bow_drag_n,water_height_m," \
		+ "hand_force_n,foot_force_n,mast_foot_force_n,feet_moment_roll_nm,hand_moment_roll_nm,leg_sway_m,feet_moment_excess_nm,rail_press,sailor_x_m,sailor_y_m,target_x_m,target_y_m,feet_x_m,feet_z_m,hull_resistance_n,hand_force_up_n,mast_foot_force_up_n,pitch_from_mast_foot_nm,pitch_from_feet_force_nm,pitch_from_feet_moment_nm,attachment_x_n,attachment_z_n,harness_tension_n,yaw_fin_nm,yaw_rig_nm,yaw_sailor_nm,yaw_water_nm,yaw_net_nm,roll_fin_nm,roll_rig_nm,roll_sailor_nm,roll_water_nm,roll_net_nm,rail_grip_n,rail_yaw_nm,twa_at_sail_deg," 		+ "friction_area_m2,wet_front_m,push_centre_m,fin_up_n,fin_load_share,fin_tilt_deg,fin_bend_tip_deg," \
		+ "back_foot_push,back_foot_yaw_nm,trim_aim_deg,air_lift_n,air_pitch_nm,launch_coupling,pitch_inertia_kgm2," 		+ "feet_roll_press,feet_pitch_press,toes_share,back_foot_share,feet_press_reach,lee_fall_share,windward_fall_share,tipping_share,felt_trim_deg,felt_bounce_dps,fin_ventilated_share,pulled_in_m"


func to_csv_row() -> String:
	var values: Array = [time_s, position.x, position.y, position.z, speed_ms, speed_kmh, vmg_ms,
		heading_deg, pitch_deg, heel_deg, yaw_rate_dps, leeway_deg,
		tws_at_sail_kt, twa_deg, aws_kt, awa_deg, sail_side, sheet, rake, sail_angle_deg, alpha_deg,
		sail_lift_n, sail_drag_n, drive_n, side_force_n, fin_slip_deg, fin_lift_n, fin_drag_n,
		buoyancy_n, submersion_ratio, wetted_area_m2, planing_lift_n, planing_ratio, trim_deg,
		hull_friction_n, hull_residuary_n, hull_lateral_n, stance, lean, hang_back_m, knee_bend_m,
		wetted_length_m, wetted_aft_m, spray_root_factor, heave_added_mass_kg, rig_tilt, rig_lean_deg, sailor_state, boom_across, fin_immersed,
		bow_immersion_m, planing_cop_z_m, fall_kind, wanted_bank_deg, felt_push_ms2, felt_heel_deg, bow_drag_n, water_height_m,
		hand_force_n, foot_force_n, mast_foot_force_n, feet_moment_roll_nm, hand_moment_roll_nm, leg_sway_m, feet_moment_excess_nm, rail_press,
		sailor_position_body.x, sailor_position_body.y, posture_target_body.x, posture_target_body.y, feet_body.x, feet_body.z, hull_resistance_n, hand_force_up_n, mast_foot_force_up_n, pitch_from_mast_foot_nm, pitch_from_feet_force_nm, pitch_from_feet_moment_nm, attachment_x_n, attachment_z_n, harness_tension_n, yaw_fin_nm, yaw_rig_nm, yaw_sailor_nm, yaw_water_nm, yaw_net_nm, roll_fin_nm, roll_rig_nm, roll_sailor_nm, roll_water_nm, roll_net_nm, rail_grip_n, rail_yaw_nm, twa_at_sail_deg,
		friction_area_m2, wet_front_m, push_centre_m, fin_up_n, fin_load_share, fin_tilt_deg, fin_bend_tip_deg,
		back_foot_push, back_foot_yaw_nm, trim_aim_deg, air_lift_n, air_pitch_nm, launch_coupling, pitch_inertia_kgm2,
		feet_roll_press, feet_pitch_press, toes_share, back_foot_share, feet_press_reach, lee_fall_share, windward_fall_share, tipping_share,
		felt_trim_deg, felt_bounce_dps, fin_ventilated_share, pulled_in_m]
	var parts: PackedStringArray = PackedStringArray()
	for value: Variant in values:
		if value is float:
			parts.append("%.4f" % value)
		else:
			parts.append(str(value))
	return ",".join(parts)
