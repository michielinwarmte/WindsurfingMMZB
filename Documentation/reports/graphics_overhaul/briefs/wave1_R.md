# Wave 1, track R: the sail twists, the mast bends and the leech breathes by the physics

Read [COMMON.md](COMMON.md) first. Your tasks are **R1.1, R1.2, R1.3** in PLAN section 4; their
"done when" columns bind. Take them in that order.

## Where to look

- The picture: `Game/windsurfer/rig_visuals.gd` (`shape_sail()`, `_set_cloth()`, the constants
  `TWIST_*` and `MAST_BEND_*`, `flutter_for*()`, `cloth_value()` for tests),
  `sail_cloth.gdshaderinc` (`bend_sail()`: belly, flutter, the twist about the mast with
  `pow(h, 1.3)`), `mast_bend.gdshaderinc`, `mast.gdshader`.
- The physics, read only: `Game/sim/sail_model.gd` (`twist_factor()`, `twist_share`,
  `strip_top_twist_rad`, `_strip_on`, `alpha_rad`, `aws_ms`, `cl`, `cd`, `is_luffing`),
  `Game/sim/sail_strips.gd` (the twist spring: `top_twist_rad`, its shape from 0.31 to 0.97 of the
  strip length, the 0.2 s lag, and how to ask it for a steady answer),
  `Game/sim/config/sail_config.gd` lines 114 to 180 and 222 to 360: the comments hold the
  measurements.
- The measurements: `Documentation/reports/sail_strips/PLAN.md` (the tunnel's law: twist =
  0.097 x angle of attack x wind speed - 2, in degrees and m/s; "the twist is the leech opening,
  not the mast") and `RESEARCH.md` there (the masthead's movement per pascal of pressure x lift
  coefficient, and its unloaded set); `Documentation/reports/video/` (video 07 from ahead: 15
  degrees just above the boom, 25 at 57 % of the luff, the head about 20 (16 to 26); the mast about
  0.2 m to leeward at 1.8 m above the boom); `tools/video/sail_flex.py` (it measures the game's own
  sail the way the video was measured: use it or its method as the check; it writes next to the
  video, so give it a copy under `.sim_output/`); backlog story E16.S07, task T3
  (`Documentation/backlog/epics/E16-graphics-and-sound.md`); and, if it is there,
  `research/sail_flex_look.md` in the lead's folder (what a sailor expects to see).

## Notes on the design (improve on them where you see better)

- **One function gives the head twist from the sail's state, for both sail models.** Strips on:
  the strip's own `strip_top_twist_rad`. Strips off: the twist the same wind and angle of attack
  give by the same law, for instance a small table made once by a dev script that asks `SailStrips`
  for its steady twist over a grid of apparent wind and angle of attack (the table is the picture's
  data and lives in `Game/windsurfer/`; the script that makes it in `Game/dev/`), eased with the
  0.2 s lag in the simulation's time. A test holds the two ways against each other on the same
  state. Whether the strips are on must come from state that reaches a LAN puppet.
- **The shape up the sail.** The strip model's heights are shares of the tack-to-head line; the
  shader's twist runs from the boom to the head: convert, do not copy the number. Each section
  turns about the mast (the luff stays on the mast, the leech swings off).
- **Max's worry (26 November): more twist must not make the sail look eased.** The boom-level chord
  and the foot do not move. Compare the `drone_front` and `bow` pictures before and after; if the
  sail still reads as eased, say so with the pictures, and draw the lower part smaller than
  measured rather than leave it (write the difference down).
- **The mast to leeward.** The tunnel's law is the mapping; video 07 is the check. A cantilever
  held at the boom (the boom and the sailor hold it there) does not bend as a parabola: derive the
  shape, and bend the tube and the cloth by the same function (the shared include). The 0.85 m
  luff curve is the rigged shape: let it breathe with the load only if a source gives the size;
  otherwise leave it and say so. A short damped spring (a loaded mast and leech swing at a few
  hertz) makes a gust or a landing show; its size is an estimate unless you find a number.
- **The loose leech.** A slack measure per height: slack when the top is twisted off or the sail
  is unloaded. Drawn as a small tremble of the upper leech between the battens (centimetres, by
  the Strouhal rule the flutter already uses), nothing on a loaded steady panel. The head falling
  away in a gust and coming back comes from R1.1's lag.
- **Per-instance shader values are limited in number** (look the limit up); the cloth uses five
  and the mast two. Pack values into vectors if you run out.
- **Rule 11**: shader only; all 36 brand sails must gain the same. Run `test_gear_models` too.
- **Tests**: `Game/tests/unit/test_rig_visuals.gd`, numbers through `cloth_value()`: both tacks,
  strips on and off, and a puppet (a simulation that is not stepped, with only the travelled fields
  set, draws the same twist).
- **Rule 12's run**: `Game/dev/rig_ranges.gd`, headless: a reach in gusts at 12, 18 and 24 kt, a
  tack and a gybe (take `Game/dev/run_reach.gd` or `run_matrix.gd` as the pattern); it prints the
  least, the middle and the most of the head twist, the mast's bend, the leech's slack and the
  flutter. Put the table in your notes.
- **Pictures**: the rig view's `bow`, `stern`, `masthead`, `drone_front`, `three_quarter` and
  `port` at 12, 18 and 24 kt, before and after, and a sequence through a gust.
