# Video analysis: index

Real windsurfing videos that Max picked for the game: the physics of the sail, the board
and the water, plus the map's look and the sailor's control. Each video gets a report here
(`<nn>_<name>.md`) with the findings. The downloaded videos and all their frames live
outside git, in `C:/Users/Max de Dikke/source/WindsurfingMMZB-videos/` (other people's
videos: private study only, never pushed).

Method: download, cut where Max says, frame grids, read the grids with Max first, then
measure. Numbers read off a single camera view are labelled as estimates. The tools are in
`tools/video/`: `analyse.py` (the automatic pass: shots, segments, jump/gybe/straight, water
state, timeline chart, one grid per segment), `video.py` (fetch, info, grid with `--crop`,
frames), `frame_motion.py` (cuts and copied frames) and `sample_colours.py` (median colours in
named boxes), `grid_overlay.py` (labelled pixel grid for reading points), `front_view.py`
(rig lean and board tilt from a camera ahead), `front_bounce.py` (legs over chop), `side_pitch.py`
(pitch against a level line), `reality_check.py` + `reality_cases.json` (the game against the videos),
`subtitles.py` (every video's subtitles and page as text, no video: [SUBTITLES.md](SUBTITLES.md)).
Progress and pitstops: [PROGRESS.md](PROGRESS.md).

**The main write-up is Max's Claude Doc "Windsurf video analysis"**
(https://claude.ai/artifact/XBjFrrT4r9poau2DYbGnQP, private to Max's account): the method, the
labels, every video, the comparison tables and the ideas for the game. The files here are the
in-repo record.

| # | Video | Where | Conditions | Gear | Status |
|---|---|---|---|---|---|
| 01 | [yWc4jUGIm7c](https://youtube.com/shorts/yWc4jUGIm7c) | Sotavento, Fuerteventura | 35 kn, chop and swell | ~62 cm board, ~5.6 race sail | [report](01_sotavento_speedrun.md), Max's answers in (25 Nov) |
| 02 | [8lpLPppvjso](https://www.youtube.com/shorts/8lpLPppvjso) | Puerto Rico (its description, found 14 Dec) | 20-25 kn, medium to low chop | 62 or 72 board, 6.5 or 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 03 | [gkgseKC4zZ4](https://www.youtube.com/shorts/gkgseKC4zZ4) | Netherlands, behind a small dam | 30 kn, flat water | 50 cm wide board, 6.0 freerace sail | deep analysis 25 Nov (in the doc) |
| 04 | [Zk0aWEaSgOg](https://www.youtube.com/shorts/Zk0aWEaSgOg) | Gruissan, Defi Wind | 30-40 kn, medium to low chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 05 | [aOh4VOciz3E](https://www.youtube.com/shorts/aOh4VOciz3E) | Tenerife | 25-30 kn, medium to low chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 06 | [S64Vlm8PLOY](https://www.youtube.com/shorts/S64Vlm8PLOY) | Turkey (its title, found 14 Dec) | 20-25 kn, low to medium chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 07 | [UE9JXU4x1b4](https://www.youtube.com/shorts/UE9JXU4x1b4) | Norway (its description, found 14 Dec) | 15-20 kn, low chop | 72 board, 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 08 | [eRZbrmupYwo](https://www.youtube.com/shorts/eRZbrmupYwo) | Bonaire | 20-25 kn, low chop | 72 board, 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 09 | [FfcK6OPow3Y](https://www.youtube.com/watch?v=FfcK6OPow3Y) | Geraldton, Western Australia | at sea with swell | 60 cm wide slalom board | planned 14 Dec, not downloaded |
| 10 | [h7bJeJLOQGg](https://www.youtube.com/watch?v=h7bJeJLOQGg&t=150s) | Geraldton, Western Australia | at sea with swell, speed sailing | 60 cm wide board | planned 14 Dec, not downloaded |
| 11 | [KN2_TJFyRo0](https://www.youtube.com/watch?v=KN2_TJFyRo0) | probably the Oostvoornse Meer, Netherlands (the page's keyword "oostvoorne") | high wind, lake chop | 62 cm wide board; FMX Invictus 98 (98 litres), S2Maui Venom-X 6.7 (description) | planned 14 Dec, not downloaded |
| 12 | [1336YmXFVb0](https://www.youtube.com/watch?v=1336YmXFVb0) | La Nautique, Étang de Bages, France | rough, a choppy lagoon in an onshore wind; a jump | 62 cm wide board; FMX Invictus 98 and 88 (litres), AC-1 6.0 (description) | planned 14 Dec, not downloaded |
| 13 | [_GfYQt8KGeM](https://www.youtube.com/watch?v=_GfYQt8KGeM) | Łeba, Baltic Sea, Poland | "22, 26 knots, maybe 28" (said at 0:12); 25-30 kn, big waves, very choppy (description) | Starboard iSonic 60, 91 litres (said at 0:21), NeilPryde RS Racing EVO XVI 5.6, a 27 fin (GV-27) | planned 14 Dec, not downloaded |
| 14 | [1YTkBzLNTtE](https://www.youtube.com/watch?v=1YTkBzLNTtE) | Sotavento, Fuerteventura (PWA training, 2019) | unknown | 60 cm wide boards, race sails; riders Antoine Albeau and Martin Hovda (the page's keywords) | planned 14 Dec, not downloaded |
| 15 | [L7L2ePDd2uo](https://www.youtube.com/watch?v=L7L2ePDd2uo) | Soma Bay, Egypt: the outer reef along a sandbank, so shallow that "you can actually only go when you're planing" (said at 12:38, 15:13) | "fully overpowered" (title), "the wind has kicked in" (15:21); slow motion | an 85 cm wide slalom board, 139 litres (said at 9:49 and 18:01: "way too big, I was on the limit"), a 7.4 sail (9:53) | planned 14 Dec, not downloaded |

01 to 08 are all shorts from Nico Prien's channel (posted 5 to 20 Nov 2026): the "GER-7" sailor
of 01, 05, 06 and 07 is Nico Prien. Every video's title, description, chapters and spoken words:
[SUBTITLES.md](SUBTITLES.md).

## Where to look: a question and the videos that show it

Max, 14 Dec 2026, for the whole project: when something about the real thing is unclear (his
examples: the sail's twist, a rider's stance that looks odd), find the videos and the moments
that show it and analyse those, before asking him. Use the videos we have; this needs no new
downloads. Ask Max only what is left, with what was tried. This table is where to start. The
times are seconds into the video (minutes:seconds for 09 to 15), with the camera's view; 01 to
08 come from the Claude Doc's sections and PROGRESS.md, 09 to 15 from their pages and speech
only (not seen yet). Add a row or a moment whenever a video answers something.

| Question | Videos and moments (view) | Measured so far, and the tool |
|---|---|---|
| The sail's twist and the mast's bend | 07 0-14.5 s, drone straight ahead (the best view so far); 01 shots A-B 0-11.2 s, drone (the top twists open in the gusts, by eye); 05 3.6-5.6 s, a boom camera close to the sail; 04 9-30 s and 06 0-13.5 s from the side (the sail's depth, the foot closed). To see: 14 (Max: "twist of sail is good visible"), 15 (slow motion, overpowered), 13 | 07: 15° off the centreline just above the boom to 25° at 57 % of the luff, head twist about 20° (16-26), the mast 0.2 m to leeward at 1.8 m above the boom; `sail_flex.py` |
| The rider's stance and body line | 02 0-21 s, drone beside (34° at 5 s to 43-45° at 10-14.5 s: the edge of control); 05 8 s "sheet in" against 34.5 and 36.5 s "sit down in your harness", and the studio 18.3-33.3 s; 07 1-7 s from ahead; 08 2.8-3.2 s from the side at water level; 03 4-17 s from ahead and to the side; 01 11.2-12.4 s (one hand). To see: 15 (slow motion; Nico Prien, the explainer of 05), 14 (pros), 13, 11 (60 fps) | body line 38° against 67° (05), 53-59° (07), 60-65° (08); joints and the forces at 07 1/3/5/7 s and 08 2.8 s (knee 129°, hip 102°, trunk back 20°); `sailor_forces.py`, the body tracker `pose_track.py`; 19 Dec 2026, the stance's targets from 14 frames (04 10/20 s, 05 9.5/10.5/34.5/36 s, 07 1/3/5 s, 08 2.6-3.2 s, 14 0:52): [videos_stance.md](../stance/videos_stance.md), `tools/stance/video_stance.py` |
| The harness lines and the hands | 05 3.6-5.6 s, boom camera; 07 (the lines taut); 15 10:14-10:55 (Nico Prien sets up his lines: said) | the lines carry the load, the hands guide (05); the pull 0.87-0.94 of the weight (07) |
| The rig's rake and windward lean | from the side: 08 2.8-3.2 s (water level, the cleanest), 04 16 and 20 s, 06 3/7/11 s (from higher up); from ahead: 07 2-14.5 s; 02 after 10 s (raked back and to windward) | rake 33-36° (08, 04), 38-41° (06, camera height); lean median 27.9° (07); `grid_overlay.py`, `front_view.py`; 19 Dec 2026: rake 22-39° by view, the lean as seen on 07 21-30° on the lower mast and 14-19° to the highest point seen (the top bends off), 14 at 0:52 from astern 26° (an FPV drone, its yaw unknown): [videos_stance.md](../stance/videos_stance.md) |
| The wet length, the nose and the board's pitch | 04 6 s and 9.5-30.2 s, side from a boat; 06 11 s, side; 02 10.0-10.6 s (the nose's underside); 07 (wet behind the feet, from ahead); 05 13.2-13.9 s, board camera. To see: 15 (a big board flying on a big fin), 13 (big chop), 09 and 10 (swell) | wet length 0.5-0.7 m (04), about 0.5 m (06); nose 20-25 cm clear (06); pitch 1.5-1.9° spread at about 1.5 Hz (04); `side_pitch.py` |
| Heel (railing) | 07 0-3.9 s, from ahead | about level, median 1°; `front_view.py` |
| The legs over chop | 07, every frame, from ahead. To see: 11 (lake chop, 60 fps), 13 | legs 1.6-3.0 cm, the body 0.71 of the board's up-and-down; `pose_track.py`, `front_bounce.py`, `leg_sweep.py` |
| Gybes: the flip, on or off the plane | 01 12.8-14.6 s; 02 22.6-25.4 s; 03 17.2-21.4 s; 08 8.0-9.25 s (far). To see: 11 (60 fps) | flip 0.6 s planing (01, 02), 1.6 s with 1.5 s off the plane (03), about 0.75 s (08) |
| Jumps and landings | 01 17.8-20.15 s, drone. To see: 12 (Max: "a jump") | 2.35 s in the air, the rig flat 18.3-19.8 s, lands tail first and planes on |
| Crests and swell (the dive after a crest, E01.S05) | 01 shot E 14.9-17.2 s (between the swell lines), shot F 17.3-17.8 s (runs at a crest). To see: 09, 10, 13 | not measured yet |
| The wind's direction and strength, and the fetch | 01 (which side of the sail the camera sees, spray drifting 1.5 s, crests feathering); 03 (mid-gybe the board points dead downwind; whitecaps by the dam); 04 (offshore, dense short chop); what the riders say (13 at 0:12; 15 on the Red Sea's north wind at 1:34 and Soma Bay at 8:11) and the descriptions ([SUBTITLES.md](SUBTITLES.md)) | 01 offshore; 03 whitecaps 0.7-1.3 % in the lee, 14.3 % beyond the dam |
| Speed | none yet: no crossing shot with a fixed point. To see: 10 (speed sailing from a GoPro: a GPS on screen?), 15 ("the boat is having a hard time keeping up", 13:35) | none; 04's caption claims 70 km/h |
| Overpowered: the edge of control | 02 10-21 s; 04 (30-40 kn on a 5.6). To see: 15 ("way too big, I was on the limit": 139 litres) | 02's body line 10° further out after 10 s |
| The fin and shallow water | 08 (Lac Bay, waist-deep). To see: 15 (Soma Bay: off the plane "you get stuck with the fin on the floor", 15:18) | — |
| The water's and the land's colours (the maps) | every video's colour table in the doc (01 Sotavento the fullest). To see: 14 (Sotavento again), 09 and 10 (Geraldton), 15 (Soma Bay), 11 (a Dutch lake) | `sample_colours.py` |

## 01: Sotavento speed run (added 25 Nov 2026)

Max's context, as he sent it:

```
URL:        https://youtube.com/shorts/yWc4jUGIm7c
Where:      Sotavento, Fuerteventura
Conditions: 35kn chop and swell
gear:       +-62cm board   +-5,6 race sail
What:       speedrun inbetween the swells just of the sandbank in sotavento.
Cut:        full video
Look at:    for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig
```

## 02 to 07 (added 25 Nov 2026)

Max's context, as he sent it. The first two entries share one link: Max then sent the Bonaire
link (https://www.youtube.com/shorts/eRZbrmupYwo, "this is bonaire"). So the first entry is 02
(8lpLPppvjso, spot unknown) and the second (Bonaire) is 08 (eRZbrmupYwo).

```
URL:      https://www.youtube.com/shorts/8lpLPppvjso
Where:    unknown
Conditions: 20-25kn, medium to low chop
gear:     62cm or 72 board   6,5 or 7,4 race sail
What:     speedrun downwind flying the board on the edge of control.
Cut:      full video
Look at:  . look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/8lpLPppvjso
Where:    bonaire
Conditions: 20-25kn, low chop
gear:     72 board   7,4 race sail
What:     crosswind little downwind flying the board on the edge of control. fly by
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/gkgseKC4zZ4
Where:    Netherlands behind a small dam
Conditions: 30kn, flat water
gear:     50wide board   6 freerace sail
What:     speedrun downwind flying the board on the edge of control. stand stil shot. with a gybe at the end
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/Zk0aWEaSgOg
Where:    gruissan at defi wind
Conditions: 30-40kn, medium to low chop you see the beach
gear:     62 wide board   5,6 race sail
What:     crpsswind flying the board on the edge of control. filmed with boat
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/aOh4VOciz3E
Where:    tenerife
Conditions: 25-30kn, medium to low chop you see the beach
gear:     62 wide board   5,6 race sail
What:     tutorial video of control by nico prien
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/S64Vlm8PLOY
Where:    unknown
Conditions: 20-25kn, low to medium chop
gear:     62 board   5,6 race sail
What:     crosswind little downwind flying the board on the edge of control.filmed by boat
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig

URL:      https://www.youtube.com/shorts/UE9JXU4x1b4
Where:    unknown
Conditions: 15-20kn, low  chop
gear:     72 board   7,4 race sail
What:     crosswind little upwind flying the board on the edge of control.filmed by drone from the front to see railing and wet area of board
Cut:      full video
Look at:  for the map project. look at the area and colors of the sea and sand For the physics: look for wind water and sail reactions. for the sailor look at controlling of the whole rig
```

## 09 to 15 (added 14 Dec 2026): planned, not downloaded

Max, 14 December 2026: "new video links. for the video analys. not to download now but for more
informatio to download later", then "do all no analyze yet only plan and save push commit
backlog". So these seven are only planned: nothing is downloaded, nothing is measured. The
backlog story is E01.S25; the order and the focus per video are in [PROGRESS.md](PROGRESS.md),
"Batch 2". Max's numbers 1 to 7 are 09 to 15 here.

Max's context, as he sent it:

```
1. https://www.youtube.com/watch?v=FfcK6OPow3Y
slalom 60cm wide. at sea with swell

2. https://www.youtube.com/watch?v=h7bJeJLOQGg&t=150s
also 60cm wide. at sea with swell

3.https://www.youtube.com/watch?v=KN2_TJFyRo0
62cm wide at a lake

4. https://www.youtube.com/watch?v=1336YmXFVb0
62cm wide rough conditions with a jump

5. https://www.youtube.com/watch?v=_GfYQt8KGeM
isonic 60 waves at sea

6. https://www.youtube.com/watch?v=1YTkBzLNTtE
fuerte training 60cm wide. twist of sail is good visible
7. https://www.youtube.com/watch?v=L7L2ePDd2uo
big board big fin flying
```

What each video's YouTube page says (read on 14 Dec 2026 from the public page and its
description; no frame has been seen yet, so nothing here about the pictures is checked):

| # | Title, channel, year | Length | Camera (from the page) | Gear and wind (from the description) |
|---|---|---|---|---|
| 09 | "Geraldton Windsurfer's Paradise", Paul van Bellen, 2024 | 4:17 | his kit list: a DJI Mavic 3 Pro drone, a GoPro 11, a phone | not given |
| 10 | "Speedsurfen in Geraldton", Paul van Bellen, 2023 | 5:00; Max's link starts at 2:30 | the same kit list | not given |
| 11 | "High wind slalom at local lake - Drone view", BBLSURFER, 2025 | 2:21, up to 60 frames a second | drone | FMX Invictus 98 (litres), S2Maui Venom-X 6.7; "alone on my local lake early morning" |
| 12 | "Windsurf slalom spot - La nautique - Bages France - Marin wind backup spot", BBLSURFER, 2024 | 1:16 | not given | AC-1 6.0, FMX Invictus 98 and 88 (litres); the Étang de Bages south of Narbonne in a Marin (onshore) wind, "pretty choppy" |
| 13 | "25knost and big waves on iSonic 60 with NP 5.6 in Łeba", Wojtek Brzozowski, 2025 | 11:08 | not given | Starboard iSonic 60 Wood 2025, NeilPryde RS Racing EVO XVI 5.6, GV-27 fin; 25-30 knots, "very choppy and wavy" |
| 14 | "2019 Fuerteventura PWA Grand Slam training (fast drone vision)", RED- FPV, 2019 | 3:43 | an FPV racing drone (a wide lens) | not given; the PWA riders' training at Sotavento |
| 15 | "Super slowmotion windsurfing - Fully overpowerd in Egypt", Nico Prien, 2025 | 19:02 | Sony A7rV and Insta360 cameras; slow motion | not given; Nico Prien is also the explainer in video 05 |

The 98 and the 88 in the boards' names are their volumes in litres, not their widths (Max, 14 Dec
2026): the board is 62 cm wide, as Max said. Video 12 names two boards (the 98 and the 88 litre);
which one is in a shot does not matter (Max, 14 Dec 2026: "doesnt matter shit 98 or 88"), so it
is not read. The board's length (the scale for every measurement, as 233 cm was in 04 and 06)
comes from the maker's data.

The plan per video (what Max asked for, what the view should allow, the backlog it feeds):

- **09 and 10, Geraldton, at sea with swell.** The board over swell: the pitch and the heave
  against the swell's period (`side_pitch.py`; the legs with `pose_track.py`), and the rake, the
  rig lean, the wet length and the body line as in 02 to 08. The crests and what the board does
  after one, for E01.S05 (the dive after a crest, which waits on exactly such a side view). 10 is
  speed sailing from 2:30: if a GPS speed shows on screen or is said, it is a speed point for the
  reality check's speed case (E01.S13).
- **11, a lake, drone, 60 frames a second.** Lake chop like the game's Silvaplana: the legs and
  the pitch over chop against `tools/lake_matrix.sh` (E01.S07), and every gybe timed to a
  sixtieth of a second (the flip; on the plane or off it; E01.S09).
- **12, Bages, rough, a jump.** The jump frame by frame: the take-off from a crest, the time in
  the air, the board's pitch in the air and the landing (nose or tail first, how much it slows).
  For E01.S05 and the slam (E01.S07 T2).
- **13, Łeba, iSonic 60 and a 5.6 in 22-28 knots.** The only video so far with the gear and the
  wind both given by the sailor (said at 0:12-0:24, see below). The board in big waves and chop
  (E01.S05), the pitch, the legs, and a new case in `tools/video/reality_cases.json` on the
  game's nearest 60 cm board and 5.6 sail at 24 and 28 kt. Eleven minutes and many shots: read
  whole, moment by moment (below). YouTube's chapters: 0:00 the rider talks, 0:36-3:48 action
  set to music, 3:48 on "high-speed water action".
- **14, Sotavento, PWA training from an FPV drone.** Max: "twist of sail is good visible". The
  sail's twist and the mast's bend in race wind (`sail_flex.py`), as a held-out check for the
  sail strips (E01.S24 T7: video 07 is the only measurement above the wind tunnel's 8 m/s
  today). An FPV lens bends straight lines, so angles are read only near the frame's centre or
  after a lens correction. The same spot as video 01: the sea's and the sand's colours for
  Sotavento (E04.S12).
- **15, Soma Bay, Egypt, slow motion, a big board on a big fin, flying.** First the slow-motion
  factor (not given: from spray falling under gravity, 9.81 m/s², or from parts at normal
  speed), then how much of the board stays wet and how high the tail rides when the board flies
  on its fin (E01.S08 the wet length, E01.S22 the tail lift), and the stance of a rider "on the
  limit" on a board "way too big". Nineteen minutes: YouTube's chapters say where. 4:23-6:54
  windsurfing in El Gouna; 8:56-12:38 the gear (the board, the sail, his harness lines: said);
  12:38-16:12 the session on Soma Bay's outer reef, the part Max means, filmed from a boat and by
  Lars standing in the shallows (no drone: drones are banned in Egypt, said at 12:51-13:25);
  17:54 his summary. At 15:21 the captions say "I'm now on the 78": a 7.8, or the 7.4 misheard;
  to check by ear.

What the pages and the speech already answered (14 Dec 2026: the pages' keywords and chapters,
and YouTube's English auto captions fetched as text with yt-dlp; no video downloaded; all of it,
with the spoken words in git: [SUBTITLES.md](SUBTITLES.md)):

- 09: music only (a song). 10: no speech (one caption, "foreign", at 0:01). 12: a song, no
  speech; its YouTube chapters are song lines, not moments. 11 and 14: no captions; the sound is
  checked when downloaded.
- 11: the page's keywords include "oostvoorne": probably the Oostvoornse Meer in the Netherlands.
- 13, said at 0:04-0:39: "Today is 22 26 knots maybe 28 knots. I am on 5.6 NeilPryde Evo 16, 91
  liters and my fin of course my fin 27"; "choppy and wavy conditions"; later the same day he goes
  wave sailing. The sound has the Polish original and an English dub.
- 14: the page's keywords name the riders, Antoine Albeau and Martin Hovda (their sail numbers
  are read from the frames).
- 15, said: the 85 cm wide slalom board "and the smallest sail is a 74" (9:49-9:55); harness
  lines for the fin "go from 30 to 36", the front fixed and the back adjustable (10:30-10:52);
  "We go along the sand bank full power blasting" (12:43); the boat "is having a hard time keeping
  up with us" (13:35); shallow everywhere, "you can actually only go when you're planing because
  when you're not planing, you get stuck with the fin on the floor" (15:13-15:20); "The 85 board,
  which is ... 139 L. It was way too big. I was on the limit" (17:58-18:05).

How: as for 01 to 08, with two additions (Max, 14 Dec 2026: "please not that some are full
video's with multiple shots. i want you to analyze different moments. maybe speech for more
information").

**Many moments, not one clip.** Most of these are full videos with many shots (other cameras,
other riders, other manoeuvres), not one short clip like 01 to 08. Each is read whole, not cut
down to one part:

1. The automatic pass (`analyse.py`) splits the video into shots and segments. Every shot gets a
   line in a moments list in the video's report here (`<nn>_<name>.md`): its time, the camera
   (a drone above, beside or ahead; a boat; the beach; a board or boom camera), the rider (a
   sail number when it can be read), what happens (straight, gybe, jump, a crest, a crash, a
   close-up of the sail) and what it can measure.
2. From that list several moments per video are measured, chosen by what each view allows: side
   views for the rake, the pitch and the wet length; views from ahead for the twist and the
   lean; board and boom cameras for the control; every gybe, jump and crest timed. The same
   quantity read at several moments gives a spread instead of one number, and every number keeps
   its time, so it can be traced back to its frames.
3. Where one video shows several riders (14 is the PWA fleet training), their numbers are kept
   apart.

**What is said, and the text on screen.** Speech can give what the pictures cannot: the wind,
the gear, a GPS speed, the spot, what the sailor does and why. First YouTube's own captions
(`yt-dlp --write-subs --write-auto-subs --skip-download`: quick, no video needed; done on 14
Dec for the five that have them, above); where there
are none or they are poor, speech to text run on the PC on the video's sound (Whisper, installed
then on Max's standing OK of 26 Nov, Q51), translated where it is not English (13's description
is partly Polish, 10's title is Dutch). Text on screen (a GPS speed, a caption) is read from the
frames. A fact from speech is labelled "said at mm:ss", a third kind beside "measured" and
"estimate", and checked against the pictures where it can be. A video with only music gives
nothing here; that is noted. The transcripts stay with the videos, outside git; the reports
quote only the facts.

Download with `tools/video/video.py fetch` (it already keeps the sound) on the PC that has the
videos folder (`C:/Users/Max de Dikke/source/WindsurfingMMZB-videos/`, where 01 to 08 are; yt-dlp
is also on Max's laptop since 14 Dec, but it is not stable for long runs), run `analyse.py`, make
the moments list, read the grids with Max, then measure. Other people's videos: private study
only, never pushed.

Nothing is open for Max. The wind's direction and strength for 09 to 12, 14 and 15 are read from
the videos themselves, with the clues that worked on 01 and 03 (which side of the sail the camera
sees, spray drifting, whitecaps, crests feathering, the shoreline), with the spot's usual wind
as a check; 13's wind is said. Only what stays unclear after that goes to Max, with what was
tried. If he wants some moments seen first, he says so (his link to 10 starts at 2:30).
