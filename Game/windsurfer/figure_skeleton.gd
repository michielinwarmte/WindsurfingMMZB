class_name FigureSkeleton
extends RefCounted
## The skeleton of the sailor you see: where every joint of the figure is, worked out each
## tick from the simulation's sailor body. The simulation gives the anchors (the centre of
## mass, where the feet stand, where the hands hold the boom, the lean and the stance);
## this builds a body with FIXED bone lengths and real joints around them. Nothing here
## feeds back into the physics (CLAUDE.md, rule 2): it is a picture of what the simulation
## does, not a second simulation.
##
## Everything is in the board's own axes (x starboard, y up, z aft; the bow is -z).
##
## How it works, in order (solve()):
## 0. What the physics' body says (FigureBodyCues, graphics overhaul F1.1 and F1.2): the knees'
##    give, the hang-back and the drop, the pull toward the sail, who carries the rig's pull (the
##    harness or the arms), the feet's press, how near a fall it is, the air. These say how the
##    body gets to where the hips already are (the centre of mass holds them): they are shared out
##    over the joints below, never added to the hips a second time.
## 1. The feet (FigureFeet): where each one should stand (in the footstraps while planing, near
##    the mast at rest, round the front of the mast in a tack) and which way the toes point;
##    a foot stays planted and takes a step (lift, move, put down) when it has to move. Each foot
##    then tilts by the toes' or the heels' press (_tilt_foot) and carries its share of the weight.
## 2. The hands (FigureHands): where each one should hold the rig (the boom either side of the
##    harness lines, the mast in a tack, nothing while the rig flips); a hand holds on and
##    slides or regrips at a person's pace.
## 3. The hips: at the simulation's centre of mass, then moved only as far as the legs and
##    the arms need to reach the feet and the hands without stretching; then they follow that
##    place like a body on springy legs (a damped spring in the board's level frame): the knees
##    take the chop and the upper body stays steadier than the board.
## 4. The torso, the arms, the legs and the head, each limb by two-bone inverse kinematics
##    (solve_two_bone): the knee or the elbow sits where two bones of fixed length meet.
## 5. The harness: hooked in or not, the hook, the lines' shape (straight, sagging, hanging, a
##    twitch).
## The pose is worked out from the simulation's state and the figure's own state of the last
## tick (where each foot stands, what each hand holds, the springs); the first pose, and the first
## after a reset or a fall, is put straight in place.
##
## The sailor polish of 6 November 2026 (Documentation/reports/sailor/sailor_polish_6nov.md)
## measured the figure tick by tick (Game/dev/figure_motion.gd) and found what shook: the crouch
## of a turn followed the board's yaw rate, which jumps by 20 degrees a second from one tick to
## the next in the chop, so the hips bobbed by up to 10 cm a tick; the simulation's centre of mass
## alternates by a few centimetres from one tick to the next at 24 kt; the feet followed the feet's
## pressure point (the trim and the mouse's press), sliding up to half a metre out of the straps;
## the hands slid along the boom with the body and jumped across when the sail changed sides.

## What a real windsurfer looks like, which the choices below follow:
## - Planing in the harness: front leg extended, back leg slightly bent, arms nearly straight
##   (bending them too much, the front one especially, is the common mistake), hands about
##   shoulder-width apart, hips dropped down and back into the harness, look where you want
##   to go. (boards.co.uk, "Speed and control", https://boards.co.uk/features/speed-and-control.html;
##   the "figure 7" stance, seabreeze.com.au forum, "My sharing of super 7 stance learning".)
## - Standing at low speed: back foot across the board, front foot by the mast pointing
##   forward (about 45 degrees), knees bent, upright. (surfertoday.com, "How to get the
##   right windsurfing stance"; seabreeze.com.au, "Feet posi on the board"; cal-sailing.org,
##   "The 10-step guide to windsurfing".)
## - The boom between shoulder and chin height, the harness loop about a forearm and a hand
##   (0.4 m) from the boom (seabreeze.com.au, "Harness lines length quandary").
## - Body proportions as fractions of the height, from Winter, "Biomechanics and Motor
##   Control of Human Movement" (4th ed., 2009), figure 4.1, after Drillis and Contini (1966).

## Bone lengths as fractions of the body height (Winter 2009, figure 4.1). For a 1.75 m
## sailor: thigh 0.43, shin 0.43, upper arm 0.33, forearm 0.26, hips to shoulders 0.50 m.
const THIGH_RATIO: float = 0.245
const SHIN_RATIO: float = 0.246
const ANKLE_RATIO: float = 0.039  # the ankle joint above the sole
const FOOT_RATIO: float = 0.152  # heel to toes
const UPPER_ARM_RATIO: float = 0.186
const FOREARM_RATIO: float = 0.146
const HAND_RATIO: float = 0.035  # the wrist to the middle of the fist round the boom
const TORSO_RATIO: float = 0.288  # hip joints (0.530 H) to shoulder joints (0.818 H)
const SHOULDER_WIDTH_RATIO: float = 0.215  # between the shoulder joints (the shoulders are 0.259 H wide)
const HIP_WIDTH_RATIO: float = 0.1  # between the hip joints
const NECK_RATIO: float = 0.115  # shoulder line to the middle of the head

## The hip joints sit this far below the centre of mass: a standing person's centre of
## mass is a few centimetres above the hip joints, more with the arms up at the boom.
const HIPS_BELOW_COM_M: float = 0.06
## Hanging out in the harness the simulation's centre of mass is only about 0.3 m above the
## deck (com_height_m falls to half at full lean), while the boom stays at standing height:
## a body of fixed size with its hips there could only sit on the deck with its arms up
## over its head. A hiked windsurfer's hips are higher, with the legs reaching out from the
## rail, so the figure's hips are kept at least this high above the deck. Standing only: hanging in
## the harness the seated stance below places the hips (wave 3).
const HIPS_MIN_HEIGHT_M: float = 0.65
## The stance hanging in the harness (wave 3 and its repair round, 19 December 2026; the team: "the
## stance of this character is laughable"; the lead's decision after the independent look: "the stance
## follows the boom the physics gives"). The shoulders hang a long arm's reach from the boom with the hands
## SEAT_HANDS_ABOVE_SHOULDERS_M above the shoulder line (between the chin and the shoulders, never above the
## nose), and the hips are the joint between the legs, standing on the straps, and the trunk, rising to
## those shoulders (_seated_hips). Under a boom as high as the game's (0.2 m above the videos': FQ9 in
## physics_requests_figure.md) that is a tall, straight body from the feet to the shoulders, hanging out on
## long arms (the "figure 7"); under a lower boom the same rule breaks the body at the hips into the videos'
## low seat by itself. No hip height is fixed.
## The hands' middle above the shoulder line: between the chin (0.091 m above it for a 1.75 m sailor) and
## the shoulders, the lead's 0.05 to 0.15 m (the videos: 0.03 to 0.49 of a trunk, median 0.126 m).
const SEAT_HANDS_ABOVE_SHOULDERS_M: float = 0.1
## The front leg in that chain, from its ankle to its hip joint: this share of its length (knee about 168
## degrees: the leg the sailor stands on, nearly straight).
const SEAT_LEGS_REACH_SHARE: float = 0.993
## The back leg standing tall: this share of its length (knee about 155 degrees, a little softer).
const SEAT_BACK_LEG_REACH_SHARE: float = 0.976
## The hips go over from the chain's joint to standing on both legs over the last this much (m) of the
## chain's straightening.
const SEAT_STRAIGHTENING_M: float = 0.08
## The way out from the boom follows the physics' body at this rate (radians a second).
const AWAY_OMEGA: float = 3.0
## The seat of round 2, worked out from the boom (_search_seat; briefs/r2_F.md, F1). The videos' targets are
## image-plane angles (research/stance_from_videos.md): trunk 20 to 27 degrees lightly powered, 5 to 15 fully
## powered. The side picture reads a trunk at about 0.65 of its angle in space (the stance probe, round 1's
## pose: 41 in space, 27 in the picture), so the trunk in space is 32 degrees lightly powered and 16 fully
## (about 21 and 10 in the picture). Estimate, checked with tools/graphics/stance_probe.gd.
const TRUNK_LIGHT_DEG: float = 32.0
const TRUNK_FULL_DEG: float = 22.0
## How the power is read: the true wind at the sail (Telemetry.tws_at_sail_kt, gusts included). A race sail
## of the game's size is lightly powered at about 13 kt at the sail and fully at about 21 kt (about 15 and 24
## kt at 10 m: the autopilot's reaches at 18 and 24 kt). Estimate; eased over about a second (POWER_OMEGA).
const POWER_LIGHT_KT: float = 13.0
const POWER_FULL_KT: float = 21.0
const POWER_OMEGA: float = 3.0
## Where the hands sit between the chin (0) and the nose (1): a little above the chin lightly powered, near
## the nose fully powered (the videos: "the boom between the chin and the nose", chin in light air).
const SEAT_RISE_LIGHT_SHARE: float = 0.8
const SEAT_RISE_FULL_SHARE: float = 0.9
## The hands stay at least this far under the eyes (m): the ceiling of round 2 (PLAN_ROUND2.md rule 6), with
## room for the chop's few centimetres.
const CEILING_MARGIN_M: float = 0.025
## The arms bend no tighter than this share of their length for the wanted trunk (elbows about 106
## degrees); tighter, the search leans the trunk further (TRUNK_STEP_DEG at a time, up to TRUNK_MAX_DEG)
## and then halves the last step SEARCH_HALVINGS times.
const SEAT_ARM_MIN_SHARE: float = 0.84
const TRUNK_STEP_DEG: float = 8.0
const TRUNK_MAX_DEG: float = 48.0
const SEARCH_HALVINGS: int = 3
## The trunk found follows at this rate (radians a second): the boom's height changes with every gust.
const TRUNK_OMEGA: float = 2.5
## The way out from the boom: this share toward a point AWAY_OUT_OF_FEET_M out to windward of the feet's
## middle (where both legs reach), the rest toward the physics' body (the hips stay near it).
const AWAY_BALANCE_SHARE: float = 0.9
const AWAY_OUT_OF_FEET_M: float = 0.8
## The shoulders' middle hangs this share of the comfortable reach from the hands' middle.
const SEAT_ARM_REACH_SHARE: float = 0.95
## The shoulders stay at least this far out from the boom (level; arms bent no tighter than about a right
## angle), the hands rising for it up to SEAT_HANDS_ABOVE_SHOULDERS_MAX_M above the shoulder line (the nose).
const SEAT_ARMS_MIN_OUT_M: float = 0.46
const SEAT_HANDS_ABOVE_SHOULDERS_MAX_M: float = 0.2
## The legs and the trunk in one line reach at most this share of their length (a straight body, not
## locked).
const SEAT_BODY_REACH_SHARE: float = 0.995
## The legs' reach in the seated stance: the front leg nearly straight (knee 165 to 175 degrees), the back
## leg a little softer (150 to 160): the hip joint at most this share of the leg's full length from the
## ankle.
const SEAT_FRONT_LEG_SHARE: float = 0.997
const SEAT_BACK_LEG_SHARE: float = 0.99
## Seated, the front leg pushes the hips out until it is at least this share of its length long (knee
## about 163 degrees): it is the leg the sailor stands on.
const SEAT_FRONT_LEG_MIN_SHARE: float = 0.99
## The body settles into the seated stance at this rate (radians a second: about a second and a half) and
## out of it at once when it turns.
const SEAT_OMEGA: float = 2.5
## The body hangs its weight on the harness lines (_hips_on_the_lines) from this lean on, fully from the
## second (the physics' lean: 0.85 to 0.9 planing at 18 and 24 kt; about 0.5 at 12 kt off the plane, where
## the sailor stands with the boom at chest to chin and the lines carry less).
const SEAT_LEAN_FROM: float = 0.55
const SEAT_LEAN_FULL: float = 0.8
## The way out from the boom leans toward windward by this much (m added toward windward to the way from
## the hands to the body), so it cannot swing round when the body comes close under the hands.
const SEAT_AWAY_WINDWARD_M: float = 0.3
## The hips go at most this far from where the simulation's centre of mass (and the
## minimum height and the crouch) put them.
const HIPS_OFFSET_MAX_M: float = 0.4
## Beyond that limit the hips come back at this speed (m/s; a step's pace).
const HIPS_HOLD_MS: float = 1.2
## The hips stay within this share of the full reach of the torso and the arms from the
## hands, so the torso can stay fairly upright and the arms reach forward to the boom
## (at full reach the torso and the arms would make one straight line up to the boom).
const UPPER_REACH_SHARE: float = 0.9
## Sinking on the knees (FigureBodyCues: the knee give, the drop, a brace, the tuck) the hips may go
## up to this share of that full reach from the hands (the trunk leans out further).
const UPPER_REACH_MAX_SHARE: float = 0.98
## Where the feet stand, fore and aft of the stance point: standing at rest the front foot
## is just behind the mast foot and the back foot across the board behind it; in the straps
## the front strap is about 0.55 m ahead of the back strap; in a tack the feet are
## close together by the mast.
const FRONT_FOOT_STANDING_M: float = 0.2
const BACK_FOOT_STANDING_M: float = 0.28
const FRONT_FOOT_STRAPS_M: float = 0.28
const BACK_FOOT_STRAPS_M: float = 0.28
const FOOT_TACK_M: float = 0.15
## Out of a tack a foot stands at least this far behind the mast foot (round 3, G3: the shin clear of a
## mast raked forward to windward; the shin is 11 cm round, the mast 6). ESTIMATE.
const FOOT_AFT_OF_MAST_M: float = 0.15
## When the sailor faces the bow (half way round in a tack or a gybe) the feet stand side
## by side, this far either side of the centre.
const FEET_SIDE_BY_SIDE_M: float = 0.15
## How far the toes turn toward the bow: the front foot about 45 degrees (1.0), the back
## foot nearly straight across the board (0.25 = 14 degrees forward of across).
const FRONT_TOES_FORWARD: float = 1.0
const BACK_TOES_FORWARD: float = 0.25
## The hands on the boom: the front hand this far toward the mast from the grip (where the
## harness lines are), the back hand this far toward the clew; about shoulder-width apart.
const FRONT_HAND_FROM_GRIP_M: float = 0.2
const BACK_HAND_FROM_GRIP_M: float = 0.24
## The hands hold the boom up to this far toward the mast or the clew from where the harness
## lines are, so that they are across from the body (hanging out to windward, the body is
## well toward the mast, measured along a boom that points to leeward).
const HAND_SLIDE_MAX_M: float = 0.25
## In a tack the front hand goes onto the mast this far below the boom and the back hand
## onto the boom this far from the mast.
const TACK_HAND_BELOW_BOOM_M: float = 0.2
const TACK_BACK_HAND_ON_BOOM_M: float = 0.3
## The legs and arms reach at most this share of their full length (a soft knee, a soft
## elbow: 0.985 is still a bend of about 20 degrees).
const LEG_REACH_SHARE: float = 0.985
const ARM_REACH_SHARE: float = 0.985
## How far the shoulders stay from the hands, as a share of the arm's full reach: standing
## with the elbows bent about 90 degrees (0.71), hanging in the harness with the arms
## nearly straight (0.97 is a bend of about 25 degrees: near full reach the elbow angle
## changes fast with the reach).
const ARM_STANDING_SHARE: float = 0.71
const ARM_HIKED_SHARE: float = 0.97
## Hanging in the harness the back arches: the middle of the back comes this far toward the sail.
const SPINE_ARCH_M: float = 0.06
## In a tack or a gybe the sailor crouches this much lower than the centre of mass says:
## stepping round the mast, turning round, or carving at more than CARVE_START_DPS of
## yaw rate (fully at CARVE_START_DPS + CARVE_FULL_DPS).
const MANOEUVRE_CROUCH_M: float = 0.12
const CARVE_START_DPS: float = 6.0
const CARVE_FULL_DPS: float = 14.0
## The harness: the hook this far in front of the hips and above them, the two lines this
## far either side of the grip on the boom. Hooked in above the first tension, unhooked
## below the second (the gap stops it flickering).
const HOOK_FORWARD_M: float = 0.13
const HOOK_UP_M: float = 0.05
const HARNESS_LINE_SPREAD_M: float = 0.11
const HOOK_IN_TENSION_N: float = 250.0
const HOOK_OUT_TENSION_N: float = 150.0
const HOOKED_MIN_LEAN: float = 0.3
## The head turns at most this far from the way the chest faces, and looks this many
## seconds ahead into a turn.
const HEAD_TURN_MAX_RAD: float = 1.396  # 80 degrees
const LOOK_AHEAD_S: float = 1.0
const LOOK_TURN_MAX_RAD: float = 1.047  # 60 degrees
## The body turns round from one side to the other like a spring that does not overshoot (radians a
## second: from facing one side to facing the other in about 0.7 s, starting and ending gently).
const TURN_OMEGA: float = 9.0
## The boom has to be this far across the board before the body turns to face it.
const BOOM_SIDE_THRESHOLD: float = 0.15
## Rounds of the hips' reach correction (the legs and the arms pull alternately).
const REACH_ITERATIONS: int = 8

## How quickly the figure follows the simulation (critically damped springs, radians a second; a
## sudden change is followed within about 4 / omega seconds). The hips: about 2 Hz, so the body
## keeps the simulation's own movement (the hike, the weight shifts, the legs taking the chop,
## all slower than that) and drops the tick-to-tick jitter. The yaw rate behind the crouch of a
## turn and the look into it: a third of a second, as a sailor feels a turn rather than every
## twitch of the board. The hike and the stepping round the mast: a quarter of a second.
const BODY_OMEGA: float = 14.0
const NECK_OMEGA: float = 16.0
const CHEST_OMEGA: float = 12.0
const YAW_OMEGA: float = 6.0
## Whether the board is carving a turn is felt more slowly still (radians a second, about a second
## to take it in): in the chop the yaw rate swings by 30 degrees a second either way on a straight
## course, which the crouch of a carve took for a turn.
const CARVE_OMEGA: float = 2.5
const POSTURE_OMEGA: float = 10.0
const HAND_SLIDE_OMEGA: float = 4.0
const ELBOW_OMEGA: float = 20.0
## The elbow swings round its arm at most this fast (m/s; about 3 cm a tick at 60 Hz): a quick turn of
## the arm, not a flick from one side to the other (_limit_elbow_swing; an estimate).
const ELBOW_SWING_MS: float = 1.8
## The knee swings round its leg at most this fast (m/s; an estimate, as the elbow).
const KNEE_SWING_MS: float = 1.8
## The legs as drawn reach at most this share of their length (knee about 168 degrees at the straightest).
const LEG_IK_MAX_SHARE: float = 0.995
## The shoulder line turns at most this fast when the hands cross over (radians a second: a quarter turn in
## about a quarter of a second; it went round in one tick before: repair round 1).
const CHEST_TURN_RAD_S: float = 6.0
## A hand moving through the air stays within this share of the arm's reach (elbow about 150 degrees), so
## the arm never goes straight on the way (_within_arm_reach; an estimate).
const REACHING_ARM_SHARE: float = 0.97
## The feet go into the footstraps when the simulation's stance reaches the first value (the
## board planes and the feet have stepped back), and come out of them below the second, or in a
## turn. In between they stay in the straps: a planing sailor keeps both feet in them and moves the
## weight with the hips and the knees, downwind too.
const STRAPS_IN_STANCE: float = 0.9
const STRAPS_OUT_STANCE: float = 0.6
## In a carve the front hand moves up the boom toward the mast, ready for the rig flip (metres
## from the mast).
const CARVE_FRONT_HAND_M: float = 0.3
## After the hips' spring, an arm out of reach pulls the hips this share of the way each tick.
const ARM_PULL_SHARE: float = 0.3
const ARM_PULL_MAX_M: float = 0.02

