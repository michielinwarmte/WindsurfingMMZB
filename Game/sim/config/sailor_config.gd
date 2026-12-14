class_name SailorConfig
extends Resource
## The sailor: mass, where they stand, how far they lean, and how the automatic balance
## of beginner mode behaves (PHYSICS_SPEC.md sections 7 and 15). Change values in the .tres.

@export_group("Body")
## Mass of the sailor with wetsuit and harness. The default (sailor_default.tres) is Max's
## own: 85 kg "with all" (Max, 30 October 2026; 80 kg in PH16 step 17), the rider whose
## on-water feedback checks the physics.
@export var mass_kg: float = 75.0
## Height of the sailor's centre of mass above the board origin when standing upright
## (about 0.55 times body height above the feet, plus the deck height).
@export var com_height_m: float = 1.0
## Radius and height of the cylinder that stands in for the sailor's own inertia.
@export var torso_radius_m: float = 0.2
@export var height_m: float = 1.75
## How far the centre of mass is from the feet along the body, as a share of the height: 0.57
## (Gourlay & Martellotta 2011: 1.03 m on a 1.80 m sailor; Winter 2009: 0.55 to 0.57 of the
## height). One body is as far as the hike and the hang-back together can put the centre of
## mass from the feet (WindsurferSim._keep_within_one_body, PH28).
@export var body_reach_share: float = 0.57

