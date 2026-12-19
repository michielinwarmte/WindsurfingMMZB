# Round 2, track S (the sail): notes

Builder: Opus, 19 December 2026 from 10:13, folder `WindsurfingMMZB-graphics-sail`, branch
`graphics/r2-sail` (from `d00689c`). Brief: [briefs/r2_S.md](briefs/r2_S.md). Pictures in
`.screenshots/r2_sail/` (git ignores it), throw-away scripts and logs in `.sim_output/r2_sail/`.

## S1 The flip at the videos' pace: done

**What was wrong, measured** (`.sim_output/r2_sail/clew_before.txt`, from
`Game/dev/figure_motion.gd --cases=gybe18,gybe24 --dump=29,45 --dump_joints=clew`): the drawn
boom already swung round the nose (DrawnRig), but at a fixed 5 rad/s with smoothstep easing.
The whole swing took 0.65 s in both lake gybes, but the clew's sweep across the board (its x from
-0.5 m to +2.0 m) took **0.20 s**: smoothstep's middle is 1.5 times the mean pace, and the swing is
232 degrees. That is the "about 0.2 s whip" the round 1 reviewer saw. The largest clew step was
0.25 m a tick. The board speed at the flip was 2.9 m/s (lake, 18 kt) and 5.3 m/s (24 kt), i.e.
off the plane, where video 03 takes 1.6 s.

**What is in the game now** (`Game/windsurfer/drawn_rig.gd`):
- A gybe's rig flip takes `gybe_flip_time_s(speed)`: 0.6 s on the plane (videos 01 and 02),
  1.6 s off it (video 03), straight between 3 m/s and 8 m/s board speed (the two speeds are
  ESTIMATES; the two times are measured, INDEX.md "Gybes: the flip").
- The easing is a trapezoid of pace (speed up over the first quarter, even, slow down over the
  last quarter): top pace 1.33 times the mean instead of 1.5.
- The speed comes in as a new last argument of `DrawnRig.update()` (default: planing), passed by
  `windsurfer.gd` (one line, `sim.telemetry.speed_ms`). Choice: the speed is read at the flip's
  start and held for that flip.
- A swing through the tail (a boom sheeted in near the centreline) keeps its old rate.

**After** (`.sim_output/r2_sail/clew_after.txt`): gybe18 (2.9 m/s) 1.60 s, gybe24 (5.3 m/s)
1.10 s, clew sweep 0.37 s at 24 kt and about 0.6 s at 18 kt; largest clew step 0.10 to 0.13 m a
tick (was 0.25). In the rig view's 18 kt gybe (tripletone 7.7, player's controller) the rig goes
over from 6.5 s to about 7.4 s, smoothly, sailor in it.

**The tack:** no one-step swap of the boom in the tack: in `tack18` the physics' boom crosses the
centreline by itself over about 3 s (largest clew step 0.11 m a tick) and DrawnRig's flip never
starts. Nothing changed there.

**The battens** (rig_visuals.gd) still wait for the drawn boom (FLIP_HOLD_BOOM_X, at most
FLIP_HOLD_MAX_S = 1.0 s) and go over from the bottom up; at 1.6 s the boom crosses the
centreline at about 0.8 s, inside the hold's cap. Unchanged.

**Tests:** `Game/tests/unit/test_drawn_rig.gd` (new): 0.6 s and 1.6 s on both tacks, round the
nose, the swing's 10-90 % over half the time, ends on the physics' boom, sane at 1, 2 and 8 tick
gaps, snap after a gap over 0.5 s and after a reset. The one test in `test_sailor_figure.gd`
(`test_drawn_boom_swings_across_instead_of_jumping`) now names 0.6 s. Both files pass.

**Sheets:** `S1_gybe_vs_v01_side.jpg`, `S1_gybe_vs_v01_above.jpg` (video 01's flip on top, the
game below, 0.1 s steps), `S1_gybe_side_after.jpg`, `S1_gybe_above_after.jpg` (2 s at 0.1 s).

**Seen, not mine:** in the rig view's gybe the drawn mast rakes back 25 to 40 degrees during and
just after the flip (6.9 to 7.7 s) and comes up again by 7.9 s; that is the physics' mast through
DrawnRig's mast spring, as in round 1. For the joined look: the hands ride the drawn boom
through a flip that is now 0.6 to 1.6 s long, and `flipping` (the back hand free) lasts as long.

## S2 Tinted film keeps its colour: checked, nothing changed in the game