## What the physics' body says about the joints (FigureBodyCues; graphics overhaul F1.1 and F1.2,
## 18 December 2026). The numbers are estimates unless a source is named; their ranges in real
## sailing are in Documentation/reports/graphics_overhaul/notes_figure.md.
## The arms: their bend comes from how far the shoulders stay from the hands (ARM_STANDING_SHARE
## bent about 90 degrees, ARM_HIKED_SHARE about 28 degrees). Long when the body hangs in the harness
## or back from the boom; bent when the hands carry the pull (fully at work: about 57 degrees, 0.88
## of the reach), when the sail has pulled the body in, and when it pulls itself in against a fall
## back to windward.
const ARMS_WORK_BEND: float = 0.35
const BRACE_PULL_IN: float = 0.5
## A body hanging back from the boom on its arms takes this share of their work off the bend: it
## hangs its weight on straighter arms (the physics hangs the body back 0.1 to 0.5 m on every
## planing reach, so a full share would leave the arms' work never seen).
const HANG_BACK_EASES: float = 0.5
## The elbows point down and out (the pole of the arm's bend: down plus this much outward): easy
## in the harness the elbows hang down, working they go out as in a rowing pull.
const ELBOW_OUT_EASY: float = 0.45
const ELBOW_OUT_WORKING: float = 1.2
## The hips may go this share of the physics' one-body drop below HIPS_MIN_HEIGHT_M: a body hanging
## back pivots down about its feet (WindsurferSim._keep_within_one_body), but a body of fixed size
## low under the boom cannot reach it.
const DROP_SHARE: float = 0.5
## Near a fall the body counters: it sinks on its knees toward its feet this much at most; against a
## catapult (lee) the arms lock long and the head goes back, against a fall back to windward the
## arms pull in (BRACE_PULL_IN) and the head comes forward, by this much (estimates).
const BRACE_CROUCH_M: float = 0.08
const BRACE_HEAD_NOD_RAD: float = 0.21  # 12 degrees
## In the air the legs tuck: the hips come this much closer to the feet at full air (estimate; the
## jump of video 01, 17.8 to 20.15 s, by eye: research/docs_and_tools.md, section 3).
const AIR_TUCK_M: float = 0.15
## The feet: pressing the toes (the leeward rail) the heels lift up to TOES_TILT_MAX_RAD, pressing
## the heels the toes lift up to HEELS_TILT_MAX_RAD, the foot turning about its pressing edge (the
## ball of the foot or the heel); the foot that carries more weight presses more (from 0.6 to 1.4
## of the tilt), and never more than FOOT_TILT_MAX_RAD (estimates; the research found no angles:
## research/feet_straps.md).
const TOES_TILT_MAX_RAD: float = 0.175  # 10 degrees
const HEELS_TILT_MAX_RAD: float = 0.105  # 6 degrees
const FOOT_TILT_MAX_RAD: float = 0.245  # 14 degrees
const FOOT_WEIGHT_LOW: float = 0.6
const FOOT_WEIGHT_HIGH: float = 1.4
## A foot's tilt follows its press at this rate (radians a second: a quarter of a second).
const FOOT_TILT_OMEGA: float = 15.0
## The ball of the foot is this share of the foot's length ahead of the ankle, the heel this share
## behind it (the figure's foot: the ankle a quarter of the foot from the heel); the foot is this
## wide (m).
const BALL_AHEAD_SHARE: float = 0.5
const HEEL_BEHIND_SHARE: float = 0.25
const FOOT_WIDTH_M: float = 0.1
## A foot in its footstrap (wave 3, 19 December 2026; the team: "the feet are not in the footstraps;
## these details should be like real life"). The strap crosses the instep with only the toes through
## (research/feet_straps.md: a slalom racer's "toes peeking through"; research/stance_from_videos.md: 60
## to 70 % of the foot in): the strap's middle this far from the ankle joint along the foot, for a sailor
## of SailorConfig's 1.75 m (track B's kit.strap.middle_from_ankle_m in sailor_bones.json: 2 cm behind
## the ball of the foot, so the strap's front edge is at the toes' base). In shoes the instep is 1 cm
## higher and the board's strap is not made bigger, so the foot sits 1 cm less deep (the shoe's top under
## the strap is then as high as the bare foot's: kit.strap.foot_top_behind_ball_m).
const STRAP_FROM_ANKLE_BARE_M: float = 0.110
const STRAP_FROM_ANKLE_SHOE_M: float = 0.120
const STRAP_FOOT_HEIGHT_M: float = 1.75
## The front foot turns this much further toward the bow than square to its strap (the board's front
## strap is turned only 10 degrees; the front foot points "toward travel", 30 to 45 degrees forward of
## across by the research's own estimate, and video 08 shows it from the side; an estimate between the
## two, still well under the strap's 17 cm span).
const FRONT_FOOT_EXTRA_TURN_RAD: float = 0.26  # 15 degrees
## In its strap the sole follows the deck as it rounds down to the windward rail: the heel lower than the
## toes, about the ball of the foot (the toes on the pad, the arch on the rail's edge, the heel just over
## it). The default board's deck falls 5 cm from under the front foot's ball to the rail's edge 12 cm
## further out (22 degrees, read off board.glb), 2 cm over 11 cm under the back foot (10 degrees); video
## 07 at 3 and 7 s shows the front sole tilted 20 to 30 degrees (low confidence).
const STRAP_SOLE_TILT_FRONT_RAD: float = 0.33  # 19 degrees
const STRAP_SOLE_TILT_BACK_RAD: float = 0.17  # 10 degrees
## The harness line: a loop of this length from one end on the boom to the other (0.61 to 0.91 m
## for slalom, research/harness.md; 0.76 m is the middle). Hooked in it runs straight from the boom
## to the hook under tension; below LINE_TAUT_N it sags up to LINE_SAG_MAX_M at its middle
## (estimate: a 10 mm PU tube); unhooked the loop hangs from the boom and swings a little like a
## pendulum (LINE_SWING_DAMPING). A jolt (harness_jolt_n) twitches it sideways by up to
## LINE_TWITCH_M at LINE_TWITCH_HZ (estimates).
const LINE_LOOP_M: float = 0.76
## Hooked in, the hook hangs at most this far from the middle of the lines on the boom (a 0.76 m loop with
## its ends 0.22 m apart hangs 0.36 m deep; real loops 0.3 to 0.45 m: the review of repair round 1).
const LINE_HOOKED_MAX_M: float = 0.44
## The same with the seat of round 2: real loops hang about 0.3 to 0.5 m (briefs/r2_F.md, F1 item 4).
const LINE_SEARCH_MAX_M: float = 0.5
## Standing (out of a turn) the hands' middle is at most this far above the shoulder line: by the nose.
const STAND_HANDS_ABOVE_SHOULDERS_MAX_M: float = 0.15
## Standing, the hips rise for the boom no higher than this share of a leg above the ankles (soft knees).
const STAND_LEGS_HEIGHT_SHARE: float = 0.8
const LINE_TAUT_N: float = 400.0
const LINE_SAG_MAX_M: float = 0.025
const LINE_SWING_DAMPING: float = 0.25
const LINE_TWITCH_M: float = 0.02
const LINE_TWITCH_HZ: float = 9.0
## How many points each harness line is drawn through (from the boom to the hook or the loop's
## bottom): enough for a curve.
const LINE_POINTS: int = 5
## A hand opens as it lets go and closes as it takes hold (radians a second).
const HAND_OPEN_OMEGA: float = 20.0

const LEFT: int = 0
const RIGHT: int = 1

## Bone lengths for this sailor (metres), from the height.
var thigh_m: float
var shin_m: float
var ankle_height_m: float
var foot_length_m: float
var upper_arm_m: float
var forearm_m: float
var hand_m: float
var torso_m: float
var shoulder_half_m: float
var hip_half_m: float
var neck_m: float

## The joints after solve(), board axes. Arrays are indexed [LEFT, RIGHT] (the sailor's own
## left and right).
var pelvis: Vector3 = Vector3.ZERO  # between the hip joints
var spine: Vector3 = Vector3.ZERO  # the middle of the back
var neck: Vector3 = Vector3.ZERO  # between the shoulder joints
var head: Vector3 = Vector3.ZERO  # the middle of the head
var hips: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var knees: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var ankles: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var shoulders: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var elbows: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var wrists: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var hands: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## Which way each foot points (horizontal unit vectors).
var foot_dirs: PackedVector3Array = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD])
## Where the hands want to be (on the boom or the mast); `hands` is where they got to.
var hand_targets: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## The orientation of the pelvis, the chest and the head: x to the sailor's right, y up the
## body, z out of the back (so -z is the way the body faces).
var pelvis_basis: Basis = Basis.IDENTITY
var chest_basis: Basis = Basis.IDENTITY
var head_basis: Basis = Basis.IDENTITY
## The harness: hooked in or not, the hook, and where the two lines meet the boom.
var hooked: bool = false
var hook: Vector3 = Vector3.ZERO
var harness_line_ends: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## Where the hook sits in the pelvis's axes (x the sailor's right, y up the body, z out of the back),
## m: HOOK_FORWARD_M in front and HOOK_UP_M above the hips, or where the detailed body's own hook is
## (SkinnedSailor.hook_offset(), from sailor_bones.json once track B's harness is in the model).
var hook_offset: Vector3 = Vector3(0.0, HOOK_UP_M, -HOOK_FORWARD_M)
## The time step of the last solve() by the simulation's clock (s); -1 when it put everything
## straight in place (the first pose, after a reset, a fall or a gap over half a second). The detailed
## body (SkinnedSailor) snaps its bones then too.
var last_step_s: float = -1.0
## How far the hip joints are from where the simulation's centre of mass puts them
## (metres): the price of fixed limbs (see _place_pelvis), and the crouch in a manoeuvre.
var pelvis_offset_m: float = 0.0
## Where the feet stand on the deck, between the two feet: the pivot of the fall.
var feet_centre: Vector3 = Vector3(0.0, 0.06, 0.15)

## What the physics' body says (FigureBodyCues), read at the start of every solve().
var cues: FigureBodyCues = FigureBodyCues.new()
## How long the arms are this tick: 0 bent as standing (ARM_STANDING_SHARE), 1 long as hanging in
## the harness (ARM_HIKED_SHARE).
var arm_extension: float = 0.0
## Each foot's tilt in its own axes (radians): the pitch, + the heel lifted (pressing the toes), -
## the toes lifted (pressing the heels); the roll, + the foot's right edge lifted; how far the toes
## bend up at the ball of the foot (they stay flat on the deck as the heel lifts); the share of the
## body's weight on the foot (0 to 1, the two add to 1). For the capsule figure's feet and the
## detailed body's toes.
var foot_pitch_rad: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var foot_roll_rad: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var toe_bend_rad: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var foot_weight: PackedFloat64Array = PackedFloat64Array([0.5, 0.5])
## The point on the deck under each ankle, after the foot's tilt (the foot is drawn from here).
var foot_grounds: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## How open each hand is: 0 closed round what it holds, 1 open (letting go, free).
var hand_open: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
## The harness lines as drawn: for each of the two, LINE_POINTS points from its end on the boom to
## the hook (hooked in) or to the bottom of the hanging loop (not hooked in).
var harness_lines: Array[PackedVector3Array]:
	get = _harness_lines_copy
## The same points, both lines one after the other (line 0's LINE_POINTS, then line 1's), written in place
## every tick (no new array per tick: the join's review of wave 2); harness_line_point() reads one.
var harness_points: PackedVector3Array = PackedVector3Array()
## The bottom of the harness loop when it hangs free, and how much the hooked line sags at its middle
## (m).
var harness_loop_bottom: Vector3 = Vector3.ZERO
var harness_sag_m: float = 0.0
## How far the body sinks to counter a near fall and to tuck in the air this tick (m), and how far
## the head nods (radians, + the chin down).
var brace_crouch_m: float = 0.0
var air_tuck_m: float = 0.0
var head_nod_rad: float = 0.0

## The side the body faces, -1 (the sail to port) to +1 (the sail to starboard), turned
## round smoothly in a tack or a gybe; 0 = facing the bow.
var facing_side: float = -1.0
var _facing_target: float = -1.0
var _facing_speed: float = 0.0
var _last_time_s: float = -1.0
## Whether the feet are in the footstraps now (see STRAPS_IN_STANCE).
var in_straps: bool = false
## How far the body sits in the harness this tick (0 standing, 1 the full seated stance: the hike).
var seat: float = 0.0
## Where the stance hanging in the harness wanted the hips this tick (_seated_hips; for the measures), and
## the shoulders its trunk aims at (_place_torso).
var _seated_target: Vector3 = Vector3.ZERO
var _seated_neck_at: Vector3 = Vector3.ZERO
## The board's footstraps as its model has them (FigureStraps; WindsurferNode hands them over when it
## builds the board). Null: worked out from BoardConfig's numbers at the first solve().
var straps: FigureStraps = null
## Whether the feet are in neoprene shoes (the cold outfit, SailorKit): they sit a little less deep in the
## straps (STRAP_FROM_ANKLE_SHOE_M).
var wears_shoes: bool = false
## The feet and the hands: where they stand and hold, and their steps and regrips.
var feet: FigureFeet = FigureFeet.new()
var grips: FigureHands = FigureHands.new()
## The springs' states: the hips in the board's level frame and their velocity, the smoothed yaw
## rate (degrees a second), the tack share, the hike, the hands' slide along the boom, the way
## each elbow points.
var _pelvis_level: Vector3 = Vector3.ZERO
var _pelvis_velocity: Vector3 = Vector3.ZERO
var _yaw_dps: Spring = Spring.new()
var _carve_yaw_dps: Spring = Spring.new()
var _tack: Spring = Spring.new()
var _hike: Spring = Spring.new()
var _slide: Spring = Spring.new()
var _look_rad: Spring = Spring.new()
var _elbow_out: PackedVector3Array = PackedVector3Array([Vector3.DOWN, Vector3.DOWN])
## Where each elbow was last tick, from its shoulder (_limit_elbow_swing), and each knee from its hip.
var _elbow_from_shoulder: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
var _knee_from_hip: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
## Where the hips were wanted this tick (_wanted_hips): HIPS_OFFSET_MAX_M is held from it to the end.
var _wanted_hips_at: Vector3 = Vector3.ZERO
## The physics' grip on the boom (m from the mast): the harness lines' middle. How far the body hangs its
## weight on the lines this tick (SEAT_LEAN_FROM to SEAT_LEAN_FULL).
var _grip_m: float = 0.7
## The way out from the boom, smoothed (_seated_hips), and this tick's time step.
var _away_level: Vector3 = Vector3.ZERO
var _last_dt: float = -1.0
## The body's sink in the stance (the knees' give and the drop), eased.
var _sink: Spring = Spring.new()
var _stance_sink_m: float = 0.0
var _give: Spring = Spring.new()
var _give_eased_m: float = 0.0
var _hang_share: float = 1.0
var _hang: Spring = Spring.new()
## From the board's axes to its level frame, this tick.
var _to_level: Basis = Basis.IDENTITY
## The seat of round 2 (worked out from the boom by a small search, _search_seat) instead of round 1's
## hand-tuned one, and the ceiling held hard (_hold_ceiling). OFF in the game: round 2's track F built and
## measured them (notes_r2_figure.md) but they still break seven of the figure's mapping tests (the physics'
## knee give, drop, hang-back, pull-in and brace are cancelled when the pose sits at the ceiling, and the
## standing elbows fold under the upright rig's boom), so the game keeps round 1's pose until that is
## settled. Turned on for a trial by tools/graphics/stance_probe.gd and Game/dev/figure_view.gd
## (--seat=search --ceiling=1). The same for every board.
static var seat_from_search: bool = false
static var ceiling_hold: bool = false
## Round 2's F5 trial (off): the body anchored toward the physics' body point (_anchor_seat). --seat=anchored.
static var seat_anchored: bool = false
## The search's state: the true wind at the sail this tick (kt), the power share and its spring, the trunk
## found (eased), the last out it worked out, and its answer (board axes).
var _sail_wind_kt: float = 0.0
var _power_share: float = 0.0
var _power: Spring = Spring.new()
var _trunk_eased: Spring = Spring.new()
var _seat_last_out_m: float = 0.0
## What the legs allowed at the last trunk tried (m; negative: they reach the hips at no way out).
var _seat_legs_out_m: float = 0.0
## Whether this tick's seat came from the search (false: round 1's, or not seated).
var _search_used: bool = false
var _search_neck: Vector3 = Vector3.ZERO
var _search_hips: Vector3 = Vector3.ZERO
## The neck's place from the hips in the level frame and its velocity (_steady_torso), and the
## shoulder line's way (_update_chest_right).
var _neck_level: Vector3 = Vector3.UP
var _neck_velocity: Vector3 = Vector3.ZERO
var _chest_right: Vector3 = Vector3.ZERO
## The hand that led (the front hand) when the sailor last sailed straight: the one that goes onto
## the mast in a tack.
var _lead_side: int = RIGHT
## The hand that lets go while the rig flips (-1 when it is not flipping).
var _flip_free_side: int = -1
## How long the drawn rig's flip now under way takes (s; DrawnRig.flip_time_s(), set by WindsurferNode before
## each pose; 0 when it is not flipping), and when the flip began and how long it was then (the free hand's
## timing, round 2 F6).
var rig_flip_time_s: float = 0.0
var _flip_start_s: float = -1.0
var _flip_length_s: float = FREE_HAND_DEFAULT_FLIP_S
## The hanging harness loop's bottom and its velocity (board axes), the hands' opening, and the
## feet's share of being in the straps (the weight between the feet counts only there).
var _loop_velocity: Vector3 = Vector3.ZERO
var _hand_open: Array[Spring] = [Spring.new(), Spring.new()]
var _strap_share: Spring = Spring.new()
var _seat: Spring = Spring.new()
var _foot_tilt: Array[Spring] = [Spring.new(), Spring.new()]
## Each foot's sole tilted down to the rail in its strap (radians, the heel down), eased.
var _sole_tilt: Array[Spring] = [Spring.new(), Spring.new()]
## Each foot's wanted sole tilt this tick (set by _place_feet, read by _tilt_foot).
var _sole_tilt_wanted: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])


## A number that follows a target through a critically damped spring (VisualMath.spring_float).
class Spring:
	var value: float = 0.0
	var speed: float = 0.0

	## One step toward `target`; a negative dt puts it on the target. Returns the new value.
	func follow(target: float, omega: float, dt: float) -> float:
		if dt < 0.0:
			value = target
			speed = 0.0
		else:
			var next: Vector2 = VisualMath.spring_float(value, speed, target, omega, dt)
			value = next.x
			speed = next.y
		return value


func _init(height_m: float = 1.75) -> void:
	thigh_m = THIGH_RATIO * height_m
	shin_m = SHIN_RATIO * height_m
	ankle_height_m = ANKLE_RATIO * height_m
	foot_length_m = FOOT_RATIO * height_m
	upper_arm_m = UPPER_ARM_RATIO * height_m
	forearm_m = FOREARM_RATIO * height_m
	hand_m = HAND_RATIO * height_m
	torso_m = TORSO_RATIO * height_m
	shoulder_half_m = 0.5 * SHOULDER_WIDTH_RATIO * height_m
	hip_half_m = 0.5 * HIP_WIDTH_RATIO * height_m
	neck_m = NECK_RATIO * height_m


## The full reach of a leg (hip to ankle) and of an arm (shoulder to the middle of the fist).
func leg_length_m() -> float:
	return thigh_m + shin_m


func arm_length_m() -> float:
	return upper_arm_m + forearm_m + hand_m


## How far a knee is bent (degrees, 0 straight), as drawn.
func knee_bend_deg(side: int) -> float:
	return 180.0 - rad_to_deg((hips[side] - knees[side]).angle_to(ankles[side] - knees[side]))


