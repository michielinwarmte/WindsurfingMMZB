# Round 2, track P: why the rig stands too upright (a study, no physics change)

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig`, **branch**
`physics/rig-rake-study-19dec` (already checked out for you, from the lead's head; the physics
there is the same as `main`). **Time: at most about 50 minutes.** No downloads.

Read first: `CLAUDE.md` (the physics track's rules: quality before speed, sources for every
number); [COMMON.md](COMMON.md) sections 2, 3, 7, 8 (use the folder and branch above);
[PLAN_ROUND2.md](../PLAN_ROUND2.md); `research/rig_rake_for_the_team.md` (the facts so far: start
there, do not redo it); `Documentation/backlog/QUESTIONS.md` Q55;
`Documentation/reports/reality_fixes/PROGRESS.md` lines 330 to 360 and
`Documentation/reports/video/PROGRESS.md` lines 110 to 130; the yaw and rake parts of
`Documentation/PHYSICS_SPEC.md`.

## Why this matters

Both independent reviewers of the new graphics named the same thing first: the rig stands about 15
degrees too upright (rake 17 to 18 against 31 in the videos; on the player's controller about 11),
so the boom is about 0.2 m too high at the hands, the sailor cannot stand like the videos, and the
sail shows as an upright sliver. The picture must show what the physics has, so the cure is in the
physics. Michiel's question Q55 (why 17 degrees where real boards hold 31) has no answer yet. Your
job is to bring that answer as far as evidence allows, and say what change would mend it.

## What you may and may not do

- **No tracked file under `Game/sim/`, `Game/config/`, `Game/race/`, `Game/net/` or
  `Game/windsurfer/player_controller.gd` is changed in any commit.** You may add measuring scripts
  under `Game/dev/` and `tools/`, and documents.
- To test a guess you may edit a physics file in your folder for a run, on these terms: save the
  edit as `Documentation/reports/graphics_overhaul/research/rake_trials/<name>.patch`
  (`git diff -- Game/sim > ...`), undo it with `git apply -R <that patch>`, and before every
  commit `git status --short Game/sim Game/config` must print nothing. Prefer existing switches
  and command-line overrides (`--sailor.<field>`, `--pilot.<field>`, the options of
  `Game/dev/run_push.gd`, `tools/matrix.sh`, `tools/video/reality_check.py`) where they do the job.
- No AI training, no long suites. Headless runs only, a few at a time (CPU at most about 80 %).
- Never `git stash`, `git reset`, `git checkout -- .`, `git clean`.

## Your tasks

**P1 What the player sees.** A table: rake, lean and the boom's height above the deck at the
hands, at 12, 18 and 24 kt on a beam reach, for the autopilot and for the player's controllers
sailing hands-off (beginner; advanced if it holds a course; the body on the mouse left centred).
Say which of these is what Max sees when he plays from the round 1 launchers
(`C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics/*.cfg`, read only).

**P2 The turning balance, term by term.** On a steady beam reach at 18 and 24 kt, list every
force that turns the board about the vertical axis: its size, where it acts, its lever and its
moment (the sail through the mast foot, the hands and the feet; the fin; the hull; anything else),
from the game's own numbers. Next to it, the same balance by hand for a real slalom board, with a
source for every size (mast foot to fin, the sail's centre of effort along the mast and behind
it, the fin's and the hull's sideways force, the windward lean). Which term differs, and by how
much?

One guess from the lead to test first. It is an estimate, not a finding: with the rig leaned 24 to
28 degrees to windward, the sail's centre sits about 0.8 m to windward of the board's middle, so
the sail's forward pull turns the board away from the wind; only a sail centre about 0.3 m behind
the fin balances that, and that takes about 30 degrees of rake. Does the game's balance have this
term at its real size, or does the sail's force reach the board somewhere else (the earlier note:
551 of 572 N through the hands and the back-strap foot, about 0 through the mast foot)?

**P3 Trials, as far as the time allows.** For the one or two most likely causes: a run that shows the balanced rake move
toward 31 degrees, and what it costs (speed, wet length, heel, falls in gusts), at 18 and 24 kt,
on two sizes (about 117 l with 7.4, and 97 l with 5.7: the 25 November trial lost 1.4 kn on the
small one). Also re-run that trial's rake-first steering for the player on today's physics if it
is one override away. Keep every trial's command and its patch.

**P4 The page for Max and Michiel:** `Documentation/reports/graphics_overhaul/research/rig_rake_study.md`,
in plain words, at most about 250 lines:

1. The answer to Q55 as far as it is proven, and what is still a guess.
2. The proposed change: which files and numbers, as a switch that is off by default; what it does
   to the rake, the lean and the hands' height; what it costs; what it would break (tests, the AI
   skippers' trained numbers, multiplayer) and what validation it needs (`tools/test.sh validation`,
   the reality check, hold-out runs).
3. What you ruled out.
4. Every number with its run or its source. Estimates labelled "estimate".

Commit and push after P1, after P2 and at the end. If you run short of time, P1 and P2 written
down well are worth more than a rushed P3.

## Your final report (at most 400 words)

The answer in five lines; the proposed change in three; what is proven and what is not; the last
commit (pushed); the two numbers the lead should re-run to check you, with their commands.
