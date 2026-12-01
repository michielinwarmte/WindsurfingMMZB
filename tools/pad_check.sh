#!/usr/bin/env bash
# The gamepad's stick sailed on the real physics against the keyboard (Game/dev/run_pad.gd; E07.S04):
# every job (hold, up45, away45, short, tack, gybe) at 12, 18 and 24 kt, one line each.
#
# Usage: tools/pad_check.sh [--jobs=4] [--run=<name>] [--schemes=keys,stick] [--winds=18] [--tasks=short]
#   --jobs=<n>        Godot processes side by side (default 4; keep it well below the cores)
#   --run=<name>      the output folder .sim_output/pad/<name>/ (default: the date and time)
#   --tasks=<list>    passed on as run_pad.gd's --jobs (hold,up45,away45,short,tack,gybe)
#   anything else is passed on to run_pad.gd (--schemes=, --winds=, --waves=0, --gusts=0, --label=)
set -euo pipefail
source "$(dirname "$0")/common.sh"

jobs=4
run="$(date +%Y%m%d_%H%M%S)"
args=()
for a in "$@"; do
	case "$a" in
		--jobs=*) jobs="${a#--jobs=}" ;;
		--run=*) run="${a#--run=}" ;;
		--tasks=*) args+=("--jobs=${a#--tasks=}") ;;
		*) args+=("$a") ;;
	esac
done

out_dir="$REPO_ROOT/.sim_output/pad/$run"
if [ -e "$out_dir/summary.txt" ]; then
	echo "$out_dir already has a run; pick another --run" >&2
	exit 1
fi
mkdir -p "$out_dir"
godot="$(find_godot)"
import_project "$godot"

pids=()
for ((i = 0; i < jobs; i++)); do
	"$godot" --headless --no-header --path "$PROJECT_DIR" -s res://dev/run_pad.gd -- \
		"--slice=$i/$jobs" "--out=$out_dir/part_$i.csv" ${args[@]+"${args[@]}"} > "$out_dir/part_$i.log" 2>&1 &
	pids+=($!)
done
failed=0
for pid in "${pids[@]}"; do
	wait "$pid" || failed=1
done
grep -h -E ' kt ' "$out_dir"/part_*.log | sort > "$out_dir/summary.txt" || true
cat "$out_dir/summary.txt"
grep -h -E 'SCRIPT ERROR|^ERROR' "$out_dir"/part_*.log | sort | uniq -c | head -20 || true
echo "The rows: $out_dir/part_*.csv"
exit $failed