## How far an elbow is bent (degrees, 0 straight), as drawn.
func elbow_bend_deg(side: int) -> float:
	return 180.0 - rad_to_deg((shoulders[side] - elbows[side]).angle_to(wrists[side] - elbows[side]))


## How far the trunk leans from upright (degrees): the line from the pelvis to the neck against
## the board's up.
func trunk_lean_deg() -> float:
	return rad_to_deg((neck - pelvis).angle_to(Vector3.UP))


## The body line against the deck (degrees, 90 = standing straight up): the line from between the
## feet to the neck, the angle the video measurements give (research/docs_and_tools.md, section 3:
## 53 to 65 degrees on the reaches of videos 07 and 08).
func body_line_deg() -> float:
	var line: Vector3 = neck - feet_centre
	return rad_to_deg(asin(clampf(line.normalized().y, -1.0, 1.0)))


## Every quantity this figure draws from the physics' body, by name, for the range table of a real
## sailing run (Game/dev/figure_motion.gd --ranges) and the tests (rule 12 of the graphics overhaul
## plan). The front foot is the one toward the bow.
func drawn_values() -> Dictionary[String, float]:
	var front: int = front_side()
	var back: int = 1 - front
	return {
		"knee_give_m": cues.knee_bend_m,
		"knee_front_deg": knee_bend_deg(front),
		"knee_back_deg": knee_bend_deg(back),
		"hang_back_share": cues.hang_back_share,
		"drop_m": cues.drop_m,
		"pulled_in_share": cues.pulled_in_share,
		"trunk_lean_deg": trunk_lean_deg(),
		"body_line_deg": body_line_deg(),
		"arm_extension": arm_extension,
		"arms_work": cues.arms_work,
		"arms_n": cues.arms_n,
		"harness_n": cues.harness_n,
		"elbow_front_deg": elbow_bend_deg(front),
		"elbow_back_deg": elbow_bend_deg(back),
		"elbow_out": elbow_out_weight(),
		"toes_press": cues.toes_press,
		"foot_front_pitch_deg": rad_to_deg(foot_pitch_rad[front]),
		"foot_back_pitch_deg": rad_to_deg(foot_pitch_rad[back]),
		"foot_front_roll_deg": rad_to_deg(foot_roll_rad[front]),
		"foot_back_roll_deg": rad_to_deg(foot_roll_rad[back]),
		"toe_bend_back_deg": rad_to_deg(toe_bend_rad[back]),
		"weight_back_foot": foot_weight[back],
		"toes_moment_eased": cues.toes_moment,
		"harness_sag_m": harness_sag_m,
		"tension_rate_n_s": cues.tension_rate_n_s,
		"line_twitch": cues.jolt,
		"air_time_s": cues.air_time_s,
		"brace_lee": cues.brace_lee,
		"brace_windward": cues.brace_windward,
		"brace_tip": cues.brace_tip,
		"brace_crouch_m": brace_crouch_m,
		"head_nod_deg": rad_to_deg(head_nod_rad),
		"airborne": cues.airborne,
		"air_tuck_m": air_tuck_m,
		"hooked": 1.0 if hooked else 0.0,
	}


## Where the chin and the tip of the nose are above the shoulder joints, as shares of the height
## (Winter 2009, figure 4.1: the chin at 0.870 H, the shoulder joints at 0.818 H; the nose's tip at
## about 0.914 H, the same figure's eye line 0.936 H less the nose's length): the boom sits between
## the two in the videos (research/stance_from_videos.md).
const CHIN_ABOVE_SHOULDERS_RATIO: float = 0.052
const NOSE_ABOVE_SHOULDERS_RATIO: float = 0.096


## The stance as the videos measure it (research/stance_from_videos.md, the brief's table of wave 3),
## read off this skeleton after solve(), with the rig as drawn: for the dev runner
## Game/dev/figure_stance.gd and the tests. Angles in degrees, the joint angles as the inside angle
## (180 = straight), lengths as shares of a leg, a torso, a forearm or the shoulders' width. "front"
## is the leg and arm toward the bow. Vertical means the water's (the board's level frame).
func stance_values() -> Dictionary[String, float]:
	var front: int = front_side()
	var back: int = 1 - front
	var leg_m: float = leg_length_m()
	var ankles_middle: Vector3 = 0.5 * (ankles[LEFT] + ankles[RIGHT])
	var hands_middle: Vector3 = 0.5 * (hands[LEFT] + hands[RIGHT])
	var hips_up: Vector3 = _to_level * (pelvis - ankles_middle)
	var mast: Vector3 = _to_level * grips.mast_dir
	var windward: float = windward_side()
	var head_up: Vector3 = (head - neck).normalized() if head.distance_to(neck) > 1e-4 else Vector3.UP
	var height_m: float = neck_m / NECK_RATIO
	var chin_y: float = (_to_level * (neck + head_up * (CHIN_ABOVE_SHOULDERS_RATIO * height_m))).y
	var nose_y: float = (_to_level * (neck + head_up * (NOSE_ABOVE_SHOULDERS_RATIO * height_m))).y
	var hands_y: float = (_to_level * hands_middle).y
	var line_end: Vector3 = 0.5 * (harness_line_ends[0] + harness_line_ends[1])
	var line: Vector3 = _to_level * (hook - line_end)
	return {
		"mast_rake_deg": rad_to_deg(atan2(mast.z, mast.y)),
		"mast_lean_deg": rad_to_deg(atan2(mast.x * windward, mast.y)),
		"boom_above_deck_m": hands_middle.y - feet_centre.y,
		"hip_height_legs": hips_up.y / leg_m,
		"hip_to_feet_legs": hips_up.length() / leg_m,
		"leg_line_deg": _rise_deg(hips[front] - ankles[front]),
		"thigh_front_deg": _rise_deg(hips[front] - knees[front]),
		"hip_angle_front_deg": rad_to_deg((neck - hips[front]).angle_to(knees[front] - hips[front])),
		"hip_angle_back_deg": rad_to_deg((neck - hips[back]).angle_to(knees[back] - hips[back])),
		"trunk_from_vertical_deg": rad_to_deg((_to_level * (neck - pelvis)).angle_to(Vector3.UP)),
		"knee_front_deg": 180.0 - knee_bend_deg(front),
		"knee_back_deg": 180.0 - knee_bend_deg(back),
		"elbow_front_deg": 180.0 - elbow_bend_deg(front),
		"elbow_back_deg": 180.0 - elbow_bend_deg(back),
		"hands_above_shoulders_torsos": (hands_y - (_to_level * neck).y) / torso_m,
		"boom_chin_to_nose": (hands_y - chin_y) / maxf(nose_y - chin_y, 1e-4),
		"hands_apart_shoulders": hands[LEFT].distance_to(hands[RIGHT]) / (2.0 * shoulder_half_m),
		"line_forearms": line.length() / forearm_m,
		"line_below_level_deg": rad_to_deg(asin(clampf(-line.normalized().y, -1.0, 1.0))) if line.length() > 1e-4 else 0.0,
		"feet_apart_legs": ankles[LEFT].distance_to(ankles[RIGHT]) / leg_m,
		"hands_from_feet_level_m": _level_distance(hands_middle, ankles_middle),
		"hips_from_hands_level_m": _level_distance(pelvis, hands_middle),
		"hips_below_hands_m": (_to_level * (hands_middle - pelvis)).y,
		"hook_from_boom_m": hook.distance_to(line_end),
		"hips_from_stance_target_m": pelvis.distance_to(_seated_target) if seat > 0.0 else 0.0,
		"seat": seat,
		"neck_from_its_target_m": neck.distance_to(_seated_neck_at) if seat > 0.0 else 0.0,
		"neck_to_hands_m": neck.distance_to(hands_middle),
		"comfortable_reach_m": _comfortable_reach_m(),
		"target_neck_to_hands_m": _seated_neck_at.distance_to(hands_middle),
		"front_leg_reach": hips[front].distance_to(ankles[front]) / leg_m,
		"back_leg_reach": hips[back].distance_to(ankles[back]) / leg_m,
		"target_front_leg_reach": (_seated_target + pelvis_basis.x * (hip_half_m * (1.0 if front == RIGHT else -1.0))).distance_to(ankles[front]) / leg_m,
	}


## The ceiling of round 2 (PLAN_ROUND2.md rule 6): how far the higher hand is above the eyes, along the
## water's vertical (m; at or below zero is right). The eyes are at the head's middle (Winter 2009, figure
## 4.1: the eye line at 0.936 H, the head's middle here at 0.818 + 0.115 = 0.933 H).
func hands_over_eyes_m() -> float:
	var eyes_y: float = (_to_level * head).y
	return maxf((_to_level * hands[LEFT]).y, (_to_level * hands[RIGHT]).y) - eyes_y


## The distance between two points seen from above (in the water's level frame), m.
func _level_distance(a: Vector3, b: Vector3) -> float:
	var d: Vector3 = _to_level * (a - b)
	return Vector2(d.x, d.z).length()


## How far a line rises above the water's level (degrees), from its lower end to its upper.
func _rise_deg(line: Vector3) -> float:
	var level: Vector3 = _to_level * line
	return rad_to_deg(asin(clampf(level.normalized().y, -1.0, 1.0))) if level.length() > 1e-5 else 0.0


## Where the hands really hold: the physics puts the grip on the boom's centre line, but a
## wishbone boom has two arms and the sailor holds the windward one, about 0.28 m to
## windward of that line. The figure sets this from the rig (RigVisuals.windward_arm_offset);
## zero without a rig. Board axes.
var grip_offset_body: Vector3 = Vector3.ZERO


## Poses the whole skeleton from the simulation. `boom_dir` is the boom's direction from the
## mast in the board's axes (a unit vector), as the rig is drawn; `mast_dir` the mast's (zero: the
## simulation's own); `rig_flipping` whether the drawn boom is swinging across (DrawnRig).
func solve(sim: WindsurferSim, boom_dir: Vector3, mast_dir: Vector3 = Vector3.ZERO, rig_flipping: bool = false) -> void:
	var dt: float = _time_step(sim)
	last_step_s = dt
	_last_dt = dt
	_to_level = DrawnRig.level_basis(sim.body.basis).transposed() * sim.body.basis
	if mast_dir == Vector3.ZERO:
		mast_dir = (sim.body.basis.transposed() * sim.rig.basis * sim.sail.mast_direction()).normalized()
	_update_facing(sim, boom_dir, dt)
	var body: SimRigidBody = sim.body
	var com: Vector3 = SimMath.to_body(body.basis, sim.sailor.position - body.origin_world())
	var stance: float = sim.stance
	_sail_wind_kt = sim.telemetry.tws_at_sail_kt
	# In a tack the sailor steps forward round the mast (the stance goes below zero).
	var tack: float = clampf(_tack.follow(clampf(-2.0 * stance, 0.0, 1.0), POSTURE_OMEGA, dt), 0.0, 1.0)
	# Carving a turn (a gybe, the start of a tack): the sailor bends the knees and sinks. The yaw
	# rate is felt over a third of a second: in the chop it jumps by 20 degrees a second from one
	# tick to the next, and the hips bobbed with it.
	var yaw_dps: float = _yaw_dps.follow(sim.telemetry.yaw_rate_dps, YAW_OMEGA, dt)
	var carve_dps: float = _carve_yaw_dps.follow(sim.telemetry.yaw_rate_dps, CARVE_OMEGA, dt)
	var carving: float = clampf((absf(carve_dps) - CARVE_START_DPS) / CARVE_FULL_DPS, 0.0, 1.0)
	var turning: float = maxf(maxf(tack, carving), 1.0 - absf(facing_side))
	# Hanging out in the harness: how far the body is out (0 standing, 1 fully hiked).
	var hike: float = clampf(_hike.follow(clampf(absf(sim.lean) * 1.2, 0.0, 1.0) * (1.0 - turning), POSTURE_OMEGA, dt), 0.0, 1.0)
	# What the physics' body says: the knees' give, the hang-back, the pull and who carries it, the
	# feet's press, the near falls, the air (FigureBodyCues).
	cues.read(sim, signf(_facing_target), hooked, dt)
	arm_extension = _arm_extension(hike)

	if tack < 0.05 and absf(facing_side) >= 1.0:
		_lead_side = front_side()
	_place_feet(sim, stance, turning, dt)
	_update_hooked(sim, tack, rig_flipping)
	# Hooked in, in the footstraps and leaning out, the body hangs in the harness (the stance that follows
	# the boom, from standing tall under a high boom to sitting low under a low one): a posture it settles
	# into over a second or two (SEAT_OMEGA), not a share that follows every swing of the
	# lean (blending two poses half a metre apart by it shook the hips: figure_motion, wave 3), and leaves at
	# once in a turn. Not hooked in (slow, or the hands carrying the pull) the body stands as before.
	var seat_wanted: float = _strap_share.value * (1.0 if hooked else 0.0)
	_hang_share = clampf(_hang.follow(smoothstep(SEAT_LEAN_FROM, SEAT_LEAN_FULL, absf(sim.lean)), SEAT_OMEGA, dt), 0.0, 1.0)
	seat = minf(clampf(_seat.follow(seat_wanted, SEAT_OMEGA, dt), 0.0, 1.0), 1.0 - turning)
	_place_hands(sim, boom_dir, mast_dir, tack, carving, rig_flipping, com, dt)
	_update_chest_right(dt)
	_wanted_hips_at = _wanted_hips(sim, com, turning)
	_place_pelvis(_wanted_hips_at, hike)
	_steady_pelvis(dt)
	_keep_in_reach(hike)
	_hold_hips_limit(dt)
	_place_torso(hike)
	_steady_torso(hike, dt)
	_hold_ceiling(hike, dt)
	pelvis_offset_m = pelvis.distance_to(com - Vector3.UP * HIPS_BELOW_COM_M)
	_place_arms(dt)
	_place_legs(dt)
	_place_head(yaw_dps, dt)
	_place_harness(sim, dt)


## Where the hips want to be before the limbs' reach is checked: at the hip joints under the
## simulation's centre of mass, no lower than HIPS_MIN_HEIGHT_M above the deck (a body of fixed size
## hanging lower could not reach the boom), crouched in a manoeuvre, near a fall and in the air.
## The centre of mass already holds the physics' knee give (knee_bend_m), hang-back and drop; they are
## not added again: the hips start where the posture puts them without the give (no lower than the
## minimum height, which a share of the drop lowers), and the give is then taken off in the vertical,
## where the physics' legs spring acts. Where the minimum height holds the hips up (hiked out at
## speed) the centre of mass's own up and down did not reach the figure before; now it does. A brace
## and the tuck in the air sink the hips toward the feet (straight down would only slide them round a
## straight front leg, and the knees would not bend).
func _wanted_hips(sim: WindsurferSim, com: Vector3, turning: float) -> Vector3:
	var knee_give: float = cues.knee_bend_m
	# Where the posture wants the hips, without the knees' give (the physics' centre of mass is the
	# posture less the give).
	var posture: Vector3 = com - Vector3.UP * (HIPS_BELOW_COM_M - knee_give)
	var lowest_y: float = sim.feet_body.y + HIPS_MIN_HEIGHT_M - DROP_SHARE * cues.drop_m
	# Standing too the stance follows the boom (repair round 1: after a gybe's flip the body squatted with
	# the hands over the head): out of a turn the hips stand tall enough that the shoulders are no more than
	# STAND_HANDS_ABOVE_SHOULDERS_MAX_M under the hands, the trunk upright.
	var hands_y: float = 0.5 * (hand_targets[LEFT].y + hand_targets[RIGHT].y)
	var tall_y: float = hands_y - STAND_HANDS_ABOVE_SHOULDERS_MAX_M - torso_m
	# No taller than soft knees allow (a leg near straight swings its knee by centimetres for a millimetre
	# of the hips: the knees snapped standing slowly).
	tall_y = minf(tall_y, sim.feet_body.y + ankle_height_m + STAND_LEGS_HEIGHT_SHARE * leg_length_m())
	lowest_y = maxf(lowest_y, lerpf(lowest_y, tall_y, 1.0 - turning))
	posture.y = maxf(posture.y, lowest_y)
	brace_crouch_m = BRACE_CROUCH_M * maxf(maxf(cues.brace_lee, cues.brace_windward), cues.brace_tip)
	air_tuck_m = AIR_TUCK_M * cues.airborne
	var feet_middle: Vector3 = 0.5 * (ankles[LEFT] + ankles[RIGHT])
	var to_feet: Vector3 = feet_middle - posture
	to_feet = to_feet.normalized() if to_feet.length() > 0.1 else Vector3.DOWN
	var wanted: Vector3 = posture + to_feet * (brace_crouch_m + air_tuck_m)
	wanted.y -= knee_give + MANOEUVRE_CROUCH_M * turning
	# Round 3, G3: out of the mast and the sail, outside a tack (the tack is not reworked in round 3).
	if _tack.value < 0.05:
		wanted = _clear_of_mast(wanted, sim.sail_config.mast_foot_local)
	_search_used = false
	if seat <= 0.0:
		return wanted
	_seated_target = _seated_hips(posture, feet_middle)
	return wanted.lerp(_seated_target, seat)


## Round 3, G3: the trunk keeps out of the drawn mast. Through a gybe's flip and the second after it the mast
## stands or lies back over where the physics puts the body (the rake thrown back at the swap); the sailor
## makes room. Measured in the level frame at the hips' height and at the chest's (MAST_CLEAR_CHEST_M above),
## the hips go straight away from the mast until they are MAST_CLEAR_M from it in the horizontal (the trunk's
## capsule 0.15 m round the spine, the mast's 0.03, and room to bend toward the hands).
const MAST_CLEAR_M: float = 0.34
const MAST_CLEAR_CHEST_M: float = 0.45


func _clear_of_mast(hips: Vector3, mast_foot: Vector3) -> Vector3:
	var mast_level: Vector3 = (_to_level * grips.mast_dir).normalized()
	if mast_level.y < 0.3:
		return hips
	var at: Vector3 = _to_level * (hips - mast_foot)
	# Off the arriving sail first (late in a gybe's flip), then off the mast (which wins). The push comes and goes
	# at most CLOTH_PUSH_RATE_MS (it ended in one tick with the flip and the elbow jumped 11 cm).
	var cloth_push: Vector3 = Vector3.ZERO
	if CLOTH_CLEAR_ON and _gybe_flip_progress >= CLOTH_CLEAR_FROM:
		cloth_push = _clear_of_cloth(at, mast_level)
	_cloth_push_level = cloth_push if _last_dt < 0.0 else _cloth_push_level.move_toward(cloth_push, CLOTH_PUSH_RATE_MS * _last_dt)
	at += _cloth_push_level
	var push: Vector2 = Vector2.ZERO
	for rise_m: float in [0.0, MAST_CLEAR_CHEST_M]:
		var mast_point: Vector3 = mast_level * ((at.y + rise_m) / mast_level.y)
		var away: Vector2 = Vector2(at.x - mast_point.x, at.z - mast_point.z)
		var short_m: float = MAST_CLEAR_M - away.length()
		if short_m > push.length():
			push = (away.normalized() if away.length() > 1e-3 else Vector2(0.0, 1.0)) * short_m
	at += Vector3(push.x, 0.0, push.y)
	return mast_foot + _to_level.transposed() * at


