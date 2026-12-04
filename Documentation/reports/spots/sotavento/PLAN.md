# Fuerteventura, Sotavento: the plan (E04.S12)

Written 20 November 2026 (Claude Opus 5.5, Max's PC) after Max asked: "we do the map backlog. I want Fuerteventura Sotavento in the game, with realistic waves and swell." This file is the story's dossier (task T1), what the open data really gives (T2, probed), the design for the water, the packages in order with their Stops, and the decisions for Max. The progress log at the end is kept by every session that works on the spot.

## 1. The spot in numbers (the dossier, T1)

Sources: the 6 November research (`../spot_dossier.md`, section 2) and two papers read for this plan (section 9). Numbers marked *estimate* are not from a measurement.

| What | The numbers | Source |
|---|---|---|
| Where | Playa de Sotavento de Jandía, south-east coast of the Jandía isthmus, from Costa Calma (north-east) to the Meliá Gorriones hotel and Risco del Paso (south-west). The coast runs north-east to south-west; the sea faces south-east (about 135°) | PNOA photo, probed |
| The lagoon | A sand bar about 3 km long, about 400 m off the old cliff (2003; it is moving towards the land), with openings (bocanas) cut by the waves that the tide flows through. The lagoon floor is muddy sand, dry at spring low tide, under water at high tide: 35 to 85 cm deep around high water | Alonso et al. 2003; spot dossier |
| The beach | About 15 km of beaches, up to 800 m wide; the beach face slopes 4 % (tan β = 0.04); the bar's apex is a cuspate foreland where the bottom drops to 7 m only 100 m out (a sharp step from 3.2 m) | Marrero-Rodríguez et al. 2021 |
| The bottom outside | 50 m deep about 1500 m from the shore (3.3 % on average); seagrass meadows at 2 to 10 m; to the south (El Matorral) 100 m deep at 1000 m and two submarine canyons that start a few metres off the beach | Marrero-Rodríguez et al. 2021 (their bathymetry: the national Ecocartography of 2000 to 2001) |
| Wind | The NE trade wind (alisio), funnelled through the isthmus between the Jandía mountains (Pico de la Zarza 807 m) and the land to the north-east: cross-offshore from the left, 15 to 30 kt on normal days, 35 to 40+ kt on PWA days in July and August, gusty near the shore; best June to September | spot dossier |
| Waves outside | From the ENE and NE, small (Hs under 1 m) with short peak periods (5 to 10 s): **a short-fetch wind sea**, not ocean swell. Model point off the bar's apex (SIMAR 4051010): mean Hs 0.56 m, Ts 5.7 s; the storm wave (12 hours a year) 2.82 m, 8.8 s. Hs above 2 m only 0.17 % of the time (15 hours a year). Hs under 0.5 m 12 % of the time further south | Marrero-Rodríguez et al. 2021, tables 3 and 4 (Puertos del Estado SIMAR, 1958 to 2020) |
| Swell | Storms are rare, mostly in winter, when the waves come from the **south-west**. The big north-west Atlantic swell of the island's west coast does not reach this lee coast (the forecasts' 1 to 1.7 m, 9 to 14 s from the NW at "Sotavento Sol Gorriones" is the open ocean's, not the beach's) | the same; surf-forecast; Windfinder |
| Breaking | The breaker index measured from the wave data: γ = Hb / d = 0.87 to 0.95; the mean wave breaks in 0.85 m of water at the apex, the storm wave in 3.9 m | Marrero-Rodríguez et al. 2021, table 4 |
| Tide | Semi-diurnal; mean range 1.72 m at Fuerteventura (Puertos del Estado); springs about 2.5 m and neaps about 1 m *estimate*. The lagoon fills a couple of hours either side of high water, most at new and full moon | Marrero-Rodríguez et al. 2021; spot dossier |
| Water | 19 to 23 °C, turquoise over sand | spot dossier |
| Events | The PWA Fuerteventura Grand Slam since 1986: slalom (downwind, on the outside), Slalom X, freestyle in the lagoon, foil | spot dossier |

**What this means for "realistic waves and swell" here.** Sotavento is a lee spot: its waves are the trade wind's own chop, short and steep, growing with the distance from the shore because the wind blows off the land at an angle. Near the beach and in the lagoon the water is flat; further out the chop builds to about 0.5 to 1 m on a normal day and well over 1 m on a strong one, and **the wind's direction decides how much**: from the NNE the wind comes off the land (short fetch, flatter), from the NE it blows along the coast (long fetch, choppier), from the ENE it comes from the open sea (the longest fetch, the biggest chop). A small, longer swell runs underneath on some days, and a south-west swell in winter. On the bar the waves break at low and mid tide; at high tide the bar goes under and the lagoon fills.

## 2. What the open data gives (T2, probed today)

Probed from Max's PC on 20 November 2026 for a 12.7 x 12.3 km box (EPSG:4083, REGCAN95 / UTM 28N, the Canary Islands' frame):

| Data | Service | What came back | Licence | Verdict |
|---|---|---|---|---|
| Terrain, 5 m | IGN MDT05, WCS `servicios.idee.es/wcs-inspire/mdt`, coverage `Elevacion4083_5` | 2540 x 2453 cells of 5 m; **whole metres only**; the sea is empty (-32768) | CC BY 4.0, "© Instituto Geográfico Nacional" | Good for the hills and the dunes; too coarse for the beach, the bar and the lagoon floor (a lagoon 0.35 to 0.85 m deep needs decimetres) |
| Terrain, 2 m and LiDAR | CNIG download centre (MDT02, PNOA-LiDAR point clouds) | Not scripted: downloaded by hand per sheet through a form | CC BY 4.0 | Needed for the lagoon floor and the bar if the flight was near low tide (decision D1) |
| Aerial photos | PNOA WMS `www.ign.es/wms-inspire/pnoa-ma`, layer `OI.OrthoimageCoverage` | A clear 25 cm photo of the land and the shallows: the bar, the lagoon's channels, the bocanas; the deep sea outside is cut off (black) | CC BY 4.0, "PNOA cedido por © Instituto Geográfico Nacional" | Use it; the sea's colour is painted, as Silvaplana's far tiles are |
| Photos (regional) | GRAFCAN / IDECanarias | Not probed | Needs written permission (the OSM wiki) | Not used |
| Bathymetry | EMODnet WCS `ows.emodnet-bathymetry.eu/wcs`, coverage `emodnet__mean` | About 115 m cells, the sea and the island's land (-1834 to 789 m) | CC BY 4.0 | Good for the outside, the island's shape and the regional fetch; blind to the near-shore bar and the 4 % beach face |
| Bathymetry (fine) | MITECO Ecocartografía (2000 to 2001) | No download or WMS found | — | Not available; the near-shore profile is fitted to the paper's numbers instead (section 3) |
| Wave climate | Puertos del Estado SIMAR 4051010 (portus.puertos.es) | Not downloaded yet; the paper's tables are used | Open (attribution) | Fetch later for the day types (P5) |
| Tide | Puertos del Estado REDMAR, the Fuerteventura gauge | Not downloaded yet | Open (attribution) | The harmonic constants for P4 |

