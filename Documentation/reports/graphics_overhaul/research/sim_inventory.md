# What the physics computes and what the picture draws (inventory of 18 December 2026, main c573829)

An agent's report, kept as it was written. Read-only research; nothing here is a decision.

All paths are under `C:/Users/Max de Dikke/source/WindsurfingMMZB-merge-18dec/Game/` (written `G/`). I only read files. I did not run the game.

Four findings change the plan:
1. **Strip sail is OFF in the shipped game.** `SailConfig.strip_sail` defaults to false (`G/sim/config/sail_config.gd:232`). No `.tres` and no game script sets it. Only `dev/` benches and `tests/` do. So all per-strip data below (stall, twist, load centre) is zero or unused when you sail.
2. **Mast bend, sail twist and camber are not in the sim, and the visuals fake them.**
   - The visuals use hard-coded constants plus `sail.lift_n`.
   - The sim's only twist is a scalar lift reduction, `SailModel.twist_share` (`sail_model.gd:77`). It is not drawn.
3. **Fin bend is in the sim and is drawn**, but only as one number (the tip deflection).
4. **Not in the sim:** mast bend or flex, downhaul or outhaul trim, sail pumping, a separate leech-tension variable, per-hand or per-foot press, uphaul. `SimControls` has no downhaul, outhaul or pump input. Pumping only exists in `dev/pump_bench.gd`.

Paths in the tables are relative to `G/`; `ws_sim` = `sim/windsurfer_sim.gd`. "State" means it changes every substep. "Config" means a fixed `.tres` number.

## PART 1 - what the physics knows

### 1a. SAIL / RIG (`sim/sail_model.gd` = `sm`, `sim/sail_strips.gd` = `ss`)