@export_group("Stance (fore and aft)")
## Where the sailor's weight is at rest and at low speed, in the body frame (z aft): the
## front foot by the mast foot, the back foot half a metre behind it. The default
## (sailor_default.tres) is 0.05, 1.09 m from the tail (Session 61, 31 October 2026): 4 cm
## ahead of the 1.05 m it had, the smallest move at which the beginner's 18 kt tack gets going
## again on the merged PH28 physics (85 kg, the front foot's couple, the sail's formula): at
## 1.05 m the stopped board after the flip pitched its nose up 25 to 70 degrees, pivoted into
## irons faster than the sail could fill, and the sailor fell off. Game/dev/rest_pitch.gd: the
## board floats level with the sailor at about 1.03 m (z 0.11), -1.4 degrees at 1.05 and -2.1
## at 1.09, so this is a stand-in for the technique of keeping the weight forward until the
## board has way on, which the autopilot's tack exit does not have yet (the autopilot plan).
@export var stance_rest_z_m: float = 0.15
## Where the weight is when planing: in the back footstraps, about 0.6 m from the tail.
@export var stance_planing_z_m: float = 0.60
## Where the weight is in a tack, the front foot just ahead of the mast: the nose dips, the
## tail and the fin lift a little, and the board pivots more easily. Further forward than
## this a 120 L board buries its nose.
@export var stance_tack_z_m: float = -0.20
## How fast the sailor steps in a tack (fraction of the full stance per second).
@export var step_rate_per_s: float = 2.5
## The sailor stops stepping forward as the bottom at the nose sinks to within this
## distance of deck depth (the nose about to go under), and is back at the rest stance
## when it reaches it: a board that still carries speed buries its nose under a sailor
## who steps forward too soon.
@export var nose_dive_ramp_m: float = 0.06
## The sailor starts stepping back at this forward speed and is in the straps at the second.
@export var stance_speed_start_ms: float = 3.5
@export var stance_speed_full_ms: float = 7.0
## Getting through the hump: once the board makes its hump speed (the Froude number of
## the hull's wave-making peak, BoardConfig.residuary_peak_froude, 2.7 m/s for the
## default board) the sailor moves the weight aft as long as the bow is below
## hump_trim_deg of bow-up pitch, all the way to the back straps at hump_trim_deg below
## it. The sail's drive, high up, pushes the nose down; the tail has to be pressed for the
## bottom to meet the water at the angle that lifts it onto the plane. Every sailor learns
## this as "step back to get planing".
@export var hump_trim_deg: float = 3.0
## Balancing the rig's pull (the realism audit, 7 November 2026): the sail's pull on the hands,
## a boom's height above the deck, tips the board's nose down (from rest in 22 kt about 500 N m,
## which the floating board's pitch stiffness turns into a 10 to 14 degree nose dive). A sailor
## steps back as far as cancels it, whatever the speed: in a strong wind at once, in a light one
## hardly at all, so the board stays level. The stance aimed for is at least this share of the
## stance whose weight shift (mass x g x the travel from the rest stance to the straps) equals
## the pull's moment (the forward pull times the boom's height). 0: off, the stance by speed only.
@export var stance_balance_share: float = 0.0
## Off by default (0): over 12 runs a case on the lake (Documentation/reports/physics/realism_audit_7nov2026.md,
## B) 0.5 halved the strong-wind starts' dive but cost the strong beam reach 8 % in the gusts and made two AI
## boards late at the T1 start; the felt part below gives most of the gain at no cost.
## The balance is felt: a sailor feels the nose go down and steps back, at any speed
## (above the hump speed hump_trim_deg does it already). From stance_dive_from_deg of nose-down pitch
## the stance aimed for rises to the straps at stance_dive_full_deg. The anticipation above is half of
## the pull's moment, not all of it: the sailor's lean (the hang-back) takes the rest, and at 1.0 the
## 12 kt broad reach, not planing, put the weight in the straps, sank the tail and fell (the reach check).
@export var stance_dive_from_deg: float = 1.0
## Off by default (0) for every board: in the lake suite the felt step gave the starts a third less nose
## dive and planing a second or two sooner, but one turn in 22 or one strong start in 12 fell where the
## old stance never did. The player can switch it on (Settings > Sailing > Balance stance, test) at
## BALANCE_STANCE_FULL_DEG. Documentation/reports/physics/realism_audit_7nov2026.md, finding B.
@export var stance_dive_full_deg: float = 0.0
const BALANCE_STANCE_FULL_DEG: float = 6.0
## Through the hump the weight goes back while the bow is below hump_trim_deg and is held there; with
## the bow more than this above hump_trim_deg (the board on its tail, the tail dragging) the sailor
## lets it forward again to what the speed and the pull ask for. 0: held as before (the default: in the
## lake suite's turns it let the weight forward in the gybes' exits and three sailors fell).
@export var stance_bow_high_deg: float = 0.0
## The step back through the hump, with a margin (NEXT_PLAN.md step 3d, 13 December 2026; 0: off, as before). The
## rule above (hump_trim_deg) holds the weight back only while the board is faster than its hump speed, and a
## board that sits at that speed (the broad reach in 11.5 to 12 kt with the hull's pull aft, BoardConfig.
## dry_transom_drag; hull.md section 15) had the weight go back and forward every few seconds, the nose between -3
## and 9 degrees every 6 s. With this band the weight, once back, stays back until the board is this much slower
## than its hump speed (m/s): a sailor who has stepped back to get planing does not walk forward for a moment's
## slowing. Measured worse (reports/science/data/realism_on/hump_step_band.txt): the pitch's SD at 11.5 and 12 kt 2.2
## and 4.1 degrees at 0, 5.5 and 6.1 at 0.5, 7.3 at 11.5 kt at 1.0; the weight held back rocks the nose more. Kept
## off; not proposed.
@export var hump_step_band_ms: float = 0.0
## The two felt rules (the nose dive and the bow high) read the pitch averaged over this time: a dive
## of a second or two is felt, the waves' bobbing at 1 to 2 Hz hardly moves the weight (at 0.5 s a 1 Hz
## swing comes through at a third). 0: the pitch as it is.
@export var stance_feel_time_s: float = 0.5
## The felt step is for getting going on a course, not for a manoeuvre: it waits while the sailor steps
## round the mast and for this long after the sail goes across (s).
@export var stance_felt_after_flip_s: float = 5.0
## How fast the sailor can move fore and aft (fraction of the full stance per second).
@export var stance_rate_per_s: float = 1.0
## How fast the sailor moves aft, toward the straps, when that is slower than stance_rate_per_s (fraction of
## the full stance per second; 0: the same rate both ways, as before), from the rest stance aft. Not the step round
## the mast in a tack (step_rate_per_s) nor the way back from it. NEXT_PLAN.md step 3b (13 December 2026): with the hull's dry-transom drag on, a board at
## its hump speed in marginal wind (12 kt) cycled every 2.5 s: the weight went all the way back in 1 s, the
## bow rose to 9 to 14 degrees, the board slowed under the hump speed and the weight came forward again. At
## half the rate the bow comes up while the weight is still on its way and the hump rule holds it there.
## An estimate (a sailor puts the back foot in its strap, then the front foot, over a second or two), not
## measured. Off; a candidate for Max.
@export var stance_aft_rate_per_s: float = 0.0
## Trimming with the feet once over the hump: the sailor presses the back foot to free the
## nose when the bow is below running_trim_deg and the front foot when it rises above it,
## moving the feet's pressure this far aft or forward of the stance (the two feet are
## half a metre apart), and the body's weight with it (U1.3: pressing the back foot is
## the weight going over the back foot). The weight that goes into the board at the feet
## is what sets a planing board's trim; without this the board ran nose-down at a degree
## of trim and, with next to no induced drag, far too fast off the wind. The reach is scaled
## by the planing ratio, and on a board with footstraps (BoardConfig.back_strap_from_tail_m)
## the straps stop it: the default 1.0 (PH16 step 17; 0.6 before) leaves the back strap as
## the limit once the board planes (the ratio is 0.55 to 0.75 there).
@export var trim_press_max_m: float = 0.3
## The running trim the feet hold while planing, degrees of pitch bow up, up to
## running_trim_fast_speed_ms. A planing bottom porpoises above a critical trim that falls
## as the load coefficient falls with speed (Savitsky 1964). Gourlay and Martellotta (2011)
## give 3 degrees at 12 kn, 2 at 14 kn and less toward 24 kn. Savitsky's chart does not
## cover this hull's loading (PHYSICS_SPEC.md section 5 F22), so the value is this hull's
## own: the 18 kt beam reach bounces from a 2.2 degree target (U2, Session 49), and 2.0
## keeps 0.2 degrees below that. (U1 held 1.5: at 2, once the weight went aft with the
## feet, the 18 kt broad reach bounced; the heeled hull's lift and the smaller bank since
## then made 2.0 steady.)
## Kept at 2.0 on 4 December 2026 (the tail fix, phase 3) as the trim of the slow planing speeds: upwind and in
## light wind (under 12.3 m/s) an aim of 3 with the stronger front foot made the board bounce more (pitch SD at
## 18 kt 60 degrees 0.79 -> 1.01, at 12 kt 135 degrees 0.30 -> 0.74: test_planing_wet_area). The fast reaches aim
## higher now: running_trim_fast_deg.
@export var running_trim_deg: float = 2.0
## The trim by speed (U2): a sailor rides the board with the weight back while it is
## steady and moves the weight forward as the speed rises, because a planing board at
## speed tail-walks (bounces) with too much trim. The wanted trim is running_trim_deg up
## to running_trim_fast_speed_ms (24 kn) and falls linearly to running_trim_fast_deg at
## running_trim_fastest_speed_ms (26 kn), held beyond: the speeds of the 18 kt reaches
## and of the 24 kt broad reach in the reach check. The fast trim is U1's 1.5 degrees: on
## the 24 kt broad reach (31 to 33 kn) the bounce grows steadily with the target (pitch
## SD 0.24 degrees at 1.5, 0.28 at 1.75, 0.30 at 2.0), so 2.0 is the limit there and 1.8
## would leave next to no margin. Measured on this hull in Session 49 (PHYSICS_SPEC.md
## section 14 "U2: the sailor's technique"); Savitsky's chart does not cover this loading.
## The fastest speed came out of the steady-wind map as 16.0 m/s (31 kn). In the game's own
## gusty wind the 24 kt beam reach (28 kn) then pitched 0.39 degrees where U1's flat 1.5
## degrees gave 0.01, because the bending fin's upward push pulses with the gusts at the
## tail; with the fast trim reached by 13.5 m/s (26 kn) it pitches 0.02 degrees in gusts
## (the lead, Session 49). The sailor rides in gusts, not in a steady wind.
## 9.0 and 10.5 m/s since 4 December 2026 (12.3 and 13.5 before, the band where the old calculation's tail-walk
## began): the low aim is for the slow planing speeds (upwind, light wind), the fast reaches from 10.5 m/s (20 kn)
## get running_trim_fast_deg. With this band test_planing_wet_area's three targets pass.
@export var running_trim_fast_speed_ms: float = 9.0
@export var running_trim_fastest_speed_ms: float = 10.5
## 3.0 since 4 December 2026 (the tail fix, phase 3; 1.5 before): above running_trim_fastest_speed_ms the rider
## lets the nose come up instead of pressing it down. The 1.5 dodged a tail-walk at speed that was the
## calculation's own (the feet's roll reflex overshooting at 3 substeps on a short wet length:
## SimConfig.implicit_damping, PHYSICS_SPEC.md 17.15), not the hull's. A fast board that flies on its tail is what
## Max describes ("nose flies up if you don't control it") and what the videos show (the deck about 3 degrees
## nose-up, video 04). Measured on Max's chart with his 250 N front foot (the game's wind profile, 90 kg, flat):
## an aim of 2 at every speed rides on 1.11 m, 3 on 0.95 m, 4 on 0.84 m with more falls in waves.
@export var running_trim_fast_deg: float = 3.0
## In rough water the rider trims the fast board down for control instead: this aim, as far as the board's own
## pitching is felt (felt_bounce_dps, the pitch rate the rider feels over trim_feel_time_s): running_trim_fast_deg up
## to rough_bounce_from_dps, this from rough_bounce_full_dps, linear between. 1.5 is the fast trim of before
## 4 December 2026. Why: with 3 degrees at speed in the open sea's waves and gusts the gamepad's rider at 24 kt on
## the 8.0 fell 36 times in 72 runs (16 on 3 December); with 1.5 there, 17 (tools/pad_check.sh, the trim job, three
## starts). On flat water the felt pitching is under 1 deg/s, in the lake's chop 8 to 11, in the open sea more. A
## rider's habit, not physics, and a stand-in: real riders hold the short trim in chop too, with their legs and their
## timing (Documentation/reports/tail_fix/FIX_PLAN.md, phase 3: waves). rough_bounce_full_dps 0 = off.
@export var running_trim_rough_fast_deg: float = 1.5
@export var rough_bounce_from_dps: float = 2.0
@export var rough_bounce_full_dps: float = 5.0
## The trim aimed for kept under the hull's own bounce limit (NEXT_PLAN.md step 4, 13 December 2026; false: off, as
## before). Max (Q72): a real board does not rock by itself on flat water; the game's does on the 18 kt close reach
## (0.8 degrees each way at 1.2 Hz) and while it gets onto the plane, where the aim (running_trim_deg and the fast
## trims) is above the limit the game's hull shows towed with a rigid weight (HullModel.bounce_limit_deg_for, hull.md
## section 12). On, the aim is the lower of today's and that limit less bounce_limit_margin_deg, for the hull's load,
## speed and wet width of the moment. The rider's own ask on top (SimControls.trim_aim_extra_deg) is not capped.
## Measured worse (reports/science/data/realism_on/reach120_trim_under_bounce_limit.txt): with margin 0 the trims fall
## (18 kt beam reach 2.11 to 1.23 degrees) and the board pitches more and is slower on every planing reach (18 kt close
## reach pitch SD 0.34 to 1.39; 18 kt broad reach 16.5 to 10.7 m/s): the sailed board runs steady well above the
## towed plate's limit at speed. Kept off; not proposed.
@export var trim_under_bounce_limit: bool = false
## How far under the limit the aim stays, degrees.
@export var bounce_limit_margin_deg: float = 0.0
## The press is full this many degrees of pitch away from hump_trim_deg, and it moves at
## trim_press_rate_ms: slowly, for the running trim, never chasing a bounce (a quick press
## lags a 1 Hz bounce by a quarter of a cycle and pumps it; the pitch reflex of the
## hang-back is what damps a bounce).
@export var trim_press_band_deg: float = 1.0
@export var trim_press_rate_ms: float = 0.1
## Trimming by feel (PH16; 0 = off, the press above as it was). A rider sets the board's
## attitude by what they feel over a second or two, not by each bounce: the press follows the
## pitch averaged over trim_feel_time_s, and keeps moving (slowly, at trim_press_rate_ms)
## while the board rides below the trim aimed for, so it gets there instead of stopping short
## (the press above holds where its pull balances the error: 0.13 m and 0.9 deg on the 18 kt
## beam reach against an aim of 1.65 deg). And the rider eases off as soon as the board starts
## to chatter: the bounce felt (the pitch rate's RMS over the same time) above
## bounce_tolerance_dps moves the weight forward again. Riding at the edge of the bounce is
## what a rider does with a planing board, and where it sits is the board's own, not a number
## per speed.
@export var trim_feel_time_s: float = 0.0
## The bounce a rider lets the board have before easing off: the pitch rate's RMS, degrees
## a second. 1.7 deg/s is a bounce of 0.15 deg SD at 1.8 Hz, half the steadiness the team set
## for a planing board (pitch SD 0.3 deg, U1 Stop 1).
@export var bounce_tolerance_dps: float = 1.7
## A board bouncing with its nose low gets the weight moved aft (E01.S08 T10, 27 November 2026).
## The bounce eases the rider forward only where forward helps: a board porpoising at or above
## the trim aimed for. Riding below it, the further below, the less the bounce holds the rider
## back, and a band (trim_press_band_deg) or more below it the weight keeps going aft at the
## trimming rate: the nose is low, and a low nose is lifted with the weight back and the front
## foot's pull (Max, Q54), bumps or not. Only at the slow speeds' trim: the rule fades out with
## the trim aim, from running_trim_fast_speed_ms to running_trim_fastest_speed_ms, and from there
## the bounce holds the rider as before. Why: in chop the waves alone pitch the board 1.3 to 2 deg
## SD, far over bounce_tolerance_dps, so a rider who froze at every bounce never moved back on the
## lake's chop, and the bent fin's push at the tail (100 to 135 N) left the tail up and the nose in
## the water (Max's play-test, 26 November 2026: "it is lifted at the fin and nose is in the
## water"). Measured on the lake's chop (12:00, 14:30, 17:00): the pitch 0.17/0.70/0.18 ->
## 1.58/1.57/0.84 deg, the wet front 1.50/1.52/1.53 -> 1.18/1.31/1.35 m from the tail, 3 to 6 %
## faster, no falls, the bounce no larger; the bent fin then costs the trim 0.09/0.20/0.49 deg
## against a stiff fin instead of 0.81/0.80/0.40. Without the speed fade, the open sea's broad
## reaches at 24 and 30 kt fell up to 8 times in 300 s (none before): the nose lifted at 16 to 17
## m/s launched the board off the waves. Documentation/reports/reality_fixes/PROGRESS.md, "The fin
## lifting the tail". For Michiel to confirm. false: PH16 step 17's rule exactly (a band or more
## below the aim the bounce stops the creep aft and the press holds).
## (It fades out over the trim aim's band, running_trim_fast_speed_ms to running_trim_fastest_speed_ms: 9.0 to
## 10.5 m/s since 4 December 2026, 12.3 to 13.5 before. Kept on the aim's band: with the fade left at the old
## speeds and the aim rising from 9 m/s, the close reaches bounced more: test_planing_wet_area, 18 kt at 60 degrees
## pitch SD 1.00 against 0.79.)
@export var trim_aft_when_spearing: bool = true
## A switch, off (0 and 0): in rough water (the pitching felt, rough_bounce_from_dps to rough_bounce_full_dps) the
## low nose is lifted up to a higher speed than on smooth water: trim_aft_when_spearing's fade then runs from
## rough_lift_fade_from_ms to rough_lift_fade_to_ms there, instead of over the trim aim's band. The candidate that
## was measured is 15 and 17 m/s (4 December 2026, the tail fix: waves; tools/play_tail_preview.sh --waves=1).
## What it is for: in chop the rider is frozen where the start left them. On the hump the nose rides high and the
## rider steps forward; once planing the nose drops below the aim, and on smooth water the rider creeps back onto
## the tail. In chop the waves alone shake the board past bounce_tolerance_dps (a healthy board on Max's 20 kt gear
## feels 3 deg/s, a nose-down one 6 to 18; the limit is 1.7), the bounce "holds" the rider, and above the trim aim's
## band nothing lifts the low nose: the board sails the open sea at -0.3 to -1.1 degrees on 1.3 to 1.4 m of wet
## length with the weight 0.2 m forward (Max's chart, 110 degrees). A real rider rides through about 16 deg/s of
## pitching on the tail (video 04: 1.7 degrees of swing at about 1.5 Hz).
## What was measured with 15 to 17 m/s (Max's chart in the open sea, the autopilot on the sheet, 150 s a run): no
## fall in 45 runs; the 18 and 20 kt gear at +1.5 degrees (+0.5 without), the 23 kt gear +0.9 (-0.1); the manoeuvre
## matrices and all tests as without it. Lifted at every speed, the 25 and 28 kt gear (17 to 18.5 m/s) was in the
## air 12 to 27 % of the time and fell 7 times in 18 runs: in the air the fin rolls the hull and the feet's hold is
## all there is.
## Why it is off: the gamepad's rider at 24 kt on the 8.0 (too big for that wind, the triggers held, waves and
## gusts) fell 27 times in 72 runs with it, 17 without (tools/pad_check.sh, three starts): an overpowered board in
## waves is safer with its nose down, in the game as on the water. For Max to feel and Michiel to decide; the real
## cure is the board's roll in the air (Documentation/reports/tail_fix/PROGRESS.md, "Waves").
@export var rough_lift_fade_from_ms: float = 0.0
@export var rough_lift_fade_to_ms: float = 0.0
## Off the plane (or stepping round the mast), or with the nose riding above the trim aimed for,
## the rider steps off the tail at once, not at the slow trimming rate: metres a second (0.3:
## the weight comes off the tail in about a second).
## Standing on the tail of a board that has slowed sinks the stern and rears the nose; at the
## trimming rate of 0.03 m/s the press took 12 s to go, and a beginner's board reared up to
## 70 degrees after a tack and turned over.
@export var trim_press_release_ms: float = 0.3
## Hanging back against the sail's pull: the boom pulls the sailor forward, and the sailor
## leans back until their weight's moment about the feet balances the pull's (the same
## balance as the sideways lean, fore and aft). The furthest the weight can hang back
## behind the feet: a sailor hanging back hard against a strong pull is nearly horizontal
## (at 0.5 m the drive of a powered sail at the hump could not be balanced, and the rest
## went bow-down into the deck: the board planed late). Since PH28 one body binds first
## (body_reach_share): the hike and the hang-back share one body's reach, so at a full hike
## with 0.4 m of hang-back asked the body gives a tenth of each, and the 0.5 to 0.56 m an 8.0
## needs at the 18 kt start, the feet still by the mast and the body hiked little, still fits.
## (The PH28 rider build first set this to 0.4 m from the photos, the hips 0.2 to 0.4 m behind
## the back foot at full power: Documentation/reports/ph28/sailor_controls_plan.md section 2.
## The model measures the hang-back from the feet's pressure point, not the back foot, and at
## 0.4 m the 18 kt start nose-dived and the sailor fell off: rider_feet_body.md, step B.)
@export var hang_back_max_m: float = 0.8

