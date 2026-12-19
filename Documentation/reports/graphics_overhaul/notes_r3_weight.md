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

## The look (sequences opened)

`pictures/r3_weight/sheet_{18,24}_{side,astern}.jpg`: the game itself (`main.tscn`, autopilot,
default waves, gusts off), 40 frames at 0.05 s from 10 s, each pair before (`--weight=0`) and after
in the same run; `zoom_24_side.jpg` the masthead at 3x with the difference. Frames and scripts:
`.sim_output/r3_weight/` (`capture.sh`, `sheet.py`, `diff.py`, `seq/`).

- At sheet scale before and after cannot be told apart, at 18 or 24 kt, from the side or astern.
- Zoomed, the masthead and the upper leech differ by 1 to 2 pixels (960 x 540, the rig about
  230 px tall): a whip of a few cm, as the ranges say. No drift, no rubber, no jump.
- Honest word: at the player's camera a player will **not** see it at 18 kt; at 24 kt over these
  smooth default waves hardly, at most a flick of the masthead on the larger peaks (the headless
  beginner's-keys reach reached 14 to 15 cm there). The numbers are the investigation's physical
  estimate; `WHIP_M_PER_MS2` (and the shake's two look numbers) scale it if the reviewer and Max
  want more. Not raised here: no time left to look at a raised one, and the brief says when in
  doubt, less.

## Not done

- I3 (the body's follow-through): not started. The lead's wrap-up (report by 13:12) left about
  15 minutes; the simplest dip of the trunk that keeps the hands on the boom needs the arms solved
  again after the dip (`_place_arms` keeps elbow state and swing limits, inside track G's part of
  `figure_skeleton.gd`), which could not be built, tested and looked at in that time.

## Add-on: strength 1, 2, 3 on the roughest water (lead's ask, 12:53)

`--weight=<x>` (dev views only; the game stays at 1) now scales the whip's and the shake's drive;
the caps (0.25 m, 6 deg) stay. Tools: `tools/graphics/r3_weight/` (`capture_strength.sh`,
`sheet_strength.py`, `strength_ranges.gd`, the strong-chop settings).

Headless reach, strong chop preset, gusts, beginner's keys, 8 to 30 s (whip = the masthead's
total, aft and across):

| | strength 1 | 2 | 3 |
|---|---|---|---|
| 24 kt whip SD / 99 % / most, m | 0.038 / 0.16 / 0.19 | 0.063 / 0.26 / 0.29 | 0.077 / 0.31 / 0.33 |
| 30 kt whip SD / 99 % / most, m | 0.037 / 0.15 / 0.18 | 0.065 / 0.25 / 0.28 | 0.082 / 0.31 / 0.32 |
| head shake 99 % / most, deg (24 kt) | 4.0 / 5.0 | 5.5 / 5.8 | 5.8 / 5.8 |

Sheets (`pictures/r3_weight/strength_*`): from the player's camera and from the side, strength 1,
2 and 3 look the same at sheet scale; zoomed at the masthead at the player's camera, 3 differs
from 1 by 2 to 4 px. From astern the fore-and-aft whip lies along the line of sight, so only the
sideways part and the head's twist can show there. The soft caps saturate from strength 2, so
strength alone cannot make it visible: the caps would have to rise too. Nothing looked like
rubber or kept ringing at 3.
