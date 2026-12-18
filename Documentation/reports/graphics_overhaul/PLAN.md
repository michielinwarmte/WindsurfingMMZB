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
| D5 | Usage | Tracked by Haiku background probes (`tools/usage_probe.py`); at most 80 % of each 5-hour window, stop for good at 80 % of the week |
| D6 | Agents | At the same time at most 3 Opus, 5 Sonnet, 20 Haiku |
| D7 | Permissions | Granted for the whole job, section 8 |

Earlier answers this builds on: Max's goal for the sailor (6 November 2026, backlog E08: "more
realistic graphics and joints, with wetsuit, impact vest and lycra for the competition"); Q34
(third person, customisable, look is free); Q18 (made-up brands, no real maker's name in `Game/`);
the whole game is fin slalom (27 November 2026).

## 2. What is there today (read on main `c573829`)

**The picture.** `Game/windsurfer/`: `windsurfer.gd` (`_copy_state_to_visuals`, the one place where
physics state goes to the picture), `rig_visuals.gd` + `sail_cloth.gdshaderinc`, `mast_bend.gdshaderinc`,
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
| Mast to leeward | 0.12 m at the head at full pull | Video 07: about 0.2 m at 1.8 m above the boom; tunnel: masthead 2.2 to 2.6 mm per pascal |
| Mast back (luff curve) | fixed 0.85 m | fixed is right for the rigged shape; it does not breathe with the load |
| Belly | fixed `camber`, less when fluttering | the centre of effort moves with the angle of attack (`ce_height_table_*`); the sail looks the same at every angle |
| Luffing | from the load `cl, cd` | `is_luffing`, `alpha_rad` exist and are not read |

**Computed by the physics and not drawn at all** (fields of `WindsurferSim` unless noted):
`knee_bend_m`, `leg_sway_m`, `hang_back_m`, `one_body_drop_m`, `pulled_in_m`, `rail_press`,
`trim_press_m`, `feet_roll_press`, `feet_pitch_press`, `harness_tension_n` (only hooked or not),
`harness_jolt_n`, `hand_force_world`, `leg_force_world`, `mast_foot_force_world`, the near-fall
shares `lee_fall_share`, `windward_fall_share`, `tipping_share`, the airtime's `launch_coupling`,
`rider_pitch_rate_rads`, `rider_roll_rate_rads`; the hull's `trim_deg`, `felt_bounce_dps`,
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
4. **Time.** Ease with `sim.time_s`, not the frame's delta; snap when the gap is over 0.5 s (as
   `figure_skeleton.gd:358`, `drawn_rig.gd:87`, `rig_visuals.gd:557` do). Costly detail is skipped
   on far boards (`set_far_away`).
5. **The old figure stays** as the fallback, the far figure and the tests' reference (E08.S02).
   A setting chooses; the detailed sailor is the default.
6. **Sign conventions** (CLAUDE.md rule 5) are tested on both tacks for every new mapping.
7. **Tests.** A new behaviour gets a test. The existing picture tests (`test_sailor_figure.gd`,
   `test_rig_visuals.gd`, `test_gear_models.gd`) stay green or are rewritten keeping what they
   guard. No new red against the baseline (main has nine known reds; the baseline list is made
   first, section 5).
8. **Frame budget.** Measured before and after: the rig view's GPU time and draw calls, and the
   fleet of 16, 24 and 32 on the release build. Target: 32 detailed sailors on screen at 60 fps on
   this PC, or a level-of-detail rule that gets there.
9. **Look it up first** (CLAUDE.md): the video reports (`Documentation/reports/video/`), video 07
   on this PC, then the web with sources. No real maker's name or logo in `Game/`.
10. **Plain language and simple code**, static types, Godot 4.7 API (look it up with
    `tools/api_docs.sh`), numbers that tune the look as named constants with their source.

## 4. The work

Three tracks that own different files, so they run side by side, and a lead track that joins them.
Each track is one Opus run per milestone, in its own work folder and branch.

### Track R: the rig (sail, mast, boom, fin, board)

Owns: `Game/windsurfer/rig_visuals.gd`, `drawn_rig.gd`, the `.gdshader` and `.gdshaderinc` files,
`tools/blender/build_rig_models.py` and `Game/assets/models/{sail,mast,boom,board,fin}.*`,
`Game/tests/unit/test_rig_visuals.gd`, `Game/dev/rig_view.gd`, `Game/world/effects/` for R3.
Branch `graphics/rig`, folder `WindsurfingMMZB-graphics-rig`.

