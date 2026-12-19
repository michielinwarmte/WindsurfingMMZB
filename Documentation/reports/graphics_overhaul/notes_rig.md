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

### R1.3 The loose leech (18 December 2026)

- `RigFlex`: a slack measure (0 to 1) from how far the head has twisted off (head twist less the angle
  of attack: from 0 to 8 degrees) or how far the sail is eased from loaded toward luffing (load
  coefficient 0.75 down to 0.45), none in no wind, none where the whole cloth flaps (the flutter
  draws that); its tremble's phase by the Strouhal rule (0.25 x aws / 0.35 m, at most 8 Hz).
  The head falling away in a gust and coming back is R1.1's lag.
- `sail_cloth.gdshaderinc`: instance uniforms 7 and 8 (`leech_slack`, `leech_phase_rad`; the limit is
  16, 9 used); a tremble of up to 3 cm across the cloth at the free edge, fading 0.35 m in, from v
  0.6 (batten #3) to full at 0.82, zero on the battens' lines and at the short leech battens half way
  (`between_battens()`, the lines from `RigVisuals.BATTEN_V`), a wave running out to the edge; its
  slope in the normal. Nothing when the slack is 0 (the branch is skipped).
- Tests (42 of 42): still on a loaded sail whose head meets the wind (both tacks); slack when the head
  has twisted off (both tacks, equal to the formula); slack when eased, none when flapping all over or
  in no wind; in a gust not at once (the lag), slack after a second, still again after; the Strouhal
  rate and its cap; `BATTEN_V` are rows of the default cloth and reach the shader.
- Rule 12's run, leech slack least / middle / most: reach 12 kt 0 / 0 / 0, **18 kt 0.09 / 0.46 / 0.82**
  (with the gusts), **24 kt 0.76 / 0.96 / 1.00** (the sail is eased near luffing there and the head is
  5 to 6 degrees twisted off), chop 0 / 0.26 / 0.77, strips on 0 / 0.13 / 0.36, tack 0 / 0.29 / 1,
  gybe 0 / 0.01 / 1. Never at rest everywhere: passes rule 12.
- Pictures: steady sequences at 12, 18, 24 kt from behind the upper leech (`rig_view` view `leech`,
  worked out from the rig's pose; 0.04 s apart): `.screenshots/rig/r1_3_steady/`;
  `.screenshots/rig/compare/r1_3_leech_crop.png` (24 kt: the leech's edge scalloped between the
  battens, changing frame to frame, the batten ends still), `r1_3_leech_seq.png` (12 kt straight and
  still). Gust (18 kt + 8 kt): `.screenshots/rig/r1_3_gust/`, `.screenshots/rig/compare/r1_3_gust_leech.png`:
  slack 0.01 at the gust's start, 0.34 at 0.6 s, 0.52 at 0.9 s, 0.92 at 1.5 s (the sail eased by then),
  the edge straight at the start and wavy after. The standard set after all three: `.screenshots/rig/r1_3/`.
- Cost: the rig view's GPU time per frame stays within its own noise (4.4 to 5.8 ms before and after,
  `numbers.txt` in each picture folder); the CPU per board is a table lookup and a spring of 2 to 8
  small steps per tick. Not measured with 21 boards on the release build (the joiner's and F3.2's).

## Wave 2 (from 18 December 2026, evening)

Started by merging `origin/graphics/overhaul-18dec` (cbc5161); check 610 files passed; "before"
pictures of this wave: `tools/graphics/capture.sh r2_before --only=rig,luff`
(`.screenshots/overhaul/r2_before/`, 52 pictures; rig view GPU 4.6 to 5.0 ms in `frame_numbers.txt`).

### R2.0 The mast's shape again (done)

- `RigFlex.mast_bend_share(height, boom height, mast)` replaces `cantilever_shape`: a beam pinned at
  the foot's joint, held sideways at the boom, the sail's load on the part above the boom. Above the
  boom it leans (turns at the boom) as well as curves: (4 r s + s^2 (6 - 4 s + s^2)) / (4 r + 3) with
  r = boom height / overhang (0.399 on the 8.0); between the foot and the boom it bows the other way
  by at most 2.7 % of the masthead's (8 mm at 0.29 m), with no kink at the boom. The masthead keeps
  the tunnel's law. `mast_bend.gdshaderinc` has the same formula for the tube and the cloth; the
  cloth's material gets the foot's height in the sail model's axes (`mast_foot_height_m`, 0 for the
  8.0). `RigVisuals.mast_lee_at_m(height)` for tests and rule 12.
- Tests (42 of 42): 0 at the foot and the boom, 1 at the masthead, the same slope on both sides of
  the boom, a lean at the boom, the bow below the boom between -0.03 and -0.02, rising above; the
  closed form against the beam solved by numbers for three loads (even, falling with the chord, with
  the lower sail on the luff below the boom) within 0.01 at every height; 0.381 at 1.8 m above the
  boom; the rig draws it on both tacks.