| Item | Field and where | Unit and meaning | Rate | Shown? Where |
|---|---|---|---|---|
| Sheet angle | `sm.sheet_angle_rad` :59; `sail_angle_rad()` :335; `boom_direction_local` :71 | rad / unit vector, boom from mast, board axes | state | Yes: boom direction via `windsurfer.gd:379` then `DrawnRig` (spring, flip swing) |
| Sail side | `sm.sail_side` :53 | +1 boom to starboard, -1 to port | state, flips | Yes: belly side `rig_visuals.gd:312`; sailor facing `figure_skeleton.gd:400` |
| Rake (fore/aft) | `sm.rake_rad` :56; control `SimControls.rake` `sim_controls.gd:9` | rad, back = head up | state | Yes: `mast_direction()` :341 via `windsurfer.gd:376` |
| Rig lean to windward | `sm.rig_lean_rad` :58; `ws_sim._rig_lean_now_rad` :89 | rad, mast top toward starboard | state | Yes, via `mast_direction()` :341 and `sim.rig.basis`. The hands follow it |
| Rig frame / mast foot | `RigFrame.basis/position/foot_world/foot_velocity/angular_velocity` `rig_frame.gd:17-25`; `SailConfig.mast_foot_local` `sail_config.gd:26` | rig held in sailor frame, not deck frame | state / config | Yes: pose `windsurfer.gd:375`; foot `rig_visuals.gd:416` |
| Mast bend or flex | not in the sim | | | Fake: `MAST_BEND_AFT_M=0.85`, `MAST_BEND_LEEWARD_M=0.12` `rig_visuals.gd:85-86`. Leeward part scales with `lift_n/1200` (:318, :540) |
| Sail twist, rigid sail | `sm.twist_share` :77 = `twist_factor(q)` :360; config `twist_pressure_pa` etc. `sail_config.gd:128-181` | share of lift kept, 1 to about 0 | state | NO. The drawn twist is separate: `lerp(8, 16 deg, lift_n/1200)` `rig_visuals.gd:75-78, 318-319` |
| Sail twist, strips | `ss.top_twist_rad` :70; `sm.strip_top_twist_rad` :79; `ss.shape/shape_rise` :48-49 | rad at top batten, spring with lag | state, 0 when strips off | NO (grep finds no reader outside sim) |
| Strip sections | `ss.count` :30, `eta, chord, width, along_m` :38-41; `NODES=6` :28; config `strip_count` `sail_config.gd:236` (12), per-node tables :273-279 | up to 48 strips up the luff | config | NO |
| Strip angle of attack | `ss.angle_geo` :77 (rad); `v_perp` :76; `tan_sweep` :78 | per strip, wind square to mast | state | NO |
| Strip circulation and stall | `ss.gamma` :68; `ss.attached` :69 (1 attached to 0 stalled); `zero, stall, stall_width` :42-44 | per strip | state | NO |
| Strip force | `ss.along_wind_n`, `across_wind_n` :79-80; `opening_moment_nm` :81 | N per strip | state | NO |
| Strip load centre (chord) | `ss.load_centre` :86 | share of chord from luff | state | NO |
| Camber / draft | `SailConfig.camber` `sail_config.gd:44` (0.07); `strip_camber_moment` :329 | fixed number; per-strip moment in strips | config | Yes: `rig_visuals.gd:321` = `camber*(1-0.6*flutter)`, shader `camber` instance uniform `sail_cloth.gdshaderinc:28`. Fixed, not load-driven |
| Leech tension / looseness | no own variable. Closest: `twist_share`, `ss.top_twist_rad`, `strip_twist_*` `sail_config.gd:348-357` | | | NO (see twist) |
| Luffing | `sm.is_luffing` :72; `alpha_rad` :60; `cl, cd` :61-62; `Telemetry.is_luffing` :54 | bool | state | Partly: flutter is drawn from `cl, cd` load, not from `is_luffing` (`rig_visuals.gd:373-389`); shader flutter `sail_cloth.gdshaderinc:32-34`; flap Hz `0.3*aws_ms` :316 |
| Back-winded | `sm.is_backwinded` :74 | wind on lee face, sail inverted | state | Yes: belly flips `rig_visuals.gd:312, 360` |
| Pumping | not in the sim | | | |
| Downhaul / outhaul | not in the sim | | | the 0.85 m "downhaul curve" is a visual constant |
| "Give-back near the peak" | `twist_peak_*`, `twist_ce_drop` `sail_config.gd:142-181` | a lift-curve tweak, not a shape | config | NO |
| Centre of effort | `sm.ce_local` :68, `ce_world` :69; `ce_height_table_*` `sail_config.gd:199-200` (moves with angle of attack) | m | state | Debug arrows only: `effects.gd:461` |
| Force vectors | `sm.force_world` :65, `lift_n` :63, `drag_n` :64, `drive_n` :66, `side_force_n` :67, `torque_body` :85 | N | state | Debug arrows (F3) `effects.gd:461`. `lift_n` drives twist and bend pull (:318) |
| Apparent wind | `sm.apparent_wind_world` :80, `aws_ms` :81, `awa_rad` :82, `true_wind_at_ce_world` :83 | | state | `aws_ms` sets flap rate and flutter (`rig_visuals.gd:316, 374`); AWA/AWS drive the telltale `effects.gd:438` |

### 1b. SAILOR (`ws_sim` unless noted)

