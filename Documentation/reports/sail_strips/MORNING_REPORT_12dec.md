# The strip sail: morning report, 12 December 2026

For Max. Written in the night of 11 to 12 December by the Fable session on `physics/sail-strips`. Every number here has its run and its source in [PLAN.md](PLAN.md), section 11 (the log); this page is the short version and the decisions.

## Where it stands

The strip sail is in the game behind its switch, which is **off**. With the switch off the game is the same to the last digit (checked on the bench, 207 cases, and by the unit tests: 1377 of 1378 pass, the one red is the old `test_feet_press`). Everything is committed on this PC on `physics/sail-strips`. Nothing is pushed, nothing merged, no agents used, nothing installed.

With the switch on, the game is **more like the videos and slower in light wind**, and **its tacks fall** until the helm is adapted. So it is ready for you to sail as an experiment, not ready to become the game's sail.

## How to sail both

From the repo root in Git Bash, in the folder `C:\source\WindsurfingMMZB-sail-strips`:

| What | Command |
|---|---|
| The strip sail on open water | `tools/play_strips.sh` |
| The strip sail without the foot's own drag (decision 1) | `tools/play_strips.sh --foot=0` |
| Today's sail, to compare | `tools/play_strips.sh --old=1` |
| On the lake or at Sotavento, or another wind | `tools/play_strips.sh lake --wind_kt=12` |

Only your own board gets the strip sail; the AI boards keep today's. What to feel for: the pull sits further forward on the boom (where your harness lines hang), the board wants more rake, the ride is calmer in gusts, light wind is slower, and heading up through a tack in 18 kt and more the rider falls.

## What the night measured

Today's sail against the strip sail, the same build, the same runs.

