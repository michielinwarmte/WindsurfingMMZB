# The windsurfer's stance, measured from the videos

Reference for the 3D sailor rebuild. Written 19 Dec 2026. Source: the project's windsurf videos
(INDEX.md numbers 03, 04, 05, 07, 08) and the game's own pictures. No frames are embedded;
they live outside git in `.sim_output/stance_ref/` and are named below.

Label on every number: **[T]** measured by the body tracker, **[E]** read by eye on the frame,
**[R]** taken from the earlier reports (`Documentation/reports/video/PROGRESS.md`, INDEX.md).

## Method

- Downloaded 03, 04, 05, 08 (360 x 640, the shorts' best stream; a 720p one was not offered) into `.sim_output/videos/<nn>/`;
  07 is the 1080 x 1920 original on this PC. Frames pulled with ffmpeg.
- Tracker: MediaPipe pose landmarker (heavy), run on an upscaled crop of the sailor, one still frame at a time
  (`.sim_output/stance_ref_pose.py`, results in `pose_results.json`, overlays `*_pose.png`).
  Angles are computed in the image plane (`.sim_output/stance_ref_angles.py`). I looked at every overlay;
  where a joint sat wrong I say so.
- Limits, stated plainly: one camera per frame, so every angle is a projection. Side views (08, 05, 03) give the
  trunk, hip and knee angles well; the far-side leg and arm are often hidden and the tracker guesses them
  (visibility below 0.5), so I quote the near side. The view from ahead (07) is good for the lean outboard and the
  feet, poor for hip/knee angles (foreshortened: hip angles read about 15 degrees too open). The tracker's nose is
  its face, not the hat. The videos are freeride/speed clips (bare head, no vest), so they show the body's
  mechanics, not the race kit.
- Resolution of the side views is 360 px wide; a sailor is about 150 px tall. Angle error: plus or minus 5 to 8 degrees.
- No frames from directly behind at usable size exist in the listed videos (04 is a leeward view through the sail's
  window; 03's early frames are far away). That view is not measured.

## The moments used

All files in `.sim_output/stance_ref/`. Each moment has `full_<v>_t<s>.png` (the whole frame),
`<v>_t<s>_crop.png` (sailor crop, upscaled), `<v>_t<s>_pose.png` (tracker overlay). Feet close-ups: `feet_*.png`.
Overview sheets: `sheet03/04/05/08.png` (every 1 to 2 s), `pm_a.png`, `pm_b.png` (overlays).

| # | Video, time | View | Power | What it shows | Files |
|---|---|---|---|---|---|
| 1 | 08, 2.8 s | side, windward, water level | light-medium (20-25 kn, 7.4) | hooked in, seated low, long straight legs | `full_v08_t2.8.png`, `v08_t2.8_crop.png` |
| 2 | 08, 3.0 s | same | same | the cleanest stance; front foot in strap | `full_v08_t3.0.png`, `v08_t3.0_pose.png`, `feet_v08_t3.0.png` |
| 3 | 08, 3.2 s | same, closer | same | peak lean; arm nearly straight; foot in strap | `full_v08_t3.2.png`, `feet_v08_t3.2.png` |
| 4 | 05, 0.5 s | side, leeward quarter | full (gusty chop, 5.6) | hunkered, more bent arms, nose-lift moment | `full_v05_t0.5.png` |
| 5 | 05, 1.5 s | same | full | hips low, spray | `full_v05_t1.5.png` |
| 6 | 05, 9.5 s | side, windward | medium | clear view of back foot, harness lines | `full_v05_t9.5.png`, `feet_v05_t9.5.png` |
| 7 | 05, 36.0 s | side, windward, close | medium | best look at both feet and the straps | `full_v05_t36.0.png`, `feet_v05_t36.0.png` |
| 8 | 03, 11.0 s | side, leeward quarter, 30 kn flat water | full (6.0) | lowest, flattest body | `full_v03_t11.0.png` |
| 9 | 03, 14.0 s | same | full | deep hip break | `full_v03_t14.0.png` |
| 10 | 03, 17.0 s | same, entering the gybe | full to off | rising up, hips higher | `full_v03_t17.0.png` |
| 11 | 07, 1.0 and 3.0 s | from ahead, drone, 1080p | light (15-20 kn, 7.4) | body outboard, lines taut, bare feet at the rail | `full_v07_t1.0.png`, `full_v07_t3.0.png`, `grid_v07_t3.0_upper.png` |
| 12 | 07, 5.0 and 7.0 s | from ahead | light | feet in straps, heel off rail | `full_v07_t5.0.png`, `full_v07_t7.0.png`, `feet_v07_sheet.png` |

Also seen, not measured: 04 at 6 to 24 s (sailor through the sail window, feet and board from the lee side).
03 at 18.5 and 19.5 s shows the gybe's feet change (rig flipped, stance upright, one foot still in the strap).

## Measurements

Image-plane angles [T], near side. "Trunk" = mid-hip to mid-shoulder. n = 14 frames (4 of them from ahead).

**Trunk, from the vertical** (leaning back/outboard): 08: 24, 27, 26; 05: 8, 4, 5, 10; 03: 21, 16, 7 (rising in the gybe);
07: 27, 22, 15, 18. Range 4 to 27 degrees, typical **15 to 20** (light power 20-27, full power in the side-chop frames 5-10).

**Body line (ankles to shoulders) against the image horizontal**: 08: 33-34; 05: 38-48; 03: 29-56; 07: 35-42.
Range 29 to 56, typical 38 to 42. The earlier reports give 53 to 65 degrees against the board in 3D for reaches **[R]**
(video 08 60-65, video 07 53-59); my image-plane values are lower because the camera is not square to the lean.

**Hip angle (trunk to thigh)**: 08: 111, 120, 112; 05: 101-108; 03: 107-120; 07 (foreshortened): 105-135.
Range 98 to 122 side views, typical **108 to 115**. The earlier 08 measurement: 102 **[R]**. The body is NOT one straight line:
it is broken at the hips by about 65 to 75 degrees, the sailor sits in the harness.

**Knee**:
- front leg (the near, straighter one): 154, 171, 170 (08); 156-173 (05); 165-172 (03). Range 154 to 173, typical **165**.
- back leg: 146, 130, 145 (08); 149-154 (05); 146-147 (03). Range 130 to 154, typical **148**. Earlier 08: 129 **[R]**.
- Which leg is "front" was decided by eye from the frame (the one nearer the mast foot).

**Ankle** (knee-ankle-toe, 180 = foot in line with shin): 121 to 157, typical 140. [T], low confidence: the toe landmark is crude.
By eye [E] the foot is plantar-flexed about 30 to 40 degrees from the shin line; the sole rests flat or slightly toes-down on the deck.

**Hips against the feet** [T]: hip to mid-ankle is 0.9 to 0.96 of the leg length in the picture (08, 05, 03, 07);
the hip is 0.20 to 0.43 leg-lengths above the ankles (08: 0.20-0.26; 05: 0.23-0.39; 03: 0.20-0.37; 07: 0.29-0.43; 03 at 17 s, rising, 0.61).
So the thigh line rises only **12 to 25 degrees above the deck**; the leg chord is 0.95 of the leg length (legs almost straight).
Hips hang about one leg length outboard/aft of the feet, low.

**Upper arm to trunk** (angle at the shoulder, hip-shoulder-elbow): 52 to 90, typical **70** [T] (08: 60-89; 05: 66-90; 03: 57-76; 07: 63-78).
**Elbow**: front arm (near the mast, the straighter one) 149 to 169, typical **160** (08: 157-162; 07: 147-169; 03: 145-158).
Back arm 114 to 149, typical **135** (05: 114-149). In the light-power frames the arms are nearly straight; in the gusty full-power 05 frames the elbows bend to 115-130.

**Boom against the body** [T and E]: hands' midpoint is 0.03 to 0.49 torso-lengths above the shoulder line, median 0.25 (nose 0.26-0.37 above it).
By eye the boom sits between the **chin and the nose**; the front hand at about the chin to mouth, the back hand a hand's width lower
(07 at 3 s: front hand at chin height, back hand at the top of the chest; `grid_v07_t3.0_upper.png`). It is never at the shoulder line and
never above the eyes in these frames, and the sailor does not duck under it.

**Hands apart**: by eye about 1.0 to 1.5 shoulder widths (07: the front hand a little behind the mast, the back hand about 40 cm behind it).
The tracker's 2D wrist separation is not usable (foreshortened).

**Head**: looks ahead and slightly over the front shoulder along the course (07 looks at the camera ahead; 05 and 08 look forward/to the camera, chin up) [E]. Head sits level, neck neutral, not hunched.

**Harness lines** [E] (07 at 3 s): two taut lines from the boom, just behind the front hand, to the hook at the belly. Length about 1.2 forearm lengths (340 px against a 290 px forearm in the 1080p frame), running
about 25 to 30 degrees below the boom, almost parallel to the front forearm. Never slack or dangling while hooked in.
In 05 at 9.5 s the lines are visibly taut too. Earlier: the pull is 0.87-0.94 of the body weight through the lines **[R]**.

## The feet

All sailors are **barefoot** here (08, 07, 05; the strap shows the bare skin of the foot; the purple/pink patch in 05 at 36 s is the board's pad, not a shoe) [E].
(Cold-water race kit may differ; see the game section.)

- **Depth in the strap** [E]: `feet_v07_t3.0` (inside `feet_v07_sheet.png`), `feet_v08_t3.0.png`, `feet_v05_t36.0.png`. The strap is a dark padded band crossing the **instep, between the arch and the base of the toes**; the toes are through and
  pass just beyond it, the ball of the foot is under or just ahead of the strap. The foot is in to roughly the **toe base to the mid-foot**, about 60 to 70 percent of its length. The foot cannot be lifted out without turning.
- **Heel**: in the front foot the heel is **on or just past the windward rail** (07 at 3 s and 7 s: heel clearly off the rail's edge, the sole tilted 20 to 30 degrees to the deck, the rail under the arch);
  in the side views (08, 05) the heel sits on the deck close to the rail and the sole is pressed flat, heel slightly lower than the toes.
- **Direction** [E, low confidence, the angle to the centreline is not readable at this size and with this camera]: front foot roughly along the board's centreline pointing to the nose with the toes turned a little outboard
  (0 to 20 degrees); back foot angled outward (about 20 to 40 degrees) with the toes toward the rail.
- **Spacing** [T, unreliable: in the side views the two legs often overlap and the tracker merges them]: the ankles are 0 to 0.27 leg-lengths apart in the picture; the feet sit close together, back foot only a foot-length or so behind the front one, both near the **windward rail**.
- **Which foot works**: the front foot holds a straight leg (knee 165) and carries the downward load; the back foot is more bent (148) and pushes down and out at the back strap.

## Differences from the game

The game's picture: `game_try2_close_t014.0.png` and `game_fig_18kt_t014.0.png` in `.sim_output/stance_ref/` (copies, 18 kt, planing, hooked in).
Tracker on the game's figure (`game_close_pose.png`, `game_try2_close_pose.png`): trunk 38 to 43 degrees from vertical, hip angle 151 to 168, knees 145 to 157, hip height 0.63 to 0.65 leg above the feet, ankles 0.73 apart.
Worst first.

1. **Feet and straps.** In the videos the strap crosses the instep and the toes are through it, the foot rooted at the rail. In the game each foot lies on a flat white pad, the toes past a dark hoop that curves around the heel side or sits beside the foot; no strap crosses the foot; the toes point at the rail from above (`try2_close` "feet", "front_foot" panels).
2. **The hips are too high and the body is a rigid diagonal.** In the videos the hips are 0.2-0.4 leg-lengths above the deck (thigh 12 to 25 degrees above horizontal) and the hip is broken to 100-120 degrees; the sailor sits down into the harness with an upright-ish trunk (15-20 degrees back). In the game the hips are 0.63 leg-lengths up (thigh about 40 degrees), the hip angle is 150 to 168 (almost straight), and the trunk leans 38 to 43 degrees: one stiff plank from the feet to the shoulders. This is the "laughable" stance.
3. **Hips not hung out.** Real: hip about one leg length from the feet, outboard and aft. Game: about 0.7 (the sailor's hips sit over the deck near the rail, not hung over the water; the status line says "hips 0.22 m off the centre of mass").
4. **Feet far apart, legs asymmetric the wrong way.** In the videos the feet sit close together at the rail with a straight front leg (165) and a softer back leg (148). In the game the feet are 0.73 leg-lengths apart in the picture and both knees sit near 145 to 157, mid-bent.
5. **The harness lines.** Real: taut, about 1.2 forearms long, from the boom behind the front hand to a belly hook, and the hook is in use. Game: the lines hang as short thin cords with an orange hook beside the hand; the hook is not visible at the body in the hands panel (`try2_close` "hands").
6. **Boom height and arms.** Real: hands between the chin and the nose, arms nearly straight (160) in light power and bent to 115-135 in gusts; elbows low. Game: hands at the face to helmet-top, in range but at the top of it (tracker 0.42-0.58 torso above shoulders, against 0.03-0.49 real), front arm raised high and pulled in (the "shoulders" panel shows the arm reaching up and back).
7. **Heel and sole.** Real: front heel at or over the rail, sole tilted; game: heels on the deck inboard, flat; the foot model is a rounded blob without arch or toes in the near view.
8. **Helmet.** Real race helmet: a low, rounded shell with ear cut-outs and a smooth peak-less profile; the game's round white dome with a rim looks like a military pot. (Videos are bare-headed, so this one is not from them; PWA slalom requires a helmet per the earlier research.) 
9. **Head.** Real: chin up, looking along the course over the front shoulder. Game: the head looks at the boom/forward but the neck is set into the trunk without the shoulder turn.

## The stance to build

Planing reach, hooked in, both feet in the straps, weight carried by the harness lines. The sailor sits low in the harness with
the legs long and nearly straight, the hips hung out to windward about a leg length from the feet and only a quarter to a third of a leg above the deck,
the trunk fairly upright (20 to 27 degrees back when lightly powered, only 5 to 15 when fully powered: in gusts the sailor compacts, bends the elbows and sits lower),
the hip clearly broken (about 110 degrees), the front arm almost straight, the back arm softer, and both hands at chin height on the boom. The front leg is straight and loaded; the back
leg is softer and drives. Lightly powered: arms straighter, body further out and more extended. Fully powered: lower hips, more bent back knee (down to 130), elbows 115-135, trunk upright (5 to 10 degrees) and compact.
All values are image-plane angles from the videos; build in 3D, then check by rendering from the side and comparing.

| Quantity | Light power | Full power | Range | Source |
|---|---|---|---|---|
| Trunk from vertical, leaning back/outboard | 20 to 27 | 5 to 15 | 4 to 27 | [T] |
| Hip angle (trunk to thigh) | 112 to 125 | 100 to 110 | 98 to 125 | [T] |
| Front knee | 165 to 173 | 155 to 168 | 154 to 173 | [T] |
| Back knee | 145 to 155 | 130 to 148 | 130 to 155 | [T] |
| Ankle | about 140 | about 140 | 121 to 157 | [T], low confidence |
| Hip height above the ankles / leg length | 0.2 to 0.3 | 0.2 to 0.4 | 0.2 to 0.43 | [T] |
| Hip to feet distance / leg length (in the picture) | 0.9 to 0.96 | 0.9 | 0.9 to 0.96 | [T] |
| Thigh line above the deck | 12 to 20 degrees | 15 to 25 degrees | 12 to 25 | [T] |
| Upper arm to trunk | 60 to 90 | 55 to 80 | 52 to 90 | [T] |
| Front elbow | 157 to 169 | 145 to 160 | 145 to 169 | [T] |
| Back elbow | 140 to 150 | 115 to 140 | 114 to 150 | [T] |
| Boom height | chin | chin to nose | between chin and nose; never at shoulder or above the eyes | [E, T] |
| Hands apart | about 1.0 to 1.3 shoulder widths | 1.0 to 1.5 | 1.0 to 1.5 | [E] |
| Harness lines | taut, about 1.2 forearm lengths, 25 to 30 degrees below the boom, hook at the belly | same | | [E] |
| Foot depth in the strap | toes through, strap over the instep, 60 to 70 percent of the foot in | same | | [E] |
| Front heel | on or just over the windward rail, sole tilted 20 to 30 degrees | on the rail | | [E] (07), low confidence |
| Feet angle to centreline | front 0 to 20, back 20 to 40, outboard | same | | [E], low confidence |
| Body line, feet to shoulders, against the board (3D) | 53 to 59 | 60 to 65 | 53 to 65 | [R] |
| Bare feet | yes (race kit may use booties in cold water) | | | [E] |
