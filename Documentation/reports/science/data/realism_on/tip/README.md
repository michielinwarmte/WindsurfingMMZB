# A stopped board tipped nose up (NEXT_PLAN.md step 3e, 14 December 2026)

Why the AI's start falls happen: the board stands up on its tail at a near standstill. PROGRESS_OTHER_PC.md step 9, 3e.

| File | What |
|---|---|
| `start_falls_pitch_before.txt` | The start suites' falls by the highest pitch in the 2 s before (`tools/fall_pitch_before.py`) |
| `tip_on.txt`, `tip_off.txt` | `tools/pitch_tip.gd` on physics/realism-on (f65fc7f) and on the old physics' frozen copy (`.sim_output/otherpc/off_copy`): the default gear and the 122 l slalom board, 0 and 16 kt, tipped 10, 20 and 30 degrees; the pitch each second for 20 s |
| `tip2_on.txt` | The same with the rig held at its pitch in the world (`rig_pitch_follow_s` 1e6), and with the rider held half-way (`stance` -0.5) and all the way (-1.0) to the mast |
| `moments_on.txt` | `tools/pitch_moments.gd`: the hull's pitch torque by part (buoyancy, hull, fin, air, rig at the mast foot, windage, legs, the attachment), averaged each second, + nose up |
| `replay_r0008.txt` | The phase S3 race with the traced fall (onS3_131 r0008) replayed with the switch at 1 and 0 |
| `tip3c_dev.txt` | `tools/pitch_tip_variants.gd` with the switch `SailorConfig.rig_pitch_with_deck` at 1 (as before), 0 and 0.5, the rig placed on the tipped board at once |

Run from the repo root: `"$GODOT" --headless --no-header --path Game -s <absolute path of the tool>`.
