# Track B (the sailor's body): where every number comes from

One row per number that shapes the body or its look. An estimate is labelled "estimate". Track B
draws no physics field: the body is posed by track F from FigureSkeleton's joints.

| What | Value | Where it is | Source |
|---|---|---|---|
| The body's bone lengths (thigh, shin, upper arm, forearm, hips to shoulders, shoulder and hip joints apart, neck to the head's middle, foot, ankle height) | the ratios x 1.75 m | read by `sailor_fit.read_target_lengths` from `Game/windsurfer/figure_skeleton.gd` and `Game/config/sailor_default.tres` | Winter, "Biomechanics and Motor Control of Human Movement" (4th ed., 2009), figure 4.1, after Drillis and Contini (1966), as figure_skeleton.gd cites |
| The base body (mesh, UVs, weights, rig) | MakeHuman base mesh, MPFB 2.0.18 `game_engine` rig | `tools/blender/sailor_mpfb.py` | MakeHuman / MPFB (CC0 assets); sailor_model.md section 5 |
| The build: gender 1, age 0.5, muscle 0.75, weight 0.4, proportions 0.8, height 0.5 | MPFB macro sliders | `sailor_mpfb.BODY_MACROS` | estimate: an athletic racer by eye (the lengths are then fitted to the game's) |
| The shoulder joints moved 3.3 cm up and 1.6 cm in, the hip joints 2.2 cm in, inside the flesh | | `sailor_fit.fit_body` | follows from the game's lengths (Winter) against MakeHuman's joints; how much is moved versus stretched is a choice (estimate), written in notes_body.md |
| The middle of the head | centre of the box round the flesh the head bone carries most | `sailor_fit.head_centre` | a definition (estimate of where FigureSkeleton's "middle of the head" is) |
| The middle of the fist | 0.035 x H from the wrist toward the middle knuckle | `build_sailor.write_bone_list` | figure_skeleton.gd HAND_RATIO; the direction in the open rest hand is an estimate |
| Twist bones' share of the flesh | 0 at the root joint to 1 at the far joint, in a straight line; turned by half the roll | `sailor_rig.split_twist_weights`, SKELETON.md section 6 | the usual practice of game rigs (Unreal's mannequin has twist bones); estimate |
| The short wetsuit: sleeves end 6 cm above the elbow, legs 8 cm above the knee (sleeve_to 0.457, leg_to 0.406) | | `build_sailor.OUTFITS` | the cut (sleeves between biceps and elbow, legs above the knee): research/wetsuit_look.md from makers' pages; the centimetres an estimate |
| The full wetsuit: sleeves to 1.5 cm above the wrist joint, legs to 2 cm above the ankle joint (0.974, 0.977) | | `build_sailor.OUTFITS` | "sleeves end just above wrist bone; legs just above ankle" (research/wetsuit_look.md, after Rip Curl's fit guide); the centimetres an estimate |
| Which outfit where: short suit and bare feet at Sotavento (about 21 °C), full suit and shoes at Silvaplana and in open water (about 15 °C) | | `build_sailor.KIT_PARTS`, `OUTFITS` | plan decision D1 (the team, 18 December 2026) |
