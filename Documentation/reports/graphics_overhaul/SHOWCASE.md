# Graphics overhaul: what there is to see so far

For Michiel, 19 December 2026, 00:15. A first look, four hours into the job; the work goes on.
Everything is on branches (`graphics/overhaul-18dec` and three track branches), nothing is in
`main`, and **no file under `Game/sim/` was changed**: the picture only reads the physics. The plan
and its rules are in [PLAN.md](PLAN.md), the state in [PROGRESS.md](PROGRESS.md).

## 1. A sailor instead of a figure of capsules

Before: the sailor was built from capsules, balls and boxes.

![The sailor before: capsules](pictures/showcase/01_before_sailor_of_capsules.jpg)

Now: a real body (the free MakeHuman base, built by a script in three seconds), fitted to the
game's own bone lengths, laid every tick on the same joints the game already solved, on every
board: the player, the AI fleet and LAN boards. Here at Sotavento, in the warm outfit:

![The new sailor in the game at Sotavento](pictures/showcase/11_new_sailor_in_the_game_sotavento.jpg)

Close: fingers closed round the boom, feet in the straps, the harness lines to the hook.

![Hands, feet and shoulders in the game](pictures/showcase/12_new_sailor_in_the_game_hands_feet.jpg)

The kit is a slalom racer's (PWA rules ask for a helmet and an impact vest): helmet, glasses,
impact vest under a race lycra with a number, harness with spreader bar and hook. One body serves
two outfits: a short wetsuit and bare feet where the water is warm (Sotavento), a full wetsuit and
neoprene shoes where it is cold (the lake, open water).

![The kit from eight sides](pictures/showcase/02_new_sailor_kit_sides.jpg)

![A hiked pose, to see how the body bends](pictures/showcase/03_new_sailor_hiked.jpg)

![The cold outfit, close](pictures/showcase/04_new_sailor_cold_outfit_close.jpg)

## 2. The forces on screen (F3), for whoever builds the physics

The F3 view had arrows for the sail, the fin and the hull. It now also shows the sailor's side:
the rig's pull on the sailor at the hands, the harness line's share of it, the legs' push at the
feet, the rig's push on the board at the mast foot. A panel gives the live numbers and what the
rig is drawing at that moment. With the strip sail on, a tuft per strip at the leech streams while
its flow is attached and flaps when it lets go.

![The load view](pictures/showcase/05_load_view_F3.jpg)

## 3. The sail follows the physics' own twist

The drawn twist, mast bend and belly used to be numbers of the picture's own (twist 8 to 16
degrees with the lift). Now:

- **Twist**: with the strip sail on, the picture draws the strips' own `strip_top_twist_rad`. With
  it off (the game as it ships), it draws the twist the strip model would have in the same wind
  and angle of attack, from a table of its steady answers, with its 0.2 s lag. On the 18 kt reach
  the head twists 17 to 19 degrees (video 07: about 20, between 16 and 26). A LAN puppet draws the
  same. The boom and the foot do not move, so the sail does not look eased (Max's worry of
  26 November). Left: before; right: after, at 18 and 24 kt.

![Twist before and after, from the bow](pictures/showcase/06_twist_before_after_bow.jpg)

- **The mast** bends to leeward with the load by the tunnel's law (0.11 m of set plus 2.4 mm at
  the masthead per pascal of pressure x lift coefficient), as a beam on a joint at its foot, held
  at the boom. Through a gust:

![The mast through a gust](pictures/showcase/07_gust_mast_bend.jpg)

- **The leech** goes slack and trembles when the head twists off further than the angle of attack;
  **the belly** has the shape of the tunnel paper's measured batten (deepest at 0.26 of the chord);
  **the luff** goes soft below 5 degrees and hollow when `is_luffing` is set; in a tack or gybe
  **the battens go over one by one** from the bottom up:

![The flip, batten by batten](pictures/showcase/09_flip_battens.jpg)

In stills these changes are small, as they should be on a steady reach. They show in motion.

## 4. What the work found about the physics (yours to decide)

1. **Fields that never move in the game as it ships.** The picture reads them, but:
   `leg_sway_m` is always 0; `harness_jolt_n` is always 0 (the harness rope is off);
   `rider_pitch_rate_rads` and `rider_roll_rate_rads` are 0 (their switches are off); the fall
   shares (`lee_fall_share`, `windward_fall_share`, `tipping_share`) stay under 0.31 in normal
   sailing, so the body's reaction to a near-fall is hardly ever seen.
2. **The mast's bend against video 07.** With the tunnel's law the picture puts the mast 0.11 m to
   leeward at 1.8 m above the boom; the video reads about 0.2 m. Not tuned away: written down with
   the possible causes in the rig track's `sources_rig.md`.
3. **A private field is read.** Whether the strip sail is on reaches a LAN puppet only as
   `SailModel._strip_on`. A public getter would be a change in `Game/sim/`, so it is a wish, not
   done.
4. **Not in the physics at all**, so not drawn as physics: a bend shape for the mast, downhaul and
   outhaul, pumping, press per foot, the manoeuvre's phase.

The full wish lists are `physics_requests_rig.md`, `physics_requests_figure.md` and
`physics_requests_body.md` (on the track branches now, in this folder after the next join).

## 5. Not good yet, and what comes next

- The helmet is a plain bowl, the shoes show five toes, the number's digits look like a clock's,
  and every lycra shows the same number: being mended in the run that is out now.
- The elbow swings over in one tick when a hand regrips in a tack or gybe; the gybe has no foot
  change yet; a fall still tips the body over as one piece.
- Still to come: the board's and the fin's cues (the fin letting go, the nose digging in, the
  rail's bite), the mast foot's joint and the uphaul rope, surface detail on all gear, variety
  between racers, the fleet's cost measured on the release build.
- **Nobody has seen any of this move on a person's screen yet.** The tests and the pictures say it
  works; how it looks and feels in motion is for you and Max to judge.

## 6. To see it yourself

After the next join (about half an hour after this page): check out `graphics/overhaul-18dec`,
then `tools/play.sh sotavento` or `tools/play.sh lake`; F3 opens the load view; the setting
"Detailed sailor" (Settings, Graphics) switches between the new body and the old figure. A play
folder for Max's PC follows.
