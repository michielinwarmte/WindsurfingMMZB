# Wave 3, track R: the board's and the fin's cues, the small parts, the surfaces

Read [COMMON.md](COMMON.md) first. Your tasks, in this order: **R3.0** (short, below), **R3.1**,
**R2.3** (left over from wave 2), **R3.2**. If time runs short R3.2 goes first, then R2.3. The
"done when" columns of PLAN section 4 bind.

**Start**: in your folder, `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec`
(the joined work of all three tracks), then `tools/check.sh`. Read your track's `notes_rig.md`,
`sources_rig.md`, `physics_requests_rig.md`, and the join reports `join_m1.md` and `join_m2.md`
for what the reviewers said of your files.

## R3.0 From the reviews (short)

- `rig_visuals.gd`'s `_air_density()` looks the simulation up by name (`parent.get("sim")`) every
  tick on every board: keep it once.
- The rig view's GPU time before and after could not be read in wave 2 (a different frame cap
  between runs): measure wave 1's start (`e494e6b`'s numbers are in `baseline.md`) against now
  with the same cap and the same window, three runs each, and put the table in your notes.
- Anything the join of milestone 2 lists for your files.

## R3.1 What the board and the fin are doing, seen

Today the spray, the wake, the plume and the landing's splash come from speed, planing, heel and
the fin's load (`Game/windsurfer/effects.gd`, `Game/world/effects/`). The physics knows more, and
none of it is drawn:

| Cue | From the physics | What a sailor would see |
|---|---|---|
| The fin lets go | `fin.ventilated_share`, `fin.ventilating`, `fin.immersed_fraction`, `fin.is_stalled` | Air drawn down the fin from the surface (a white streak along it under water), the tail's plume going wide and white, the board sliding sideways |
| The nose digs in | `buoyancy.bow_immersion_m`, `hull.bow_drag_n` | A sheet of water off the bow and over the nose, in step with how deep and how hard |
| In the air | `launch_coupling`, the hull's and the fin's water contact | No spray and no wake while clear of the water, water streaming off the tail and the fin for a moment, then the landing's splash (which exists) |
| The rail bites | `hull.rail_grip_n` | The windward rail's sheet of spray by the grip, not by the heel alone |

- Look first at what the videos and the earlier work say (`Documentation/reports/video/`: the wet
  length, the nose's clearance; ROADMAP's GR1 and GR12 and their reports for what was built and
  what was left open: the crest's burst, the fall's splash, water off the deck).
- Each cue is a number with a getter and a test against its field, on both tacks (rule 12), and
  the range run says whether real sailing ever reaches it (the fin may never ventilate in the game
  as it ships: then say so, show it forced in a dev view, and put it on the physics' wish list).
- Effects exist only on boards with `effects_wanted`; keep it so. Mind the cost: particles are the
  dearest thing in this track.

## R2.3 The rig's small moving parts (left over)

The rubber joint at the mast foot bends where the mast leaves the deck, by the mast's direction
against the deck's (`sim.rig.basis` and the board); the uphaul rope hangs and swings with the
board's motion. Your own plan for it is in `notes_rig.md`. The harness lines are track F's.

## R3.2 Surfaces, by shader, on all gear

Not per model: the 63 gear items must all gain it (rule 11: nothing new is asked of a mesh).

- The sail: the film's gloss and see-through against the cloth's weave; batten pockets and seams
  standing a little proud (a normal worked out in the shader from the lines it already knows, or
  from the panel picture's edges); the luff sleeve.
- The board: the deck pads' grip, the gloss of the hull, wet where the water has been.
- The mast and the boom: carbon's weave and sheen; the boom's grip.
- The default board's flat tail (GR5 in ROADMAP): rebuild with
  `tools/blender.sh tools/blender/build_rig_models.py` only if you can show what changes and that
  `test_gear_models.gd` and `test_rig_visuals.gd` stay green; if the rebuild changes more than the
  tail, leave it and say what you saw.
- Done when: close-ups before and after of sail, deck, mast foot and boom on the default gear and
  on two brand items; the rig view's GPU time within rule 8.

## Also

Rule 12's run (`Game/dev/rig_ranges.gd`) grows with every new drawn quantity. Your physics wishes
P1 to P7 stay in `physics_requests_rig.md`; add what this wave finds.
