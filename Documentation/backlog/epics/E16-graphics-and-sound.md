# E16 · Graphics and sound

Owner: Max's eye and the team's ears, the lead and agents | Roadmap: GR1 to GR13, SO1 to SO6, GR9, GR17 to GR20 | Questions: —

**Goal.** A look and a sound that tell the sailor what the physics is doing (the spray, the chatter, the fin's hum, the gusts on the water, the waves' faces) and that make each spot feel like itself (its sky, its light, its water's colour, its shore), with a camera that does not get in the way and a fleet you can hear.

**Done when (1.0).** The team's look at the effects and the water (GR6) and careful listen (SO4) are done and their findings fixed; every spot has its own sky, sun path, haze, water colour and bottom; the camera is steady on Max's screen and has a spectator and replay camera; the board at the limit sounds (SO2), the fleet and the other player are heard (SO5, MP4), the beach has its ambience, and menu sounds exist; music and a commentary voice are built or dropped by decision.

**Where things stand (6 November 2026).** The spray, the chatter and the wake grow with the fin's load and the heel; gust patches darken and roughen the water; the lake's wind shading (Cox-Munk, whitecaps, foam, wind rows); the board's effects re-drawn after photos (6 November); draw distance; the close follow camera; the camera's jitter fixed in code but not seen on Max's screen (GR9); the buoys, boats and pins. Every sound is synthesised at startup (wind, water, the sail's flutter and crack, the fin's hum, the rig's creak, the start's horns, beeps and gun); no sound files; no board chatter sound, no fleet sound, no music, no menu sounds, no beach ambience. The sun is fixed at mid-July 15:00 on both waters; the open water has no land and no time of day.

## Stories

### E16.S01 · The team's look and listen
Status: review | Size: S | Owner: Max, Michiel | Milestone: M1 | Needs: the night3 build | Roadmap: GR6, SO4, GR1, GR2, GR11, GR12, GR13
Done when: the team has looked at the water's colour, the foam, the far edge, the spray, the wake, the splash, the gust patches' readability and the draw distance's default, and listened to the mix with the list "What to listen for" (the archived rebuild plan, phase 8); the findings are tasks here.
- [ ] T1 The look (GR6) with the night3 folder: the answers per item
- [ ] T2 The listen (SO4): the hum as a warning you learn, the creak, the mix
- [ ] T3 The draw distance's default (GR13: is Far worth its cost?)

### E16.S02 · The camera
Status: todo | Size: M | Owner: the lead, Max's screen | Milestone: M2 | Needs: E16.S01 | Roadmap: GR9, GR4
Done when: the rig camera is steady on Max's screen on waves and flat water (GR9 verified, his refresh rate known), the follow camera's look point is smoothed against heave and yaw, a spectator camera (TV-style, from the committee boat and a drone) exists for watching and replays, and an onboard view is an option.
- [ ] T1 GR9 on Max's screen; the look point's smoothing
- [ ] T2 The spectator cameras (with E12.S01's spectating and E11.S08's replays); the watch mode's TV camera (drones, helicopter, committee boat) is E11.S11 (review, 12 Nov 2026)
- [ ] T3 The onboard view (the helmet camera)

### E16.S03 · The look per spot
Status: todo | Size: L | Owner: Max with the lead | Milestone: M10 | Needs: E04.S01 | Roadmap: MA3
Done when: a spot's resource sets its sky (a procedural sky per climate, or an HDRI set), the sun's path by date and latitude following the clock, the haze and the air's colour, the water's colour and clarity, the bottom's look, the shore's materials; Silvaplana and the open water keep their look; each new spot gets its own (task 8 of the spot template).
- [ ] T1 The sun's path from the date, the latitude and the clock (today fixed); the shadows that follow
- [ ] T2 The sky and haze per climate (alpine, Mediterranean, North Sea, trade-wind, desert); clouds as a day-draw outcome
- [ ] T3 The water's colour and clarity per spot (with E02.S07 T3)
- [ ] T4 The far scenery: islands, mountains, the opposite shore from the DEM; the open water gets a horizon of choice

### E16.S04 · The sea's look
Status: todo | Size: M | Owner: the lead | Milestone: M3 | Needs: E02.S03, E02.S04 | Roadmap: GR11, GR12
Done when: the swell's groups, the breaking crests, the surf zone's white water, the foam streaks, the spray off crests and the bottom through shallow water look right from the follow camera within the graphics budget (E02.S07 T4).
- [ ] T1 The groups and the breaking crests in the shader from the sea function's bands and the SWAN field
- [ ] T2 The surf zone and the run-up on the beach mesh
- [ ] T3 Max's eye at Brouwersdam and Pozo

### E16.S05 · The sound of the board, the fleet and the beach
Status: todo | Size: M | Owner: the lead, the team's ears | Milestone: M4 | Needs: E16.S01 | Roadmap: SO2, SO5, MP4, SO6
Done when: the board chatters and slaps on chop, the tail spray is louder when pushing, the leeward spray of a railed board hisses (SO2); the other boards' splashes, sails and gybes are heard by distance and direction (SO5, MP4); the beach has wind in the trees or the dunes, the shore break, voices and the race office's horn; the menus click; the ObjectDB warning at quit is gone (SO6).
- [ ] T1 SO2: the board at the limit
- [ ] T2 SO5 and MP4: the fleet and the other player, mixed by distance
- [ ] T3 The beach ambience per spot type; the menu sounds
- [ ] T4 SO6

### E16.S06 · Music and the commentary voice
Status: todo | Size: M | Owner: the team | Milestone: M8 | Needs: a decision, E13.S06 | Roadmap: —
Done when: the team has decided on music (none, a licensed set, or commissioned; menus and the beach only, never while sailing?) and on a commentary voice for the race and the interviews (none, or a voice bank), and the chosen things are built.
- [ ] T1 The decision and the licences
- [ ] T2 The build
Notes: 27 Nov 2026 (E11.S13): a commentary voice is built for watched races (`CommentaryVoice`: a ready-made British computer voice beside the game, its own Commentary volume slider; not the real commentator's voice; licence for play tests only). The decision (Q64) and the music are open. 28 Nov 2026 (Q64 answered): Max wants the real commentator's feeling and voice ("the real commentating is what i want in game that feeling"; one commentator; free voices first; he asked the commentator, a test of his voice is OK). Built and tried: a listening test (Piper, Kokoro, Chatterbox, a Chatterbox clone of his voice; `source/pwa_broadcast/voice_test/`, outside git), the clone refined to his pitch, and a showcase heat in his voice (`--commentary_voice_pack`, `tools/broadcast/voice_pack/`). Max: "its not good and we are not going to spend more resourshs. good idea but the execution is not good enough jet": **paused**. What was learnt and the plan as it stood: `Documentation/reports/broadcast/COMMENTARY_V2_PLAN.md`.

### E16.S07 · The figure's and the gear's look at the limit
Status: doing | Size: S | Owner: the lead | Milestone: M2 | Needs: E08.S01 | Roadmap: GR3, GR5, GR18, GR19
Done when: the figure shows the push and the body (GR3), the catapult's warning (the nose lifting and the round-up in the last half second) is visible, the board model has its flat tail and the 44 cm fin looks right (GR5).
- [ ] T1 GR3 and the catapult's warning
- [ ] T2 GR5: the board's rebuild and the fin's look
- [ ] T3 The 3D sail's twist and the mast's bend against video 07 (26 Nov, tools/video/sail_flex.py): the real head twist about 20 deg (16 to 26) against RigVisuals' 8 to 16; the masthead about 0.2 m to leeward at 1.8 m above the boom against 0.12 m at the head. Careful: more twist makes the sail look less sheeted in (Max's complaint of 26 Nov)
Notes: 19 Dec 2026, `graphics/overhaul-18dec` (not merged): T3 is built (the head twist from the physics' strip sail or the tunnel law, the mast bend by the tunnel's law, belly, luffing, the flip, the F3 load view) but not ticked: the independent reviews found the twist and the loose leech "same, MINOR" because the upright rig (PH47) hides them from behind, and the mast bend is 0.11 m drawn against about 0.2 m in video 07 (`physics_requests_rig.md` P3). T1 (the catapult's warning) and T2 (the board's flat tail and the fin) were not done: E16.S11. The sail's rebuild is E16.S10.

### E16.S08 · The water shader nicer
Status: todo | Size: M | Owner: the lead, Max's eye | Milestone: M3 | Needs: E17.S11 | Roadmap: GR15
Done when: Max finds the water nicer at Sotavento and on the lake, side by side with the pictures of 4 December (`.screenshots/sotavento_wind/`, 15 to 40 kt), from the follow camera and from a drone, within the water's graphics budget (E02.S07 T4).
- [ ] T1 Max names what looks wrong or plain (the colour, the reflections, the foam, the crests, the far water), with a screenshot each
- [ ] T2 Research and a short plan: what good real-time sea shaders draw that ours does not (ideas to check: light through the crests, the sky's reflection by roughness, foam that lives and fades, finer detail close by), each with its cost in ms
- [ ] T3 Build the chosen ones; before-and-after pictures at 15, 25 and 35 kt
Notes: 4 Dec 2026, Max after the 15 to 40 kt pictures of Sotavento: "i think the quality of the shader can be nicer and better for the graphics". The sea's specific effects stay in E02.S07 and E16.S04; this story is the shader's general quality.

### E16.S09 · The draw and render distance at the sea spots
Status: todo | Size: M | Owner: the lead, Max's eye | Milestone: M3 | Needs: — | Roadmap: GR16
Done when: from the sailing camera and a drone at Sotavento, the waves' shape, the terrain, the buildings and the far coast reach as far as Max wants at the Normal step, Far and Very far add more, and the cost of each step is measured (with E17.S11).
- [ ] T1 Max says what ends too soon (the waves' shape, the land's detail, the buildings, the far coast), with a screenshot
- [ ] T2 Find each limit at Sotavento (to check: the camera's far plane, 35 km at Normal; the wave mesh, which `DrawDistance` leaves alone on lake-type water (240 m); the terrain's grids, near 12 km at 5 m and far 48 km at 30 m, and their detail; the buildings' and props' visibility; the fog)
- [ ] T3 Let the sea spots follow the draw-distance setting (the wave mesh's size, the detail threshold); raise Normal where it is cheap; the cost per step
Notes: 4 Dec 2026, Max: "the render distance and draw distance are low". The setting (GR13, 6 Nov) was built for the open water and the lake; the sea spots came after it.

### E16.S10 · The sail from real frames
Status: review | Size: M | Owner: the lead, Max's eye | Milestone: M2 | Needs: E16.S07 | Roadmap: GR18
Done when: next to the real frames (videos 07, 14, 01) the game's sail has the right outline, battens as straight printed pockets on every brand sail, film that is see-through and glows with the sun behind and keeps its colour over dark water, and an independent review passes it as "ready to show" at the player's camera.
- [x] T1 Round 2 of the repair (`8704642` on `graphics/sail-look`: pockets on their battens on all 37 sails, savanna's name and number boxes) joined into `graphics/overhaul-18dec` (`175f2f2`, in the joined game `4ee465a`)
- [x] T2 The last independent review of the sail: `sail_m3_r2`, ready to show, no FAIL (the first look and the re-check had failed); battens checked on 16 of the 37 sails
- [ ] T3 The minors of that review: tinted film over dark water still reads as dark glass (tripletone on the lake, the gybe from above); soft bends or steps in some pockets (nielstrots, gg, southsails 6.0, savanna 5.5; s3kauai 6.1's top pocket folds); southsails 6.0's name under the sleeve; a few show-through texts crisp; the sleeve close from ahead
- [ ] T4 Max's look at the sail on his screen (needs a play folder: GR20)
Notes: 19 Dec 2026. Three reviews: first look `sail_m3` not ready (black rods for battens, flat plate from behind, no glow); re-check `sail_m3_r1` not ready (savanna 8.0's battens and prints); last word `sail_m3_r2` (in `WindsurfingMMZB-graphics-sail/.screenshots/review/`, not in git) ready to show. Status review: built and reviewed, waits on the team's look. Not judged: the 20 brand sails outside the sample, the tack, gust and chop in the last round, how it feels. The physics' part (the upright rig; the boom changing side in one step in the gybe) is PH47 and not this story's. Notes: [notes_sail.md](../../../Documentation/reports/graphics_overhaul/notes_sail.md), [notes_rig.md](../../../Documentation/reports/graphics_overhaul/notes_rig.md); pictures: [SHOWCASE.md](../../../Documentation/reports/graphics_overhaul/SHOWCASE.md).

### E16.S11 · The board's and the fin's cues, small parts, surfaces, and the picture's cost
Status: todo | Size: M | Owner: the lead | Milestone: M2 | Needs: E16.S10 | Roadmap: GR20, GR5
Done when: air down the fin when it ventilates, the nose's spray when it spears, water off the tail in the air and the rail's bite are drawn from the physics' fields; the mast foot's rubber joint and the uphaul rope; surface detail by shader on all gear; the picture's cost with 21 boards on the release build is measured and within 1 ms of the graphics card and of the boards' picture time (PLAN rule 8).
- [ ] T1 `briefs/wave3_R.md`: the board's and the fin's cues (R3.1)
- [ ] T2 The small parts and the surfaces (R2.3, R3.2); the default board's flat tail (GR5)
- [ ] T3 The rest of `briefs/wave3_B.md` (not verified which parts were built: check against `notes_body.md` first)
- [ ] T4 The graphics card's time and the cost with 21 boards measured (it read 0.00 ms in the first runs: needs a run with a real GPU surface); the figure's per-tick allocations if it is over budget (also E08.S06 T1)
Notes: 19 Dec 2026: postponed in favour of the rebuild to real frames (PLAN, "Changed 19 December 2026"). Order if the budget runs short is in PLAN section 5. Plan: [PLAN.md](../../../Documentation/reports/graphics_overhaul/PLAN.md).
