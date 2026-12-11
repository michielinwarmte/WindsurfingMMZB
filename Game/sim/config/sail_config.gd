class_name SailConfig
extends Resource
## The sail and rig: geometry, mass, the sheeting range, and the aerodynamic coefficient
## curves (PHYSICS_SPEC.md sections 2, 3 and 14). Change values in the .tres file.

@export_group("Geometry")
## Sail area.
@export var area_m2: float = 6.5
## Luff length (the mast edge of the sail). The default sail is Max's real one, the Severne
## HGO 8.0 (PH28, 30 October 2026): a 5.22 m luff and a 2.20 m boom on an Apex 490 mast with a
## 36 cm extension (Severne's HGO page, severnesails.com/sails/hgo-hyper-glide-iqfoil/, and
## Starboard's iQFOiL equipment table, iqfoil.star-board.com/equipment/iqfoil-class/). The
## luff sets the aspect ratio (luff squared over the area: 3.41 for the 8.0, the paper's 3.36)
## and with it the lift slope, so it must be the sail's, not the mast's.
@export var luff_m: float = 4.60
## Boom length from the mast to the clew (the 8.0: 2.20 m, the sources above).
@export var boom_m: float = 1.95
## Height of the boom above the mast foot, along the mast. The default 8.0 has 1.50 m, the
## middle of Max's 1.40 to 1.60 m (PH16 step 17).
@export var boom_height_m: float = 1.40
## Where the mast foot sits on the board, in the body frame (x starboard, y up, z aft).
## Real mast tracks are centred about 1.30 to 1.35 m from the tail of a 2.40 m board,
## that is 0.10 to 0.15 m forward of the centre. Max's Patrik 115 has its track from 1.245 to
## 1.405 m from the tail, and he sets the foot near the back of it for slalom ("around 1.2"):
## the default 8.0 has its pin at 1.265 m (z -0.125 on the 2.28 m board; PH16 step 17).
@export var mast_foot_local: Vector3 = Vector3(0.0, 0.06, -0.10)
## Fraction of the luff above the mast foot at which the centre of effort sits (section 2.13).
@export var ce_height_fraction: float = 0.40
## Fraction of the boom behind the mast at which the centre of effort sits (section 2.13).
@export var ce_boom_fraction: float = 0.35
## The boom is fixed square to the mast (PH16 step 16; off = level in the board's frame
## whatever the rake, as before). A sail turns with its mast: raked back, the boom points aft
## and down, so the clew, the centre of effort and the harness line's point on the boom drop
## by their distance along the boom times sin(rake): 0.24 m for the centre of effort (0.70 m
## along the boom) at the 20 degrees of rake of a planing reach. Spec 3.2 left this out as
## second order for the yaw (and wrote that it lifts the clew); it is not second order for the
## pitch, where the centre of effort's height sets the drive's moment, nor for the hooked-in
## sailor, who hangs within the harness line's length of the boom. Only the positions change:
## the angle of attack and the force's direction still come from the level chord.
@export var boom_square_to_mast: bool = false
## Camber: depth of the sail's curve divided by its chord. The full-scale iQFOiL sail in the
## wind tunnel (Zhang et al. 2025, Documentation/Science/2501.13254v1.pdf, Fig. 5d) has 6.3 to 6.6 %
## at its third batten with the outhaul on and 7.1 to 7.6 % with it eased (PH28).
@export var camber: float = 0.07

