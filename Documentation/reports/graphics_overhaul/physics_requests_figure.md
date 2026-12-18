# Physics requests from track F (the sailor figure)

What the physics would need to offer for a better picture of the sailor. Nothing here was changed in
`Game/sim/`; the figure draws the best it can from what exists (graphics overhaul, rule 1). Wave 1,
18 December 2026.

| # | Wish | Why the picture needs it | What the figure does meanwhile |
|---|---|---|---|
| FQ1 | `leg_sway_m` filled (the body's sway across the legs) | The brief asks "which leg takes the knee give"; the field exists (`windsurfer_sim.gd:171`) but is set to 0 everywhere (`:955`, `:1008`, `:2291`). In the rule-12 run it never left 0 | The knees share the give by the figure's own geometry: the hips over the weighted foot (the centre of mass moves aft with the trim press) bend the back knee more |
| FQ2 | Per-foot press: the share of the weight and of the roll moment on each foot | The physics pools both feet in one pressure point (`feet_body`, `feet_roll_press`, `feet_pitch_press`); the figure splits it from `Telemetry.back_foot_share` | `foot_weight` from `back_foot_share` in the straps, half each elsewhere; the toes-and-heels tilt the same on both feet, scaled by that weight |
| FQ3 | The rider's own pitch and roll rates in the air with the switches on (`launch_shares_momentum`, `launch_holds_roll`) | Both are off in the game (`sailor_config.gd:529`, `:539`), so `rider_pitch_rate_rads` and `rider_roll_rate_rads` are always 0; the figure cannot show the body turning against the board in a jump | The legs tuck by `launch_coupling` alone (which is on) |
| FQ4 | A harness "hooked" state | The physics lets the line carry the pull whenever its direction allows (`_apply_rig_forces`): there is no hooked or unhooked, so the figure decides by the tension with a gap (250 / 150 N) and the lean | As before; the arms carry the whole pull in the picture when the figure is not hooked |
| FQ5 | The arms' own force (the part of `hand_force_world` the harness does not carry) as a field | The figure recomputes it from `hand_force_world`, `harness_tension_n` and the line from the centre of mass to the grip, as the physics does | `FigureBodyCues._read_loads` |
| FQ7 | The harness line's jolt with the rope on | `harness_jolt_n` is always 0 in the game: `harness_line_stiffness_n_m = 0` in `sailor_default.tres` turns the rope off (`_pull_the_harness_line`) | The line twitches on the eased tension rising faster than 1500 N/s (4 to 7 % of the ticks at 24 kt); `harness_jolt_n` is read too, so it shows when the rope is switched on |
| FQ8 | Near-fall shares that rise before a real fall | In the reaches run, `lee_fall_share` stayed below 0.31 and `windward_fall_share` below 0.13, so the body's counter (from 0.5) shows only just before a fall or when forced | Unchanged; the counter is tested with forced shares |
| FQ6 | The centre of mass's 30 Hz alternation at 24 kt (`sailor_polish_6nov.md`, section 8: ±4 to 5 cm a tick in `knee_bend_m`) | The figure filters it with the hips' spring (2 Hz) | Unchanged; the knees' give now also reaches the hips hiked out, through the same spring |
