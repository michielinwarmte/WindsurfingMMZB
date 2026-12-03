# The tail that lifts: the night's report (4 December 2026)

For Max (the first half) and Michiel (the section "For Michiel"). The plan: [RESEARCH_PLAN.md](RESEARCH_PLAN.md); every
step and number: [PROGRESS.md](PROGRESS.md); the sources: [SOURCES.md](SOURCES.md). Branches: `physics/tail-lift-3dec`
(the research: every change a switch, off by default) and `physics/tail-lift-3dec-candidate` (candidate B: the two
changes switched on, for the play-test). Nothing is merged.

## In short

**What lifts the tail when you sheet in.** It is a chain, and the night measured every link:

1. **Full sheet gives the sail far too much force in strong wind.** As the sheet goes from 0.93 to 0.98 at 18 kt the
   sail's side force jumps from 591 to 807 N (+37 %). The cause is in the sail model: near full sheet the twisted top of
   the sail "gives back" most of the force the twist takes off elsewhere. That give-back was read off the wind tunnel's
   **eased** sail at 8 m/s and applied to every wind; the model's own (outhaul-on, race-trimmed) tunnel data show no
   give-back at all. In 33 kn of apparent wind it multiplies the lift 1.8x between the straight part of the curve and
   full sheet, where nothing was ever measured.
2. **The sailor cannot hold that force, so the board rolls onto the leeward rail** (in your recordings -6 to -25 deg at
   your marks).
3. **The heeled, bent fin pushes the tail up** (20-50 N before your marks, 160-400 N at them): the fin's sideways lift
   tilts upward with the heel and with its own bend.
4. **The nose drops and the wet part runs to the nose** (0.9 -> 2.3 m), and often a catapult follows.

Underneath that chain sits the board's **balance in pitch**: the sail's drive acts 1.2-1.6 m up and the sail and fin
carry half the weight, so the water carries little and the point where it pushes sits about 1 m forward of the tail.
The board rides on 1.0-1.6 m of wet bottom instead of your 0.5-0.7 m, and every bit of sheet-in pushes that point
further forward.

**Your own chart was the real-world test.** On the gear you sail fully powered at each wind (Q56), today's game
catapults you at full sheet in **80 % of the flat-water cases** (57-60 % in waves). With the sail's give-back taken out
it is **13 %** flat, **30 %** in waves, and you reach 0.98 of full sheet instead of 0.89.

