# The game's sailor against the papers (science plan, Phase 2)

State of 12 December 2026, branch `physics/hull-science`, written by Fable on Max's desktop PC. Progress and what waits for a decision: [PROGRESS_OTHER_PC.md](PROGRESS_OTHER_PC.md).

What this is: how far a sailor's body can hang out while the hands hold the boom, worked out from the body's segments the way the foil paper on the shelf does it, and set beside the game's sailor, beside Max's own video and beside the measured harness force. **Nothing the game plays has changed.** Two things are proposed (section 8); both change the rider or the reality check, so they wait for Max.

**The short version**

1. **A body holding the boom reaches less far out than the game's sailor hangs.** A 1.75 m body with its feet 0.22 m from the centreline and its hands on a boom 1.50 m up a rig that leans 25 degrees to windward can put its centre of mass at most 0.70 m out from its feet (0.92 m from the centreline). The game's full hike is 0.86 m from the feet (1.08 m from the centreline), 23 % further, and on its ordinary beam reaches from 14 to 24 kt the game's sailor already hangs 0.77 to 0.83 m out. About the centreline that is 8 to 14 % more righting moment than the body can make, 17 % at the full hike (section 5).
2. **Max's video says the same, once its scale is put right.** The earlier reading of video 07 gave 1.03 m from the front ankle. It scales the whole picture by the trunk, but in all four frames the legs then come out 1.2 to 1.5 m long (a body's are 0.86 m) and the arms up to 0.96 m (an arm is 0.68 m). Rebuilt from a body's real lengths along the picture's own directions, the centre of mass is 0.69 m out (0.67 to 0.71), the body model's limit almost to the centimetre. The reality check judges the game against the 1.03 m and calls it "off" in all 18 rides; against 0.69 m the game is close on flat and open water (section 4).
3. **The harness force from that video stands.** It comes from a ratio of lengths, so the scale drops out: 9.2 to 9.6 N per kilogram of rider at a full hike (section 4).
4. **With the hang bounded by the body the game sails almost the same.** Nine reaches: the speed changes by -1.1 to +1.2 kn, the harness line carries 4 to 14 % less on the powered reaches, and the close reaches at 18 and 24 kt are steadier. Not built in: a proposal (sections 5 and 8).
5. **The harness force against Walls and Gale's measurement: the board's speed is 40 % of the gap.** With their sail (6.5 m²) and rider (82 kg) the game's line carries 627 N at 14 kt against their 415 N. The game's board does 28 kn there, theirs did 18.3. Slowed to 18.2 kn with extra drag, the game's line carries 541 N: still 1.3 times theirs. Their number is an average over whole reaches and is about half of what a full hike holds, so their sailor was not hiked flat (section 6).
6. **The two papers' own limits are round numbers or cannot be checked in full.** Mok et al. set the sailor's limit at 750 N m (750 N at 1 m), "defined", not measured. Hou et al.'s chart of the largest moment arm rises with the rig's lean as this report's body model does up to 40 degrees (within 0.04 m); beyond that their body reaches further than a body with shoulders can (section 7).

