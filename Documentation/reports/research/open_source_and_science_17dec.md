# Open source, data and science we could use (17 December 2026)

For Max and Michiel. Written by Claude (Opus 5.5) in a chat with Max on 17 December 2026, from web research and a
read-only copy of `main` at commit 19ec1cc (13 November 2026). **No code was changed.** Nothing here is planned: it is
a map of what exists, what it would cost, and what the chat suggested doing first. Decisions stay with the team.

How to read the labels:
- **Licence checked**: the licence was read on the project's own page or package index.
- **Licence not checked**: we know the project exists, not what it allows.
- For papers, most were read as an abstract and excerpts only; several are behind a paywall. Numbers quoted here are
  from those excerpts and should be checked in the full text before anything is built on them.

Contents:
1. Ground rules that came out of the chat
2. Sierra Water (the link that started it)
3. Open-source tools for the game itself
4. Tools for testing, measuring and verifying
5. Sail and wind: the science we do not use yet
6. Board and water: validation data
7. America's Cup and SailGP
8. Ideas from the chat (not planned)
9. Suggested order
10. Sources

---

## 1. Ground rules that came out of the chat

- **Search from a problem, not from something that looks nice.** A tool is worth a look when it answers an item in the
  roadmap or the backlog.
- **Code or method?** Rebuilding a method from a paper in GDScript is often cleaner than porting someone's code.
- **Licences.** MIT, BSD, Apache 2.0 and CC0 are easy. GPL and CC BY-SA require derived work under the same terms; "NC"
  rules out commercial use; no licence means do not copy. A GPL *program used as a tool* (to measure or check) is fine;
  copying its code into the game is not.
- **Our own repository has no LICENSE file** (README, "License"; backlog E17). Until the team picks one (MIT was named
  in the original README), the repository is not formally open source. When it is chosen, keep the swisstopo data and
  GUT listed with their own terms.
- **Physics numbers from other boats are not copied.** Methods, measurement ideas and validation data are.

## 2. Sierra Water (patch.gg/rehan/sierra-water)

A real-time river and lake simulation for **Three.js** (JavaScript, Vite), with a standalone solver (`hydro.js`).
Licences per its page: code MIT, original art and captures CC BY 4.0, Poly Haven maps CC0; keep `CREDITS.md`, `LICENSE`
and `licenses/`. Not read: those files themselves, and where the terrain in `public/terrain/` comes from.

Verdict: legally usable, technically not a drop-in (another engine and language). Our Gerstner waves drive both the
physics and the water shader, so a second water simulation on screen only would make the board feel one sea and show
another. At most worth a look for visual ripples or wake.

## 3. Open-source tools for the game itself

