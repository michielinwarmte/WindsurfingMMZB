# The hull and science work on the other PC: progress, written as it happens

Started 12 December 2026 on the desktop PC (Ryzen 5800X3D, 8 cores), after the laptop's restart. This page follows [HANDOVER_12dec.md](HANDOVER_12dec.md). It is written during the work, not at the end, so a session that stops at any moment can be picked up from here.

## State (always the newest; a new session starts here)

- **Branch:** `physics/hull-science`, worktree `C:/Users/Max de Dikke/source/WindsurfingMMZB-hull-science`. The main folder `WindsurfingMMZB` is on `main` with another session's uncommitted work: left alone.
- **In Bash, first:** `export GODOT="/c/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe"`
- **Branch now:** `physics/realism-on` (from `physics/hull-science` e4f559c; pushed, not merged): H6 and F2 on (Max, 13 December 2026). `physics/hull-science` stays as it was (every switch off).
- **Doing now (13 December 2026, evening, Opus 5.5; step 9 below):** NEXT_PLAN.md. Steps 1, 2 (2a to 2f) and 5's S2 done and pushed; step 3 (the reds the switch-on gives the AI) under way; the AI's starts on the new physics (3e) and the bounce limit's tow (4.1) run in the chain `s2e_rest` (`.sim_output/otherpc/realism_on/`); then step 4 (the trim under the bounce limit, behind a switch, off) and step 5's S1. A frozen copy of the old physics for replays is in `.sim_output/otherpc/off_copy/` (README there). Runs: at most 12 jobs on 0x55FF, nothing beside a measuring run (step 9's step 1).
- **Earlier (12 December):** F26 (the buoyancy's pull aft behind a dry tail, `BoardConfig.dry_transom_drag`) was built, **off**, and written up (hull.md section 15, the spec's F26, step 4 below).
- **Next (13 December 2026):** [NEXT_PLAN.md](NEXT_PLAN.md), after Max's decisions: H6 and F2 on together (step 2), the AI's steering on the new physics (step 3), the trim under the bounce limit (step 4), S2 then S1 on the videos (step 5). Earlier text: the science plan is done; what waits for Max is in [FOR_MAX.md](FOR_MAX.md) (and Q70 to Q74 in the backlog's QUESTIONS.md). The next work needs no decision: the autopilot on the new physics, first lead: keep the trim under the hull's own bounce limit (hull.md section 12, the fit `7.3 x (x / 0.32)^1.75` degrees) and hold it over short waves (section 6's end). Read first: `_running_trim_target_deg` in `Game/sim/windsurfer_sim.gd` and the spec's F22 rows (a trim target from Savitsky's chart was tried on 19 October and reverted because the chart is far too low above 20 kn; the game's own limit is the number to try instead). Behind a switch, off; measured before and after.
- **Done so far here:** step 1 (baseline), step 2 (H1's checks: verdict, leave off for now), hull.md sections 11 (towed through waves), 12 (the flat-water bounce), 13 (planing onset, wind rising and falling), 14 (Hewitt), 4f, and Radojčić's tank series (section 15); F26 and its checks (step 4); Phase 2, the sailor (step 5); Phase 3, pumping (step 6); Phase 5, the fin (step 7); Phase 6, the wrap-up (step 8).
- **Raw output of the runs:** `.sim_output/otherpc/` (not in git); what matters is copied into the tables below and into [data/hull/](data/hull/).

## The instruction for this session (12 December 2026)

Fetch origin, take `physics/hull-science`, open the handover zip and continue the work. Keep going; stop only when the weekly usage limit is hit; a timer brings the session back after a 5-hour limit. When nothing is left to improve: the autopilot on the new physics. Quality before speed. Document on the fly.

How this is read against the handover's rules (my reading, to be corrected if wrong):

- "Stop where a decision is Max's" becomes: take the recommended option behind a switch that is off by default, write the decision down under "Waiting for a decision", and go on. Nothing the game plays changes without a yes.
- No merge. No agents (the work is done by this session itself). Commit after every step and push this branch as a backup.
- Nothing is installed without asking (see "Waiting for a decision", point 1).

## Waiting for a decision

1. ~~Two Python packages are missing on this PC (pypdf and PyMuPDF).~~ **No longer needed for reading** (12 December): `pdftotext` ships with Git on this PC (the text), and Windows' own PDF reader renders pages to pictures through [tools/pdf_page_png.ps1](tools/pdf_page_png.ps1) (figures, scanned pages). Nothing was installed. Only the helpers that trace a figure's curves out of a PDF (PyMuPDF's drawings) still need the package; say "install" if such a trace is wanted.
2. The strip sail's seven decisions and the hull's points H2, H4, H5: unchanged, see the handover's section 4.
3. **H1 (the friction on the wet width): the checks have run; my recommendation is now "leave it off for the moment"** (it was "turn it on"). Reasons and numbers: hull.md, the end of section 6, and step 2 below. Nothing to do unless you disagree.
4. **Answered by Max on 13 December 2026** (Q70 to Q72; FOR_MAX.md section 1; (Corrected 13 December 2026: the game's runs here use the sim's default gear, the 8.0 m2 sail and an 85 kg sailor (`config/sail_default.tres`, `config/sailor_default.tres`), not the 6.5 m2 and 75 kg written before. The power for the weight is close (0.094 against 0.087 m2 per kg), so Max's answers fit both.)): the 9.7 kt onset is about right, the band down to 6.5 kt is ok, a real board does not rock by itself on flat water (so the autopilot should trim the close reach's rocking away). Kept below for the record. **Three questions about real sailing, for Max** (they decide H3 and one autopilot target):
   - On flat water with a 6.5 and about 75 kg, without pumping: at what wind do you get planing on a beam reach? Once planing, how far can the wind drop before you fall off the plane? Does a board hold 9 to 10 kn in 7 kt of wind? (The game: gets going at 9.7 kt, then stays fast down to 6.5 kt. hull.md section 13.)
   - Does a real slalom board ever rock by itself (nose up and down, about once a second) on flat water while it gets going or on a close reach? (The game's does, a little, on the close reach. hull.md section 12.)

5. **New, 12 December: H6, the buoyancy's pull aft behind a dry tail** (`dry_transom_drag`, built, off; hull.md section 15). Between 6 and 12 kn the game's hull has about half the drag of tank-tested planing hulls; with the switch on it has 63 to 85 %, the flat plate is within 12 % of Savitsky's tank at 8 kn (31 % today), and the board needs 10.4 kt of wind to get going (9.8 today). It makes the late planing (PH16) and the weak light wind (PH26) a little worse by itself. On a short sea in 25 kt and more the board is also off the plane more with it (7 points of the ride; falls unchanged). My recommendation: it belongs in the game (70 % sure), switched on together with the work on light-wind power (the sail in light wind, pumping), not before. Your answers to the questions of point 4 would settle how soon.

6. **New, 12 December: S1, the sailor hangs further out than a body can** ([sailor.md](sailor.md), sections 3 to 5 and 8). A 1.75 m body holding the boom reaches 0.70 m out from its feet at the rig lean the game has; the game's sailor hangs 0.77 to 0.83 m out on its beam reaches and 0.86 m at a full hike (8 to 17 % more righting moment). Bounded by the body, nine flat-water reaches change by -1.1 to +1.2 kn and the harness line carries 4 to 14 % less. Not built in (it changes the rider). My recommendation: take it into the next round of work on the rider, with the full checks before and after.
7. **New, 12 December: S2, the reality check's number for the hang is too big** (sailor.md section 4). The row `com_out` uses 1.03 m from video 07; that reading scales the picture by the trunk, which the picture shortens (the legs come out 1.2 to 1.5 m long). Rebuilt from a body's real lengths the video gives 0.69 m, the same as the body model. My recommendation: someone looks at the four frames again on the PC that has the videos (they are not on this one), reads one known length, and then the row goes to about 0.69 m, give or take 0.10. The harness force from the same video (9.2 N/kg) does not depend on the scale and stands.
8. **New, 12 December: P1, a pump model** ([pumping.md](pumping.md), section 9). The game has no pump and its sail cannot make one: it does not feel its own motion, and the measured gain of a pumped wing (1.6 times the lift at 15 degrees, 2.8 times at 30) is a flow no standing sail has. Proposed: three parts behind a switch that is off (the rig's own motion in the sail's wind, a "no stall while pumped" lift from the tunnel's numbers, the sailor's power as the limit: about 200 W sustained, an estimate). Nothing is built in the game; the pump is a new control. My recommendation: build it with E01.S09 and E07.S06, after your two answers below.
9. **Answered by Max on 13 December 2026** (Q73, Q74): "10 knots" with the 8.0 (still open: without or with pumping?); how a fin board is pumped is "one big session in itself", so P1 waits for that session. Kept below for the record. **Two more questions about real sailing, for Max** (pumping.md section 9):
   - With the 8.0 on the slalom board: in how little wind do you get planing without pumping, and in how little with? How long do you pump to get there? (The game: a quarter more sail lift buys 1 kt of wind at the planing onset; from rest it takes 10 to 18 s.)
   - How do you pump a fin board onto the plane: the rig pulled to windward and back, the boom pulled in and let out, or both, and about how many a second?
10. **New, 12 December: F2, the fin's two settings that belong together** ([fin.md](fin.md), section 9). The game takes the hull as a perfect mirror for the fin (`end_plate_factor` 2.0); the one tank test of fins under a real board's tail measured 21 to 44 % less lift per degree than that, and CFD 11 % less. The fin's drag has a flat-plate part at every slip angle that belongs to a stalled fin only (the audit's switch `cd_plate_post_stall`, off; E01.S19 T2). The two cancel: with the mirror at 1.0 and the switch on, all nine reaches are within 0.2 kn of today and the fin's drag within 3 N; the board crabs 0.2 to 0.9 degrees more. The switch alone makes the fin better than any measured one. Nothing is changed; both are settings that exist. My recommendation: take the pair together with the next work on the AI's steering, never the switch alone. **Checked (step 8):** speeds and turns the same; three new reds that pin the old settings and one real one (the two-board race's start); the AI's starts within chance both alone and in company.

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

**The 120 s reach, the manoeuvre matrix, the reality check, the realism suite, off and on side by side** (`tools/h1_checks.sh`, 20.5 minutes; raw output in `.sim_output/otherpc/h1/`, the reach and matrix tables copied to [data/hull/](data/hull/)).

*The reach check, 120 s per case, means over the last 30 s* (flat water, steady wind; this is the run the laptop died in):

| Wind, course | Speed off to on | Friction off to on | Pitch's swing off to on |
|---|---|---|---|
| 12 kt, 60 | 13.4 to 13.5 kn | 64 to 62 N | 0.00 to 0.00 deg |
| 12 kt, 100 | 24.7 to 25.2 | 91 to 81 | 0.23 to 0.00 |
| 12 kt, 135 | 11.2 to 11.1 | 56 to 56 | 0.00 to 0.00 |
| 18 kt, 60 | 20.1 to 21.3 | 102 to 78 | 0.33 to 0.00 |
| 18 kt, 100 | 30.1 to 31.0 | 129 to 113 | 0.08 to 0.02 |
| 18 kt, 135 | 32.1 to 33.0 | 153 to 140 | 0.08 to 0.02 |
| 24 kt, 60 | 21.2 to 22.7 | 105 to 77 | 0.44 to 0.22 |
| 24 kt, 100 | 33.3 to 34.5 | 161 to 138 | 0.03 to 0.05 |
| 24 kt, 135 | 37.4 to 38.6 | 211 to 190 | 0.04 to 0.07 |

  - **The laptop's one slower case is settled:** the 18 kt broad reach, given the time to get onto the plane, is 32.1 kn off and 33.0 kn on. The 19.8 against 19.5 kn of the 40 s run was a snapshot of the board still accelerating, as hull.md guessed.
  - Every planing case is 0.5 to 1.5 kn faster with the switch on, 2 to 7 %. Nobody fell either way.
  - A side effect nobody asked for, and a good one: on the close reaches the board's small steady bounce on flat water (0.33 and 0.44 degrees of swing) goes to 0.00 and 0.22.

*The manoeuvre matrix* (27 cases: tacks, gybes, runs, irons, straights at 12, 18, 24 kt): the same verdicts off and on. Both have the same two falls (the two 24 kt gybes tip over at 26.8 and 28.0 s, to the tenth of a second the same moment); no manoeuvre is left unfinished either way.

*The reality check* (`tools/video/reality_check.py`): 3 of 10 strict rows pass, off and on, the same three (the wet length twice, the heel). No verdict changes. Two indicative speed rows move the other way than on flat water: the 62 cm board on the open water's waves, 27.7 to 24.8 kn at 24 kt and 30.6 to 24.9 kn at 30 kt. That needs the next table before anything is said about it.

*The realism suite* (`tools/realism.sh`, 18 straight rides and 11 press rides, three starts each): strict rows 64 of 119 off, 65 on; all rows 129 of 284 off, 128 on. Off's 64 is the number the sail-strips log has for today's sail, so this PC measures the same. But the falls on the straight rides move:

| Ride | Falls in 3 starts, off | on |
|---|---|---|
| Flat water, 30 kt, race gear | 2 | 0 |
| Open water's waves, 35 kt, race gear | 3 | 1 |
| Sotavento, 20 kt, out, the 117 l | 0 | 1 |
| Sotavento, 25 kt, out | 0 | 3 |
| Sotavento, 28 kt, out | 2 | 2 |
| Sotavento, 28 kt, in | 3 | 5 |
| Sotavento, 35 kt, out | 2 | 3 |
| Sotavento, 35 kt, in | 8 | 7 |
| Sotavento, 20 kt, out, default gear | 0 | 2 |
| All 18 straight rides | 20 | 24 |

  Fewer falls on flat water and the open water's waves (5 to 1), more on Sotavento's sea (15 to 23), where three rides that were clean now have falls. Three starts per ride is too few to tell a real effect from chance: a ride over waves is chaotic, and any change of the drag changes which wave the board meets when. **So the same ten rides are being run again from nine starts each, off and on** (`--starts=0,...,8`; started 12:24). The verdict on H1 waits for that.

**The nine-start result (12 December, about 14:30).** Table and tool: [data/hull/realism_9starts_friction_switch_off_vs_on.txt](data/hull/realism_9starts_friction_switch_off_vs_on.txt), [tools/compare_realism_runs.py](tools/compare_realism_runs.py). Falls, off then on, one digit per start:

| Ride | Off | On | Fresh starts (3 to 8), off to on |
|---|---|---|---|
| Flat water, 30 kt | 101100110 = 5 | 000010100 = 2 | 3 to 2 |
| Open water's waves, 35 kt | 111121211 = 11 | 001201121 = 8 | 8 to 7 |
| Sotavento 20 kt out, 117 l | 000000000 = 0 | 100110001 = 4 | 0 to 3 |
| Sotavento 20 kt in, 117 l | 000000000 = 0 | 000021000 = 3 | 0 to 3 |
| Sotavento 25 kt out | 000110021 = 5 | 111212113 = 13 | 5 to 10 |
| Sotavento 20 kt out, default gear | 000010010 = 2 | 101000000 = 2 | 2 to 0 |
| Sotavento 28 kt out | 101001312 = 9 | 020002111 = 7 | 7 to 5 |
| Sotavento 28 kt in | 021102000 = 6 | 122220300 = 12 | 3 to 7 |
| Sotavento 35 kt out | 011220131 = 11 | 012130100 = 8 | 9 to 5 |
| Sotavento 35 kt in | 314132321 = 20 | 313322232 = 21 | 12 to 14 |
| All | 69 | 80 | 49 to 56 |

The first three starts are the same rides as the earlier run (the suite repeats exactly), so only starts 3 to 8 are a fair test of what the earlier run pointed at.

- All 90 rides: 69 to 80 falls, inside chance (30 rides with more, 22 with fewer; p = 0.33).
- Sotavento at 20 to 25 kt, fresh starts: 7 to 16 (9 rides with more, 3 with fewer; p = 0.15; about two standard errors). Likely real, not shown.
- Sotavento at 28 to 35 kt, fresh starts: 31 to 31. Flat and open water, fresh: 11 to 9.
- Firm, over the 72 Sotavento rides: 5.3 points less of the ride on the plane (give or take 1.6) and 0.7 kn less mean speed (give or take 0.4), although the friction is lower in every ride. While planing the board is slower in 7 of the 8 rides and its pitch swings more in 6 of the 8.
- How the falls happen was read from the traces of the 20 to 25 kt rides: the same kind off and on (in the air over a crest, the board heels 25 to 45 degrees, the sailor goes off to leeward).

**The reality check's two "slower" speed rows** (the 62 cm board on the open water's waves: 27.7 to 24.8 and 30.6 to 24.9 kn) are not a slower board: nobody falls, and the means over the last 20 s are 26.0 to 26.2 and 28.9 to 28.2 kn. The check reads a 10 s median, and with the switch on that window happens to hold a slow stretch between waves.

**Verdict on H1: leave it off for now (about 75 % sure).** It is a correct, sourced correction and breaks nothing, but today it would make flat water faster where the game is already 16 to 33 % above the validation's bands, and the short sea slower and probably rougher. Turn it on together with the answer to the low drag at 8 to 12 kn (H3) and with a pilot that holds the trim over short waves, and run these checks again then. Written into hull.md section 6 (end) and section 9.

### Step 3: the rest of Phase 4 (hull.md section 10)

- **4f (where the water's push acts), against Tuck and Dixon:** hull.md section 7. As a flat plate the game puts the push where Savitsky measured it, to 0.01 of the wet length at every speed; the default board is 0.02 to 0.05 further aft up to 20 kn. No change proposed; closed. Tool: [tools/push_centre_by_speed.py](tools/push_centre_by_speed.py).
- **The planing onset with the wind rising and falling:** a new mode of the reach tool, `tools/reach_check.sh --twas=90 --ramp=<low>,<high>,<seconds per knot>[,<hold s>]`. Result (hull.md section 13): between 6.5 and 9.7 kt of wind the game has two steady states. Coming from below the board sails at 3 to 5 kn and jumps onto the plane at 9.7 kt; coming from above it stays fast (9.8 kn at 7 kt, 11.9 at 8, 13.9 at 9) and drops back between 6.5 and 6.0 kt, once its own speed is under about 8.5 kn. Ramps at 30, 60 and 120 s per knot agree within 0.2 kn, so these are steady states. This is the "jump with hysteresis" of Kato (2008), whose calculation puts the start of planing at 9.7 to 10.7 kn for a 65 kg sailor with a 6 m2 sail (the game with that sailor and sail: 9.5 kt). Kato's paper is a calculation of the same kind as the game, not a measurement, so the three questions above go to Max.
- **The existing lever `planing_buoyancy_factor`** (1.0 today, 0.5 is the sourced value, spec F21) moves only the low end of that band: at 0.85 the fast side still lives at 7 kt, at 0.7 it ends between 7 and 8 kt; the jump stays at 9.9 to 10.0 kt and nothing changes from 11 kt up. A lower factor makes the flat-water bounce worse (hull.md section 12), so it is not free.
- `run_reach.gd` no longer prints "flat water" when `--wave` is given.
- **PDFs can be read on this PC after all, with nothing installed**: `pdftotext -layout` (in Git's own folder) for the text, and a new script, [tools/pdf_page_png.ps1](tools/pdf_page_png.ps1), that renders pages to pictures with Windows' own PDF reader. First use: Kato's figure 9. Its corners are now in hull.md section 13: his board jumps onto the plane at 10.3 kn of wind and leaves it at 9.6 kn, a band of 0.7 kn; the game's band is 3.2 kn (6.5 to 9.7), because its board slides on down to 8.5 kn half sunk before it lets go. That strengthens the suspicion about the low drag at 8 to 12 kn (H3); it stays a calculation against a model until Max answers the questions above.
- **Hewitt 2011 read in full** (hull.md section 14): a paddle on a stream skips because the water piled ahead of it lags behind its depth; a lift that follows the depth at once cannot do that. Checked: with the trim held by the carriage (`hull_tow_waves.gd --hold_trim`), the game's plate and board never bounce, at any speed or trim (16 cases). So the game's bounce is only the pitch-and-heave kind of section 12. No change proposed.
- The spec (F22: the model's measured porpoising limit and the onset band; F25: the checks), the main progress log, the science plan's log, ROADMAP PH16, the backlog story E01.S23 and the board are up to date (commit bb484d5).

### Step 4: the drag on the way onto the plane against a tank series, and a missing force (F26)

- **Radojčić 2014 read in full** (the handover's file was a web page; the real PDF came from the link inside it; the appendix with the formulas was read from the page's picture). Its "Simple model" is the mean drag over weight of two families of tank-tested planing hulls, from the speed and the slenderness only. The board is inside the series in everything but the vee. Tool: [tools/radojcic_hump.py](tools/radojcic_hump.py), checked against the paper's figure 11.
- **The game against it** (the default board towed with 1010 N): from 7 to 10 kn the game has 50 to 57 % of the tank's drag with the weight 0.75 m ahead of the tail and 36 to 46 % with it at 0.90 m. The tank's drag peaks at 8 kn; the game's has a hollow there.
- **A cause in the physics.** The game's buoyancy pushes straight up at every speed. Behind a tail and rails that run dry, the water's weight reaches the hull only through the bottom, square to it, so on a bottom tilted bow up it also pulls back by the tangent of the slope. Savitsky's method (the game's standard) takes the whole load times that tangent; the game took only the planing lift's part.
- **Built behind a switch, off:** `BoardConfig.dry_transom_drag`, `HullModel._apply_dry_transom_drag` (the kept buoyancy times the depth-weighted slope of the wet bottom, phased in between length Froude numbers 0.4 and 1.0 as F21 is). Four tries were needed to get the slope right: the tail's end face (wrong: the tail is narrow), the aft edge's pressure (1.3 to 1.7 times too much, because the grid's buoyancy is scaled to the board's real volume), the chord's angle (the curved-up nose counts too much), and then the depth-weighted slope, which gives the buoyancy times the tangent of the trim on a flat plate to 0.98 to 1.00.
- **Off is identical:** the reach check's nine lines and the tow tables are the same to the last digit as the committed records.
- **Unit tests:** `test_hull_dry_transom.gd`, 8 tests, all pass.
- **The tow tool had a slip:** `hull_tow.gd` balanced the load against the grid's whole buoyancy also when `planing_buoyancy_factor` was below 1. Fixed. No committed table used a factor below 1; the tables at 1.0 are unchanged. With the switch on, the tow table now has its own column for the pull.
- **The plate against Savitsky** (hull.md section 15's table): today 31, 19, 10 % under at 8, 10, 12 kn; with the pull on 12, 5, 1 % under and up to 1.5 % over from 14 kn. Only with the pull on can the plate have Savitsky's trim and his drag at once (with 0.6 to 0.7 of the buoyancy kept: trim within 0.2 degrees, drag within 2 to 4 %); with the pull off no share does both. That supports the pull independently of the motorboat series.
- **The board against the tank series with the switch on:** 84 to 85 % of the tank's mean from 7 to 10 kn with the weight at 0.75 m, 63 to 71 % at 0.90 m.
- **In the game, switch on** (factor 1.0): the jump onto the plane at 10.4 kt of wind (9.8 today); the fast side ends between 8.0 and 8.5 kt (6.0 to 6.5 today), at a board speed of 7.7 kn (8.5 today); the band is about 2 kt wide (3.2 today; Kato's calculation 0.7). The reach check after 40 s: seven of nine cases within 0.7 kn; the 12 kt broad reach no longer gets over the hump in 40 s (10.8 to 5.0 kn) and the 18 kt broad reach is slower (19.8 to 17.5 kn).
- **Settled, the switch barely shows on a planing board** (120 s reaches): eight of nine cases within 0.5 kn. The broad reach in marginal wind is the case that changes: the wind needed to get over the hump at 135 degrees goes from about 11.1 to 12.1 kt, and just under it the board see-saws (the sailor's step-back rule at the hump speed switches on and off; a matter for the sailor's rule, hull.md section 15).
- **All tests with the switch on** (frozen copy `.sim_output/otherpc/f26on/`): 1442 tests, 1431 pass, 9 red, 2 "not met yet" (off: 1434, 7, 1). Two real new reds: `test_speeds_settle` (the 15 kt polar at 45 degrees, 10.9 % against 10 %) and the AI skipper not finishing T1 in 12 kt in the time allowed. The matrix: the same two falls.
- **Ghadimi 2016 read in full from the PDF** (fetched; the plan's garbled equations checked): its transom function comes in between beam Froude numbers 1 and 2 (4.7 to 9.4 kn for the board; the game's phase is 3.7 to 9.2 kn); its drag leaves out the buoyancy's pull exactly as the game does and is 5 to 26 % under Fridsma's tank below beam Froude 2.5; Fridsma's 10 degree hulls have 0.11 to 0.14 of their weight in drag at the board's 7 to 10 kn (the game 0.06 to 0.09 off, 0.11 to 0.15 on). hull.md section 15.
- **Smiley's two NACA reports read in full** (TN 2583 from its text copy; TN 2453, the landing experiments, fetched from NASA's archive): landing pressures equal planing pressures at the "equivalent planing speed", which is the game's own rule for a hard landing below its hand-set limit; the limit starts at chi = 1, where the measurements end (one landing at 1.27). So H4 stays "leave", now with a measurement behind it (hull.md section 4). **With this the reading list of Phase 4 is done.**
- **The realism suite with the switch on** (run from the frozen copy, so the default is flipped and nothing is passed on the command line: `.sim_output/otherpc/f26on`, `tools/realism.sh --run=f26_on`, then the ten wave rides with `--starts=0,...,8` as `f26_on_9starts`, set beside `h1_off` and `h1_off_9starts`). Falls: 26 and 25 over 87 rides, 69 and 74 over the 90 nine-start rides (0.06 more per ride, give or take 0.11): no difference. Flat water, open water and Sotavento at 20 kt: unchanged. Sotavento at 25 to 35 kt: 7.1 points less time on the plane (give or take 2.8), 1.2 kn slower (give or take 0.5). Table: [data/hull/realism_9starts_dry_transom_off_vs_on.txt](data/hull/realism_9starts_dry_transom_off_vs_on.txt). In hull.md section 15, the spec's F26 and decision 5 above.
- Data: `data/hull/tank_series_radojcic_vs_game.txt`, `plate077_savitsky_by_buoyancy_share.txt`, `tow_default_1010_at*_dry_transom_on.txt`, `onset_ramp_dry_transom_on.txt`, `reach_check_dry_transom_on.txt`.

### Step 5: the science plan's Phase 2, the sailor ([sailor.md](sailor.md))

- **Read:** the foil performance model's sailor (Hou et al. 2024, section 2.1.3 and figures 6 and 7; text and pages only in `.sim_output/`, the copy is a subscription one), the body table it uses (de Leva 1996, from the open copy in BMClab's notes), Mok et al. 2023's limit (750 N m, "defined", not measured). Hou's thesis could not be fetched: its server asks for a captcha (a person can download it in a browser).
- **A body model built as a tool:** [tools/sailor_segments.py](tools/sailor_segments.py). Feet in the straps, hands on the boom, the body a chain of segments, every pose tried on a grid; it reports the pose with the centre of mass furthest out. Checked against the paper's chart: the rise with the rig's lean agrees within 0.04 m up to 40 degrees.
- **Result:** for the game's sailor (1.75 m, 85 kg, feet 0.22 m out, boom 1.50 m, rig lean 25 degrees) the centre of mass is at most 0.70 m out from the feet, 0.92 m from the centreline, 768 N m of righting moment. A boom that points to leeward or a short harness line makes it less (0.56 to 0.66 m).
- **The game:** on beam reaches in 14 to 24 kt its sailor sits at a `lean` of 0.90 to 0.96, 0.77 to 0.83 m out from the feet, the rig leaning 22.6 to 24.3 degrees; the full hike is 0.86 m. That is 8 to 14 % more righting moment than the body can make, 17 % at the limit.
- **The video, checked with a second tool:** [tools/video_body_scale.py](tools/video_body_scale.py), on the joints already in `tools/video/sailor_forces.py`. The earlier 1.03 m from the ankle uses the trunk as the ruler; with it the legs are 1.21 to 1.47 m long and the arm up to 0.96 m. Rebuilt from real lengths: 0.69 m (0.67 to 0.71). The harness force from the same frames is a ratio and stays: 9.2 to 9.6 N/kg. The video is not on this PC, so the frames themselves were not looked at again.
- **Measured in the game with the hang bounded** (`--sailor.lean_max_m=0.92 --sailor.lean_height_drop_m=0.315`, nine reaches): speed -1.1 to +1.2 kn, harness 4 to 14 % less on the powered reaches, the 18 and 24 kt close reaches steadier (pitch swing 0.4 to under 0.1 degrees). Not built in.
- **The harness gap to Walls and Gale** (their 415 N; the game 627 N with their sail and rider): the game's board does 28.1 kn where theirs did 18.3. Slowed to 18.2 kn with extra fin drag the game's line carries 541 N. So the board's speed is 40 % of the gap; 30 % is left (the paper's average over whole reaches, the line's angle, the sail). With the default 8.0 the slowing changes nothing (656 N).
- Data: `data/sailor/` (five tables). Decisions 6 and 7 above.

### Step 6: the science plan's Phase 3, pumping ([pumping.md](pumping.md))

- **Read:** Mok, Zhou and Zhang 2026 in full, with figures 8 to 13 by eye (a rigid quarter-scale wing rocked in a tunnel; one elite sailor on the water); Ouadahi 2014 in full (260 W, one athlete, heart rate 135: not his limit); the abstracts of Vogiatzis 2002 and Castagna 2007 and 2008 from PubMed (48 to 56 ml of oxygen per kg per minute while pumping). The university page refuses scripts: left alone.
- **The measured gain:** rocked 6 degrees each way at the best rate (reduced frequency 0.86: about one pump a second in 12 kt of apparent wind on an 8.0) the wing's mean lift is 1.3, 1.6, 2.3 and 2.8 times the standing wing's at 10, 15, 20 and 30 degrees. Read another way: it lies a quarter above the unstalled lift line carried on straight, up to 20 degrees, and on it at 30. The rocking takes the stall away.
- **Which model can make it** ([tools/pump_rocked_wing.py](tools/pump_rocked_wing.py), `data/pumping/rocked_wing_three_models.txt`): strips with the standing wing's force of the moment give less than the standing wing (0.46 against 0.77 at 15 degrees; measured 1.25); a stall that follows late (Oye 1991; lag 3 and 8 half-chords) 0.65 to 0.68; a wing that cannot stall 1.11. The power to move the wing agrees with the paper at small angles. So the gain is a flow of its own, not the sail's speed through the air and not a late stall.
- **A new bench, the game's own sail swung in an even wind:** `Game/dev/pump_bench.gd` (dev tool; changes nothing), table by [tools/pump_bench_table.py](tools/pump_bench_table.py), data `data/pumping/pump_bench_6ms.csv`. Found on the way: the game's sail does not feel the rig's own motion (the rig frame turns with the hull's yaw and pitch only). Rocked 6 degrees each way at 0.5 to 1.5 a second in 6 m/s: the sail of today, nothing (0.93 stays 0.92 at 15 degrees); the same sail with its motion in its wind loses 4 to 31 % (0.89 to 0.64); the strip sail with its late stall gains 1 to 10 % (0.86 to 0.94) and 6 to 16 % at 30 degrees. Pumping the sheet 6 degrees each way gives nothing in any of the three (today's sail loses 5 %).
- **What the board needs** (`data/pumping/reach_light_wind_lift_raised.txt`, the reach check with `--sail.lift_slope_factor`): on a beam reach the board gets going at 10 kt today, 9 kt with the lift times 1.25, 8 kt with 1.5; at 120 degrees more than 10, then 10 and 9 kt. The hump asks for 115 to 125 N of drive; today's sail gives 82 and 104 N at 8 and 9 kt. From rest the board passes 10 kn after 7 to 18 s.
- **The cost:** the tunnel's power coefficient carried to the 8.0 by the reduced frequency: at the best rate 80 to 130 W in 8 kt of apparent wind, 265 to 445 W in 12 kt, 630 to 1050 W in 16 kt. A sailor's sustained work on the rig: about 200 W (115 to 280 W; an estimate from the oxygen numbers at 15 to 25 %). So the effort limit comes out by itself: pumping pays in light wind and fades as the wind rises.
- **The body** (abstracts only): the centre of mass swings 0.29 m toward and away from the sail and 0.20 m toward and away from the board; at 1.2 pumps a second that is 700 N of pull at the peak and 58 % more and less weight on the board within each pump (arithmetic). Foil sailors; a fin sailor's pump has to be looked at on video.
- **Proposal P1** (decision 8 above), nothing built in the game. Decisions 8 and 9 above.
- **Added after step 7 (found while wrapping up):** one open paper on the plan's fetch list had not been read, Bertrand et al. 2026 (arXiv 2603.20734): a rigid 1:30 model of a real iQFOiL sail shape, pumped by the sheet's motion in a water channel. Read in full, figures by eye; written into pumping.md (the short version's point 9, section 3's last part, sections 5 and 9). It agrees with Mok in kind and in the mean lift (about 1.3 at 15 degrees, 1.6 to 2.0 at 30) and corrects the size of the gain: a cambered sail is not stalled at 15 degrees, so the pump adds 3 to 17 % there at a real pump's pace and 27 to 46 % at 30 degrees. P1's lift is therefore "toward the unstalled line" for both motions, with the line's factor 1.0 and Mok's 1.25 as the top.

### Step 7: the science plan's Phase 5, the fin ([fin.md](fin.md))

- **A correction to this page first:** the times of day written earlier today ("evening", "night", "about 16:00") did not match this PC's clock (the commits of steps 2 to 6 are from 12:56 to 14:42); they are taken out. Dates were right.
- **Read:** Sutherland's 1993 thesis (the spec's [S1], from the author's own site: the tank test in full, figures 8.9 to 8.14 by eye) and its 1994 paper; Cardoso de Brito 2021 (the flow set-up, the results, Appendix B); Saldanha 2019 (figure 9 by eye); Santos 2018 (it reports a water-tunnel test of the same F-Hot fin, Tansley 2018, without force numbers; that report was not found online); Hansen 2011; Fagg's chapters 1 and 2. The spec's fin tables of 19 October already had the stall angles, the fin's shape and the two CFD studies' disagreement on the bend. Three servers refuse scripted downloads (Southampton's eprints, CORE, and both copies of Brandner and Walker 2004, a surfboard fin in a cavitation tunnel): left alone, the refusals kept beside the papers.
- **The game's fin on the nine reaches** ([tools/fin_reach_table.py](tools/fin_reach_table.py), `data/fin/reach_fin_seven_settings.txt`): side force 440 to 684 N on the loaded reaches, drag 29 to 58 N, 16 to 20 % of all the drag, slip 0.9 to 5.7 degrees. The sources: 300 to 600 N, 20 to 50 N, "one sixth". Agrees. The run repeats to the last digit.
- **The bend:** Brito's calibrated calculation moves the tip 0.092 to 0.108 mm per newton (12 cases); the game's beam 0.11. Agrees (as on 5 November). What the bend does to the size of the force: Brito +4 to +33 %, Saldanha -17 to +5 %, neither checked against a measured force: not known.
- **The stall:** tank peak at 12 to 13 degrees, tufts 10 to 16, the water tunnel 8 to 13.5; the game 8, 12, 16. Agrees.
- **The lift per degree, the one difference** ([tools/fin_against_sources.py](tools/fin_against_sources.py), `data/fin/fin_against_sources.txt`): the game's mirrored formula gives 0.0875 (0.090 for the tank's blade and for the F-Hot). The tank: 0.071 at 2.2 m/s (the thesis: "approximately 0.065"), 0.058 at 3.2, 0.050 at 4.1 m/s, falling with speed; the thesis's own theory 0.090. CFD with a perfect mirror: 0.080 (Brito's 18 cases), Saldanha 0.075 to 0.091.
- **The drag:** by angle today's curve fits the tank at 2 and 4 degrees and is 40 % high at 6. At the same lift the game's fin has 16 to 42 % less drag than the tank's had at 3 to 4 m/s (a Reynolds number about five times lower; the tank's drag was still falling with speed).
- **The mirror and the plate drag cancel:** the nine reaches with seven settings. Mirror 1.0 alone: 0 to -0.7 kn, the fin's drag upwind +33 to +41 %. The audit's switch alone: 0 to +0.9 kn, the fin's drag upwind -25 to -36 %, lift over drag 23 to 24 (the tank 8 to 14, today 15 to 17). Both together: -0.2 to +0.2 kn, drag within 3 N, slip +0.2 to +0.9 degrees.
- **A slip of mine, caught:** the reach check takes a switch as `=1`; `=true` is read as 0 and changes nothing. The three runs made that way are set aside (`.sim_output/otherpc/fin/not_applied_bool_true/`) and were run again.
- **Proposal F2** (decision 10 above). Nothing in the game changed; no code built.

### Step 8: F2's full checks, and the science plan's Phase 6, the wrap-up ([FOR_MAX.md](FOR_MAX.md))

- **F2 on everything** (fin.md section 9): Checked on everything from a frozen copy with the mirror at 1.0 in the default and in every fin file (a first run that changed only the script's default turned out to test the switch alone, because the fin files store 2.0 themselves; set aside under that name). **Speeds:** the validation's 15 kt polar within 0.4 kn of today at every angle (40 degrees 9.2 to 9.8 kn), the leeway up to 0.8 degrees more; the lake suite's 30 courses within -0.75 to +1.34 km/h, mean +0.06 (it repeats to the last digit). **Turns:** the lake suite's 27 tacks, gybes and reflex checks the same, one fall fewer (the 18 kt carve). **Tests:** 1442, 11 red against today's 7 (the switch alone: 8). New reds: two that pin the old settings (`test_fin`'s slope, `test_fin_plate_drag`'s off by default), one whose number follows the slope (`test_fin_ventilation`'s washout slip), and one real one: in `test_rules_in_race` the AI skipper of a two-board race has not started 40 s after the gun. The fleet start on T1 turns green; on the lake the same 13 boards are late, 7 over early against 5. **The AI's starts:** alone (the training method's phase S, the same 100 drawn races) 75 to 81 % on time, 8 fixed and 2 broken (chance, p 0.055); in company of three (phase S3, 50 races, 150 boards) 89.3 to 88.7 %, 9 fixed and 10 broken, penalties 7 to 10, the distance up the course 30 s after the gun 8 m less on average. So the steering, tuned on today's fin, neither gains nor loses beyond chance, with small signs both ways.
- **A slip of mine, caught before it was written up:** the first frozen copy changed only `end_plate_factor`'s default in `fin_config.gd`, but every fin file (`config/fin_default.tres`, `gear/fins/*.tres`) stores 2.0 itself, so that run had the switch alone. Its output is kept under its true name (`.sim_output/otherpc/fin/README_switch_alone.txt`); the copy was fixed (11 files) and everything rerun. The two earlier copies (H1, F26) were checked: no resource file stores those switches. Also: `tools/heads/random_suite.py --help` has no help and started the default suite; stopped after two minutes, its folder marked `README_accidental.txt`.
- **The wrap-up:** [FOR_MAX.md](FOR_MAX.md), one list: five questions about real sailing (also Q70 to Q74 in QUESTIONS.md, section L), six proposals for a yes or no (the strip sail's seven decisions, H6, P1, S1, S2, F2), what is settled unless Max disagrees (H1 to H5, S3, S4, P2, P3, F1), the game against the measurements part by part, what nobody has measured, and an order. The spec's [V1] line now says the VPP was read (a foil model; its sailor is what carries over). S4 done: the spec's [W1] row had the two forces on the wrong sails (checked in the paper's Table 1). ROADMAP: PH39, PH26, PH6 notes, PH16's label. Backlog E01.S23: T1 to T4 and T7 ticked, with where each was done.
- **Bertrand et al. 2026** (an open paper on the plan's list that had not been read) read and added to pumping.md (commit 03b14c7).

### Step 9: NEXT_PLAN.md, from 13 December 2026, evening (Opus 5.5)

Max's instruction: "do all steps" of [NEXT_PLAN.md](NEXT_PLAN.md), the full CPU again (the game closed: 12 jobs on mask 0x55FF), a timer for the 5-hour limit (recurring, every hour at :17, with the instruction to continue from the State block). Runs are started pinned to 0x55FF through a small PowerShell launcher (the affinity set on the launching process, which every child inherits), outputs under `.sim_output/otherpc/realism_on/`.

**NEXT_PLAN step 1, the baseline: done.**

- `tools/realism.sh --run=base_13dec` (87 rides), `--run=base_13dec_9starts` (the ten wave rides from nine starts, 90 rides) and `tools/matrix.sh` (`matrix_base.txt`) on `physics/hull-science` e4f559c.
- **The matrix is identical to 12 December's** (`data/hull/matrix_friction_switch_off.txt`) to the last digit, and so is the 40 s reach check.
- **The realism suite was not, in 8 of 177 rides, by the last digit** (a planing share 59 against 58 %, a speed 20.0 against 19.9 kn, a sea height 1.22 against 1.23 m), all on Sotavento's sea (`sota20_in_mid`, `sota35_in_race`; in the nine-start run `sota20_out_mid` and `sota28_in_race`). Found out before anything else, as the plan asks:
  - *Not the code.* The only change to the sim since `h1_off` is F26, which with the switch off adds `+ 0.0` to a total that is only reported. Two fresh runs of the two rides that differed (`det_a`, `det_b`, starts 0 to 2, 6 jobs on the PC) are **identical to `h1_off` and to each other**.
  - *Not the project import.* Every tool runs `godot --import` first, and those base runs had other tools starting beside them. A run of the same rides with `--import` repeated in a loop beside it (`det_c`) is also identical to `h1_off`.
  - *What is left: the load.* The two base runs ran with 15 to 17 Godot processes on 12 processors (the matrix and the quick look of step 2c beside them); the clean repeats had 6. No GDScript on the ride's path reads the clock or a thread (searched: `get_ticks`, `WorkerThreadPool`, `Thread`, `randomize`, caches); the cause inside the engine is not found. **Rule from here: at most 12 jobs in all, nothing started beside a measuring run.** The baseline for the comparisons is `h1_off` and `h1_off_9starts` (12 December), which the clean repeats reproduce.

**NEXT_PLAN step 2c, the quick look (H6 and F2 together, on the command line before any file was changed):** the onset at 10.4 kt of wind (9.8 today; off the plane at 9.7, today 9.3); the 120 s reaches within -0.6 to +0.2 kn (12 kt close reach 13.4 to 12.8, the sum of H6's -0.5 and F2's -0.1; 12 kt broad reach 11.2 to 5.0 kn, not over the hump in 120 s, as H6 alone); the slip 0.0 to 1.1 degrees more. As the separate runs said, no surprise. Files: `reach40_both_on.txt`, `reach120_both_on.txt`, `onset_both_on.txt`, `onset_base.txt`.

**NEXT_PLAN step 2d, the switch-on: done** (branch `physics/realism-on` from `physics/hull-science` e4f559c, pushed; 3203116). `BoardConfig.dry_transom_drag` true; `FinConfig.end_plate_factor` 1.0 and `cd_plate_post_stall` true; `fin_default.tres` and the ten fins of `Game/gear/fins/` at 1.0 (the sails keep 1.4). The tests that pinned the old defaults follow the sources: `test_hull_dry_transom` (the shipped board has it on, off is the old model), `test_fin_plate_drag` (on by default, every fin file at 1.0), `test_fin` (the effective aspect ratio 3.956), `test_fin_ventilation` (the washout: at 5 m/s the new fin needs CL 0.746 above its peak 0.733, so it reads the peak angle; 10 m/s 2.56°; noted at PH6). Two settings checked separately before (step 2c), so no surprise was expected and none came.

**NEXT_PLAN step 2e, the full checks: done** (data: [data/realism_on/](data/realism_on/)).

| Check | Off (12 Dec) | On (13 Dec) |
|---|---|---|
| Realism suite, strict rows / all rows | 64 of 119 / 129 of 284 | 67 of 119 / 131 of 284 |
| Realism suite, falls (87 rides) | 26 | 22 |
| Nine-start wave rides, falls (90 rides) | 69 | 61 (p = 0.57: no difference) |
| flat30_race / open35_race (kn) | 33.5 / 27.9 | 34.9 / 30.8 |
| sota35_out_race (kn, % planing) | 20.8, 49 | 15.6, 39 |
| sota25_out_c25 (kn, % planing) | 16.9, 45 | 15.9, 37 |
| Planing onset, on / off again (kt of wind) | 9.8 / 9.3 | 10.4 / 9.7 |
| Falling wind: speed at 8 kt (kn) | 11.9 | 5.3 |
| 120 s reach, 12 kt close / beam / broad (kn) | 13.4 / 24.7 / 11.2 | 12.8 / 24.6 / 5.0 |
| 120 s reach, 18 and 24 kt | the same within 0.2 kn | |
| Matrix | 27 done, two 24 kt gybes tip over | the same; 12 kt tack exit 6.55 -> 4.98 m/s |
| Lake suite (cost, lower is better) | 1815.4 | 1916.7 (start 322.7 -> 395.0, reach 275.6 -> 360.0) |
| Lake broad reach in gusts x1.0 (km/h) | 26.7 | 16.3 (three cases at 14 to 16 kt no longer plane) |
| All tests | 1442: 1434 pass (the known reds) | 1442: 1430 pass, 10 red |

The four new reds: `test_speeds_settle` at TWA 45 (12.7 %, the limit 10 %; H6 alone 10.9 %); the skipper's T1 race in 12 kt (no finish); `test_broad_reach_on_waves` at TWA 120 (-15.3 % against flat, the limit 15 %; F2 alone -10.2 %); the stiff fin's slip in `test_fin_bend` (1.7528 against a band ending at 1.75: F2's half mirror, re-pinned to 1.75 with its reason, bdda6a7). Passing now: `test_rules_in_race` (step 3a) and the T1 fleet start. The baseline's known reds are unchanged (the feet press, the polar sweep's three, push_warning, the living fleet's lake start).

**NEXT_PLAN step 5, S2: done** (69b22f4). Max's video folder was gone (deleted by accident; the Recycle Bin empty, no copy on D, F, H, J), so video 07 was fetched again from its source (`WindsurfingMMZB-videos/07_unknown_front_drone/`). The board's width as the ruler on four frames ([tools/video07_board_scale.py](tools/video07_board_scale.py), [data/sailor/video07_board_scale.txt](data/sailor/video07_board_scale.txt)): the centre of mass 0.80 m out (0.70 to 0.86); the legs by the same scale say 0.69; 1.03 is ruled out. The realism suite's `com_out` row: 0.75 +- 0.10 m (was 1.03 +- 0.15; `tools/realism/cases.json`). sailor.md section 4's new subsection.

**NEXT_PLAN step 3, the reds: under way.**

- 3a, `test_rules_in_race`: passes with both on. Nothing to do.
- **3a**, `test_rules_in_race`: passes with both on. Nothing to do.
- **3b**, the all-rounder's T1 race in 12 kt (no finish in 15 minutes; off 11:50). Replayed on and off with traces (`run_race.gd --course=t1_loop --skippers=allrounder --wind_kt=12 --trace=All-rounder`). On, the board never gets onto the plane on any leg: the beat 3.37 m/s at 66 degrees with 8.6 degrees of slip (VMG 1.00 m/s; off 4.82 m/s, 24 % planing, VMG 2.33), the run 2.90 m/s at 109 (off 5.35 m/s at 125). From rest on the race's open water in 12 kt with the angle held ([data/realism_on/plane_first_from_rest.txt](data/realism_on/plane_first_from_rest.txt)): off, 80 and 90 degrees plane in 16 and 20 s; on, only 80 planes, at 52 s; 55 to 60 (the beat) and 110 to 129 (the run) crawl at 2.2 to 2.8 m/s on both. So the skipper fails to get going (not the limit): it sails the angles its polar learnt on the old physics.
  - *A switch, `SkipperConfig.plane_first_twa_deg`* (0: off): off the plane for 6 s after the gun on a course more than 5 degrees from that angle, it sails it until the board has planed for 2 s (at most 60 s a try). A first race with 80 and a band of 20 degrees: still no finish (3 of 6 steps): the beat's footing-off already put the board at 64 to 69 degrees, inside the band, where it crawled; and each time it planed at 80 it went back to the run's 113 to 129 degrees and dropped off the plane at once. The band is now 5 degrees.
  - *The skipper's polar on the new physics* (`tools/push_check.sh --jobs=12 --run=polar_on_13dec --gusts=0 --winds=12,18,24 --twas=30,40,...,180`, the command of skipper_speed.md section 8 plus 30, 165, 180; made into a polar by the new `tools/polar_from_push.py`, the no-go zone's 30-degree column kept from the old one): `Game/config/skipper_polar_realism_on.tres`, **a candidate, not the default**. Best angles, old to new: 12 kt up 54 to 60, down 129 to 110; 18 kt up 55 to 52, down 130 (raced) to 120; 24 kt up 50 to 45, down 140 (raced) to 135. The 12 kt row is slower everywhere off the beam (129 degrees 5.73 to 3.96 m/s). The data: [data/realism_on/polar_on_13dec/results.csv](data/realism_on/polar_on_13dec/results.csv). Raced against today's polar below.
- **3c**, `test_speeds_settle` at 45 degrees: not a see-saw. A slow swing of about 30 s at the edge of planing (7.5 m/s at 9 s, 4.2 at 26, 5.9 at 40, 5.2 at 50), the same shape off (7.9, 5.0, 5.9, 5.6), deeper and slower to die out with the pull. It settles: the spread over the last 10 s is 12.7 % at 50 s, 3.5 % at 100 s and 0.5 % at 150 s ([data/realism_on/settle_long.txt](data/realism_on/settle_long.txt)). The test's 50 s is too short for this board, not the board wrong.
- **The waves red** (`test_broad_reach_on_waves`, -15.3 % at 120 degrees, the limit 15 %, a limit without a source): the same. At 50 s the board on waves is still getting going (spread 11.9 %); at 100 and 150 s it is -11.3 and -10.7 % on against -11.0 and -10.7 % off. Once settled the waves cost what they cost before.
  - *Proposal for both (Max decides; not changed):* those two tests sail 100 s instead of 50. Nothing in the limits changes; they then measure the settled speed they say they measure.
- **3d**, the see-saw on the broad reach in marginal wind: a switch, `SailorConfig.hump_step_band_ms` (0: off; the weight, once back over the hump, stays back down to the hump speed less the band). Measured on the 135-degree reach, 120 s, 11 to 14 kt (`tools/reach_check.sh --twas=135 --winds=11,11.5,12,12.5,13,14 --sailor.hump_step_band_ms=<b>`): it makes it **worse**: the pitch's SD at 11.5 and 12 kt 2.2 and 4.1 degrees (band 0) to 5.5 and 6.1 (0.5) and 7.3 at 11.5 (1.0), the speed 5.0 to 4.6 kn. The weight held back rocks the nose more; the first guess (the rule flickering at one speed) is not the whole story. Not proposed. The trace of the 12 kt case (`run_reach.gd --winds=12 --twas=135 --seconds=120 --out_dir=...`): the board sits at 2.5 to 2.7 m/s, at its hump speed (2.7), and every 3.2 s the stance goes from 0 to 0.95 and back, locked to the pitch (nose 2.7 degrees down: the weight goes back; nose 9 degrees up: forward again); the planing share 0.04 to 0.29, the hull's drag 104 to 142 N with it. Holding the weight back (the band) turns it into a larger rock of the tail-heavy board. What a sailor does there (pump, bear away, ease) is not in the game; left for the pumping session (P1) and the step-back rule's next look.
- **3e**, the starts in company (the training method's phase S and S3, the same seeds; `tools/heads/suite_summary.py`):
  - Phase S (100 races, `finS_today_121` against `onS_121`): on time 75 to 73 % (fixed 13, broken 15: no difference), but the median start 4.6 to 7.6 s after the gun and 8.2 to 13.6 m further back at the gun. With F2 alone (12 December) 81 % and 4.2 s: the slower starts are H6's.
  - Phase S3 (50 races, three boards, `finS3_today_131` against `onS3_131`): on time 89.3 to 81.3 % (fixed 7, broken 19), **no fall 95.3 to 88.7 % (fixed 1, broken 11, p = 0.003: worse)**, the median start 2.9 to 5.2 s, the score 80 to 64 m. F2 alone: no change. The falls: 10 to 43 over the 50 races, all "fell off" (the standing sailor's heel limit) at under 3 kt of board speed, 109 to 117 degrees off the wind, about 12.7 kt at the sail, most of them before the gun on the lake on the way to the line. The same cause as 3b: the board does not get going, and a slow board throws a standing sailor.

**NEXT_PLAN step 4.**

- **4.1, the bounce limit with H6 on:** unchanged. The plate's last steady and first bouncing trims from 10 to 28 kn are within 0.02 degrees of 12 December's ([data/realism_on/bounce_limit_h6.txt](data/realism_on/bounce_limit_h6.txt); the new `tools/bounce_limit_table.py` reads the tows). H6 was on (the plate's drag at 10 kn 91.6 to 130.2 N), but it pulls level at the centre of buoyancy and hardly moves the pitch. The fit `7.3 (x / 0.32)^1.75` stands.
- **4.2, built, off:** `HullModel.bounce_limit_deg_for` (the fit, beside Savitsky's `critical_trim_deg_for`; the hull reports `bounce_limit_deg` every step for its load, speed and wet width), `SailorConfig.trim_under_bounce_limit` (false) and `bounce_limit_margin_deg` (0): on, the trim the feet aim for is the lower of today's and the limit less the margin.
- **4.3, the first measurement says no.** The reach check, 120 s, on with margin 0: the trims fall (the 18 kt beam reach 2.11 to 1.23 degrees, the 12 kt beam reach 2.71 to 1.65) and the board pitches **more** and is slower: the 18 kt close reach's pitch SD 0.34 to 1.39 and 10.37 to 9.69 m/s, the 18 kt broad reach 16.48 to 10.67 m/s, the 24 kt close reach 0.46 to 1.41. A margin only lowers the aim further. The sailed board runs steady well above the towed plate's limit at speed (2.1 degrees at 30 kn where the plate's limit is about 1.2): a rider is not a rigid weight (hull.md section 12 says as much), and the close reach's rocking is not the plate's porpoising. **Not proposed for switching on.**