@export_group("Legs")
## The legs are the sailor's suspension. A person standing still on a moving floor behaves
## like a mass on a damped spring at about 2 Hz with a damping ratio of about 0.4
## (Matsumoto and Griffin 1998, standing posture); a sailor planing with bent knees
## absorbs actively, softer and far more damped. With 2 Hz legs the body bounced against a
## porpoising hull at 1 Hz (near resonance, the body moved more than the stern) and the
## foot force pumped the board right out of the water in the gybes; at 1.2 Hz and 0.9 the
## body rode over it (Session 37's matrix: no falls in the beam gybes at 12 to 24 kt).
## The reality check (25 November 2026, Documentation/reports/reality_fixes/PROGRESS.md)
## found 1.2 Hz still too close: the lake's chop comes at 0.8 to 1.25 Hz, the body moved
## 1.1 to 1.3 times the board and the board pitched 1.2 to 3.2 degrees. 0.4 Hz with 0.4
## (26 November) was tuned to a 5 cm of knee work that turned out to be the board's
## pitching nose; the body tracker (tools/video/pose_track.py, every frame of video 07)
## measured the real legs: they work 1.6 to 3.0 cm, and the body moves 0.71 of the board at
## the feet, in step with it (correlation 0.58). At 0.4 Hz and 0.4 the knees worked 4.5 to
## 5.6 cm and the body bobbed against the board (correlation -0.3 to -0.6); of the ten
## settings swept, 0.8 Hz at full damping fits best: knees 2.3 to 3.3 cm, the body 0.90 to
## 1.13 of the board, correlation 0.58 to 0.81, the lake pitch 1.1 to 2.7 degrees, all 54
## manoeuvres at 12, 18 and 24 kt (flat and waves) without a fall on the default gear, and
## on race gear at 24 and 30 kt 2 gybes of 6 fall (1 at 1.2 Hz, 4 at 0.4 Hz): the spring
## carries the posture's own height step at the gybe's entry. Left for the gybe's work
## (PHYSICS_SPEC.md 7.5, backlog E01.S09 T5; Documentation/reports/reality_fixes/PROGRESS.md,
## "The body tracker").
@export var leg_natural_frequency_hz: float = 0.8
@export var leg_damping_ratio: float = 1.0
## How far the knees can flex either way from the normal stance before the legs reach a stop.
@export var leg_travel_m: float = 0.25
## Across the deck the body goes where the posture puts it and rides the hull: loaded legs
## are struts, and the knees, the ankles and the hips give little sideways (a sideways
## spring in the legs, at 1 to 4 Hz, let the body swing, and with the feet aft of the
## board's centre that steered the board: the course hunted at every wind). The sailor's
## mass counts in the hull's sideways, fore-and-aft and yaw inertia.

