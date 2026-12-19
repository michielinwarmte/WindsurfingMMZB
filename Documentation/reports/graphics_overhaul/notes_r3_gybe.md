# Round 3, track G (the gybe, then the tack): notes

Branch `graphics/r3-gybe`, folder `WindsurfingMMZB-graphics-figure`. Brief: `briefs/r3_G.md`.

## G0 The gate (done)

- `tools/graphics/clash_probe.gd`: the round 2 reviewer's probe, measuring unchanged, tidied: a header
  that says how to run it, a "deepest <part>" line per body part and a "gate 0.03 PASS|FAIL" line.
- `tools/graphics/clash_gate.sh <label>`: the gate's eight cases (gybe 12/18/24 kt both tacks, tack 18 kt
  both tacks), measured every second tick (0.0333 s) from 25 to 37 s (tack 25 to 36 s); about a minute.
- Choice: every second tick, not every tick (half the time; a clash lasts several ticks).

### Before (5a45657), deepest clash per body part, m (what through it, when)

| Case | head | torso | upper arm L/R | forearm L/R | thigh L/R | shin L/R | gate |
|---|---|---|---|---|---|---|---|
| gybe 12 stb | 0.087 cloth | 0.132 cloth 32.6 | 0.075 / 0.048 mast | 0.065 / 0.059 mast | 0.103 / 0.109 mast | 0.073 / 0.063 mast | FAIL 0.132 |
| gybe 12 port | 0.090 cloth | 0.141 cloth 32.5 | 0.057 / 0.076 mast | 0.065 / 0.060 mast | 0.105 / 0.097 mast | 0.082 / 0.083 mast | FAIL 0.141 |
| gybe 18 stb | 0.027 boom | - | 0.046 / 0.046 cloth | 0.036 cloth / 0.055 mast | - / 0.076 cloth | 0.059 mast 34.8 / 0.051 cloth | FAIL 0.076 |
| gybe 18 port | - | - | 0.049 / 0.044 cloth | 0.056 mast / 0.036 cloth | 0.076 / 0.080 cloth | 0.049 cloth / 0.063 mast 34.0 | FAIL 0.080 |
| gybe 24 stb | - | - | 0.039 / 0.042 cloth | 0.033 cloth / 0.058 mast | 0.086 mast / 0.041 cloth | 0.061 mast / - | FAIL 0.086 |
| gybe 24 port | - | - | 0.044 / 0.047 cloth | 0.045 mast / 0.037 cloth | 0.041 cloth / 0.098 mast | - / 0.073 mast | FAIL 0.098 |
| tack 18 stb | 0.109 cloth | 0.178 mast 33.1 | 0.066 / 0.078 mast | 0.039 cloth / 0.060 mast | 0.078 cloth / 0.087 mast | 0.065 / 0.062 mast | FAIL 0.178 |
| tack 18 port | 0.110 cloth | 0.180 mast 34.0 | 0.075 / 0.065 mast | 0.061 mast / 0.038 cloth | 0.090 mast / 0.080 cloth | 0.055 cloth / 0.066 mast | FAIL 0.180 |

Traces: `.sim_output/r3_gybe/before/` (not in git).

## G1, G2, G3: what is in the game (handed over unfinished at the lead's cut, 13:00)

- **G1** `drawn_rig.gd`: through a gybe's flip (round the nose) the drawn mast no longer jumps to the
  physics' thrown rake. `gybe_mast()`: from where it was at the swap it is carried to near upright, 17 degrees
  forward (`GYBE_CARRY_FORWARD_RAD` 0.3, estimate from video 01: the mast pushed out ahead of him), by the
  middle of the swing; from `GYBE_MAST_RETURN_FROM` (0.5) it slerps to the physics' mast with a monotone
  ease and is on it when the flip ends. The boom now turns round the mast as it is drawn
  (`boom_round_mast`, `angle_round_mast`). Test `test_the_gybe_mast_is_carried_and_ends_on_the_physics_mast`:
  both tacks, planing and slow, gaps 1, 2, 8: never raked back in the first half, one way only after, within
  2 degrees at the window's end, under 1 degree afterwards. Passes.
- **G2** `drawn_rig.gd` `whip_ease()` (tanh, `WHIP_STEEPNESS` 5; 6 failed the hand-jump guard worse): 10 to 90 % of the swing in about 0.26 s of a
  0.6 s flip. Round 2's "not a whip" test assertions were replaced by this rule (the brief overrides them).
  `rig_visuals.gd`: `drawn_flip_progress` (set by `windsurfer.gd` before `shape_sail`); the belly and the
  battens wait until 0.8 of the drawn gybe flip (`GYBE_FILL_AT`), then go over quickly
  (`GYBE_FILL_SNAP_S`, `GYBE_FILL_BELLY_RATE`) and the cloth fills through a lightly damped spring: one
  overshoot of about 12 % of the soft phase. `flip_soft()` never returns below 0.