@export_group("Rig mass")
## Mass of mast, boom, sail, extension and base together. The default 8.0 keeps 9.5 kg, an
## estimate, although the published weights add up to more (PH28, 30 October 2026): the HGO
## 8.0 sail 5.5 kg (Starboard's iQFOiL equipment table; windfoilen.nl's review weighed 5.89),
## the Enigma Race 210-250 boom 3.52 kg (Severne's boom table) and the Apex 490 mast about
## 2.07 kg (Severne's table lists the Apex Team 490 at 2.07; the iQFOiL Apex 490 itself has no
## published weight), 11.1 kg together, plus about 1.3 kg for the race extension, the base and
## the lines (an estimate): 12.4 kg. With 12.4 kg the beginner's board no longer gets out of
## irons after a tack in 18 kt (the sail backs and the sailor falls off; test_windsurfer_sim.gd,
## the tack test, and tools/matrix.sh --only=tack --winds=18): the rig's weight moment goes
## through the hands (WindsurferSim._apply_rig_forces), and how the rider handles it in irons
## is the rider's model, not the sail's. For Michiel: the real rig is 12.4 kg.
@export var rig_mass_kg: float = 8.0
## Height of the rig's centre of mass above the mast foot. For the 8.0 the parts above add up
## to about 1.84 m (the sail's area centre 2.05 m up, the mast's middle 2.8 m, the boom 1.5 m,
## the extension and base 0.3 m): 1.8 m is kept.
@export var rig_com_height_m: float = 1.7
## Height of the masthead above the mast foot, used for the rig's own inertia (a thin rod) and
## by the visuals for the mast's length. The 8.0 stands on an Apex 490 with its 36 cm race
## extension (Starboard's table): 5.26 m.
@export var mast_m: float = 4.60

@export_group("Controls")
## Boom angle from the centreline when the sheet is fully in.
@export var sheet_angle_in_deg: float = 12.0
## Boom angle from the centreline when the sheet is fully out.
@export var sheet_angle_out_deg: float = 85.0
## Mast rake at full input, positive = raked back. Sailors swing the rig through about
## 25 degrees each way from upright when steering hard.
@export var max_rake_deg: float = 25.0
## The sail keeps its side until the wind is this close to dead ahead or dead astern.
@export var side_hysteresis_deg: float = 15.0

@export_group("Lift coefficient curve")
## Share of the finite-wing lift slope 2 pi AR / (AR + 2) the sail keeps before it twists.
## The wind-tunnel sail at 4 m/s, where it barely twists, has the full slope (0.069 per
## degree against the formula's 0.068 for its aspect ratio of 3.36; PH28). 1.0 on every sail:
## Session 58's 1.03 on the 8.0 only made up for a luff of 4.9 m (the mast's length) where
## the real sail's is 5.22 m; with the real luff the formula gives the measured slope itself.
@export var lift_slope_factor: float = 1.0
## Zero-lift angle in degrees per unit of camber (a cambered sail lifts at zero angle). The
## wind-tunnel sail, flexible at full scale and rigid at a quarter scale alike, still lifts
## 0.12 to 0.18 at 1 degree: its lift starts at about -2 degrees at 6.4 % camber, so 28 here
## (the legacy 60 started it at -6 degrees and made twice the measured lift at small angles).
@export var zero_lift_deg_per_camber: float = 28.0
## End of the linear part of the curve.
@export var cl_linear_end_deg: float = 12.0
## Angle of maximum lift (the rigid quarter-scale model stalls at about 17 to 18 degrees).
@export var cl_peak_deg: float = 18.0
## Extra lift gained between the linear end and the peak: a peak of about 1.1 untwisted,
## between the rigid model's 1.21 and the full-scale sail's 0.98 to 1.08 in light wind.
@export var cl_transition_gain: float = 0.15
## End of the stall drop; lift there is stall_retention times the peak.
@export var cl_stall_end_deg: float = 25.0
@export var stall_retention: float = 0.85
## Angle from which the sail acts as a flat plate.
@export var cl_deep_stall_deg: float = 45.0
@export var deep_stall_cl: float = 0.5
## Below this angle of attack the sail is luffing and its lift fades to zero (section 2.9).
## The wind-tunnel sail still carries 0.15 to 0.18 at 1.3 degrees, so the fade is narrow.
@export var alpha_luff_deg: float = 2.0
## A backwinded sail (the wind on its leeward face) inverts its camber against the battens
## and still works, less well: its lift is this share of the normal sail's at the same angle.
@export var backwind_efficiency: float = 0.7
## How far the sailor can push the clew across the centreline toward the windward side
## beyond the fully sheeted position (backing the sail to get through a tack), degrees.
@export var boom_across_max_deg: float = 47.0

