# Track B (the sailor's body): notes

Branch `graphics/sailor-model`, folder `WindsurfingMMZB-graphics-body`. Brief:
`briefs/wave1_B.md` (in the lead's folder). Updated at every commit, so a stopped run can be picked up.

## Done

- **B1.1 (the builder)**: `tools/blender.sh tools/blender/build_sailor.py` rebuilds
  `Game/assets/models/sailor/sailor.glb` and `sailor_bones.json` from nothing in about 3 seconds
  (parts: `sailor_mpfb.py`, `sailor_fit.py`, `sailor_rig.py`, `sailor_zones.py`). MPFB 2.0.18 loads
  under `tools/blender.sh`'s `--factory-startup` when the script switches it on with
  `addon_utils.enable(..., default_set=True)` (with `default_set=False` its register() fails: it reads
  its preferences before they exist). So no separate start script is needed. If MPFB is missing the
  builder prints the URL, the SHA-256 and the install command, and exits 1.
- The fit lands every one of the ten lengths of `FigureSkeleton` at H = 1.75 m to 0.0 mm (the builder
  prints the table and exits 1 if any is more than 1 cm off).
- Godot imports it as `sailor (Node3D) / Sailor (Node3D) / Skeleton3D / Body (MeshInstance3D)`:
  59 bones, one surface `body_suit`, 27 036 triangles, UV2 present (0 to 1).

- **B1.2 (the body)**: `Game/tests/unit/test_sailor_model.gd` (8 tests, about 2 150 asserts, all
  green): one Skeleton3D, every bone of the list at its place, the ten lengths within 1 cm of
  FigureSkeleton's (measured again in Godot; the feet on the mesh itself), facing -Z with the right
  hand on +X, 27 036 triangles, four weights a vertex, the names of SKELETON.md, the zones in UV2.
  `SKELETON.md` and `sailor_model.md` written (licences quoted from the makers' pages and files);
  `sources_body.md`, `physics_requests_body.md`. The view `Game/dev/sailor_model_view.*` (eight sides
  and close-ups, `--looks=clay,warm,cold`); the clay pictures in `pictures/body/`.
- Found on the way: Blender's UV v runs up and glTF's down; the exporter writes 1 - v, so the zone
  arrived in Godot as 7 - zone. The builder now stores 1 - value; the test checks the zones in Godot.

- **B1.3 (first materials)**: `Game/windsurfer/sailor_suit.gdshader`: neoprene or skin per pixel from
  UV2; `sleeve_to`, `leg_to`, `accent_colour`, `skin_colour` as instance uniforms (one material for
  the fleet); collar with a lighter band, red cuff bands, a shoulder seam, wet shine (clear coat at
  35 %), eyes, nails. Proven in Godot: the view's pictures of the short and the full suit from the
  same mesh (`pictures/body/sailor_warm_*.jpg`, `sailor_cold_*.jpg`); the test checks the shader's
  numbers and the outfits. 9 tests green.
- Fixed on the way: the zone is a flat varying (a triangle across two zones takes one); the torso
  takes the collar band too, else the band's lower edge was jagged where torso triangles reach up.
  A first leg seam at the hip read as a belt line: removed.

## Wave 2 (brief `briefs/wave2_B.md`): B2.0, then B2.2, then B2.1

- **B2.0 (the body in a sailor's poses), done.** `Game/dev/sailor_model_view_poses.gd`
  (`SailorModelPoses`) sets ten poses on the view's `Skeleton3D` the way SKELETON.md section 6 tells
  track F to: limbs reach a target with two bones, the upper arm and the thigh only swing from their
  parent, the forearm and the shin lie in the elbow's or the knee's hinge, the twist bones turn by
  half the roll. Poses: rest, on the boom (elbows 165 and 90 degrees), hiked (video 08: trunk back
  20, hips 102, knees 129; the ankles 30 degrees pointed, an estimate), crouched (knees 80, shins 30
  forward), twisted (chest 40 against the hips, head 70 more), the wrist rolled +-90 degrees from the
  forearm's own roll, on the toes (heel up 35, toes 35 up), on the heels. `tools/screenshot.sh
  res://dev/sailor_model_view.tscn .screenshots/sailor/poses.png 6000 --settings=defaults --poses=all`
  makes one sheet per pose (four views, four close-ups at its weak spots) and prints the skin's
  numbers; the sheets are in `pictures/body/poses/`. The numbers come from skinning the mesh on the
  CPU from the poser's own bone places (`skinned_vertices`, `skin_stats`), because
  `bake_mesh_from_current_skeleton_pose` read the bones of the pose before (the skeleton updates a
  frame later): the first run's numbers were all one pose late.
- Two tests (`test_sailor_model.gd`, 11 tests): every pose within 48 collapsed and 100 folded
  triangles (inside the deep creases), the head, neck, back and the twist bones' flesh whole (at most
  2 triangles); the rolled wrists: 90 degrees, the twist bone at 45, the forearm and hand whole.
- Mended: the ankles' and wrists' weights now pass from the limb to the foot or hand as a smooth
  curve along the limb, the same all round (`sailor_rig.smooth_joint_weights`). MakeHuman's own
  changed unevenly round the ring (0.35 to 0.67 at one height). Honest result: it did not remove the
  small fin at the back of the ankle on tiptoe (that is the heel rising into the Achilles, below);
  the collapsed triangles of the foot on tiptoe went from 5 to 3. Kept because even weights round the
  ring are better for the wrist's roll and for kit made from the body's faces.

### B2.0: the numbers per pose (collapsed / folded triangles of 27 036; the rolls the twist bones took half of)

| Pose | Collapsed | Folded | Where | Rolls (degrees) |
|---|---|---|---|---|
| rest | 0 | 0 | | |
| on the boom, elbows 165 | 4 | 2 | armpit (inner) | forearm 50, upper arm 4 |
| on the boom, elbows 90 | 26 | 24 | the elbow's inner crease, the wrist bent 90 | forearm 9, upper arm 2 |
| hiked | 25 | 26 | the groin crease (hips 78 degrees bent) | thigh 21, upper arm 9, forearm 50 |
| crouched | 38 | 76 | the groin, the back of the knee (both deep creases) | thigh 18, upper arm 24, forearm 51 |
| twisted | 1 | 2 | under the jaw | forearm 45 |
| wrist rolled +-90 | 4 | 2 | armpit (none in the forearm or hand) | forearm 90 |
| on the toes | 16 | 82 | the top of the toes' base (the toes bent up 35) | |
| on the heels | 10 | 12 | the ball of the foot | |

### B2.0: what is still not good, and why

1. **The back of the ankle** creases with a dent when the foot points 30 degrees (hiked) and pushes a
   small fin out at the back on tiptoe (heel up 35). The heel bone rises toward the calf about the
   ankle joint 5 cm in front of it; skin weighted half to each moves half way and is pressed in.
   Real skin creases there too, more softly. A fix needs a helper bone for the Achilles or a
   corrective shape, neither of which the game drives today. On the board the feet point little.
2. **The front of the knee and the point of the elbow** go sharp-cornered at 50 degrees and more of
   bend (linear blend skinning loses volume on the outside of a hinge). The same fix as 1.
3. **The deep creases** (the elbow's inside at 90, the groin at 80 to 100, the back of the knee at
   100) collapse; hidden in the fold, as flesh pressed together would be.
4. **A wrist rolled 90 degrees** thins the forearm a little half way and at the wrist (each about
   8 % by the maths of two blended turns 45 degrees apart). One twist bone turned by half is the best
   one bone can do; two twist bones per forearm would halve it but need track F to drive them.
   The game's own roll on the boom is about 50 degrees (palm down), so it stays at about 3 %.
5. Upper-arm and thigh rolls stay small (24 and 21 degrees at most) with "the upper arm with the
   chest's roll, the thigh with the pelvis's": the rule in SKELETON.md works for these poses.

- **B2.2 (hands and feet), done.** `tools/blender/sailor_hands.py` works out the poses from the rest
  bones and the builder writes them into `sailor_bones.json` (`hand_poses`, `foot_poses`; SKELETON.md
  section 9 and the note at its top for track F). The grip: the boom's grip tube (16.5 mm radius,
  read from `build_rig_models.py`) across the base of the fingers on the palm side, 6 mm into the
  palm; each finger laid as chords round a circle 26.5 mm from the tube's axis (relaxed hook, 2 mm
  of air), the tips bending 0.6 of a full wrap; the thumb under the tube. The open hand: 6, 10, 6
  degrees a joint. The toes: flat, pressed (-18), lifted (+30) about the body's crosswise axis (the
  toe bone's own x axis is 30 degrees off it). The view: `--hands=1` (the arms as on the boom, a
  bar of the grip's diameter at each hand's tube place, both hands from six sides, the open hand)
  and `--feet=1` (the three toe poses on a deck under a strap-sized band); pictures in
  `pictures/body/hands_feet/`. Two tests: every pose names 15 real bones of its hand (or the toe
  bone), unit rotations, the toes go straight down and up alike on both feet; the grip's middle and
  last finger joints lie 26.5 mm +- 6 mm from the tube's axis and outside the tube (13 tests green).
