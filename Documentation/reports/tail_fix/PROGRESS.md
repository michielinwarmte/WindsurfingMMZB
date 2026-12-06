# The tail fix: progress

The plan: [FIX_PLAN.md](FIX_PLAN.md). Branch `physics/tail-fix` (made 4 December 2026 from `physics/tail-lift-3dec`,
the night's research branch with its switches off), worktree `../WindsurfingMMZB-tail` on Michiel's Linux PC. From
5 December the work goes on in the same worktree on **`physics/tail-fix-swell`**: `physics/tail-fix` with Max's
Sotavento and its sea of 4 December merged in (`spot/sotavento-swell`). Both branches are pushed; nothing is on `main`.

## Where it stands (5 December 2026, the evening)

For Michiel. Your four points of this morning, what was done about each, and what is not solved.

**Sail it:** `tools/play_tail_preview.sh` (flat water or `lake`), `tools/play.sh sotavento` (Max's waves).
**Measure it:** `tools/realism.sh --run=<name> --starts=0,1,2 --jobs=10 --compare=bal2` (12 minutes; the report is
`.sim_output/realism/<name>/report.md`; what the suite is and where each real number comes from:
[REALISM_SUITE.md](REALISM_SUITE.md)).

### 1. "Too much pressure back and the tail gets bounced out of the water": found and fixed

I read your sentence as "the bounce should **not** happen at all; in real life the nose flies up and catches the
wind". Say so if you meant something else.

**What it was.** Not the back foot. On your setup (18 kt in the medium chop, the game's own 129 l board with the 9.0
and the 42 cm fin, the 85 kg rider, the gamepad with RT held in) the sail pulled the harness line with 1169 N, half
more than an 85 kg body hung out can hold (about 790 N). In the game nothing happened to a rider who was out-pulled, as long as the board stayed flat: the feet's grip
on the board made up the difference without limit. So the sail could drive harder than any person can hold it, the
mast foot pressed the nose down, the fin (862 N of side force, bent, pushing the tail up with 236 N) lifted the tail,
and the tail's bottom was clear of the water 27 to 40 % of the time. Pressing the back foot on top of that started a
see-saw (-3.5 to +11.4 degrees) about the middle of the board: the wrong pivot you saw.

**The fix** (`SailorConfig.pull_tips_the_body`, on; spec 17.18): a rider is a weight on a lever. The part of the
sail's pull that the body's weight (and the 120 N m the feet can add) cannot balance now accelerates the body toward
the sail, as it does a real sailor; the body comes upright, and pulled upright with the pull still on, the rider goes
over the sail ("tipped over"). The rider's hands therefore let the sail slip to what the body can hold (the autopilot,
the gamepad's RT and the keyboard's W all do), which is what "sheeting out when overpowered" is.

**The check against the video.** Video 07 (a slalom rider at full speed, frame by frame, `tools/video/sailor_forces.py`
with an 85 kg rider) gives the forces on the rider. The game on your setup, before and after:

| | Video 07 | The game before | The game now |
|---|---|---|---|
| The harness line's pull, per kg of rider | 9.2 N/kg (8.3 to 9.7) | 13.8 | 9.3 |
| The share of the rider's weight that hangs on the boom | 68 % (63 to 69) | 85 % | 63 % |
| The rider's centre of mass out to windward of the feet | 1.03 m (0.93 to 1.17) | 0.74 m | 0.74 m |

**Your setup, before and after** (18 kt, the medium chop, the 129 l board with the 9.0, RT held in):

| | Before | Now |
|---|---|---|
| The tail's bottom clear of the water | 27 to 40 % of the time | 1 to 3 % |
| Pitch (nose up positive) | -0.98 degrees | +0.70 |
| The fin's side force / its push up on the tail | 862 N / 236 N | 525 N / 97 N |
| The harness line | 1169 N | 790 N |
| Speed | 26.9 kn | 22.9 kn |
| The back foot pressed (LT) | a see-saw, -3.5 to +11.4 degrees | the nose comes up to about +2 degrees and stays |

The speed falls because the sail can no longer be held harder than a person can hold it. Flat water, which you said
works, keeps working: the tail's bottom is clear of the water 0 to 0.7 % of the time (was 38 to 40 % on two of the
three flat rides) and there are no falls in nine flat rides (were 8).

### 3. The test suite that sets the game beside the videos: built

`tools/realism.sh` sails 29 rides (flat water, the open sea at 18 to 35 kt, Max's Sotavento out and in, your setup,
and rides where a scripted rider presses the back foot, the front foot, lets the sail out or holds it all the way in),
three starts each, and sets 38 measurements beside the real numbers: what the videos measured (wet length, trim, the
nose's height, how much the pitch moves over chop and how fast, where it turns about, the legs, the rake and the
lean, the forces on the rider from video 07), Max's and the videos' speeds, and things a planing board never does
(the tail's bottom out of the water, the nose's bottom in it, falling on a straight course). Each row says where its
real number comes from and whether it is strict. It is not about falls only: falls are 4 of the 38 rows.

| The suite, all 29 rides, three starts | The game this morning (`base_5dec`) | With the rider's balance (`bal2`) |
|---|---|---|
| Strict rows that pass, of the 101 both runs have | 27 | 49 |
| Falls on a straight course: flat water (9 rides) | 8 | 0 |
| Falls: the open sea at 18 to 35 kt (18 rides) | 12 | 4 (all at 35 kt) |
| Falls: Sotavento (24 rides) | 37 | 18 |
| The time the board planes at 28 kt on the open sea | 43 % | 78 % |
| Speed at 28 kt on the open sea (the videos: 32.5 kn) | 26.3 kn | 33.6 kn |

The gamepad bench of yesterday (RT and LT held, 144 runs): 17 falls then, 10 now; holding RT fully in at 24 kt used to
end at 7 to 9 kt, and ends at 21 to 27 kt.

### 2. Max's new waves (Sotavento): tested, better, not good
`tools/play.sh sotavento` is Max's spot with the sea of 4 December (0.75 to 1.7 m of swell with 0.2 to 0.36 m of fast
chop on it). Eight of the suite's rides are there (20 to 35 kt, going out and coming in, three sets of gear).

**Better than this morning, with the rider's balance:** falls 37 -> 18 in 24 rides; the tail's bottom out of the water
5.8 to 15.7 % -> 1.0 to 7.7 % of the time; the nose's bottom in the water 6.4 to 19.1 % -> 5.1 to 9.0 %.

**Not good yet:**

| At Sotavento | The game | Real |
|---|---|---|
| Time planing | 47 % | nearly all of it |
| Speed going out / coming in | 16 to 21 kn / 18 kn | Max: 27 to 30 / 35 and more |
| The nose's bottom in the water | 5 to 9 % of the time | never |
| How much the pitch moves over the chop (fast changes, spread) | 3.1 degrees | the videos: 1.7 (in lower chop) |
| Falls on a straight course | 18 in 24 rides of 45 s | none |

