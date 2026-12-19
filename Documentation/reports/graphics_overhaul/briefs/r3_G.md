# Round 3, track G: the gybe (then the tack)

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-figure`, **branch**
`graphics/r3-gybe` (checked out for you from the lead's head). **Time: at most 60 minutes.**

Read first: `CLAUDE.md`; [COMMON.md](COMMON.md) sections 2 to 9 (use the folder and branch above;
your track name for its three files is `r3_gybe`); [PLAN_ROUND3.md](../PLAN_ROUND3.md) all of it
(short); PLAN_ROUND2.md section 3. Then the facts:

- The reviewer's investigation: `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.screenshots/review/joined_r2/INVESTIGATION.md`
  and its sheets there (`11_clash_tack_gybe18.jpg`, `01_flip18_now_side_behind.jpg`,
  `04_gybe_hands_before_now.jpg`), and its probe
  `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.sim_output/review/joined_r2/clash_probe.gd`
  with the traces `clash_*.txt` next to it.
- Video 01's flip at 0.1 s steps: `.sim_output/sail_ref/v01_gybe_12.6-15.0_every0.1.png` in the
  lead's folder (and `v02_gybe_22.4-25.6_every0.1.png`). No downloads.
- Round 2's notes: `notes_r2_sail.md` (the flip's timing; the mast's numbers through the flip,
  second stretch) and `notes_r2_figure.md` (F6, the free hand).

## What Max said, and what was measured

Max played it: "the sail going through the player" and "gybing is not good the sail rotates there
is no flip"; asked what is wrong with the gybe he chose "it goes through the sailor".

In the gybe at 18 kt (sailed with the player's keys): the cloth through the right arm as the flip
starts, the cloth and then the mast through the right thigh (4 to 8 cm), the mast through the left
shin all the way out; at 12 kt through the torso (11 to 15 cm). Against video 01 the flip differs
in four ways the picture can mend:

1. **The mast.** At the swap the physics throws its rake from 25 degrees forward to 25 back in one
   tick, and the drawn mast follows in 0.3 s. So the sail turns round a mast that lies 25 to 55
   degrees back, over the place where the sailor stands. In the video the front hand carries the
   mast forward and across, near upright, and the sail turns round it there.
2. **The pace.** The game's swing is even. The real one is slow while he lets go, whips over in
   0.2 to 0.3 s, and slows at the catch.
3. **The cloth.** The game's sail stays one stiff plate and its belly and battens go over
   mid-swing. The real sail is slack while it turns and fills with a snap on the new side.
4. **The sailor.** He stands tall; the real one is low and compact by the mast, pushes the rig
   away and takes the new side.

The board slowing from 9 to 5 kt is the physics': not yours.

## You own the gybe and the tack end to end

Yours: `Game/windsurfer/drawn_rig.gd`; the lines of `Game/windsurfer/windsurfer.gd` that pass the
drawn rig to the sail and the figure (about 440 to 470: today the sail's "held" flag keys off the
boom at about line 442; pass the drawn flip's progress to `rig_visuals` there so the sail fills
at the catch); the flip's part of `rig_visuals.gd` (the belly and battens going over); the
sailor's gybe and tack, which have no functions of their own but live inside `solve`,
`_place_hands`, `_place_feet` and `_wanted_hips` of `figure_skeleton.gd`; and the tests
`test_drawn_rig.gd`, `test_sailor_figure.gd`, `test_rig_visuals.gd`, the figure and sailor tests.

Not yours: `Game/sim/` and `Game/windsurfer/player_controller.gd` (the rake's throw at the swap
comes from there and stays); `skinned_sailor.gd` (track A is mending the forearm's twist there);
`rig_flex.gd` and `figure_body_cues.gd` (track I is adding springs there, with a few lines in
`rig_visuals.gd`'s `_set_cloth` and one offset at the end of `figure_skeleton.gd`'s `solve()`:
leave room there, and list every function you changed in your report, so the join stays clean).

## Tasks, in this order

**G0 The gate (10 minutes).** Copy the clash probe to `tools/graphics/clash_probe.gd`, tidy it and
give it a header that says how to run it. Run the gybe at 12, 18 and 24 kt on both tacks and the
tack at 18 kt: the deepest clash per body part and when. That table is "before".

**G1 The mast goes over with the sail, drawn later.** Through the flip's own time (0.6 s on the
plane, 1.6 s off it) the drawn mast does not jump to the physics' new rake. It is carried near
upright and a little forward and across, as in video 01, the sail turns round it there, and it
comes to the physics' mast as the sail fills: mast and sail arrive together, and from then on the
drawn rig is the physics' rig again (within the 1 to 2 degrees it follows today). This is rule 3
of the plan: later, never elsewhere. The way back is where it can go wrong: the physics' mast then
lies 25 to 55 degrees back and the drawn mast's own speed limit (`MAST_MAX_RATE_RAD_S`, 2.5 rad/s)
needs 0.2 to 0.4 s for that. So start the mast toward the physics' mast at the middle of the
swing, let it move one way only, and have it within 2 degrees of the physics' mast when the
flip's window ends: no lurch at the catch and no drift after it. A test holds that. Snap after a
gap over 0.5 s or a reset; sane at 1, 2 and 8 tick gaps.

**G2 Let go, whip, catch.** The swing: slow at first, the middle fast (most of the turn in 0.2 to
0.3 s of a 0.6 s flip), slow at the catch. While it turns the sail is slack: the belly flat, the
leech loose; the belly and the battens go over to the new side at the catch, not mid-swing, with
one small overshoot. Use what `rig_visuals.gd` already has for luffing and the battens' going
over; add no new mesh attribute.

**G3 The sailor out of the way.** Low and compact by the mast through the flip, the hand on the
mast carrying it (G1), the free hand as round 2 left it (at the chest, taking the boom as it
arrives). Move the body, the knees or the feet as far as it takes that no part is inside the
sail, the mast or the boom: **the gate is the clash probe: nothing deeper than 3 cm at any tick of
the gybe at 12, 18 and 24 kt on both tacks, through the flip and on the way out.** After the
flip's window the mast is the physics' own and you may not move it: there the sailor makes room.
At 18 kt the mast is through the left shin from about 33.1 to 34.9 s: move the front foot and
shin. If a clash is still left that the body cannot get out of, say which and by how much.

**G4 The tack, with the time that is left.** It is the worst: through the turn the mast and cloth
pass through the thigh, the torso and the head, and after it he stands inside the mast and sail
while the board is stalled. Same gate. If you cannot finish it, hand over the gybe and the tack's
"before" table.

## Done when

The probe's table before and after; a test that holds the gate in the gybe (and the flip's
duration test still passes); sequences at 0.1 s steps, close, from high and from the side, at 18 kt
and at 12 kt, next to video 01, in JPG sheets that you have opened; no joint moves more in one
tick than hand 8 cm, knee 4.4 cm, pelvis 2.2 cm, head 6 cm; the figure, sailor, `sailor_figure`
and `drawn_rig` tests and `tools/check.sh` pass. Commit and push after each task.

Open every sequence before you commit what it shows. If time runs short, hand over the last state
you looked at that is better than "before" in the probe's table and no worse in the pictures.
An independent reviewer will run the same probe and take its own sequences next to the build Max
played.

Report as COMMON.md section 9 (at most 350 words): per task what is in the game, the probe's
before and after, the functions you changed, the sheets' paths, the commit id (pushed), what you
could not verify.
