# The sailor's detailed body (graphics overhaul, track B)

The model that replaces the figure of capsules and boxes: a man with an athletic racer's build, with
fingers and toes, from MakeHuman's free base mesh, made to the game's own bone lengths. Built by one
script; this page says how, where it comes from, what it may be used for, and what is next. The
bones and how the game poses them: [SKELETON.md](SKELETON.md).

## 1. Rebuilding it

From the repository root, in Git Bash (`BLENDER` set to Blender 4.5's `blender.exe` on Windows):

```
tools/blender.sh tools/blender/build_sailor.py
```

About 3 seconds. It writes `Game/assets/models/sailor/sailor.glb` (about 1 MB) and
`sailor_bones.json`, prints MakeHuman's lengths, the fitted ones and the game's, and exits 1 if any is
more than 1 cm from the game's. Then `tools/check.sh` (Godot imports the new file) and
`tools/test.sh unit -gselect=test_sailor_model`. The pictures:
`tools/screenshot.sh res://dev/sailor_model_view.tscn .screenshots/sailor/view.png 3000 --settings=defaults`
(options in `Game/dev/sailor_model_view.gd`).

The parts of the builder, in `tools/blender/`: `build_sailor.py` (the steps, the export, the bone
list), `sailor_mpfb.py` (MakeHuman: the add-on, the body's macros, the rig), `sailor_fit.py` (the
game's lengths), `sailor_rig.py` (the mesh, the bones, the weights, the twist bones),
`sailor_zones.py` (the suit shader's zones and limb coordinates).

`tools/blender.sh` starts Blender with `--factory-startup`, which leaves a user's add-ons off. The
builder switches MPFB on itself (`addon_utils.enable(..., default_set=True)`; with `default_set=False`
MPFB's register() fails because it reads its preferences before they exist). Nothing is saved to the
user's Blender preferences. So no separate start script is needed.

## 2. MPFB, the MakeHuman add-on for Blender

| | |
|---|---|
| Version | 2.0.18 (build 20261010) |
| From | the Blender extensions site, id `mpfb` |
| URL | https://extensions.blender.org/download/sha256:c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad/add-on-mpfb-v2.0.18.zip |
| Size | 45 956 992 bytes |
| SHA-256 | `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad` |
| Install (once per PC) | `"$BLENDER" --command extension install-file -r user_default --enable <the zip>` |

If MPFB is missing the builder prints these lines (download with curl, check the SHA-256, install)
and stops. On Max's PC it was installed on 18 December 2026 (baseline.md, step 6).

## 3. What the builder does

1. **The body**: `HumanService.create_human()` with MakeHuman's macro sliders set for a male
   racer: gender 1, age 0.5 (25 years), muscle 0.75, weight 0.4, proportions 0.8, height 0.5
   (`sailor_mpfb.BODY_MACROS`; a look chosen by eye, an estimate, not a measurement). The macro
   shape is baked into the mesh (no shape keys in the game).
2. **The helper geometry removed for good**: MakeHuman's mesh carries helpers for clothes and hair
   (tights, skirt, hair cap), teeth, tongue, eyelashes and the joint cubes (5 600 vertices). Only
   the body (13 380 vertices) and the two simple eyeballs (144 vertices; without them the eye
   openings would show the sky through the head) stay. Its UV map is kept.
3. **The rig**: MPFB's `game_engine` rig, 53 bones (three per finger, one toe bone per foot) with
   MakeHuman's own skin weights; six twist bones added (SKELETON.md, section 6); at most four bones
   per vertex.
4. **Fitted to the game's lengths** (`sailor_fit.py`). MakeHuman's joints are placed differently from
   the game's (Winter 2009, after Drillis and Contini): its upper arm is 7.2 cm shorter, its shoulder
   joints are 3 cm lower and 3.2 cm further apart, its hip joints 4.4 cm further apart, its trunk 4.4
   cm shorter. Fitted in two ways:
   - Joints moved inside the flesh: the shoulder joints 3.3 cm up and 1.6 cm in (the game's shoulder
     line is Winter's 0.818 of the height, MakeHuman's is at 0.801), the hip joints 2.2 cm in each.
   - The flesh stretched along a limb, as posing a bone with a scale along its length and making that
     the rest shape does: every vertex moves by its weighted bones. The trunk above the hip joints
     +2.4 % (so the middle of the head lands 0.201 m from the shoulder line without squashing the
     neck), the upper arm +12.7 %, the forearm -2.5 %, the thigh -1.3 %, the shin -2.7 %, the foot
     +1.6 % long and -5.6 % high. A limb keeps its girth; the hands, the neck and the head their size.
   The result: all ten lengths of FigureSkeleton equal to 0.1 mm (SKELETON.md, section 4).
5. **Turned to face the bow and stood on the ground**: Godot's axes, +Y up, facing -Z, the right hand
   on +X, the soles at y = 0.
6. **The suit's coordinates**: the zone and the limb coordinate of every vertex in a second UV map
   (SKELETON.md, section 7). Blender's v runs up, glTF's and Godot's down: the builder stores
   1 - v so the number arrives in Godot as meant (the test checks the zones in Godot).
7. **Exported**: one glb with the skinned `Body` (material `body_suit`) on the skeleton `Sailor`, no
   animation, no textures.

## 4. The counts

| | |
|---|---|
| Vertices (in Blender / in Godot after the UV seams split them) | 13 524 / 14 677 |
| Triangles | 27 036 (limit 30 000) |
| Bones | 59 (53 of MPFB's game rig + 6 twist bones) |
| Bones per vertex | at most 4 |
| Materials, textures | 1 material (`body_suit`), no texture inside the file |
| File | `sailor.glb`, about 1.06 MB |

## 5. Licences (checked at the makers' own pages and files, 18 December 2026)

- **MPFB's code is GPL** and is **not** in this repository: it is installed into Blender on each PC.
  The add-on's manifest (`blender_manifest.toml` in the installed add-on) says
  `license = ["SPDX:GPL-3.0-or-later"]`. MakeHuman's licence page
  (https://static.makehumancommunity.org/about/license.html): "The source code of MPFB is shared
  under GPL and the source code of MakeHuman is shared under AGPL."
- **The base mesh, the targets and the weights are CC0**, so the built body may be committed and
  shared in this public repository with no conditions. The same licence page: "All core assets are
  shared under Creative Commons, CC0. The effective consequence of this is that you are free to do as
  you see fit with the asset or derivates of the assets. You do not need to pay anything, include any
  copyright notices nor give attribution." MPFB's FAQ
  (https://static.makehumancommunity.org/mpfb/faq/can_i_sell_models.html): "All core assets (the
  base mesh, targets, skins…) are shared under CC0." The base mesh's own file
  (`data/3dobjs/base.obj` in the add-on) says: "This asset was explicitly released as CC0 in
  september 2020." The rig's weights file (`data/rigs/standard/weights.game_engine.json`) says
  `"license": "CC0"`.
- No third-party asset pack is used (no skins, clothes, hair or eyes packs): only what comes with
  MPFB itself. No real maker's or person's name is in the model or the bone list.

## 6. The first materials: skin and wetsuit (`Game/windsurfer/sailor_suit.gdshader`)

One mesh, two outfits: the shader decides per pixel from the zone and the limb coordinate in UV2
(SKELETON.md, section 7) whether a point is neoprene or skin. Per sailor (instance uniforms, so one
material serves the whole fleet; `MeshInstance3D.set_instance_shader_parameter` on `Body`):

| Number | What | Short suit (warm) | Full suit (cold) |
|---|---|---|---|
| `sleeve_to` | neoprene from the shoulder joint up to this share of the way to the wrist | 0.457 (6 cm above the elbow) | 0.974 (1.5 cm above the wrist joint) |
| `leg_to` | the same from the hip joint to the ankle | 0.406 (8 cm above the knee) | 0.977 (2 cm above the ankle joint) |
| `accent_colour` | the contrast bands at the sleeves' and legs' ends | red by default | |
| `skin_colour` | a sailor's tan by default | | |

The torso is always neoprene; the neck up to `collar_to` (0.2 of the way from the neck's base to the
middle of the head, about 3 cm at the front, its plane sloping up to the back), with a lighter smooth
band at the collar's top; hands and feet are skin (the shoes, the helmet, the glasses, the vest and
the harness are wave 2: the bare head is expected now). The neoprene is near black with a wet
shine (smoother when wet and a thin clear coat of water, at most 35 % strength: a soft sheen, not a
latex gloss), the skin a little smoother when wet; a thin flatlock seam rings the top of each sleeve;
eyes and nails have their own colour. All numbers are named uniforms at the top of the shader, with
their sources (research/wetsuit_look.md; the centimetres are estimates). The outfits' numbers are
also in `sailor_bones.json` ("outfits"), which the view reads.

## 7. The pictures

Made with `Game/dev/sailor_model_view.tscn` in Godot (orthographic cameras on a plain sky, rest pose;
the sheets: front, front right, right, back right, back, back left, left, front left; the close-ups:
the left hand from outside and from the front, the left foot from outside and from the front above,
the head from the front and from the left).

- The bare shape: [sides](pictures/body/sailor_clay_sides.jpg), [close](pictures/body/sailor_clay_close.jpg)
- The short wetsuit, bare feet (warm, Sotavento): [sides](pictures/body/sailor_warm_sides.jpg), [close](pictures/body/sailor_warm_close.jpg)
- The full wetsuit (cold, Silvaplana and open water; the shoes come in wave 2): [sides](pictures/body/sailor_cold_sides.jpg), [close](pictures/body/sailor_cold_close.jpg)

## 7b. Wave 2: poses, hands and feet, the kit

- **The body bent** (B2.0): ten test poses in the view (`--poses=all`), measured by
  `SailorModelPoses.skin_stats`; the ankles' and wrists' weights smoothed along the limb. What is
  still not good: `notes_body.md`. Sheets: `pictures/body/poses/`.
- **Hands and feet** (B2.2): the grip and open poses, the toes' poses, written into
  `sailor_bones.json` by `tools/blender/sailor_hands.py` (SKELETON.md section 9). Sheets:
  `pictures/body/hands_feet/` (`--hands=1`, `--feet=1`).
- **The kit** (B2.1): `tools/blender/sailor_kit.py`, called by the builder. The vest, the lycra, the
  harness and the shoes are the body's own faces cut cleanly by planes, pushed out by the layers
  under them and given their thickness, so they carry the body's weights; the helmet, the glasses
  and the spreader bar with its hook are shapes of their own on the `head` and `pelvis` bones. The
  lycra's number is drawn by `Game/windsurfer/sailor_lycra.gdshader` from seven bars a digit (our
  own lettering, no font). The import settings give `Body` and `Kit_Lycra` their shader materials
  (`body_suit.tres`, `kit_lycra.tres`). Counts: body 27 036 triangles, kit 9 079 (limit 10 000),
  `sailor.glb` 1.33 MB (limit 6 MB), no pictures inside it. Sheets: `pictures/body/kit/`
  (`sailor_<warm|cold>_sides`, `_close`, and `sailor_pose_<rest|boom_straight|hiked>_<outfit>`).
- **Licences**: nothing new was downloaded; every kit shape is made by the script, the digits are
  drawn by the shader, no maker's name or logo is anywhere in the model or its materials.

## 7c. Wave 3 (B3.0): the kit made right

The lead's look at wave 2's pictures, and the team's ("the helmet is now a WW2 one, Michiel dislikes
it"; "these details should be like real life"), asked for each part to be built from what the real
thing looks like. What changed and what each was built from (sizes in `sources_body.md`):

- **Helmet**: rebuilt from the makers' product pages of today's water-sports helmets: ION Hardcap
  Select (removable ear pads, magnetic chin buckle, ABS and EVA), GUN Sails Gust (matt ABS shell,
  several vents, removable ear pads, a 360-degree fit system, quick-release buckle), Simba Sentinel
  (low profile, cut out round the ears for side vision), Decathlon KS 500 (ear pads in layers);
  research/helmet_glasses.md. A compact skate-style shell 22 mm off the skin (cast from the head's
  middle onto the skin and smoothed), low over the forehead, cut up round each ear, down to the nape;
  an edge trim; soft ear pads hanging from the cut-outs; seven small vents; a chin strap with a
  buckle; the fit dial at the back; no peak (none of those helmets has one; a 1.2 cm peak was tried
  and read as a loose plate from the side); matt dark by default, the colour a number per sailor.
- **Shoes**: research/feet_straps.md (5 mm boots; round toe or split toe; thin soles); the lead chose
  one round toe box. The foot's skin pushed out, closed, remeshed in 6 mm cells so the toes become one
  box, smoothed, the underside pressed flat as a boot's sole; a grey sole band 8 mm high, a cuff, a
  seam round the toe box and one up the heel; weighted from the nearest skin so the toe bone bends it.
- **Race number**: a bold, plain lettering of our own drawn with Pillow (`tools/blender/sailor_digits.py`,
  strokes with round ends, no font file), into `race_digits.png` (2000 x 320); black on a light lycra,
  white on a dark one.
- **Spreader bar and hook**: research/harness.md (bars 20 to 32 cm; a waist harness); the lead's "a
  steel bar of about a centimetre on a bar with a pad behind it". A steel bar 25 x 4 cm on a black
  pad 28 x 7 cm that bridges the harness's front opening; the hook flat steel 22 x 10 mm in a J, its
  mouth 2.9 cm wide where wave 2 put it.
- **Vest**: cut away where the lycra covers it by more than 2.5 cm, so it cannot show through when
  the arms rise (checked in the boom pose).
- **Wetsuit detail** (research/wetsuit_look.md): chest and back panels in mesh grey, seams (shoulder,
  inner arm, outer and inner leg, panel edges, trunk sides), an accent stripe down the outer thigh,
  hexagon knee pads on the full suit, a back zip, a made-up mark of two stacked waves on the upper arm
  and the lower leg (a ring crossed by a wave was tried first and read as a "no entry" sign).
- **Any build**: the suit's bands now take the limb's length from the mesh (`CUSTOM0.w`), not from
  constants written in the shader.
- **Licence wording** checked again on 19 December 2026 against
  https://static.makehumancommunity.org/about/license.html: the three quotes in section 5 are word for
  word what the page says. Nothing new was downloaded: every kit shape and the digits are made by our
  scripts.
- **Not done**: a second twist bone per forearm. The one twist bone turned by half still thins the
  forearm about 8 % at a 90 degree roll, but the game's own roll on the boom is about 50 degrees
  (about 3 %), and a second bone only helps once the game's code drives it (a rule change in
  `skinned_sailor.gd`, track F); left for a later wave with the rule written out in notes_body.md.

Counts after B3.0: body 27 036 triangles, kit 12 819 (body and kit 39 855, limit 40 000);
`sailor.glb` about 1.9 MB (limit 6 MB).

## 7d. Wave 3 (B3.1): variety and cost

- **Colours per sailor as shader numbers** (no new meshes): the lycra (wave 2), the helmet, the
  lens's mirror tint, the shoes, the vest, the harness, the suit's accents and panels, four skin
  tones; names, types and ranges in SKELETON.md section 10, suggested tables in the list's `variety`.
- **Three builds by numbers**: height by the model's even scale, girth by `girth_m` (SKELETON.md
  section 11); no second model.
- **The far sailor**: Godot's own levels of detail are made and used on the skinned body and kit:
  61 % of the triangles at 5 m, 25 % at 15 m, 15 % at 40 m, 12 % at 100 m (the helmet kept whole).
- **The sheet of 12** (`sailor_model_view.tscn --variety=1`): `pictures/body/wave3/sailor_variety_front.jpg`
  and `_back.jpg`: twelve sailors with their own colours, skin tones, builds and outfits.
- Counts: body 27 036 triangles, kit 11 951, together 38 987 (limit 40 000); `sailor.glb` 1.9 MB
  (limit 6 MB). `tools/blender/sailor_materials.py` writes the kit's materials and the import's
  material and mesh options.

## 8. What is next

- Wave 2 (B2.1, B2.2): the kit (helmet, glasses, impact vest, lycra, harness and hook, shoes) by the
  names in SKELETON.md section 8; the hands' grip and open poses; toes that press.
- Track F (F2.1) lays these bones on FigureSkeleton's joints; things to watch there: the shoulder
  joint sits about 3 cm below the skin of the shoulder's top (moved up to the game's shoulder line),
  so the shoulder's top may fold when the arms are raised above level; the upper arm was stretched
  13 %.
- Wave 2 for the suit: panels (chest and back in a mesh grey, side panels), knee pads, a zip line and
  a small made-up logo, probably from the body's own UV map; the eyes are plain dark (the glasses
  cover them).
- Wave 3 (B3.1): kit colours per racer, two or three builds by scale, levels of detail.