@export_group("Twist under load (PH28)")
## A real sail's top twists open as the wind pushes harder: the leech is loose on purpose and
## the mast bends, so the upper sections meet the wind at a smaller angle and the sail carries
## less than a rigid one at the same boom angle. In the wind tunnel (Zhang et al. 2025, Fig. 6
## and 8) the twist grows with the angle and the wind, and the lift at a fixed angle falls by
## about the same share at every angle below the stall between one wind and the next: the
## measured lift at 6 and 8 m/s is 0.85 and 0.75 of the model's untwisted line (nothing was
## measured without wind; the untwisted curve is the model's own). A one-parameter formula,
## 1 / (1 + q / q_twist) with q the apparent wind's dynamic pressure, was fitted through the
## three winds: 125 Pa for the 8.0 gives 0.93, 0.85 and 0.76 at 4, 6 and 8 m/s (the 4 m/s data
## sit at about 0.97). It is a fit, not a measurement. The 6.5 (sail_6_5.tres) keeps 140 Pa,
## an estimate: a smaller sail loads its mast less at the same pressure (about 154 Pa scaled by
## area) on a softer mast (back toward 125). The share is twist_factor() in the sail model.
## 0 switches the twist off: a rigid sail, as before PH28.
@export var twist_pressure_pa: float = 125.0
## A numerical guard only, not a physics floor: the share is never below this. The tunnel
## stopped at 39 Pa (15.5 kt of apparent wind) and the game's planing reaches meet 70 to
## 250 Pa (21 to 39 kt of apparent wind on the reach check, PH28 real-eight), where the formula
## gives 0.70 at 18 kt, 0.57 at 24 kt and 0.34 at 39 kt of apparent wind. Session
## 57 held the share at the tunnel's last measured 0.75 there instead, because at 0.5 a pushed
## sailor could not catapult at 24 kt; both are extrapolations, and Max chose the formula
## (30 October 2026). The formula only reaches 0.1 at about 83 kt of apparent wind (1120 Pa).
@export var twist_min_factor: float = 0.1
## Near the stall the twisted top carries the load the bottom has lost, so less of the lift is
## lost: this share (0.45) of the linear part's loss remains at the peak and beyond. Read off
## the eased sail's 20 degree points (its peak fell to 0.88 of the light-wind peak from 4 to
## 8 m/s where the linear part fell to 0.75); the rest of the fit is the outhaul-on sail,
## which has no points past 16.5 degrees. A mixed source.
@export var twist_peak_share: float = 0.45
## The pressure beyond which the peak's recovery is held at the size measured there (Pa; 0 = off: the share above
## applies at every pressure, as before). The share was read off the tunnel's 4 -> 8 m/s points (39 Pa at the top);
## applied as a share far beyond, the twist that takes the linear part to 0.41 at 180 Pa gives most of it back at
## the peak (0.73), and sheeting from the linear end to the peak multiplies the lift 1.8x, where nothing was measured.
## With this at 39 Pa the curve stands as measured up to the tunnel's top speed, and beyond it the twisted top gives
## back no more than it did there (the recovery's size held), while the twist keeps depowering the rest as the
## paper finds: "a higher wind speed leads to a higher twist of the sail, a smaller local AOA and thus a smaller CL"
## (Documentation/Science/2501.13254v1.pdf, section 4). Checked against Max's own chart of the sail he sails fully
## powered at each wind (Q56): the tail-lift research of 3 December 2026 (Documentation/reports/fin_tail/).
@export var twist_peak_hold_from_pa: float = 0.0
## The pressure by which the give-back near the peak has faded out entirely (Pa; 0 = off). With this above
## twist_peak_hold_from_pa, the give-back is used as measured up to twist_peak_hold_from_pa (the tunnel's top, 39 Pa: the
## eased sail's points, the trim a sailor uses in light wind) and fades linearly to none at this pressure (no give-back:
## the outhaul-on sail's own data, the flat trim of strong wind, whose lift "falls by about the same share at every angle
## below the stall"), instead of being held. FITTED, not measured: 100 Pa is about the apparent wind of the lightest row
## of Max's chart (18 kt on 125 l / 8.2), the sails he holds fully sheeted (Q56); below the tunnel's top nothing changes.
## The tail-lift research of 4 December 2026 (Documentation/reports/fin_tail/: candidate C).
@export var twist_peak_fade_to_pa: float = 0.0
## The twisted top meets the wind at a smaller angle than the boom, so the sail stalls later when
## it twists open under load: the lift curve's linear end, peak and stall end each move to higher
## angles of attack by this many degrees times (1 - twist_factor()). 0 = off (the stall stays at
## cl_peak_deg at every wind). 12 in the default sail (26 November 2026, the sheet-in: Max, "not
## sheeted in enough" at full push; his photo of a race sail fully in shows the boom close along the
## board). Measured 26 November 2026 (tools/video/sail_flex.py): video 07 from ahead, the sail opens
## from 15 degrees just above the boom to 25 at 57 % of the way up, a head twist of about 20 degrees
## (16 to 26), whose sail-wide mean (0.24 of the head's, the twist growing from the boom) is about
## 4.8 degrees at about 130 Pa. Beyond the tunnel (below): (4.8 - 1.9, the tunnel sail's assumed 8
## degrees at the head) / (0.762 - 0.490) = 11 (7 to 16). For Michiel to confirm.
@export var twist_stall_shift_deg: float = 0.0
## The pressure up to which the measured curve stands as measured (Pa): the wind tunnel's top speed,
## 8 m/s = 39 Pa. The stall's shift is twist_stall_shift_deg times (twist_factor(this) - twist_factor(q)),
## none at or below it, so the tunnel's lift points stay where they were measured. 0 = from zero
## pressure: twist_stall_shift_deg times (1 - twist_factor(q)).
@export var twist_stall_shift_from_pa: float = 0.0
## The twisted top carries less, so the centre of effort comes down. The height is
## ce_height_fraction times (1 - this times (1 - the twist's share)): about 6 % lower at 8 m/s
## than at 4 m/s. An average: in the tunnel (Fig. 8d) the drop from 4 to 8 m/s runs from 10 %
## at 5 degrees through 8 % at 9 and 6 % at 12 to 2 % at 16.5 degrees.
@export var twist_ce_drop: float = 0.32