| Item | Field and where | Unit and meaning | Rate | Shown? Where |
|---|---|---|---|---|
| Centre of mass | `sailor.position` `sailor_body.gd:10`; `posture_target_body` :163; `mass_model.sailor_position_body` `mass_model.gd:54` | m | state | Yes: hips follow it `figure_skeleton.gd:320, 339` |
| Stance (fore/aft, tack step) | `stance` :127 (0 near mast to 1 in straps, below 0 stepping round the mast); `body_stance` :128; `stance_balance_target` :130 | 0..1 | state | Yes: `figure_skeleton.gd:321-323, 437-478` (strap or standing feet; `tack` = stepping round) |
| Lean / hike | `lean` :134 (-1 port to +1 starboard); `rail_press` :146 | | state | `lean` yes: `hike` `figure_skeleton.gd:332`. `rail_press`: NO |
| Hang-back | `hang_back_m` :136; `one_body_drop_m` :139; `pulled_in_m` :218 | m behind feet / body drop / body pulled toward sail | state | NO (only in HUD `ui/hud.gd:678`) |
| Knee bend | `knee_bend_m` :170; `leg_sway_m` :171; leg spring `SailorConfig.leg_natural_frequency_hz=0.8`, `leg_damping_ratio=1.0`, `leg_travel_m=0.25` `sailor_config.gd:304-307` (0.4 Hz was tried and dropped, comment :295-297) | m | state / config | Only implicitly: IK knees between hips (from COM) and feet. The variables are not read (HUD only `ui/hud.gd:678`) |
| Feet position | `feet_body` :165 (one pooled foot point); `mass_model.feet_position_body()` `mass_model.gd:146`; straps `BoardConfig.back/front_strap_from_tail_m, *_out_m` `board_config.gd:98-107` | m, body axes | state / config | Yes, re-derived by the figure: `figure_skeleton.gd:437-478` plus stepping in `figure_feet.gd` |
| Press per foot | `feet_roll_press`/`feet_pitch_press` :158-159; `trim_press_m` :148; `Telemetry.toes_share, back_foot_share, feet_press_reach` `telemetry.gd:208-212` | -1..+1 | state | NO. There is no per-foot press, only these pooled values |
| In or out of straps | not a sim variable; the figure decides | | | Figure's own `in_straps` `figure_skeleton.gd:234, 437-442` from `stance` |
| Feet forces and moments | `leg_force_world` :177; `feet_moment_world` :179; `feet_moment_excess_nm` :207; `feet_pitch_excess_nm` :210; `front_foot_couple_nm` :143; `back_foot_yaw_nm` :418 | N / N m | state | NO |
| Harness hooked / load | `harness_tension_n` :202; `harness_jolt_n` :203; config `_harness_line_m` etc. | N | state | Yes: hooked flag with hysteresis 250/150 N `figure_skeleton.gd:847-855`; lines drawn `sailor_figure.gd:178-180`. Load not shown |
| Hands on boom | `hand_grip_body` :166; `hand_force_world` :175; `hand_moment_body` :199; `SailorConfig.hand_grip_m=0.6` `sailor_config.gd:328` | | state | Position yes (re-derived from the drawn boom `figure_skeleton.gd:495-562`, `figure_hands.gd`). Force NO |
| Arm extension / sheeting | not a variable; IK result (`figure_skeleton.gd:782`) | | | Yes, implicitly |
| Mast-foot load | `mast_foot_force_world` :176 | N | state | NO |
| Windage | `windage_force_world` :178 | N | state | NO |
| Head / look | none in the sim | | | Figure-only (`figure_skeleton.gd:820`, from yaw rate) |
| Fall near-misses | `lee_fall_share`, `windward_fall_share`, `tipping_share` :234-236; `Telemetry` :178-180 | 0..1 | state | NO (balance warning only) |
| Fall | `sailor_state` :87 (SAILING/FALLEN); `fall_side` :115; `fall_kind` :116 ("catapult" / "fell back" / "tipped over"); `fallen_for_s` :117 | | state | Yes: `windsurfer.gd:359-370`, `sailor_figure.gd:203-220`, `rig_visuals.gd:331`, splashes `effects.gd:359-376`. The fall animation is scripted over 0.9 s, not simulated |
| Waterstart | `SailorConfig.waterstart_time_s=4.0` `sailor_config.gd:569`; `waterstart()` :962 | a timer; no uphaul | | Yes: scripted swim, then rise 0.9 s `windsurfer.gd:364-394`, `sailor_figure.gd:57, 224` |
| Manoeuvre phases | not in the sim. They live in `PlayerController.Manoeuvre` (`player_controller.gd:32`); the sim only sees `SimControls.step_forward`, `hold_side`, `boom_across` `sim_controls.gd:20-27` | | | Visuals infer tack, gybe and rig flip from `stance < 0`, boom side change and `DrawnRig.flipping` |
| Airborne coupling | `launch_coupling` :188; `rider_pitch_rate_rads` :192; `rider_roll_rate_rads` :196 | 0..1; rad/s | state | NO |

### 1c. BOARD, FIN, WATER

