# Graphics overhaul: progress

The plan: [PLAN.md](PLAN.md). Branch `graphics/overhaul-18dec`, folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`.

## State (update after every launch, report and join)

- **Milestone:** 1 (it moves), wave 1 is out since 18 Dec about 22:25.
- **Runs out:** R1 (Opus, folder `WindsurfingMMZB-graphics-rig`, branch `graphics/rig`), B1 (Opus,
  `-body`, `graphics/sailor-model`), F1 (Opus, `-figure`, `graphics/sailor-figure`); L1 (Sonnet,
  the capture set, in the lead's folder, does not commit: the lead commits `tools/graphics/`).
  The usage watch runs in the background (stops at 5-hour 76 %, week 78 %).
- **Joined:** nothing yet. Done: L0 (baseline.md), L2 (seven notes in `research/`), the review.
- **Next action:** when L1 reports, commit its files. When R1, B1 and F1 have reported: launch the
  joiner (L3: merge the three branches into `graphics/overhaul-18dec`, check, all tests, the
  capture set as label `m1`, read each diff), look at the sheets, write the ledger, then wave 2
  (briefs to write: `briefs/wave2_*.md`).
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

## Log

**18 December 2026, evening.** The team asked for a total graphics overhaul: every moving part of
the physics visible, and a detailed sailor. Read: the picture's code, the physics' state (what is
computed and never drawn), the documents (E08, E16.S07, the video measurements). Asked and answered:
D1 to D7 in the plan. Found a way to read the usage limits from inside a session
(`tools/usage_probe.py`: a one-word Haiku request's reply carries the 5-hour and weekly numbers).
Branch and folder made from main `c573829`.
