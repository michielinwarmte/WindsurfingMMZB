# Graphics overhaul: progress

The plan: [PLAN.md](PLAN.md). Branch `graphics/overhaul-18dec`, folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`.

## State (update after every launch, report and join)

- **Where we are (19 Dec 00:20):** milestones 1 and 2 are joined and pushed (`02d061e`: the
  detailed sailor in the game, the kit, the sail's twist, mast bend, belly and flip from the
  physics, the load view on F3; check 624 files, 1480 unit tests with the one known red; the
  reports are [join_m1.md](join_m1.md) and [join_m2.md](join_m2.md)). **The team then looked and
  said the look is not good enough** (PLAN D8): the feet are not in the straps, the stance is
  "laughable", the helmet reads as an army helmet, the sail is ugly (profile, loose leech, flip)
  and the pictures did not use the brand sails. So wave 3 is now a rebuild to real frames, and
  every milestone gets an independent look before it is accepted or shown (PLAN D9,
  [briefs/REVIEWER.md](briefs/REVIEWER.md)).
- **The real frames:** [research/stance_from_videos.md](research/stance_from_videos.md) (frames in
  `.sim_output/stance_ref/`) and [research/sail_from_videos.md](research/sail_from_videos.md)
  (frames in `.sim_output/sail_ref/`); the videos are in `.sim_output/videos/` (01, 02, 03, 04, 05,
  08, 14) and video 07 in `source/WindsurfingMMZB-videos`. They are not in git.
- **Runs out (19 Dec 04:08):** repairs, round 1 (Opus, the same agents resumed, each told
  to merge the joined game into its branch first). Track R in folder `-rig` 03:48 to 04:05, done (the
  battens: one dark line per batten lying on S's printed pocket, or the rods removed; the head
  wider and roach on the leech within the gear table's luff, boom and area; the sleeve round from
  ahead, the belly showing from behind; the spike at the masthead). Track S in folder `-sail`
  since 03:48 (the film letting more light through so the sailor shows through the lower panels
  on every brand; the glow with the sun behind; the far side's prints faint; the number boxes
  along the battens; the sleeve a dark cloth band). Track F in folder `-figure` since 04:01 (it
  also merges the kit's `0822416`; the stance follows the boom the physics gives: the hands
  between chin and shoulder, so the hips rise and the legs straighten, no fixed hip height; the
  lines' loop 0.3 to 0.45 m; the gybe's knee and elbow snaps; `girth_m` on the hook). The usage
  watch runs in the background (stops at 5-hour 86 %, week 78 %), and a disk guard (logs to
  `.logs/usage/disk.csv`, warns under 2.0 GB free).
- **Track R's repair round 1 reported at 04:05:** `5eebf6f` on `graphics/rig`, pushed (it holds
  the joined game). The rods are gone: each batten is S's printed pocket with a short dark tip
  and cap at the leech; the head cut wider, the leech bowed out; the sleeve 10 cm thick at the
  boom; the masthead spike gone (it was the top rod's tip); the default sail 13,602 to 9,822
  triangles. Its own verdict: battens match; outline closer, not a match; belly from behind still
  shallow. Tests green, check 649 files. **For the joiner: rebuild the sails WITH their pictures
  (`build_gear_models.py --only=sails` and `build_rig_models.py` for the default sail): S's
  pictures were drawn for the old outline and now stretch.** The default sail's drawn outline is
  8.80 m2 against 8.0 configured (drawn only). The lead's look at its sheet: the battens are
  clean single lines now; the head still looks narrow next to the real frame. The rig folder's
  cache is removed again.
- **The kit's repair round 3 reported at 04:13:** `9671537` on `graphics/sailor-model`, pushed
  (23 tests green, check passes, 39,997 triangles, no name changed). The harness a slim dark band
  with a silver spreader bar and hook; the vest and lycra weighted from the nearest skin (nothing
  shows through with the arms forward); the default helmet glossy white with a dark band, only
  white and bright colours in the table; the glasses one curved shield with thick arms; brows.
  Checked in its dev view only, not in the game. Sheets in the body folder's
  `Documentation/reports/graphics_overhaul/pictures/body/repair3/`. The lead's look: reads right.
- **Track S's repair round 1 reported at 04:25:** `6058859` on `graphics/sail-look`, pushed (it
  holds the joined game; its tests green, check 649 files). Light tints let 56 % through, smoke
  30 %; the sailor and the horizon show through from leeward; the film glows with the sun behind
  while cloth and pockets stay dark; the far side's prints at a third of their contrast; number
  boxes smaller, along the battens; the sleeve dark cloth on every brand. Not done: a true colour
  filter (an orange film over the bright sky turns lilac). Sheets in the sail folder's
  `.screenshots/sail/real_vs_game/r1_*.jpg`. The lead's look: the backlit glow and the
  see-through now read like the real frames. The sail folder's cache is removed again.
- **Still out:** track F's repair round 1 (folder `-figure`, since 04:01).
- **After the three repairs:** remove each track folder's cache when its agent is done; join
  (Sonnet, as `join_m3.md`, the brand sails rebuilt once, the lead's cache rebuilt); then the
  re-check by two independent looks at the joined game (`sail_m3_r1`, `sailor_m3_r1`); a second
  repair round only for what still fails; then the documents (L5) and the showcase.
- **The independent look at the sailor, joined game (`sailor_m3`, 03:58): NOT ready to show as
  "really good stance".** Findings in `.screenshots/review/sailor_m3/REVIEW.md` (sheets beside
  it). PASS: the feet (in the straps, both tacks, shoes and bare), the hands on the boom, the
  fleet (each racer its own look, right at 40 and 150 m). FAIL: the stance: on a planing reach
  the hands are 13 to 15 cm above the centre of the head (the videos: chin to nose), so from
  windward or behind it looks like a pull-up; mostly the physics' high boom, partly the pose (it
  misses its own aim by 7 cm, both knees bent, the hips only 0.78 to 0.84 leg out). MINOR: the
  lines' loop 0.68 to 0.73 m below the boom (real 0.3 to 0.45), no hook or bar to see; the
  harness a grey tub, the vest poking through at the arms, the face; in the gybe a knee snap (9,
  12, 18 cm in three ticks) and an elbow jump (12 cm), the hips 0.85 m from the centre of mass.
  The helmet reads as a modern water-sports helmet. The lead looked at the first sheet and agrees.
- **The independent look at the sail, joined game (`sail_m3`, 03:41): NOT ready to show.**
  Findings in `.screenshots/review/sail_m3/REVIEW.md` (16 sheets beside it). FAIL: the battens
  (black rods that kink at two thirds of the chord, stand off the cloth, double the printed
  pockets; the top one sticks out past the head). MINOR, the picture's: the head nearly a point
  and little roach; the sleeve a thin hard edge from ahead; the sail a flat plate from behind;
  brand sails mostly opaque, only the window shows the sailor; no glow with the sun behind; the
  far side's prints as bright as the near side's; a small spike at the masthead. MINOR, the
  physics': the upright rig spoils the views from ahead and behind (the rig view printed rake
  5.6, lean 8.6 degrees at 24 kt); in the gybe the boom swaps sides in one step and the board
  slows from 22 to 4 kt. PASS: the tack's flip, the gust, no flutter, the red ribbon gone, the
  battens going over bottom-up in the gybe. The lead looked at the sheets and agrees.
- **Milestone 3 is joined (03:22):** `cea5c87`, pushed; report [join_m3.md](join_m3.md). The
  three merges were clean (R `2ca3692`, S `cfd0b70`, F `742fd25` with the kit's `74e255c`); no
  file under `Game/sim`, `race`, `net`, `maps` or `config` changed; the brand sails rebuilt once
  and came out the same as committed; check 649 files, 0 failed; 1503 unit tests, the one known
  red only; six pictures in `.screenshots/overhaul/m3_join/`. The joiner's code findings:
  `figure_skeleton.gd` allocates per board per tick (the likely cost with 21 boards, not
  measured); the rig still reads the physics' private `_strips`/`_strip_on`; the straps are found
  by the node name `Footstraps`.
- **The disk, 02:51 to 03:10 (read this before starting agents):** C: fell from 5.4 GB to 1.6 GB
  free in a quarter of an hour. The writer was Windows' own search indexer (`SearchIndexer.exe`,
  about 12 MB a second), not our files. The lead stopped the three per-track looks that had just
  started (`sail_look_s1`, `sail_shape_r3`, `stance_f3`: not to be resumed, the two looks at the
  joined game replace them) and removed Godot's import cache `Game/.godot` in all five work
  folders (made tonight; the tools rebuild it on the next run, about 450 MB and 2 minutes each).
  **So from now on:** the lead's own floor is 2 GB (it was 4); a folder's cache is removed again
  when its agent is done (the body's at 03:38); pictures as JPG, raw PNGs removed by their
  maker; no capture set; **no play folder until the team frees space** (it needs 6 GB). At 03:45
  the lead also turned the milestone 1 and 2 capture sets and their compare sheets from PNG into
  JPG (302 pictures, all kept, 480 MB given back; the "before" set stays PNG for the compare
  tool). Nothing else was deleted. C: 3.8 GB free at 03:46, before the two sail folders' caches.
- **The kit's repair round 2 reported at 03:37:** `0822416` on `graphics/sailor-model`, pushed
  (23 tests green, check 637 files; no bone, attachment or zone name changed). The helmet's
  stripe is a clean lower band, the shell comes over the ears with an ear piece, a dial and vent
  lips; thin boots with a round toe (the instep 6.4 cm, the strap is 5.2 cm inside: not met);
  wrap glasses with a leash; the big build 2 cm more girth (track F must set `girth_m` on
  `Kit_Hook` too). Sheets in the body folder's
  `Documentation/reports/graphics_overhaul/pictures/body/repair2/`. **The lead's look: in black,
  with ear pieces and dark glasses, the head can still read as a military helmet, and the glasses
  still read as aviators.** NOT yet merged into the lead's branch: the two looks are reading the
  joined game; merge it when they are done, then have the sailor's re-check judge the head. The
  body folder's import cache is removed again. The usage watch runs in the background (stops at 5-hour 86 %, week 78 %),
  and a disk guard (logs to `.logs/usage/disk.csv`, warns under 2.0 GB free).
- **Milestone 3 is joined (03:22):** `cea5c87`, pushed; report [join_m3.md](join_m3.md). The
  three merges were clean (R `2ca3692`, S `cfd0b70`, F `742fd25` with the kit's `74e255c`); no
  file under `Game/sim`, `race`, `net`, `maps` or `config` changed; the brand sails rebuilt once
  and came out the same as committed; check 649 files, 0 failed; 1503 unit tests, the one known
  red only; six pictures in `.screenshots/overhaul/m3_join/`. The joiner's code findings:
  `figure_skeleton.gd` allocates per board per tick (the likely cost with 21 boards, not
  measured); the rig still reads the physics' private `_strips`/`_strip_on`; the straps are found
  by the node name `Footstraps`.
- **The disk, 02:51 to 03:10 (read this before starting agents):** C: fell from 5.4 GB to 1.6 GB
  free in a quarter of an hour. The writer was Windows' own search indexer (`SearchIndexer.exe`,
  about 12 MB a second), not our files. The lead stopped the three per-track looks that had just
  started (`sail_look_s1`, `sail_shape_r3`, `stance_f3`: not to be resumed, the two looks at the
  joined game replace them) and removed Godot's import cache `Game/.godot` in all five work
  folders (made tonight; the tools rebuild it on the next run, about 450 MB and 2 minutes each).
  C: has been steady at 3.4 to 3.8 GB since 03:05. **So from now on:** the lead's own floor is
  2 GB (it was 4); at most two or three folders hold a cache at a time (each track folder needs
  its own again before a repair); pictures as JPG, raw PNGs removed by their maker; no capture
  set; **no play folder until the team frees space** (it needs 6 GB). Nothing else was deleted.
  Still in reserve, not done: turning tonight's older PNG capture sets into JPG (about 1 GB).
- **Track R (the sail's shape) reported at 02:56:** `2ca3692` on `graphics/rig`, pushed. A round
  luff sleeve, the profile deep in front and flat behind, dark batten rods, the twist steeper over
  the top panels, the leech trembling only when the sail is eased toward luffing, the red ribbon
  (the apparent-wind streamer) now only in the F3 view, and the flip sailed in a real gybe and
  tack; its tests green, check 624 files. Sheets in
  `WindsurfingMMZB-graphics-rig/.screenshots/rig/real_vs_game/`. **The lead's look: seen from
  ahead the game's rig stands nearly upright and shows the sail edge-on, where the real rig is
  raked back and leaned over the sailor and shows its face; the battens read as spikes past the
  leech.** Not measured: the graphics card's time; counted instead: 8,274 to 13,602 triangles per
  sail. For the joiner: rebuild the brand sails once after merging R and S
  (`tools/blender.sh tools/blender/build_gear_models.py --only=sails`).
- **Track F (feet and stance) reported at 02:58:** `742fd25` on `graphics/sailor-figure`, pushed,
  the kit's repair `74e255c` merged in. The feet go under the straps read from the board's model;
  the sailor sits in the harness (trunk 22 to 26 degrees back, was 55); each board has its own
  number, colours, build and glasses for about one in four; far boards pose once a tick. Its four
  test files green, check passes; the full unit suite was not run (the join runs it). Sheets in
  `WindsurfingMMZB-graphics-figure/.screenshots/figure/real_vs_game/final/`. **The lead's look:
  from the side it now reads as windsurfing; the hands are still at eye level and the harness
  lines too long.**
- **The main finding of wave 3, for the team (FQ9 in `physics_requests_figure.md` on the figure's
  branch):** the physics stands the rig 15 to 20 degrees too upright. Measured in the game on a
  beam reach at 18 and 24 kt: rake 18 degrees (the videos: 33 to 41), lean to windward 22
  degrees (video 07: about 28), the boom 1.13 to 1.16 m above the deck at the hands (the videos'
  stance: about 0.94 m). So the hands sit at eye level, the lines are 2.7 forearms long (1.2 is
  real) and the hips stay 0.46 to 0.49 of a leg high (0.2 to 0.43 is real). The picture follows
  the physics, so this work cannot mend it; it is a physics question for Max and Michiel.
  The facts for that decision are in [research/rig_rake_for_the_team.md](research/rig_rake_for_the_team.md)
  (read-only research, nothing run): the 18 degrees is where the autopilot's steering balances,
  not a limit (raising the 25 degree stop to 35 changed nothing in an earlier test); why real
  boards sit at about 31 degrees is Michiel's open question Q55; the reality check already fails
  its rake and lean rows; by hand arithmetic the rake and lean explain the whole boom gap.
- **Track S (the sail's look) reported at 02:45:** `cfd0b70` on `graphics/sail-look`, pushed.
  The sail is now film and cloth (clear, tinted and printed film, woven cloth at the luff, head
  and foot; all 36 brand sails repainted), with batten pockets, seams, patches and both numbers;
  check 628 files, its tests green. Its own sheets, real frame against game, are in
  `WindsurfingMMZB-graphics-sail/.screenshots/sail/real_vs_game/` and its notes in
  `notes_sail.md` on its branch. **The lead's look: the material is better close up, but from
  behind and to leeward the sail still reads as a dark, solid print where the real one is mostly
  see-through film, and the sun behind the sail does not make it glow as in the real frame.**
  Not measured: the graphics card's time (reads 0.00 ms tonight). Not committed on purpose: the
  36 rebuilt sail models (track R's) and `gear_set.json`.
- **Disk:** C: has 5.4 GB free at 02:55 (the floor is 4 GB; a play folder needs 6 GB). The
  agents are told to keep pictures few and small.
- **The kit (track B):** B3 `8b235cc`; the first independent look failed it (the sunglasses a
  visor band, the harness a band on the buttocks); repair round 1 `74e255c`; the re-check says
  **ready to show** (`WindsurfingMMZB-graphics-body/.screenshots/review/kit_b3_r1/REVIEW.md`).
  Left as minor, for a second short repair when an Opus place is free (a message to the body
  agent): the helmet's stripe has saw-toothed edges, its ear covers and dial, the glasses are
  flat aviators where a sports wrap belongs, the shoes, more girth for the big build. The
  sunglasses are now off by default and worn by about one racer in four (the real frames show
  racers mostly without; the lead told the team).
- **Next actions, in this order (1 and 2 are done; the join of 4 is done; the looks at the joined game are out; then 3's repairs):**
  1. When B3 reports: the independent look at the kit (Opus, `briefs/REVIEWER.md`, run in the body
     folder), and its findings back to track B.
  2. **At 01:31, just after the 5-hour reset of 01:30** (the window stands at 74 %, so not before):
     three Opus rebuilds: `briefs/wave3_F_stance.md` (folder `-figure`: the rig measured first,
     the feet in the straps, the seated stance), `briefs/wave3_R_shape.md` (folder `-rig`: the wide
     sleeve, the profile, twist and leech as one curve, the red ribbon at the masthead, the flip in
     a real gybe), `briefs/wave3_S_look.md` (the new track S: folder `WindsurfingMMZB-graphics-sail`,
     branch `graphics/sail-look`, made from the rig's `90c0ea5`: film and cloth, the brand
     liveries, battens and seams). At most three Opus at once: if B3 or its reviewer is still out,
     S waits for the free place.
  3. When each reports: an independent look per track (Opus), the findings back to the track, at
     most two rounds; what still fails is reported as failing.
  4. The join of milestone 3 (Sonnet, as `join_m2.md`), an independent look at the whole game at
     the player's own camera, then the play folder (L6) and the documents (L5).
  5. After that, if the week allows: what wave 3 was before (`briefs/wave3_R.md`: the board's and
     the fin's cues, the small parts, the surfaces; the rest of `briefs/wave3_B.md`; F3.1 and F3.2:
     the gybe's foot change, falls that go limp, the fleet's cost).
- **For the team, found on the way** (details in each track's `physics_requests_<track>.md`):
  - In the game as it ships `leg_sway_m` and `harness_jolt_n` are always 0 (the harness rope is
    off), the rider's own pitch and roll rates are 0 (their switches are off), and the fall shares
    stay under 0.31 in normal sailing: the picture reads them, but they do not move.
  - The rig reads the private `SailModel._strip_on` and `_strips` until the physics offers getters.
  - The mast's bend against video 07: 0.11 m drawn at 1.8 m above the boom by the tunnel's law,
    about 0.2 m in the video.
  - **The stance may be held back by the physics' rig**: in the videos the rig is raked back 33 to
    41 degrees and leaned about 28 degrees to windward, which brings the boom to the chin of a
    sailor who sits low; in the game the boom is above the head of a sailor in that seat. Track F
    measures the game's rake, lean and boom height first in wave 3 and reports the numbers.
- **Usage at the last probe:** 19 Dec 04:18: 5-hour 65 % (resets 06:30), week 59 % (resets Mon
  21 Dec 16:00), top model's week 18 %. Tonight about 4 points of the 5-hour window cost 1 of the week. About 5 points of the 5-hour window cost 1 point of the
  week. No wake-up is set for after Mon 21 Dec 15:30.
- **To continue in a new chat:** "continue the graphics overhaul from
  Documentation/reports/graphics_overhaul/PROGRESS.md on branch graphics/overhaul-18dec".

## Token ledger

Points are percentage points of the 5-hour window (the probe's number after minus before).

| When | Run | Model | Tokens (agent's own count) | 5-hour points | Result |
|---|---|---|---|---|---|
| 18 Dec 20:45-21:20 | Planning: five research agents (physics state against the picture; documents and tools; usage and permissions; body mesh sources; what a slalom racer wears), the lead's reading and questions, four usage probes | Sonnet x3, Haiku x1, guide x1, Fable | 0.12 M + 0.18 M + 0.17 M + 0.07 M + 0.06 M | about 9 (all of the window so far) | This plan |
| 18 Dec 21:35-22:05 | The independent review (Opus, xhigh) and the preflight L0 (Sonnet); the lead's fixes to the plan | Opus x1, Sonnet x1, Fable | 0.25 M + 0.09 M | 7 (9 to 16) | Five blockers and fifteen should-fixes answered (PLAN section 12); baseline.md |
| 18 Dec 22:10-22:15 | L2: seven reference lookups, and the proof that an agent commits in its own folder | Haiku x8 | 0.49 M together | see next row | Seven notes in `research/`; the proof passed |
| 18 Dec 21:38-21:51 | L1: the capture set | Sonnet | 0.11 M | 16 to 19 with L2 and the lead's briefs | `tools/graphics/`; the "before" set |
| 18 Dec 21:51-22:47 | Wave 1: B1 (31 min), R1 (41 min), F1 (55 min); B2 and R2 started in it | Opus xhigh x3 | 0.35 M + 0.43 M + 0.52 M | 25 (19 to 44) for the hour: about 7 per Opus run with the lead's turns | The body `8de216e`, the rig `89832ed`, the figure `dfd02ef` |
| 18 Dec 22:50-23:05 | The join of milestone 1 | Sonnet | 0.16 M | in wave 2's row | `9ad7a9a`, join_m1.md |
| 18 Dec 22:23-23:22 | Wave 2 so far: B2 (50 min), R2 (49 min); F2 still out | Opus xhigh x3 | 0.51 M + 0.44 M | 14 (44 to 58) with the join and the lead's turns | The kit `1c6681d`, the rig `90c0ea5` |
| 18 Dec 22:50-00:03 | F2 (73 min), the join of milestone 2, B3 started, two research runs on the videos (stance, sail), the showcase page | Opus xhigh, Sonnet x3 | 0.59 M + 0.15 M + 0.13 M + 0.13 M | 16 (58 to 74) with the lead's turns | The skinned sailor `2ee111e`; the join `02d061e`; the two research notes |
| 19 Dec 00:05-01:30 | B3 (the kit's detail), the independent look at the kit, repair round 1, the lead's briefs for wave 3 | Opus xhigh x3, Fable | not noted | about 10 (74 to the window's end at 83 to 85) | The kit `8b235cc`, then `74e255c`; the look failed it, then passed it |
| 19 Dec 01:32-02:58 | Wave 3: S (73 min), R (85 min), F (86 min); the kit's re-check | Opus xhigh x4 | 0.50 M + 0.60 M + 0.68 M | 30 (0 to 30); the week 49 to 53 | The sail's look `cfd0b70`, the sail's shape `2ca3692`, feet and stance `742fd25` |
| 19 Dec 02:54-03:22 | Three per-track looks started and stopped for the disk (3 to 8 min each); the join of milestone 3 (13 min); the rake research (2 min) | Opus xhigh x3 (stopped), Sonnet x2 | join 0.09 M, research 0.13 M | 7 (30 to 37); the week 53 to 54 | `cea5c87`, join_m3.md; research/rig_rake_for_the_team.md |

## Log

**18 December 2026, evening.** The team asked for a total graphics overhaul: every moving part of
the physics visible, and a detailed sailor. Read: the picture's code, the physics' state (what is
computed and never drawn), the documents (E08, E16.S07, the video measurements). Asked and answered:
D1 to D7 in the plan. Found a way to read the usage limits from inside a session
(`tools/usage_probe.py`: a one-word Haiku request's reply carries the 5-hour and weekly numbers).
Branch and folder made from main `c573829`.
