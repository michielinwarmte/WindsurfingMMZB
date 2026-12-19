# Round 3, track I: weight (the mast, the leech, the body)

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-sail`, **branch**
`graphics/r3-weight` (checked out for you from the lead's head). **Time: at most 45 minutes.**
Two files there show as modified by line endings only (`gear_set.json`,
`sail_look.gdshaderinc`): leave them uncommitted.

Read first: `CLAUDE.md`; [COMMON.md](COMMON.md) sections 2 to 9 (use the folder and branch above;
your track name for its three files is `r3_weight`); [PLAN_ROUND3.md](../PLAN_ROUND3.md) all of it
(short). Then the investigation this track rests on, all of it:
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-rig/.sim_output/inertia/INVESTIGATION.md`
(with `ranges_open_waves.md` and the two CSVs next to it; read only). No downloads.

## What Max said, and what was measured

"Mast and loose leach should also move when mass inertia. So when you hit waves the sail moves
accordingly." And: "mass inertia as a whole."

Today nothing in the picture has weight: every drawn motion follows its target without overshoot,
and nothing reads an acceleration. The rig nods with the board as one stiff stick. Measured on a
reach over waves: vertical acceleration SD 0.10 g and up to 0.30 g at 18 kt, SD 0.14 g and up to
0.38 g at 24 kt, mainly at 1.2 Hz; pitch acceleration SD 58 and 89 deg/s2 (up to 596), mainly at
2.4 Hz; the masthead feels SD 4.7 and 7.1 m/s2 (up to 19 and 48).

## The rule that keeps this honest (plan rule 4)

A spring of the picture's own may bend the mast's top, twist the head, shake the leech and dip the
trunk. It may not move the rig's direction, the boom, the hands, the hips or the feet from where
the physics has them. Every spring: driven by a physics field named in `sources_r3_weight.md`,
eased with `sim.time_s`, snapped after a gap over 0.5 s or a reset, sane at 1, 2 and 8 tick gaps,
settling to exactly zero in still sailing, the same on every board (the fields reach LAN boards;
skipped on far boards as the other flex is).

## Your files

You own `Game/windsurfer/rig_flex.gd` and `Game/windsurfer/figure_body_cues.gd`. **Your tests go
in a new file, `Game/tests/unit/test_rig_flex.gd`** (the rig flex's 66 tests sit in
`test_rig_visuals.gd` today, and track G edits that file: do not add to it; `-gselect=rig_flex`
selects nothing until your file exists).

Track G is rebuilding the gybe at the same time in `drawn_rig.gd`, `windsurfer.gd`, the flip's
part of `rig_visuals.gd` and, inside `figure_skeleton.gd`, in `solve`, `_place_hands`,
`_place_feet` and `_wanted_hips`. So:
- In `rig_visuals.gd` add only a few lines in `_set_cloth` that call your own file.
- In `figure_skeleton.gd` add only one offset at the very end of `solve()` that calls your own
  file.
- Do not touch `windsurfer.gd`: `shape_sail(sail, time_s)` gets no `sim`, so read the physics the
  way `rig_visuals.gd` already does (`get_parent().get("sim")`, as `_air_density()` at about line
  577 does). `sim.rig` and `sim.sailor` are already read by picture scripts
  (`figure_skeleton.gd` about line 798, `figure_body_cues.gd` about line 159).
- List every line you added in a shared file in your report.

One fact about the fields: `rig.angular_velocity` is the hull's own turning (yaw and pitch), so
the rake's throw in a gybe causes no spike in it.

## Tasks, in this order

**I1 The mast's top whips and springs back.** The masthead lags behind the rig's own motion, fore
and aft and sideways, and springs back: a second axis on the existing mast spring (about 2 Hz),
driven by the change of `rig.angular_velocity` and `rig.foot_velocity` over `sim.time_s`. First
guess (the investigation's estimate, from the mast's stiffness): about 5 mm per m/s2, so 2.5 to
4 cm in ordinary chop and 10 to 25 cm on the peaks; cap it so a spike cannot throw it further
than a real mast bends. It adds to the mast's bend, and the cloth follows the mast as it does
today.

**I2 The head and the leech shake and settle.** A spring on the head's twist (first guess 3 Hz,
damping 0.3), kicked by the mast's whip and by how fast the sail's lift changes, with a tremble in
the leech that dies in about 0.3 s. On a steady reach it must be invisible; after a slam or a
gust's edge the head falls off and comes back. At a gybe's swap the lift jumps in one tick: give
no kick while the sail is flipping or slack (the flags `rig_visuals.gd` already has for that),
or every flip would set the head shaking.

**I3 The body's weight follows through, with the time that is left.** The trunk, the head and the
elbows dip and settle in about 0.4 s after a slam, from the sailor's vertical acceleration (first
guess 3 Hz, damping 0.5), on top of the knee give the physics already has. The hips and the hands
stay where they are. Video 07: the body moves 0.71 of the board's up and down.

The numbers above are first guesses, labelled estimates. Tune them by looking: sequences at
0.05 s steps from the side and from astern through the biggest pitch acceleration of a 24 kt reach
with waves and of an 18 kt one, next to what the video notes say (the investigation's step 3 lists
the moments). Too little cannot be seen; too much looks like rubber. When in doubt, a little less.

## Done when

- A getter and a test for each spring: on a real reach over waves at 18 and 24 kt (a headless run)
  its range leaves the rest value (say the range in your report); in still sailing it is zero; it
  settles within about 0.5 s; both tacks; 1, 2 and 8 tick gaps.
- Nothing of the rule above moves: a test that the rig's direction, the hands and the hips are the
  same with the springs on and off.
- The picture cost for 21 boards rises by less than 0.05 ms a tick: time your update alone in a
  loop (a small headless script), not a whole game next to other runs.
- Before and after sequences (JPG sheets) that you have opened, and your honest word on whether a
  player would see it at the player's camera, at 18 kt and at 24 kt.
- `tools/test.sh unit -gselect=test_rig_flex` (and `rig_visuals`, `figure`, `sailor`), `tools/check.sh`.

Commit and push after each task. Report as COMMON.md section 9 (at most 350 words): per spring
what it does, its numbers and its measured range; the hook lines you added in shared files; the
sheets' paths; the commit id (pushed); what you could not verify (how it reads moving on a
person's screen always belongs here).
