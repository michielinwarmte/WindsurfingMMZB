# What the project already has on the picture: roadmap, backlog, video measurements, tools, tests (18 December 2026)

An agent's report, kept as it was written. Read-only research; nothing here is a decision.

Report: what the project already has on the graphics overhaul. Read-only; the repo is at origin/main c573829. Paths are relative to `C:/Users/Max de Dikke/source/WindsurfingMMZB-merge-18dec` (the repo root) unless they start with `../`.

## 1. ROADMAP.md, "GR Graphics and the look" (line ~369, rows at lines 373-388)
- GR1 (373): Built (S63, `gpa/feedback`). Spray grows with fin load and heel. Board and rig chatter near the fin limit (`WindsurferEffects.chatter_deg`: up to 0.6° roll and 0.3° pitch at 14 Hz, on the rig node). Open: the team's look, and the catapult warning (nose lifting, board rounding up in the last half second).
- GR2 (374): Built for open water. `OpenGustMap` and `water.gdshader` show gust patches. Open: are the patches readable from the follow camera.
- **GR3 (375): OPEN, size S, release 0.2.** "The sailor figure shows the push and the body": hanging further out and lower when pushing, upright when eased, ankles rolling the rail, weight on the back foot. It says most of this may show by itself. Check it with the contact sheets of `res://dev/figure_view.tscn`. It waits on GP1 and GP2.
- GR4 (376): Built. Setting "Close camera", on by default: 1.6 m up, 4.4 m back, looks 7 m ahead.
- **GR5 (377): OPEN, S.** The models: `board.glb` needs a Blender rebuild for the flat tail (`tools/blender.sh tools/blender/build_rig_models.py`). Blender 4.5 is not on Max's PC (TE2). Nobody has checked the 44 cm fin's look.
- GR6 (378): Open. The team's look at the effects and the water; never done.
- GR7 (379): Later, M. The fleet's gear and names visible (waits on RA8).
- GR8 (380): Fixed. Waves ran 90° off the wind (the ripples' slopes); Max confirmed it on 5 Nov.
- GR9 (381): Open. The camera on the rig jitters; Max's screen recording is needed (`camera/camera_rig.gd`).
- GR10 (382): Built. Buoys 1.2 x 0.7 m, orange or yellow; boats 1.4 times as big.
- GR11 (383): Built. Whitecaps, foam and wind rows by measured laws (`water.gdshader`).
- GR12 (384): Built. Spray, wake, bow wave and landing splash. Open: crest bursts, the fall's splash, water running off the deck.
- GR13 (385): Built. Draw distance setting.
- GR14 (386): Built, local (`watch/tv-camera-12nov`). The open water's square is gone (per-pixel far plane); Max's look is open.
- GR15 (387): Later, M. Water shader nicer (E16.S08).
- GR16 (388): Later, M. Draw and render distance at the sea spots (E16.S09).

Related lines:
- The "what waits for whom" table (line 23 and neighbours) lists GR8 as done, and GR9 in row 5 with PH44.
- The play-tests left over from 0.1 include GR6 (lines 32, 94, 124).
- Line 469, TE2: Max's PC needs Blender 4.5 (for GR5 and MA3).
- Line 506, PR3: the 0.2.0-beta.1 waited on GR8.
- Line 379: GR7 waits on RA8.
- Also relevant: PH28 (line 255) is the sail rebuilt from the iQFOiL wind-tunnel study, with twist under load (see section 5).

## 2. Backlog (`Documentation/backlog/`: BOARD.md, QUESTIONS.md, README.md, 1.0.md, dashboard.html, `epics/E01..E18`)

**E08-sailor-figure.md** (`epics/E08-sailor-figure.md`). Goal, set by Max on 6 Nov: "more realistic graphics and joints, with wetsuit, impact vest and lycra for the competition". The target is a rigged, skinned figure with clothing layers, a harness with lines, a face and hair. Animation clips blend with the physics pose. It is customisable and varied across the 50 AI characters, and 32 on screen must fit the frame budget.
- E08.S01, review, S, Max (roadmap GR3): Max's look at the polished figure and the glitches left. Task T3 is GR3 itself (the contact sheets of `figure_view.tscn`).
- E08.S02, todo, L, M4 (PR4): a rigged, skinned Blender sailor.
  - Skeleton with the game's joint names.
  - Layered clothing: wetsuit (long or short by water temperature), impact vest, competition lycra with number and sponsors, harness with lines, face, hair, cap, glasses.
  - Posed by the same IK targets as the procedural figure, which stays as fallback and test reference.
  - LODs, and the frame measured with 32 figures.
  - T2 says "own build or licensed base mesh re-rigged; licence noted".
- E08.S03, todo, L: animation clips on top of the physics pose. Tack and gybe with a real foot change, water start, beach start, pumping, catapult, fall off the back.
- E08.S04, todo, M6: customisation (sex, height, weight 65-100 kg, skin, hair, wetsuit or lycra, sponsor logos).
- E08.S05, todo: walking, running and carrying on the beach.
- E08.S06, todo: the fleet's figures within budget.

**E16-graphics-and-sound.md**:
- E16.S01 (review): the team's look and listen.
- E16.S02: camera.
- E16.S03: look per spot.
- E16.S04: the sea's look.
- E16.S05 and S06: sound.
- **E16.S07, todo, S, M2 (GR3, GR5): the figure's and the gear's look at the limit.** Task T3 is the 3D sail's twist and the mast's bend against video 07. The real head twist is about 20° (16-26) against RigVisuals' 8-16°. The masthead is about 0.2 m to leeward at 1.8 m above the boom, against 0.12 m at the head. The story warns: "more twist makes the sail look less sheeted in (Max's complaint of 26 Nov)".
- E16.S08: water shader (GR15).
- E16.S09: draw distance at the sea spots (GR16).

