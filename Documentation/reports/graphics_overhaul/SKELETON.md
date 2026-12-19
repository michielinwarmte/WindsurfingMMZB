# The sailor's skeleton: what the game lays on FigureSkeleton's joints

> **New in repair round 3, for track F** (added only; no bone, attachment, zone or part name changed):
>
> 1. **`helmet_colour` now defaults to white** (glossy), and the list's `variety.helmet_colours` holds
>    only white and bright colours (no black, graphite or navy). New instance uniform
>    `helmet_band_colour` on `Kit_Helmet` (the band along the lower edge): alpha 0 (the default) picks
>    near black on a light helmet and a darker shade on a coloured one; alpha 1 sets it.
> 2. **The harness** is slim and dark (front band 0.94 to 1.02 m, back 1.04 to 1.18 m, 6 mm, close to
>    the body) with a light edge binding; `harness_colour` defaults to near black. The vest now ends
>    1.5 cm above the harness, the lycra is tucked under it.
> 3. **The spreader bar** is a silver bar 26 x 3.5 cm on a dark pad, with the hook's plate and hook on
>    it. The mouth did not move; `kit.hook.mouth_width_m` is now 0.023.
> 4. **The glasses** are one curved shield across both eyes with a frame along its top and thick
>    temples (still off unless `glasses_worn` = 1).
> 5. The vest and the lycra take their weights from the nearest skin after their smoothing (no change
>    to the skeleton).
> 6. Brows on the face (the body's shader, from `CUSTOM1.x` on the head's skin).

