# Handover, 12 December 2026: carrying on at the other computer

Max's laptop restarted itself at 00:40 in the night of 11 to 12 December, in the middle of a measuring run (one headless Godot process, nothing in parallel, after about six hours of work). Max: "this laptop is unstable for night runs". From here the work goes on at his other computer. This page is everything a new session there needs; it does not depend on anything that lives only on the laptop.

## 1. Where the work is

Two branches, both pushed to GitHub on 12 December 2026. Neither is merged; `main` is untouched.

| Branch | What | Read first |
|---|---|---|
| `physics/sail-strips` | The sail rebuilt as strips whose twist comes from the forces (backlog E01.S24, roadmap PH28). Behind `SailConfig.strip_sail`, off by default | [../sail_strips/MORNING_REPORT_12dec.md](../sail_strips/MORNING_REPORT_12dec.md), then the log at the end of [../sail_strips/PLAN.md](../sail_strips/PLAN.md) |
| `physics/hull-science` | Starts from `physics/sail-strips` and holds all of it, plus the hull measured against the papers (the science plan's Phase 4, backlog E01.S23 T4) | [hull.md](hull.md) |

So `physics/hull-science` is the one to check out: it has everything.

## 2. Getting it onto the other computer

1. Git LFS must be installed there (CLAUDE.md, "The map").
2. In the repo on that PC: `git fetch origin`, then either `git checkout physics/hull-science` or, to leave what is checked out there alone, a worktree beside it: `git worktree add ../WindsurfingMMZB-hull-science physics/hull-science`.
3. In the Bash shell set `GODOT` to that PC's Godot 4.7.2 console exe (CLAUDE.md), then run `tools/check.sh` once (it imports the project).

**What is not in git**, and is packed for Max in one zip on the laptop, `C:\source\WindsurfingMMZB-handover-12dec2026.zip` (41 MB; copy it over with a USB stick or the NAS, never through GitHub: the repository is public):

| Folder in the zip | What | Where it goes |
|---|---|---|
| `1_subscription_papers...` | The seven subscription papers (Mok 2023, 2024 and 2026, Hou 2024 CFD, Hou 2024 foil VPP, Walls and Gale 2001, Tuck and Dixon 1989) | `Documentation/Science/` (and `foil/`); git ignores them by name |
| `2_open_papers...` | The eight open papers fetched for the hull (Gourlay 2011, Benzaquen 2014, Kato 2008, Smiley TN 2583, De Luca 2023, Hewitt 2011, Reinhard 2013; "Radojcic2014" is a web page, not the paper: fetch it again) | `.sim_output/science_pdfs/<name>/`, each in its own folder (downloads are not trusted: read them with `python -I`) |
| `3_text_copies...` | The text of those papers as extracted (Smiley's is garbled) | anywhere outside the repo |
| `4_hull_measurements...` | The night's CSVs and tables (the wave sweep, the reach runs) | `.sim_output/hull/`; the tables that matter are already in [data/hull/](data/hull/) |
| `5_claude_notes...` | Claude's own notes from the laptop, for reference | nowhere; this page says the same |

Without the zip the work can still go on: the measurements can be run again and the open papers fetched again from the links in [PLAN.md](PLAN.md) section 5. Only the subscription papers cannot.

To read a PDF the helpers in [tools/](tools/) need the Python packages pypdf and PyMuPDF. If the other PC lacks them: ask Max before installing anything.

## 3. Max's rules for this work (still in force)

From his start prompt of 11 December and what he said since:

- Quality before speed. Prove every change with measurements before and after. A change counts only when a target passes and nothing else got worse. Never set a number from GPS or to make a test green.
- Stop where a decision is Max's: plain language, the options, the one recommended, how sure.
- No merge, no agents, no installs without asking.
- Pushing these two work branches as a backup is fine (Max, 12 December: "push"). Commit after every step and push often.
- Anything that changes the rider, the controls or today's sail stays a proposal. Whatever is built sits behind a switch that is off by default, and off must leave the game identical.
- The repository is public: no subscription PDF, no rider's name, no private detail in git.
- Max's instruction for the night was: "after morning report continue with hull and the other science topics. you can only stop if i say or EVERYTHING is done of the plan". He has now stopped the work on the laptop; on the other PC it continues when he says so.
- **No long unattended runs on the laptop.** Short checks there are fine; nights go on the other PC.

## 4. What waits for Max

1. **The strip sail: seven decisions**, in [../sail_strips/MORNING_REPORT_12dec.md](../sail_strips/MORNING_REPORT_12dec.md) (the foot's drag, the helm, the twist law, the cost, the rake stop, today's sail on the threads, keeping it as an experiment). To sail both sails: `tools/play_strips.sh [lake|sotavento] [--old=1] [--foot=0]`.
2. **The hull: five points**, in [hull.md](hull.md) section 9. The one that matters: H1, the friction on a heeled board's dry rail (built behind `BoardConfig.friction_on_wet_width`, off).

## 5. What the next session does first

In this order:

1. **A fresh baseline on that PC**, with every switch off: `tools/test_parallel.sh unit --jobs=4` and `tools/test_parallel.sh validation --jobs=4`. On the laptop the unit suite had one known red (`test_feet_press`) and the validation its known reds (the polar's speed bands, the planing onset that is red on purpose, two race-start checks). Write down what is red there before judging anything.
2. **The checks for H1 that the laptop could not run** (the switch on: add `--board.friction_on_wet_width=1`): the validation, `tools/matrix.sh`, `python tools/video/reality_check.py`, the realism suite, and the 18 kt broad reach for 120 s with the switch off and on (`tools/reach_check.sh --winds=18 --twas=135 --seconds=120 --from=90`; this is the run the laptop died in). Then give Max the numbers and the recommendation.
3. **The rest of Phase 4**: [hull.md](hull.md) section 10.
4. **Then the science plan's Phase 2 (the sailor), 3 (pumping), 5 (the fin), 6 (the wrap-up)**: [PLAN.md](PLAN.md) section 3.

## 6. To start (copy this into a new session on the other PC)

> Read `Documentation/reports/science/HANDOVER_12dec.md` and follow it. The work is on the branch `physics/hull-science` (it also holds `physics/sail-strips`). First tell me in plain language where things stand and what waits for me, then do section 5 from the top. Quality before speed; prove every change with numbers before and after; stop where a decision is mine. No merge, no agents, no installs without asking; commit after every step and push the branch as a backup.

## 7. What was and was not checked before this handover

Checked on the laptop on 12 December, after the restart, on the pushed state: `tools/check.sh` (600 files, none failed); the whole unit suite on two processes (1384 tests, 1383 pass; the one red is the known `test_feet_press`); the new unit test file (6 tests, 31 asserts, all pass); the reach check with the switch off is identical to before the hull work, line for line.

**Not checked** (the laptop was not trusted with long runs any more): the validation after the hull work. The new code only runs when the switch is on, and the switch is off, so the game is the same as on `physics/sail-strips`; step 1 of section 5 confirms it. And nothing of the switch on beyond the reach check and the tow.