- Rule 12 (`rig_ranges.gd`, new column "mast 1.8 m lee"): reach 18 kt 0.106 / 0.110 / 0.113 m, 24 kt
  0.109 / 0.111 / 0.113, chop 0.098 / 0.107 / 0.118, strips on 0.092 / 0.099 / 0.102.
- **Video 07: the gap does not close by the beam.** 0.096 -> 0.110 m at 1.8 m above the boom, where
  the video reads about 0.2 m (+-0.15). Left as it is: a front camera also sees the rigged luff curve
  turned by the sheet angle (about 0.05 m more, an estimate), the video is one camera, and the
  tunnel held its wishbone in place with two ball joints. Written in `sources_rig.md`.
- Pictures: `.screenshots/rig/r2_0/` (bow, stern, drone_front at 24 kt),
  `.screenshots/rig/compare/r2_0_bow_24kt.png` (the change is 1 to 2 cm at mid-mast: not visible at
  this size; the masthead is where it was).
- Choice: the extension below the carbon tube is not bent by the shader (its own surface); the bow
  there is under 4 mm.

### R2.1 The belly and the luff by the angle of attack (done)

- **What is measured** (Zhang et al. 2025, `Documentation/Science/2501.13254v1.pdf`, Fig. 5, read
  from the page with PyMuPDF, installed for that): the 3rd batten's flying profile at 16.5 degrees
  in 4, 6 and 8 m/s is deepest at about 0.26 of the chord with a long, nearly straight run to the
  leech; its deepest point moves by millimetres with the wind (Fig. 5a); its depth over the chord is
  6.32 % at 1 degree and 6.58 % at 16.5 degrees in 8 m/s (Fig. 5d, outhaul on): the cams and battens
  hold the profile, the load adds a few per cent. Nothing measured gives the luff's bubble by angle.
- **Profile**: `RigVisuals.DRAFT_POSITION` 0.26, rise 1 - (1 - u/0.26)^1.45, fall 1 - ((u -
  0.26)/0.74)^1.15 (within 0.06 of the figure at nine points; was 0.38 with two parabolas, a look
  number); the same at every angle (the measurement). Shader and `RigVisuals.belly_profile()` alike.
- **Depth**: `RigFlex.belly_depth_share` = 1 + 0.0009 per Pa of load (pressure x load coefficient),
  capped at 150 Pa, eased with the twist's 0.2 s lag; extrapolated past the tunnel's 50 Pa.
- **Luff**: `RigFlex.luff_ripple` (soft behind the mast) from 5 degrees of attack down to the
  physics' `alpha_luff_deg` (2); `luff_hollow` (the front of the belly pushed in to windward, up to
  0.3 of the chord) once `is_luffing`, full at 0 degrees; the size of the angle counts (a backwinded
  sail luffs too). The whole sail flapping stays on the load (the flutter). New instance uniforms
  9 and 10.
- **Stall by height**: `RigFlex.stall_bands` (lower, middle, upper third; instance uniforms 11 to
  13): the board with the strips' arrays reads `SailModel._strips.attached` (private, read only:
  wish P6) averaged per third; every other board (strips off, LAN puppets) reads
  `SailStallTable` (made by `Game/dev/make_sail_stall_table.gd` from the strips' steady answers,
  14 speeds x 22 angles x 3 thirds, 8 s), eased with the strips' own stall lag (1.5 mean chords of
  wind). Drawn from a stalled share of 0.2 to full at 0.7: a tremble at the leech, further in than
  a loose leech. In the strip sail the lower sail stalls first (the twisted-off head stays attached).
- Tests (47 of 47, 5 new): the profile against the figure; the depth's step and lag; soft then
  hollow by the angle on both tacks, not from the load alone, the flog still from the load; the
  strips' and the table's stalled thirds within 0.15 on three settled tunnel states; the stall table
  is today's. check 612 files.
- Rule 12 (`rig_ranges.gd`, new columns): belly depth 1.015 to 1.071 over the cases (18 kt reach
  1.063 / 1.068 / 1.070); luff ripple and hollow 0 on every reach (sheeted), up to 1.00 / 0.85 in
  the tack and 1.00 / 0.42 in the gybe; the most stall drawn 0 on the reaches and the tack, up to
  1.00 in the gybe (angle of attack to 90 degrees on the run). Each leaves its rest value somewhere.
- Pictures (sequences, as the capture set asked: `rig_view.gd --states=sheeted,eased,luffing,stalled
  --state_frames=3 --state_every=0.05`): `.screenshots/rig/r2_1_states/` (36 pictures: masthead,
  three_quarter, leech), sheets `.screenshots/rig/compare/r2_1_states_three_quarter.png` (still when
  sheeted; ripple and flap changing frame to frame when eased and luffing; the lower leech wavy when
  stalled), `r2_1_states_leech.png`, `r2_1_masthead_profile.png` (before / after the profile).