**Finding.** Tinted film with a colour already keeps it over the lake and over land: s3kauai 7.6
(film tinted teal, its brand's primary 0.04, 0.56, 0.63) reads teal at the player's camera on the
lake, savanna 7.5 (orange, 0.76, 0.35, 0.12) reads orange over the water and the mountains
(`.screenshots/r2_sail/S2_film_lake.jpg`, next to video 07 at 7.0 s). Round 1's FILM_OWN_LIGHT
does that. **tripletone 7.7 is not a teal film**: its livery tints the base film in the brand's
primary, near black (0.086, 0.098, 0.118, `Game/gear/brands/tripletone.tres`; the panel picture's
film pixels are (22, 25, 30) with alpha 40, "tinted"). It is a smoke film like point9's, and reads
as one; its teal is the luff panel, the leech tape and the pixel squares. Round 1's reviewer called
it "light tint" and the plan took that over.

**Tried and not kept:** the film's own light lifted to the whole FILM_OWN_LIGHT for clear film (cap
2.2 to 4.0) and a sheen (the film's specular raised by 1 / sqrt(alpha), so the blend does not cut
its sky reflection and glare to a sixth). Before and after are the same to the eye and within 3 to
5 of 255 in the pixels, on the lake and in the rig view (`S2_film_rigview_A.jpg`,
`S2_film_rigview_B.jpg`: tripletone, s3kauai, savanna 8.0's glow, point9's smoke). A change nobody
can see only risks the glow and the prints, so the shader is as round 1 left it. The trial is kept
at `.sim_output/r2_sail/sail_look_sheen_tried.gdshaderinc` (not tracked).

**For the lead:** if the team wants tripletone to be a teal sail, that is a livery choice, one line
in `tools/blender/gear_liveries.py` (`paint_sail`: `sail.picture(brand["primary"])` per brand, or a
tripletone-only tint with `c["secondary"]`) and a rebuild of its five sails. Not done: it changes a
brand's look, which is the team's call, not a repair.

*Done when:* met for coloured tints (teal, orange) on the lake; tripletone 7.7 reads as what its
livery is, a smoke film. Smoke film, glow and far-side prints: unchanged (no change made).

## S2b The loose leech from behind: only the upright rig hides it

