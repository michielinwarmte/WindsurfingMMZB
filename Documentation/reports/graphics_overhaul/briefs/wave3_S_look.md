# Wave 3, track S (new): the sail's material and the brand sails' look

Read [COMMON.md](COMMON.md) first. Your track is new: **track S, the sail's look**. Folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-sail`, branch `graphics/sail-look`; your
three files are `notes_sail.md`, `sources_sail.md`, `physics_requests_sail.md`.

## Why

The team looked at the sail and said: "the sail is really ugly still, and it's not the brand
ones". Held against real frames, the game's sail is one flat colour with a printed logo and one
small rectangular window. A current slalom race sail is mostly **tinted, see-through film with
threads in it**, with coloured cloth only where it is needed (the luff panel and sleeve, the foot,
the head), dark battens showing through, seams, a sail number, the sun's glare on the film, and
the sailor and the horizon seen through it. And the game has 36 brand sails with their own
liveries, which the pictures so far did not even use.

**A task is done when the game's picture, taken from the same angle as a real frame, looks like
that frame**, and you say honestly what still differs. An independent reviewer will take its own
pictures and judge them against the same frames after you.

## The real thing (look before you build)

- In the lead's folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` (read only):
  `Documentation/reports/graphics_overhaul/research/sail_from_videos.md` and its frames under
  `.sim_output/sail_ref/`: above all `v14_t53.0_sail_behind_crop.png` (a race sail from behind and
  to leeward) and `v07_t16.5_sail_crop.png` (the luff panel and the film close up), and the game's
  `game_default_24kt_6views.png` next to them.
- The project's own study of the makers' looks: `Documentation/reports/fleet_gear/brand_research.md`,
  `gear_models.md`, `brands.md` (the game's brands are made up, each after a real maker's designs;
  no real maker's name or logo may be in `Game/`: `test_gear_models.gd` checks it).
- Look for more yourself (WebSearch: current slalom race sails rigged, photographed against the
  light and with it): where the film panels run, how the threads in the film look close and from
  far, what colour the film's tint is, where the seams and the batten pockets are.

## Start

Your folder was made from track R's wave 2 (`90c0ea5`). `git fetch origin`,
`git merge --no-edit origin/graphics/overhaul-18dec`, `tools/check.sh`. Read `join_m2.md` and
track R's `notes_rig.md` (how the sail's shaders and pictures work today:
`Game/windsurfer/sail_cloth.gdshader`, `sail_window.gdshader`, `sail_cloth.gdshaderinc`; the panel
picture's alpha says what each part is: cloth, print, clear film).

## What to build, in this order

1. **Film and cloth, as on the real sail.** Most of the sail's body between the battens is film;
   the luff panel, the foot and the head (and what a brand's design colours) are cloth. Start
   with three brand sails of different brands and the default sail; when those are right, all 36
   (`tools/blender/gear_liveries.py` draws every brand's panel picture from one table; rebuild
   with `tools/blender.sh tools/blender/build_gear_models.py --only=sails`, see CLAUDE.md).
2. **The film's look.** A tint, the fine grid of threads (visible close, a soft sheen from far),
   the sun's glare as a moving highlight, more see-through square-on than at a glancing angle;
   the sailor, the boom and the horizon show through it. Mind the order things are drawn in:
   see-through surfaces are where a renderer goes wrong (the sailor vanishing behind the film,
   the far side of the sail drawn over the near side). Look at the sail from both sides and
   through it.
3. **The battens and the seams.** Dark batten pockets across the whole chord, the seams between
   panels, the sleeve's cloth, the reinforcements at the clew and the tack, the sail number in the
   place the brands print it. They are painted and shaded; the battens' and the sleeve's real
   shape is track R's.
4. **The cloth's look.** A woven, slightly matt cloth with the colour of the brand's design, not a
   flat plastic red; the back of a print showing faintly through, as today.
5. **The pictures use the brand sails.** In `tools/graphics/capture.sh` (the lead's capture set,
   yours to edit for this) the rig's groups take a brand sail by default and the plain sail as one
   extra row.

## Rules for this wave

- **Track R** works at the same time on the sail's shape (the wide sleeve, the profile, the
  twist, the flip). It owns the meshes, the vertex code and the bend functions
  (`bend_sail` in `sail_cloth.gdshaderinc`, `mast_bend.gdshaderinc`), `rig_flex.gd`,
  `rig_visuals.gd`, `rig_view.gd`. **You** own the fragment code of `sail_cloth.gdshader` and
  `sail_window.gdshader` (put your own functions in a new `Game/windsurfer/sail_look.gdshaderinc`),
  `tools/blender/gear_liveries.py`, the function in `build_rig_models.py` that draws the default
  sail's panel picture (that function only), and the panel pictures. Do not touch the vertex
  code, the meshes or `rig_visuals.gd`; if you need a new number from it (the sun's direction, a
  wetness), write it at the top of your report and use a shader uniform with a default.
- The UV layout stays as it is (UV.x from luff to leech, UV.y up the mast, UV2.x the chord):
  track R keeps it, you paint by it.
- No real maker's or model's name or logo. No change under `Game/sim/`.
- Cost (rule 8): see-through film is dear. Measure the rig view's GPU time with the same frame
  cap before and after, and the sailing scene with 8 AI boards if you can; say what it costs.

## Done when

For three brand sails and the default sail: a sheet with the real frame on the left and the
game's picture from the same angle on the right (from behind and to leeward, from the windward
side with the sun behind the sail, close on the luff), under `.screenshots/sail/real_vs_game/`;
under each sheet, in your notes, what still differs. If you would not show a sheet to a slalom
sailor, it is not done: keep working on the worst one first. Then the sheet of all 36 brand sails
(`tools/gear/contact_sheets.sh`). `test_gear_models.gd`, `test_rig_visuals.gd` and the check pass.
