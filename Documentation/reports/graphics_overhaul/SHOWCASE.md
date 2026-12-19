# Graphics overhaul: what the night gave

For Max and Michiel, 19 December 2026, morning. The map of this folder is [README.md](README.md).
- **What this is:** the sailor and the sail rebuilt against real video frames, after you said on
  18 December that the first look was not good enough. Game commit **`4ee465a`** on the branch
  `graphics/overhaul-18dec`. Nothing is merged to `main`; no file under `Game/sim/` changed.
- **The sail passed its last independent review** (`sail_m3_r2`: ready to show). **The sailor
  passed its re-check** (`sailor_m3_r1`) as "the stance on today's rig", not as "really good stance".
- **The stance is not like the videos yet because the physics' rig stands about 15 degrees too
  upright.** That is a decision for you two: ROADMAP PH47, question Q55 (below).

## What you said on 18 December, and what it is now

### "The feet are not in the footstraps"

![Both boots at the straps, fin below](pictures/showcase/m3/07_feet_in_straps.jpg)

Both boots stand on the foot pads with the front of the foot under its strap; the two empty loops
behind are the other tack's straps. The reviewer passed the feet on both tacks, in shoes and bare
(Sotavento), from its own close-ups. Still different from a real foot: the strap lies over the
front of the foot, where a racer's foot goes in a little deeper, to the instep. (The joiner's note
on this picture says "beside the strap loops"; the lead and the reviewer's close-ups read them as
under the straps.)

### "The stance is laughable, we want really good stance"

![Side view at 18 kt](pictures/showcase/m3/04_stance_side_18kt.jpg) ![Side view at 24 kt](pictures/showcase/m3/06_stance_side_24kt.jpg)

What passed: the hands are on the boom at about eye level (the first look had them 13 to 15 cm above
the head, a pull-up), the harness lines end at the hook. What the
reviewer still sees: a stiff, tall body in one line from the feet, arms bent, and at 24 kt it leans
back further where real sailors tuck in. A fair club sailor's stance, not a slalom racer's.

Why: the physics holds the boom 1.13 to 1.16 m above the deck and only about 0.3 m to windward of
the feet. With the boom there, the figure can have bent arms or hands overhead, but not the videos'
long arms with the hands at the chin. The figure track tried a better pose (`78e00c1`): better at
18 kt, but at 24 kt the hands went above the head again, so it is **not** in this game (it stays on
`graphics/sailor-figure`). One more try (hands at eye level in every wind) was not clearly better and was not committed.

