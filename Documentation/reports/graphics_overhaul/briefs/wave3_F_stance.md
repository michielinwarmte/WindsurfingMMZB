# Wave 3, track F: the feet in the straps and a real sailor's stance

Read [COMMON.md](COMMON.md) first. This brief comes before everything else that was planned for
wave 3 of your track (the gybe's foot change, the falls, the fleet's cost wait until this is right).

## Why

The team looked at the new sailor and said: "the feet are not in the footstraps; these details
should be like real life" and "the stance of this character is laughable; please check the videos
for this; we want a really good stance". They are right. The tests of wave 2 pass (bones on
joints, hands near the boom) and the picture is still wrong, because nobody held it against the
real thing. **From now on a task is done when the game's picture, taken from the same angle as a
real frame, looks like that frame**, and you say honestly what still differs. An independent
reviewer will take its own pictures and judge them against the same frames after you.

## The real thing (look before you build)

In the lead's folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` (read only):
`Documentation/reports/graphics_overhaul/research/stance_from_videos.md` (the measurements and the
target stance) and its frames under `.sim_output/stance_ref/`. Open at least `full_v08_t3.0.png`
(from the side: the sailor **sits** in the harness), `full_v07_t3.0.png` (from ahead),
`feet_v07_sheet.png` and `feet_side_sheet.png` (bare feet, the strap across the instep, the heel
over the rail), and `pm_game.png` (the game's sailor with the same joints marked: a stiff diagonal
plank reaching up to a boom above his head). The videos themselves are in `.sim_output/videos/`
there, if you need another moment (ffmpeg's path is in `baseline.md`).

## Start

In your folder: `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec` (the
join of milestone 2: your wave 2, the kit, the rig's wave 2), then `tools/check.sh`. Read
`join_m2.md` (the review of your files) and your own `notes_figure.md`.

## 1. First measure the rig the sailor has to hold (short, and it decides the rest)

`FigureSkeleton` keeps the hips at least 0.65 m above the deck (`HIPS_MIN_HEIGHT_M`), because with
the hips lower the arms had to reach up over the head: in the game the boom is high above a seated
body. In the frames the rig is raked far back and leaned to windward, and that brings the boom down
to the chin of a sailor who sits low. So before you change a joint, measure in the game, in the
same state your pictures show (a planing reach at 18 and 24 kt, hooked in, both tacks): the mast's
rake from the vertical seen from the side, its lean to windward seen from ahead, and the height
above the deck of the boom where the hands hold it. Hold them against the videos (rake 33 to 36
degrees in videos 08 and 04, 38 to 41 in 06; lean about 28 degrees in 07: `research/docs_and_tools.md`
section 3; the reality check `tools/video/reality_check.py` and `tools/video/reality_cases.json`
measure the same things).

**Put those numbers, game against videos, at the very top of your report and in
`physics_requests_figure.md`.** If the game's rig stands more upright than the real one, the boom
is too high for the real stance, and that is the physics' to mend, not yours: you may not draw the
rig anywhere but where the physics has it (rule 2). Then build the best stance this rig allows, in
the order of what a sailor's eye catches first, and say exactly what is left and why.

## 2. The feet in the straps

Each foot under its strap: the strap across the instep with the toes through (60 to 70 % of the
foot is in), the front foot's heel on or just over the windward rail, on both tacks, bare and in
shoes. The straps are where the board's model has them (the `Footstraps` node of the board's model
and `BoardConfig`'s strap numbers; the board's model is track R's: read, do not edit). Track B is
writing where on the foot the strap should lie (its `SKELETON.md`, in the body folder
`WindsurfingMMZB-graphics-body` if the join does not have it yet). If the strap of the board's
model is too low or too narrow for a foot to pass under, place the foot as well as it allows and
say so at the top of your report. Look from four sides and from below the rail.

## 3. The seated stance on a planing reach, hooked in

The targets, from the videos (ranges and how each was got are in the research note):

| What | Target |
|---|---|
| The hips | Out to windward, about one leg's length from the feet, 0.2 to 0.4 of a leg above the deck |
| The hip's angle (trunk to thigh) | 100 to 125 degrees, typically 110: he sits, he is not a plank |
| The thigh | 12 to 25 degrees above the deck |
| The trunk | 20 to 27 degrees back from the vertical when lightly powered, 5 to 15 when fully powered and compact |
| The front leg | Nearly straight: knee 154 to 173, typically 165 |
| The back leg | Softer: knee 130 to 155, typically 148 |
| The front arm | Nearly straight: elbow 145 to 169 |
| The back arm | Elbow 115 to 150 |
| The boom | Between the chin and the nose; the hands 1.0 to 1.5 shoulder widths apart, closed round it, the wrists straight |
| The harness lines | Taut, from the boom down to a hook at the belly, about 1.2 forearms long, 25 to 30 degrees below the boom |
| The feet | Close together at the windward rail (the game's are 0.73 of a leg apart) |
| The head | Looks where the board goes, over the front shoulder |

Write a small script that reads these same angles and places off the game's skeleton in real
sailing (extend `Game/dev/figure_motion.gd` or add next to it), so the numbers can be held against
the table at 12, 18 and 24 kt, both tacks, lightly and fully powered.

The old tests that pin the present shape (`HIPS_MIN_HEIGHT_M`, the arms' shares) are rewritten,
keeping what they guard (no bone stretches, the hands on the boom, the feet where the straps are,
no jump between ticks); new tests hold the stance inside the table's ranges on both tacks, or
inside what section 1 showed the rig allows. `figure_motion`'s shake must not get worse.

## 4. Also, from wave 2's own list and the join's review

- The elbow swings over by 11 to 17 cm in one tick when a hand regrips in a tack or a gybe: mend it.
- Every lycra shows the number 7: give each board a number of its own, from something the figure
  can reach without `Game/race/` (the board's name label, its sail's colour), steady for a board.
- `skinned_sailor.gd` poses every bone of every board every frame; a far board skips only fingers
  and toes. Let a far board do less. Take out the always-on timers (`Time.get_ticks_usec()` twice
  per tick and per frame); do not make an array per tick in `_lay_bones` and
  `_shape_harness_lines`; do not let every board listen to every settings change.

## Done when

For sections 2 and 3: sheets with the real frame on the left and the game's picture from the same
angle on the right (from the windward side as `full_v08_t3.0.png`, from ahead as
`full_v07_t3.0.png`, the feet close as the two feet sheets), on both tacks, at 18 and 24 kt, under
`.screenshots/figure/real_vs_game/`; under each sheet, in your notes, what still differs and why.
If you would not show a sheet to a slalom sailor, it is not done: keep working on the worst one
first. The table of measured angles against the targets. The tests and the check pass.
