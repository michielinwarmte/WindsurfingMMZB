# The stance: progress

The plan: [PLAN.md](PLAN.md). **This file and the plan are kept up to date on the branch
`stance/candidate` only** (home folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig`).
The copy on `graphics/overhaul-18dec` is the state of 19 December 2026 and is not updated.

## State (update after every step)

- **19 December 2026, 14:20: the lead started on the new account** (a chat on Opus 5.5 in the
  home folder). Max granted all of PLAN.md section 9's permissions. **P0 runs now:** branch
  `physics/stance-p0` from `stance/candidate`, in the worktree `-graphics-figure`; first agent
  P0-a (Opus: steps 1 to 3, the switches' home and the tools' options), then P0-b (Sonnet: steps
  4 to 6, the arm gap, the scoreboard, the baseline), then P0-c (Opus: step 7's second pass),
  then the reviewers R-phys and R-pic. Usage at the start: 5-hour window 1 %, week 11 %.
- **Earlier: not started (19 December 2026, 14:15).** The plan was written by the lead of the graphics
  overhaul, checked by an independent reviewer (PLAN.md section 15: three blockers and nine
  smaller points, all answered in the plan) and changed on Max's word that the work does not stop
  between packages for him to test. The branch `stance/candidate` exists (made from
  `graphics/overhaul-18dec`); no package has run; every switch this plan will make does not exist
  yet. The game is `0906d09`.
- **Next:** package **P0** (the switches' home, the tools' missing options, the arm gap, the
  scoreboard, the baseline, the videos' numbers measured again on the frames, the usage
  calibration), in the home folder, by the start prompt of PLAN.md section 14.
- **P0 step 7, first pass, done on the overhaul's account (19 December, 14:05 to 14:35):**
  [videos_stance.md](videos_stance.md), commit `8685219`: 7 usable frames from videos 05, 07 and
  08 (the aim was 12 from 4). Boom at the hands 0.80 to 0.89 m for a 1.75 m sailor; the body's
  hang 61 to 74 degrees from square to the deck; hips 0.96 to 0.98 of a leg out; front elbow 156
  to 175; trunk 0 to 14 degrees. Not to be trusted yet: the lean (one frame), the hips' height on
  video 08. Not read: the lines' place on the boom, the mast foot against the straps. **It
  changes rule 10:** straight up from the deck the hands of a far hung-out sailor are level with
  or above his eyes; "chin to nose" holds along his body (PLAN.md section 3.1's note and rule 10).
- **Nothing is running.** The new account starts P0 at step 1; step 7 needs its second pass.
- **Usage:** the overhaul's account ended the week at about 79 % (its stop is 80 %; the week resets
  Monday 21 December 16:00). Not yet measured on the new account.
- **Disk:** C: 53 GB free (Max freed space on 19 December).

## The scoreboard's history

(One table per package, from `tools/stance/scoreboard.py`, with the command that made it.)

## Reviewers' verdicts

(Under each package: the reviewer, the date, each "done when" line as met, not met or cannot tell.
The builder's next chat pastes the reviewer's reply in here.)

## Decisions

| When | Who | His words, or the decision |
|---|---|---|
| 19 Dec 2026 | Max | The stance plan is for physics and picture together; no gybe; the shoulder, the body's weight and the stance through steering and physics, all fully; for a different Claude account on a Pro plan |
| 19 Dec 2026 | Max | "p1-p6 is all yours. please use video's to verify and know how to stance"; asked what he meant: "there is no stops in between to test for me. you dont stop working." So no package waits for a play-test; the videos and the reviewers are the judge; his decision comes at P6 |
| 19 Dec 2026 | Max | For later: the mast bending under the sailor hanging on the boom, with inertia; the battens as carbon tubes that make the airfoil, so the flapping and the looseness differ (look at the real videos first) |
| 19 Dec 2026 | the plan (Max may overturn at P6) | Every board sails the same candidate; weight is drawn at the size the videos show |
| 19 Dec 2026, 14:20 | Max | Granted all of section 9 at the start: agents one at a time and a wake timer after a window's reset (never the week's); branches, commits and pushes of the stance branches; Godot windows for seconds, Blender headless, runs at up to about 80 % CPU; changes under `Game/sim/` and the player's controller as switches off by default; one play folder per candidate |
| 19 Dec 2026, 14:20 | Max | His start prompt: "nothing new above 80 % of a window" (the plan said 60 %). So: no agent is started above 80 % of a 5-hour window; at 80 % the running agent finishes its step, commits and pushes, and the lead waits for the reset. The week: stop for good at 80 % |

## Numbers from the videos, and Max's own if he gives them

(PLAN.md section 13 and P0 step 7.)

## The ledger

| When | Step | Model | 5-hour window before, after | Week before, after | Result |
|---|---|---|---|---|---|
| 19 Dec 14:15 | the lead starts (reading the plan) | Opus 5.5 | 1 % (resets 19:10) | 11 % (resets Mon 21 Dec 15:00) | `tools/usage_probe.py` works on this account |
| 19 Dec 14:18 | the lead: permissions, the common brief (`briefs/COMMON.md`), P0-a launched | Opus 5.5 | 1 → 4 % | 11 → 12 % | P0-a (Opus, steps 1 to 3) running on `physics/stance-p0` |
