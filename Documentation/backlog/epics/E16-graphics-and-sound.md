# E16 · Graphics and sound

Owner: Max's eye and the team's ears, the lead and agents | Roadmap: GR1 to GR13, SO1 to SO6, GR9 | Questions: —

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
Status: todo | Size: S | Owner: the lead | Milestone: M2 | Needs: E08.S01 | Roadmap: GR3, GR5
Done when: the figure shows the push and the body (GR3), the catapult's warning (the nose lifting and the round-up in the last half second) is visible, the board model has its flat tail and the 44 cm fin looks right (GR5).
- [ ] T1 GR3 and the catapult's warning
- [ ] T2 GR5: the board's rebuild and the fin's look
- [ ] T3 The 3D sail's twist and the mast's bend against video 07 (26 Nov, tools/video/sail_flex.py): the real head twist about 20 deg (16 to 26) against RigVisuals' 8 to 16; the masthead about 0.2 m to leeward at 1.8 m above the boom against 0.12 m at the head. Careful: more twist makes the sail look less sheeted in (Max's complaint of 26 Nov)

### E16.S08 · The water shader nicer
Status: doing | Size: M | Owner: the lead, Max's eye | Milestone: M3 | Needs: E17.S11 | Roadmap: GR15
Done when: Max finds the water nicer at Sotavento and on the lake, side by side with the pictures of 4 December (`.screenshots/sotavento_wind/`, 15 to 40 kt), from the follow camera and from a drone, within the water's graphics budget (E02.S07 T4).
- [ ] T1 Max names what looks wrong or plain (the colour, the reflections, the foam, the crests, the far water), with a screenshot each
- [x] T2 Research and a short plan: what good real-time sea shaders draw that ours does not (ideas to check: light through the crests, the sky's reflection by roughness, foam that lives and fades, finer detail close by), each with its cost in ms
- [ ] T3 Build the chosen ones; before-and-after pictures at 15, 25 and 35 kt
Notes: 4 Dec 2026, Max after the 15 to 40 kt pictures of Sotavento: "i think the quality of the shader can be nicer and better for the graphics". The sea's specific effects stay in E02.S07 and E16.S04; this story is the shader's general quality. 11 Dec 2026, Max: "the graphics and artwork now is a bit cartoony. not much but a little. i want the water to look more like real life". T2 done (Max's session; research only, nothing built): `Documentation/reports/water_look/RESEARCH.md` part 1 on `graphics/water-look` (from `physics/tail-fix-swell` 98acada). The colours stay (matched 27 Nov); what reads as a game: the foam (one flat white, edges of about 2 pixels, from the drone 81 to 92 % of the white patches 4 pixels or less: `foam_patches.py`), no light and dark per wave (one mirror strength near and far and a fixed sky colour on every face), a plain gradient sky, no light through the crests, the Filmic curve with no glow or TAA. Plan: step 0 the shader's parts measured (E17.S11 T3), A the sky, the mirror near and far, the finish; B the foam and the crest light; C the fine waves from a baked spectrum; D (with E02.S07) foam that lives on the water, SSR. Each with its cost estimate; waits on Max's answers (the report's questions 1 to 5).

### E16.S09 · The draw and render distance at the sea spots
Status: doing | Size: M | Owner: the lead, Max's eye | Milestone: M3 | Needs: — | Roadmap: GR16
Done when: from the sailing camera and a drone at Sotavento, the waves' shape, the terrain, the buildings and the far coast reach as far as Max wants at the Normal step, Far and Very far add more, and the cost of each step is measured (with E17.S11).
- [ ] T1 Max says what ends too soon (the waves' shape, the land's detail, the buildings, the far coast), with a screenshot
- [x] T2 Find each limit at Sotavento (to check: the camera's far plane, 35 km at Normal; the wave mesh, which `DrawDistance` leaves alone on lake-type water (240 m); the terrain's grids, near 12 km at 5 m and far 48 km at 30 m, and their detail; the buildings' and props' visibility; the fog)
- [ ] T3 Let the sea spots follow the draw-distance setting (the wave mesh's size, the detail threshold); raise Normal where it is cheap; the cost per step
Notes: 4 Dec 2026, Max: "the render distance and draw distance are low". The setting (GR13, 6 Nov) was built for the open water and the lake; the sea spots came after it. 11 Dec 2026, Max again: "draw and render distances are really poor as wel". T2 done from the code and the 4 Dec pictures: `Documentation/reports/water_look/RESEARCH.md` part 2. Found: a seam where the near land (12 km at 5 m) meets the far land (48 km at 30 m): a wall, a broken ridge and sky showing through (`drone_25.png`, left; likely the 100 m mesh step beyond 5 km against the far land's 30 m, more than the 25 m skirt); only the camera's far plane follows the setting at a sea spot (the waves' shape 240 m, the land's mesh ranges and the shadows' 3 km are fixed); the far photo 23 m a pixel. The haze is about a 30 km visibility day (Koschmieder), not the cause. Plan: D1 the seam (a bug), D2 the setting moves the land's ranges and the wave rings, D3 a sharper far photo, D4 the haze as the day's (P5). Waits on Max (questions 6 to 8). 11 Dec 2026, Max: "there is a square around the camrea witch is way to small. i think times 4 is better or lods". Built (not committed): at a sea spot the wave mesh's rings go on to 960 m (8 m cells to 480 m, 16 m to 960 m: `OceanNode.SEA_SPOT_RINGS`, four times as far; the lake keeps 240 m, where a wider mesh would lay water over the valley below the lake); its shape flattens over its last tenth (the swell and the long chop kept their full height to the edge, then stopped); the far plane leaves out the near square (it was drawn under it for nothing) and lies flat at the still water's height (its 100 m cells carried an aliased swell). The graphics card at Sotavento, 25 kt, this laptop (RTX A1000, on mains power): follow camera 7.50 -> 6.48 ms, a drone 25 m up 7.89 -> 7.51 ms (the four times wider mesh alone: 7.82 and 8.75). Pictures from 25 and 60 m up: the square's line gone, the whitecaps thin out with the distance. Seen and left for E16.S08: far out the swell shows as long regular stripes.