## Round 3, G3: the trunk keeps to windward of the drawn sail. Where the hips (`at`, level frame, from the
## mast foot) lie over the sail's span (behind the mast along the boom, within the boom's length), they go
## across the sail's plane to the side away from the boom until they are CLOTH_CLEAR_M from it: at the gybe's
## catch the cloth came round onto the side he still stood on. Returns the push (level frame).
const CLOTH_CLEAR_M: float = 0.3
## Whether the hips are moved off the cloth (measured both ways in the clash probe: see notes_r3_gybe.md).
const CLOTH_CLEAR_ON: bool = true
## Only from this share of a gybe's flip on (the sail arriving on the new side; earlier it made 12 kt worse).
const CLOTH_CLEAR_FROM: float = 0.5
## The span counted reaches this far ahead of the mast along the boom's line: a trunk against the luff, in
## the sail's plane, is through the cloth as well (gybe 18 kt starboard at the catch).
const CLOTH_LUFF_MARGIN_M: float = 0.3
# The share of the gybe's flip gone (0 to 1; -1 outside a gybe's flip), set by _place_hands.
var _gybe_flip_progress: float = -1.0
## The hips' push off the sail moves at most this fast (m/s; 1.3 cm a tick at 60 Hz). ESTIMATE.
const CLOTH_PUSH_RATE_MS: float = 0.8
# The push off the sail now (level frame, m).
var _cloth_push_level: Vector3 = Vector3.ZERO


func _clear_of_cloth(at: Vector3, mast_level: Vector3) -> Vector3:
	var boom_level: Vector3 = (_to_level * grips.boom_dir).normalized()
	var normal: Vector3 = mast_level.cross(boom_level)
	normal.y = 0.0
	if normal.length() < 1e-3:
		return Vector3.ZERO
	normal = normal.normalized()
	if normal.x * boom_level.x > 0.0:
		normal = -normal
	var worst: float = 0.0
	for rise_m: float in [0.0, MAST_CLEAR_CHEST_M]:
		var point: Vector3 = at + Vector3.UP * rise_m
		var on_mast: Vector3 = mast_level * (point.y / mast_level.y)
		var along: float = (point - on_mast).dot(boom_level)
		if along <= -CLOTH_LUFF_MARGIN_M or along > grips.boom_m:
			continue
		var side_m: float = (point - on_mast).dot(normal)
		worst = maxf(worst, CLOTH_CLEAR_M - side_m)
	return normal * worst


## The hips of the stance hanging in the harness (SEAT_*), built from the boom: the shoulders where
## _seated_neck() puts them (a long arm's reach from the hands, the hands a little above the shoulder line),
## and the hips the joint of a chain from the middle of the ankles (the legs, nearly straight) up to those
## shoulders (the trunk). When the shoulders are as far from the feet as the legs and the trunk together the
## body is one straight line (a high boom); nearer, the chain breaks downward at the hips and the sailor
## sits (a low boom). Out from the boom toward where the physics has the body (`toward`: the hang-back aft,
## the lean out to windward). The physics' body moves it as it moved the standing hips: the knees' give and
## a share of the one-body drop lower the shoulders and with them the whole body (_seated_neck), a brace and
## the tuck in the air bring the hips toward the feet. The legs' reach is checked afterwards (_place_pelvis).
func _seated_hips(toward: Vector3, feet_middle: Vector3) -> Vector3:
	var hands_middle: Vector3 = 0.5 * (hand_targets[LEFT] + hand_targets[RIGHT])
	# The way out from the boom, felt over a third of a second: it comes from the physics' centre of mass,
	# which alternates by centimetres from one tick to the next at speed (FQ6), and the shoulders followed it.
	# The drop and (below) the knees' give, felt as the legs move (POSTURE_OMEGA): the physics' give alternates
	# by 4 to 5 cm from one tick to the next at speed (FQ6), and unfiltered it shook the whole body.
	_stance_sink_m = _sink.follow(DROP_SHARE * cues.drop_m, POSTURE_OMEGA, _last_dt)
	var away_now: Vector3 = _away_from_hands(toward, hands_middle)
	if seat_from_search:
		# Round 2: the body hangs out from the boom partly toward where it can stand on both legs (out to
		# windward of the feet's middle): toward the physics' body alone the hips sat over the back foot when
		# the boom was aft (24 kt: the hands 0.56 m behind the front foot) and the front leg could not reach.
		var balanced: Vector3 = _away_from_hands(feet_middle + _to_level.transposed() * Vector3(windward_side() * AWAY_OUT_OF_FEET_M, 0.0, 0.0), hands_middle)
		away_now = away_now.lerp(balanced, AWAY_BALANCE_SHARE).normalized()
	if _last_dt < 0.0 or _away_level.length() < 0.5:
		_away_level = away_now
	else:
		_away_level = _away_level.lerp(away_now, 1.0 - exp(-AWAY_OMEGA * _last_dt)).normalized()
	var neck_at: Vector3
	var hips_at: Vector3
	if seat_anchored:
		_search_used = _anchor_seat(hands_middle, toward)
	else:
		_search_used = seat_from_search and _search_seat(hands_middle, _away_level)
	if _search_used:
		neck_at = _search_neck
		hips_at = _search_hips
	else:
		# Round 1's seat: the search's legs cannot reach the hips under any trunk (off the plane the boom
		# stands about 1.5 m over the deck, nearly over the feet), so the body stands as round 1 stood it, and
		# the ceiling (_hold_ceiling) still holds.
		neck_at = _seated_neck(hands_middle, _away_level)
		var down: Vector3 = _to_level.transposed() * Vector3.DOWN
		# The chain stands on the front leg (nearly straight, the one the sailor stands on): from its ankle,
		# moved by the hip joint's offset from the middle of the hips, to the shoulders.
		var front: int = front_side()
		var hip_offset: Vector3 = _flat_pelvis_basis().x * (hip_half_m * (1.0 if front == RIGHT else -1.0))
		hips_at = solve_two_bone(ankles[front] - hip_offset, neck_at, SEAT_LEGS_REACH_SHARE * leg_length_m(), torso_m, down)[0]
		# Standing tall (the shoulders as far as the straight body reaches) the hips stand on both legs at
		# once: the front leg at SEAT_LEGS_REACH_SHARE, the back leg a little softer
		# (SEAT_BACK_LEG_REACH_SHARE). Blended in as the chain straightens (no switch from one tick to the
		# next: it shook the hips).
		var straight: float = smoothstep(torso_m - SEAT_STRAIGHTENING_M, torso_m, hips_at.distance_to(neck_at))
		if straight > 0.0:
			var both: Vector3 = _hips_on_both_legs(neck_at, hip_offset, front)
			if both.is_finite():
				hips_at = hips_at.lerp(both, straight)
	hips_at = _hips_on_the_lines(hips_at)
	_seated_neck_at = _neck_within_trunk(neck_at, hips_at, hands_middle)
	# The knees' give (eased) sinks the hips on the legs: the physics' legs spring, the knees bend with it.
	_give_eased_m = _give.follow(cues.knee_bend_m, POSTURE_OMEGA, _last_dt)
	hips_at -= _to_level.transposed() * Vector3.UP * _give_eased_m
	var to_feet: Vector3 = feet_middle - hips_at
	to_feet = to_feet.normalized() if to_feet.length() > 0.1 else Vector3.DOWN
	return hips_at + to_feet * (brace_crouch_m + air_tuck_m)


## The seat worked out from the boom (round 2, F1), in the level frame, a small search each tick:
## 1. The ceiling: the shoulders hang so far under the hands that the hands sit between the chin and the
##    nose (SEAT_RISE_*), and never higher than CEILING_MARGIN_M under the eyes.
## 2. The power (the true wind at the sail, eased: _power_share) sets how upright the trunk is: TRUNK_LIGHT_DEG
##    lightly powered, TRUNK_FULL_DEG fully powered (the videos: the sailor compacts as the power rises).
## 3. With that trunk, the shoulders go out from the boom as far as the arms (SEAT_ARM_REACH_SHARE of the
##    comfortable reach) and both legs (the front at SEAT_LEGS_REACH_SHARE, the back at
##    SEAT_BACK_LEG_REACH_SHARE of a leg) allow: the hips hang from the shoulders a trunk's length down the
##    trunk's line, so "out" is one number solved in closed form for each limb (the smallest wins).
## If the arms would then bend tighter than SEAT_ARM_MIN_SHARE, that trunk cannot be had on this boom: the
## search tries a trunk leaned TRUNK_STEP_DEG further, up to TRUNK_MAX_DEG, and then halves the last step
## (SEARCH_HALVINGS) so the trunk it finds moves smoothly with the boom. The trunk found is eased
## (TRUNK_OMEGA). Nothing is tuned at one rig position: a lower boom (the rake mended) gives a lower seat
## and longer arms by itself.
func _search_seat(hands_middle: Vector3, away_level: Vector3) -> bool:
	var dt: float = _last_dt
	var power_wanted: float = smoothstep(POWER_LIGHT_KT, POWER_FULL_KT, _sail_wind_kt)
	_power_share = clampf(_power.follow(power_wanted, POWER_OMEGA, dt), 0.0, 1.0)
	var wanted_deg: float = lerpf(TRUNK_LIGHT_DEG, TRUNK_FULL_DEG, _power_share)
	var trunk_deg: float = wanted_deg
	if _seat_out_m(hands_middle, away_level, trunk_deg) < 0.0:
		var low: float = trunk_deg
		var high: float = trunk_deg
		var found: bool = false
		# If no trunk keeps the arms open, the one that lets the shoulders furthest out (the arms longest).
		var best_deg: float = trunk_deg
		var best_out_m: float = _seat_last_out_m
		while high < TRUNK_MAX_DEG:
			low = high
			high = minf(high + TRUNK_STEP_DEG, TRUNK_MAX_DEG)
			if _seat_out_m(hands_middle, away_level, high) >= 0.0:
				found = true
				break
			if _seat_last_out_m > best_out_m:
				best_out_m = _seat_last_out_m
				best_deg = high
		if found:
			for halving: int in SEARCH_HALVINGS:
				var middle: float = 0.5 * (low + high)
				if _seat_out_m(hands_middle, away_level, middle) >= 0.0:
					high = middle
				else:
					low = middle
			trunk_deg = high
		else:
			trunk_deg = best_deg
	if dt < 0.0 or _trunk_eased.value <= 0.0:
		_trunk_eased.value = trunk_deg
		_trunk_eased.speed = 0.0
	var eased_deg: float = _trunk_eased.follow(trunk_deg, TRUNK_OMEGA, dt)
	var out_m: float = _seat_out_m(hands_middle, away_level, eased_deg)
	if out_m < 0.0:
		# Not even the most leaned trunk keeps the arms open: the arms bend as far as they must.
		out_m = _seat_last_out_m
	if _seat_legs_out_m < 0.0:
		return false
	_place_search_result(hands_middle, away_level, eased_deg, out_m)
	return true


## How far out from the boom (level, m) the shoulders can go with the trunk `trunk_deg` from the vertical
## (the smallest of what the arms and the two legs allow), or -1 if the arms would bend tighter than
## SEAT_ARM_MIN_SHARE of their length for it. Also keeps that answer's out even when it is too tight
## (_seat_last_out_m), for the fallback.
func _seat_out_m(hands_middle: Vector3, away: Vector3, trunk_deg: float) -> float:
	var hands_level: Vector3 = _to_level * hands_middle
	var rise_m: float = _seat_rise_m(trunk_deg)
	var t: float = deg_to_rad(trunk_deg)
	var up_the_back: Vector3 = away * sin(t) + Vector3.UP * cos(t)
	# The hips when out = 0: under the hands by the rise, down the trunk's line by a trunk.
	var hips_at_zero: Vector3 = hands_level - Vector3.UP * rise_m - up_the_back * torso_m
	var reach_m: float = SEAT_ARM_REACH_SHARE * _comfortable_reach_m()
	var out_m: float = sqrt(maxf(reach_m * reach_m - rise_m * rise_m, 0.0))
	var front: int = front_side()
	var hip_offset: Vector3 = _to_level * (_flat_pelvis_basis().x * (hip_half_m * (1.0 if front == RIGHT else -1.0)))
	var legs_out_m: float = minf(_out_for_leg(hips_at_zero, away, _to_level * ankles[front] - hip_offset, SEAT_LEGS_REACH_SHARE * leg_length_m()),
		_out_for_leg(hips_at_zero, away, _to_level * ankles[1 - front] + hip_offset, SEAT_BACK_LEG_REACH_SHARE * leg_length_m()))
	_seat_legs_out_m = legs_out_m
	out_m = minf(out_m, legs_out_m)
	_seat_last_out_m = maxf(out_m, 0.0)
	var min_reach_m: float = SEAT_ARM_MIN_SHARE * arm_length_m()
	var min_out_m: float = sqrt(maxf(min_reach_m * min_reach_m - rise_m * rise_m, 0.0))
	return out_m if out_m >= min_out_m else -1.0


## F5 trial: the body leans out from the feet toward the physics' body point (`toward`, board axes) as one
## nearly straight line (the legs at SEAT_LEGS_REACH_SHARE, the trunk ANCHOR_TRUNK_UPRIGHT_DEG more upright),
## as far as the arms reach the hands (ANCHOR_ARM_SHARE of the comfortable reach) and the eyes stay over the
## higher hand: the largest lean that keeps both, found by halving. False if even standing straight the arms do
## not reach (then round 1's seat).
const ANCHOR_TRUNK_UPRIGHT_DEG: float = 5.0
const ANCHOR_ARM_SHARE: float = 0.97
const ANCHOR_MAX_LEAN_DEG: float = 70.0
const ANCHOR_HALVINGS: int = 10
## The eyes this far over the higher hand in the plan (m): the springs, the knees' give and the lines move the
## drawn body by a few centimetres from it (the first try, with none, drew the hands 1 to 5 cm over the eyes).
const ANCHOR_EYES_MARGIN_M: float = 0.07


func _anchor_seat(hands_middle: Vector3, toward: Vector3) -> bool:
	var front: int = front_side()
	var hip_offset: Vector3 = _flat_pelvis_basis().x * (hip_half_m * (1.0 if front == RIGHT else -1.0))
	var root: Vector3 = _to_level * (ankles[front] - hip_offset)
	var aim: Vector3 = _to_level * toward - root
	aim.y = 0.0
	if aim.length() < 1e-3:
		aim = Vector3(windward_side(), 0.0, 0.0)
	aim = aim.normalized()
	var hands_level: Vector3 = _to_level * hands_middle
	var top_hand_y: float = maxf((_to_level * hand_targets[LEFT]).y, (_to_level * hand_targets[RIGHT]).y)
	var reach_m: float = ANCHOR_ARM_SHARE * _comfortable_reach_m()
	if not _anchor_fits(root, aim, 0.0, hands_level, top_hand_y, reach_m):
		return false
	var low: float = 0.0
	var high: float = ANCHOR_MAX_LEAN_DEG
	for halving: int in ANCHOR_HALVINGS:
		var middle: float = 0.5 * (low + high)
		if _anchor_fits(root, aim, middle, hands_level, top_hand_y, reach_m):
			low = middle
		else:
			high = middle
	var points: PackedVector3Array = _anchor_points(root, aim, low)
	_search_hips = _to_level.transposed() * points[0]
	_search_neck = _to_level.transposed() * points[1]
	return true


## The hips and the shoulders' middle (level frame) of the body leaning `lean_deg` from the vertical.
func _anchor_points(root: Vector3, aim: Vector3, lean_deg: float) -> PackedVector3Array:
	var t: float = deg_to_rad(lean_deg)
	var hips_at: Vector3 = root + (aim * sin(t) + Vector3.UP * cos(t)) * (SEAT_LEGS_REACH_SHARE * leg_length_m())
	var back: float = deg_to_rad(maxf(lean_deg - ANCHOR_TRUNK_UPRIGHT_DEG, 0.0))
	return PackedVector3Array([hips_at, hips_at + (aim * sin(back) + Vector3.UP * cos(back)) * torso_m])


## Whether that body's shoulders reach the hands and its eyes stay over the higher hand.
func _anchor_fits(root: Vector3, aim: Vector3, lean_deg: float, hands_level: Vector3, top_hand_y: float, reach_m: float) -> bool:
	var points: PackedVector3Array = _anchor_points(root, aim, lean_deg)
	var back_up: Vector3 = (points[1] - points[0]).normalized()
	var eyes_y: float = points[1].y + _head_up(back_up).y * neck_m
	return points[1].distance_to(hands_level) <= reach_m and eyes_y >= top_hand_y + ANCHOR_EYES_MARGIN_M


## For the probe and the tests: what limits the shoulders' way out for a trunk `trunk_deg` this tick, in m:
## [the arms, the front leg, the back leg, the arms' tightest bend].
func seat_limits(trunk_deg: float) -> PackedFloat64Array:
	var hands_middle: Vector3 = 0.5 * (hand_targets[LEFT] + hand_targets[RIGHT])
	var away: Vector3 = _away_level
	var hands_level: Vector3 = _to_level * hands_middle
	var rise_m: float = _seat_rise_m(trunk_deg)
	var t: float = deg_to_rad(trunk_deg)
	var hips_at_zero: Vector3 = hands_level - Vector3.UP * rise_m - (away * sin(t) + Vector3.UP * cos(t)) * torso_m
	var reach_m: float = SEAT_ARM_REACH_SHARE * _comfortable_reach_m()
	var front: int = front_side()
	var hip_offset: Vector3 = _to_level * (_flat_pelvis_basis().x * (hip_half_m * (1.0 if front == RIGHT else -1.0)))
	var min_reach_m: float = SEAT_ARM_MIN_SHARE * arm_length_m()
	return PackedFloat64Array([sqrt(maxf(reach_m * reach_m - rise_m * rise_m, 0.0)),
		_out_for_leg(hips_at_zero, away, _to_level * ankles[front] - hip_offset, SEAT_LEGS_REACH_SHARE * leg_length_m()),
		_out_for_leg(hips_at_zero, away, _to_level * ankles[1 - front] + hip_offset, SEAT_BACK_LEG_REACH_SHARE * leg_length_m()),
		sqrt(maxf(min_reach_m * min_reach_m - rise_m * rise_m, 0.0))])


## The furthest out (m along `away`) the hips at `hips_at_zero + away * out` can be with the hip joint
## within `reach_m` of its ankle root (the larger root of |q + away * out| = reach_m); -1 if never.
static func _out_for_leg(hips_at_zero: Vector3, away: Vector3, root: Vector3, reach_m: float) -> float:
	var q: Vector3 = hips_at_zero - root
	var along: float = q.dot(away)
	var square: float = along * along - q.length_squared() + reach_m * reach_m
	return -along + sqrt(square) if square >= 0.0 else -1.0


## The hands above the shoulder line (m) for a trunk `trunk_deg` from the vertical: between the chin and the
## nose by the power (SEAT_RISE_LIGHT_SHARE to SEAT_RISE_FULL_SHARE), the body's sink taken up by the arms,
## and never higher than CEILING_MARGIN_M under the eyes. The head leans half way between the trunk and the
## vertical (_place_head), so its heights above the shoulders shrink by the cosine of half the trunk.
func _seat_rise_m(trunk_deg: float) -> float:
	var height_m: float = neck_m / NECK_RATIO
	var head_cos: float = cos(deg_to_rad((1.0 - HEAD_UPRIGHT_SHARE) * trunk_deg))
	var share: float = lerpf(SEAT_RISE_LIGHT_SHARE, SEAT_RISE_FULL_SHARE, _power_share)
	var rise_m: float = lerpf(CHIN_ABOVE_SHOULDERS_RATIO, NOSE_ABOVE_SHOULDERS_RATIO, share) * height_m * head_cos
	return minf(rise_m + _stance_sink_m, neck_m * head_cos - CEILING_MARGIN_M) - _rise_correction_m


## The shoulders and the hips of the search's answer, in the board's axes.
func _place_search_result(hands_middle: Vector3, away: Vector3, trunk_deg: float, out_m: float) -> void:
	var hands_level: Vector3 = _to_level * hands_middle
	var t: float = deg_to_rad(trunk_deg)
	var up_the_back: Vector3 = away * sin(t) + Vector3.UP * cos(t)
	var neck_level: Vector3 = hands_level - Vector3.UP * _seat_rise_m(trunk_deg) + away * out_m
	_search_neck = _to_level.transposed() * neck_level
	_search_hips = _to_level.transposed() * (neck_level - up_the_back * torso_m)


