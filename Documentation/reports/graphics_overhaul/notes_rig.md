# Notes of track R (the rig): what is done, what is next, what failed

Kept up to date at every commit by the track's agent (PLAN.md, rule 14).

## Done

### R1.1 The twist from the physics (18 December 2026)

- `Game/windsurfer/rig_flex.gd` (`RigFlex`): the drawn head twist. Strip sail on (`SailModel._strip_on`,
  which travels): the strips' own `strip_top_twist_rad` x head share. Off: the strip sail's steady
  answer from `Game/windsurfer/sail_twist_table.gd` (made by `Game/dev/make_sail_twist_table.gd`, 14
  speeds x 22 angles, 6 s to make), read at the pressure x the sail's mean chord over the 8.0's, eased
  with the strip sail's 0.2 s lag in the simulation's time; snap after a gap of 0.5 s or more.
- Shape (`sail_cloth.gdshaderinc`): each batten line (constant v) turns about the mast, none below
  v = 0.31 (`SailConfig.strip_twist_start`), straight up to the head (head share 1.045 of the top
  batten's). Replaces the old `pow(h, 1.3)` from the boom. The boom's v is 0.26: the boom-level chord
  and the foot do not move.
- `RigVisuals.shape_sail(sail, time_s, air_density = NAN)`: the air from the parent's `sim` when not
  given (so `windsurfer.gd` needs no change); `flex()` for tests and dev views. `TWIST_LOADED_DEG`
  removed; `TWIST_LIGHT_DEG` kept (build default, used by `Game/dev/gear_view.gd`).
- Tests (`test_rig_visuals.gd`, 33 of 33): the table's twist at 14 m/s and 15 degrees is in video 07's
  16 to 26 on both tacks; grows with wind and angle, thin air less; the gust's lag (63 % after 0.2 s,
  back as fast, snap after 1 s); strips on draws the strips' twist within 0.5 degree and does not
  ease it again; the table against the strip sail stepped on the same state (tunnel stance within
  0.5 degree, sailing stance within 2.5); the table is today's (one row made again); the 6.5 by its
  chord within 1 degree; a puppet (BoardSnapshot) draws the same twist, strips off and on (under
  0.05 degree); the twist starts above the clew and the boom. `test_gear_models` 8 of 8; check 609 files.
- Rule 12's run, `Game/dev/rig_ranges.gd` (headless, 50 s): head twist least / middle / most, degrees:
  reach 12 kt 6.8 / 7.6 / 8.4 (not planing: aws 5.4 m/s), **reach 18 kt 17.4 / 18.7 / 19.3 (q 94 to
  145 Pa; mean 18.8 where q is 110 to 150 Pa: done-when met)**, reach 24 kt 18.0 / 18.3 / 18.7 (alpha
  12.7), 18 kt chop 16.9 / 17.9 / 18.8, 18 kt strips on 18.2 / 19.4 / 19.8 (the table runs 0.6 to 1.4
  degrees under the strips on the same states), tack 1.3 / 17.5 / 19.0, gybe 2.1 / 13.1 / 19.3.
- Video 07 check: drawn +10.1 degrees at 57 % of the luff above the boom on the 18 kt reach; the video
  +10 (15 to 25).
- Pictures: `.screenshots/rig/before/` and `.screenshots/rig/r1_1/` (bow, stern, masthead,
  drone_front, three_quarter, port at 12, 18, 24 kt, settle 6 s, starboard tack);
  `.screenshots/rig/compare/r1_1_bow_crop.png` (the upper leech opens more, the boom and the foot
  are unchanged: the sail does not read as eased), `r1_1_drone_front.png` (the clew against the board
  is the same), `r1_1_masthead.png`.

### R1.2 The mast bends with the load (18 December 2026)

- `RigFlex`: the masthead's place to leeward = 0.11 m set + 2.4 mm per Pa of load (lift over area,
  the wind tunnel's law), followed by a damped spring (2 Hz, damping 0.4: estimates) in the
  simulation's time, substeps of 1/120 s, snap after 0.5 s. `RigVisuals` gives it the belly's side;
  a fall relaxes it to the set.
