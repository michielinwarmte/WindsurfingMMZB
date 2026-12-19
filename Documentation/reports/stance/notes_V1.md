# V1 notes (the shoulder): step 1, measuring (Claude Sonnet 5.5, 19 Dec 2026)

Branch `graphics/stance-v1`. Next V1 agents: add your sections below.

## Run it again (after each mend)

From the repo root (`GODOT`, `BLENDER` as in COMMON.md section 2; the first Godot run in a new folder needs
`"$GODOT" --headless --path Game --import` once):

    mkdir -p .sim_output/stance_v1
    for c in autopilot player; do "$GODOT" --headless --no-header --path Game -s "$(pwd)/tools/stance/dump_arm_pose.gd" -- --controller=$c --wind=18 --time=20 --out="$(pwd)/.sim_output/stance_v1/pose_$c.json"; done
    tools/blender.sh tools/stance/arm_girth.py --json="$(pwd)/.sim_output/stance_v1/girth.json"

`dump_arm_pose.gd` sails the probe's beam reach (twa 90, starboard, default gear, open water) to 20 s (the probe's
measuring window is 15 s on) and dumps every bone's rest and posed global transform (board axes, metres), the
solved pose (`SkinnedSailor.target_global`). `arm_girth.py` loads `Game/assets/models/sailor/sailor.glb`, lays each
bone as posed*rest^-1 on Blender's own rest (checked: bone heads agree with the game's to 0.0000 m, both poses), cuts
the `Body` skin square to the bone and prints rest against posed. Nothing is saved but the optional `--json`.
After a mend of the skinning rebuild the glb first (`tools/blender.sh tools/blender/build_sailor.py`); after a mend
in `skinned_sailor.gd` re-dump the poses.

## Choices (nobody to ask)

- Cuts at 10, 25, 40, 60, 80 % of the upper arm (shoulder to elbow) and 20, 50, 80 % of the forearm (elbow to wrist).
- The cut through the armpit joins the torso when the arm is raised, so the arm's skin is taken as the faces whose
  corners weigh at least 0.25 on that side's arm bones (upperarm, its twist, lowerarm, its twist, hand), the piece of
  the cut nearest the bone is kept, and **girth = the perimeter of its convex hull**. A dent is not counted, so a pinch
  is if anything under-reported. The plain loop length is not usable near the shoulder (open at the torso).
- Both poses are one frame at 20 s (not a median); "player" = `--controller=player` (hands-off, push 0.75; the race
  fleet stands as his board does).
- Face width = the head bone's skin (weight > 0.5), x extent in the cheek band (40-70 % of the head's height, front
  half): **14.1 cm** (head 23.1 cm high; widest span of the head 17.7 cm).

## Table: rest against posed, girth in cm (loss %, + = thinner)

| cut | rest cm | auto L cm (loss %) | auto R cm (loss %) | play L cm (loss %) | play R cm (loss %) |
|---|---|---|---|---|---|
| u10 | 37.0 | 39.8 (-7.6) | 37.0 (-0.0) | 41.2 (-11.4) | 37.3 (-0.7) |
| u25 | 41.6 | 36.0 (+13.3) | 42.8 (-3.0) | 36.2 (+12.9) | 43.3 (-4.1) |
| u40 | 32.1 | 31.9 (+0.8) | 31.6 (+1.5) | 31.9 (+0.8) | 31.9 (+0.6) |
| u60 | 31.1 | 30.6 (+1.5) | 30.5 (+2.0) | 30.1 (+3.2) | 30.0 (+3.5) |
| u80 | 28.0 | 27.3 (+2.6) | 27.1 (+3.4) | 26.1 (+6.8) | 26.1 (+6.8) |
| f20 | 24.7 | 24.3 (+1.4) | 23.6 (+4.7) | 24.2 (+1.9) | 23.8 (+3.9) |
| f50 | 20.1 | 19.6 (+2.3) | 18.4 (+8.4) | 19.5 (+3.0) | 18.6 (+7.4) |
| f80 | 15.1 | 14.8 (+2.3) | 14.1 (+6.8) | 14.7 (+2.9) | 14.2 (+6.1) |

(`u` = upper arm, `f` = forearm; L/R = left/right arm; full numbers in the script's output.)

## Where the thickness goes

- The 18 kt beam reach does **not** pinch the arm as badly as the plan expected: no cut loses more than 13.3 %.
- The worst: **u25, left arm: -13 %** (41.6 -> 36.0/36.2 cm), in both poses: the deltoid's bulge (41.6 cm at rest, 30 %
  above the 32 cm of the mid arm) is flattened when the arm is raised. The right arm's u25 does not lose (+3 to +4 %
  thicker). So the loss is in the first third of the upper arm, but on one side only (the arm on the sail side; the
  starboard-tack reach).
- Next: the **forearm of the right arm** 7-8 % (f50, f80, both poses), and the **player's upper arm at 80 %** 6.8 %
  (the elbow end; the autopilot 2.6-3.4 %). Everything else is 0.6-4.7 %.
- u10 gets 7-11 % *thicker* on the left (the shoulder cap rides up): a change of shape, not a loss.
- Equivalent round width of the mid upper arm (u40, 32 cm hull girth / pi) = 10.2 cm = **0.72 of the face's 14.1 cm**
  (posed the same); the forearm (f20 24.7 cm / pi = 7.9 cm) = 0.56 of it. So the done-when line's 0.75-0.95 is
  a little short even at rest by this definition (0.72), if the picture's width means the hull's mean diameter;
  a silhouette from ahead is wider or narrower depending on the camera: not measured here.

## What I could not verify

- Whether this convex-hull girth is what looks "thin" to Max in the picture: a flattened (oval) section keeps its
  girth when the arm is seen edge on and looks thin. Step 4's pictures should settle it; if the numbers say "fine"
  and the pictures say "thin", measure the silhouette width from the camera (not the girth) next.
- Vest and lycra at the armhole (not measured; the vest and lycra kit meshes are skinned too).
- One frame per pose (20 s), not the whole measuring window.
