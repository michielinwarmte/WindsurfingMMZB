# The hull and science work on the other PC: progress, written as it happens

Started 12 December 2026 on the desktop PC (Ryzen 5800X3D, 8 cores), after the laptop's restart. This page follows [HANDOVER_12dec.md](HANDOVER_12dec.md). It is written during the work, not at the end, so a session that stops at any moment can be picked up from here.

## State (always the newest; a new session starts here)

- **Branch:** `physics/hull-science`, worktree `C:/Users/Max de Dikke/source/WindsurfingMMZB-hull-science`. The main folder `WindsurfingMMZB` is on `main` with another session's uncommitted work: left alone.
- **In Bash, first:** `export GODOT="/c/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"`
- **Doing now:** step 2 of the handover (the checks of H1 with the switch on): the tests are done, the long runs are going. Beside it: the hull towed in waves and on flat water (a new tool, `Game/dev/hull_tow_waves.gd`), see the log.
- **Next:** the verdict on H1 with all numbers; then hull.md section 10 (the rest of Phase 4).
- **Raw output of the runs:** `.sim_output/otherpc/` (not in git); what matters is copied into the tables below and into [data/hull/](data/hull/).

## The instruction for this session (12 December 2026)

Fetch origin, take `physics/hull-science`, open the handover zip and continue the work. Keep going; stop only when the weekly usage limit is hit; a timer brings the session back after a 5-hour limit. When nothing is left to improve: the autopilot on the new physics. Quality before speed. Document on the fly.

How this is read against the handover's rules (my reading, to be corrected if wrong):

- "Stop where a decision is Max's" becomes: take the recommended option behind a switch that is off by default, write the decision down under "Waiting for a decision", and go on. Nothing the game plays changes without a yes.
- No merge. No agents (the work is done by this session itself). Commit after every step and push this branch as a backup.
- Nothing is installed without asking (see "Waiting for a decision", point 1).

## Waiting for a decision

1. **Two Python packages are missing on this PC: pypdf and PyMuPDF.** They are only needed to read PDFs page by page as pictures (Smiley's TN 2583, whose text copy is garbled; new papers). The text copies from the zip cover the other open papers. Not installed; say "install" and the rest of the reading (hull.md section 10, point 2) can be done in full.
2. The strip sail's seven decisions and the hull's five points (H1 to H5): unchanged, see the handover's section 4. H1's missing checks are being run now.

## Log

### 12 December, 11:40 to 12:00: set-up

- `git fetch --all --prune`; the new branches arrived (`physics/hull-science` 3085acf holds sail-strips, science-shelf, tail-fix, tail-fix-swell, sotavento-swell, broadcast/on-sotavento, reality-fixes and gamepad; only `graphics/water-look` is not in it).
- Worktree made beside the main folder. Git LFS files present (170).
- The zip `WindsurfingMMZB-handover-12dec2026.zip` unpacked into its own folder `source/WindsurfingMMZB-handover-12dec2026/` and copied to the places the handover names: the seven subscription papers into `Documentation/Science/` (git ignores them by name: `git status` stays clean, checked), the open papers into `.sim_output/science_pdfs/`, the text copies into `.sim_output/science_text/`, the night's measurements into `.sim_output/hull/`.
- `tools/check.sh`: 600 files, 0 failed (56 s, with the first import).
- pypdf and PyMuPDF are not on this PC (numpy and Pillow are).
- A recurring timer is set in the session (every hour at :17; it only fires when the session is idle) with the instruction to continue from this page's State block.

### Step 1: the baseline on this PC, every switch off

**The unit suite** (`tools/test_parallel.sh unit --jobs=8`, 2.7 minutes): 1384 tests, 1383 pass, 1 red. The red one is `test_feet_press` (54 lines of pinned numbers of the 18 kt beam reach and the 24 kt broad reach), the same known red as on the laptop, with the same count. So this PC starts from the same place.

**The validation** (`tools/test_parallel.sh validation --jobs=6`, 6.6 minutes): 50 tests, 43 pass, 6 red. The six are the reds the documents already list, nothing new:

| Test file | Red tests | What they say (first line) |
|---|---|---|
| `test_polar_sweep` | 3 | the speeds against the real-world bands (close reach 8.95 m/s against 7.72 +- 15 %; top speed 15.09 m/s against 11.3 +- 15 %), and the planing onset at 11.7 kn against 8 to 10 (the one that is red on purpose) |
| `test_living_skipper_fleet` | 2 | the fleet's start on T1 (one board late) and on the lake (the old fleet-start check against the method-trained AI) |
| `test_push_warning` | 1 | the pushed board no longer catapults on the 24 kt reach, so the warning it tests for never comes |

So the baseline of this PC, every switch off: **7 reds in 1434 tests** (1 unit + 6 validation), the same seven the sail-strips log names. Anything judged below is judged against these.

**For the checks with the switch on, a frozen copy.** `.sim_output/otherpc/h1on/` holds a copy of `Game/` and `tools/` in which one line differs: `friction_on_wet_width` is `true` by default in `sim/config/board_config.gd` (checked with a checksum of every file: that file is the only difference). Every test, the matrix, the reality check and the realism suite can then run "on" from that copy while the working folder stays as committed.

### Step 2: the checks of H1 (the friction on the wet width), the switch on

**Reviewed the change first, line by line** (`git diff e1bcb55 3085acf -- Game/sim`): 27 lines in `hull_model.gd` and the switch in `board_config.gd`. Off, the new function is never called. On, the friction's area is summed over the same 12 strips and the same wet widths (`_wet_width`) the planing lift has used since F23, so lift and friction now agree on which part of the bottom is wet. The still-water grid's area stays the lower limit, as before. Nothing else reads the switch. No objection.

**All tests with the switch on** (the copy, `tools/test_parallel.py --suite=all --jobs=6`, 11.9 minutes): 1434 tests, 1421 pass, 11 red.

- 4 of the 11 are not the switch: `test_sail_strips` looks for its reference files in `Documentation/`, which the copy did not have. With that folder copied in, the file passes 18 of 18.
- The other 7 are the baseline's seven. **No test turns red because of the switch.**
- Inside the known-red speed test the numbers move, all one way: faster. The 15 kt polar of `test_polar_sweep` (the game's speed against the test's real-world band):

| Course (true wind angle) | Off | On | The test's band |
|---|---|---|---|
| 60 | 8.95 m/s | 9.18 | 7.72 +- 15 % |
| 75 | 11.60 | 12.32 | 9.26 +- 15 % |
| 90 | 13.54 | 13.94 | 10.26 +- 15 % |
| 105 | 14.56 | 15.07 | 11.03 +- 15 % |
| 120 | 15.09 | 15.56 | 11.34 +- 15 % |
| 135 | 7.64 | 7.63 | 10.80 +- 20 % |
| top speed | 15.09 (54.3 km/h) | 15.56 (56.0 km/h) | 11.3 +- 15 % |
| planing onset | 11.7 kn | 11.7 kn | 8 to 10 kn |

  This is the point against H1 that the laptop could not see: the game already sails 16 to 33 % faster than this test's bands on every course from 60 to 120 degrees, and the switch adds another 2.5 to 6 %. The correction itself is sourced (a tank measurement); the bands are not set from it. But it moves a known gap the wrong way, so it does not go on by itself: see the recommendation at the end of this step.

**The 120 s reach, the manoeuvre matrix, the reality check, the realism suite, off and on side by side:** running (`tools/h1_checks.sh`, started 11:59; output in `.sim_output/otherpc/h1/`).