> **New in repair round 2, for track F** (added only; no bone, attachment, zone or part name changed):
>
> 1. **Set `girth_m` on `Kit_Hook` too** (the same number as on Body, Kit_Lycra, Kit_Vest, Kit_Harness):
>    the padded bar and the hook now move forward with the belly instead of being swallowed by the big
>    build. So the hook's mouth moves too: `kit.hook.mouth` + (0, 0, -girth_m) in model space.
> 2. **The builds** (`builds`): lean 1.72 m / -0.006, medium 1.80 m / +0.008, big 1.88 m / +0.020
>    (`variety.girth_m_range` now -0.008 to +0.022).
> 3. **In the full suit the feet are drawn 3 mm smaller** (the body's shader, when `leg_to` > 0.9), so
>    no toe shows through the thinner shoe; the full suit always comes with the shoes (D1).
> 4. **The shoes**: a thin boot with a low cuff 3.5 cm above the ankle joint; under the strap the shoe
>    stands **6.4 cm** (`kit.strap.*.shoe_top_m`), the bare foot 5.6 cm.
> 5. **The helmet**: the shell comes down over the ears with a clip-on ear piece and hearing holes;
>    the second tone is a band along the whole lower edge (smooth line); a flat dial in a cradle;
>    vents with a lip. **The glasses**: a half-rim sports wrap with a leash behind the neck.

> **New in wave 3's repair round 1, for track F** (added only; names, bones, poses, the hook's mouth
> and every earlier shader number unchanged):
>
> 1. **Sunglasses are off by default**: new instance uniform `glasses_worn` (float, 0 or 1, default 0)
>    on `Kit_Glasses`. At 0 the glasses are not drawn (their vertices collapse in the shader); set 1
>    for about one racer in four (the review, after the videos: most race without). `visible` on the
>    node still works too. The glasses are now a real pair: two lenses, a frame with a bridge,
>    temples (420 triangles).
> 2. **The harness** is a stiff grey shell tilted up at the back (front band 0.935 to 1.04 m, back
>    plate 1.05 to 1.25 m), weighted to `pelvis` and `spine_01` only (no thigh weights), with a dark
>    edge as a second surface. Its default `harness_colour` is now grey (0.30, 0.32, 0.35).
> 3. **The spreader bar** is a padded plate 28 x 7 cm with a steel hook plate on it; the hook is flat
>    steel 5 cm wide. `kit.hook.mouth` unchanged; `kit.hook.mouth_width_m` is now 0.027.
> 4. **The eyes** have a white, an iris and a pupil (`CUSTOM1` on the eyeballs now holds the direction
>    from the eyeball's middle; section 7b). One face for every racer.
> 5. The vest covers the trunk again and is smooth outside; the lycra lies 5 mm over it, smooth, its
>    hem just above the harness at the front (1.045 m) and under the back plate (1.03 m).
> 6. `Kit_Helmet` has a seventh surface (the second tone over the crown, a shade of `helmet_colour`);
>    its ear covers are in the shell's colour with hearing holes; slot vents; a flat dial in a cradle.
> 7. **The builds changed** (`builds` in the list; section 11): lean 1.72 m / -0.006, medium
>    1.80 m / +0.005, big 1.88 m / +0.012 (the top 20 slalom racers average 185 cm and 94 kg).

> **New in wave 3, for track F** (added only: no bone, bone name, kit part name, kind, pose, json key
> or shader number of wave 2 (1c6681d) was renamed or removed; code written for wave 2 still works):
>
> 1. **New per-sailor shader numbers** (instance uniforms; section 10 has their types and ranges):
>    on `Body` `girth_m` and `panel_colour`; on `Kit_Lycra` `girth_m`; on the other kit parts (their new
>    shader `Game/windsurfer/sailor_kit_part.gdshader`) `helmet_colour` (Kit_Helmet), `lens_colour`
>    (Kit_Glasses), `shoe_colour` (Kit_Shoe_L, _R), `vest_colour` (Kit_Vest), `harness_colour`
>    (Kit_Harness) and `girth_m` (Kit_Vest, Kit_Harness).
> 2. **The race number's colour is automatic**: `number_colour`'s default alpha is now 0, meaning
>    black on a light lycra and white on a dark one. A colour set with alpha 1 (`Color(...)`'s
>    default) is used as before. The digits are a bold lettering of our own from
>    `race_digits.png`; `race_number` is unchanged.
> 3. **Where a footstrap lies** (`kit.strap.left` / `.right` in `sailor_bones.json`): on `foot_l` /
>    `foot_r`, its middle **0.110 m from the ankle joint** along the foot (level, toward the toes),
>    2 cm behind the ball of the foot (the head of `ball_l`), so its front edge (a 4.5 cm strap) is
>    at the toes' base and only the toes show past it. Under it the bare foot stands **5.6 cm** high
>    and the shoe **6.6 cm** (a boot adds its sole and upper: set the strap's loop about 1 cm higher
>    in the cold outfit, as sailors do; research/feet_straps.md: the loop adjusts by 2 cm). The list
>    also has the place in model space (`middle`) and the foot's height every centimetre behind the
>    ball (`foot_top_behind_ball_m`: bare, shoe).
> 4. **The hook's mouth did not move** (`kit.hook.mouth` (0, 0.96922, -0.16532)); new
>    `kit.hook.mouth_width_m` (0.029: the gap the line rests in, between the bar and the hook's
>    front leg). The harness is now open at the front between x = -0.10 and +0.10 m, where the
>    spreader bar's pad lies on the belly (as a real waist harness closes).
> 5. **More surfaces per part** (same names, kinds and bones): `Kit_Helmet` 6 (shell, liner, trim,
>    ear pads, strap, buckle and dial), `Kit_Hook` 3 (bar, hook, pad), `Kit_Shoe_L` / `_R` 4 (upper,
>    sole, cuff, seams). Every surface gets its material from the import by itself.
> 6. **Body's mesh carries two more attributes** (`CUSTOM0`, `CUSTOM1`, section 7b) for the suit's
>    panels, seams, knee pads, zip and mark; nothing for the game to do.
> 7. Builds by numbers (section 11): height is the even scale of the whole model that
>    `skinned_sailor.gd` already sets; girth is `girth_m` on Body, Kit_Lycra, Kit_Vest and
>    Kit_Harness (the same number on all four). New list keys `variety` (skin tones and colour
>    tables) and `builds` (lean 1.70 m / -0.005, medium 1.75 m / 0, big 1.85 m / +0.010).
> 8. **The far sailor**: Godot's import makes levels of detail for the body and every kit part but
>    the helmet, and uses them on the skinned meshes: 61 % of the 38 987 triangles at 5 m, 25 % at
>    15 m, 15 % at 40 m, 12 % at 100 m (section 11). No lighter model is needed and none was built;
>    the switch to the capsule figure far away stays track F's.

> **New in wave 2, for track F** (the bones, their names and lengths did not change):
>
> 1. **The hands' poses** are in `sailor_bones.json` under `hand_poses` (section 9): for each hand a
>    `grip` and an `open` pose, each 15 local rotations `[x, y, z, w]` of the finger and thumb bones
>    for `Skeleton3D.set_bone_pose_rotation` (the whole rotation against the parent, rest included);
>    blend them per bone with a slerp.
> 2. **Where the boom lies in a gripping hand**: `hand_poses.<side>.tube_centre` and `tube_axis`, in
>    the hand bone's own frame. The tube's centre is **0.106 m from the wrist joint**, where
>    FigureSkeleton's fist point (`HAND_RATIO` x H = 0.061 m) is 4.5 cm nearer the wrist. Lay the hand
>    so the boom runs through `tube_centre` along `tube_axis`, or the boom will sit in the palm and
>    the fingers close on air in front of it.
> 3. **The toes' poses** are under `foot_poses` (flat, pressed, lifted: the toe bone's local
>    rotation), with `ankle_limits_deg` (how far the foot may turn against the shin before the skin
>    creases badly: 20 up, 30 down, 15 roll).
> 4. The twist rule of section 6 was tried on ten poses (B2.0, `notes_body.md`): it holds; nothing
>    to change.
> 5. **The hook**: FigureSkeleton's hook point (`HOOK_FORWARD_M` 0.13 m in front of the middle of
>    the hip joints, `HOOK_UP_M` 0.05 m above it) lies about 6 mm **inside this body's belly**, so no
>    hook can have its mouth there. `Kit_Hook`'s mouth is built at that height, **0.039 m further
>    forward** (in front of the harness and the spreader bar): `kit.hook.mouth` in
>    `sailor_bones.json` (model space), next to `kit.hook.figure_skeleton_hook`. Draw the harness
>    lines to the list's `mouth` (laid on the pelvis bone), or set `HOOK_FORWARD_M` to about 0.169;
>    otherwise the lines end inside the harness.
> 6. **The kit is in the model** with the names and kinds of section 8 (`Kit_Helmet`, `Kit_Glasses`,
>    `Kit_Vest`, `Kit_Lycra`, `Kit_Harness`, `Kit_Hook`, `Kit_Shoe_L`, `Kit_Shoe_R`). Checked in
>    Godot (the test): skinned parts are `MeshInstance3D` children of the `Skeleton3D`; each rigid
>    part arrives as a child of a `BoneAttachment3D` whose `bone_name` is its bone. The materials
>    come by themselves: `Body` gets `body_suit.tres` (the suit's shader) and `Kit_Lycra` gets
>    `kit_lycra.tres` (`Game/windsurfer/sailor_lycra.gdshader`) from the glb's import settings. Per
>    sailor on `Kit_Lycra`: instance uniforms `lycra_colour`, `number_colour`, `race_number` (0 to
>    99, below 0 none). The other parts carry plain materials of their own.

The detailed sailor (`Game/assets/models/sailor/sailor.glb`, built by
`tools/blender.sh tools/blender/build_sailor.py`; how it is made and its licences:
[sailor_model.md](sailor_model.md)). This page is for the code that poses it in the game (track F,
`skinned_sailor.gd`, `sailor_kit.gd`). Every number here is also in
`Game/assets/models/sailor/sailor_bones.json`, which the code should read rather than copy;
`Game/tests/unit/test_sailor_model.gd` checks that the two and the model agree.

## 1. Axes, units, the rest pose

- **Model space** (the `Skeleton3D`'s space; the glb's nodes all sit at the origin, unturned): +Y up,
  the sailor **faces -Z** (the board's bow once the game turns him), **his right hand on +X**, his
  left on -X. Metres. The soles at y = 0, the body centred on x = 0. Transforms applied (no scale
  anywhere in the file).
- **Height**: built for `SailorConfig.height_m` = 1.75 m (`Game/config/sailor_default.tres`); the top
  of the head is at 1.739 m in the rest pose (the body is that tall standing with the legs apart).
- **The rest pose** is MakeHuman's: standing, the legs a little apart (the ankles 0.39 m apart), the
  arms hanging out to the sides about 50 degrees below level, the elbows bent with the forearms
  forward and down, the palms facing in and back, the fingers loosely open and spread, the head
  level, looking along -Z.
- **The bones' own axes**: each bone's **y axis runs along it**, from its head to its tail (Blender's
  convention, kept by the glTF file; the test checks it for every bone). The x and z axes of each
  bone are in `sailor_bones.json` (`x_axis`, `y_axis`, `z_axis`, in model space). A bone turns about
  its head.
- `Skeleton3D.get_bone_global_rest(i)` gives each bone's rest in model space; its origin is the
  bone's head in the list.

## 2. The scene in Godot

```
sailor (Node3D)                the glb's root
  Sailor (Node3D)              the armature
    Skeleton3D (Skeleton3D)    59 bones
      Body (MeshInstance3D)    skinned, one surface "body_suit" (material "body_suit")
```

`Body` has 13 524 vertices and 27 036 triangles (the limit is 30 000), at most four bones a vertex.
Godot's import makes its levels of detail itself (`meshes/generate_lods=true`).

## 3. The game's joints and the bone at each

FigureSkeleton's joints (`figure_skeleton.gd`, its fields after `solve()`), and where each is in the
model. "head of X" means the joint is bone X's head: lay that bone's head on the joint.

| FigureSkeleton | Bone | Where in the model (rest, model space) |
|---|---|---|
| `pelvis` (between the hip joints) | `pelvis` | head of `pelvis`: (0, 0.919, 0.003) |
| `spine` (the middle of the back) | `spine_01`, `spine_02`, `spine_03` | the spine bones' heads lie at t = 0.186, 0.314, 0.437 of the way from the pelvis to the neck point (by height; `spine_bones_t` in the list). Lay each along `spine_point(t)`, turned by `spine_basis` |
| `neck` (between the shoulder joints) | none | the middle of the two shoulder joints: (0, 1.423, -0.022). `neck_01`'s head is higher, at t = 1.145 (the base of the neck, at the back) |
| `head` (the middle of the head) | `head` | (0, 1.619, -0.066): the centre of the box round the flesh the head bone carries most; 0.201 m from the neck point, 4.4 cm in front of it in the rest pose. The `head` bone's own head is at (0, 1.592, -0.047), where the skull sits on the neck |
| `shoulders[LEFT / RIGHT]` | `upperarm_l` / `upperarm_r` | head: (-0.188 / +0.188, 1.423, -0.022). The clavicle's tail is the same point |
| `elbows[...]` | `lowerarm_l` / `_r` | head: (∓0.394, 1.170, -0.019) |
| `wrists[...]` | `hand_l` / `_r` | head: (∓0.523, 1.047, -0.202) |
| `hands[...]` (the middle of the fist) | `hand_l` / `_r` | not a bone's head: HAND_RATIO x H = 0.061 m from the wrist toward the middle knuckle, (∓0.550, 1.018, -0.249) in the open rest hand; the grip pose (wave 2) decides the real fist |
| `hips[...]` | `thigh_l` / `_r` | head: (∓0.0875, 0.919, 0.003) |
| `knees[...]` | `calf_l` / `_r` | head: (∓0.148, 0.496, -0.030) |
| `ankles[...]` | `foot_l` / `_r` | head: (∓0.194, 0.068, -0.019) |
| the toes' bend (`foot_dirs` gives the way) | `ball_l` / `_r` | head: (∓0.197, 0.008, -0.148), the ball of the foot; the tail is the tip of the toes |

(∓: minus for the left side, plus for the right.)

## 4. The lengths: equal to FigureSkeleton's

The game lays bones of fixed length on its joints, so the model's joint-to-joint lengths are the
game's at H = 1.75 m. Measured on the built model (the builder prints this table and stops if any is
more than 1 cm off; the test measures them again in Godot):

| Length (FigureSkeleton) | Game (m) | Model (m) | MakeHuman's own (m) |
|---|---|---|---|
| thigh, hip to knee (`thigh_m`) | 0.4288 | 0.4288 | 0.4320 |
| shin, knee to ankle (`shin_m`) | 0.4305 | 0.4305 | 0.4423 |
| upper arm, shoulder to elbow (`upper_arm_m`) | 0.3255 | 0.3255 | 0.2531 |
| forearm, elbow to wrist (`forearm_m`) | 0.2555 | 0.2555 | 0.2621 |
| hips to shoulders, middle to middle (`torso_m`) | 0.5040 | 0.5040 | 0.4595 |
| between the shoulder joints (2 `shoulder_half_m`) | 0.3763 | 0.3763 | 0.4081 |
| between the hip joints (2 `hip_half_m`) | 0.1750 | 0.1750 | 0.2188 |
| shoulder line to the middle of the head (`neck_m`) | 0.2013 | 0.2013 | 0.2315 |
| heel to toes (`foot_length_m`) | 0.2660 | 0.2660 | 0.2617 |
| ankle joint above the sole (`ankle_height_m`) | 0.0683 | 0.0683 | 0.0723 |

All are equal to 0.1 mm on both sides. How MakeHuman's body was changed to get there:
[sailor_model.md](sailor_model.md), section 3.

## 5. All the bones

59 bones: MPFB's game rig (53) and six twist bones. Model space, rest pose, metres. The right side's
bones mirror the left's (x the other sign); the fingers below are the first bone of each chain.

| Bone | Parent | Head (x, y, z) | Tail (x, y, z) | Length |
|---|---|---|---|---|
| `Root` | none | 0, 0, 0 | 0, 0, 0.027 | 0.027 |
| `pelvis` | `Root` | 0, 0.919, 0.003 | 0, 1.013, 0.025 | 0.096 |
| `spine_01` | `pelvis` | 0, 1.013, 0.025 | 0, 1.077, 0.015 | 0.065 |
| `spine_02` | `spine_01` | 0, 1.077, 0.015 | 0, 1.139, 0.024 | 0.062 |
| `spine_03` | `spine_02` | 0, 1.139, 0.024 | 0, 1.281, 0.045 | 0.143 |
| `neck_01` | `spine_03` | 0, 1.496, -0.015 | 0, 1.592, -0.047 | 0.102 |
| `head` | `neck_01` | 0, 1.592, -0.047 | 0, 1.746, -0.046 | 0.154 |
| `clavicle_l` | `spine_03` | -0.023, 1.419, -0.027 | -0.188, 1.423, -0.022 | 0.165 |
| `upperarm_l` | `clavicle_l` | -0.188, 1.423, -0.022 | -0.394, 1.170, -0.019 | 0.326 |
| `upperarm_twist_l` | `upperarm_l` | -0.291, 1.296, -0.020 | -0.394, 1.170, -0.019 | 0.163 |
| `lowerarm_l` | `upperarm_l` | -0.394, 1.170, -0.019 | -0.523, 1.047, -0.202 | 0.256 |
| `lowerarm_twist_l` | `lowerarm_l` | -0.458, 1.109, -0.110 | -0.523, 1.047, -0.202 | 0.128 |
| `hand_l` | `lowerarm_l` | -0.523, 1.047, -0.202 | -0.536, 1.031, -0.232 | 0.036 |
| `thumb_01_l` | `hand_l` | -0.525, 1.041, -0.251 | -0.502, 1.032, -0.274 | 0.034 |
| `index_01_l` | `hand_l` | -0.554, 1.007, -0.308 | -0.557, 0.991, -0.331 | 0.029 |
| `middle_01_l` | `hand_l` | -0.572, 0.994, -0.289 | -0.580, 0.966, -0.312 | 0.038 |
| `ring_01_l` | `hand_l` | -0.581, 0.985, -0.270 | -0.590, 0.958, -0.286 | 0.033 |
| `pinky_01_l` | `hand_l` | -0.582, 0.974, -0.249 | -0.588, 0.954, -0.258 | 0.023 |
| `thigh_l` | `pelvis` | -0.0875, 0.919, 0.003 | -0.148, 0.496, -0.030 | 0.429 |
| `thigh_twist_l` | `thigh_l` | -0.117, 0.708, -0.014 | -0.148, 0.496, -0.030 | 0.214 |
| `calf_l` | `thigh_l` | -0.148, 0.496, -0.030 | -0.194, 0.068, -0.019 | 0.430 |
| `foot_l` | `calf_l` | -0.194, 0.068, -0.019 | -0.197, 0.008, -0.148 | 0.143 |
| `ball_l` | `foot_l` | -0.197, 0.008, -0.148 | -0.193, 0.013, -0.222 | 0.074 |

Notes:
- `spine_03`'s tail (1.281) is below its children's heads (the clavicles at 1.419, the neck at 1.496):
  MPFB's game rig is built that way; the children are not connected to it.
- **Fingers**: five chains a hand, three bones each, from the knuckle out:
  `thumb_01_l, thumb_02_l, thumb_03_l`, then `index_`, `middle_`, `ring_`, `pinky_` the same
  (`_r` on the right). Each chain's first bone is a child of `hand_l`; the others of the bone before.
  The list's `fingers` gives the ten chains. There are no metacarpal bones (the palm is `hand_l`).
- **Toes**: one bone a foot, `ball_l` / `ball_r`, from the ball of the foot to the toes' tips; bending
  it about its x axis curls or lifts the toes together.

## 6. The twist bones: turning a wrist without wringing the arm

`upperarm_twist_l`, `lowerarm_twist_l` and `thigh_twist_l` (and `_r`) each lie along their limb bone
(`upperarm_l`, `lowerarm_l`, `thigh_l`), from its middle to its end, children of it, turned the same
way at rest. They carry a share of the limb's flesh that rises in a straight line along the limb: none
at the root joint, all of it at the far joint (the limb bone keeps the rest).

How the game uses them: pose the limb bone with the roll its root end wants (the upper arm with the
chest's, the forearm with the elbow's hinge, the thigh with the pelvis's), then turn the twist bone
**about its own y axis by half the roll between the limb bone and the next bone** (the forearm for
the upper arm, the hand for the forearm, the shin for the thigh). The roll then spreads along the
limb instead of wringing the flesh at the joint. Left at rest (no turn) they change nothing, so code
that ignores them still draws a correct body, only with the old wringing at large rolls.

## 7. The suit's coordinates in the mesh (for `sailor_suit.gdshader`)

The body is ONE mesh for the short and the full wetsuit: the shader decides neoprene or skin per
pixel from a second UV map (Godot's `UV2`, the glTF file's `TEXCOORD_1`):

- `UV2.x`, the limb coordinate: along an arm 0 at the shoulder joint to 1 at the wrist joint, along
  a leg 0 at the hip joint to 1 at the ankle joint, up the neck 0 at its base (`neck_01`'s head) to
  1 at the middle of the head; 0 elsewhere. Measured square to the bone, so a sleeve's end is a
  clean ring.
- `UV2.y`, the zone: `floor(UV2.y * 8)` = 0 torso, 1 neck and head, 2 arm, 3 leg, 4 hand (beyond the
  plane through the wrist square to the forearm), 5 foot (beyond the ankle's plane), 6 eyeballs,
  7 finger and toe nails.

Two numbers per sailor make the outfit: `sleeve_to` and `leg_to` (neoprene from the shoulder or the
hip up to that limb coordinate), instance uniforms of the shader so one material serves the whole
fleet. The short suit: 0.457 and 0.406 (sleeves 6 cm above the elbow, legs 8 cm above the knee);
the full suit: 0.974 and 0.977 (to just above the wrist and the ankle bones). Both are in the list's
`outfits`. The shader's other numbers are in its own header.

## 7b. The suit's detail coordinates (wave 3, B3.0)

Four more UV maps in the glb (`TEXCOORD_2` to `_5`), which Godot's glTF import packs into the mesh's
`CUSTOM0` and `CUSTOM1` (four floats each, not compressed; checked by the test):

- `CUSTOM0` = (x, y, z, limb length): the vertex's place in the rest pose (model space, metres) and
  the length of the limb it lies on (shoulder to wrist 0.581 m, hip to ankle 0.859 m; the neck's
  base to the head's middle 0.133 m, which the torso carries too, for the collar band).
- `CUSTOM1` = (middle share, outward, forward, distance): the elbow's or the knee's share of the
  limb (0.560, 0.499), the unit direction from the limb's axis to the vertex as (outward: away from
  the body's middle line on a limb, toward the right hand on the trunk; forward: the way he faces),
  and the distance from that axis (metres). On the eyeballs (repair round 1): (forward, outward, up,
  radius), the direction from the eyeball's middle, for the white, the iris and the pupil.

The suit's shader draws from these, in metres of this mesh: the chest and back panels, the seams
(shoulder, inner arm, outer and inner leg, panel edges, trunk sides), the accent stripe down the
outer thigh, the knee pads (only where the suit covers the knee), the back zip and the made-up mark
on the outer upper arm and lower leg. The band widths are divided by the mesh's own limb length, so
they hold for a body of another build (the review of milestone 1).

## 8. Kit parts: the names the game finds them by

Every part of the kit is a node of the glb found by its name (search the whole model:
`find_child(name, true, false)`). A part that is not there is skipped, so parts added later show
without new code. The list's `kit_parts` holds this table.

| Name | How it moves | Outfits | In wave 1 |
|---|---|---|---|
| `Body` | skinned to the skeleton (a child of `Skeleton3D`) | warm and cold (the shader's numbers make the short or the full suit) | yes |
| `Kit_Helmet` | rigid on `head` | warm and cold | yes (wave 2) |
| `Kit_Glasses` | rigid on `head` | warm and cold | yes (wave 2) |
| `Kit_Vest` (impact vest) | skinned | warm and cold | yes (wave 2) |
| `Kit_Lycra` (race lycra over the vest, the number and the race's colour) | skinned | warm and cold | yes (wave 2) |
| `Kit_Harness` (waist harness) | skinned | warm and cold | yes (wave 2) |
| `Kit_Hook` (spreader bar and hook) | rigid on `pelvis` | warm and cold | yes (wave 2) |
| `Kit_Shoe_L`, `Kit_Shoe_R` (neoprene shoes) | skinned | cold only (warm is bare feet) | yes (wave 2) |

- **Skinned** parts are `MeshInstance3D` children of the `Skeleton3D` with their own skin to the same
  bones: they bend with the body and need nothing from the game.
- **Rigid** parts are built parented to one bone; Godot's glTF import puts such a node under a
  `BoneAttachment3D` of that bone, so it follows the bone (checked in wave 2 with the helmet, the
  glasses and the hook: `test_every_kit_part_is_there_of_its_kind_on_its_bone`).
- **Wave 3 (B3.0)** rebuilt four parts after the makers' pages (sources in `sources_body.md`): the
  helmet is a compact skate-style shell 22 mm off the skin, low over the forehead, cut up round the
  ears with soft ear pads hanging over them, down to the nape, seven vents, an edge trim, a chin
  strap with a buckle, the fit dial at the back, no peak, matt dark by default; the shoes are one
  round toe box (remeshed), a flat grey sole 8 mm high, a cuff, a seam round the toe box and one up
  the heel; the spreader bar is a steel bar on a neoprene pad that bridges the harness's front
  opening, its hook flat steel 22 x 10 mm bent in a J; the vest is cut away where the lycra covers
  it deeply (it showed through with the arms raised).
- **What each part is** (wave 2, `tools/blender/sailor_kit.py`; sizes and sources in
  `sources_body.md`): the vest, 12 mm foam in blocks with a high neck and padded shoulders, its hem
  just above the harness; the lycra over it (sleeveless, the number on the chest and the back), its
  hem tucked under the harness; the waist harness, 10 mm thick, its back plate higher than its
  front; the spreader bar (25 cm) and a hook that opens upward; the helmet, a closed shell lower at
  the back with a short peak; wraparound glasses; 5 mm neoprene shoes up to 6 cm above the ankle.
  Layers from the skin: wetsuit, vest, lycra, harness. 9 079 triangles in all.
- **The outfits** (plan decision D1): **warm** = Sotavento (water about 21 °C): the short wetsuit,
  bare feet; **cold** = Lake Silvaplana and open water (about 15 °C): the full wetsuit and the shoes.
  Helmet, glasses, vest, lycra, harness and hook are worn in both. The game picks the outfit by the
  spot (track F's `sailor_kit.gd`): sets each part's `visible`, and the shader's `sleeve_to` and
  `leg_to` on `Body`.
- The scene now: `Skeleton3D` holds `Body`, `Kit_Vest`, `Kit_Lycra`, `Kit_Harness`, `Kit_Shoe_L`,
  `Kit_Shoe_R` (skinned) and three `BoneAttachment3D` nodes holding `Kit_Helmet`, `Kit_Glasses`
  (bone `head`) and `Kit_Hook` (bone `pelvis`).

## 9. The hands' and the toes' poses (wave 2, B2.2)

`sailor_bones.json` holds them, written by the builder (`tools/blender/sailor_hands.py`):

- `hand_poses.left.grip`, `.open` (and `right`): `{bone: [x, y, z, w]}` for the 15 bones of the
  fingers and the thumb: the bone's whole local rotation (what `set_bone_pose_rotation` takes; the
  bone keeps its rest position). The game blends a hand from open to grip with
  `open.slerp(grip, amount)` per bone. The hand bone itself is the game's to turn (the wrist).
- **The grip** (research/hands_grip.md and the brief): overhand, the four fingers hooked round the
  boom's grip tube (radius `hand_poses.tube_radius_m`, 16.5 mm, read from
  `tools/blender/build_rig_models.py`), each finger's joints 26.5 mm from the tube's axis (the tube,
  the finger's half thickness, a 2 mm gap: a relaxed hook, not a fist); the fingertips bend 0.6 of
  a full wrap; the thumb under the tube.
- `hand_poses.<side>.tube_centre`, `tube_axis`: the tube's middle and direction in the hand bone's
  frame (metres from the wrist joint) while gripping. The left hand's centre is (0.030, 0.101,
  0.011), 0.106 m from the wrist; the right hand's mirrors it. The test checks that the grip lays the
  fingers round a tube there.
- **The open hand**: each finger joint bent 6, 10 and 6 degrees (a relaxed hand), the thumb at rest.
- `foot_poses.left.flat`, `.pressed`, `.lifted` (and `right`): `{"ball_l": [x, y, z, w]}`, the toe
  bone turned straight up or down about the body's crosswise axis (`toe_angles_deg`: 0, -18, +30).
  The toe bone's own x axis is about 30 degrees off the crosswise line, so turning it about its x
  axis would bend the toes sideways too: use these rotations.
- `foot_poses.ankle_limits_deg`: up 20, down 30 (B2.0: 35 down pushes a small fin of skin out at the
  back of the ankle), roll 15 (not looked at: an estimate).

## 10. The per-sailor numbers (instance uniforms; wave 3)

Set with `MeshInstance3D.set_instance_shader_parameter(name, value)` on the part named. A part that
is not shown ignores its numbers. Defaults in brackets; the ranges are what looks like real kit.

| Part | Name | Type | Default | Sensible range |
|---|---|---|---|---|
| `Body` | `sleeve_to`, `leg_to` | float | 0.974, 0.977 | the outfits (section 7) |
| `Body` | `skin_colour` | Color | (0.72, 0.50, 0.37) | the four tones in `sailor_bones.json` `variety.skin_tones` |
| `Body` | `accent_colour` | Color | red (0.78, 0.13, 0.10) | any strong colour (cuffs, thigh stripe, mark) |
| `Body` | `panel_colour` | Color | dark grey (0.16, 0.17, 0.18) | greys and dark colours (chest and back panels) |
| `Body`, `Kit_Lycra`, `Kit_Vest`, `Kit_Harness`, `Kit_Hook` | `girth_m` | float | 0.0 | -0.008 (lean) to +0.022 (heavy); the same on all five |
| `Kit_Lycra` | `lycra_colour` | Color | yellow | any (the race's colour) |
| `Kit_Lycra` | `number_colour` | Color | alpha 0 = automatic | alpha 1 to force a colour |
| `Kit_Lycra` | `race_number` | int | 7 | 0 to 99; below 0 none |
| `Kit_Helmet` | `helmet_colour` | Color | glossy white (0.92, 0.92, 0.90) | white and bright colours (`variety.helmet_colours`) |
| `Kit_Helmet` | `helmet_band_colour` | Color | alpha 0 = automatic | alpha 1 to set the band's colour |
| `Kit_Glasses` | `lens_colour` | Color | dark blue-black (0.02, 0.03, 0.05) | the mirror coat's tint: dark, blue, red, gold, green |
| `Kit_Glasses` | `glasses_worn` | float | 0 (not worn) | 0 or 1; about one racer in four wears them |
| `Kit_Shoe_L`, `Kit_Shoe_R` | `shoe_colour` | Color | near black (0.022, 0.023, 0.026) | blacks and dark greys, a dark blue |
| `Kit_Vest` | `vest_colour` | Color | dark grey (0.10, 0.11, 0.12) | dark greys and black (shows at the collar and shoulders) |
| `Kit_Harness` | `harness_colour` | Color | near black (0.035, 0.037, 0.045) | blacks, dark greys, dark blues |

## 11. Builds and the far sailor (wave 3, B3.1)

**Builds by numbers** (`sailor_bones.json` `builds`; the game picks one per racer or any numbers in
the ranges):

| Build | `height_m` | `girth_m` |
|---|---|---|
| lean | 1.72 | -0.006 |
| medium | 1.80 | +0.005 |
| big | 1.88 | +0.012 |

(The model itself is built at 1.75 m with girth 0; repair round 1 moved the builds toward the top
racers' 185 cm and 94 kg, research/slalom_racer_look.md.)

What the game does: (1) scale the whole model evenly by `height_m / 1.75` (`skinned_sailor.gd`
already sets `scale = height_m / model height`; FigureSkeleton's joints scale with the height the
same way, so nothing stretches); (2) set `girth_m` on `Body`, `Kit_Lycra`, `Kit_Vest` and
`Kit_Harness`. The girth pushes the flesh out along its normals in the shaders: all of it on the
trunk, the upper arms and the thighs, less down the forearms and shins, none on the hands, feet and
head; the joints do not move, so the hands still close on the boom and the feet stand on the deck.
The spreader bar and hook are rigid and do not take the girth: at +0.010 the harness's front ends
come 1 cm further out and meet the bar's ends (the bar stands about 1 cm in front of them at 0).

**The far sailor**, measured with `sailor_model_view.tscn --lod=1` (one sailor in the cold outfit,
a perspective camera of 60 degrees at 1280 x 720, the viewport's default threshold of 1 pixel; the
game's own threshold is the draw-distance setting's 2, 1, 0.5 or 0.25 pixels, `Game/world/draw_distance.gd`):

| Distance | Triangles drawn | Share of full detail | Sailor's height on screen |
|---|---|---|---|
| 5 m | 23 885 | 61 % | 272 px |
| 15 m | 9 889 | 25 % | 91 px |
| 40 m | 5 771 | 15 % | 34 px |
| 100 m | 4 545 | 12 % | 14 px |

(LOD off: 38 987 at every distance, the model's own count.) The levels switch by size on screen, so
at Max's 1263-pixel-high window each happens about 1.75 times further away. The helmet keeps its
full mesh (2 724 triangles; the import option `generate/lods` = off for `sailor_Kit_Helmet`): its
generated levels collapsed the thin shell and the head read as bare from 40 m. The check sheet is
`pictures/body/wave3/sailor_lod.jpg` (top: levels on, bottom: off). No lighter body was built:
Godot's levels give the quarter by 15 m that a second model would have. The capsule figure for
boards far away, and its distance, stay track F's (F3.2).

