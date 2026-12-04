# The tail that lifts: the plan to really fix it (4 December 2026)

For Michiel (the physics is his) and Max (he feels whether it is right). Written by the lead of Michiel's session of
4 December 2026, on his Linux PC. Status: **phases 0 to 3 built and committed on `physics/tail-fix` (4 December, with
Michiel's go: "move through the phases by yourself"); on flat water the board rides on its tail; what is fixed, what
is not and what Michiel has to review is the report at the top of [PROGRESS.md](PROGRESS.md). Layer 2 turned out
differently from this plan: not the sail, but the wind's height in the measurements and a fin that was half as stiff
as the fin that was measured (section 6, "Phases 2 and 3: the result").**
The plan itself rests on reading and on 708 measuring runs through the game's own physics with settings passed on the
command line; what was built since is in [PROGRESS.md](PROGRESS.md).

- Every piece of feedback and every real-world statement: [DOSSIER_FEEDBACK.md](DOSSIER_FEEDBACK.md).
- How the board's pitch balance is computed today, every cap and tuned number in it, and everything that was tried
  before: [DOSSIER_HULL_PITCH_HISTORY.md](DOSSIER_HULL_PITCH_HISTORY.md).
- The night of 3 to 4 December (Max's session): [../fin_tail/REPORT.md](../fin_tail/REPORT.md),
  [../fin_tail/PROGRESS.md](../fin_tail/PROGRESS.md).
- Today's runs and the token ledger: [PROGRESS.md](PROGRESS.md).

## 1. In short

**The complaint** (Max, eight times since 29 October): when planing the tail lifts and the nose goes down, worst when
sheeting in; the board rides on 1.0 to 1.6 m of wet bottom. A real board does the opposite: it rides on its last 0.5 to
0.7 m, the nose wants to go **up**, and sheeting in makes it faster.

**What today found.** It is three things on top of each other, and so far each session fixed one while another undid it.

1. **The calculation.** The game works out the physics 3 times per frame (180 times a second). Riding short on the
   tail, the light hull (7.8 kg) reacts faster than that, the sums overshoot, and the board bounces and falls. With 8
   steps per frame the bounce is gone; from 12 the numbers no longer change (12, 16 and 24 agree to two decimals).
   That bounce is what every session since October met when it tried to make the board ride shorter ("the hull
   porpoises", "Savitsky's limit", "the bounce lock"), and the sailor's rules were then set to stay just below it:
   the front foot's pull lowered from 200 to 150 N on 31 October (it took away the last fall in waves and made the
   beam reaches steadier, "at the cost of the push's centre sitting 5 to 8 cm further forward"), the trim aimed for
   lowered to 1.5 degrees at speed. Those rules hold the board on the long wet length today.
2. **The sail at full sheet.** On Max's own gear chart (each sail at the wind he holds it fully sheeted) the game
   does not hold full sheet in 11 to 13 of 15 flat cases, at every step size and with every rider. This is the
   night's finding and it stands: near full sheet the sail's force jumps, on a guess made beyond the wind tunnel's
   top speed. With that guess taken out (the night's candidate B's sail) 14 of 15 hold full sheet. But the wet length
   does not move (1.15 m), which is why B alone would not feel fixed.
3. **The rider's hold.** At a fine step, the front foot's pull sets the wet length: 150 N (today) 0.97 m, 250 N (the
   top of what Max holds) 0.6 to 0.8 m, 350 N (between what he holds and his brief 400 N) 0.5 to 0.8 m, each a few
   per cent faster, and **sheeting in then adds speed with the nose staying up**.

**The three together, a first look** (fine step, the night's sail, 250 N; Max's chart, flat water): at 18 to 23 kt all
9 cases hold full sheet, on 0.79 to 0.95 m, within 2 % of today's speed or faster. Still open: 25 to 28 kt (4 of 6 do
not hold), the open sea (28 of 45 hold; 1.14 m wet), and the last stretch to 0.5 to 0.7 m.

**So the plan is those three layers in this order**, each proven before the next starts:

| Layer | What is wrong | The fix |
|---|---|---|
| 1. The calculation | 3 steps per frame cannot hold the short-wet state | Find which force overshoots and work it out in a way that cannot overshoot, at a cost the AI fleet can afford; a permanent test that the answer does not depend on the step. **Found and built on 4 December: it was one term, the feet's roll reflex; with it worked out the new way 3 steps give the fine step's answer, at no cost** |
| 2. The sail at full sheet | Its force above the wind tunnel's top speed is a guess | The sail's force anchored on Max's gear chart and on data; the rig's trim as a setup if the data say so; light-wind planing kept. **Found on 4 December: the sail is right (the tunnel's own figure shows the give-back for the race trim too). The measurements pressed the chart's wind onto the sail a quarter too hard (the wind's height), and the brands' fins were half as stiff as the measured fin, lifting the tail. Fixed: the fin** |
| 3. The rider's hold | Rules set to dodge the bounce keep the nose down; a moment the straps cannot hold is thrown away; the sideways hold is an estimate | The rider's numbers from Max's answers and the videos; the dodging rules removed one at a time; first flat water, then waves. **Built on 4 December: the front foot at 250 N, the nose let up at speed; flat water rides on 0.6 to 0.85 m. Waves: see PROGRESS.md** |

Then the smaller sourced terms (the air under the nose, the rake's upward force), the controls (autopilot, gamepad, the
AI's speeds) and the hand-over.

**"Fixed" is measured**: section 5 lists the numbers, each with its real-world source, checked on cases that were never
used for tuning, and at the end Max plays old against new with the recorder.

## 2. What was gathered

### The feedback (the full table: DOSSIER_FEEDBACK.md, 37 rows of what the game does wrong, 38 of what a real board does)

| The complaint | When it came back |
|---|---|
| The fin or the tail lifts the board and the nose goes down or stays in the water | 29 Oct, 7 Nov, 26 Nov, 27 Nov, 1 Dec, 3 Dec (three times) |
| The wet length is too long ("in real life it's only wetted from the front leg to the back of the board") | 19 Oct, 25-26 Nov, 3 Dec |
| The board bounces ("very bouncy in the game, the rider controls it in real life") | 19 Oct, 29 Oct, 30 Oct, 25 Nov, 3 Dec |
| The sail cannot be closed, and more sheet makes it worse ("more sheet in is slower because than tail lifts uo") | 26 Oct, 29 Oct, 13 Nov, 26 Nov, 1 Dec, 3 Dec |
| "It must be real physics" | 26 Oct, 29 Oct, 7 Nov, 3 Dec |

What a real board does, in Max's words, which is the yardstick:

- "nose flies up if you don't control it"; "if I push too hard and rail too hard the nose can lift up to 20 to 30
  degrees, but I can lower it with my weight on the mast and load on the fin."
- "I'm pushing almost all my weight on the back footstrap, and controlling the board with the front. If I want, I can
  lift the board up (front up) by loading the fin and pulling up on my front foot."
- "in real life the fin will never lift up the back of the board while the nose is still in the water."
- "In real life closing the sail when planing ... you will be the fastest." (the 13 November meeting)
- The front foot's pull: 150 to 250 N held, about 400 N briefly ("correct."). The back foot above 35 to 40 km/h: "all
  the strength I have."

### The video analysis (25 to 26 November, eight slalom videos; in-repo record in `Documentation/reports/video/`)

| Measured on real boards | Value | The game today |
|---|---|---|
| Wet length (side views, videos 04 and 06) | 0.5 to 0.7 m | 0.95 to 1.1 m flat, 1.2 to 1.6 m in chop |
| Pitch swing in chop (video 04) | 1.5 to 1.9 degrees at about 1.5 Hz | 1.2 to 3.2 degrees |
| The legs' work (body tracker, video 07) | 1.6 to 3.0 cm, the body moving 0.71 of the board | set to match on 26 Nov (0.8 Hz) |
| The rig: raked back / tilted to windward | about 31 / about 24 degrees | 17 / 12 to 24 degrees |
| The pull on the body, sideways | 0.87 of the weight | 0.90: a match |
| Speed | roughly 30 to 35 kn | 12 to 27 % slow in the game's chop, except at 30 kt |

### The tests that were run

| When | What | Result |
|---|---|---|
| 2 to 19 Oct | The strip model of the hull; the first porpoising fights (U1, U2) | Steadied by rules; a finer step was tried once on another bounce and did not help |
| 29 to 31 Oct (PH28) | The hull's "no pull" rule, the push's centre, the straps, the body's reach | The straps' cap set (150 N); wet length stays 0.9 to 1.0 m |
| 7 Nov | The realism audit | Sail twist beyond its data, legs, waves' cost flagged |
| 25 to 27 Nov | The videos; the reality check (1 of 10 strict rows pass); legs, sheet-in, fin up-push | Riding on the tail reaches 0.39 to 0.44 m "but porpoises" |
| 1 Dec | The gamepad: RT is the sheet, LT the weight back | Max: "more sheet in is slower" |
| 3 to 4 Dec, the night | 15 blocks, about 7 000 runs, Max's four recordings | The chain at full sheet; candidate B (the sail's give-back off): Max's chart 80 % falls to 13 %, at the cost of light-wind planing; the wet length "for the control phase" |
| 4 Dec, today | 708 runs: the time step, the rider's pull, Max's chart at a fine step, the three layers together | Section 3 |

### What is not in git (to ask Max for)

His four recordings of 3 December and any A-against-B recordings since; the tab "The sailor's forces" of his private
Claude Doc (the marked side views); the videos' folder; a side photo of his own board at speed (asked since 30 October).

## 3. Today's measurements

All through the game's own `WindsurferSim.step` with the night's probe (`Game/dev/tail_budget.gd`), steady wind, the
autopilot sailing. Gear: default (Max's 115 l with the 8.0), mid (117 l with the 7.4), race (97 l with the 5.7). One
run per case. Folders in `.sim_output/tail_fix/`; the job lists and table scripts in `tools/tail_fix/`.

**3.1 The night's key case reproduced on this PC** (24 kt, default gear, 3 steps per frame): at the autopilot's own
sheet pitch 1.07 degrees, 0.93 m wet, the water's push 0.78 m from the tail; one step of sheet-in: pitch -0.04, 1.20 m
wet; the next: catapult. The night had 1.06, 0.95, 0.80; -0.06, 1.21; catapult. The tools run here.

**3.2 Riding on the tail against the step size** (the stance every earlier test called "porpoising": trim aim 4
degrees, front foot 450 N; flat water, beam reach). The pitch swing in degrees (0.00 is steady):

| Steps per frame | default 18 kt | default 24 kt | mid 18 kt | mid 24 kt | race 24 kt |
|---|---|---|---|---|---|
| 3 (the game) | 8.2, falls | crashed | 0.5 (on 0.89 m) | 4.0, falls | 2.0 (slow) |
| 6 | 0.00 | 1.0 | 0.8 | 1.0 | 5.0, falls |
| 8 | 0.00 | 0.02 | 0.02 | 0.07 | 0.4 |
| 12 | 0.00 | 0.03 | 0.00 | 0.01 | 0.2 |
| 24 | 0.00 | 0.03 | 0.00 | 0.01 | 0.1 |

Steady at 12 steps and beyond (the first four columns agree between 12, 16 and 24 to two decimals): 0.40 to 0.45 m wet,
pitch 2.5 to 3.1 degrees, 16.0 / 17.8 / 16.9 / 18.6 m/s against today's 15.5 / 17.4 / 16.1 / 18.0 (3 to 5 % faster),
the friction 73 to 93 N against 173 to 220 N.

**3.3 The game as it is, against the step size.** The same at every step size: 0.93 to 0.99 m wet, and sheeting in
drops the nose (18 kt default: +0.8, -0.3, -0.9, then -2.5 degrees and a fall at full sheet). So the long wet length
is not itself a rounding error: it is where today's rider rules put the board.

**3.4 The rider's front foot, at 12 steps per frame** (the trim aim left at 2 degrees; mid gear, 18 kt, beam reach):

| Front foot's pull | Wet length | Speed | Sheeting in to full |
|---|---|---|---|
| 150 N (today) | 0.97 m | 15.9 m/s | the nose drops (+0.9 to -0.5 degrees), a fall at full sheet |
| 250 N (Max's held range) | 0.81 m | 16.3 m/s | faster each step (to 17.1 m/s), a fall at full sheet |
| 350 N (between held and brief) | 0.70 m | 16.7 m/s | faster each step (to 17.7 m/s), no fall, the nose stays at +1.3 degrees |

The other four cases say the same (250 N: 0.59 to 0.82 m; 350 N: 0.48 to 0.83 m; with the trim aim raised to 3 degrees
the 350 N rider rides on 0.38 to 0.62 m). At the game's 3 steps the 350 N rider bounces or falls, and on the race gear
even a trim aim of 2 degrees at speed does (pitch swing 4.0 degrees): that is where "150 N" and "1.5 degrees at speed"
came from.

**3.5 In the game's open sea** (16 steps, 18 kt, two wave starts, the 450 N stance): 0.61 to 0.69 m wet (the videos'
0.5 to 0.7), the pitch swinging 1.1 to 1.25 degrees (video 04: 1.5 to 1.9), 5 to 11 % faster than today's game on its
1.38 to 1.46 m. At 24 kt with these sails (too big for that wind by Max's chart) it still falls.

**3.6 Max's chart** (the night's real-world test: on his gear at its wind a real sailor holds full sheet; five gears,
three angles, flat water and three starts in the open sea). "Held" = sailed the whole sheet-in sweep to fully in
without a fall; "own falls" = fell before the sweep, at the autopilot's own sheet.

| | Flat: wet | Flat: speed | Flat: held (of 15) | Flat: own falls | Sea: wet | Sea: held (of 45) | Sea: own falls |
|---|---|---|---|---|---|---|---|
| The game, 3 steps | 1.14 m | 15.7 m/s | 2 | 0 | 1.31 m | 20 | 5 |
| The game, 12 steps | 1.12 m | 15.8 m/s | 4 | 0 | 1.27 m | 21 | 1 |
| 12 steps, front foot 250 N (aim 3) | 0.89 m | 16.9 m/s | 2 | 4 | 1.08 m | 19 | 1 |
| 12 steps, front foot 450 N (aim 4) | 0.60 m | 17.5 m/s | 3 | 3 | 1.06 m | 11 | 6 |
| 12 steps, the night's sail | 1.15 m | 15.3 m/s | **14** | 0 | 1.34 m | **35** | 0 |
| 12 steps, the night's sail, 250 N | **0.85 m** | **16.6 m/s** | **11** | 1 | 1.14 m | 28 | 0 |
| 12 steps, the night's sail, 350 N | 0.72 m | 16.2 m/s | 8 | 0 | 1.15 m | 27 | 1 |

Read: the step and the rider shorten the wet length and add speed but do not stop the falls at full sheet; the sail
stops the falls but does not shorten the wet length; together they do both on flat water up to 23 kt (all 9 cases
held, on 0.79 to 0.95 m). At 25 and 28 kt a stronger rider falls more, not less, and in the sea the simple stronger
rider costs falls (28 held against 35). Those are layer 3's open ends: the rider's sideways hold, and a rider who
reacts to waves instead of holding one fixed pull.

**What this does not prove yet.** One run per case, steady wind, the autopilot's sailing. The step-size check covers
five flat cases and ten in waves, not yet the manoeuvres, the lake or gusts. Which force overshoots is not yet known.
On 19 October a finer step did not cure that day's bounce near the normal trim, so a real bounce may exist next to the
numerical one: phase 1 re-tests it. "The night's sail" here is candidate B's switch, which costs light-wind planing;
it stands in for the sourced sail law that phase 2 has to find. The 350 and 450 N pulls are above what Max holds for
long; the right number is phase 3's work, with his play-test.

## 4. The diagnosis

**Layer 1: the calculation.** The hull alone is the moving body (7.8 kg); the sailor stands on it through the legs,
the rig presses at the mast foot. Riding short on the tail, a centimetre of height changes the water's push by about a
fifth (my arithmetic from Savitsky's lift formula at 2 degrees of trim), so the hull answers in hundredths of a second.
Each force is worked out from where the board was a step ago; at 180 steps a second that is too late, the correction
overshoots and the board bounces. This is a property of how the game adds things up, not of water. It may also be
behind two other open items, which phase 1 checks: the "numerical blow-up" on race gear in waves (the night's question
for Michiel) and the boards whose "physics broke" 13 times in about 130 heats at Sotavento.

**Layer 2: the sail at full sheet.** The night's chain stands: near full sheet in strong wind the sail's force jumps (a
"give-back" read off one wind-tunnel point at 8 m/s and applied at 17 to 20 m/s, where nothing was measured), the
rider cannot hold it, the board rolls to leeward and the heeled, bent fin flicks the tail up. Candidate B removes the
give-back at every wind and pays with light-wind planing; the tunnel's two sails (eased and outhaul-on) suggest the
truth is a matter of the rig's trim. Max's chart is itself a measurement: a racer picks the sail he can just hold
fully sheeted, so at each chart row the sail's force at full sheet is what a rider of his weight holds.

**Layer 3: the rider's hold.** The water's push sits where the whole windsurfer's balance puts it: the sail's drive,
1.5 m up, tips the nose down; the sailor's weight behind the push holds it up. How far back the weight gets is set by
the front foot's pull in its strap. Today that is 150 N, the low end of Max's range, and what the feet cannot hold
(31 to 54 N m in today's runs) is thrown away instead of moving the body. With a real rider's pull the push moves aft,
the wet length shortens, the friction falls by a sixth to a half, the sail needs less drive, and the nose comes up
further: the loop that today runs the wrong way runs the right way. Sideways it is the same story: the feet's hold
against the roll (120 N m) is an estimate, and the heeled hull lifts only 0.3 to 0.6 of the measured value on a short
wet length (NACA TN 4187). The rules that were set to stay under the bounce (the ledger is in PROGRESS.md) are
followers, not causes: each gets re-tested.

**Smaller terms with a source to check:** the air under the nose (21 N m in the game; Max: "the wind and the speed's air
gets under the bent nose and lifts it up"), the sail's force ignoring the mast's rake (an upward part of 100 to 140 N
is missing), the rig's lift at 27 % of the rider's weight against 7 to 24 % in the sources, the rake that holds a
straight course (17 degrees against the videos' 31).

**Why the earlier fixes did not stick.** Each cured a symptom while another layer stayed: a lower trim aim, a weaker
front foot and a rule that stops the rider moving back when the board chatters were sized to the bounce of layer 1;
candidate B fixed layer 2 on a board that layer 3 still held nose-down; riding on the tail fixed layer 3 on a
calculation that could not hold it.

## 5. What "really fixed" means

Measured on a fixed list of cases (Max's five chart rows, the three test gears, 12 to 30 kt, three angles, flat water,
the open sea and the lake), half of which are kept aside and only looked at when a phase ends. The limits below are a
proposal for Michiel and Max to change.

| # | What | The number | Its source |
|---|---|---|---|
| 1 | The answer does not depend on the step | the shipped step within 2 % of a 4 times finer one, on every case and through a tack, a gybe and a wave | arithmetic |
| 2 | Wet length when planing at 25 to 35 kn | 0.5 to 0.8 m flat, 0.5 to 0.9 m in chop | videos 04 and 06; Max, 19 Oct |
| 3 | Left alone at speed the nose rises | easing the rider's forward hold lifts the nose; it never drops by itself | Max, 3 Dec and 30 Oct |
| 4 | Sheeting in toward the best trim | faster at every step, the pitch never below 0.5 degrees, the wet front does not run forward | Max, 13 Nov and 1 Dec |
| 5 | Full sheet on Max's chart gear at its wind | held in 9 of 10 flat cases and 8 of 10 in waves | Max's chart (Q56) |
| 6 | Light wind is not paid for it | 12 kt beam reach and the planing onset within 3 % of today | the night's block 14 |
| 7 | Steady on flat water, lively in chop | pitch swing under 0.3 degrees flat; 1 to 2 degrees in chop | video 04 |
| 8 | Speeds | 30 to 35 kn on the videos' gear in 20 to 30 kt; no gear faster than a real one | Max, Q53 |
| 9 | No broken physics | no NaN and no "put back" board in 200 race-gear runs in waves | the night's T6; Sotavento |
| 10 | The game still runs | 17 boards at 60 frames a second on the release build | rule 7 of the project |
| 11 | Max, on his own screen | old against new with the recorder: "the tail behaves" | the team |

## 6. The plan, phase by phase

Each phase ends with a stop: a short report, the numbers, and a decision for Michiel (and a play-test for Max where it
says so). Every change is a switch that is off by default until Michiel says otherwise, as the night's were.

### Phase 0. Foundations (half a day; no physics change)

1. The branch `physics/tail-fix` (made today from `physics/tail-lift-3dec`, the night's research branch: its switches
   are off, so it is the game Max played on 3 December plus the probe and the recorder). A table of the physics
   changes of 26 to 27 November that sit in this base and still wait for Michiel's OK (the legs at 0.8 Hz, the nose
   lifted in a bounce, the sail's later stall, the sheet stop): each is re-measured in phase 2 or 3 and kept,
   replaced or taken out.
2. The yardstick: one command that runs section 5's cases and prints one table (built on the night's `tools/fin_tail/`
   and today's `tools/tail_fix/`), with the hold-out half kept apart. Today's game recorded as the baseline.
3. Max's recordings in the repo (they are small) and replayed through the probe.
4. **A preview to sail, if you want one before anything is built:** free sailing with one board at 12 steps per frame,
   the night's sail and the front foot at 250 N (three settings, no new physics). It is not the fix (it has B's
   light-wind cost and is too slow for a fleet); it shows Max and Michiel on the screen whether the direction is right.

### Phase 1. The calculation (the base everything else stands on)

1. **Where is the step too coarse?** The yardstick at 3, 6, 12 and 24 steps on every case, the manoeuvres, the lake and
   gusts: a map of what changes with the step and what does not. The 19 October bounce re-tested.
2. **Which force overshoots?** In a copy of the step inside the probe (not in the game), one group of forces at a time
   is worked out at a fine step while the rest stays coarse: the hull's strips, the buoyancy's damper, the legs, the
   force that carries the body with the deck, the water taken along. The group that steadies the board is the one. A
   second, independent check: the small-motion behaviour of one step around the steady state (does a nudge grow?).
3. **The fix at the source.** By what step 2 finds, one of:
   - the stiff force worked out from where the board will be instead of where it was (an "implicit" step: it cannot
     overshoot, at about the cost of one extra hull calculation per step);
   - only the hull and the legs stepped finer inside each step, the sail, the sea and the sailor's rules as now;
   - if neither is enough: more steps for everything, paid for by the C++ physics that was tested on 13 November.
   Rule 7 holds: every AI board gets the same calculation as the player.
4. **The guard.** A validation test that sails the short-wet state and a manoeuvre at the shipped step and at a 4 times
   finer one and fails when they differ by more than 2 %. So this cannot come back unnoticed.
5. The frame cost measured (`tools/fleet_measure.sh`, `tools/thread_bench.sh`); the race-gear blow-up runs repeated.

**Done when:** rows 1, 9 and 10 of section 5 hold. **Stop:** the map, the mechanism in plain words, the fix and its
cost, for Michiel's OK. The game sails the same after this phase; what changes is what it can hold. **If it goes
wrong:** if no cheap form converges, the fine step becomes the reference for the research and the player's board, and
the fleet's cost becomes a decision for the team (fewer steps for boards far away would break rule 7, so it is asked,
not assumed).

**Phase 1: the result (4 December 2026).** It was one term. The reflex with which the feet hold the board level in
roll is a strong damper (600 N m per rad/s, up to the feet's 120 N m). Riding on its tail the hull has 0.59 kg m2 of
roll inertia (measured: 0.35 of its own and the water of the wet part), and a damper that strong, worked out from the
roll rate of the step before, throws it back and forth by up to 1.1 rad/s every step: the fin's tip sways with it, the
fin's force flips, and within four frames the board is out of the water. On the game's usual 0.97 m of wet length the
same sum is just under its limit (1.8 against 2), and the limit is reached at about 0.9 m: the shortest the game ever
rode. That is the floor every attempt to ride shorter ran into. The term is now worked out from the rate the hull will have at the end of the step
(`SimConfig.implicit_damping`, off by default; `WindsurferSim.implicit_spring_damper_nm`; spec 17.15). With it on:

| Flat water, beam reach | Old calculation, 3 steps | Old, 12 steps | New, 3 steps | New, 12 steps |
|---|---|---|---|---|
| The game, default gear 18 kt | 15.51 m/s on 0.95 m | 15.35 on 0.99 | 15.35 on 0.99 | 15.35 on 0.99 |
| The game, race gear 24 kt | 19.29 on 1.01 | 19.76 on 0.87 | 19.77 on 0.87 | 19.75 on 0.87 |
| Tail-riding, default 18 kt | falls (pitch swing 8.2) | 16.02 on 0.44 | 16.03 on 0.44 | 16.02 on 0.44 |
| Tail-riding, mid 24 kt | falls (4.0) | 18.55 on 0.42 | 18.58 on 0.42 | 18.55 on 0.42 |
| Tail-riding, race 24 kt | 11.2 m/s (2.0) | 20.98 on 0.28 | 20.65 on 0.27 | 20.59 on 0.26 |

On the yardstick's 204 cases, 3 against 12 steps: the flat cases that differ by more than 2 % went from 26 of 48 to 10 of
49, and those that end differently (a fall, or full sheet held) from 6 to 1 of 51. What still depends on the step:
starting in 30 kt on a sail too big for it (the nose is under water at 5 to 7 m/s; at 3 to 8 steps the board stays
ploughing, from 12 it gets out: the known "start's nose under", left open), and transients that had not settled in the
yardstick's 25 seconds. No extra steps are needed, so the fleet pays nothing. The checks with the switch on, and the
tests that pin old numbers, are in PROGRESS.md.

### Phase 2. The sail at full sheet

1. The night's chain and its blocks 8 to 15 re-run on the converged calculation (today's 3.6 is the first look).
2. **The sail above the wind tunnel.** Three anchors: the tunnel paper as far as it goes (two trims, up to 8 m/s);
   Max's chart read as a measurement (the force a rider of his weight holds at full sheet, about 0.9 of his weight at
   the boom, at each row's wind and speed); and a search for full-scale or tunnel data above 8 m/s. From them one law
   for the twist with the load, replacing the give-back's guess and the 26 November stall shift. The rig's trim as a
   setup (eased in light wind, flat in strong wind: the night's T7) if the anchors say the two trims differ.
3. The sail's force with the mast's rake (the upward part that is missing today), since it belongs to the same model.

**Done when:** rows 5 (flat) and 6 hold, and no gear is faster than row 8 allows. **Stop:** Michiel's decision on the
sail law and the trim setup; Max plays the game against the new sail in strong and in light wind. **If it goes
wrong:** if no data above 8 m/s exists, the chart anchor stands alone and is labelled as such in the spec.

### Phase 3. The rider's hold (pitch, then roll, then waves)

1. **The moment that is thrown away.** What the straps cannot hold today vanishes. A body that cannot be held moves:
   the hang-back gives way at the sailor's pace. Newton's third law, a test, the spec.
2. **The rider's numbers from sources:** the front foot's held and brief pull (Max: 150 to 250 N, 400 N), how long
   "brief" lasts, how far the body hangs back (the videos' side and drone views re-measured for the hips' place
   against the back strap; the body's reach of 0.57 of its height is Gourlay's). The trim aimed for becomes what the
   rider wants (Max's nose attitude), no longer "0.2 degrees under the bounce".
3. **The rules that dodged the bounce, one at a time** (the ledger in PROGRESS.md): the lower trim aim at speed and its
   fade, the bounce's veto on moving back, the nose lifted in a bounce and its speed fade, the rail's shape, the
   launch rules, the legs. For each: is the board steady without it at the converged step? Then it goes, or it stays
   with a source.
4. **The roll:** the feet's sideways hold from a source (the night found ankle strength; a strap adds a pull); the
   heeled hull's lift on a short wet length against NACA TN 4187 (the existing option with its damping re-anchored:
   roadmap PH31); the fin's upward force when heeled and bent, with the night's strip fin. This is what today's falls
   at 25 to 28 kt ask for.
5. **Waves:** a rider who answers the board (the front foot easing as the nose rises, pulling as it drops) instead of
   one fixed pull, with a human's reaction time; judged on video 04's pitch swing and on the falls in the sea.
6. What an overpowered board really does (Max describes it; the game's fall should look like it).

**Done when:** rows 2, 3, 4, 5 (waves) and 7 hold on the hold-out cases too. **Stop:** Max plays old against new (a
play folder each, the recorder on, the same four launchers as on 3 December). **If it goes wrong:** if the sourced
pull leaves the board on 0.8 to 0.9 m (today's first look says 0.85 m at 250 N), the missing nose-up moment is looked
for in phase 4's terms before any number is raised beyond its source.

**Phases 2 and 3: the result (4 December 2026).** The numbers and the runs are in [PROGRESS.md](PROGRESS.md); in
short:

- **Phase 2 found something else than this plan expected.** The sail is right: the tunnel's own figure shows the
  give-back near the stall for the race trim too, so candidate B would contradict it. What made the chart cases fail
  at full sheet was (a) the measurements themselves, which pressed the chart's 10 m wind straight onto the sail (the
  game applies about 0.87 of it: a quarter less force), and (b) the fin: the one measured flex (a 37 cm fin with
  300 cm2) had been attributed to the game's wider default fin, so every brand's race fin came out half as stiff as
  the fin it is, bent 146 mm and pushed the tail up with 347 N. Fixed at the source (`FinConfig.flex_test_span_m`,
  `flex_test_area_m2`).
- **Phase 3, flat water.** The front foot at Max's 250 N, and a fast board let onto its tail (the aim 3 degrees from
  10.5 m/s; 1.5 in rough water). Section 5's rows on Max's chart, flat water, the hold-out half in brackets:

  | Row | Target | 3 December | Now |
  |---|---|---|---|
  | 1 the step | 3 substeps within 2 % of 12 | no (26 of 48 cases differ) | yes on the guard's cases (10 of 49 still differ: transients, the 30 kt start) |
  | 2 wet length | 0.5 to 0.8 m flat | 1.26 m (1.23) | 0.81 m (0.77); 0.62 at 28 kt, 0.85 at 18 kt |
  | 3 the nose rises when left alone | never drops by itself | pitch -0.19 (-0.83) | +1.75 (+1.58) |
  | 4 sheeting in is faster, pitch never under 0.5 | every step | 65 % of steps, lowest pitch -0.66 | 90 % (97 %), lowest +1.43 (+1.26) |
  | 5 full sheet held | 9 of 10 flat, 8 of 10 in waves | 9 of 15 (6 of 10); waves 32 of 45 | 14 of 15 (9 of 10); waves 28 of 45 (13 of 20) |
  | 6 light wind | within 3 % | - | the sail is unchanged; the board starts to plane at 11.6 kn of its own speed (12.7 before) |
  | 7 steady flat, lively in chop | swing under 0.3 flat | 0.58 | 0.03 |
  | 8 speeds | no gear faster than a real one | at the top of the reports | 2 to 20 % faster still: open |
  | 9 no broken physics | no NaN | none | none |
  | 10 the game still runs | 17 boards at 60 fps | - | no extra steps; not re-measured on a release build |
  | 11 Max, on his own screen | "the tail behaves" | - | not played yet |

- **Phase 3, waves: not fixed, but understood.** In chop the rider is frozen forward by the bounce lock, and above
  it sits the board's roll in the air off a crest. A candidate is built and off (spec 17.17); steps 1 (the moment
  that is thrown away), 4 (the roll) and 6 are not done.

### Phase 4. The remaining terms, each against a source

The air under the nose in ground effect (NASA's tests of low wings near the ground, and one run of the GPU wind tunnel
of 13 November with the board at 2 degrees over the water); the rig's lift share; the rake stop (25 against the
videos' 31); the yaw balance as a cross-check (on the short wet length the game should need about the videos' rake);
row 8's speeds. Each is a small, separate change with its own before and after.

### Phase 5. The controls and the fleet

The autopilot on the new board; the gamepad (LT held fully is "weight back" without limit today: it becomes the trim
the rider asks for, held by the rider's own balance); the AI's speed table re-measured (the trained brains are not
touched); every test that pinned an old number re-pinned with its reason; the spec's sections rewritten where they
describe a rule that is gone.

### Phase 6. Validation and hand-over

All tests and the validation, the three matrices, the reality check, the yardstick with its hold-out half, the frame
budget, a release build for Max and one for Michiel's PC; the report in plain language; the roadmap, the backlog
(E01.S22, E01.S08, E01.S20) and the progress log; Michiel's OK before anything goes to `main`.

## 7. The rules of the work

1. The step first. Nothing is tuned on a board whose answer depends on the step.
2. One change at a time, compared case by case against the same case without it.
3. A number changes only with a source: a measurement, a paper, Max's answer, or a test against measured data. A
   setting that only calms a symptom is a diagnosis, never the fix (Max's rule of 3 December).
4. Half the cases are held out and looked at only when a phase ends.
5. Every rule that is removed or kept is written in the ledger with its test.
6. Every change is a switch, off by default, until Michiel's OK; nothing merges into `main` without the team.
7. What I cannot verify (how it feels on the gamepad) is said, and goes to Max.

## 8. Budget and pacing

Your limits: at most half of each 5-hour window, stop at 85 % of the week. I cannot read those meters from inside this
session (only `/usage` shows them, to you), so the plan paces by a ledger and by checkpoints: see the questions below.
The heavy work is the PC's (8 of 16 threads, as today), which costs no tokens.

| Phase | My own work | Agents | PC time |
|---|---|---|---|
| Today (the dossier, the measurements, this plan) | not metered from inside the session | 3 (0.92 M tokens, exact) | 1.5 hours |
| 0 | small | none | 1 hour |
| 1 | the main effort | 1 Opus reviewer of the calculation change | 6 to 10 hours |
| 2 | medium | 1 Opus for the sail data search | 6 hours |
| 3 | the main effort | 1 Opus for the videos' body positions, if Max shares the frames | 8 hours |
| 4 | medium | 1 Opus on the GPU wind tunnel | 4 hours, GPU |
| 5, 6 | medium | 1 Opus reviewer before the hand-over | 4 hours |

About five to seven working days of sessions, spread so that no window goes over half.

## 9. Questions

**For Michiel**
1. The pacing: do you read `/usage` at each stop, or shall I pace by a fixed rule (section 8)?
2. The go for phases 0 and 1 (no physics change in 0; in 1 a change to how the step is worked out, behind a switch),
   and whether you want the preview of phase 0, step 4.
3. The night's four questions (REPORT.md, "Questions for you") are answered by this plan as: (1) the give-back:
   decided in phase 2 from data, not B or C as they are; (2) the strip fin: phase 3; (3) "the porpoise is physics, the
   rider's control is next": most of it is the step, the rest is phase 3; (4) the sideways hold: phase 3. Do you
   agree with that order?
4. Section 5's limits: are these the right numbers for "fixed"?

**For Max**
5. The recordings, the Doc's tab "The sailor's forces" and, if he has played them, what he felt in A against B.
6. Which rail is lower when "railed a bit" at speed (asked on 3 December).
7. The front foot: how long can he hold 250 N, and is 350 to 400 N something he does for seconds or for a moment?

## 10. Risks

- The fine step may show a real bounce underneath in some states (19 October's). Then phase 3 treats it with the
  rider's reflexes, sourced, on a calculation that is at least exact.
- (Settled on 4 December: the calculation's fix costs nothing; it was one term, not the step size.)
- A board that rides free is faster: the race gear did 40 kn at 24 kt in today's runs. Row 8 guards it, and phase 2's
  sail law is the likely cure, but the AI's speed table, the time trial and the tests that pin speeds all move.
- The AI fleet and the autopilot were trained and tuned on the old board. Phase 5 re-measures; the trained brains may
  sail the new board worse until they are re-judged by the training method.
- Waves are the least certain part: today's simple stronger rider is worse there, not better. Phase 3, step 5 is
  where the plan could need the most time.
- Every earlier session believed its own diagnosis too. This one's first claim is checked three ways before anything
  is built on it (the step map, the group test and the small-motion test of phase 1).
