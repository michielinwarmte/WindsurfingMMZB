# V1 notes (the shoulder): step 1, measuring (Claude Sonnet 5.5, 19 Dec 2026)

Branch `graphics/stance-v1`. Next V1 agents: add your sections below.

## Run it again (after each mend)

From the repo root (`GODOT`, `BLENDER` as in COMMON.md section 2; the first Godot run in a new folder needs
`"$GODOT" --headless --path Game --import` once):

    mkdir -p .sim_output/stance_v1
    for c in autopilot player; do "$GODOT" --headless --no-header --path Game -s "$(pwd)/tools/stance/dump_arm_pose.gd" -- --controller=$c --wind=18 --time=20 --out="$(pwd)/.sim_output/stance_v1/pose_$c.json"; done
    tools/blender.sh tools/stance/arm_girth.py --json="$(pwd)/.sim_output/stance_v1/girth.json"

`dump_arm_pose.gd` sails the probe's beam reach (twa 90, starboard, default gear, open water) to 20 s (the probe's
measuring window is 15 s on) and dumps every bone's rest and posed global transform (board axes, metres), the
solved pose (`SkinnedSailor.target_global`). `arm_girth.py` loads `Game/assets/models/sailor/sailor.glb`, lays each
bone as posed*rest^-1 on Blender's own rest (checked: bone heads agree with the game's to 0.0000 m, both poses), cuts
the `Body` skin square to the bone and prints rest against posed. Nothing is saved but the optional `--json`.
After a mend of the skinning rebuild the glb first (`tools/blender.sh tools/blender/build_sailor.py`); after a mend
in `skinned_sailor.gd` re-dump the poses.

## Choices (nobody to ask)

- Cuts at 10, 25, 40, 60, 80 % of the upper arm (shoulder to elbow) and 20, 50, 80 % of the forearm (elbow to wrist).
- The cut through the armpit joins the torso when the arm is raised, so the arm's skin is taken as the faces whose
  corners weigh at least 0.25 on that side's arm bones (upperarm, its twist, lowerarm, its twist, hand), the piece of
  the cut nearest the bone is kept, and **girth = the perimeter of its convex hull**. A dent is not counted, so a pinch
  is if anything under-reported. The plain loop length is not usable near the shoulder (open at the torso).
- Both poses are one frame at 20 s (not a median); "player" = `--controller=player` (hands-off, push 0.75; the race
  fleet stands as his board does).
- Face width = the head bone's skin (weight > 0.5), x extent in the cheek band (40-70 % of the head's height, front
  half): **14.1 cm** (head 23.1 cm high; widest span of the head 17.7 cm).

## Table: rest against posed, girth in cm (loss %, + = thinner)

| cut | rest cm | auto L cm (loss %) | auto R cm (loss %) | play L cm (loss %) | play R cm (loss %) |
|---|---|---|---|---|---|
| u10 | 37.0 | 39.8 (-7.6) | 37.0 (-0.0) | 41.2 (-11.4) | 37.3 (-0.7) |
| u25 | 41.6 | 36.0 (+13.3) | 42.8 (-3.0) | 36.2 (+12.9) | 43.3 (-4.1) |
| u40 | 32.1 | 31.9 (+0.8) | 31.6 (+1.5) | 31.9 (+0.8) | 31.9 (+0.6) |
| u60 | 31.1 | 30.6 (+1.5) | 30.5 (+2.0) | 30.1 (+3.2) | 30.0 (+3.5) |
| u80 | 28.0 | 27.3 (+2.6) | 27.1 (+3.4) | 26.1 (+6.8) | 26.1 (+6.8) |
| f20 | 24.7 | 24.3 (+1.4) | 23.6 (+4.7) | 24.2 (+1.9) | 23.8 (+3.9) |
| f50 | 20.1 | 19.6 (+2.3) | 18.4 (+8.4) | 19.5 (+3.0) | 18.6 (+7.4) |
| f80 | 15.1 | 14.8 (+2.3) | 14.1 (+6.8) | 14.7 (+2.9) | 14.2 (+6.1) |

