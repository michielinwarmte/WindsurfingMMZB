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
- Prints: nearly matt (roughness 0.75, specular 0.25), so the pockets and the number boxes stay
  dark against a bright sky (at 0.35 they caught the sky's glare and read as pale glass rods).
- A darker dye stops more light: a tinted film's opacity runs from 0.6 (a white tint) to 0.9 (black
  smoke film) with 1 - sqrt(its colour's brightness, linear) (estimate). Without it the black,
  navy and smoke sails (Tripletone, Point.9, SouthSails, NielsTrots) read washed-out grey against
  the sky in the gear view; the red default sail is now about 0.79, the orange Savanna 0.76.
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

## The real-against-game sheets and what still differs

`tools/graphics/sail_sheets.sh final` -> `.screenshots/sail/real_vs_game/<sail>_<shot>.png` (real
frame left, game right), for the default sail, NielsTrots 7.4, Savanna 7.5 and s3kauai 7.6, from
three angles: `behind_lee` (video 14 at 53 s), `windward_backlit` (video 07 at 7 s), `luff_close`
(video 07 at 16.5 s). The 36 brand sails: `.screenshots/sail/real_vs_game/all_36_brand_sails.png`
(gear view, `tools/graphics/sail_contact.py`; the brand sheets with both sides in
`.screenshots/gear/<brand>_sails.png`). Before: `.screenshots/sail/before/real_vs_game/`.

What still differs, per angle (worst first):

- **behind_lee (from behind and to leeward)**: the real sail is closer and more square to the
  camera (it fills the frame), shows a much bigger share of clear film in its middle and lower
  panels (grey, the sea through it) with the graphics printed on that clear film, and the sailor
  beside the clew. The game's Savanna is tinted orange film all over by its brand design (Severne's
  all-red look), so it reads more solid than the real sail from this angle; s3kauai shows clear film
  only in its lower third. The sky is a clear blue in the game where the real day is hazy, so the
  colours are harder and the film's sheen is less. The profile, the leech and the twist are track
  R's. The camera is still a little further than the drone was.
- **windward_backlit (the windward side, sun behind the sail)**: the film now glows in its colour
  with the sun behind it and the opaque luff panel, head and foot stand out dark, as on the real
  frame; the real pink film is lighter and more even (a light tint), the game's red and orange films
  are deeper; the real luff sleeve is wider (track R). The real frame has a green shore behind; the
  game has sky, so the film is seen against a brighter background.
