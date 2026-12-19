# Physics requests from track F (the sailor figure)

What the physics would need to offer for a better picture of the sailor. Nothing here was changed in
`Game/sim/`; the figure draws the best it can from what exists (graphics overhaul, rule 1). Wave 1,
18 December 2026.

## FQ9 (wave 3, 19 December 2026): the rig stands too upright, so the boom is too high for a real stance

Measured in the game with `Game/dev/figure_stance.gd` (the open water of the figure's dev view, the
autopilot on a beam reach, 25 s from 15 s on, hooked in with the feet in the straps; the mast as drawn,
in the water's level frame; median and 5 to 95 % of the ticks):

| | 12 kt (12 kt boat speed, not planing hard) | 18 kt (23 kt) | 24 kt (26 to 27 kt) | The videos |
|---|---|---|---|---|
| Rake from the vertical, seen from the side | 10.4 / 9.8 (1 to 15) | **18.4 / 18.6** (17 to 21) | **18.0 / 18.6** (16 to 21) | **33 to 36** (videos 08, 04), 38 to 41 (06) |
| Lean to windward, seen from ahead | 11.1 / 9.9 (3 to 15) | **22.6 / 22.8** (19 to 25) | **22.8 / 21.8** (18 to 27) | about **28** (23 to 29, video 07) |
| Boom above the deck where the hands hold it (m) | 1.37 / 1.39 | **1.13 / 1.13** (1.10 to 1.17) | **1.15 / 1.16** (1.08 to 1.20) | about **0.94** (0.71 to 1.19), see below |

(starboard / port tack; the physics' own `rake` x `max_rake_deg` reads 17.6 / 17.3 at 18 kt and 16.6 /
17.8 at 24 kt, its `rig_lean_deg` 21.6 / 21.7 and 22.0 / 20.8: the drawn mast follows them.)

The boom's height in the videos is not measured directly; it follows from the stance they measure
(`research/stance_from_videos.md`): the hips 0.2 to 0.43 of a leg (0.86 m) above the ankles, the ankles
7.5 cm above the deck, the trunk 5 to 27 degrees back (0.504 m long), the hands 0.03 to 0.49 of a trunk
above the shoulder line (median 0.25): with the medians (0.3 legs, 18 degrees, 0.25) the hands are 0.94 m
above the deck, with the extremes 0.71 to 1.19 m. The game's boom at the hands is about **0.2 m above the
real stance's**, near the top of its outer range.

**The cause is the rake**: the game's rig is raked about 15 to 20 degrees less than the videos'
(`max_rake_deg` is 25 on every sail and the sailor uses about 70 % of it on a reach), and leaned a few
degrees less. With 35 degrees of rake and 28 of lean the boom's root (1.5 m up the mast) would come down
from about 1.32 m to 1.13 m above the deck and the boom would fall more steeply toward the clew where the
hands hold it: about 0.2 to 0.3 m lower at the hands, the chin of a sailor who sits as in the videos.
The reality check (`tools/video/reality_cases.json`, `rig_rake`) has the same gap as a strict case.

**What the figure does meanwhile** (rule 2: the rig is drawn where the physics has it): the hands hold the
boom where it is, between the chin and the nose of a body whose trunk and arms have the videos' shape, so
the hips sit higher than in the videos (about 0.5 of a leg above the ankles instead of 0.2 to 0.43) and
the legs rise more steeply from the feet (the numbers after the stance's rebuild are in
`notes_figure.md`, wave 3: hips 0.46 to 0.49 of a leg above the ankles, the hands 0.56 of a trunk above
the shoulders, the harness lines 2.6 to 2.8 forearms long). Lowering the hips to the videos' would put
the hands above the head again, which the team called laughable.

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
