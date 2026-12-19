# Sources of track S (the sail's look)

One row per thing drawn: what drives it, the formula, where its numbers come from. The look reads
no physics field (the sail's material does not move with the load); the shape that carries it is
track R's (`sources_rig.md`).

| Drawn | Driven by | Formula | Numbers from |
|---|---|---|---|
| What each part of the sail is made of | the panel picture's alpha (`gear_liveries.py`, `draw_sail_panels`) | 0 clear film, 40 tinted film, 80 print on film, 120/160 one-side print, 200 opaque print, 255 cloth; straight between | the layouts of real race sails: videos 07 and 14 (`research/sail_from_videos.md`), `fleet_gear/brand_research.md` section 1.3 and 4 |
| How much shows through, square on | the step | clear 0.16, tinted 0.70, print on film 0.85, the rest 1 (opacity) | estimates: polyester film reflects about 6 % per face; the tinted films of videos 07 and 14 show the sky and an arm through them, dimmed |
| See-through falls at a glancing view | the angle between the eye and the cloth | transmission = (1 - opacity)^(1 / cos) x (1 - Schlick(cos, R0 0.06)) | the film's path grows as 1 / cos; R0 0.06 for a refractive index of about 1.64 (polyester) |
| The x-ply's threads | the point's place on the cloth (UV x chord, v x luff) | two families of lines 9 mm apart, 0.9 mm wide, at +-60 degrees to the battens; blurred to their mean where a pixel is over 0.2 to 0.6 of the spacing | estimate read from video 07 at 16.5 s (3x zoom); the construction (threads between two film layers): windsurf.co.uk, "Essentials of windsurfing sail materials and construction" |
| The sun's glare on the film | the engine's light | roughness 0.13 on film, 0.6 on prints, 0.8 on cloth | look numbers (film is glossy, ink and pocket cloth half matt, dacron matt) |
| A tinted film glowing with the sun behind it | the engine's light from behind (BACKLIGHT) | film 0.75 x its colour, cloth 0.3, clear film 0.1 | look numbers, held against video 07 at 7 s (the pink film glows) |
| The woven cloth's ripstop | the point's place on the cloth | lines every 6 mm, 0.8 mm wide, 8 % darker | estimate (close up only) |
| A one-side print seen from the other side | the step (120 back, 160 front) and the side seen | 55 % of the film's colour over it | look number; video 14 at 53 s shows the far side's number faintly |
