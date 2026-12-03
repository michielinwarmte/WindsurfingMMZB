# The tail that lifts: the research plan (3 December 2026)

Status: **plan agreed with Max on 3 December 2026; the night runs to 09:00 on 4 December.** Backlog: E01.S22 (sheeting
in lifts the tail), with E01.S08 T10 (the fin lifting the board) and E01.S08 (the wet length). The physics is
Michiel's: every change is a switch, and with the switch off the game is exactly the old game. Pushed at the end
(Max: "push"), not merged into `main` without Michiel's OK.

**The order (Max, 3 Dec): first the physics, then the control of the physics.** "That the tail lifts up so much is
definitely a physics thing." Tonight is the physics only, measured with the controls held fixed. The autopilot,
the sailor's technique rules and the gamepad come after ("it can also be that the autopilot is not doing something
right"). AI races are later.

## 1. What Max sees and knows: the yardstick

### What the game does wrong (Max's words)

| Date | Max's words |
|---|---|
| 26 Nov 2026 | "the fin lifting straight up is frustrating me" (lake chop) |
| 27 Nov 2026 | "it is lifted at the fin and nose is in the water" |
| 1 Dec 2026 | "more sheet in is slower because than tail lifts uo" (gamepad, RT = direct sheet) |
| 3 Dec 2026 | "when planing the tail of the board lifts up, in real life this never happens never!" |
| 3 Dec 2026 | "sheeting fully while planing makes it worse" |
| 3 Dec 2026 | "maybe the sail is pushing really hard down (maybe also a cause for the wetted length)" |
| 3 Dec 2026 | "the fin lifts up max 300 N ... the rig + character is way more so it should never lift up" |
| 3 Dec 2026 | **"the fin needs to react to the forces actually on it, not only by speed"** (the instruction for the fin) |
| 3 Dec 2026 | "ai races are later. it can also be that the autopilot is not doing something right. first the physics than the control of the physics. that the tail lifts up so much is defenitly a physics thing" |

### What a real board does (Max's answers, with where they are recorded)

| What | Max's answer | Recorded in |
|---|---|---|
| At speed, left alone | **"nose flies up if you don't control it"** (3 Dec); "nose up, railed a bit" (3 Dec) | this plan |
| More fin load | **"mostly pulling towards you with the front foot, and in combination with more side pressure on the fin you can fully lift the nose up 20+ degrees or more"** | QUESTIONS.md Q54 (26 Nov) |
| Weight on the feet | **almost all on the back foot**, and he can lift the nose with the front foot | archive/PLAYTEST_UPGRADES.md (Oct); confirmed 3 Dec |
| Back foot when planing | "all the strength I have" in the back foot from 35 to 40 km/h | PHYSICS_SPEC.md (planing technique) |
| The rail on a reach | "crosswind a little bit, 1 to 3 degrees" | PHYSICS_SPEC.md, `fin_load_bank_deg` (30 Oct) |
| His gear | 85 kg with everything; Patrik 115, 39 cm fin, 8.0 sail | PHYSICS_SPEC.md, PROGRESS_LOG (30 Oct) |
| The mast foot | "around 1.2" m from the tail | PROGRESS_LOG (30 Oct) |
| Boom and lines | boom 1.40 to 1.60 m; the harness lines a bit behind the centre of effort, the front arm carrying more (55/45 to 60/40) | PHYSICS_SPEC.md (30 Oct) |
| The straps | back straps' middle over the fin box's front screw, 0.235 m from the tail; front strap 0.825 m | PHYSICS_SPEC.md, `BoardConfig` (30 Oct) |
| Fin sizes | his fin chart by wind (Q56) | reality_fixes/PROGRESS.md (27 Nov) |
| Videos | 8 slalom videos analysed: planing on the last 0.5 to 0.7 m, rig raked ~31 degrees and tilted ~24 to windward, board level within ~5 degrees from ahead | reports/video/, the Claude Doc "Windsurf video analysis" (25-26 Nov) |
| Speeds | roughly 30 to 35 kn in the videos; Sotavento 50-55 km/h out, 65+ in | Q53 (26 Nov) |
| GPS | no Strava/GPS tracks | Q52 (26 Nov) |

**The two facts that decide it.** On a real board at speed **the nose wants to go up**, and **more side
pressure on the fin helps lift the nose**. The game does the opposite of both: the nose goes down, and more fin load
(sheeting in) lifts the tail. The research has to find where the game's forces point the wrong way.

The only thing not in Max's answers: **which rail is lower** when "railed a bit" (the windward rail where he
stands, or the leeward rail under the sail). That decides whether the fin's lift tilts down (pulling the tail
down, the nose up) or up. Asked on 3 Dec; answer: ___

## 2. What the game already told us (26-27 November, `physics/reality-fixes`)