## 3. The design of the water

The game's waves today: the open water is four deep-water Gerstner waves; the lake is four wave trains of fixed length and direction whose **heights change from place to place**, grown by the wind over a fetch map from the lake's depth grid (`LakeWaves`, `LakeWaveField`, `FetchMap`; PHYSICS_SPEC 9.17, 9.18), already with depth-limited breaking (Hs at most 0.6 of the depth). Sotavento's water is the same idea made big enough for the sea, plus a swell and a tide:

1. **The depth grid**, merged from three sources: EMODnet outside (115 m), a near-shore profile fitted to the measured numbers where EMODnet is blind (the 4 % beach face, 3.2 m then the step to 7 m at 100 m on the apex, 50 m at 1500 m), and the lagoon and the bar from the LiDAR model (D1) or shaped by hand from the photo's channels. The water level comes from the tide (item 4), so the lagoon is land or water by the level, not by hand.
2. **The wind sea from a regional fetch.** The fetch map today looks only inside the map. At sea the wind has blown over far more water: the fetch is worked out on a coarse island-scale land mask (EMODnet's land, about 200 x 200 km with Gran Canaria and the African coast), then carried onto the spot's fine grid, where the near-shore land is sharp. The same SPM growth law as the lake. That alone gives the realistic picture of section 1: flat by the beach, chop growing outward, NNE flatter than NE, ENE the biggest, flat in the lagoon (its depth caps the height).
3. **The swell** as two long trains of nearly the same period and direction (for example 9.5 and 10.5 s): two such trains beat, so the swell comes in **groups and sets**, about ten waves a set every couple of minutes, as a real narrow swell does (this is the physics of wave groups, not a trick). Its height per place from linear theory: shoaling over the depth grid, the island's shelter (the swell's rays from the open ocean blocked by land), and breaking where Hs passes γ times the depth (γ 0.78 to 0.9; the paper measured 0.87 to 0.95). The swell's turn towards the beach near the shore is a cross-fade between two directions, not a change of direction inside a train (a train's direction must be the same everywhere or its crests tear).
4. **The tide** as the water level of the session: high, mid or low water, springs or neaps, from the time of day in the menu, held during a race (it moves about 7 cm in 15 minutes). The lagoon fills at high water, the bar breaks the waves at low and mid water, the shore check and the AI's shore lookout read the same level. Live tide over a long session comes later.
5. **The look**: the turquoise over sand and the bottom seen through the shallows (E02.S07 T3), the white water on the bar, the whitecaps by the existing law.

