# Round 2: added for the independent reviewer

Read [REVIEWER.md](REVIEWER.md) first; all of it holds. This page adds what round 1 taught.
The plan is [PLAN_ROUND2.md](../PLAN_ROUND2.md) (section 2: what was wrong; section 3: the rules).

You review one track's result in that track's own folder, after its builder has finished. Your
launch message names the folder, the commit and which of the two looks you are.

## Added rules

1. **Compare with round 1's passed state, row by row.** Round 1's last reviews are your starting
   list and your "before":
   - the sailor: `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.screenshots/review/sailor_m3_r1/REVIEW.md`
     (and its sheets in that folder);
   - the sail: `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-sail/.screenshots/review/sail_m3_r2/REVIEW.md`.
   For every row give PASS, MINOR or FAIL **and** better, same or worse than that state. Take the
   "before" pictures yourself when the old sheets do not show the view you need, read only and
   one Godot at a time: the sailor's reviewer in the lead's folder `WindsurfingMMZB-graphics`,
   the sail's reviewer in `WindsurfingMMZB-graphics-body` (both hold round 1's joined game).
   **A row that passed in round 1 and now fails, or a hand above the eyes, means the track is not
   joined.** A MINOR row that is a little worse next to better rows goes to the lead to decide. So
   say "worse" only when you can show it in a sheet, and say it plainly when you can.
2. **What the player sees.** Take the main pictures twice: with the autopilot
   (`res://main.tscn --autopilot=1`) and with the player's own controller sailing hands-off:
   `res://main.tscn` without `--autopilot=1` (it holds its heading with no key pressed), and in
   the sailor's dev view the builder's new option `--controller=player`. The player's controller
   holds the rig more upright; the team plays that one. It is daytime: if a run looks disturbed
   (a key someone typed reached the game), take it again.
   The sail in `res://main.tscn` comes from the settings file (`[gear]` section, `sail="<id>"`,
   passed with `--settings=`); `--gear_sail=<id>` works only in `rig_view.gd`.
3. **The same ruler as the builder.** For the stance use `tools/graphics/stance_probe.gd` in the
   reviewed folder (the builder's copy of round 1's reviewer probe). First read it to make sure it
   measures what its header says; your numbers and the builder's must then agree, and a
   difference over 5 degrees or 3 cm is a finding. It prints each angle in space and as seen in
   the side picture: judge the videos' targets on the side-picture numbers, because that is how
   the videos were measured.
4. **Moving.** At least: the gybe at 18 kt at 0.1 s steps from the side and from above, through
   the whole flip, next to the videos' own flips (the lead's folder,
   `.sim_output/sail_ref/v01_gybe_12.6-15.0_every0.1.png` and `v02_gybe_22.4-25.6_every0.1.png`;
   the measured times are in `Documentation/reports/video/INDEX.md` line 66: 0.6 s on the plane);
   a gust at 24 kt at 0.25 s steps; the chop. In the gybe look at the hands on the boom in every
   picture. No video is downloaded.
5. **The hard ceiling (the sailor).** The hands are never above the eyes: check 12, 18, 24 and
   30 kt, both tacks, both controllers, the gybe's way out. One case above is a FAIL.
6. **The sample (the sail).** Open the builder's contact sheet of all 36 sails only after you have
   made your own of the 20 that round 1 never sampled (round 1's sample of 16 is listed at the top
   of `sail_m3_r2/REVIEW.md`).
   **The loose leech (the sail), a row of its own:** Max called it ugly. At 24 kt in a gust, from
   behind and from leeward, next to the videos' frames: does the head fall off, does the leech
   look loose and alive without flapping? Say (a) or (b).
7. **Kind (a) or (b)** for every MINOR and FAIL: (a) the picture can mend it, (b) the physics puts
   it there (the upright rig; the boom's height). Do not fail a row for (b) alone.

## Your report

As REVIEWER.md, with the extra column (better, same, worse), the line **"Join this track: yes or
no"**, and, for the repair round, the rows to mend first in order. Write the full findings to
`<the reviewed folder>/.screenshots/review/<name>/REVIEW.md`. JPG sheets; delete your raw
screenshots after each sheet is made.