@export_group("Hands and feet")
## Where the hands hold the boom: this far along the boom from the mast, at boom height
## (the harness lines sit about here, between the two hands). The pull of the sail reaches
## the sailor through this point; the rest of the sail force goes into the mast foot.
## Max (29 October 2026, PH16 step 16): most riders set the lines a little behind the centre
## of effort and the front arm carries more (55/45 to 60/40), so the boom's force, line and
## hands together, acts about at the centre of effort's place on the boom: ce_boom_fraction
## times boom_m, 0.70 m on the 8.0. Measured with the boom square to the mast in step 16 and
## not made the default then: in 24 kt gusts and waves the autopilot held the 8.0 so close to
## the edge that the beam reach catapulted 8 times in 400 s against 2 at 0.6 (75 kg). Made the
## default in step 17 with Max's own setup (his weight 80 kg, his boom height, his fin box and
## mast foot; Max again: "a bit back of the centre of pressure", the two ends close together),
## and the trim by feel no longer walking forward on a nose-low chatter
## (Documentation/reports/ph28/hull_balance.md, sections 12 and 14).
@export var hand_grip_m: float = 0.6
## How far outboard the feet stand at full lean (the rail of a 60 cm wide board is 0.3 m
## out; the straps are a little inside it). The feet stay on the centreline while the
## sailor leans against a light pull (up to feet_out_from_lean of full lean) and move
## out to the rail as the sailor hooks in and hikes (at feet_out_full_lean): a hiked
## sailor stands on the windward rail, and that is what holds the board flat against
## the sail.
@export var feet_rail_m: float = 0.22
@export var feet_out_from_lean: float = 0.3
@export var feet_out_full_lean: float = 0.7
## Weight on a rail (the lean the controls ask for) moves the feet's pressure toward the
## pressed rail, all the way onto it at a full press (the back foot steps onto the rail:
## a carving gybe is entered that way): the pressure goes from where the feet stand to
## this far out on the pressed side. It banks the board without moving the body. A planing
## hull resists heel with its lift only as far as the lift can move across the wet bottom,
## about 270 Nm on the tail; the whole weight on a rail (220 Nm) with the feet's moment
## (120 Nm) is what gets past that and carves.
@export var rail_step_m: float = 0.3
## How fast the feet's pressure moves to a rail (fraction of the full press per second):
## a foot presses in a third of a second, where the hips take a second.
@export var rail_press_rate_per_s: float = 3.0
## A change in the pull of the sail is taken up by the body over this time (a reflex): a
## gust yanks the sailor toward the sail before the legs and the hips have set themselves
## against it.
@export var hold_feel_time_s: float = 0.1
## The harness line as a rope (off at zero): it would pull when the boom moves away from
## the hips (the board rising under a hooked-in sailor) and go slack when the boom comes
## closer. Tried in Session 37 against the launching of the hull on chop: its pull lands
## on the mast foot, a metre forward, and slammed the bow into the next wave (the pitch
## swing on 6 cm chop doubled), and the rig flip in a tack made the line length jump.
## The steady hanging in the line is in the rig balance already. Kept for a later look
## with a rig that has mass of its own.
@export var harness_line_stiffness_n_m: float = 0.0
@export var harness_line_damping_ns_m: float = 800.0
## Hooked in with a short line (PH16 step 16; 0 = off, the rig leans with the hike by
## max_rig_lean_deg alone, as before): the sailor hangs from the boom by the hips, so the boom
## stays within this distance of the body's centre of mass, and a body that hikes further out
## pulls the rig over with it. The rig then leans as far to windward as it takes for the line's
## point on the boom (hand_grip_m along it) to come within this of the centre of mass, never
## beyond max_total_rig_lean_deg; while the sailor hooks in (the lean from feet_out_from_lean to
## feet_out_full_lean) it blends in from the old lean. Max (29 October 2026): 30 inch lines, the
## hook at the hips (a hybrid harness), so the hook hangs 0.30 to 0.35 m from the boom (spec
## section 14, "U1: the harness": 0.30 to 0.40 m), and the centre of mass sits a few
## centimetres above the hook (0.06 m in figure_skeleton.gd): about 0.40 m.
@export var harness_line_m: float = 0.0
## The lean follows the pull averaged over this longer time: the hike answers the mean
## pull, the brace and the hips take the ripple of every wave and wobble (a hike that
## chased the ripple swung the body at 1 Hz and yawed the board with it).
@export var lean_feel_time_s: float = 0.4
## The largest roll moment the feet can pass to the deck: pressing the toes or the heels
## moves the foot's pressure about 0.1 m either way from the ankle (a foot is 0.25 m long
## and stands across the board), 75 Nm at the body's weight; the straps and the second
## foot add some. It is shared between holding the board's heel and holding the body's
## balance. What the feet cannot pass tips the body (section 7.5).
@export var feet_moment_max_nm: float = 120.0
## The feet hold the board at the bank the sailor wants (flat, or the bank of the turn
## asked for): this many newton metres per radian of heel away from it and per radian per
## second of heel rate, within feet_moment_max_nm. A standing person's ankles stiffen
## against a tilting floor within a tenth of a second, and answer the rate of the tilt
## first of all: the rate term gives the whole feet_moment_max_nm at 0.2 rad/s (11 degrees
## a second). With less (150) the board rolled, lost its planing lift on the heel, carved,
## and the helm chased it: a 1 Hz wobble of 2 degrees of heel at 18 kt on flat water.
@export var feet_roll_stiffness_nm_per_rad: float = 1500.0
@export var feet_roll_damping_nms_per_rad: float = 600.0
## Balance from the hips: bending at the hips and swinging the arms moves the body's centre
## back over the feet without pressing the deck any harder on one side (the hip strategy
## of standing balance, Horak and Nashner 1986), and so do bending the knees and pulling
## on the boom (a handrail anchored to the board at the mast foot: yanking the rig over
## pulls the body in by the rig's inertia). Together they can hold the body against at
## most this force across the legs; a body tipped harder than that, for longer than
## tip_time_s, goes.
@export var hip_force_max_n: float = 400.0
## Hooked in, the harness line and the arms hold the hips to the boom as well: this much
## more, at full lean.
@export var harness_hold_max_n: float = 400.0
## How long the body can be tipped harder than the hips can hold before it is gone (a
## jolt shorter than this is ridden out).
@export var tip_time_s: float = 0.3
## The pull the body cannot balance pulls the body up toward the sail (5 December 2026, the tail fix).
## A sailor hiked out holds the sail with the weight: the sail's pull on the hands and the harness, as a
## moment about the feet, against the weight at its lever from the feet, plus what the feet themselves pass
## to the deck (feet_moment_max_nm). The hips, the knees and the arms are inside the body: they cannot
## balance a pull that lasts. Until now a pull of up to hip_force_max_n + harness_hold_max_n across the legs
## (some 700 N m at full lean, as much again as the weight holds) was held for nothing and for ever, so a
## sail sheeted full in pulled up to twice what a sailor's weight balances: the fin carried it, bent, and
## lifted the tail (on a 129 l board with a 9.0 m2 sail at 18 kt: 860 N on the fin, 236 N of it upward).
## With this on, the part of the pull the weight and the feet do not balance speeds the body up toward the
## sail, as its own mass on its legs allows (the moment over the mass times the distance from the feet):
## the hike is lost, the weight's lever with it, and a body pulled upright goes over the sail ("tipped
## over"). A sail eased in time lets the body back out at its own pace (lean_rate_per_s) with what the
## feet have to spare. Measured: harness line force 4.9 N/kg, half the body's weight, over 12 to 30 kn
## (Walls & Gale 2001); "the max sailforce is about 35-40% of the weight of the sailor ... Otherwise the
## sailor would catapult" (Hanke, Boards 2015); the hiked sailor's righting moment is the limit when
## planing (Gourlay & Martellotta 2011, section 6.5). false: as before (the pull held for nothing).
@export var pull_tips_the_body: bool = true

