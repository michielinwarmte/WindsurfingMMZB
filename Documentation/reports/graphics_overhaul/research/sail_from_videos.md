# The real slalom sail, from videos, against the game's sail

Reference for the sail builders. Written 19 Dec 2026. Frames are outside git, in
`.sim_output/sail_ref/` of the graphics folder (game pictures there too, copied from the rig
folder's `.screenshots/sail_ref/`). No rider's name is used here.

## Method

- Videos used: 07 (drone straight ahead, 1080x1920, on this PC), 14 (FPV drone, Sotavento, 720p, close
  passes behind and beside two sailors; INDEX.md says "twist of sail is good visible"), 01 and 02
  (gybes seen from above, only 360x640 available). 03 was downloaded but not used. The shorts are
  low-resolution: batten-by-batten detail of a gybe is NOT readable in 01/02.
- Frames cut with ffmpeg, then opened and looked at. Sheets in `_sheets/`. Everything marked "by eye"
  is read from those frames; nothing here is a measured number unless it says so.
- Not obtained: a clean sequence of the cloth flipping batten by batten (none of the downloaded
  videos is close enough), a view from the windward side of a planing sail from ahead and a view of two gusts/pumps
  (video 14 and 07 show the head opening and closing in the frames listed, but I could not pin down
  a clear gust moment). Web pages mostly gave text, not photos I could look at.
- Game pictures: rig view in the rig folder, default sail (red MMZB sail) and one brand sail
  (tripletone_slalom_6_7), at 18 and 24 kt, a gust (16 kt +8 kt, at 0/0.5/1/2 s) and the flip sequence
  (`--states=flip`, 8 frames 0.08 s apart).

## Frames

| Video | Time | View | Shows | File |
|---|---|---|---|---|
| 07 | 2.0 s | from ahead, slightly leeward | whole rig; sail top third, batten tips | `v07_t2.0_full.png`, `v07_t2.0_sailtop_crop.png` |
| 07 | 7.0 s | from ahead | rig leaning, twist, luff sleeve, windows | `v07_t7.0_full.png`, `v07_t7.0_sailtop_crop.png` |
| 07 | 16.5 s | from ahead, very close | luff sleeve, batten ends, panels | `v07_t16.5_full.png`, `v07_t16.5_sail_crop.png` |
| 07 | 0-17 s | sheet, 1 frame per s | the twist and batten tips through the run | `_sheets/s07.png` |
| 14 | 52.0, 53.0, 54.5, 58.5 s | from behind and above (leeward-aft), close | sail from the back, head falling off, window, battens | `v14_t52.0_full.png`, `v14_t53.0_full.png`, `v14_t54.5_full.png`, `v14_t58.5_full.png` |
| 14 | 53.0 s, 54.5 s | crops | the sail from behind, whole leech | `v14_t53.0_sail_behind_crop.png`, `v14_t54.5_sail_crop.png` |
| 14 | 0-216 s, every 6 s; 51-63 s every 0.5 s | sheets | other angles (from ahead 66 s, 102 s, 144 s) | `_sheets/s14_1.png`, `s14_2.png`, `s14_51_63.png`, `s14_99_105.png`, `s14_140_148.png` |
| 01 | 12.6-15.0 s every 0.1 s | from above, behind | a planing gybe: sail released, flat on the water side, grabbed on the new side, powered | `v01_gybe_12.6-15.0_every0.1.png` |
| 02 | 22.4-25.6 s every 0.1 s | from above, further away | a gybe (too small for the cloth) | `v02_gybe_22.4-25.6_every0.1.png` |
| game | 24 kt | six views, default sail | `game_default_24kt_6views.png` |
| game | 24 kt | six views, brand sail | `game_brand_tripletone6.7_24kt_6views.png` |
| game | 16 kt +8 | stern, 0/0.5/1/2 s | `game_gust_stern_16kt+8.png` |
| game | flip | stern, 8 frames 0.08 s | `game_flip_stern_8frames.png` |

Every game and 18 kt picture is also in the rig folder: `.screenshots/sail_ref/{def,brand}_{18,24}/`, `gust/`, `flip/`.

## a. The profile

- Seen from behind (v14_t53.0_sail_behind_crop): the sail is a wide, deep, clearly rounded shape; the
  front third of each panel curves out of the mast in one smooth line, the back half runs almost
  straight to the leech. The belly sits well forward, I would say 30-35 % of the chord, by eye
  (this is the usual draft position for a cambered race sail; the video only shows it qualitatively).
- From ahead (v07_t7.0_full): the luff sleeve is wide (dark navy band, about 1/4 to 1/3 of the sail's
  width at the boom, by eye) and bulges toward the camera as a round, wing-like leading edge,
  tapering to a narrow band at the head. The rest of the cloth sits behind it and is visibly
  further to leeward at the leech than at the mast.
- Toward the head (v07_t2.0_sailtop_crop, v07_t16.5_sail_crop): the top third is nearly flat panels,
  seen almost edge-on because they are twisted away from the camera; no strong belly, only the
  batten lines.
- Depth at the boom: by eye about 12-15 % of the chord in v14 frames, nearly flat above batten 3 from the top.

## b. The loose leech

- In v14_t53.0_sail_behind_crop and v14_t54.5_sail_crop the loose part is the top 2-3 panels (the
  orange head area): there the cloth is not pulled taut; the leech edge from the head down to about
  the second or third batten from the top falls away to leeward in ONE smooth curve, clearly
  further to leeward than the leech below it, so the head looks "turned" like a flag of the same cloth.
- It does not flutter as a thin ribbon. At full speed under load the loose area looks smooth with
  a long, slightly diagonal soft crease running from the batten tips toward the head. Below it the
  leech is taut and straight, with the batten tips sticking out as small dark notches/ends past the
  edge (v07_t2.0_sailtop_crop: four dark batten ends along the leech, each a short rectangle).
- The slack is CLOTH BETWEEN battens: the batten itself stays stiff and straight, the cloth between
  two battens near the leech lies a little in soft folds, not wide. It is the whole top panels (the
  full width from mast to leech), not only an edge strip. Looseness lives in how far the top panel
  twists, not a free strip at the edge.
- Gust/sheeting: only qualitatively. Sources: the top leech opens more as load and wind rise and
  with more downhaul; the loose leech of slalom sails runs down to about the batten above the boom
  ([windsurf.co.uk tuning tips for slalom](https://www.windsurf.co.uk/tuning-tips-for-slalom/),
  [seabreeze thread](https://www.seabreeze.com.au/forums/Windsurfing/General/What-s-the-purpose-for-so-much-loose-material-in-the-leech-?page=2)).
  Too much opens and flaps.
- NOT: a thin red/coloured ribbon trembling at the edge. The real leech is the sail's own cloth.

## c. The twist

- From ahead (v07_t7.0_full, `_sheets/s07.png`): the head is clearly offset to the leeward side of the
  mast line: the top batten's panel is seen in profile while the lower panels show their face. Earlier
  measurement of this video in the project: about 15 degrees just above the boom to 25 at 57 % luff, head about 20 (from INDEX.md, measured with
  `sail_flex.py`).
- From behind (v14_t52.0_full, v14_t53.0_full): the head falls off to leeward behind the mast; the
  upper leech line leans away from the boom's line; the mast itself looks curved (top of mast
  bent back and to leeward, by eye).
- It changes continuously as the rig is pushed around; the head swings in and out within a second or so.

## d. The flip (gybe/tack)

Limited evidence: 01 12.6-15.0 s (v01_gybe sheet) is the only usable sequence, and it is a planing gybe seen from above.

- Frame 3-8 (12.8-13.3 s): the sail is released and swings forward and out to leeward; it sits flat and
  nearly horizontal like a limp triangle of cloth on the water side, pointing forward. The cloth shows
  a bent shape, not an inside-out shape.
- Frames 9-16 (13.4-14.1 s): sail goes edge-on to the camera: seen from above it is an almost flat
  sheet as the sailor grabs the mast; he steps round the mast. Cloth is soft and drooping, the
  boom floats.
- Frames 17-23 (14.2-14.7 s): the sail rises upright, loaded on the new side; it looks full and
  powered by about 14.6 s. Total from release to powered: about 1.2-1.6 s (by eye, planing gybe at 01).
- NOT read from the frames (too small): the order of the battens, the cambers' rotation, any S-shape.
  From text: cambers must be pushed round and snap into the new side during the transition, tight sleeves flip with "violence"
  ([surf-magazin](https://www.surf-magazin.de/en/windsurfing/how-to/tips-and-tricks/sail-trim-rig-camber-sails-correctly/),
  [Point-7 on cams](https://point-7.com/2020/04/11/trimming-your-cams-in-your-slalom-sail/)).
  Earlier project estimate: flip 0.6-0.75 s planing (INDEX.md), 1.6 s off the plane.
- Honest limit: no frame showed an inside-out sail.

## e. The material

- Mixed film and cloth (v07_t7.0_full, v14_t53.0_sail_behind_crop): the front panels around the mast,
  the head and the luff sleeve are coloured cloth; the middle and aft area has large clear/ translucent
  panels (grey-silvery film in v14, pink-translucent in v07, where the clear panels are tinted and the board and the
  sailor's arm are visible through the sail from some angles). In v07 sun-lit panels glow a soft pink; panels show a glossy
  sheen, and the white sunlit highlights follow the curve. The window is a long panel, not a square hole.
- Battens: dark, long, nearly evenly spaced, with pockets that show as dark lines on the cloth;
  the ends poke out of the leech by a few cm (v07_t2.0_sailtop_crop, v07_t16.5_sail_crop). Seams are thin light
  lines; the luff sleeve is a separate, darker, wide band with logo print down it.
- Foot: close to the deck at the tack (the foot almost touches in v14_t53.0 crop; the clew end is high above the water behind).

## Web sources

- https://www.windsurf.co.uk/tuning-tips-for-slalom/
- https://www.seabreeze.com.au/forums/Windsurfing/General/What-s-the-purpose-for-so-much-loose-material-in-the-leech-?page=2
- https://howtowindsurf101.com/how-to-tune-a-windsurf-sail/
- https://www.np-seven.com/blog/sail-trimming-mistakes
- https://www.surf-magazin.de/en/windsurfing/how-to/tips-and-tricks/sail-trim-rig-camber-sails-correctly/
- https://point-7.com/2020/04/11/trimming-your-cams-in-your-slalom-sail/
- Older note: `sail_flex_look.md` (same folder).
Only search-result summaries were read; pages were not fetched (weaker evidence than the frames).

## Differences: real sail against the game

1. Loose leech: real = the top panels' cloth falls off to leeward in one smooth curve; game = a thin red line
   floating above/beside the head (`game_default_24kt_6views.png`, all views, `game_gust_stern_16kt+8.png`),
   not attached to the sail, not cloth. Worst.
2. Profile: real = deep rounded belly with a wing-like entry, flat back half; game = a flat or nearly flat
   plate with a straight leech and straight outline, no visible belly from bow or masthead.
3. Flip: real = the sail goes soft and flat, then fills on the other side over ~1 s; game = the eight
   flip frames are visually identical (`game_flip_stern_8frames.png`): nothing moves.
4. Twist and head: real = head clearly off to leeward, top panels edge-on; game = nearly straight
   vertical sail, the head hardly twists at 18-24 kt (stern and bow views).
5. Brand sails: real = coloured cloth plus long tinted film panels, wide dark luff sleeve with printed logo,
   many battens; game = flat colour with a printed logo and one rectangular window (default sail has a
   rectangular hole with a visible figure through it in the port view; the brand one a plain square).
6. Battens: real = 6-8 battens with tips sticking out past the leech; game = a few diagonal lines at the leech and a mast-side strip; no tips.
7. Luff sleeve: real = wide, round, a separate band; game = thin dark edge at the mast.
8. Size in view: the rig views have the sail small and far (7.5 m camera); not the sail's fault, but
   detail cannot be judged; use closer cameras for the checks.

## The sail to build

Marked: M = measured on a frame, E = read by eye, S = source.

- Profile: a belly of 12-15 % chord at the boom (E), deepest at 30-35 % chord from the luff (E), dropping to under 5 %
  at the top third (E); a rounded entry from a luff sleeve about 25-30 % of the sail's width at the boom
  tapering to 10 % at the head (E). Back half straight to the leech. The sail must show a belly from the bow
  and masthead view, not only from the sides.
- Loose leech: top 2-3 panels (S: up to the 3rd batten from the top, slalom up to the batten above the boom, with more
  downhaul). Those panels' trailing edge moves 10-20 cm to leeward of the straight leech line (E) as ONE smooth curve; the
  cloth is the sail's own mesh (no separate ribbon), battens stay straight, ends visible past the edge. Light
  soft folds only between battens in the loose area; flutter only when the sail is luffing or stalled (not at full load).
  Grows with wind and with eased sheet, shrinks as the sailor sheets in. Remove the red line.
- Twist: head about 20 degrees off the centreline line at the head (M, video 07: 15 degrees above the boom, 25 at 57 % luff,
  about 20 at the head), mast top bending 0.2 m to leeward (M video 07 `sail_flex.py`). From behind the head must sit visibly to leeward.
- Flip: at release the sail goes to its soft state (no belly, cloth hanging in folds) in about 0.2-0.3 s (E), stays soft while the rig
  rotates, then fills on the new side; total 0.6-0.75 s planing, up to 1.6 s off the plane (from INDEX.md). Battens
  flip from the bottom up (the rig's current design, not confirmed by a frame). The luff sleeve stays on the mast, its
  belly changes side. Make it visible: an actual change of shape in every frame.
- Material: coloured cloth in the head and luff sleeve and front panels; the middle and rear panels are tinted clear film
  (alpha about 0.35-0.5, E) with sheen so the sailor and board show through at low angles; a long window panel (not a square),
  dark batten pockets, light seams, visible batten tips, foot close to the deck.