- Choice: **the thumb under the tube**, as the brief says ("overhand, thumb under"), although
  research/hands_grip.md's list for the animator says the thumb rests on top (its source says
  thumbs under grab and pull, thumbs on top push away). Under is the grip that holds when pulled.
- Found for track F: the grip's tube is 0.106 m from the wrist joint, FigureSkeleton's fist point
  0.061 m: the game must lay the hand by `tube_centre`, not by HAND_RATIO (SKELETON.md, top).
- Not good yet: the strap band in the feet pictures is a flat box: it rests on the instep's height
  under its middle and stands a few millimetres clear of the foot's outer edge.

- **B2.1 (the kit), done.** `tools/blender/sailor_kit.py` (called by the builder): Kit_Vest,
  Kit_Lycra, Kit_Harness, Kit_Shoe_L/R skinned (the body's faces in a generous region, cut cleanly
  by planes with Blender's bisect, which blends the weights at the cut; pushed out along the normals
  by the layers under them; decimated; given thickness by Solidify); Kit_Helmet, Kit_Glasses on
  `head`, Kit_Hook on `pelvis` (rigid). 9 079 triangles, `sailor.glb` 1.33 MB. The lycra's shader
  `Game/windsurfer/sailor_lycra.gdshader` (colour, number 0 to 99 from seven-bar digits of our own);
  the glb's import gives `Body` and `Kit_Lycra` their shader materials. The view shows the outfit's
  parts (`--looks=warm,cold`; clay hides them), the close-ups now include the harness, and
  `--kit_close=1` gives the pose sheets close-ups of the head, a hand, a foot and the harness.
  Pictures in `pictures/body/kit/`. Three tests (16 in the file): every kit part by its name, kind
  and bone, within 10 000 triangles and 6 MB, bare feet in the warm outfit; the lycra's and the
  body's shaders arrive by themselves; the hook.
