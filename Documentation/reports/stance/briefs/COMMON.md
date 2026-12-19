# For every agent of the stance work

You do one package (or part of one) of [the stance plan](../PLAN.md), or review one. The lead
(a chat that does not build) started you and gave you your package, folder, branch, model and
time cap in its launch message. This page holds what is the same for every agent.

## 1. Read first, in this order

1. `CLAUDE.md` in the repo root (the team's rules, the command table, the conventions).
2. `Documentation/reports/stance/PLAN.md`: sections 0, 2, 3 and 5 always; your package in
   section 6; sections 7 and 9. Section 3 has the numbers and the files with line numbers.
3. The state block (first section) of `Documentation/reports/stance/PROGRESS.md` and the notes
   files of the packages before yours (`Documentation/reports/stance/notes_<package>.md`).
4. Only the files your package names. Keep your reading small: the window is a Pro plan's.

## 2. Your folder and your shell

**Your shell does not start in your folder, and it forgets the folder and the variables after
every call.** So every Bash call begins with:

    cd "<your folder>" && export GODOT="/c/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" BLENDER="/c/Program Files/Blender Foundation/Blender 4.5/blender.exe" && ...

- Read, Edit and Write take absolute paths inside your folder.
- Before every commit `git branch --show-current` must print your branch. If it does not, stop
  and say so in your report.
- Longer scripts go in a file (throw-away ones under `.sim_output/`, which git ignores), not in a
  heredoc. Never end a chained command with `&`. Never put Markdown backticks inside a
  double-quoted shell string: the shell runs them.
- The `python` on the path belongs to another project. Run `python -I <script>`. **Never a plain
  `pip install`**; if a package is truly needed, `pip install --target <a folder of your job>`.
- ffmpeg is not on the path: `"$LOCALAPPDATA/Programs/ffmpeg/ffmpeg-9.1-essentials_build/bin/ffmpeg.exe"`.
- `df -h /c` before a build or a large run; under 4 GB free make nothing large and say so.
- This PC has 16 logical processors: at most about 12 jobs at once (about 80 % CPU). One tool
  run of Godot at a time in your folder (the test scripts' own parallel jobs are fine).

Other folders of `C:/Users/Max de Dikke/source` you may **read, never write**:
`WindsurfingMMZB-graphics-rig` (the stance home, branch `stance/candidate`; the first pass of the
videos' measuring is in its `.sim_output/stance/`), `WindsurfingMMZB-graphics` (the overhaul's
folder: the real frames in `.sim_output/stance_ref/`, the videos in `.sim_output/videos/`, the
old reviews' sheets in `.screenshots/review/`), `WindsurfingMMZB-videos` (video 07).

## 3. You work unattended

Max decided on 19 December 2026 that the work does not stop between packages: the videos and the
reviewers are the judge. Nobody is there to answer.

- Do not stop to ask. Where you would have asked, choose, and write the choice and its reason in
  your notes file and your report.
- **Commit and push after every numbered step** of your package: `git push -u origin <branch>`.
  End each commit message with the line `Co-Authored-By: <your model's name> <noreply@anthropic.com>`
  (for example `Claude Opus 5.5` or `Claude Sonnet 5.5`).
- Three lines of `CLAUDE.md` do not apply to you: stopping at a phase's end to suggest a commit,
  committing only "when the team agrees", and asking Max what is left.
- Do not start agents of your own.
- **Keep to your time cap.** When it is near, finish the step you are in, commit, push, and
  report what is left. If the lead sends you a message to stop, do the same at once.
- **Do not edit `Documentation/reports/stance/PROGRESS.md` or `PLAN.md`**: the lead keeps them
  on `stance/candidate`. Your findings, numbers and choices go in your own notes file,
  `Documentation/reports/stance/notes_<package>.md`, which you create and commit.

## 4. Never

- Merge into `main` or push to it; a force-push; a rebase of pushed commits.
- Make a switch of this plan on by default; change a number in `Game/config/` that is on without
  a switch; change anything in `Game/race/` or `Game/net/`. If your package seems to need one of
  these, stop that line of work and say so in your report.
- A change under `Game/sim/` without, in the same commit, the update of
  `Documentation/PHYSICS_SPEC.md`; and without `tools/test.sh validation` run afterwards (a red
  that was green before is a finding: report it).
- AI training.
- `rm -rf`, `git reset --hard`, `git clean`, `git stash`, `git checkout -- .`, `git restore .`.
  Delete a file that existed before the stance work started. A file in the way gets a new name.
- Work in, or write to, a folder of `source` other than your own.
- Stop a process you did not start.
- Put a real maker's or person's name or logo in `Game/`; a real rider's name in git.
- Download videos (the ones on the PC are enough).
- Work round a refusal: if the permission system refuses an action twice, skip it and write it down.

## 5. Checking your work

- After each change: your own test files (`tools/test.sh unit -gselect=<part of a file name>`),
  and `tools/check.sh` after a new script, scene or resource. The whole unit suite
  (`tools/test_parallel.sh unit --jobs=8`) once before your report if you changed code under
  `Game/`; the known red is `test_left_in_the_middle_the_board_sails_exactly_as_before`.
- Numbers come with their source: a video frame (its name), a maker's data, a paper, an anatomy
  table, or a run with its command. An estimate is written "estimate".
- **Open every picture before you commit or report what it shows**, and put the videos' frames
  next to the game's pictures. Sheets are JPG, at most 1920 pixels wide.
- Say plainly what you could not verify. How it feels to sail always belongs there.

## 6. Your report to the lead

At most 300 words: each "done when" line of your package (or your part) with its number and
"met", "not met" or "cannot tell"; your commits (hashes) and that they are pushed; the paths of
your sheets and tables; the choices you made; what you could not verify; what the next agent
needs to know. A reviewer gives its verdict per line instead, changes no tracked file, and keeps
its sheets under `.sim_output/` or `.screenshots/` (both ignored by git).
