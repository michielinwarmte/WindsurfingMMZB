# The stance on the video frames, measured again (P0 step 7)

Two passes, 19 December 2026. The second pass (on `physics/stance-p0`) is the one to use: its table of
targets is first; the first pass is kept unchanged at the end. Reproduce the second pass:
`python -I tools/stance/video_stance.py measure` (it pulls the frames from the videos with ffmpeg, writes the
numbers to `.sim_output/stance/video_stance.json` and `video_stance.md`, and one overlay per frame plus sheets to
`.sim_output/stance/video_overlays_pass2/`; all ignored by git, the frames are not ours to publish).
`python -I tools/stance/video_stance.py grid <frame> x0,y0,x1,y1 <step> <out.jpg>` makes the gridded crops the
joints were read on.

## The targets

**14 frames from 5 videos** (04, 05, 07, 08, 14): 7 side frames of the whole body (08 at 2.6, 2.8, 3.0, 3.2; 05
at 9.5, 10.5, 36.0), 1 of the upper body (05 at 34.5), 2 of the rig only (04 at 10 and 20 s), 3 from ahead (07
at 1, 3, 5 s) and 1 from astern (14 at 52 s). Names are `v<video>_t<seconds>`. **Repaired 19 December after the
independent reviewer R-pic** (section "Repair round" below): the ranges are pooled over all frames, because the
first version's "lightly / fully powered" split was really two riders (08 hangs further out than 05); each
rider's own range is in the column "per rider". The column names are the scoreboard's (`baseline.md`).

**Which picture of the game to compare with.** The "side" frames are not square to the board: the camera stands
about 40 degrees (08 at 2.8) to 55 degrees (05 at 9.5) off square toward the bow, on the windward side
(estimated below; lower bounds). The probe's square picture is not their match; its old picture `_cam50`
(`tools/graphics/stance_probe.gd`: 40 degrees off square toward the bow, windward, 0.4 m low) nearly is. Compare
the rake, the hang, the trunk and the hips with the probe's `_cam50` numbers until a picture at the videos' own
yaw exists.

