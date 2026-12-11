# The water's look and the draw distance at the sea spots: why it reads a little cartoony, and what would make it real (11 December 2026)

Backlog E16.S08 T2 (roadmap GR15) and E16.S09 T2 (GR16). Max, 11 December 2026: "the graphics and artwork now is a bit cartoony. not much but a little. i want the water to look more like real life. weve already done this but still a bit off. can you research?", and during the research: "draw and render distances are really poor as wel". Part 1 is the water, [part 2](#part-2-the-draw-and-render-distance-at-the-sea-spots-e16s09) the distances.

This is research only; nothing is built. It describes the newest shader, on `physics/tail-fix-swell` (98acada): `Game/world/water.gdshader`, `Game/world/lake_look.gdshaderinc`, Sotavento's look `Game/maps/sotavento/sotavento_water.tres` and its sky in `sotavento.tscn`. The branch `graphics/water-look` (worktree `C:/source/WindsurfingMMZB-water-look`) was made from it for this report and for the build that follows.

# Part 1: the water (E16.S08)

## The short answer

The colours are right. On 27 November they were matched band by band to 102 drone frames of the World Cup stream ([water_look_27nov.md](../spots/sotavento/water_look_27nov.md)). What gives the game away is what happens inside those colours:

1. **The foam looks like stickers.** Every whitecap is the same flat white with a hard edge. From the drone, four in five white patches are specks of one to four pixels, and they flicker. Real foam is bubbly and streaky, it glows turquoise under the surface around it, and far away it blends into a lighter sea.
2. **The waves have no light and dark.** In real chop every small wave has a dark face and a pale back. The game's sea is evenly lit, and its texture number is half the stream's (0.10 to 0.12 against 0.18 to 0.26, measured 27 November). Part of the mirror is a fixed colour that is the same on every face, and the fine waves are a few sine waves plus a noise picture.
3. **The sky is a plain gradient.** It fills half of the follow camera's picture. It has no haze band at the horizon and no clouds, and the water mirrors that plainness.
4. **No light comes through the wave tops.** Real crests glow green-turquoise when the sun shines through them. Ours get lighter by their height only, the same from every side.
5. **The picture's finish:** the Filmic tone curve, no glow on the bright foam and glints, and no anti-aliasing for the water's fine detail, so it shimmers.

Smaller: the water mirrors only the sky (not the land, the hotel or the sails), and the stream's boards leave longer white wakes than the game's.

Every one of these is a look-only change. The waves the board floats on stay exactly as they are (decision D5). The good real-time seas all do these things the same way: Atlas (GDC 2019), Sea of Thieves (SIGGRAPH 2018) and Bruneton's ocean (2010).

**The catch is the frame.** At Sotavento the graphics card is already the limit on Max's laptop: about 30 frames a second, and the water shader got 5 to 7 ms slower on 4 December (E17.S11). The water's budget is 2 ms (E02.S07 T4). So the plan first measures what each part of today's shader costs. Then it pays for the new look partly by drawing today's fine waves and foam in cheaper ways (packages C and D).

**Measured again the same day:** on this RTX A1000 laptop, on mains power, the same scene took 7.5 ms on the graphics card (117 fps from the follow camera), not 28 to 30 ms. After the square's fix (part 2) it took 6.5 ms. So the 4 December numbers were either taken with the laptop held back (on battery, perhaps) or on another machine. E17.S11 needs measuring again before its numbers set any limit. The water's 2 ms budget for a 20-board race still holds.

## What was looked at

- The shader (695 lines), its whitecap and short-wave include, Sotavento's look and sky, and the project's graphics settings. Godot draws the water with the see-through things, because it reads the screen behind it; the anti-aliasing setting (MSAA) is off by default; the tone curve is Filmic; glow is off.
- The pictures of 4 December (`.screenshots/sotavento_wind/`, follow camera and drone, 15 to 40 kt), measured with [foam_patches.py](foam_patches.py) (below).
- The 27 November match with the stream and what it left open.
- The frame measurements of 4 December (E17.S11 in `Documentation/backlog/epics/E17-tech.md`).
- What the good real-time seas draw: the Atlas GDC 2019 slides and the Sea of Thieves SIGGRAPH 2018 talk (both read in full), Bruneton, Neyret and Holzschuch 2010, Dupuy and Bruneton 2012, a 2011 survey of ocean rendering, two Godot 4 water projects, and Godot's notes on screen-reading shaders, tone curves and skies (sources at the end).

## What the pictures show

The whitecaps measured in the water between the horizon and the HUD (`python -P Documentation/reports/water_look/foam_patches.py <pictures>`; white means brighter than 0.75, the water is 0.4 to 0.5):

| Picture | White patches | Of 4 pixels or less | Median size | Foam cover | Water brightness (spread) | Foam brightness | Edge step a pixel |
|---|---|---|---|---|---|---|---|
| Follow camera, 15 kt | 19 | 68 % | 3 px | 0.0 % | 0.43 (0.042) | 0.86 | 0.19 |
| Follow camera, 25 kt | 136 | 48 % | 5 px | 1.7 % | 0.44 (0.056) | 0.87 | 0.19 |
| Follow camera, 35 kt | 241 | 47 % | 5 px | 5.1 % | 0.47 (0.086) | 0.91 | 0.18 |
| Drone, 15 kt | 38 | 92 % | 1 px | 0.0 % | 0.41 (0.062) | 0.88 | 0.26 |
| Drone, 25 kt | 345 | 83 % | 2 px | 0.7 % | 0.44 (0.077) | 0.87 | 0.24 |
| Drone, 35 kt | 816 | 81 % | 2 px | 2.0 % | 0.48 (0.092) | 0.88 | 0.23 |

What the numbers say:
- **The foam is all one white.** Its brightness is 0.86 to 0.91 at every wind and from both cameras.
- **Its edges are hard.** The step from water (0.44) to foam (0.87) takes about two pixels.
- **From the drone most whitecaps are specks.** At a distance a whitecap smaller than a pixel is either fully white or not there at all. That is why the far sea sparkles instead of looking whiter.

Real whitecaps are very white only where they are fresh. The foam they leave behind is greyer and thinner. Around a fresh crest the bubbles under the surface make a pale turquoise halo. Far away, a whitecap covering half a pixel makes the pixel a little lighter, and that is how real far water looks.

By eye (the follow camera at 25 kt): the sky above the land is one smooth blue, darkest at the top; the horizon is a sharp line with no haze; the water is one cyan-teal with a fine even grain and no wave shapes in it.

## What good real-time seas draw that ours does not

Each idea below says what it is, what ours does today, what it would fix, and what it costs. **The costs are estimates for 1280 by 720 on Max's laptop.** They are scaled from the sources' own timings or from how much work a pixel does. They are measured in T3 before anything is kept.

### 1. Foam that looks like foam

- **What the good seas do:** Atlas draws foam as a foam picture (bubbles, holes, streaks), with its strength set by how much "turbulent energy" a crest put into the water. The energy fades and spreads over time. Foam also makes the surface rough, so it stops mirroring the sun. Sea of Thieves does the same, blurring its foam each frame so it disperses, and mixing it with artist-made foam pictures. Atlas adds a bubble colour for the air under the surface.
- **The far whitecaps:** Dupuy and Bruneton (2012) average a whitecap over the pixel it falls in. Far away the sea gets lighter by the share the whitecaps cover, and the specks go away.
- **What ours does:** the whitecaps' physics is already good:
  - the cover follows the measured law for the wind;
  - the foam left behind fades by its measured life;
  - a noise frays the edges.
  
  But the foam is drawn as the colour `foam_color` (0.93, 0.96, 0.98) mixed over the water by its share, with the share's edge set per pixel. So it comes out flat white with a hard edge, and as specks far away.
- **The change:**
  - **(a)** A tiling foam picture. It could come from a free (CC0) texture library or be made by a small tool. It sets where inside a whitecap there is foam and how bright it is: fresh foam thick and bright, old foam a grey lace.
  - **(b)** The whitecap's edge as wide as at least a pixel. A far pixel takes the share of foam it covers, as Dupuy and Bruneton do.
  - **(c)** The bubble halo: a pale turquoise under and around fresh foam (Atlas's bubble term).
  - **(d)** Foam lit like a rough white surface, with a light side and a shaded side.
- **Fixes:** cause 1 and the drone's sparkle.
- **Cost:** about 0.1 to 0.3 ms, from one or two more picture reads where there is foam. The whitecaps' physics (the cover law, the foam's life) stays as it is.

### 2. The mirror: full on each face near by, averaged far away

- **What the good seas do:** Bruneton, Neyret and Holzschuch (2010) split the sea by distance:
  - Near the camera, where the waves can be drawn, each face mirrors the sky in its own direction, with water's full Fresnel. Facing you: little mirror, the dark water body. Tilted away: a lot of mirror, the pale sky near the horizon. That is the dark face and the pale back of every wave.
  - Far away, the waves too small for a pixel are a spread of slopes. The pixel mirrors the average over that spread, which is less mirror at a glancing look than a flat sea gives.
  
  Atlas does the same with a "microfacet" Fresnel (slides 46 to 50).
- **What ours does:** the roughness already follows this split. The slopes too small for the pixels roughen the mirror, by Cox and Munk.
- **What breaks it:** the mirror's strength at Sotavento is one number for near and far (`mirror_most` = 0.22). On top of that, a fixed sky colour is added to every face (`sky_fill_color`), so each face mirrors the same colour. This was how the 27 November match got the far water's colour right. The try with the full mirror per face made the far water pale (that report, "Still different"), because the full mirror was used far away too.
- **The change:** the full Fresnel per face where the waves are drawn. The averaged Fresnel where they fade into roughness, worked out from the same unresolved slope spread the roughness already uses. The fixed `sky_fill_color` replaced by the sky in the direction the face mirrors. With the photo sky of item 4, the water shader can read the same sky picture itself.
- **Fixes:** cause 2, the near water's light and dark. The check is the texture number per band against the stream's 0.18 to 0.26, without losing the far colours matched on 27 November.
- **Cost:** a few sums a pixel, plus one sky picture read if the sky becomes a picture: about 0.05 to 0.15 ms. **This is the cheapest gain on the list.**

### 3. The fine waves from a real wave spectrum

- **What the good seas do:** Atlas and Sea of Thieves draw the small waves with Tessendorf's FFT. It sums thousands of wave components from a measured wind-sea spectrum in one go, in four bands of wavelength so nothing repeats (Atlas slide 11). Real chop comes out of that: every size at once, all running downwind at their own speeds, sharp crests and round troughs. The 2Retr0 GodotOceanWaves project (MIT licence) does the same in Godot 4 with compute shaders. It has the JONSWAP spectrum, foam from where the surface is squeezed, several bands, and Atlas's lighting.
- **What ours does:** at Sotavento the shader draws the short waves as octaves of a few sine waves each (`lake_short_waves()`). Their slopes add up to Cox and Munk's measured value for the wind, which is right. On top of that comes a noise picture stretched along the wind (`ripple_normals`, two layers). Few components make a pattern that is too regular, and sine crests are round where real ones are sharp. It is also costly, because every pixel works out every component.
- **The change:** the same slopes from a spectrum, baked once into a few tiling, looping pictures (a Python tool with numpy). The water shader reads two or three of them, turned to the wind and scaled to Cox and Munk's slope for the wind. Their small-scale averages (mipmaps) carry the slope spread, which gives the far roughness of item 2 for free (Atlas slide 58). A live FFT, as in GodotOceanWaves, is the option if a baked loop shows its repeat.
- **D5:** this is shading only. The physics' trains, the ones the board floats on, are not touched.
- **Fixes:** the regular, soft look of the chop near the camera; it helps cause 2.
- **Cost:**
  - Baked: about 0.1 to 0.3 ms for the picture reads. It may make the shader cheaper, if it replaces the per-pixel sine octaves and the noise.
  - Live FFT: Atlas measured 0.5 ms for its wind waves on an RTX 2080 at full quality. A laptop card is likely 2 to 3 times slower, so 1 to 1.5 ms, less for a detail-only version.

### 4. A real sky

- **What the good seas do:** they have a real sky above them, because the sea mirrors it. Sea of Thieves built a whole cloud system.
- **Godot's options:**
  - a photo sky (an HDRI panorama: free CC0 ones exist, e.g. Poly Haven);
  - a drawn sky with clouds and haze. Godot's sky shaders can draw clouds at half resolution, and Sky3D and others ship them.
- **What ours does:** Sotavento's sky is Godot's ProceduralSkyMaterial: two colours and a curve. The real trade-wind sky over Sotavento has a pale hazy band low down (the calima) and often clouds sitting on the Jandía hills.
- **The change:**
  - A photo sky with the sun at Sotavento's height (62 degrees, west-south-west), its horizon set to match the fog. Or a drawn sky with a haze band and a few still clouds over the land.
  - A sky that doesn't move. When a sky changes every frame, Godot re-bakes its reflections every frame.
- **Fixes:** cause 3, and it gives item 2 a sky worth mirroring. The land and the boards get the sky's light too.
- **Cost:** about 0.1 ms for a photo sky, 0.2 to 0.4 ms for a drawn sky with still clouds. Each spot needs its own sky.

### 5. Light through the crests

- **What the good seas do:** Atlas fakes the light scattered in the water with four terms (slide 52), with H the wave's height and N, V, L the surface, eye and sun directions. The first term is the green-turquoise glow of a wave top with the sun behind it; Atlas shows it with the sun at 5, 15 and 45 degrees. The rest is a soft scatter seen from above and the bubbles. Sea of Thieves blends a deep colour into a lighter "sub-surface" colour by the view angle, the sun's direction and a mask of the wave peaks.

  ```
  scatter = (k1 * H * max(0, L.-V)^4 * (0.5 - 0.5 L.N)^3 + k2 * max(0, V.N)^2) * scatter_color * sun / (1 + shadowing)
          + k3 * max(0, L.N) * scatter_color * sun + k4 * bubbles * bubble_color * sun
  ```

- **What ours does:** the crests get lighter by their height (`crest_lightening`), the same from every side and at any sun.
- **The change:** Atlas's terms on the same crest factor, with the scatter colour from Sotavento's matched shallow colour.
- **Fixes:** cause 4. With Sotavento's high afternoon sun (62 degrees) the gain is moderate and shows most when looking towards the sun. It is bigger at a low sun and at the other spots.
- **Cost:** a few sums a pixel, under 0.05 ms.

### 6. The picture's finish

- **The tone curve:** Godot 4.4 added AgX next to Filmic and ACES. ACES has more contrast and desaturates bright colours, the way film does. AgX is softer and less saturated and is the newer standard (Blender).
  - Either one would take the edge off the cyan and make the foam and glints roll off instead of clipping.
  - Either one shifts the 27 November colours, so the colours are matched to the stream again after.
- **Glow:** a little glow on the brightest pixels (sun glints, fresh foam), as a camera does.
- **Anti-aliasing:** Godot's TAA (or FSR 2) smooths the shimmer of the water's fine detail and the foam specks. MSAA, the game's setting today, only smooths the edges of objects. TAA blurs moving detail a little and can smear foam, so it would be a setting.
- **Fixes:** cause 5, and part of the sparkle.
- **Cost:** the tone curve about 0 ms; glow about 0.2 to 0.4 ms; TAA about 0.3 to 0.6 ms.

### 7. Later: the scene in the mirror, and foam that lives on the water

- **The scene in the mirror (SSR):** Godot's own screen-space reflections don't work on see-through materials, and the water is one. The known way is to march the reflection inside the water shader itself; the MIT-licensed GodotSSRWater does that.
  - It would mirror the hotel, the sails and the land.
  - On a rough sea at 25 kt the mirror is broken up, so the gain is mostly on calm water and close to the boards.
  - Cost: about 0.5 to 1.5 ms. Not now.
- **Foam that lives on the water:** Sea of Thieves keeps a foam picture of the water around the camera. The boards and the crests paint into it, and it blurs and fades frame by frame.
  - That gives long, fading wakes like the stream's. The wake was shortened on 6 November because it read as a ski track; lace that lives on the water is the fix for both.
  - It gives whitecap trails too.
  - It could replace today's way of drawing the foam a whitecap leaves behind, which works out every breaking wave at 8 earlier moments in every pixel.
  - Cost: about 0.2 to 0.4 ms, perhaps less than what it replaces. This belongs with E02.S07 T2 (the wake).

## The cost, honestly

| | ms at 1280 x 720, Max's laptop (estimates) |
|---|---|
| The whole frame at Sotavento, follow camera (4 Dec, E17.S11) | the graphics card 28.4 to 29.5 ms, about 30 fps |
| The water shader's growth on 4 December | +5 to 7 ms |
| The water's budget in a 20-board race (E02.S07 T4) | 2 ms |
| 1 foam picture, soft edges, halo | +0.1 to 0.3 |
| 2 the mirror near and far | +0.05 to 0.15 |
| 3 the fine waves, baked | +0.1 to 0.3, minus what it replaces |
| 4 the sky (photo / drawn) | +0.1 / +0.2 to 0.4 |
| 5 light through the crests | under +0.05 |
| 6 tone curve, glow, TAA | 0, +0.2 to 0.4, +0.3 to 0.6 |
| 7 SSR / foam on the water | +0.5 to 1.5 / +0.2 to 0.4, minus what it replaces |

Items 1, 2, 4 (photo) and 5 together come to about 0.3 to 0.6 ms. On a frame of 29 ms that is 1 to 2 % more, but the water is already far over its 2 ms budget. So the first step is the measurement E17.S11 T3 asks for anyway: what each part of today's shader costs. Then each package is measured before and after, on Max's laptop, from the follow camera and the drone.

## The plan

- **Step 0: measure (E17.S11 T3).** The shader's parts at Sotavento, 25 kt, follow camera and drone, each switched off in turn: the crest parts, the swell's field reads, the nearshore shape, the surf, the short waves, the whitecaps and their 8 earlier moments. This gives the price list that items 3 and 7 can save from.
- **Package A, the light:** the sky (item 4), the mirror near and far (item 2), and the finish (item 6: the tone curve and glow; TAA as a setting).
  - Check the texture and the colours per band against the stream with `tools/broadcast/water_look.py` (on `broadcast/study-27nov`).
  - Re-match the colours after the tone curve.
  - Pictures at 15, 25 and 35 kt beside those of 4 December.
- **Package B, the foam and the crests:** items 1 and 5.
  - Check with `foam_patches.py`: no specks from the drone, soft edges, fresh foam whiter than old.
  - The stream's white water share (3 to 6 %) kept.
- **Package C, the fine waves:** item 3, baked first.
  - Check the texture per band against the stream, and the shader's cost against step 0.
- **Package D, with E02.S07:** item 7, foam on the water and the long wakes; SSR only if Max misses the land in the water.

Each package ends with pictures for Max's eye (E16.S08 T3) and stops for his yes. Nothing touches `Game/sim/`. The lake (Silvaplana) and the open water keep their look unless a change is switched on for them: the new settings are off by default, as on 27 November.

# Part 2: the draw and render distance at the sea spots (E16.S09)

## The short answer

At Sotavento four things hold back the far view, and one of them is a bug.

1. **The near land and the far land don't meet (a bug).**
   - The land is drawn from two height grids: a near one (5 m steps, a 12 km square round the beach) and a far one (30 m steps, 48 km).
   - Where a hill crosses the edge of the near square, the two disagree. In the drone picture at 25 kt (`drone_25.png`, left) the hill ends in a wall, its ridge breaks off in steps, and sea and sky show through a gap under it.
   - The land's code has not changed since 20 November, so this is still there.
2. **The sea spots don't follow the Draw distance setting**, except for the camera's far plane (15, 35, 50 or 80 km).
   - The waves' shape ends 240 m from the camera at every step.
   - The land's mesh detail is fixed.
   - The setting's detail threshold works on Godot's own mesh detail, which the land's grids don't use.
3. **The far land is coarse.**
   - Beyond 5 km the near land's mesh is in 100 m steps, so the hills' outlines go blocky.
   - The far land's photo is 23 m a pixel (the near land's is 2.9 m, the beach's 1 m).
4. **The waves' shape ends at 240 m.** (Built the same day, see [the square](#the-square-round-the-camera-built-11-december).)
   - From the follow camera, a few metres up, 240 m is under one degree below the horizon, so nearly all the water in its picture is inside the wave mesh.
   - From a drone or the TV camera there is a band of flat water before the horizon, with the waves drawn as shading only.

**The haze is not the cause.**
- The fog (0.00013 a metre, set to the stream on 27 November) is a day with about 30 km of visibility (Koschmieder: visual range = 3.9 / the fog density). This assumes Godot's fog is the plain exponential, what is left of the land's colour being exp(-density x distance): its docs call the fog exponential but give no formula, so the build checks it on a picture.
- Land 13 km away (Jandía's hills) keeps 18 % of its contrast, as on a clear-ish trade-wind day. A calima day is 5 to 10 km, a very clear day 50 km and more.
- That is a choice of the day (P5's day types), not a fix.

## What sets each distance (from the code)

| What | Where | Today at Sotavento | Follows the setting? |
|---|---|---|---|
| The camera's far plane | `world/draw_distance.gd` | 15 / 35 / 50 / 80 km (Near / Normal / Far / Very far) | yes |
| The waves' shape | `world/ocean.gd` (`LAKE_RINGS`, `LAKE_LOD_REACH`) | Rings round the camera: 0.25 m cells to 20 m, doubling to 4 m cells at 240 m. A wave train keeps its shape to 9 times its wavelength (the 4 m chop to 36 m, the 32 m chop to 288 m, cut at 240 m). Beyond: the flat far plane (100 m cells), the waves as shading. | no (the open water's mesh does: 300 to 800 m) |
| The near land | `maps/height_terrain.gd`, `maps/sotavento/sotavento.tscn` | Heights 5 m over 12 km. Mesh 5 m to 1.5 km, 20 m to 5 km, 100 m beyond. Photo 2.9 m a pixel, 1 m over the 4 km round the beach. | no |
| The far land | the same | Heights 30 m over 48 km. Mesh 30 m to 15 km, 120 m beyond. Photo 23 m a pixel. Cut away where the near land is. | no |
| Where they meet | `maps/height_terrain.gdshader` | The near land's chunks hang a 25 m skirt. The far land is cut away inside the near square, less one far cell (30 m). | — |
| The haze | `maps/sotavento/sotavento.tscn` | Fog 0.00013 a metre, aerial perspective 0.5: about 30 km visibility. | no |
| Shadows | the same | to 3 km | no |
| The buildings | `maps/spots/spot_buildings.gd` | always drawn | — |
| The other boards' full detail | `DrawDistance.full_detail_m()` | 200 / 300 / 500 / 800 m | yes |

The seam's likely cause:
- Beyond 5 km the near land is drawn in 100 m steps, and the far land in 30 m steps.
- On a hillside their heights at the edge then differ by more than the 25 m skirt.
- The far land is cut away along a straight line, so the gap shows.

The build confirms it first with pictures looking along the near square's edge.

## The square round the camera (built 11 December)

Max: "there is a square around the camrea witch is way to small. i think times 4 is better or lods". The square was the wave mesh round the camera, 480 m across. Its edge showed for three reasons:
- The mesh ended at 240 m with the swell and the 32 m chop still at full height. Each train's shape fades out only at 9 to 17 times its wavelength, which for the long trains is past the edge. The open sea got an edge fade on 12 November; the sea spots never did.
- The far plane outside it drew no whitecaps where the mesh did. That is no longer a line to see, now that the edge is four times as far out.
- The far plane lay a wave height lower, so that it never shows through the mesh's troughs. And it heaved with a swell its 100 m cells cannot carry: a 40 to 50 m swell sampled every 100 m.

Built (`Game/world/ocean.gd`, `Game/world/water.gdshader`, `Game/maps/spots/spot_sailing.gd`; picture only, the physics unchanged):
- **Four times as far.** At a sea spot the mesh's rings go on to 960 m: 8 m cells to 480 m, 16 m cells to 960 m (`OceanNode.SEA_SPOT_RINGS`). The rings are the LODs: the cells double outward. Lake Silvaplana keeps 240 m, because a mesh that wide would lay water over the valley below the lake.
- **The edge lies flat.** The shape flattens over the mesh's last tenth, as on the open sea.
- **The far plane leaves out the near square.** Both are see-through, so the far plane was drawn under the whole near mesh for nothing. It now lies flat at the still water's height, with no step at the edge.

The graphics card per frame at Sotavento, 25 kt from the NNE, 1280 x 720, this laptop (RTX A1000, on mains power; `--measure=20`):

| | Before | The mesh four times as wide | And the far plane's hole |
|---|---|---|---|
| Follow camera | 7.50 ms (117 fps) | 7.82 ms | 6.48 ms (134 fps) |
| A drone 25 m up | 7.89 ms (112 fps) | 8.75 ms | 7.51 ms (118 fps) |

The mesh has 561 x 561 vertices instead of 441 x 441. A true ring layout (each ring its own band of cells, a "clipmap") would hold the same reach with fewer vertices than today's mesh. That is the next saving if the vertex work ever shows in a measurement.

**These frames disagree with 4 December's.** E17.S11 measured 28 to 30 ms on the graphics card on what its notes call Max's laptop; today the same scene took 7.5 ms on this RTX A1000 laptop. That could be the laptop on battery then (the graphics card held back), or another machine. The cost section of part 1 is to be read with this in mind, and E17.S11 measured again on mains power.

Checks: `tools/check.sh` 595 files, 0 failed. `tools/test_parallel.sh unit`: 1359 of 1360; the one red is `test_feet_press` "exactly as before", red before this change (its numbers predate the tail fix, `Documentation/reports/tail_fix/PROGRESS.md`). Pictures from 25 and 60 m up and from the follow camera, before and after: the square's line is gone, and the whitecaps thin out with the distance ([square/](square/): `before_drone60.png` against `after_drone60.png`, and `edge_compare60.png`, the edge enlarged, before above and after below). Lake Silvaplana from the orbit camera looks as before.

Seen and left for part 1: far out, the swell shows as long, regular stripes (corduroy). That is item 3's work, the fine waves.

## The plan for the distances

- **D1, the seam (a bug, about 0 ms).** Hang the near land's outer skirt down to the sea bed (`lowest_m`) instead of 25 m, and make the far land's hole a cell smaller so the two overlap. Or draw the near land's outer ring at the far land's step.
  - Check: drone pictures along the edge, on all four sides.
- **D2, the sea spots follow the setting (E16.S09 T3).** The wave mesh's ×4 is built (above); the rest is open.
  - The land's mesh ranges scaled by the step: Normal as today, half at Near, 1.5 and 2 times at Far and Very far. The 100 m step becomes 50 m where the land meets the sky.
  - The wave mesh gets one or two more rings at Far and Very far (8 m cells to 480 m, 16 m to 960 m). Those rings carry the swell's shape only; the chop stays shading.
  - Shadows to 5 km at Far.
  - The cost of each step measured from the follow camera and the drone, on Max's laptop.
- **D3, the far photo.** A sharper far photo (for example 4096 pixels, 12 m a pixel), which adds to the download (E17.S03).
- **D4, the haze as the day's (with P5's day types):** clear, normal (today's), calima.

The order: D1 first (a bug, and free), then D2 with its cost per step, then D3 if the far hills still look soft.

## Questions for Max

1. **The order.** A (sky, mirror, finish) first, then B (foam, crest light), then C (fine waves)? This is the recommendation: A is cheap and changes the most at once.
2. **The sky at Sotavento.** A photo sky (a free HDRI, real clouds and haze) or a drawn sky (clouds we place, easier to keep the same for every spot)? The recommendation is the photo sky first, to see the gain quickly.
3. **The frame.** May the new look cost a few tenths of a millisecond while step 0 and package C look for savings, or must each package pay for itself?
4. **Anti-aliasing (TAA):** a setting, off or on by default?
5. **Which looks most cartoony to you:** the foam, the sky, the colour, or the far water? One screenshot with a word on it is enough (E16.S08 T1).
6. **The land's seam (D1)** is a bug and costs nothing. Should it be fixed first, before the water?
7. **What ends too soon for you:** the land's detail, the far coast, the waves' shape, or the other boards? And from which camera (E16.S09 T1)?
8. **The haze:** keep today's day (about 30 km visibility, matched to the stream), or a clearer day by default?

## Sources

- Atlas, "Interactive Water Simulation in Atlas", GDC 2019 (AMD GPUOpen): https://gpuopen.com/gdc-presentations/2019/gdc-2019-agtd6-interactive-water-simulation-in-atlas.pdf. FFT in four bands, the BRDF from the slopes' moments, the scattering terms (slide 52), foam from the Jacobian's "turbulent energy" with blur and fade (slide 56), the far-distance fix (slide 58), timings (slide 73).
- Ang, "The Technical Art of Sea of Thieves", SIGGRAPH 2018 Talks: https://history.siggraph.org/wp-content/uploads/2022/09/2018-Talks-Ang_The-Technical-Art-of-Sea-of-Thieves.pdf. Tessendorf's FFT; the deep and sub-surface colours by view, sun and wave peaks; foam in a camera-centred buffer blurred with feedback and mixed with foam pictures; the area highlight for a low sun; the clouds.
- Bruneton, Neyret and Holzschuch, "Real-time Realistic Ocean Lighting using Seamless Transitions from Geometry to BRDF", Eurographics 2010: https://hal.archives-ouvertes.fr/inria-00443630v3. Geometry near by, the missing slopes in the normal and the BRDF far away.
- Dupuy and Bruneton, "Real-time Animation and Rendering of Ocean Whitecaps", SIGGRAPH Asia 2012 Technical Brief: https://liris.cnrs.fr/Documents/Liris-5812.pdf. The whitecap cover averaged over the pixel, foam and clear water blended by it. Read from its abstract and excerpts only, not in full.
- Darles et al., "A Survey of Ocean Simulation and Rendering Techniques in Computer Graphics" (2011): https://arxiv.org/pdf/1109.6494
- Tessendorf, "Simulating Ocean Water" (SIGGRAPH course notes 2001), the FFT sea both games build on (cited by Sea of Thieves).
- 2Retr0, GodotOceanWaves (MIT; Godot 4, compute-shader FFT, JONSWAP, foam, Atlas lighting): https://github.com/2Retr0/GodotOceanWaves
- marcelb, GodotSSRWater (MIT; SSR inside a see-through water shader, Godot 4.3 and later): https://github.com/marcelb/GodotSSRWater and https://godotshaders.com/shader/transparent-water-shader-supporting-ssr/
- Godot: the screen is copied before the see-through pass, and its own SSR leaves see-through materials out: https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html; AgX in Godot 4.4: https://www.cgchannel.com/2025/03/5-key-features-for-cg-artists-in-godot-4-4; the AgX proposal and its comparison with Filmic: https://github.com/godotengine/godot-proposals/discussions/7545; custom sky shaders, clouds at half resolution: https://godotengine.org/article/custom-sky-shaders-godot-4-0/; Sky3D (day and night, clouds): https://store.godotengine.org/asset/tokisangames/sky3d/
- Cox and Munk (1954), the slopes of the sea surface by the wind, already the shader's source for the short waves' slopes and the roughness.
- Part 2: Koschmieder's law of visibility (visual range = 3.912 / the extinction coefficient, at a 2 % contrast threshold). Godot's fog is exponential: https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html
