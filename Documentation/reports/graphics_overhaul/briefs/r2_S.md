# Round 2, track S: the sail

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-sail`, **branch**
`graphics/r2-sail` (already checked out for you, from the lead's head; the game in it is round
1's joined game). **Time: at most about 75 minutes.** No downloads: every video and frame you
need is on this PC (lead's folder `.sim_output/videos/` holds 01, 02, 03, 04, 05, 08 and 14;
video 07 is in `C:/Users/Max de Dikke/source/WindsurfingMMZB-videos`).

Read first: `CLAUDE.md`; [COMMON.md](COMMON.md) (its sections 2 to 9 bind you; use the folder and
branch above, and `r2_sail` as your track name for the three files of its section 6);
[PLAN_ROUND2.md](../PLAN_ROUND2.md) all of it, and PLAN.md sections 3 and 8;
`research/sail_from_videos.md` and the frames it names (lead's folder, `.sim_output/sail_ref/`);
round 1's notes `notes_sail.md` and `notes_rig.md` if they exist in your folder.

## Where round 1 stopped

The sail passed its third independent look as "ready to show", with these left over
(`.screenshots/review/sail_m3_r2/REVIEW.md` in your folder; read it, it is short):

- The gybe's flip still whips over in about 0.2 s. Max named the flip himself on 19 December
  ("flipping the sail and the profile needs to be better"), and it was never mended.
- Tinted film over dark water or land reads as dark grey glass.
- A soft bend or step in a few pocket lines, one folded top pocket, one name under the sleeve,
  crisp show-through on two sails.
- 20 of the 36 brand sails were never looked at.
- The sleeve is a thin wedge seen close from ahead.

In round 2 you own both the sail's shape and its look: `Game/windsurfer/rig_visuals.gd`,
`drawn_rig.gd`, the sail's shaders, the sail builders in `tools/blender/`, the sail models and
panel pictures, and their tests. Not the sailor's scripts (track F).

## Your tasks, in this order

**S1 The flip at the videos' pace.** The times are already measured
(`Documentation/reports/video/INDEX.md` line 66): 0.6 s on the plane (videos 01 and 02), about
0.75 s (08), 1.6 s off the plane (03). The frames at 0.1 s steps are in the lead's folder:
`.sim_output/sail_ref/v01_gybe_12.6-15.0_every0.1.png` and `v02_gybe_22.4-25.6_every0.1.png`.
Open them first. Then ease the drawn flip to those times (today about 0.2 s, because the physics
swaps the boom's side in one step): about 0.6 s on the plane, longer when slow if the videos and
the code let you tell the two apart. The battens go over from the bottom up, as now. Rules:

- The picture may take longer to show the change; it ends where the physics has the rig. Ease
  with `sim.time_s`; snap after a gap over 0.5 s or a reset; sane at 1, 2 and 8 tick gaps.
- The same in the tack if the tack has the same one-step swap; say what you found.
- The sailor's hands follow by themselves: the figure reads the drawn boom
  (`Game/windsurfer/windsurfer.gd` lines 444 to 466 pass `_drawn_rig.boom_dir` and `flipping`). No
  getter is needed and you edit no figure script. But track F is changing the sailor's seat at
  the same time, so show your sequence with the sailor in it and say in your report how long the
  flip now takes, for the look at the joined gybe.
- The drawn rig's own test is in the sailor's test file, `Game/tests/unit/test_sailor_figure.gd`
  about line 512 (the boom has arrived after 1.5 s). You may edit that one test and no other in
  that file. Run it with `tools/test.sh unit -gselect=sailor_figure`.

*Done when:* a sequence at 0.1 s steps from the side and from above, with the sailor in it, next
to the video's; a test on the flip's duration on both tacks; nothing jumps.

**S2 Tinted film keeps its colour.** Give tinted film a lit colour and sheen of its own that does
not fall away with what is behind it, so a teal or pink sail stays teal or pink over the lake and
over land (video 07 at 7.0 s: pink film over dark trees still reads pink; video 01: film from
above reads light). *Done when:* tripletone 7.7 at the player's camera on the lake and from above
reads as its colour, next to round 1's `cmp_player_film.jpg`; the smoke film (point9), the glow
with the sun behind (savanna 8.0, 6.5) and the faint far-side prints are no worse.

**S2b The loose leech from behind.** Max's own words: "loose leech is ugly". Round 1's reviewer
found the top does not visibly fall off from behind, although the physics twists the sail about
21 degrees at 24 kt, and blamed the upright rig. Check it: at 24 kt in a gust, from behind and
from leeward, next to the videos' frames (`research/sail_from_videos.md` names them). If the
picture hides twist the physics has, mend it; if only the upright rig hides it, write that in
your notes with the two pictures. No more than 15 minutes on this.

**S3 Every sail looked at.** Make one contact sheet of all 36 brand sails from the leeward side at
18 kt (JPG, split in parts no wider than 1920 pixels) and open it. Mend: the pocket lines on
nielstrots 6.5 and 9.0, gg_sails 5.7, southsails 6.0, savanna 5.5; s3kauai 6.1's top pocket;
southsails 6.0's name under the sleeve; the crisp show-through on gg_sails 8.4 and nielstrots 9.0;
and whatever the sheet shows on the 20 sails nobody sampled. List in your report what is left.

**S4 The sleeve from close ahead** (video 07 at 16.5 s), only when S1 to S3 are done and looked at.

## Rules that matter here

- Open every picture before you commit what it shows. Brand sails in every picture, never only
  the plain default sail. `--gear_sail=<id>` works in `rig_view.gd`; in `res://main.tscn` the sail
  comes from the settings file (`[gear]` section, `sail="<id>"`), passed with `--settings=`.
- An independent reviewer compares each row with round 1's passed state. "Worse" on any row means
  your work is not joined. So keep round 1's wins: straight battens on all sails, the wide head,
  the glow, the number boxes.
- Rebuilding models: `tools/blender.sh tools/blender/build_gear_models.py --only=sails
  [--models_only=1]`. JPG, not PNG, for sheets; delete raw screenshots after a sheet is made (your
  own files only). Check `df -h /c` before a full rebuild; under 4 GB free, stop and report.

Your tests: `tools/test.sh unit -gselect=rig_visuals` (and `gear_models`, `sailor_figure`),
`tools/check.sh`. Report as COMMON.md section 9.