(`u` = upper arm, `f` = forearm; L/R = left/right arm; full numbers in the script's output.)

## Where the thickness goes

- The 18 kt beam reach does **not** pinch the arm as badly as the plan expected: no cut loses more than 13.3 %.
- The worst: **u25, left arm: -13 %** (41.6 -> 36.0/36.2 cm), in both poses: the deltoid's bulge (41.6 cm at rest, 30 %
  above the 32 cm of the mid arm) is flattened when the arm is raised. The right arm's u25 does not lose (+3 to +4 %
  thicker). So the loss is in the first third of the upper arm, but on one side only (the arm on the sail side; the
  starboard-tack reach).
- Next: the **forearm of the right arm** 7-8 % (f50, f80, both poses), and the **player's upper arm at 80 %** 6.8 %
  (the elbow end; the autopilot 2.6-3.4 %). Everything else is 0.6-4.7 %.
- u10 gets 7-11 % *thicker* on the left (the shoulder cap rides up): a change of shape, not a loss.
- Equivalent round width of the mid upper arm (u40, 32 cm hull girth / pi) = 10.2 cm = **0.72 of the face's 14.1 cm**
  (posed the same); the forearm (f20 24.7 cm / pi = 7.9 cm) = 0.56 of it. So the done-when line's 0.75-0.95 is
  a little short even at rest by this definition (0.72), if the picture's width means the hull's mean diameter;
  a silhouette from ahead is wider or narrower depending on the camera: not measured here.

## What I could not verify

- Whether this convex-hull girth is what looks "thin" to Max in the picture: a flattened (oval) section keeps its
  girth when the arm is seen edge on and looks thin. Step 4's pictures should settle it; if the numbers say "fine"
  and the pictures say "thin", measure the silhouette width from the camera (not the girth) next.
- Vest and lycra at the armhole (not measured; the vest and lycra kit meshes are skinned too).
- One frame per pose (20 s), not the whole measuring window.

# V1 steps 2 and 3: the mends (Claude Opus 5.5, 19 Dec 2026)

Commits on `graphics/stance-v1`: `a7a4851` (2a + the picture tool), `bb649e6` (2b), the step-3 commit after it.

## Run it again

As step 1 (re-dump the poses after a change in `skinned_sailor.gd`; rebuild with `tools/blender.sh
tools/blender/build_sailor.py`, 8 s, bit for bit reproducible here), then:

    tools/blender.sh tools/stance/arm_picture.py "--json=<file>" ["--sheet=<file.jpg>" --close_m=0.55 --centre=upperarm_r] ["--glb=<older glb>"] [--bare]