@export_group("The front foot (PH28)")
## The front foot pulling up in its strap, against the back foot pressing: the most it pulls
## held, 150 to 250 N (the U1 sources' estimate from hip-flexor and dinghy hiking-strap
## forces, Documentation/reports/ph28/flying_the_board.md section 2; Max, 30 October 2026,
## answer 1: "correct"). The default (sailor_default.tres) is 150 N, the low end of that
## range: the PH28 rider build took the middle, 200, and the autopilot suite (Documentation/
## reports/autopilot/PROGRESS.md, rounds 4 and 5) found that with 200 the 24 kt broad reach in
## gusts and waves fell once at the neutral dial and once pushed, with 150 not at all, while
## the flat-water beam reaches keep their 0.95 m at 1.3 to 1.4 degrees and are steadier (pitch
## SD 0.10 and 0.06 against 0.24 and 0.25); the push's centre sits 5 to 8 cm further forward
## (0.82 m). Times the straps' spread
## (BoardConfig: the front strap less the back strap from the tail, 0.59 m on Max's board)
## it is the nose-up moment the feet can pass beyond all the weight on the back foot:
## 118 N m held. Two uses (WindsurferSim): the rider hangs the body behind the back foot
## further than the pull in the hands alone holds it and lets the front foot hold it there
## (_front_foot_couple_nm: a couple between the feet is internal to the windsurfer, so with
## the weight standing still it cannot change the board's trim), and the pitch part of the
## feet's moment is capped by it (_feet_pitch_within_straps). The back foot's pull in its
## strap, for a nose-down moment, is taken as the same (an estimate). 0 = no pull.
## 250 since 4 December 2026 (the tail fix, phase 3): the top of what Max holds ("150 to 250 N held, about 400 N
## briefly": "correct.", 30 October). The 150 was chosen on 31 October for a fall in waves that belonged to the
## calculation's bounce. With the calculation fixed the pull sets the wet length: on Max's chart gear (the game's
## wind profile, 90 kg, flat water) 150 N rides on 1.25 m, 250 N on 0.95 m and 350 N on 0.83 m, each a little faster.
@export var front_foot_pull_held_n: float = 250.0
## The most the front foot pulls briefly: about 400 N (the same sources; Max: "correct"), for
## at most front_foot_pull_brief_s at a time, as the hips hold a body tipped harder than
## hip_force_max_n only that long.
@export var front_foot_pull_brief_n: float = 400.0
## How long the front foot keeps up that brief pull, seconds: tip_time_s's 0.3 until the falls
## got their own time (6 November 2026), kept here so the pitch is unchanged when tip_time_s moves.
@export var front_foot_pull_brief_s: float = 0.3
## The front foot pulls up at once when the nose starts dropping fast (a launch off a crest,
## PH43): the pull grows with the nose-down pitch rate and is the whole held pull from this
## rate on (degrees a second), on top of the pull for a board riding below its aim. 20 is an
## estimate: the game's board bounces at 2 to 5 degrees a second on the default sea and dived
## at 27 off the biggest swell's crests (Documentation/reports/playtest/feedback_5_november_2026.md,
## section 6). 0 = no reaction to the rate, as before PH43.
@export var front_foot_react_dps: float = 20.0
## The back foot against the fin (PH35, the push slider; SimControls.back_foot_push): the two
## feet pushing against each other sideways in their straps, the back foot to leeward and the
## front foot to windward, a yaw couple of this force times the straps' spread (88.5 N m on
## Max's board) at a full push. The bound is what a strap holds a foot pulling sideways: taken as
## the same as the front foot's upward pull, 150 N held (an estimate; Max: "faster than 35 to
## 40 km/h, all the strength I have"). 0 = no push. Measured in the slider rounds
## (Documentation/reports/push_slider/push_slider.md).
@export var back_foot_push_n: float = 150.0

