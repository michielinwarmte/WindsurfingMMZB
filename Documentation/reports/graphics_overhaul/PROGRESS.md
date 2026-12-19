# Graphics overhaul: progress

The plan: [PLAN.md](PLAN.md). Branch `graphics/overhaul-18dec`, folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`.

## State (update after every launch, report and join)

- **Round 3's end (19 Dec 13:50), read this first.** The game is `0906d09` on
  `graphics/overhaul-18dec` (pushed, nothing in `main`); the play folder is
  `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics-r3`. No agent is running.
  **The independent look (`joined_r3`, 13:42; findings in `.screenshots/review/joined_r3/REVIEW.md`,
  not in git): "better than the build Max played: yes, but only in the gybe."**
  | Row | Verdict | Against the build Max played |
  |---|---|---|
  | The sail through the sailor in the gybe | FAIL (the 3 cm gate is met in none of 6 cases) | better: deepest 15/17 to 10/11.5 cm at 12 kt, 8/8 to 6/7 at 18 kt, 8/10 to 8/6 at 24 kt; the time spent more than 4 cm inside the rig fell from 6 s to 0.9 s at 12 kt and from 0.9-1.9 s to 0.13-0.3 s at 18 kt |
  | The flip against video 01 | MINOR | better: "it is a flip now" (the mast near upright, slow, whip, catch; no jump at the end) |
  | Weight | FAIL (nothing can be seen) | same |
  | The arms | FAIL (still thin: the forearm 0.35 to 0.4 of the face's width, real 0.55 to 0.65; the pinch at the armhole unchanged) | same |
  | Nothing else got worse | PASS | same |
  | The tack | not judged (not worked on) | - |
  Its word per track: **the gybe: keep. The arms: keep (no harm, but not the fix). Weight: take
  it out or switch it off (it cannot be seen).** The lead's decision: the gybe and the arms stay;
  weight stays in at its real size for now, because it does no harm and is tested, and is named
  to Max as not answering his point; taking it out is one revert. What Max would still say, by
  the reviewer: the mast still clips the arm and the leg as the sail comes over; he stands tall
  through the flip with one arm hanging and the board stops; the arms are still way too thin;
  nothing moves with weight.
  **The cost with a full fleet, measured at last on a quiet PC (13:43, the release build of
  `0906d09`, `tools/fleet_measure.sh --sizes=16,20 --seconds=15`):** 16 AI boards 39 frames a
  second (a frame 25.7 ms; all boards' physics 13.3 ms a tick; the rest of a frame 6.1 ms);
  20 AI boards 7 frames a second (a frame 138 ms; physics 15.8 ms a tick; the rest 6.7 ms).
  With 20 boards the physics alone nearly fills the 16.7 ms tick, and the game falls behind.
  There is no number from before the overhaul, so how much of "the rest of a frame" the new
  picture added is not known; round 2 measured the detailed sailor's own share at 0.02 ms.
  **Next, for whoever continues (round 4, on Max's word, after Monday's reset):**
  (1) the arms: the shoulder's skinning in the raised pose (the collarbone lifting with the arm,
  the weights round the armhole), measured in that pose; (2) the gybe to the 3 cm gate: the near
  shoulder, hip and thigh make room late in the flip (the probe gives the ticks), a low compact
  pose, then the tack (17.8 cm today); (3) weight that can be seen: the body's follow-through,
  and Max's decision on the rig's weld in pitch (launcher 7 of the play folder shows the
  candidate); (4) the stance, left alone by Max (D15): the steering switch for the player and
  the rake study's physics are the way; (5) a build of `main` to measure what the picture costs
  with 16 and 20 boards; (6) the roadmap's and the backlog's stories for rounds 2 and 3 (only
  roadmap row GR21 and the progress log were written; BOARD.md and the epics were not);
  (7) open with Max: remove `imageio-ffmpeg` from the AppleTvMirror Python environment or not;
  exclude `source` from Windows search or not.
- **Round 3 was joined (19 Dec 13:27): `0906d09`** on `graphics/overhaul-18dec`,
  pushed; `main` untouched (`c573829`). No file under `Game/sim`, `race`, `net`, `maps`,
  `config` or the player's controller differs from `main`; import 0 errors; check 652 files, 0
  failed; 1520 unit tests, 1519 passing (the one known red); 4 engine error lines in the test
  logs, the tests' own. **What the three tracks brought** (PLAN_ROUND3):
  - **G, the gybe** (`bbd30d6`, 29 minutes and two repairs): through the flip the drawn mast is
    carried 17 degrees forward and is back on the physics' mast when the flip ends (a test:
    within 2 degrees); the swing whips (10 to 90 % of it in 0.26 s of a 0.6 s flip); the belly and
    battens go over at 0.8 of the flip with one small overshoot; the hand holds the mast, the free
    hand reaches for where the boom will land, feet, hips and trunk keep off the mast and the
    arriving sail. The clash probe is now `tools/graphics/clash_probe.gd` with
    `tools/graphics/clash_gate.sh`. Deepest clash in the gybe, before to now: 12 kt 13.2 to 10.2
    and 14.1 to 11.5 cm; 18 kt 7.6 to 6.2 and 8.0 to 7.4; 24 kt 8.6 to 7.6 and 9.8 to 6.3.
    **The 3 cm gate is met in no case.** Left: knees and shins on the mast at 12 kt, the arms at
    24 kt, the trunk at the catch. The first hand-over had one case worse and a red test; the
    second left a bone jumping 11.2 cm in a tick (found by the whole suite, in a file the builder
    had not run); both mended. The tack was cut for the budget (17.8 and 18.0 cm, unchanged).
  - **I, weight** (`809b345`, 16 minutes and a 6-minute add-on): the mast's top lags and springs
    back (2 Hz, 5 mm per m/s2, capped at 0.25 m), the head shakes (3 Hz, capped at 6 degrees),
    the leech trembles for about 0.3 s after a shake; zero in still sailing; the rig's frames and
    the hands unchanged (tests in the new `test_rig_flex.gd`, 9); 2.1 to 2.5 microseconds a board.
    Measured: the masthead moves 2.5 cm (SD) at 18 kt and 5 cm at 24 kt, up to 15 cm.
    **It cannot be seen at the player's camera, not even at three times the strength on the
    roughest water** (the dev views take `--weight=<multiplier>`; sheets in
    `pictures/r3_weight/`). The body's follow-through was not built (it needs the arms solved
    again after the dip). So Max's point is not answered by the picture: what a player would see
    is the physics' rig welded to the deck in pitch (`rig_pitch_with_deck`).
  - **A, the arms** (`a351399`, 12 minutes, Sonnet): 4 mm of suit thickness on the arms (2 on
    the legs), a forearm that keeps more girth, muscle 0.75 to 0.9 and weight 0.4 to 0.45, the
    variety's lowest girth 0. At rest: upper arm 31.1 to 35.1 cm round, forearm 25.0 to 29.1,
    wrist 14.4 to 16.8. The pose costs the forearm only 6 %. **The lead opened the builder's
    before and after (`.sim_output/arms/sheet_arms.jpg` in `-graphics-body`): almost no
    difference in the picture.** With the arms raised to the boom the upper arm is pinched at the
    shoulder into a thin band that comes out of the vest's armhole; that is how the shoulder is
    skinned (the collarbone does not lift with the arm), it was there before, and it is not
    mended. It is the first job of a next round.
  **The play folder:** `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics-r3`
  (630 MB), a release build of `0906d09`, made by the lead: round 2's six launchers and settings
  files, and a seventh, an EXTRA candidate on the lake with the rig held steadier over chop
  (`--sailor.rig_pitch_with_deck=0.25 --sailor.rig_pitch_with_deck_nose_down=1`, the player's
  board only, the 18 December folder's pattern; off in the game). Launchers 1, 3 and 7 were
  started once on the console exe for 22 s: alive, no error line; 2, 4, 5 and 6 were not
  started; no clips. Round 2's folder is untouched. **Running (13:28):** the independent look
  at the joined game (Opus, name `joined_r3`, [briefs/r3_REVIEW.md](briefs/r3_REVIEW.md)).
  **The disk:** at 13:05 C: fell from 7.3 to 1.1 GB in minutes and came back to 8 GB by itself:
  the Windows search indexer writes its index in bursts (measured 48 MB a second). The lead
  removed the import caches of `-graphics-sail` and `-graphics-body` (rebuildable) and set the
  guard to 1.5 GB. 13:29: 6.6 GB free. **Usage:** the week reached 76 % at about 13:15; only
  the closing steps run now. Still to do on a quiet PC: the frame rate with 21 boards.
- **Round 3 started (19 Dec 12:36).** Max played round 2's build (the play folder
  `WindsurfingMMZB-play-19dec2026-graphics-r2`, `5e1d349`) and named six things (PLAN_ROUND3
  D18). Four investigations measured them (PLAN_ROUND3 section 2); Max then answered: leave the
  stance for now (D15), the gybe's fault is the sail going through the sailor (D16), keep the
  stop at 80 % (D17). The plan is [PLAN_ROUND3.md](PLAN_ROUND3.md); its independent check is
  answered in its section 8. Before it started, round 2's last repair was joined: `1097b61`
  (F6, `f616383`: the free hand stays at the chest through the flip and takes the boom as it
  arrives; figure 30, sailor 61, sailor_figure 14, drawn_rig 5 tests; check 651 files, 0 failed)
  and `1a3501d` (track M's cost page and tools). **Runs out (launched 12:36):** track G (the
  gybe and the tack, Opus, `-graphics-figure`, `graphics/r3-gybe`, 60 min), track I (weight,
  Opus, `-graphics-sail`, `graphics/r3-weight`, 45 min), track A (the arms, Sonnet,
  `-graphics-body`, `graphics/r3-arms`, 40 min). **Next:** the join in this folder, one
  independent look at the joined game against the build Max played
  ([briefs/r3_REVIEW.md](briefs/r3_REVIEW.md); "before" is `-graphics-rig` on `graphics/r2-play`),
  a new play folder `...-graphics-r3` if the week is under 78 % by then. No repair round.
  Usage 12:22: week 73 %; builders wrap up at 76 %; the closing steps never past 80 %. C: 7.3 GB.
  Still to do by the lead on a quiet PC: the frame rate with 21 boards.
- **Round 2, in time order below; its last state is the bullet "The independent look at the
  joined game" and the two after it in time (track M, then F6 above).**
- **Round 2 started (19 Dec 10:13):** Max asked for a second plan on 19 December
  (09:50): mend what is still not what the team wants, with independent looks, and start by
  itself. The plan is [PLAN_ROUND2.md](PLAN_ROUND2.md); its independent review is answered in its
  section 12. **Runs out:** track F (the stance, folder `-graphics-figure`, branch
  `graphics/r2-figure`), track S (the sail, `-graphics-sail`, `graphics/r2-sail`), track P (the
  rake study, `-graphics-rig`, `physics/rig-rake-study-19dec`), all Opus, launched 10:13, capped
  at 75, 75 and 50 minutes. **Next:** an independent look at F and at S in their own folders
  ([briefs/r2_REVIEW.md](briefs/r2_REVIEW.md)); join what passes; a repair round only if the week
  is at 73 % or less; then track M (the play folder, clips, cost) in `-graphics-body` on
  `graphics/r2-measure`. Usage at 10:09: 5-hour 33 % (resets 11:30), week 68 %, stop at 78 %.
  The usage watch and the disk guard run in the background (C: 11 GB free).
- **Track P reported (19 Dec 10:29, 15 minutes, 0.22 M tokens): the rake study is done,**
  `91e0326` on `physics/rig-rake-study-19dec`, pushed; the page is
  `research/rig_rake_study.md` on that branch (it comes into this branch at the join). No file
  under `Game/sim`, `config`, `race`, `net`, `maps` or the player's controller differs (the lead
  checked the diff: empty). **The answer to Q55:** on a straight course the sail's pull must act
  over the fin; the game's sail puts its centre of effort 0.71 m behind the mast (a fixed 35 % of
  the boom, old code), the game's own pressure-based strip sail 0.3 to 0.35 m; that 0.4 m is about
  15 degrees of rake. With the existing switch `SailConfig.strip_sail` on and the stop at 40 the
  autopilot's rake is 26 to 32 degrees, the hands 0.13 to 0.18 m lower, the wet length 0.38 to
  0.58 m; the cost is 8 to 15 % of speed at 18 to 24 kt and 30 % at 12 kt. **What Max sees on his
  own board** (beginner, hands-off): rake about 10.6, lean about 9.7 degrees, the boom 1.38 m at
  the hands (the autopilot: 17.6, 21.6, 1.16 m), because the beginner's steering tilts the rig to
  leeward by as much as it rakes. The lead re-ran the study's first number: rake 13.642 degrees,
  centre of effort 0.013 m behind the fin, the balance's sum -3.5 N m: the same. P also changed
  `Game/dev/figure_stance.gd` (a `--pilot=player` option, 5 lines), a file track F may touch too:
  the join minds it. Not built: any physics change (PLAN_ROUND2 section 11).
- **Track F reported (19 Dec 11:01, 48 minutes, 0.31 M tokens): the new seat is built but not
  on.** `7fc4e14` on `graphics/r2-figure`, pushed; figure tests 29 and sailor tests 60 pass, the
  check passes; no forbidden file differs (the lead checked). In the game: round 1's pose with
  the head held nearly upright (`HEAD_UPRIGHT_SHARE` 0.8, was 0.5). Behind two switches, off:
  the seat worked out from the boom, and the hard ceiling (hands never above the eyes). With them
  on, 7 of the figure's own tests fail (knee give, drop, hang-back, pull-in, catapult sink, back
  leg softer, standing elbows at 6 kt): the pose then sits at the ceiling, so every sink the
  physics asks for would lift the hands over the eyes. The trial tucks in at 24 kt as the videos
  do (trunk in the picture 18 to 22 at 18 kt, 8 to 14 at 24 kt; round 1 leaned back further), but
  the elbows are no longer (98 to 107 at 18 kt against 103 to 112; 83 to 90 at 24 kt port), and
  on the player's controller they stay at 69 to 77. **The lead opened the side and close sheets
  (`.screenshots/r2_figure/` in F's folder) and decided: the switches stay off.** On today's
  rig the trial reads as standing tall with bent arms, not better. F2 (12 kt) and F3 (the gybe's
  way out) are not met and cannot be by the picture: the boom stands 1.55 m over the deck at
  12 kt and 1.58 to 1.74 m after the gybe, and a 1.75 m sailor's eyes are at 1.63 m. New tools
  that stay: `tools/graphics/stance_probe.gd` (angles in space and in the side picture, the
  player's controller, the gybe, gusts, cost) and `--controller=player` in the figure view.
  **Running (11:05): F4**, the same agent: the seat search on the raked rig that track P found
  (the existing strip sail on by command line only), as tables and one sheet for the team's
  decision. Track S is still out. Usage 11:01: 5-hour 46 %, week 70 %.
- **Round 2 is joined (19 Dec 11:30): `5e1d349`** on `graphics/overhaul-18dec`, pushed; report
  [join_r2.md](join_r2.md). Three clean merges (the rake study `91e0326`, the sail `61c8972`,
  the figure `e19d656`); no file under `Game/sim`, `race`, `net`, `maps` or `config` differs
  from `main`; import 0 errors; check 651 files, 0 failed; 1509 unit tests, 1508 passing (the
  one known red). Four pictures in `pictures/showcase/r2/`; the joiner's own word on them: 02
  (the player's controller) shows the board luffing head to wind, because the sailing scene
  does not sail a reach hands-off, and 04 is not a proven mid-flip. **Running (11:31):** the
  independent look at the joined game (Opus, name `joined_r2`, in this folder, "before" in
  `-graphics-body`; [briefs/r2_REVIEW.md](briefs/r2_REVIEW.md), D13) and track M (Sonnet, in
  `-graphics-rig` on a new branch `graphics/r2-play`: the play folder
  `WindsurfingMMZB-play-19dec2026-graphics-r2`, clips, the cost last). **Next:** the reviewer's
  word decides whether the flip and the head stay; then the documents and the summary. Max's
  answer on D14 (the steering switch) is open. Usage 11:31: 5-hour 1 % (new window, resets
  16:30), week 71 %; C: 9.3 GB free. (The times of the two reports below were written a few
  minutes ahead: S's last stretch came in at about 11:22 and F5 at about 11:20.)
- **The independent look at the joined game (`joined_r2`, 19 Dec 11:50, 20 minutes, 0.30 M
  tokens): "better than this morning: yes, a little. Keep the flip: yes. Keep the head: yes."**
  Findings in `.screenshots/review/joined_r2/REVIEW.md` (not in git). Rows: the flip MINOR,
  better (at 18 kt the sail sweeps over in about 0.8 s, was a 0.3 s whip, video 0.6 s; from
  above the clew goes round the nose like video 01; off the plane about 1.2 s; the mast lying
  back is the physics' and not worse); the head PASS, better (was tipped back at the sky, now
  level); the film PASS (the builder is right about tripletone); the southsails name PASS,
  better; the autopilot's stance MINOR, same; the loose leech MINOR, same, kind b (twist 21 to
  23.5 degrees, hidden by the upright rig); the 20 sails never sampled MINOR, same, nothing
  laughable (confirmed: savanna freerace 7.0's back third black from leeward, from a dark brown
  leech panel in its livery; soft pocket steps on five sails seen close; new: the gg sails'
  leech print pale from leeward); the whole MINOR, same. **Two FAIL rows, neither new:**
  (1) the gybe's body and hands: the hands up to 0.35 m over the eyes in the carve and 0.30 m
  on the way out (0.25 this morning), and through the flip the free hand hangs at the hip, now
  lower (0.55 m over the deck, was 0.82) and for longer; (2) **the player's own board, looked at
  for the first time:** at 18 kt he stands upright with the boom at his face, elbows 55 to 75
  degrees, boom 1.39 m, rake 12; mostly kind b. Its word on the raked-rig sheet: the boom comes
  12 cm lower but the sailor stands taller; what is missing is the hang. The lead opened sheets
  01 and 04 and decided (rule 5): both changes stay. **Running (11:52): F6**, the same stance
  agent, 25 minutes: the free hand through the slower flip (up at the chest and reaching for the
  new side, as in video 01). Track M is still out. Then: a second join by the lead, a short
  re-check of the gybe by the same reviewer, M's rebuild from the final commit. Usage 11:51:
  5-hour 5 %, week 72 %.
- **Track M reported (19 Dec 12:05): the play folder exists.**
  `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics-r2`, 618 MB, a release
  build of `5e1d349`; `c181c0e` on `graphics/r2-play`, pushed (its tools and `measure_r2.md`).
  Six launchers (open water 18 kt, 24 kt with waves, the lake, Sotavento, a race on the lake
  with 11 AI boards, the menu), each with the push gauge, the body on the mouse, the gamepad
  and a brand sail; each came up with no error line in 30 s (checked through the console exe
  with the same arguments; the release exe writes no log). Clips in its `clips/`: open water
  18 kt (12 s), 24 kt with waves (12 s), the lake (12 s), all on the autopilot, and a gybe made
  of 100 stills from the rig view (4 s; not a live run: the sailing scene cannot be told to
  gybe). **The cost is not settled:** with 21 boards the graphics card's time is 2.51 ms with
  the detailed sailor off and 2.53 ms on, the boards' drawing 1.18 and 1.20 ms, so the sailor's
  own extra cost reads 0.02 ms; but the frame rate read 7 to 10 a second while another agent's
  Godot was running, and the on/off switch's effect on the AI boards is not proven. **To do on a
  quiet PC: the frame rate with 21 boards again.** One slip: `pip install imageio-ffmpeg` (the
  clips' encoder) landed in the Python environment of another project, `source/AppleTvMirror`,
  because that is the `python` on this PC's path; Max is told. C: 7.1 GB free. The play folder
  must be built again from the final commit if F6 changes the game.
- **S's last stretch reported (19 Dec 11:31, 27 minutes): no code changed.** `61c8972` on
  `graphics/r2-sail`, pushed (notes and sheets only). (1) The mast lying back through the flip
  is the physics': at the boom's swap its rake goes from -25 to +25 degrees in one tick, and the
  mast stays 38 to 43 degrees off upright for about 1.2 s; the drawn mast catches up in 0.3 s and
  then follows within 1 to 2 degrees. The drawn rig adds nothing, so nothing was changed; a
  physics request is written. (2) savanna freerace 7.0's black back half is round 1's; cause not
  found (ruled out: the panel picture, the materials, camber, stall; its sail stands at a wider
  angle to the board, so the back half may be seen from its shaded side). (3) s3kauai 6.1's top
  pocket: not reached. (4) The pocket bends on five sails: cause not found (the pockets do lie
  on the mesh's batten rows). Left for a next round: these, the slalom savannas' dark clew
  corner, show-through on two sails, the sleeve from close ahead.
- **F5 reported (19 Dec 11:29, 17 minutes): the body anchored to the physics stays off.**
  `e19d656` on `graphics/r2-figure`, pushed; no test changed; figure 29 and sailor 60 tests pass
  with it off. On the player's controller at 18 kt the physics' body point is 0.98 m outboard
  and 0.57 m up; the figure's hips are 0.64 m out and 0.82 m up (0.27 to 0.34 m inboard of the
  point, 0.25 m higher); the hands are 0.33 to 0.44 m out and 1.39 to 1.45 m up; the eyes at
  1.50 m. Hips at that point with the trunk in line would leave the shoulders about 1.1 m from
  the hands; the arms reach 0.62 m. **So on the player's board the physics' body and its boom
  cannot be joined by a person** (on the autopilot the hips are only 0.09 to 0.18 m inboard).
  The trial: elbows 123 to 141 only with the hands 1 to 5 cm over the eyes; with a 7 cm margin
  elbows 84 to 105 on the player's board (the game now: 69 to 79) but 80 to 94 on the autopilot
  (now 101 to 112): worse there, so off. In the pictures the game now and the trial look almost
  the same. **The stance work of round 2 ends here:** the seat search, the ceiling and the
  anchored seat are in `figure_skeleton.gd` behind switches that are off; the game's sailor
  differs from round 1 only by the head held nearly upright.
- **F4 reported (19 Dec 11:12, 6 minutes): the raked rig alone does not give the stance.**
  `6bdb5da` on `graphics/r2-figure`, pushed; the probe and the figure view now take
  `--sail.<field>=` through the shared `Game/dev/physics_overrides.gd`; nothing under `Game/sim`
  or `Game/config` changed. With the strip sail on by command line (autopilot, open water) the
  rake is 30 to 31 degrees and the boom 1.04 to 1.06 m at the hands (0.12 m lower), but the lean
  falls to 16 to 21, the board sails 16.5 kt at 18 kt of wind (23.2 today) and the physics hangs
  the body out less (share 0.62 against 0.89). The sheet
  (`.screenshots/r2_figure/sheet_candidate_raked_rig.jpg` in F's folder; the lead opened it):
  (b) round 1's pose on the raked rig stands tall over the rail with straight legs; (c) the new
  seat there is a crouch with the hands at the face. Neither reads like the videos' low seat with
  long arms. **What is missing is the hang-out itself, not only the boom's height.** So the
  strip sail by itself is not the cure for the stance (PLAN_ROUND2 D14 changed). The lead's hand
  geometry (estimate): the videos' stance needs the boom near 1.0 m at the hands AND the body
  hung out about 45 degrees; on today's rig (1.16 to 1.19 m) a straight body can lean about 35
  degrees before the hands pass the eyes, which gives elbows near 108 degrees: round 1's pose.
  **Running (11:14): F5**, the same agent, 25 minutes: the player's own board, the body anchored
  to where the physics has it (there the figure's elbows are 69 to 77 degrees and its hips 0.44 m
  from the physics' body point); on only if clearly better there and no worse on the autopilot.
- **Track S reported (19 Dec 11:03, 50 minutes, 0.36 M tokens): the flip is mended.** `1392e6c`
  on `graphics/r2-sail`, pushed. **S1:** the drawn boom's clew crossed the board in 0.20 s (the
  whip); now a gybe's flip takes 0.6 s on the plane and 1.6 s off it, by the board's speed when
  it starts (the 3 and 8 m/s limits are estimates), at an even pace; the largest clew step is
  0.10 to 0.13 m a tick (was 0.25); new `test_drawn_rig.gd`; one line in `windsurfer.gd` passes
  the speed to the drawn rig. The tack has no one-step swap and is unchanged. **S2:** no change:
  films with a colour keep it on the lake (s3kauai teal, savanna orange); tripletone 7.7 is a
  smoke livery by its own colours, not a teal film (the lead opened `S2_film_lake.jpg` and
  agrees). **S2b:** the picture draws all the twist the physics has (17.6 degrees at the head);
  only the upright rig hides the head falling off from astern. **S3:** southsails' name moved
  clear of the sleeve; left: pocket bends on five sails, s3kauai 6.1's top pocket, show-through
  on two, and new: savanna freerace 7.0's back half reads black from leeward. The lead opened
  `S1_gybe_vs_v01_side.jpg`: the pace is right, but the drawn mast lies far back while it goes
  over, where video 01's stays near upright. **Running (11:10): S's last stretch** (25 minutes:
  the mast through the flip, savanna freerace 7.0, the top pocket, the pocket bends) and **F4**.
  Then, by decision D13 of PLAN_ROUND2: one join, one independent look at the joined game, M.
- **Where round 1 ended (19 Dec 07:20):** milestone 3 is joined, repaired twice and
  pushed: **`4ee465a`** on `graphics/overhaul-18dec` (reports [join_m3.md](join_m3.md),
  [join_m3_r1.md](join_m3_r1.md), [join_m3_r2.md](join_m3_r2.md); check 649 files, 0 failed;
  1504 unit tests, only the one known red; no file under `Game/sim`, `race`, `net`, `maps` or
  `config` changed since the start). Both independent reviewers gave their last word:
  **the sail: ready to show** (`sail_m3_r2`); **the sailor: ready to show as "the stance on
  today's rig"** (`sailor_m3_r1`), with round 1's pose. What still differs most from real life
  is the physics' rig standing about 15 degrees too upright (PH47, Q55,
  [research/rig_rake_for_the_team.md](research/rig_rake_for_the_team.md)): a decision for Max and
  Michiel. Eleven final pictures are in `pictures/showcase/m3/`. Nothing is merged to `main`. No
  standalone play folder was built: C: has about 3.2 GB free and a build needs 6. Instead there
  is a launcher folder for the team's look, `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics`
  (five launchers and a README; each starts the installed Godot on this work folder with the
  push gauge, the body on the mouse and the gamepad on; launchers 1, 3, 4 and 5 were started
  once: the game came up, 0 script errors, the log holds only the "no Vulkan surface" line of
  a display that is off). The page for the team is [SHOWCASE.md](SHOWCASE.md). No agent is
  running; the documents are written and corrected (`18d570e`, `3a4ba2a`). This folder's import
  cache is left in place so the launchers start at once.
- **Before that (19 Dec 00:20):** milestones 1 and 2 are joined and pushed (`02d061e`: the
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
- **Runs out (19 Dec 07:25):** none. The usage watch and the disk guard were stopped by the lead
  at the end. The four track folders' import caches are removed; the lead's is kept for the
  launchers.
- **The third join (07:17):** `4ee465a`, pushed; report [join_m3_r2.md](join_m3_r2.md). It
  merged only the sail's `8704642` (clean); the forbidden-files diff is empty; import 0 errors;
  check 649 files, 0 failed; 1504 unit tests, 1503 passing (the known red). Eleven final game
  pictures (1600 x 900 JPG) in `pictures/showcase/m3/`, 01 to 11; the twelfth, a fleet, was left
  out (two tries showed only the player's board). The lead looked at 01, 04, 07 and 11: the
  player's camera reads as windsurfing; the feet are under the straps (the joiner's line "beside
  the strap loops" is a misreading of picture 07); three brand sails read as film race sails.
- **The sailor's last word (`sailor_m3_r2`, 06:57, on the figure folder's `78e00c1`): keep the
  pose it passed.** Findings in the figure folder's `.screenshots/review/sailor_m3_r2/REVIEW.md`.
  F's round 2 pose is better at 18 kt (MINOR: hands 7 to 9 cm above the eyes, front elbow 145,
  hips 0.51 to 0.54 leg, "more like a racer") and fails at 24 kt (hands 11 to 18 cm above the
  centre of the head: the pull-up look again; the loop 0.70 to 0.76 m). So `78e00c1` is NOT in
  the joined game; it stays as the head of `graphics/sailor-figure` only, a candidate for when
  the rig's rake is decided. One bounded extra try by the lead's choice, outside the plan's two
  rounds (07:00, 5 minutes): round 2's seat with the hands held at eye level in every wind: not
  clearly better than the passed pose (the arms stay bent, elbows 95 to 115), so nothing was
  committed; the try is saved in the figure folder's
  `.sim_output/stance/figure_skeleton_r2_lasttry.gd`. The lesson: with the boom where the physics
  holds it, the pose cannot have both the hands at the face and long arms.
- **The sail's last word (`sail_m3_r2`, 06:48, on the sail folder's `8704642`): READY to show.**
  Findings in the sail folder's `.screenshots/review/sail_m3_r2/REVIEW.md`. Checked: the battens
  on 16 sails (all seven brands, the smallest and largest of each, 18 and 24 kt, both tacks), the
  player's camera on the lake and open water, the gybe from above. No FAIL left. PASS: savanna
  8.0's prints, the head and roach, the masthead, the glow, the far side's number boxes. MINOR:
  the battens (no zig-zag anywhere; a soft bend at the belly on nielstrots 6.5 and 9.0 and gg
  5.7, a small step on southsails 6.0 and savanna 5.5, s3kauai 6.1's top pocket folds near the
  head); southsails 6.0's name runs under the sleeve; a few show-through texts still crisp;
  tinted film over dark water still reads as glass on tripletone; the sleeve a thin wedge close
  from ahead; the profile from behind (slightly better). The physics': the rig about 15 degrees
  too upright, the rig whipping over in 0.2 s in the gybe, the board stopping. Not judged: the 20
  brand sails outside the sample; tack, gust and chop were not shot again.
- **Track F's repair round 2 reported at 06:49:** `78e00c1` on `graphics/sailor-figure`, pushed
  (its four test files green, check passes). **Its builder did not look at it in any picture**
  (the 40 minutes ran out) and did not run the shake measurement. By its numbers: the seat follows
  the sail's force against the sailor's weight; 18 kt: hands 0.21 m above the shoulders, front
  elbow 123 to 127 degrees, hip angle 140, trunk 27 to 29; 24 kt: lower and more upright (hips
  0.45 leg, hip angle 121, trunk 19 to 21) with the hands 0.29 to 0.31 m above the shoulders and
  the hook 0.74 to 0.76 m from the boom (it was 0.47 to 0.52); 12 kt elbows 78 to 84 (not
  mended); the gybe's worst knee tick 4.0 to 4.4 cm. So it is NOT joined: the reviewer decides
  between it and round 1's pose, which passed and is in the joined game.
- **The sail's repair round 2 reported at 06:11:** `8704642` on `graphics/sail-look`, pushed (it
  holds the joined `a8b4ce9` line; its five test files green, check 649 files). The kinked
  battens had two roots: the printed pocket did not lie on the batten's own row of the cloth (the
  shader moves the cloth between battens, so the print bent in steps and the tip left it), and
  the belly's measured profile had a sharp corner at the draft (now rounded, `DRAFT_ROUND` 0.12,
  in the shader and `RigVisuals` alike, with a test). Every pocket now lies on its batten's line
  on all 37 sails; savanna's name and number boxes have their own panels and its head is wider;
  coloured film is lit like 62 % of an opaque cloth of its colour, so it keeps its colour over
  dark water. Left, by its own word: black smoke film still reads as dark glass over bright
  mountains; in the gear view four savanna sizes show the name mirrored and faint (not looked at
  in the game's own view); the sleeve close from ahead not done. It committed the six savanna
  models and all 37 pictures. Sheets in the sail folder's `.screenshots/sail/real_vs_game/`
  (`r2_player_cam.jpg`, `sails_large_1.jpg` to `_4.jpg`). The sail folder's cache is removed.
- **The documents are written (06:41):** by a Sonnet agent, three commits `8b4a829`, `db0fd71`,
  `175126c`: [README.md](README.md) for this folder, ROADMAP (new GR17 the detailed sailor, GR18
  the sail and rig, GR19 the load view, GR20 what is left open, PH47 the rig's rake with Q55; GR3
  and GR5 updated), the backlog (E08.S02 to review; new E08.S07 blocked on Q55, E16.S10 the sail,
  E16.S11 the postponed parts and the cost; the dashboard page rebuilt), a new entry in
  `Documentation/PROGRESS_LOG.md`, the map in `Documentation/README.md`. **Lines the lead must
  still correct after the last reviews** (they say "pending" or "still running"): ROADMAP GR18;
  E16.S10's status, tasks and notes; README's "Where it stands"; PROGRESS_LOG's sail line;
  BOARD's "Done this sprint"; the sailor's round 2.
- **Next, for whoever continues:** (1) the team's look at the showcase page and the branch;
  (2) the team's decision on the rig's rake (PH47, Q55); with it the figure track's seat can be
  tuned again (`78e00c1` and the last try are the starting points); (3) a play folder once C: has
  6 GB free (L6 of the plan: launchers after `WindsurfingMMZB-play-18dec2026-realism`, each also
  with the mouse body on; the release build must be made on the branch); (4) the cost: the
  graphics card's time and the frame with 21 boards on the release build (not measurable
  tonight); (5) the reviewers' left-over minors (film over dark water, a few pocket lines, one
  name under the sleeve, the sleeve from ahead, the gybe's squat, 12 kt's folded arms, the face);
  (6) the postponed parts of wave 3 (`briefs/wave3_R.md`, the rest of `briefs/wave3_B.md`, the
  gybe's foot change, limp falls). Roadmap GR17 to GR20 and backlog E16.S10, E16.S11, E08.S07
  hold these.
- **The re-check of the sail (`sail_m3_r1`, 05:47): still NOT ready.** Findings in
  `.screenshots/review/sail_m3_r1/REVIEW.md`. FAIL: the battens on savanna 8.0 (the player's
  default sail by the reviewer's word): the printed pockets zig-zag with three or four kinks, and
  the brand's swoosh lies over the number box; a step in the pocket line on s3kauai and gg_sails
  5.7. Better: the battens on the other sails, the masthead, the head's cut, the see-through and
  the glow, no mirrored text. New MINOR: tinted film over dark water or land reads as dark grey
  glass. Same, the physics': the upright rig, the boom's one-step swap in the gybe.
- **The re-check of the sailor (`sailor_m3_r1`, 05:56): READY to show, as "the stance on today's
  rig", not as "really good stance".** Findings in `.screenshots/review/sailor_m3_r1/REVIEW.md`.
  No row fails. PASS: feet, hands, the lines and the hook (the loop 0.46 to 0.52 m), the kit
  (helmet, slim harness, vest, shoes, builds), the fleet. MINOR: the stance (the hands now at eye
  level, but the body a stiff tall line, the elbows bent to 101 to 117 degrees, and at 24 kt it
  leans back further where real sailors tuck in), 12 kt (the arms folded to 60 degrees), the
  gybe's body (upright with the arms up through the carve, a squat after the flip; the knee snap
  is gone: 4.4 cm a tick, was 18.3). Most of it is the physics' boom, 1.2 m up and only 0.3 m to
  windward of the feet. Not judged: glasses on a sailor in the game, a planing fleet at mid
  distance.
- **Repair round 1 is joined (05:37):** `a8b4ce9`, pushed; report
  [join_m3_r1.md](join_m3_r1.md). Four clean merges (R `5eebf6f`, S `6058859`, F `ca5af2a`, the
  kit `9671537`); no file under `Game/sim`, `race`, `net`, `maps` or `config` changed; the sails'
  37 panel pictures redrawn on the new outline and committed; check 649 files, 0 failed; 1504
  unit tests, the one known red only. Its six pictures are in `.screenshots/overhaul/m3r1_join/`
  (the joiner committed them although that folder is ignored by git: small, left as it is).
- **Track F's repair round 1 reported at 05:19 (79 minutes):** `ca5af2a` on
  `graphics/sailor-figure`, pushed (it holds the joined game and the kit's `0822416`; its four
  test files green, check passes). By its own numbers at 18 to 24 kt: the hands 0.13 to 0.14 m
  above the shoulders (was 0.32), the hips 0.73 to 0.77 legs high (was 0.46 to 0.49: the body now
  one straight line), the lines' loop 0.47 to 0.52 m (was 0.68 to 0.73; real 0.3 to 0.45: not
  met), the gybe's worst knee tick 4.5 cm (was 18) and elbow 8.5 cm (was 12), the hips within
  0.5 m of the physics' centre of mass (was 0.85); the per-tick allocations gone. Not met, by its
  own word: the elbows are bent 100 to 115 degrees while planing (under this boom it is the hands
  by the face or long arms; it put the hands first), and at 12 kt the hands are at the nose with
  the elbows near 70 degrees. Sheets in the figure folder's `.screenshots/figure/r1/`. The lead's
  look: it reads as a sailor hanging in one line on a high boom; the bent arms are what the eye
  catches now.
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
- **Usage at the last probe:** 19 Dec 07:12: see the last line of `.logs/usage/usage.csv`; at 06:52 5-hour 10 % (resets 11:30; the last window ended at about 88 %), week 64 % (resets Mon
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
| 19 Dec 03:23-05:37 | Two independent looks at the joined game (17 and 34 min); repair round 1: R (22 min), S (41 min), F (79 min), the kit's rounds 2 and 3 (12 and 6 min); the second join (18 min) | Opus xhigh x7 runs, Sonnet x1 | looks 0.21 M + 0.30 M; the join 0.09 M; the builders' counts are running totals | 35 (37 to 72); the week 54 to 60 | Both looks said not ready; `a8b4ce9`, join_m3_r1.md |
| 19 Dec 05:38-06:30 | The two re-checks (9 and 18 min), the sail's repair round 2 (23 min), F's round 2 started and paused | Opus xhigh x4 | re-checks 0.05 M + 0.09 M more; the sail 0.10 M more | 14 (72 to 86 at 06:08, about 88 at the reset); the week 60 to 63 | The sailor passes; the sail `8704642` |
| 19 Dec 06:33-07:17 | F's round 2 (16 min) and its extra try (5 min), the sail's last review (15 min), the sailor's last review (5 min), the documents (5 min), the third join with the final pictures (15 min) | Opus xhigh x4 runs, Sonnet x2 | the join 0.13 M, the documents 0.16 M | see `.logs/usage/usage.csv`; the week 63 to about 65 | The sail passes; the sailor keeps the passed pose; `4ee465a` |
| 19 Dec 09:50-10:13 | Round 2: the lead's reading, PLAN_ROUND2.md, five briefs, the plan's independent review (9 min) | Fable, Opus xhigh x1 | review 0.17 M | 6 (27 to 33); the week 67 to 68 | Five blockers and eleven should-fixes answered (PLAN_ROUND2 section 12) |

## Log

**18 December 2026, evening.** The team asked for a total graphics overhaul: every moving part of
the physics visible, and a detailed sailor. Read: the picture's code, the physics' state (what is
computed and never drawn), the documents (E08, E16.S07, the video measurements). Asked and answered:
D1 to D7 in the plan. Found a way to read the usage limits from inside a session
(`tools/usage_probe.py`: a one-word Haiku request's reply carries the 5-hour and weekly numbers).
Branch and folder made from main `c573829`.