What changes in `Game/sim/` (Michiel's OK, on this branch, PHYSICS_SPEC updated, `tools/test.sh validation`): the sea's wave field with up to six trains (four of wind sea, two of swell) and a level per session; the fetch map with a far fetch from outside the map; the swell's per-place height. The open water and Silvaplana stay bit for bit as before (the tests prove it). The cost: six trains instead of four is about 50 % more for the wave query; measured with `tools/sea_bench.sh` and a 20-board race (the C++ wave query of 13 November is there if the budget breaks).

## 4. The packages, in order

The backlog's rule stays (Max, Q11): the spot list (E04.S01) and the generic pipeline (E04.S02) come before the second spot, and Sotavento is the spot that proves them.

| # | Package | Stories, tasks | What Max sees at the end | Stop |
|---|---|---|---|---|
| P0 | This plan: the dossier, the data probed, the design | E04.S12 T1, part of T2 | This file | **D1 to D5** (section 5) |
| P1 | **The spot list**: a `Spot` resource and the registry; the open water and Silvaplana as the first two spots; the ~15 hard-wired places read the list; the tests take a spot | E04.S01 T1 to T4 | Nothing changes (bit for bit), but the menus list spots | The tests and the check green; no play-test needed |
| P2 | **Sotavento's ground**: the spot config (box, frame), the adapters (IDEE MDT, PNOA photos, EMODnet, the near-shore profile, the lagoon), the terrain chunks, the depth grid; Sotavento in the spot list, sailable on today's lake chop at a fixed level | E04.S02 T1 to T4, E04.S12 T2, T3 | Sail Sotavento: the dunes, the hotel's beach, the bar, the lagoon, the Jandía ridge | **Max's look** at the shore, the lagoon and the scale |
| P3 | **The sea**: the regional fetch, the wind sea by direction, the swell's two trains with sets, shoaling, the island's shelter, breaking on the bar | E02.S03 T1, T3, T4; E02.S04 T1, T2 (without SWAN); E04.S12 T5 | Chop growing away from the beach; sets of swell; the bar breaking | **Michiel's OK** on the physics; **Max's eye** on the crest spacing, the height, the sets |
| P4 | **The tide and the lagoon**: the level per session, the lagoon filling and emptying, the HUD's tide | E02.S05 T1, T3, T4 | Sail the lagoon at high water; at low water it is sand and the waves break on the bar | Max's look |
| P5 | **The wind and the day types**: the trade wind funnelled through the isthmus, gustier near the shore, the hills' lee; the day types (a normal 20 kt NNE day, a 32 kt PWA day, a light day with a winter SW swell) from SIMAR | E03.S02, E04.S12 T4 | The menu's conditions for Sotavento | Max (and a local sailor if we find one) |
| P6 | **Beach, courses, look, AI, check**: the launch by the windsurf centre, the PWA tower, the downwind slalom and Slalom X courses outside, the lagoon's freestyle box; the water's colour; the AI on every course without groundings; the frame rate | E04.S12 T6 to T10 | The spot complete | The ten checks |

Sizes: P1 L, P2 L, P3 L, P4 M, P5 M, P6 L. Several sessions each; P3 can be built alongside P1 and P2 on open water (it needs only a depth grid to test, and a made-up beach serves until P2 lands).

## 5. Decisions for Max

- **D1 The lagoon floor.** (a) Max downloads the PNOA-LiDAR or MDT02 sheets for the beach from the CNIG download centre by hand (free, a form per sheet); the lead converts them; best if the flight was near low tide. (b) The lead shapes the lagoon floor and the bar by hand from the photo's channels and the measured numbers. (c) Both: (b) now, (a) when the sheets come. *Recommended: (c).*
- **D2 Blender on this PC.** The terrain pipeline builds its chunks in Blender 4.5 LTS (TE2: not installed here). (a) Install Blender 4.5 LTS here. (b) The lead writes a terrain builder without Blender (Python writes the chunks, or Godot meshes the height grid when the spot loads), which also helps every later spot. *Recommended: (b), unless you want Blender here for the gear and the props anyway.*
- **D3 The tide.** (a) Fixed for the session, chosen in the menu (high, mid, low water; springs or neaps). (b) Live, moving over the day. *Recommended: (a) now, (b) later.*
- **D4 The local knowledge.** Have you sailed Sotavento? If yes: the chop outside on a normal day (height, how many board lengths between crests), the swell under it, where the waves break on the bar, the gusts near the beach. If not: is there someone in the club who has?
- **D5 Who builds.** (a) This session alone, package by package (fewer tokens, slower). (b) The lead with Opus agents, two packages side by side (P1 and P3), at most three agents (about 0.3 to 0.9 M tokens each).

**Max's answers (20 November 2026):** D1 (c): the lagoon by hand from the photo now, the CNIG LiDAR later. D2: "the fastest way": the terrain is drawn from the height grid on the graphics card when the spot loads (HeightTerrain), no Blender and no meshes built offline. D3 (a): the tide fixed per session. D4: not answered yet. D5 (a): this session alone, package by package. Max also pointed out that it is the PWA World Tour's venue: the game's origin and start are at the René Egli Center (OpenStreetMap 28.13578 N, 14.24477 W, the event site at Playa Barca).

## 6. Checked against photos (20 November 2026)

Max, after the first version: "looks like the water is too low. Search and download pictures of the place and compare." The reference photos (Wikimedia Commons, not copied into the repository because of their licences; the file pages carry the authors and the licences):

| Photo | When | What it shows |
|---|---|---|
| [Luftbild Playa de Sotavento, Lagune](https://commons.wikimedia.org/wiki/File:Luftbild_Playa_de_Sotavento,_Lagune.jpg) and [51512711614](https://commons.wikimedia.org/wiki/File:Luftbild_Playa_de_Sotavento,_Lagune_-_51512711614.jpg) | 24 September 2021, 15:20, four days after the full moon (springs), high water | From above Risco del Paso looking north-east: **the whole lagoon one turquoise sheet of water up to the dunes, the bar a thin continuous strip of sand** curving out, broken only at its openings |
| [51511166127](https://commons.wikimedia.org/wiki/File:Luftbild_Playa_de_Sotavento,_Lagune_-_51511166127.jpg), [51512665394](https://commons.wikimedia.org/wiki/File:Luftbild_Playa_de_Sotavento,_Lagune_-_51512665394.jpg), [51512915455](https://commons.wikimedia.org/wiki/File:Luftbild_Playa_de_Sotavento,_Lagune_-_51512915455.jpg) | The same day, 09:24, low water | The lagoon drained (wet sand, dark mats of weed and sea grass, channels with water), the bar a wide strip of sand, the waves breaking on the outer beach; the hotel at the lagoon's north-east end |
| [Playa Barca (194563677)](https://commons.wikimedia.org/wiki/File:Playa_Barca_(194563677).jpeg), [Windsurfer kitesurfer sotavento](https://commons.wikimedia.org/wiki/File:Windsurfer_kitesurfer_sotavento_playa_strand.jpg) | High water | From the beach and from the Risco del Paso hill: shallow clear water over sand across the lagoon, windsurfers and kites on it, the bar a low spit |
| [Pájara - Playa Barca 01 to 12](https://commons.wikimedia.org/wiki/File:P%C3%A1jara_-_Playa_Barca_01_ies.jpg) | 16 March 2012, morning, low water | The drained lagoon as flat sand, the bar a wide sand strip with the sea on its outside |

**What was wrong, and why.** In the first version the game's high water showed mostly grey flats with one narrow channel. Two assumptions put the ground too high:
1. The PNOA photo the shallows were shaped from was flown **near low water** (its lagoon drained but for the channels, like the 09:24 photos), but its sea waterline had been taken as mean sea level. So the beach, the bar and everything measured from the waterline stood about 0.8 m too high.
2. The bar was a flat 1.8 m top up to 80 m wide, and the lagoon's dry and dark patches stood at 0.8 to 1.0 m. The photos show a ridge with a thin crest just above spring high water, and the dark patches are wet weed on the lagoon floor, not salt marsh. Also, the terrain model's LiDAR (older than the photos) put sand strips inside the lagoon at 2 m where the bar used to be (it moves landward about 2.3 m a year; its tip changes a lot).

**What changed in `tools/map/spot_build.py` and the config.** The photo's waterline is at `photo_waterline_m` -0.8 m (about mean low water: the mean range is 1.72 m). The bar is a ridge within 80 m of that waterline: its sea face rises at 5 %, its back falls at 6 % to the lagoon floor, its crest is capped at 1.5 m; the openings come from the photo. The lagoon floor: channels 0.2 m, wet sand and the weed 0.45 m, dry sand 0.65 m; salt marsh (1.0 m) only by the dune foot. Only ground the terrain model puts at 3 m or more is "high land" (the dunes); its 2 m strips inside the lagoon follow the photo. The terrain's colours are warmed (an aerial survey's photo is balanced to a pale grey): brightness 0.78, tint (1, 0.84, 0.64).

**Measured on the built grid** (the low ground of the lagoon's box, between -0.5 and 2 m): under water 0 % at mean low water (-0.8 m), 3 % at mean sea level, 81 % at mean high water (+0.86 m), 87 % at the game's +1.1 m, 90 % at spring high water (+1.25 m); in front of the René Egli Center the lagoon floor 0.45 m and the bar's crest 1.2 to 1.4 m over about 30 m. The same viewpoints in the game: `game_compare_hw.png` (spring high water, from above Risco del Paso, like the 15:20 photo) and `game_from_water.png` (the game's high water, from the lagoon in front of the centre at board height). Tests: `test_sotavento.gd` checks the floor, the crest, the lagoon under water at high water and drained at low water.

**Still different.** The drained lagoon at low water is greenish-grey in the game (the photo saw it wet), beige in the 2012 photos; the island's central mountains on the horizon to the north-east are outside the far grid (48 km); the photos' hotel and village are flat on the ground (no buildings yet: E05 and E04.S16).

### The PWA event site (20 November 2026, the same session)

Max: "is the start position at the PWA start?", then "find more photos of the PWA and make it recognisable". No published course map was found in the race reports (they name "the two outside gybe marks" and a "Downwind of Death"), but the event's own website has a **zone map** of the 2026 event drawn on a drone photo ([fuerteventura-worldcup.org](https://www.fuerteventura-worldcup.org/), `images/fue-zones-1.jpg`): the camera north-east of the site looking south-south-west along the beach; the Slalom course off the beach (Start well out, four gybe marks zigzagging, the Finish outside the Freestyle box); the Freestyle box close in front of the judges' tower; "Torre de Jueces & Grada" (the judges' tower and grandstand) on the beach north-east of the René Egli Center; "Carpa de competidores" (the riders' tent) by the hotels; "Carpa de día / noche" (the big tent) further north-east by the car park; the kitesurf and windsurf zones; the wind from the north. OpenStreetMap confirms the big tent: a building=tent of 1963 m2 at 574548 E, 3112851 N, 540 m north-north-east of the centre. The beach there runs 013/193 degrees, nearly straight down the NNE trade wind, so the slalom is a downwind course along the beach.

What the game has now:
- **The course** `Game/maps/sotavento/courses/pwa_slalom_x.json` (course maker format, race type slalom), laid in a frame at the judges' tower (574470, 3112700; along the beach 013 degrees, out 103): the start line 450 m up the coast and 420 to 560 m out, gybe marks 1 (starboard) to 4 (port) alternating out and in, the finish line 250 to 330 m out opposite the tower; legs of 110 to 230 m, about 920 m in all, broad reaches of about 125 degrees on alternating tacks in the 25-degree wind. **The positions are the lead's reading of a drawing, not a survey.** `tools/play.sh sotavento --course=pwa_slalom_x` races it (spots now load courses from their own folder: `Spot.courses_folder`, `RaceCourses.load_named(..., folder)`).
- **The event site** `Game/maps/sotavento/pwa_event_site.gd`: the judges' tower (scaffold, deck at 7 m, white roof, blue and yellow banners: no logos), the grandstand, twelve beach flags, thirty rigged sails on the sand, the riders' tent, 28 palms in the hotels' garden; on the water the course's buoys from the course file (red start and finish pins, yellow gybe marks, committee boats at the boat ends) and the freestyle box's red corner balls. A race on the course hides them (its own marks).
- **The buildings** `Game/maps/sotavento/buildings.json` from OpenStreetMap (363 outlines: the hotels, Costa Calma, the big tent), drawn by `Game/maps/spots/spot_buildings.gd` (white walls with rows of windows, flat roofs, tents plain white); floors from OSM where tagged, else two (bigger blocks three or four); the three hotel blocks by the centre eight, six and five floors from the aerial photos. Built by `tools/map/spot_build.py --stage=buildings` (Overpass refuses browser-like user agents, and a bigger box timed out: the box is 28.115 to 28.16 N, so the Risco del Paso village is not in yet).
- Screenshots: `game_event_drone2.png` (the drone view over the event beach: the big tent, the flags, the hotels at the end, the buoys) and `game_event_close.png` (from 220 m off the beach at board height: the tower, the flags, the riders' tent, the hotels).

**The start moved into the event area** (Max: "start more in the event area"): in front of the judges' tower, 200 m out in the freestyle box (574672 E, 3112684 N, about 5 m of water at the game's high water), a beam reach out towards the course. The depths showed that the beach ends in a rocky point about 120 m up the coast from the tower, so the freestyle box moved down the beach (170 m below the tower to 70 m above it) and the flags and the sails with it.

Still to do for the event site: the big tent's arched roof and stripes, the sponsors' banners (made-up names), the start boat's flags and the countdown, the crowd; the photos of the event (the PWA's own, copyrighted) were used for reference only and are not in the repository.

### P3: the sea made realistic, the data and the design (20 November 2026)

Max: "1 [P3]. But it needs to be realistic." So the sea is built from physics and data and checked against measurements, not tuned by eye.

**The data.**
- *Open-Meteo's marine archive* (free; the European wave models, about 9 km cells) and ERA5's wind, hourly, 2024 and 2025 (17,544 hours) at the model point 28.125 N, 14.208 W (4 km off Costa Calma). Total Hs mean 1.19 m (p90 1.68 m), the wind sea 0.38 m, the swell 0.82 m (p90 1.26 m); summer (June to September) total 1.11 m, mean period 6.4 s, winter 1.22 m, 8.6 s. The swell comes 95 % from the N, NNW and NW (the open Atlantic's), 2 % from the NNE and almost never from the east. **But the model's cells are too coarse to see the island's shelter**: the coastal study's finer hindcast (SIMAR, Puertos del Estado) finds the waves *at Sotavento* come from the ENE and NE, small (mean 0.56 m) and short (5.7 s). So Open-Meteo's sea is the open ocean's, the boundary, not the beach's.
- *ERA5's wind* there snaps to a 25 km cell over the land at Costa Calma: mean 10 kt (summer 11 kt, p90 16 kt), from the N 59 %, NNW 23 %, NNE 11 % in summer. It is the synoptic trade wind; it misses the isthmus's funnel that makes Sotavento's 20 to 40 kt days. The game's wind stays the settings' (and the day types of P5).

**What the region does to the sea** (`tools/map/spot_sea.py --check`, EMODnet over 27.4 to 29.4 N, 15.8 to 12.8 W on 500 m cells; the game's growth law at 20 kt):
- *The fetch* depends hugely on the wind's direction. Off the bar (SIMAR 10's point): from the N 4.3 km (Hs 0.35 m, Tp 2.2 s), the NNE 9 km (0.50 m, 2.8 s), the NE 71 km (1.41 m, 5.6 s), the ENE 170 km (2.17 m, 7.5 s), the E 215 km (2.44 m, 8.1 s). In front of the judges' tower the N and NNE wind has blown over 100 m of water (flat by the beach, as at the real spot), the NE over 3.3 km.
- *The ocean swell's exposure* (the share of a swell from a direction that reaches the point over water from the open ocean, its energy spread as cos^40((theta - theta0)/2)): from the N, NW and W 0.00 at Sotavento, the NE 0.04, the ENE 0.47, the E to the S 0.9 to 1.0, the SW 0.92. Off El Matorral (SIMAR 09) the W 0.72: the more exposed point, which fits its measured longer, swell-made sea (0.87 m at 9.5 s against 0.56 m at 5.7 s off the bar).

**The physical picture this gives** (and the PWA reports' "a combination of swell and short period chop"): on a NNE trade day, a short local chop over a few km of fetch (Tp 2 to 3 s, growing away from the beach) on top of longer waves from the NE and ENE that the trade wind raises in the channel between Fuerteventura and Africa and that reach the beach partly sheltered (Tp 5 to 7 s); the open Atlantic's N to NW swell does not reach it; a rare S to SW swell in winter does.

**The design.**
1. *The far fetch* (done offline: `Game/maps/sotavento/sea.json`, `far_fetch`): the open water upwind along every bearing (5 degrees apart) at points 400 m apart along the near grid's edges. The game's fetch map (`FetchMap`) starts a ray that leaves the near grid with that water, instead of zero, so the wind sea grows over the whole channel.
2. *The swell* (offline: `swell_exposure`, every 10 degrees on 200 m cells): two long trains of nearly the same period (the beat makes the sets), their height at each node the offshore swell times the square root of the exposure, times shoaling (linear theory, from the depth grid), then depth-limited breaking on the total of swell and wind sea (Hs at most 0.6 of the depth). The offshore swell of a session: the channel sea for the wind (from the NE sector, grown over the channel's fetch) and the ocean swell of the day (P5's day types; default the summer's N swell, which is then sheltered to almost nothing).
3. *The shader and the physics*: six trains (four of wind sea, two of swell) instead of four. The shader's lake functions work on four trains at a time; the swell gets a second group. Silvaplana and the open water bit for bit as before (no swell, no far fetch).
4. *The checks*: the game's Hs and period at SIMAR 10's and SIMAR 09's points for a summer trade day and for the climate's mix, against the study's means; the breaking on the bar against the breaker index (0.87 to 0.95); the crest spacing by Max's eye.

Physics (`Game/sim/`) changes for Michiel's OK on this branch; PHYSICS_SPEC.md gets a section.

**Max: "there is swell" (23 November 2026), "on most windy days"; the size from his videos later; the direction he does not know.** The first data point (4 km off Costa Calma) was too close to the island: the model's coarse cells mix in the North Atlantic's N to NW swell there. In the open channel east of Fuerteventura (Open-Meteo, 28.375 N, 13.542 W, 2024 to 2025) the swell comes **from the NNE to the NE: 15 to 60 degrees 82 % of the time**, Hs 0.64 m (p90 1.14 m), period 6.4 s; **on windy summer trade days (ERA5 wind 7 m/s or more from the N to NE) Hs 0.77 m (p90 1.44 m), 7.1 s, from 36 degrees** (30 to 45: 47 %, 45 to 60: 20 %), with the wind's own sea of 1.36 m at 4.4 s on top. North-east of the islands (29.04 N, 13.21 W) about 1.0 m at 7.3 s from the NNE. This is the trade wind's swell, raised over the Atlantic north-east of the Canaries. Through the island's shelter (the exposure at Sotavento: 0.04 from 30 degrees, about 0.2 from 45, 0.47 from 60) it reaches the beach at about 0.3 to 0.5 m on an average windy day and 0.6 to 1 m on the bigger ones (before shoaling on the bar), about 7 s, running in from the NE and ENE: Max's "most windy days" and the coastal study's ENE and NE waves of 0.56 m on average. Refraction round the island's corner and diffraction (left out of the exposure) can only add to it; Max's videos will set the size.

**The swell in the game (next):** two trains of 6.75 and 7.45 s (the beat: a set of about ten waves every 70 s), from the trade swell's direction (36 degrees by default) spread 4 degrees apart; each train's height at a node Hs_offshore / 4 times the square root of the exposure there times shoaling (linear theory, Ks = sqrt(cg_deep / cg(h)) from the depth grid), then the depth-limited breaking on the total of swell and wind sea. Default offshore: 0.8 m (the windy summer days' mean), to be set by Max's videos and P5's day types.

**Built (23 November 2026):** the swell in the game (PHYSICS_SPEC.md 9.20): two trains of 6.75 and 7.45 s from 36 degrees (sets of about ten waves), sheltered by the island (sea.json's exposure), shoaled over the bottom, breaking with the wind sea; in the physics and the shader. Measured off the bar: the trade swell 0.23 m under the NNE wind sea's 0.52 m, a total of 0.57 m (the coastal study: 0.56 m); a NW swell blocked. The swell's size out at sea (0.8 m) waits on Max's videos.

### P3: the swell bent by the bottom, like the real spot (4 December 2026)

Max: "continue the swell on the map sotavento. gather previous information then make the swell like real life on that spot" (and: "you have permission to download and instal"). Branch `spot/sotavento-swell` from `broadcast/on-sotavento` d70a529 (the newest Sotavento line, with the water set to the stream's look; neither later branch had touched the sea's physics).

**What was not like the real spot.** The swell's two trains kept one direction (36 degrees) and deep water's wavelength (71 and 87 m) right up to the beach. At the event site the beach faces 103 degrees, so the crests ran almost along the beach. A rider on the PWA course (seabreeze.com.au forum, 2023): "out into the swell and in to the beach over the back of a swell": near the course the swell runs in towards the beach. Real swell turns in the shallows (refraction), its crests close up, and it breaks on the bar and the beach.

**What changed** (PHYSICS_SPEC.md 9.21, for Michiel's review):
1. *Where it arrives from.* `tools/map/spot_sea.py` also writes the direction of the energy the island lets through (`--check`: the trade swell from 36 degrees arrives from 70 off the bar's apex, 77 at the start; a winter SW swell from 225 arrives from 217 off the bar with 72 % of its energy). In the game it arrives from 76 degrees, the ENE: as the coastal study's SIMAR model has the waves at Sotavento (from the ENE and NE). (The first try gave 43: the grid reaches over the isthmus to Jandia's Atlantic coast, open to the north; only the sea in front of Sotavento counts now.)
2. *Bent by the bottom.* Each swell train is a phase field over the depth grid (`Game/sim/swell_refraction.gd`): Fermat's principle, so Snell's law, with the wavelength of its period in each depth; its rays' spreading and the energy carried along them; where it breaks it loses that energy, so the lagoon and the water behind the bar stay flat. From the judges' tower straight out to sea (`test_sotavento.gd`):

| Out from the tower | Depth | The swell comes from | Off the beach's normal | Crests apart | Swell Hs |
|---|---|---|---|---|---|
| 100 m | 3.5 m | 108 deg | 5 deg | 34 m | 0.11 m |
| 200 m (the start) | 5.4 m | 102 deg | 1 deg | 40 m | 0.11 m |
| 300 m | 7.1 m | 93 deg | 10 deg | 45 m | 0.11 m |
| 450 m | 10.4 m | 84 deg | 19 deg | 51 m | 0.11 m |
| 700 m | 17.6 m | 77 deg | 26 deg | 57 m | 0.12 m |
| 1500 m and beyond | 43 m + | 74 deg | 29 deg | 60 m | 0.13 to 0.16 m |

3. *The white water.* Where a wave of the set reaches 0.78 of the depth under the pixel (McCowan; the coastal study measured 0.87 to 0.95 here): white on its face and behind its crest, the bigger waves of a set first, only in the grid's shallows (picture only).
4. *The period from the data.* Hour by hour over the windy summer trade days of 2024 and 2025 (Open-Meteo's marine archive in the open channel, 28.375 N 13.542 W, and ERA5's wind there at least 7 m/s from 340 to 70 degrees: 3948 hours), each hour's swell through the island's shelter for its own direction: what reaches the spot comes at **6.5 s** (out in the channel 7.1 s: the longer N to NE part is the part the island blocks), from 81 degrees off the event site and 72 off the bar, Hs (rms) 0.14 m off the event site (p90 0.23 m) and 0.23 m off the bar (p90 0.37 m). The default (0.8 m from 36 degrees out there) gives 0.16 m and 0.23 m: the size matches the hours, within the shelter's model. `swell_period_s` 7.1 -> 6.5 s.

Pictures (`.screenshots/sotavento_swell/`, not in git): `high_light_x3.png` (from 260 m over the sea towards the event beach, 8 kt and every wave three times: the swell's bands and the white water along the whole beach), `bar_midtide_default.png` (the game's default 18 kt NNE at mid tide in front of the René Egli Center: the wind's chop in rows with the small swell under it), `board_follow.png` (no white water around the hull).

**Not like the real spot yet, or not known:**
- *The size.* The shelter's straight lines leave out diffraction round the island (a lower bound). A rider says the swell made "trimming a slalom board tricky" and the PWA reports "a combination of swell and short period chop": maybe more than 0.1 to 0.2 m on the course, or that is the NE wind's own long sea (from the NE the wind blows over 65 km of the channel: Hs 1.34 m at 5.5 s off the bar). Max's videos, or Puertos del Estado's SIMAR series for the point off the bar (4051010; their download service needs an account), would settle it.
- *The wind sea's long waves* (the 64 m train, 6.4 s) feel the bottom near the beach too and do not turn yet (open item for Michiel).
- *The grid's 32 m cells* hold the last 2 m of depth in about two cells.
- *The day types* (P5): a NE day (the swell from 50 to 60 degrees: 0.3 to 0.5 of it gets through), a PWA day, a winter SW swell (from 225: 72 % of it reaches the bar).

**The size, from the spot itself (later the same day).** Max, after sailing it: **"there is no swell in game"**. It was there (at ten times its height in calm water the crests show, turning to the beach: `.screenshots/sotavento_swell/calm_x10.png`) but at 0.1 to 0.2 m on the course nobody sees it under the chop. The island's straight-line shelter of an open-ocean swell is a lower bound; the wave model has much more in the open water just off the spot. On the windy summer trade days of 2024 and 2025 (Open-Meteo's marine archive, the same 3948 hours; the channel's trade wind from 20 to 30 degrees 72 % of the time, 17 kt on average):

| Where | Longer waves ("swell") | The wind's chop |
|---|---|---|
| The open channel (28.375 N 13.542 W) | 0.82 m at 6.5 s from 33 deg | 1.12 m at 4.3 s |
| 12 km SE of the bar (28.00 N 14.15 W) | **0.72 m (p90 0.94) at 5.6 s** from 27 deg | 0.59 m at 3.2 s |
| 25 km SE of the bar (27.95 N 14.00 W) | 0.74 m at 5.9 s from 40 deg | 0.79 m at 3.7 s |

Max's answers: **"about 0.7 m"**, the crests as far apart as the data has them. So the swell is now given as it is in the deep water off the spot (`swell_at_spot`; the island's shelter is already in a wave model's numbers there): **0.7 m at 5.6 s from 60 degrees** (the coastal study: Sotavento's waves come from the ENE and NE; the wave model's 27 to 40 degrees is the open sea's, which the island turns). The bending, breaking and white water are as above. From the judges' tower:

| Out from the tower | Depth | From | Off the beach's normal | Crests apart | Swell Hs |
|---|---|---|---|---|---|
| 100 m | 3.5 m | 100 deg | 3 deg | 29 m | 0.44 m |
| 200 m (the start) | 5.4 m | 90 deg | 13 deg | 34 m | 0.47 m |
| 300 m | 7.1 m | 79 deg | 24 deg | 37 m | 0.49 m |
| 450 m | 10.4 m | 68 deg | 35 deg | 41 m | 0.54 m |
| 700 m | 17.6 m | 60 deg | 43 deg | 44 m | 0.64 m |
| 1000 m and beyond | 27 m + | 58 deg | 45 deg | 44 m | 0.69 to 0.70 m |

On the course it is 0.44 to 0.54 m (in the sets up to about twice that, crest to trough): turning, its crests spread along the beach. If the course itself should carry 0.7 m, that is 0.95 m off the spot (the wave model's bigger days, its p90): one number, `swell_hs_m`. Pictures: `drone_default_spot.png` (the default 18 kt: the swell's long bands under the wind's rows of whitecaps).

**The chop (later still).** Max: "check the way chop is build it seems to small". The growth law gave the right chop but the waves did not carry it: in the usual NNE trade the chop on the course is short (Hs 0.2 to 0.3 m at 1.6 to 2.0 s, crests 4 to 6 m apart), and Sotavento's wind trains were 64, 32, 16 and 8 m long (chosen on 20 November for a NE wind's long channel sea), so most of the chop was only the picture's shading. Measured at the course (the start, the finish, marks 1 and 4, the start boat), the share of the law's Hs the waves carry:

| Wind | Trains 64, 32, 16, 8 m (before) | Trains 32, 16, 8, 4 m (now) |
|---|---|---|
| 18 kt NNE | 19 to 40 % (mark 4: 65 %) | 81 to 92 % |
| 20 kt NNE | | 83 to 93 % (0.18 to 0.28 m) |
| 25 kt NNE | 34 to 81 % | 87 to 94 % |
| 20 kt NE | 85 to 91 % | 96 to 98 % |
| 20 kt NE, off the bar (5.5 s) | 99 % | 78 % |
| 20 kt ENE (6 to 7 s; never in the windy summer hours) | 91 to 98 % | 46 to 62 % |

Pictures: `board_chop.png` and `drone_chop.png` (the default 18 kt: more relief and many small whitecaps). The law itself (the wind at 10 m as it is) stays as it is for all water, an open item for Michiel.

**The chop riding on the swell (the evening).** Max: "combine chop with swell", then "chop rides on the swell" (PHYSICS_SPEC.md 9.22). A short wave on a long one is squeezed shorter and made higher on the long wave's crest (Longuet-Higgins and Stewart 1960). The squeeze was already in the Gerstner sum (the swell moves the chop with its orbits); now the height too: each wind train times 1 + A K sin(theta) of the swell's trains, in the physics and the picture. At the start over two minutes of sets: 0.956 to 1.044 times its own height (9 % more on a set's crests than in its troughs, about 13 % steeper with the squeeze): the theory's size for a swell this gentle (each train about 2 % steep). Also found and fixed: since 23 November the picture took the swell's slopes twice (the swell looked twice as steep as the physics has it); `drone_chop_on_swell.png` is the corrected look.

**Short-crested chop (late evening).** Max: "the waves are really clean. in real life its a bit messier. how we going to tackle this"; asked what looks too clean: "long straight crests, do research yourself", and chose short crests in the physics too (PHYSICS_SPEC.md 9.23). Near the board each chop train was one wave with endless straight crests. Now each is three parts sharing its energy, the train and one each side, turned by the measured spreading of wind waves (Donelan, Hamilton and Hui 1985, with Banner's extension; the picture's distant shading already used it): 42, 27, 21 and 33 degrees for the 32, 16, 8 and 4 m trains, and a little longer and shorter. Along the crests of the strongest chop (4 m) the surface's correlation falls to 0.22 within half a wavelength and 0.02 within one (one part: 1.00 for ever). Pictures: `close_short_crests.png`, `board_short_crests.png`.

| | One part a train | Three parts |
|---|---|---|
| Trains the physics floats on | 6 | 14 |
| A board's physics a tick (editor build) | 2.83 ms | 3.82 ms |
| Eight boards side by side on threads | 11.6 ms | 12.3 ms |
| Beam reach heading out, 18 kt (flat: 14.9 m/s) | 12.5 m/s | 10.1 m/s |
| Broad reach heading out (flat: 12.3 m/s) | 8.5 m/s | 8.3 m/s |

On the beam reach the long-crested chop from 25 degrees ran along the board's track; short-crested, the board crosses chop all the time. How fast a board should go in this chop is the hull's physics: for Max's feel and Michiel's review.

**The swell rears up towards the beach (night).** Max: "the swell grows when getting closer to the beach. please research this implement it" (PHYSICS_SPEC.md 9.24). It shrank on the way in: linear shoaling first lowers a 5.6 s swell (0.91 times at 7 m), and this stretch of beach is a shallow bay that spreads a swell coming in at 45 degrees (Kr 0.70 at the start; headlands focus, bays spread). Added from wave theory: the shallow water's flat orbits (the water moves sideways a / tanh(kh): twice its rise and fall at 2 m), Stokes' second harmonic (crests up, troughs lifted; 3 % of the wave at 5 m, 17 % at 2 m, at most a quarter), and the swell's own breaker index (its set waves break at 0.9 times the depth, as measured at Sotavento, not at the random sea's 0.6). Out from the judges' tower in nearly no wind, the highest crest: 0.24 m 200 m out (5.4 m deep), 0.23 m at 100 m, 0.27 m at 45 m (2 m deep), the crests 34, 29 and 22 m apart: they rise and peak in the last stretch, twice as steep as on the course. Not built: nonlinear shoaling (Shuto's formula unchecked, found above the measurements). If the swell arrives from 76 degrees (the shelter's direction) rather than 60, the bay spreads it less: Hs 0.56 m at the start, the crest 0.34 m at 45 m out.

## 7. Progress log

- 20 November 2026 (Claude Opus 5.5, Max's PC): P0. The dossier from two papers (the Jandía beaches' erosion study with the SIMAR wave climate, the barrier's geomorphology); the data probed (IGN MDT05 by WCS: 5 m but whole metres, the sea empty; PNOA photos by WMS: good on land and the shallows; EMODnet: 115 m with the island's land); the design of the water; the packages. Branch `spot/sotavento` from main 19ec1cc. The probe scripts stay in the session's scratchpad until P2 turns them into the adapters.
- 20 November 2026, later the same session: **P2's first version, sailable** (with the lean start of P1: a `Spot` resource, no registry yet). `tools/map/spot_build.py` with the config `tools/map/spots/sotavento.json` downloads and builds the spot in 16 s: the IGN MDT05 (5 m) and MDT25 (25 m) by WCS, EMODnet by WCS, the PNOA photos by WMS (near 3 m, detail 1 m over the lagoon and the launch, far 23 m); the near grid 2400 x 2400 at 5 m over 12 km (heights above mean sea level: the land from the MDT, the near shore from the measured profile, EMODnet further out, the lagoon and the bar from the photo's colours: water, wet sand, dry sand, salt marsh, the open sea found by spreading from deep water with the bar's openings closed), the far grid 1600 x 1600 at 30 m over 48 km; 21 MB in all (LFS). In the game: `HeightTerrain` (`Game/maps/height_terrain.gd`, `.gdshader`) lifts shared flat grid meshes by the 16-bit grid on the graphics card (three detail levels a chunk, skirts, the far terrain leaves a hole for the near one, the seabed fades from the photo to sand below 2 m, the photo at 0.72 brightness); `SpotSailing` (`Game/maps/spots/spot_sailing.gd`) sails a `Spot` (`Game/maps/spots/spot.gd`, `Game/maps/sotavento/spot.tres`): the environment at the session's water level (`EnvironmentConfig.water_level_m`, new, for Michiel), the settings' wind from the spot's 25 degrees, the spot's own sea always on (today's lake law over the grid's fetch, trains 32/16/8/4 m on 32 m cells), the mini map; the start menu's row "Sail on Lake Silvaplana | Sotavento", `tools/play.sh sotavento`. Measured: the sea built on 379 x 379 cells, crests up to 27 cm at 18 kt and 47 cm at 30 kt (the fetch stops at the grid's edge: P3); 88 fps in the editor build at 1280 x 720 (3.3 M triangles, the graphics card 10.7 ms). Tests: `test_sotavento.gd` (10), unit 1127/1127, check 534/0. Screenshots in `.screenshots/sotavento/`. Not verified: how it feels to sail, the scale of the beach from the water (Max's look, P2's Stop).
- 20 November 2026, the same session: Max: "looks like the water is too low". Checked against photos of the place (section 6): the shallows were measured from a low-water photo as if it were mean sea level, and the bar was too broad and high. Fixed in `spot_build.py` (the photo's waterline -0.8 m, the bar a thin ridge, the lagoon floor lower, the 3 m rule for high land) and the terrain's colours warmed; the lagoon is now one sheet of water at high water and drained at low water, as the photos show. `test_sotavento.gd` 11 tests.
- 4 December 2026 (Claude Opus 5.5, Max's laptop, alone): **the swell bent by the bottom** (section 6, the last P3 part; PHYSICS_SPEC.md 9.21), on `spot/sotavento-swell` from `broadcast/on-sotavento`. `SwellRefraction` (new), `SwellExposure.arrival_from_deg()`, `spot_sea.py` writes the arrival direction (sea.json regenerated, its old fields unchanged), `LakeWaves` and `LakeWaveField` take the swell from the refraction, the shader draws the same and the white water where it breaks; the period 6.5 s from the channel's hours. Tests: `test_swell_refraction.gd` (5, against Snell's law), `test_sotavento.gd` 24 (5 new; and `GameSettings.path`, the test's guard for the player's settings file, which never worked: it used a field that does not exist). The map tool's Python packages installed on this laptop (scipy, tifffile, pyproj, in the user's site: run the tool without `-I`). Later: Max: "there is no swell in game" (0.1 to 0.2 m on the course); the swell now given off the spot from the wave model and Max's "about 0.7 m" (`swell_at_spot`; 0.7 m at 5.6 s from 60 degrees; 0.44 to 0.54 m on the course).
- 20 November 2026, the same session: Max: "find more photos of the PWA and make it recognisable". The event's zone map of 2026 (section 6) placed the course, the judges' tower, the tents; built: the PWA Slalom X course file (racable with `--course=pwa_slalom_x`), the event site (tower, grandstand, flags, sails, riders' tent, palms, buoys, committee boats), 363 buildings from OpenStreetMap. `test_sotavento.gd` 14 tests, unit 1131/1131, check 536/0.

## 8. Token ledger

| Session | Work | Agents | Tokens (about) |
|---|---|---|---|
| 20 Nov 2026 | P0 (this plan) | 1 web-fetch (failed on the repository's page) | the lead's own context |
| 20 Nov 2026 | P2 first version (sailable), the lean start of P1 | none | the lead's own context |
| 20 Nov 2026 | The photo check (section 6): the water level fixed | none | the lead's own context |
| 20 Nov 2026 | The PWA event site, the course, the buildings (section 6) | 2 web-fetch (race reports; 38 k tokens) | the lead's own context |
| 4 Dec 2026 | P3: the swell bent by the bottom (section 6) | none | the lead's own context |

## 9. Sources

- Marrero-Rodríguez, N., Casamayor, M., Sánchez-García, M. J., Alonso, I. (2021). Can long-term beach erosion be solved with soft management measures? Case study of the protected Jandía beaches. *Ocean and Coastal Management* 214, 105946. ULPGC repository, handle 10553/112342. The wave climate (SIMAR nodes 40500009, 4051010, 4052011), tables 3 and 4, the bathymetry (section 4.5), the tide (section 3.5).
- Alonso, I. et al. (2003). The Sotavento barrier and lagoon, in *II Jornadas Canarias de Geología*, Las Palmas. ULPGC repository, handle 10553/502.
- `Documentation/reports/spots/spot_dossier.md`, section 2, and its sources (sportif.travel, windsurfingukmag, continentseven, windfinder).
- The services: https://servicios.idee.es/wcs-inspire/mdt ; https://www.ign.es/wms-inspire/pnoa-ma ; https://ows.emodnet-bathymetry.eu/wcs ; https://centrodedescargas.cnig.es ; https://portus.puertos.es
- Surf and wind forecasts for the swell's direction: https://www.surf-forecast.com/breaks/Sotavento ; https://www.windfinder.com/forecast/fuerteventura_sotavento_sol_gorriones
