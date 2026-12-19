# Notes of track S (the sail's look): done, next, failed, choices

Kept up to date at every commit by the track's agent (PLAN.md rule 14). Wave 3, branch
`graphics/sail-look`, folder `WindsurfingMMZB-graphics-sail`, brief `briefs/wave3_S_look.md`.

## Start (19 December 2026)

- Merged `origin/graphics/overhaul-18dec` (2873121, a fast-forward); `tools/check.sh` 624 files, 0 failed.
- Real frames looked at first: `v14_t53.0_sail_behind_crop.png`, `v14_t54.5_sail_crop.png`,
  `v07_t7.0_full.png`, `v07_t16.5_sail_crop.png` (and a 3x zoom of its film:
  `.sim_output/sail_look/v07_grid_zoom.png`: fine diagonal threads in the pink film; the batten
  pocket a dark band with a lighter stripe in it), and the game's `game_default_24kt_6views.png`.
- "Before" pictures: `.screenshots/sail/before/` (the default and NielsTrots 7.4 from the three
  angles, sheets in `real_vs_game/`).

## How the look works now

- `Game/windsurfer/sail_look.gdshaderinc` (new, this track's): the fragment of both sail shaders.
  The panel picture's alpha is a material step, ordered from the clearest to the most opaque (so a
  soft edge or a far mipmap is something in between): 0 clear film, 40 film tinted in the sail's own
  colour, 80 a print on film, 120 / 160 an opaque print on the back / front side only (the sail
  numbers), 200 an opaque print or patch, 255 woven cloth in the own colour. The same steps are in
  `gear_liveries.py` and `build_rig_models.py`'s `draw_sail_panels`; `SailLook` (`sail_look.gd`)
  has the numbers for tests.
- Film: blended over what is behind (`blend_mix`); how much shows through falls at a glancing view
  (the path through a tinted film grows as 1 / cos, the faces reflect more by Schlick), so a film is
  see-through square on and nearly opaque edge on; glossy (roughness 0.13: the sun's glare runs
  over it); a tinted film glows in its colour with the sun behind it (BACKLIGHT). The x-ply's
  threads: two families of fine lines crossing in diamonds (9 mm apart, 0.9 mm wide, 60 degrees to
  the battens: estimates read from video 07), drawn sharp close up and blurred into their mean
  cover where a pixel spans more than about half the spacing (a sheen far away, no flicker).
- Cloth: opaque, matt (roughness 0.8), a faint ripstop square every 6 mm (close up only).
- Prints: half matt (0.6), so the pockets and the number boxes stay dark against a bright sky.
- Draw order: the sail is in the see-through pass with `depth_prepass_alpha`: its opaque parts
  (cloth, prints, the sleeve) are drawn into the depth first, so they hide what is behind them and
  cast shadows; the film parts blend. The sea is drawn before the sail on purpose (`ocean.gd`,
  render_priority -1 and -2), so the film shows the sea. Both surfaces of the model (`sail_cloth`,
  `sail_window`) draw the same, so where the model put its window cells no longer matters.
- The sleeve: woven cloth in the model's colour, tinted by a race's colour as before (a brand
  sail's own colour as its tint keeps the picture as painted).

## Choices made (where I would have asked)

- **No change to `rig_visuals.gd` or the vertex code** (track R's): the film is decided per pixel by
  the picture, not by the model's surfaces. The materials R makes are reused as they are; the old
  uniforms (`roughness_value`, `translucency`, `tint`) are kept so nothing that sets them breaks.
- **`sail_colour` and `print_seen_through` in `sail_cloth.gdshaderinc` are left in place, unused**
  by the new fragment (they are in R's file; removing them would conflict with R's edits). My own
  versions are `own_colour` and the one-side print in `sail_look()`.
- **Coloured film with a blend, not a filter**: Godot's `blend_mix` lets the background through
  unfiltered, so a red film over the blue sea looks pinker than real red film. A filter would need
  a second pass or the screen texture (which does not hold the sea: it is see-through itself).
  Kept the blend; the tinted film is 70 % opaque square on so the brand's colour holds.
- **The default sail** (the HGO-like 8.0): the body is red tinted film (the HGO is red monofilm), the
  luff panel, the head and the foot are opaque cloth, the clear panel and the action window clear
  film; seams where the film meets the cloth and between the film's panels at battens 2 to 5; batten
  pockets as dark bands with two stitch lines and a darker batten; patches at the clew and the tack
  with rings and rays of stitching.
- **Brand sails**: the base of every sail is tinted film in the brand's own colour; each painter adds
  its cloth (a luff panel in every brand, a head and foot where the brand has one) and paints its big
  graphics as prints on film. s3kauai's lower sail is now clear film between white bands ("white and
  clear below", brand_research.md).
- **The text in the brand pictures was broken on this PC**: Blender 4.5.4 drops some of a letter's
  triangles when a font is turned into a mesh (the B of MMZB lost its lower half, see
  `.sim_output/sail_look/font_cmp.png`). `gear_liveries.py` now fills the letters' outlines itself
  (even-odd, grown by the bold), which matches the old pictures' letters (`font_new.png`).
- **The `.glb` sail models are rewritten by the gear builder** (4 bytes differ, the mesh is the
  same): they are not committed (the brief: track R owns the meshes).
- **A dev view of my own** (`Game/dev/sail_look_view.gd`): the rig view is R's and has no camera for
  the real frames' angles; this one has named shots in "leeward" axes and puts the sun where it was.
  `tools/graphics/sail_sheets.sh <label>` takes the pictures and makes the real-against-game sheets.

## Failed or not measurable

- The GPU time per frame reads 0.00 ms in both the rig view and my view tonight (the window has no
  Vulkan surface: "Couldn't get Vulkan surface capabilities", the screen is probably locked). The
  cost before and after could not be measured; see the report.

## Next

See the end of this file at each commit.