## Hooked in the body hangs on the harness lines: the hook no further than LINE_HOOKED_MAX_M from the lines'
## middle on the boom (the loop's depth), so the hips come in toward the boom if the stance put them further
## (repair round 1: the loop ran 0.68 to 0.73 m; real loops hang about 0.3 to 0.45 m).
func _hips_on_the_lines(hips_at: Vector3) -> Vector3:
	if not hooked:
		return hips_at
	var lines_middle: Vector3 = grips.point_of(FigureHands.Hold.BOOM, _grip_m, front_side())
	var hook_at: Vector3 = hips_at + _flat_pelvis_basis() * hook_offset
	var to_lines: Vector3 = lines_middle - hook_at
	# Round 2 (F1's order: the arms' length before the loop's depth): the search lets the loop hang to the
	# top of the real range (LINE_SEARCH_MAX_M) before the lines pull the hips in and the arms bend.
	var loop_max_m: float = LINE_SEARCH_MAX_M if seat_from_search else LINE_HOOKED_MAX_M
	if to_lines.length() <= loop_max_m:
		return hips_at
	var pull: Vector3 = to_lines.normalized() * ((to_lines.length() - loop_max_m) * _hang_share)
	# Only as far as the legs still reach the straps (pulled beyond, the legs pulled the hips back every
	# tick and the body shook): the largest share of the pull that keeps both legs within their reach.
	if _legs_reach(hips_at + pull):
		return hips_at + pull
	var low: float = 0.0
	var high: float = 1.0
	for step: int in 6:
		var middle: float = 0.5 * (low + high)
		if _legs_reach(hips_at + pull * middle):
			low = middle
		else:
			high = middle
	return hips_at + pull * low


## Whether both legs reach their ankles from hips at `at` (the seated stance's reach of each leg).
func _legs_reach(at: Vector3) -> bool:
	var front: int = front_side()
	var right: Vector3 = _flat_pelvis_basis().x
	for side: int in 2:
		var hip: Vector3 = at + right * (hip_half_m * (1.0 if side == RIGHT else -1.0))
		var share: float = SEAT_FRONT_LEG_SHARE if side == front else SEAT_BACK_LEG_SHARE
		if hip.distance_to(ankles[side]) > share * leg_length_m():
			return false
	return true


## The shoulders where the trunk from these hips reaches them: if `neck_at` is further than a trunk's
## length from the hips, it comes in level toward the hands (the arms bend a little more), so the hands stay
## as far above the shoulder line as SEAT_HANDS_ABOVE_SHOULDERS_M says.
func _neck_within_trunk(neck_at: Vector3, hips_at: Vector3, hands_middle: Vector3) -> Vector3:
	var from_hips: Vector3 = _to_level * (neck_at - hips_at)
	if from_hips.length() <= torso_m:
		return neck_at
	var toward_hands: Vector3 = _to_level * (hands_middle - neck_at)
	toward_hands.y = 0.0
	var room_m: float = toward_hands.length()
	if room_m < 1e-4:
		return neck_at
	toward_hands /= room_m
	# The smaller root of |from_hips + toward_hands * t| = torso_m.
	var along: float = from_hips.dot(toward_hands)
	var square: float = along * along - from_hips.length_squared() + torso_m * torso_m
	var in_m: float = -along - sqrt(square) if square > 0.0 else -along
	return neck_at + _to_level.transposed() * toward_hands * clampf(in_m, 0.0, room_m)


## The hips where the front leg reaches at SEAT_LEGS_REACH_SHARE and the back leg at
## SEAT_BACK_LEG_REACH_SHARE of their length (the circle where those two spheres round the ankles meet,
## each moved by its hip joint's offset), at the point of that circle turned toward the shoulders
## (`neck_at`). INF when the two spheres do not meet.
func _hips_on_both_legs(neck_at: Vector3, front_offset: Vector3, front: int) -> Vector3:
	var front_root: Vector3 = ankles[front] - front_offset
	var back_root: Vector3 = ankles[1 - front] + front_offset
	var front_m: float = SEAT_LEGS_REACH_SHARE * leg_length_m()
	var back_m: float = SEAT_BACK_LEG_REACH_SHARE * leg_length_m()
	var between: Vector3 = back_root - front_root
	var d: float = between.length()
	if d < 1e-3 or d > front_m + back_m or d < absf(front_m - back_m):
		return Vector3.INF
	var axis: Vector3 = between / d
	var along: float = (front_m * front_m - back_m * back_m + d * d) / (2.0 * d)
	var radius: float = sqrt(maxf(front_m * front_m - along * along, 0.0))
	var centre: Vector3 = front_root + axis * along
	var toward: Vector3 = neck_at - centre
	toward -= axis * toward.dot(axis)
	if toward.length() < 1e-4:
		return Vector3.INF
	return centre + toward.normalized() * radius


## Where the seated stance wants the shoulders' middle (board axes): a comfortable arm's reach from the
## hands' middle (_comfortable_reach_m: the arms' length this tick, bent by their work, the pull-in, a
## brace), the hands SEAT_HANDS_ABOVE_SHOULDERS_M above the shoulder line, out from the boom along
## `away_level` (level frame, horizontal).
## If the body standing straight on the straps cannot reach that far (the front leg and the trunk in one
## line, SEAT_BODY_REACH_SHARE of their length from the front ankle), the shoulders come in toward the
## boom at the same height and the arms bend a little: the hands stay by the face, never over the head.
func _seated_neck(hands_middle: Vector3, away_level: Vector3) -> Vector3:
	# A little inside the comfortable reach, so neither arm meets its limit and pulls the hips about
	# (each shoulder sits half the shoulders' width from this middle).
	var reach_m: float = SEAT_ARM_REACH_SHARE * _comfortable_reach_m()
	# Standing more upright off the plane (the rig upright, the boom nearly over the feet) the hands come up
	# to STAND_HANDS_ABOVE_SHOULDERS_MAX_M, so the arms are not folded tight against the chest.
	var rise_m: float = minf(lerpf(STAND_HANDS_ABOVE_SHOULDERS_MAX_M, SEAT_HANDS_ABOVE_SHOULDERS_M, _hang_share), 0.9 * reach_m)
	var out_m: float = sqrt(reach_m * reach_m - rise_m * rise_m)
	var level: Vector3 = _to_level * hands_middle - Vector3.UP * rise_m + away_level * out_m
	# The physics' body sinks with a share of the one-body drop: the whole body goes down with it, pivoting
	# out on its straight legs (lowering only the hips folded the knees of a straight leg by 10 degrees for
	# 2 cm), and the arms take up the rest. The knees' give bends the knees (_seated_hips).
	level.y -= _stance_sink_m
	var front: int = front_side()
	var feet_level: Vector3 = _to_level * (ankles[front] - _flat_pelvis_basis().x * (hip_half_m * (1.0 if front == RIGHT else -1.0)))
	var body_m: float = SEAT_BODY_REACH_SHARE * (SEAT_LEGS_REACH_SHARE * leg_length_m() + torso_m)
	var from_feet: Vector3 = level - feet_level
	if from_feet.length() > body_m:
		# Back along `away_level` until the shoulders are body_m from the feet: the smaller root of
		# |from_feet - away * t| = body_m.
		var along: float = from_feet.dot(away_level)
		var square: float = along * along - from_feet.length_squared() + body_m * body_m
		var back_m: float = along - sqrt(square) if square > 0.0 else along
		level -= away_level * clampf(back_m, 0.0, out_m)
	# Not folded tight against the chest (the rig upright off the plane, the boom nearly over the feet): if
	# the shoulders came in nearer the boom than SEAT_ARMS_MIN_OUT_M, they go down to where the straight body
	# reaches that far out, the hands rising at most to SEAT_HANDS_ABOVE_SHOULDERS_MAX_M.
	var hands_level: Vector3 = _to_level * hands_middle
	var out_now: Vector3 = level - hands_level
	out_now.y = 0.0
	if out_now.length() < SEAT_ARMS_MIN_OUT_M:
		var wanted: Vector3 = hands_level + away_level * SEAT_ARMS_MIN_OUT_M
		var flat: Vector2 = Vector2(wanted.x - feet_level.x, wanted.z - feet_level.z)
		var height_m: float = sqrt(maxf(body_m * body_m - flat.length_squared(), 0.0))
		var lowest_y: float = hands_level.y - SEAT_HANDS_ABOVE_SHOULDERS_MAX_M
		var y: float = clampf(feet_level.y + height_m, lowest_y, level.y)
		var share: float = (level.y - y) / maxf(level.y - lowest_y, 1e-4) if level.y > lowest_y else 0.0
		level = Vector3(lerpf(level.x, wanted.x, share), y, lerpf(level.z, wanted.z, share))
	# The arms' work, a pull-in or a brace shorten the comfortable reach: the shoulders come nearer the
	# boom by the same share wherever the body's reach put them (wave 1's mappings).
	var shorter: float = _comfortable_reach_m() / maxf(ARM_HIKED_SHARE * arm_length_m(), 1e-4)
	var from_hands: Vector3 = level - hands_level
	level = hands_level + Vector3(from_hands.x * shorter, from_hands.y, from_hands.z * shorter)
	return _to_level.transposed() * level


## Level and horizontal, the way from the hands' middle toward a point (the body hanging out from the
## boom); to windward when the point is right under the hands.
func _away_from_hands(point: Vector3, hands_middle: Vector3) -> Vector3:
	var away: Vector3 = _to_level * (point - hands_middle)
	away.y = 0.0
	# Leaned toward windward by a fixed amount, so the way cannot swing round when the point comes close
	# under the hands.
	away += Vector3(windward_side(), 0.0, 0.0) * SEAT_AWAY_WINDWARD_M
	return away.normalized() if away.length() > 1e-4 else Vector3(windward_side(), 0.0, 0.0)


## How long the arms are (0 bent as standing, 1 long as hanging in the harness): long hiked out
## (the hike, as before); less long when the hands carry the pull rather than the harness (the arms
## at work), unless the body hangs back from the boom on them (a body hanging its weight back on
## straight arms does not pull with bent ones: hang_back_m); locked long bracing against a catapult;
## bent when the sail has pulled the body in, and when it pulls itself in against a fall back to
## windward. Standing (no hike) the arms stay as bent as before: a longer reach there made the hips
## shake between the arms' and the legs' reach (HANG_BACK_ARMS_TRIED in notes_figure.md).
func _arm_extension(hike: float) -> float:
	var long_share: float = hike
	long_share *= 1.0 - ARMS_WORK_BEND * cues.arms_work * (1.0 - HANG_BACK_EASES * cues.hang_back_share)
	long_share = maxf(long_share, cues.brace_lee * hike)
	long_share *= (1.0 - cues.pulled_in_share) * (1.0 - BRACE_PULL_IN * cues.brace_windward)
	return clampf(long_share, 0.0, 1.0)


## The time since the last pose by the simulation's clock (0: posed again in the same tick, which
## changes nothing); -1 for the first pose and after a reset or a fall (a gap longer than half a
## second, or the clock gone back): everything is then put straight in place.
func _time_step(sim: WindsurferSim) -> float:
	var dt: float = sim.time_s - _last_time_s
	var first: bool = _last_time_s < 0.0 or dt < 0.0 or dt > 0.5
	_last_time_s = sim.time_s
	return -1.0 if first else dt


## Two-bone inverse kinematics: a limb from `root` toward `target` with a bone of length `a`
## on the root side and one of length `b` on the target side (a thigh and a shin, an upper
## arm and a forearm). The middle joint (the knee, the elbow) lies on the circle where a
## sphere of radius a round the root meets a sphere of radius b round the target; `pole`
## chooses the point on that circle: the joint goes the way `pole` points, as a knee goes
## the way the toes point. Out of reach, the limb points straight at the target and its end
## stops short; too close, it folds as far as it can. The bones never change length.
## Returns [the middle joint, where the end of the limb got to].
static func solve_two_bone(root: Vector3, target: Vector3, a: float, b: float, pole: Vector3) -> PackedVector3Array:
	var to_target: Vector3 = target - root
	var distance: float = to_target.length()
	var along: Vector3 = to_target / distance if distance > 1e-6 else Vector3.DOWN
	distance = clampf(distance, absf(a - b) + 1e-4, a + b - 1e-4)
	# The law of cosines: how far along the root-to-end line the middle joint is, and how
	# far out from that line.
	var x: float = (a * a - b * b + distance * distance) / (2.0 * distance)
	var h: float = sqrt(maxf(a * a - x * x, 0.0))
	var out: Vector3 = pole - along * pole.dot(along)
	if out.length() < 1e-4:
		# The pole points along the limb: any side will do, take one that is never parallel.
		var spare: Vector3 = Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.BACK
		out = spare - along * spare.dot(along)
	out = out.normalized()
	var middle: Vector3 = root + along * x + out * h
	var end: Vector3 = root + along * distance
	return PackedVector3Array([middle, end])


## Which side the body faces. The sailor faces the sail, which is on the side the boom
## points to; when the boom swings across (a tack or a gybe) the body turns round through
## facing the bow, starting and stopping gently (a spring that does not overshoot).
func _update_facing(sim: WindsurferSim, boom_dir: Vector3, dt: float) -> void:
	if absf(boom_dir.x) > BOOM_SIDE_THRESHOLD:
		_facing_target = signf(boom_dir.x)
	if dt < 0.0:
		# The first pose, or the simulation was reset: no turning, face the sail now.
		if absf(boom_dir.x) <= BOOM_SIDE_THRESHOLD:
			_facing_target = float(sim.sail.sail_side)
		facing_side = _facing_target
		_facing_speed = 0.0
		return
	var next: Vector2 = VisualMath.spring_float(facing_side, _facing_speed, _facing_target, TURN_OMEGA, dt)
	facing_side = clampf(next.x, -1.0, 1.0)
	_facing_speed = next.y
	if absf(facing_side - _facing_target) < 1e-3:
		facing_side = _facing_target
		_facing_speed = 0.0


## The way the body faces, horizontal: across the board toward the sail, or toward the bow
## half way round in a tack or a gybe.
func facing_dir() -> Vector3:
	return Vector3(facing_side, 0.0, -(1.0 - absf(facing_side))).normalized()


## The sailor's front side: the right foot and hand lead with the sail to port (starboard tack),
## the left ones with the sail to starboard.
func front_side() -> int:
	return RIGHT if _facing_target < 0.0 else LEFT


## The side of the board the sailor stands on, away from the sail: +1 starboard, -1 port.
func windward_side() -> float:
	return -signf(_facing_target)


## The feet. Planing (the simulation's stance in the straps, not in a turn) they stand in the
## windward footstraps of the board (BoardConfig: the back and the front strap), and stay there
## while the simulation moves the weight between them (the trim, the rider's own press: that is
## the hips and the knees, not a step). Otherwise they stand about the simulation's stance point,
## without the feet's press: the front foot ahead of it, the back foot behind it; the sailor's
## right foot is the front foot when the sail is to port (starboard tack), the left foot when it
## is to starboard. Half way round in a tack the feet stand side by side, so as the body turns the
## feet step round each other (FigureFeet: one step at a time, round the front of the mast).
func _place_feet(sim: WindsurferSim, stance: float, turning: float, dt: float) -> void:
	var board: BoardConfig = sim.board_config
	var has_straps: bool = board.back_strap_from_tail_m > 0.0 and board.front_strap_from_tail_m > 0.0
	if dt < 0.0:
		in_straps = false
	if in_straps:
		in_straps = stance > STRAPS_OUT_STANCE and turning < 0.5
	else:
		in_straps = has_straps and stance >= STRAPS_IN_STANCE and turning < 0.2
	# Where the simulation stands the feet, without the feet's press (the press is weight, not a
	# step), and out toward the windward rail with the lean.
	var standing: Vector3 = sim.mass_model.feet_position_body(stance, sim.lean, 0.0, 0.0)
	var centre: Vector3 = Vector3(standing.x, sim.feet_body.y, standing.z)
	var standing_share: float = clampf(stance, 0.0, 1.0)
	var front_m: float = lerpf(FRONT_FOOT_STANDING_M, FRONT_FOOT_STRAPS_M, standing_share)
	var back_m: float = lerpf(BACK_FOOT_STANDING_M, BACK_FOOT_STRAPS_M, standing_share)
	if stance < 0.0:
		front_m = lerpf(front_m, FOOT_TACK_M, -stance)
		back_m = lerpf(back_m, FOOT_TACK_M, -stance)
	var facing: Vector3 = facing_dir()
	# The sailor stands on the windward side, away from the sail.
	var windward: float = -signf(_facing_target)
	var half_length: float = 0.5 * board.length_m
	var wanted: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var wanted_dirs: PackedVector3Array = PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD])
	if straps == null:
		straps = FigureStraps.from_config(board)
	for side: int in 2:
		var sign_right: float = 1.0 if side == RIGHT else -1.0
		# +1 for the front foot, -1 for the back foot, in between while turning round.
		var frontness: float = -sign_right * facing_side
		_sole_tilt_wanted[side] = 0.0
		if in_straps:
			var front: bool = frontness > 0.0
			var place: Transform3D = strap_foot(windward, front)
			wanted[side] = place.origin
			wanted_dirs[side] = -place.basis.z
			_sole_tilt_wanted[side] = STRAP_SOLE_TILT_FRONT_RAD if front else STRAP_SOLE_TILT_BACK_RAD
		else:
			var along_m: float = frontness * (front_m if frontness > 0.0 else back_m)
			var across_m: float = sign_right * FEET_SIDE_BY_SIDE_M * (1.0 - absf(facing_side))
			var toes_forward: float = lerpf(BACK_TOES_FORWARD, FRONT_TOES_FORWARD, 0.5 * (frontness + 1.0))
			wanted[side] = centre + Vector3.FORWARD * along_m + Vector3.RIGHT * across_m
			wanted_dirs[side] = (facing + Vector3.FORWARD * toes_forward).normalized()
			# Round 3, G3: out of a tack no foot stands on the mast foot (after the gybe at 18 kt the front foot
			# stood there and the physics' mast went through the shin).
			if stance >= 0.0 and _tack.value < 0.05:
				wanted[side].z = maxf(wanted[side].z, _foot_aft_limit_z(sim.sail_config.mast_foot_local))
	feet.update(wanted, wanted_dirs, dt, sim.sail_config.mast_foot_local, front_side())
	_share_weight(dt)
	for side: int in 2:
		foot_dirs[side] = feet.dirs[side]
		_tilt_foot(side, windward, dt)
	feet_centre = 0.5 * (feet.ground[LEFT] + feet.ground[RIGHT])
	feet_centre.y = 0.5 * (feet.ground[LEFT].y + feet.ground[RIGHT].y) - 0.5 * (feet.lift[LEFT] + feet.lift[RIGHT])


## Where a foot stands in the windward footstrap (`windward` +1 starboard, -1 port; the front or the back
## strap), before its sole tilts: the origin on the pad under the ankle, -z where the toes point (through
## the strap, the front foot turned FRONT_FOOT_EXTRA_TURN_RAD further toward the bow), y up. The strap
## crosses the instep at STRAP_FROM_ANKLE_*_M from the ankle.
func strap_foot(windward: float, front: bool) -> Transform3D:
	var index: int = FigureStraps.index_of(windward, front)
	var toes: Vector3 = straps.foot_dirs[index]
	if front:
		# Further toward the bow (-z). The toes point inboard: to -x on the starboard side, where a turn
		# about +y by a negative angle takes them toward -z; to +x on the port side, a positive angle.
		toes = toes.rotated(Vector3.UP, -windward * FRONT_FOOT_EXTRA_TURN_RAD)
	var into_m: float = (STRAP_FROM_ANKLE_SHOE_M if wears_shoes else STRAP_FROM_ANKLE_BARE_M) * foot_length_m / (FOOT_RATIO * STRAP_FOOT_HEIGHT_M)
	var ground: Vector3 = straps.middles[index] - toes * into_m
	var right: Vector3 = toes.cross(Vector3.UP).normalized()
	return Transform3D(Basis(right, Vector3.UP, -toes), ground)