- **Choices**: layers from the skin wetsuit, vest, lycra, harness (research/impact_vest_lycra.md
  supports vest over wetsuit and harness over vest; the lycra's place was not found; the harness
  outermost keeps the hook free, the lycra's hem is tucked under it). The helmet gets a short peak
  because the plan asks for a brim (the research's example has none). Upright armhole cuts applied
  only above 1.2 m (planes square to the hanging arm sliced the whole torso). Solidify without "even
  thickness" (it pushed a 10 cm spike out of the harness's back). The lycra 6 mm off the vest (2 mm
  let the vest poke through when the arms rose).
- **Found for track F (SKELETON.md, top, point 5)**: FigureSkeleton's hook point is about 6 mm
  inside this body's belly. The hook's mouth is built at its height 3.9 cm further forward; the list
  has both (`kit.hook.mouth`, `kit.hook.figure_skeleton_hook`).
- **Not good yet (B2.1)**: the helmet reads as a round bowl (an ellipsoid fitted to the skull, no
  ear pieces or chin strap); the glasses are one wraparound band; the digits look like a digital
  clock's; one small grey patch of the vest shows through the lycra at the left armhole with the
  arms raised; the hiked pose's harness close-up is cut by the close-up camera's clipping (a picture
  fault); the vest's foam blocks are hidden under the lycra except at the collar and shoulders; the
  shoes are the foot's shape 4 mm out (no sole edge, no split toe of their own). Not done (time):
  the wetsuit's panels, seams, knee pads, zip and made-up mark. The body under the kit is not
  hidden: nothing showed through in the rest, boom and hiked poses.

## Wave 3 (brief `briefs/wave3_B.md`; started before milestone 2's join): B3.0, then B3.1

Started from the merge of `origin/graphics/overhaul-18dec` (milestone 1 joined, 1246f0d). Track F
builds on wave 2's model (1c6681d): nothing of it is renamed or removed, only added (SKELETON.md, top).
The lead's message mid-run (the team: "the helmet is now a WW2 one, Michiel dislikes it", "details like
real life") put the helmet first and asked for every part to be built from references.

- **B3.0, done** (commit after this note): the helmet (skate-style shell after ION Hardcap Select,
  GUN Gust, Simba Sentinel, Decathlon KS 500: cut round the ears, ear pads, vents, strap and buckle,
  dial, matt dark, no peak), the shoes (voxel-remeshed round toe box, flat sole band, cuff, seams,
  weights from the nearest skin), the race digits (Pillow, our own bold lettering, automatic black or
  white), the spreader bar (steel bar on a pad over the harness's new front opening, a flat 22 x 10 mm
  J hook; the mouth did not move: test), the vest cut away under the lycra (no patch in the boom
  pose), the wetsuit's panels, seams, stripe, knee pads, zip and mark from new mesh attributes
  (CUSTOM0/1: rest place, limb length, way round), the bands from the mesh's own limb length, the
  licence wording checked word for word. New kit shader `sailor_kit_part.gdshader` and 17 materials
  (`tools/blender/sailor_materials.py` writes them and the import's list). Where the footstrap lies
  (`kit.strap`): bare foot 5.6 cm, shoe 6.6 cm under it. 20 tests green. Pictures:
  `pictures/body/wave3/`.
- Tried and changed: a 1.2 cm helmet peak (read as a loose plate from the side: removed); a ring
  crossed by a wave as the mark (read as a "no entry" sign: two stacked waves now); the strap 3 cm
  behind the ball (the bare foot stood 6.6 cm under it: 2 cm now); shoes 4 mm off the skin (6.6 ->
  shoe 7.3 cm under the strap: 2.5 mm now).
- **Choice: no second forearm twist bone** this wave. The 90 degree roll thins the forearm about 8 %
  with one bone at half, but the game rolls about 50 degrees on the boom (3 %), and a second bone
  needs track F's code. The design that keeps wave 2's code working, for later: two new bones,
  children of `lowerarm_twist_*` (same axis), one at a third of the forearm and one at its end;
  weights split so that, left at rest, they turn with `lowerarm_twist_*` (half the roll: the same
  picture as now); the game then turns the first by minus a quarter of the roll and the second by
  plus a quarter, giving 0, 1/4, 1/2, 3/4, 1 along the forearm (about 2 % thinning at 90 degrees).
- Found: `tools/screenshot.sh` once ran 3 minutes and saved nothing while another Godot ran on the PC
  (track F's); running Godot directly with the same arguments took 6 seconds. The commands are in
  the next section.

- **B3.1, done** (commit after this note): the per-sailor colour numbers on every part
  (SKELETON.md section 10), four skin tones and colour tables (`variety`) and three builds (`builds`:
  height by scale, `girth_m` by shader) in the list; the view's `--variety=1` sheet of 12 and
  `--lod=1` table (61 / 25 / 15 / 12 % of the triangles at 5 / 15 / 40 / 100 m; Godot's own levels
  are used on the skinned meshes, so no lighter model was built); the helmet keeps its full mesh
  (its generated levels lost the shell at 40 m). Body and kit 38 987 triangles, glb 1.9 MB. 22 tests.
- Fixed on the way: the shoe's cuff band sat above the shoe (a sign); the toes poked through the
  thinner shoe (now a 2 mm clearance along the skin's normal after the smoothing); a faint box round
  the race digits (texture derivatives inside a branch: textureGrad with p's own derivatives); the
  view's pictures were narrower than asked on this screen (the sheet now takes the picture's size).

## Repair round 1 (the independent review of 8b235cc: `.screenshots/review/kit_b3/REVIEW.md`)

- Sunglasses (FAIL): rebuilt as a real pair (two superellipse lenses wrapped round the face with a nose
  cut, a frame with a bridge, temples back under the helmet's strap; gradient mirror lens) after the
  video 08 frame (wraparound sports glasses); off by default (`glasses_worn`), on for 3 of the 12 in
  the variety sheet. Mended.
- Eyes: white, iris and pupil from the eyeball's own direction (CUSTOM1). Mended (one face for all).
- Harness (FAIL): raised and tilted (back 1.05 to 1.25 m, 8 cm above the hook), made stiff (each way
  round as far out as its furthest point: it bridges the small of the back and the buttocks),
  weighted to pelvis and spine_01 only, matt grey with a dark edge; it stands over the lycra at the
  back. The bar a padded plate 28 x 7 cm with a 5 x 6.5 cm steel plate; the hook flat steel 5 cm wide.
  After the video 05 frames (grey hard shell above the hips) and the reviewer's harness references.
  The mouth did not move (test). Mended; the hiked pose no longer shows a nappy.
- Suit material: rougher (0.72 dry, 0.66 wet), specular 0.25, a weak broad water film, a little
  darker wet: satin, after video 05 and 07. The grey panel is now the chest-and-shoulder yoke of video
  07, bounded by a seam, with the sleeves' caps. Mended (judge on the pictures).
- Vest and lycra: the vest covers the trunk again and both are smoothed (12 steps, then pushed back to
  their distance from the skin): no chest, abs or navel; the lycra 5 mm loose over the vest, its hem
  flared 4 mm, just above the harness at the front. Mended.
- Item 6, done in part: the helmet's ear covers in the shell's colour reaching up under its edge with
  nine hearing holes (after the Forward WIP's clip-in ear pieces), slot vents, a flat dial in a
  cradle, a second tone over the crown (a shade of the helmet colour; its edges follow the shell's
  grid, a little stepped up close); builds 1.72 / 1.80 / 1.88 m with girth -6 / +5 / +12 mm; the
  shoes decimated less (1 000 triangles a side before the cuts; the vest, hidden under the lycra,
  pays with fewer). Not done: the shoe's sole (still a flat band), the helmet's vents as real holes
  (they are dark slots on the shell).
- The wrist in the "on the boom" test pose droops because the pose aims the hand down; the grip pose
  itself (fingers and thumb) needs no other wrist: the game should keep the wrist near straight
  (video 07).

## Repair round 2 (the re-check of 74e255c: `.screenshots/review/kit_b3_r1/REVIEW.md`, "ready: yes", minors)

- Helmet: the saw-toothed stripe replaced by a band along the whole lower edge (the grid's two lowest
  rows: its line is a row of the grid, smooth); the shell comes down over the ears (the Forward WIP
  "encloses the head completely") with a clip-on ear piece lying on the shell's own surface and nine
  hearing holes; a flat, flat-shaded dial in a cradle; vents as a dark opening in a lip. From the side
  and the front it reads as a water-sports helmet; up close the vents are still drawn on the shell,
  not cut through it.
- Shoes: a thin boot (2 mm off the skin, 4.5 mm over the toes' top and front), a low cuff 3.5 cm above
  the ankle joint, a grey sole 5 mm high that wraps 1.2 cm up round the toe and the heel (cut by
  tilted planes: a clean line), matt, smoothed again after the clearance and pushed out once more
  after the decimation; in the full suit the body's feet are drawn 3 mm smaller so no toenail shows.
  The instep under the strap is 6.4 cm (wanted 6.0 to 6.2; thinner let the skin through).
- Glasses: a tighter wrap (7.2 cm radius), squarer lenses tapering up to the temples, a half-rim frame
  along the top only, the bridge low, broad temples, a leash behind the neck; lenses drawn from both
  sides (the tight wrap lost faces to the winding before).
- Builds: big +2 cm girth (about +12 cm round the chest), medium +8 mm; the bar and hook move forward
  with the girth (girth_m on Kit_Hook).
- Not done: a second face; the harness's slightly wavy top edge in side view.

## Repair round 3 (the look at the joined game, `sailor_m3/REVIEW.md` in the lead's folder: harness a grey tub, vest through at the arms, a mannequin face)

- Harness: slim and dark, close to the body (8 mm off the skin, 6 mm thick), front band 8 cm, back 14 cm
  (higher at the back), a light edge binding, no stiffening (the wavy top edge is gone); the vest ends
  1.5 cm above it and the lycra is tucked under it, so it lies on thin lycra, not over the vest's bulk.
  The bar: a silver bar 26 x 3.5 cm on a dark pad, the hook's plate and hook on it (the mouth unchanged,
  now 2.3 cm wide). Seen from ahead and the side at close range in the view; not seen in the game here.
- Vest through the lycra at the arms: vest and lycra take their weights from the nearest skin after
  smoothing; the boom pose shows no vest through the lycra (the armhole's own cut edge is still a bit
  ragged close up).
- Helmet: glossy white by default with a near-black band along the edge; the colour table holds only
  white and bright colours. Glasses: one curved shield across both eyes, a frame along its top, thick
  temples. Brows on the face (CUSTOM1.x). No second face (would need a second head).

## Next (for a later wave)

- The second forearm twist bone (design above), once track F can drive it.
- The toe box keeps a faint shape of the toes and one toe tip shows a speck of skin with the toes
  pressed down (`--feet=1`): smooth the toe box once more after the clearance pass, or weight its
  front to the toe bone alone.
- The hook and bar do not take the girth: at +0.010 the harness's front ends meet the bar's ends.
- The glasses are still wave 2's straight band (not in this brief): a shaped frame and two lenses.
- How it all looks in motion in the game (track F lays the bones): not seen by this track.

## Choices made (and why)

- **MPFB's `game_engine` rig** (53 bones: three per finger, a `ball` toe bone per foot, UE-style
  names) rather than `default` (163 bones with face bones and toes with three joints each): it has
  what the brief asks (fingers, a toe bone) and nothing the game cannot drive. The six twist bones are
  added by the builder.
- **The fit**: MakeHuman's joints differ from the game's (Winter 2009): its upper arm is 7.2 cm
  shorter, its shoulder joints 3 cm lower and 3.2 cm wider apart, its hip joints 4.4 cm wider apart,
  its trunk 4.4 cm shorter. Done in two ways: (1) joints moved inside the flesh where the anatomy
  allows: shoulder joints 3.3 cm up and 1.6 cm in (the game's shoulder line is at 0.818 H, MakeHuman's
  at 0.801 H; the joint is now about 3 cm below the skin of the shoulder's top, a little shallow: watch
  the shoulder when the arms are raised, wave 2); hip joints 2.2 cm in each; (2) the flesh stretched
  along the limb as a bone scaled along its length would: trunk +2.4 %, upper arm +12.7 %, forearm
  -2.5 %, thigh -1.3 %, shin -2.7 %, foot +1.6 % long and -5.6 % high. Girth kept; hands, neck and head
  unchanged in size. The neck was NOT squashed (that would have been the other way to raise the
  shoulders); instead the trunk is stretched just enough that the head's middle lands 0.20125 m from
  the shoulder line.
- **The middle of the head** = the centre of the box round the vertices the head bone carries most.
  In the rest pose it is 4.4 cm in front of the shoulder line; the 0.20125 m is the straight distance.
- **The eyeballs** (MakeHuman's helper eyes, 144 vertices) are kept: without them the eye openings
  show the background through the head. Everything else of the helper geometry is deleted.
- **Twist bones** lie from the middle of their limb bone to its end and take a share of its weights
  that rises in a straight line from 0 at the root joint to 1 at the far joint. The game turns them by
  half the roll between the limb bone and the next bone (written in SKELETON.md).
- **The limb coordinate and the zone** go in a second UV map (Godot's UV2), not vertex colours: the
  glTF exporter drops colour attributes a material does not use, and colours may be converted between
  sRGB and linear on the way; a UV is exact. The zone is stored as (zone + 0.5) / 8 so all values stay
  between 0 and 1.

## Failed / open

- Nothing failed. Not verified: how the body deforms when posed (track F lays the bones in wave 2);
  the shoulder joint is about 3 cm under the skin of the shoulder's top (moved up to the game's
  shoulder line), which may fold the shoulder when the arms go above level. How it looks in motion on
  a person's screen.