| ID | Task | From the physics | Done when |
|---|---|---|---|
| R1.1 | **Twist from the physics.** Strip sail on: the drawn head twist is `sail.strip_top_twist_rad`. Off: the twist the same load gives by the tunnel law and the strip model's steady answers (a small table made by a dev script from `SailStrips`, so both look alike), eased with the strip model's 0.2 s lag. Shape: straight from 0.31 of the height | `strip_top_twist_rad`, `aws_ms`, `alpha_rad`, `twist_share`, `config.strip_sail` | At 18 kt on a reach the drawn head twist is 16 to 26 degrees near 130 Pa; with strips on it equals the strip's within 0.5 degree; a puppet draws the same; the boom-level chord stays at the sheet angle (Max, 26 November: more twist must not look less sheeted in; compare the `drone_front` picture before and after) |
| R1.2 | **The mast bends with the load.** To leeward by the tunnel's 2.2 to 2.6 mm per pascal at the masthead with a cantilever's shape above the boom, checked against video 07's 0.2 m at 1.8 m above the boom; the luff curve breathes a little with the same load; a short spring so a gust and a landing show | `aws_ms` (pressure), `lift_n`, `force_world`, `sail_side` | The numbers above in a test; a picture sequence through a gust |
| R1.3 | **The loose leech.** The upper leech between the battens goes slack and trembles when the top is twisted off or unloaded, and the head falls away in a gust and comes back (the twist's lag); still as a membrane when loaded | twist level, `cl`, `cd`, `aws_ms`, `is_luffing` | Sequence pictures at 12, 18, 24 kt and in a gust; nothing moves on a loaded steady sail except what the load moves |
| R2.1 | **Belly and luffing by angle of attack**: the draft's depth and place follow the angle of attack and the load; the luff bubble comes from `alpha_rad` and `is_luffing`; strip sail on (the player's own board): flutter per height from the strips' `attached` | `alpha_rad`, `is_luffing`, `cl`, `ce_local`, strips | Pictures across sheeted in, eased, luffing, stalled |
| R2.2 | **The flip**: at a tack or gybe the battens go over from the bottom up with a snap, not all at once | `sail_side`, `is_backwinded`, `aws_ms` | Sequence pictures; the hands' test (`windward_arm_offset`) stays green |
| R2.3 | **The rig's small moving parts**: the mast foot's rubber joint bends where the mast leaves the deck; harness lines taut under load and swinging when unhooked; the uphaul rope hangs and swings | `sim.rig.basis`, `harness_tension_n`, board motion | Close-up pictures (`mast_foot`, `boom` views) |
| R3.1 | **Board and fin cues**: air drawn down the fin when it ventilates, the nose's spray when it spears, water off the tail in the air, the rail's bite | `fin.ventilated_share`, `immersed_fraction`, `bow_immersion_m`, `bow_drag_n`, `launch_coupling`, `rail_grip_n` | Pictures of each case made to happen in a dev view |
| R3.2 | **Surface detail on all gear by shader** (not per model, so the 63 gear items gain it): film gloss and see-through, batten pockets and seams in relief, the deck's grip, carbon on mast and boom; the default board's flat tail rebuilt (GR5) | none | Close-ups; `test_gear_models.gd` green |

### Track B: the sailor's body and kit (Blender)

Owns: `tools/blender/build_sailor.py` and `tools/blender/sailor_*.py`, `Game/assets/models/sailor/`,
`Documentation/reports/graphics_overhaul/sailor_model.md`. Branch `graphics/sailor-model`, folder
`WindsurfingMMZB-graphics-body`.

