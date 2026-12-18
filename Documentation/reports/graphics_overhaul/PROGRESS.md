# Graphics overhaul: progress

The plan: [PLAN.md](PLAN.md). Branch `graphics/overhaul-18dec`, folder
`C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics`.

## State (update after every launch, report and join)

- **Milestone:** 0 (ready): the plan is written and waits for its independent review.
- **Runs out:** none.
- **Joined:** nothing yet.
- **Next action:** launch the reviewer and the preflight (L0); answer the review in PLAN.md
  section 12; then L1, L2 and wave 1 (R1, B1, F1).
- **Usage at the last probe:** 18 Dec 21:20: 5-hour 9 % (resets Sat 19 Dec 01:30), week 36 %
  (resets Mon 21 Dec 16:00), top model's week 7 %.
- **To continue in a new chat:** "continue the graphics overhaul from
  Documentation/reports/graphics_overhaul/PROGRESS.md on branch graphics/overhaul-18dec".

## Token ledger

Points are percentage points of the 5-hour window (the probe's number after minus before).

| When | Run | Model | Tokens (agent's own count) | 5-hour points | Result |
|---|---|---|---|---|---|
| 18 Dec 20:45-21:20 | Planning: five research agents (physics state against the picture; documents and tools; usage and permissions; body mesh sources; what a slalom racer wears), the lead's reading and questions, four usage probes | Sonnet x3, Haiku x1, guide x1, Fable | 0.12 M + 0.18 M + 0.17 M + 0.07 M + 0.06 M | about 9 (all of the window so far) | This plan |

## Log

**18 December 2026, evening.** The team asked for a total graphics overhaul: every moving part of
the physics visible, and a detailed sailor. Read: the picture's code, the physics' state (what is
computed and never drawn), the documents (E08, E16.S07, the video measurements). Asked and answered:
D1 to D7 in the plan. Found a way to read the usage limits from inside a session
(`tools/usage_probe.py`: a one-word Haiku request's reply carries the 5-hour and weekly numbers).
Branch and folder made from main `c573829`.
