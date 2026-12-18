# Wave 2, track B: the body bends well, and the racer's kit

Read [COMMON.md](COMMON.md) first. Your tasks are **B2.0** (new, below), **B2.1** and **B2.2** in
PLAN section 4; their "done when" columns bind. Take them in the order B2.0, B2.2, B2.1: the game
lays this body on its joints in this same wave (track F, F2.1), so how it bends and how the hands
close matter first.

**Start**: in your folder, `git fetch origin` and `git merge --no-edit origin/graphics/overhaul-18dec`
(it brings the capture set `tools/graphics/`, the briefs and the reference notes into your folder),
then `tools/check.sh`.

What wave 1 left you (your own track's `notes_body.md`, `SKELETON.md`, `sailor_model.md`): the
builder `tools/blender/build_sailor.py`, the body of 27 036 triangles on a 59-bone rig fitted to
the game's bone lengths, the suit's shader with both wetsuits from one mesh, the view
`Game/dev/sailor_model_view.gd`, nine tests. Its own open points: the shoulder joint sits about
3 cm under the skin of the shoulder's top (the shoulder may fold when the arm rises), the upper
arm's flesh was stretched 12.7 %, and nothing has posed the body yet.

## B2.0 The body in a sailor's poses (do this first)

Nobody has seen this body bent. Before the game drives it, pose it yourself and look.

- Give `sailor_model_view` a few test poses, set on the `Skeleton3D` in the view (bone rotations;
  nothing of track F's code): **on the boom** (both arms forward and a little up, hands a
  shoulder's width apart on a bar at chin height, elbows nearly straight; then the same with the
  elbows bent 90 degrees); **hiked** (hips bent about 80 degrees, knees 130, trunk leaning back
  20: the numbers of video 08 in `research/docs_and_tools.md`); **crouched** (knees at 80 degrees,
  the ankles bent); **twisted** (the chest turned 40 degrees against the hips, the head turned 70);
  **the wrist rolled** 90 degrees both ways with the elbow still; **on the toes** and **on the heels**.
- Look at each from the sides that show its weak spot (shoulder top, armpit, elbow, wrist, hip
  crease, buttock, knee, ankle, neck). Mend what collapses, folds or wrings: the weights, the
  twist bones' shares, the joint's place if it must move (keep the lengths: the test guards them).
- Done when: a sheet of the poses in which no joint collapses or wrings, and a short list in your
  notes of what is still not good and why.

## B2.2 Hands and feet

- For each hand a **grip** and an **open** pose as lists of bone rotations in `sailor_bones.json`
  (the game blends between them): the grip closes round the boom's tube (read the tube's diameter
  from `tools/blender/build_rig_models.py`; `research/hands_grip.md`: overhand, thumb under, a
  relaxed hook rather than a fist while the harness carries the load).
- For each foot: toes flat, toes pressed down, toes lifted, as rotations of the toe bone, and what
  the ankle can do before the skin breaks (`research/feet_straps.md`).
- Done when: pictures of the grip on a bar of the boom's diameter and of the feet on a flat deck
  under a strap-sized band, and a test that the poses exist and name real bones.

## B2.1 The kit (decision D1 in the plan)

Both outfits wear: helmet, sunglasses, impact vest, race lycra with a number, harness with spreader
bar and hook. The warm outfit: the short wetsuit and bare feet. The cold outfit: the full wetsuit
and neoprene shoes. The notes to build from are in `research/`: `helmet_glasses.md`,
`impact_vest_lycra.md`, `harness.md`, `wetsuit_look.md`, `feet_straps.md`, `slalom_racer_look.md`.
Where a note says "not found", choose something plausible and plain, and label it an estimate in
`sources_body.md`.

- **Names and kinds exactly as your own `SKELETON.md` says** (`Kit_Helmet`, `Kit_Glasses`,
  `Kit_Vest`, `Kit_Lycra`, `Kit_Harness`, `Kit_Hook`, `Kit_Shoe_L`, `Kit_Shoe_R`): track F shows
  and hides parts by these names without knowing more. If a name or kind must change, change
  `SKELETON.md` and say so at the top of your report.
- **Parts that bend with the body** (vest, lycra, the harness's belt, the shoes) are best made from
  the body's own faces pushed outward by the part's thickness, so they carry the body's weights and
  never let it poke through. The vest: foam of 10 to 15 mm in blocks. The lycra: a thin layer over
  the vest, a little loose at its hem, its colour and its number as shader numbers per sailor (a
  small picture of the digits 0 to 9 in our own lettering, two digits put together by the shader;
  the number on the chest and the back). The harness's belt over the lycra or under it: draw what
  `impact_vest_lycra.md` and `harness.md` support, and write down which.
- **Rigid parts** (helmet, glasses, the spreader bar and its hook) sit on a bone. Check in Godot
  what your `SKELETON.md` only states: that a rigid part arrives under a `BoneAttachment3D`.
- **The hook's place matters to the game**: `FigureSkeleton` puts the hook 0.13 m in front of the
  hips and 0.05 m above them (`HOOK_FORWARD_M`, `HOOK_UP_M` in `figure_skeleton.gd`); the harness
  lines are drawn to that point. Build the bar and hook so the hook's mouth is there, and write the
  hook's place into `sailor_bones.json`.
- **The wetsuit itself** gains what wave 1 left out, if it comes at a fair price: panels and seams,
  knee pads, the zip, a made-up mark (no real maker's name or logo anywhere in `Game/`; the game's
  own brands are in `Game/assets/brands/`).
- **The body under the kit**: hide what the kit covers (a zone in the shader, or the faces gone in
  that outfit) only if it shows through; say what you did.
- **Budget**: the kit adds at most 10 000 triangles at full detail; `sailor.glb` stays under 6 MB;
  pictures inside it at most 1024 x 1024.
- Done when: the view's sheets of both outfits from eight sides and close on the head, a hand, a
  foot and the harness, in the rest pose and in two of B2.0's poses; the tests know every kit part,
  its kind and its bone; `tools/check.sh` passes.

## Not yours this wave

Levels of detail and the variety between racers (B3.1), and anything in the game's own figure code
(track F). If you see that track F will need something from the model that `SKELETON.md` does not
give, add it to `SKELETON.md` and say so at the top of your report.