## The weight between the feet (foot_weight): in the footstraps where the physics' feet press between
## the straps (FigureBodyCues.back_foot_share: the trim press and the rider's back-foot press move
## it), elsewhere half on each; a foot in the air carries none.
func _share_weight(dt: float) -> void:
	var strap_share: float = clampf(_strap_share.follow(1.0 if in_straps else 0.0, POSTURE_OMEGA, dt), 0.0, 1.0)
	var back_share: float = lerpf(0.5, cues.back_foot_share, strap_share)
	var front: int = front_side()
	foot_weight[front] = 1.0 - back_share
	foot_weight[1 - front] = back_share
	for side: int in 2:
		if feet.is_stepping(side):
			foot_weight[1 - side] = 1.0
			foot_weight[side] = 0.0


## A foot pressing its toes or its heels (FigureBodyCues.toes_press): the foot turns about the edge
## that presses (the ball of the foot pressing the toes, the heel pressing the heels) toward the
## leeward rail, like the board it banks, by more on the foot that carries more weight. The turn is
## about the board's fore-and-aft axis; seen in the foot's own axes it is a pitch (the heel or the
## toes up) and a roll (the front foot, turned toward the bow, rolls onto an edge as well). The ankle
## rises with it (the legs reach for it), the toes stay flat on the deck as the heel lifts
## (toe_bend_rad). A foot in the air does not press. `windward` is the side the sailor stands on.
func _tilt_foot(side: int, windward: float, dt: float) -> void:
	var ground: Vector3 = feet.ground[side]
	var forward: Vector3 = feet.dirs[side]
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var press: float = cues.toes_press
	var wanted_tilt: float = press * (TOES_TILT_MAX_RAD if press > 0.0 else HEELS_TILT_MAX_RAD)
	wanted_tilt *= lerpf(FOOT_WEIGHT_LOW, FOOT_WEIGHT_HIGH, foot_weight[side])
	if feet.lift[side] > 0.0:
		wanted_tilt = 0.0
	# The toes point to leeward (-windward): pressing them lowers the foot's leeward side, a turn about
	# the board's aft axis by -leeward * tilt (a positive turn about +z lifts the starboard side). The
	# turn follows at FOOT_TILT_OMEGA, not in one tick: the foot goes flat as it lifts for a step and
	# presses again as it lands, and goes through flat when the sailor changes sides (the ankle moves
	# with the tilt, and a snapped ankle jolted the hips through the legs' reach).
	var wanted_turn: float = windward * clampf(wanted_tilt, -FOOT_TILT_MAX_RAD, FOOT_TILT_MAX_RAD)
	var turn_rad: float = clampf(_foot_tilt[side].follow(wanted_turn, FOOT_TILT_OMEGA, dt), -FOOT_TILT_MAX_RAD, FOOT_TILT_MAX_RAD)
	var turn: Vector3 = Vector3.BACK * turn_rad
	# In its footstrap the sole first lies on the deck rounding down to the rail: the heel down about the
	# ball of the foot (a turn about the foot's right axis lifts the toes, so about the ball it lowers the
	# heel). A foot in the air lies flat.
	var foot_m: float = foot_length_m
	var heel_down: float = _sole_tilt[side].follow(0.0 if feet.lift[side] > 0.0 else _sole_tilt_wanted[side], FOOT_TILT_OMEGA, dt)
	var ankle: Vector3 = ground + Vector3.UP * ankle_height_m
	if heel_down > 1e-5:
		var ball: Vector3 = ground + forward * (BALL_AHEAD_SHARE * foot_m)
		var sole_turn: Basis = Basis(right, heel_down)
		ground = ball + sole_turn * (ground - ball)
		ankle = ball + sole_turn * (ankle - ball)
	# In the foot's axes: + pitch = the heel up (a turn about its right axis lifts the toes, so minus);
	# + roll = its right edge up (a turn about its forward axis lowers the right edge, so minus).
	var press_pitch: float = -turn.dot(right)
	foot_pitch_rad[side] = press_pitch - heel_down
	foot_roll_rad[side] = -turn.dot(forward)
	# The toes stay flat on the pad: curled down as the heel drops to the rail about the ball, bent up at
	# the ball as the toes' press lifts the heel; pressing the heels lifts them with the foot.
	toe_bend_rad[side] = maxf(press_pitch, 0.0) - heel_down
	# The press's pivot: the pressing end of the foot (the ball or the heel) and its lower edge.
	var pivot: Vector3 = ground + forward * (BALL_AHEAD_SHARE * foot_m if press_pitch > 0.0 else -HEEL_BEHIND_SHARE * foot_m)
	pivot += right * (-0.5 * FOOT_WIDTH_M if foot_roll_rad[side] > 0.0 else 0.5 * FOOT_WIDTH_M)
	var tilted: Basis = Basis.IDENTITY
	if absf(turn_rad) > 1e-5:
		tilted = Basis(turn.normalized(), turn.length())
	foot_grounds[side] = pivot + tilted * (ground - pivot)
	ankles[side] = pivot + tilted * (ankle - pivot)


## A hand's orientation, for a body with fingers: y from the wrist to the middle of the fist (along
## the forearm), x along what it holds (the boom toward the clew, or the mast upward: the line the
## fingers close round, research/hands_grip.md: an overhand grip, the knuckles up, the thumb on
## top), z = x cross y (the back of the hand when it holds the boom from below the shoulder). A free
## hand: x along the shoulder line.
func hand_basis(side: int) -> Basis:
	var along_arm: Vector3 = hands[side] - wrists[side]
	var y: Vector3 = along_arm.normalized() if along_arm.length() > 1e-4 else Vector3.DOWN
	var grip_line: Vector3 = chest_basis.x
	match grips.holds[side]:
		FigureHands.Hold.BOOM:
			grip_line = grips.boom_dir
		FigureHands.Hold.MAST:
			grip_line = grips.mast_dir
	var x: Vector3 = grip_line - y * grip_line.dot(y)
	if x.length() < 1e-4:
		x = chest_basis.z.cross(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))


## A foot's orientation as drawn: x to its right, y up out of the sole, z toward the heel (so -z is
## where the toes point), turned by its pitch and roll.
func foot_basis(side: int) -> Basis:
	var forward: Vector3 = foot_dirs[side]
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var flat: Basis = Basis(right, Vector3.UP, -forward)
	var turn: Vector3 = -(right * foot_pitch_rad[side] + forward * foot_roll_rad[side])
	if turn.length() < 1e-6:
		return flat
	return Basis(turn.normalized(), turn.length()) * flat


## The hands (FigureHands). Sailing, the front hand (toward the mast; the right hand when the sail
## is to port) holds the boom FRONT_HAND_FROM_GRIP_M ahead of the harness lines and the back hand
## BACK_HAND_FROM_GRIP_M behind them, both a little toward where the body is. Carving a gybe the
## front hand moves up toward the mast. In a tack (`tack` 1) one hand holds the mast just below
## the boom and the other the boom near the mast, as a sailor does stepping round the front of the
## mast; the hand on the mast stays there until the tack is done. While the rig flips the back
## hand lets go (the other holds on near the mast), and afterwards takes the boom on the new side
## first, as the new front hand: the hands cross, as in a real gybe.
func _place_hands(sim: WindsurferSim, boom_dir: Vector3, mast_dir: Vector3, tack: float, carving: float,
		rig_flipping: bool, com: Vector3, dt: float) -> void:
	var sail: SailConfig = sim.sail_config
	grips.boom_dir = boom_dir
	grips.mast_dir = mast_dir
	grips.boom_m = sail.boom_m
	grips.boom_root = sail.mast_foot_local + mast_dir * sail.boom_height_m
	grips.arm_offset = grip_offset_body
	# A free hand waits in front of the chest, below the shoulders (where they were last tick).
	var forward: Vector3 = -chest_basis.z
	for side: int in 2:
		var sign_right: float = 1.0 if side == RIGHT else -1.0
		grips.free_places[side] = neck + forward * 0.3 + Vector3.DOWN * 0.3 + chest_basis.x * (sign_right * 0.15)
	# The hands go a little way along the boom toward the body (felt over a quarter of a second).
	_grip_m = sim.sailor_config.hand_grip_m
	var grip: Vector3 = grips.boom_root + boom_dir * sim.sailor_config.hand_grip_m
	var slide: float = _slide.follow(clampf((com - grip).dot(boom_dir), -HAND_SLIDE_MAX_M, HAND_SLIDE_MAX_M), HAND_SLIDE_OMEGA, dt)
	var grip_m: float = sim.sailor_config.hand_grip_m + slide
	var front_m: float = lerpf(grip_m - FRONT_HAND_FROM_GRIP_M, CARVE_FRONT_HAND_M, carving)
	var back_m: float = grip_m + BACK_HAND_FROM_GRIP_M
	var front: int = front_side()
	var back: int = 1 - front
	var wanted_holds: PackedInt32Array = PackedInt32Array([FigureHands.Hold.BOOM, FigureHands.Hold.BOOM])
	var wanted_along: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
	if tack > 0.3:
		# The hand that led before the tack goes onto the mast and stays there.
		var mast_hand: int = _lead_side
		for side: int in 2:
			if grips.holds[side] == FigureHands.Hold.MAST:
				mast_hand = side
		wanted_holds[mast_hand] = FigureHands.Hold.MAST
		wanted_along[mast_hand] = TACK_HAND_BELOW_BOOM_M
		wanted_along[1 - mast_hand] = TACK_BACK_HAND_ON_BOOM_M
	else:
		wanted_along[front] = front_m
		wanted_along[back] = back_m
	# The rig flipping: the hand that is not on the mast and not at the front lets go; the other
	# holds on where it is.
	if rig_flipping and dt >= 0.0:
		if _flip_free_side < 0:
			_flip_free_side = back
			for side: int in 2:
				if grips.holds[side] == FigureHands.Hold.MAST:
					_flip_free_side = 1 - side
			_flip_start_s = sim.time_s
			_flip_length_s = rig_flip_time_s if rig_flip_time_s > 0.05 else FREE_HAND_DEFAULT_FLIP_S
		var holding: int = 1 - _flip_free_side
		# Round 3, G3: in a gybe the free hand takes the new boom near the mast (GYBE_CATCH_ALONG_M), by the hand on
		# the mast, as in video 01; reaching far out along the arriving boom drew the trunk into the cloth.
		var catch_along: float = minf(wanted_along[_flip_free_side], GYBE_CATCH_ALONG_M) if tack <= 0.3 else wanted_along[_flip_free_side]
		if tack <= 0.3:
			_place_free_hand(_flip_free_side, catch_along, sim.time_s, _arriving_grip(sim, catch_along))
			_gybe_flip_progress = clampf((sim.time_s - _flip_start_s) / maxf(_flip_length_s, 0.05), 0.0, 1.0)
		else:
			_place_free_hand(_flip_free_side, catch_along, sim.time_s)
			_gybe_flip_progress = -1.0
		wanted_holds[_flip_free_side] = FigureHands.Hold.FREE
		if tack <= 0.3 and GYBE_HAND_ON_MAST:
			# Round 3, G3 (video 01): in a gybe's flip the holding hand carries the mast just below the boom,
			# on his side of it; a hand left on the swinging boom was carried round over the mast and pulled
			# the trunk through it.
			wanted_holds[holding] = FigureHands.Hold.MAST
			wanted_along[holding] = GYBE_MAST_HAND_BELOW_BOOM_M
		elif grips.holds[holding] == FigureHands.Hold.BOOM and not grips.is_reaching(holding):
			wanted_along[holding] = grips.along_m[holding]
	else:
		_flip_free_side = -1
		_gybe_flip_progress = -1.0
	var first: int = front
	if tack > 0.3:
		first = _lead_side
		for side: int in 2:
			if grips.holds[side] == FigureHands.Hold.MAST:
				first = 1 - side
	grips.update(wanted_holds, wanted_along, first, dt)
	for side: int in 2:
		hand_targets[side] = grips.positions[side] + _mast_grip_offset(side, mast_dir, dt)


## Round 3, G3: how far behind the mast foot a foot stands at least (board z), out of a tack: FOOT_AFT_OF_MAST_M,
## and, when the drawn mast lies back (after the gybe's flip, the physics' rake thrown back), far enough behind
## the mast at the knee's height (KNEE_CLEAR_HEIGHT_M) that the knee bent forward over the foot stays clear of
## it (FOOT_BEHIND_MAST_AT_KNEE_M: the knee up to 0.25 m ahead of the ankle, the thigh 8 cm round, the mast 3).
const KNEE_CLEAR_HEIGHT_M: float = 0.45
const FOOT_BEHIND_MAST_AT_KNEE_M: float = 0.42


func _foot_aft_limit_z(mast_foot: Vector3) -> float:
	var mast_dir: Vector3 = grips.mast_dir
	var limit_z: float = mast_foot.z + FOOT_AFT_OF_MAST_M
	if mast_dir.y > 0.3:
		limit_z = maxf(limit_z, mast_foot.z + mast_dir.z * KNEE_CLEAR_HEIGHT_M / mast_dir.y + FOOT_BEHIND_MAST_AT_KNEE_M)
	return limit_z


## Round 3, G3: in a gybe's flip the holding hand carries the mast this far below the boom (0.2 m, as a tack's, moved
## the elbow 11 cm in one tick as the hand went back to the boom at the catch: test_skinned_sailor).
const GYBE_MAST_HAND_BELOW_BOOM_M: float = 0.05
## Whether that hand goes onto the mast (measured both ways in the clash probe: see notes_r3_gybe.md).
const GYBE_HAND_ON_MAST: bool = true
## In a gybe the free hand takes the arriving boom this far from the mast (round 3, G3). ESTIMATE from video 01.
const GYBE_CATCH_ALONG_M: float = 0.35
## A hand on the mast closes round it: the wrist is this far from the mast's axis, on the body's side (a
## 50 mm mast and the hand round it; the wrist on the axis put the forearm through the tube). ESTIMATE.
const MAST_GRIP_OFF_AXIS_M: float = 0.07
## How fast the wrist moves off the axis and back as the hand takes or leaves the mast (share a second).
const MAST_GRIP_OFF_RATE: float = 6.0
# How far each hand is moved off the mast's axis now (0 to 1 of MAST_GRIP_OFF_AXIS_M).
var _mast_grip_share: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])


## The hand on the mast held off its axis toward the body (MAST_GRIP_OFF_AXIS_M, square to the mast, toward
## the neck), coming and going over a sixth of a second as the hand takes or leaves the mast (board axes).
func _mast_grip_offset(side: int, mast_dir: Vector3, dt: float) -> Vector3:
	var wanted: float = 1.0 if grips.holds[side] == FigureHands.Hold.MAST and _tack.value < 0.05 else 0.0
	_mast_grip_share[side] = wanted if dt < 0.0 else move_toward(_mast_grip_share[side], wanted, MAST_GRIP_OFF_RATE * dt)
	if _mast_grip_share[side] <= 0.0:
		return Vector3.ZERO
	var to_body: Vector3 = neck - grips.positions[side]
	to_body -= mast_dir * to_body.dot(mast_dir)
	if to_body.length() < 1e-3:
		return Vector3.ZERO
	return to_body.normalized() * MAST_GRIP_OFF_AXIS_M * _mast_grip_share[side]


## The free hand through the rig's flip (round 2 F6, after video 01's gybe at 12.6 to 15.0 s): it lets go and
## waits up at the chest, near the body (FREE_HAND_BELOW_NECK_M under the shoulders, FREE_HAND_FORWARD_M in front),
## not down at the hip; from FREE_HAND_REACH_FROM of the flip's time on it reaches for the boom on the new side
## as the boom comes round (`along_m` from the mast, where it will hold), and is there as the flip ends. Timed by
## the flip's own length (rig_flip_time_s at the flip's start) and the simulation's clock, so a flip of 0.6 s
## or 1.6 s and a gap of a few ticks give the same path.
const FREE_HAND_BELOW_NECK_M: float = 0.15
const FREE_HAND_FORWARD_M: float = 0.3
const FREE_HAND_ACROSS_M: float = 0.15
const FREE_HAND_REACH_FROM: float = 0.3
const FREE_HAND_DEFAULT_FLIP_S: float = 0.6


## Round 3, G3: where the boom will arrive at the end of a gybe's flip (the physics' boom, on the physics' mast:
## the drawn rig ends there), `along_m` from the mast, board axes. The free hand reaches for this fixed point,
## not for the whipping boom (chasing it near the mast moved the hand 8.9 cm in a tick).
func _arriving_grip(sim: WindsurferSim, along_m: float) -> Vector3:
	var rig_to_board: Basis = sim.body.basis.transposed() * sim.rig.basis
	var mast: Vector3 = (rig_to_board * sim.sail.mast_direction()).normalized()
	var boom: Vector3 = (rig_to_board * sim.sail.boom_direction_local).normalized()
	var root: Vector3 = sim.sail_config.mast_foot_local + mast * sim.sail_config.boom_height_m
	return root + boom * along_m + grips.arm_offset * grips.arm_share(along_m)


func _place_free_hand(side: int, along_m: float, time_s: float, arriving: Vector3 = Vector3.INF) -> void:
	var sign_right: float = 1.0 if side == RIGHT else -1.0
	# In front of the chest along the level (a crouched trunk's own "forward" points down and took the hand to the
	# hip).
	var forward_level: Vector3 = _to_level * -chest_basis.z
	forward_level.y = 0.0
	forward_level = forward_level.normalized() if forward_level.length() > 1e-3 else Vector3.FORWARD
	var chest: Vector3 = neck + _to_level.transposed() * (forward_level * FREE_HAND_FORWARD_M - Vector3.UP * FREE_HAND_BELOW_NECK_M) + chest_basis.x * (sign_right * FREE_HAND_ACROSS_M)
	var progress: float = clampf((time_s - _flip_start_s) / maxf(_flip_length_s, 0.05), 0.0, 1.0)
	var new_grip: Vector3 = arriving if arriving != Vector3.INF else grips.point_of(FigureHands.Hold.BOOM, along_m, side)
	grips.free_places[side] = chest.lerp(new_grip, smoothstep(FREE_HAND_REACH_FROM, 1.0, progress))


