# The science shelf: the papers, and the plan to read them

Made on 9 December 2026, when Max added eight papers from his Downloads folder. This file says what every paper on the shelf is, whether it is about **fin** windsurfing (the game) or the **foil** (later), what part of the simulation it can check, and in what order to read them. Nothing on the shelf has been checked against the simulation yet except the wind-tunnel sail (Zhang et al. 2025, built into PH28). For the eight new papers only the abstracts and the methods were skimmed, to sort them; no number from them is in the game.

**Fin first.** Foils are not in 1.0 (Q6: a DLC later at most). The two foil papers are in [foil/](foil/). Parts of them carry over to a fin board, and the section "The foil papers" below says which parts do and which do not, and why. Read those parts critically: a foiling board has no hull in the water, so most of its balance and all of its drag differ from a planing board's.

The work is story **E01.S23** in [the physics epic](../backlog/epics/E01-physics.md), and its standalone plan, with the phases, the stops and a prompt to start, is [reports/science/PLAN.md](../reports/science/PLAN.md). A first look at the game's sail against the sail papers (9 December 2026) is [reports/science/sail.md](../reports/science/sail.md); the sail's twist by height, made by the forces, is story **E01.S24**. As always, a change in `Game/sim/` needs Michiel's OK, the spec and `tools/test.sh validation`, and GPS tracks only verify, they are never the basis.

## What is on the shelf