- `mast_bend.gdshaderinc`: across with a cantilever's shape held at the boom, s^2 (6 - 4 s + s^2) / 3
  (the tube and the cloth by the same function); back unchanged (the rigged luff curve, s^2: the flat
  sail in `sail.glb` is drawn forward by exactly that, so it stays). `MAST_BEND_LEEWARD_M` and
  `TWIST_FULL_LIFT_N` removed.
- The luff curve does not breathe: no source gives the size (the tunnel measured only the masthead's
  sideways place). Left fixed, as the brief says.
- Tests (36 of 36): the law (set 0.11, rate between 2.2 and 2.6 mm/Pa, both tacks to the belly's side,
  the tube equal to the cloth); the spring after a step of load (overshoot 25 % within 3 points, peak
  at half a swing within 0.04 s, settled within 1 %, sane with 8-tick steps, snap after a gap); the
  cantilever shape (0 at the boom with no kink, 1 at the top, rising, within 3 % of the falling load's
  shape, a third of the masthead's at video 07's height). check 610 files; `test_gear_models` 8 of 8.
- Rule 12's run (`rig_ranges.gd`), masthead to leeward least / middle / most, m: reach 12 kt 0.148 /
  0.154 / 0.165, reach 18 kt 0.277 / 0.290 / 0.298, reach 24 kt 0.286 / 0.291 / 0.297 (the load stays
  about 75 Pa: the sailor eases and the twist depowers), chop 0.258 / 0.281 / 0.311, strips on 0.241 /
  0.261 / 0.268, tack 0.112 / 0.276 / 0.293, gybe 0.109 / 0.213 / 0.306.
- **Video 07's check: a gap.** Drawn 0.096 m at 1.8 m above the boom on the 18 kt reach; the video
  about 0.2 m. With the cantilever shape the video means about 0.6 m at the masthead, which the
  tunnel's rate reaches only at about 200 Pa of load (the game's reach has 75). Possible causes: one
  camera, the video's mast (a softer top would make the gap larger, a load nearer the head smaller),
  the "lower mast carried on" line in `sail_flex.py` taking in the bend below the boom. Not tuned away.
- Gust sequence (`rig_view.gd --gust=8 --sequence=...`, 18 kt + 8 kt over 0.5 s):
  `.screenshots/rig/r1_2_gust/` and `.screenshots/rig/compare/r1_2_gust_bow.png`. Drawn: head twist
  16.6 -> 18.8 (0.9 s) -> 17.3 (1.5 s) degrees, mast 0.261 -> 0.304 (0.6 s) -> 0.269 (1.5 s) m; the lift
  rises only from 511 to 643 N because the auto-sheet eases and the twist depowers. A picture
  sequence through a gust: done.
- Pictures: `.screenshots/rig/r1_2/` (the set at 12, 18, 24 kt); `.screenshots/rig/compare/r1_2_bow_crop.png`
  (the mast's top curves to leeward at 24 kt).

## Choices made (where I would have asked)

- The twist's shape by v (the row's share of the drawn luff), not by height: battens turn as one
  piece about the mast, as stiff battens do and as the strips are cut. v is the same for all brand sails
  (`build_gear_models.py`, drawing fractions), so all 36 gain the same.
- Shares mapped share to share (the strips' tack-to-head line onto the drawn luff), so the twist starts
  at the drawn sail's 0.31 (1.75 m up, 0.25 m above the boom) and the top batten's value is at 0.97.
- The table by wind speed rows (twist grows about with speed), the 8.0's; other sails by their mean
  chord (follows from `SailStrips.build()`; tested on the 6.5).
- Past the stall (run, square to the wind) the strips' steady answer grows without bound in strong wind
  (112 degrees at 90 degrees and 30 m/s): the drawn head twist is capped at 40 degrees, a guard.
- The 12 kt rig-view state (6 s settle) is not planing (5.3 kt); kept for before/after comparability.
- The mast's spring numbers (2 Hz, 0.4) are estimates from a beam formula; no measurement exists.
- A landing shows through the load's change only; the rig's own inertia (its acceleration across the
  sail) is not drawn: the physics has no rig acceleration field, and differencing velocities in the
  picture would be noisy.

## Next

R1.3 (the loose leech).

## Failed or left open

- `tools/graphics/capture.sh` is not in this folder (not committed by the lead yet): pictures made with
  the rig view directly (`.sim_output/rig/capture_rig.sh`, git-ignored).
