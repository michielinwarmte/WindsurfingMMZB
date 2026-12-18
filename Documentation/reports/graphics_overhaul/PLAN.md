# Graphics overhaul: the picture shows what the physics does

Plan of 18 December 2026. Branch `graphics/overhaul-18dec` (from main `c573829`), work folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`. Progress, the state to continue from and
the token ledger: [PROGRESS.md](PROGRESS.md).

## 0. In short

The physics has grown for weeks; the picture has not kept up. Today the sailor is a figure of
capsules and boxes, and the sail's twist and the mast's bend are drawn from fixed numbers of the
picture's own, not from the physics. This job does two things:

1. **Every moving part the physics computes becomes visible**: the sail's twist and loose leech
   under load, the mast's bend, the belly and the luffing by angle of attack, the sailor's knees,
   hang-back, body drop, foot press and harness load, near-falls, the fin and the board's nose.
2. **A detailed sailor**: a real body with fingers and toes (the free MakeHuman base), in a slalom
   racer's kit, moved by the same joints the game already works out.

It is picture only: **no file under `Game/sim/` changes** and nothing drawn feeds back into the
physics (CLAUDE.md, rule 2). It is built in three milestones; each ends tested, pushed and
playable, so the work can stop at any limit and continue from there.

## 1. What the team decided (18 December 2026, in the planning chat)

| # | Question | Answer |
|---|---|---|
| D1 | The sailor's kit | **Race kit per spot**: helmet, sunglasses, impact vest, race lycra with number, harness with hook. Sotavento (warm, about 21 °C): short wetsuit, bare feet. Silvaplana and open water (about 15 °C): full wetsuit, neoprene shoes. One body, two outfits |
| D2 | Where the body comes from | **The MakeHuman base** through the MPFB add-on for Blender (body mesh CC0, free to share; the add-on itself is GPL and is not committed). If it does not run without a screen: our own script-built body, without asking again |
| D3 | Mast flex | The physics has it as **twist under load**: `SailModel.twist_factor()` (on) and the strip sail's twist spring `SailStrips.top_twist_rad` with 0.2 s lag (behind `SailConfig.strip_sail`, off). **The picture follows whichever is on.** No switch is flipped, no physics file touched |
| D4 | When the budget runs out | We continue where we left off with the next window's tokens |
| D5 | Usage | Tracked by Haiku background probes (`tools/usage_probe.py`); at most 80 % of each 5-hour window, stop for good at 80 % of the week. **Changed 18 December 2026, 23:35 (the team, in the chat: "90 is ok"): a 5-hour window may go to 90 %.** The week's 80 % stands: nothing was said to change it |
| D6 | Agents | At the same time at most 3 Opus, 5 Sonnet, 20 Haiku |
| D7 | Permissions | Granted for the whole job, section 8 |
| D8 | The bar for the look (19 December 2026, 00:25, after the team saw the first pictures) | "These details should be like real life": the feet in the footstraps, a real stance taken from the videos ("the stance of this character is laughable"), a helmet that does not read as an army helmet (Michiel), a sail that is not ugly (the profile, the loose leech, the flip), and the brand sails in the pictures. **A visual task is done when the game's picture next to a real frame from the same angle holds up. Passing tests is not the bar** |
| D9 | An independent look at every milestone (19 December 2026, 00:35) | "Let an independent reviewer review every milestone to catch these things." A reviewer that built none of it takes its own pictures and judges them against real frames ([briefs/REVIEWER.md](briefs/REVIEWER.md)); a fail goes back to its track, at most two rounds; what still fails is reported as failing, not shown as progress |

Earlier answers this builds on: Max's goal for the sailor (6 November 2026, backlog E08: "more
realistic graphics and joints, with wetsuit, impact vest and lycra for the competition"); Q34
(third person, customisable, look is free); Q18 (made-up brands, no real maker's name in `Game/`);
the whole game is fin slalom (27 November 2026).

## 2. What is there today (read on main `c573829`)

**The picture.** `Game/windsurfer/`: `windsurfer.gd` (`_copy_state_to_visuals`, the main place where
physics state goes to the picture; `rig_visuals.gd:247`, `effects.gd:225` and `FigureSkeleton.solve`
also read the simulation), `rig_visuals.gd` + `sail_cloth.gdshaderinc`, `mast_bend.gdshaderinc`,
`fin_bend.gdshader` (the models bend in vertex shaders, set by instance uniforms every tick),
`drawn_rig.gd` (the drawn mast and boom follow the physics with a spring), `figure_skeleton.gd`
(the sailor's joints solved every tick from the physics' body), `figure_feet.gd`, `figure_hands.gd`,
`sailor_figure.gd` (capsules, balls and boxes laid on those joints). Models from
`tools/blender/build_rig_models.py` (no bones, no shape keys).

**Drawn from the picture's own numbers, not the physics:**

| Drawn | Today | The physics / the measurements say |
|---|---|---|
| Head twist | 8 to 16 degrees with `lift_n / 1200 N` (`rig_visuals.gd:75-78`) | Video 07: about 20 degrees (16 to 26) at about 130 Pa; tunnel law: twist = 0.097 x angle x wind speed - 2 (degrees, m/s) (`reports/sail_strips/PLAN.md`); the strip sail's own `top_twist_rad` |
| Twist's shape up the sail | power 1.3 from the boom | Straight line from 0.31 of the height (the strip model, video 07 at six heights) |
| Mast to leeward | 0.12 m at the head at full pull | Tunnel: the masthead moves 2.2 to 2.6 mm per pascal of pressure x lift coefficient, on top of about 0.11 m of unloaded set (`reports/sail_strips/RESEARCH.md`); video 07: about 0.2 m at 1.8 m above the boom |
| Mast back (luff curve) | fixed 0.85 m | fixed is right for the rigged shape; it does not breathe with the load |
| Belly | fixed `camber`, less when fluttering | the centre of effort moves with the angle of attack (`ce_height_table_*`); the sail looks the same at every angle |
| Luffing | from the load `cl, cd` | `is_luffing`, `alpha_rad` exist and are not read |

**Computed by the physics and not read by the picture** (fields of `WindsurferSim` unless noted;
`knee_bend_m`, `hang_back_m`, `one_body_drop_m` and `pulled_in_m` do show a little already, through
the centre of mass the hips follow, but no joint reads them):
`knee_bend_m`, `leg_sway_m`, `hang_back_m`, `one_body_drop_m`, `pulled_in_m`, `rail_press`,
`trim_press_m`, `feet_roll_press`, `feet_pitch_press`, `harness_tension_n` (only hooked or not),
`harness_jolt_n`, `hand_force_world`, `leg_force_world`, `mast_foot_force_world`, the near-fall
shares `lee_fall_share`, `windward_fall_share`, `tipping_share`, the airtime's `launch_coupling`,
`rider_pitch_rate_rads`, `rider_roll_rate_rads`, `felt_bounce_dps`; the hull's `trim_deg`,
`rail_grip_n`, `bow_drag_n`; the buoyancy's `bow_immersion_m`; the fin's `ventilated_share`,
`immersed_fraction`; the sail's `twist_share`, `strip_top_twist_rad`, the strips' `attached` (stall
per height). The full inventory with file and line is in [research/sim_inventory.md](research/sim_inventory.md).

**Not in the physics** (so not for this job to invent as physics): a bend shape of the mast,
downhaul and outhaul trim, pumping, per-foot press, uphauling, manoeuvre phases (the picture infers
tack, gybe and flip from the stance and the boom's side). They go on the request list (section 11).

**The fleet and the network.** Every board is the same `WindsurferNode`. A LAN puppet gets its
physics state through `BoardSnapshot`: scalars, vectors and bases travel, **arrays do not** (the
strips' per-height data is empty on a puppet). Boards out of view are posed every 8th tick, far
ones every 2nd; the picture must take its time step from `sim.time_s`, and snap after a gap.

## 3. The rules of the work

1. **Picture only.** Nothing under `Game/sim/`, `Game/config/*.tres` physics numbers, `Game/race/`
   or `Game/net/` changes. If a task seems to need a physics field that does not exist, the agent
   does not add it: it writes the wish in `PHYSICS_REQUESTS.md` and draws the best it can from what
   exists.
2. **Every drawn motion names its source**: the physics field, the mapping, and where the mapping's
   numbers come from (a video measurement, the tunnel, a paper, a maker's data). An estimate is
   labelled an estimate. The table lives in `SOURCES.md` in this folder and grows with the work.
3. **The same for every board.** Read only `sim.*` and `sim.telemetry` scalars, vectors and bases.
   Array data (the strips) may add detail on the board that has it, with a fallback that looks the
   same from the scalars. Never read `controls`, `controller` or `skipper`.
4. **Time.** Ease with `sim.time_s`, not the frame's delta, and stay sane after a gap of 1, 2 or 8
   ticks or a reset: snap or cap the step as `figure_skeleton.gd:358` and `drawn_rig.gd:87` (snap
   over 0.5 s) and `rig_visuals.gd:557` (the step capped at 0.1 s) do. Costly detail is skipped
   on far boards (`set_far_away`).
5. **The old figure stays** as the fallback, the far figure and the tests' reference (E08.S02).
   A setting chooses; the detailed sailor is the default.
6. **Sign conventions** (CLAUDE.md rule 5) are tested on both tacks for every new mapping.
7. **Tests.** A new behaviour gets a test. The existing picture tests (`test_sailor_figure.gd`,
   `test_rig_visuals.gd`, `test_gear_models.gd`) stay green or are rewritten keeping what they
   guard. No new red against the baseline (main has nine known reds; the baseline list is made
   first, section 5).
8. **Frame budget.** How many boards run at 60 fps is set by the physics (today 20 AI boards and
   the player on the release build; more is RA4), so the picture is judged by its own cost: the
   boards' picture time (`take_cost_ms().z`) and the GPU time, before and after, in the rig view
   and with 21 boards on the release build. Target: at most 1 ms more of each with 21 boards at the
   default settings; otherwise a level-of-detail rule that gets there.
9. **Look it up first** (CLAUDE.md): the video reports (`Documentation/reports/video/`), video 07
   on this PC, then the web with sources. No real maker's name or logo in `Game/`.
10. **Plain language and simple code**, static types, Godot 4.7 API (look it up with
    `tools/api_docs.sh`), numbers that tune the look as named constants with their source.
11. **The sail changes by shader only.** The 36 brand sails come from the same builder, and a new
    mesh attribute would not reach them: nothing new is asked of `sail.glb`'s mesh, UVs or surfaces.
12. **Checked by numbers, and reached in real sailing.** Every mapping has a getter (as
    `RigVisuals.cloth_value()`) and a test on its number, on both tacks. And one headless run of
    real sailing (a reach in gusts at 12, 18 and 24 kt, a tack, a gybe, chop) logs the range of
    every drawn quantity: one that never leaves its rest value is a failure to explain. A state
    forced in a dev view proves the mapping, not that the game gets there.
13. **Pictures do not use the player's settings.** Captures pass their own settings file
    (`--settings=`), and nothing writes the shared `user://settings.cfg`.
14. **One file per track** for sources and physics wishes (`sources_<track>.md`,
    `physics_requests_<track>.md`) and a notes file `notes_<track>.md` (what is done, what is next,
    what failed), so the joins do not conflict and a stopped run can be picked up.

## 4. The work

Three tracks that own different files, so they run side by side, and a lead track that joins them.
Each track is one Opus run per milestone, in its own work folder and branch.

### Track R: the rig (sail, mast, boom, fin, board)

Owns: `Game/windsurfer/rig_visuals.gd`, `drawn_rig.gd`, the `.gdshader` and `.gdshaderinc` files,
`tools/blender/build_rig_models.py` and `Game/assets/models/{sail,mast,boom,board,fin}.*`,
`Game/tests/unit/test_rig_visuals.gd`, `Game/dev/rig_view.gd`, `Game/windsurfer/effects.gd` and
`Game/world/effects/` (the effects exist only on boards with `effects_wanted`). It reads the
simulation through its parent's `sim`, as `rig_visuals.gd:248` does, and does not edit
`windsurfer.gd` or `visual_math.gd` (its helpers go in its own files).
Branch `graphics/rig`, folder `WindsurfingMMZB-graphics-rig`.

| ID | Task | From the physics | Done when |
|---|---|---|---|
| R1.1 | **Twist from the physics.** Strip sail on: the drawn head twist is `sail.strip_top_twist_rad`. Off: the twist the same load gives by the tunnel law and the strip model's steady answers (a small table made by a dev script from `SailStrips`, so both look alike), eased with the strip model's 0.2 s lag. Shape: straight from 0.31 of the height | `strip_top_twist_rad`, `aws_ms`, `alpha_rad`, `twist_share`; whether the strips are on from the state that travels to a puppet (`SailModel._strip_on`; the config is each PC's own copy) | At 18 kt on a reach the drawn head twist is 16 to 26 degrees near 130 Pa; with strips on it equals the strip's within 0.5 degree; a puppet draws the same; the boom-level chord stays at the sheet angle (Max, 26 November: more twist must not look less sheeted in; compare the `drone_front` picture before and after) |
| R1.2 | **The mast bends with the load.** To leeward by the tunnel's law (the mapping): 0.11 m of set plus 2.2 to 2.6 mm at the masthead per pascal of pressure x lift coefficient, with a cantilever's shape above the boom; video 07's 0.2 m at 1.8 m above the boom is the check, with its doubt (one camera), and a gap between the two is written down, not tuned away; the luff curve breathes a little with the same load; a short spring so a gust and a landing show | `aws_ms` (pressure), `lift_n`, `force_world`, `sail_side` | The numbers above in a test; a picture sequence through a gust |
| R1.3 | **The loose leech.** The upper leech between the battens goes slack and trembles when the top is twisted off or unloaded, and the head falls away in a gust and comes back (the twist's lag); still as a membrane when loaded | twist level, `cl`, `cd`, `aws_ms`, `is_luffing` | Sequence pictures at 12, 18, 24 kt and in a gust; nothing moves on a loaded steady sail except what the load moves |
| R2.1 | **Belly and luffing by angle of attack**: the draft's depth and place follow the angle of attack and the load; the luff bubble comes from `alpha_rad` and `is_luffing`; strip sail on (the player's own board): flutter per height from the strips' `attached` | `alpha_rad`, `is_luffing`, `cl`, `ce_local`, strips | Pictures across sheeted in, eased, luffing, stalled |
| R2.2 | **The flip**: at a tack or gybe the battens go over from the bottom up with a snap, not all at once | `sail_side`, `is_backwinded`, `aws_ms` | Sequence pictures; the hands' test (`windward_arm_offset`) stays green |
| R2.3 | **The rig's small moving parts**: the mast foot's rubber joint bends where the mast leaves the deck; the uphaul rope hangs and swings (the harness lines are track F's) | `sim.rig.basis`, board motion | Close-up pictures (`mast_foot`, `boom` views) |
| R2.4 | **The load view** (the F3 arrows grown up, for the physics' builders): arrows for the hands', the harness's, the legs' and the mast foot's forces beside the sail's, fin's and hull's, and a small read-out of trim and bounce | `hand_force_world`, `harness_tension_n`, `leg_force_world`, `mast_foot_force_world`, `trim_deg`, `felt_bounce_dps` | A picture with every arrow named; each arrow's length and direction tested against its field |
| R3.1 | **Board and fin cues**: air drawn down the fin when it ventilates, the nose's spray when it spears, water off the tail in the air, the rail's bite | `fin.ventilated_share`, `immersed_fraction`, `bow_immersion_m`, `bow_drag_n`, `launch_coupling`, `rail_grip_n` | Pictures of each case made to happen in a dev view |
| R3.2 | **Surface detail on all gear by shader** (not per model, so the 63 gear items gain it): film gloss and see-through, batten pockets and seams in relief, the deck's grip, carbon on mast and boom; the default board's flat tail rebuilt (GR5) | none | Close-ups; `test_gear_models.gd` green |

### Track B: the sailor's body and kit (Blender)

Owns: `tools/blender/build_sailor.py` and `tools/blender/sailor_*.py`, `Game/assets/models/sailor/`,
`Game/windsurfer/sailor_suit.gdshader` (the kit's look; track F uses it and does not edit it), a
view of its own `Game/dev/sailor_model_view.*` for its pictures,
`Documentation/reports/graphics_overhaul/sailor_model.md`. Branch `graphics/sailor-model`, folder
`WindsurfingMMZB-graphics-body`.

| ID | Task | Done when |
|---|---|---|
| B1.1 | **Spike, first hour**: install MPFB into Blender 4.5 from the command line, make a human, add a rig, export glTF, all without a window (the preflight did this by hand: `baseline.md`). `tools/blender.sh` starts Blender with `--factory-startup`, which leaves a user's add-ons off: the script enables MPFB itself (`addon_utils.enable("bl_ext.user_default.mpfb")`) or the builder gets its own start script. Download pinned by its SHA-256. If it fails after an honest try: the script-built body (lofted limbs and torso on the game's joints, simple hands and feet), and say so in the report | One command rebuilds `sailor.glb` from nothing |
| B1.2 | **The body**: an athletic male racer's build, made to the game's own bone lengths: the joint-to-joint lengths of `FigureSkeleton` (its ratios in `figure_skeleton.gd`, at `SailorConfig`'s 1.75 m) within 1 cm, so nothing stretches when the bones are laid on the joints; helper geometry removed; a rig with fingers, at least one toe bone per foot and twist bones in the upper arm, forearm and thigh (or weights that spread the roll), so a turned wrist does not wring the arm; bones named and listed for the game (`sailor_bones.json`: each game joint and its bone, parents, rest directions), and the names by which kit parts are found and switched (`Kit_*`), so parts added later show without new code | At most 30 000 triangles at full detail; the skeleton imports in Godot as `Skeleton3D`; `SKELETON.md` written |
| B1.3 | **First materials**: skin, neoprene, with the limbs' own coordinate stored in the mesh (shoulder 0 to wrist 1, hip 0 to ankle 1) so one mesh serves the short and the full wetsuit by a shader number | A picture of the bare model in Godot in both outfits |
| B2.1 | **The kit**: helmet (close water-sports shape, brim) and sunglasses, impact vest with the race lycra over it (number, colour), waist harness with spreader bar and hook, neoprene shoes; seams, panels, a wet shine. Parts that bend with the body are skinned to the same bones; rigid parts sit on a bone | Contact sheet of both outfits from eight sides and close-ups of hand, foot, head, harness |
| B2.2 | **Hands and feet**: a grip pose and an open pose for each hand (finger bones), toes that spread and press | Pictures on a boom-sized tube and on a strap |
| B3.1 | **Variety and cost**: kit colours per racer by shader numbers (lycra, helmet, wetsuit accents), two or three body builds by scale, levels of detail (full, about a quarter, and the old figure far away) | A sheet of 12 different-looking sailors; the level-of-detail meshes exist (their cost is measured in F3.2) |

### Track F: the figure in the game (Godot)

Owns: `Game/windsurfer/figure_skeleton.gd`, `figure_feet.gd`, `figure_hands.gd`, `sailor_figure.gd`,
new `skinned_sailor.gd` and `sailor_kit.gd`, `visual_math.gd` (adding only), `windsurfer.gd` (the
only track that edits it), `Game/dev/figure_view.gd`, `figure_motion.gd`, `figure_interp_check.gd`,
`Game/tests/unit/test_sailor_figure.gd`, new `test_skinned_sailor.gd`; for the setting in F2.2
only: `Game/ui/game_settings.gd`, `settings_values.gd`, `settings_menu.*` and
`Game/tests/unit/test_game_settings.gd`. The harness lines are drawn here. Branch `graphics/sailor-figure`, folder `WindsurfingMMZB-graphics-figure`.

| ID | Task | From the physics | Done when |
|---|---|---|---|
| F1.1 | **The body shows the physics' body.** The hips already sit at the physics' centre of mass, which these fields move, so nothing is added on top: the fields say how the body gets there, and the joints share that out. The joints read the fields that are not read today: knees by `knee_bend_m` and `leg_sway_m`, the hips' drop and hang-back, the pull toward the sail, the ankles and toes by the feet's press and the rail's, the arms long and locked under load and bent when pulled in, the harness lines' sag by the tension, a jolt on `harness_jolt_n` | the fields in section 2 | A test per field: it moves the drawn joint the right way on both tacks; `figure_motion` shows no more shake than the baseline; contact sheets at 12, 18, 24 kt |
| F1.2 | **Near-falls and air**: the body reacts before a fall (arms, trunk and head counter as the fall shares rise) and tucks in the air | `lee_fall_share`, `windward_fall_share`, `tipping_share`, `launch_coupling`, the rider's rates | Sequences of a near-catapult and of a jump |
| F2.1 | **The skinned sailor**: `skinned_sailor.gd` lays the body's bones on `FigureSkeleton`'s joints every tick (limbs aimed joint to joint with the roll from the pelvis and chest, the spine along `spine_point`, head, feet with the toe bend, hands turned round the boom with the grip pose), the bones posed every drawn frame between the last two solved poses (physics interpolation does not smooth bone poses set per tick; look it up with `tools/api_docs.sh`); `SailorFigure` chooses detailed or simple; player, AI boards and LAN puppets alike | the skeleton | The old figure's tests pass on both; hands within 2 cm of the boom, feet on the deck, no bone stretched; `figure_interp_check` reads the bones themselves and fails on a step over its limit; pictures from six sides |
| F2.2 | **The kit in the game**: the outfit by the spot's water from a small table in `sailor_kit.gd` by the spot's name (Sotavento warm; the default is the full suit; nothing under `Game/maps/` changes), kit parts found by their `Kit_*` names so later parts show as they arrive, the lycra in the race's colour, settings switch "Detailed sailor" | spot, race colour | Pictures at Sotavento, the lake and open water |
| F3.1 | **Manoeuvres and falls**: the gybe's foot change (back foot first at the end of the turn), the mast hand in the tack, a fall that goes limp by its kind (catapult over the front, fell back, tipped) instead of tipping as one piece, the waterstart's rise | `stance`, `fall_kind`, `fall_side`, boom side | Sequences of tack, gybe, each fall, the waterstart; no joint jumps more than the test's limit |
| F3.2 | **The fleet's cost**: the picture's time and the GPU's with 21 boards (release build) against the baseline, and the level-of-detail distances that keep it within rule 8 (inside the figure's own code; the pose rates in `Game/race/` are not touched) | — | The table in PROGRESS.md within rule 8 |

### Track L: the lead's joining work (Sonnet and Haiku agents, the lead decides)

| ID | Task | Who |
|---|---|---|
| L0 | Preflight and baseline: check, tests (the list of today's reds), the "before" pictures, the frame numbers, MPFB's download checked | Sonnet |
| L1 | The capture set `tools/graphics/capture.sh`: one command that makes the same pictures and sequences before and after (reach at 12, 18, 24 kt, a gust, chop, tack, gybe, a fall, close-ups), into `.screenshots/overhaul/<label>/`, and a contact sheet per label | Sonnet |
| L2 | Reference notes with sources, one short file each in `research/`: wetsuit panels and colours, helmet, impact vest and lycra, harness and hook, hands on the boom, feet in the straps and neoprene shoes, mast bend and loose leech in words and numbers | Haiku, one per topic |
| L3 | After each wave: merge the three branches into `graphics/overhaul-18dec`, check, all tests, the capture set, a read of each diff by an agent that did not write it, fix what the joining broke, push | Sonnet (the joiner) |
| L4 | The lead looks at the contact sheets against the done-whens and video 07, decides, writes PROGRESS.md and launches the next wave | Fable |
| L5 | Documents at each milestone: `SOURCES.md`, `PHYSICS_REQUESTS.md`, the report with before and after pictures, ROADMAP (GR3, GR5, new GR items), backlog E08 and E16.S07, `Documentation/PROGRESS_LOG.md` | Sonnet, the lead reads |
| L6 | The play folder at each milestone: `tools/release.sh build`, then `source/WindsurfingMMZB-play-<date>-graphics-m<n>` with launchers after the pattern of `WindsurfingMMZB-play-18dec2026-realism` (open water, lake, Sotavento, each also with the mouse body on; no launcher flips a physics switch). Made when C: has 6 GB or more free; otherwise the report gives the `tools/play.sh` lines instead | Sonnet |

## 5. Milestones

Each milestone is one wave: R, B and F run side by side, then L3 joins, then L4 judges.

| Milestone | Runs | In the game at the end |
|---|---|---|
| **0. Ready** | L0, L1, L2 (while the review of this plan is answered) | Baseline numbers and pictures; references |
| **1. It moves** | R1 (R1.1 to R1.3), B1 (B1.1 to B1.3), F1 (F1.1, F1.2) | The sail twists, the leech breathes and the mast bends by the physics; the capsule figure already shows knees, hang-back, press and near-falls; the new body exists as a model |
| **2. The new sailor** | R2, B2, F2 | The detailed sailor in full kit on every board; belly, luffing and the flip by the physics; the rig's small parts |
| **3. All of it** | R3, B3, F3, L5 final, L6 final | Manoeuvres and falls, board and fin cues, surface detail, variety, the fleet in budget, the documents |

Order inside the budget: milestone 1 first and whole; a milestone is never left half joined. If a
track's run ends early or fails, the other two still join; the failed part moves to the next wave.
F2 needs B1's model: if B1 fell back to the script-built body, F2 uses that. A wave starts with
each track merging the joined branch into its own. If a wave runs over budget these go first, in
this order: R3.2, B3.1's variety, R2.3, the waterstart in F3.1.

**Changed 19 December 2026 (D8, D9).** Milestones 1 and 2 were built and joined as above, and the
team found the look not good enough. Milestone 3 is therefore first a rebuild to real frames, with
the videos studied before anything is built (`research/stance_from_videos.md`,
`research/sail_from_videos.md`):

| Track | Run | Brief |
|---|---|---|
| F | The rig measured, the feet in the straps, the seated stance | `briefs/wave3_F_stance.md` |
| R | The sail's shape: the wide sleeve, the profile, twist and leech as one curve, the flip | `briefs/wave3_R_shape.md` |
| S (new: the sail's look; folder `WindsurfingMMZB-graphics-sail`, branch `graphics/sail-look`) | Film and cloth, the brand liveries, battens and seams; the pictures use the brand sails | `briefs/wave3_S_look.md` |
| B | The helmet, shoes, number and hook made right; the wetsuit's detail; variety; the far sailor | `briefs/wave3_B.md` |

Each run is followed by the independent look (D9) before it is joined. Rule 11 is loosened for
track R: the sail's mesh may change if the change is made in the shared builder and every brand
sail is rebuilt from it. What milestone 3 was before (R3.1, R3.2, R2.3, F3.1, F3.2) follows after.

## 6. Who does what

| Model | Used for | Why |
|---|---|---|
| Fable (the lead) | The plan, the briefs, the decisions at each join, the last look at the pictures | The dearest by far (a probe showed about five times Opus per token): few turns, no code reading that an agent can do |
| Opus, effort xhigh (CLAUDE.md), at most 3 | The three tracks' runs: design within the brief, the maths (beam shape, bone poses), the Blender pipeline | Hard, open, must verify itself |
| Sonnet, at most 5 | L0, L1, L3, L5, L6 and bounded helpers a track's brief names (a kit part's mesh, a texture, a test file) | Clear specs, checks, joining |
| Haiku, at most 20 | L2 lookups, the usage probes, running a suite and summarising its failures | Cheap, narrow, sourced |

Every agent's brief names: the goal, the files it owns, the rules of section 3, the done-whens, the
commands with `GODOT` and `BLENDER` set in every shell call, what it must not do (section 8), and
the form of its report (at most 400 words, the paths of its pictures, what it could not verify,
its commit).

## 7. Budget and the stop rules

Measured at the start (18 December 2026, 21:20): 5-hour window 9 % (resets Saturday 01:30), week
36 % (resets Monday 21 December 16:00), the top model's own week 7 %. The planning itself cost
about 8 points of the 5-hour window.

**From 18 December 2026, 23:35 the 5-hour window's limit is 90 % (D5).** Wherever this section
says 76 for the 5-hour window read 86 (the watch's stop and the launch gate), and for 79 read 89
(the agents are stopped). The week's numbers do not change.

- **The probe**: `python -I tools/usage_probe.py --note=<what>` before every launch and after every
  report; the rows are in `.logs/usage/usage.csv` and the ledger in PROGRESS.md gets each run's
  points (the 5-hour % after minus before, shared over the runs that overlapped).
- **The watch**: one background command `python -I tools/usage_probe.py --watch --every=600
  --stop-5h=76 --stop-week=78 --stop-top=78` runs while agents are out; it ends, and so wakes the
  lead, when the 5-hour window, the week or the top model's own week reaches its limit. After that
  wake the lead starts it again with `--stop-5h=79` as the last line. The probe at every launch and
  report is the first line of defence; the watch is the second.
- **Launch gate**: a run is launched only if 5-hour % now + what the running agents are still
  expected to use + the new run's expected use + 6 points kept for the lead's own turns is at most
  76. Only the lead launches agents; agents do not start agents of their own. First guesses until measured: an
  Opus run 6 points, Sonnet 2, Haiku 0.3. After wave 1 the ledger's own averages replace them.
  Week: no launch above 76 %.
- **At the 5-hour stop (76 %)**: the lead tells the running agents to commit what works and report
  within five minutes; at 79 % it stops them. It writes the state block in PROGRESS.md, commits,
  pushes, sets a one-time wake-up (CronCreate) three minutes after the reset and starts
  `python -I tools/usage_probe.py --until-reset --every=600` as a second wake-up. A stopped run is
  picked up by a message to the same agent, or by a new one from its track's notes file. On waking it reads PROGRESS.md and goes on.
- **At the week's stop (78 %, also for the top model's own week)**: the same hand-over, **no
  wake-up**. And **no wake-up is set for after Monday 21 December 15:30**, whatever the numbers:
  the week resets at 16:00 and the new week is the team's (Max, 13 December 2026). The job
  continues when the team says so.
- **Unknown is not safe**: if the probe fails three times, nothing new is launched and the running
  agents finish; the lead reports.
- If VS Code is closed, the wake-ups are gone: a new chat continues with "continue the graphics
  overhaul from Documentation/reports/graphics_overhaul/PROGRESS.md on branch graphics/overhaul-18dec".

## 8. Permissions (granted 18 December 2026) and what stays off-limits

Granted for the whole job: the branch `graphics/overhaul-18dec` and the three track branches, each
in its own folder in `source`; commits after every step; pushes of those branches to GitHub; Godot
windows that open for seconds, Blender without a window, tests at up to about 80 % CPU; about 4 GB
on C: (11 GB free at the start) for four work folders and the play folders; the MakeHuman add-on
and its CC0 assets into Blender; reference pictures and the listed videos into folders git ignores;
a small Python package if a check needs one; waking after a 5-hour reset.

For agents, three lines of CLAUDE.md are answered by these decisions and do not stop the work:
"stop at the end of each phase" and "suggest a commit" (the team asked for unattended work: commit,
push and go on), commits "when the team agrees" (agreed here, for this job's branches), and "then
ask Max what is left" (what is left goes in the report and the track's notes file).

Never, by anyone in this job:
- `main`: no merge into it, no push to it. No force-push, no rebase of pushed commits.
- No change under `Game/sim/`, no physics switch flipped, no AI training.
- Nothing deleted that existed before 18 December 2026 21:00; no `rm -rf`, no `git reset --hard`,
  `git checkout -- .`, `git restore .`, `git clean`, `git stash` (the stash is shared with other
  sessions). A file that is in the way gets a new name next to it.
- No work in any other folder of `source` (other sessions may be at work there; the main folder
  `WindsurfingMMZB` has loose work of Max's). Only the four `WindsurfingMMZB-graphics*` folders,
  the play folders this job makes, and `.screenshots/`, `.logs/`, `.sim_output/` inside them.
  Two folders may be read, never written: `WindsurfingMMZB-videos` (video 07; a tool that writes
  next to the video gets a copy of what it needs under `.sim_output/`) and
  `WindsurfingMMZB-play-18dec2026-realism` (the launchers' pattern).
- Only processes this job started are stopped, by their own process id.
- No real maker's or person's name or logo in `Game/`; the add-on's code is not committed; every
  downloaded asset has its licence written in `sailor_model.md` before it is committed.
- An action the permission system refuses twice is skipped and reported, not worked round.

## 9. Working unattended

- **Where**: each track's agent works only in its own folder and branch, made by the lead with
  `git worktree add`. **One git writer and one Godot at a time per folder**: in the lead's folder
  only the lead commits, except while the joiner runs there (then the lead waits); Haiku helpers
  write their one file and do not commit; a build or a suite there runs alone.
- **An agent's shell starts in the lead's folder on every call**, whatever it did before. So every
  Bash call of a track starts with `cd "<its own folder>" &&`, Edit and Write take absolute paths
  inside its folder, and before every commit `git branch --show-current` must print its own branch.
- **Shell**: every Bash call starts with
  `export GODOT="/c/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe" BLENDER="/c/Program Files/Blender Foundation/Blender 4.5/blender.exe"`
  (the shell does not keep them). Long scripts go in a file, not a heredoc; no `&` at the end of a
  chained command.
- **Checks while working**: a track runs only its own test files (`tools/test.sh unit -gselect=<name>`)
  and `tools/check.sh`; the whole suite (`tools/test_parallel.sh unit --jobs=8`) runs once per wave,
  by the joiner, so three tracks do not load the PC at once.
- **Commits**: small, with a clear message, pushed after each; `.import` and `.uid` files committed,
  `Game/.godot/` never.
- **Disk**: before a new folder or a build, `df -h /c`; under 4 GB free nothing new is made and the
  lead reports.
- **The state block** at the top of PROGRESS.md always says: the milestone, which runs are out,
  which are joined, the next action, the last usage numbers. It is updated and committed after
  every launch, report and join.
- **The team's look** is not waited for: at each milestone the play folder and a short "what to
  look at" list are made, and the work goes on. What only a person can judge (how it looks in
  motion on Max's screen, how it feels) is listed as not verified.

## 10. Risks, and what happens then

| Risk | Then |
|---|---|
| MPFB does not install or run without a window, or its export is wrong in Godot | The script-built body (D2); F2 is built on the bone list either way |
| The detailed sailor costs too much with a fleet | Levels of detail; the old figure beyond a distance; the pose rate; the table decides |
| More twist makes the sail look eased (Max, 26 November) | R1.1's done-when; the boom-level chord never moves; if the picture still reads eased, the twist's lower part is drawn smaller than measured and the difference is written down for the team |
| A new mapping shakes (the physics' body alternates by centimetres per tick at 24 kt) | Ease in `sim.time_s` time as the polish of 6 November did; `figure_motion`'s numbers against the baseline |
| Two tracks need the same file | Only F edits `windsurfer.gd`; R gives F a function to call. The joiner resolves, the author's intent wins |
| The PC restarts or VS Code closes | Everything is committed and pushed after each step; the state block says where to go on |
| Auto mode refuses an action | Skipped and reported (section 8); three refusals in a row pause auto mode, so agents avoid the listed commands from the start |
| C: fills up | The disk rule in section 9; play folders of earlier milestones of this job may be zipped, not deleted |
| Only video 07 is on this PC | Its measurements are in the reports; pictures of 07 for side-by-sides; a listed video is downloaded only if a done-when cannot be judged without it |
| An agent reports success that is not there | The joiner re-runs the checks and the capture set; the lead looks at the pictures itself |

## 11. Not in this job

The water's shader and the draw distance (GR15, GR16), the camera (GR9), sound, the beach (E08.S05),
a face and hair (the helmet and glasses cover them), women's and youth bodies (the body script takes
the numbers, so they can follow), per-size gear models, anything in the physics. Wishes for the
physics found on the way are collected in `PHYSICS_REQUESTS.md`: a bend shape for the mast, per-foot
press, pumping, downhaul and outhaul, the manoeuvre's phase as state.

## 12. The independent review

Before the first build run this plan is read by a reviewer that did not write it, and a preflight
runs the commands the plan leans on. Their findings and what changed are listed here.

**Done 18 December 2026, 21:35 to 22:00.** The preflight (Sonnet) is in [baseline.md](baseline.md):
the check passes (606 files), the unit tests have one red, a known one
(`test_feet_press.gd`, `test_left_in_the_middle_the_board_sails_exactly_as_before`), the "before"
pictures are in `.screenshots/overhaul/before/`, the rig view runs at 4.9 ms of GPU time, and MPFB
2.0.18 builds and exports a rigged human with no window (19 158 vertices with its helpers; a
53-bone rig with fingers or a 163-bone one with toes). The reviewer (Opus) read the plan against
the code and CLAUDE.md. What it found and what changed:

| Finding | Change |
|---|---|
| Nothing stopped the job at the week's reset; the wake-ups would have run into the new week | Section 7: no wake-up after Monday 21 December 15:30 |
| An agent's shell starts in the lead's folder on every call, so a track could test or commit the wrong branch without noticing | Section 9: `cd` first in every call, absolute paths, the branch checked before each commit; one agent proves it in a sibling folder before the wave starts |
| CLAUDE.md tells agents to stop at a phase's end, to commit only when the team agrees and to ask Max | Section 8: the three lines answered by the team's decisions; every brief says so |
| Too many writers in the lead's folder (the joiner, the lead's own commits, builds) | Section 9: one git writer and one Godot per folder |
| The far pose rate lives in `Game/race/`, which the plan forbids; the strip-sail launcher flips a physics switch (and `--sail.*` is dropped with `--play=open`) | Both dropped (F3.2, L6) |
| Files no track owned: `effects.gd`, the suit's shader, a view for the body, the settings files; harness lines drawn by two tracks; `visual_math.gd` shared; the spot's outfit would have needed Max's map files | Section 4: owners named; harness lines are F's; the outfit comes from a table in the figure's code, nothing under `Game/maps/` changes |
| The two mast-bend sources were quoted wrongly (the tunnel's number is per pascal of pressure x lift coefficient, on top of 0.11 m of set) and disagree | R1.2: the tunnel's law is the mapping, video 07 the check, the gap written down |
| The body's fields already move the centre of mass the hips follow: reading them again would count the motion twice | F1.1: they share the motion out over the joints, nothing is added |
| Bone poses set per tick are not smoothed between ticks, and the check read the capsules | F2.1: bones posed every frame; the check reads the bones and can fail |
| The body must be built to the game's bone lengths, with twist bones | B1.2 |
| `tools/blender.sh` starts with `--factory-startup`: MPFB would be off | B1.1 |
| 32 boards at 60 fps is a physics matter (20 and the player today) | Rule 8: the picture's own cost, at most 1 ms more with 21 boards |
| A new mesh attribute on the sail would not reach the 36 brand sails | Rule 11: the sail changes by shader only |
| Several done-whens were pictures only | Rule 12: a number and a test per mapping, and a real sailing run that logs every drawn quantity's range |
| Captures read the settings file the player's own game uses | Rule 13 |
| Three tracks writing one sources file would conflict at every join | Rule 14: one file per track, and a notes file |
| The stop rules had holes: nothing watched 79 %, the lead's own use was not in the gate, the top model's week was not a stop, `--until-reset` did not loop | Section 7 and `tools/usage_probe.py` |
| No task showed the forces themselves | R2.4, the load view |
| Order: the kit shown in the wave it is built; the fleet check before the figure; what to cut first | The `Kit_*` names (B1.2, F2.2); F3.2 measures; the cut order in section 5 |
| Wrong facts: `rig_visuals.gd:557` caps the step, `felt_bounce_dps` is the simulation's, `windsurfer.gd` is not the only reader, the config's strip switch does not travel | Sections 2, 3 and R1.1 |

Left as risks, not checkable beforehand: Godot's pictures while the screen is locked (a capture
that comes out black is retried once, then the numbers decide and the report says so); how long a
background watch may run (the probe at every launch is the first line); the disk (about 5 to 6 GB
of the 11 free will be used: the 4 GB floor and the 6 GB rule for play folders).
