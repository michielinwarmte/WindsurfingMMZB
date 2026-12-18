# Wave 1, track F: the figure shows the physics' body

Read [COMMON.md](COMMON.md) first. Your tasks are **F1.1, F1.2** in PLAN section 4; their "done
when" columns bind. Take them in that order.

You work on the figure of capsules that is in the game today. Next wave a detailed body is laid on
the same joints, so everything you do goes into the skeleton's solve (`FigureSkeleton`) and nothing
of it is lost.

## Where to look

- The picture: `Game/windsurfer/figure_skeleton.gd` (the header explains `solve()`'s order;
  `_place_pelvis`, `_steady_pelvis`, `_place_legs`, `_place_arms`, `_place_harness`,
  `_place_head`), `figure_feet.gd`, `figure_hands.gd`, `sailor_figure.gd` (the harness lines,
  `_pose_foot`), `windsurfer.gd` (`_copy_state_to_visuals`).
- The physics, read only: `Game/sim/windsurfer_sim.gd`. The fields and their lines are in
  `research/sim_inventory.md` (section 1b): `knee_bend_m`, `leg_sway_m`, `hang_back_m`,
  `one_body_drop_m`, `pulled_in_m`, `rail_press`, `trim_press_m`, `feet_roll_press`,
  `feet_pitch_press`, `harness_tension_n`, `harness_jolt_n`, `hand_force_world`, `leg_force_world`,
  the fall shares, `launch_coupling`, the rider's pitch and roll rates. What each means:
  `Documentation/PHYSICS_SPEC.md`, section 7.5 and where the field is named.
- What was learnt before: `Documentation/reports/sailor/sailor_polish_6nov.md` (what shook and how
  it was steadied; its list of open points).
- The measure of shake: `Game/dev/figure_motion.gd`. **Run it on the untouched code first and keep
  the numbers**; yours must not be worse (the hips' and the head's jump per tick).
- The real thing: `research/docs_and_tools.md`, section 3 (the body's line to the board 53 to 65
  degrees on reaches; at one moment of video 08 the knee 129, the hip 102, the trunk 20 degrees
  back; over chop the legs work 1.6 to 3.0 cm and the body follows 0.71 of the board's motion; the
  harness carries about 0.94 of the body's weight and the lines are taut), and the notes
  `hands_grip.md`, `feet_straps.md`, `harness.md` in the lead's `research/` folder if they are there.

## The one trap

`hang_back_m`, `one_body_drop_m`, `knee_bend_m` and `pulled_in_m` already move the physics' centre
of mass, and the figure's hips already sit at that centre of mass. **Do not add them on top**: that
would draw the motion twice. They tell you how the body gets to where the hips already are: which
joints bend, and by how much each.

## What to show

- **Legs**: the knees' share by `knee_bend_m` and `leg_sway_m` (which leg takes it), not by the
  hips' height alone. Over chop the knees work and the trunk stays steadier.
- **Hips and trunk**: hanging back and low from the boom, or pulled in toward the sail with the
  trunk more upright and the arms bent (`hang_back_m`, `one_body_drop_m`, `pulled_in_m`).
- **Feet**: the ankle's roll and the heel-or-toes press from `rail_press`, `feet_roll_press`,
  `feet_pitch_press` and `trim_press_m`; the weight on the front or the back foot. Give the
  skeleton plain outputs for each foot's roll, pitch and toe bend: the capsule figure's feet can
  tilt by them now, and next wave's body bends its toes by them.
- **Arms**: long and easy when the harness carries the load, working when the hands carry it
  (`hand_force_world` against `harness_tension_n`); the elbows' direction.
- **Harness lines** (yours: `sailor_figure.gd` draws them): straight under tension, a hanging curve
  when slack, a visible twitch on `harness_jolt_n`.
- **Near-falls (F1.2)**: as `lee_fall_share`, `windward_fall_share` and `tipping_share` rise toward
  1 the body counters with trunk, head, arms and knees, modestly, and comes back smoothly.
- **In the air (F1.2)**: `launch_coupling` and the rider's rates: the legs tuck and take the landing.

## Rules that matter most here

- Ease in the simulation's time; stay sane after a gap of 1, 2 or 8 ticks (rule 4). Read only
  fields that reach a LAN puppet: check each one against `Game/net/board_snapshot.gd`.
- A test per field, on both tacks: it moves the right joint the right way (extend
  `Game/tests/unit/test_sailor_figure.gd` or add `test_figure_physics_body.gd`). The existing
  tests stay green.
- Rule 12's run: a headless run of real sailing (a reach in gusts at 12, 18 and 24 kt, chop, a
  tack, a gybe) that logs the range of every new drawn quantity: extend `figure_motion.gd` or add a
  script next to it. Put the table in your notes.
- You are the only track that may edit `windsurfer.gd`; keep the edits to wiring.

## For next wave's body

Write in `notes_figure.md` the exact list of what the skeleton gives a skinned body: every joint's
place, the bases (pelvis, chest, head), each foot's direction, roll, pitch and toe bend, each
hand's place, what it holds and how open it is, the hook and the lines' ends. Add the ones that
are missing as plain fields now.

## Pictures

Contact sheets at 12, 18 and 24 kt (`Game/dev/figure_view.gd`; its options are in its header), a
sequence over chop, a near-fall, a jump: before and after.
