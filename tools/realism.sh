#!/usr/bin/env bash
# The realism suite: how the board acts in the game, set beside what the videos measured
# (tools/realism/suite.py has the options and the statistics; tools/realism/cases.json the rides and the rows;
# Documentation/reports/tail_fix/REALISM_SUITE.md what it is for and how to read it).
#
# Usage: tools/realism.sh [--run=<name>] [--only=<ride or row id>[,...]] [--starts=0,1,2] [--jobs=6]
#                         [--compare=<earlier run>] [--skip-runs] [--extra="--sailor.<field>=<value> ..."]
#   The report lands in .sim_output/realism/<run>/report.md. Keep --jobs well below the cores on Max's laptop.
set -euo pipefail
source "$(dirname "$0")/common.sh"

godot="$(find_godot)"
import_project "$godot"
python="python"
command -v python >/dev/null 2>&1 || python="python3"
REALISM_GODOT="$godot" exec "$python" -I "$REPO_ROOT/tools/realism/suite.py" "$@"