## The hips. They start at the simulation's centre of mass (a little below it, at the hip
## joints; at least HIPS_MIN_HEIGHT_M above the deck), and move only as far as fixed limbs
## need: the legs must reach the ankles and the torso and the arms the hands. Hanging out
## in the harness at speed the simulation puts the centre of mass about a metre out and
## only a third of a metre above the deck, further from the boom than a torso and two arms
## reach; the hips then end up about 0.3 m higher and 0.25 m further in (at 18 kt). That
## is the one place the figure leaves the simulation's numbers, so that the hands stay on
## the boom and the limbs keep their length; pelvis_offset_m says how far it went.
func _place_pelvis(wanted: Vector3, hike: float) -> void:
	pelvis = wanted
	_set_pelvis_axes()
	var hands_middle: Vector3 = 0.5 * (hand_targets[LEFT] + hand_targets[RIGHT])
	# A body that sinks on its knees (the physics' knee give, the drop, a brace, the tuck in the air)
	# while it hangs from the boom leans out further: the hips may go that much further from the
	# hands, up to UPPER_REACH_MAX_SHARE of the reach (else the arms held them up and the knees could
	# not work hiked out).
	var chain_m: float = torso_m + _comfortable_reach_m()
	var sink_m: float = maxf(cues.knee_bend_m, 0.0) + DROP_SHARE * cues.drop_m + brace_crouch_m + air_tuck_m
	var upper_reach: float = minf(UPPER_REACH_SHARE * chain_m + sink_m, UPPER_REACH_MAX_SHARE * chain_m)
	# The hips go to the nearest place within reach of both the hands and the feet: pulled
	# toward the hands, then back toward the feet, a few times over (each pull is small).
	for pass_index: int in REACH_ITERATIONS:
		var to_hands: Vector3 = hands_middle - pelvis
		if to_hands.length() > upper_reach:
			pelvis += to_hands.normalized() * (to_hands.length() - upper_reach)
		_keep_front_leg_long()
		_keep_legs_in_reach()
	# A last check arm by arm (the shoulders sit either side of the middle): if one still
	# cannot reach its hand, the hips move the rest of the way, one arm at a time.
	var arm_reach: float = ARM_REACH_SHARE * arm_length_m()
	for side: int in 2:
		_place_torso(hike)
		var arm: Vector3 = hand_targets[side] - shoulders[side]
		if arm.length() > arm_reach:
			pelvis += arm.normalized() * (arm.length() - arm_reach)
	# Never further than HIPS_OFFSET_MAX_M from the centre of mass: when the boom swings
	# across in a gybe the hands let go and reach for it (they stop short) rather than drag
	# the body after it.
	pelvis = wanted + (pelvis - wanted).limit_length(HIPS_OFFSET_MAX_M)
	_keep_legs_in_reach()


## Moves the hips so each hip joint is within reach of its ankle and the legs are not
## folded flat, one leg at a time.
func _keep_legs_in_reach() -> void:
	var leg_fold: float = 0.45 * leg_length_m()
	var front: int = front_side()
	for side: int in 2:
		# Seated, the front leg nearly straight and the back leg softer (SEAT_*_LEG_SHARE).
		var seated_share: float = SEAT_FRONT_LEG_SHARE if side == front else SEAT_BACK_LEG_SHARE
		var leg_reach: float = lerpf(LEG_REACH_SHARE, seated_share, seat) * leg_length_m()
		var leg: Vector3 = _hip_joint(side) - ankles[side]
		if leg.length() > leg_reach:
			pelvis -= _back_into_reach(leg, leg_reach)
		elif leg.length() < leg_fold:
			pelvis += leg.normalized() * (leg_fold - leg.length())


## Seated, the front leg stays long (SEAT_FRONT_LEG_MIN_SHARE): if the front hip joint is nearer its
## ankle, the hips move out, level and away from that ankle, by the seated share of what is missing. The
## arms' reach is checked after this (_place_pelvis) and may bring them back.
func _keep_front_leg_long() -> void:
	# The search (_search_seat) already gives the legs as much length as the arms leave them.
	if seat <= 0.0 or seat_from_search or seat_anchored:
		return
	var front: int = front_side()
	var leg: Vector3 = _to_level * (_hip_joint(front) - ankles[front])
	# Sinking on the knees (their give, a brace, the tuck in the air) the front leg bends too.
	var sink_m: float = maxf(cues.knee_bend_m, 0.0) + brace_crouch_m + air_tuck_m
	var wanted_m: float = SEAT_FRONT_LEG_MIN_SHARE * leg_length_m() - sink_m
	if leg.length() >= wanted_m or absf(leg.y) >= wanted_m:
		return
	var out: Vector2 = Vector2(leg.x, leg.z)
	if out.length() < 1e-3:
		out = Vector2(windward_side(), 0.0)
	var missing_m: float = sqrt(wanted_m * wanted_m - leg.y * leg.y) - out.length()
	var step: Vector2 = out.normalized() * (missing_m * seat)
	pelvis += _to_level.transposed() * Vector3(step.x, 0.0, step.y)


## How far a hip joint at `leg` from its ankle (board axes) must move back to be `reach_m` from it.
## Standing straight back toward the ankle; seated (seat), level toward it as far as that is enough, so
## the hips keep the height the seated stance gave them (straight toward the ankle they dropped, and the
## hands rose above the head again).
func _back_into_reach(leg: Vector3, reach_m: float) -> Vector3:
	var straight: Vector3 = leg.normalized() * (leg.length() - reach_m)
	if seat <= 0.0:
		return straight
	var level: Vector3 = _to_level * leg
	var height_m: float = level.y
	var level_out: Vector2 = Vector2(level.x, level.z)
	if absf(height_m) >= reach_m or level_out.length() < 1e-4:
		return straight
	var wanted_out_m: float = sqrt(reach_m * reach_m - height_m * height_m)
	var flat: Vector2 = level_out.normalized() * (level_out.length() - wanted_out_m)
	var level_move: Vector3 = _to_level.transposed() * Vector3(flat.x, 0.0, flat.y)
	# A steep leg (the hips high over the foot) needs a long level move for a little too much reach: then
	# straight back is the smaller change (the level one pulled the hips in by 15 cm in a few ticks and back).
	if level_move.length() > 2.0 * straight.length():
		return straight
	return straight.lerp(level_move, seat)


## The hips follow the place worked out above (_place_pelvis) like a body on springy legs: a
## critically damped spring (BODY_OMEGA) in the board's level frame (its heading, upright:
## DrawnRig.level_basis). When the board pitches, rolls and heaves in the chop the body does not
## follow it tick by tick: the legs give (the knees bend and stretch) and the upper body stays
## steadier than the board, as a sailor rides the chop on soft knees. The simulation's own
## movements of the body (the hike, the weight going back, its legs taking a wave over half a
## second) are slower than the spring and come through; the tick-to-tick jitter does not.
func _steady_pelvis(dt: float) -> void:
	var to_level: Basis = _to_level
	var target: Vector3 = to_level * pelvis
	if dt < 0.0:
		_pelvis_level = target
		_pelvis_velocity = Vector3.ZERO
	else:
		var state: PackedVector3Array = VisualMath.spring_vector(_pelvis_level, _pelvis_velocity, target, BODY_OMEGA, dt)
		_pelvis_level = state[0]
		_pelvis_velocity = state[1]
	pelvis = to_level.transposed() * _pelvis_level
	_set_pelvis_axes()


## After the spring: the legs must still reach the feet (fixed limbs); if not, the hips move the
## rest of the way, and the spring carries on from there. An arm that cannot reach its hand pulls
## the hips only part of the way each tick (ARM_PULL_SHARE): pulled all the way, the arms and the
## legs pulled the hips back and forth every tick when both were at their limit, and the body shook.
func _keep_in_reach(hike: float) -> void:
	var before: Vector3 = pelvis
	_keep_legs_in_reach()
	var arm_reach: float = ARM_REACH_SHARE * arm_length_m()
	for side: int in 2:
		_place_torso(hike)
		var arm: Vector3 = hand_targets[side] - shoulders[side]
		if arm.length() > arm_reach:
			# At most ARM_PULL_MAX_M a tick (an arm reaching for the swinging boom at a gybe's exit dragged
			# the hips 10 cm in one tick, repair round 1).
			pelvis += arm.normalized() * minf((arm.length() - arm_reach) * ARM_PULL_SHARE, ARM_PULL_MAX_M)
	_keep_legs_in_reach()
	var moved: Vector3 = _to_level * (pelvis - before)
	if moved.length_squared() > 1e-10:
		# The spring carries on from there, without its speed into the limit (else it pushed
		# against the leg's reach every tick and the hips shook).
		_pelvis_level = _to_level * pelvis
		var into_limit: Vector3 = -moved.normalized()
		_pelvis_velocity -= into_limit * maxf(_pelvis_velocity.dot(into_limit), 0.0)


## The hips stay within HIPS_OFFSET_MAX_M of where they were wanted (_wanted_hips) after the spring and the
## last reach checks too (repair round 1: in a gybe they went 0.85 m from the physics' centre of mass,
## dragged by an arm reaching for the swinging boom); the legs then still reach the feet.
func _hold_hips_limit(dt: float) -> void:
	var offset: Vector3 = pelvis - _wanted_hips_at
	if offset.length() <= HIPS_OFFSET_MAX_M or dt <= 0.0:
		return
	# Back toward the limit at a person's pace (snapped back at once, the hips jumped when the wanted place
	# moved, as the feet left the straps).
	var back_m: float = minf(offset.length() - HIPS_OFFSET_MAX_M, HIPS_HOLD_MS * dt)
	pelvis -= offset.normalized() * back_m
	_keep_legs_in_reach()
	_pelvis_level = _to_level * pelvis


## How far the shoulders stay from the hands: elbows bent standing, nearly straight hanging
## in the harness (arm_extension, from the physics' body: _arm_extension).
func _comfortable_reach_m() -> float:
	return lerpf(ARM_STANDING_SHARE, ARM_HIKED_SHARE, arm_extension) * arm_length_m()


## The pelvis turns with the feet: its right hip toward the sailor's right foot, opened a
## little toward the bow.
## The pelvis's axes before the tilt between the legs and the trunk (only the way the body faces): the
## stance's targets use these, not last tick's tilted ones (feeding the hips' own tilt back into where the
## hips go made them swing by 5 cm every three ticks, repair round 1).
func _flat_pelvis_basis() -> Basis:
	var facing: Vector3 = facing_dir()
	var forward: Vector3 = (facing + Vector3.FORWARD * 0.35 * absf(facing_side)).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	return Basis(right, Vector3.UP, right.cross(Vector3.UP))


func _set_pelvis_axes() -> void:
	var facing: Vector3 = facing_dir()
	var forward: Vector3 = (facing + Vector3.FORWARD * 0.35 * absf(facing_side)).normalized()
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	pelvis_basis = Basis(right, Vector3.UP, right.cross(Vector3.UP))


func _hip_joint(side: int) -> Vector3:
	var sign_right: float = 1.0 if side == RIGHT else -1.0
	return pelvis + pelvis_basis.x * (sign_right * hip_half_m)


## The torso, from the hips to the shoulders, solved like a limb: the "bones" are the torso
## and the arm's comfortable reach (elbows bent 90 degrees standing, nearly straight hanging
## in the harness), toward the point between the hands. The shoulders go up (the pole):
## standing that leans the body back a little against the pull, hanging out it points the
## torso at the boom. The shoulder line runs along the boom (shoulders square to it). The arms'
## length this tick (arm_extension) sets the second bone: bent arms bring the shoulders to the boom.
func _place_torso(hike: float) -> void:
	var hands_middle: Vector3 = 0.5 * (hand_targets[LEFT] + hand_targets[RIGHT])
	var chain: PackedVector3Array = solve_two_bone(pelvis, hands_middle, torso_m, _comfortable_reach_m(), Vector3.UP)
	neck = chain[0]
	if seat > 0.0:
		# Seated in the harness the trunk rises from the hips to where the shoulders reach the boom with
		# nearly straight arms and the hands by the face (_seated_neck), fairly upright, not along the line
		# from the hips to the hands (that line made the stiff plank). Where the hips sink (the knees' give,
		# a brace, the air) or the legs hold them in, the trunk leans a little more or less and the arms
		# keep their reach.
		var seated_neck: Vector3 = _seated_neck_at
		var seated_up: Vector3 = (seated_neck - pelvis).normalized() if seated_neck.distance_to(pelvis) > 1e-3 else Vector3.UP
		var up_the_back: Vector3 = (neck - pelvis).normalized().lerp(seated_up, seat)
		neck = pelvis + up_the_back.normalized() * torso_m
	_build_chest(hike)


## Which way the shoulder line runs (the sailor's right), once a tick: parallel to the line between
## the hands when the hands are where the body faces them (the chest leans a little sideways for
## it, as a body does, so both arms reach equally far), and across the way the body faces when they
## are not (crossed over in a gybe, one up on the mast in a tack). It turns smoothly: a shoulder
## line taken from the hands every tick flipped round whenever the hands crossed.
func _update_chest_right(dt: float) -> void:
	var body_right: Vector3 = facing_dir().cross(Vector3.UP).normalized()
	var wanted: Vector3 = body_right
	var across: Vector3 = hand_targets[RIGHT] - hand_targets[LEFT]
	if across.length() > 0.15:
		var along_hands: Vector3 = across.normalized()
		var share: float = smoothstep(0.1, 0.5, along_hands.dot(body_right))
		wanted = body_right.lerp(along_hands, share).normalized()
	if dt < 0.0 or _chest_right.length() < 0.5:
		_chest_right = wanted
	elif _chest_right.dot(wanted) < -0.5:
		# Nearly the other way round (the hands crossed over): turn round the vertical toward it at a person's
		# pace instead of in one tick.
		var flat_now: Vector3 = Vector3(_chest_right.x, 0.0, _chest_right.z)
		var flat_wanted: Vector3 = Vector3(wanted.x, 0.0, wanted.z)
		if flat_now.length() > 1e-3 and flat_wanted.length() > 1e-3:
			var angle: float = flat_now.signed_angle_to(flat_wanted, Vector3.UP)
			_chest_right = _chest_right.rotated(Vector3.UP, clampf(angle, -CHEST_TURN_RAD_S * dt, CHEST_TURN_RAD_S * dt)).normalized()
		else:
			_chest_right = wanted
	else:
		var turned: Vector3 = _chest_right.lerp(wanted, 1.0 - exp(-CHEST_OMEGA * dt))
		_chest_right = turned.normalized() if turned.length() > 1e-4 else wanted


## The chest on the neck (worked out by _place_torso or steadied by _steady_torso): the middle of
## the back, the chest's axes along the shoulder line, the shoulders, and the pelvis tilted half
## way between the legs and the torso.
func _build_chest(hike: float) -> void:
	# The middle of the back: half way up, the belly pushed toward the sail when hanging in
	# the harness (an arched back: the hips forward, the chest open and up).
	var spine_line: Vector3 = (neck - pelvis).normalized()
	var belly: Vector3 = facing_dir() - spine_line * facing_dir().dot(spine_line)
	spine = pelvis.lerp(neck, 0.5) + belly.normalized() * (SPINE_ARCH_M * hike)
	# The chest follows the upper half of the back.
	var right: Vector3 = _chest_right
	var up: Vector3 = (neck - spine) - right * (neck - spine).dot(right)
	up = up.normalized()
	right = (right - up * right.dot(up)).normalized()
	# The chest faces the way the body faces (z out of the back): the shoulder line comes from the
	# way the body faces, so it never turns the chest round (flipping it here when the torso leaned
	# far threw the shoulders from one side to the other in one tick).
	var back: Vector3 = right.cross(up)
	chest_basis = Basis(right, up, back)
	shoulders[RIGHT] = neck + right * shoulder_half_m
	shoulders[LEFT] = neck - right * shoulder_half_m
	# The pelvis tilts half way between the legs and the torso.
	var legs_up: Vector3 = (pelvis - 0.5 * (ankles[LEFT] + ankles[RIGHT])).normalized()
	var pelvis_up: Vector3 = (legs_up + (spine - pelvis).normalized()).normalized()
	var pelvis_right: Vector3 = pelvis_basis.x - pelvis_up * pelvis_basis.x.dot(pelvis_up)
	pelvis_right = pelvis_right.normalized()
	var pelvis_back: Vector3 = pelvis_right.cross(pelvis_up)
	pelvis_basis = Basis(pelvis_right, pelvis_up, pelvis_back)


## The upper body is steadied like the hips (_steady_pelvis): the neck's place from the hips follows
## through a spring in the board's level frame, so the chest does not whip about when the hands
## move with the rig (the rig flipping, the rake swung across at a tack). The torso keeps its length.
func _steady_torso(hike: float, dt: float) -> void:
	var target: Vector3 = _to_level * (neck - pelvis)
	if dt < 0.0:
		_neck_level = target
		_neck_velocity = Vector3.ZERO
	else:
		var state: PackedVector3Array = VisualMath.spring_vector(_neck_level, _neck_velocity, target, NECK_OMEGA, dt)
		_neck_level = state[0]
		_neck_velocity = state[1]
	var up_the_back: Vector3 = _to_level.transposed() * _neck_level
	if up_the_back.length() < 1e-4:
		up_the_back = Vector3.UP
	neck = pelvis + up_the_back.normalized() * torso_m
	_build_chest(hike)


## The ceiling, held hard (round 2, PLAN_ROUND2.md rule 6): after the springs and the reach checks, if a hand
## would be less than CEILING_HOLD_M under the eyes, the trunk turns up toward the vertical round the hips
## just far enough (the eyes rise, the arms bend a little more); if even an upright trunk is not enough (a
## deep crouch in a gybe), the hips rise too, as far as the legs reach. Every board, every tick, both ways of
## sailing; the search (_search_seat) aims CEILING_MARGIN_M under the eyes, so this only acts on what the
## springs and the manoeuvres add.
const CEILING_HOLD_M: float = 0.02
## How upright the head is held: the share of the way from the chest's up to the vertical (round 1: 0.5).
const HEAD_UPRIGHT_SHARE: float = 0.8
## The halvings of the turn toward upright and of the hips' rise.
const CEILING_HALVINGS: int = 6
## The correction of the search's rise: metres a second for each metre the eyes came out off its aim, and
## its range (m; positive lifts the shoulders).
const RISE_CORRECTION_GAIN: float = 2.0
const RISE_CORRECTION_MIN_M: float = -0.05
const RISE_CORRECTION_MAX_M: float = 0.2
var _rise_correction_m: float = 0.0
## The ceiling's turn toward upright (0 to 1) and the hips' rise (m), each eased at a person's pace.
const CEILING_TURN_PER_S: float = 3.0
const CEILING_RISE_MS: float = 0.15
## The hips rise for the ceiling only while both legs stay within this share of their length (knees about
## 150 degrees: a leg near straight swings its knee by centimetres for a millimetre of the hips).
const CEILING_LEG_SHARE: float = 0.97
var _ceiling_turn: float = 0.0
var _ceiling_rise_m: float = 0.0