- The rig view's `--flutter` also sets the old ripple (`luff_ripple`), so the capture set's `luff`
  group still shows what it showed.

### R2.2 The flip (done)

- `RigVisuals._flip_battens()`: each of the seven battens and the head has its own belly side (-1
  to +1, `batten_sides()`, the lowest first). When the side the belly should be on changes, the
  lowest batten crosses in `BATTEN_SNAP_S` (0.12 s) and each next one starts when the one below is
  half over (`BATTEN_CHAIN_SHARE`): 7 x 0.06 + 0.12 = 0.54 s from the first to the head, inside the
  videos' 0.6 to 0.75 s on the plane. Both numbers are ESTIMATES (no source gives the order or the
  timing). A flip that turns back runs back down the chain without a jump; a long step snaps.
- The shader (`side_at(v)`): while the battens go over, each row takes the side of the battens
  above and below it (belly and twist); the board's own materials get the array
  (`battens_flipping`, `batten_side[8]`) only while it runs, so a steady sail costs nothing new and
  the gear view (which does not set it) is unchanged.
- `_belly_side` (its 0.8 s easing), `windward_arm_offset()` and the mast's sideways bend are
  untouched: the hands' and the figure's regrip read the same as before; test_sailor_figure 9 of 9.
- Tests (48 of 48): every batten snaps in 0.12 s within a tick and a half, each starts 0.06 s after
  the one below, the head is over between 0.45 and 0.6 s, no batten moves more than a snap's step
  per tick (also when the flip turns back half way), the materials hear the flip's start and end,
  the arm's side changes over as before, on both tacks. check 612 files.
- Rule 12 (new column "flip spread", the most less the least batten side): 0 on every reach, up to
  2.00 in the tack and the gybe (the battens on both sides at once in real manoeuvres).
- Pictures: `.screenshots/rig/r2_2_flip/` (`--states=flip --state_frames=8 --state_every=0.08`,
  stern and bow), sheet `.screenshots/rig/compare/r2_2_flip_stern.png`: the lower sail over by
  0.16 s, the head last at about 0.5 s. In this dev view the boom does not swing (the board is
  frozen); in the game DrawnRig swings it across in 0.35 to 0.9 s at the same moment.

### R2.4 The load view (done)

