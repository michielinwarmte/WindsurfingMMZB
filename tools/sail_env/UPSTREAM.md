# Where this comes from

[sail-env](https://github.com/tringermate/sail-env) by Máté Tringer, MIT licence (`LICENSE`, kept), commit 94e8ec0 of 30 October
2026. Copied in on 17 December 2026 for the slalom AI
([the plan](../../Documentation/reports/racing/tactics_sim_plan.md)).

**Left out:** the browser game (`web/`), the pictures of the documentation (`docs/figures/`) and GitHub's workflows (`.github/`).

**Added by us:** this file and `requirements-lock.txt` (the versions that work on Windows with Python 3.12; `orbax-checkpoint` is
held at 0.11.31, because newer ones hold file names too long for Windows).

**Added by us, session 5 (18 December 2026):** the slalom start world in `sail_env/windsurf/` (`SPEC.md` there) and its
tests in `tests/windsurf/`. It uses sail-env's weather (`weather.py`, `wind.py`) and `EnvParams` as they are.

**Changed in sail-env's own files:** nothing yet. Our world goes into `sail_env/windsurf/`, so their files can stay as they are. Any
change to theirs is written here, with the reason.

Run it through `tools/sail_env.sh`.
