# E01 · Physics: the feel

Owner: Michiel (every change in `Game/sim/` needs his OK, a spec update and `tools/test.sh validation`) | Roadmap section: PH | Questions: Q6, Q7, Q8, Q9, Q10

**Goal.** The physics of every component (sail, board, fin, sailor, wind, water, waves) is correct for the player to feel, efficient enough for a fleet, and proven by measurements against sources. Priority one of the whole plan (Max, 6 November 2026): this epic runs alongside every version.

**Done when (1.0).** The validation suite is green, or every red test is replaced by a target with a source; a polar per catalogue board and sail at three sailor weights agrees with published GPS speeds; Max's feel checklist (E01.S15) passes on every physics release; the sea spots' water (swell, depth, tides, current) is in the simulation; 32 boards step at 60 fps (E17.S01). Fin racing only: no foil in 1.0 (Q6 answered 6 November 2026: not in 1.0, maybe a DLC later).

**Where things stand (6 November 2026).** A 6-degree-of-freedom simulation with its own integrator, in SI units, 3 substeps at 60 Hz: the sail from an iQFOiL wind-tunnel study (lift, drag, twist under load), the hull with ITTC friction, a planing strip model scaled to Savitsky, buoyancy on a grid, a fin that bends as a measured beam, a sailor as a point mass on spring legs with reflexes, a harness, the wind with gust patches from the Maloja's satellite pattern, Gerstner swell on the open water and fetch-grown chop on the lake (PH44 stages 1 and 2, on the play branch), the dive after a crest (PH43, in main). Everything is written up in `Documentation/PHYSICS_SPEC.md` (7,300 lines; 99 numbers marked "estimate", 128 "OPEN"). Not modelled: fin ventilation (the spin-out), a structural mast and boom, contact between boards, the sea bottom, tides, currents, foils. Eight validation tests are red (accepted on 5 November until the autopilot improves). Nineteen physics files changed since main wait for Michiel's OK.

## Stories