![From ahead at 18 kt](pictures/showcase/m3/05_stance_ahead_18kt.jpg) ![Player's camera, open water, 18 kt](pictures/showcase/m3/01_player_open_18kt.jpg)

From ahead the body is one straight line, the head looking back over the shoulder. From the
player's camera the sailor is small, and the sail leans far.

### "The helmet is a WW2 one"

![Helmet, face, harness and hands](pictures/showcase/m3/08_head_and_harness.jpg)

Now a close white water-sports helmet with a dark band and ear pieces, a slim harness with a bar and
lines, and a yellow vest with a number. The reviewer's words: it reads as a modern water-sports
helmet. Still wrong in this picture: the face looks like a mannequin's, and the hook is small.

### "The sail is really ugly, and it's not the brand ones"

![Sail with the sun behind it, savanna 8.0](pictures/showcase/m3/09_sail_backlit_savanna.jpg) ![Sail from leeward, see-through film](pictures/showcase/m3/10_sail_leeward_see_through.jpg)
![Three brand sails side by side](pictures/showcase/m3/11_three_brand_sails.jpg)

The pictures now use the brand sails (37 sail models rebuilt): a wider head, a rounder luff sleeve,
battens drawn as straight printed pockets, film that lets the sky and the sailor through, a glow
with the sun behind the masthead (09), the far side's prints faint (10). In 11, from the left:
`s3kauai`, `point9`, `tripletone`. The lake: [02](pictures/showcase/m3/02_player_lake.jpg).
Still: the sailor seen through the film in 10 is a faint ghost, 09's glow at the masthead is a
strong bloom, and in 11 the sails stand very upright.

### "The loose leech is ugly" and "the flipping of the sail and the profile"

No single picture; these are about motion. What was built: the twist drawn as one curve up the sail
from the physics' own numbers, a leech that trembles only when the sail is eased toward luffing
(a loaded sail does not flutter: the reviewer passed it), the mast's bend, a belly that follows the
angle of attack, and the flip going over batten by batten from the bottom (passed in the tack and
the gybe). What the reviewer found: the twist and the loose leech read as "same, minor" from
behind, because the upright rig shows the sail edge-on; the profile from behind is slightly
better but still narrow. In the gybe the battens go over in order, but the **rig whips over in
about 0.2 s because the physics swaps the boom's side in one step**; in the first review's run the board also slowed from 22 to 4 kt.
That is the physics, not the picture.

## How it was checked

1. From milestone 3 on, every milestone was looked at by an independent reviewer who built none of
   it, with real video frames side by side, as the team asked (PLAN D8, D9; `briefs/REVIEWER.md`).
2. The sail three times: first look failed (batten rods), re-check failed (one sail's battens and
   prints), last word **ready**. The sailor three times: first look failed (stance), re-check
   **ready as "the stance on today's rig"**, then round 2's pose judged and not taken. 
3. Reviews are not in git (they hold real video frames): `.screenshots/review/` in the lead's folder
   (`sail_m3`, `sail_m3_r1`, `sailor_m3`, `sailor_m3_r1`); `sail_m3_r2` in
   `WindsurfingMMZB-graphics-sail/.screenshots/review/`; `sailor_m3_r2` in
   `WindsurfingMMZB-graphics-figure/.screenshots/review/`.
4. Join checks at `4ee465a`: check 649 files, 0 failed; 1504 unit tests, 1503 pass (the one known
   red) ([join_m3_r2.md](join_m3_r2.md)).

## What the reviewers say is still wrong

The picture's (from `sail_m3_r2` and `sailor_m3_r1`):
- Tinted film over dark water or land still reads as dark grey glass (tripletone on the lake, the
  gybe seen from above).
- Soft bends or small steps in some printed pockets; one top pocket folds near the head
  (s3kauai 6.1); southsails 6.0's name runs under the sleeve; a few show-through texts are crisp.
- The sleeve from close ahead is a thin wedge, not a round band.
- The body: stiff, tall, arms bent; at 24 kt it leans back; the arms fold at 12 kt; the squat after
  the gybe's flip; the face reads as a mannequin.

The physics' (the same two reviews):
- The rig stands about 15 degrees too upright: the sail seen from ahead and behind is edge-on, and
  the boom is too high for the videos' stance.
- The boom changes side in one step in the gybe, and the board stops.

## One decision for you

The game's rig is raked about 18 degrees; the videos show 33 to 41. The picture follows the physics
and must not draw something the physics does not have, so only a physics change can mend the stance
and the sail seen from behind. The options and what each touches are in
[research/rig_rake_for_the_team.md](research/rig_rake_for_the_team.md), section 6. It is ROADMAP
**PH47**, tied to Michiel's open question **Q55**. No number is proposed here.

## Not checked

The graphics card's time and the frame with 21 boards (never measured); how it looks in motion on a
person's screen and how it feels (all reviews are of still pictures); glasses on a sailor in the
game; a fleet at this commit (the first sailor review saw the fleet and passed it; the final
pictures have none); the 20 brand sails the reviewer did not sample; the 3137 x 1263 window.

## How to look at it yourself

Double-click a launcher in **`C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics`**
(its `README.txt` says what each does): open water at 18 and 24 kt, the lake, Sotavento, the start
menu, each on a brand sail, with the push gauge, the body on the mouse and the gamepad on.

It is **not a standalone build**: C: has about 3.2 GB free and a build needs about 6, so each
launcher starts the installed Godot on the work folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` (branch `graphics/overhaul-18dec`, game
commit `4ee465a`); it will not run on another PC, and a race with many AI boards is slow this way.
Four of the five launchers were started once in the night and the game came up without script
errors; the display was off, so nobody has seen them on the screen yet. "Detailed sailor"
(Settings) is on by default (the unit test `test_the_detailed_sailor_switch` holds it); switch it
off to compare with the old figure. (`tools/play.sh` does not find Godot on this PC unless `GODOT`
is set first, as CLAUDE.md says.)

## The first pictures (milestone 2, 18 December)

[capsule sailor before](pictures/showcase/01_before_sailor_of_capsules.jpg), [kit from eight sides](pictures/showcase/02_new_sailor_kit_sides.jpg), [hiked](pictures/showcase/03_new_sailor_hiked.jpg), [cold outfit](pictures/showcase/04_new_sailor_cold_outfit_close.jpg), [load view F3](pictures/showcase/05_load_view_F3.jpg), [twist](pictures/showcase/06_twist_before_after_bow.jpg), [mast in a gust](pictures/showcase/07_gust_mast_bend.jpg), [flip](pictures/showcase/09_flip_battens.jpg), [Sotavento](pictures/showcase/11_new_sailor_in_the_game_sotavento.jpg), [hands and feet](pictures/showcase/12_new_sailor_in_the_game_hands_feet.jpg)