@export_group("Centre of effort by angle of attack (PH28)")
## Eased, the sail's force sits low. In the wind tunnel (Zhang et al. 2025, Fig. 8d, the
## outhaul-on sail, read off the figure to about 0.02 m) the centre of effort climbed with the
## angle of attack at every wind speed, from 0.9 to 1.2 m above the board at 1.3 degrees
## through 1.6 to 1.8 m at 5.3 and 1.8 to 2.0 m at 8.7 to 1.9 to 2.1 m at 12.2 degrees, and
## stayed near 2.0 m beyond. The table holds each height over the same wind's height at 12.2
## degrees, averaged over the three winds: 0.60, 0.54 and 0.47 at 1.3 degrees (4, 6 and 8 m/s;
## mean 0.53), 0.88, 0.85 and 0.84 at 5.3 (0.855), 0.95, 0.94 and 0.93 at 8.7 (0.94). The
## wind's own lowering is twist_ce_drop's, so it is taken out here by dividing within one wind.
## ce_height_fraction is the powered height (12.2 degrees and more); at smaller angles it is
## multiplied by the share from this table, straight between the angles and held at both ends
## (ce_height_share()). So a sail that is eased, luffing or backed heels and pitches the board
## less, as the real one does. Left out: at 1.3 degrees the wind lowers the point more than
## twist_ce_drop's average (0.47 against 0.60 from 4 to 8 m/s), and from 12 to 16.5 degrees the
## point still rises 1 to 5 % (held at 1 here). Measured on the 8.0; the 6.5 takes the same
## table, an assumption. Empty: the height fixed, as before PH28.
@export var ce_height_table_deg: Array[float] = [1.3, 5.3, 8.7, 12.2]
@export var ce_height_table_share: Array[float] = [0.53, 0.855, 0.94, 1.0]