### E01.S01 · Michiel's OK on the 6 November physics
Status: review | Size: S | Owner: Michiel | Milestone: M1 | Needs: — | Roadmap: PH44, PH45, GE8, GP2
Done when: every `Game/sim/` change on `play/6nov-evening` is read by Michiel and either OK'd, changed or switched off, so the branch can merge into main.
- [ ] T1 The lake waves in the physics (PH44 stages 1 and 2: `lake_waves.gd`, `lake_wave_field.gd`, `fetch_map.gd`, the hull's averaged view, the fin's depth fade; spec 9.17 and 9.18; the eight open questions in `Documentation/reports/waves/lake_waves_full.md`)
- [ ] T2 The feet's press as controls (`SimControls.feet_roll_press` and `feet_pitch_press`, `Documentation/reports/gameplay/gp2_feet_pressure.md` section 10)
- [ ] T3 The fall's bar: the seven numbers of PHYSICS_SPEC 7.7 (catapult 30°, fell back 32°, standing 50°, the pull share 0.2, the times), commit 702830b, and the felt heel in free fall (`Documentation/reports/autopilot/stay_on_the_board.md`)
- [ ] T4 The race fins' stiffness: they bend about 1.9 times the measured test fin at the same depth (`Documentation/reports/fleet_gear/fin_brands.md`); a data-only fix is in the report
- [ ] T5 The +2.3 ms per tick of `ph44/lake-full` even with the lake waves off: the cause found or accepted (the night run's part D re-measures the frame time)
- [ ] T6 The three observations from the sailor polish: the back foot at 100 % stalls a broad reach, the 30 Hz wobble of the sailor's centre of mass, the rig's one-tick rake and side flips
Notes: the diff is `git diff main..play/6nov-evening -- Game/sim/` (19 files, +1,565 lines). The lead reads it first and marks what to look at.

### E01.S02 · The eight red validation tests: a sourced target each, then green
Status: todo | Size: L | Owner: Michiel | Milestone: M3 | Needs: Q7, E01.S08 | Roadmap: PH16, PH17
Done when: each of the eight has a target with a source (a GPS track, a paper, a measurement of Max's board) and passes, or is retired with the reason written in the spec.
- [ ] T1 The polar speeds in the real-world bands (`test_polar_sweep.gd`, old targets: refit them from GPS data per wind strength)
- [ ] T2 The polar's shape (the 45° point slower than 40° with the upwind rail)
- [ ] T3 The top speed (14.67 m/s today; the target from real slalom GPS) Not Max's own tracks (Q52, 26 Nov: no); his numbers: Sotavento 50-55 out, 65+ km/h in on a downwind reach (Q53; km/h confirmed by Max).
- [ ] T4 The planing onset: 14.4 kn against the 8 to 10 kn band (the hull over the hump, E01.S08)
- [ ] T5 The fin's side force on the beam reach (745 N against the 100 to 650 N bound)
- [ ] T6 The push warning: the pushed 8.0 at 24 kt never catapults the 85 kg sailor (PH26: light wind too weak, strong wind too safe)
- [ ] T7 The skipper's 12 kt time on T1 (12:21 against 12:19)
- [ ] T8 The broad reach on waves (12.09 against 14.67 m/s)
Notes: the night run of 6 to 7 November (part E) records the eight names on the final tree. The test hygiene of PH36 (the catapult test's heel limit, the re-pinned fin test, the NaN of 782f3e5) belongs here too.

### E01.S03 · A real spin-out: fin ventilation
Status: doing | Size: M | Owner: Michiel | Milestone: M2 | Needs: — | Roadmap: PH6, PH35
Done when: pushing too hard on a reach can end in a sudden spin-out with warning signs a player can learn (the fin's hum, the tail going light), and the autopilot and the AI react to it.
- [ ] T1 The model from the research (`Documentation/reports/research/ph6_ventilation_ph15_wind_shadow.md`): a ventilated share as a state, inception past about 15° with an air path, spread over 3.5 to 7 chord lengths, the lift cut to 0.2 to 0.6, washout below about 2° at 10 m/s (Breslin); the two unsourced numbers (`vent_path_depth_m`, the washout time) marked as estimates. BUILT 27 Nov on physics/reality-fixes, off by default (FinConfig.ventilates; Max: "for reference"), spec 4 "Ventilation"; for Michiel's review
- [ ] T2 Seven tests from the research; the spec's section 4 and check T10 updated (27 Nov: tests 1 to 5 in test_fin_ventilation.gd, spec section 4; test 6, the spin-out scenario, and 7, Max's play-test, open)
- [ ] T3 The back foot's push against the fin (PH35) as the sailor's lever into the spin-out and out of it
- [ ] T4 The player's warning: the fin's hum stutters (SO1 exists), the tail chatters (GR1), the HUD says nothing (the design's rule 2)
- [ ] T5 The autopilot and the AI recover (ease, weight forward) and the fall records count spin-outs apart from catapults
- [ ] T6 The fin racers choose is the best one (Max's chart, Q56, 27 November 2026, at 90 kg): up to 18 kn 44 cm on 80+ cm and 8.0+; 18 to 22 kn 37 to 38 cm on 72 cm and 7.5; 20 to 25 kn 36 cm on 72 cm and 6.7 to 7.0; 22 to 27 kn 33 to 34 cm on 63 cm and 6.7 to 7.0; 25+ kn 32 to 33 cm on 62 cm and 5.7. In each setup's wind his fin beats two sizes up and down (`.sim_output/fin_chart/`, Documentation/reports/reality_fixes/PROGRESS.md, "Max's fin chart"). Without a real spin-out a too-small fin is never punished. First run (27 Nov, before the spin-out): 20 kt his 38 cm wins the reaches; from 23 kt the game always picks the smallest fin tried, 2 to 4 cm under his (his fin 0.8 to 3.8 % slower); 15 kt the size hardly matters, bigger a little better upwind. With the research's spin-out on (27 Nov, reference): it hardly fires on a reach (inception 15 deg against 3 to 4 deg of steady slip), the best fin moves without a pattern within the noise; a speed-dependent inception (the cavitation number near 0.9 at 15 m/s) is the likely missing piece
Notes: Max, 5 November: "this must be done". The catapult, the other risk of pushing, exists already.

### E01.S04 · The wind shadow simulated
Status: doing | Size: M | Owner: Michiel, the lead for the simulation | Milestone: M2 | Needs: — | Roadmap: PH15, PH42, RA31
Done when: the shadow's numbers in `config/wind_shadow_default.tres` come from a simulation, the shadow follows the casting board's apparent wind and turns the wind, and a board leaving a shadow at planing speed no longer catapults for no reason.
- [x] T1 A vortex-lattice run (AeroSandbox) of a sail's wake at the race's apparent winds; OpenFOAM only if the lattice disagrees with the books (done 13 November 2026 another way: a GPU wind tunnel, lattice-Boltzmann with the game's rig as its forces on the air, `tools/wind_tunnel.sh`; a board behind loses about 5 % of its wind at 5 m, 4 % at 10, 3 % at 20; the config set to it on Michiel's OK, option A: `deficit` 0.075, `full_until_m` 1, `stern_bend_deg` 3; [wind_tunnel.md](../../reports/ph15_wind_tunnel/wind_tunnel.md); PH15, in main since `merge/main-13nov-evening`)
- [ ] T2 `WindDisturbance.factor_at()` returns a wind change (speed and direction), not a scalar: the interface change for Michiel
- [ ] T3 The shadow's edge: a wake that widens and weakens over a few lengths; the sheet and the stance meet the returning wind (PH42, RA20's eight crowd catapults)
- [ ] T4 Max's crowd race (RA1's F3 Stop): does the shadow feel right, is 20 s the right penalty
- [x] T5 The shadow along the casting board's apparent wind, as a trail of puffs drifting with the true wind, bent 7° toward its stern (Richards et al. 2012 wind tunnel); length 20 m (Max, 13 November 2026: "this needs to be less, make it 20m"); `Game/race/wind_shadow_trail.gd`, `follows_apparent_wind` in the config; branch `ai/roundings-13nov` (not merged)
- [ ] T6 The more scientific model for later (Max, 13 November 2026: "a backlog add for more scientific approach for later"): the deficit and its decay from T1's simulation or a measurement instead of the books (deficit ∝ 1/√distance, Roncin and Kobus 2004); the header in the wake (about 5° close, T2); the safe-leeward and lee-bow gains (+2 to 3 % within a mast height); several shadows multiplied instead of added; the wake's drift speed (0.9 to 1.0 of the true wind); and checked against a windsurf sail, not only yachts (no wake data exist for windsurf, foil or kite rigs)
- [ ] T7 The skippers adapt to the trail (Max: "the skippers need to adapt. but that is for later"): `WindShadows.factor_from()`, the slalom start's clean-wind spot and the dirty-air tactics still guess the old cone straight down the true wind
Notes: Max, 5 November: "simulate the numbers". Research in `Documentation/reports/research/ph6_ventilation_ph15_wind_shadow.md` (section PH15). 13 November 2026: the research for the trail, with the recommended numbers per source, in `Documentation/reports/racing/dirty_wind_13nov/RESEARCH.md` (branch `ai/roundings-13nov`, pushed 13 November). The trail is on by default there (`follows_apparent_wind`), described in the physics spec's 8.11; Michiel to look at the length, the bend and the puffs' spacing (PH15).

### E01.S05 · The dive after a crest checked against video
Status: blocked | Size: S | Owner: Michiel, Max for the videos | Milestone: M2 | Needs: Max's videos | Roadmap: PH43
Done when: the kit's pitch after a crest in Max's videos matches the simulation's crest tables within the measurement's error, and the air lift's Kv and centre are no longer estimates (or are marked as such with the reason).
- [ ] T1 Max records or finds videos of slalom boards over crests (side view, known wind)
- [ ] T2 Frames and contact sheets with `Documentation/reports/playtest/video_frames.py`; the pitch read per frame
- [ ] T3 Compared with the sim's crest tables (`crest_analysis.py`); the Kv, the centre of pressure and the 20°/s reaction adjusted
Notes: PH43 is in main; this is its check (moved to later on 5 November because there is no video yet).

### E01.S06 · The push's risk in every wind: reaction time, light wind, the rail at planing
Status: todo | Size: M | Owner: Michiel | Milestone: M2 | Needs: E07.S01 | Roadmap: PH25, PH26, PH27
Done when: pushing is risky at 12 and 18 kt as in real life (Max), light wind is not too weak, and the rail's gain at planing speed matches Max's experience.
- [ ] T1 The sailor's reaction time in `Autopilot` (the felt apparent wind lagging), set by the dial and the persona; at 0 bit for bit the same (PH25)
- [ ] T2 Light wind: at 12 kt nothing the sailor does changes the speed or makes a fall; the cause shared with the planing onset (PH26, E01.S08)
- [ ] T3 The heeled hull's lift at short wet lengths (PH27, PH31's rolled plate): which way Max tilts a wide board and what it gains
Notes: Max, 5 November: "comes with the control improvement (GP2)".

### E01.S07 · Legs that give, and the slam on short waves: chop in the physics
Status: todo | Size: L | Owner: Michiel | Milestone: M3 | Needs: — | Roadmap: PH9, PH10, PH11, PH5
Done when: the board can slam and skip under a level body on short chop without overstated slams, so the lake's full chop and the sea's wind waves can be the default everywhere, and absorbing with the knees is an input.
- [ ] T1 The two-body sailor's legs that give in pitch and roll (A-17; spec 17.12 item 1)
- [ ] T2 The strips' slam on waves shorter than three hull lengths: the surface smoothed over the board's width, or a pressure-relief time (PH10)
- [ ] T3 The knees as an input (`SimControls`), for the timing button of E07.S07 (PH5)
- [ ] T4 The open water's wind-made chop and airtime as the default sea (PH11): a board launched off a crest, the fin out, the landing
- [ ] T5 The two manoeuvre cases that still fall on the swell, and the beat that loses a third of its speed on the swell (spec 17.12 item 3)
- [ ] T6 The legs' tune from the reality check (25 Nov 2026, branch physics/reality-fixes): the legs at 1.2 Hz and damping 0.9 resonate with the lake's chop (0.8 to 1.25 Hz), the body moving about as much as the board; 0.4 Hz and 0.4 measured on the lake chop: pitch 1.21/1.56/3.21 to 0.61/0.86/1.06 deg, the knees about 5 cm as in video 07, the full matrix clean. 26 Nov: set in the config (0.4 Hz, 0.4), spec 7.5; the reality check: knees 4.7/5.0/5.8 cm (close), the lake pitch 0.61/0.86/1.06 deg (under video 04's 1.7, whose chop is rougher and not measured); the race gear's gybes at 24 and 30 kt fall more (E01.S09 T5; gybing is for later, Max). To do: Michiel's OK, Max's play-test (Documentation/reports/reality_fixes/PROGRESS.md) Built on the branch 26 Nov (439ac42: config, spec 7.5 and section 16, tests); waiting for Michiel's OK and Max's play-test. 26 Nov, late: the body tracker read video 07's legs on every frame (tools/video/pose_track.py): they work 1.6 to 3.0 cm, not 5 (the 5 cm followed the board's nose, which pitches), and the body moves 0.71 of the board at the feet, in step with it (correlation 0.58). The 0.4 Hz / 0.4 legs work 4.5 to 5.6 cm and bob against the board (correlation -0.27 to -0.56): the worst fit of the leg sweep; 0.6 to 0.8 Hz at damping 1.0 fit best (0.8 / 1.0 also falls in 2 gybes of 6, not 4). Max's choice, then Michiel's OK (Documentation/reports/reality_fixes/PROGRESS.md, 'The body tracker'). SET 26 Nov, late: 0.8 Hz / 1.0 (Max: the choice is mine from the measurements); 54 matrix cases flat and in waves without a fall; waiting for Michiel's OK and Max's play-test. Max's play-test 26 Nov, late: "the small chop does good".
Notes: this gates how much chop E02 may put under the board.

### E01.S08 · The hull over the hump: the planing onset, the wet length, the clip
Status: doing | Size: L | Owner: Michiel, Max for a photo or a tank measurement | Milestone: M3 | Needs: — | Roadmap: PH16, PH30, PH31, PH32, PH34
Done when: the board planes at the real 8 to 10 kn, rides on 0.6 to 1.0 m of wet length without bouncing, and the strips' "no pull" rule (A-05) is replaced by something measured or by a hump moment of its own.
- [ ] T1 A measurement of a rockered planing bottom (a tank test paper, or a side photo of Max's board at speed against the probe's wet length)
- [ ] T2 The clip (A-05) and the push's centre settled; the strips' damping anchored at a flat plate's scale (PH31)
- [ ] T3 The low-trim bounce understood (the rig's pitch lag held 40 s then bounced)
- [ ] T4 The weight forward until the board has way on (PH32); the nose that spears where Max's rears (PH34)
- [ ] T5 The polar and the onset tests green (E01.S02 T4, T1)
- [ ] T6 The wet length against video (25 Nov 2026): 0.5 to 0.7 m measured from the side (videos 04, 06) against 1.08 m in the game at 24 and 30 kt on race gear (tools/video/reality_check.py); it does not follow the rig. With the rig held rake-first (24 deg windward lean, as the autopilot's Helm.hold_rake_first) the board trims nose-down and rides on 1.2 to 1.3 m: the lift of a realistically held rig first, then rake-first steering for the player and the rake stop near 35 deg (videos: about 31 deg)
- [ ] T7 The sailor's forces against video (26 Nov 2026, Claude Doc "Windsurf video analysis", tab "The sailor's forces"; tools/video/sailor_forces.py): sideways the game matches (pull 0.9 x weight, the rig carries 60 to 68 %, the feet push 540 N to leeward); fore and aft, 0.6 m of wet length needs the sailor's centre of mass about 0.25 m behind the tail (game 0.04 to 0.13 m, hang-back 0.29 to 0.37 of 0.8 m). The fin's up-push (126 to 132 N, mostly the bend's tilt; Max: real fins lift the nose) is answered by the game's sailor standing further back: with --fin.bends=false the fin pushes 20 N, the sailor stands 0.09 m further forward, the wet length stays 0.95 m. The feet sit at the straps' held limit (88.5 N m; 71 with a stiff fin). Next: find what stops the hang-back (trim by feel or the low-trim bounce, T3)
- [ ] T8 The measured stance tested on flat water (26 Nov, fb47f3b): the rake stop 35, a stiff fin, the front foot's held pull 450 N and the trim aim 4.5 put the board on 0.39 m of wet length (friction 176 -> 62 N), but it porpoises (pitch SD 0.87 deg at 0.4 Hz), is no faster and the sailor falls at 24 kt: the hull's stability at the real 3 to 4 deg of trim is the lock (with T3). Commands and table: Documentation/reports/reality_fixes/PROGRESS.md
- [ ] T9 The yaw balance: the game holds a straight course at about 17.5 deg of rake (8.8 with the weight back) where the videos show about 31; opening the rake stop changes nothing. In the game 551 of the sail's 572 N sideways goes through the hands and the feet at the back strap (yaw -651 N m) against the fin (+614), the mast foot about 0. Why does a straight course need so little rake? (Michiel; Q55). Rake-first steering for the player waits for it (E07.S12 T8)
- [ ] T10 The nose lifted by the front foot (Max, 26 Nov, Q54): "mostly pulling towards you with the front foot, and in combination with more side pressure on the fin you can fully lift the nose up 20+ degrees or more". In the game the front foot's held pull is 150 N (88.5 N m through the straps' 0.59 m) and, as a couple between the feet, it cannot change the board's trim with the weight standing still (SailorConfig.front_foot_pull_held_n); 450 N in the stance test (T8) put the board on 0.39 m but it porpoised. With T8, T9 and Q55 for Michiel: where the front foot's pull and the fin's side load go in the board's pitch balance Max's play-test 26 Nov, late: "the fin lifting straight up is frustrating me": NEXT JOB. In the game the bent fin's side force pushes the tail up (126-132 N, the bend's tilt; switch --fin.bends=false) and lifts the board flat; real boards lift the nose (front foot's pull + fin side load, Q54). 27 Nov: Max saw "it is lifted at the fin and nose is in the water". Measured: the bend costs 0.0 to 0.2 deg of pitch on flat water but 0.4 to 0.8 in the lake's chop, where the rider never moved back (the chop's own pitching, 8 to 14 deg/s, read as the board's bounce). BUILT on the branch: the sailor lifts a low nose in a bounce (SailorConfig.trim_aft_when_spearing, faded out from 12.3 to 13.5 m/s with the trim aim): lake chop pitch 0.17/0.70/0.18 -> 1.58/1.57/0.84 deg, the wet front 1.5 -> 1.2 to 1.35 m, 3 to 6 % faster, no falls; the bend then costs 0.1 to 0.5 deg; the open sea unchanged; race gear on the autopilot at 30 kt in waves slower (15.3 -> 11.3 m/s). Two test limits moved by Max (for Michiel). Waiting for Max's play-test and Michiel's OK; the real 0.5 to 0.7 m wet length still needs T3/T8 (Documentation/reports/reality_fixes/PROGRESS.md, "The fin lifting the tail").
Notes: the hull reports: `Documentation/reports/ph28/hull_balance.md`, `hull_suction.md`, `review_hull.md`; the tool `Game/dev/pitch_budget.gd`; the local draft branch `archive/hull-bounce-draft-30oct`.

### E01.S09 · Pumping, and the gybe's flip
Status: todo | Size: M | Owner: Michiel | Milestone: M3 | Needs: E01.S08 | Roadmap: PH39, PH4, GP9
Done when: a sailor can pump onto the plane from a deep course (as a real sailor does on a broad reach from rest), and a gybe flipped too early stalls while one flipped too late backs and catapults, measured at 12, 18 and 24 kt.
- [ ] T1 The pump as an input: the sail swept to windward and back, the stroke's apparent wind and burst of drive, limited by the sailor's effort and the sail's size (PH39)
- [ ] T2 The gybe's timing measured with `SimControls.hold_side` (GP9: a harness of its own)
- [ ] T3 The flip in the physics checked; changed only if it does not stall and back as it should (PH4)
- [ ] T4 The autopilot and the AI pump out of a lull and off the line (RA: the 12 kt start)
- [ ] T5 The planing gybe against video (25 Nov 2026): videos 01 and 02 plane through with a 0.6 s flip; the game drops off the plane for 0.4 to 1.4 s and the sailor falls in the beam gybe at 24 kt on race gear (tools/video/reality_check.py). With the softer legs (0.4 Hz, 0.4; E01.S07 T6) the race gear's gybes at 24 and 30 kt fall in 4 of 6 cases (1 of 6 with 1.2 Hz, 0.9; no frequency 0.4 to 0.8 Hz with damping 0.4 to 1.0 did better than 2 of 6). Why: the posture's own height steps 17 to 24 cm at the gybe's entry (the sailor coming out of the hike), and the same soft spring that lets the chop pass carries that step: it overshoots past the knees' 0.25 m stop, the stop kicks the light hull out of the water, it slams back and rolls over. Proposed fix: the posture's height as the sailor's active move (the body follows it at a limited rate, with that rate fed to the legs' damper), the soft spring only for the deck under the feet. Gybing is for later (Max, 26 Nov 2026); the numbers in Documentation/reports/reality_fixes/PROGRESS.md 26 Nov, after the twisted sail's later stall: all four race-gear gybes fall in the reality check.
Notes: the player's keys are E07.S05 and E07.S06.

### E01.S10 · Contact between boards, and the bottom under the fin
Status: todo | Size: M | Owner: Michiel | Milestone: M2 | Needs: Q9 | Roadmap: PH12, PH13
Done when: two boards that meet push each other apart, lose speed and may fall, a mark can be hit, and a fin touches the bottom in shallow water, all from the simulation.
- [ ] T1 A soft contact force between hulls (and with a mark): a short push and a loss of speed; the rig's contact as a second step (PH12)
- [ ] T2 A depth the simulation can ask for, so the fin (0.38 m) touches the lakebed near the shore; the scene's shore stop retired (PH13)
- [ ] T3 The game's side: the rules count the touch (E11.S01), the HUD shows "contact", the LAN carries it (E12.S02)
- [ ] T4 Option: damage (a broken fin, a torn sail) only as a career setting (Q9 c)

### E01.S11 · The mast foot and the fin root belong to the board; masts and booms per size
Status: todo | Size: S | Owner: Michiel | Milestone: M5 | Needs: E06.S04 | Roadmap: PH40, PH33
Done when: the physics reads the mast track and the fin box from the board (so a 2.44 m board balances as it should), and the rig's mass and stiffness follow the mast and boom of the sail's size.
- [ ] T1 `BoardConfig`'s mast track and fin box used by `windsurfer_sim.gd` instead of the sail's and fin's own positions (PH40)
- [ ] T2 The rig's mass per sail size from the gear table (the real 12.4 kg question of PH33: how a rider handles a heavy rig in irons)
- [ ] T3 The mast's bend per size inside the twist formula (the 140 Pa estimate per size replaced by a rule with a source)

### E01.S12 · The sea in the simulation: swell, depth, tides and current
Status: todo | Size: L | Owner: Michiel, with the lead | Milestone: M3 | Needs: Q14, E02.S02 | Roadmap: PH44, PH11
Done when: the sim's water interface gives a sea spot its swell, its depth-dependent waves (from E02's offline SWAN fields), a water level that moves with the tide and a current field, and the board, the fin and the sailor answer to them.
- [ ] T1 `WaterSurface` with a depth field and a current field (a slow vector field per spot); the hull's and fin's velocities relative to the moving water
- [ ] T2 The swell from E02's wave fields in the physics (the trains per area, not one Gerstner set for the whole sea)
- [ ] T3 Shoaling and breaking as the hull sees them: a steeper, faster face near the beach; a broken crest as foam and a push (a stand-in with a source)
- [ ] T4 The tide as a water level over the day and the current's turn (for Brouwersdam and Fuerteventura); the river's current for the Gorge
- [ ] T5 The AI and the autopilot sail with a current (the laylines move: E09.S06)
Notes: the physics' sea stays a CPU function of place and time (the research's decision), computed offline per spot.

### E01.S13 · Polars per gear and per sailor weight: the yardstick
Status: todo | Size: M | Owner: the lead, Michiel for the sources | Milestone: M5 | Needs: E06.S04 | Roadmap: GE7, RA21, PH14
Done when: every catalogue board and sail has a measured polar at 12, 18 and 24 kt for three sailor weights, compared with published GPS speeds per class, and the AI and the time trial read it.
- [ ] T1 A night of `tools/push_check.sh --gear_sail --gear_board` over the catalogue (on the second machine, Q45)
- [ ] T2 Published GPS speeds per board width and sail size (GPS-Speedsurfing, PWA tracker data) as the real-world bands
- [ ] T3 The polar table in `Game/config/gear_polars/`, read by the skipper (RA21) and the AI's gear choice (E06.S07)
- [ ] T4 The sailor's weight as a physics choice (Q34): the polars at 65, 80 and 95 kg

### E01.S14 · Code follow-ups and the spec's hygiene
Status: todo | Size: S | Owner: Michiel | Milestone: any | Needs: — | Roadmap: PH19, PH20, PH21, PH22, PH23, PH29, PH36, TE7
Done when: the listed follow-ups are done or closed with a reason, and the live spec is the models, the numbers and the checks (the history in a companion file).
- [ ] T1 The hands' cost: `best_alpha_deg()` searches 21 angles every tick (PH19; the first lever of the big fleet)
- [ ] T2 The fin's sea queries (PH20), `reset()` leftovers (PH21), the buoyancy grid rows (PH22), spray drag (PH23)
- [ ] T3 The body breaks beyond its numbers: a test that reproduces the NaN of 782f3e5; the model degrades instead (PH29)
- [ ] T4 The test hygiene of the three reviews (PH36)
- [ ] T5 The spec split: sections 12, 13, 16 and 17 to an archived companion, links rewritten and checked (TE7, Michiel's call)

### E01.S15 · The feel checklist: what Max ticks on every physics release
Status: todo | Size: S | Owner: Max, written by the lead | Milestone: M2 | Needs: Q7 | Roadmap: RA1, MA1, GR6
Done when: a one-page checklist of pass/fail feel checks (the push's risk per wind, the rail, the gybe, the catapult's warning, the chop, the waves, the lake's wind) exists, each with the condition and the expected feeling, and is filled in for every play build.
- [ ] T1 The checks collected from the play-test reports (`Documentation/reports/playtest/`, the gameplay reports' checklists)
- [ ] T2 The form in `Documentation/backlog/feel_checklist.md` with the build's name and the date per column
- [ ] T3 First filled for the 0.2 build

### E01.S16 · Later: the windward bank in a carve, the yaw flutter, the run angle, the old gust sines
Status: todo | Size: S | Owner: Michiel | Milestone: later | Needs: — | Roadmap: PH37, PH38, PH41, PH24
Done when: each is fixed or closed with a reason.
- [ ] T1 The powered board does not bank to windward in a carved head-up (PH37)
- [ ] T2 The 30 Hz yaw flutter on the steady 18 kt reach (PH38)
- [ ] T3 The race's best run angle 10° deeper than the polar's (PH41, a skipper fact)
- [ ] T4 The sine gusts' jump every period, only if the sines are played again (PH24)

### E01.S17 · Downwind: the board cannot hold planing speed at 135° in Silvaplana's conditions (core physics)
Status: todo | Size: L | Owner: Michiel, the lead builds the tests | Milestone: M2 | Needs: Max's GPS tracks (T5) | Roadmap: PH46
Done when: the sail's drive and the board's drag are each checked against a written source, the polar at Silvaplana has no cliff between 120° and 135° (today 56 km/h in the gusts at 120°, 31 to 33 at 135°), the 117 L / 7.5 m in a 24 kt gust (10 m) makes 50 to 55 km/h across and 55 to 60 at 120 to 135° after a flying start, upwind matches Max's reference, and every regression suite is green or re-baselined with Michiel. The full issue, the evidence and the tests: `Documentation/reports/autopilot/lake_speed/ISSUE_downwind_physics.md` (branch `autopilot/lake-speed` until merged). Max (7 November 2026): "this is the core physics so it needs to be 100% right"; check upwind too.
- [x] T1 P1 the tow test: the board's drag curve 15 to 70 km/h, three gear combos, against a reference drag curve (done another way on 7 November: against Savitsky, see the notes)
- [ ] T2 P2 the sail sweep: lift, drag and drive per apparent wind and angle of attack; the controller's 18° against the best drive
- [ ] T3 P3 the polar at Silvaplana: 45 to 165°, 14 to 26 kt, flat and waves, 0.98 and 1.225 kg/m3, from rest and flying
- [ ] T4 P4 the upwind check: pointing, speed and speed made good at 45 to 65° (today 45° cannot be held, 55° 23 km/h)
- [ ] T5 P5 the real reference: Max's GPS tracks at Silvaplana with the station's wind, a measured polar
- [ ] T6 P6 the regression: unit, check, validation (the polar sweep re-baselined), the night and lake suites, the AI race tests, LAN; then the autopilot retuned
Notes: the 7 November audit (branch `physics/realism-7nov`, report `Documentation/reports/physics/realism_audit_7nov2026.md`). T1: a tow in the game could not be built (with no pull on the hands the posture came apart), so the game's hull in 20 sailing states (the 120 L board, 12 to 24 kt, 45 to 135°) was compared with Savitsky's (1964) planing method for the same load and centre of push (`Documentation/reports/physics/savitsky_check.py`): the game's drag over Savitsky's is 0.97 to 1.01 on the reaches, 0.93 to 1.08 broad, 1.0 to 1.18 upwind. The hull's drag is not the cause; the open question is the attitude (the water's push 0.8 to 1.4 m from the tail, Gourlay's RS:X 0.6 m: 15 to 30 % less drag), decided only by a measured trim or wet length. T4 started: upwind 21 to 38 km/h at 48 to 58° after a flying start (20 and 24 kt, flat water); the fin's flat-plate drag at every slip was a fault (it belongs past the stall only), the fix is a switch, off (E01.S19). Whether upwind is too slow waits for T5.

### E01.S18 · The start's spin: a buried bow pivots the board off the wind at low speed
Status: todo | Size: M | Owner: Michiel, the lead measures | Milestone: M2 | Needs: — | Roadmap: —
Done when: a start from rest on Silvaplana (the player's board, Max's settings, recorded headless with the session recorder) no longer pivots off the wind more than a bar Michiel and Max set (today about 30° at first, about 15° either way since the low-speed fix), the water's yaw moment on a buried bow is checked against a source (or an estimate labelled as one), and the 6 November build's start is the "before".
- [ ] T1 The start re-recorded and the moments logged (today at 2.5 s and 7 km/h the nose is 0.24 m under and the water's yaw moment is 280 to 413 N m; the autopilot's helm at its stop cannot hold it)
- [ ] T2 Which part of the hull model gives the yaw (the bow's side force and its lever), and what the real one would be
- [ ] T3 The fix, switchable, before and after over several start times; the lake suite's starts and the night suite's guards
Notes: found 7 November 23:40 with the session recorder (E17.S10); the 6 November evening-keys build (f72f565) does the same, so it is old hull physics, not this week's controller. Max: "much much better, in the beginning there was a little thingy", then "leave it" (for now).

### E01.S19 · Michiel's review of the 7 November physics switches: the balance stance and the fin's plate drag
Status: review | Size: M | Owner: Michiel | Milestone: M2 | Needs: — | Roadmap: —
Done when: Michiel has read `physics/realism-7nov` (the audit report and its commits) and decided for each switch: on, off or retuned. If one goes on, the steering and the autopilot are retuned on it and every suite is green.
- [ ] T1 The balance stance (`SailorConfig.stance_dive_full_deg`; Settings > Sailing > Balance stance (test)): the strong starts' dive -13 to -10°, planing 8.1 to 5.8 s, the reaches the same; but rare falls in turns. Max plays it on and off first
- [ ] T2 The fin's flat-plate drag only past the stall (`FinConfig.cd_plate_post_stall`, after Viterna and Corrigan 1982): upwind +0.7 to +0.9 km/h, the beam reach the same; switched on, the Shift tacks fell and the AI was slower, so the steering needs retuning on it
- [ ] T3 The branch merged with the team after the review (the controller part is E07.S12)
Notes: branch `physics/realism-7nov`, pushed (9e97706 on 8 November), from `autopilot/lake-speed`. Both switches are off by default, so the physics is bit-for-bit as before until Michiel decides.

### E01.S20 · The sail's twist beyond its data, the legs' porpoise on flat water, the waves' cost
Status: todo | Size: M | Owner: Michiel | Milestone: M3 | Needs: — | Roadmap: —
Done when: each of the three is checked against a source or a measurement and fixed or closed with a reason, with before and after numbers.
- [ ] T1 The sail's twist under load: the law 1/(1+q/125) is fitted to the wind tunnel's 8 m/s and used up to 17 m/s; find data at higher apparent winds, refit or bound it 26 Nov: measured from video 07 from ahead (tools/video/sail_flex.py): a head twist of about 20 deg (16 to 26), the game's 3D sail draws 8 to 16; the twisted sail now stalls later above the tunnel's 8 m/s (SailConfig.twist_stall_shift_deg 11 from twist_stall_shift_from_pa 39 Pa, spec sections 2 and 16, 4a93408, for Michiel's OK); the twist law itself is still the 8 m/s fit.
- [ ] T2 The legs: at 135° on flat water the board porpoises (the legs at 1.2 Hz, damping 0.9); softer legs removed it in the audit; choose the numbers from a source and check the chop (E01.S07)
- [ ] T3 The waves' cost in a steady wind (17 to 24 % downwind, 11 to 14 % across): against a source or Max's GPS tracks (E01.S17 T5) Max (26 Nov, Q53): with good timing and the legs absorbing, small chop costs almost nothing; big swell and chop a lot: at Sotavento 50-55 going out against the waves and 65+ coming in (km/h, Max confirmed: about 15 to 25 % slower going out). Not his GPS tracks (Q52: no).
Notes: the 7 November audit's findings D and E and the legs, `Documentation/reports/physics/realism_audit_7nov2026.md`.

### E01.S21 · The lake's north-east corner: a board on starboard crawls
Status: todo | Size: S | Owner: Michiel | Milestone: M2 | Needs: — | Roadmap: —
Done when: it is known why a board on starboard in the north-east of Silvaplana (game x 850 to 1050, z -940 to -1100, 14 to 16 kt at the sail) crawls at a close reach with the fin slipping 7 to 44 degrees and falls off at a standstill, while on port at the same spot it does 6 to 9 m/s; fixed, or explained and left.
- [ ] T1 Reproduce on `ai/skipper-heads-8nov`: `run_race.gd -- --course=iq_pd3 --map=lake --time=14:30 --skippers=persona:hana --spawn=anywhere --spawn_seed=20 --seed=1 --trace=Hana`
- [ ] T2 The cause: the lake's own waves at the long-fetch end, the local wind, the depth
Notes: found 8 Nov 2026 evening by the start-from-anywhere suite (three boards trapped; Bruno fell 12 times on I2). On open water port and starboard are equal (upwind 6.99 against 6.92 m/s, the fin slip 6.5 against 6.2 degrees). Report: `Documentation/reports/racing/heads_8nov/RESTART.md` on `ai/skipper-heads-8nov`.

### E01.S22 · Sheeting in lifts the tail and slows the board
Status: review | Size: M | Owner: Michiel | Milestone: M2 | Needs: the gamepad build (`gp/gamepad-1dec`, RT sheets directly) | Roadmap: GP5
Done when: sheeting in toward the trim that drives the most is faster, not slower, on a planing reach, and the tail stays down; measured with `tools/pad_check.sh --tasks=trim`.
- [x] T1 Max, 1 December 2026, playing the gamepad's direct sheet (RT): "more sheet in is slower because than tail lifts uo". Find why the sail's pull lifts the tail (the rig's pitch moment, the mast foot's force, the feet's trim) and what a real board does. Done the night of 3-4 Dec 2026: the chain (full sheet -> the sail's force jumps -> the board rolls to leeward -> the heeled, bent fin flicks the tail up -> the nose drops), on a pitch balance that rides on 1.0-1.6 m of wet bottom; Max's chart (Q56) as the real-world test; `Documentation/reports/fin_tail/REPORT.md`
- [ ] T2 The fix, with Michiel's OK, the spec and `tools/test.sh validation`: candidate B on `physics/tail-lift-3dec-candidate` (no sail give-back near full sheet in all 37 sails: `twist_peak_share` 1.0; the strip-by-strip fin on): Max's chart's full-sheet falls 57-80 % -> 13-30 %, the gamepad's trim job 6 -> 1 falls, the matrices clean; 14 tests to re-pin (REPORT.md "For Michiel"). Its cost: light-wind planing later (12 kt beam reach 11.4 -> 8.2 m/s; the gamepad at 12 kt no longer planes) and about 1 m/s slower on the default gear at the same sheet. Candidate C (`twist_peak_fade_to_pa` 100: the give-back as measured up to 39 Pa, none by 100 Pa) is between the two (chart falls 27 %, 12 kt beam 9.6 m/s), so see T7
- [ ] T3 Max's play-test of A (`source/WindsurfingMMZB-play-3dec2026-record`) against B (`...-4dec2026-tail-B`), recorded (LB marks the tail lift)
- [ ] T4 The rider's active pitch control (front foot, mast-foot pressure) so the board can ride on its tail beyond Savitsky's porpoising limit, as a real sailor holds it (the control phase, Max: "first the physics than the control of the physics")
- [ ] T5 The feet's sideways hold (`feet_moment_max_nm` 120 N m, an estimate) from a source: it limits B's remaining falls in waves (200 / 300 N m: Max's chart in waves 33 -> 16 / 7 %)
- [ ] T6 The numerical blow-up on race gear in waves at 24-30 kt (old physics too): `SimRigidBody.integrate` with an infinite spin (sim_rigid_body.gd:317)
- [ ] T7 The rig's trim as part of the setup (Max and Michiel decide; REPORT.md, Michiel's question 1): full and eased in light wind (the tunnel's eased sail, with the give-back), flat with the outhaul on in strong wind (no give-back, as Max's chart shows), set on the beach for the day's wind or by the sail size; this would keep A's light-wind planing and B's strong-wind fix. A fade by wind pressure (candidate C) cannot do it, because once the board planes the sail meets a strong apparent wind even in light true wind
- [x] T8 The plan to really fix it, and its phases 0 to 3 built (Michiel's session, 4 to 5 December 2026, branch `physics/tail-fix`; `Documentation/reports/tail_fix/FIX_PLAN.md`, the morning report at the top of `PROGRESS.md` there). Three causes, each fixed at its source: (1) the calculation: the feet's roll reflex worked out from the roll rate of the step before threw a hull on its tail (0.59 kg m2 of roll inertia) back and forth, the "porpoising" every session since October met; `SimConfig.implicit_damping` (on, Michiel's OK; spec 17.15), no extra steps. (2) Not the sail (the tunnel's figure shows the give-back for the race trim too: no candidate B, T2 and T7 are not needed for this), but the fin: its one flex measurement (a 37 cm fin of 300 cm2) had been attributed to the wider default fin, so every brand's race fin was half as stiff as the fin it is and lifted the tail (`FinConfig.flex_test_span_m`, `flex_test_area_m2`; spec section 4). (3) The rider: the front foot at Max's 250 N, a fast board let onto its tail on smooth water (spec 17.16). Max's chart on flat water: wet length 1.26 -> 0.81 m, pitch -0.19 -> +1.75 degrees, full sheet held 9 -> 14 of 15, sheeting in adds speed in 90 % of the steps (65 %); the hold-out half agrees; the reality check's wet length passes (0.73 m against the videos' 0.60 +- 0.15)
- [ ] T9 Michiel reviews the tail fix (5 December: reviewed the preview, "working quite fine", four points: T13) (the fin's attribution, the rider's numbers, the tests re-pinned: `Documentation/reports/tail_fix/PROGRESS.md`, "Decisions I took for you to review") and Max sails it: `tools/play_tail_preview.sh` against `--old=1`, on flat water or small chop at 16 to 25 kt on gear that fits the wind
- [ ] T10 Waves: the nose still rides down in the open sea (-0.3 to -1.1 degrees, 1.3 m wet). Found on 4 December: after the start the bounce lock (`bounce_tolerance_dps` 1.7 deg/s) freezes the rider forward, because it reads the waves' own shaking as porpoising (a real rider rides through about 16 deg/s, video 04). A candidate is built and off (`rough_lift_fade_from_ms` / `_to_ms` 15 and 17 m/s, spec 17.17; `tools/play_tail_preview.sh --waves=1`): on gear that fits, +0.9 to +1.5 degrees in chop with no fall in 45 runs, but the gamepad's overpowered rider at 24 kt falls 27 times instead of 17. Max feels it, Michiel decides
- [ ] T11 The board's roll in the air off a crest, the real cure for waves at 25 kt and up (with T5): in a traced fall the hull is out of the water for 0.2 to 0.3 s and the fin with the rider's sideways push rolls it with 150 to 320 N m against the feet's 120 N m. Measured on 4 December (the 25 and 28 kt gear nose-up, 18 runs an arm): 7 falls; the feet's hold at 200 or 300 N m changes nothing (7 and 6: T5 is not the lever on this board); the legs' damping halved 3; the fin's ventilation on (PH6, `FinConfig.ventilates`) 2. But on the gamepad bench ventilation with the waves' candidate is worse (42 falls against 27; ventilation alone 16 against the game's 17): an overpowered board with its nose up spins out. So: Michiel reviews the ventilation model on its own, and the nose-up ride in waves needs a rider who eases when overpowered
- [ ] T12 What the fix leaves open (PROGRESS.md, "What is not fixed"): the flat-water speeds at the top of what sailors report (a source for any drag first); the rake on a straight course 11 degrees against the videos' 31; the last stretch of wet length (0.81 m against 0.5 to 0.7: the air under the nose in a cross wind); the start in 30 kt on a sail too big for it; the AI's speed table (`skipper_polar.tres`, the T1 start test is red until it is re-measured); what the gamepad's LT should do now that the technique rides on the back foot by itself
- [x] T13 Michiel's review of 5 December 2026 (the back foot bounces the tail out about the wrong pivot; test on Max's new waves; realism, not falls only, with a suite against the videos; flat water works). Built on `physics/tail-fix-swell` (Sotavento's sea merged in): the realism suite (`tools/realism.sh`, 29 rides from three starts, 38 rows each with its real number and source: `Documentation/reports/tail_fix/REALISM_SUITE.md`), and the rider's balance (`SailorConfig.pull_tips_the_body`, on; spec 17.18): the sail had pulled the rider 50 % harder than the body's weight can hold, the feet made up the rest for nothing, and the fin lifted the tail. Now the pull the weight cannot hold lifts the body and the hands let the sail slip; the game's rider pulls what video 07's rider pulls (9.3 against 9.2 N/kg, 63 against 68 % of the weight on the boom). Michiel's setup: the tail out of the water 27 to 40 % -> 1 to 3 %, LT's see-saw gone; the suite's strict rows 27 -> 49 of 101; flat water's falls 8 -> 0, Sotavento's 37 -> 18. For Michiel's OK
- [ ] T14 Max's waves (Sotavento, 5 December 2026, spec 17.19): the board planes half the time at 16 to 21 kn (Max: 27 to 35), see-saws on its tail and slaps the whole bottom down 1.5 times a second, and 23 of 28 falls are the bare hull (0.35 kg m2 in roll) spun by the fin past the ankles' 120 N m. Tried and not adopted: the rider riding through the chop, the weight back, the ventilation, the feet's hold. Built and off: rule 1 (`launch_shares_momentum`, the launch lock of 7.6 kept angular momentum: the sea's pitching 3.1 -> 2.5 degrees) and rule 2 (`launch_holds_roll`, the kit rolls as one in the air: the open sea's falls 4 -> 0, Sotavento's 18 -> 9 to 15), both costing flat water at 30 kt (1 -> 4 to 5 falls in 9 starts). Next: the legs turning with the board when the ankles reach their limit (a source for strapped-in legs' roll stiffness first), and the porpoise on flat water at 42 kn
- [ ] T15 Letting RT go at speed flips the board (3 of 3 starts, also before 5 December): the sheet opens in 0.3 s and the hiked rider's weight rolls the board over. Michiel decides whether the hands let the sail out no faster than the body comes in
Notes: 4 Dec 2026 morning: the night's research stopped at about 01:20, because every next step needs Max's play-test (T3) or Michiel's decisions (T2, T5, T7). Everything is pushed (`physics/tail-lift-3dec` and `physics/tail-lift-3dec-candidate`); nothing is merged. Progress per block and the to-continue list: `Documentation/reports/fin_tail/PROGRESS.md`; the sources: `SOURCES.md`.
