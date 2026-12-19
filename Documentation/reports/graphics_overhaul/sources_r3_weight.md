# Sources, round 3 track I (weight)

Every spring of the weight is the picture's own (plan round 3, rule 4): it bends the mast's top,
twists the head and shakes the leech; it never moves the rig's direction, the boom, the hands, the
hips or the feet. Code: `Game/windsurfer/rig_flex.gd` (`weigh()`), called from
`RigVisuals._set_cloth`. Tests: `Game/tests/unit/test_rig_flex.gd`.

| Drawn | Physics field(s) | Formula | Numbers, and where they come from |
|---|---|---|---|
| Masthead whip, fore and aft (x, toward the clew) and across (y, along the sail's normal); adds to the mast's aft bend (`mast_bend_aft_m`, the luff curve 0.85 m) and to its leeward bend (`mast_bend_across_m`) | `sim.rig.foot_velocity`, `sim.rig.angular_velocity` (the hull's yaw and pitch rates; `Game/sim/rig_frame.gd:23, 25`), differenced over `sim.time_s`; the drawn mast's axes (`sim.body.basis` x the mast's own) | masthead velocity v = foot_velocity + angular_velocity x (mast_up x mast_m); a = dv/dt across the mast; x'' = w^2 (-g a - x) - 2 zeta w x'; drawn = cap tanh(x / cap) | g = 5 mm per m/s2 ESTIMATE (cantilever 1.5 kg/m x L^4 / (8 EI), L 3.2 m, EI 3700 N m2; `-graphics-rig/.sim_output/inertia/INVESTIGATION.md` item 1); w = 2 pi x 2 Hz and zeta 0.4, the existing mast spring's ESTIMATES (`MAST_SPRING_HZ`, `MAST_SPRING_DAMPING`); cap 0.25 m ESTIMATE (soft) |
| Head's extra twist (shake), added to `twist_head_rad` | `sim.sail.lift_n` (its rate over the lift), the masthead's across acceleration above plus the whip's own | y'' = w^2 (k_L (dL/dt)/L - k_a side a_across - y) - 2 zeta w y'; no kick while the battens flip or the sail is held soft (`battens_flipping()`, `_soft`); drawn = cap tanh(y / cap) | 3 Hz, zeta 0.3 ESTIMATES (investigation item 2); k_L 0.6 deg per 1/s and k_a 0.2 deg per m/s2 LOOK NUMBERS; lift floor 150 N; cap 6 deg |
| Leech tremble after a shake, lent to `leech_slack` (max of the two; the tremble's phase is today's Strouhal one) | the head's shake above | e = max(0.6 min(abs(y) / 4 deg, 1), e exp(-dt / 0.1 s)) | LOOK NUMBERS: full at 4 deg, at most 0.6, fades with 0.1 s (dies in about 0.3 s, the brief's) |

Common to all: snapped to rest after a gap of 0.5 s or more, the clock going back, or a fall
(`SailorState.FALLEN`); below 0.1 mm / 0.01 deg exactly at rest; stepped once per 1/60 s (more
steps for longer gaps); the same on every board (the fields are the sim's; a LAN puppet's sim gets
foot velocity and angular velocity with the snapshot, not checked here). `--weight=0` after `--`
draws the rig without it (before-and-after pictures).