The ladder of trust (the plan's rule): measured at full size, then a scaled model in a tank, then CFD that was checked, then theory, then an estimate. GPS never sets a number. Everything in this report is statics and geometry on a published body table, plus one video read by eye; where a number is an estimate it says so.

---

## 1. What the game's sailor does today

The sailor is one point mass (the centre of mass) that the posture moves: out to windward with the hike (`lean`, 0 to 1), aft with the hang-back, down as it goes out. The numbers that matter here (`Game/config/sailor_default.tres`, `sail_default.tres`, `board_default.tres`):

| What | Value | Where it came from |
|---|---|---|
| Mass with wetsuit and harness | 85 kg | Max, 30 October 2026 |
| Height | 1.75 m | the config |
| The centre of mass from the feet, along a straight body (`body_reach_share`) | 0.57 of the height, 1.00 m | Gourlay and Martellotta 2011 (1.03 m on 1.80 m); Winter 2009 |
| The centre of mass from the centreline at a full hike (`lean_max_m`) | 1.08 m | a straight body 30 degrees above the water, from photos (PH28), an estimate |
| The feet at a full hike (`feet_rail_m`) | 0.22 m from the centreline | the board; Max's straps are 0.15 (back) and 0.25 m (front) out |
| The centre of mass above the deck at a full hike | 0.50 m (`lean_height_drop_m` 0.435) | photos, an estimate |
| The rig's lean to windward at a full hike (`max_rig_lean_deg`) | 25 degrees | the config; video 07 reads 24 |
| The boom up the mast (`boom_height_m`) | 1.50 m | the middle of Max's 1.40 to 1.60 m |
| Where the hands hold the boom (`hand_grip_m`) | 0.70 m from the mast | Max, 29 October 2026 |

So the game's own full hike is a body 0.86 m out from its feet. On a straight body that is the 1.00 m of reach laid 30 degrees above the water.

**What it does on a reach** (the reach check, flat water, steady wind, the last 15 of 40 s, read from the traces; today's default gear, the 8.0 m² sail and the 85 kg rider):

| Beam reach in | Board speed | `lean` | Centre of mass from the centreline | from the feet | above the deck | Rig lean | Harness line |
|---|---|---|---|---|---|---|---|
| 14 kt | 26.7 kn | 0.96 | 1.05 m | 0.83 m | 0.49 m | 24.3° | 644 N |
| 18 kt | 29.9 kn | 0.93 | 1.02 m | 0.80 m | 0.49 m | 23.7° | 652 N |
| 24 kt | 33.3 kn | 0.90 | 0.99 m | 0.77 m | 0.49 m | 22.6° | 655 N |

The game's sailor is nearly fully hiked on every beam reach from 14 to 24 kt.

## 2. What was read

| Source | What it gives | Kind |
|---|---|---|
| Hou et al. 2024, the foil performance model on the shelf (subscription copy, not in git), section 2.1.3, equations 3 and 4, figures 6 and 7 | The method: the body as five segments (foot and shank, thigh, trunk and head, upper arm, forearm and hand), closed into a loop by the line from the hands on the boom back to the footstrap; the pose that puts the centre of mass furthest from the mast joint gives the largest moment. A 1.80 m body's segment lengths (figure 7a) and the largest moment arm by the rig's lean, 1.25 m upright to 1.90 m at 60 degrees toward the sailor (figure 7b, read off the chart) | theory, for a foil board |
| de Leva 1996 (Journal of Biomechanics 29, 1223 to 1230), table 4, men; read from the open copy of the table in BMClab's notes (`github.com/BMClab/BMC`, `data/BSP_ZdeLeva.txt`) | Each segment's share of the body's mass and where its own centre sits. This is the table Hou et al. use | measured (on people, by scanning) |
| Winter 2009, figure 4.1 (after Drillis and Contini 1966) | Segment lengths as shares of the height. Already used by `tools/video/sailor_forces.py`. **Quoted from the textbook's figure as widely reproduced, not read again here** | measured (on people) |
| Mok et al. 2023 (subscription copy), sections 2.2 and 4.1 | The sail's rolling moment about the mast foot must stay under the sailor's righting moment; the limit is "defined at 750 Nm, corresponding to a sailor weight of 750 N and a rolling moment arm of 1 m" | a round reference, not measured |
| Walls and Gale 2001 (subscription copy; read in full on 9 December, the plan's Phase 2 paragraph) | The harness line's force over whole reaches: 415 N (6.5 m², about 14 kn) and 382 N (5.0 m², about 25 kn), one 82 kg sailor, 1990s gear | measured on the water |
| Gourlay and Martellotta 2011 (the spec's [S2]) | The centre of mass 1.03 m from the feet on a 1.80 m sailor; a full hike is a body "at least 20 to 30 degrees above horizontal" (RS:X) | theory with estimates |
| Video 07 (Max's own, from ahead, a close reach), the joints read by eye on four frames (`tools/video/sailor_forces.py`, 26 November 2026) | The body's pose at a full hike on a slalom board | measured by eye on one camera |

**Not read:** Hou's PhD thesis (2025, the full version of the sailor model with its joint ranges). Its server puts a captcha in front of the download, so a script cannot fetch it; a person can, in a browser ([link](https://repository.hkust.edu.hk/ir/bitstream/1783.1-151258/1/1783.1-151258.pdf)). Taylor et al. 2017 (a way to measure a sailor's own hang with sensors) is a method for later, not a number.

## 3. The body model

**The tool:** [tools/sailor_segments.py](tools/sailor_segments.py). It works in the plane across the board. The feet stand at a given distance from the centreline, the hands hold a point on the boom, and between them the body is a chain: shank, thigh, trunk with the head, upper arm, forearm with the hand. Each joint bends only the way a joint does (the knee 0 to 140 degrees and never backwards, the hip from 10 degrees back to 120 degrees forward, the elbow 0 to 145 degrees, the upper arm from 30 degrees behind the trunk to overhead). The tool tries every pose on a grid of 2 degrees and then on a grid of a quarter of a degree around the best, and reports the pose whose centre of mass is furthest out. A grid cannot stop at a local best the way a solver can.

The body's numbers are the published tables' (section 2). Two checks of the body itself:

- standing straight with the arms down, its centre of mass is at 0.564 of the height; the game uses 0.57 and Winter gives 0.55 to 0.57;
- the arm from the shoulder to the middle of the grip is 0.675 m on a 1.75 m body; Hou's figure has 0.60 m on 1.80 m, so the arm here is the longer of the two.

**The joint ranges are this report's own** (Hou et al. give theirs no numbers). They matter little: in every best pose below without a harness line the knee and the elbow are straight or nearly so and the hip is folded 13 to 69 degrees, all well inside the ranges. Only with a short harness line on an upright mast does a range bind (the hip at its 10 degrees back), and that case is not a real stance.

**The result, by the rig's lean** (the game's sailor: 1.75 m, 85 kg, feet 0.22 m out, boom 1.50 m up; the boom along the centreline and the mast not raked; [data/sailor/segment_model_game_sailor.txt](data/sailor/segment_model_game_sailor.txt)):

| Rig lean to windward | Centre of mass from the centreline | from the feet | above the deck | The weight's moment about the centreline |
|---|---|---|---|---|
| 0° | 0.59 m | 0.37 m | 0.83 m | 493 N m |
| 10° | 0.73 m | 0.51 m | 0.73 m | 612 N m |
| 20° | 0.86 m | 0.64 m | 0.70 m | 719 N m |
| **25° (the game's full hike; the video's 24°)** | **0.92 m** | **0.70 m** | 0.62 m | **768 N m** |
| 30° | 0.97 m | 0.75 m | 0.58 m | 812 N m |
| 35° | 1.02 m | 0.80 m | 0.49 m | 851 N m |
| 45° | 1.10 m | 0.88 m | 0.39 m | 915 N m |

The reason is simple to picture: the hands cannot leave the boom, the arm is 0.68 m long, so the shoulders stay within 0.68 m of the boom. The body gets further out only when the rig comes over with it.

**What else moves the number** (all at a rig lean of 25 degrees; the same file):

| Changed | From the feet |
|---|---|
| The mast raked aft 17 or 31 degrees (the videos read about 31) | 0.71 m (the boom is lower; the body sits lower, 0.58 m above the deck at 31°) |
| The boom 1.30 to 1.60 m up the mast | 0.71 to 0.69 m |
| The hips kept 0 to 0.5 m above the deck | no change (in the best pose they are 0.44 m up) |
| The legs kept straight, as on the video | no change |
| The hands 0.15 m to leeward of the mast's plane (a boom that points to leeward of the centreline) | 0.63 m |
| The hands 0.30 m to leeward | 0.56 m |
| Hooked in, the hook held 0.35 to 0.45 m from the boom (Max's lines: 0.30 to 0.40 m), the mast raked 31° | 0.61 to 0.66 m |
| Hooked in, the same lines, the mast not raked | 0.42 to 0.59 m, with the elbows bent 66 to 128 degrees: a line this short does not fit a boom this high, the real rig is raked |

So 0.70 m is the upper end. A boom that points to leeward, or a short harness line, takes some of it away.

**The check against the paper's own chart** (`sailor_segments.py --paper`; [data/sailor/segment_model_against_paper_chart.txt](data/sailor/segment_model_against_paper_chart.txt)). The paper gives no boom height, no joint ranges and no distance from the footstrap to the mast joint, so only the chart's rise can be compared: how much further out the centre of mass comes as the rig leans over, for the paper's 1.80 m body.

| Rig lean toward the sailor | 10° | 20° | 30° | 40° | 50° | 60° |
|---|---|---|---|---|---|---|
| The paper's chart (figure 7b, read by eye), rise from upright | 0.15 m | 0.27 | 0.38 | 0.49 | 0.58 | 0.65 |
| This model, the paper's arm (0.60 m), boom 1.50 m | 0.13 | 0.25 | 0.35 | 0.43 | 0.48 | 0.51 |
| This model, the paper's arm, boom 1.60 m | 0.14 | 0.26 | 0.37 | 0.45 | 0.51 | 0.54 |

Up to 40 degrees the two agree within 0.04 m. Beyond that the paper's body keeps reaching and this one stops. A likely cause (read from the paper's figure 7a, not stated in its text): its leg, trunk and head segments add up to the whole body height (0.65 + 0.45 + 0.70 = 1.80 m) and the arms join at the end of that chain, so its shoulders sit where the top of the head is. A body's shoulders are at 0.82 of its height. Past 40 degrees of rig lean a slalom sailor is not sailing anyway.

## 4. Against Max's video

`tools/video/sailor_forces.py` (26 November 2026) reads the rider's joints by eye on four frames of video 07, filmed from ahead, and turns pixels into metres with one scale: the trunk in the picture, shoulder to hip, is taken as 0.50 m. From that the reality check (`tools/realism/cases.json`, row `com_out`) has its reference: **the centre of mass 1.03 m (0.93 to 1.17 m) to windward of the front ankle**, on a body line 60 degrees from upright.

That cannot be right for this body, and the picture's own numbers show why. **The tool:** [tools/video_body_scale.py](tools/video_body_scale.py) uses the same pixel positions and nothing else. Table: [data/sailor/video07_body_scale.txt](data/sailor/video07_body_scale.txt). The video itself is not on this PC, so the frames were not looked at again; this is arithmetic on the joints that are in git.

- **1.03 m out on a line 60 degrees from upright puts the centre of mass 1.20 m from the ankle.** A 1.75 m body standing straight has it 0.93 m from the ankle. No pose brings it further away than that.
- **One scale does not fit the picture.** In all four frames the thigh (214 to 243 pixels) and the shank (180 to 256) are each longer than the trunk (157 to 187). On a body the trunk (0.50 m) is longer than either (0.43 m). By the trunk the picture has 311 to 371 pixels to the metre; by the legs 477 to 560.
- **With the trunk's scale the rest of the body is too big:** the legs come out 1.21 to 1.47 m long (0.86 m on the body), the arm from shoulder to hands 0.77 to 0.96 m (an arm is 0.68 m), and the hook 0.59 to 0.83 m from the boom (Max's lines put it at 0.30 to 0.40 m). With the legs' scale the hook is 0.40 to 0.49 m from the boom, which fits his lines.

A far camera can only make a segment look shorter (when it points toward or away from the camera), never longer. So the trunk is the segment the picture shortens, and distances scaled by it come out too long. A camera close to the board would add perspective on top; either way the trunk is the wrong ruler.

**The body rebuilt.** The same tool lays a body's real lengths along the directions the picture shows (shank, thigh, trunk, head; the arm no longer than an arm) and takes the centre of mass from the segments. No segment can span more across the picture than its own length, so this is the most the centre of mass can be out in the pose the picture shows:

| Frame | Shank, thigh, trunk from upright | Hips from the ankle | Centre of mass out | up | Body line from upright |
|---|---|---|---|---|---|
| 1 s | 71°, 70°, 9° | 0.81 m out, 0.29 m up | 0.69 m | 0.47 m | 56° |
| 3 s | 71°, 68°, 8° | 0.80, 0.30 | 0.68 m | 0.48 m | 55° |
| 5 s | 61°, 71°, 11° | 0.78, 0.35 | 0.67 m | 0.52 m | 52° |
| 7 s | 77°, 69°, 11° | 0.82, 0.24 | 0.71 m | 0.43 m | 59° |
| **Median** | | | **0.69 m** | 0.47 m | 55° |

The rider hangs in a "7": the legs nearly straight and 70 degrees from upright, the trunk nearly upright above the hips, the hips 0.8 m out and 0.3 m above the ankle.

**Three numbers now agree:**

| | Centre of mass out from the feet |
|---|---|
| The body model, hands on the boom, rig lean 25° | 0.70 m at most |
| The body model with the hands where the rebuilt video has them (0.23 m out and 0.92 m above the ankle) | 0.70 m, 0.49 m above the deck, the hips 0.30 m up, the body line 55° from upright |
| Video 07 rebuilt from real lengths | 0.69 m (0.67 to 0.71), 0.47 m above the ankle, the hips 0.24 to 0.35 m up, the body line 55° |
| The earlier reading (the trunk's scale) | 1.03 m (0.93 to 1.17) |

The rider on the video hangs at the body's limit, and that limit is 0.7 m.

**The harness force does not depend on the scale.** It is the weight times one length divided by another (moments about the feet), so a wrong scale drops out, and a mixed scale changes it little: 779 to 814 N for an 85 kg rider, 9.2 to 9.6 N/kg, with 68 to 70 % of the rider's weight hanging on the boom. The reality check's rows `harness` (9.2 N/kg) and `rig_carries` (68 %) stand.

**What it means for the reality check.** The row `com_out` compares each ride's median distance with 1.03 m, give or take 0.15, and all 18 straight rides are "off" (0.42 to 0.81 m). Against 0.69 m the picture is different:

| Rides (the run with every switch off, `h1_off`) | The game's centre of mass out from the feet |
|---|---|
| Flat water, 20 to 30 kt (3 rides) | 0.74 to 0.81 m: above the body's limit |
| Open water's waves, 18 to 35 kt (7 rides) | 0.63 to 0.77 m: at or just above it |
| Sotavento's short sea, 20 to 35 kt (8 rides) | 0.42 to 0.68 m: under it (a median over rides with waves and falls) |

### A known length on the frames (13 December 2026, NEXT_PLAN.md step 5, S2)

The videos folder was gone from this PC, so video 07 was fetched again (`tools/video/video.py fetch`, the same Short, 1080 x 1920, 17.9 s; outside git) and the four frames were looked at with this question in mind. The joints of `sailor_forces.py` still sit on the body (its `--overlays`), so the pixel positions of 26 November hold. The ruler is a length that does not belong to the body: **the board, 72 cm wide** (INDEX.md: a 72 cm board and a 7.4). Its dark outline, seen from ahead, was read end to end on fine grids (`grid_overlay.py --step 10 --scale 2`): 317, 323, 329 and 343 pixels at 1, 3, 5 and 7 s, each end about +-8 pixels. Tool and table: [tools/video07_board_scale.py](tools/video07_board_scale.py), [data/sailor/video07_board_scale.txt](data/sailor/video07_board_scale.txt).

| Frame | Pixels per metre, by the board | Centre of mass out from the front ankle | By the trunk (26 November) | The legs by the board's scale (a 1.75 m body: 0.43 m each) |
|---|---|---|---|---|
| 1 s | 440 | 0.83 m | 1.17 m | shank 0.49, thigh 0.55 |
| 3 s | 448 | 0.86 m | 1.04 m | 0.57, 0.50 |
| 5 s | 457 | 0.70 m | 0.93 m | 0.39, 0.50 |
| 7 s | 477 | 0.77 m | 1.03 m | 0.48, 0.45 |
| **Median** | | **0.80 m** (0.70 to 0.86) | 1.03 m | |

What it says:

- **The board rules 1.03 m out.** An independent ruler puts the rider 0.70 to 0.86 m out, never above 0.9: the trunk's scale was the wrong one, as section 4 found from the arithmetic.
- **The board's ruler is itself a little short for the body.** By its scale the legs come out 5 to 30 % longer than a 1.75 m body's. A camera can only shorten a segment, so either the rider is taller than 1.75 m or the outline read is narrower than 72 cm where it was read. The frames show why the second is likely: the board planes nose up and the camera is low and ahead, so the dark outline is mostly the bottom of the nose, seen head-on, which is narrower than the widest section by the straps. Scaled by the legs instead, the 0.80 m becomes about 0.69 m, section 4's rebuilt body.
- **So the video says 0.69 to 0.80 m.** The reality check's row `com_out` (`tools/realism/cases.json`; NEXT_PLAN.md names `tools/video/reality_cases.json`, but the row is in the realism suite) goes from 1.03 +- 0.15 m to **0.75 +- 0.10 m**, which holds both readings and all eight per-frame values but one (0.86).
- **For S1 this is weaker than section 4 made it.** The game's sailor hangs 0.77 to 0.83 m out on the beam reaches (0.86 at a full hike), inside the board-scaled band and above the body-scaled one. The video alone cannot say the game's sailor hangs too far; the body model (0.70 m, section 3) still does. S1 is measured on the new physics all the same (section 5's last part, NEXT_PLAN.md step 5.4), and the choice stays Max's.

## 5. Against the game

Section 1's table beside section 3's: at the rig lean the game has (23 to 24 degrees on a beam reach) a body reaches 0.67 to 0.69 m out from its feet. The game's sailor is at 0.77 to 0.83 m there and can go to 0.86 m. In righting moment about the centreline (the weight times the distance): the body 768 N m at most, the game 826 to 876 N m on those reaches and 900 N m at a full hike. **The game's sailor holds 8 to 14 % more than a body can, 17 % at the limit.**

The game's own full hike (a straight body 30 degrees above the water, 0.86 m out) is a real pose, but with the hands on the boom it needs the rig to lean 40 to 45 degrees (section 3's table: 0.84 m at 40°, 0.88 m at 45°). A slalom rig leans about 24 degrees (video 07). On a raceboard upwind in a breeze, the picture Gourlay and Martellotta describe, the rig does come over that far; that is where the straight body came from.

**What changes in the game if the hang is bounded by the body** (not built in; two settings passed to the reach check: `--sailor.lean_max_m=0.92 --sailor.lean_height_drop_m=0.315`, the centre of mass at most 0.70 m out from the feet and 0.62 m above the deck; [data/sailor/reach9_today_vs_hang_bounded.txt](data/sailor/reach9_today_vs_hang_bounded.txt)). The sim gives the same result every time for the same input, so these are single runs.

| Wind, course | Speed today | bounded | Harness today | bounded | Pitch swing today | bounded |
|---|---|---|---|---|---|---|
| 12 kt, close reach (60°) | 13.3 kn | 13.4 | 696 N | 655 | 0.00° | 0.00° |
| 12 kt, beam reach (100°) | 24.4 | 23.3 | 661 | 615 | 0.19 | 0.03 |
| 12 kt, broad reach (135°) | 10.8 | 10.8 | 231 | 229 | 0.06 | 0.06 |
| 18 kt, close reach | 19.8 | 18.8 | 769 | 747 | 0.41 | 0.02 |
| 18 kt, beam reach | 29.9 | 29.2 | 652 | 565 | 0.08 | 0.07 |
| 18 kt, broad reach | 19.8 | 19.6 | 375 | 365 | 0.26 | 0.27 |
| 24 kt, close reach | 21.2 | 20.1 | 744 | 714 | 0.37 | 0.05 |
| 24 kt, beam reach | 33.3 | 32.8 | 655 | 563 | 0.04 | 0.04 |
| 24 kt, broad reach | 35.9 | 37.1 | 689 | 592 | 0.10 | 0.04 |

- The close and beam reaches are 0.5 to 1.1 kn slower: the sailor holds less sail.
- The 24 kt broad reach is 1.2 kn faster. Not understood yet; the board rides on a shorter wet length there (0.88 to 0.71 m).
- The harness line carries 4 to 14 % less on the powered reaches, which moves it toward the measurements (section 6).
- The close reaches at 18 and 24 kt stop their slow pitching (0.4 degrees to under 0.1).

This was measured on flat water in steady wind only. Before it could become the default it needs the whole test suite, the manoeuvre matrix and the reality check's rides, as the hull's two switches had.

### The full checks on the new physics (13 December 2026, NEXT_PLAN.md step 5.4)

A frozen copy of `physics/realism-on` (cb17f30: H6 and F2 on, every step-3 switch off) with only the two numbers changed, in `sailor_default.tres` and the script's defaults (`.sim_output/otherpc/s1_copy`, outside git), measured with the same tools as the switch-on (step 2e), against those runs. Data: [data/realism_on/s1/](data/realism_on/s1/).

| Check | On (13 December) | S1 (the hang bounded) |
|---|---|---|
| **The hang against video 07** (`com_out`, 0.75 +- 0.10 m, the mean while sailing; the on run re-scored against the new number) | **10 of 18 rides within**; flat and open water 0.68 to 0.81 m (9 of 9) | **2 of 18**; flat and open water 0.56 to 0.66 m (2 of 9) |
| Realism suite, 87 rides: falls | 22 (fell off 21 times, 1 catapult) | 19 (all fell off), p = 0.58: no difference |
| **Nine-start wave rides, 90 rides: falls** | **61** (60 fell off, 1 catapult) | **38** (35 fell off, 2 catapults, 1 tipped over); fewer on 30 rides, more on 10: **p < 0.01** |
| Their worst rides (falls / speed kn) | open35_race 8 / 30.8, sota25_out_c25 7 / 15.9, sota35_in_race 20 / 17.5 | 0 / 29.1, 1 / 16.5, 14 / 18.1 |
| Speed on flat and open water (kn) | flat20_mid 29.2, open20_mid 26.5, open28_race 33.6 | 27.5, 23.7, 30.6 (1 to 3 kn slower) |
| Speed on Sotavento's sea (kn) | sota35_out_race 15.1, sota28_out_race 16.0 | 20.7, 17.0 (and planing more) |
| Realism suite, strict rows / all rows | 67 of 119 / 141 of 284 (re-scored) | 67 of 119 / 127 of 284 |
| Reach check, 120 s, flat (m/s) | 12 kt beam 12.67, 18 kt close 10.37, 18 kt beam 15.51, 24 kt close 11.00 | 11.97, 9.69, 15.03, 10.34 (the broad reaches +0.1) |
| Harness line, 18 kt beam reach | 653 N | 566 N |
| Matrix | 27 done, the two 24 kt gybes tip over | the same verdicts; straight 18 kt 13.17 to 12.34 m/s, the 18 kt tack's exit 10.43 to 9.71 |
| Lake suite (cost, lower is better) | 1916.7, 13 falls | 2000.1, 14 falls (beam reach in gusts 41.5 to 40.6 km/h) |
| All tests (1442) | 10 red | 19 red: 4 of them only the copy (`test_sail_strips` reads `Documentation/`, which the copy lacks); **6 new**: the sailor's own body numbers (`test_sailor_body`: the hips 0.62 m above the deck, not 0.5; the centre of mass 0.94 of a body from the feet, not 1.0), `test_rider_balance` (two: the hands hold less, a gamepad board at 9.5 m/s, not over 10), `test_rig_lean_and_fin_loading` (the sailor heels the board 6 degrees where 9 and 12 are asked; the helm), `test_recovery` (submersion 0.013, the limit 0.015); the 18 kt T1 race 8:14 (the limit 8:00); **one fewer**: `test_broad_reach_on_waves` passes |

What it says:

- **The bound pulls the hang under the video.** The game's sailor today does not sit at its full reach: its mean while sailing is 0.68 to 0.81 m on flat and open water, inside video 07's 0.70 to 0.86. Bounding the reach at 0.70 m (the body model's limit, section 3) moves the whole range down, to 0.56 to 0.66 m. The plan's question ("does the video agree with the body model's 0.70 m?") has a split answer: the video's rider is at 0.80 by the board's scale and 0.69 by the legs' scale, the game's unbounded sailor already sails between those, and the bounded one sails under both.
- **It takes away a third of the falls on the waves.** The nine-start wave rides fall 38 times instead of 61, a difference no chance explains (sign test, p < 0.01); the worst rides gain most (open35_race 8 to 0). The falls that go are the standing sailor's "fell off" (60 to 35); the catapults 1 to 2 (the fall kinds recounted on 14 December, [fall_kinds_recount_14dec.txt](data/realism_on/fall_kinds_recount_14dec.txt): the first count, 65 to 48 and 1 to 6, was wrong). A sailor further in holds less sail (the harness line 13 % lighter on the beam reach, 1 to 3 kn slower on flat water) and is thrown less by a lull.
- **It is a different sailor for every test that pins the body.** The six new reds are the body's own numbers and what follows from a shorter reach (less heel by the feet, less hold by the hands), not faults.

**For Max (the Stop of step 5):** S1 as planned buys fewer falls on the waves with a hang that no longer matches the video and 1 to 3 kn on flat water. A middle value (`lean_max_m` 1.00, `lean_height_drop_m` 0.375: halfway) was measured the same way (below). Nothing is switched on.

**The middle value (14 December 2026, 00:31 to 00:49, chain1 on 12 cores).** Run with `--extra="--sailor.lean_max_m=1.0 --sailor.lean_height_drop_m=0.375"` on the worktree. First a check that `--extra` gives the same rides as S1's frozen copy: three rides, starts 0 to 3, S1's values by `--extra` (`s1x_check`) against the copy (`s1_on_9starts`): **12 of 12 rows identical**, field for field. Then:

| | on | middle (1.00, 0.375) | S1 (0.92, 0.315) |
|---|---|---|---|
| Nine-start wave rides: falls (90 rides) | 61 | **51** (p = 0.38 against on) | 38 (p < 0.01) |
| the same, fall kinds: fell off / catapult / tipped over (recounted 14 December) | 60 / 1 / 0 | 46 / 5 / 0 | 35 / 2 / 1 |
| 87-ride suite: falls | 22 | 20 (p = 1.00) | 19 (p = 0.58) |
| The hang within 0.75 ± 0.10 m (18 rides) | 10 | **9** (flat and open 0.65 to 0.74, open35 0.61) | 2 |
| Realism, strict rows / all rows | 67 of 119 / 141 of 284 | 66 of 119 / 141 of 284 | 67 of 119 / 127 of 284 |
| Nine starts: strict / all rows | 16 of 49 / 40 of 134 | 17 of 49 / 41 of 134 | 17 of 49 / 36 of 134 |

So the middle value keeps the hang in the video's band and every realism row, but buys under half of S1's fewer falls on the waves (10 of its 23), within the noise (p = 0.38), and it has more catapults than on (5 against 1; S1 2; the old physics 6). The falls on the waves come with the hang: there is no value here that gives both. The data: [data/realism_on/s1/](data/realism_on/s1/) (`realism9_compare_on_vs_mid.txt`, `realism9_compare_s1_vs_mid.txt`, `realism_compare_on_vs_mid.txt`, `s1x_check_vs_s1_copy.txt`; the fall kinds: `../fall_kinds_recount_14dec.txt`, which replaces the wrong `fall_kinds_9starts_on_mid_s1.txt`).

## 6. The harness line's force

Three numbers exist for the force in the harness line:

| | Force | Per kilogram of rider | What it is |
|---|---|---|---|
| Walls and Gale 2001, 6.5 m², about 14 kn, board speed 18.3 kn | 415 N | 5.1 N/kg (82 kg) | a load cell on the hook, averaged over whole beam reaches, one sailor, 1990s gear |
| Walls and Gale 2001, 5.0 m², about 25 kn, board speed 19.9 kn | 382 N | 4.7 N/kg | the same |
| Video 07, statics on the pose (section 4) | 779 to 814 N | 9.2 to 9.6 N/kg (85 kg) | one moment of a full hike, an estimate |
| The game, default gear, beam reaches in 14 to 24 kt | 644 to 655 N | 7.6 to 7.7 N/kg | the reach check |
| The game with Walls and Gale's sail and rider, 14 kt | 627 N | 7.6 N/kg | the reach check |

**The measured average is about half of a full hike.** By the statics the line's force grows in step with how far the body hangs out. 5 N/kg against 9.2 to 9.6 N/kg says Walls and Gale's sailor hung, averaged over the reach, about half as far out as the rider on the video. With a 6.5 m² in 14 kn that is what one would expect: not much wind for that sail.

**The game's sailor is nearly fully hiked in the same wind**, because the game's board is so much faster. With the 6.5 m² sail and an 82 kg rider it does 28.1 kn in 14 kt of wind where the paper's lap was 18.3 kn. A faster board meets more wind, from further ahead.

**The test: slow the game's board to the paper's speed.** Extra drag at the fin (`--fin.cd_viscous_factor`, 0.5 today), everything else alone ([data/sailor/harness_by_board_speed.txt](data/sailor/harness_by_board_speed.txt)):

| Added drag (the fin's factor) | Board speed | Harness line | `lean` | Centre of mass from the feet |
|---|---|---|---|---|
| 0.5 (today) | 28.1 kn | 627 N | 0.93 | 0.80 m |
| 10 | 24.9 | 670 | 0.91 | 0.78 |
| 14 | 21.0 | 598 | 0.78 | 0.64 |
| **17** | **18.2 (the paper: 18.3)** | **541 N (the paper: 415)** | 0.63 | 0.47 |
| 20 | 16.8 | 518 | 0.55 | 0.39 |
| 30 | 15.2 | 466 | 0.47 | 0.30 |

At the paper's speed the game's line carries 541 N, 1.30 times the measured 415 N; at its own speed 1.51 times. **So the board's speed is 40 % of the gap** (86 of 212 N). What is left, 126 N or 30 %, has these candidates, none measured here:

- the paper's caveats (one sailor; logged once a second; the average takes in the slower parts of each reach; the wind is "about" 14 kn);
- the line's angle: in the game the line carries half the rider's weight even at a `lean` of 0.63 (402 of 804 N upward), so the sailor sits in the harness more than the body's sideways hang asks;
- the sail's side force for its drive, which is the sail rebuild's subject (`../sail_strips/PLAN.md`).

With the default gear (8.0 m², 85 kg) the same slowing changes nothing: at 18.3 kn in 14 kt the line still carries 656 N, the sailor still at a `lean` of 0.83. The bigger sail has the power to keep the sailor hiked at that speed.

So the gap to Walls and Gale is mostly not a fault in the sailor. It is first the board's speed in moderate wind (the validation's speed bands, hull.md's subject and the sail rebuild's), and it is an average set beside a steady state.

## 7. The papers' limits beside the game

| | The sailor's largest righting moment | About | Kind |
|---|---|---|---|
| Mok et al. 2023 | 750 N m: 750 N at 1 m | the mast foot | "defined", a round reference |
| The same arm for the game's 85 kg rider | 834 N m | the mast foot | scaled by weight |
| This report's body model, rig lean 25° | 768 N m: 834 N at 0.92 m | the centreline | geometry on published tables |
| The game at a full hike | 900 N m: 834 N at 1.08 m | the centreline | the config |
| The game on its beam reaches, 14 to 24 kt | 826 to 876 N m | the centreline | measured in the game |
| Hou et al. 2024, figure 7b | arm 1.25 m (rig upright) to 1.90 m (rig 60° over) | the mast joint, including the footstrap's distance from it, which the paper does not give | theory, a foil board |

Mok's 1 m is close to the game's 1.08 m; neither was measured. Hou's arms are not comparable as they stand: 1.90 m is further than a body's centre of mass is from its own feet, so the chart includes a distance from the footstrap to the mast joint of about 0.74 to 0.82 m (what this report's model needs to match the chart's 1.25 m upright). On a foil board the straps sit that far behind and beside the mast foot. On Max's slalom board the feet are 0.15 to 0.25 m from the centreline, which is the number used here.

## 8. For Max: what I recommend

| # | What | Options | My recommendation | How sure |
|---|---|---|---|---|
| S1 | The game's sailor hangs 0.77 to 0.86 m out from the feet; a body holding the boom reaches 0.70 m (sections 3 to 5) | (a) bound the hang by the body (`lean_max_m` 1.08 to 0.92, the height to match), after the full checks; (b) leave it | (a), but not on its own: it changes the rider (0.5 to 1.1 kn slower on close and beam reaches, a lighter harness, steadier close reaches), so it belongs with the next round of work on the rider, with the test suite, the matrix and the reality check run before and after | 80 % that the body's limit is about 0.7 m (two independent ways agree); 65 % that the game is better with it |
| S2 | The reality check's reference for the hang, 1.03 m, is scaled by the trunk, which the picture shortens (section 4) | (a) change the row `com_out` to 0.69 m, give or take 0.10; (b) first look at the four frames again on the PC that has the videos and read a length that is known (the boom's width, the board's width at the straps) | (b) then (a): the arithmetic is firm, but nobody has looked at the frames with this question in mind, and the videos are not on this PC | 85 % that 1.03 m is too big; 70 % for 0.69 m as the number |
| S3 | The harness force against Walls and Gale (section 6) | (a) keep the reality check's 9.2 N/kg as the full-hike value and Walls and Gale as the average over a reach; (b) tune the sailor toward 415 N | (a): 40 % of the gap is the board's speed, and an average is not a steady state. Nothing to change in the sailor for this | 75 % |
| S4 | The spec's [W1] row pairs Walls and Gale's 381.6 N with the 6.5 m² sail; it belongs to the 5.0 m² (found 9 December, the plan's Phase 2 paragraph) | correct the row | correct it when the spec is next edited for the sailor; it changes no number in the game | sure |

Nothing here was built into the game. S1 needs no new code (two numbers in the sailor's settings), so there is no switch to add; the measurement in section 5 passes them on the command line.

## 9. What is measured and what is estimated

- **Measured on people, published:** the segments' masses and centres (de Leva), the lengths as shares of the height (Winter, quoted from the figure, not read again).
- **Measured on the water, published:** Walls and Gale's harness force (one sailor, 1990s gear).
- **Read by eye off one camera:** the joints on video 07 (26 November 2026). This report's rebuild uses their directions and a body's real lengths; directions are distorted less than lengths, but they are distorted too if a segment points out of the picture's plane. The rebuilt 0.69 m is the most the pose allows, not a measurement to the centimetre.
- **This report's own choices:** the joints' ranges (they do not bind), where the hook sits on the body, the body being 1.75 m with average proportions. A rider built differently reaches a little further or less far (the tool, rig lean 25 degrees): arms 3 % longer give 0.01 m more, Hou's shorter arm (0.333 of the height) 0.04 m less, a 1.80 m body 0.73 m and a 1.85 m body 0.75 m.
- **Estimates in the game, unchanged:** the full hike's 1.08 m and its height (photos), the rig's 25 degrees of lean.
- **Not done:** the checks of S1 beyond the nine flat-water reaches; the frames of video 07 looked at again; Hou's thesis.

**To repeat:**

```
python -I Documentation/reports/science/tools/sailor_segments.py            # section 3's tables
python -I Documentation/reports/science/tools/sailor_segments.py --paper    # the check against the paper's chart
python -I Documentation/reports/science/tools/video_body_scale.py           # section 4
tools/reach_check.sh --winds=12,18,24 --twas=60,100,135 --sailor.lean_max_m=0.92 --sailor.lean_height_drop_m=0.315   # section 5
tools/reach_check.sh --winds=14 --twas=100 --csv=1 --fin.cd_viscous_factor=17 --sail.area_m2=6.5 --sail.luff_m=4.6 --sail.boom_m=1.95 --sail.boom_height_m=1.4 --sail.mast_m=4.6 --sail.rig_mass_kg=8 --sail.rig_com_height_m=1.7 --sail.twist_pressure_pa=140 --sailor.mass_kg=82   # section 6
```
