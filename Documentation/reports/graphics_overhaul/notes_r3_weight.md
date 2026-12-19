# Notes, round 3 track I (weight), 19 December 2026

Branch `graphics/r3-weight` in `WindsurfingMMZB-graphics-sail`. Brief: `briefs/r3_I.md`. Mappings:
`sources_r3_weight.md`.

## Done

- **I1 the mast's whip** and **I2 the head's shake and the leech's tremble**: `RigFlex.weigh()`
  (`Game/windsurfer/rig_flex.gd`), called from `RigVisuals._set_cloth`. Tests:
  `Game/tests/unit/test_rig_flex.gd` (9 tests): still sailing exactly zero; a push lags and springs
  back, settled in 0.6 s; 1, 2 and 8 tick gaps; a gap over 0.5 s and a fall snap to rest; a lift dip
  shakes the head and settles, no kick while flipping; the leech's tremble dies in 0.3 s; the
  sail's and the mast's frames and the hands' place on the boom unchanged; a real reach over the
  default waves at 18 kt (both tacks) and 24 kt leaves rest; the cost under 0.05 ms for 21 boards.
- Ranges (the test's headless reach, beginner's keys, 8 to 22 s; SD, least, most):
  - 18 kt starboard: whip aft 2.5 cm (-6.6..6.4), across 0.8 cm (-2.1..2.1), head 0.6 deg (-2.1..1.9), leech tremble up to 0.34
  - 18 kt port: whip aft 1.7 cm (-4.7..5.2), across 0.6 cm, head 0.55 deg (-1.5..2.0)
  - 24 kt starboard: whip aft 5.0 cm (-15..14), across 2.7 cm (-7.7..9.8), head 1.4 deg (-4.2..4.3), leech tremble up to 0.6
- Cost: weigh() 2.1 to 2.5 us per board per tick timed alone in a loop with 6 other Godot runs on
  the PC: 0.045 to 0.053 ms for 21 boards (the test's limit 0.05 passed on the last run).
- `--weight=0` after `--` turns it off, for before-and-after pictures of the same run.

## Choices made (nobody to ask)

- The whip is driven by the masthead's velocity from the physics (foot velocity + the hull's
  turning x the drawn mast's lever), differenced; not by the drawn masthead's own motion, so the
  flip's scripted swing and the rake's throw at the swap give no kick.
- The drawn mast's world axes come from `sim.body.basis * mast.transform.basis` (cheaper than
  `global_transform`; WindsurferNode stands on the body's place).
- The head's shake gains were lowered once (0.8 to 0.6 deg per 1/s of lift rate, 0.3 to 0.2 deg
  per m/s2) after the first run put the 24 kt peaks on the 6 degree cap: "when in doubt, a little
  less".
- One spring step per tick (stable: omega x step 0.31) to keep the cost under the limit.
- `masthead_point()` (the streamer's place) still uses the constant luff curve: it does not follow
  the aft whip (a few cm; outside the lines this track may touch in `rig_visuals.gd`).
- `leech_point()`/`_drawn_twist_rad()` (the load view's tufts) do not add the head's shake.

## Not done

- I3 (the body's follow-through): not started; the lead's wrap-up at 13:12 left no time.
