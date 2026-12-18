# For every track agent of the graphics overhaul

You build one track of the overhaul described in [PLAN.md](../PLAN.md). This page holds what is the
same for every track; your wave's own brief is next to it.

## 1. Read first, in this order

1. `CLAUDE.md` in the repo root (the team's rules, the command table, the conventions).
2. `Documentation/reports/graphics_overhaul/PLAN.md`, all of it. Sections 3 (rules), 8 (what is
   never done) and 9 (working unattended) bind you. Section 4 has your tasks and their "done when".
3. `Documentation/reports/graphics_overhaul/baseline.md` (what runs on this PC and how).
4. `Documentation/reports/graphics_overhaul/research/sim_inventory.md` (which physics fields exist,
   with file and line) and the other notes in `research/` that touch your tasks.
5. Your wave's brief.

## 2. Your folder and your shell

| Track | Folder | Branch |
|---|---|---|
| R, the rig | `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig` | `graphics/rig` |
| B, the body | `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-body` | `graphics/sailor-model` |
| F, the figure | `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-figure` | `graphics/sailor-figure` |

**Your shell does not start in your folder, and it forgets the folder after every call.** So:

- Every Bash call begins with
  `cd "/c/Users/Max de Dikke/source/WindsurfingMMZB-graphics-<yours>" && export GODOT="/c/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" BLENDER="/c/Program Files/Blender Foundation/Blender 4.5/blender.exe" && `
- Read, Edit and Write take absolute paths inside your folder.
- Before every commit `git branch --show-current` must print your branch. If it does not, stop
  and say so in your report.
- Longer scripts go in a file (under `.sim_output/` when they are throw-away), not in a heredoc.
  Never end a chained command with `&`.

The lead's folder `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics` may be read (newer
research notes land in its `Documentation/reports/graphics_overhaul/research/`), never written.

## 3. You work unattended

The team decided this on 18 December 2026 (PLAN sections 1 and 8). Nobody is there to answer.

- Do not stop to ask, and do not wait for approval. Where you would have asked, choose, and write
  the choice and its reason in your notes file and your report.
- Commit small steps with clear messages and push after each: `git push -u origin <your branch>`.
  End each commit message with the line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`
  (or your own model's name).
- Three lines of CLAUDE.md do not apply to you: stopping at a phase's end to suggest a commit,
  committing only "when the team agrees", and asking Max what is left.
- Do not start agents of your own.

## 4. Never

- Change anything under `Game/sim/`, `Game/race/`, `Game/net/`, `Game/maps/`, or a physics number
  in `Game/config/`. A physics field you miss goes in `physics_requests_<track>.md`; draw the best
  you can from what exists.
- Touch a file another track owns (PLAN section 4, the "Owns" lines).
- `rm -rf`, `git reset`, `git clean`, `git stash`, `git checkout -- .`, `git restore .`, a
  force-push, a rebase. Delete a file that existed before you started. A file in the way gets a
  new name next to it.
- Work in, or write to, any other folder of `C:/Users/Max de Dikke/source`. Two may be read:
  `WindsurfingMMZB-videos` and `WindsurfingMMZB-play-18dec2026-realism`.
- Merge into `main` or push to it. Stop a process you did not start.
- Put a real maker's or person's name or logo in `Game/`.
- Work round a refusal: if the permission system refuses an action twice, skip it and write it down.

## 5. Checking your work

- After each change: your own test files only (`tools/test.sh unit -gselect=<part of the file's name>`)
  and `tools/check.sh` after a new script, scene, shader or resource. Do **not** run the whole
  suite; the joiner does that once per wave.
- A look: `tools/screenshot.sh ...` or your dev view (a window opens for seconds), then open the
  PNG with the Read tool before you say anything about how it looks. Pass your own settings file
  with `--settings=` (rule 13). If `tools/graphics/capture.sh` exists in your folder, use it for
  before and after pictures (`tools/graphics/README.md`); if not, use the dev views directly.
- Numbers before pictures (rule 12): a getter and a test for every mapping, on both tacks, and the
  range of every drawn quantity in real sailing.
- The Godot 4.7 API: `tools/api_docs.sh` once, then grep `.godot_api/doc/classes/<Class>.xml`. Do
  not guess a method's name.

## 6. Three files you keep, in `Documentation/reports/graphics_overhaul/`

- `notes_<track>.md`: done, next, failed, choices made. Updated at every commit, so that a stopped
  run can be picked up by someone else.
- `sources_<track>.md`: one row per mapping: what is drawn, the physics field, the formula, where
  its numbers come from. An estimate is labelled "estimate".
- `physics_requests_<track>.md`: what the physics would need to offer for a better picture.

(`<track>` is `rig`, `body` or `figure`.)

## 7. The code

Static types everywhere; plain names; short functions; comments that say the physics or the reason;
numbers that tune the look as named constants with their source; the units in the names. No clever
tricks: the team reads this code.

## 8. Time

Plan for about 60 to 90 minutes of work. Take the tasks in the order of your brief; finish and
commit one before starting the next. If a message from the lead tells you to wrap up, commit what
works, update the notes file and report within five minutes. If you finish early, do not invent
work outside your brief: report.

## 9. Your final report (at most 400 words)

- Per task ID: what is in the game now, and its "done when" as met or not met, with the number.
- The last commit's id and that it is pushed.
- The paths of the 4 to 8 pictures most worth the lead's look.
- What you could not verify (how it looks in motion on a person's screen always belongs here).
- What you left for the next wave, and anything you skipped because it was refused.
