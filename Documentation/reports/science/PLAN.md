# Reading the science shelf: the plan (fin first, foil later)

**The ask** (Max, 9 December 2026): "i have a lot of papers for windsurfing science. please put this in the mmzb game folder with a plan to do this later. maybe do another search on more papers. be aware that there is also info on hydrofoils and that is different from fin windsurfing. the foil is a later thing." Then: "there are maybe parts of the foil papers that are relevant but you need to be critic about that", and "make a standalone plan also".

**Status:** Phase 1 (the sail) has a first look from the figures, [sail.md](sail.md); Phase 0 and everything else not started. A build that came out of it is planned separately: the sail's twist by height, made by the forces, story **E01.S24**. If a Fable session takes the sail on, Phase 1 and E01.S24 become one job: section 8. The papers are on the shelf (`Documentation/Science/`, the foil ones in `Documentation/Science/foil/`). Only their abstracts and methods were skimmed, to sort them; no number from them is in the game. The backlog story is **E01.S23** (`Documentation/backlog/epics/E01-physics.md`). The shelf's list, with a row per paper and the search's finds, is `Documentation/Science/README.md`. This file is enough to start the work without it.

**Who:** one session of the lead at a time, alone. No agents unless Max says so first (they are expensive). Roughly one session per phase.

**The outcome:** a short report per topic in this folder. Each one says what the papers measured, what the sim does, how big the gap is, and a proposed change, or "no change". **This work changes nothing in `Game/sim/`.** The proposals go to Max (since 9 December 2026 physics changes no longer need Michiel's approval), and a change is built later, on a branch, with the spec and `tools/test.sh validation`.

---

## 1. What is on the shelf

| Paper | Topic | Fin or foil | Set-up, in one line |
|---|---|---|---|
| Zhang et al. 2025 (`2501.13254v1.pdf`) | sail | both | Full-size flexible iQFOiL 8 m², 6 x 6 m tunnel, 4 to 8 m/s. Already the sim's sail (PH28, spec 2.17): **the anchor** |
| Fagg 1997 (`Simon_Fagg.pdf`) | fin | fin | PhD thesis; read in Session 58 (fin lift 300 to 600 N, drag 20 to 50 N, second-hand) |
| Mok et al. 2023 (`Mok2023_sail_rigback_forces_OE289.pdf`) | sail | both | Rigid 1:4 model of the iQFOiL 9 m², Reynolds number 1.3 to 3.7 x 10^5; forces and moments by angle of attack and rig-back 0 to 20°; rolling moment against the sailor's limit |
| Mok et al. 2024 (`Mok2024_sail_flow_features_OE310.pdf`) | sail | both | The same model; tufts, oil flow, wake: the foot's vortex is the main drag |
| Hou et al. 2024, CFD (`Hou2024_sail_CFD_sections_OE300.pdf`) | sail | both | RANS of the same sail: stall starts at the head |
| Tavakoli et al. 2024 (`Tavakoli2024_planing_hulls_review_OE303.pdf`) | hull | fin | Review of planing hulls (motorboats): tank tests, theory, porpoising, slamming |
| Ouadahi et al. 2014 (`Ouadahi2014_pumping_ergometer_ProcEng72.pdf`) | pumping | fin | RS:X rig on a land ergometer: about 260 W over 10 s, one athlete |
| Mok et al. 2026 (`Mok2026_sail_pumping_OE344.pdf`) | pumping | both | Rigid sail pumped about its foot in a tunnel: force and efficiency by stroke, rate, angle |
| Hou et al. 2024, VPP (`foil/Hou2024_foil_VPP_sailor_model_OE312.pdf`) | foil, sailor | **foil** | Steady-foiling VPP; a body-segment sailor model (de Leva 1996); 12.8 % average error on eight 5 s legs |
| Begovic et al. 2026 (`foil/Begovic2026_iQFOiL_foil_towing_tank_OE365.pdf`) | foil | **foil** | The iQFOiL foil alone in a towing tank, 3 to 7 m/s, no yaw; its bending matters above about 4 m/s |
| Maciel et al. 2021; Souppez and Viola 2024 | methods | — | Sail shape from one camera; spinnakers in a water tunnel. Low priority |

Five of these are subscription copies (Mok 2023, 2024, 2026, Hou CFD, Hou VPP). The GitHub repository is public (checked 9 December 2026), so they are kept out of git (`Documentation/Science/.gitignore`) and live on the team's PCs only; Max shares them privately. Their charts that the sail rebuild needs are digitized in `Documentation/reports/sail_strips/data/`.

## 2. The rules for reading critically

1. **Numbers come from the PDF's figures and tables, with the figure number**, never from an abstract or a search summary. Write them down as `Documentation/reports/tail_fix/SOURCES.md` does: the number, the source, where in it, and "measured", "computed" or "estimated".
2. **The ladder of trust:** measured at full size, then measured on a scaled model, then CFD checked against a measurement, then theory, then an estimate. When two sources disagree, the higher rung wins, and the report says so.
3. **The scaled sail model** (Mok, Hou) is rigid, a quarter of the size, at about a quarter of a real sail's Reynolds number, and has no twist. Use it for trends: what rig-back does, where the drag comes from, where stall starts. Zhang's full-size sail stays the source for the forces. If a trend disagrees with Zhang, Zhang wins.
4. **The foil test.** A finding from a foil paper carries over only if it does not depend on the board foiling. Ask three questions: does it need the hull out of the water? Does it come from the foil's own lift or drag? Does it depend on a foil board's strap positions, speeds or polar? One "yes" and it stays parked for the foil DLC. (The table in section 4 has done this for the two foil papers.)
5. **Motorboat hulls** (the review) give methods and first-hand sources, not numbers. A windsurf board is flat, light and short, and its rider moves; no prismatic hull with deadrise does that.
6. **GPS tracks never set a number.** No paper's number is chosen to make a red test green.

**Reading a PDF on this PC:** `pypdf` is installed for the user's Python. Run your script from the session's scratchpad with `python -P` (`python -I` hides the user's packages, where `pypdf` lives). Figure values must be read off the plot. The Read tool cannot render PDF pages on this PC (no poppler), and most charts in these papers are vector drawings, not pictures. PyMuPDF was installed for this on 9 December 2026 (`pip install --user pymupdf`, Max's OK): render a page to PNG with `pymupdf.open(pdf)[n].get_pixmap(matrix=pymupdf.Matrix(2.5, 2.5)).save(...)`, then look at the PNG. Long text goes in a script file, not a heredoc (the Bash tool on this PC trips over long quoted text).

## 3. The phases

**Phase 0. Prepare (short).** Agree the baseline: compare against the newest physics branch Michiel works on (on 9 December 2026 that is `physics/tail-fix`, not `main`). Read the sim's parts that the papers touch: `sim/sail_model.gd` (lift, drag, twist, the centre of effort, induced drag), the sailor in `windsurfer_sim.gd` (`body_reach_share`, `lean_max_m`, the hang-back), `sim/hull_model.gd` (Savitsky, the porpoising limit), `sim/fin_model.gd` (the bend). Write a "what the sim does today" table, with numbers measured by the existing tools (`tools/push_check.sh`, `Game/dev/pitch_budget.gd`, the reach check), so every later comparison has a fixed "before".

**Phase 1. The sail** (Mok 2023, Mok 2024, Hou CFD, against Zhang). Three questions:
- What caps the drive in strong wind? The sail's rolling moment against the most the sailor can hold. Does more rig-back lower the moment as measured, and does the sim's rake do the same? (Ties to E01.S22 and the tail fix's T7, the rig's trim.)
- Where does the drag come from? If the foot's vortex is the main drag, does the sim's sail lose its end-plate effect when the foot lifts off the deck or the rig rakes?
- Where does the sail stall? Head first, then down: compare with the twist and `twist_stall_shift_deg` (spec 2.17).
Report: `sail.md` (a first look from the figures is there, 9 December 2026: the lift and the centre of effort match; the drag, the curve past the stall and the rake do not). A real twist by height, made by the forces of the wind and the motion, is its own story, E01.S24, not part of this reading work.

**Phase 2. The sailor** (the foil VPP's section 2.1.3, Mok 2023's limit, Gourlay and Martellotta 2011). The body-segment model (de Leva 1996) and the loop of hands on the boom and feet in the straps, against the sim's reach and lean. Use the slalom board's own strap and mast-foot positions, not the foil board's. Does the most righting moment the sim's sailor can make match what the segment model gives for the same body? Report: `sailor.md`.

**Phase 3. Pumping** (Ouadahi 2014, Mok 2026; Zhou et al. 2021 and Bertrand et al. 2026 if they are on the shelf by then). A pump model for PH39 (E01.S09 T1): the stroke's extra force by amplitude, rate and mean angle of attack, and an effort cap. The 260 W is one athlete in a short, early study, so find a second source (Vogiatzis 2002, Castagna 2008) before trusting it. Report: `pumping.md`.

**Phase 4. The hull** (Tavakoli 2024 as a map). List the first-hand papers the review names on porpoising limits, slamming in short waves and the wet length. Mark which the sim already uses (Savitsky 1964, Day and Haag 1952, ITTC friction). Hand Max a short list of three to five to get. On it already: Savitsky 2003, which the review cites for suction under a convex stern, the downforce the game's hull does not make (`BoardConfig.strip_suction_heads` is off by default, so no strip may pull). Report: `hull_sources.md`.

**Phase 5. The fin** (Fagg, already read; Begovic as a principle; Hansen 2011 and Sutherland and Wilson 1994 if fetched). Mostly a check that nothing contradicts the sim's bending fin, which is calibrated on the measured F-Hot fin (Nascimento 2017). Report: `fin.md`.

**Phase 6. Wrap up.** One list of proposals for Max. The spec's [V1] line updated (it says the VPP could not be read). The ROADMAP rows the proposals touch, the backlog story's ticks, the progress log (`Documentation/PROGRESS_LOG.md`), and the log at the bottom of this file.

## 4. The foil papers: what to take, what to leave

| Paper | Take (fin-relevant) | Leave for the foil DLC, and why |
|---|---|---|
| Hou et al. 2024, VPP | The sailor's moment model (segments, the hands-and-feet loop). Two sail trends: rolling the sail to windward costs speed, and a rolled sail widens the sheeting the sailor can hold | The hydrofoil's numbers (measured in air, at a Reynolds number far below a foil at speed in water). The steady-foiling balance (no hull in the water; on a fin board the hull's lift, wet length and trim make most of the drag). The wind range of steady foiling. The conclusions on the sailor's weight. The polar (fastest at 124°). The sailor's drag (a crouched speed-skater mannequin). The 12.8 % check on eight short legs of one sailor is weak |
| Begovic et al. 2026 | The principle that a slender carbon foil bends enough above about 4 m/s to change its lift | The wings' lift and drag, the foil's trim and centre of pressure. No yaw was tested, so there is no sideways force, the one thing a fin is for. Nothing on ventilation |
| Mok et al. 2026 (both) | The sail's pumping aerodynamics | A rigid sail on a fixed mount: no flex, no board motion. Pumping onto the foil is a different technique from pumping a fin board over the hump |

## 5. Papers to fetch first (open, found in the search of 9 December 2026)

Save them in `Documentation/Science/` with the same kind of name (`Author<year>_topic_source.pdf`) and add a row to the shelf's README.

- Gourlay and Martellotta (2011), the RS:X sailboard report: https://cmst.curtin.edu.au/local/docs/pubs/gourlay_2011_02_aero_hydrodynamics_of_an_RSX_Olympic_racing_sailboard.pdf (already cited, not on the shelf)
- Hansen (2011), flow around an RS:X fin: https://cmst.curtin.edu.au/wp-content/uploads/sites/4/2016/05/khansen_analysis_of_flow_around_an_RSX_Racing_66_windsurfing_fin_2011.pdf
- Sutherland and Wilson (1994), fin hydrodynamics of a windsurfer: https://eprints.soton.ac.uk/51084/1/10.2495CMO940061.pdf
- Bertrand, Thiria, Godoy-Diana, Fermigier (2026), windsurf-mimetic unsteady propulsion: https://arxiv.org/pdf/2603.20734
- Taylor (Southampton), on-water hiking moment: https://eprints.soton.ac.uk/400462/1/CSYS_202016_20Taylor_20Revised_20V8.pdf

The paywalled ones (Zhou et al. 2021, Vogiatzis 2002, Castagna 2008, the full Walls and Gale 2001) are for Max to get. The full search list, with the foil papers for later, is in the shelf's README.

## 6. Stops: where the session stops and asks Max, in plain language

- **S1, the baseline.** If it is not clear which branch holds the current physics, ask before measuring the "before".
- **S2, a big gap.** If a paper says a sim number is off by more than about 20 % (a force, a moment, a stall angle), report it to Max with the evidence, and wait before going on to the next phase. Nothing is built in this work either way.
- **S3, paywalled papers.** Max gets them; the session does not try to.
- **S4, agents.** Ask before starting any.
- **S5, the end of each phase.** A short report in chat: what was found, what it would change, and the proposal. Max decides whether the next phase runs.

## 7. To start (copy this into a new session)

> Read `Documentation/reports/science/PLAN.md` and do the next phase that is not done in its progress log (start with Phase 0 if none is). Follow its rules for critical reading and stop at its stops. Work alone, no agents. Change nothing in `Game/sim/`; write the phase's report in `Documentation/reports/science/` and add a line to the progress log at the bottom of the plan. Tick the matching task of story E01.S23 in `Documentation/backlog/epics/E01-physics.md` and run `python -I tools/backlog.py` and `python -I tools/backlog.py --html`. Commit or push only if I say so.

## 8. If Fable takes the sail on

**Superseded by the detailed plan (9 December 2026, evening):** [../sail_strips/PLAN.md](../sail_strips/PLAN.md), with the forework done (the charts digitized exactly, the sail bench and its scorecard, the baseline, the deeper research and its corrections to [sail.md](sail.md)). This section stays as the first, short version; where they differ, the detailed plan holds.

**The ask** (Max, 9 December 2026): "whe are going to set fable on this problem. so it can be really complex work. does this change things?" Yes, in how the work is done, not in what the game can afford each step. Fable can make the sail smarter, not heavier: the model that runs 180 times a second for every board stays a small one (E01.S24 T4). The extra depth goes into deriving it, fitting it and proving it.

**What changes**

1. **One sail job instead of two.** Phase 1 (E01.S23 T1 to T3) and the twist (E01.S24) become one rebuild of the sail. Strips up the luff that share their downwash, with the deck as a mirror, give the three gaps of [sail.md](sail.md) as results instead of three patches: the drag (the foot's vortex, and what is lost when the foot lifts or the rig rakes), the force past the stall (each strip stalls at its own angle, the head first) and the rake (each strip swept, the force and the rolling moment lower). sail.md's three proposals stay as the cheap fallback if the rebuild stalls.
2. **There is data by height.** Hou et al.'s CFD gives the lift and drag of six parts of the sail, foot to head, by angle of attack (Fig. 11, at the model's Reynolds number of 3.7 x 10^5), and each section's shape (Table 1: camber, luff pocket, its angle). These are the strips' own curves, but taken inside the whole sail, so each part's downwash is already in them. They have to be turned back into section curves through the same lifting line before they can be used (a fit backwards). That is the kind of work Fable is for.
3. **The figures read exactly, not by eye.** The charts are vector drawings, so PyMuPDF's `page.get_drawings()` gives the lines' own coordinates. Calibrate the axes from the tick marks and save each curve as a CSV with its paper, figure and page, in `Documentation/reports/science/data/`, so that every number in the fit can be traced. Reading by eye was good to about 0.03 in the lift coefficient.
4. **A sail bench before the game.** A headless test that runs the real `SailModel` (not a Python copy, which can drift from it) in the tunnel's conditions: an even wind of 4, 6 and 8 m/s, sweeps of the angle of attack, rig-back 0 to 20 degrees, the foot's gap open and closed. It prints a scorecard against the CSVs. Only after that does the model go into the game.
5. **Optional: a slow reference model, offline.** A vortex-lattice model of a flexible sail (a membrane, or a beam per batten) in Python, never in the game, to check the strips' shortcuts and to give the spring a shape between the data points. It is theory on the ladder of trust (section 2): checked against Zhang at 4 to 8 m/s before it is trusted anywhere else, and it never outranks a measurement.
6. **Fewer, larger stops.** For this job they replace S2 and S5. **F1, the design:** the equations, the number of free settings against the number of data points, the CPU estimate, before building. **F2, the bench's scorecard,** before the model touches the game. **F3, the game's measurements** (E01.S24 T6), before Max sails it. S1, S3 and S4 stay.
7. **The brief says what and why, not how.** Fable does better with the goal, the limits and the checks than with a list of steps. The phases in section 3 are for a session without it.

**What does not change**

- **The data runs out at 8 m/s.** The tunnel stops at about 39 Pa of wind pressure. The game sails at roughly 100 to 300 Pa (an estimate, from apparent winds of 13 to 22 m/s), with one point in between: video 07, at about 130 Pa. No amount of thinking makes up for that missing measurement. So filming Max's own sail on the water with markers (E01.S24 T7) becomes the most useful thing anyone can do for this job, and the fit must hold back at least one tunnel speed and video 07 as checks it was not fitted to.
- **The rules for `Game/sim/`.** A new branch from `physics/tail-fix`; the strips behind a switch that is off by default, today's model untouched; the spec updated; `tools/test.sh validation`; Max sails both and decides (Michiel's approval is no longer needed since 9 December 2026); quality before speed.
- **The CPU budget.** Measured with the full fleet of 20 AI boards (T6); nothing allocated in the step; stable at 180 Hz.
- **The rest of the game is tuned to today's sail.** The tail fix's balance (E01.S22: the falls, the wet length, the tests re-pinned), the autopilot's rake (11 degrees against the videos' 31), the AI's speed table (`skipper_polar.tres`) and the gamepad's feel all rest on it. With the switch on, all of them are measured again, not assumed.