@export_group("The feet's press (GP2)")
## The rider's own press with the feet in the straps (SimControls.feet_roll_press and
## feet_pitch_press; the body on the mouse, package B): the toes against the heels, which uses
## the feet's whole roll moment (feet_moment_max_nm) to put the leeward rail down or the windward
## one, and the back foot against the front foot, which moves the weight between the straps (all
## of it on the back strap, or all on the front strap). This is how long the feet take to go from
## the middle to an end: a deliberate shift of the weight from one foot to the other. 0.4 s is an
## estimate: a person shifting the weight onto one foot before a step does it in 0.3 to 0.6 s
## (the anticipatory postural adjustment of gait initiation), and a rider in the straps moves less
## than a walker. Documentation/reports/gameplay/gp2_feet_pressure.md, section 3.
@export var feet_press_time_s: float = 0.4
## The toes against the heels: how far a full press turns the board's bank past the technique's own,
## degrees (the toes the leeward rail down; the heels the same the other way, which the body on the
## mouse stops at a flat board unless its windward rail is on). The feet's reflex holds it with all
## the roll moment the feet have (feet_moment_max_nm). 10 degrees is Max's own rail toward the wind
## ("upwind up to 10, I think", 30 October 2026, the most rail the technique ever asks); GP0 measured
## more than 8 degrees of rail only slower (Documentation/reports/gameplay/gp0_measure.md). On a
## broad reach the feet's moment holds a fifth to a third of it (gp2_feet_pressure.md, section 5).
@export var feet_press_rail_deg: float = 10.0
## The press works only while the board planes: fully from this share of the weight carried by the
## planing lift (Telemetry.planing_ratio: 0.55 to 0.75 planing on a reach, the game calls a board
## planing above 0.5; a board railed 10 degrees dips to 0.46), fading to nothing at
## feet_press_planing_from. Pressing the tail of a board still in the hump sinks it and rears the
## nose: a first build that pressed from the hump's speed on (with the stance) held a 24 kt board at
## 3 m/s, nose up 12 degrees, for 80 s.
@export var feet_press_planing_full: float = 0.4
@export var feet_press_planing_from: float = 0.2

@export_group("A launch (PH43)")
## Board and rider leave a crest as one. The simulation's rigid body is the hull alone (7.8 kg,
## 3.4 kg m2 in pitch); the rider is a body of their own on the legs. On the water the water's
## added inertia and the planing strips hold the hull's pitch; in the air nothing does, and the
## bare hull pitched to wherever the mast foot and the light legs pushed it within a tenth of a
## second (the dive after a crest, Documentation/reports/playtest/feedback_5_november_2026.md,
## section 6). With the feet in the straps the rider's and the rig's pitch inertia join the
## hull's (the whole kit's, about 74 kg m2) as the water lets go: in full when the hull carries
## nothing, fading in from where it carries this share of what it was carrying a moment ago
## (0.5: half; the hull's load remembered over launch_load_memory_s, because in steady planing
## the rig and the fin carry up to two thirds of the weight and the hull's own load is the only
## yardstick that is 1 on the water and 0 in the air). The rider joins with the pitch rate the
## hull has (the body was already turning with the board), and the trim press holds where it is
## while the kit is in the air. 0 = off, as before PH43: the hull alone, bit for bit.
@export var launch_carry_share: float = 0.5
## How long the rider remembers what the hull was carrying (s): the yardstick for "the water
## has let go". Longer than a bounce (0.5 s), shorter than a change of course.
@export var launch_load_memory_s: float = 2.0
## The rider joins with their own turning, not the hull's (5 December 2026, PHYSICS_SPEC.md
## 17.19). Two bodies that lock together share their angular momentum: a 3.4 kg m2 hull that a
## crest flicked nose-down at 45 degrees a second, joined by 70 kg m2 of rider and rig that were
## turning slowly, turns on at a few degrees a second. Before, the joined kit kept the hull's
## rate (the line above: "joins with the pitch rate the hull has"), which gave the whole kit a
## turn nobody had put into it: it flew nose-down for the whole flight and landed on its nose.
## The rider's own pitch rate is the hull's as the legs pass it on (a first-order lag at the
## legs' own frequency, leg_natural_frequency_hz: about 0.2 s). false = the rule of PH43, bit
## for bit. Off until Michiel's OK: on the realism suite's sea rides it calms the pitching (3.1
## -> 2.5 degrees, the videos 1.7) and keeps the nose out of the water more (6.5 -> 4.0 % of the
## time at Sotavento), but on flat water at 30 kt the race gear fell in 4 of 9 starts where it
## fell in 1 without.
@export var launch_shares_momentum: bool = false
## In the air the board cannot roll under the rider either (5 December 2026, PHYSICS_SPEC.md
## 17.19): with both feet in the straps the kit rolls as one. The rule above covered pitch only,
## so a hull on its last decimetres of water was a 7.8 kg body of 0.35 kg m2 in roll, and what
## the fin's push left over beyond the feet's 120 N m rolled it at hundreds of degrees a second:
## most of the 23 "fell off" falls of 28 in the realism suite's sea rides. With this on, the
## rider's and the rig's roll inertia (the whole kit about 60 kg m2) join the hull's as the water
## lets go, by the same share as in pitch (launch_carry_share) and with the same sharing of
## momentum. false = as before. Off until Michiel's OK: the open sea's falls 4 -> 0 and
## Sotavento's 18 -> 9, but flat water at 30 kt falls in 5 of 9 starts against 1.
@export var launch_holds_roll: bool = false

