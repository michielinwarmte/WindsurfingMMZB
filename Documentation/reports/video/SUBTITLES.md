# The videos' subtitles and pages: what is said, and what YouTube says

Max, 14 Dec 2026: "get the subtitles of every video and link it". Every YouTube video the
project uses (01 to 15 in [INDEX.md](INDEX.md), and the GPS session log cited in
`Documentation/reports/tail_fix/SOURCES.md`), fetched as text by `python -I tools/video/subtitles.py`
(no video downloaded). Per video, in git, in [subtitles/](subtitles/):

- `info.json`: what YouTube says: the title, the channel, the date, the length, the chapters, the
  description, the tags and which caption tracks exist;
- `<id>.<language>.txt`: what is **said**, one line per caption, `m:ss text`.

Only speech is stored. YouTube's captions also turn the music under a video into text (song
lyrics): that says nothing about windsurfing and may not be published in this public
repository, so it is left out; which stretches are speech is set by hand in
`tools/video/subtitle_speech.json`. The captions are YouTube's speech recognition: names and
numbers can be misheard (El Gouna comes out as "Aluna" and "Elona"), so a fact is checked by ear
or against the pictures before it is used. All the summaries: [subtitles/summary.json](subtitles/summary.json).

## What it answered

- **01 to 08 are all shorts from Nico Prien's channel** (posted 5 to 20 Nov 2026). The "GER-7"
  sailor of 01, 05, 06 and 07 in the Claude Doc is Nico Prien.
