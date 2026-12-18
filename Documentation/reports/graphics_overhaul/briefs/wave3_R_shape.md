# Wave 3, track R: the sail's shape, made like the real thing

Read [COMMON.md](COMMON.md) first. This brief replaces `wave3_R.md` for now (the board's and fin's
cues, the small parts and the surfaces wait until the sail is right).

## Why

The team looked at the sail and said: "the sail is really ugly still", "the loose leech is ugly,
do more research about how that works", "flipping the sail and the profile need to be better".
They are right. Held against real frames, the game's sail is a flat plate with a thin edge. The
numbers of waves 1 and 2 (the twist in degrees, the masthead's bend) may be right and the picture
is still wrong, because nobody held the picture against the real thing. **From now on a task is
done when the game's picture, taken from the same angle as a real frame, looks like that frame**,
and you say honestly what still differs. An independent reviewer will take its own pictures and
judge them against the same frames after you.

## The real thing (look before you build)

In the lead's folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` (read only):
`Documentation/reports/graphics_overhaul/research/sail_from_videos.md` and the frames it names
under `.sim_output/sail_ref/`. Open at least: `v14_t53.0_sail_behind_crop.png` (a race sail from
behind and to leeward: the whole wing), `v07_t16.5_sail_crop.png` (the luff close: how wide and
round the sleeve is), `v07_t7.0_full.png` (from ahead: the twist), the gybe sheets of videos 01 and
02, and the game's own `game_default_24kt_6views.png` and `game_flip_stern_8frames.png` next to
them. The makers' numbers for the default sail are in `tools/blender/build_rig_models.py`'s header
and `Documentation/reports/fleet_gear/`. Look for more yourself where a frame leaves a doubt
(WebSearch: a slalom race sail rigged, seen from the mast top and from the clew; camber inducers).

## Start

In your folder: `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec`, then
`tools/check.sh`. Read your track's `notes_rig.md` and `join_m2.md`.

## What to build, in this order

1. **The luff: a wide, round sleeve.** A race sail's front is a wing's nose: the sleeve is about a
   hand and a half to two hands wide at the boom and narrows toward the head, round in section,
   and the cloth leaves it smoothly (the camber inducers hold the battens' fronts against the
   mast). Today it is a thin tube. Read the real width off the frame and the makers' data.
2. **The profile.** Deep and round in the front third, flat in the back half, deepest low down,
   flatter toward the head, so that from behind, from ahead and from above the sail reads as a
   wing and not as a board. The depth the picture draws need not be the physics' `camber` number:
   draw the depth of the real flying shape (the tunnel paper's batten that wave 2 read, the
   frames) and say what you took. The battens are stiff rods that hold that shape: they show as
   dark lines with their curve, and their tips stand a little past the leech.
3. **The twist and the loose leech are one thing.** In the frames the top two or three panels
   fall away to leeward as one smooth curve of the sail's own cloth; the leech below stays taut;
   the battens stay straight; nothing trembles while the sail is loaded (cloth flutters only when
   the sail luffs). Take the tremble of wave 1 out of the loaded sail. The amount still comes
   from the physics' twist (wave 1's `rig_flex.gd`); the shape comes from the frames. From ahead
   and from behind at 18 and 24 kt the head must visibly fall off, as in `v07_t7.0_full.png`.
4. **The red ribbon at the masthead.** In every picture a red squiggle floats above the head,
   apart from the sail. Find what it is (a telltale or wind ribbon of the effects?), why it floats
   loose, and whether a real race sail carries one. Mend it or keep it for the F3 view only, and
   say what you did and why.
5. **The flip.** The dev view you used in wave 2 does not swing the boom, so its frames are all
   alike. Show the flip in a real tack and a real gybe in the sailing scene (the autopilot can do
   both: `Game/main.gd`, `Game/dev/dev_capture.gd`; track F's `figure_view.gd` has
   `--manoeuvre=tack|gybe`). In the frames the sail is let go, goes soft and nearly flat, swings
   round the mast, and fills on the new side with its battens going over; on the plane that takes
   0.6 to 0.75 s (`research/docs_and_tools.md`), slower off the plane. A sequence every 0.1 s
   must show a clear change from frame to frame.

## Rules for this wave

- **Rule 11 is loosened**: the sail's mesh may change, on one condition: the change is made in
  the shared builder, every brand sail is rebuilt from it
  (`tools/blender.sh tools/blender/build_gear_models.py`, see CLAUDE.md), `test_gear_models.gd`
  and `test_rig_visuals.gd` pass, and the rebuilt files are committed. **The UV layout does not
  change** (UV.x from luff to leech, UV.y up the mast, UV2.x the chord): track S paints the sail's
  panels by it this same wave.
- **Track S** (a new track, folder `WindsurfingMMZB-graphics-sail`) works at the same time on the
  sail's material and the brand liveries: the fragment code of `sail_cloth.gdshader` and
  `sail_window.gdshader`, a new `sail_look.gdshaderinc`, `tools/blender/gear_liveries.py` and the
  panel pictures. **You** own the meshes, the vertex code and the bend functions
  (`sail_cloth.gdshaderinc`'s `bend_sail`, `mast_bend.gdshaderinc`), `rig_flex.gd`,
  `rig_visuals.gd`, `rig_view.gd` and the tests. Do not touch the fragment code or the pictures.
- No change under `Game/sim/`. The physics decides how much; you decide how it looks.
- Cost: the rig view's GPU time with the same frame cap before and after (rule 8).

## Done when

For each of the five points: a sheet with the real frame on the left and the game's picture from
the same angle on the right, on a brand sail (`--gear_sail=<id>`; ids are the file names in
`Game/gear/sails/`) and on the default sail, under `.screenshots/rig/real_vs_game/`; and under each
sheet, in your notes, what still differs. If you would not show a sheet to a slalom sailor, it is
not done: keep working on the worst one first. The tests and the check pass.