| Area | Project | Licence | Use for us | Value |
|---|---|---|---|---|
| New spots at sea | [EMODnet Bathymetry](https://emodnet.ec.europa.eu/bathymetry) | varies by source; not all source data is open | sea-bed depths of European seas, about 115 m grid | **High** for sea spots; too coarse near the shore, no lakes |
| Water look | [GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves) (FFT, Godot 4) | MIT (checked) | ideas for foam and the far sea | Medium; never for the waves under the board |
| Internet multiplayer | [netfox](https://github.com/foxssake/netfox) (rollback, timing, NAT via noray) | MIT (checked) | only if internet play comes | Low now; costly next to our own physics |
| AI training | [Godot RL Agents](https://github.com/edbeeching/godot_rl_agents) | MIT (checked) | how they run Godot in parallel | Low: we have our own bridge and PPO |
| Physics check | [Python-VPP](https://github.com/marinlauber/Python-VPP) | MIT (checked) | a VPP's structure; it is built on ORC yacht models | Low |
| Weather per spot | [Open-Meteo](https://open-meteo.com/) (ERA5 from 1940, gusts per hour) | data CC BY 4.0; **the free API is non-commercial** | realistic wind ranges and directions per spot and season | Medium. ERA5 cells are about 25 km: no local wind. For a sold game, fetch the data beforehand and ship it with credit, or use a paid plan |
| Sound | Sonniss GDC bundles | royalty-free, commercial use allowed, no raw redistribution | wind, water, splash | Medium |
| Sound | [Godot Synth](https://godotengine.org/asset-library/asset/3839) (MIT), godot-csound | MIT / not checked | wind and water sound driven by apparent wind and speed | Medium; fits a game with no sound files today |

## 4. Tools for testing, measuring and verifying

### 4.1 The most useful finds

**[sail-env](https://github.com/tringermate/sail-env)** (MIT, checked). A JAX simulator of J/70 keelboat racing for
reinforcement learning: starts, full races, fleets, a simplified subset of the racing rules, oscillating shifts, line
bias, a wind-shadow cone, optional puffs and waves. It ships a hand-written "digital sailor" that uses time-on-distance
for the start and the laylines, plus PPO policies. On a laptop CPU, five-boat races run at about 44,500 decisions a
second. For us: a place to prototype tactics in minutes instead of a night of Godot races, and a worked example of
time-on-distance starts, which is our biggest gap (`HEAD_PLAN.md`: speed over the line 0.58 against 0.93 to 1.00).
Its authors list real tactics (splitting, covering) as unsolved. Keelboat course racing, not slalom: take the method,
not the numbers.

**[Eclipse Azimuth Sailing Analytics](https://sailing-analytics.eclipse.dev/)**, formerly SAP Sailing Analytics
(Apache 2.0, checked; code at github.com/SAP/sailing-analytics). Live GPS tracking and race analysis; its manoeuvre
detection and leg analysis could serve `tools/real_races/`. The sapsailing.com site held more than 70,000 races by the
end of 2023 with boat and mark tracks, wind measurements and start times. **Not checked:** the terms for using that data,
and whether windsurf races are in it. If they are, it is the dataset with wind that Metasail lacks.

**CI.** Backlog E17 says "no CI". [setup-godot-action](https://github.com/marketplace/actions/setup-godot-action)
installs Godot 4 on GitHub's Linux, Windows and macOS runners; GUT exits with code 1 on a failed test, so a workflow
fails without extra work. Run the fast unit tests on every push or pull request, not the night suites; enable Git LFS
in the checkout. (gdUnit4 is an MIT alternative to GUT with its own action and JUnit reports; no reason to switch.)

### 4.2 Physics checks

| Tool | Use | Licence |
|---|---|---|
| [OpenPlaning](https://openplaning.readthedocs.io/) ([code](https://github.com/elcf/python-openplaning)) | an independent Savitsky implementation (1964 and 1976 variants, Faltinsen wave rise) to compare our hull with; check that a board falls inside its valid range | MIT (checked) |
| AeroSandbox | fast vortex-lattice check of the sail below the stall; also foils | MIT |
| [flow5](https://sourceforge.net/projects/flow5.mirror/) (XFLR5's successor) | wings, hydrofoils and sails by potential flow, XFoil polars; fins now, foils later | open source (licence not checked) |
| OpenFOAM | the real CFD, with weeks to learn it | GPL |
| [preCICE](https://precice.org/fundamentals-license) | couples a CFD solver to a structure solver (a sail that deforms) | LGPLv3 (checked) |
| [Capytaine](https://github.com/capytaine/capytaine) | linear potential flow around floating bodies; little use for a planing board | GPL / Apache (mixed, see its repo) |
| [Optuna](https://optuna.org) | tune the skipper's thresholds automatically; every trial costs races | MIT (checked) |

### 4.3 AI training

| Tool | Use | Licence | Verdict |
|---|---|---|---|
| [imitation](https://github.com/HumanCompatibleAI/imitation) (BC, DAgger, GAIL, AIRL) | learning from examples, such as behaviour read from GPX tracks; built on Stable Baselines 3, which `tools/train/train.py` already uses | MIT (checked) | only with many good tracks |
| [PufferLib](https://github.com/PufferAI/pufferlib) | faster parallel RL | MIT (checked) | little gain: our cost is the physics in Godot |
| [multi-agent-americas-cup](https://github.com/francescofuligni/multi-agent-americas-cup) | two boats in a match race, PettingZoo and PPO | not checked | inspiration only |

### 4.4 Measuring real sailors

- **MediaPipe** (Apache 2.0): body pose from ordinary video. Film a gybe and compare hip and knee angles with the
  sailor body. Its 3D coordinates are normalised to the image, not calibrated in metres: angles yes, distances no.
- **Tracker** (Open Source Physics, GPL v3): measure angles and timing from video by hand.
- An **IMU plus GPS** on the board and the boom, as Chan, Hou et al. (2024) did with a network of inertial sensors
  synchronised to video (section 5.4). There is no windsurf board dataset, so this is the way to get one.

## 5. Sail and wind: the science we do not use yet

Already in `PHYSICS_SPEC.md` and not repeated here: Zhang et al. 2025 (the full-scale iQFOiL sail), Marchaj, Larsson
and Eliasson, Sutherland, Gourlay and Martellotta, the fin FSI theses, Hou/Chan 2024 (cited once).

### 5.1 The sail does not answer a gust or a trim change at once

The spec mentions no unsteady sail model; it looks as if the sail force follows the wind of the moment
(quasi-steady). **Not checked in `sail_model.gd`.**

- **Persson, Larsson and Finnsgård (2024)**, "A time-domain model for unsteady upwind sail aerodynamics using the
  indicial response method", *Ocean Engineering* 299, 117311 (Chalmers, open full text). A low-order model for
  arbitrary motions with little input; against URANS CFD it predicts the swings of lift, thrust and side force much
  better than the quasi-steady assumption, but overestimates the drag swing. **The best fit for a game**: cheap, and it
  gives gusts, trim and pitching a realistic lag.
- **Augier, Bot, Hauville and Durand (2013, 2014)** and **Fossati and Muggiasca (2009 to 2012)**: a pitching sail plan
  shows hysteresis loops against the apparent wind angle; the loops dissipate energy, more with frequency and
  amplitude; leaving out the sail's deformation underestimates the force swings. Relevant to a board in chop.
- **Gust study, *Journal of Sailing Technology* 2024** (Auckland): for a fast gust the steady solution gives too little
  side force against the transient model; for slow changes the difference is small.
- **Aubin, Augier et al.**, "Wind tunnel investigation of dynamic trimming on upwind sail aerodynamics", *JST* 2016:
  dynamic trimming, close to what the autopilot does with the sheet.

### 5.2 Pumping

Not in the spec as a technique (the spec's "pump" means an unwanted oscillation). Slalom starts and gybe exits are
where riders pump onto the plane, the two gaps in `HEAD_PLAN.md`.

- **Bertrand, Thiria, Godoy-Diana and Fermigier (2026)**, "Windsurf-mimetic study about unsteady propulsion",
  arXiv 2603.20734. A 1:30 iQFOiL sail from a 3D scan at the ENVSN (Quiberon), 20° of twist added, in a water channel.
  Pumping can give more drive than a steady sail and widens the range of incidence with positive drive, always with
  more drift force.
- **"Propulsive performance of a windsurf-inspired pitching foil"**, *Physical Review Fluids* 10, 074401 (2025),
  arXiv 2412.12878: at the highest Strouhal numbers tested the drag coefficient turns negative (thrust).
- **"Influence of aerodynamic and kinematic parameters on the propulsive performance of wingsail pumping"**,
  *Ocean Engineering* (2025): three regimes; at low angle of attack pumping lowers drag, at medium to high angles it
  raises lift and lowers drag, at very high angles both rise.
- **"Efficiency of human-powered sail pumping"**, *Human Power eJournal* 23: in zero wind, people pump at a Strouhal
  number in the range of fish, turtles and birds; useful to bound the sailor's pumping frequency.

### 5.3 The rig as a flexible structure

Zhang et al. 2025 already give the twist under load. For a later model that deforms: Augier et al. (FSI of a flexible
sail plan), preCICE for coupling. Not for now.

### 5.4 The whole system

- **Chan, Hou et al. (2024)**, "Velocity prediction program for windsurfing: a hierarchical approach integrating
  biomechanical insights", *Ocean Engineering* 312, 119070. A biomechanical model of the sailor inside the windsurf
  model, kinematics from inertial sensors synchronised to video. Cited once in the spec; worth reading in full.
- **A VPP for the Formula Windsurfing Foil class** (foils.org, Mathematica): includes the geometry of the sailor's body
  and the sail. For foils (section 8.6).

## 6. Board and water: validation data

Our 2D+t basis (Zarnick 1978, Garme 2005, Wagner 1932, Savitsky 1964, Faltinsen 2005) is sound. What was missing is
**data to test it against**:

| Source | What is in it | Use |
|---|---|---|
| [NRC Canada, "Planing hull model tests for CFD validation"](https://nrc-publications.canada.ca/eng/view/ft/?id=7810bf39-c2de-4bf6-9374-f298ab420b0a) | a 1/8 model: resistance, running trim and sinkage over speeds and loadings in calm water; wetted lengths from underwater video | our wet front and planing onset |
| GPPH, the Generic Prismatic Planing Hull ([CFD validation](https://www.researchgate.net/publication/351116931_CFD_Validation_of_Generic_Prismatic_Planning_Hull_GPPH_in_Calm_Water_and_Rough_Water_Conditions); "Experiments and CFD of a high-speed deep-V planing hull", *Applied Ocean Research* 97, 102059) | calm water and head waves, with slamming | accelerations and slamming |
| Naples Systematic Series C2 in regular waves (*Ocean Engineering* 2020) | experiment, 2D+t and URANS side by side: heave, pitch, vertical acceleration, added resistance | shows where 2D+t falls short (weaker non-linearity at higher speed) |
| "Experimental analysis of forced oscillations for a double-stepped planing hull" (*JMSE* 14(19), 1856, 2026) | heave force and pitch moment time series, published on Zenodo | added mass and damping. **Not checked:** that the Zenodo data is freely downloadable |
| "Hydrodynamic study of heeled double-stepped planing hulls using CFD and 2D+T" (*Ocean Engineering* 2019) | 2D+T extended to asymmetric planing | our board heels 2 to 4° |
| "Planing hull dynamics in water waves: nonlinear strip theory and fully nonlinear CFD" (2025) | newer 2D+t variants, including a fully second-order one | a possible upgrade of the wave model |
| LincoSim virtual towing tank (*JMSE* 12(5), 794, 2024) | OpenFOAM-based; calm water within about 2 % (resistance) and 7 % (trim, sinkage) of the tank | a route if we ever run our own hull CFD |

**Gap:** no towing-tank data or CFD of a windsurf board itself was found, only patents. Gourlay and Martellotta
(RS:X, already in the spec) remain the closest. The gap has to be filled by measuring (section 4.4).

## 7. America's Cup and SailGP

Their physics does not transfer (wings, foils, flight control, three times the speed). Race data, measures and
simulation methods do.

### 7.1 America's Cup: the data is out

- The organisers published AC37 (Barcelona 2024) **race review files** (JSONL: positions, wind, marks) on the
  [AC37 Noticeboard](https://ac37noticeboard.acofficials.org/racing-rules-umpires/race-review-files), as the Protocol
  promised.
- The community parsed them: a Sailing Anarchy thread with
  [CSV files of the 35 races with data](https://forums.sailinganarchy.com/threads/ac37-barcelona-race-data-analysis.247655/page-7)
  (about 22 good, per its author) and Colab code; [ac37-video-data-overlay](https://github.com/voldi9/ac37-video-data-overlay);
  scripts that read the Virtual Eye race data (VMG, TWD, TWS, TWA, speed, heading per boat).
- **Licence:** public does not mean redistributable; the AC37 Protocol governs tracks and imagery. Treat it like the
  Metasail data: local, out of git (`.sim_output/`).
- Use: wind with every position, the piece Metasail lacked. Match races of two boats, so best for start timing and
  manoeuvre loss.

### 7.2 SailGP: closest in format, but closed

- The data is owned centrally by SailGP and shared among the teams, not with the public; fans get statistics on
  SailGP Insights. A [challenge export](https://sail-deck.vercel.app/) of F50 telemetry, mark wind sensors and race
  configurations (Bermuda 2026, Halifax 2024) exists; how to get access was not found.
- Its format is closer to slalom than the America's Cup: a fleet, starts at speed, many gybes.
- A measure worth taking over: **VMG lost per gybe in metres** (the US team's mid-2026 data dive: Spain about 249 m,
  the back of the fleet more than 380 m). Add it to the head's measures next to "speed kept" in `HEAD_PLAN.md`.
- The [Auckland 2026 collision review](https://nautica.news/blog/sailgp-releases-findings-from-review-auckland-collision/):
  a gust, foil ventilation and a side slip led to loss of control within seconds. Reference for foils.

### 7.3 Journal of Sailing Technology (largely open access)

| Paper | What to take |
|---|---|
| Hansen et al. (2019), "Maneuver simulation and optimization for AC50 class", *JST* 4(1), 142 | optimising manoeuvre procedures in a dynamic simulator; the same approach fits our gybe |
| Patterson and Binns (2022), "Development of a six degree of freedom VPP for the foiling America's Cup vessels", *JST* 7 | a steady and a dynamic VPP side by side, foils from XFLR5 |
| Rodriguez et al. (2022), "Adaptive takeoff maneuver optimization of a sailing boat for America's Cup", *JST* | American Magic's simulator (over 1,600 variables); our analogue is getting onto the plane |
| AC75 VPP validated with live race data, *JST* 8(1), 161 (2023) | checking a model against race data: what we want to do with GPX |
| "Performance analysis in SailGP: a machine learning approach" | boat speed predicted by gradient boosting, RL for the settings |

**Plan:** read the AC50 manoeuvre paper before the head's gybe (P2 and P3 of `HEAD_PLAN.md`); ask SailGP by mail
whether they share data for a non-commercial or educational project (small chance, no cost).

## 8. Ideas from the chat (not planned)

### 8.1 Our own CFD of the sail (idea only; Max: "not now")

Compare lift and drag per angle of attack between the tunnel (Zhang et al. 2025), a CFD of our own in which the air
really flows round the sail's shape, and the game. Order: first the CFD against the tunnel, then the game against both,
only then extrapolate (the 6.5 m² now uses the 8.0's curve as an assumption). **The GPU tunnel in `tools/cfd/` cannot
do this:** it takes the game's sail forces as its input. Below the stall a vortex lattice (AeroSandbox) is a quick
first check, OpenFOAM behind it for the drag; around and past the stall plain RANS is unreliable and the measurement
weighs more. Start with a rigid shape, no fluid-structure coupling. It covers the sail only, not the hull, fin or sailor.

### 8.2 Training the AI head on a GPU, a local LLM and GPX

- `tools/train/train.py` already trains a network (PPO, default 64×64 hidden). Measured in Session 64, the cost is the
  physics in Godot (CPU), not the network: more cores help more than more VRAM.
- A local LLM is not a good fit for the decisions themselves (too slow for many boards, hard to train on forces and
  timing); at most for reading logs or helping write code.
- GPX is for **checking**, not for learning: it gives speed at the start, timing, gybe radius and side; it does not give
  why or the hands' actions. Variety counts more than volume (different winds, courses, riders); 10 to 20 well-read races
  is a reasonable start (an estimate). Foil tracks give ratios and timing only for fin boards.
- First compare the best PPO brain and the rule-based skipper by the same criteria, to choose which to develop.

### 8.3 Sailors who do not all do the same, and react like people

- Already there: the persona sheet (`persona.gd`: `risk`, `aggression`, `upwind_sense`, `gust_appetite`,
  `consistency`, ...). Missing: behaviour that changes with **the state of the race**.
- Proposal: one extra layer, "nerve of the moment" = persona `risk` + pressure (up when behind with little race left,
  down when ahead). It moves a few choices: the side, the layline margin, the gusts, the extra manoeuvre. Human touches:
  each persona reacts to pressure its own way (gambles, stays calm, makes mistakes: one more persona field); no perfect
  information; sticking to a choice; mistakes with a cause.
- Build it in the rule-based skipper first, where the why is visible.
- **The persona must stay the same person (Max).** Today `Persona.to_skipper_config()` draws every skill afresh each
  race around the sheet, `risk` included, by `consistency`. Split it: fixed per person (nerve, favourite side, start
  spot and style, reaction to pressure); allowed to vary per day (form: steering precision, reaction time, timing).
- In the neural network: the observation (`race_observation.gd`) holds no race position and no personality, and the
  reward (`race_env.gd`) pays mostly for getting round fast, so it never learns to gamble. It would need the place, the
  gaps and persona values as inputs, a reward on the finishing place weighted by `risk`, and training with varied
  personas and opponents. A hybrid is simpler: a rule sets the nerve, the network gets it as an input or the rule
  adjusts its side and layline.

### 8.4 Keeping the tactics when the physics changes

The physics will change a lot still; the tactical brain should not have to. Max: per spot, wind and waves "literally
never the same", so nothing is stored per spot or day.
1. **One layer of board knowledge** between tactics and physics: "how fast at this angle in this wind and sea", "what
   does a gybe cost", "how far to get up to speed". The tactics never read physics values. Measure it against wind
   speed × wave height × angle (the polar today is measured on one sea state, so waves become an axis); the sailor can
   adjust during a race ("5 % slow today").
2. **Measure it automatically** after every physics change (`tools/push_check.sh` and `skipper_polar.tres` are the start).
3. **Rules weigh gain against cost**, never fixed metres or seconds.
4. **Behaviour tests** that survive new speeds: "behind picks the other side more often than ahead", "not every persona
   takes the same layline", "nobody runs aground"; and the persona stays the same person (8.3).
5. **The same races and seeds before and after** every change.
6. **Train networks only when the physics is stable.** A proposal to agree with Michiel: a few weeks with no planned
   changes to speed, drag or turning; after a smaller change the polar and the manoeuvre losses move less than about
   5 %; the validation tests that pass keep passing. The 5 % and "a few weeks" are estimates, not a norm.
- If a network comes later, let it choose **what** to do (side, layline, risk), not **how** to steer.

### 8.5 Slalom first

The current physics targets slalom only, which simplifies the tactics to four things: the start (full speed over the
line), the gybe (out with speed), the rounding (tight inside or wide and fast, and where the others are), dirty air and
passing. Pressure fits here: behind, a sharper start (risk of early), the inside line, a tighter gybe (risk of a fall);
ahead, wide and clean. **First trial proposed:** the gybe-mark rounding in two styles, measured with the existing gybe
drills (phase R).

### 8.6 Foils brought forward as a feasibility test (Max, 17 December 2026)

Q6 says "foils after 1.0, a DLC at most", and `Game/sim/` is Michiel's: talk first, build on its own branch, outside the
existing physics. We have better data for foils than for fins: the tunnel sail is an iQFOiL 8 m² (Max's own), the
Metasail tracks are iQFOiL (radius 33 m, 0.70 of the speed kept in a gybe, directly comparable), Max races it and sailed
the U23 Worlds on Silvaplana, our map. New physics: front wing and stabiliser near the surface, the mast's drag and
ventilation (the fin's ventilation work carries over), **ride height and pitch (unstable, flown by the sailor: the biggest
risk)**, take-off and touch-down, the waves' orbital flow at the wing.

| Step | What | Go on if | Cost |
|---|---|---|---|
| 1. Steady polar | offline in Python: our sail curve plus wings from AeroSandbox or flow5 | speeds and VMG angles inside the Metasail tracks' range | small |
| 2. Stable flight | one board in a bare Godot scene, a simple controller holds the height | stable at 60 Hz with 3 substeps, 12 to 24 kt, with gusts | medium |
| 3. Playable | Max sails it on the keyboard in beginner mode | Max can control it and it feels like foiling | medium |
| 4. Manoeuvres | foiling gybe, take-off, touch-down | gybe measures near Metasail's | large |

Step 3 is the real test: physics no player can fly is worth nothing in a game. Reused as they are: wind, waves, the
Silvaplana map, wind shadows, the sail curve, the sailor model, the tactics and personas (with a new polar and new
manoeuvre losses).

## 9. Suggested order

1. **CI** (section 4.1): little work, protects everything after it.
2. **Fix the persona** so it stays the same person (8.3).
3. **Study sail-env's start logic**, prototype the slalom tactics in 2D, then bring them to the Godot skipper.
4. **Fetch the AC37 data** and run the `analyse_roundings.py` approach on it (start timing, speed over the line,
   manoeuvre loss, now with wind); add "VMG lost per gybe in metres" to the head's measures.
5. **An unsteady sail after Persson et al. (2024)**, and **pumping** after Bertrand et al. (2026): Michiel's call.
6. **NRC and Zenodo data as tests** next to the validation suite; **OpenPlaning** against our hull.
7. **Check the terms of Sailing Analytics' data** for windsurf races with wind.
8. **Our own IMU and GPS logging** on board and boom.
9. Foils: only after the team agrees, as the four-step test of 8.6.

## 10. Sources

Tools and data: [Sierra Water](https://patch.gg/rehan/sierra-water) ·
[EMODnet Bathymetry](https://emodnet.ec.europa.eu/bathymetry) ·
[GodotOceanWaves](https://github.com/2Retr0/GodotOceanWaves) · [netfox](https://github.com/foxssake/netfox) ·
[Godot RL Agents](https://github.com/edbeeching/godot_rl_agents) · [Python-VPP](https://github.com/marinlauber/Python-VPP) ·
[Open-Meteo](https://open-meteo.com/en/licence) · [sail-env](https://github.com/tringermate/sail-env) ·
[Eclipse Sailing Analytics](https://sailing-analytics.eclipse.dev/) ·
[setup-godot-action](https://github.com/marketplace/actions/setup-godot-action) ·
[gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) · [OpenPlaning](https://openplaning.readthedocs.io/) ·
[flow5](https://sourceforge.net/projects/flow5.mirror/) · [preCICE licence](https://precice.org/fundamentals-license) ·
[Capytaine](https://github.com/capytaine/capytaine) · [Optuna](https://optuna.org) ·
[imitation](https://github.com/HumanCompatibleAI/imitation) · [PufferLib](https://github.com/PufferAI/pufferlib) ·
[multi-agent-americas-cup](https://github.com/francescofuligni/multi-agent-americas-cup) ·
[Tracker](https://github.com/OpenSourcePhysics/tracker) · [Godot Synth](https://godotengine.org/asset-library/asset/3839)

Sail and wind: [Persson et al. 2024](https://research.chalmers.se/publication/540485/file/540485_Fulltext.pdf) ·
[Augier et al. 2013](https://hal.archives-ouvertes.fr/hal-01071543/file/IRENAV_OE_2013_BOT.pdf) ·
[Aubin et al., dynamic trimming](https://archimer.ifremer.fr/doc/00597/70919/69157.pdf) ·
[Gust study, JST 2024](https://researchspace.auckland.ac.nz/server/api/core/bitstreams/c7407497-bcc9-4434-8b2b-ef31546c5b13/content) ·
[Bertrand et al. 2026](https://arxiv.org/abs/2603.20734) · [Pitching foil, PRFluids 2025](https://doi.org/10.1103/PhysRevFluids.10.074401) ·
[Wingsail pumping 2025](https://www.sciencedirect.com/science/article/abs/pii/S0029801825032548) ·
[Human-powered sail pumping](https://hupi.org/HPeJ/0023/HumanPoweredSailPumpingV7.pdf) ·
[Zhang et al. 2025](https://arxiv.org/abs/2501.13254) ·
[Chan, Hou et al. 2024](https://www.sciencedirect.com/science/article/abs/pii/S0029801824024089) ·
[Formula Windsurfing Foil VPP](https://foils.org/wp-content/uploads/2023/09/VPP-Oliwier-Urba65477_65412_ski.pdf)

Board and water: [NRC planing model tests](https://nrc-publications.canada.ca/eng/view/ft/?id=7810bf39-c2de-4bf6-9374-f298ab420b0a) ·
[GPPH CFD validation](https://www.researchgate.net/publication/351116931_CFD_Validation_of_Generic_Prismatic_Planning_Hull_GPPH_in_Calm_Water_and_Rough_Water_Conditions) ·
[Deep-V slamming, part II](https://www.sciencedirect.com/science/article/abs/pii/S0141118719303906) ·
[Naples C2 in regular waves](https://www.sciencedirect.com/science/article/abs/pii/S0029801820309112) ·
[Double-stepped forced oscillations](https://www.mdpi.com/2077-1312/14/19/1856) ·
[Heeled double-stepped, 2D+T](https://www.sciencedirect.com/science/article/abs/pii/S0029801819309126) ·
[Nonlinear strip theory vs CFD](https://www.researchgate.net/publication/400906478_Planing_hull_dynamics_in_water_waves_Physical_insights_from_nonlinear_strip_theory_models_and_fully_nonlinear_computational_fluid_dynamics_simulations) ·
[LincoSim](https://doi.org/10.3390/jmse12050794)

America's Cup and SailGP: [AC37 race review files](https://ac37noticeboard.acofficials.org/racing-rules-umpires/race-review-files) ·
[Sailing Anarchy AC37 data thread](https://forums.sailinganarchy.com/threads/ac37-barcelona-race-data-analysis.247655/) ·
[ac37-video-data-overlay](https://github.com/voldi9/ac37-video-data-overlay) ·
[SailGP data sharing](https://economyworld.org/sailgp-makes-sure-teams-share-their-data-is-the-push-for-transparency-working/) ·
[SAILDECK](https://sail-deck.vercel.app/) ·
[US SailGP data dive 2026](https://www.ussailgpteam.com/articles/99c6921f-8c7e-4020-a497-0ab803bf3a6c/us-sailgp-team-data-dive-key-stats-from-halfway-point-of-2026-sailgp-season) ·
[Auckland collision review](https://nautica.news/blog/sailgp-releases-findings-from-review-auckland-collision/) ·
[Hansen et al. 2019, AC50 manoeuvres](https://higherlogicdownload.s3.amazonaws.com/SNAME/1516f098-2760-4bff-86fa-9ca63a85f102/UploadedImages/2019-07__Hansen_et_al__Maneuver_Simulation_and_Optimisation_for_AC50_Class.pdf) ·
[Patterson and Binns 2022](https://doi.org/10.5957/jst/2022.7.6.151) ·
[Rodriguez et al. 2022](https://www.researchgate.net/publication/364405704_Adaptive_Takeoff_Maneuver_Optimization_of_a_Sailing_Boat_for_America's_Cup) ·
[AC75 VPP with race data](https://foils.org/wp-content/uploads/2024/08/VPP_DR_2.pdf) ·
[SailGP machine learning](https://www.researchgate.net/publication/389936706_Performance_analysis_in_SailGP_A_machine_learning_approach)
