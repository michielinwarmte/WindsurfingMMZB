# Round 2, track F: the sailor's stance

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-figure`, **branch**
`graphics/r2-figure` (already checked out for you, from the lead's head; the game in it is
round 1's joined game). **Time: at most about 75 minutes.** No downloads: every video and frame
you need is on this PC.

Read first: `CLAUDE.md`; [COMMON.md](COMMON.md) (its sections 2 to 9 bind you; use the folder and
branch above, and `r2_figure` as your track name for the three files of its section 6);
[PLAN_ROUND2.md](../PLAN_ROUND2.md) all of it, and PLAN.md sections 3 and 8;
`research/stance_from_videos.md` and the frames it names (lead's folder, `.sim_output/stance_ref/`);
`research/rig_rake_for_the_team.md` sections 1 and 4.

## Where round 1 stopped (read these, they are short)

- The pose in the game is round 1's passed pose (`ca5af2a`): hands at eye level, but a stiff tall
  body, elbows 101 to 117 degrees, and at 24 kt it leans back more instead of tucking in:
  `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.screenshots/review/sailor_m3_r1/REVIEW.md`.
- A lower seat was tried and refused (`78e00c1`, branch `graphics/sailor-figure`): right at 18 kt,
  hands 11 to 18 cm above the head at 24 kt: `.screenshots/review/sailor_m3_r2/REVIEW.md` in your
  folder. A last try with the hands clamped is in `.sim_output/stance/figure_skeleton_r2_lasttry.gd`.
  You may reuse ideas from both with `git show 78e00c1:<path>`.
- The lesson: a seat tuned by hand at one rig position breaks at another. The boom sits where the
  physics holds it (about 1.2 m above the deck at the hands, only about 0.3 m to windward of the
  feet), and on the player's own controller the rig is more upright still.

## Your tasks, in this order

**F0 One ruler (10 minutes).** Copy the reviewer's probe
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.sim_output/review/sailor_m3_r1/probe.gd`
to `tools/graphics/stance_probe.gd` (tidy it, give it a header saying how to run it). Two things
are added:

- **The player's controller as a second mode.** The physics-only tools (`reality_check.py`,
  `run_push.gd`) draw no figure, so build the board the way `Game/dev/figure_motion.gd` lines 132
  to 140 do (the full board node with its hands), with the player's controller sailing hands-off
  (it holds its heading with no key pressed, `player_controller.gd` about line 300). Add the
  option `--controller=player` to `Game/dev/figure_view.gd` and to the probe. In the sailing
  scene the same thing is `res://main.tscn` without `--autopilot=1`.
- **Each angle twice:** in space (as now), and as seen in the side picture. The videos' targets
  were measured in the picture (`research/stance_from_videos.md` line 16), and round 1 read trunk
  41 in space against 28 in the side picture. Targets are judged on the side-picture numbers.

Run it on today's pose first and keep that table as "before" in your notes. Every number you
report comes from this probe.

**F1 The seat worked out from the boom.** Replace the hand-tuned seat by a small search each tick
(or each few ticks, eased): from the hands' place on the boom, the feet in the straps and the
physics' body position, pick the hips and trunk that best meet these, in this order:

1. The hands at or below the eyes. Always, on both tacks, both controllers, 12 to 30 kt. Hard.
2. More power, more tuck: at 24 kt the hips are lower, the hip angle smaller and the trunk more
   upright than at 18 kt. The videos: trunk 20 to 27 degrees lightly powered, 5 to 15 fully
   powered; hip angle 112 to 125, then 100 to 110; back knee 130 to 155; hips 0.2 to 0.43 of a
   leg above the ankles and 0.9 to 0.96 out.
3. Arms as long as 1 and 2 allow (the videos: front elbow 145 to 169, back 114 to 150).
4. The harness loop 0.3 to 0.5 m below the boom, taut, ending at the hook.

The hips must stay near the physics' own body position (round 1 kept them within about 0.45 m at
the worst moment); say what distance you hold. Keep it cheap: it runs for 21 boards (measure the
picture cost per board before and after, the way `notes_figure.md` did). Ease with `sim.time_s`.

*Done when:* the probe's table at 12, 18 and 24 kt, both tacks, both controllers shows no hands
above the eyes; trunk and hip angle at 24 kt smaller than at 18 kt; the front elbow at 18 kt above
round 1's 103 to 112; a test holds the ceiling in a reach with gusts at 24 kt and through the
18 kt gybe; the cost per board rises by at most 0.02 ms a tick, measured back to back. And you have opened the side, ahead, windward and player's-camera pictures at
18 and 24 kt next to the real frames and they are not worse than round 1's sheet
`01_stance_old_new.jpg`.

**F2 The 12 kt stance.** Off the plane: standing back from the boom, elbows at or above 90
degrees, hands not in front of the mouth. Take the target from the videos' light-wind frames.

**F3 The gybe's way out.** At 33.5 to 34 s of the 18 kt gybe the figure squats deep with the hands
overhead. Mend that with the same ceiling. No joint may move more per tick than round 1's worst
(knee 4.4 cm, pelvis 2.2 cm, head 6.0 cm).

Track S is slowing the drawn sail's flip in the gybe from about 0.2 s to the videos' 0.6 s on
the plane. The figure already follows the drawn boom (`windsurfer.gd` lines 444 to 466 pass
`_drawn_rig.boom_dir` and `flipping`), so your hands will follow S's slower swing after the join.
Make F3 and the ceiling hold for any flip time from 0.2 to 1.0 s: try it with a longer flip in
your own folder, but commit no change to S's files (`rig_visuals.gd`, `drawn_rig.gd`, the sail's
shaders). One test in your file, the drawn rig's own at `test_sailor_figure.gd` about line 512
(the boom has arrived after 1.5 s), is S's to edit: leave it alone so the join stays clean.

## Rules that cost round 1 a pose

- Open every picture of a pose before you commit it. A pose you did not look at is not handed over.
- If time runs short, hand over the last pose that you looked at and that keeps the ceiling, and
  say what is unfinished. Do not commit a half-tuned one.
- An independent reviewer will take its own pictures with the same probe, on both controllers, and
  compare each row with round 1's passed pose. "Worse" on any row means your work is not joined.

Your tests: `tools/test.sh unit -gselect=figure` (and `sailor`), `tools/check.sh`. Report as
COMMON.md section 9, with the probe's before and after tables.