- **Where 02, 06 and 07 were filmed** (an open question in the Claude Doc since 25 Nov), from
  their titles and descriptions: **02 Puerto Rico** ("Blasting in Puerto Rico, full power on flat
  water"), **06 Turkey** ("Windsurfing in Turkey"; his NP7 trips in Turkey are at Alaçatı, from
  15's description), **07 Norway** ("Norway doing the rest").
- 03: "Would you believe this is a freeride sail?" (a NeilPryde tag): Max's 6.0 freeride.
- 04: "What 70 km/h looks like on the water, flatwater blasting at the Défi Wind": his claim, as
  the Claude Doc already says.
- 08: "The sound of speed, Bonaire, sound on": the sound is worth listening to when the video is
  open (the hiss of the board at speed).
- 11 is probably the Oostvoornse Meer (the tag "oostvoorne"); 14's riders are Antoine Albeau and
  Martin Hovda (tags); 13's and 15's wind and gear are said (below).

## Per video

| # | Video | Captions | Files |
|---|---|---|---|
| 01 | [yWc4jUGIm7c](https://youtube.com/shorts/yWc4jUGIm7c) "Fuerteventura: 30+ knots offshore", Nico Prien, 21 s | a song only | [info](subtitles/01_yWc4jUGIm7c/info.json) |
| 02 | [8lpLPppvjso](https://www.youtube.com/shorts/8lpLPppvjso) "Wait for the end of this speed run", Puerto Rico, Nico Prien, 26 s | none on YouTube | [info](subtitles/02_8lpLPppvjso/info.json) |
| 03 | [gkgseKC4zZ4](https://www.youtube.com/shorts/gkgseKC4zZ4) "Would you believe this is a freeride sail?", Nico Prien, 23 s | none on YouTube | [info](subtitles/03_gkgseKC4zZ4/info.json) |
| 04 | [Zk0aWEaSgOg](https://www.youtube.com/shorts/Zk0aWEaSgOg) "What 70 km/h looks like on the water", Défi Wind, Nico Prien, 30 s | none on YouTube | [info](subtitles/04_Zk0aWEaSgOg/info.json) |
| 05 | [aOh4VOciz3E](https://www.youtube.com/shorts/aOh4VOciz3E) "Nose Lifting in Strong Wind? Pull Your Harness Lines Down, Not Out", Nico Prien, 37 s | speech the whole video (his voice-over; the same words are burned into the picture) | [info](subtitles/05_aOh4VOciz3E/info.json), [speech](subtitles/05_aOh4VOciz3E/aOh4VOciz3E.en-orig.txt) |
| 06 | [S64Vlm8PLOY](https://www.youtube.com/shorts/S64Vlm8PLOY) "Rate this run 1-10, Windsurfing in Turkey", Nico Prien, 14 s | a song only | [info](subtitles/06_S64Vlm8PLOY/info.json) |
| 07 | [UE9JXU4x1b4](https://www.youtube.com/shorts/UE9JXU4x1b4) "Leaning back, eyes on the camera", Norway, Nico Prien, 18 s | music only (YouTube took it for Vietnamese) | [info](subtitles/07_UE9JXU4x1b4/info.json) |
| 08 | [eRZbrmupYwo](https://www.youtube.com/shorts/eRZbrmupYwo) "The sound of speed, Bonaire", Nico Prien, 13 s | none on YouTube | [info](subtitles/08_eRZbrmupYwo/info.json) |
| 09 | [FfcK6OPow3Y](https://www.youtube.com/watch?v=FfcK6OPow3Y) "Geraldton Windsurfer's Paradise", Paul van Bellen, 4:17 | a song only | [info](subtitles/09_FfcK6OPow3Y/info.json) |
| 10 | [h7bJeJLOQGg](https://www.youtube.com/watch?v=h7bJeJLOQGg) "Speedsurfen in Geraldton", Paul van Bellen, 5:00 | one caption, "foreign" at 0:01: speech YouTube could not read (not English; the title is Dutch). Speech to text on the sound when the video is downloaded | [info](subtitles/10_h7bJeJLOQGg/info.json) |
| 11 | [KN2_TJFyRo0](https://www.youtube.com/watch?v=KN2_TJFyRo0) "High wind slalom at local lake - Drone view", BBLSURFER, 2:21 | none on YouTube | [info](subtitles/11_KN2_TJFyRo0/info.json) |
| 12 | [1336YmXFVb0](https://www.youtube.com/watch?v=1336YmXFVb0) "Windsurf slalom spot - La nautique - Bages France", BBLSURFER, 1:16 | a song only (its YouTube chapters are the song's lines) | [info](subtitles/12_1336YmXFVb0/info.json) |
| 13 | [_GfYQt8KGeM](https://www.youtube.com/watch?v=_GfYQt8KGeM) "25 knots and big waves on iSonic 60 with NP 5.6 in Łeba", Wojtek Brzozowski, 11:08 | speech 0:00-0:39, then songs | [info](subtitles/13__GfYQt8KGeM/info.json), [speech](subtitles/13__GfYQt8KGeM/_GfYQt8KGeM.en-orig.txt) |
| 14 | [1YTkBzLNTtE](https://www.youtube.com/watch?v=1YTkBzLNTtE) "2019 Fuerteventura PWA Grand Slam training (fast drone vision)", RED- FPV, 3:43 | none on YouTube | [info](subtitles/14_1YTkBzLNTtE/info.json) |
| 15 | [L7L2ePDd2uo](https://www.youtube.com/watch?v=L7L2ePDd2uo) "Super slowmotion windsurfing - Fully overpowered in Egypt", Nico Prien, 19:02 | speech most of the video; songs left out | [info](subtitles/15_L7L2ePDd2uo/info.json), [speech](subtitles/15_L7L2ePDd2uo/L7L2ePDd2uo.en-orig.txt) |
| GPS log | [LW_9CbRarTQ](https://www.youtube.com/watch?v=LW_9CbRarTQ) "Slalom windsurfing (max speed 30,9 knots)", Ziggymania1, 1:00 | none on YouTube; the numbers are in its description | [info](subtitles/src_LW_9CbRarTQ/info.json) |

## The facts that are said or written, with their times

**13, Wojtek Brzozowski at Łeba** (said, 0:04-0:39): "For past month we had wind every day. Today
is 22 26 knots maybe 28 knots. I am on 5.6 NeilPryde Evo 16, 91 liters and my fin of course my fin
27. I love these conditions where the choppy and wavy conditions for slaloming is super nice."
Later that day he goes wave sailing. The description says 25-30 knots, an iSonic 60 Wood 2025, a
GV-27 fin and a NeilPryde seat harness.

**15, Nico Prien in Egypt** (said; YouTube's chapters in brackets):
- 0:22-0:31: straight from the PWA World Cup in Japan to Egypt (late in the year: "us being here
  in November", 7:36).
- 1:34-1:48 (Desert and water geography): "The north wind comes all the way from the
  Mediterranean Sea and gets accelerated with a thermal effect of the Sahara heating up, sucking
  the cold air from the north and channeling it through the relatively narrow Red Sea."
- 7:01-7:05 (Moving to Soma Bay): Soma Bay is 50 km south of Hurghada. 7:29-7:52: the wind is
  most consistent from March to October, peaking June to September; El Gouna has 250 to 280
  windy days a year, "an average wind of 14 to 20 knots"; further south (a name misheard, probably
  Safaga) over 300.
- 8:11-8:40: Soma Bay is a bay, "the water is pretty flat over there. You can even stand
  everywhere"; out at the front "it's getting deep, so it's probably going to be a bit more
  choppy"; the far side, with big hotels, is gustier.
- 9:44-9:58 (Gear preparation): he brought only light-wind gear: a foil, "an 85 wide board. So the
  big slalom board and the smallest sail is a 74". 10:30-10:52: his harness lines for the fin are
  adjustable "from 30 to 36" (for the foil 38 to 52), the fixed end to the front, the adjustable
  end to the back.
- 12:38-12:48 (Epic windsurfing session): "the outer reef here of Soma Bay ... We go along the sand
  bank full power blasting". 12:51-13:25: no drone (drones are banned in Egypt); the follow shots
  are from a boat, which "is having a hard time keeping up with us" (13:35).
- 15:07-15:20: Lars walked out with a camera; "it's shallow everywhere on this place. You can
  actually only go when you're planing because when you're not planing, you get stuck with the fin
  on the floor". 15:21-15:26: "The wind has kicked in. I'm now on the 78 and the big boards, man.
  Fully jacked." (the number is unclear: a 7.8, or his 7.4 misheard; to check by ear)
- 17:54-18:05 (Trip summary): "The 85 board, which is like ... 139 L. It was way too big. I was on
  the limit."
- The description: filmed on a Sony A7R V and Insta360 X5, Ace Pro 2 and Go 3S (the slow motion);
  his fin is the NP7 "Rockstar" from Surf-Center.

**05, Nico Prien's explainer** (said, the whole video, 0:00-0:33): sheeting in and moving the
weight through the harness lines into the sail "can have different purposes. On one hand, it helps
you to sheet in and close the sail. And on the other hand, you can use it to keep the board
connected to the water, especially when gusts or chop try to lift up the nose. And the key is to
pull the harness lines down instead of just outside. And this goes hand in hand with bringing the
hip out. ... You're making yourself small. You're pulling the harness lines down and you kind of
want to sit down in your harness."

**GPS log, Izola, Slovenia, 7 Aug 2016** (written in its description and chapters): wind 15-20
knots (Bora); NeilPryde Evo 8 7.8, a Starboard 107 litre board, a King Fins EVO 3 38 cm fin;
55.26 km in 1 h 28 min, average 20.3 knots, the fastest kilometre 28.62 knots, top 30.7 knots
(30.9 in the title). Already used in `Documentation/reports/tail_fix/SOURCES.md`.

## To do

- 10: speech to text on the sound (Whisper) once the video is downloaded (E01.S25 T11).
- A new video in INDEX.md: run the script with `--only=<nn> --show`, set its speech stretches in
  `tools/video/subtitle_speech.json`, run it again, add its facts here.