**E06-gear.md**:
- E06.S01 (review): the team's look at brands and models.
- E06.S03, todo, L, M5 (GE3): real-like looks, every model traced, an agent per brand.
- E06.S09: ask the makers.
- E06.S10, todo (GR7): the fleet's gear seen.

**QUESTIONS.md answers that are about looks**
- Q34 (answered 6 Nov 2026): the sailor is third person, customisable, weight 65-100 kg feeds the physics, the look is free.
- Q18 (answered 6 Nov 2026): option a. Made-up brand names stay, with designs that follow the real ones closely. Asking the makers for real names and logos is a later story (E06.S09). A test enforces that no real name is in the game (`test_gear_models.gd` `test_no_real_name_in_the_gear_table`).
- Q17 (brands and model year) and Q19 (every size, or one look per model with sizes as numbers): both unanswered. The lead recommends the eleven brands on the 2026 lines, and every model its own look with sizes as numbers.
- Q35 (beach activities) and Q36 (beach start): unanswered.
- Q51 (answered): MediaPipe may be installed.
- Open question on the visual style of the UI: line ~296 has options a to d (broadcast look, beach-club look, instrument look, own references). I did not check its answer.
- "Not found": no answer anywhere about art style or realism level beyond Max's 6 Nov line, and none about helmet, colours or sponsor logos. The wetsuit and impact vest are only in E08's goal. The current figure's colours are in section 6.

## 3. Video reports (`Documentation/reports/video/`: INDEX.md, PROGRESS.md, SUBTITLES.md, 01_sotavento_speedrun.md, `subtitles/`)

**Where the videos are**
- `../WindsurfingMMZB-videos/` is a sibling folder, outside git and private study only. On this machine it holds only `07_unknown_front_drone/` (original mp4, info json, `forces/`, `s2_check/`).
- The extracted frames and the pose model (`_models/`) are not on this machine under that folder. The other videos (01-06, 08) are not here. 09-15 are planned and not downloaded.
- Default `VIDEOS` in the tools is `C:/Users/Max de Dikke/source/WindsurfingMMZB-videos`.
- The main write-up is Max's private Claude Doc "Windsurf video analysis" (https://claude.ai/artifact/XBjFrrT4r9poau2DYbGnQP).