@export_group("Drag coefficient")
## Drag with no lift: cloth friction, mast, boom and battens. Rig coefficient sets in the
## yacht-design literature (Larsson and Eliasson, Marchaj) put this at about 0.04 for a
## complete rig; the legacy 0.015 was a bare clean sail.
@export var cd_parasitic: float = 0.04
## Span efficiency of the induced drag term.
@export var oswald_e: float = 0.75
## The deck and the water under the sail's foot act as a partial end plate: a wing with
## one end on a wall behaves like a wing of twice the aspect ratio, and a sail whose foot
## runs a few percent of its span above the deck keeps roughly half of that gain (Larsson
## and Eliasson, Principles of Yacht Design, ch. 7, the "gap" effect; Marchaj, Sail
## Performance: why racers pull the foot down to the deck). The fin has the same factor
## of 2 for the hull above it (FinConfig.end_plate_factor).
@export var end_plate_factor: float = 1.4
## Separation drag grows as ((alpha - start) / span)^2 times this gain.
@export var cd_separation_start_deg: float = 15.0
@export var cd_separation_span_deg: float = 30.0
@export var cd_separation_gain: float = 0.5
## Flat-plate drag above the deep-stall angle: cd_form_gain * sin(alpha).
@export var cd_form_gain: float = 1.2
## A sail square to the wind has a drag coefficient of about 1.2 to 1.5 (section 2.8).
@export var cd_max: float = 1.3