**How the board rides there** (a traced ride, 28 kt, going out): it see-saws about the middle of the board about 1.5
times a second (the videos' rhythm, twice their size). On its tail with the nose at +7 to +10 degrees, the lift under
the tail and the mast foot turn the nose down; at 0 degrees the whole bottom slaps the water (2 m wet, up to 2 300 N
of lift) and throws the nose up again. Every slap costs speed.

**How it falls:** 23 of 28 falls are "fell off": with the hull on its last decimetres of water, the fin's side force
rolls it harder than the ankles can hold (120 N m), and what is left turns the bare 7.8 kg hull (0.35 kg m2 about its
long axis) at 240 to 390 degrees a second. A real board with two feet strapped to it cannot roll like that without
taking the legs and the body along. That is the unrealistic part, and it is what most wave falls hang on.

**What I tried** (each a run of the suite's 22 sea and flat rides, three starts; spec 17.19 has the table):

- The rider riding through the chop's shaking, or with the weight back and the nose up in chop (17.17's candidate):
  more falls, not fewer. The rule that presses the rider forward in chop still protects; it stays.
- The fin's ventilation, the feet holding harder sideways (200 and 300 N m), the weight held back: no better.
- **Found:** the launch lock of 5 November (board and rider as one in pitch when the water lets go) is on a third of
  the time at Sotavento with the hull still in the water, and each time it adds turning from nothing (the rider
  joins at the hull's own pitch rate). Built the correction, **rule 1** (`launch_shares_momentum`: the rider brings
  their own turning, angular momentum kept): the pitching calms (3.1 -> 2.5 degrees) and the nose is in the water less
  (6.5 -> 4.0 %); the falls do not change.
- **Rule 2** (`launch_holds_roll`: the same lock in roll, the kit rolls as one in the air): the first thing that
  changes the falls. The over-powered 35 kt ride on the open sea goes from 4 falls to none and from 28.7 to 33.6 kn;
  Sotavento 18 -> 9 to 15 falls. But it survives moments it fell in before by riding them out nose-down, so the nose is
  in the water more (6.5 -> 8.5 to 10.8 %).
- **Both are off**, because on flat water at 30 kt (the 97 l and the 5.7, 42 kn of board speed) they make the board
  fall in 4 to 5 of 9 starts where the game of today falls in 1. That ride has a slow porpoise that grows until the
  hull leaves the water (in today's game too, 8 of 9 starts); with rule 2 the kit holds its roll in the air, turns
  nose-down under the sail's drive and lands on its nose. You said flat water works, so nothing that makes a flat ride
  fall more goes on without you. All other flat rides are the same with every arm (no falls).

**What I propose next** (not started): what the ankles cannot hold should turn the legs and the body with the board
(the hull's roll inertia grows as the feet reach their limit, on the water too), in place of a hull that spins alone.
That is the real version of rule 2. It needs a number for how stiff strapped-in legs are in roll (a source, or one of
the videos measured for it). And the porpoise on flat water at 42 kn is a separate piece of work.

### 4. Flat water

Left as it is. The suite's flat rides and all the tests guard it.

### What I could not check

Nobody has sailed any of this: every number above is measured in headless runs, none of it is felt. The suite's
rider is a script, not a hand on a gamepad.

Checked: all tests (`tools/test_parallel.sh all`, 1410) fail only the 9 that were red before today (the polar sweep's
three, the push warning, the fleet's two starts, the feet press, the mouse body, the push on the mouse); `tools/check.sh`
595 files, 0 failed; with the two wave switches off a Sotavento ride of 100 s is the committed game tick for tick.

### Decisions I took for you to review

- **The rider's balance on by default** (`SailorConfig.pull_tips_the_body`; false = the rule as it was). A physics
  change: it waits for your OK before `main`. Spec 17.18.
- The gamepad's RT and the keys' W cannot hold the sail harder than the body can (`_sheet_the_body_holds`): the
  hands slip, as a real rider's do. Without it the player's sail would pull the rider over every time.
- Video 07's own forces are the yardstick for the harness and the boom's share (9.2 N/kg, 68 %), not Walls and Gale's
  4.9 N/kg (an average over 12 to 30 kn on small sails) or Hanke's 35 to 40 % (a rule of thumb).
- Tests re-pinned, each with its reason in the test: `test_fin_bend.gd` (the stiff fin's lift 624 -> 579 N),
  `test_rig_lean_and_fin_loading.gd` (the rig lean's bar 13.0 -> 13.5 degrees), `test_push_controls.gd` (the rail's
  bars). Spec 17.18 lists them.
- The rider-forward rule in chop (17.17) stays: measured again with today's rider, it still protects.
- The two launch rules of the waves (spec 17.19) are built and **off**: they cost flat water at 30 kt.
- No agents were used today; the work was this session and the PC (about 30 runs of the suite).

### Questions

1. **The rider's balance** (17.18): OK to keep it on? (`pull_tips_the_body = false` is the old rule.)
2. **Rule 2 for waves** (the kit rolls as one in the air): it takes most falls away in the sea but costs flat water at
   30 kt. My recommendation: leave it off and let me build the real version (the legs turning with the board when the
   ankles reach their limit) together with a look at the flat-water porpoise at 42 kn. Or do you want it on now?
3. **Letting RT go at speed flips the board** (in the game of this morning too): the sheet opens in 0.3 s and the
   hiked rider's weight, with nothing to hang on, rolls the board over (3 of 3 starts). A real rider coming in as the
   sail opens does not flip. Should the hands let the sail out no faster than the body can come in?
4. **LT on flat water does nothing** now: the rider's technique already has all the weight on the back strap there.
   What should LT do on flat water? (Max's question too.)
5. **The push dial** above `hike_share` 1.0: its higher rungs all mean "at the limit" now, because the weight can be
   counted only once. Keep the rungs, or make the dial's top what one body holds?

Smaller things I saw and did not touch: the autopilot's sheet reads the body's position of the moment (after a slam it
includes a sway, so it can let the sheet in from upright); releasing LT in chop dives the nose a little (-3 to -4
degrees) because the technique's press is fully forward there; after a fall the board sometimes lies upside down or
stands at +60 to +85 degrees at almost no speed; one suite ride came back on the other tack after a fall.

## Where it stood (the night of 4 to 5 December 2026)

For Michiel, first thing. Everything is committed and pushed on `physics/tail-fix`; nothing is merged into `main`.

**Sail it:** `tools/play_tail_preview.sh` (add `lake` for Silvaplana) is the game with the fixes;
`tools/play_tail_preview.sh --old=1` is the game of 3 December, to compare; `--waves=1` adds the candidate for waves
(below). Best seen on flat water or small chop at 16 to 25 kt on gear that fits the wind.

### What was wrong, and what is fixed

Three things, found in this order, each measured before and after:

| # | What was wrong | The fix | Its source |
|---|---|---|---|
| 1 | **The calculation.** The reflex with which the feet hold the board level was worked out from the roll rate of the step before. On a hull riding on its tail (0.59 kg m2 of roll inertia) that threw the board back and forth every step, so it could never ride shorter than about 0.9 m: the "porpoising" every session since October ran into | `SimConfig.implicit_damping` (on): the reflex worked out from the rate at the end of the step. No extra steps, no cost | arithmetic; spec 17.15; a guard test |
| 2 | **The fin on every brand's gear was half as stiff as the measured fin.** The one measured flex (the F-Hot 37 cm fin, 300 cm2) was attributed to the game's wider default fin (365 cm2), and every race fin of the measured fin's own size was then scaled softer. On Max's 20 kt gear the fin bent 146 mm at the tip and pushed the tail up with 347 N: nose down | the flex test's own fin is the measured fin (37 cm, 300 cm2) | Sutherland et al.: "37^2 / 300 = 4.56"; spec section 4 |
| 3 | **The rider held the nose down.** The front foot pulled 150 N (the low end of Max's range, chosen to dodge the bounce of 1) and the trim aimed for fell to 1.5 degrees at speed (the same dodge) | the front foot at 250 N (the top of what Max holds); from 10.5 m/s the nose is let up to 3 degrees on smooth water, and trimmed down to 1.5 as before when the rider feels the board pitch in rough water | Max, 30 October; video 04; the gamepad bench; spec 17.16 |

Not changed, after measuring: **the sail.** With the wind applied as the game applies it (a forecast wind at 10 m, about
0.87 of it at the sail) Max's chart holds full sheet with the game's own sail once 1 to 3 are in; the night's tests
pressed the chart wind straight onto the sail, a quarter too hard. The wind tunnel's own figure shows the "give-back"
near the stall for the race-trimmed sail too, so candidate B's sail change would contradict it and cost light wind.

### The numbers (the yardstick: `tools/tail_fix/yardstick.sh`; the game of 3 December against this one)

Max's gear chart, his 90 kg, the wind at 10 m, 60 s settled, then the sheet swept to fully in:

| Max's chart, flat water | 3 December | Now | The half kept aside: 3 December | Now |
|---|---|---|---|---|
| Cases | 15 | 15 | 10 | 10 |
| Wet length | 1.26 m | 0.81 m | 1.23 m | 0.77 m |
| Pitch at the rider's own sheet | -0.19 degrees | +1.75 | -0.83 | +1.58 |
| Lowest pitch through the sheet-in | -0.66 degrees | +1.43 | -1.41 | +1.26 |
| Full sheet held | 9 | 14 | 6 | 9 |
| Sheet-in steps that add speed | 65 % | 90 % | 67 % | 97 % |
| Pitch swing | 0.58 degrees | 0.03 | 0.37 | 0.03 |
| Speed | 14.3 m/s | 17.1 | 16.3 | 18.1 |

| In the open sea | 3 December | Now | The half kept aside: 3 December | Now |
|---|---|---|---|---|
| Cases | 45 | 45 | 20 | 20 |
| Wet length | 1.38 m | 1.33 m | 1.38 m | 1.32 m |
| Full sheet held | 32 | 28 | 10 | 13 |
| Falls at the rider's own sheet | 1 | 0 | 3 | 0 |
| Speed | 13.5 m/s | 14.1 | 14.4 | 15.6 |

- **The reality check** (the game against what the videos measured, `python tools/video/reality_check.py`): the wet
  length passes for the first time, 0.73 and 0.75 m against the videos' 0.60 +- 0.15. 3 of 10 strict rows pass (1 on
  27 November).
- **The gamepad's rider** in waves and gusts (RT and LT held, 144 runs over three starts): 17 falls (16 on
  3 December), none at 18 kt.
- **The manoeuvre matrices** (flat, waves, the lake, the lake with waves): no fall, no NaN; the lake's one known
  unfinished manoeuvre.
- **All tests** (`tools/test_parallel.sh all`): 1233, 9 failing: the 8 that fail on this PC anyway (the roadmap's five
  validation reds, `test_feet_press`'s numbers recorded on Windows, two tests that read this PC's saved settings) and
  one new, the AI fleet's T1 start (below, 6).

### What is not fixed (honestly)

1. **Waves.** The short wet length is a flat-water result. In the open sea the board still sails nose-down (-0.3 to
   -1.1 degrees on 1.3 m of wet length on a 110 degree reach), and tonight found why: after the start the rider is frozen forward by the old "bounce
   lock", which reads the waves' own shaking as the board starting to porpoise (the section "Waves" below). A
   candidate that lifts the nose in chop is built and **off**: on gear that fits it rides at +0.9 to +1.5 degrees with
   no falls, but the gamepad's overpowered rider at 24 kt falls 27 times instead of 17. Try it with `--waves=1`.
   Underneath: at 25 kt and up the nose-up board is launched off the crests, and in the air the fin rolls it.
   Measured: a stronger sideways hold from the feet changes nothing; the fin letting go when its root comes out (the
   ventilation model of 27 November, off) takes most of those falls away on gear that fits, but makes the
   overpowered gamepad rider fall far more. No clean cure yet; nothing of it is switched on.
2. **Speed.** Flat-water speeds are at the top of what sailors report: 27 to 29 kn in 18 kt, 35 to 39 kn in 25 kt,
   39 to 44 kn in 28 kt (reports: mid-20s sustained and 30 kn peaks in 18 to 20, a 39 kn peak in 25 on very flat
   water). The game was fast before the fix too (`test_polar_sweep`, red on `main`: 30 % over its reference; the fix
   adds 2 %). In the game's waves it is the other way round: 23 to 28 kn against the videos' 32.5. Nothing was
   tuned for speed: no drag was added without a source. Max should say whether flat water feels too fast.
3. **The last stretch of wet length.** 0.81 m on the chart (0.62 m at 28 kt, 0.85 m at 18 kt) against the videos' 0.5
   to 0.7 m and Max's "from the front leg" (0.83 m). The next sourced lever is the air under the nose in a cross
   wind (not measured yet).
4. **The rig's rake on a straight course** is 11 degrees now (17 before, the videos 31): on the short wet length the
   board needs less rake, not more. The yaw balance disagrees with the videos more than before. For you.
5. **The player's back foot.** The technique now rides with the weight back by itself, so the gamepad's LT and the
   mouse's back foot add almost nothing. What they should do now is a design question for Max.
6. **The AI fleet** sails the new board with a speed table measured on the old one (`skipper_polar.tres`): six
   boards are over the line at the gun and one is 20 s late in the T1 start test. To be re-measured
   (`Documentation/reports/fleet_speed/skipper_speed.md`, section 8) once you have accepted the physics.
7. **Light wind** (not a priority, your word): the sail is unchanged. The board starts to plane at 11.6 kn of its
   own speed instead of 12.7 (`test_polar_sweep`, which wants 8 to 10: still red).
8. **Starting in 30 kt on a sail too big for it** still depends on the step size (the nose under water at 5 to 7 m/s).
9. **Nobody has sailed it.** Everything above is measured, none of it felt.

### Decisions I took for you to review

- The calculation's switch on by default and the fin band 650 -> 700 N (your "both yes").
- The fin's flex test attributed to the measured fin. It changes every fin in the game: the default fin is now the
  stiffer fin its width makes it (11 mm under the flex test where it had 20).
- The rider: 250 N, the aim of 3 degrees from 10.5 m/s, the rough-water rule (1.5 degrees as the pitching felt goes
  from 2 to 5 deg/s). The last is a rider's habit I chose from the gamepad bench; riders do trim the nose down in
  chop, but the numbers are the game's.
- Tests re-pinned, each with its reason in the test: the spec's 17.16 lists them.
- Not taken: candidate B's sail (not needed, and against the tunnel's data).
- Not switched on: the candidate for waves (it trades the nose-up ride in chop for more falls when overpowered).
- No agents were used after the three of the morning (0.92 M tokens); the rest was this session and the PC.

## To continue

Read this list first after any stop. Do the first unticked step.

- [x] 4 Dec: the remote branches fetched (`physics/reality-fixes`, `gp/gamepad-1dec`, `physics/tail-lift-3dec` and its
      `-candidate`); the worktree made; `tools/check.sh` 532 files, 0 failed
- [x] 4 Dec: the dossiers (DOSSIER_FEEDBACK.md, DOSSIER_HULL_PITCH_HISTORY.md) by two agents; the hull, the mass
      model, the sailor's feet and the rig read by the lead
- [x] 4 Dec: the night's key case reproduced; the blocks ride1, conv1, tech_s03, tech1, chart1, layers1 (below)
- [x] 4 Dec: FIX_PLAN.md written
- [x] 4 Dec: **Michiel's go** (phases 0 and 1; the preview; always commit to the branch; use what there is from Max,
      search the web when needed; agents kept within half of a 5-hour window and 85 % of the week, my own use kept low)
- [x] Phase 0: the preview (`tools/play_tail_preview.sh`, `Game/dev/physics_overrides.gd`); the yardstick
      (`tools/tail_fix/yardstick.sh`) and today's baseline `base_s03`; the table of the base's unapproved changes (below)
- [x] Phase 1: the mechanism (the feet's roll reflex), the fix behind `SimConfig.implicit_damping` (off), the guard
      test, the spec's 17.15, the checks with the switch on (below)
- [x] 4 Dec: **Michiel's OK on the switch and the band** ("both yes"): `implicit_damping` on by default (the class and
      `sim_default.tres`), `test_polar_sweep`'s fin side force band 650 -> 700 N; all tests 1228: the 8 known reds
- [x] 4 Dec: **Michiel's go for phases 2 and 3** ("Go, light wind is not a prio right now. Please move through the
      phases by yourself with the parameters we put"): work on through the phases, commit to the branch, agents sparingly
- [x] Phase 2 (4 Dec): the sail stays (the tunnel's figure, the wind's height); the fin's flex test attributed to
      the measured fin; spec section 4; commit 10d68de
- [x] Phase 3, flat water (4 Dec): the front foot 250 N, the trim aim 3 degrees from 10.5 m/s on smooth water and 1.5
      in rough water; the yardstick standardised; the hold-out half read; spec 17.16; commit ef00adb
- [x] Phase 3, waves (4 Dec, night): the mechanism found (the rider frozen forward by the bounce lock); the candidate
      `rough_lift_fade_from_ms` / `_to_ms` built, measured and left **off** (spec 17.17)
- [x] 5 Dec: **Michiel's review** of the preview (four points: the back-foot bounce, test on Max's new waves, realism not
      falls only with a test suite against the videos, flat water works)
- [x] 5 Dec: `spot/sotavento-swell` merged into the branch `physics/tail-fix-swell`; the realism suite
      (`tools/realism.sh`, `REALISM_SUITE.md`), commit 1ac417d
- [x] 5 Dec: the rider's balance (`pull_tips_the_body`, on; spec 17.18): the back-foot bounce gone; commit 0e4a6d9
- [x] 5 Dec: Max's waves measured; the rider's settings, the ventilation and the feet's hold tried and not adopted;
      the launch's two rules (`launch_shares_momentum`, `launch_holds_roll`) built, measured and left **off**
      (spec 17.19)
- [ ] **Michiel reviews** the report at the top (5 December) and answers its questions; Max sails it
- [ ] Waves: the legs turning with the board when the ankles reach their limit (the real version of rule 2; a source
      for strapped-in legs' roll stiffness first); the porpoise on flat water at 42 kn (`flat30_race`)
- [ ] Phase 3, step 4: the board in the air off a crest (measured: the feet's hold is not the lever, the fin's
      ventilation and the legs' damping are; "Waves", the two tables): Michiel reviews the ventilation model on its
      own; the nose-up ride in waves needs a rider who eases when overpowered
- [ ] Phase 1, left open: the start in 30 kt on a sail too big for it (still depends on the step)
- [ ] Phase 4: the air under the nose in a cross wind (the GPU tunnel, `tools/cfd`), the rake on a straight course
      (11 degrees against the videos' 31), the speeds on flat water (a source for any drag first)
- [ ] Phase 5: the AI's speed table re-measured (`skipper_polar.tres`; the T1 start test is red until then), what the
      gamepad's LT should do now
- [ ] Phase 6: the hand-over (a release build for Max, the roadmap, Michiel's OK before `main`)

## How to run things here (Linux)

```
cd ../WindsurfingMMZB-tail
export PATH="$HOME/.local/bin:$PATH"                     # git-lfs
export GODOT=$HOME/.local/opt/godot/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64   # tools/heads/pool.py needs it
python tools/tail_fix/make_tech_jobs.py $PWD/tools/fin_tail tech > .sim_output/tail_fix/<run>/jobs.txt
python -I tools/heads/pool.py --jobs=.sim_output/tail_fix/<run>/jobs.txt --out=$PWD/.sim_output/tail_fix/<run> \
    --cores=8 --timeout=900 --script=res://dev/tail_budget.gd --project=$PWD/Game
python -I tools/tail_fix/conv_table.py .sim_output/tail_fix/conv1 [flat|sea]
python -I tools/tail_fix/tech_table.py .sim_output/tail_fix/tech1
python -I tools/fin_tail/summary.py .sim_output/tail_fix/chart1 --by=tag,water
```

`--out` must be an absolute path (the pool runs Godot inside `Game/`). The probe takes `--sim.substeps=<n>` (the game's
value is 3, `Game/config/sim_default.tres`). A headless run rewrites `Game/project.godot` and
`Game/default_bus_layout.tres`: `git checkout --` them before committing. 8 jobs at a time is half this PC's threads.

## The blocks of 4 December 2026 (708 runs)

| Block | Runs | What | Read |
|---|---|---|---|
| smoke | 1 | the night's case (24 kt, 100 degrees, flat, default gear) | reproduced: own sheet pitch 1.07, wet 0.93 m, push 0.78 m; +1 step -0.04 / 1.20 m; then a catapult |
| ride1 | 72 | riding on the tail (aim 4, front foot 450 N) with one piece changed at a time, 3 substeps, and once with 8 substeps | no piece steadies it (legs 0.4 to 4 Hz, damping, reflex, front-foot reaction, spray root, air, launch, stiff fin); **8 substeps does: pitch swing 0.00** |
| conv1 | 140 | the game as it is and riding on the tail at 2, 3, 4, 6, 8, 12, 16, 24 substeps, flat; 3, 8, 16 in the open sea (two starts); each with the sheet-in sweep | plan 3.2, 3.3, 3.5 |
| tech_s03 | 15 | the front foot at 150 / 250 / 350 N (aim 2 at every speed), 3 substeps | 350 N bounces or falls; on race gear even 150 N with the aim at 2 at speed bounces (pitch swing 4.0) |
| tech1 | 60 | trim aim 2 / 3 / 4 x front foot 150 / 250 / 350 / 450 N, 12 substeps, five cases | plan 3.4; the pull is the lever, the aim only matters from 350 N |
| chart1 | 240 | Max's chart (5 gears x 3 angles x flat + 3 sea starts): the game at 3 and at 12 substeps, and two riders at 12 substeps (aim 4 + 450 N; aim 3 + 250 N) | below |
| layers1 | 180 | Max's chart at 12 substeps with the night's sail (`twist_peak_share` 1.0, the fin as it is): alone, with the front foot at 250 N, and at 350 N (aim 3) | below |

### chart1: Max's chart at a fine step

`python -I tools/tail_fix/chart_table.py .sim_output/tail_fix/chart1 [--rows]`. ownfall = fell at the autopilot's own
sheet; sweepfall = fell somewhere in the sheet-in sweep; fullheld = held full sheet; reach = the highest sheet without a
fall; the rest are means at the own sheet.

```
arm              water    n ownfall sweepfall fullheld  reach  speed   wet  pitch  p_sd
chartbase_s03    flat    15       0        13        2   0.89  15.74  1.14   0.29  0.30
chartbase_s03    sea     45       5        20       20   0.92  13.25  1.31   0.35  1.54
chartbase_s12    flat    15       0        11        4   0.94  15.76  1.12   0.51  0.31
chartbase_s12    sea     45       1        23       21   0.92  13.33  1.27   0.74  1.50
chartmid_s12     flat    15       4         9        2   0.94  16.89  0.89   1.21  0.15   (aim 3, front foot 250 N)
chartmid_s12     sea     45       1        25       19   0.90  13.82  1.08   1.56  1.44
chartride_s12    flat    15       3         9        3   0.95  17.47  0.60   2.02  0.35   (aim 4, front foot 450 N)
chartride_s12    sea     45       6        28       11   0.83  12.53  1.06   1.50  2.60
```

Read: the step and the rider's pull shorten the wet length on the chart's gear (flat 1.12 -> 0.89 -> 0.60 m) and add
1.1 to 1.7 m/s, but the falls at full sheet stay (11 -> 9 of 15 flat), a stronger rider falls at his own sheet from
23 kt (4 and 3 of 15), and in the sea the simple strong rider is worse (pitch swing 2.6, 6 own falls). The night's
baseline (80 % flat, 57 to 60 % sea) is reproduced: 13 of 15 and 25 of 45.

### layers1: the three layers together on Max's chart

```
arm                  water    n ownfall sweepfall fullheld  reach  speed   wet  pitch  p_sd
chartsailb_s12       flat    15       0         1       14   1.00  15.34  1.15   0.71  0.26   (the night's sail)
chartsailb_s12       sea     45       0        10       35   0.98  13.63  1.34   0.38  1.50
chartmidsailb_s12    flat    15       1         3       11   0.98  16.57  0.85   1.54  0.11   (+ front foot 250 N, aim 3)
chartmidsailb_s12    sea     45       0        17       28   0.94  13.58  1.14   1.36  1.36
chartstrongsailb_s12 flat    15       0         7        8   0.95  16.15  0.72   2.07  0.26   (+ front foot 350 N, aim 3)
chartstrongsailb_s12 sea     45       1        17       27   0.95  13.63  1.15   1.30  1.84
```

Per chart row, flat, the night's sail + 250 N: 18 / 20 / 23 kt all 3 of 3 held (wet 0.95 / 0.89 / 0.79 m; 13.5 / 15.0 /
17.4 m/s against the game's 13.6 / 15.3 / 16.8); 25 kt 1 of 3 held; 28 kt 1 of 3 held and 1 own fall. Read: the sail
stops the falls and leaves the wet length (1.15 m); the rider shortens it; together both, on flat water up to 23 kt.
Open: 25 to 28 kt, the sea (the fixed stronger pull costs falls there), the last stretch to 0.5 to 0.7 m.

## Phase 0: the preview, the yardstick's baseline, the tests' baseline on this PC

(The launcher was rewritten when phase 3 ended: it now starts the game as it is, `--old=1` the game of 3 December and `--waves=1` the candidate for waves. What follows is the first preview, of the morning.)

**The preview** (`tools/play_tail_preview.sh [lake] [--old=1] [--part=step|sail|rider]`): the game's own sailing scene
with `--sim.substeps=12 --sail.twist_peak_share=1.0 --sailor.front_foot_pull_held_n=250 --sailor.running_trim_deg=3
--sailor.running_trim_fast_deg=3` (read by `Game/dev/physics_overrides.gd`; nothing changes without the options).
On Max's Windows PC the same options go after `--` in a play folder's launcher. Checked: the options are applied
(the game prints them), a screenshot at 18 kt on the autopilot, `test_physics_overrides.gd` (5 tests).

The gamepad bench through the real controller in waves and gust patches (`tools/pad_check.sh --tasks=trim`, RT 0.6 to
1.0 x LT 0 to 1, 18 and 24 kt, beam and broad reach, 48 cases each; `.sim_output/pad/prev_*`):

| | Falls | Mean end speed at RT 1.0 | Read |
|---|---|---|---|
| The game (3 steps) | 5 | 15.5 kt | 5 falls of 12 at RT 1.0 |
| 12 steps | 5 | 17.7 kt | the same falls |
| 12 steps + the rider (250 N, aim 3) | 17 | 13.5 kt | a fixed stronger pull falls more in waves and gusts |
| The preview (12 steps + the night's sail + the rider) | 1 | 8.3 kt | no falls, but full RT stalls the sail (as the night's B does), worst on the broad reach |

So the preview shows the direction on flat water or small chop at 16 to 23 kt with the sail near, not at, full sheet;
in waves and gusts through the gamepad it is not better than today's game. Say so when it is handed to Max.

**The yardstick's baseline** (`tools/tail_fix/yardstick.sh base_s03`; today's game, the 204 tune cases):

```
set    water wind       n ownfall  held  nan |   wet  speed  pitch  p_sd  faster  minpit
chart  flat            15       0     2    0 |  1.14  15.74   0.29  0.30     83%   -0.66
chart  sea             45       5    20    0 |  1.31  13.25   0.35  1.54     53%   -1.30
gear   flat  12 kt      9       0     9    0 |  1.67   6.71   2.63  0.53     39%   -1.10
gear   flat  18+ kt    27       3     8    0 |  1.18  14.57  -0.94  0.38     76%   -1.89
gear   sea   12 kt     27       0    27    0 |  1.71   6.79   2.20  0.86     30%   -1.70
gear   sea   18+ kt    81       6    24    0 |  1.33  14.10   0.13  1.62     47%   -0.95
```

**The unit tests on this PC** (`bash tools/test_parallel.sh unit --jobs=8`, 1.8 minutes): 1170 tests, 3 failing, the
same three without today's changes: `test_feet_press` "exactly as before" (numbers recorded on Max's Windows PC; on
Linux the same run differs from the eighth number on), and `test_mouse_body` / `test_push_on_mouse` (their sailing
scene reads this PC's own saved settings, where the body on the mouse is on).

## Phase 1: the mechanism (4 December, first findings)

- **The birth of the bounce** (`.sim_output/tail_fix/birth/`; the probe's new `--levels=own --sweep_substeps=3
  --trace_every=1`): a steady tail-riding board (12 steps) switched to 3 steps is thrown out of the water within four
  frames. From the first frame the fin's side force flips (560, 1316, 635, 2955 N) and the legs' force with it (721, 591,
  1341, 549, 2115 N): a frame-to-frame flip, sideways first, not a slow up-and-down bounce.
- **The feet's roll reflex is the trigger** (`roll1`, 39 runs; `tools/tail_fix/make_roll_jobs.py`): with the reflex's
  damper (`feet_roll_damping_nms_per_rad` 600) set to 0, tail-riding at 3 steps is steady and lands on the fine step's
  numbers exactly (default 18 kt: 16.0 m/s on 0.44 m, pitch swing 0.00; mid 18 kt: 16.9 m/s on 0.40 m, 0.02); with 75 to
  600 it bounces or falls. At 12 steps it is steady even with 8 times the damping (4800). So it is not the damper's
  size but its limit: the reflex asks for up to the feet's whole 120 N m at once, and on a hull with about 1 kg m2 of
  roll inertia (only the tail wet) one step of 1/180 s of that torque is 0.7 rad/s of roll rate, back and forth.
  mid 24 kt still falls at 3 steps without the damper: there is a second piece to find.
- **The small-motion test** (`Game/dev/step_stability.gd`, `tools/tail_fix/step_stability.py`): the water's stiffness
  and damping on the hull measured by nudging it (heave 23 to 48 kN/m, 1.8 kN s/m; the hull with its water 43 kg and
  31 kg m2, a push at the feet meets 20 kg). The three-part model built from them (hull heave, hull pitch, sailor on the
  legs) does not match the game (it grows slowly at every step, where the game is steady from 8): the sailor's and the
  rig's answers are missing from it. Kept as a tool; not used as evidence.

## Phase 1: the fix and its checks (4 December)

**The fix.** `SimConfig.implicit_damping` (off by default): the feet's roll reflex worked out from the heel and the
roll rate the hull will have at the end of the substep, with the other torques of the substep
(`WindsurferSim.implicit_spring_damper_nm`, `SimRigidBody.inertia_about`; PHYSICS_SPEC.md 17.15 and a tuning-log row).
The hull's roll inertia measured: 0.59 kg m2 on the tail (0.44 m wet), 1.82 on the game's 0.97 m; the old form's
damper x step / inertia is 5.7 and 1.8 (it overshoots above 2: at about 0.9 m of wet length, the shortest the game
ever rode).

**Convergence** (`conv_imp2`: 30 runs; `python -I tools/tail_fix/conv_table.py .sim_output/tail_fix/conv_imp2`): with
the switch on, the game's own trim and tail-riding give the same numbers at 3, 6 and 12 substeps on all ten flat cases
(the plan's table). The first form of the fix (`conv_imp1`: without the other torques) made the game worse at 3
substeps: the damper has to see what the fin and the water are about to do within the step.

**The yardstick** (`imp_s03`, `imp_s12`, `base_s12`; 204 cases each):

```
                         old calculation (base)            new calculation (imp)
set    water wind     n   3 substeps      12 substeps       3 substeps      12 substeps
                          ownfall held    ownfall held      ownfall held    ownfall held
chart  flat          15      0      2        0      4          1      3        1      4
chart  sea           45      5     20        1     21          0     27        0     22
gear   flat  12 kt    9      0      9        0      9          0      9        0      9
gear   flat  18+ kt  27      3      8        0      9          1      9        1      9
gear   sea   12 kt   27      0     27        0     27          0     27        0     27
gear   sea   18+ kt  81      6     24        4     31          4     27        2     26
```

3 against 12 substeps (`yardstick.py compare`): flat cases differing by more than 2 % in speed or wet length 26 of 48
(old) -> 10 of 49 (new); outcomes differing (flat) 6 -> 1 of 51, (sea) 35 -> 18 of 153. No NaN in any run.
What still differs, scanned over 3 to 24 substeps (`scan1`, 48 runs): mid gear at 30 kt, 110 degrees: ploughs at 7 m/s
at 3 to 8 substeps, planes at 20.6 m/s from 12; default gear at 30 kt: erratic to 8, settled from 12 (both: the start
with the nose under at 5 to 7 m/s, the feet's pitch moment running to its strap limit: `birth/start_mid30_*`); race
gear at 24 kt and the chart's 25 kt row on a beam reach: still settling when the yardstick's 25 s end (the two steps do
the same a second apart).

**The standard checks, switch off and on** (`.sim_output/tail_fix/checks/`):

| | Switch off | Switch on |
|---|---|---|
| All tests (`tools/test_parallel.sh all`, 1226) | 8 failing: the 5 validation reds of the roadmap (the polar's speeds, the onset, the top speed, the push warning, the lake fleet start), `test_feet_press` (numbers recorded on Windows), `test_mouse_body` and `test_push_on_mouse` (this PC's saved settings) | the same 8, and one band: `test_polar_sweep` "fin side force 660 N" against 100 to 650 (`test_off_by_default` also fails while the default is flipped for the check, as it should) |
| `tools/matrix.sh` flat, 27 cases | 0 falls, 0 NaN, all done | the same; the numbers move by about 1 % |
| `tools/matrix.sh --waves=1`, 27 | 0 falls, 0 NaN, all done | the same |
| `tools/lake_matrix.sh` | 0 falls, 1 manoeuvre unfinished (known) | the same |
| `tools/lake_matrix.sh --lake_waves=1` | 0 falls, all done | the same |
| The gamepad bench, trim job, waves and gusts, 48 cases | 5 falls (all 24 kt, RT 1.0), mean end speed 20.6 kt | 8 falls (5 at RT 1.0; 3 with LT 1.0 at RT 0.8 to 0.9), 19.3 kt |

The gamepad bench on four other starts of the sea and the gusts (`--seed_offset`, which the bench named and never read
until today; `.sim_output/pad/seed*`), with the first: 240 cases each.

| | Falls | Mean end speed | 18 kt | 24 kt (the 8.0, too big for it by Max's chart) |
|---|---|---|---|---|
| Switch off | 32 | 20.4 kt | no falls | 32 falls (17 at RT 1.0) |
| Switch on | 35 | 20.2 kt | no falls, the same speeds | 35 falls (20 at RT 1.0) |

Per start the falls were 5/8, 5/7, 5/6, 12/9 and 4/5 (off/on): the first start's 8 against 5 is scatter. Through the
gamepad in waves and gusts the switch is neutral.

**The preview's settings at the game's 3 substeps** (the switch on, the night's sail, 250 N and aim 3; the yardstick's
204 cases, `preview_s03`, beside today's game):

```
set    water wind       n ownfall  held  nan |   wet  speed  pitch  p_sd  faster  minpit   | today: held  wet  speed
chart  flat            15       0    14    0 |  0.85  16.91   1.51  0.09     46%    0.96   |           2  1.14  15.74
chart  sea             45       0    24    0 |  1.13  13.71   1.31  1.41     31%    0.38   |          20  1.31  13.25
gear   flat  12 kt      9       0     8    0 |  1.70   5.59   3.31  0.88     17%   -1.43   |           9  1.67   6.71
gear   flat  18+ kt    27       0    19    0 |  0.93  15.91   1.42  0.47     57%    1.02   |           8  1.18  14.57
gear   sea   12 kt     27       0    27    0 |  1.69   5.58   2.98  1.36     19%   -2.09   |          27  1.71   6.79
gear   sea   18+ kt    81       4    42    0 |  1.13  13.22   1.79  1.64     29%   -0.01   |          24  1.33  14.10
```

Read: full sheet held 14 of 15 on Max's chart (2 today), the wet length 0.85 m (1.14), 1.2 m/s faster, the nose up
through the whole sheet-in (lowest pitch +0.96 degrees against -0.66). The costs: 12 kt is 17 % slower (the night's
sail, B's known cost), in waves at 18 kt and up it is 6 % slower, and the last steps of sheet-in add speed in fewer
cases (the sail stalls near full sheet, as B's does). `tools/play_tail_preview.sh` now sails these settings.

**The guard**: `Game/tests/validation/test_time_step.gd` (2 tests, switch on inside the test): riding on the tail
16.03 m/s on 0.44 m at 3 substeps against 16.02 on 0.44 at 12; the game's own trim 15.35 on 0.99 at both.

## Phase 2: the sail at full sheet turned out to be the wind's height and the fin (4 December, afternoon)

The plan's layer 2 said "the sail's force at full sheet is a guess above the wind tunnel". Measured, it is two other
things, and the sail stays as it is.

**1. The wind's height.** The game's wind (and a forecast's, and the wind Max's chart is written in) is the wind at
10 m. The sail, 2 to 4 m above the water, meets about 0.87 of it (the game's wind profile, exponent 0.11). The night's
probe and this morning's blocks pressed the chart's wind straight onto the sail (the profile off): 25 to 39 % too much
force. The probe has `--gradient=1` now, and the yardstick always uses it (`tools/tail_fix/yardstick.py`, COMMON).

**2. The sail's "give-back" near the stall is in the tunnel's data for the race trim too.** The tunnel paper's figure
(Zhang et al. 2025, Fig. 8a and 8e; SOURCES.md) shows the lift falling from 4 to 8 m/s on the flat, race-trimmed sail
as well (16.5 degrees: 0.97 -> 0.90; the eased sail at 12.2 degrees: 0.95 -> 0.73). The night's candidate B takes the
give-back out at every wind: that contradicts the figure, and it costs the light-wind planing. **Decision: the
tunnel's sail stays; no candidate B.**

**3. The fin on the brands' gear was half as stiff as the fin that was measured.** The one flex measurement the game
has is of the F-Hot 37 cm slalom fin with 300 cm2 of area (Sutherland et al.: "37^2 / 300 = 4.56"). The game
attributed it to its own default fin (38 cm, 365 cm2), and scaled every other fin from there by span and area. A
brand's race fin of the measured fin's own size (37 cm, 311 cm2) so came out half as stiff as the fin it is: on Max's
20 kt gear it bent 146 mm at the tip and pushed the tail up with 347 N, nose down. `FinConfig.flex_test_span_m` 0.38 ->
0.37 and `flex_test_area_m2` 0.0365 -> 0.0300 (the class, `fin_default.tres` and the ten brand fins). The default fin
is now the stiffer fin its width makes it (11 mm under the flex test, 20 before).

With 1 and 3 (25 s runs, the first form of the yardstick): Max's chart on flat water holds full sheet in 15 of 15
(11 before the fin's correction), the pitch at the rider's own sheet -0.31 -> +0.81 degrees. Spec: section 4, "The
flex test's own fin", and the tuning log's row. Tests re-pinned: `test_fin_beam.gd` (the flex test on the test fin's
own size; the default fin 11 mm), `validation/test_fin_bend.gd` (the stiff fin's slip and lift),
`validation/test_rig_lean_and_fin_loading.gd`.

## Phase 3: the rider's hold (4 December, evening)

| What | Before | Now | Its source |
|---|---|---|---|
| The front foot's held pull (`front_foot_pull_held_n`) | 150 N | 250 N | Max, 30 October: he holds 150 to 250 N; 150 was chosen on 31 October to stay under the calculation's bounce |
| The trim aimed for on a fast board, smooth water (`running_trim_fast_deg`) | 1.5 degrees | 3.0 | Max: "nose flies up if you don't control it"; video 04: the deck about 3 degrees nose-up; 1.5 was "0.2 under the bounce" |
| Where "fast" begins (`running_trim_fast_speed_ms`, `..._fastest_...`) | 12.3 to 13.5 m/s | 9.0 to 10.5 | below it the close reaches bounce with the higher aim (`test_planing_wet_area`): the aim stays 2.0 there |
| The same in rough water (`running_trim_rough_fast_deg`, by the pitching felt: `rough_bounce_from_dps` 2, `rough_bounce_full_dps` 5) | - | 1.5 degrees | the gamepad bench (below); riders trim the nose down in chop with mast-foot pressure (the links are in SOURCES.md) |

**The yardstick, standardised** (`tools/tail_fix/yardstick.sh`: the wind at 10 m, 60 s of settling since the board
keeps settling for about a minute, Max's chart sailed by his 90 kg; `std_3dec` is the game of 3 December through the
seven overrides of `tools/play_tail_preview.sh --old=1`, `std_rough` the game now; 204 cases each):

```
                          the game of 3 December                              now
set    water wind     n   ownfall held   wet  speed  pitch  p_sd faster minpit   ownfall held   wet  speed  pitch  p_sd faster minpit
chart  flat          15      0      9   1.26  14.28  -0.19  0.58   65%  -0.66       0     14   0.81  17.07   1.75  0.03   90%   1.43
chart  sea           45      1     32   1.38  13.45  -0.23  1.72   39%  -1.22       0     28   1.33  14.09   0.09  1.38   51%  -0.70
gear   flat  12 kt    9      0      7   2.00   4.02   1.94  0.15   10%   1.14       0      8   2.01   4.02   1.44  0.10   12%   0.17
gear   flat  18+ kt  27      0     15   1.09  15.39   1.32  0.06   45%   0.04       0     17   0.88  15.93   1.50  0.04   79%   0.19
gear   sea   12 kt   27      0     24   2.04   3.91   1.47  1.23   11%  -0.52       0     24   2.04   3.75   1.56  1.33   10%  -0.55
gear   sea   18+ kt  81      0     35   1.31  14.00   0.49  1.38   44%  -1.38       0     44   1.35  13.64   0.22  1.23   48%  -1.54
```

Per chart row, flat water, 90 and 110 degrees, the wet length now: 0.85 m (18 kt), 0.83 (20), 0.77 (23), 0.73 (25),
0.62 (28).

**The hold-out half** (136 cases never used while tuning; read once, when phase 3 ended: `hold_3dec`, `hold_now`):

```
                          the game of 3 December                              now
set    water wind     n   ownfall held   wet  speed  pitch  p_sd faster minpit   ownfall held   wet  speed  pitch  p_sd faster minpit
chart  flat          10      0      6   1.23  16.27  -0.83  0.37   67%  -1.41       0      9   0.77  18.11   1.58  0.03   97%   1.26
chart  sea           20      3     10   1.38  14.38  -0.74  1.43   47%  -1.36       0     13   1.32  15.56  -0.58  1.19   53%  -1.24
gear   flat  12 kt    6      0      6   2.04   3.96   0.75  0.00    4%  -1.21       0      6   2.05   3.94   0.74  0.02    8%  -1.20
gear   flat  18+ kt  18      0      8   1.01  16.67   1.16  0.07   68%  -0.82       0     13   0.79  17.26   1.86  0.02   77%  -1.48
gear   sea   12 kt   12      0     12   2.01   4.19   1.20  1.11   15%  -1.35       0     12   2.06   3.82   1.18  1.53   12%  -1.36
gear   sea   18+ kt  36      0     15   1.28  15.22  -0.10  1.30   61%  -3.18       0     16   1.25  15.09   0.54  1.10   52%  -1.78
```

The hold-out says the same as the tune half: on flat water the board rides on its tail, holds full sheet and gets
faster as the sheet comes in; in the open sea little changed (the next section).

**The gamepad's rider** (`tools/pad_check.sh`, the trim job: RT 0.6 to 1.0 x LT 0 to 1, 18 and 24 kt, beam and broad
reach, in waves and gust patches; three starts, 144 runs each):

| | Falls | 18 kt | 24 kt (the 8.0, too big for it by Max's chart) |
|---|---|---|---|
| The game of 3 December | 16 | 0 | 16, 21.0 kt at the end |
| 250 N and an aim of 3 degrees at speed everywhere | 36 | 0 | 36 |
| The same with the rough-water aim (as committed) | 17 | 0 | 17, 19.2 kt |

**Tests re-pinned, each with its reason in the test:** `test_front_foot.gd` (250 N, 147.5 N m), `test_trim_by_feel.gd`
(the slow-speed tests at 8 m/s), `test_feet_press.gd` (the back foot no longer lowers the nose),
`test_windsurfer_sim.gd` and `test_stay_on_the_board.gd`, `test_sailor_body.gd` (two new tests: the trim aimed for
rises with speed, and is the low one in rough water). The spec: 17.16.

**All tests on the committed tree** (`tools/test_parallel.sh all`): 1229, 9 failing: the 8 that fail on this PC anyway
(the roadmap's five validation reds, `test_feet_press`'s Windows numbers, `test_mouse_body` and `test_push_on_mouse`
reading this PC's saved settings) and one new: `test_living_skipper_fleet`'s T1 start, where one AI board ("Cautious
4") is 20 s late (the fleet times its start with a speed table measured on the old board: phase 5).

**The manoeuvre matrices on the committed tree** (`.sim_output/tail_fix/checks/*_final.txt`): flat 27 cases, 0 falls,
0 NaN, all done; waves the same; the lake 0 falls, 1 manoeuvre unfinished (the known one); the lake with waves 0
falls, all done.

**The reality check** (`python tools/video/reality_check.py`; the game against what the videos measured): 3 of 10
strict rows pass (1 of 10 on 27 November). **The wet length passes for the first time: 0.73 and 0.75 m at 30 and
24 kt against the videos' 0.60 +- 0.15.** Still failing: the rig's rake on a straight course (11 degrees against the
videos' 31; it was 17: the short wet length needs less rake, not more, so the yaw balance disagrees with the videos
more than before: for Michiel), the rig's lean (11 against 24), the gybe on the plane (0.3 to 1.2 s off the plane).
Indicative: the pitching over the lake's chop 1.2 / 2.2 / 1.6 degrees (the video 1.7), the legs 2.9 to 3.4 cm (2.3).

## Waves: why the nose stays down in chop, and a candidate that is off (4 December, night)

**What the board does in the open sea** (Max's chart, 90 kg, the wind at 10 m, a 110 degree reach; one run traced
every tick: `.sim_output/tail_fix/sea_trace/`). At 18 to 28 kt it sails at -0.3 to -1.1 degrees, on 1.25 to 1.37 m
of wet length, with the rider's weight 0.16 to 0.23 m **forward**. On flat water the same gear rides at +1.5 degrees
on 0.84 m with the weight 0.36 m back. The chop there is small: the water under the board moves +- 8 cm.

**Why: the rider is frozen where the start left them.** On the hump the nose rides high and the rider steps forward
(quickly: 0.3 m/s). Once planing the nose drops below the trim aimed for, and on smooth water the rider creeps back
onto the tail (0.03 m/s). In chop the old "bounce lock" stops that: it reads any pitching above 1.7 deg/s as the
board starting to porpoise and holds the rider still. A healthy board on the 20 kt gear feels 3 deg/s from the waves
alone, a nose-down one 6 to 18. The rule that lifts a low nose anyway (`trim_aft_when_spearing`, 27 November) fades
out above the trim aim's band, 10.5 m/s. So above that speed in chop nobody moves back: Max's "nose in the water".
It also traps itself: a nose-down board pitches more in chop than one on its tail, which keeps the lock on.
The lock was set for the calculation's bounce on flat water (1.7 deg/s is "half the steadiness the team set for a
planing board"). A real rider rides through about 16 deg/s on the tail (video 04: 1.7 degrees of swing at about
1.5 Hz).

**What was tried** (the same cases with the autopilot on the sheet for 150 s, three starts of the sea, 90 / 110 / 130
degrees: 45 runs per arm; `tools/play_tail_preview.sh` options in brackets):

| Arm | Falls in 45 | 18 kt gear | 20 kt | 23 kt | 25 kt | 28 kt | The gamepad bench (falls in 144; 24 kt on the 8.0) |
|---|---|---|---|---|---|---|---|
| The game (lock at 1.7 deg/s) | 0 | +0.60 deg, 1.39 m | +0.45, 1.36 | -0.11, 1.32 | -0.50, 1.32 | -0.19, 1.27 | 17 |
| The lock at 3 deg/s | 0 | +1.39, 1.18 | +1.29, 1.17 | +0.29, 1.25 | -0.45, 1.31 | -0.17, 1.27 | 20 |
| The lock at 4 deg/s | 1 | +1.47, 1.16 | +1.40, 1.14 | +0.58, 1.20 | -0.17, 1.25 | -0.06, 1.21 | 23 |
| The lock at 5 deg/s | 1 | +1.50, 1.15 | +1.42, 1.13 | +0.61, 1.19 | +0.43, 1.18 | +0.35, 1.17 | - |
| The low nose lifted in rough water at every speed | 7 (all at 25 and 28 kt) | +1.50, 1.15 | +1.44, 1.14 | +0.96, 1.15 | +0.98, 1.12 | +0.82, 1.11 | - |
| **The low nose lifted in rough water up to 15 to 17 m/s** (`--waves=1`) | 0 | +1.50, 1.15 | +1.43, 1.14 | +0.92, 1.15 | +0.36, 1.21 | +0.02, 1.22 | 27 |

(The pitch and the wet length are means over the three angles. On the 110 degree reach alone the last arm rides the
18 and 20 kt gear at +1.6 and +1.4 degrees on 0.88 m, 1.6 m/s faster than the game: the flat water's ride.)

**The candidate** is the last row: `SailorConfig.rough_lift_fade_from_ms` and `rough_lift_fade_to_ms` (15 and 17; 0
and 0 = off; `WindsurferSim._bounce_holds_share`; five tests in `test_trim_by_feel.gd`). With it on, all tests are as
without it, the four manoeuvre matrices are clean, the yardstick's sea rows go from 1.33 to 1.20 m and from +0.09 to
+0.83 degrees (Max's chart) and from 1.35 to 1.21 m (the test gears), the reality check passes 4 of 10 strict rows.

**Why it is off.** The gamepad's rider at 24 kt on the 8.0 (a sail too big for that wind, the triggers held, waves and
gusts) falls 27 times in 72 runs with it, 17 without; on the broad reach 16 against 7. And on the yardstick's test
gears in the sea, full sheet held falls from 44 to 35 of 81. An overpowered board in waves is safer with its nose
down, in the game as on the water (riders press the nose down with mast-foot pressure in chop: SOURCES.md). So it
is a trade between "the nose up in chop on gear that fits" and "fewer falls when overpowered", and that is for Max to
feel and Michiel to decide. Loosening the lock (3 deg/s) is the smaller version of the same trade.

**The real cure is underneath: the board's roll in the air.** A trace of a fall (23 kt gear, 17.5 m/s, no lock): a
slam (the planing lift three times the weight) pitches the nose to +7 degrees, the hull leaves the water for 0.2 to
0.3 s, and in the air the fin (still half in the water, 400 to 1100 N) and the rider's sideways push at the deck form
a couple of 150 to 320 N m that rolls the leeward rail down, against the feet's 120 N m: 30 to 50 degrees of heel
in 0.3 s, and the rider is off. With the nose up the 25 and 28 kt gear is in the air 12 to 27 % of the time at 17 to
18.5 m/s; nose-down it is launched as often, but the long wet length keeps the hull's roll steady (heel swing 1.1 to
1.5 degrees against 2.9 to 4.7). A real board at those speeds in chop skips too and does not roll over.

**Which lever it is, measured** (the 25 and 28 kt gear with the low nose lifted at every speed, 18 runs an arm;
then the gamepad bench, 144 runs; `sea_trace/v8`, `v9`):

| Arm | Falls in 18 (25 and 28 kt, nose up) | Read |
|---|---|---|
| Nothing else | 7 | |
| The feet's sideways hold 200 N m (120 in the game) | 7 | **not the lever**; the pitch swings more (2.6 degrees against 1.7) |
| The feet's sideways hold 300 N m | 6 | the same |
| The legs' damping halved (`leg_damping_ratio` 0.5) | 3 | the legs pass less of a slam to the body |
| The fin's ventilation on (`FinConfig.ventilates`, PH6, off in the game) | 2 | the fin lets go when its root comes out |
| Ventilation and the legs' damping halved | 4 (in 45: the other rows too) | no better than ventilation alone |

| The gamepad bench (waves and gusts, RT and LT held) | Falls in 144 | At 24 kt on the 8.0 |
|---|---|---|
| The game | 17 | 17 |
| Ventilation on | 16 | 15 |
| The waves' candidate (15 to 17 m/s) | 27 | 27 |
| Ventilation and the candidate | 42 | 40 |

So the night of 3 December's reading ("the sideways hold limits the falls in waves") does not hold on this board:
more hold changes nothing. On gear that fits, the fin letting go when the hull is in the air takes most of the falls
away (7 -> 2), which says the fin's force on an airborne hull is what rolls it. But an overpowered rider with the
nose up and a fin that ventilates falls far more (42): the spin-out. Ventilation alone, with the nose down as the
game sails, is neutral (16 against 17, the open sea's 45 runs unchanged). No combination is a clean cure, so nothing
is switched on. What it points to for Michiel: the ventilation model is worth his review on its own (it costs
nothing as the game is), and the nose-up ride in waves needs a rider who eases when overpowered, which is the
controls' work as much as the physics.

**A warning about the probe** (it cost an hour): its hold and sweep phases freeze the sheet. Boards fell there that
the autopilot, easing the sail, keeps upright (13 of the first scan's 15 falls came after the sheet was frozen). Falls are judged with the autopilot on
the sheet (the probe's settle phase, `--settle=150 --hold=2`) or through the game's own doors (`tools/pad_check.sh`).

## Phase 0: what the base carries beyond `main` (physics that still waits for Michiel's OK)

`physics/tail-fix` starts from the night's research branch, which holds the gamepad build and the reality fixes of 26
to 27 November. Six physics changes in it are not on `main` (`git diff main physics/tail-fix -- Game/sim Game/config`).
Each is re-measured on the converged calculation in the phase named and then kept, replaced or taken out; until then
they stay as Max played them on 3 December.

| # | Change (date) | Where | The switch back | Its source | Re-measured in |
|---|---|---|---|---|---|
| 1 | The legs 1.2 Hz / 0.9 -> 0.8 Hz / 1.0 (26 Nov) | `sailor_default.tres` | `--sailor.leg_natural_frequency_hz=1.2 --sailor.leg_damping_ratio=0.9` | the body tracker on video 07 (legs 1.6 to 3.0 cm, the body 0.71 of the board) | phase 3 |
| 2 | The nose lifted in a bounce, fading 12.3 to 13.5 m/s (27 Nov) | `trim_aft_when_spearing` | `--sailor.trim_aft_when_spearing=0` | Max: "it is lifted at the fin and nose is in the water"; a rule, with a fade fitted to falls | phase 3 (a dodging rule: likely goes) |
| 3 | The sail stalls later when it twists: 11 degrees x the twist, from 39 Pa (26 Nov) | `twist_stall_shift_deg`, `twist_stall_shift_from_pa` | `--sail.twist_stall_shift_deg=0` | video 07's head twist (about 20 degrees, 16 to 26); beyond the tunnel an estimate | phase 2 |
| 4 | The sheet's stop 12 -> 10 degrees (26 Nov) | `sheet_angle_in_deg` in every sail | `--sail.sheet_angle_in_deg=12` | Max's drone photo of a sail fully in; 10 chosen because 5 and 8 rolled the board over in a test | phase 2 |
| 5 | The push ladder: the sail fully in from 50 % push, the pull held longer (26 Nov) | `push_curve_default.tres` | the file | Max: "not sheeted in enough" (a control, not physics) | phase 5 |
| 6 | Switches, all off: the strip fin, the fin's ventilation, the sail's give-back held or faded | `FinConfig.strip_loads`, `ventilates`, `SailConfig.twist_peak_hold_from_pa`, `twist_peak_fade_to_pa` | already off | the night's research | phase 2 and 3 |

## Token ledger

| When | Who | What | Tokens |
|---|---|---|---|
| 4 Dec | agent (Sonnet) | the feedback dossier | 301 000 |
| 4 Dec | agent (Opus) | the hull and pitch history | 577 000 |
| 4 Dec | agent (Sonnet) | how a session can read the usage meters (it cannot; `/usage` shows them to the user) | 39 000 |
| 4 Dec | the lead (Fable) | reading, the runs, the plan | not metered from inside the session |
| 4 Dec, afternoon to night | the lead (Fable) | phases 1 to 3, the waves, the reports; no agents | not metered from inside the session |
| 5 Dec | the lead (Fable, then Opus from 6 Dec) | Michiel's review: the suite, the rider's balance, Max's waves, the launch's two rules; no agents | not metered from inside the session |

## The rules that were tuned around the bounce (the ledger for phase 2)

To be re-tested one at a time on the converged calculation. From DOSSIER_HULL_PITCH_HISTORY.md, section 2, and the
config's own comments. "Why" is the symptom each one cured.

| Rule | Value today | Why it was set | Phase 2's test |
|---|---|---|---|
| The front foot's held pull (`front_foot_pull_held_n`) | 150 N | 200 lowered to 150 on 31 Oct (commit 6b46fe7: no fall on the 24 kt broad reach in waves, the beam reaches steadier; the low end of Max's 150 to 250) | Max's range; the wet length against the pull |
| The trim aimed for at speed (`running_trim_fast_deg`, 12.3 to 13.5 m/s) | 1.5 (2.0 below) | "the band where this hull starts to tail-walk" | one aim from Max's nose attitude |
| The bounce's veto on moving back (`bounce_tolerance_dps`) | 1.7 deg/s | the "bounce lock" of 30 Oct | off, then a sourced reflex if needed |
| The nose lifted in a bounce and its fade (`trim_aft_when_spearing`) | on, fading 12.3 to 13.5 m/s | 27 Nov: the nose in the water on the lake; faster, it launched off waves | still needed? |
| The moment the straps cannot hold (`feet_pitch_excess_nm`) | dropped | PH28: only a fall timer reads it | conserved: the body gives way |
| The rail's shape by point of sail | 5 upwind, 2 across (as set on 31 Oct; check today's value) | Max's 10 degrees upwind bounced this hull (autopilot_rework.md) | Max's own numbers again |
| The legs (`leg_natural_frequency_hz`, damping) | 0.8 Hz, 1.0 | from the body tracker (video 07) | kept unless the step changes the fit |
| The launch rules (`launch_carry_share`, `front_foot_react_dps`) | 0.5, 20 deg/s | the dive after a crest (5 Nov) | still needed? |

**Where each stands after 4 December:** the front foot's pull: 250 N (done). The trim aimed for at speed: 3.0 on
smooth water from 10.5 m/s, 1.5 in rough water (done; the slow speeds' 2.0 stays, the close reaches bounce above
it). The bounce's veto (`bounce_tolerance_dps` 1.7): **still there, and it is what holds the nose down in chop**
(the section "Waves"); loosening it to 3 to 5 deg/s or lifting the low nose in rough water are measured, neither is
on. The nose lifted in a bounce: kept, its fade now on the new aim band (9 to 10.5 m/s). The moment the straps cannot
hold, the rail's shape, the launch rules: not touched. The legs: kept (the tracker's fit).
