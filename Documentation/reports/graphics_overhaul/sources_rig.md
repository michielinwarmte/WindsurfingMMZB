# Track R (the rig): what is drawn, from which physics field, by which formula, from which source

One row per mapping (PLAN.md, rules 2 and 14). An estimate is labelled "estimate"; a number that only
tunes the look is labelled "look".

| What is drawn | Physics field(s) | Formula | Where the numbers come from |
|---|---|---|---|
| Head twist, strip sail on | `SailModel.strip_top_twist_rad`, the switch from `SailModel._strip_on` (travels to a LAN puppet) | head = top batten's twist x head share; drawn as it is (it already lags) | The strip sail itself (PHYSICS_SPEC 2.18, `SailStrips`) |
| Head twist, strip sail off (the game's default) | `SailModel.aws_ms`, `alpha_rad`; `WindsurferSim.air_density_kg_m3` | top = `SailTwistTable` at (speed with the pressure x mean chord / 1.6131 m, abs(alpha)); eased by `1 - exp(-dt / 0.2 s)`; head = top x head share; at most 40 degrees (guard) | The table is the strip sail's own steady answer (`SailStrips.steady()`, rig-back 18 degrees), made by `Game/dev/make_sail_twist_table.gd`; the lag is `SailConfig.strip_twist_lag_s` (0.2 s, itself an estimate in the physics); the chord scaling follows `SailStrips.build()` (moment ~ pressure x area x chord, stiffness ~ area) and is checked on the 6.5 within 1 degree (test) |
| Twist's shape up the sail | `SailConfig.strip_twist_start` (0.31), `strip_twist_top` (0.97) | each batten line (a row of constant v, the share of the drawn luff from the tack) turns about the mast by head x max(v - 0.31, 0) / 0.69; head share = 0.69 / 0.66 = 1.045 | The strip sail's straight-line shape (video 07 at six heights, `sail_strips/PLAN.md` 11 December 2026); shares converted share to share, the strips' tack-to-head line onto the drawn luff; the boom's v is 0.26, so the boom-level chord and the foot never turn |
| Check against video 07 | | the drawn twist at 57 % of the luff above the boom over the boom's: share 0.54 of the head's | Video 07: 15 degrees off the centreline just above the boom, 25 at 57 % of the luff (+10), head about 20 (16 to 26). Drawn on the 18 kt reach (q 94 to 145 Pa): head 18.7 degrees (middle), +10.1 at 57 % |

Numbers in real sailing (`Game/dev/rig_ranges.gd`, 18 December 2026): see `notes_rig.md`.
