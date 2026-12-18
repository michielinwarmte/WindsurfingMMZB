# E17 · Tech: performance, tools, builds and releases

Owner: the lead; Michiel for the physics' cost; Max's PCs | Roadmap: TE1 to TE7, RA4, TE3, PR3, PR4 | Questions: Q5, Q8, Q45

**Goal.** The game runs a fleet of 32 at 60 fps on the team's PCs and a named minimum machine, builds and tests itself without a person, ships as a download of a reasonable size (or spot packs), saves safely, and can be released in one command.

**Done when (1.0).** 32 boards at 60 fps with the full waves on Max's PC and 20 on the minimum machine; CI runs the check and the unit tests on every push; the release script makes the Windows build (and Linux if Q4 says so) with the changelog and the tag; the download fits the budget with thirteen spots; crash logs reach the team from play-testers; the tech debt list is empty or accepted; a second machine runs the nights.

**Where things stand (6 November 2026).** Godot 4.7.2, typed GDScript, 323 scripts (77,000 lines), 87 unit test files (955 tests) and 11 validation files (48 tests, 8 red), GUT 9.7.1, no CI, one Windows export preset, `tools/release.sh build`, zips of about 300 MB (the lake's terrain and photos, 429 MB imported), Git LFS for 165 files (117 MB), no licence file, English only, settings and time-trial bests in `user://`. 20 boards at 65 to 68 fps on the release build with the full waves (the editor build collapses at a few boards: a global engine lock on every field read from a thread); 32 boards cost 22.6 ms of physics a tick; the +2.3 ms per tick of the lake-full branch is unexplained. Godot rewrote the audio bus file (TE1, fixed 5 November); Max's PC lacks Blender 4.5 (TE2); the physics spec is 1 MB (TE7). RA11 is used for two roadmap rows.

## Stories

### E17.S01 · Fifty boards at 60 fps, the physics untouched
Status: todo | Size: L | Owner: the lead, Michiel | Milestone: M11 | Needs: E01.S01 T5 | Roadmap: RA4, TE5, PH19, PH20
Done when: a race of fifty boards with the full lake waves runs at 60 fps on Max's PC on the release build at 1280 by 720 and at 3137 by 1263, measured on an idle PC by the night-run script, with every board on the same physics (rule 7: no simplified far boards, Max, 6 November 2026, Q8); if fifty cannot be reached without that, the measured maximum is the game's fleet limit and the number is written in 1.0.md. The frame is understood (a budget table per part). The steps: 32 first, then 50.
- [ ] T1 The +2.3 ms per tick found (E01.S01 T5)
- [ ] T2 The remaining engine locks in the physics (about 85 field reads and 25 Basis values per substep, the telemetry per tick) removed (the no_wait method)
- [ ] T3 The hands' cost (PH19) and the fin's sea queries (PH20)
- [ ] T4 A native sea function (GDExtension) if the sea's cost demands it (E02.S03 T4); the LAN contract kept (13 November 2026: the tools and the wave test done on `tech/native-sea-test` (in main since `merge/main-13nov-evening`), the waves in C++ the same to the last bit and 7.5 to 12 times faster; Max wants 0.2 in C++; the next steps, the hull and the buoyancy first, wait for Max and Michiel: [wave_test_13nov.md](../../reports/native/wave_test_13nov.md))
- [x] T5 The catch-up cap (2 instead of 8 ticks; Max's gameplay choice: a slowed clock instead of a collapse): **no** (Max, 13 November 2026, after trying it at 25 and 31 boards: "full speed or nothing"). The race clock never slows; the fleet is held to what runs at full speed (this story's done-when: the measured maximum is the fleet limit)
- [x] T6 The budget table in `Documentation/reports/racing/fleet_frame.md` (13 November 2026, with three speed-ups that leave the race the same: 17 AI boards at 60 fps on the lake instead of 15, 23 at 33 fps instead of 8)
- [ ] T7 From 32 to 50: the sea's cost per board, the snapshot and telemetry per board, the render of fifty rigs; the measured maximum written in 1.0.md if 50 is out of reach

### E17.S11 · Sotavento's frame after the sea of 4 December
Status: doing | Size: M | Owner: the lead, Michiel for the physics | Milestone: M11 | Needs: — | Roadmap: TE9
Done when: Sotavento with the 4 December sea runs at least as fast as before it (`d70a529`) on Max's laptop, or the cost of each part is measured and Max accepts it: the frame with the player alone and with a fleet, 1280 by 720, the release build.
- [x] T1 Measure before (`d70a529`) and after (`a1e590e`): the frame, the graphics card's water, the physics a tick (`tools/sea_bench.sh --spot=res://maps/sotavento/spot.tres --crest_parts=1|3`, the frame's `--measure`)
- [ ] T2 The physics: 14 wave trains a query since the short crests (a board's physics +35 % a tick, eight on threads +6 %, 4 Dec), the swell's field lookups and the nearshore shape; cheaper sums or caching, the same answer for every board (rule 7); the C++ sea (E17.S01 T4)
- [ ] T3 The shader: the crest parts, the swell field's samples, the nearshore shape and the surf per pixel; fewer parts far from the camera (the picture only), a quality setting
- [ ] T4 Max's check on his laptop
Notes: 12 Dec 2026 (found by the sail-strips session, `Documentation/reports/sail_strips/PLAN.md` section 11, the entry on the cost and the threads): a lever not on the list. Since 13 November the AI boards' autopilots run on their worker threads and scan the sail's curves there; today's sail's curve functions read some twenty config numbers per call under the engine's lock: 18 times as slow on 8 threads (`tools/thread_bench.sh --release --only=sail_curves,board_step,board_tick`), about 5 of the 11.3 ms a 16-board tick takes on a steady reach on Max's laptop. A proposal (own copies in the sail model), not built; on that laptop the race collapses from 16 boards (3 to 4 fps on `t1_loop`). 4 Dec 2026, Max: "the performance have been hit", after the day's sea work on `spot/sotavento-swell` (PHYSICS_SPEC 9.21 to 9.28). Which part costs it is not measured yet. Measured 4 Dec 2026 (Max's laptop, before d70a529 in the worktree `C:/source/WindsurfingMMZB-te9-before` against after e72a428): (1) `tools/sea_bench.sh --spot=res://maps/sotavento/spot.tres --points=5000 --ticks=300`: one board's physics a tick 2.19 -> 4.69 ms (the sea's share 0.84 -> 3.33 ms; with --crest_parts=1 3.70 ms, sea 2.36); one sea sample (warm) 5.7 us (6 waves) -> 18.3 us (14 waves), 12.2 us with 1 part (still 6 waves: the swell's work per query, its field lookups, the nearshore shape and the chop on the swell, costs as much as the short crests); 8 boards on threads 12.1 -> 14.1 ms. (2) The game in a window, 1280x720, 25 kt NNE, the player alone on the autopilot, `--measure=20`, two rounds: follow camera 42-43 -> 26-32 fps, the drone 38 -> 27-32 fps; the graphics card 22.0-22.8 -> 28.4-29.5 ms a frame (follow), 25.0-25.8 -> 29.7-30.4 ms (drone): the water shader +5 to 7 ms; the player's physics 2.2-4.6 -> 7.7-10.3 ms a tick, and with slower frames 1.4 -> 1.9-2.3 ticks a frame to catch up; the worst frame 28-53 -> 109-140 ms. The graphics card was already the limit before (43 fps). Next: time each part of a sea query (the nearshore shape could be worked out once per grid node instead of per query) and each part of the shader.

### E17.S02 · The minimum machine and the fps gate
Status: todo | Size: S | Owner: Max for the machine, the lead | Milestone: M11 | Needs: Q8 | Roadmap: —
Done when: a minimum machine is named (Max's laptop?), its numbers (20 boards at 60 fps, 1280 by 720) are the gate in the night run, and the settings' presets (Low, Normal, High) are set for it.
- [ ] T1 The machine and the measurement
- [ ] T2 The presets and the gate

### E17.S03 · The download's size
Status: todo | Size: M | Owner: the lead | Milestone: M11 | Needs: E04.S02 | Roadmap: TE3
Done when: the budget is decided (one download under 2 GB, or a base under 1 GB plus spot packs), the lake's far tiles and photos are reduced to what the camera can see, the imported textures use a compressed format, and the size per spot is measured and kept.
- [ ] T1 The budget and the format
- [ ] T2 The lake reduced; the compression
- [ ] T3 Spot packs, if chosen (E04.S17)

### E17.S04 · Continuous integration
Status: todo | Size: M | Owner: the lead | Milestone: M11 | Needs: the GitHub repository's settings | Roadmap: —
Done when: every push runs `tools/check.sh` and `tools/test.sh` on GitHub Actions with headless Godot 4.7.2 on Linux (LFS pulled), the result shows on the pull request, and a nightly job runs the validation suite and the autopilot gate (E09.S08) on a self-hosted runner (the second machine) if the team wants it.
- [ ] T1 The workflow for check and unit tests
- [ ] T2 The nightly on the second machine (optional)

### E17.S05 · The release pipeline
Status: todo | Size: M | Owner: the lead | Milestone: M11 | Needs: Q5 | Roadmap: PR3, PR4
Done when: `tools/release.sh` takes the version once (today in `project.godot` and a placeholder in the menu scene), writes the changelog's section into the release notes, builds Windows (and Linux when decided), zips, tags and, with `gh` installed, drafts the GitHub release; the 0.2 release is the first through it.
- [ ] T1 The version in one place; the notes from the changelog
- [ ] T2 `gh` on Max's PC (or the API with a token); the draft release step
- [ ] T3 The Linux export (Q4) and a Steam Deck check if a deck is at hand
- [ ] T4 Later: the Steam build if Q5 says so (SteamCMD, the depot, the store page in E18.S07)

### E17.S06 · The save system
Status: todo | Size: M | Owner: the lead | Milestone: M4 | Needs: E13.S04 | Roadmap: —
Done when: the profile, the season and the career save to `user://` with a version, a migration path and a backup of the last good save; a corrupt save never blocks the game.
- [ ] T1 The format and the versioning (with E13.S04)
- [ ] T2 The backup and the corruption guard

### E17.S07 · The second machine, and the tools on every PC
Status: todo | Size: S | Owner: Max, Michiel | Milestone: M1 | Needs: Q45 | Roadmap: TE2, MA8
Done when: a second machine (Michiel's PC, the laptop, or a small server) runs the nights (the autopilot suite, the training, SWAN, the polars) so Max's PC stays free, and every PC has Blender 4.5, the Python packages, the export templates and LFS.
- [ ] T1 The machine and its access (Tailscale: `max-school` was offline on 5 November)
- [ ] T2 Blender 4.5 and the packages on Max's PC (TE2); the Linux PC's tools (MA8)
- [ ] T3 The night scripts run from there; the results pulled into the repository

### E17.S08 · Code hygiene and the documents
Status: todo | Size: S | Owner: the lead | Milestone: any | Needs: — | Roadmap: TE4, TE6, TE7
Done when: the listed items are done: `windsurfer.gd` calls `_rig.bend_fin()` (TE4), the archived racing plan's times corrected (TE6), the physics spec split (TE7, E01.S14 T5), the duplicated RA11 row renumbered, the stale roadmap rows (RA2, RA24, UI4, SO3 built on 5 to 6 November) closed, and the stash `ph43-wip-5nov` dropped or archived.
- [ ] T1 TE4, TE6
- [ ] T2 RA11's duplicate; the stale rows; the stash
- [ ] T3 The video measurement tools of 25 and 26 Nov written into CLAUDE.md and Documentation/README.md: tools/video/ (reality_check.py with the cases in reality_cases.json, sailor_forces.py, sail_flex.py, leg_sweep.py, reality_sweep.py), Game/dev/rig_view.gd (the close and drone views, --wind_kt, --push), Game/dev/sail_drive_table.gd; a body tracker (MediaPipe) waits for Max's OK (Q51) MediaPipe installed 26 Nov on Max's yes (Q51; 1.2.3, pip --user, run with python -E -P); tools/video/pose_track.py (check, track, legs; the model in WindsurfingMMZB-videos/_models). Works on the front view (07); the side views from leeward (04, 06) do not track (the sail hides the sailor).

### E17.S09 · Crash reports and logs from play-testers
Status: todo | Size: S | Owner: the lead | Milestone: M11 | Needs: — | Roadmap: —
Done when: a crash or a NaN writes a report (the log, the settings, the last states) that a tester can send with one click, and the team's build number is in it.
- [ ] T1 The report file and the button
- [ ] T2 The build number in the log's first line

### E17.S10 · The session recorder: from play-test to repeatable test
Status: todo | Size: S | Owner: the lead | Milestone: M2 | Needs: — | Roadmap: —
Done when: a play-tester can mark a moment while recording, a recording can be replayed headless as a repeatable test, the AI boards and a two-PC LAN race can be recorded, and `Documentation/reports/playtest/session_recorder.md` says how.
- [x] T1 The recorder in the game: `--record=<file.csv>`, 10 rows a second (the telemetry, the controller's choices, the controls, the mouse body, the keys held), the settings on the first line; the play folder's "Record a session" launcher (7828498)
- [ ] T2 A marker key (for example F8) that writes a "this was weird" row
- [ ] T3 Replay: a recording's keys fed back into the game headless, so before and after a fix sail the same input
- [ ] T4 The AI boards recorded in a race
- [ ] T5 LAN: both PCs record a two-PC race and the boards are compared
- [ ] T6 The window size, UI scale and frame time in the rows (for the UI on any window size and the 60 fps goal)
Notes: built 7 November after Max asked "how can I get to you that you are not fixing the problem, what do you need?" The harnesses do not see the game's input and settings; the recorder runs in the real game. It found the start's spin (E01.S18) and the sheet keys' dump (E07.S12). Close to E17.S09 (crash reports).

### E17.S11 · Sotavento games that die while building the sea
Status: todo | Size: S | Owner: the lead | Milestone: M2 | Needs: — | Roadmap: —
Done when: the cause is found and fixed with a test, and 100 headless Sotavento event jobs in a row all reach their first heat.
- [ ] T1 Reproduce: about 1 in 25 headless jobs of `tools/heads/sota_suite.py` (12 games at once) ended while the sea was built at load, with no heat and no error line; the jobs' logs are in `.sim_output/sota/<run>/<arm>/`
- [ ] T2 The cause (memory, a thread, the sea's build) and the fix, with a test
Notes: 29 Nov 2026, seen on the Sotavento training night (E09.S29). Whether the windowed game does it too is not known.