| ID | Task | Done when |
|---|---|---|
| B1.1 | **Spike, first hour**: install MPFB into Blender 4.5 from the command line, make a human, add a rig, export glTF, all without a window (`tools/blender.sh`). Download pinned by its SHA-256. If it fails after an honest try: the script-built body (lofted limbs and torso on the game's joints, simple hands and feet), and say so in the report | One command rebuilds `sailor.glb` from nothing |
| B1.2 | **The body**: an athletic male racer (top slalom sailors are about 1.85 m and 90 to 95 kg; the game's default sailor's height comes from `SailorConfig`), helper geometry removed, a rig with fingers and at least one toe bone per foot, bones named and listed for the game (`sailor_bones.json`: each game joint and its bone, parents, rest directions) | At most 25 000 triangles; skeleton imports in Godot as `Skeleton3D`; `SKELETON.md` written |
| B1.3 | **First materials**: skin, neoprene, with the limbs' own coordinate stored in the mesh (shoulder 0 to wrist 1, hip 0 to ankle 1) so one mesh serves the short and the full wetsuit by a shader number | A picture of the bare model in Godot in both outfits |
| B2.1 | **The kit**: helmet (close water-sports shape, brim) and sunglasses, impact vest with the race lycra over it (number, colour), waist harness with spreader bar and hook, neoprene shoes; seams, panels, a wet shine. Parts that bend with the body are skinned to the same bones; rigid parts sit on a bone | Contact sheet of both outfits from eight sides and close-ups of hand, foot, head, harness |
| B2.2 | **Hands and feet**: a grip pose and an open pose for each hand (finger bones), toes that spread and press | Pictures on a boom-sized tube and on a strap |
| B3.1 | **Variety and cost**: kit colours per racer by shader numbers (lycra, helmet, wetsuit accents), two or three body builds by scale, levels of detail (full, about a quarter, and the old figure far away) | 32 different-looking sailors within the frame budget |

### Track F: the figure in the game (Godot)

Owns: `Game/windsurfer/figure_skeleton.gd`, `figure_feet.gd`, `figure_hands.gd`, `sailor_figure.gd`,
new `skinned_sailor.gd` and `sailor_suit.gdshader`, `windsurfer.gd` (the only track that edits it),
`Game/dev/figure_view.gd`, `figure_motion.gd`, `Game/tests/unit/test_sailor_figure.gd`, new
`test_skinned_sailor.gd`. Branch `graphics/sailor-figure`, folder `WindsurfingMMZB-graphics-figure`.

| ID | Task | From the physics | Done when |
|---|---|---|---|
| F1.1 | **The body shows the physics' body.** The joints follow the fields that are not read today: knees by `knee_bend_m` and `leg_sway_m`, the hips' drop and hang-back, the pull toward the sail, the ankles and toes by the feet's press and the rail's, the arms long and locked under load and bent when pulled in, the harness lines' sag by the tension, a jolt on `harness_jolt_n` | the fields in section 2 | A test per field: it moves the drawn joint the right way on both tacks; `figure_motion` shows no more shake than the baseline; contact sheets at 12, 18, 24 kt |
| F1.2 | **Near-falls and air**: the body reacts before a fall (arms, trunk and head counter as the fall shares rise) and tucks in the air | `lee_fall_share`, `windward_fall_share`, `tipping_share`, `launch_coupling`, the rider's rates | Sequences of a near-catapult and of a jump |
| F2.1 | **The skinned sailor**: `skinned_sailor.gd` lays the body's bones on `FigureSkeleton`'s joints every tick (limbs aimed joint to joint with the roll from the pelvis and chest, the spine along `spine_point`, head, feet with the toe bend, hands turned round the boom with the grip pose), smooth between physics ticks; `SailorFigure` chooses detailed or simple; player, AI boards and LAN puppets alike | the skeleton | The old figure's tests pass on both; hands within 2 cm of the boom, feet on the deck, no bone stretched; `figure_interp_check` passes; pictures from six sides |
| F2.2 | **The kit in the game**: the outfit by the spot's water (a field on `Spot`, default the full suit), the lycra in the race's colour, settings switch "Detailed sailor" | spot, race colour | Pictures at Sotavento, the lake and open water |
| F3.1 | **Manoeuvres and falls**: the gybe's foot change (back foot first at the end of the turn), the mast hand in the tack, a fall that goes limp by its kind (catapult over the front, fell back, tipped) instead of tipping as one piece, the waterstart's rise | `stance`, `fall_kind`, `fall_side`, boom side | Sequences of tack, gybe, each fall, the waterstart; no joint jumps more than the test's limit |
| F3.2 | **The fleet**: the frame with 16, 24, 32 sailors (release build), level-of-detail distances, the pose rate far away | — | The table in PROGRESS.md; 32 at 60 fps or the rule that gets there |

### Track L: the lead's joining work (Sonnet and Haiku agents, the lead decides)

| ID | Task | Who |
|---|---|---|
| L0 | Preflight and baseline: check, tests (the list of today's reds), the "before" pictures, the frame numbers, MPFB's download checked | Sonnet |
| L1 | The capture set `tools/graphics/capture.sh`: one command that makes the same pictures and sequences before and after (reach at 12, 18, 24 kt, a gust, chop, tack, gybe, a fall, close-ups), into `.screenshots/overhaul/<label>/`, and a contact sheet per label | Sonnet |
| L2 | Reference notes with sources, one short file each in `research/`: wetsuit panels and colours, helmet, impact vest and lycra, harness and hook, hands on the boom, feet in the straps and neoprene shoes, mast bend and loose leech in words and numbers | Haiku, one per topic |
| L3 | After each wave: merge the three branches into `graphics/overhaul-18dec`, check, all tests, the capture set, a read of each diff by an agent that did not write it, fix what the joining broke, push | Sonnet (the joiner) |
| L4 | The lead looks at the contact sheets against the done-whens and video 07, decides, writes PROGRESS.md and launches the next wave | Fable |
| L5 | Documents at each milestone: `SOURCES.md`, `PHYSICS_REQUESTS.md`, the report with before and after pictures, ROADMAP (GR3, GR5, new GR items), backlog E08 and E16.S07, `Documentation/PROGRESS_LOG.md` | Sonnet, the lead reads |
| L6 | The play folder at each milestone: `tools/release.sh build`, then `source/WindsurfingMMZB-play-<date>-graphics-m<n>` with launchers after the pattern of `WindsurfingMMZB-play-18dec2026-realism` (open water, lake, Sotavento, each also with the mouse body on; at milestone 2 one with the strip sail on) | Sonnet |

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
F2 needs B1's model: if B1 fell back to the script-built body, F2 uses that.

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

- **The probe**: `python -I tools/usage_probe.py --note=<what>` before every launch and after every
  report; the rows are in `.logs/usage/usage.csv` and the ledger in PROGRESS.md gets each run's
  points (the 5-hour % after minus before, shared over the runs that overlapped).
- **The watch**: one background command `python -I tools/usage_probe.py --watch --every=600
  --stop-5h=76 --stop-week=78` runs for the whole job; it ends, and so wakes the lead, when a limit
  is reached.
- **Launch gate**: a run is launched only if 5-hour % now + what the running agents are still
  expected to use + the new run's expected use is at most 76. First guesses until measured: an
  Opus run 6 points, Sonnet 2, Haiku 0.3. After wave 1 the ledger's own averages replace them.
  Week: no launch above 76 %.
- **At the 5-hour stop (76 %)**: the lead tells the running agents to commit what works and report
  within five minutes; at 79 % it stops them. It writes the state block in PROGRESS.md, commits,
  pushes, sets a one-time wake-up (CronCreate) three minutes after the reset and starts the probe
  with `--until-reset` as a second wake-up. On waking it reads PROGRESS.md and goes on.
- **At the week's stop (78 %)**: the same hand-over, **no wake-up**: the new week is the team's
  (Max, 13 December 2026). The job continues when the team says so.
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

Never, by anyone in this job:
- `main`: no merge into it, no push to it. No force-push, no rebase of pushed commits.
- No change under `Game/sim/`, no physics switch flipped, no AI training.
- Nothing deleted that existed before 18 December 2026 21:00; no `rm -rf`, no `git reset --hard`,
  `git checkout -- .`, `git restore .`, `git clean`, `git stash` (the stash is shared with other
  sessions). A file that is in the way gets a new name next to it.
- No work in any other folder of `source` (other sessions may be at work there; the main folder
  `WindsurfingMMZB` has loose work of Max's). Only the four `WindsurfingMMZB-graphics*` folders,
  the play folders this job makes, and `.screenshots/`, `.logs/`, `.sim_output/` inside them.
- Only processes this job started are stopped, by their own process id.
- No real maker's or person's name or logo in `Game/`; the add-on's code is not committed; every
  downloaded asset has its licence written in `sailor_model.md` before it is committed.
- An action the permission system refuses twice is skipped and reported, not worked round.

## 9. Working unattended

- **Where**: each track's agent works only in its own folder and branch, made by the lead with
  `git worktree add`. Sonnet helpers of a track work in that track's folder when its Opus run is
  not running, or on files no one else owns in the lead's folder.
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

(to be filled in)
