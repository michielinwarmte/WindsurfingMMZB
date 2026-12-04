#!/usr/bin/env bash
# The tail fix's yardstick: runs the fixed list of cases and prints one table (tools/tail_fix/yardstick.py; the plan's
# section 5 in Documentation/reports/tail_fix/FIX_PLAN.md).
#
#   tools/tail_fix/yardstick.sh <run name> [--set=tune|holdout] [--cores=8] [--project=<Game folder>] [--baseline=<run name>] [probe options ...]
#
#   <run name>          the results land in .sim_output/tail_fix/yardstick/<run name>/ (a finished case is skipped, so a
#                       stopped run carries on where it was)
#   --set=tune          the 204 cases the work may be judged on every day (the default)
#   --set=holdout       the 136 cases that are only run when a phase ends
#   --cores=8           Godot processes side by side (8 is half of Michiel's PC)
#   --project=<folder>  another copy of the game (a frozen copy while the code is being changed)
#   --baseline=<name>   print that run's numbers beside this one's
#   anything else       goes to the probe, for example --sim.substeps=12 --sail.twist_peak_share=1.0 --sailor.front_foot_pull_held_n=250
set -euo pipefail
cd "$(dirname "$0")/../.."
source tools/common.sh

run="${1:?the run name}"
shift
set_name="tune"
cores=8
project="$PWD/Game"
baseline=""
extra=()
for a in "$@"; do
	case "$a" in
		--set=*) set_name="${a#--set=}" ;;
		--cores=*) cores="${a#--cores=}" ;;
		--project=*) project="${a#--project=}" ;;
		--baseline=*) baseline="${a#--baseline=}" ;;
		*) extra+=("$a") ;;
	esac
done

export GODOT="${GODOT:-$(find_godot)}"
out="$PWD/.sim_output/tail_fix/yardstick/$run"
mkdir -p "$out"
python tools/tail_fix/yardstick.py jobs "$set_name" ${extra[@]+"${extra[@]}"} > "$out/jobs.txt"
echo "$(wc -l < "$out/jobs.txt") cases ($set_name) ${extra[*]+${extra[*]}}" > "$out/what.txt"
python -I tools/heads/pool.py --jobs="$out/jobs.txt" --out="$out" --cores="$cores" --timeout=900 \
	--script=res://dev/tail_budget.gd --project="$project" > "$out/pool.log" 2>&1
cat "$out/what.txt"
if [[ -n "$baseline" ]]; then
	python -I tools/tail_fix/yardstick.py table "$out" "$PWD/.sim_output/tail_fix/yardstick/$baseline"
else
	python -I tools/tail_fix/yardstick.py table "$out"
fi
