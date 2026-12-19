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