func _hold_ceiling(hike: float, dt: float) -> void:
	if not ceiling_hold:
		return
	var hands_y: float = maxf((_to_level * hand_targets[LEFT]).y, (_to_level * hand_targets[RIGHT]).y)
	# The search's own aim is corrected by what came out (the springs, the knees' give, the arched back and
	# the higher hand move the eyes by a few centimetres from its plan): a slow, eased correction of the
	# hands' rise (RISE_CORRECTION_GAIN), so the search itself keeps CEILING_MARGIN_M under the eyes.
	var over_m: float = hands_y - _eyes_level_y(pelvis, neck - pelvis)
	if seat > 0.0 and _search_used and dt > 0.0:
		_rise_correction_m = clampf(_rise_correction_m + (over_m + CEILING_MARGIN_M) * RISE_CORRECTION_GAIN * dt, RISE_CORRECTION_MIN_M, RISE_CORRECTION_MAX_M)
	var limit_y: float = hands_y + CEILING_HOLD_M
	var level_up: Vector3 = _to_level.transposed() * Vector3.UP
	var back_now: Vector3 = (neck - pelvis).normalized()
	# What the ceiling needs this tick: a share of the turn toward upright, then a rise of the hips.
	var turn_wanted: float = 0.0
	var rise_wanted_m: float = 0.0
	if _eyes_level_y(pelvis, neck - pelvis) < limit_y:
		if _eyes_level_y(pelvis, level_up * torso_m) >= limit_y:
			var low: float = 0.0
			var high: float = 1.0
			for halving: int in CEILING_HALVINGS:
				var middle: float = 0.5 * (low + high)
				if _eyes_level_y(pelvis, back_now.lerp(level_up, middle).normalized() * torso_m) >= limit_y:
					high = middle
				else:
					low = middle
			turn_wanted = high
		else:
			# Upright is not enough: the hips rise by what is missing, as far as both legs reach.
			turn_wanted = 1.0
			var missing_m: float = limit_y - _eyes_level_y(pelvis, level_up * torso_m)
			var high_m: float = missing_m
			for halving: int in CEILING_HALVINGS:
				var middle_m: float = 0.5 * (rise_wanted_m + high_m)
				if _legs_reach_from(pelvis + level_up * middle_m, CEILING_LEG_SHARE):
					rise_wanted_m = middle_m
				else:
					high_m = middle_m
	# Eased at a person's pace (applied at once in a manoeuvre's quick moves the head jumped 8.6 cm and a knee
	# 5.6 cm in one tick through the gybe): the turn and the rise move at most CEILING_TURN_PER_S and
	# CEILING_RISE_MS. They lie over the springs' pose each tick and are not fed back into the springs.
	if dt < 0.0:
		_ceiling_turn = turn_wanted
		_ceiling_rise_m = rise_wanted_m
	else:
		_ceiling_turn = move_toward(_ceiling_turn, turn_wanted, CEILING_TURN_PER_S * dt)
		_ceiling_rise_m = move_toward(_ceiling_rise_m, rise_wanted_m, CEILING_RISE_MS * dt)
	if _ceiling_turn <= 0.0 and _ceiling_rise_m <= 0.0:
		return
	# The eased rise only as far as the legs reach this tick (the feet move in a gybe).
	# (Checked against the legs' full reach, not CEILING_LEG_SHARE: a step of the feet would else cut the rise
	# in one tick.)
	if _ceiling_rise_m > 0.0 and not _legs_reach_from(pelvis + level_up * _ceiling_rise_m, LEG_IK_MAX_SHARE):
		var reach_m: float = 0.0
		var high_m: float = _ceiling_rise_m
		for halving: int in CEILING_HALVINGS:
			var middle_m: float = 0.5 * (reach_m + high_m)
			if _legs_reach_from(pelvis + level_up * middle_m, LEG_IK_MAX_SHARE):
				reach_m = middle_m
			else:
				high_m = middle_m
		_ceiling_rise_m = reach_m
	pelvis += level_up * _ceiling_rise_m
	neck = pelvis + back_now.lerp(level_up, _ceiling_turn).normalized() * torso_m
	_build_chest(hike)


## The eyes' height in the level frame for a trunk `up_the_back` (the neck's place from the hips) on hips at
## `hips_at`, the head held as _place_head holds it.
func _eyes_level_y(hips_at: Vector3, up_the_back: Vector3) -> float:
	return (_to_level * (hips_at + up_the_back + _head_up(up_the_back.normalized()) * neck_m)).y


## The way up the neck: the head held nearly upright whatever the trunk does (the videos: "the head sits
## level, neck neutral, chin up", research/stance_from_videos.md), HEAD_UPRIGHT_SHARE of the way from the
## chest's up to the vertical (round 1 held it half way, and leaning back the eyes sank under the boom).
func _head_up(chest_up: Vector3) -> Vector3:
	var turned: Vector3 = chest_up.lerp(Vector3.UP, HEAD_UPRIGHT_SHARE)
	return turned.normalized() if turned.length() > 1e-4 else Vector3.UP


## Whether both hip joints of hips at `at` are within `share` of a leg from their ankles.
func _legs_reach_from(at: Vector3, share: float) -> bool:
	for side: int in 2:
		var hip: Vector3 = at + pelvis_basis.x * (hip_half_m * (1.0 if side == RIGHT else -1.0))
		if hip.distance_to(ankles[side]) > share * leg_length_m():
			return false
	return true


## A point on the spine: one smooth curve (a quadratic Bezier curve) from the pelvis (t = 0)
## through the middle of the back (spine, t = 0.5) to the point between the shoulders (neck,
## t = 1). The figure lays the torso's pieces along it.
func spine_point(t: float) -> Vector3:
	# The curve's control point, chosen so that the curve passes through `spine` half way.
	var control: Vector3 = 2.0 * spine - 0.5 * (pelvis + neck)
	var u: float = 1.0 - t
	return u * u * pelvis + 2.0 * u * t * control + t * t * neck


## The torso's orientation along the piece of the spine from `t_from` to `t_to`: up along
## that piece of the curve, the right side turned gradually from the hip line (pelvis_basis)
## at the bottom to the shoulder line (chest_basis) at the top. A real back twists over its
## whole length, not at one joint.
func spine_basis(t_from: float, t_to: float) -> Basis:
	var up: Vector3 = spine_point(t_to) - spine_point(t_from)
	if up.length() < 1e-5:
		up = chest_basis.y
	up = up.normalized()
	var t_middle: float = 0.5 * (t_from + t_to)
	var turned: Basis = Basis(Quaternion(pelvis_basis).slerp(Quaternion(chest_basis), t_middle))
	var right: Vector3 = turned.x - up * turned.x.dot(up)
	if right.length() < 1e-5:
		right = turned.z.cross(up)
	right = right.normalized()
	return Basis(right, up, right.cross(up))


## The arms: from each shoulder to its hand, the elbow pointing down and out: down when the harness
## carries the pull, further out when the hands carry it (FigureBodyCues.arms_work) or the body
## braces against being tipped off its feet. The elbow's way is kept square to the arm and turned
## smoothly from tick to tick (ELBOW_OMEGA), and kept from the last tick when the arm points along
## it: an elbow never flips over from one side of the arm to the other in one tick.
func _place_arms(dt: float) -> void:
	var out_weight: float = elbow_out_weight()
	for side: int in 2:
		var outward: Vector3 = (shoulders[side] - neck).normalized()
		var pole: Vector3 = Vector3.DOWN + outward * out_weight + chest_basis.z * 0.2
		var arm: Vector3 = hand_targets[side] - shoulders[side]
		arm = arm.normalized() if arm.length() > 1e-4 else Vector3.DOWN
		var out: Vector3 = pole - arm * pole.dot(arm)
		if out.length() < 0.3:
			out = _elbow_out[side] - arm * _elbow_out[side].dot(arm)
		if out.length() < 1e-4:
			out = chest_basis.z - arm * chest_basis.z.dot(arm)
		out = out.normalized()
		if dt >= 0.0:
			out = _elbow_out[side].lerp(out, 1.0 - exp(-ELBOW_OMEGA * dt))
			out = out - arm * out.dot(arm)
			out = out.normalized() if out.length() > 1e-4 else _elbow_out[side]
		if dt > 0.0:
			out = _limit_elbow_swing(side, arm, out, dt)
		_elbow_out[side] = out
		# Never quite straight (ARM_REACH_SHARE), a hand in the air a little less (REACHING_ARM_SHARE): the
		# elbow keeps a bend and its side, and a hand ending its reach does not jump onto an out-of-reach hold.
		var moving: bool = grips.holds[side] == FigureHands.Hold.FREE or grips.is_reaching(side)
		var reach_to: Vector3 = _within_arm_reach(side, hand_targets[side], REACHING_ARM_SHARE if moving else ARM_REACH_SHARE)
		var chain: PackedVector3Array = solve_two_bone(shoulders[side], reach_to, upper_arm_m, forearm_m + hand_m, out)
		elbows[side] = chain[0]
		hands[side] = chain[1]
		_elbow_from_shoulder[side] = elbows[side] - shoulders[side]
		wrists[side] = elbows[side] + (hands[side] - elbows[side]).normalized() * forearm_m
		# The hand opens as it lets go (or reaches for a new hold) and closes round what it holds.
		var open: float = 1.0 if grips.holds[side] == FigureHands.Hold.FREE or grips.is_reaching(side) else 0.0
		hand_open[side] = clampf(_hand_open[side].follow(open, HAND_OPEN_OMEGA, dt), 0.0, 1.0)


## The elbow swings round its arm at most ELBOW_SWING_MS (wave 3; wave 2's notes and the join's review:
## when a hand let go or took a new hold in a tack or a gybe, the elbow swung over by 11 to 17 cm in one
## tick, the forearm turning up to 142 degrees). The elbow lies on a circle round the line from the
## shoulder to the hand; the way it points (`out`, square to the arm) turns from where the elbow was last
## tick toward the wanted way by no more than that speed allows on this circle.
func _limit_elbow_swing(side: int, arm: Vector3, out: Vector3, dt: float) -> Vector3:
	var last: Vector3 = _elbow_from_shoulder[side]
	var last_out: Vector3 = last - arm * last.dot(arm)
	var radius_m: float = last_out.length()
	if radius_m < 0.02:
		return out
	last_out /= radius_m
	var angle: float = last_out.signed_angle_to(out, arm)
	var max_angle: float = ELBOW_SWING_MS * dt / radius_m
	if absf(angle) <= max_angle:
		return out
	return last_out.rotated(arm, signf(angle) * max_angle)


## A hand that lets go or reaches for a new hold stays within REACHING_ARM_SHARE of the arm's reach from
## its shoulder (it stops a little short in the air). Its way through the air passed beyond the arm's reach,
## so the arm went straight for a tick and folded again the next: the elbow sprang out by 10 to 15 cm in
## one tick (gybe18 at 32.6 s, wave 3; the 11 to 17 cm of wave 2's notes). A held hand is on the rig, where
## the hips were placed within reach of it.
func _within_arm_reach(side: int, target: Vector3, share: float) -> Vector3:
	var from_shoulder: Vector3 = target - shoulders[side]
	var reach_m: float = share * arm_length_m()
	if from_shoulder.length() <= reach_m:
		return target
	return shoulders[side] + from_shoulder.normalized() * reach_m


## How far out the elbows point (the weight of "outward" in the arm's pole): ELBOW_OUT_EASY with the
## harness carrying the pull, ELBOW_OUT_WORKING with the arms fully at work or bracing.
func elbow_out_weight() -> float:
	return lerpf(ELBOW_OUT_EASY, ELBOW_OUT_WORKING, maxf(cues.arms_work, cues.brace_tip))


## The legs: from each hip joint to its ankle, the knee over the toes. A knee is a hinge:
## it bends only in the plane of the leg line and the way the foot points.
func _place_legs(dt: float) -> void:
	for side: int in 2:
		hips[side] = _hip_joint(side)
		var pole: Vector3 = foot_dirs[side]
		if dt > 0.0:
			# The knee swings round the line from the hip to the ankle at most KNEE_SWING_MS (repair round 1:
			# at the rig's flip in a gybe the knee went over in three ticks, 9, 12 and 18 cm).
			var leg: Vector3 = ankles[side] - hips[side]
			if leg.length() > 1e-3:
				var along: Vector3 = leg.normalized()
				var wanted_out: Vector3 = pole - along * pole.dot(along)
				var last: Vector3 = _knee_from_hip[side] - along * _knee_from_hip[side].dot(along)
				# The leg pointing along the foot: no way of its own, keep the last.
				if wanted_out.length() < 0.3 and last.length() > 1e-3:
					pole = last.normalized()
				elif wanted_out.length() > 1e-4 and last.length() > 0.02:
					var angle: float = last.signed_angle_to(wanted_out, along)
					var max_angle: float = KNEE_SWING_MS * dt / last.length()
					if absf(angle) > max_angle:
						pole = last.normalized().rotated(along, signf(angle) * max_angle)
		# Never quite straight (LEG_IK_MAX_SHARE): the knee keeps a little bend and so its side; through a
		# straight leg it flipped over in one tick (17 cm in a gybe, repair round 1).
		var to_ankle: Vector3 = (ankles[side] - hips[side]).limit_length(LEG_IK_MAX_SHARE * leg_length_m())
		var chain: PackedVector3Array = solve_two_bone(hips[side], hips[side] + to_ankle, thigh_m, shin_m, pole)
		knees[side] = chain[0]
		_knee_from_hip[side] = knees[side] - hips[side]
		# The ankle stays where it stands (the hips were placed within reach of it).
		ankles[side] = chain[1]


## The head: on a neck held more upright than the torso, looking where the board goes
## (over the front shoulder toward the bow, and into a turn: `yaw_dps`, the board's yaw rate as the
## sailor feels it), at most HEAD_TURN_MAX_RAD from the way the chest faces. The look turns
## smoothly (a sailor's eyes stay on where they go, not on every twitch of the board).
func _place_head(yaw_dps: float, dt: float) -> void:
	var up: Vector3 = _head_up(chest_basis.y)
	head = neck + up * neck_m
	# The board's yaw rate, positive turning to port (a turn about +y), carries the look
	# into the turn.
	var turn: float = clampf(deg_to_rad(yaw_dps) * LOOK_AHEAD_S, -LOOK_TURN_MAX_RAD, LOOK_TURN_MAX_RAD)
	var wanted: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
	var chest_forward: Vector3 = -chest_basis.z
	chest_forward.y = 0.0
	if chest_forward.length() < 0.05:
		chest_forward = facing_dir()
	chest_forward = chest_forward.normalized()
	var angle: float = clampf(chest_forward.signed_angle_to(wanted, Vector3.UP), -HEAD_TURN_MAX_RAD, HEAD_TURN_MAX_RAD)
	# The look, as an angle from the bow, follows smoothly.
	var look_rad: float = Vector3.FORWARD.signed_angle_to(chest_forward.rotated(Vector3.UP, angle), Vector3.UP)
	if dt >= 0.0:
		look_rad = _look_rad.value + angle_difference(_look_rad.value, look_rad)
	look_rad = _look_rad.follow(look_rad, POSTURE_OMEGA, dt)
	var look: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, look_rad)
	var back: Vector3 = -(look - up * look.dot(up)).normalized()
	var right: Vector3 = up.cross(back).normalized()
	head_basis = Basis(right, back.cross(right), back)
	# Near a fall the head nods: back (chin up) against a catapult, forward (chin down) pulling in
	# against a fall back to windward. A turn about the head's right axis lifts the face.
	head_nod_rad = BRACE_HEAD_NOD_RAD * (cues.brace_windward - cues.brace_lee)
	if head_nod_rad != 0.0:
		head_basis = Basis(right, -head_nod_rad) * head_basis


## Hooked in while the line carries a real load (with a gap, so it does not flicker), never in a tack or
## while the rig flips: a sailor hooks in to hang out against the pull, not while standing up by the mast.
## Worked out before the stance (the seated stance is the hooked-in one).
func _update_hooked(sim: WindsurferSim, tack: float, rig_flipping: bool) -> void:
	if hooked:
		hooked = sim.harness_tension_n > HOOK_OUT_TENSION_N
	else:
		hooked = sim.harness_tension_n > HOOK_IN_TENSION_N
	hooked = hooked and absf(sim.lean) > HOOKED_MIN_LEAN and tack < 0.01 and absf(facing_side) > 0.99 and not rig_flipping


## The harness: the hook in front of the hips, the lines to the boom either side of the
## grip (on the windward arm of the boom as it is drawn). Hooked in while the line carries a real
## load, never in a tack or while the rig flips.
func _place_harness(sim: WindsurferSim, dt: float) -> void:
	hook = pelvis + pelvis_basis * hook_offset
	var grip_m: float = sim.sailor_config.hand_grip_m
	for end: int in 2:
		var along: float = grip_m + (HARNESS_LINE_SPREAD_M if end == 1 else -HARNESS_LINE_SPREAD_M)
		harness_line_ends[end] = grips.point_of(FigureHands.Hold.BOOM, along, end)
	_shape_harness_lines(dt)


## The harness lines' shape. Hooked in: from each end on the boom straight to the hook while the line
## carries the pull, sagging a little (LINE_SAG_MAX_M at most) when it carries less than LINE_TAUT_N,
## and twitching sideways after a jolt (FigureBodyCues.jolt). Not hooked in: the loop hangs from the
## boom under gravity (its bottom LINE_LOOP_M long from end to end below the ends) and swings when the
## boom moves, like a pendulum of that length.
func _shape_harness_lines(dt: float) -> void:
	var down: Vector3 = (_to_level.transposed() * Vector3.DOWN).normalized()
	var ends_middle: Vector3 = 0.5 * (harness_line_ends[0] + harness_line_ends[1])
	var half_gap: float = 0.5 * harness_line_ends[0].distance_to(harness_line_ends[1])
	var hanging_depth: float = sqrt(maxf(0.25 * LINE_LOOP_M * LINE_LOOP_M - half_gap * half_gap, 0.0))
	_swing_loop(ends_middle, down, hanging_depth, dt)
	if hooked:
		harness_sag_m = LINE_SAG_MAX_M * (1.0 - smoothstep(HOOK_OUT_TENSION_N, LINE_TAUT_N, cues.harness_n))
	else:
		harness_sag_m = 0.0
	if harness_points.size() != 2 * LINE_POINTS:
		harness_points.resize(2 * LINE_POINTS)
	for end: int in 2:
		var start: Vector3 = harness_line_ends[end]
		var first: int = end * LINE_POINTS
		if hooked:
			var along: Vector3 = hook - start
			var sideways: Vector3 = along.cross(down)
			sideways = sideways.normalized() if sideways.length() > 1e-4 else Vector3.RIGHT
			var sag_dir: Vector3 = (down - along.normalized() * down.dot(along.normalized())).normalized()
			var twitch_m: float = LINE_TWITCH_M * cues.jolt * sin(cues.jolt_phase_rad + PI * float(end))
			for i: int in LINE_POINTS:
				var t: float = float(i) / float(LINE_POINTS - 1)
				var bulge: float = 4.0 * t * (1.0 - t)
				harness_points[first + i] = start + along * t + sag_dir * (harness_sag_m * bulge) + sideways * (twitch_m * bulge)
		else:
			# Down from the end, round to the loop's bottom (a quadratic curve through a point below the end).
			var control: Vector3 = start + down * (0.6 * hanging_depth)
			for i: int in LINE_POINTS:
				var t: float = float(i) / float(LINE_POINTS - 1)
				var u: float = 1.0 - t
				harness_points[first + i] = u * u * start + 2.0 * u * t * control + t * t * harness_loop_bottom


## A point of a harness line (`end` 0 or 1, `i` from the boom, 0, to the hook or the loop's bottom).
func harness_line_point(end: int, i: int) -> Vector3:
	return harness_points[end * LINE_POINTS + i] if harness_points.size() == 2 * LINE_POINTS else harness_line_ends[end]


## The two lines as arrays of points (a copy: for the tests and the tools; the figure reads
## harness_line_point()).
func _harness_lines_copy() -> Array[PackedVector3Array]:
	var lines: Array[PackedVector3Array] = []
	for end: int in 2:
		var points: PackedVector3Array = PackedVector3Array()
		for i: int in LINE_POINTS:
			points.append(harness_line_point(end, i))
		lines.append(points)
	return lines


## The hanging loop's bottom follows where it would hang at rest like a pendulum of the loop's depth
## (a lightly damped spring, LINE_SWING_DAMPING), stepped in pieces of at most a tick; straight to
## rest on the first pose, after a gap, and while hooked in (the loop is on the hook then).
func _swing_loop(ends_middle: Vector3, down: Vector3, depth_m: float, dt: float) -> void:
	var rest_bottom: Vector3 = ends_middle + down * depth_m
	if dt < 0.0 or dt > 0.25 or hooked:
		harness_loop_bottom = rest_bottom
		_loop_velocity = Vector3.ZERO
		return
	var omega: float = sqrt(9.81 / maxf(depth_m, 0.1))
	var steps: int = maxi(ceili(dt * 60.0), 1)
	var h: float = dt / float(steps)
	for i: int in steps:
		var accel: Vector3 = -omega * omega * (harness_loop_bottom - rest_bottom) - 2.0 * LINE_SWING_DAMPING * omega * _loop_velocity
		_loop_velocity += accel * h
		harness_loop_bottom += _loop_velocity * h
	# The loop never stretches: its bottom stays within its depth of the ends' middle.
	var from_middle: Vector3 = harness_loop_bottom - ends_middle
	if from_middle.length() > depth_m:
		harness_loop_bottom = ends_middle + from_middle.normalized() * depth_m