| | Today's sail | Strip sail | The videos or the target |
|---|---|---|---|
| Realism suite: strict rows that pass | 64 of 119 | **90 of 119** | |
| Falls on a straight course in that suite | 20 | **3** | |
| Tail's bottom clear of the water while planing (rides that pass) | 5 of 18 | **17 of 18** | |
| Rig rake on a reach | 10.5 to 11 deg | 18 to 20 deg | 31 +- 5 deg |
| Rig's lean to windward | 11.5 deg | 2.0 deg (worse) | 24 +- 4 deg |
| Beam reach in 12 kt of wind | 24.4 kn | **19.1 kn** (20.6 without the foot's drag) | you: "25 is possible" |
| Beam reach in 18 kt | 29.9 kn | 28.3 kn (30.9) | |
| Beam reach in 24 kt | 33.3 kn | 31.3 kn (34.1) | |
| Speed made good to windward in gusts and waves, 12 / 18 / 24 kt | 4.2 / 7.7 / 9.0 kn | 2.6 / 6.3 / 7.4 kn | |
| Manoeuvres: falls in 27 | 2 | 7 (all four tacks at 18 and 24 kt) | |
| The same with the helm proposal (decision 2) | 2 | 1 | |
| All tests with the switch on | 7 red (known) | 50 red (17 of them by design) | |
| Cost of one sail call | 10.9 microseconds | 58 microseconds (5.3 times) | allowed: 4 times |

## What I found, in plain words

1. **Why light wind is slower.** Three causes, measured on the 12 kt beam reach. (a) The fit put a lot of drag on the sail's foot, taken from a model sail that hangs in open air with its foot open. A sail on a board has its foot at the deck. That is 1.5 of the 5.3 knots. (b) The strip sail's top twists open as the wind over it rises, as real sails do (13 degrees at 12 m/s), so it has less power to give and the pilot holds it at a bigger angle, where it is less efficient. Today's sail does not lose that power: its lift was fitted to the wind tunnel with the tunnel's walls in it (about a tenth too much), and its drag is lower than every measurement we trust. (c) The rake is on its 25 degree stop the whole reach. So today's sail is fast partly for the wrong reasons, and a better-founded sail shows that **the rest of the board carries part of the gap too** (the hull's drag, the rider's wind drag, the stance). That is why the hull is next.
2. **Why the tacks fall.** Not the sail: the helm. The strip sail's pull is 0.4 m further forward than today's (your harness lines and the videos both say forward is right). The player's helm heads up by tilting the rig to leeward as well as raking it, and it was tuned round the old pull. With the new one it runs to its stop in 1.6 s and the rider is pulled over. A helm that heads up with the rake alone was tried beside it (a 10-line patch, not in the game): falls 7 -> 1, but three manoeuvres then do not get through the wind. It is a direction, not a finished helm.
3. **"Closing the gap" is small in the model.** The sea under the sail is worth 8 to 10 % of lift whether the rig is upright or raked 18 degrees back. Raking back gains only about 3 % of efficiency from the sea. What you feel when you close the gap is therefore something else: the foot's own drag (finding 1a) and what the rake does to the stance.
4. **The twist law.** A second way to make the twist (the tunnel's own law plus a soft top) fits the tunnel much better (the miss falls from 2.2 to 0.44 degrees). But carried to the game's strong winds it stops opening, so at 20 m/s the sail heels the board 1.6 times as hard as the spring's sail. The one video we have up there fits the spring better. So I am less sure of it than yesterday.
5. **The cost.** One call of the strip sail costs 58 microseconds against 10.9: 5.3 times, over the 4 times you allowed. In a whole board's tick that is 0.1 ms, 7 %. I found no saving that keeps every digit the same (about 2 microseconds at most). 8 strips would be exactly 4 times but need their own fit.
6. **The fleet, and something about today's sail.** On this laptop a race collapses from 16 boards with **either** sail (3 to 5 fps); that is the slowdown since the sea work of 4 December, not the strip sail. So the "60 fps with 20 boards" check cannot be judged here. On the way I found that today's sail's curve functions make the AI boards wait for each other on the processor's threads (18 times slower on 8 threads; about 5 ms of a 16-board tick). The strip sail does not have that. I made one measuring mistake here and put it right (the log says how).

## The decisions that are yours

Answer with the numbers, as usual. Where I recommend something, nothing is changed until you say.

1. **The foot's own drag** (`strip_foot_drag_kept`). Options: 1 (as fitted, the slowest), 0.5, 0 (none). **I recommend 0, about 60 % sure.** The one sail measured on a board says so; the doubt is that its authors distrust their own drag numbers. Try it: `tools/play_strips.sh --foot=0`.
2. **The helm for the strip sail.** Options: (a) leave the helm, the strip sail's tacks keep falling; (b) build the tried helm behind its own switch (off) and tune it further in the gameplay track; (c) wait until you have sailed it. **I recommend (c) then (b), about 70 % sure** the direction is right. It changes the controls, so I did not build it.
3. **The twist law.** Options: (a) keep the spring; (b) build the law behind its own switch inside the strip sail and measure both in the game. **I recommend (b), but only about 50 % sure it would be kept**, and it is not urgent.
4. **The cost.** Options: (a) accept about five times; (b) 8 strips with their own fit; (c) the strips in C++ (changes every PC's setup). **I recommend (a) for now, about 75 % sure**, and (b) only if the 20-board frame on the other PC says it is needed.
5. **The rake's stop** (25 degrees today). With 36 the stance becomes the videos' (rake 30, lean 19 to 23 degrees) but the board is slower still and falls more. **I recommend leaving it at 25 until the helm is settled, about 70 % sure.**
6. **Today's sail waiting on the threads** (finding 6). A small change to today's sail's code, for Michiel to look at. **I recommend doing it whichever sail the game keeps, about 80 % sure it helps the fleet.** Not built: it touches today's sail.
7. **Does the strip sail stay as an experiment behind its switch?** **I recommend yes.** It should not become the default until decisions 1 to 3 are settled and the light-wind gap is understood; 27 tests would then have to be worked through.

## What I could not check

How it feels to sail. The 20-board frame (this laptop cannot carry it with either sail). Anything above the tunnel's 8 m/s except by one video.

## What I do next

As you said: the hull and the other science topics (`Documentation/reports/science/PLAN.md`), reading and measuring only, nothing changed in the game's physics. The first results go into `Documentation/reports/science/hull.md`.
