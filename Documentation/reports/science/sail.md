# The game's sail against the papers: a first look (9 December 2026)

> **Corrected the same evening** ([../sail_strips/RESEARCH.md](../sail_strips/RESEARCH.md), section 1): the charts were then read exactly ([../sail_strips/DATA.md](../sail_strips/DATA.md)) and the game's sail measured on a bench ([../sail_strips/BASELINE.md](../sail_strips/BASELINE.md)). Five statements below were wrong or too strong and are marked *[corrected]*: the CFD's open-air runs are the quarter-scale model, not full size; rake costs more lift than read here (21 % at 10 degrees from 6.5 to 26.5); the foot's vortex falls with rake only at large angles; the centre of effort no longer matches (0.3 m low since the boom was made square to the mast); and the CFD itself lifts 13 to 17 % less than the measurement. The gaps A, B and C stand, with exact numbers there.

Max asked: "the sails physics in the papers match the game?" This is a first look from the figures, before the plan's Phase 0 (no sim runs, no "before" measurements, nothing changed in `Game/sim/`). It compares the sail on `physics/tail-fix` (`sim/sail_model.gd`, `config/sail_default.tres`) in light wind, where it does not twist yet, with:

- Mok et al. 2023, Fig. 10: the rigid 1:4 model of the iQFOiL 9 m² sail in a wind tunnel, Reynolds number 3.7 x 10^5, at rig-back 6.5, 16.5 and 26.5°.
- Hou et al. 2024 (CFD), Fig. 9: the same rigid shape simulated in open air. *[corrected: at the model's own quarter scale and Reynolds number, not full size; no walls and nothing under the foot]*
- Zhang et al. 2025, the full-size flexible sail the game's lift was fitted to (spec 2.17), as the anchor.

The readings are by eye, to about 0.03. The game's numbers come from a copy of its formulas, [sail_compare.py](sail_compare.py) (`python -I sail_compare.py`).

| Angle of attack | Game CL / CD / L/D | Mok 2023 (16.5°) CL / CD / L/D | Hou 2024 CFD CL / CD / L/D |
|---|---|---|---|
| 6° | 0.55 / 0.07 / 8.2 | 0.60 / 0.10 / 6.0 | 0.45 / 0.09 / 5.0 |
| 9° | 0.76 / 0.09 / 8.3 | 0.82 / 0.13 / 6.3 | 0.63 / 0.11 / 5.7 |
| 12° | 0.96 / 0.12 / 7.9 | 1.02 / 0.18 / 5.7 | 0.81 / 0.15 / 5.4 |
| 15° | 1.04 / 0.14 / 7.6 | 1.17 / 0.27 / 4.3 | 0.97 / 0.20 / 4.8 |
| 18° | 1.11 / 0.16 / 7.2 | 1.21 / 0.33 / 3.7 | 1.09 / 0.27 / 4.0 |
| 22° | 1.02 / 0.16 / 6.4 | 1.15 / 0.40 / 2.9 | 1.17 / 0.38 / 3.1 |
| 28° | 0.88 / 0.20 / 4.3 | 1.03 / 0.50 / 2.1 | 1.10 / 0.47 / 2.3 |
| 38° | 0.66 / 0.37 / 1.8 | 0.96 / 0.68 / 1.4 | 0.90 / 0.63 / 1.4 |
| 53° | 0.50 / 1.30 / 0.4 | 0.90 / 1.10 / 0.8 | 0.73 / 0.90 / 0.8 |

## What matches

- **The lift below the stall.** Zero lift near −2° in the game and in Mok's model (0.15 at 0° at rig-back 6.5°). The game's slope of 0.069 per degree is the full-size sail's at 4 m/s; the rigid model is a little steeper (0.072 to 0.078), the open-air CFD a little flatter (0.058; exactly 0.061) *[corrected: the CFD is the quarter-scale model in open air]*. The peak is 1.11 in the game, against 0.98 to 1.09 on the full-size sail in light wind, and 1.16 to 1.24 on the rigid model, which is higher because it cannot twist. The stall falls at 15 to 21° on the model, depending on the rig-back, and at 18° in the game, moving later as the sail twists.
- **The height of the centre of effort.** *[corrected: at the tunnel's trim the game's force is 0.28 to 0.39 m below the measured height, since the boom was made square to the mast on 30 October; BASELINE.md, section 4]* At about 10° of attack it sits at 0.39 of the luff in the game, at 0.36 to 0.37 of the sail's height on the rigid model (Fig. 10e, rig-back 6.5 and 16.5°), and at about 0.38 on the full-size sail (2.0 m).
- **The centre coming down as the rig rakes back.** On the model it falls from 0.37 to 0.33 of the height between rig-back 6.5° and 26.5° (Fig. 10e). That is the cosine of the rake (cos 26.5° / cos 6.5° = 0.90), which the game gets from its geometry.

## What does not match

**A. The drag in the working range is lower in the game.** From 12 to 18° of attack, where the game's sailor sails on the reach check, the game's drag coefficient is 0.12 to 0.16. The rigid model gives 0.18 to 0.33 and the open-air CFD 0.15 to 0.27 *[corrected: not full scale]*. The best lift-to-drag ratio is 8.4 in the game, against 6.0 to 6.3 on the model and about 5.7 in the CFD. The game's drag is the legacy model (spec 2.8); the full-size tunnel's drag was not used because its authors doubt it (spec 2.17), so until now it had no source for this sail.

The catch: the model hung from the tunnel's ceiling with a gap under its foot, and Mok et al. 2024 found the vortex at the foot to be the main drag (Fig. 14). They did not model a board under the sail. A real sail with its foot closed on the deck loses much of that vortex, which is what the game's end-plate factor (1.4) stands for. So the truth for a closed foot lies between the game and the papers.

What it may explain: the tail fix's open item that the flat-water speeds sit "at the top of what sailors report (a source for any drag first)" (E01.S22 T12). A rough sum, not a run: at the 18 kt beam reach the apparent wind is about 37° off the bow, so with the CFD's drag at the same lift the sail's drive would be about 10 % lower, and with the tunnel model's drag about 20 % lower.

**B. Past the stall the game's sail is too weak, between 25 and 45°.** At 38° the game's sail makes a total force coefficient of 0.75. The model and the CFD give 1.1 to 1.2, so the game's is 30 to 35 % lower. By 53° they agree again. The game's shape there (the corners at 25 and 45°, the 0.85 kept after the stall, 0.5 at 45°) comes from the legacy code with no source (spec 2.17's table of legacy values). This is the band the sail works in when the board gets going on a broad reach: on a 120 to 135° course from rest, with the boom out at 85°, the angle of attack is 35 to 50°. It may be part of why the board sits on the hump downwind (E01.S17, GP11), which so far was put down to the hull and to pumping (PH39).

**C. Raking the rig changes nothing in the game's forces.** In the game, rake only moves the point where the force acts. On the model, more rig-back also:
- lowers the lift (at 10° of attack about 16 % less at 26.5° than at 6.5° *[corrected: 21 %, 0.972 to 0.767]*; the peak 6 % less, and later, from about 16 to 20°; Fig. 10a);
- lowers the foot's vortex, the main drag (Mok 2024, Fig. 14) *[corrected: only at 19 to 23 degrees of attack; not at 3 to 11, where their oil flow even shows the foot's region growing with rig-back]*;
- lowers the rolling moment by 25 % in all (Fig. 10d, and the text on page 9; *[exactly: its first peak 23 %, 1.58 to 1.22]*), where the game's geometry gives only about 10 %.

What it may explain: the game gives a sailor little reason to rake, and the autopilot rakes about 11° on a straight course against the videos' 31° (E01.S22 T12). Mok 2023's point is that a lower rolling moment pays off exactly when the sailor's strength caps the drive, in strong wind.

**Not a mismatch that matters yet:** Hou et al. 2024 show each height of the sail stalling at its own angle, the head first. The game's sail is one panel, but its twist already lowers the top's load and delays the stall, the same direction the paper recommends (Mok 2024: more twist to keep the tip attached).

## How far to trust this

The model and the CFD are a rigid shape with no twist. The model runs at about a quarter of a real sail's Reynolds number (*[corrected: the CFD is not at full size; in the same tunnel it lifts 13 to 17 % less than the model measured]*). The model has a gap under its foot. At large angles a tunnel's walls can add force through blockage. The full-size flexible sail stays the source for the lift below the stall; the rigid data are used for the drag, the curve past the stall and the trends with rake, where nothing better exists.

## Proposals (for Michiel, nothing built)

1. Measure first, with a copy of the sail's config, no change to `Game/sim/`. Run the 18 kt beam reach and a broad reach from rest at 12 and 18 kt three times: with the drag raised toward the CFD's, with the curve past the stall taken from the CFD, and with both. That shows how much each is worth before anyone decides.
2. Then, if it matters: replace the legacy curve past the stall with the CFD's *[corrected: the quarter-scale model's in open air, not full size]*, and give the drag a source. The candidate is the CFD's drag less a share for a closed foot, with that share depending on rake.
3. Make rake act on the forces: the lift slope times about cos(rig-back) relative to the tunnel's 18° (Mok 2023 Fig. 10a fits simple sweep theory: 0.072 / 0.078 = 0.92 against cos 26.5° / cos 6.5° = 0.90), and the foot's drag falling with rake. Then see whether the autopilot rakes more, as real sailors do.

This is the plan's Phase 1 done from the figures only. Phase 0 (the sim's "before" numbers) and the runs in proposal 1 are still to do.
