# Round 3, track A: the arms

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-body`, **branch**
`graphics/r3-arms` (checked out for you from the lead's head). **Time: at most 40 minutes.**

Read first: `CLAUDE.md`; [COMMON.md](COMMON.md) sections 2 to 9 (use the folder and branch above;
your track name for its three files is `r3_arms`); [PLAN_ROUND3.md](../PLAN_ROUND3.md) sections
0 to 4 (short). Then the investigation this track rests on, all of it:
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-body/.sim_output/arms/INVESTIGATION.md`
and its `measure.py`; the reviewer's sheet
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.screenshots/review/joined_r2/13_arms_zoom_player18.jpg`;
`Documentation/reports/graphics_overhaul/sailor_model.md` and `notes_body.md`. No downloads.

## What Max said, and what was measured

"The arms are way too thin."

- The body at rest (default build): upper arm 31.1 cm round, forearm 26.2, wrist 14.4. Real: a
  study of 15 professional windsurfers gives 32.9 for the upper arm; strong athletes 33 to 38;
  forearm 27 to 30; wrist 16 to 17.5 (the last two from memory, about +-1.5 cm). The lean build:
  26.8 and 23.9. The wetsuit is drawn as the body's own skin with no thickness, while the vest and
  lycra add about 2 cm to the trunk.
- **In the game's pictures the forearm reads about half as thick as real** (about 0.3 of the
  face's width; real 0.55 to 0.65; a pixel estimate, +-20 %). The model at rest is only a little
  thin, so the arm seems to lose thickness in the pose: the forearm's twist for the grip, the bent
  elbow, or the way the suit's shader narrows the forearm. Nobody has measured it yet.

## Tasks, in this order

**A1 Measure the arm as the game draws it (10 minutes).** With Blender (extend `measure.py`; do
not save over any model): pose the skeleton as on a reach with the hands closed on the boom (the
elbow bent about 105 degrees, the forearm turned for the grip; take the bone rotations from the
game's own pose if you can read them from `figure_skeleton.gd`, otherwise set them by hand and say
so) and measure the upper arm at mid-biceps, the forearm at its widest and at mid-length, and the
wrist, as girths, against the same cuts at rest. Also read `Game/windsurfer/sailor_suit.gdshader`:
what does it do to the forearm's and the wrist's thickness? Write the table in your notes: where
does the thickness go?

**A2 Mend what the pose loses.** If the twist or the elbow collapses the arm: spread the forearm's
turn along its length, so the posed forearm keeps at least 90 % of its rest girth. The twist is
set in `Game/windsurfer/skinned_sailor.gd` (`TWIST_SHARE`, about lines 45 and 556), and the skin
weights in the builder. If the shader narrows it: mend the shader.

**A3 Thickness, the investigation's step A.** In `sailor_suit.gdshader`: the girth's share falls
off less along the forearm, and the neoprene zones get a suit thickness of 3 to 4 mm. In
`build_sailor.py`: the variety's lowest girth goes from -8 mm to 0. Rebuild
(`tools/blender.sh tools/blender/build_sailor.py`, about 3 s) and measure again.

**A4 The build, only if the arm is still under the targets.** In `sailor_mpfb.py`: muscle 0.75
to 0.9 and weight 0.4 to 0.45. The hands 5 to 8 % larger if they now look small. Do not raise the
variety's upper limit (it already gives a 48 cm upper arm).

## Done when

- In the reach's pose the default sailor measures: upper arm 34 to 37 cm, forearm 28 to 30, wrist
  16 to 17.5; the leanest of the twelve not under 31 and 26. The table before and after, at rest
  and posed, in your notes and your report.
- Close pictures of the sailor on the board at 18 kt (`Game/dev/figure_view.gd`; its header lists
  the views; the autopilot and `--controller=player`), before and after, next to the real frames
  `full_v08_t3.0.png` and `full_v07_t3.0.png` (the lead's folder, `.sim_output/stance_ref/`), in
  one JPG sheet that you have opened: the forearm 0.5 to 0.65 of the face's width; the elbow and
  the armpit crease cleanly; no sleeve through the vest or the lycra at the shoulder; the hands
  still close round the boom; the twelve sailors' variety sheet still shows twelve believable
  builds.
- The body's tests pass (`tools/test.sh unit -gselect=sailor_model`, and `sailor`, `figure`), a
  test that pins the old girth numbers is changed keeping what it guards (say which), and
  `tools/check.sh` passes. `.import` and `.uid` files committed with the rebuilt model.

You own `tools/blender/build_sailor.py`, `sailor_mpfb.py`, `sailor_fit.py`, the sailor's model
files under `Game/assets/models/`, `Game/windsurfer/sailor_suit.gdshader`, the forearm's twist in
`Game/windsurfer/skinned_sailor.gd` and the body's tests. Not `figure_skeleton.gd`,
`windsurfer.gd` or `drawn_rig.gd` (track G is rebuilding the gybe there). Do not change the
skeleton's bone names, its rest pose or its lengths: track G's clash probe and the pose depend
on them.

Open every picture before you commit what it shows. If time runs short, hand over the last state
you measured and looked at. Commit and push after each task. Report as COMMON.md section 9 (at
most 300 words): where the thickness went (A1), what you changed, the before and after table, the
sheet's path, the commit id (pushed), what you could not verify.
