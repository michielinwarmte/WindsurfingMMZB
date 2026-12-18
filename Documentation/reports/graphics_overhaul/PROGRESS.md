# Graphics overhaul: progress

The plan: [PLAN.md](PLAN.md). Branch `graphics/overhaul-18dec`, folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`.

## State (update after every launch, report and join)

- **Milestone:** wave 1 is built (all three tracks reported and pushed); its join is out. Wave 2
  runs already, each track from its own wave 1.
- **Wave 1's commits to join:** body `8de216e` (branch `graphics/sailor-model`), rig `89832ed`
  (`graphics/rig`), figure `dfd02ef` (`graphics/sailor-figure`). The branches have moved on since,
  so the join merges these commits, not the branch tips.
- **Wave 2's commits to join:** body `1c6681d` (B2: ten poses checked and the weights mended, hand
  and foot poses in `sailor_bones.json`, all eight kit parts, 9 079 triangles), rig `90c0ea5` (R2:
  the mast as a beam on a joint at the foot, the belly's measured shape, the luff, stall by height,
  the flip from the bottom up, the load view on F3; R2.3 dropped for time, moved to wave 3), and
  the figure's last commit when F2 reports.
- **Runs out (18 Dec 23:30):** F2 only (Opus, since 22:50: the skinned sailor in the game, the
  kit's switches, the setting; the lead sent it track B's commit `1c6681d` to merge, with the
  hand's tube centre and the hook's mouth). The usage watch runs in the background (stops at
  5-hour 76 %, week 78 %). The team confirmed on 18 Dec 23:30 that stopping at 76 % is right.
- **Briefs ready for wave 3:** `briefs/wave3_B.md` (the helmet, shoes, digits and hook made right,
  the wetsuit's detail, variety, the far sailor) and `briefs/wave3_R.md` (the board's and fin's
  cues, the small parts, the surfaces). `wave3_F.md` is to be written from F2's report: the gybe's
  foot change, the mast hand in the tack, falls that go limp, the fleet's cost (F3.1, F3.2), the
  variety set per racer, `_shape_harness_lines`' arrays.
- **Joined:** milestone 1, at `9ad7a9a` (18 Dec 23:05): three clean merges, nothing under the
  physics changed, check 615 files, 1450 unit tests with the one known red, the rig view's GPU
  time within noise of before; the report is [join_m1.md](join_m1.md), the sheets in
  `.screenshots/overhaul/compare_before_m1/`. In stills milestone 1 looks nearly as before (the
  top a little more open, the masthead a little to leeward, sagging harness lines): it shows in
  motion. The joiner of milestone 1 is no longer out. Done before: L0 (baseline.md), L1
  (`tools/graphics/`), L2 (seven notes in `research/`), the review.
- **From the join's review, for wave 3's briefs:** R: `_air_density()` looks the simulation up by
  name every tick (keep it); the batten heights are the default sail's for every sail. F:
  `_shape_harness_lines` makes new arrays every tick. B: the suit's shader has the arm's, leg's
  and neck's lengths written in (matters when builds are scaled); check the licence wording in
  `sailor_model.md` before a release.
- **Next action:** read the joiner's report and its compare sheets (`.screenshots/overhaul/compare_before_m1/`).
  When B2, R2 and F2 have reported: the joiner of milestone 2 (merge their last commits, check,
  all tests, capture `m2`, compare), then the play folder of milestone 2 (L6; milestone 1 gets no
  play folder of its own: the detailed sailor follows within the hour and one build shows both).
  Then wave 3 (R3, B3, F3; briefs to write), which by the usage will fall in the next 5-hour
  window (after Sat 19 Dec 01:30): set the wake-up as PLAN section 7 says.
- **For the team, found on the way** (details in each track's `physics_requests_<track>.md`): in
  the game as it ships `leg_sway_m` and `harness_jolt_n` are always 0 (the harness rope is off),
  the rider's own pitch and roll rates are 0 (their switches are off), and the fall shares stay
  under 0.31 in normal sailing; the picture reads them, but they do not move. The rig reads the
  private `SailModel._strip_on` until the physics offers a getter.
- **If a run was cut off:** its notes file `notes_<track>.md` in its folder says where it stood;
  a new agent continues from there with the same brief.
- **Usage at the last probe:** 18 Dec 22:05: 5-hour 16 % (resets Sat 19 Dec 01:30), week 37 %
  (resets Mon 21 Dec 16:00), top model's week 8 %. Seen so far: about 5 points of the 5-hour
  window cost 1 point of the week.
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

## Log

**18 December 2026, evening.** The team asked for a total graphics overhaul: every moving part of
the physics visible, and a detailed sailor. Read: the picture's code, the physics' state (what is
computed and never drawn), the documents (E08, E16.S07, the video measurements). Asked and answered:
D1 to D7 in the plan. Found a way to read the usage limits from inside a session
(`tools/usage_probe.py`: a one-word Haiku request's reply carries the 5-hour and weekly numbers).
Branch and folder made from main `c573829`.