At 24 kt (savanna 7.5, rig view, open water, `--gust=6`), RigFlex printed a head twist of 17.6
degrees at an apparent wind of 10 m/s. The drawn head twist is the physics' top-batten twist times
`RigFlex.head_share` (at least 1, the twist's curve carried up to the head) and is capped only at 40
degrees, so the picture draws all the twist the physics has, and the top panels fall away along the
twist's curve (sail_cloth.gdshaderinc). From astern the upright rig shows the sail nearly edge-on,
so the head's fall-off is hardly visible; from leeward the top panels do turn away. Video 14 at
53 s sees the face of a rig raked back and leaned to windward, and so the head falling off.
Sheet: `.screenshots/r2_sail/S2b_leech_24kt.jpg` (stern, behind-windward, high behind, leeward,
v14 at 53 s, v07 at 7 s). Nothing to mend in the picture: the rake is track P's. Not checked in
this time box: a full gust sequence (only the gust's first moment was captured) and the
player's controller.

## S3 Every sail looked at: sheet made and opened; one mend kept

**The sheet:** all 36 brand sails from leeward (the rig view's `port` camera, starboard tack,
18 kt, open water, no waves), `.screenshots/r2_sail/S3_all36_before_part1.jpg` and `_part2.jpg`
(1920 wide each). It was taken while the mends below were being made: the southsails sails in it
already carry the first try of the name's move (0.24 m), not the kept one (0.40 m).

**Mended and kept: southsails' name under the sleeve.** `tools/blender/gear_liveries.py`
(`southsails_sail`): the name now starts `SOUTHSAILS_NAME_CLEAR_M` = 0.40 m behind the luff panel's
edge at its height (was a fixed 0.25 m from the mast) and keeps clear of the leech; the five
southsails panel pictures are rebuilt. At 0.24 m the 6.0's first S still hid behind the sleeve's
leeward side from leeward; at 0.40 m "SOUTHSAILS" reads whole on the 6.0, 8.6 and the freerace
7.7 from both sides (`S3_southsails_name.jpg`). The name sits a little further aft on all five.

**Tried and not kept: the crisp show-through on an opaque white panel.** gg 8.4's model name is a
front-only print (code 160) on its white foot (code 200, a print on both faces), and the shader
treats every front print as lying on film, so from windward the name shows mirrored through the
white foot. Two shader rules (tell "lies on a code 200 panel" from the picture's smaller copies,
then show the panel's blurred colour) changed nothing visible (`S3_gg84_foot.jpg`, before and after
the same; a probe with the rule forced everywhere moved the picture by 0.3 of 255 on average). Not
kept; the trial is `.sim_output/r2_sail/sail_look_panel_tried.gdshaderinc`. A livery-side mend is
the next try: give gg's model name on the foot its own code that does not show through, or print
it on the white foot's back face as well (a code 200 print).

**Left, not mended (for the next round):**
- The soft bends and small steps in the pocket lines seen at a slant (nielstrots 6.5 and 9.0,
  gg 5.7, southsails 6.0, savanna 5.5): not visible at the sheet's size from leeward; not touched.
- s3kauai 6.1's top pocket folding at the corner near the head: not touched.
- The crisp show-through on gg 8.4's foot (VAPOUR) and in nielstrots 9.0's window (RTRACING): above.
- New from the 20 never sampled: **savanna freerace 7.0's whole back half reads black from
  leeward** at 18 kt (`.screenshots/r2_sail/S3_savanna_freerace70_leeward.jpg`); the savanna slalom
  sails show a smaller dark corner at the clew from the same camera. Not looked into (shading or
  self-shadow of the back half). s3kauai's "3" in its name is hard to read from leeward at the
  sheet's size. Nothing else on the sheet looks broken: straight battens, wide heads, number boxes
  and names in place on all 36.

**Tests:** `gear_models`, `rig_visuals`, `sail_look`, `drawn_rig`, `sailor_figure` pass;
`tools/check.sh` 650 files, 0 failed (after S1).

## S4 The sleeve from close ahead: not started (time)

Raw screenshots deleted after the sheets were made; the sheets (JPG) are in `.screenshots/r2_sail/`.

## Second stretch (11:04 to 11:30): the mast in the flip, and the sails left over

### The mast during the flip: the physics puts it there, nothing changed

Probe: `.sim_output/r2_sail/flip_mast_probe.gd` (not tracked): the default gear, 18 kt, the
player's controller sailing the same gybe as the rig view (bear-away at 12 s, Space at 14 s); every
tick the physics' mast (`SailModel.rake_rad`, `rig_lean_rad`, and its direction) against the
drawn mast, in the board's axes and in the level frame (the board's heading, upright). Log:
`.sim_output/r2_sail/flip_mast_before.log`. In the level frame, at the physics' swap (+6.5 s):

| s after the start | physics: rake, lean, from upright | drawn: rake, lean, from upright | flip |
|---|---|---|---|
| 6.40 | -17 (forward), +26, 30 | -17, +26, 30 | no |
| 6.58 | **+34 (aft)**, +29, 41 | -1, +27, 27 | yes |
| 6.75 | +36, +29, 43 | +30, +29, 38 | yes |
| 6.92 to 7.50 | +36 to +33, +29 to +23, 43 to 38 | the same within 1 to 2 degrees | yes |
| 7.75 | +26, +13, 29 | +30, +18, 33 | ends |
| 8.25 | -1, -13, 13 | +3, -9, 9 | no |

`SailModel.rake_rad` itself turns from -25 to +25 degrees in one tick at the swap (the sail's
side changes, and the rake goes with it), so the physics' mast swings from 17 degrees forward to
34 degrees aft at once and stays 38 to 43 degrees off upright for about 1.2 s. The drawn mast
reaches it in 0.3 s (its turn-rate cap, MAST_MAX_RATE_RAD_S) and then follows it within 1 to 2
degrees; afterwards it trails the physics by 4 to 5 degrees for half a second (the follow spring).
The drawn rig adds no lean-back of its own, so by the brief's rule it stays (round 2 rule 7: the
picture may not hold the rig where the physics does not). For track P and Michiel: the physics'
rake flips sign at the swap, which puts the rig 34 degrees aft through the whole flip; in video 01
(13.8 to 14.4 s) the mast stays near upright. A physics request is written.

### savanna freerace 7.0's black back half: round 1's, cause not found

Nothing on this branch touches savanna's sail (the shader is round 1's again, the livery change is
southsails' only), so it was in round 1's state. Ruled out: the panel picture (the back half is
the same tinted orange film, code 40, as on the slalom 7.5); the model (the same six materials and
four cloth surfaces as every sail); the camber (0.072 against 0.075); the stall (it changes only the
shape). Seen: from above and astern the freerace's sail stands at a wider angle to the board than
the slalom 7.5's in the same 18 kt (`.screenshots/r2_sail/S3_savanna_freerace_views.jpg`), so its
back half may be seen from its shaded side or lie in the front half's shadow. Not mended.

### s3kauai 6.1's top pocket, and the pocket-line bends: not reached

The pockets are straight segments in the flat picture from each batten's start to its end
(`batten_pockets`, gear_liveries.py). The guess to test next, not proven: on these five sails a
pocket crosses the cloth's triangles at a slant instead of running along a row of the mesh's
vertices, so the bent surface shows its corners on the line. Not mended.

### The 36-sail sheet again ("after")

`.screenshots/r2_sail/S3_all36_after_part1.jpg` and `_part2.jpg` (rig view, leeward, 18 kt;
the kept southsails name). The same as the "before" sheet but for the southsails names, which
now read whole. Left, as listed above: savanna freerace 7.0's black back half (and the slalom
savannas' dark clew corner), the pocket-line bends and s3kauai 6.1's top pocket (not reached),
the show-through on gg 8.4's foot and nielstrots 9.0's window, s3kauai's "3" hard to read from
leeward at this size, the sleeve from close ahead (S4), and the rig standing 34 degrees aft through
the gybe's flip (the physics' rake).
