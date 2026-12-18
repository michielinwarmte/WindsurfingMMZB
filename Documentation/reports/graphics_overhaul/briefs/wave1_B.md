# Wave 1, track B: the sailor's body, built by script

Read [COMMON.md](COMMON.md) first. Your tasks are **B1.1, B1.2, B1.3** in PLAN section 4; their
"done when" columns bind. Take them in that order.

## What the preflight already proved (baseline.md, step 6)

- MPFB 2.0.18 is installed in this PC's Blender (the user's extensions). Its zip is in the lead's
  folder, `.sim_output/downloads/mpfb/`; the URL, size and SHA-256 are in `baseline.md`.
- In a script: `addon_utils.enable("bl_ext.user_default.mpfb")`, then `HumanService` from
  `sys.modules["bl_ext.user_default.mpfb.services.humanservice"]`. `create_human()` gives 19 158
  vertices with its helper geometry, one UV layer. `add_builtin_rig(base, "game_engine")` gives 53
  bones with fingers; `"default"` gives 163 with toes. The glTF export works. The warnings about a
  preferences class and about more than four joint influences are harmless.
- Not yet done by anyone: a pose, the import into Godot, a look at the skin weights.

## What to build

1. **The builder**: `tools/blender/build_sailor.py` (with `tools/blender/sailor_*.py` for its
   parts). One command from the repo root rebuilds everything from nothing. If MPFB is missing it
   prints how to install it (the URL, the SHA-256, the command). `tools/blender.sh` starts Blender
   with `--factory-startup`: find out whether an extension enabled by the script still loads under
   it; if not, add `tools/blender/build_sailor.sh` that starts Blender without that flag.
2. **The body**: a man with an athletic racer's build (MPFB's macro targets: look at its script
   samples and `TargetService`), the helper geometry and anything hidden removed for good, the UVs
   kept.
3. **Fitted to the game's skeleton.** The game lays bones of fixed length on joints it solves
   itself, so the body's joint-to-joint lengths must equal `FigureSkeleton`'s at a height H of
   1.75 m, within 1 cm. The ratios are constants at the top of `Game/windsurfer/figure_skeleton.gd`
   (thigh 0.245 H, shin 0.246, upper arm 0.186, forearm 0.146, hips to shoulders 0.288, between the
   shoulder joints 0.215, between the hip joints 0.10, shoulder line to the middle of the head
   0.115, foot 0.152, ankle above the sole 0.039): read them there, do not copy these. Scale the
   limb segments (pose the bones, then make that the rest shape) rather than hope the macros land
   there. Write the measured lengths into the bone list.
4. **The rig**: fingers; at least one toe bone per foot; the roll of the upper arm, the forearm and
   the thigh spread along the limb (twist bones, or weights that do it), so a turned wrist does not
   wring the arm; at most four weights per vertex; the rest pose and its directions written down;
   in Godot +Y is up and the sailor faces -Z (the game's bow); one unit is one metre, transforms
   applied.
5. **For the game**: `Game/assets/models/sailor/sailor.glb` with its `.import`;
   `Game/assets/models/sailor/sailor_bones.json` (each game joint: pelvis, the spine's points, neck,
   head, shoulder, elbow, wrist and hand, hip, knee, ankle and toes on each side, the finger
   chains; its bone, its parent, the bone's head and tail in model space, the lengths);
   `Documentation/reports/graphics_overhaul/SKELETON.md` (the same in words, the rest pose, and the
   **names by which kit parts are found**: the body's mesh `Body`; later `Kit_Helmet`,
   `Kit_Glasses`, `Kit_Vest`, `Kit_Lycra`, `Kit_Harness`, `Kit_Hook`, `Kit_Shoe_L`, `Kit_Shoe_R`;
   which are skinned and which sit rigid on a bone; which belong to the warm and which to the cold
   outfit). Track F builds its code on this page next wave: make it exact.
6. **First materials (B1.3)**: `Game/windsurfer/sailor_suit.gdshader`. Skin or neoprene is decided
   per pixel from a limb coordinate stored in the mesh (shoulder 0 to wrist 1, hip 0 to ankle 1,
   and a zone number for torso, head, hands and feet; in vertex colours or a second UV: take what
   survives the way into Godot, and prove it there). Two numbers per sailor, `sleeve_to` and
   `leg_to`, make the short or the full wetsuit from the one mesh. Neoprene near black with a wet
   shine; a skin tone; seams if they come cheap; accent colours as numbers for later variety.
   Hands and feet are skin (shoes, helmet, glasses, vest and harness are wave 2: the bare head is
   expected for now).
7. **A view**: `Game/dev/sailor_model_view.gd` and `.tscn` (take `Game/dev/gear_view.gd` and
   `rig_view.gd` as the pattern for saving pictures): the body in its rest pose from eight sides
   and close on a hand, a foot and the head, in both outfits. Look at the pictures.
8. **A test**: `Game/tests/unit/test_sailor_model.gd`: the model loads; one `Skeleton3D`; every
   bone of the list exists; the joint lengths are within 1 cm of `FigureSkeleton`'s; at most 30 000
   triangles; the mesh and surface names of `SKELETON.md` are there.
9. **The page**: `Documentation/reports/graphics_overhaul/sailor_model.md`: how to rebuild; MPFB's
   version, URL and SHA-256; the licences (the add-on's code is GPL and is not committed; the base
   mesh and targets are CC0: quote the makers' own wording with its URL, checked at the source, not
   from our research note); the counts; the pictures; what is next.

## Limits

- Keep `sailor.glb` under about 6 MB (no big pictures inside it; a texture, if any, as a PNG of at
  most 1024 x 1024). Look how the other models are stored before you add
  (`git check-attr -a Game/assets/models/board.glb`).
- If the MPFB way cannot be made to work after about 40 minutes of honest trying, build the body by
  script instead (PLAN, D2: lofted limbs and torso on the game's joints, simple hands and feet),
  keep everything else of this brief, and say so in the report.
