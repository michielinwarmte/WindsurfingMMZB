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
| Neoprene near black (0.024, 0.025, 0.028) | | `sailor_suit.gdshader` `neoprene_colour` | research/wetsuit_look.md ("sides and arms black"); the shade an estimate |
| The collar: 0.2 of the neck's base to the head's middle (about 3 cm at the front), a lighter smooth band 2 cm at its top | | `collar_to`, `collar_band_m`, `collar_colour` | research/wetsuit_look.md ("neck band about 4 cm high", "lighter smooth band about 3 cm" , estimates) |
| Contrast bands at the sleeves' and legs' ends, 2 cm, in the racer's accent colour | | `cuff_band_m`, `accent_colour` | research/wetsuit_look.md ("about 2 cm contrast band at wrist and ankle", an estimate) |
| A flatlock seam ringing the top of each sleeve, 3 mm, a little lighter | | `seam_width_m`, `seam_lightness` | research/wetsuit_look.md (flatlock stitching, thin seam lines along the shoulder); place and width estimates |
| Wet shine: roughness 0.62 dry to 0.45 wet, a clear coat of water at 35 % (roughness 0.22); skin 0.6 to 0.45 | | `wetness`, `water_film`, the roughness uniforms | estimate, by eye on the view's pictures ("wet-look shine: not found" in research/wetsuit_look.md) |
| Skin a sailor's tan (0.72, 0.50, 0.37) | | `skin_colour` | estimate |
| The hiked test pose: trunk back 20 degrees, hips 102 between trunk and thigh, knees 129 | | `SailorModelPoses._pose_hiked` | video 08 at 2.8 s (research/docs_and_tools.md) |
| The hiked pose's ankles 30 degrees pointed | | `HIKED_ANKLE_POINTED_DEG` | estimate (a level deck would need 47, near the ankle's limit) |
| The other test poses (boom at chin height, elbows 165 and 90, crouch with knees 80, chest 40 and head 70 turned, wrist +-90, heel up 35, toes 20 up) | | `SailorModelPoses` | the brief's list (wave2_B.md); the angles not given there are estimates |
| The ankles' and wrists' weights as a smooth curve along the limb: the foot's share from 0 at 7.5 cm above the ankle joint to 1 at 2 cm below; the hand's from 0 at 4 cm before the wrist to 1 at 2.5 cm beyond | | `sailor_rig.SMOOTHED_JOINTS` | MakeHuman's average shares there (measured by `.sim_output/b20_ankle_weights.py`); the curve through them an estimate |
| The grip's tube: radius 16.5 mm | 0.0165 m | `sailor_hands.read_boom_grip_radius` | `tools/blender/build_rig_models.py` BOOM_GRIP_RADIUS (the boom's 29 mm tube with grip tape; research/hands_grip.md: 25 to 30 mm booms, tape about 1.5 mm a side) |
| Overhand grip, thumb under, a relaxed hook not a fist | | `sailor_hands.grip_pose` | the brief (wave2_B.md) and research/hands_grip.md (the harness carries the load; "no fist") |
| Finger half thickness 8 mm, skin over the knuckles 11 mm, 2 mm of air, the tube 6 mm into the palm, the tips bending 0.6 of a full wrap | | `FINGER_HALF_THICKNESS_M`, `PALM_SKIN_M`, `RELAXED_GAP_M`, `TUBE_INTO_PALM_M`, `TIP_BEND_SHARE` | estimates (the tips' share from research/hands_grip.md point 5: tips 30-50 against middle joints 70-90) |
| The thumb: 38 degrees toward the palm, its joints 28 and 34 | | `THUMB_OPPOSITION_DEG`, `THUMB_BEND_DEG` | estimates, looked at on the view's pictures |
| The open hand: 6, 10, 6 degrees a finger joint | | `OPEN_BEND_DEG` | estimate (a relaxed hand) |
| The toes: pressed -18, lifted +30 degrees | | `TOE_ANGLES_DEG` | estimates within what B2.0's toes and heels sheets show clean |
| The ankle's limits: up 20, down 30, roll 15 degrees | | `ANKLE_LIMITS_DEG` | B2.0's sheets (up and down); roll an estimate |
| The strap band: 4.5 cm wide, 1.2 cm thick, centred 1.2 cm behind the ball of the foot | | `sailor_model_view._strap_over` (picture only) | research/feet_straps.md (slalom: only the toes show past the strap); the sizes estimates |
| Collapsed = less than 25 % of the rest area; folded = the face turned more than 90 degrees against its bone | | `SailorModelPoses.COLLAPSED_AREA_SHARE` | a definition (estimate) |