| Scoreboard column | All frames: range (median, n) | Per rider | Readable from | Replaces PLAN.md 3.1? |
|---|---|---|---|---|
| rake (deg in the picture, from the deck's normal) | 18 to 39 (27, 9) | 08: 25 to 39 (34); 05: 18 to 27 (23), the top out of frame; 04: 24 to 28 | side; at the frames' yaw a rig raked 31 and leaned 24 reads about 38, so the readings fit a true rake of about 20 to 31 on 08 and cannot be resolved on 05 | **No**: 31 +-5 stays, not confirmed by the frames |
| lean (deg in the picture, from the horizon's normal) | lower mast 21 to 30 (30, 3); foot to the highest point seen 14 to 19 (15, 3); 26 (1) | 07 (lower mast and chord); 14 (26) | ahead or astern only, never cleanly ("The lean") | **No**: 24 stays, +-6 |
| boom m (the hands above the deck, at 1.75 m) | 0.81 to 0.95 (0.89, 6); 0.46 to 0.54 of the height | 08: 0.81 to 0.90; 05: 0.88 to 0.95 | side (heights are not foreshortened; the height scale is, see "Limits") | **Yes**: 0.81 to 0.95 m replaces 0.94 (0.71 to 1.19) |
| hang deg (picture: the front ankle to the body's centre of mass, from the deck's normal) | 55 to 70 (62, 7); to the trunk's middle 57 to 73 (65) | 08: 62 to 70 (67); 05: 55 to 62 (58) | side, at the frames' yaw (it mixes the aft and the outboard hang: at 40 to 55 degrees it is close to the 3D hang); from ahead the outboard part 58 to 62 (07) | **New**; compare with the probe's `p_hang_com_deg_cam50`, +-4 (the deck line) |
| hands over eyes, square to the deck (cm at 1.75 m) | -5 to +19 (+5, 6) | 08: 0 to +19; 05: -5 to +5 | side | **Yes**: replaces "never above the eyes" (rule 10) |
| hands over eyes along the trunk (rule 10, cm at 1.75 m) | -10 to +18 (+3, 7) | 08: -10 to +18; 05: -2 to +16 (05 at 34.5 shows one hand: with both about -3) | side | **Yes**: replaces "between chin and nose" |
| arm to trunk (deg at the shoulder, hips to hands; rule 10) | 98 to 128 (112, 7) | 08: 98 to 128; 05: 103 to 117 (34.5 with both hands about 104) | side; the arms show at only 0.72 to 0.80 of their length (R-pic), so the picture's angle is not the 3D angle the probe prints | **New** |
| hands over shoulders (torso), square to the deck | +0.17 to +0.81 (+0.56, 6) | 08: +0.47 to +0.81; 05: +0.17 to +0.50 | side | **New** |
| elbow f | 143 to 175 (166, 8) | 08: 167 to 175; 05: 143 to 165 | side; foreshortened arm (0.72 to 0.80 of its length): a picture angle, the probe's is 3D | **Yes**: 143 to 175 replaces 145 to 169 |
| elbow b, knee b | not readable | - | hidden behind the front limb | No: 114 to 150 and 130 to 155 stay |
| hips up (leg) | 0.09 to 0.35 (0.23, 7), +-0.06 | 08: 0.09 to 0.25; 05: 0.22 to 0.35 | side; the hip mark (+-6 px) and the deck (+-2 to 4 degrees) | **Yes**: 0.1 to 0.35 replaces 0.2 to 0.43 |
| hips out (leg), from the front ankle | 0.94 to 0.97 (0.97, 7) | 08: 0.95 to 0.97; 05: 0.94 to 0.97 | side | **Yes**: 0.94 to 0.97 replaces 0.9 to 0.96 |
| hips out (leg), the probe's definition (from both ankles' middle) | 0.71 to 0.80 (0.76, 7) | 08: 0.71 to 0.76; 05: 0.76 to 0.80 | side; the back ankle is hidden and taken 0.59 m aft of the front one (the game's straps), foreshortened by the yaw: an estimate | **New**: the number to put next to the probe's `p_hips_out_leg_cam50` |
| trunk deg (from the deck's normal, + leaning back) | -4 to 12 (3, 6), +-7 | 08: 0 to 12; 05: -4 to 2 | side; from ahead 8 to 11 as seen (07, 14) | **Yes**: about upright (-4 to 12, +-7) replaces 20 to 27 light and 5 to 15 full |
| hip angle | 83 to 107 (103, 6) | 08: 83 to 107; 05: 104 to 107 | side | **Yes**: replaces 112 to 125 and 100 to 110 |
| knee f | 157 to 176 (162, 6) | 08: 157 to 166; 05: 167 to 176 | side | No: confirms 154 to 173 |
| harness loop (hands to hook, square to the deck) | 31 cm (1) | 05 | side, hook seen | No: confirms 0.3 to 0.45 m |
| the lines' place on the boom | not readable | - | no frame shows the whole boom square to the camera with the lines wider than a pixel | No (3.1 has none) |
| mast foot to the front strap | the front ankle 38 to 68 cm aft of the mast foot (49, 6); the front foot 0.26 to 0.28 of the board's length (04) | 08: 49 to 52 (3 frames); 05: 38 to 68 | side; 08 at 3.2 dropped (its mast foot is out of the frame) | **New**: 0.4 to 0.65 m; the game's 72 cm board has 0.50 m from the mast track's middle to the front strap |

## Rule 10: which measure real sailors keep

On the side frames with the hands (six with the deck, seven along the body), after the repair:

- **Square to the deck** the hands' middle is 5 cm below to 19 cm above the eyes. Four of six are above the eyes
  (08 at 2.8, 3.0 and 3.2, 05 at 10.5); the more the sailor hangs, the higher: "never above the eyes" is not
  what real sailors keep.
- **Along the trunk** the hands are 10 cm below to 18 cm above the eyes, median +3. Five of seven lie between -10
  and +7; **the upper bound rests on two frames**: 08 at 3.2 (+18, after its eye was moved onto the face) and 05 at
  34.5 (+16 with the one hand seen; about -3 with both hands). **The arm stands 98 to 128 degrees from the
  trunk** (median 112); six of seven are 98 to 117; **the upper bound rests on one frame**, 08 at 3.2 (128).
- **Proposed rule 10**: the arm 95 to 130 degrees from the trunk (the bound 130 from one frame; 120 would hold six
  of seven) and the hands' middle between 12 cm below and 18 cm above the eyes along the trunk (the bound from two
  frames; +8 would hold five of seven). Print the square-to-the-deck number beside it (real -5 to +19 cm), do not
  hold to it. These are picture angles of a foreshortened arm; the probe's are 3D.

## The lean (why no better number)

The lean shows only from a camera on the board's line, ahead or astern. None of ours is exactly there, and
three things move the picture's angle: (1) the mast bends: on 07 the lower mast (foot to the boom) stands 21 to
30 degrees over in the picture and the chord to the highest point seen only 14 to 19, because the top falls
off to leeward (07: 0.2 m at 1.8 m above the boom, `INDEX.md`) and the head is above the frame; round 1's 24 and
`front_view.py`'s 27.9 are the lower mast. (2) The rake mixes in: seen exactly from ahead or astern a mast raked
31 to 36 degrees looks leaned by atan(tan(lean) / cos(rake)), about 1.2 times its lean. (3) The camera's yaw
mixes in more: a yaw of y degrees off the board's line moves the picture's lean by about atan(tan(rake) sin(y)),
about 0.6 degrees per degree, to either side. On 14 the drone is a few degrees off the line and its yaw is
unknown: at 52 s the mast reads 26 (the board's nose points to the picture's left, so the camera is a little
to leeward and the reading is high); at 153 s the mast foot could not be found and at 177 s the mast's picture
leans to leeward (-11), both dropped. So the lean stays at round 1's 24 with +-6; a better number needs a
camera on the board's line with the whole mast in frame (none of 01 to 08 or 14 has one).

## The side frames' camera angle (repair round, R-pic's point 6)

Estimated from the board's nose-to-mast-foot length in the picture, on the sailor's height scale, against the
game's 72 cm board (2.28 m; mast track 1.245 to 1.405 m from the tail, so 0.955 m from the nose to its middle;
the riders' boards are not known: an estimate):

| Frame | Nose to mast foot in the picture | cos(yaw) | Yaw (off square, toward the bow, windward side) |
|---|---|---|---|
| v08_t2.8 | 79 px at 0.927 cm/px = 0.73 m | 0.77 | about 40 degrees (a lower bound) |
| v05_t9.5 | 75 px at 0.735 cm/px = 0.55 m | 0.58 | about 55 degrees (a lower bound) |

They are lower bounds because the height scale is itself short when the body hangs toward the camera. 08 is a
fly-by: at 2.6 s the camera is further ahead (the rake reads 25), at 3.0 to 3.2 s more square (38 to 39).
`tools/video/sailor_forces.py` estimated 08 at "about 50 degrees off square" on 26 November. What the yaw does
(the picture's horizontal is aft x cos(yaw) + windward x sin(yaw)):

- **Rake**: the rig's windward lean shows as rake. A rig raked 31 and leaned 24 reads 38 at 40 degrees of yaw and
  38 at 55. The frames' 18 to 39 are therefore not the rake; with the lean unknown per frame they cannot be turned
  back into it.
- **Hang and trunk**: the picture mixes the aft and the outboard lean. At 40 to 55 degrees the picture's hang is
  close to the body line's true 3D angle from the deck's normal (equal when the aft and outboard parts are equal),
  and far from what a square picture shows (the aft part alone).
- **Heights** (the boom, the hands against the eyes square to the deck) are not changed by the yaw; the height
  scale is (it shortens by the part of the body pointing at the camera).
- **Arms**: they show at 0.72 to 0.80 of their length (R-pic), so the elbow and the arm-to-trunk angles are
  picture angles, not the joints' 3D angles.

## Limits

- **The height scale.** The sailor's height in the picture is his ankle-knee-hip-shoulder-eye path / 0.897; the
  part of the body pointing at the camera is not seen, so shares of the height (boom / height, the hands in cm)
  are upper bounds, by up to about a quarter.
- **The deck line** is uncertain by +-2 degrees on 08 and +-4 on 05: the board's top edge and its bottom edge
  differ by 3 to 8 degrees (the board thickens from the nose to its middle); the repair takes the middle of the
  rail's band. Every angle from the deck's normal (rake, hang, trunk) carries it; the trunk and the hips' height
  also carry the hip mark (+-6 px): trunk +-7 degrees, hips up +-0.06 leg.
- **Mast foot to the strap**: on the height scale (05, 08) 38 to 52 cm, 68 on 05 at 36.0 (its board seen more from
  ahead); along the board (04) 0.26 to 0.28 of its length (0.61 to 0.66 m only if 04's board is 2.35 m long).
  The ankle stands about 5 to 10 cm behind the strap's middle (estimate).
- Marks are by eye on gridded crops: +-3 to 5 px on the 360 px frames, +-10 px on the 1080 px frames.
- The body tracker (`tools/video/pose_track.py`) could not be used: its model and its outputs are not on this PC.

## Repair round (19 December, after R-pic)

R-pic read six frames itself (`.sim_output/review_P0_pic/`, its marks green, mine red). What I changed, after
looking at each on a gridded crop:

1. **v08_t2.8**: the deck. R-pic read 5 degrees nose-up on a 46 px piece of the top edge, I read 1 nose-down on the
   top edge's highlight. Over the board's length the top edge reads 0 to 1 and the bottom edge 3 to 4 nose-up; the
   deck is the rail band's middle, **about 2 nose-up (+-2)**: neither of us was right, R-pic was nearer. Rake 34 ->
   31, hang to the centre of mass 67 -> 64. The hip re-marked at (289, 366) (R-pic 291, 365; mine 284, 367):
   trunk 15 -> 5, hip angle 108 -> 102.
2. **v08_t3.2**: the eye moved onto the face (R-pic's 248, 306): hands over the eyes +11 -> +19 cm square to the deck,
   +7 -> +18 along the trunk. The hip re-marked (240, 395). Its mast foot is out of the frame on the left: the
   mast-foot-to-ankle distance is dropped (the rake keeps the mast's line, which needs no foot).
3. **v05_t9.5**: the front elbow re-read where the forearm's skin meets the sleeve: 156 -> 143 (R-pic 146); the eye
   moved off the back of the head; the deck 0 -> 4 degrees nose-up (+-4): rake 22 -> 18, hang 60 -> 55, hips up
   0.27 -> 0.35, boom 0.89 -> 0.95 m.
4. **v05_t34.5**: R-pic's shoulder (under the deltoid, mine sat on the upper arm), hip, elbow and the one hand seen:
   arm to trunk 127 -> 117, along the trunk +15 -> +16 with one hand (about -3 with both, R-pic).
5. The ranges pooled over all frames with a line per rider; the noise given with the trunk and the hips' height.
6. The side frames' yaw estimated (above).
7. The probe's hips (`_picture_numbers` in `tools/graphics/stance_probe.gd`: the hips' middle against **both ankles'
   middle**, in the mean of both legs' projected lengths, in the deck's axes) given beside mine: "up" is the same
   (both ankles are on the deck); "out" is 0.71 to 0.80 instead of 0.94 to 0.97.

## Second pass: the frames, the changes, what was dropped

Per frame, after the repair round (the script's own table, `.sim_output/stance/video_stance.md`; empty = not readable from that view; 08 at 3.2 has no mast-foot distance, its foot is out of the frame):

| frame | view | power | q | rake | lean (as seen) | lean, lower mast (as seen) | boom m | boom / height | hang deg (ankle to mid-trunk) | hang deg (ankle to centre of mass) | hang (as seen) | hands over eyes cm (deck) | hands over eyes cm (body) | hands over shoulders (torso) | hands along trunk (torso) | arm to trunk | elbow f | hips up (leg) | hips out (leg) | hips out (leg), the probe's definition | trunk deg | trunk (as seen) | hip angle | knee f | loop cm | mast foot to front ankle cm | mast foot to front foot (board lengths) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v08_t2.8 | side | light | g | 31 |  |  | 0.89 | 0.51 | 67 | 64 |  | +4 | +0 | +0.61 | +0.51 | 112 | 175 | 0.23 | 0.96 | 0.74 | 5 |  | 102 | 166 |  | 49 |  |
| v08_t3.0 | side | light | f top cut | 39 |  |  | 0.81 | 0.46 | 73 | 70 |  | +11 | +7 | +0.79 | +0.66 | 114 | 167 | 0.14 | 0.97 | 0.76 | 5 |  | 92 | 157 |  | 52 |  |
| v08_t3.2 | side | light | f top cut | 38 |  |  | 0.89 | 0.51 | 73 | 70 |  | +19 | +18 | +0.81 | +0.80 | 128 | 168 | 0.09 | 0.97 | 0.75 | 0 |  | 83 | 157 |  |  |  |
| v05_t9.5 | side | full | f top cut | 18 |  |  | 0.95 | 0.54 | 57 | 55 |  | -5 | -2 | +0.17 | +0.24 | 103 | 143 | 0.35 | 0.94 | 0.76 | -4 |  | 104 | 176 | 31 | 43 |  |
| v05_t10.5 | side | full | f top cut | 23 |  |  | 0.88 | 0.50 | 64 | 62 |  | +5 | +3 | +0.50 | +0.44 | 105 | 165 | 0.26 | 0.97 | 0.80 | 2 |  | 107 |  |  | 38 |  |
| v05_t36.0 | side | full | f top cut | 27 |  |  |  |  | 61 | 58 |  |  |  |  |  |  | 158 | 0.22 | 0.97 | 0.78 |  |  |  | 167 |  | 68 |  |
| v07_t3.0 | ahead | light | f top cut |  | 15 | 21 |  |  |  |  | 60 |  |  |  |  |  |  |  |  |  |  | 8 |  |  |  |  |  |
| v08_t2.6 | side | light | g | 25 |  |  | 0.90 | 0.51 | 65 | 62 |  | -0 | -10 | +0.47 | +0.19 | 98 | 174 | 0.25 | 0.95 | 0.71 | 12 |  | 107 | 158 |  | 49 |  |
| v07_t1.0 | ahead | light | f top cut |  | 19 | 30 |  |  |  |  | 62 |  |  |  |  |  |  |  |  |  |  | 9 |  |  |  |  |  |
| v07_t5.0 | ahead | light | f top cut |  | 14 | 30 |  |  |  |  | 58 |  |  |  |  |  |  |  |  |  |  | 11 |  |  |  |  |  |
| v14_t52 | astern | full | f |  | 26 |  |  |  |  |  | 64 |  |  |  |  |  |  |  |  |  |  | 9 |  |  |  |  |  |
| v04_t10.0 | side | full | f | 24 |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | 0.28 |
| v04_t20.0 | side | full | f | 28 |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  |  | 0.26 |
| v05_t34.5 | side_upper | full | f top cut |  |  |  |  |  |  |  |  |  | +16 |  | +0.72 | 117 | 143 |  |  |  |  |  |  |  |  |  |  |

What changed against the first pass:

- **08's hips re-marked** on 5 px grids at the thigh's axis under the waist: 2.8 (284, 367), 3.0 (260, 378),
  3.2 (232, 398); 2.8 and 3.2 moved again in the repair round (above). The hips' height on 08 is now 0.08 to 0.25 (was 0.09 to 0.17): still below round 1's 0.2 to
  0.43. The mark is honestly uncertain by +-6 px on these frames (+-0.04 leg); the light hip angle became 87 to
  108 (was 83 to 106).
- **07 at 3.0 re-marked**: the first pass's body marks sat about 90 px left of the body (on its back edge, seen on
  a gridded crop) and its mast line ended at the boom. The body now uses `sailor_forces.FRONT` (26 Nov, checked
  against the body tracker then: shoulders, knees, ankles within 8 to 51 px; its hips sat on the seat's back by
  30 to 90 px, so 07's hip numbers are not used) and the mast line runs to the luff at the frame's top.
- **Rule 10 measured both ways**; **the hang to the body's centre of mass** added (Winter 2009 segments, both legs
  taken as the front leg: an estimate); **the probe's own column** "hands over shoulders (torso)" added.

Looked at and dropped (the overlays or crops were opened): v03_t11.0 and v03_t17.0 (seen from the bow quarter,
the sailor 60 px high: no side or ahead geometry); v05_t9.0 (the caption hides the feet); v05_t11.0 (the legs
behind the sail); v08_t3.4 (the camera passes close: the front foot and the mast foot leave the frame); v14_t153
(the mast foot cannot be found on the board behind the sail's foot and the legs); v14_t177 (the mast's picture
leans to leeward: the camera's yaw); v14_t144 and v08_t2.8's boom (looked at for the lines on the boom: the
boom's back end is foreshortened or behind the sail, the lines one pixel wide). Not marked: v07_t10.0.

Where the open items could come from: the lines on the boom and the back knee and elbow from a camera square to
the board at the boom's height with 1080 px or more (video 15, Nico Prien setting up his lines, 10:14 to
10:55, not downloaded); the lean from a camera on the board's line with the whole mast in frame.

## The first pass (19 December 2026, kept as written)

Written 19 Dec 2026 on `stance/candidate`. Scripts: `.sim_output/stance/measure.py` (marks, numbers,
overlays), `crop.py`, `gridsheet.py`; numbers in `.sim_output/stance/measure.json`; overlays (not in git,
real people) in `.sim_output/stance/video_overlays/sheet_1.jpg` and `sheet_2.jpg`.
**This pass is short of the plan's target**: 7 usable frames from 3 videos (6 side, 1 from ahead), not
12 from 4. It ran out of its 30 minutes. A second pass must add frames (list at the end).

### Method (ten lines)

1. Frames: round 1's `full_v*_t*.png` (videos 05, 07, 08; 360x640 except 07 at 1080x1920) plus new
   frames pulled from 01, 02 and 05 into `.sim_output/stance/frames/`.
2. Each frame was viewed whole and in a gridded crop (10 px grid, 50 px for 07); joints read by eye.
3. Marks: mast foot, mast top (or the highest visible mast point), deck line under the feet, horizon,
   eye, shoulders' middle, hip joint, front knee, front ankle, front elbow, hands' middle, hook.
4. Overlays drawn with Pillow and opened; one frame (07 at 7 s) was misplaced and is dropped.
5. Side views give rake, boom height, hang, hips, trunk, joint angles; from ahead only the lean.
6. Angles are taken against the **deck's normal** (the line square to the deck under the feet), so
   the board's pitch and the camera's roll drop out; the horizon gave roll 0 to 0.3 degrees on 08.
7. Height: ankle-knee-hip-shoulder-eye path / 0.897 (that chain is 0.897 of stature on a standing body).
8. Boom height = hands' distance above the deck line, square to it, as a share of that height.
9. Hips: hip above and aft of the ankle, along and square to the deck, in leg lengths (ankle-knee-hip).
10. Every number is an image-plane projection; side views are near square to the board (08 best).

### Frames

Quality of the marks: g good, f fair, p poor (p numbers are not used).

| Frame | View | Power | Rake | Boom/H (m at 1.75) | Hang | Hip up / out (leg) | Trunk | Hip angle | Front knee | Front elbow | Hands vs eyes (cm at 1.75) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| v08_t2.8 | side, windward, water level | light-medium, hooked | 34 g | 0.50 (0.87) f | 70 f | 0.17 f / 0.98 f | 14 f | 106 f | 165 f | 175 f | 6 above f |
| v08_t3.0 | same | same | 39 f (top at frame edge) | 0.46 (0.80) f | 74 f | 0.09 f / 0.97 f | 10 f | 92 f | 152 f | 167 f | 11 above f |
| v08_t3.2 | same, closer | same | 38 f (top cut, mast bent) | 0.49 (0.86) f | 73 f | 0.09 f / 0.97 f | 0 f | 83 f | 157 f | 168 f | 11 above f |
| v05_t9.5 | side, windward | medium-full, seat harness | 22 f (top cut) | 0.51 (0.89) f | 62 f | 0.27 f / 0.96 f | 0 f | 104 f | 176 f | 156 f | 5 below f |
| v05_t10.5 | same | full | 23 f (top cut) | 0.50 (0.88) f | 64 f | 0.26 f / 0.97 f | 2 f | 107 f | 180 p | 165 f | 5 above f |
| v05_t36.0 | side, windward, close | full | 27 f (top cut) | 0.60 (1.05) p (front hand only) | 61 f | 0.22 f / 0.97 f | -9 p | 88 p | 167 f | 158 f | 12 above p |
| v07_t3.0 | from ahead, a little to windward, 1080p | light | lean 17 (image) f | not readable | 57 (image, outboard) f | not readable | 11 (image) f | 121 p (foreshortened) | 168 p | 166 f | - |
| v07_t7.0 | from ahead | light | marks misplaced: dropped | | | | | | | | |
| v05_t0.5, v03_t14.0 | three-quarter from leeward | full | sailor behind the boom and blurred: no body marks | | | | | | | | |
| v02_t13 | from ahead, close | overpowered | feet out of frame: no stance marks | | | | | | | | |

Loop depth (hands to hook, square to the deck): one frame only, v05_t9.5, 33 cm at 1.75 m (f).
Lines' place on the boom, mast foot against the front straps: not read in this pass (see the end).

### The result, against round 1

"Light" = the three 08 frames; "full" = the three 05 frames. Hang = the line from the front ankle to
the middle of the trunk, from the deck's normal (90 would be lying flat).

| Quantity | Light (n) | Full (n) | Round 1 | Word |
|---|---|---|---|---|
| Rake, from the deck's normal | 34 to 39 (3) | 22 to 27 (3, tops cut) | 31 +-5 | **light higher**, agrees with INDEX's 33-36 on 08; 05's tops are out of frame, low side |
| Lean, from ahead (image) | 17 (1) | - | 24 (23 to 29) | **lower**; one frame, ahead-and-windward camera foreshortens it; round 1's tool reads the whole mast |
| Boom above the deck at the hands, share of height | 0.46 to 0.50 (3) | 0.50 to 0.51 (2) | - | new |
| same, metres for 1.75 m | 0.80 to 0.87 | 0.88 to 0.89 | 0.94 (0.71 to 1.19) | **a little lower**, inside round 1's range |
| Body's hang | 70 to 74 (3) | 61 to 64 (3) | - (body line 53 to 65 against the board, earlier reports) | new; light hangs further out than full |
| Hips above the ankles, leg lengths | 0.09 to 0.17 (3) | 0.22 to 0.27 (3) | 0.2 to 0.43 | **lower on 08**: likely my hip mark sits low (see below) |
| Hips out (along the deck), leg lengths | 0.97 to 0.98 (3) | 0.96 to 0.97 (3) | 0.9 to 0.96 | agrees |
| Trunk, from the deck's normal | 0 to 14 (3) | 0 to 2 (2) | 20 to 27 light, 5 to 15 full | **more upright** in both; round 1 measured from the image vertical with the tracker |
| Hip angle | 83 to 106 (3) | 104 to 107 (2) | 112 to 125 light, 100 to 110 full | full agrees; light **more closed** (same hip-mark doubt) |
| Front knee | 152 to 165 (3) | 167 to 176 (2) | 154 to 173 | agrees |
| Front elbow | 167 to 175 (3) | 156 to 165 (3) | 145 to 169 | agrees, arms long |
| Hands against the eyes, square to the deck | 6 to 11 cm above (3) | 5 below to 5 above (2) | between chin and nose (along the body) | **new reading, not a contradiction**: along the trunk the hands are at chin to nose, but because the body hangs 60 to 74 degrees out, the hands stand level with or above the eyes measured square to the deck |
| Harness loop below the boom | - | 33 cm (1) | 0.3 to 0.45 m | agrees, one frame |

### The three numbers I trust least

1. **Hips above the ankles on 08 (0.09)**: the hip mark sits at the shorts' lower seam in the 3.0 and
   3.2 overlays; a hip joint 8 px higher gives about 0.2, round 1's figure. This also closes the
   light hip angle (83 to 92) too much. Use round 1's 0.2 to 0.3 until re-marked.
2. **Lean 17**: one frame, the mast bent, the camera ahead and to windward, no horizon. Keep round
   1's 24 (and INDEX's median 27.9 from `front_view.py`) as the target.
3. **Rake on 05 (22 to 27)**: the mast top is out of frame, so the line is to the highest visible mast
   point and the mast bends aft above the boom; real rake is larger. The 08 frames (34 to 39) are
   the reliable ones; at 3.0 and 3.2 the top touches the frame edge too.

### What these frames cannot give, and where to look

- **Lines' place on the boom and the boom's length**: the boom's back end is behind the sail on 08 and
  05. Video 05 3.6 to 5.6 s (boom camera) and 07 at 1 to 3 s (ahead, both lines taut) should show it.
- **Mast foot against the front straps**: needs the deck from above or a low side view with the
  feet clear: 08 at 2.6 to 3.4 s (feet visible, foot of the mast hidden by spray), 04 at 6 to 9.5 s.
- **Lean from astern**: no usable astern view exists in the listed videos; 07 2 to 14.5 s from ahead
  with `tools/video/front_view.py` is the best source.
- **Back knee and back elbow**: hidden behind the front limb on every side view at 360 px.
- **The second pass should add**: 08 at 2.6 and 3.4, 05 at 9.0 to 12.0 every 0.5 s, 07 at 1, 5, 10 s
  (re-marked), 02 at 6 and 10 s (lean only), 01 drone (too small for joints), to reach 12 frames
  from 4 videos.