`arm_picture.py` (new): the arm's **silhouette width across the picture** (the skin cut by the plane that holds the
line of sight; u50 = the upper arm's middle, f25/f50 the forearm) over the face's width (14.1 cm), from four
orthographic cameras: `ahead` (from the bow), `side45` (windward, 45 degrees toward the bow, the videos' camera),
`windward` (square), `follow` (the game's follow camera, `camera_rig.gd` 6 m behind, 2.2 m up); "-" = the bone
within 30 degrees of the line of sight. The skin is **pushed out as `sailor_suit.gdshader` does** (neoprene 4 mm,
arm bulk, wrist; girth 0 = the thinnest racer; `--bare` for the mesh alone). Also the **true cross-section** at
25 and 33 % of the upper arm (whole skin within 8 cm of the bone, narrowest/widest caliper: an oval shows), and
the **armhole check** (kit vertices within 14 cm of the shoulder that lie under the posed skin: the skin through
the vest or lycra). The poses: `.sim_output/stance_v1/a/` (with 2a).

## What step 1 missed, measured first

- The arms are **not raised against the trunk** at 18 kt: the upper arm is 14-27 degrees (front, right arm) and
  40-42 (back, left) from the chest's own down; rest has 39. The trunk leans back; the boom is ahead of the chest.
  So the plan's cause (arms raised, collarbone left behind) does not happen in this pose.
- The upper arm's twist bone turns 1-8 degrees: no candy-wrapper there. The forearm's turns 44-47 (a hand roll
  of about 90 degrees): that is the right forearm's 7-8 % (f50) of step 1's table.
- Real deformation: the right (front) arm swung *in* toward the trunk flattens on its inside at a third of its
  length (section u33 narrowest 11.0 -> 9.2 cm, -16 %); the left arm's u25 "loss" (13 %) is mostly the rest cut
  catching the armpit's fold (its true section does not shrink: 9.0/13.6 -> 9.9/14.0 cm).
- The skin went through the vest (up to 9 mm) and the lycra (up to 15 mm) at the bottom of the left armhole.

## Mends and their numbers (18 kt, autopilot / player)

| | before | after |
|---|---|---|
| girth table, worst cut | u25 L 13.4 / 13.0 % | u25 L 9.5 / 9.5 %; next f50 R 8.4 / 7.4 % (forearm twist) |
| section u33 R narrowest (rest 11.0 cm) | 9.2 / 9.8 | 11.3 / 11.0 |
| silhouette u50 / face, all views | 0.78-0.85 / 0.76-0.85 | 0.78-0.85 / 0.75-0.85 |
| forearm f25 / f50 / face | 0.60-0.64 / 0.51-0.55 | same |
| skin through vest / lycra, left armhole | 8.4-8.9 / 9.5-15.2 mm | 0 / 0 (right vest 1.3-2.6 mm, as before) |

Bare mesh (no suit push) u50 is 0.68-0.85: the neoprene's push is what brings the arm into 0.75-0.95.
Windward: the upper arm is end on (autopilot) and the forearm foreshortened (0.40-0.42 is the cut, not the arm).

- **(a)** `skinned_sailor.gd` `_lay_clavicle`: the collarbone turns by a third of the arm's elevation above 30
  degrees (Inman, Saunders and Abbott 1944, J Bone Joint Surg 26:1-30), less the rest pose's share, about its own
  head. At 18 kt under 3 degrees: no change in any number. Kept: it acts where the arms rise (upright, light wind).
- **(b)** `sailor_rig.py`: `smooth_shoulder_weights` (shoulder bones' shares smoothed 7-12 cm round the joint;
  alone it changed nothing measurable) and `firm_upper_arm_weights` (the trunk's share of the upper arm's own skin
  moves to the arm from 12 to 32 % of its length, only 0-1.2 cm outside the shoulder joint): this is the mend.
  Without the outside limit the vest folded at the armpit (sheet `.sim_output/stance_v1/b/after_shoulder_r.jpg`).
- **(c)** not done: the upper arm barely rolls (1-8 degrees). The forearm's twist loss (8 %) is within the limit.
- **Step 3** `sailor_kit.py` `ARMHOLE_TILT_DEG = 5`: a second armhole plane, tilted inward below the joint, cuts
  vest and lycra deeper under the arm. Cost: the armhole's lower rim is a little less tidy at 0.3 m
  (`.sim_output/stance_v1/b/armpit_l_tilt5.jpg` against `armpit_l.jpg`).
- **Arm bulk**: no build change. With the suit's push the thinnest racer's upper arm is 0.75-0.85 of the face;
  the racers' girth (0-2.2 cm, `sailor_kit.gd`) adds up to +0.3, so big builds already pass 0.95.

## Not verified

The game's own close picture (these are Blender pictures of the game's bone pose, with the shader's push
computed, not rendered by Godot); one frame per pose; 12 and 24 kt; whether Max still finds the arms thin (the
yellow vest's bulk and the dark sleeves at the follow camera may be what reads as thin: `.sim_output/stance_v1/game/auto_a_t020.0.png`).

## Other winds (a check, not the done-when's 18 kt; poses in `.sim_output/stance_v1/winds/`)

Before (the sailor at `35ac73a`, `--glb=`) -> after, autopilot / player:

- **12 kt** the arms *are* raised against the trunk (elevation 62-69 degrees): the collarbone lifts about 9
  degrees. Worst cuts: u25 L 15.2/15.1 -> 11.1/10.9 % (of which (a) 0.2); **u80 L 11.0/10.6 % unchanged** (the
  elbow end, 6 cm from a sharply bent elbow, untouched by these mends: the elbow's own skinning, next work);
  vest through the left armpit 1.7/6.2 -> 2.4/2.1 mm.
- **24 kt** u25 L (player) 11.4 -> 9.6 %; lycra through the left armpit 18.8 -> 0 mm, vest 12.8 -> 8.0 mm
  (3 vertices). The autopilot's right upper arm lies across the chest (`winds/sheet_12_24.jpg`): the cut at u40
  catches the chest (67.7 %, the same before and after): a pose for the figure (P1, V2), not the skin.
- The game's own picture after the mends: `.sim_output/stance_v1/game/after_autopilot_t020.0.png`, `after_player_t020.0.png`
  (before: `auto_a_t020.0.png`). The vest's padded shoulders are wider than the arm that leaves them; that step may
  be what reads as "thin" from the follow camera (not verified).

# V1 step 4: the pictures next to real frames, and the measurement of "thin" (Claude Sonnet 5.5, 19 Dec 2026)

Sheets (JPG, 1920 wide, git-ignored; real frame on the left, game before/after on the right, autopilot on top, player below, 18 kt,
Godot's own renders, `Game/dev/figure_view.gd --single=1 --zoom=2.2`): `.sim_output/stance_v1/sheets/` `ahead.jpg` (real v07 3.0 s),
`side.jpg` (v08 3.0 s), `windward.jpg` (nearest real: v07 7.0 s), `close_from_ahead_windward.jpg` (v07 10.0 s),
`follow_players_camera.jpg` (the game's follow camera in main.tscn, 20 s, crop; real v08), `variety_after_front.jpg`/`_back.jpg`
(`Game/dev/sailor_model_view.gd --variety=1`, rest pose, after the mend). "Before" = the sailor of `35ac73a` (glb + bones json put in
temporarily, project re-imported, then put back; `git status` clean after). Scripts: `.sim_output/stance_v1/gd/run_*.sh`, `meas/sheets.py`.
Result: **before and after look the same** at 18 kt from all views (the mends act at the armpit/elbow, not in these poses).
No real frame from behind exists in `stance_ref`; the windward/follow rows use the nearest real view.

## Measurement: arm width against face, shoulders, chest (estimate: by eye on 2-6x zooms with a pixel grid, +-15 %)

Real: v07 t3.0 / t7.0 / t10.0 (1080x1920, arm seen from the front-side) and v08 t3.0 (360x640, side-on, low resolution; used only
for upper arm 0.64 and forearm 0.50 of face). Width = square to the limb at its middle, the silhouette. Game: autopilot, 18 kt, `ahead`
view (matches v07); before = after within the eye's error. Game upper arm/face is the Blender silhouette of step 2 (0.78-0.85;
in the picture the upper arm lies behind the vest's shoulder cap and cannot be measured by eye).

| ratio | real (range, mean) | game | game vs real |
|---|---|---|---|
| upper arm / face | 0.62-0.70, 0.66 | 0.78-0.85 (Blender) | +20 % (thicker) |
| forearm / face | 0.45-0.58, 0.50 | 0.53 (picture), 0.60 (Blender) | +5 to +20 % |
| shoulders / face | 2.06-2.5, 2.3 | 3.6 (vest + shoulder caps, 176/48.5 px) | **+57 %** |
| chest (trunk) / face | 1.9-2.05, 2.0 | 3.0 (vest at the chest, 144/48.5 px) | **+50 %** |
| upper arm / shoulders | 0.27-0.30, 0.28 | about 0.22 | **-21 %** |
| upper arm / chest | 0.32-0.34, 0.33 | about 0.27 | -18 % |
| forearm / shoulders | 0.22 | 0.145 | **-34 %** |
| forearm / chest | 0.23 | 0.18 | -23 % |

**Answer.** Against the face the game's arms are *not* thin (slightly thicker than real). The ratio furthest from real is the
trunk's: the game's shoulders are 3.6 faces wide and the chest 3.0 against real 2.3 and 2.0, so every arm share of the trunk is
20-35 % low (forearm against the shoulders the worst, -34 %). What makes the arms read thin: (1) the yellow vest with padded
shoulder caps (neither real frame has one: wetsuit or bare chest) is half as wide again as the real trunk; (2) the sleeve is
black and the cap beside it dark navy, so the arm's top edge merges into the shoulder (lighting, not girth; see the ahead/close
sheets); (3) the arm leaves the cap as a straight tube with the forearm's taper not shown against a bulky shoulder; (4) at the
player's follow camera (6 m, 2.2 m up) the sailor is about 75 px tall in a 1280x720 window, so an arm is about 4 px wide (estimate;
about 7 px in Max's 3137x1263 window). Pose is not the cause (arms 14-42 degrees from the chest's down, step 2).
Suggested next step (not done, not mine): slim the vest's shoulder caps/width toward 2.5 faces, or widen the arms and keep the
vest; check against v07 first. Not verified: the arm widths are by eye, a second reader should repeat them; v08 is too small for
shoulders/chest; whether the vest is the real racers' kit is for Max.

# V1 repair round (Claude Opus 5.5, 19 Dec 2026): contrast at the shoulder, the forearm, the vest

After the review (ANSUR II: the sailor is the right size; the vest is not slimmed; what reads thin is the dark shoulder
running into the black sleeve).

- **The shoulder panel** (`sailor_suit.gdshader`): the light chest-and-shoulder panel now runs down the outside of the
  upper arm, its seam at `shoulder_panel_outer_to` 0.22 of the arm on the outer line and 0.1 on the inner, as the grey
  panel of video 07 at 3.0 s does (`full_v07_t3.0.png`, `.sim_output/review_V1/v07_t3_sailor.jpg`). The arm's mark lies
  over it. The panel colours (`build_sailor.py` VARIETY, the names kept) are lighter, from the frame's sampled
  lightness (panel 0.30-0.63, black sleeve 0.10-0.12, sRGB): mesh grey 0.46, charcoal 0.34, navy (0.20, 0.27, 0.46),
  steel blue (0.38, 0.48, 0.60); was 0.08-0.32. Every one of the twelve sailors gets one of the four.
- **The forearm** (`forearm_bulk_m` 6.2 mm, was 1.3 x `arm_bulk_m` = 2.6 mm; fades with the build's girth as before):
  girth with the suit's push at rest (convex hull, `arm_picture.py`) f20 28.8 -> 31.1 cm (+8 %), f35 27.2 -> 29.5,
  f50 24.5 -> 26.5 (ANSUR II flexed forearm 31.0). Hand, wrist joint and bones unchanged; upper arm u40 35.5 unchanged.
  In the picture the forearm's belly is now 0.66-0.70 of the face (was 0.60-0.65), its middle 0.56-0.60: the belly is a
  little over the plan's 0.65 (the plan's range and ANSUR disagree; the real frames by eye read 0.45-0.58).
  Posed, the player's right f20 reads 22.1 (a cut beside the bent elbow; f35 27.9).
- **The vest at 24 kt**: `ARMHOLE_TILT_DEG` 5 -> 7. Left (front of the armpit) 8.0 -> 1.0 mm; but the right armhole's
  front at 24 kt (player) 2.8 -> 5.2 mm (one vertex, 7 cm below and 8 cm ahead of the joint, where the tilt cuts
  little); 18 kt right 2.6 mm unchanged (the vest's shoulder strap, not the armhole); 12 kt 1.6-3.5 mm.
- **Pictures** (Godot's own; before = the branch at 4f82d87, `gd/after`; after = `gd/repair`; real frame on the left):
  `.sim_output/stance_v1/sheets/repair_ahead.jpg` (v07 3.0 s), `repair_close_from_ahead_windward.jpg` (v07 10.0 s),
  `repair_follow_players_camera.jpg` (no real frame from that camera; v08 is a different angle). Judged by eye: the
  shoulder is now a light dome and the black arm leaves it with a clear edge, at the follow camera too; the light dome
  also shows the shoulder's size more. Sampled on the player's close picture (same pixel): the cap's lightness 0.18 -> 0.49,
  the sleeve stays black.
- The twelve sailors (`sailor_model_view.tscn --variety=1`, rest pose; before above, after below):
  `.sim_output/stance_v1/sheets/repair_variety_front.jpg` and `_back.jpg`: every one now has a light shoulder
  against the black sleeve (the navy panels the weakest, blue-grey).
- Tests: sailor 61/61, figure 30/30, check 655/0, unit 1523/1524 (the known red). Not verified: whether Max now
  reads the arms as thick enough.
