# Wave 2, track F: the detailed sailor in the game

Read [COMMON.md](COMMON.md) first. Your tasks are **F2.1** and **F2.2** in PLAN section 4, in that
order; their "done when" columns bind.

**Start**: in your folder, `git fetch origin`, then `git merge --no-edit origin/graphics/overhaul-18dec`
(the capture set `tools/graphics/`, the briefs, the reference notes) and
`git merge --no-edit 8de216e` (track B's wave 1: the body `Game/assets/models/sailor/sailor.glb`,
`sailor_bones.json`, `Game/windsurfer/sailor_suit.gdshader`, the view `Game/dev/sailor_model_view.gd`,
`Documentation/reports/graphics_overhaul/SKELETON.md` and `sailor_model.md`), then `tools/check.sh`.
If the first merge already holds the second, the second says so and that is fine.

What wave 1 of your own track left you is in `notes_figure.md`: above all the list of what the
skeleton gives a skinned body. What track B built is in `SKELETON.md`: **read it whole before you
write a line**; it says which bone is which joint, the rest pose, how the roll is shared over the
twist bones, what the mesh's second UV holds, and the names of the kit's parts. You use track B's
model, list and shader; you do not edit them. What you miss in them goes at the top of your report.

Track B is building the kit (helmet, glasses, vest, lycra, harness, hook, shoes) and the hands'
grip and open poses **right now**, in this same wave. They are not in your folder yet. Build so
that they show when they arrive, without new code: find parts by their `Kit_*` names, read poses
from `sailor_bones.json` if they are there, and fall back plainly if they are not (no kit; fingers
half curled by a rotation of your own, labelled as a stand-in).

## F2.1 The skinned sailor

- New `Game/windsurfer/skinned_sailor.gd`: it holds the body's `Skeleton3D` and lays its bones on
  `FigureSkeleton`'s solved joints. Limbs are aimed joint to joint; the roll comes from the limb's
  own plane (the knee and the elbow are hinges) and, for the forearm, from how the hand lies on the
  boom, shared over the twist bones as `SKELETON.md` says; the spine's bones follow
  `spine_point()` and `spine_basis()`; the head takes `head_basis`; the feet their direction, roll,
  pitch and toe bend; the hands turn round the boom and close by the grip pose, open while they
  reach or the rig flips. Nothing is scaled: the body was built to the skeleton's lengths at
  1.75 m, and another height is one even scale of the whole body.
- Look up how bone poses are set in Godot 4.7 (`tools/api_docs.sh`; `Skeleton3D`), and what its
  physics interpolation does and does not do for them. The skeleton solves once per physics tick;
  the bones must be posed every drawn frame between the last two solved poses, or the body steps
  at 60 Hz on a faster screen and stutters when a far board is posed every 8th tick. Keep it free
  of per-frame allocations.
- `SailorFigure` chooses: the detailed body (the default) or the capsule figure (the fallback, the
  far figure, the tests' reference). The fall and the rise after a waterstart work on both: for the
  detailed body the whole body is carried as the capsules are (a fall that goes limp is wave 3).
- Every board alike: the player, the AI boards, LAN puppets (nothing but what the skeleton already
  reads). A far board (`set_far_away`) does not pose fingers and toes.
- The harness lines end at the hook: the model's own hook place when `sailor_bones.json` has it,
  the skeleton's until then.
- Tests in a new `Game/tests/unit/test_skinned_sailor.gd`: each mapped bone's origin lies on its
  joint within 1 cm; no bone is scaled or sheared; the hands are within 2 cm of the boom's windward
  arm and the soles on the deck; both tacks; a tack, a gybe, a fall and a waterstart run without
  error and without a bone jumping more than the old figure's test allows. `test_sailor_figure.gd`
  passes with the detailed body on and with it off.
- `Game/dev/figure_interp_check.gd` reads the bones themselves and fails (non-zero exit) on a step
  over its limit.
- The cost: the picture's time for one board before and after (`take_cost_ms().z`, the rig view's
  GPU time) in your notes. The fleet's cost is wave 3.

## F2.2 The kit in the game

- New `Game/windsurfer/sailor_kit.gd`: which outfit a sailor wears, from a small table by the
  spot's name (Sotavento: the warm outfit; everything else, and open water: the cold one). The
  figure must find out by itself where it sails, without any change under `Game/maps/` or
  `Game/race/` (the AI boards are made in `Game/race/`, which you may not edit): look how the game
  knows its map (`Game/main.gd`, the settings, the spot's node in the scene) and take the plainest
  way that also holds for AI boards and LAN puppets. Say which way you took.
- The outfit sets the wetsuit's two numbers on the body's shader (`sleeve_to`, `leg_to`, as
  `SKELETON.md` gives them) and shows the kit parts that belong to it. A part that is not in the
  model yet is skipped silently.
- The lycra takes the race's colour: where `windsurfer.gd` gives the sail its race colour
  (`set_sail_colour`), the lycra gets it too, when the lycra is there.
- A settings switch "Detailed sailor" (on by default) in the game's settings (the four files PLAN
  section 4 names for you), with its test. A test must never write the player's real settings file.

## Pictures

With the capture set (`tools/graphics/capture.sh <label> --only=figure,motion`, your own "before"
first): the figure's sheets at 12, 18 and 24 kt, a tack, a gybe, a fall; close on the hands on the
boom and the feet in the straps (the rig view's `starboard_close` and `boom`, or a view of your
own in `figure_view.gd`); one picture at Sotavento and one on the lake. Look at them: a wrung
forearm, a folded shoulder, a hand through the boom or a foot through the deck is a defect to mend
or to report with its picture, not to leave unseen.