- `ForceArrows` (F3, off by default, only where `effects_wanted`): four new arrows, named in the
  legend: "hands" (`hand_force_world`, the rig's pull on the sailor through the hands and the
  harness together, at the grip `body.point_world(hand_grip_body)`), "harness" (`harness_tension_n`
  along the line from the hook, the sailor's centre of mass where the physics hangs it, to the grip),
  "legs" (`leg_force_world`, the legs' push on the sailor, at `feet_body`), "mast foot"
  (`mast_foot_force_world`, the rig's push on the board, at `rig.foot_world`); the same 1 m per
  500 N as the others.
- A read-out under the legend (`WindsurferEffects.load_readout()`): `hull.trim_deg`,
  `felt_bounce_dps`, the four loads and the harness jolt, and what the rig draws (head twist,
  masthead to leeward, leech slack, belly depth, luff soft and hollow, stall by third). The legend
  is 430 px wide and wraps.
- Tufts: with the strip sail on (the board that holds the arrays), one line per strip at the drawn
  leech at the strip's height (`RigVisuals.leech_point(v)`, `leech_stream(v)`: the flat leech read
  from the cloth mesh once, turned by the twist and moved with the mast's bend as the shader does),
  green and along the flow while attached, red and swinging by up to 1 rad at 4 Hz as it lets go
  (look numbers). None with the strips off.
- Tests (`test_load_view.gd`, 4 of 4, both tacks): each sailor arrow equals its field x 1/500 and
  starts where it acts; the harness arrow runs along the line to the grip; the hands are pulled to
  the sail's side; the rig balances (sail less hands less mast foot has no level part); the legend
  names all ten arrows; the read-out shows the trim, the bounce and the rig's numbers; a tuft
  streams attached and swings let go; a tuft per strip, up the leech in order, out at the leech,
  streaming away from the mast, and none without strips. test_effects 19 of 19; check 613 files.
- `rig_view.gd --forces=1 --strips=1` (the dev view's own config copies; the game's switch is
  not touched). Picture: `.screenshots/rig/r2_4/rig_starboard_port_strips_18kt.png` (every arrow
  and the tufts; the read-out at 18 kt: hands 684 N, harness 682 N, legs 624 N, mast foot 477 N,
  trim 4.2 deg, bounce 9 deg/s), legend crop `.screenshots/rig/compare/r2_4_legend_crop.png`.

## Wave 3: the sail's shape, made like the real thing (from 19 December 2026, night)

Brief `briefs/wave3_R_shape.md`. Started by merging `origin/graphics/overhaul-18dec` (2873121, a fast
forward); check 624 files passed. The real frames are in the lead's folder,
`.sim_output/sail_ref/` (read only). New in the rig view: the real frames' angles `ref_ahead` (video
07 at 7.0 s), `ref_luff` (07 at 16.5 s), `ref_behind` (14 at 53 s), mirrored on the port tack. The
sheets (real on the left, the game from the same angle on the right):
`python -E -P tools/graphics/rig_real_vs_game.py <out> <real> <game>[:label] ...` into
`.screenshots/rig/real_vs_game/`; the captures `.sim_output/rig3/capture_refs.sh <label> [views]`
(git-ignored; default and `tripletone_slalom_6_7`, 18 and 24 kt) into `.screenshots/rig/w3/<label>/`.
"Before" pictures of this wave: `.screenshots/rig/w3/before/`, sheets `real_vs_game/before_*.png`.

**Rebuilding the brand sails.** `tools/blender.sh tools/blender/build_gear_models.py --only=sails
--models_only=1` (new option): the models only, not the panel pictures (track S's, this same wave).
A full rebuild with today's builder changes every panel picture a little (the lettering; the alpha,
so the clear film, is the same), and `gear_set.json` only by its line ends: so the pictures are not
rebuilt or committed here. The glb files are generated: when tracks R and S both rebuild them, the
joiner rebuilds them once after the merge (`--only=sails`, with pictures, from the merged builder).

### Point 1: the luff, a wide, round sleeve (done)

- `build_rig_models.py`: `sleeve_section()` and `sleeve_rings()`, shared by the default sail and every
  brand sail (`build_gear_models.py build_sleeve` calls them with its depth law). Each ring: a round
  nose (a circle of the sleeve's half thickness, the mast 4 mm inside it in front), the widest point
  just behind the mast's centre, the two sides closing in on a smooth cubic to the seam, meeting the
  cloth at 8 degrees. Half thickness = a fifth of the depth (0.04 m where 0.20 deep: 8 cm in all at
  the boom; 0.052 on the XXL sleeve of point9), never tighter than the mast plus 6 mm; the depth
  laws are the old ones (0.20 default; 0.12 to 0.26 per brand; 0.11 at the head). Was a 3.4 cm
  circle with a thin straight fin. The UV layout is unchanged (u = x / chord, v, the chord in UV2).
- `sail_cloth.gdshaderinc` `bend_sail`: ahead of the mast's centre the belly's line runs on straight
  at the cloth's entry angle (no crease in the sleeve at the mast: before, u clamped at 0 put a 21
  degree kink there); the sleeve's normal is sheared by the belly's slope, so its shading runs on
  into the cloth's at the seam.
- Test `test_the_sleeve_is_wide_and_round_at_the_boom_and_narrows_to_the_head` (default and
  point9_slalom_7_8): 7 to 12 cm thick at the boom, 15 to 32 cm deep, its nose ahead of the mast,
  round at the mast (at least 80 % of its thickness there), thinner and shallower near the head.
  test_rig_visuals 49 of 49, test_gear_models 8 of 8, check 624 files.
- Sheet `real_vs_game/1_sleeve_luff_18kt.png` (07 at 16.5 s against the default 8.0 and
  tripletone_slalom_6_7 at 18 kt; before: `1_sleeve_before.png`). **What still differs**: the real
  sleeve reads as a wide dark band because its cloth (and the luff panel behind it, about 0.3 m) is
  dark navy; the default sail's sleeve is the same red as its cloth, so only the round edge and
  its shading show it (the colour is track S's). The real luff also curves more (the rig is raked
  and leans further to windward in the video: the physics' pose, not the sail).
- Choices: no maker publishes the sleeve's section; its thickness and the seam's angle are estimates
  (named constants with that word in `build_rig_models.py`). The cloth's grid still runs inside the
  sleeve from the mast (hidden): starting it at the seam would change which cells exist, and the
  seam's 8 degrees keeps the two apart without flicker.

### Point 2: the profile, and the battens as rods (done)

- **Depth up the sail** (`RigVisuals.drawn_camber`, `depth_share_at`; shader uniforms `deep_to_v`,
  `head_depth_share`): the drawn belly is the flying shape's, not the physics' one number: 1.4 x
  `SailConfig.camber` where the battens have cams (9.8 % on the 8.0), the same up to v 0.3, then
  flatter on a smoothstep to half of it at the head (4.9 %). Taken between the tunnel's iQFOiL batten
  just above the boom (6.3 to 7.6 %, drawn 9.5 % there) and the frames of fin slalom race sails read
  by eye (12 to 15 % low down): an estimate. At 1.15 (8 %) the battens still read straight from
  behind and above. The chord-wise profile stays the tunnel's (deepest at 0.26, a straight run aft).
  The load's few per cent and the flutter's loss multiply it as before.
- **Battens as rods** (`build_rig_models.py sail_battens`, `uv_of`, `default_batten_segments`; new
  surface `sail_batten`, dark): flat ovals 22 x 10 mm round each batten's line, half in front of the
  cloth and half behind, from inside the sleeve (6 cm behind the mast) to 4.5 cm past the leech; the
  default sail's seven full and five short leech battens, the brands' full ones (six or seven). Each
  ring carries its centre's (u, v) and chord, so the shader bends it with the cloth; past the leech
  (u over 1) the shader runs the tip on straight at the cloth's exit angle. `RigVisuals` gives the
  surface the cloth shader as one colour with its own round normal (`is_sleeve`; no fragment code
  changed). `_read_leech` (the tufts) reads only the cloth and the film now.
- Tests: `test_the_belly_is_deepest_low_down_and_flatter_toward_the_head`,
  `test_the_battens_are_rods_with_their_tips_past_the_leech`; the camber tests read `drawn_camber`;
  `test_gear_models` measures the clew on the cloth (the tips stand past it) and wants the batten
  surface on every sail. test_rig_visuals 51/51, test_gear_models 8/8, test_load_view 4/4,
  test_effects 19/19, test_sailor_figure 9/9.
- Sheets: `real_vs_game/2_profile_behind.png` (video 14 at 53 s), `2_profile_above.png` (video 01
  at 12.6 s, cut from the gybe sheet), `2_profile_ahead.png` (video 07 at 7.0 s); new view `ref_above`.
  **What still differs**: the battens show as dark lines with their tips past the leech, as in the
  frames, but they still look nearly straight from behind and above: the real sail's front third
  curves more visibly (the whole real rig is also raked and leaned much further to windward, which
  shows the curve against the sky; the physics' pose). The real slalom sails' dark luff panel and
  tinted film make the wing read; the game's flat-coloured cloth does not (track S). The head's
  fall-off is point 3.

### Point 3: the twist and the loose leech as one curve (done)

- **The twist's shape** (`RigFlex.twist_shape`, `TWIST_TOP_WEIGHT` 0.8; shader `twist_top_weight`):
  the amount is still the physics' (the top batten keeps the strip sail's twist or the table's), the
  shape is the frames': from strip_twist_start, (1 - w) s + w s^3 of the head's, so the middle of the
  sail twists about a fifth of the head's (the straight line gave a half) and the top two or three
  panels take most of it, as one smooth curve. `head_share` is now 1 / twist_shape(top batten's
  share): 1.12 (was 1.045), so the head reads 20.1 degrees on the 18 kt reach where q is 110 to 150
  Pa (was 18.8; video 07: 16 to 26).
- **The leech opens, still** (`RigFlex.leech_open`, `leech_open_for`; instance uniform 14
  `leech_open`): the old "twisted off" driver (the head's twist past the angle of attack) no longer
  trembles anything. It turns the top panels a little further off, as one piece with their battens
  (`LEECH_OPEN_TWIST_DEG` 8 at the head from v 0.6, a smoothstep), and lets the loose cloth between
  the top battens fall away toward the free edge by up to 5 cm half way between two battens
  (`leech_open_m`), still.
- **The tremble only when eased** (`leech_slack_for(alpha, luff_deg, aws, flutter)`): from 6 degrees
  of attack down to where the physics luffs (2), not from the load coefficient any more: in strong
  wind the physics' twist lowers the load coefficient of a sail that is still fully loaded (the 24 kt
  reach has 0.55 at 14 degrees of attack), and wave 1 trembled it there. Rule 12 (`rig_ranges.gd`,
  new column "leech open"): leech slack 0 on every reach (was 0.46 middle at 18 kt, 0.96 at 24 kt),
  up to 0.53 in the tack and the gybe; leech open 18 kt 0.27 / 0.68 / 0.85, 24 kt 0.76 / 0.91 /
  0.95, chop 0.01 / 0.47 / 0.79, strips on 0.08 / 0.36 / 0.63, tack up to 0.92, gybe up to 0.87.
- Tests: `test_the_twist_steepens_over_the_top_panels`, `test_leech_opens_still_when_the_head_twists_off`,
  `test_leech_trembles_only_when_eased_and_the_flutter_takes_over` (with the 24 kt reach still),
  `test_leech_opens_in_a_gust_and_closes_after` (no tremble all through the gust). 52/52.
- Sheets: `real_vs_game/3_twist_ahead.png` (video 07 at 7.0 s against the default at 18 and 24 kt
  and tripletone 6.7 at 24 kt), `3_twist_behind.png` (video 14 at 54.5 s), `3_leech_gust_18+8kt.png`
  (the leech view through a gust of 8 kt: 0, 1, 2 s). **What still differs**: the head does turn off
  and the upper leech lies in soft still waves between the battens, but from ahead the real head
  shows much more of its face than the game's: either the real sail twists more than the strip sail
  says (25 degrees at 57 % of the luff in video 07 against the boom's 15, the head's reading
  uncertain), or the drone sat further to windward than the view; I kept the physics' amount and did
  not move the camera to make it look right. The default sail's head is narrow (the iQFOiL's
  outline); the slalom sails in the frames have wide heads that fall off like a flag. The real rigs
  lean much further to windward (the physics' pose).

### Point 4: the red ribbon at the masthead (done)

- **What it was**: `Telltale` (`Game/world/effects/telltale.gd`), a 0.7 m red streamer made by
  `WindsurferEffects` on every board, flying down the apparent wind, unshaded red. It hung from the
  physics' straight mast's top (`sim.rig.foot_world + mast direction x mast_m`), while the drawn mast
  is bent 0.85 m back by the luff curve and 0.26 to 0.3 m to leeward by the load: so it floated up
  to a metre off the drawn masthead, "apart from the sail" in every picture.
- **Does a race sail carry one?** No: slalom race sails carry no masthead streamer (none in videos
  01, 07 or 14; sailors read the wind from the water and the sail's feel). Dinghies and keelboats do.
- **What I did**: kept it for the F3 force view only (`_update_telltale`: shown when sailing and the
  force view is on; `set_forces_visible` updates it at once), as a read-out of the apparent wind for
  the physics' builders, and hung it from the drawn masthead (`RigVisuals.masthead_point()`: the
  mast's top bent back and to leeward as mast.gdshader draws it). `telltale.gd` is unchanged.
- Test `test_the_masthead_streamer_is_on_the_drawn_masthead_in_the_f3_view_only` (both tacks: on the
  drawn masthead within 1 cm, the physics' straight top more than 0.5 m away, hidden without F3 and
  after the next tick). test_load_view 5/5, test_effects 19/19.
- Sheets: `real_vs_game/4_masthead_ribbon.png` (video 07 at 7.0 s: no streamer; the game before,
  after, and after in the F3 view), `4_masthead_ribbon_above.png` (the masthead view). **What still
  differs**: nothing at the masthead in the game's own view, as on the real sails; in the F3 view
  the streamer flies down the apparent wind from the drawn tip (from ahead it points away from the
  camera and is hard to see).

### Point 5: the flip in a real tack and gybe (done)

- **A real manoeuvre in the rig view** (`rig_view.gd --manoeuvre=tack|gybe --start=20
  --frames_from=<s> --frame_count=<n> --frame_every=0.1`): the windsurfer stepped tick by tick as the
  game does (`sail`, `step_physics`, `after_step`) with the player's keys (as `figure_view.gd` and
  `tools/matrix.sh`), so DrawnRig swings the boom (round the tail in a tack, round the nose in a
  gybe); new view `high_behind` (video 01's drone: high behind the board, fixed to it). Each frame
  prints the sail's side, the boom, the battens' sides and the cloth (`rig_flip:`).
- **The soft phase** (`RigVisuals._flip_held`, `flip_soft()`; `FLIP_HOLD_BOOM_X` sin 8 degrees,
  `FLIP_HOLD_MAX_S` 1, `SOFT_RATE` 5, `SOFT_FILL_RATE` 2, `SOFT_FLATTEN` 0.75, `SOFT_FLUTTER` 0.55,
  estimates): when the physics flips the sail while the drawn boom is still clearly on the old side
  (the gybe: the boom swings round the nose for 0.66 s), the battens wait and the cloth is let go:
  75 % of its depth gone in 0.2 s, the luff soft and the cloth flapping gently; as the boom comes
  round (within 8 degrees of the nose) the battens go over from the bottom up with their snaps
  (wave 2's chain) and the cloth fills in 0.5 s. A tack's boom crosses before the physics flips the
  sail (it holds the backwind), so the sail pops over at once. The hands' side (`_belly_side`,
  `windward_arm_offset`) and the mast's bend are untouched (test_sailor_figure 9/9).
- In the real run (18 kt, the default sail): the gybe's flip at +6.7 s, the battens hold 0.3 s while
  the boom swings, go over 7.0 to 7.5 s, the rig lies low on the new side and rises by 8.4 s; the
  tack: the boom crosses the centreline at +6.0 s, the sail is backwinded until 7.5 s, then its
  battens go over in 0.5 s.
- Test `test_in_a_gybe_the_sail_goes_soft_until_the_boom_comes_round` (both tacks): the battens
  wait while the boom is out on the old side, soft above 0.9 in 0.3 s, under 40 % of the depth, the
  flutter above 0.5; the lowest batten goes over within 0.1 s of the boom coming round, the head
  last; all over and full depth a second later; a boom that never comes round is waited for 1 s.
  test_rig_visuals 53/53.
- Sheets: `real_vs_game/5_flip_gybe_default.png` and `5_flip_gybe_brand.png` (video 01's planing
  gybe every 0.1 s above, the game's gybe every 0.1 s below), `5_flip_tack_default.png` (no real
  tack sequence exists in the set). **What still differs**: the game's gybe is not planing (the
  player's controller slows to 10 kt before the flip; video 01 stays fast), so its rig lies low and
  still for about a second after the flip (the physics' pose) where the real rig is pulled up at
  once; in the real gybe the sail lies flat on the water side before it swings, in the game after.
  Frames on the run before the flip and in the tack's backwind hold change little: the physics
  holds the rig there. The batten-by-batten order is not readable in any real frame (too small).

### Repair round 1 (19 December 2026, after the independent look `review/sail_m3/REVIEW.md`)

Merged the joined milestone 3 (3dd00dd) first, so the sail is seen with track S's look.
- **Battens (the FAIL)**: the lead's decision "one batten is one dark line". The rods are gone:
  the batten is the printed pocket (`draw_sail_panels`, `gear_liveries.py batten_pockets`, not
  moved). Only a short tip with its cap stands out of the cloth, 2.5 cm inside the leech to 3 cm
  past it (`sail_battens`, three rings), none on the top batten (its end is the head's corner). Why
  the rods kinked and stood off was not found: their (u, v) lie exactly on their rows (probed in
  Blender); the review's sheets show the kink where the leech's terms start (the stall's tremble
  and the opened leech reach 0.56 to 0.7 m in). With 5 cm tips it cannot show.
- **Outline**: the head cut wide and nearly level (`HEAD_SHARE` 0.975 of the luff, was 0.952;
  default head 0.41 of the clew's chord back, the brands' x `HEAD_WIDEN` 1.12), the leech bowing out
  more (default `ROACH_M` 0.065, brands x `ROACH_SCALE` 2.5, capped as before) and hollowing 1.5 cm
  between the battens' tips (`leech_scallop`). The brands keep their configured areas (the fit); the
  default's outline is 8.80 m2 (config 8.0, was 8.56; its foot 0.80 of the clew's chord to hold it).
  The UV layout is unchanged; S's pictures stretch with the rows and still fit, but they were drawn
  for the old outline: the joiner rebuilds them once (`build_gear_models.py --only=sails` with
  pictures; `build_rig_models.py` for the default's). `build_rig_models.py --only=sail` (new) writes
  sail.glb only.
- **Sleeve**: a quarter of its depth thick (10 cm at the boom, at most 11 cm), ring points 30 -> 22.
  **Belly**: the normals follow the bent surface (checked: `along_batten` x `up_mast`); the depth
  stays 9.8 % low down.
- **Spike beside the masthead**: the top batten's rod tip at the head's corner; gone (no tip there).
- **Opened leech**: folds 0.05 -> 0.025 m (close up they read as a jagged leech).
- Triangles: default 13 602 -> 9 822, point9 7.8 8 780 -> 5 620 (before wave 3: 8 274 and 4 700).
- Tests: rig_visuals 53/53 (new `test_only_the_battens_tips_stand_out_at_the_leech`), gear_models
  8/8, load_view 5/5, effects 19/19, sailor_figure 12/12; check 649 files.
- Sheets (JPG): `real_vs_game/r1_battens_head_behind.jpg`, `r1_sleeve_luff.jpg`,
  `r1_leech_masthead.jpg`; `w3r/player.jpg` (the player's camera, point9 24 kt and s3kauai 18 kt),
  `w3r/behind.jpg`, `w3r/top.jpg`, `w3r/ahead.jpg`. Still differs: from behind the belly reads
  shallow (the upright rig, the physics'); from ahead the real luff panel's dark band is wider (S's
  print); the rigs lean far less than in the frames.

### Wave 3's cost and what is left

- **Cost (rule 8): not measured.** The rig view printed "GPU 0.00 ms" in every run of this night
  (also at 1280 x 720 without `--resolution`), with "Couldn't get Vulkan surface capabilities" in the
  log: the screen was most likely locked, so the timing query had nothing to read (the pictures were
  fine). What changed, counted from the glb files: the default sail 4 369 -> 7 065 vertices and
  8 274 -> 13 602 triangles (the sleeve 2 002 -> 4 290, the battens 3 040 new), point9_slalom_7_8
  4 700 -> 8 780 triangles; one more surface (a draw call) per sail, the battens'. With 21 boards
  about 110 000 triangles and 21 draw calls more. The vertex shader adds a few multiplies (the nose's
  and the tip's run-on, the twist's cubic, the opened leech's smoothstep and hollow). To do when
  the screen is on: the rig view's GPU time before (2873121) and after with the same cap, and the 21
  boards on the release build; if it is over 1 ms, hide the battens' surface on far boards.
- **Next**: the brief's other wave 3 items wait (`wave3_R.md`: the board's and fin's cues, the small
  parts, the surfaces). For this sail: the cost above; the head's fall-off against video 07 (the
  real head shows much more of its face: more twist than the strip sail's, or the camera; a decision
  for the team with Michiel, as the amount is the physics'); a battens LOD; the joiner rebuilds the
  sails' models once after merging R and S (`--only=sails`, with pictures, from the merged builder).
- **Not verified**: how any of it looks in motion on a person's screen (the soft flip, the opened
  leech coming and going in gusts); the GPU cost.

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
- The loose leech's driver is the head's twist less the angle of attack (a picture proxy for "the head
  spills the wind"), not the strip sail's per-strip load: the strips' arrays do not travel to a puppet
  and the table holds only the twist. A table of the top strips' load from the same steady answers
  would be the next step if the picture needs it.
- The battens' lines are one constant set (the default sail's), not per brand: the sail mesh carries no
  batten data and rule 11 asks nothing new of it.
- Wave 2: the brand sails' battens. The game's sail data (`SailConfig`, `GearItem`) holds no batten
  lines, so the flip (R2.2) and the stall's tremble use the default sail's `BATTEN_V` for every
  sail, as the loose leech does; the one six-batten brand sail stays up to 0.05 off (kept as noted).
- Wave 2: the flip starts the moment the belly's side changes (the physics' `sail_side` or
  `is_backwinded`), the same moment `DrawnRig` starts the boom's swing.
- A landing shows through the load's change only; the rig's own inertia (its acceleration across the
  sail) is not drawn: the physics has no rig acceleration field, and differencing velocities in the
  picture would be noisy.

### The wave's after pictures and cost (rule 8)

- `tools/graphics/capture.sh r2_after --only=rig,luff` (52 pictures, complete) and
  `python tools/graphics/compare.py r2_before r2_after` -> `.screenshots/overhaul/compare_r2_before_r2_after/`
  (rig_01 to rig_08, luff_01, luff_02). At sheet size before and after look alike; nothing broke.
  The changes are small (the mast at mid-height 1 to 2 cm, the belly's front a little fuller and its
  exit flatter) or show only in motion and in the manoeuvres.
- The rig view's GPU time per frame (`frame_numbers.txt`, one number per run): before 1.04 to
  5.30 ms (runs at 100 fps), after 1.43 to 5.98 ms (runs at 60 fps). The spread inside each set is
  larger than any difference between them, and the frame cap changed between the two runs (other
  tracks may have had Godot running), so **no cost change can be read from them**: within noise.
  What the shader adds per vertex: the measured profile's two powers, the luff's hollow (a
  smoothstep), the stall's blend between thirds (two smoothsteps) and, only during a flip, the
  battens' side. The CPU per board: a table lookup and three eased numbers more per tick; the
  battens' array goes to the materials only during a flip. Not measured with 21 boards on the
  release build (the joiner's and F3.2's).

### R2.3 The rig's small moving parts (not started: dropped for time)

The brief names it the first to drop; the run was past its 60 to 90 minutes after R2.4. For the
next wave, the plan I would follow: the mast foot's rubber joint as a short tube (a new surface in
`build_rig_models.py`'s mast or a part of its own) bent in a vertex shader from the deck's normal at
its bottom to the drawn mast's direction at its top (the angle between `sim.rig.basis.y` and the
board's up, in the board's axes, the same as `_pose_rig`'s mast direction), with a test on both
tacks and the `mast_foot` close-up; the uphaul as a few-segment rope from the boom's front to the
mast foot, hanging in a catenary under gravity and swung as a damped pendulum by the board's
acceleration (differenced from `sim.body` velocities in the simulation's time, snapped after a
gap), skipped on far boards, with the `boom` close-up.

## Next

Wave 3 (the sail's shape): points 1 to 5 done, see "Wave 3's cost and what is left" above. Wave 2
done except R2.3 (above). Left open: the gap with video 07 at 1.8 m above the boom (R2.0);
the belly's shape is one batten's measurement (P7); the luff's hollow and the stall's tremble are
look numbers; the flip's timing is an estimate inside the videos' 0.6 to 0.75 s.

## Failed or left open

- Wave 1: `tools/graphics/capture.sh` was not in this folder yet: pictures made with the rig view
  directly (`.sim_output/rig/capture_rig.sh`, git-ignored). Wave 2 has it (merged).
