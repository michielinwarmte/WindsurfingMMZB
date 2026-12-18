# Wave 3, track B: the kit made right, variety, and the far sailor

Read [COMMON.md](COMMON.md) first. Your tasks are **B3.0** (new, below) and **B3.1** in PLAN
section 4, in that order; their "done when" columns bind.

**Start**: in your folder, `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec`
(the joined work of all three tracks: the game now lays your body on its joints, see
`Game/windsurfer/skinned_sailor.gd` and `sailor_kit.gd`, which are track F's and not yours to
edit), then `tools/check.sh`. Read your track's `notes_body.md`, `SKELETON.md`, `sailor_model.md`,
and the join reports `join_m1.md` and `join_m2.md` for what the reviewers said of your files.

## B3.0 What the lead saw in wave 2's pictures (mend these first)

1. **The helmet is a bowl.** A water-sports helmet comes down at the back of the head and over the
   ears (ear pads, or cut-outs with a pad), has a short brim, a shell about 2.5 cm from the skull,
   an edge trim, a chin strap with its buckle (`research/helmet_glasses.md`). Its colour is a
   number per sailor.
2. **The shoes show five toes.** A neoprene shoe has one round toe box, a sole of a few
   millimetres that reads as a sole from the side, a seam, a cuff at the ankle
   (`research/feet_straps.md`). The toe bone still bends it.
3. **The race number looks like a digital clock.** Draw the digits in a bold, plain lettering of
   our own (Pillow, large enough to stay sharp at arm's length), black or white by the lycra's
   colour.
4. **The hook is a thin wire.** A spreader bar's hook is a steel bar of about a centimetre, on a
   bar with a pad behind it (`research/harness.md`). Its mouth stays where `sailor_bones.json` says.
5. **A patch of vest shows through the lycra with the arms raised**: mend it (the offset, or hide
   the vest where the lycra covers it).
6. **The wetsuit's own detail**, left out so far: panels and seams, knee pads, the zip, a made-up
   mark (no real maker's name or logo; the game's own brands are in `Game/assets/brands/`).
7. From the reviews: the suit's shader has the arm's, the leg's and the neck's lengths written in:
   make it hold for a body of another build (the mesh's own coordinate, not metres). Check the
   licence wording in `sailor_model.md` against the makers' page once more. A second twist bone in
   each forearm, if the 90 degree wrist roll still thins the forearm.

Change `SKELETON.md` with every change that track F's code could notice (names, kinds, bones,
shader numbers), and put those changes at the top of your report.

## B3.1 Variety and cost

- **Colours per sailor, as shader numbers** (no new meshes): the lycra (done), the helmet, the
  wetsuit's accents, the glasses' lens, the shoes, three or four skin tones. List them in
  `SKELETON.md` with their names, types and sensible ranges: track F sets them per racer this wave.
- **Two or three builds** by numbers the game can set on the whole body (height, and a girth that
  does not move the joints), or by a second and third built model if numbers will not do; say what
  the game must do to use them.
- **The far sailor.** Find out what Godot's import already made: does the skinned body have
  automatic levels of detail, and are they used (count the triangles drawn at 5, 15, 40 and 100 m
  in your view)? If they are not enough, build a lighter body and kit (about a quarter of the
  triangles, same bones, same names with a suffix) and say how the game switches. The old capsule
  figure remains the figure for boards far away; that switch is track F's.
- Done when: a sheet of 12 different-looking sailors in the view; the table of triangles by
  distance; `sailor.glb` and its files still within their limits (at most 40 000 triangles at full
  detail for body and kit together, 6 MB); the tests know the new numbers and the lighter model.

## Not yours

The game's own code (`Game/windsurfer/*.gd` except your shader), the figure's poses in real
sailing, the fleet's measured cost (F3.2). If you see the body go wrong in the game's own pictures
(the join's sheets in the lead's `.screenshots/overhaul/`), mend the model or the weights, not the
game's code, and say so.
