# The stance on the video frames, measured again (P0 step 7)

Two passes, 19 December 2026. The second pass (on `physics/stance-p0`) is the one to use: its table of
targets is first; the first pass is kept unchanged at the end. Reproduce the second pass:
`python -I tools/stance/video_stance.py measure` (it pulls the frames from the videos with ffmpeg, writes the
numbers to `.sim_output/stance/video_stance.json` and `video_stance.md`, and one overlay per frame plus sheets to
`.sim_output/stance/video_overlays_pass2/`; all ignored by git, the frames are not ours to publish).
`python -I tools/stance/video_stance.py grid <frame> x0,y0,x1,y1 <step> <out.jpg>` makes the gridded crops the
joints were read on.

## The targets

**14 frames from 5 videos** (04, 05, 07, 08, 14): 8 side views with the whole body (08 at 2.6, 2.8, 3.0,
3.2; 05 at 9.5, 10.5, 36.0), 1 side view of the upper body (05 at 34.5), 2 side views of the rig only (04 at
10 and 20 s), 3 from ahead (07 at 1, 3, 5 s) and 1 from astern (14 at 52 s). Lightly powered: 08 (Bonaire,
7.4 sail, hooked in, low chop) and 07 (15 to 20 kn); fully powered: 05 (the coach's "sheet in" and "sit down
in your harness" shots), 04 (30 to 40 kn on a 5.6) and 14 (PWA riders' training at Sotavento). Names are
`v<video>_t<seconds>`. The column names are the scoreboard's (`baseline.md`); "side picture" means measured in
the picture of a side view, as `tools/graphics/stance_probe.gd` measures its own side picture (rule 11).

| Scoreboard column | Lightly powered: range (median) | Fully powered: range (median) | Frames | Readable from | Replaces PLAN.md 3.1? |
|---|---|---|---|---|---|
| rake (deg from the deck's normal, foot to the highest mast point seen) | 25 to 39 (36); 34 to 39 with the camera square | 22 to 28 (24); the top is out of frame on 05 (low side) | 08 2.6, 2.8, 3.0, 3.2; 05 9.5, 10.5, 36.0; 04 10.0, 20.0 | side only; it changes with the camera's angle (08 at 2.6, seen more from ahead as the camera passes: 25) | **No**: 31 +-5 stays; every reading (22 to 39) lies within the views' own spread |
| lean (deg, the mast's picture from the horizon's normal) | lower mast (foot to the boom): 21 to 30 (30); foot to the highest point seen: 14 to 19 (15) | 26 (one frame, from astern and a little to leeward) | 07 1.0, 3.0, 5.0; 14 52 | ahead or astern only, and never cleanly: see "The lean" below | **No**: 24 stays, with +-6 |
| boom m (the hands above the deck, at 1.75 m) | 0.81 to 0.90 (0.88); 0.46 to 0.51 of the height | 0.88 to 0.89; 0.50 to 0.51 of the height | 08 2.6 to 3.2; 05 9.5, 10.5 | side | **Yes**: 0.81 to 0.90 m (0.46 to 0.51 of the height) replaces 0.94 (0.71 to 1.19); an upper bound (see "Limits") |
| hang deg (side picture, the front ankle to the body's centre of mass, from the deck's normal) | 62 to 70 (68); to the trunk's middle 65 to 73 | 58 to 62 (60); to the trunk's middle 61 to 64 | 08 2.6 to 3.2; 05 9.5, 10.5, 36.0 | side; from ahead the outboard part: 58 to 62 as seen (07), 64 (14) | **New** (3.1 has none). Not the scoreboard's own `hang deg` (3D, the feet's middle to the body point): the probe needs this side-picture hang to compare |
| hands over eyes m (square to the deck) | 0.00 to +0.11 (+0.09) | -0.05 to +0.05 | 08 2.6 to 3.2; 05 9.5, 10.5 | side | **Yes**: replaces "never above the eyes" (see "Rule 10") |
| hands over eyes along the body (rule 10; cm on the trunk's axis, at 1.75 m) | -10 to +7 (+1) | -5 to +15 (+3) | 08 2.6 to 3.2; 05 9.5, 10.5, 34.5 | side | **Yes**: replaces "between chin and nose" |
| arm to trunk (deg at the shoulder, hips to hands; rule 10) | 98 to 121 (110) | 103 to 127 (105) | same | side | **New** |
| hands over shoulders (torso), square to the deck | +0.47 to +0.79 (+0.71) | +0.25 to +0.50 (+0.37) | 08 2.6 to 3.2; 05 9.5, 10.5 | side | **New** (the probe's own column) |
| elbow f | 167 to 175 (171) | 143 to 165 (157) | 08 2.6 to 3.2; 05 9.5, 10.5, 34.5, 36.0 | side | **Yes**: 143 to 175 replaces 145 to 169 |
| elbow b | not readable | not readable | - | hidden behind the front arm on every side view | No: 114 to 150 stays |
| hips up (leg) | 0.08 to 0.25 (0.16) | 0.22 to 0.27 (0.26) | 08 2.6 to 3.2; 05 9.5, 10.5, 36.0 | side | **Yes**: 0.1 to 0.27 replaces 0.2 to 0.43 (one mark of the hip moves it +-0.04) |
| hips out (leg) | 0.95 to 0.98 (0.97) | 0.96 to 0.97 (0.97) | same | side | **Yes**: 0.95 to 0.98 replaces 0.9 to 0.96 |
| trunk deg (from the deck's normal, leaning back) | 5 to 15 (10) | 0 to 2 (1) | 08 2.6 to 3.2; 05 9.5, 10.5 | side (from ahead 8 to 11 as seen, 07 and 14) | **Yes**: replaces 20 to 27 light, 5 to 15 full |
| hip angle | 87 to 108 (100) | 104 to 107 | 08 2.6 to 3.2; 05 9.5, 10.5 | side | **Yes**: replaces 112 to 125 light, 100 to 110 full |
| knee f | 154 to 166 (158) | 167 to 176 | 08 2.6 to 3.2; 05 9.5, 36.0 | side | No: confirms 154 to 173 |
| knee b | not readable | not readable | - | hidden | No: 130 to 155 stays |
| harness loop (the hands to the hook, square to the deck) | - | 33 cm (one frame) | 05 9.5 | side, hook seen | No: confirms 0.3 to 0.45 m |
| the lines' place on the boom | not readable | not readable | - | needs the whole boom square to the camera and lines thicker than a pixel; no frame has both | No (3.1 has none) |
| mast foot to the front strap | the front ankle 44 to 52 cm aft of the mast foot (at 1.75 m) | 38 to 42 cm (68 on 05 36.0); the front foot 0.26 to 0.28 of the board's length aft of it (04: 0.61 to 0.66 m if the board is 2.35 m long, an estimate) | 08 2.6 to 3.2; 05 9.5, 10.5, 36.0; 04 10.0, 20.0 | side | **New**; the two scales disagree (see "Limits"): use 0.4 to 0.65 m from the mast foot to the front strap's middle |

## Rule 10: which measure real sailors keep

On the side frames with the hands (six with the deck, seven along the body), measured both ways:

- **Square to the deck** the hands' middle is 5 cm below to 11 cm above the eyes (lightly powered 0 to +11, fully
  powered -5 to +5). Four of the six are above the eyes: "never above the eyes" is broken by real sailors, more
  the further they hang (08 hangs furthest and has the highest hands). It is not a limit to hold the game to.
- **Along the body** (on the trunk's axis, hips to shoulders, as the sailor sees them) the hands are 10 cm below
  to 15 cm above the eyes, median +1 to +3: at eye level more than "between chin and nose" (that is 4 to 12 cm
  below the eyes at 1.75 m; three of seven frames are there: 08 at 2.6 and 2.8, 05 at 9.5; the other four are
  3 to 15 cm above the eyes). **The arm stands 98 to 127 degrees from the
  trunk** (median 105 to 110): a little above square, never folded up past the head.
- **What real sailors keep:** the arm-to-trunk angle and the along-body height. They do not depend on how far
  the sailor hangs, and the angle needs no height scale at all. Proposed rule 10: **the arm 95 to 130 degrees
  from the trunk, and the hands' middle between 12 cm below and 15 cm above the eyes along the trunk** (chin to
  brow), at any wind, on either tack and controller. Print the square-to-the-deck number beside it (real: -5
  to +11 cm) but do not hold to it.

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

## Limits

- **The height scale.** The sailor's height in the picture is his ankle-knee-hip-shoulder-eye path / 0.897. In a
  side view the part of the body that hangs toward the camera (outboard) is not seen, so the path is short and
  the height in pixels too small: shares of the height (boom / height, the hands in cm) are upper bounds. A body
  line 70 degrees over with half its lean toward the camera shortens the path by up to a quarter. The probe's side
  picture has the same projection; for a like-for-like reading it should take the height the same way.
- **Mast foot to the strap**: measured with the height scale (05, 08) it is 38 to 52 cm, along the board in board
  lengths (04) 0.26 to 0.28, which is 0.61 to 0.66 m only if 04's board is 2.35 m long (not known). The ankle stands
  about 5 to 10 cm behind the strap's middle (estimate). 05 at 36.0 reads 68 cm: its board is seen more from ahead.
- Side views are not all square to the board: 08 is a fly-by (the angle changes from 2.6 to 3.2 s, the rake with
  it, 25 to 39); 04 is filmed from a boat on the leeward side, a little above the water.
- Marks are by eye, on gridded crops: +-3 to 5 px on the 360 px frames (a joint angle +-5 degrees; the hips' height
  +-0.04 leg), +-10 px on the 1080 px frames. Quality: g on 08 2.6 and 2.8, f on the rest; nothing p is used.
- The body tracker (`tools/video/pose_track.py`) could not be used: its model and its outputs are not on this PC
  (only the video of 07 is in `WindsurfingMMZB-videos`).

## Second pass: the frames, the changes, what was dropped

Per frame (from `video_stance.md` in `.sim_output/stance/`; empty = not readable from that view):

| Frame | View | Power | q | Rake | Lean (seen) | Lean, lower mast | Boom m | Boom / H | Hang (to mid-trunk) | Hang (to centre of mass) | Hang (seen) | Hands over eyes cm, deck | Hands over eyes cm, body | Hands over shoulders (torso) | Arm to trunk | Elbow f | Hips up | Hips out | Trunk | Trunk (seen) | Hip angle | Knee f | Loop cm | Mast foot to front ankle cm | Mast foot to front foot, board lengths |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v08_t2.6 (new) | side | light | g | 25 | | | 0.90 | 0.51 | 65 | 62 | | -0 | -10 | +0.47 | 98 | 174 | 0.25 | 0.95 | 12 | | 107 | 158 | | 49 | |
| v08_t2.8 | side | light | g | 34 | | | 0.88 | 0.50 | 70 | 67 | | +7 | -5 | +0.65 | 105 | 175 | 0.18 | 0.98 | 15 | | 108 | 166 | | 50 | |
| v08_t3.0 | side | light | f, top at the edge | 39 | | | 0.81 | 0.46 | 73 | 70 | | +11 | +7 | +0.79 | 114 | 167 | 0.14 | 0.97 | 5 | | 92 | 157 | | 52 | |
| v08_t3.2 | side | light | f, top at the edge | 38 | | | 0.88 | 0.50 | 73 | 70 | | +11 | +7 | +0.77 | 121 | 168 | 0.08 | 0.97 | 7 | | 87 | 154 | | 44 | |
| v05_t9.5 | side | full | f, top cut | 22 | | | 0.89 | 0.51 | 62 | 60 | | -5 | -5 | +0.25 | 103 | 156 | 0.27 | 0.96 | 0 | | 104 | 176 | 33 | 42 | |
| v05_t10.5 | side | full | f, top cut | 23 | | | 0.88 | 0.50 | 64 | 62 | | +5 | +3 | +0.50 | 105 | 165 | 0.26 | 0.97 | 2 | | 107 | (p) | | 38 | |
| v05_t34.5 (new) | side, upper body | full | f | | | | | | | | | | +15 | | 127 | 143 | | | | | | | | | |
| v05_t36.0 | side | full | f, top cut | 27 | | | (p) | | 61 | 58 | | (p) | (p) | | | 158 | 0.22 | 0.97 | (p) | | (p) | 167 | | 68 | |
| v04_t10.0 (new) | side, leeward, rig only | full | f | 24 | | | | | | | | | | | | | | | | | | | | | 0.28 |
| v04_t20.0 (new) | side, leeward, rig only | full | f | 28 | | | | | | | | | | | | | | | | | | | | | 0.26 |
| v07_t1.0 (new) | ahead | light | f, top cut | | 19 | 30 | | | | | 62 | | | | | | | | | 9 | | | | | |
| v07_t3.0 (re-marked) | ahead | light | f, top cut | | 15 | 21 | | | | | 60 | | | | | | | | | 8 | | | | | |
| v07_t5.0 (new) | ahead | light | f, top cut | | 14 | 30 | | | | | 58 | | | | | | | | | 11 | | | | | |
| v14_t52 (new) | astern, a little to leeward | full | f | | 26 | | | | | | 64 | | | | | | | | | 9 | | | | | |

What changed against the first pass:

- **08's hips re-marked** on 5 px grids at the thigh's axis under the waist: 2.8 (284, 367), 3.0 (260, 378),
  3.2 (232, 398). The hips' height on 08 is now 0.08 to 0.25 (was 0.09 to 0.17): still below round 1's 0.2 to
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