**What the Fable session should know before it starts** (so it does not spend tokens finding it again)

- Today's sail: `Game/sim/sail_model.gd`, spec 2.17, `Documentation/reports/ph28/sail_wind_tunnel.md`. The first look against the papers: [sail.md](sail.md) and [sail_compare.py](sail_compare.py).
- The aspect ratio already carries the deck's effect (`end_plate_factor` 1.4 in `sim/config/sail_config.gd`). A deck mirror replaces it; keeping both counts the deck twice.
- `twist_peak_share`, `twist_stall_shift_deg` and `twist_ce_drop` are fits to the tunnel that the strips should reproduce by themselves. With the switch on they are off, not added on top.
- Today the lift's direction stays horizontal and turns only with the rig's lean; rake moves only the mast and the centre of effort. The strips change that, and the spec must say so.
- Mok's and Hou's sail is rigid, a quarter of the size, at about a quarter of the Reynolds number, with the twist it had when it was scanned frozen into it, and it hung with a gap under its foot (so its drag is high for a closed foot). Zhang's authors doubt their own drag, and their balance had no vertical channel.
- The lifting line's influence numbers depend only on the strips' geometry. Work them out once, and again only when the rake or the mast's bend has moved enough, so each step is a small solve per board (8 to 12 strips). Each strip's stall makes it non-linear: a few passes, with a cap.
- The wind at each strip's height: `WindField.velocity_at`. The gust pattern is cached for nearby points, so sampling several heights is cheap.
- Reading the PDFs on this PC: section 2.

