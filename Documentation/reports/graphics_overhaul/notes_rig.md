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

## Next

R1.2 (the mast bends with the load), then R1.3 (the loose leech).

## Failed or left open

- `tools/graphics/capture.sh` is not in this folder (not committed by the lead yet): pictures made with
  the rig view directly (`.sim_output/rig/capture_rig.sh`, git-ignored).
