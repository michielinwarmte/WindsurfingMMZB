# The stance on the video frames, measured again (P0 step 7, first pass)

Written 19 Dec 2026 on `stance/candidate`. Scripts: `.sim_output/stance/measure.py` (marks, numbers,
overlays), `crop.py`, `gridsheet.py`; numbers in `.sim_output/stance/measure.json`; overlays (not in git,
real people) in `.sim_output/stance/video_overlays/sheet_1.jpg` and `sheet_2.jpg`.
**This pass is short of the plan's target**: 7 usable frames from 3 videos (6 side, 1 from ahead), not
12 from 4. It ran out of its 30 minutes. A second pass must add frames (list at the end).

## Method (ten lines)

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

## Frames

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

## The result, against round 1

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

## The three numbers I trust least

1. **Hips above the ankles on 08 (0.09)**: the hip mark sits at the shorts' lower seam in the 3.0 and
   3.2 overlays; a hip joint 8 px higher gives about 0.2, round 1's figure. This also closes the
   light hip angle (83 to 92) too much. Use round 1's 0.2 to 0.3 until re-marked.
2. **Lean 17**: one frame, the mast bent, the camera ahead and to windward, no horizon. Keep round
   1's 24 (and INDEX's median 27.9 from `front_view.py`) as the target.
3. **Rake on 05 (22 to 27)**: the mast top is out of frame, so the line is to the highest visible mast
   point and the mast bends aft above the boom; real rake is larger. The 08 frames (34 to 39) are
   the reliable ones; at 3.0 and 3.2 the top touches the frame edge too.

## What these frames cannot give, and where to look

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