- The bent fin pushes the tail **up**: 129 N on the default gear at 18 kt, 330 to 350 N on the race gear
  (97 l, 5.7 m², 38 cm fin) at 24 to 30 kt (42 to 44 % of what the hull carries), spikes of 950 to 1 380 N in
  the game's sea. 21 N of it comes from the board's tilt, the rest from the bend.
- It acts 0.18 m from the tail. The game's board rides on about **1.0 m** of wet bottom (real 0.5 to 0.7), so
  the water carries it about 0.82 m from the tail: the fin has a **0.64 m lever** and rocks the nose down with
  about 80 N m, nearly all of the front foot's limit (88.5 N m).
- **Why 300 N is enough, although the sailor weighs much more.** 300 N can't lift the windsurfer, but it doesn't
  need to. It pushes at the very tail, far behind where the water carries the board, so it works as a lever and rocks the board.
  On a real board the lever is short and the push only helps carry the tail, where the back foot stands anyway.
  It feeds itself in the game: nose down, more wet bottom, a longer lever, more nose down.
- The fin's up-push grows with about the **square** of its load (twice the pull, four times the push), so
  sheeting in makes it much worse.
- Hooked in, the game's harness hands a good part of the sailor's weight to the rig, and the rig presses it
  into the **mast foot, 1.2 m from the tail** (`_apply_rig_forces`). Sheeting in raises the harness pull. That
  may be Max's "the sail is pushing really hard down". The player's rig also stands too upright (raked ~10
  degrees against 31, tilted 12 against 24), so the sail lifts only 147 to 249 N to offset it.
- Tail riding by sailor settings alone (26 Nov): 0.44 m wet, but the hull porpoised and one run fell.
- `trim_aft_when_spearing`, the legs at 0.8 Hz, and the sail's sheet-in changes (26-27 Nov) are on
  `physics/reality-fixes`, **not in the gamepad build Max played**.

## 3. "The fin must react to the forces actually on it": what that means in the model

Today the fin is worked out as **one wing at one point, from the speed and one slip angle**:
1. one slip angle for the whole fin (at its centre of pressure), so its lift is ½ρv² x area x a curve of that angle;
2. that lift is spread over the span in a **fixed shape** (elliptic), whatever the fin is doing;
3. the bend follows the lift, but **the bend never changes the flow**: a bent piece of fin still sees the same angle;
4. **no twist and no rake**: the model is a straight beam ("no sweep", `fin_config.gd`), while a real slalom fin
   is raked back and twists as it bends;
5. below `min_speed_ms` the fin gives nothing at all; spin-out is a fixed angle (15 degrees, off by default);
6. (the control, for later) the sailor's answers to the fin are rules keyed to **speed**: the trim aim by speed,
   `trim_aft_when_spearing` faded 12.3 to 13.5 m/s, the planing technique 9.7 to 11.1 m/s.

**The load-driven fin (the main build of the night).** Each of the fin's 20 pieces (strips) gets its own forces:
- its **own flow**: the board's speed, roll, pitch and heave at that piece's depth, less the water's own motion
  there;
- its **own angle**, from how far it has bent and twisted, and the board's rail;
- its **own lift**, along its own direction. So the shape of the load follows what the fin is really doing, and the
  up-or-down part of the fin's force comes from each piece's actual tilt (rail plus bend). The rail to windward turns
  it down, as Max's Q54 needs;
- the **bend and the twist from those loads**, with the fin's real rake (a raked blade that bends turns its
  tip to a smaller angle, so the load moves toward the root), worked out to a balance every step (load ->
  bend and twist -> load), the stiffness still from Nascimento's two measured flex tests;
- **spin-out from the load** near the surface (how hard the top of the fin sucks against the air above), not a fixed
  angle.

Later, in the control phase: the sailor's trim answers checked against what the feet actually feel (the fin's
load under the back foot, the nose's push), not the speed alone.

The checks it must pass before it goes in a run: a stiff, straight fin in steady flow gives the old fin's total
within 2 %; both of Nascimento's flex tests still repeated; the same on both tacks; the rail to windward turns
the vertical force down; no NaN; the cost per step measured (17 AI boards must still run at 60 fps).

## 4. The suspects, ranked after the first block

**How the physics is tested: with the controls held fixed.** The probe sets the sheet, the rig's rake and lean,
the sailor's body position and weight on each foot, and the rail to fixed values, and nothing reacts: no
autopilot, no trim-by-feel, no balance reflex, no gamepad blend. Only a slow course hold on the rig so the board
stays on its reach (logged, so its effect is visible). The body is put where Max puts his: almost all the weight
on the back foot, the rig raked and tilted like the videos. If the tail still lifts like that, it is the physics.
Max's own recorded run is replayed only to reproduce what he saw.

