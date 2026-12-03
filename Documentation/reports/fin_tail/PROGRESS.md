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
- [x] 19:50 `tools/check.sh` on the merge (528 files, 0 failed); merge committed 3a6bcb2
- [x] 19:46 Max's record launchers in `source/WindsurfingMMZB-play-1dec2026-gamepad`: "4 RECORD - Gamepad on open
      water.bat", "5 RECORD - Gamepad on Lake Silvaplana.bat" (pad.cfg = 24 kt, no gusts, waves on); the file lands
      there as `recording-<yyyymmdd-hhmmss>-open|lake.csv`. Max says in chat when he has recorded: then replay it
      (block 1) and read where the tail lifts (pitch, wet front, ctl_sheet, ctl_back_foot)
- [x] 20:55 The probe `Game/dev/tail_budget.gd` (committed 469cd6d): settles on the autopilot, then sweeps the
      sheet from the autopilot's own to fully in; modes fixed (feet's press + stance held; --body=back = all on
      the back strap) and autopilot (trim by feel free); the autopilot steers in both (see the state block)
- [x] 21:00 `tools/fin_tail/make_jobs.py` (blocks), `run_block.sh` (pool, 12 jobs), `summary.py` (one table,
      `--wait`), `show.py` (rows of one run); frozen copy `.sim_output/frozen/tail_469cd6d/Game`; the probe copied
      untracked into `WindsurfingMMZB-gamepad/Game/dev/` (the build Max played)
- [ ] 21:00 Block 1 running (background; ~30 min): `b1_tail` 756 jobs (base 3 modes x 4 winds x 3 TWA x 3 gear x
      flat + 3 sea starts; arms finstiff / bank0 / bankwind2), then `b1_gamepad` 432 base jobs; summary at the end.
      Next: read the summary; the literature part 1 meanwhile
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

### 20:15-21:00 The probe's smoke runs (24 kt, TWA 100, flat; `.sim_output/fin_tail/smoke*`)
- **Reproduced** (default gear, the game's own sailing): sheet 0.82 (the autopilot's own) -> 0.87: pitch +1.06 ->
  -0.06 deg, wet 0.95 -> 1.21 m, the push 0.80 -> 0.99 m from the tail, the fin's up-push 149 -> 193 N, the
  sail's moment -761 -> -936 N m, the fin's -94 -> -160; at 0.91 a **catapult** (the fin's push 190 -> 510 N, the
  board heeled 17-44 deg to leeward and the nose went to -9 deg first).
- **The budget at the autopilot's own sheet** (about the push, + lifts the bow): sail -761 (drive 368 N at the CE
  1.56 m up; its lift 237 N acting at the CE over the tail, 0.8 m behind the push), fin -94 (149 N up, lever
  0.72 m), sailor's weight +787 (the body 0.13 m BEHIND the tail), air +21, windage +47. The feet carry 325 N of
  834; the harness hangs the rest on the rig, which presses 360 N into the mast foot (internal: it does not enter
  the whole windsurfer's balance).
- **Race gear** (97 l + 5.7) at 24 kt: nose-down already at the own sheet (pitch -0.7 deg, wet 1.23-1.26 m, push
  1.21 m from the tail, fin 250-300 N up on a 1.13 m lever = -240 to -290 N m); a 3 % sheet-in crashes. The same
  in the gamepad build Max played and in the merged branch.
- **The autopilot's part, first answer:** fixed, fixed-back and autopilot gave the same numbers: the game's sailor
  is already at its aft limit (feet's press at its reach, all the weight on the back strap, the feet's pitch
  moment beyond the straps' hold by 34 N m). Nothing is left for the controller to do.
- Probe lessons: an unsteered board yaws off in 0.5 s (so the autopilot steers in both modes); the hand-made
  freeze let the press snap to its reach clamp (`trim_press_max_m` times the planing share); the game's
  `freeze_fore_aft` froze the hang-back too (a statue), which fell off.

## Open question to Max
- Which rail is lower when "railed a bit" at speed: the windward one he stands on, or the leeward one? (asked 3 Dec;
  the research tests both until he answers)