**To start (copy this into a Fable session)**

> Use the start prompt in `Documentation/reports/sail_strips/PLAN.md`, section 10 (it replaced the one that stood here).

## 9. Progress log

- **9 December 2026:** the plan written. Eight papers copied from Max's Downloads onto the shelf (six fin or both, two foil in `foil/`), the shelf's README, story E01.S23, and the docs index corrected (the Souppez and Viola paper was listed as an on-water study). A web search added 14 fin and 4 foil leads (section 5 and the shelf's README). Nothing read in full yet. Nothing committed.
- **9 December 2026, later (Max: "the sails physics in the papers match the game?"):** a first look at the sail from the figures, before Phase 0: [sail.md](sail.md), with [sail_compare.py](sail_compare.py). The lift below the stall and the centre of effort match. Three gaps: (A) the drag at 12 to 18° is about half the rigid model's and 0.6 to 0.8 of the full-scale CFD's, but the model's foot had a gap, so the truth for a closed foot lies in between; (B) past the stall (25 to 45°) the game's force is 30 to 35 % low, on a legacy curve with no source, in the band the sail works in getting going downwind; (C) rake moves only the force's point, not its size, where the model loses lift, foot drag and 25 % of its rolling moment. Proposals for Michiel in sail.md; nothing built. Next: Phase 0, then the runs in sail.md's proposal 1.
- **9 December 2026, the downforce (Max: "is there any information about the downforce created?"):** no paper on the shelf gives the sail's vertical force. Mok et al. measured it but only call it "relatively small compared to the lift and drag forces"; Zhang's balance had no vertical channel; the foil VPP tilts the force with the rig's roll, as the game does with the rig's lean. Raking back with the sail sheeted out should tilt the force slightly up (about sin rake × sin sheet: 3 % of the lift at 11° and 10°, 9 % at 20° and 15°; geometry, not a source), which the game does not do. Nothing on the mast foot's load or the fin's vertical force. For the hull: Savitsky 2003 (convex stern suction), added to Phase 4.
- **9 December 2026, the twist (Max: "can we add the same twist as real life in game?", then whether the forces of the wind and the motion can make it without too much CPU):** story E01.S24, the sail cut into strips up the luff, each twisted by its own aerodynamic moment against a spring that stiffens as it opens, at balance each step with a short lag (T4). Not a cloth or CFD simulation, which is far too slow for a fleet. CPU estimated at a few % of a board's physics time (the wind's gust pattern is cached for nearby points), to be measured. Waits on Max's go to build it as a switch on its own branch.
- **9 December 2026, Fable (Max: "whe are going to set fable on this problem. so it can be really complex work. does this change things?"):** section 8 written. Phase 1 and E01.S24 become one sail rebuild; Hou et al.'s CFD has the lift and drag of six parts by height (Fig. 11) and their shapes (Table 1), the strips' own data once the downwash is taken out; figures to be digitized from the vector lines, not by eye; a bench on the real `SailModel` before the game; an optional offline reference model; stops F1 to F3 for this job; a start prompt for the Fable session. What it cannot change: no measured twist above 8 m/s (39 Pa) apart from video 07, so T7's films matter more. E01.S24 got T8 (the data and the bench, first) and T9 (the reference model). Nothing built, nothing committed.
- **9 December 2026, evening (Max: "check the physics now against the plan and do more forework to make the fable work more easy. and make the plan way more detailed. check the research deeper"):** the forework and the detailed plan in `Documentation/reports/sail_strips/` (PLAN, BASELINE, DATA, RESEARCH; the digitizers, 23 charts as CSVs, the sail bench `Game/dev/sail_bench.gd` and its scorecard). Phase 1's three questions are answered there with exact numbers (RESEARCH.md); five statements of sail.md are corrected (the CFD's 'sailing conditions' are the quarter-scale model in open air, not full size; rig-back's cost; the foot's vortex and rig-back; the centre of effort, 0.3 m low since the square boom; the CFD's own shortfall). Section 8 now points there. Nothing built, nothing committed.