- **G3** `figure_skeleton.gd`: in a gybe's flip the holding hand carries the mast 0.2 m below the boom, the
  wrist 7 cm off the mast's axis on the body's side (`_mast_grip_offset`, also in the tack's mast hold); the
  free hand catches the new boom 0.35 m from the mast; no foot nearer the mast foot than 0.15 m (and further
  when the mast lies back, `_foot_aft_limit_z`) outside a tack; the hips keep 0.34 m from the drawn mast at
  hip and chest height (`_clear_of_mast`). A cloth clearance (`_clear_of_cloth`) was tried and is OFF
  (`CLOTH_CLEAR_ON`): it made 12 kt worse (0.17) and did not help 18 kt starboard.
  Tried and rejected: the holding hand left on the boom (`GYBE_HAND_ON_MAST` false): every case 0.15 to 0.17.

### After (this commit), deepest clash per body part, m

| Case | before | after | what is deepest now |
|---|---|---|---|
| gybe 12 stb | 0.132 (torso, cloth) | 0.105 | thigh R, mast 32.67; torso clear |
| gybe 12 port | 0.141 (torso, cloth) | 0.098 | thigh L, mast 32.53; torso clear |
| gybe 18 stb | 0.076 | **0.140 worse** | torso through the cloth at the catch, 32.67 to 32.73 (3 samples); the way out's shin clash is gone |
| gybe 18 port | 0.080 | 0.075 | upper arm R, mast 33.03; the way out's shin clash is gone |
| gybe 24 stb | 0.086 | 0.073 | thigh R, cloth 33.03 |
| gybe 24 port | 0.098 | 0.076 | thigh L, cloth 32.50 |
| tack 18 | 0.178 / 0.180 | not worked on (G4 cut by the lead) | |

The gate (3 cm) is **not met** in any case. Left: the thighs and shins against the mast at 12 kt (the
knees bend forward over the front foot toward the mast while the board is slow), the arms against the mast
at 24 kt, and at 18 kt starboard the trunk drawn out to leeward after the hands as the cloth arrives at
the catch (the physics' mast lies 20 degrees back and to leeward when the flip window ends, and rule 3
puts the drawn mast there).

Traces: `.sim_output/r3_gybe/g1`, `g3a` to `g3g`, `final` (= this commit). Sequences:
`.screenshots/r3_gybe/final/gybe18_close_final.jpg` (close at 0.1 s, 31.6 to 32.7 s) and `gybe18_high_final.jpg`; seen: the mast against his face at 31.7 s and against his shoulder at 32.6 to 32.7 s (the 18 kt starboard clash). No 12 kt or side sequences, no sheet next to video 01 (time).

Tests: `test_drawn_rig` 6/6, `test_rig_visuals` 53/53, `test_figure*` 16/16, `tools/check.sh` 0 failed. `test_sailor_figure` 13/14: **`test_free_hand_waits_at_the_chest_through_the_flip` fails its hand-jump guard, 8.6 and 8.9 cm in one tick against 8** (the whip and the hand taking the mast); round 2 guards changed: the boom's largest step a tick 0.2 to 0.32 rad (the whip). The tack is unchanged by G3 (the clearances, the foot limit and the mast grip offset act only outside a tack).

## Choices made unattended

- Probe every second tick (0.033 s) to keep a full gate run near a minute.
- The carry angle 17 degrees forward rather than "near upright" (5 to 10): at 9 degrees the upright mast
  stood in the trunk (gybe 18 stb 0.167); the frames show the mast pushed out ahead by an arm's length.
- The tack's flip keeps round 2's even ease; only the gybe whips.

## Repair (13:06 to 13:12, the lead's order)

- The free hand reaches for where the boom will arrive (`_arriving_grip`: the physics' boom on the physics'
  mast, where the drawn rig ends), not for the whipping boom: the hand-jump guard passes (14/14).
- `_clear_of_cloth` is ON, but only from half way through a gybe's flip (`CLOTH_CLEAR_FROM` 0.5), with the
  span reaching 0.3 m ahead of the mast along the boom's line (a trunk against the luff), and the mast's
  clearance applied after it.

| Case | before | after the repair (`.sim_output/r3_gybe/r1`) |
|---|---|---|
| gybe 12 stb | 0.132 | 0.098 |
| gybe 12 port | 0.141 | 0.139 (torso through the cloth at 32.47 s) |
| gybe 18 stb | 0.076 | 0.048 |
| gybe 18 port | 0.080 | 0.038 |
| gybe 24 stb | 0.086 | 0.078 |
| gybe 24 port | 0.098 | 0.068 |

No case is worse than before; the 3 cm gate is still not met. On: G1 (the mast carried 17 degrees forward
and back onto the physics' mast), G2 (the whip, the slack sail and the snap), G3 (the hand on the mast, the
catch near the mast at the arriving grip, the foot limit, the mast and late cloth clearances). Off: nothing
of G3 beyond the early cloth clearance. The tack is unchanged.

## Second repair (13:14 to 13:25): test_skinned_sailor's bone jump

The joined suite found `test_manoeuvres_run_without_a_bone_jumping` red in the gybe: `lowerarm_l` (the elbow)
moved 0.112 m in one tick at 7.52 s after the keys (limit 0.094), as the hand on the mast went back to the boom
at the catch. Eased by carrying the mast just under the boom (`GYBE_MAST_HAND_BELOW_BOOM_M` 0.2 to 0.05):
0.089 m. The cloth push now also comes and goes at most 0.8 m/s (`CLOTH_PUSH_RATE_MS`; it did not cause the
jump). Gate (`.sim_output/r3_gybe/r2`): 12 kt 0.102 / 0.115, 18 kt 0.062 / 0.074, 24 kt 0.076 / 0.063
(starboard / port): all under "before", but 18 kt rose from the first repair's 0.048 / 0.038. All five test
files and the check pass.
