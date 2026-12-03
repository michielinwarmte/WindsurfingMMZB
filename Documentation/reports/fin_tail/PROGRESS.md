# The tail that lifts: progress (night of 3 to 4 December 2026)

The plan: [RESEARCH_PLAN.md](RESEARCH_PLAN.md). Branch `physics/tail-lift-3dec` (from `gp/gamepad-1dec`, with
`physics/reality-fixes` merged in), worktree `C:/Users/Max de Dikke/source/WindsurfingMMZB-tail`.
Max's go: 3 Dec 2026, 19:40 ("okay start"). **End: 09:00, 4 Dec 2026.** No agents. Push at the end (not merge).

## To continue

Read this list first after any stop (a usage limit, a heartbeat, a fresh chat). Do the first unticked step.

Usage windows (Max's 5-hour limit): to 00:09, 00:09-05:09, 05:09-10:09. Before a likely limit, queue a long
pool block, so the PC works on while the chat waits.

- [x] 19:42 Worktree and branch made; the reality-fixes merge's doc conflicts resolved (both sides kept)
- [x] Plan moved here; this file
- [x] 19:48 Heartbeat set in the night chat: job 131b0c99 (minutes 7/27/47, recurring) and one-shot c24ad3d8
      at 00:11 on 4 Dec (just after the reset). Session-only: they die if VS Code closes.
- [ ] `tools/check.sh` on the merge, then commit the merge
- [ ] Max's record launcher in `source/WindsurfingMMZB-play-1dec2026-gamepad` (`--record=`); tell Max
- [ ] The probe `Game/dev/tail_budget.gd`: controls held fixed (sheet, rake, lean, body place, weight on each
      foot, rail), slow course hold only, run A/B against the autopilot; per-term pitch moments, fin up-push and
      lever, wet length and carrying point, mast foot force, harness pull, sail up/down part; prints HEADS_DONE
- [ ] The job lists for block 1 and the summary script (`tools/fin_tail/`); smoke run (2 min)
- [ ] Block 1 queued (pool.py, 12 jobs, mask 0x55FF); the literature part 1 meanwhile
- [ ] Block 2: the load-driven fin (switch), its unit tests; the pool runs H2-H6
- [ ] Block 3: the new fin on the sweep; Max's two real-world tests (nose wants up; Q54)
- [ ] Block 4: checks, REPORT.md, play folder `WindsurfingMMZB-play-4dec2026-tail`, log/roadmap/backlog, commit, push
- [ ] After the report: delete the heartbeat (CronDelete)

## State blocks

(One short block per finished step: time, what was done, the numbers, what is next.)

### 19:42 Set-up started
- PC: high performance, sleep and hibernate never on mains power: no keep-awake needed.
- The merge of `physics/reality-fixes`: code clean; conflicts only in PROGRESS_LOG.md, BOARD.md and the generated
  dashboard (both sides kept, the dashboard regenerated).

## Open question to Max
- Which rail is lower when "railed a bit" at speed: the windward one he stands on, or the leeward one? (asked 3 Dec;
  the research tests both until he answers)