| Item | Field and where | Unit and meaning | Rate | Shown? Where |
|---|---|---|---|---|
| Pitch, roll, yaw, heave | `sim.body.basis` `sim_rigid_body.gd:45`, `.position` :42; `angular_velocity` :50; `Telemetry.pitch_deg/heel_deg/yaw_rate_dps` `telemetry.gd:16-20` | | state | Yes: node transform `windsurfer.gd:351` |
| Planing | `hull.planing_ratio` `hull_model.gd:135`; `planing_share` :142; `Telemetry.is_planing` :100 | 0..1 | state | Yes (spray amount, wake): `effects.gd:112-127, 237` |
| Wet length | `hull.wetted_length_m` :155; `wetted_aft_m` :156; `planing_beam_m` :157; `buoyancy.wetted_length_m` `buoyancy_model.gd:59` | m | state | Yes: spray root position only `effects.gd:166, 322, 348` |
| Rail engagement | `hull.rail_grip_n` :195; `rail_yaw_nm` :196 | N | state | Only via `heel_deg` (spray share/amount `effects.gd:112-160`) |
| Trim / bounce | `hull.trim_deg` :154; `critical_trim_deg` :150; `bounce_limit_deg` :153; `felt_trim_deg` :151; `felt_bounce_dps` :152 | deg | state | NO |
| Fin load / stall | `fin.is_stalled` `fin_model.gd:94`; `lift_n` :90; `Telemetry.fin_load_share` :72; `fin_slip_deg` :58 | | state | Yes: 14 Hz chatter, `windsurfer.gd:398`, `effects.gd:176`. Extra spray `effects.gd:117` |
| Fin ventilation | `fin.ventilated_share` :106; `ventilating` :107; `vent_inception_deg` :109 | 0..1 | state | NO |
| Fin immersion | `fin.immersed_fraction` :95; `in_water` :96 | | state | NO |
| Fin bend | `fin.bend_tip_m` :101; `bend_tip_rad` :100; `strip_deflection_m`/`strip_theta` :82-83 (20 strips) | m, rad | state | Yes: `rig_visuals.gd:260-263` (shader `fin_bend.gdshader`, only the tip value and the force's sign). Per-strip data unused |
| Tail lift / nose spearing | `buoyancy.bow_immersion_m` :62; `transom_immersion_m` :61; `hull.bow_drag_n` :194 | m / N | state | NO |
| Airtime | `air_lift_n` :186; `air_pitch_nm` :187; `hull.planing_lift_n` :114 | N | state | Only a landing splash, triggered by the jump in water support `splash_trigger.gd`, `effects.gd:337-353` |
| Slamming | `hull.heave_added_mass_kg` :164 | | | Same landing splash |
| Spray source | none stored; recomputed from speed, planing, `heel_deg`, `fin_load_share`, `spray_root_factor` `hull_model.gd:187`, wet length | | | Yes: `effects.gd:303-323` (two rail emitters, tail plume) |
| Wake / bow wave | none stored | | | Yes: `world/effects/wake_trail.gd` via `effects.gd:239`, foam patches `effects.gd:352, 372` |
| Hull-water contact points | `buoyancy.point_depths_m` :52; `sample_points` :39; `hull._depths` :101 (12 strips) | m | state | NO |
| Water under the board | `sim.water.height_at()`, `normal_at()` | | | Used for splash and foam placement `effects.gd:429` |
| Crest spray | none from physics; wind-based | | | Yes: `effects.gd:398-424` (player's board only) |

## PART 2 - what the visuals read

| Where | What it reads | What it shows |
|---|---|---|
| `windsurfer/windsurfer.gd:356-401` (the only copy sim to visuals) | `sim.body`, `sim.rig.basis`, `sim.sail.mast_direction()` and `boom_direction_local`, `sim.time_s`, `sailor_state`, `fall_*`, `fin_load_share`, `fin_stalled` | The board transform, the rig pose, the fall and waterstart timing, the chatter shiver |
| `windsurfer/drawn_rig.gd:62-156` | The mast and boom directions | A critically damped follow (`FOLLOW_OMEGA=22`) with turn-rate limits (`MAST_MAX_RATE_RAD_S=2.5`, `BOOM_MAX_RATE_RAD_S=4`). A scripted 0.35 to 0.9 s boom swing at a flip. It reads no forces |
| `windsurfer/rig_visuals.gd:310-322, 539-551` | `sail.sail_side`, `is_backwinded`, `aws_ms`, `cl`, `cd`, `lift_n`, `config.camber` | Belly side, flutter and flap Hz, constant mast bend, lift-scaled twist, camber. Cloth uniforms in `sail_cloth.gdshaderinc:26-34`, mast in `mast_bend.gdshaderinc:12-13` |
| `rig_visuals.gd:247-263` | `sim.fin.force_world`, `fin.bend_tip_m` | The fin bends every frame, skipped when far away |
| `windsurfer/sailor_figure.gd` and `figure_skeleton.gd:314` | `sim.sailor.position`, `stance`, `lean`, `feet_body.y`, `mass_model.feet_position_body`, `harness_tension_n`, `telemetry.yaw_rate_dps`, the drawn boom and mast | Hips at the COM (clamped to bone reach), IK legs and arms, hike, crouch while carving, hooked harness lines |
| `figure_feet.gd`, `figure_hands.gd`, `ai_hands.gd` | Targets from the skeleton only | Stepping feet (0.3 s step), hand holds (boom or mast, free), hand slide, lets go during a flip |
| `windsurfer/effects.gd` | `Telemetry` speed, planing ratio, heel, `awa_deg`, `aws_kt`, `fin_load_share`, `spray_root_factor`, `wetted_*`, `buoyancy_n`, `planing_lift_n`, `water` height | Spray, plume, wake, landing and fall splash and foam, telltale, wind flag, crest spray, F3 force arrows |
| `world/effects/force_arrows.gd` | `sail.ce_world/force_world`, `fin.cop_world/force_world`, buoyancy, `hull.planing_lift_n`, drag, weight | Debug arrows only |

### PHYSICS COMPUTED BUT NOT SHOWN (or only crudely)

1. **Strip sail** (`SailStrips`): stall per strip (`attached`), strip angle of attack, top-batten twist, per-strip force, load centre. None are drawn, and the model is off in the shipped game.
2. **Sail twist and leech.** `twist_share` and `strip_top_twist_rad` are ignored. The drawn twist is `lerp(8, 16 deg, lift_n/1200)`, a guess.
3. **Mast bend.** There is none in the sim. The drawn bend is a constant 0.85 m aft, plus up to 0.12 m leeward with lift. It does not react to gusts, downhaul or rake.
4. **Camber.** Fixed at `config.camber`, reduced only by flutter. The sim has a per-strip camber moment and a moving centre of effort (`ce_height_table_*`), neither drawn. The sail looks the same at every angle of attack.
5. **Luff and stall.** Flutter comes from `cl, cd` load. It does not come from `is_luffing` or from a per-strip stall.
6. **Sailor loads.** `hand_force_world`, `mast_foot_force_world`, `harness_tension_n` (only hooked or not), `harness_jolt_n`, `leg_force_world`, `feet_moment_*`, `windage_force_world`. None are visible. For example, the arms never strain or lock and the harness lines do not stretch.
7. **Knee flex and body dynamics.** `knee_bend_m`, `leg_sway_m`, `hang_back_m`, `one_body_drop_m`, `pulled_in_m`, `rail_press`, `trim_press_m`, `feet_roll_press`, `feet_pitch_press` are never read. Knees bend only as the IK result of the COM height, so the sim's softer-legs motion is not drawn on purpose.
8. **Per-foot press and strap use.** There is no per-foot data in the sim. The figure invents `in_straps` from `stance`.
9. **Balance warnings.** `lee_fall_share`, `windward_fall_share`, `tipping_share` are not shown as a body reaction.
10. **Board attitude cues.** `trim_deg`, `felt_bounce_dps`, `bounce_limit_deg`, `bow_immersion_m`, `bow_drag_n` (nose spearing) and `rail_grip_n` have no visual. Rail bite shows only as spray amount through `heel_deg`.
11. **Fin.** Ventilation (`ventilated_share`), immersion and the per-strip bend shape are not shown. The bend uses one scalar plus the force's sign.
12. **Airtime.** `air_lift_n`, `launch_coupling` and the rider's own pitch and roll rate are not shown. A jump only gives a landing splash.
13. **Hull wetness.** `wetted_length_m` only moves the spray root. There is no waterline or wet-deck look from `point_depths_m`.
14. **Sail force and CE** are shown only in the F3 debug view.
15. **Manoeuvres** (tack, gybe, rig flip, foot switch) are re-invented in the visuals (`DrawnRig`, `FigureSkeleton`, `FigureFeet`). They are not read from sim phases, because the sim has none (only the `PlayerController.Manoeuvre` enum).
16. **Falls and waterstart** are fixed-time scripted animations: `FALL_DURATION_S=0.9` (`windsurfer.gd:88`), `RISE_S=0.9`. Real physics state is not used after the fall starts. The sail and rig lie on the water as a scripted pose.

## PART 3 - puppet and AI boards (at most 10 lines)

- Every board is the same `WindsurferNode` (`windsurfer/windsurfer.gd`) with the same `RigVisuals` and `SailorFigure`, so a visual script gets the same `sim` fields on all boards.
- `is_puppet` (:68) skips the controls and `sim.step()` (:249, 262, 287). `net/net_boards.gd:_show_puppet` writes `BoardSnapshot.apply(sim)` and interpolates `body.position/basis` between buffered states, then calls `after_step(whole)`.
- `BoardSnapshot` (`net/board_snapshot.gd:24`) copies every script variable of the parts `["", body, sailor, mass_model, buoyancy, hull, fin, sail, rig, telemetry]`, read from `get_property_list()`. That includes private `_x` fields. A new float, bool, int, Vector or Basis field in those parts travels on its own.
- Only strings and the types listed in the snapshot's slot sizes travel (float, int, bool, Vector2/3, Quaternion, Basis, String). **Arrays and objects do not travel.** So the `PackedFloat64Array` strip data (`SailStrips`, `fin.strip_*`) is empty or stale on a puppet. Scalars such as `fin.bend_tip_m`, `sail.strip_top_twist_rad` and `sail.lift_n` do arrive. Wind and water are the puppet's own (clock-synced).
- AI boards on the host send state every 3 ticks and are shown 5 ticks late (`AI_SEND_EVERY`, `AI_SHOW_DELAY_TICKS`). A puppet past 300 m (`FAR_DETAIL_M`) takes a whole state at most every 4 ticks (`FAR_STATE_EVERY`).
- Pose budget (`race/race_runner.gd:_pose_boards` ~:773-796). Near or in view: posed every tick. Seen but far (>`FAR_DETAIL_M` 300 m): every 2nd tick. Out of view and over 50 m (`ALWAYS_POSED_M`): every 8th tick (`OUT_OF_VIEW_POSE_TICKS`). On skipped ticks `after_step(false)` moves only the board's transform and effects (`windsurfer.gd:349-354`); sail, sailor and rig keep their old pose.
- `set_far_away()` (`windsurfer.gd:319`) turns off the rig's `_process`, so the fin's bend is not updated on far or out-of-view boards.
- **What a visual script may rely on:** read only `sim.*` and `sim.telemetry` fields, in `_copy_state_to_visuals`-style code. Never read `controls`, `controller` or `skipper`; for a puppet they are unset. Use `sim.time_s` for time steps, not the frame delta: gaps can be 1, 2 or 8 ticks. The existing code handles it by snapping when the gap is over 0.5 s (`figure_skeleton.gd:358`, `drawn_rig.gd:87`, `rig_visuals.gd:557`). Do not keep per-frame state that needs smooth history on far boards. Effects can be absent (`effects_wanted` false for AI, `wind_flag_wanted` only on the player), and `own_config_copies` may be false on AI boards. Name any new sim field so it lands in the parts listed above, so that LAN boards get it.
- **What differs for the player:** only the player (and LAN players' puppets, shown on every tick) have full effects, the crest spray, and a camera that is never far or out of view. Cost-heavy detail (per-strip sail meshes, extra particles) should be gated by `_far_away` like the fin bend.
