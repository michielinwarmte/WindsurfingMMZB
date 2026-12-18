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

## Next (wave 2, not started)

- B2.1 the kit by the `Kit_*` names; B2.2 grip and open hand poses, toes that press.
- Suit panels, knee pads, zip, logo (from the body's UV map); a hair or stubble look is not needed
  under the helmet.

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