@export_group("Strip sail (E01.S24)")
## The sail as strips that share their downwash, with the twist coming from the wind's load
## (SailStrips; PHYSICS_SPEC.md 2.18; the plan, the fits and their checks are in
## Documentation/reports/sail_strips/). Off: the sail above, one force from the fitted curves,
## exactly as before. On: compute() takes its force from the strips, and the curves the
## autopilot asks for (lift_coefficient() and the others) come from the strips' steady answers.
## Everything in this group is used only with the switch on.
@export var strip_sail: bool = false
## How many strips, foot to head. The section numbers below were fitted with 12 strips (fewer
## strips read a little high: 8 strips lift some 3 % more than 12 with the same numbers); the
## cost of a call grows with its square.
@export_range(2, 48) var strip_count: int = 12
## The strips' length, the straight line from the tack to the head, as a share of the luff
## (the luff curves round the bent mast): 4.9593 m for the 8.0's 5.22 m.
@export var strip_axis_share: float = 0.95006
## The mast foot below the tack, along the mast, as a share of the luff (0.182 m on the 8.0:
## the extension between the mast foot and the sail's tack).
@export var strip_foot_to_tack_share: float = 0.03481
## The sea under the sail. Its surface is a wall to the air: no air goes through it, so the
## sail's flow behaves as if a second, mirrored sail stood upside down under the water (the same
## rule the tunnel's floor followed when the section numbers were fitted in it). That mirror
## gives the lower strips back part of the lift the open foot loses and lowers the drag that
## comes with the lift: on the 8.0 some 7 % more lift and 9 % more lift over drag at the same
## angle (the plan's log, 11 December 2026). strip_deck_above_water_m is how far the water lies
## under the board's top at the mast foot: measured on the game's own board, which rides on its
## tail when it planes (0.14 to 0.19 m in the reach check from 12 to 24 kt; 0.06 to 0.11 m off
## the plane). Not fitted. The last centimetres count most, which is the gap every slalom
## sailor closes: 0.10 m would give 6 % more lift over drag than 0.15, 0.25 m gives 5 % less,
## and at 0.45 m (the tunnel's floor) the sea gives nothing.
## The strips' table is made for one stance (SailStrips._make_downwash), so the mirror does not
## follow the board's own height, heel or rake from moment to moment (against the full model
## from rig-back 5 to 18 degrees and up to 21 degrees of angle: 2 to 4.5 % low in lift, within
## 3 % in lift over drag).
## strip_over_the_sea off: the sail in unbounded air (the strip sail until 11 December 2026).
@export var strip_over_the_sea: bool = true
@export var strip_deck_above_water_m: float = 0.15
## The outline: each height's chord over the mean chord (area / strip length), in even steps from
## the tack (first) to the head (last). Traced from the measured sail's drawing (Mok et al. 2023,
## Fig. 2, the iQFOiL 8.0 the tunnel curves come from) and scaled to the sail's own area and luff.
@export var strip_chord_shape: Array[float] = [0.00000, 0.24628, 0.49256, 0.73884, 0.98512, 1.20479, 1.22788, 1.24876, 1.26743, 1.28391, 1.29821, 1.31033, 1.32028, 1.32776, 1.33224, 1.33374, 1.32597, 1.31280, 1.29878, 1.28388, 1.26811, 1.25144, 1.23386, 1.21537, 1.19595, 1.17560, 1.15431, 1.13208, 1.10889, 1.08476, 1.05967, 1.03363, 1.00664, 0.97871, 0.94985, 0.92005, 0.88934, 0.85772, 0.82521, 0.79182, 0.75757, 0.72247, 0.68656, 0.64983, 0.61232, 0.57405, 0.53505, 0.45461, 0.00000]
## The luff's line: how far aft of the tack-to-head line the luff sits at each height, as a share
## of the strip length (negative = ahead of it: the mast bends forward of that line in the
## middle). The same tracing, the same steps.
@export var strip_luff_offset_shape: Array[float] = [-0.005881, -0.009225, -0.012568, -0.015912, -0.019256, -0.022599, -0.025943, -0.029286, -0.032630, -0.035974, -0.039317, -0.042661, -0.046004, -0.049242, -0.052207, -0.054897, -0.057314, -0.059460, -0.061337, -0.062946, -0.064289, -0.065368, -0.066184, -0.066739, -0.067034, -0.067070, -0.066850, -0.066375, -0.065647, -0.064666, -0.063434, -0.061954, -0.060225, -0.058250, -0.056031, -0.053567, -0.050862, -0.047916, -0.044730, -0.041307, -0.037647, -0.033751, -0.029621, -0.025259, -0.020665, -0.015841, -0.010788, -0.005507, -0.000000]
## The sections at six heights (the middles of six equal shares of the luff, foot first), fitted
## to the rigid sail's measured loads per part and angle (Hou et al. 2024, the CFD checked against
## Mok's tunnel; fit and checks B1 to B6 in the plan). Angle at which a section carries no lift
## (degrees): negative low down (the camber), positive at the top (the sail's built-in twist).
@export var strip_zero_lift_deg: Array[float] = [-4.5263, -11.0705, -4.9410, -0.4978, 1.3083, 5.9660]
## Angle at which half of a section's flow has let go (degrees).
@export var strip_stall_deg: Array[float] = [14.5146, 14.7647, 14.6424, 14.8193, 15.0544, 14.6523]
## How gradually it lets go: the width of the change from attached to stalled (degrees).
@export var strip_stall_width_deg: Array[float] = [2.8119, 4.6595, 4.5089, 3.1415, 2.6004, 1.7528]
## A section's own drag with attached flow (the foot's includes the boom and the mast foot).
@export var strip_cd0: Array[float] = [0.2590, 0.0000, 0.0000, 0.0005, 0.0000, 0.0118]
## How much of the foot section's own drag (the first number of strip_cd0) the sail keeps: 1 is
## all of it, as fitted. That number comes from a rigid model hanging in open air with its foot
## open, where the foot's wake is the largest loss (Mok et al. 2024, Fig. 14); it is about 0.03 of
## the whole sail's drag coefficient. A sail standing on its board has its foot at the deck. The
## only full-size sail measured on a board (Zhang et al. 2025, Fig. 8b: a drag its authors doubt
## as too low) has 0.04 to 0.05 less drag than the strips as fitted, and 0.005 to 0.02 less with
## this at 0. So the truth lies between 0 and 1 and no source says where: 1 until Max decides
## (the plan's log of the night of 11 to 12 December 2026 has 1, 0.5 and 0 measured in the game).
@export_range(0.0, 1.0) var strip_foot_drag_kept: float = 1.0
## Lift per radian of a section in attached flow: thin-aerofoil theory's 2 pi (not fitted: the
## data cannot tell it from the downwash, and a free fit ran to an impossible 1.6 x 2 pi).
@export var strip_slope_per_rad: float = TAU
## A stalled section is a flat plate in the wind it gets (the angle between the wind and its
## cloth, without the neighbours' downwash): its lift is this x plate(angle) x cos(angle) and its
## drag strip_plate_drag x plate(angle) x sin(angle), plate(a) = sin a / (0.56 + 0.44 sin a)
## (Hoerner's plate normal force). Both fitted to Hou's loads from 28 to 83 degrees.
@export var strip_plateau: float = 1.4655
@export var strip_plate_drag: float = 1.2905
## An attached section's drag grows with its lift squared times this (fitted).
@export var strip_drag_rise: float = 0.0485
## A section stalls with its neighbours: its stall follows the angle averaged over this many of
## its own chords up and down the luff (a bell curve's width). Chosen, not fitted: without it
## single strips flip on their own, which no sail does.
@export var strip_stall_reach_chords: float = 0.50
## Where along its chord the attached flow's force acts, from the luff, as a share of the chord.
## A bellied section's force grows with its angle at the quarter chord (thin-aerofoil theory:
## strip_load_centre_attached, not fitted), and on top of that the belly carries a moment of its
## own that is the same at every angle below the stall (strip_camber_moment, a coefficient over
## the strip's pressure x chord, at the six heights). Together: the force sits at
##   0.25 + camber moment / the section's force coefficient square to its chord,
## further aft the less the section carries, and never behind strip_load_centre_max (the
## middle of the cloth: a strip that carries next to nothing has no set belly to hold a moment
## with; a bound, not a fitted number: 0.38 instead, the furthest aft the source shows, gives
## the same fit).
## The camber moment's source: the pressure round the section a quarter of the way up the
## rigid sail (Hou et al. 2024, Fig. 12: the load at 0.38, 0.31 and 0.31 of the chord at 6, 12
## and 18 degrees, which is one moment, 0.054, within its scatter of 0.048 to 0.063; over the
## wind square to the mast 0.0585). The other five heights have no such curves: they take it in
## proportion to their camber (the paper's Table 1), as theory has it. An estimate.
## Three sources disagree about this place and the game follows two of them: these pressure
## curves and where Max's harness lines sit (0.6 to 0.8 m from the mast; check B7 of the plan).
## The third, the same rigid model's measured yawing moment (Mok et al. 2023, Fig. 10e and 10f;
## check B6), puts the pull further forward: with the quarter chord alone the strips sit 0.035
## of the mean chord aft of it, with the camber moment 0.089 (B6 allowed 0.05: it fails, and is
## kept in the plan as an open disagreement).
## The stalled part of a strip's force acts at a stalled plate's centre (0.31 to 0.5 of the
## chord by its angle, the free-streamline result; SailStrips.solve()). All of it is used for
## the twist's opening moment and for where the sail's force pulls on the rig.
@export var strip_load_centre_attached: float = 0.25
@export var strip_camber_moment: Array[float] = [0.045217, 0.058516, 0.053196, 0.034578, 0.025002, 0.025002]
@export var strip_load_centre_max: float = 0.5
## The rig-back angle of the measurement the section numbers were fitted to (degrees): at any
## other rake the built-in twist meets the wind differently (the rake-and-twist term).
@export var strip_fit_rig_back_deg: float = 16.5
## The twist: every strip above strip_twist_start (a share of the strip length) opens by
## top x ((height - start) / (strip_twist_top - start))^strip_twist_power, and `top` balances a
## spring that stiffens as it opens against the wind's opening moment on those strips:
##   stiffness x top x (top / 5 degrees)^(hardening - 1) = moment.
## The spring (stiffness, hardening) is fitted to the full-size tunnel's lift, force height and
## twist at 4 and 8 m/s, with 6 m/s held out as a check (Zhang et al. 2025, outhaul on; checks
## A1 to A4 in the plan, of which the twist itself is up to 2.2 degrees off). The stiffness (N m
## per radian at 5 degrees of twist) is the 8.0's; another size takes it in proportion to its
## area over strip_twist_stiffness_area_m2 (an estimate; a 7.4 in video 07's wind opens as the
## video shows with it).
## The shape is not fitted: a straight line (power 1) from the clew (start 0.31, where the
## traced outline's chord is longest and the boom holds the leech). Video 07 shows the opening
## at six heights between the boom and 57 % of the way to the head, on a straight line from the
## boom; the tunnel measured the top batten only (plan, section 11, 11 December 2026).
@export var strip_twist_stiffness_nm_per_rad: float = 111.1227
@export var strip_twist_stiffness_area_m2: float = 8.0
@export var strip_twist_hardening: float = 1.29375
@export var strip_twist_power: float = 1.0
@export var strip_twist_start: float = 0.31
## The top batten's height, where the twist is measured (share of the strip length).
@export var strip_twist_top: float = 0.97
## How fast the twist follows the load (s). An estimate (a loaded mast and leech swing at a few
## hertz); no measurement. It only matters in gusts.
@export var strip_twist_lag_s: float = 0.2
## How fast a section's flow lets go or re-attaches: the time the wind takes to travel this many
## chords. From dynamic-stall measurements on aerofoils (Leishman and Beddoes 1989, "A semi-
## empirical model for dynamic stall", J. American Helicopter Society 34(3): the separation
## point follows with a time constant of 3 half-chords of travel); no sail measurement.
@export var strip_stall_lag_chords: float = 1.5
## The most that lag can hold the flow on past the steady stall when the angle rises fast (a
## flip, a pump, a gust): further past the stall than this many degrees it lets go at once. An
## estimate: pitching aerofoils in wind tunnels stall some 5 to 12 degrees later than steady
## ones (the dynamic-stall literature, e.g. McCroskey 1981); no sail measurement. It never acts
## in a steady wind.
@export var strip_stall_delay_max_deg: float = 10.0
## A cost setting, not physics: the strips' equations use a copy of the stall states that is
## taken anew when any strip's state has moved by more than this (a share of 1) since the last
## copy. 0 takes it every call (the exact answer for the present states, at about twice the
## cost in steady sailing); at 0.001 the sail's force differs from that by less than 0.1 %.
@export var strip_stall_refresh: float = 0.001

