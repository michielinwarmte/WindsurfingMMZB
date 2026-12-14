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
(pitch against a level line), `reality_check.py` + `reality_cases.json` (the game against the videos).
Progress and pitstops: [PROGRESS.md](PROGRESS.md).

**The main write-up is Max's Claude Doc "Windsurf video analysis"**
(https://claude.ai/artifact/XBjFrrT4r9poau2DYbGnQP, private to Max's account): the method, the
labels, every video, the comparison tables and the ideas for the game. The files here are the
in-repo record.

| # | Video | Where | Conditions | Gear | Status |
|---|---|---|---|---|---|
| 01 | [yWc4jUGIm7c](https://youtube.com/shorts/yWc4jUGIm7c) | Sotavento, Fuerteventura | 35 kn, chop and swell | ~62 cm board, ~5.6 race sail | [report](01_sotavento_speedrun.md), Max's answers in (25 Nov) |
| 02 | [8lpLPppvjso](https://www.youtube.com/shorts/8lpLPppvjso) | unknown | 20-25 kn, medium to low chop | 62 or 72 board, 6.5 or 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 03 | [gkgseKC4zZ4](https://www.youtube.com/shorts/gkgseKC4zZ4) | Netherlands, behind a small dam | 30 kn, flat water | 50 cm wide board, 6.0 freerace sail | deep analysis 25 Nov (in the doc) |
| 04 | [Zk0aWEaSgOg](https://www.youtube.com/shorts/Zk0aWEaSgOg) | Gruissan, Defi Wind | 30-40 kn, medium to low chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 05 | [aOh4VOciz3E](https://www.youtube.com/shorts/aOh4VOciz3E) | Tenerife | 25-30 kn, medium to low chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 06 | [S64Vlm8PLOY](https://www.youtube.com/shorts/S64Vlm8PLOY) | unknown | 20-25 kn, low to medium chop | 62 board, 5.6 race sail | deep analysis 25 Nov (in the doc) |
| 07 | [UE9JXU4x1b4](https://www.youtube.com/shorts/UE9JXU4x1b4) | unknown | 15-20 kn, low chop | 72 board, 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 08 | [eRZbrmupYwo](https://www.youtube.com/shorts/eRZbrmupYwo) | Bonaire | 20-25 kn, low chop | 72 board, 7.4 race sail | deep analysis 25 Nov (in the doc) |
| 09 | [FfcK6OPow3Y](https://www.youtube.com/watch?v=FfcK6OPow3Y) | Geraldton, Western Australia | at sea with swell | 60 cm wide slalom board | planned 14 Dec, not downloaded |
| 10 | [h7bJeJLOQGg](https://www.youtube.com/watch?v=h7bJeJLOQGg&t=150s) | Geraldton, Western Australia | at sea with swell, speed sailing | 60 cm wide board | planned 14 Dec, not downloaded |
| 11 | [KN2_TJFyRo0](https://www.youtube.com/watch?v=KN2_TJFyRo0) | a lake (the uploader's local lake) | high wind, lake chop | 62 cm wide board; FMX Invictus 98 (98 litres), S2Maui Venom-X 6.7 (description) | planned 14 Dec, not downloaded |
| 12 | [1336YmXFVb0](https://www.youtube.com/watch?v=1336YmXFVb0) | La Nautique, Étang de Bages, France | rough, a choppy lagoon in an onshore wind; a jump | 62 cm wide board; FMX Invictus 98 and 88 (litres), AC-1 6.0 (description) | planned 14 Dec, not downloaded |
| 13 | [_GfYQt8KGeM](https://www.youtube.com/watch?v=_GfYQt8KGeM) | Łeba, Baltic Sea, Poland | 25-30 kn, big waves, very choppy (description) | Starboard iSonic 60, NeilPryde RS Racing EVO XVI 5.6, GV-27 fin (description) | planned 14 Dec, not downloaded |
| 14 | [1YTkBzLNTtE](https://www.youtube.com/watch?v=1YTkBzLNTtE) | Sotavento, Fuerteventura (PWA training, 2019) | unknown | 60 cm wide boards, race sails | planned 14 Dec, not downloaded |
| 15 | [L7L2ePDd2uo](https://www.youtube.com/watch?v=L7L2ePDd2uo) | Egypt | "fully overpowered" (title); slow motion | big board, big fin | planned 14 Dec, not downloaded |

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
- **13, Łeba, iSonic 60 and a 5.6 in 25-30 knots.** The only video so far with the gear and the
  wind both given by the sailor. The board in big waves and chop (E01.S05), the pitch, the legs,
  and a new case in `tools/video/reality_cases.json` on the game's nearest 60 cm board and 5.6
  sail at 24 and 30 kt. Eleven minutes and many shots: read whole, moment by moment (below).
- **14, Sotavento, PWA training from an FPV drone.** Max: "twist of sail is good visible". The
  sail's twist and the mast's bend in race wind (`sail_flex.py`), as a held-out check for the
  sail strips (E01.S24 T7: video 07 is the only measurement above the wind tunnel's 8 m/s
  today). An FPV lens bends straight lines, so angles are read only near the frame's centre or
  after a lens correction. The same spot as video 01: the sea's and the sand's colours for
  Sotavento (E04.S12).
- **15, Egypt, slow motion, a big board on a big fin, flying.** First the slow-motion factor (not
  given: from spray falling under gravity, 9.81 m/s², or from parts at normal speed), then how
  much of the board stays wet and how high the tail rides when the board flies on its fin
  (E01.S08 the wet length, E01.S22 the tail lift). Nineteen minutes and many shots: read whole,
  moment by moment (below). Nico Prien explained as he sailed in video 05, so here the speech may
  give the most.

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
(`yt-dlp --write-subs --write-auto-subs --skip-download`: quick, no video needed); where there
are none or they are poor, speech to text run on the PC on the video's sound (Whisper, installed
then on Max's standing OK of 26 Nov, Q51), translated where it is not English (13's description
is partly Polish, 10's title is Dutch). Text on screen (a GPS speed, a caption) is read from the
frames. A fact from speech is labelled "said at mm:ss", a third kind beside "measured" and
"estimate", and checked against the pictures where it can be. A video with only music gives
nothing here; that is noted. The transcripts stay with the videos, outside git; the reports
quote only the facts.

Download with `tools/video/video.py fetch` (it already keeps the sound) on the PC that has the
videos folder (`C:/Users/Max de Dikke/source/WindsurfingMMZB-videos/`; the PC this plan was
written on has no yt-dlp), run `analyse.py`, make the moments list, read the grids with Max, then
measure. Other people's videos: private study only, never pushed.

Open for Max, to ask when the downloads start (none of it blocks: every video is read whole): the
moments he wants seen first (his link to 10 starts at 2:30); the wind's strength and direction
for 09 to 12, 14 and 15 if he knows them.