| File | Paper | Fin or foil | What it is | What it can check | Read? |
|---|---|---|---|---|---|
| [2501.13254v1.pdf](2501.13254v1.pdf) | Zhang, Bertrand, Rabaud, Augier, Fermigier (2025), arXiv 2501.13254 | sail (both) | A full-size iQFOiL 8 m² sail, flexible, in a 6 x 6 m wind tunnel at 4 to 8 m/s: flying shape, twist, lift, drag, centre of effort | The sail (spec 2.17) | Yes, built in (PH28) |
| [Simon_Fagg.pdf](Simon_Fagg.pdf) | Fagg (1997), PhD thesis, Bournemouth University | fin | A fin with reversible, variable camber; fin loads and forces | The fin (E01.S03, E06.S05) | Yes, in Session 58 (the fin's lift 300 to 600 N and drag 20 to 50 N on a planing board, second-hand from Sutherland 1993 and Broers et al. 1992; see the docs index) |
| [s00138-020-01149-3.pdf](s00138-020-01149-3.pdf) | Maciel et al. (2021), *Machine Vision and Applications* 32:26 | method | Measuring a sail's 3D flying shape with one camera and markers | A way to measure sails in photos and videos; no forces | No |
| [s00348-023-03752-2.pdf](s00348-023-03752-2.pdf) | Souppez and Viola (2024), *Experiments in Fluids* 65:15 | not windsurf | Spinnakers (downwind yacht sails) in a water tunnel. The docs index used to call it an on-water study; it is not | Method only; low priority | No |
| `Mok2023_sail_rigback_forces_OE289.pdf` (local only) | Mok, Zhou, Zhang et al. (2023), *Ocean Engineering* 289, 116295 | sail (both) | A rigid 1:4 model of the iQFOiL 9 m² sail in a wind tunnel (Reynolds number 1.3 to 3.7 x 10^5): forces and moments by angle of attack and rig-back 0 to 20°; the sail's rolling moment against the most the sailor can hold, which caps the drive in strong wind; more rig-back lowers the rolling moment | The sail's moments; the sailor's balance; rig-back (PH28, E01.S22) | Two numbers quoted second-hand in spec 2.17; not read in full |
| `Mok2024_sail_flow_features_OE310.pdf` (local only) | Mok et al. (2024), *Ocean Engineering* 310, 118617 | sail (both) | The same model, with tufts, oil flow and wake pressures at 3 to 23° of attack: the vortex at the sail's foot is the main drag source at most angles, larger at low rig-back; separation bubbles behind the luff | The sail's drag; the foot's gap to the deck | No |
| `Hou2024_sail_CFD_sections_OE300.pdf` (local only) | Hou, Mok et al. (2024), *Ocean Engineering* 300, 117477 | sail (both) | Steady RANS simulation of the same sail, checked against the same tunnel: each height of the sail stalls at its own angle; stall starts at the head (little camber there) and spreads down; the luff pocket's shape sets it | Where the sail stalls; the twist and stall shift (spec 2.17) | No |
| [Tavakoli2024_planing_hulls_review_OE303.pdf](Tavakoli2024_planing_hulls_review_OE303.pdf) | Tavakoli, Zhang, Kondratenko, Hirdaris (2024), *Ocean Engineering* 303, 117046 | hull (fin) | A 50-page review of planing hulls (motorboats): tank tests in calm and rough water, 2D and 3D theory, Savitsky, the 2D+t method, porpoising, slamming, seakeeping, manoeuvring | A map to the first-hand sources for the hull (PH16, E01.S07, E01.S08); it cites Savitsky 2003 for suction under a convex stern, the hull's downforce | No |
| [Ouadahi2014_pumping_ergometer_ProcEng72.pdf](Ouadahi2014_pumping_ergometer_ProcEng72.pdf) | Ouadahi et al. (2014), *Procedia Engineering* 72, 249 to 254 | pumping (fin) | Strain gauges and an inertial sensor on an RS:X rig on land: about 2600 J in 10 s of pumping, so about 260 W of mechanical power, for one athlete, early results | The sailor's effort limit when pumping (PH39, E01.S09) | No |
| `Mok2026_sail_pumping_OE344.pdf` (local only) | Mok, Zhou, Zhang (2026), *Ocean Engineering* 344, 123572 | pumping (both) | A rigid sail model pumped about its foot in a wind tunnel: at small angles pumping cuts drag, at medium angles it adds lift and cuts drag, at very high angles both rise; a bigger stroke gives more force but less efficiency; the best mean angle of attack is the same for force and for efficiency | The pump's force by stroke, rate and angle (PH39, E01.S09 T1) | No |
| `foil/Hou2024_foil_VPP_sailor_model_OE312.pdf` (local only) | Hou et al. (2024), *Ocean Engineering* 312, 119070 | **foil** | A velocity prediction program for a windsurfer in steady foiling, with a body-segment model of the sailor. The spec's [V1] said it could not be read; now it can | Only the sailor's model (see below) | No |
| [foil/Begovic2026_iQFOiL_foil_towing_tank_OE365.pdf](foil/Begovic2026_iQFOiL_foil_towing_tank_OE365.pdf) | Begovic, Bertorello, Cirello, Mancuso, Ricotta (2026), *Ocean Engineering* 365, 127475 | **foil** | The iQFOiL foil (mast, wings, aluminium fuselage) in a towing tank at full size, 3 to 7 m/s, pitch -1 to 4°, no yaw; CFD needed the foil's bending (fluid-structure interaction) to match above about 4 m/s | Only a principle (see below) | No |

Open access: Tavakoli, Begovic (CC BY), Ouadahi (CC BY-NC-ND), Zhang (arXiv), Maciel, Souppez and Viola (open at Springer). The other five Ocean Engineering papers (Mok 2023, 2024, 2026, Hou 2024 CFD, Hou 2024 VPP) are subscription copies. **The GitHub repository is public** (checked 9 December 2026), so these five are not in git (`Documentation/Science/.gitignore`): they live on the team's PCs only, marked *local only* below; Max shares them privately. The charts the sail rebuild needs from them are digitized in `Documentation/reports/sail_strips/data/`.

## The plan, for later

**How to read.** Take every number from a figure or table in the PDF itself and write down the figure number, as `Documentation/reports/tail_fix/SOURCES.md` does; never from an abstract. Be critical of the setup: the Hong Kong sail papers (Mok, Hou) use a rigid quarter-scale model with no twist, at about a quarter of a real sail's Reynolds number. Zhang's full-size flexible sail stays the main source for the sail; the scaled model only checks trends (rig-back, the foot's vortex, where stall starts). From the hull review, take the methods and the first-hand sources, not motorboat numbers: a windsurf board is flat, light, very short, and its rider moves, which no prismatic hull with deadrise does.

The steps, in order, each with the question it answers:

1. **What caps the drive in strong wind** (Mok 2023 with the sailor model of the foil VPP). Does the sim's sailor hold the sail's rolling moment the way the paper's threshold says? Does more rig-back lower the moment as measured? Compare with the rake the sim uses (E01.S22, the tail fix's T7: the rig's trim).
2. **The sail's drag and the deck gap** (Mok 2024). If the foot's vortex is the main drag, does the sim's sail lose its end-plate effect when the foot lifts off the deck or the rig rakes? Look at the induced drag in `sim/sail_model.gd`.
3. **Where the sail stalls** (Hou 2024 CFD). Head first, then down: compare with the twist and its stall shift (`twist_stall_shift_deg`, spec 2.17, PH28).
4. **The hull** (Tavakoli 2024). Use the review as a map: pick the three to five first-hand papers on porpoising limits (beyond Day and Haag and Savitsky, which the sim already uses), slamming in short waves (E01.S07) and the wet length (E01.S08), and ask Max to get them.
5. **Pumping** (Ouadahi 2014, Mok 2026, and from the search Zhou et al. 2021 and Bertrand et al. 2026). The effort limit (about 260 W, one athlete) and the stroke's force by amplitude, rate and mean angle of attack, as the model for PH39 (E01.S09 T1).
6. **The sailor's posture** (the foil VPP's section 2.1.3, carried over with care). Segment masses after de Leva (1996), the loop of hands on the boom and feet in the straps that limits where the centre of mass can go; compare with the sim's `body_reach_share` and `lean_max_m`. Use the slalom board's own strap and mast-foot positions, not the foil board's.
7. **The fin's bending** (Begovic 2026, as a pointer only). The sim's bending fin is calibrated on the measured F-Hot fin (Nascimento 2017). Begovic only confirms the principle; no number transfers.

## The foil papers: what carries over to a fin board, and what does not

**Hou et al. 2024, the foil VPP.** Its sail is the Mok 2023 tunnel data (already on the shelf). Its board is a hydrofoil, measured in air in the same wind tunnel at a Reynolds number of 2.7 x 10^5, plus the hull's windage as a flat plate. Its sailor is a body-segment model, with the sailor's drag from a speed-skater mannequin. It was checked against eight legs of five seconds each, sailed by one sailor, with an average difference of 12.8 %.

- Carries over: the sailor's moment model. A person holding a boom with the feet in straps works the same on both boards. It also gives two trends that belong to the sail, not the board: rolling the sail to windward costs speed, and a rolled sail widens the range of sheeting the sailor can hold.
- Does not carry over: the hydrofoil's numbers; the balance of a board in steady foiling, with no hull in the water (on a fin board the hull's lift, wet length and trim make most of the drag); the wind range in which steady foiling exists; the conclusions about the sailor's weight (a foil's drag grows with weight differently from a planing hull's); the polar (fastest at 124°, which is a foil board's; fin polars are E01.S13's job); the sailor's drag (a crouched skater, not a hiked-out windsurfer); and the 12.8 % on eight short legs, which is a weak check.