### The physics (tonight)

| # | Suspect | Test | Evidence to find |
|---|---|---|---|
| H1 | **The fin doesn't react to the forces on it** (section 3) | the load-driven fin on/off | raked-fin bend-twist (swept-wing aeroelastics), fin torsion stiffness, fin FEA and fluid-structure papers, ventilation of surface-piercing foils |
| H2 | **The sail pushes down** (Max's idea): the harness hands the sailor's weight to the mast foot 1.2 m from the tail; the upright rig lifts too little; sheeting in raises it | the mast foot's vertical force, the harness pull and the sail's up/down part against the sheet 0 to 100 %; rake-first rig for the player | measured mast-foot loads (instrumented boards), VPP rig lift; Max: almost all weight on the back foot |
| H3 | **The rail points the fin's force the wrong way** | rail -4 to +4 degrees, both ways | Max's answer on which rail; videos from ahead; technique sources |
| H4 | **The wet length is too long** (the hull's carrying point) and feeds the lever | the hull's carrying point against trim; the hull's clip (A-05) | planing tank data (Savitsky; Gourlay's RS:X), side views |
| H5 | **The weight's path**: with the body held where Max's is (almost all on the back foot), where do the forces really go (feet, harness, mast foot)? Can the front foot's pull (capped at 88.5 N m) lift the nose as Q54 says? | weight and pull held fixed at Max's values; the strap limit x1.5/x2 | Max's answers (section 1), video 07's body analysis |
| H6 | Sanity: the time step, the air under the board, the hull's clip | `--sim.substeps=6`, air lift on/off | — |

### Is the autopilot part of it? (tested tonight, Max: "you can test if the autopilot is the problem")

Every block 1 case runs twice on the same wind, sea and start time: (A) the controls held fixed at the values the
autopilot itself settles on in run B, and (B) sailed by the autopilot, by the player's controller with the gamepad's
path (RT/LT, the 20 % share), and Max's recorded run. If B's tail lifts more than A's, the control adds to it,
and the log says which part (the sheet it picks, the rake, where it moves the body, the balance reflex, the trim
rules). If A lifts as much as B, it is the physics alone. The answer is reported with the numbers. Fixing the
control still waits for the physics (Max's order).

### The control (later, after the physics is right)

The autopilot, the sailor's technique rules keyed to speed (the trim aim, `trim_aft_when_spearing`, the planing
technique), the balance reflex, and the gamepad (RT sheets in while the lean back is on LT; the 20 % autopilot
share). Then the AI races. Logged as follow-ups in the report, not worked on tonight.

## 5. The night, block by block (to 09:00)

**Before the night (this evening; Max ~10 minutes, me ~45)**
1. Max's recording: a launcher with `--record=` in his gamepad play folder; Max says in chat when he has recorded.
   His exact case (gear, wind, stick, triggers) is replayed in block 1.
2. Branch `physics/tail-lift-3dec` from `gp/gamepad-1dec` with `physics/reality-fixes` merged in (the lead's
   choice: the morning play folder has the gamepad and every physics fix), worktree `source/WindsurfingMMZB-tail`.
3. The probe `Game/dev/tail_budget.gd` (from `pitch_budget.gd`): each force's share of the pitch moment, the
   fin's up-push and its lever, per-strip loads, the wet length and the carrying point, the mast foot's force,
   the harness pull, the sail's up/down part, the weight on each foot, the rail; sweeping the sheet 0 to 100 %.
4. The queue: `tools/heads/pool.py` with the probe (it skips finished jobs, so it carries on after a stop),
   12 jobs on mask 0x55FF (~80 % CPU), and a summary script that prints one short table per block.
5. A 2-minute smoke run, then the night prompt (section 8) in a fresh chat.

**Block 1, measure (about 2 h of machine time), controls held fixed (section 4)**
- Sheet 0 to 100 % in 10 % steps x wind 12/18/24/30 kt x the default and race gear x flat, lake chop, open
  sea x two builds (as Max played it, and with the 26-27 Nov fixes), 3 start times; the body at Max's place,
  the rig as the videos. A rail sweep. Max's replay to reproduce what he saw.
- Answers first: **does the sail push the mast foot down as the sheet goes in (Max's idea)?** Which force grows most?
  Where does the weight go? **Is the autopilot part of it** (fixed controls against the autopilot, section 4)?
- Meanwhile (the lead): the literature, part 1 (fins: bend-twist, torsion, ventilation).

**Block 2, build the load-driven fin (the lead), while the pool runs the one-at-a-time tests**
- Section 3's model behind a switch (`FinConfig.strip_loads`, off = the old fin), its unit tests, the spec
  text. The pool meanwhile runs H2 to H6 one at a time on the worst cases of block 1.
- The literature, part 2 (mast-foot loads, rig lift, planing trim).

**Block 3, the new fin on the water (likely after the 5-hour reset)**
- The new fin on block 1's sweep (controls fixed); then with the biggest other physics cause from block 2 (by the data).
- Max's two real-world tests in the game: **left alone at speed, does the nose want to go up?** and
  **does more fin side load with the front foot's pull lift the nose (Q54)?**
- If the data shows a cause none of the queued runs touch, the runs stop and that cause gets built.

**Block 4, checks and hand-over (ready by 09:00)**
- The physics checks: `tools/test_parallel.sh all` (the known reds listed) and the validation tests, the
  fixed-control probe on every case, the reality check, the new fin's cost per step.
- For information only (they sail through the autopilot or the controller, whose fixes come later):
  `tools/matrix.sh`, `tools/push_check.sh`, `tools/pad_check.sh`; a sudden fall or NaN there is still looked at.
- `REPORT.md` in plain language with charts: what lifted the tail, what each suspect did, what was built, what
  it costs, what is open. A section for Michiel (spec, switches, tests).
- Play folder `source/WindsurfingMMZB-play-4dec2026-tail`: old and new side by side on the gamepad (push and
  mouse body on), and in sailing words what Max should feel.
- Progress log, roadmap, backlog E01.S22 updated; committed and pushed (not merged).

## 6. Done when

**The physics (tonight's goal)**, on a planing reach with the controls held fixed, the body where Max's is:
1. **Sheeting in does not lift the tail**: from a normal trim to fully in, the pitch doesn't drop and the wet
   front doesn't move forward.
2. **At speed the nose wants to go up** (it has to be held down), and more fin load with the front foot's pull
   lifts the nose (Q54).
3. The right sheet is the fastest; past it the board slows through stall or being overpowered, not through the tail.
4. The wet length moves toward the real 0.5 to 0.7 m without porpoising.
5. The physics tests and validation pass (the known reds aside); every changed number has a source in
   `SOURCES.md`, or is labelled as an estimate.
6. **Max feels it on his own screen** and says the tail behaves.

**The control (later):** the autopilot, the sailor's technique rules and the gamepad sail the new physics well;
then the AI races.

## 7. Running all night through the 5-hour limits

- **The night runs in the chat Max started it in (3 Dec)**, so Max has nothing to paste; the heartbeat lives there.
  A fresh chat (section 8) only if that chat dies.
- **The machine works without me**: each block is a job list for `pool.py` of 1.5 to 3 hours; if the usage
  limit stops me, the pool goes on. Before a likely limit I queue a longer list.
- **A heartbeat** (CronCreate, every ~20 minutes, in the night chat): a block still running ends the turn at once;
  after a limit's reset the first heartbeat reads "To continue" and goes on. It dies with VS Code, sleep or a restart.
- **One wake-up per block** (`--wait` as one background command), summaries not logs.
- **`PROGRESS.md` "To continue"** after every block: the hand-over across limits and chats.
- **The end is 09:00**: the last block sized to end ~08:45, then the report. If not finished, the running block
  finishes and the report follows.
- Honest limit: a heartbeat across a real usage limit is untested; the queued work finishes regardless, and
  the report says where it stopped.
- **Max, 3 Dec 22:20: "the physics still needs to be like real physics!"** A change goes in only with a real-world source
  (a measurement, a paper, a test against measured data). A setting that only calms the symptom (stiffer legs than the
  video measured, a wash-out the sources do not support) is a diagnosis, never the fix. The morning's play folder holds
  only sourced changes, or none.
- Max's standing rules: ~80 % CPU (never touch sc-tuner); measure, don't guess; tuning chosen from data, never
  asked of Max; change approach when the data says so; nothing deleted; play folders in `source`; English only;
  `^ERROR` counted with `SCRIPT ERROR`; no agents tonight (Max: "none").

## 8. If the night chat dies (paste into a fresh chat)

> Run the night research of `Documentation/reports/fin_tail/RESEARCH_PLAN.md` in the worktree
> `C:/Users/Max de Dikke/source/WindsurfingMMZB-tail`. Read the plan and `PROGRESS.md` "To continue" first. End
> time 09:00 on 4 December 2026. Set the heartbeat (section 7), then start the next block. No agents.

## 9. Risks

- Few published measurements of a slalom fin's twist or a board's pitch balance exist; some numbers (the fin's
  torsion stiffness, its rake) may stay estimates, labelled, with a range tested.
- The deepest cause may be the hull's wet length (E01.S08); then the night gives the diagnosis and a first step.
- A real physics fix changes how the autopilot and the AI sail. That is the control phase, after the physics; in the
  morning play folder the autopilot may sail the new physics less well than it will once it is adjusted.