- **luff_close**: the threads show as a fine diagonal grid in the film close up, the pockets are
  dark bands with stitching, the luff panel is opaque cloth with the brand's print; the real frame's
  sleeve is navy and wider (the default and NielsTrots sleeves are red and black: brand design and
  track R's width). The real number box is dark with light letters; NielsTrots' is white (the
  research's rule: white boxes on dark sails).
- **The 36 brand sails (gear view, plain sky)**: every sail is film with its cloth where it is
  needed; against the bright sky the dark smoke films (Tripletone, Point.9, SouthSails) read dark
  grey, the light ones (Savanna, s3kauai, GG) pastel: that is how tinted film looks against the
  light, but it is lighter than the brands' studio pictures (taken against white with the light in
  front).

## Next

- A filtering tint (the background through red film should turn red, not pink): a second pass or
  a screen-texture trick; not done (see "Choices").
- The cost: the GPU time could not be measured tonight (the window has no surface); measure the rig
  view and the 8-AI sailing scene before and after on Max's screen.
- The sun's glare: comes from the engine's light (roughness 0.13 on the film); seen as streaks on
  the head in `behind_lee`; not checked in motion.

## State at the end of the run (19 December 2026, about 03:00)

- Commits on `graphics/sail-look`: S1 3fddc9a (film and cloth, brand sails repainted), S2-S4 96c602a
  (dark dyes, matt prints, far threads), S5 b7ea93a (the capture set's brand sails), this notes
  commit. All pushed.
- Checks: `tools/check.sh` 628 files, 0 failed; test_sail_look 6/6, test_gear_models 8/8,
  test_rig_visuals 48/48, test_gear 29/29, test_effects 19/19; `capture.sh <label> --only=rig,luff
  --quick` complete with the brand sail.
- Left uncommitted on purpose: the 36 rebuilt sail `.glb` files (4 bytes differ, same mesh; track R
  owns the meshes) and `gear_set.json` (only its line endings changed).
- Not measured: the GPU cost (no Vulkan surface tonight). Not seen: any of it in motion.

## Repair round 1 (19 December 2026, after the independent look sail_m3)

Merged the joined milestone 3 first (427d15e). Held against v14 at 53 s and v07 at 7 and 16.5 s.

1. **See-through**: a light tint now lets about 56 % through square on (opacity 0.4), black or navy
   smoke about 30 % (0.68), a print on film about 36 % (0.62); the tint counts as light from a linear
   brightness of 0.2 (orange, aqua, pink, violet nearly). The lower panels: Tripletone clear film
   between a pearl band and a pearl foot, Point.9 a large grey window, s3kauai clear between white
   bands, the others already film or window there. At the player's camera from leeward the sailor
   and the horizon show through every brand checked (`real_vs_game/r1_player_cam.jpg`). Left: a
   coloured film over the bright sky turns pastel (an orange one lilac), because the blend does not
   filter the background by the film's colour (item 6, not done: it needs the screen texture, which
   does not hold the sea).
2. **Glow**: the sail has its own light() (`sail_light`): Lambert from the front, the glow only from
   behind (the engine's BACKLIGHT also lit front-lit film at a slant), GGX for the glare. The glow is
   divided by the blend's alpha so a see-through film is not dimmed by being blended. The film now
   lights up in its colour with the sun behind it, the cloth, the pockets and the sleeve stay dark
   (`real_vs_game/r1/real_vs_game/savanna_slalom_7_5_windward_backlit.jpg`).
3. **Far side's prints**: every print on film, every name, size and logo is printed on the front
   (or on the back for the starboard number); from the other side it is the sail's own film over a
   soft copy of the print, a third of its contrast, as see-through as that film. A print on opaque
   cloth (new step 228: NielsTrots' name up the luff, the default's "8.0" in the foot) does not show
   from behind at all. Costs two more reads of the panel picture per point (no new pass).
4. **Number boxes**: between battens 4 and 3 (port) and 3 and 2 (starboard), parallel to them,
   0.26 m high (was 0.37), muted grey-black and grey-white; still "MMZB".
5. **Sleeve**: dark woven cloth on every sail: the model's colour darkened to at most 0.035 linear
   brightness, hue kept (the joiner's rebuild needs no change); Savanna's thin strips along the
   luff removed. The sleeve's width is track R's.
6. Not done (see 1).

Pictures this round: 35 (raw PNGs deleted after the sheets). Sheets: `.screenshots/sail/real_vs_game/`
`r1_player_cam.jpg`, `r1_backlit_and_behind.jpg`, `r1_nielstrots_backlit_luff.jpg`, and the close
sheets in `.screenshots/sail/r1/real_vs_game/` (JPG). The 36-sail sheet was not remade (picture
budget); four brands checked in the gear view.

## Repair round 2 (19 December 2026, after the re-check sail_m3_r1; this round also the shape's files)

Merged the joined repair round 1 first (301dc0e).

1. **The battens.** Two roots. (a) The printed pocket started 0.2 m straight aft of the batten's luff
   end, at that end's height: off the batten's own line, so it crossed the cloth's rows; the shader
   moves the cloth between battens (the loose leech's tremble and hollow, the stall's tremble, all
   zero only on a batten's row), so at 24 kt on the big Savanna the off-row pocket was bent in steps,
   and the tip (on the row) left the printed line. Now every pocket (all brands, the default) lies on
   its batten's line from the luff to the leech. (b) The measured belly profile (1 - t^1.15 aft of the
   draft) bends infinitely sharply at the draft: every batten seen at a slant showed a corner at about
   a third of the chord. Its top is now rounded (DRAFT_ROUND 0.12, the shader and RigVisuals alike,
   within 0.05 of the tunnel's figure, a test for the corner). Checked by eye on the 36 brand sails
   (gear view, `real_vs_game/sails_large_1..4.jpg`) and savanna 8.0 at 24 kt in the look view: straight
   pockets with the tips on their ends; seen from the side a twisted sail's battens still curve with the
   profile (a gentle bend toward the leech, the camber seen at a slant).
2. **Prints.** Savanna's name in its own panel between the boom's batten and the next, along the
   battens; the number boxes between battens 4-3 and 3-2. Savanna's head wider (head_x 0.39 -> 0.46,
   foot_aft_x 0.88 -> 0.85, the area fit keeps 8.0 m2). Seen in the gear view: four Savanna sizes show
   the name mirrored and faint from the port camera while the 8.0 and the freerace read right, and the
   pictures are identical in layout: a gear view matter, not seen in the game's view (not solved).
3. **Film over dark water.** The film's own lit colour: its albedo raised by 0.62 / alpha (at most 2.2
   times), so it is lit like 62 % of an opaque cloth of its colour however see-through it is; the glow is
   divided back. On the lake and at Sotavento at the player's camera the orange, aqua and red films keep
   their colour (`real_vs_game/r2_player_cam.jpg`); a black smoke film (Tripletone) still reads as dark
   glass over bright mountains, as smoke film does.
4. The sleeve close from ahead: not done.

The rebuilt sails: only the six Savanna models changed (their table); the default sail.glb and every
other brand's model are byte-identical; all 37 pictures redrawn. 47 screenshots this round.