@export_group("Falling and getting back up")
## The board heels toward the sail only when the sailor can no longer balance the sail's
## pull. Past this leeward heel a standing person is pulled over the sail: a catapult.
## The fall's bar (Max, 6 November 2026: "the detection of what a crash would be is too strict";
## Documentation/reports/autopilot/stay_on_the_board.md, PHYSICS_SPEC.md 7.7): the game's sailor
## (sailor_default.tres) has catapult_heel_deg 30, fall_back_heel_deg 32, standing_fall_heel_deg
## 50, catapult_pull_share 0.2, catapult_time_s 0.2, fall_back_time_s 0.3 and tip_time_s 0.5;
## the defaults here are the rule before it (20, 25, 40, 0, 0, 0, 0.3), so a fresh SailorConfig
## falls as the game did until then.
@export var catapult_heel_deg: float = 20.0
## Past this windward heel the sailor falls in backwards (the pull vanished while hiked out).
@export var fall_back_heel_deg: float = 25.0
## A catapult needs a sail that pulls: below this side force the sailor is standing, not
## hanging, and only falls off a board heeled past standing_fall_heel_deg either way.
@export var catapult_min_sail_force_n: float = 120.0
@export var standing_fall_heel_deg: float = 40.0
## A catapult also needs the sail's pull on the hands (across the water) to be at least this share
## of the sailor's weight: a sailor hooked in with bent knees rides out a heel that a wave, a slam
## or a landing gave the board while the sail pulls little, and is pulled over the boom only when
## the pull is more than the body can lean against. Below it only standing_fall_heel_deg throws
## them. 0 = any pull above catapult_min_sail_force_n (the rule until 6 November 2026).
@export var catapult_pull_share: float = 0.0
## The heel past catapult_heel_deg, and the windward tip past fall_back_heel_deg, have to last this
## long before the sailor goes: a jolt (a wave's roll, the pull gone for a moment over a crest) is
## taken by the knees and the arms. 0 = at once (the rule until 6 November 2026).
@export var catapult_time_s: float = 0.0
@export var fall_back_time_s: float = 0.0
## Seconds in the water before the sailor is back on the board (a waterstart).
@export var waterstart_time_s: float = 4.0
## Drag area (cd times area) of the rig in the water, pulling on the mast foot. A sail that
## hits the water at speed is a sea anchor: it stops the board within a fraction of a second
## (and often flips it), which is what a catapult looks like.
@export var rig_in_water_drag_m2: float = 0.3

@export_group("Lean (sideways)")
## Sideways distance of the sailor's centre of mass from the centreline at full lean:
## hooked in with the feet on the windward rail (feet_rail_m) and the body in a full hike,
## one body's reach from the feet (body_reach_share of the height: 0.9975 m on this 1.75 m
## sailor) with the hips about 0.5 m above the deck, as the photos of Max and of slalom
## riders at full power read (Documentation/reports/ph28/sailor_controls_plan.md section 2,
## estimates: 0.45 to 0.6 m; Max, 30 October 2026, answer 4: "estimate in photos"). That is
## the body 30 degrees above the water, Gourlay & Martellotta's full hike (2011, RS:X, section
## 6.1: "at least 20 to 30 degrees above horizontal"; the photos: 30 to 45, 35 typical), and
## the centre of mass 0.863 m outboard of the feet: 1.08 m from the centreline. (PH28; until
## then 1.11 m, their 1.80 m body's 1.03 m on this 1.75 m sailor. PH16, Max: "the sailor is
## too weak". U1.2 had set a 45 degree stance, 0.88 m, to keep a short harness line under the
## boom; with it the sailor could not hold an 8.0 m2 sheeted in at 15 kt and eased it off in
## a bear-away.)
@export var lean_max_m: float = 1.08
## The centre of mass drops by this much at full lean: the hips about 0.5 m above the deck
## (the photos, an estimate), the deck 0.065 m above the board origin on the JP SL 72 (half
## its thickness), the centre of mass com_height_m 1.0 m up standing: 1.0 - 0.5 - 0.065 =
## 0.435 m. (PH28; until then 0.48 from the 1.80 m body, the hips 0.42 m above the deck.)
@export var lean_height_drop_m: float = 0.435
## How fast the sailor means to change the lean (fraction of full lean per second): the
## hips move about a metre a second. The body follows as the legs, the ankles and the
## pull in the hands let it (it is an inverted pendulum on the feet).
@export var lean_rate_per_s: float = 1.0
## The rig tips toward the sailor who hangs on it: mast lean toward the sailor's side at
## full lean. Raking the rig to windward is what real sailors do when hooked in; it brings
## the sail's centre of effort back over the board and gives the sail an upward component.
@export var max_rig_lean_deg: float = 25.0
## How slowly the rig follows the board's pitch, seconds (PH16). The mast foot is a
## universal joint: it passes no moment, so a board pitching quickly under the rig does not
## pitch it. The rig's pitch is what the sailor's hands and harness hold, and the rig's own
## inertia about the foot (8 kg with its centre 1.7 m up, about 25 kg m2) and the sailor
## hanging on the boom keep it where it is through a bounce (1.8 Hz, 0.55 s a cycle); it
## follows the board's slower changes of attitude. A first-order lag of this time; 0 = the
## rig pitches with the hull at once (the default, as before PH16). Measured with 0.3 s: the
## 24 kt broad reach on flat water stayed steady for 40 s instead of bouncing (pitch SD 0.10
## against 0.93 deg) but bounced the same after a minute (0.74 against 0.77), and gusts, waves
## and the other reaches were unchanged within 1 %: physically the better rig, with no
## measured gain (Documentation/reports/ph28/hull_balance.md). Max (30 October 2026): "the rig's
## pitch lag: off", so the default is 0. (sailor_default.tres had it on at 0.3 s from Session 58 to
## the PH28 rider build while this comment, the sim's and the spec said off: review_sim 3.3.)
@export var rig_pitch_follow_s: float = 0.0
## How much of the board's pitch the rig takes (1: all of it, at once or after rig_pitch_follow_s, as before;
## 0: none, the rig's pitch held level by the arms whatever the board does; the rake comes on top either way).
## The sailor stands upright to gravity (the posture frame) and holds the boom; the mast foot is a joint. Tip
## the board nose up under the sailor and the mast foot rises and comes back toward the feet by a few
## centimetres, so the rig's pitch in the world changes by about 1 degree (forward) for 30 of the board's (the
## default gear at the rest stance: the mast foot 0.175 m ahead of the feet, the boom 1.5 m up the mast; at the
## planing stance, 0.665 m, about 4 degrees). At 1 the rig is welded to the deck in pitch,
## and on a stopped board its weight, 1.8 m up, works like a pendulum stood on its head: NEXT_PLAN.md step 3e
## (14 December 2026) found the AI's start falls were boards standing up on their tails (37 of 43 "fell off"
## falls in a phase S3 suite with the pitch above 25 degrees in the 2 s before), and a stopped board tipped 30
## degrees nose up kept climbing to 89 degrees at 1 and came back level at 0. The rig is turned back about the
## deck's across axis by the rest of the board's pitch, and turns with this share of its pitch rate; the lag
## (rig_pitch_follow_s) is not used below 1. Off (1); a candidate for Max.
@export var rig_pitch_with_deck: float = 1.0
## The same share while the board's nose is below level (pitch below 0). The arms can hold the rig
## upright against a nose that rises (the board stands up on its tail under them), but not against
## a nose that dives: then the sail's pull takes the rig forward with the deck, the start of a
## catapult. A test from rest at 24 kt (broad_from_rest.gd, 14 December 2026) found the board
## pitchpoled at 135 and 170 degrees with the rig held (0.25 and 0) and came back with it welded (1).
## Below 0 (the default, -1) it is rig_pitch_with_deck. A candidate for Max; nothing is changed by it
## while rig_pitch_with_deck is 1.
@export var rig_pitch_with_deck_nose_down: float = -1.0
## The board's pitch, either way from level, within which the rig still follows it as if welded
## (degrees); the arms hold only the part beyond (with the shares above). Sailing trims the board 2 to
## 5 degrees nose up, and a board standing on its tail at the start goes 15 to 80 degrees. With the
## rig held from level (0.25, 14 December 2026) the board on the edge of planing close-hauled at 18 kt
## made 3 to 16 % less speed at 40 to 50 degrees off the wind (it planed less; a welded rig leans back
## with the nose and helps it up), while 24 kt and the reaches were unchanged. 0 (the default): held
## from level, as the shares alone. A candidate for Max; nothing is changed by it while
## rig_pitch_with_deck is 1.
@export var rig_pitch_hold_from_deg: float = 0.0
## How far the sailor can tilt the rig sideways with the arms and shoulders on top of that
## (the mast foot is a free joint; what limits the tilt is the reach of the arms and, at
## speed, the pull in the sail). At 20 degrees a board on a run in light wind could not
## be turned against the push of its own eased sail; 30 turns it.
@export var rig_tilt_range_deg: float = 30.0
## The rig cannot lean further than this either way without the boom touching the water.
@export var max_total_rig_lean_deg: float = 45.0

