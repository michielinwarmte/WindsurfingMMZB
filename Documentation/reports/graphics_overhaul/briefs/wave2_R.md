# Wave 2, track R: the belly, the luff, the flip, and the forces made visible

Read [COMMON.md](COMMON.md) first. Your tasks are **R2.0** (new, below), **R2.1**, **R2.2**,
**R2.4** and **R2.3** in PLAN section 4, in that order (R2.3 is the first to drop if time runs
short); their "done when" columns bind.

**Start**: in your folder, `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec`
(it brings the capture set `tools/graphics/`, the briefs and the reference notes into your folder),
then `tools/check.sh`. From now on make before and after pictures with `tools/graphics/capture.sh`
where it covers the view (`tools/graphics/README.md`); the label `before` exists only in the lead's
folder (`.screenshots/overhaul/before/`, readable), so take your own "before" of this wave first.

What wave 1 left you (your track's `notes_rig.md`, `sources_rig.md`, `physics_requests_rig.md`):
`Game/windsurfer/rig_flex.gd` (the twist from the physics, the mast's bend, the leech's slack),
`sail_twist_table.gd` and the script that makes it, `Game/dev/rig_ranges.gd` (the ranges in real
sailing), `rig_view.gd` with `--gust` and `--sequence`, 42 tests.

## R2.0 The mast's shape again (a short task)

Wave 1 bent the mast above the boom like a beam clamped at the boom. That leaves a gap: video 07
shows about 0.2 m to leeward at 1.8 m above the boom, the picture gives 0.096 m there with the
masthead at 0.28 to 0.30 m.

A mast is not clamped at the boom. It stands on a joint at its foot (free to turn) and is held
sideways at the boom by the sailor's arms and the harness, and the sail loads it along the luff. A
beam on those two supports with its top overhanging also **turns** at the boom, so the part above
the boom leans as well as curves, and the part between foot and boom bows the other way a little.
Work that shape out (keep the tunnel's law for the masthead's movement; the mast's stiffness along
its length may be taken as even, or tapering if you find a maker's bend curve), draw it on the tube
and the cloth alike, and say whether the gap with video 07 closes. Whatever is left is written
down, not tuned away.

## R2.1 The belly and the luff by the angle of attack

- Look for what is measured first: `Documentation/Science/` (the wind-tunnel papers on the 8.0:
  do they give the flying shape's depth and the draft's place by angle and wind?),
  `Documentation/reports/sail_strips/RESEARCH.md`, `research/sail_flex_look.md`. Where nothing is
  measured, keep the change small and label it an estimate.
- The luff's bubble (the cloth behind the mast going soft and then hollow as the sail is eased)
  comes from `alpha_rad` and `is_luffing`, not from the load alone; the whole sail flogging stays
  for no pressure at all.
- With the strip sail on (only the board that holds the strips' arrays: they do not reach a LAN
  puppet), each height may show its own state from the strips' `attached`; every other board draws
  the same picture from the scalars. A test holds the two close.
- The capture set found that the luff at 0.3 and at 1 look alike in stills: show it with sequences.

## R2.2 The flip

In a tack or a gybe the battens go over from the bottom up, each with a snap, not the whole belly
through flat at once. No source gave the order or the timing (`research/sail_flex_look.md`: "not
found"), and the videos' flip takes 0.6 to 0.75 s on the plane (`research/docs_and_tools.md`,
section 3): fit inside that, label the rest an estimate. The hands' test (`windward_arm_offset`)
and the figure's regrip must keep working: track F reads `windward_arm_offset()`; do not change
what it returns in a steady state.

## R2.4 The load view (for the people who build the physics)

The F3 arrows (`Game/world/effects/force_arrows.gd`, `Game/windsurfer/effects.gd`) show the sail's,
the fin's and the hull's forces. Add the sailor's: the hands' (`hand_force_world`), the harness's
(`harness_tension_n` along the lines), the legs' (`leg_force_world`), the mast foot's
(`mast_foot_force_world`); a small read-out of the trim and bounce (`trim_deg`, `felt_bounce_dps`)
and of what the rig now draws (head twist, masthead bend, leech slack); and, with the strip sail
on, a tuft per strip on the leech that streams when its flow is attached and flaps when it has let
go. All of it only in the F3 view, off by default, on the player's board (effects exist only where
`effects_wanted` is set). Each arrow's length and direction is tested against its field; a picture
names every arrow.

## R2.3 The rig's small moving parts

The rubber joint at the mast foot bends where the mast leaves the deck (the mast's direction
against the deck's: `sim.rig.basis` and the board), and the uphaul rope hangs and swings with the
board's motion. The harness lines are track F's: leave them.

## Also

- The rig view's GPU time before and after this wave, in your notes (rule 8).
- Rule 12's run (`rig_ranges.gd`) grows with every new drawn quantity.
- Brand sails whose battens sit elsewhere than the default sail's: if the sail's own data gives the
  batten lines, use them; if not, leave it and keep the note.