@export_group("Limits")
## Below this apparent wind speed the sail produces no force (avoids dividing by zero).
@export var min_apparent_wind_ms: float = 0.5


## Geometric aspect ratio: luff squared over area (3.26 for the default sail).
func geometric_aspect_ratio() -> float:
	return luff_m * luff_m / area_m2


## The aspect ratio the induced drag sees: the geometric one times the end-plate factor
## of the deck under the foot. The lift slope keeps the geometric one (the measured curves
## of section 2 are of a sail in a tunnel, and the lift data stand as measured).
func aspect_ratio() -> float:
	return geometric_aspect_ratio() * end_plate_factor


func max_rake_rad() -> float:
	return deg_to_rad(max_rake_deg)


## The share of the powered centre-of-effort height at this angle of attack (degrees, either
## sign; see "Centre of effort by angle of attack"): straight between the table's angles, the
## first share below the first angle, the last share beyond the last. 1 with an empty table.
func ce_height_share(alpha_deg: float) -> float:
	var count: int = mini(ce_height_table_deg.size(), ce_height_table_share.size())
	if count == 0:
		return 1.0
	var a: float = absf(alpha_deg)
	if a <= ce_height_table_deg[0]:
		return ce_height_table_share[0]
	for i: int in range(1, count):
		if a <= ce_height_table_deg[i]:
			var t: float = (a - ce_height_table_deg[i - 1]) / (ce_height_table_deg[i] - ce_height_table_deg[i - 1])
			return lerpf(ce_height_table_share[i - 1], ce_height_table_share[i], t)
	return ce_height_table_share[count - 1]