**Is it the fin?** Partly. The fin's push is real and it feeds the bounce (in your recordings it pushes up most while
the tail rises), and once the board heels it flicks the tail up. But it is about a tenth of what pushes the nose down;
even a perfectly stiff fin moves the board only 4-8 cm. The new fin you asked for ("react to the forces actually on
it") is built: each of its 20 pieces meets its own flow at its own angle, including the board's up-and-down motion.

**Is it the autopilot?** No. With the controls held fixed the tail lifts the same or worse; the game's sailor is
already as far back as it can go.

**The porpoising you saw** (pitch swinging 2-4 deg at about 1 Hz in your recordings, LT fully pressed at every mark)
is most likely **real physics**: Savitsky's measured porpoising limit says a board as lightly loaded as a windsurfer
porpoises above about 0.5-0.7 deg of trim unless something holds it, and with the weight fully back the game's board
rides at 3-5 deg. On the water your feet and the mast-foot pressure hold it. That is the control part (for later), not
a physics bug.

## What to play: A against B

- **A** = `source/WindsurfingMMZB-play-3dec2026-record`: today's physics (the gamepad + the 26-27 Nov fixes).
- **B** = `source/WindsurfingMMZB-play-4dec2026-tail-B`: the same with the night's two changes: **no sail give-back
  near full sheet** (all 37 sails) and **the new fin**.

Both have the same four record launchers (18 kt flat; 24 kt waves with your 97/7.7/32; the lake; 30 kt gusts with race
gear). **Tap LB when the tail lifts**, as last night.

What you should feel in B: pulling RT all the way in strong wind no longer slams the board onto its leeward rail; you
can hold full sheet far more often, and on your chart's gear you are a little faster. What has not changed: the board
still rides with too much of its bottom in the water, it is about 1 m/s slower than A on the default gear at the same
sheet (the sail pulls less there), and with LT fully pressed it still porpoises: that needs the rider's own pitch
control (the next phase).

## The evidence

| | A (today) | B | Source of the numbers |
|---|---|---|---|
| Full-sheet falls, base cases (3 gears, 18-30 kt, 3 angles), 6 new wave starts | 73 % | **36 %** | block 11 |
| Full-sheet falls, Max's chart, 6 new wave starts | 57 % | **30 %** | block 11 |
| Full-sheet falls, Max's chart, flat | 80 % | **13 %** (give-back off alone) | block 9 |
| Highest sheet reached without a fall, chart | 0.89 | **0.98** | block 11 |
| Speed at the autopilot's own sheet, chart / base | | +0.4 / -1.0 m/s | block 11 |
| Nose angle at the own sheet | | +0.9 deg | block 11 |

**Through the gamepad controller itself** (`run_pad.gd`'s trim job: RT and LT held at 0.6-1.0 and 0-1 through the real
controller, the game's open water with waves and gust patches, 18 and 24 kt, beam and broad reach; 48 cases each):

| | A | B |
|---|---|---|
| Falls | 6 (all at 24 kt with RT 0.9-1.0) | **1** |
| 24 kt beam reach, RT fully in | catapult / tipped over / fell off in every LT setting | **no fall, 23-24 kt** |
| Broad reach (120 deg), RT 0.9-1.0 | still 25 kt | **2.7-3.9 kt: the sail stalls** |
| Mean end speed | 20.2 kt | 17.7 kt |

The broad-reach line is the sail behaving as a real one: at that angle a boom pulled fully in meets the wind 40-60 deg
past its best angle; the sail stalls, the board slows, the apparent wind moves aft and the stall deepens, off the plane.
In A the sail kept driving harder all the way to full sheet even there (18 kt, 130 deg: 10.6 m/s at the autopilot's
sheet, 16.0 m/s fully in). So in B the sheet has a right amount: too little is slow, too much stalls, and full sheet on a
beam reach in strong wind no longer throws you. That is the "push right = faster, push wrong = slower" Max asked for on 1
December, from the physics. On the water: don't pull RT all the way in on a broad reach.

**The standard checks** (`tools/matrix.sh` flat and in waves, `tools/lake_matrix.sh`): A and B both sail all 27 + 27
manoeuvre cases without a fall, a NaN or an unfinished manoeuvre; on the lake neither falls (A leaves one manoeuvre
unfinished, as known; B none).

What else was tested and did **not** fix it (paired case by case against today's game):

| Tried | Result |
|---|---|
| A stiff fin | the push 85 -> 17 N, the board 4-8 cm shorter on the water, the falls the same |
| The new fin with the blade's rake and full tip twist | the push nearly gone, but the fin needs so much slip the board is 2-5 m/s slower: the twist as modelled is wrong (the sources disagree on it); dropped |
| Stronger feet (the sideways hold 120 -> 200/300/500 N m) | slower, more wet bottom, the falls barely change |
| The hull's push at Savitsky's centre, or the bottom allowed to suck | longer wet length (the push's place is fixed by the balance; this only moves the wet patch forward) |
| Twice the air under the nose | nothing (the nose rides too low for the air to matter) |
| A lower sail centre | nose +1.9 deg and faster, the wet length the same |
| Stiffer legs (1.2 Hz) | not calmer across all cases; and the 0.8 Hz is measured from your video, so it stays |
| Riding on the tail (trim aim 4 deg, front foot 450 N) | shorter wet length but a 2-3 deg porpoise, much slower, more falls: Savitsky's limit |
| The sail's give-back held at its measured size above 8 m/s | not enough (chart falls 80 -> 73 %) |

## B's cost in light wind, candidate C, and what it means: the rig's trim

B takes the give-back out at every wind, and the polar (block 14: the autopilot's own sailing, 8-24 kt, 45-150 deg)
shows the price in the planing range: 12 kt beam reach 11.4 -> 8.2 m/s, 16 kt broad reach 14.6 -> 10.3, upwind 0.8-0.9
m/s slower at 16-24 kt; on the gamepad at 12 kt the board no longer planes (best 12.5 -> 4.4 kt). Candidate C keeps the
give-back as the tunnel measured it up to its top pressure (39 Pa) and fades it to none by 100 Pa (switch
`twist_peak_fade_to_pa`, the end fitted to your chart's lightest row): full-sheet falls on your chart 27 % flat and in
waves (B 13 / 33 %, A 80 / 60 %), the base cases 33 / 32 %, faster than B, but still 12 kt beam 9.6 m/s and gamepad 12
kt 4.8 kt.

Why a fade by wind pressure cannot do it: **once the board planes, the sail meets a strong apparent wind even in light
true wind** (12 kt true on a beam reach at 11 m/s is about 100 Pa at the sail). What really differs between light and
strong wind is **how the sailor trims the rig**: full and eased in light wind (the tunnel's eased sail, which has the
give-back), flat with the outhaul on in strong wind (the outhaul-on data, no give-back; your chart). So the clean fix is
**the rig's trim as part of the setup**, as on the beach (outhaul / downhaul for the day's wind, or by the sail size
chosen), with the give-back belonging to the eased trim only. A design decision for Max and Michiel; not built tonight.
The play folder B shows the strong-wind side, which is the complaint; in light wind, expect B to plane later than A.

## What is not fixed, and why

1. **The wet length** (1.0-1.6 m against 0.5-0.7). The board's balance puts the water's push where the sail's drive
   couple, divided by the small load the water carries, says. The short-wet state exists in the game (it rode on 0.44 m
   on 26 Nov) but it is beyond Savitsky's porpoising limit, so it needs a rider who holds it. **That is the control
   phase**: the sailor's active pitch control (front foot, mast-foot pressure), measured against your recordings.
2. **The roll at full sheet in waves** (with B a third of the wave cases still fall). Block 12 shows what limits it: the
   feet's sideways hold (`feet_moment_max_nm` 120 N m, an estimate from toe pressure alone): at 200 / 300 N m your chart
   in waves falls 16 / 7 % instead of 33 % (0.3-0.9 m/s slower); the body's reach does nothing. A foot in a strap can also
   pull up, so 120 may well be low, but no measured footstrap data was found: this needs a source before it changes.
3. **The sail above 8 m/s** is still an extrapolation of the tunnel (the twist law, the stall shift). B takes out the one
   part your chart contradicts. Real strong-wind sail force data would settle the rest.

## For Michiel

**Changes on `physics/tail-lift-3dec` (all switches, off by default = the old physics bit for bit):**
- `FinConfig.strip_loads` (+ `strip_rake_deg`, `strip_bend_twist_share`): the strip-by-strip fin
  (`FinModel._strip_forces`, `_bend_from_strips`, `_strip_cl`); spec section 4 "Strip loads"; `test_fin_strips.gd` (8).
  A straight stiff fin in steady flow carries the whole-fin model's lift within 0.5 %. The wash-out (rake) is an
  estimate and, measured, spoils the fin's efficiency: recommend rake 0 (geometry only) if it is used.
- `SailConfig.twist_peak_hold_from_pa`: the peak's give-back held at its measured size beyond the tunnel;
  `test_sail_peak_hold.gd` (5). Measured as not enough; kept for the record.
- The session recorder (`Game/main.gd --record=`) logs every frame, the pad's raw inputs, and the pitch budget
  (`Game/dev/pitch_terms.gd`).
- Tools: `Game/dev/tail_budget.gd` (the probe: the sheet swept, every pitch moment about the water's push),
  `tools/fin_tail/` (job lists, the pool runner, summaries, paired and same-sheet comparisons, the porpoise table, the
  recording reader).

**Candidate B on `physics/tail-lift-3dec-candidate`** (for the play-test; your decision before anything merges):
`twist_peak_share` 0.45 -> 1.0 in all 37 sails (the give-back was the eased sail's 20 deg points; the outhaul-on data
"fall by about the same share at every angle below the stall"; Max's chart as the real-world check) and
`strip_loads` on (rake 0). Spec text for B still to write if you agree.

**Tests.** The research branch: 1 209 tests, the 5 known reds (`.sim_output/fin_tail/tests_branch.log`). Candidate B:
19 failing (`tests_candidate_B.log`) = those 5 + 14 from its two changes: the fin's and sail's unit tests that assume
the old defaults (`test_fin`, `test_fin_beam`, `test_fin_strips` "off by default", `test_sail_peak_hold`),
`test_feet_press`'s recorded numbers, extra polar points, and the AI's race checks (`test_race_env`,
`test_living_skipper_fleet`, `test_skipper`; the AI is re-measured later, Max's order).

**A numerical blow-up in the old physics.** Four runs (race gear in waves at 24-30 kt, two of them the old game
unchanged) went NaN: the first error is in `SimRigidBody.integrate` (sim_rigid_body.gd:317, the angular velocity
infinite, so its axis is 0/inf); something before it makes a huge torque (likely the nose buried in a wave). The probe
now stops a case there.

**Questions for you.** (1) The give-back: B removes it at every wind (light-wind planing suffers), C fades it by pressure (still suffers: planing makes the apparent wind strong); the clean way is the rig's trim as a setup (eased: give-back, flat: none). Which? (2) The strip fin with rake 0 as the default fin?
(3) The porpoise beyond Savitsky's limit: agree it is physics and the rider's control is the next step? (4) The
sailor's sideways hold (120 N m, an estimate).

## Next steps

1. Max plays A and B and records (the same four launchers; LB at the tail lift).
2. The control phase: the rider's active pitch control (front foot, mast-foot pressure) and the gamepad's LT/RT, measured
   against Max's recordings; then the autopilot; then the AI's races.
3. The sailor's sideways hold and the rig's windward tilt at full sheet.
4. Real strong-wind sail data (twisted race sails above 8 m/s) to replace the tunnel's extrapolation.
