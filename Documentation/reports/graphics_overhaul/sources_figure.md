# Sources of track F's mappings (the sailor figure)

One row per mapping: what is drawn, the physics field, the formula, where its numbers come from. An
estimate says so. Code: `Game/windsurfer/figure_body_cues.gd` (the fields read and eased) and
`Game/windsurfer/figure_skeleton.gd` (the joints). Every field is a plain number or vector of
`WindsurferSim` or its telemetry, so it reaches a LAN puppet (`BoardSnapshot` copies every script
variable of those parts). Ranges in real sailing: `notes_figure.md`, the range table.

| Drawn | Physics field | Formula | Numbers from |
|---|---|---|---|
| The hips sink on the knees' give, hiked out too | `knee_bend_m` (`windsurfer_sim.gd:170`) | Hips start at the posture without the give (`com.y - 0.06 + give`), no lower than 0.65 m above the deck; the give is then taken off in the vertical. Unhooked/standing this equals the old `com - 0.06`; hiked out (the minimum height holds) the give now reaches the hips. The upper-body reach may grow by the sink, up to 0.98 of the torso and arms' reach | Physics' own give, clamped to ±0.25 m (`SailorConfig.leg_travel_m`); 0.98: estimate |
| The hips lower with the one-body drop | `one_body_drop_m` (`:139`) | The minimum height is lowered by `0.5 x drop` | 0.5: estimate (a body of fixed size low under the boom cannot reach it) |
| The arms long or bent | `lean` (hike, as before), `hand_force_world`, `harness_tension_n`, `hang_back_m`, `pulled_in_m` | `arm_extension = hike x (1 - 0.35 x arms_work x (1 - 0.5 x hang_back_share)) x (1 - pulled_in_share) x (1 - 0.5 x brace_windward)`, at least `brace_lee x hike`; the shoulders stay `lerp(0.71, 0.97, arm_extension)` of the arm's reach from the hands | 0.71 / 0.97: the figure's old standing / hiked reach (elbow about 90 / 28 degrees); boards.co.uk "Speed and control" (arms nearly straight in the harness); 0.35, 0.5: estimates |
| Who carries the pull | `hand_force_world`, `harness_tension_n`, `sailor.position`, `hand_grip_body` | `arms = hand_force_world - T x line_dir` (line from the centre of mass to the grip, as `_apply_rig_forces` fits it) when the figure is hooked, all of `hand_force_world` when not; `arms_work = (arms - 40 N) / (300 N - 40 N)` | 300 N: estimate (video 07's harness carries 780 N, `research/docs_and_tools.md` section 3; a person holds about a third steadily with bent arms) |
| The elbows down or out | `arms_work`, `tipping_share` | Pole = down + outward x `lerp(0.45, 1.2, max(arms_work, brace_tip))` | Estimates (was a fixed 0.6) |
| Each foot's pitch, roll and toe bend | `rail_press`, `feet_roll_press` (+ the leeward rail is the toes) | `toes_press = rail_press x leeward + feet_roll_press`; tilt = `toes_press x 10 deg` (toes) or `x 6 deg` (heels), times `lerp(0.6, 1.4, weight)`, at most 14 deg; a turn about the board's fore-aft axis, seen in the foot's axes as pitch and roll; about the ball (toes) or the heel; the ankle rises with it; toe bend = the heel lift | Estimates; `research/feet_straps.md` (no angles found) |
| The weight on each foot | `Telemetry.back_foot_share` (from `feet_body`, moved by `trim_press_m` and `feet_pitch_press`) | In the straps `back = back_foot_share`, half each elsewhere, a stepping foot none | Physics |
| Harness lines | `harness_tension_n`, `harness_jolt_n` | Hooked: straight from the boom to the hook; sag `0.025 m x (1 - smoothstep(150, 400 N, T))`; unhooked: a 0.76 m loop hangs from the boom (pendulum, damping 0.25); twitch `0.02 m x jolt x sin(9 Hz)`, decay 0.15 s, from `harness_jolt_n / 300 N` or the eased tension rising faster than 1500 to 4000 N/s | Loop 0.61-0.91 m: `research/harness.md` (surf-magazin.de); the rest estimates. `harness_jolt_n` is always 0 in the game (the rope is off: `harness_line_stiffness_n_m = 0`), hence the tension's rate |
| Near a catapult | `lee_fall_share` | `brace_lee = smoothstep(0.5, 1, share)` (up at 12, down at 7 rad/s): the hips sink 0.08 m toward the feet, the arms stay long, the head back 12 deg | Estimates |
| Near a fall back | `windward_fall_share` | `brace_windward`: sink 0.08 m, arms pull in (x0.5), head forward 12 deg | Estimates |
| Tipped off the feet | `tipping_share` | `brace_tip`: sink 0.08 m, elbows out | Estimates |
| The tuck in the air | `launch_coupling` | The time the coupling stays above 0.7; tuck `smoothstep(0.2, 0.5 s, time) x 0.15 m` toward the feet | Estimates; video 01's jump (2.35 s in the air) by eye; a chop skip is about 0.1 s |
| The hands open or closed | `FigureHands` holds | 1 free or regripping, 0 holding, eased at 20 rad/s | For the detailed body |

## Wave 3: the feet in the straps and the seated stance (19 December 2026)

Code: `Game/windsurfer/figure_straps.gd` (the board's straps, read from its model) and
`figure_skeleton.gd` (`strap_foot`, `_tilt_foot`, `_seated_hips`, `_seated_neck`, `_place_torso`,
`_keep_front_leg_long`, `_back_into_reach`). Nothing new is read from the physics; the hips' direction
out from the boom still comes from the physics' centre of mass (the lean and the hang-back).

| Drawn | From | Formula | Numbers from |
|---|---|---|---|
| Where each strap is | the board's `Footstraps` mesh (track R's builders), `BoardConfig` as a fallback | Per strap: the middle (mean of its points), the pad under it (the arch's top less 0.078 m), the strap's line (the long axis of its points seen from above), the foot square to it toward the board's middle | `build_rig_models.py`: `STRAP_HEIGHT` 0.065 + padding 0.013, `STRAPS` angles 10 / 18 deg, `PAD_THICK`; checked on `board.glb` (pad 5.1 / 1.2 cm, the screw plugs' tops) |
| Each foot under its strap | `in_straps` (the stance, as before), the strap | Ankle on the pad, 0.110 m (bare) / 0.120 m (shoes) behind the strap's middle along the foot, scaled by the foot's length; the front foot turned 15 deg further toward the bow | 0.110 m: track B's `kit.strap.middle_from_ankle_m` (2 cm behind the ball, the strap's front edge at the toes' base); shoes 1 cm less deep: `kit.strap.foot_top_behind_ball_m` (the shoe's instep 1 cm higher, the board's strap not bigger); 15 deg: estimate between the strap's 10 deg and the research's 30 to 45 ("toward travel", `research/feet_straps.md`); 60 to 70 % of the foot in: `research/stance_from_videos.md` |
| The sole tilted down to the rail | in the strap, not stepping | Heel down about the ball of the foot: front 19 deg, back 10 deg, eased at 15 rad/s; the toes curl onto the pad by the same | The default board's deck falls 5 cm from under the front ball to the rail's edge 12 cm out (22 deg), 2 cm over 11 cm at the back (10 deg), read off `board.glb`; video 07 shows 20 to 30 deg (low confidence) |
| The seated stance (hanging in the harness: `seat` = the hike) | the hands on the boom, the centre of mass (direction only), `arms_work` | The shoulders a comfortable arm's reach (`lerp(0.71, 0.97, arm_extension)` x arm) from the hands' middle, 0.245 m below them, out from the boom toward the centre of mass; the hips 1 trunk below the shoulders, leaning back `lerp(22, 10 deg, arms_work)`, lowered by the knees' give and half the drop; the trunk then aims from wherever the hips end up to that shoulder place | Videos (`research/stance_from_videos.md`): trunk 20 to 27 deg light, 5 to 15 full; hands 0.03 to 0.49 of a trunk above the shoulders, here the top (0.245 m) because the game's boom is 0.2 m high (FQ9) |
| The legs in the seated stance | the straps' ankles | Front leg at most 0.991, back at most 0.961 of the leg's length from hip to ankle; the front leg pushed out to at least 0.97 (less the sink); the legs' reach corrects the hips level when seated (keeping their height) | Videos: front knee 154 to 173 (165 typical), back 130 to 155 (148) |


Code: `Game/windsurfer/skinned_sailor.gd` (the bones on the skeleton's joints), `sailor_kit.gd` (the
outfit). Nothing new is read from the physics: the bones follow `FigureSkeleton`, whose fields are
above; the outfit follows the spot.

| Drawn | From | Formula | Numbers from |
|---|---|---|---|
| Every bone of track B's body | `FigureSkeleton` joints and bases | Limbs aimed joint to joint; upper arm and thigh carried by the chest's and the pelvis's turn and swung by the shortest turn; forearm and shin on the elbow's and the knee's hinge (axis = the lower bone's own x axis at rest, the way the limb bends); twist bones half the roll between their limb bone and the next; spine bones on `spine_point(t)` turned by `spine_basis` with their rest offset; clavicles on the chest; neck between chest and head; head on `head_basis` | `SKELETON.md` sections 3 and 6 (track B); the twist share 0.5 is theirs |
| The hand round the boom | `FigureSkeleton.wrists`, `hands`, `grips` (holds, boom and mast direction, `along_m`), `front_side()` | The hand turned on the wrist so the grip's tube centre lies on the line from the wrist to the skeleton's hand point and the tube's axis along what it holds, the thumb toward the other hand (overhand, palms down); the mast: thumb up; free: thumb toward the other side; turned to a new hold at 20 rad/s | `sailor_bones.json` `hand_poses.<side>.tube_centre` / `tube_axis` (track B, B2.2); overhand both hands: `research/hands_grip.md`; 20 rad/s: estimate |
| The skeleton's hand length | the model's grip | `FigureSkeleton.hand_m` = the wrist-to-tube distance (0.106 m at 1.75 m) when the detailed body draws it; 0.061 m (`HAND_RATIO`) for the capsules | Track B (SKELETON.md, wave 2 note 2) |
| The fingers | `FigureSkeleton.hand_open` | Each finger bone's local rotation `grip.slerp(open, hand_open)` | `sailor_bones.json` `hand_poses` (track B) |
| The toes | `FigureSkeleton.toe_bend_rad` | `flat.slerp(lifted, bend / 30 deg)` (up) or `flat.slerp(pressed, bend / -18 deg)` | `sailor_bones.json` `foot_poses` and `toe_angles_deg` (track B) |
| The harness lines' end | the model's hook | `FigureSkeleton.hook_offset` = `kit.hook.mouth` in the pelvis's axes (3.9 cm in front of the capsule figure's hook, which lies inside this body's belly) | `sailor_bones.json` `kit.hook.mouth` (track B) |
| The bones between ticks | the last two solved poses | Each bone's local rotation slerped and position lerped by `(ticks since the pose + Engine.get_physics_interpolation_fraction()) / ticks between the last two poses`; 1 without interpolation or when the board had no tick for over a physics frame | Godot's physics interpolation draws nodes the same way; bone poses are not nodes |