@export_group("Windage")
## Frontal area times drag coefficient of the sailor's body in the apparent wind (a hiked
## sailor shows about half a square metre; a standing body about 0.7 m2 with Cd near 1).
@export var windage_area_cd_m2: float = 0.5

@export_group("Automatic balance (beginner mode)")
## Weight on a rail asks for a turn: at full lean the sailor banks the board for a
## coordinated turn at this rate, as much bank as that needs at the current speed
## (atan(v w / g)) and never more than bank_max_deg, taking the bank up at bank_rate_dps.
## A carved gybe is sailed at 25 to 35 degrees of bank, a course change at speed at 10
## to 15, and at rest a lean is just a lean.
@export var carve_rate_dps: float = 57.0
@export var bank_max_deg: float = 30.0
@export var bank_rate_dps: float = 12.0
## Loading the fin (U1.6): planing and hooked in, the sailor pushes on the rail and lets
## the board heel a little away from them, the leeward rail down. The fin then meets the
## water tilted, so its sideways push also lifts the board. This many degrees of leeward
## heel at full hike and in the back straps (the planing stance), less in proportion to
## either, and none while the controls ask for a turn. The sailor holds that heel with the
## feet: where the fin's roll moment heels the board further, the heels press the windward
## rail down, within feet_moment_max_nm. No source gives the angle: 3 to 6 degrees is an estimate
## from "a few degrees of heel" (Sutherland 1993; PHYSICS_SPEC.md section 14, "U1: the
## harness, the feet and the rail angle"); 4.5 is its middle, until Max gives his own.
## Too much and the board rails out (between 21 and 24 degrees on the 18 kt beam reach).
## U2 (Session 49): 2 degrees, measured on this hull. Against 4.5 it shortens the wet part
## of the 18 and 24 kt beam reaches by about 0.3 m while they stay steady; flat (0) is
## shorter still on the beam reaches, but slow and long at 12 kt and on the close reaches,
## and the 24 kt broad reach bounces flat at every trim target from 1.5 to 2.5 degrees.
## Max will say what he does on a beam reach. Max (30 October 2026, answer 3): "crosswind a
## little bit, 1 to 3 degrees"; 2 is the middle (PH28; the value U2 had measured stays).
@export var fin_load_bank_deg: float = 2.0
## The bank by point of sail (U2): a sailor rails the board to load the fin across and
## toward the wind and keeps it flat off the wind (windsurfing instruction: railing
## upwind, a flat board on a broad reach and at top speed; PHYSICS_SPEC.md section 14 "U2:
## the sailor's technique"). The bank wanted is fin_load_bank_deg up to
## fin_load_twa_max_deg less fin_load_twa_fade_deg, none from fin_load_twa_max_deg on,
## fading linearly between: the true wind angle, as the sailor feels it at the sail. The
## instruction's border is about 110 degrees (a beam to a broad reach; 120 keeps the full
## bank on the reach check's 100 degree beam reach), but on this hull a flat board on the
## 24 kt broad reach bounces (pitch SD 0.35 degrees) or falls, so the default keeps the
## bank to a run: full to 160 degrees, flat at 180 (an estimate; on a run the sailor
## stands over the centreline anyway). 120 is the setting to try the instruction's rule.
## Max (30 October 2026): a 72 cm board sails flat downwind. The PH28 rider build set
## sailor_default.tres to fade the bank from 100 degrees to none at 135, and on this hull the
## 24 kt broad reach then bounced (pitch SD 1.1 degrees) and fell, as U2 had found flat; the
## autopilot suite (Documentation/reports/autopilot/PROGRESS.md, rounds 1 and 2) measured it
## steady with the bank kept to 160 (19.4 m/s on 0.91 m at 1.2 degrees), so the default is
## U2's 160 / 20 again. Max's flat board downwind waits for the hull that rewards a rail
## (ROADMAP PH27, PH31).
@export var fin_load_twa_max_deg: float = 180.0
@export var fin_load_twa_fade_deg: float = 20.0
## Toward the wind the leeward rail goes down further (PH28; Max, 30 October 2026, answer
## 3: "crosswind a little bit, 1 to 3 degrees; upwind up to 10, I think", Max's estimate):
## this many degrees up to fin_load_twa_upwind_deg, falling linearly to fin_load_bank_deg at
## a beam reach (the wind across the board, 90 degrees), and fin_load_bank_deg from there
## (WindsurferSim._rail_bank_deg_by_point_of_sail). 0 = no more than fin_load_bank_deg.
## The default is 5 (sailor_default.tres): at Max's 10 the close reaches bounce on this hull
## (pitch SD 0.9 to 1.6 degrees, 10 % slower); at 5 they are steady, 2 % slower than flat
## and 0.2 m longer (the autopilot suite, rounds 1 and 2). Half his number, the hull's cost
## stated (ROADMAP PH27).
@export var fin_load_bank_upwind_deg: float = 0.0
@export var fin_load_twa_upwind_deg: float = 60.0
## The sailor leans against the pull in the hands: this many times the lean that balances
## the hands' moment about the feet with the body's weight (1 = exactly in balance). The
## posture is held in the apparent gravity (gravity less the body's own felt acceleration,
## see WindsurferSim._posture_frame), never in the deck's axes: a standing person stays
## upright when the floor tilts, and leans into a turn with its push. The lean the
## controls ask for goes to the feet instead (weight on a rail, MassModel.feet_position_body):
## that is what banks the board.
@export var balance_moment_gain: float = 1.0
## Fore-and-aft weight shift against the pitch rate (metres per radian per second): the
## sailor's answer to a bouncing nose.
@export var pitch_reflex_m_per_rad_s: float = 0.5
## The body's own acceleration that sets the apparent gravity the posture is held in is
## felt averaged over this time: a sustained turn is leaned into, a quick jolt is ridden out.
@export var balance_feel_time_s: float = 0.3
## The fall checks use the push averaged over this longer time: a jolt of a few tenths
## of a second (a slam on a wave) is taken by the knees and does not throw a sailor; a
## push that lasts does.
@export var fall_feel_time_s: float = 1.0