**Begovic et al. 2026, the iQFOiL foil in a towing tank.**

- Carries over: one lesson only. A slender carbon foil bends enough above about 4 m/s that leaving the bending out under-predicts its lift. That fits the sim's bending fin (U2) in principle.
- Does not carry over: the wings' lift and drag, the foil's trim and centre of pressure. The test had no yaw, so there is no sideways force, which is the one thing a fin is for. There is nothing on ventilation either.

**Mok et al. 2026, pumping (both).** The pumping aerodynamics belong to the sail, so they hold on fin and foil alike. But the paper's sail is rigid and the board does not move, so the board's own motion and the sail's flex are missing. Pumping a fin board over the hump is also a different technique from pumping onto the foil (slower, bigger strokes, with the board pumped too).

The foil-only parts of these papers, and the foil papers from the search below, wait for a foil DLC.

## Found in the search of 9 December 2026 (not downloaded)

Only the search's summaries were seen: check every claim in the paper itself.

**Fin**

| Paper | Why | Access | Be careful |
|---|---|---|---|
| Gourlay and Martellotta (2011), *Aero-hydrodynamics of an RS:X Olympic racing sailboard*, Curtin CMST report 2011-02 ([PDF](https://cmst.curtin.edu.au/local/docs/pubs/gourlay_2011_02_aero_hydrodynamics_of_an_RSX_Olympic_racing_sailboard.pdf)) | Already cited (wet length, the sailor's reach) but not on the shelf; its planing analysis gives trim, wet length and resistance | Open | The RS:X is a bigger board with a centreboard |
| Hansen (2011), *Analysis of flow around an RS:X Racing 66 windsurfing fin*, Curtin ([PDF](https://cmst.curtin.edu.au/wp-content/uploads/sites/4/2016/05/khansen_analysis_of_flow_around_an_RSX_Racing_66_windsurfing_fin_2011.pdf)) | A fin in a wind tunnel and in OpenFOAM, through stall | Open | A student thesis; a 66 cm course-racing fin |
| Sutherland and Wilson (1994), *Fin hydrodynamics of a windsurfer*, Southampton ([PDF](https://eprints.soton.ac.uk/51084/1/10.2495CMO940061.pdf)) | Slalom blade fins in a tank, against wing theory | Open | Tank speeds up to 6 m/s, below planing speed |
| Swales et al. (1974); Chiu, Van den Bersselaar, Broers, Buckingham, Pourzanjani (1992) | The classic studies of ventilation and spin-out (E01.S03) | Not found online | The spec cites them second-hand ([S2], [S3]) |
| Walls and Gale (2001), *A technique for the assessment of sailboard harness line force*, J Sci Med Sport 4(3) ([record](https://figshare.utas.edu.au/articles/journal_contribution/A_Technique_for_the_Assessment_of_Sailboard_Harness_Line_Force/22841867)) | The harness line's force on the water; the spec uses its abstract ([W1]) | Not public | One subject |
| Taylor (Southampton), wearable measurement of the hiking moment ([PDF](https://eprints.soton.ac.uk/400462/1/CSYS_202016_20Taylor_20Revised_20V8.pdf)) | The first on-water hiking moments; a body-mass model with about 5 % uncertainty | Open | Dinghies, not boards: the method only |
| Zhou, Zhong, Jiang, Zhang, So (2021), *Propulsive efficiency and efficacy of a pumping sail*, Physics of Fluids | The Mok group's first pumping paper | Probably paywalled | Rigid model |
| Bertrand, Thiria, Godoy-Diana, Fermigier (2026), *Windsurf-mimetic study about unsteady propulsion*, arXiv 2603.20734 ([PDF](https://arxiv.org/pdf/2603.20734)) | A 3D sail model pumped, aimed at VPPs; the same Paris group as Zhang 2025 | Open | Reduced scale |
| The ESPCI pumping experiment of 2021 ([news page](https://www.espci.psl.eu/en/news/pumping-a-windsurfing-technique-through-the-lens-of-physics/)) | Force grows with stroke rate times amplitude; pumping delays the stall | Find the paper behind the page | Small rigid sail |
| Vogiatzis et al. (2002), Eur J Appl Physiol; Castagna et al. (2008), Eur J Appl Physiol | What pumping costs a sailor in a race; the old and new pumping technique | Paywalled | Olympic boards of their time |
| Oggiano (2017), surfboard against an alaia in CFD ([PDF](https://www.scitepress.org/PublishedPapers/2017/64884/pdf/index.html)); D'Ambrosio (2020), planing surfboards in CFD ([PDF](https://iris.polito.it/retrieve/handle/11583/2842924/390010)) | Wet length and trim of a flat board in CFD | Open | Surfboards; the method transfers, not the numbers |
| arXiv 1410.1918, a deep-V planing hull in CFD ([PDF](https://arxiv.org/pdf/1410.1918)); Thornhill, planing hull CFD ([PDF](https://research.library.mun.ca/8612/1/Thornhill_Eric2.pdf)) | Porpoising and trim found by CFD | Open | Motorboats; method only |
| The Zephir speed board in CFD ([Cadence blog](https://community.cadence.com/cadence_blogs_8/b/cfd/posts/setting-new-windsurfing-record-speeds-above-100-kph-with-fidelity-cfd)) | A windsurf board planing at record speed | Open | A vendor's case study, not peer reviewed |
| Viola and Flay (2011), full-scale sail pressures ([PDF](https://www.pure.ed.ac.uk/ws/files/12967578/Viola_Flay_2011OE.pdf)) | How sail pressures are measured on the water | Open | Yacht sails |

**Gaps the search did not fill:** no measurement of a windsurfer's own drag standing hiked out (the foil VPP borrows a speed skater's), no on-water pressures on a windsurf sail, no towing tank of a modern slalom board's hull. In the sim these stay estimates.

**Foil (for the DLC)**

| Paper | Why | Access |
|---|---|---|
| Politecnico di Torino thesis (2023/24), the iQFOiL's settings and a 6-degree-of-freedom model with its stability ([PDF](https://webthesis.biblio.polito.it/29280/1/tesi.pdf)) | A foil board's dynamics and the controller it needs | Open |
| Cook and Banks (2025), MARINE 2025, an iQFOiL in a towing tank up to 8 m/s, tandem foils and pitch stability ([PDF](https://www.scipedia.com/wd/images/2/2e/Cook%2A_Banks_2025a_1849_cook.pdf)) | Lift and drag at speed, with the rear wing's role | Open |
| *Propulsive performance of a windsurf-inspired pitching foil*, arXiv 2412.12878 ([PDF](https://arxiv.org/pdf/2412.12878)) | Pitching foil propulsion | Open |
| Yim and Gallaire (2026), a minimal model of the pump foil, arXiv (the search showed [2603.14434](https://arxiv.org/pdf/2603.14434); check that it is this paper) | Pumping a foil, rider as one mass | Open |