**Measured numbers** (INDEX.md "Where to look" table, PROGRESS.md lines 132-134; every number is a single-camera estimate)
- **Sail twist, video 07, drone straight ahead.** 15° off the centreline just above the boom, 25° at 57 % of the luff, head twist about 20° (range 16-26).
- **Mast bend.** The mast is about 0.2 m to leeward at 1.8 m above the boom.
- **Twist in video 01.** The top twists open in the gusts, seen by eye only (best at 11.25-11.75 s).
- **Game's twist today.** `TWIST_LIGHT_DEG` 8 and `TWIST_LOADED_DEG` 16 in `Game/windsurfer/rig_visuals.gd` lines 75-78, reached at 1200 N of lift.
- **Loose leech.** I found no measurement under that name.
  - `Documentation/reports/sail_strips/PLAN.md` line 21 says the twist is the leech opening, not the mast: the masthead moves 2.2-2.6 mm per pascal, under one degree, against ten degrees of twist.
  - Video 14 (Max: "twist of sail is good visible") is the planned held-out check. It is not downloaded.
- **Rig rake.** 33-36° (videos 08 and 04), 38-41° (06, camera height).
- **Rig lean.** Median 27.9° (video 07, from ahead).
- **Heel.** About level, median 1° (video 07).
- **Body line (the angle between the sailor's body and the board).**
  - 38° against 67° (video 05).
  - 53-59° (07), 60-65° (08).
  - Video 02 goes from 34° at 5 s to 43-45° at 10-14.5 s, the edge of control.
  - Video 07 at 1/3/5/7 s gives a body line of 60°.
- **Forces in video 07.** Harness pull 780 N, which is 0.94 of the 85 kg weight. The rig carries 68 %. The feet carry 600 N at 64° (540 N sideways, 270 N down).
- **Joint angles, video 08 at 2.8 s.** Knee 129°, hip 102°, trunk back 20°.
- **Legs over chop, video 07.** Legs move 1.6-3.0 cm, and the body follows 0.71 of the board's up-and-down.
- **Wet length.** 0.5-0.7 m (video 04), about 0.5 m (06). Nose 20-25 cm clear (06). Pitch spread 1.5-1.9° at about 1.5 Hz.
- **Gybe flip.** 0.6 s planing (01, 02), 1.6 s with 1.5 s off the plane (03), about 0.75 s (08).
- **Jump (01 at 17.8-20.15 s).** 2.35 s in the air, rig flat 18.3-19.8 s, lands tail first.
- **Harness lines.** They carry the load and the hands guide (05); the lines are taut (07).
- **Gybe foot steps.** Not measured in the reports I read. The sailor polish report's next steps list "a foot change in the gybe (back foot first at the end of the turn)" as not done.

**Tools in `tools/video/`**
- `sail_flex.py`: video 07's sail twist and mast sideways bend read from points marked by eye, then the game's own sail measured the same way as a check. It writes `twist_overlay.png` and a table.
- `sailor_forces.py` (`--overlays`, `--mass 85`): joints by eye, then centre of mass (Winter's segments), moments and forces, and the game's balance against the videos. It writes `overlay_<t>.png` in `<video>/forces/`, and compares screenshots of the game's rig (`rig_*_close_*kt.png`).
- `pose_track.py` (`check`, `track`, `legs`): MediaPipe body tracker on a video. It writes 33 joints per frame as a CSV, and `check.png` (red by eye, green tracker). Run with `python -E -P`.
- `reality_check.py` (`--skip-runs`, `--only=`): runs the game headless in the videos' conditions (`reality_cases.json`) and prints a pass, FAIL or indicative table, with `report.md` and `report.json` in `.sim_output/reality/`. It is about physics numbers, not pictures.
- Others: `analyse.py`, `video.py`, `grid_overlay.py` (labelled pixel grid), `front_view.py`, `front_bounce.py`, `side_pitch.py`, `leg_sweep.py`, `frame_motion.py`, `sample_colours.py`, `subtitles.py`.

## 4. Reports folders on the sailor or the gear
- **`Documentation/reports/sailor/sailor_polish_6nov.md`** (branch `gr/sailor-polish`; `sailor_polish_*.png` contact sheets sit beside it).
  - Built:
    - Feet planted in the windward straps while planing, with steps when off the plane.
    - Hands that grip, slide and regrip (`figure_hands.gd`).
    - A steady body on spring hips and neck.
    - The boom swinging round the mast in tacks and gybes (`drawn_rig.gd`).
    - A waterstart.
    - The head's shake cut from 14 times the board's to about the board's.
  - Open (sections 8-9):
    - The back foot at 100 % stalls the board.
    - The physics' centre of mass wobbles at 30 Hz.
    - The physics flips the rig in one tick.
    - The mast hand in the tack stands folded against the shoulder.
    - Hips just after a gybe's flip.
    - The gybe's foot change.
    - Frame time with 20 AI boards not measured.
- **`Documentation/reports/fleet_gear/gear_models.md`**.
  - 63 gear items, each with a model and pictures: 22 boards, 36 sails, 5 fins.
  - 11 made-up brands, each with its own outline, batten layout and livery pictures.
  - `Game/assets/models/gear/` is 17.0 MB.
  - Default rig files are untouched and rebuild bit for bit.
  - There is no mast or boom per sail; they are stretched.
  - Contact sheets are in `.screenshots/gear/`.
  - The fins' brand is Montag; logos come from `tools/brands/make_logos.py`.
- Also in `fleet_gear/`: gear_page.md, brand_research.md, brands.md, fin_brands.md, fin_brands_*.png, PLAN.md, PROGRESS.md.
- `Documentation/reports/reality_fixes/PROGRESS.md`: physics checks against the videos (not read in depth).
- `Documentation/reports/u2/fin_look.md`: the fin mesh bends by the simulation's beam.
- `Documentation/reports/sail_strips/` (BASELINE, DATA, PLAN, RESEARCH, MORNING_REPORT_12dec, bench and chart scripts): the strip-model sail (PH28).
- `Documentation/reports/characters/real_sailors.md`: not checked, probably names for the AI sailors.
- Nothing named "graphics" or "polish" besides the above.

## 5. Model pipeline
- **`tools/blender/build_rig_models.py`** (Blender; run through `tools/blender.sh`; builds from the numbers in `Game/config/`).
  - Writes into `Game/assets/models/`:
    - `board.glb`: nodes Hull, DeckPads, Footstraps, FinBox, MastTrack; materials board_deck and board_bottom.
    - `fin.glb`: a swept foil section.
    - `mast.glb`: mast, extension and rubber joint.
    - `sail.glb`: node SailCloth, a dense grid; surfaces sail_cloth, sail_window and sail_sleeve; plus SailClewRing and TackFairing.
    - `boom.glb`: wishbone, grip, harness lines and outhaul.
    - Textures `board_deck.png`, `board_bottom.png`, `sail_panels.png`, drawn pixel by pixel in Python.
  - UVs: yes, UV (u, 1-v) plus UV2.x = chord length in the sail's case.
  - Bones and shape keys: none (I grepped the builder for armature and shape key terms and found none).
  - Vertex counts: not stated anywhere I found.
  - Models are based on the JP Slalom S-TEC 72 and Severne HGO iQFOiL 8.0. Own lettering, no brand logos.
- **`build_gear_models.py`, `gear_set.py`, `gear_liveries.py`.**
  - `gear_set.py` is a plain Python table of the 63 items with all their numbers.
  - `build_gear_models.py` imports `build_rig_models` as a library and writes `Game/assets/models/gear/<brand>/<id>.glb`, `_deck.png`, `_bottom.png` and `_panels.png`, plus `gear_set.json`.
  - `gear_liveries.py` draws the pictures with the brand colours and logo PNGs from `Game/assets/brands/<slug>/`.
  - `build_preview.py`, `build_terrain.py` and `roundtrip_test.py` also exist in `tools/blender/`.
- **Loading.**
  - `Game/windsurfer/rig_visuals.gd` preloads the default glbs (lines 25-60) and has `build(board, sail, fin, gear)`; a gear item's own model and pictures replace the defaults where they exist.
  - Gear that lacks its own model is stretched (`board_stretch`, `fit_sail`).
  - `Game/gear/` holds the catalogue resources (`gear_item.gd`, `catalogue.gd`, `brand.gd`, `fin_sizes.tres`, `boards/ sails/ fins/ brands/`).
- **Is the sail a rigid mesh? Yes, a flat grid.** Nothing deforms through a skeleton or shape keys. All deformation is in vertex shaders, driven by instance uniforms that `RigVisuals.shape_sail()` sets every physics tick:
  - `sail_cloth.gdshaderinc` (used by `sail_cloth.gdshader` and `sail_window.gdshader`) bends the cloth: belly to leeward (`camber`, `belly_side`, draft position 0.38), twist (`twist_head_rad`), flutter (`flutter`, `flutter_phase_rad`), and the mast's bend.
  - `mast_bend.gdshaderinc` is a quadratic bend of the mast and luff sleeve (`mast_bend_aft_m`, `mast_bend_across_m`).
  - `mast.gdshader` bends the mast tube. `fin_bend.gdshader` bends the fin tip by `FinModel.bend_tip_m`.
  - `drawn_rig.gd` smooths the drawn mast and boom with a spring.
  - Belly switches sides at `BELLY_SWITCH_RATE` 2.5 per second.

## 6. The sailor figure
It is built in code from Godot primitives, not a model. `figure_skeleton.gd` (858 lines) is a `RefCounted` that solves the pose every physics tick. `sailor_figure.gd` (375 lines) builds the meshes once and lays them on the joints through `VisualMath.add_limb`.
- Parts:
  - Capsule limbs: thighs, shins, upper arms, forearms.
  - Balls at the knees, shoulders and torso joints.
  - A torso of three tapered tubes (Belly, Ribs, Chest) along a curved spine, stretched sideways (TORSO_WIDTH 1.42).
  - A shoulder bar and a neck.
  - A head with skull, yellow cap with a forward brim, dark glasses and a nose.
  - Hands and feet (booties with grey soles).
  - A harness belt, a hook and thin harness lines.
- Colours are constants at `sailor_figure.gd` lines 24-33: WETSUIT (0.07, 0.08, 0.10) dark, LYCRA red (0.85, 0.13, 0.10), SKIN, BOOTIE black, SOLE grey, HARNESS navy, HOOK, CAP yellow (0.98, 0.78, 0.12), GLASSES, LINE.
- No skeleton node or `SkeletonIK`. Posing is custom two-bone IK for the legs and arms (`solve_two_bone`; knees and elbows at the pole), with Winter body proportions.
- Other pieces: feet planted or stepping (`figure_feet.gd`), hands that grip or regrip (`figure_hands.gd`), spring-damped hips and neck, a fall, and a waterstart rise (`RISE_S` 0.9).
- Related: `ai_hands.gd` exists (not read).

## 7. Viewing and checking tools
- `Game/dev/figure_view.tscn` and `figure_view.gd`.
  - Run: `tools/godot.sh --path Game --resolution 1280x720 --audio-driver Dummy res://dev/figure_view.tscn -- <opts>` (a window opens).
  - Options: `--wind`, `--twa`, `--tack`, `--times`, `--manoeuvre=tack|gybe`, `--start`, `--fall=1`, `--views=bow,stern,windward,leeward,close,top`, `--zoom`, `--sequence=<view>`, `--out=<prefix>`, `--screenshot=<file>`.
  - Output: contact sheets of six 640x360 views per moment. Default `../.screenshots/figure_<moment>.png`, or `<prefix>_<view>.png` for a sequence.
- `Game/dev/figure_motion.gd`.
  - Run: `tools/godot.sh --headless --no-header --path Game -s res://dev/figure_motion.gd -- [opts]`.
  - Options: `--cases=`, `--out=<csv>`, `--trace=<dir>`, `--label`, `--top`, `--from`, `--seconds`, `--dump`, `--dump_joints`.
  - Output: per-joint jump and snap tables as CSV and console text. No pictures.
- `Game/dev/figure_interp_check.gd`.
  - Run: `tools/godot.sh --headless --no-header --path Game -s res://dev/figure_interp_check.gd`.
  - It has no options. It checks the figure moves smoothly between physics ticks at 240 fps, console output only.
- `Game/dev/rig_view.tscn` and `rig_view.gd`.
  - Run: `tools/screenshot.sh res://dev/rig_view.tscn .screenshots/rig/view.png 600 --tack=port`.
  - Options: `--tack`, `--settle`, `--figure=0`, `--views=`, `--flutter=0..1`, `--tint=r,g,b`, `--gear_board`, `--gear_sail`, `--gear_fin`.
  - Output: `rig_<tack>_<view>.png` beside the given file, from views such as port, starboard, port_close, drone_front, bow, stern, above, three_quarter, deck and boom. It prints fps, GPU ms and draw calls.
- `Game/dev/dev_capture.gd`.
  - Triggered by `--screenshot=<file>`, with `--frames=<n>`, `--sequence=<count> --every=<frames>`, `--render_size=WxH`, `--side_view=<deg>[,elev,dist]|lee`, `--twa_at=<s>,<deg>`.
  - It saves what is on screen, or a numbered sequence.
- `tools/screenshot.sh [scene] [out.png] [frames] [--resolution=WxH] [game options]`.
  - Default scene is the main one, output `.screenshots/latest.png`, window 1280x720.
  - It drives `dev_capture`, prints engine and shader errors, and needs a desktop session.
- Also: `Game/dev/gear_view.tscn` (`tools/gear/contact_sheets.sh`, output `.screenshots/gear/`).

## 8. Tests that pin the visuals (`Game/tests/unit/`)
- `test_sailor_figure.gd`:
  - Two-bone limbs keep bone length and bend toward the pole.
  - Planing is hooked in on both tacks.
  - Standing at low speed.
  - A tack turns the body without breaking it.
  - Odd inputs never stretch the body.
  - A fall poses without error.
  - Planing feet stay in the straps while the weight moves.
  - The drawn boom swings across without jumping (never more than 11° a tick).
  - Hands slide and regrip one at a time.
  - Helpers also check knees as hinges, hands within a few cm of the boom, and the torso's single spine curve with the belt on the pelvis.
- `test_rig_visuals.gd`:
  - The board has the configured size and its bow to -z.
  - Footstraps are where configured.
  - The deck is at the mast-foot height.
  - The fin hangs down.
  - The mast runs up from the foot.
  - The sail spans the luff, reaches the clew, and has about the configured area and the surfaces and chords the shader needs.
  - The boom reaches the clew; its arm width at the grip matches the constant; the harness lines hang under the grip.
  - The rig poses where the simulation says.
  - The belly goes to the boom's side.
  - `shape_sail` follows the simulation.
  - The windward arm is on the wind side.
  - A fall lays the rig on the water.
  - Flutter follows the pressure and rises with wind.
  - The fin's bend shape is the beam and it bends toward its lift.
- `test_gear_models.gd`: every gear item has its model, with the nodes `RigVisuals` looks for, and its pictures. Boards and sails are built to their numbers, fins are as deep as their numbers, and no real brand name is in the table. A redone mesh, sail or figure must keep these node names, surface names and sizes.
- Also touching the visuals or posture: `test_gear.gd`, `test_hull.gd`, `test_mouse_body.gd`, `test_push_on_mouse.gd`, `test_sail.gd`, `test_hooked_in_rig_lean.gd`, `test_rig_pitch_follow.gd`, `test_rig_pitch_with_deck.gd`, `test_camera_rig.gd` (and `test_rig_lean_and_fin_loading.gd`, in a different folder). Those are probably physics-side and I did not read them.
- Run everything with `tools/test.sh`; `tools/check.sh` is also mentioned.

## 9. Git
- `git log --oneline -15 -- figure_skeleton.gd rig_visuals.gd sailor_figure.gd`, newest first:
  - 43de454 Every fin brand's fin at any depth 28-52 cm, and the Fin tab's depth slider
  - fc2611e Sailor polish: feet in the straps, steps, regrips, a steady body, the rig flip
  - 44a83e5 The gear catalogue and the chosen gear sailed and shown (gear/page)
  - e780e41 The 3D models redone from the real gear: Severne HGO 8.0 and JP Slalom S-TEC 72
  - 8584330 PH28: the sail rebuilt from the iQFOiL wind-tunnel study, with its twist under load
  - 9932f54 P9: a race in the game (RaceRunner and the rest)
  - ca75070 U2 fin_look: the fin mesh bends by the simulation's beam
  - 9d2844f The sailor's torso is one body along a curved spine
  - df8be4b The sail flutters only when it has no pressure in it
  - 98b6c4e The sailor holds the windward arm of the wishbone boom
  - e19917f Merge feature/rig: Blender models for the board, sail, boom, mast and fin, with a sail that bends
  - fe4e1a8 Figure: measure the hips' offset from the simulation's centre of mass
  - e2d4cbc Bend the mast and the sail together, and print the sail's area centre
  - b1ee85a Figure: crouch in turns, hands on the mast in a tack, steadier hiked pose
  - d12b9fe Replace the placeholder board and rig with Blender models and a bending sail
- Unmerged remote branches (`git branch -r --no-merged origin/main`) and commits ahead of origin/main:
  - **origin/Graphics: 1.** Commit 8643e83, "Graphics branch: Import Blender models (Board + Sail)". Old: those models are already in main.
  - **origin/graphics/water-look: 1.** Commit 73b29c0, "The sea spot's wave mesh four times as wide; the water's look and draw distance researched (E16.S08 T2, E16.S09 T2)". Water only.
  - Other unmerged branches, not graphics:
    - origin/Physics 1
    - origin/archive/hull-bounce-draft-30oct 1
    - origin/docs/research-17dec 2
    - origin/physics/tail-lift-3dec-candidate 6
    - origin/tactics/1-spec 5
    - origin/tactics/4-card 14
    - origin/tactics/5-start-world 15
    - origin/tactics/6-godot-side 17
    - origin/tactics/7-parity 21
    - origin/tactics/8-start-training 21
  - Merged already, so not on the unmerged list: `origin/gr/sailor-polish`, `gr/board-fx`, `gr/wind-on-water`, `gr/lake-wind-shading`, `feature/visual-audio-polish`, and `gear/models`, `gear/page`, `gear/lead`, `gear/logos`, `gear/research`, `gear/fin-brands`.

**Constraints and risks for the plan**
- Physics interpolation is on, and nothing drawn may feed back into `Game/sim/` (CLAUDE.md rule 2).
- Max's complaint of 26 Nov: more sail twist makes the sail look less sheeted in. The real head twist is about 20° against the 8-16° drawn today.
- Rebuilding the .glb files needs Blender 4.5 via `tools/blender.sh`. It is not on Max's PC (TE2), and I did not check whether this machine has it.
- The sibling `WindsurfingMMZB-videos` folder has only video 07. Frames for the other videos cannot be re-read without a re-download, which needs yt-dlp.
- There is no stated vertex budget for the rig models. The 32-figure LOD budget is in E08.S02 and S06.
