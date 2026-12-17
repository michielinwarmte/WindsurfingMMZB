#!/usr/bin/env bash
# The board card (tools/sail_env/sail_env/windsurf/SPEC.md, section 3): the default board's numbers
# per wind and sea, which the training world and the game's brain read. One Godot process per block;
# every value is measured twice. Takes hours; the blocks are kept, so a stopped run goes on where it was.
#
#   tools/board_card.sh [--jobs=4] [--winds=14,18,22,26,30] [--seas=flat,chop,lake] [--fresh]
#
# The blocks land in .sim_output/board_card/, the card in Game/config/board_card.json (only when
# all five winds and three seas are there). The cases are in Game/dev/run_board_card.gd.
set -euo pipefail
source "$(dirname "$0")/common.sh"

jobs=4
winds="14,18,22,26,30"
seas="flat,chop,lake"
fresh=0
for arg in "$@"; do
	case "$arg" in
		--jobs=*) jobs="${arg#--jobs=}" ;;
		--winds=*) winds="${arg#--winds=}" ;;
		--seas=*) seas="${arg#--seas=}" ;;
		--fresh) fresh=1 ;;
		*) echo "unknown option $arg" >&2; exit 2 ;;
	esac
done

out_dir="$REPO_ROOT/.sim_output/board_card"
mkdir -p "$out_dir/blocks"
[[ $fresh == 1 ]] && rm -f "$out_dir"/blocks/*.json
godot="$(find_godot)"
import_project "$godot"
# Godot on Windows needs a Windows path.
native() { if command -v cygpath > /dev/null; then cygpath -m "$1"; else echo "$1"; fi; }

running=0
status=0
for sea in ${seas//,/ }; do
	for wind in ${winds//,/ }; do
		block="$out_dir/blocks/${sea}_${wind}.json"
		[[ -f "$block" ]] && continue
		"$godot" --headless --no-header --path "$PROJECT_DIR" -s res://dev/run_board_card.gd -- \
			"--wind_kt=$wind" "--sea=$sea" "--out=$(native "$block")" > "$out_dir/log_${sea}_${wind}.txt" 2>&1 &
		running=$((running + 1))
		if ((running >= jobs)); then
			wait -n || status=1
			running=$((running - 1))
		fi
	done
done
while ((running > 0)); do
	wait -n || status=1
	running=$((running - 1))
done
grep -h -E '^block |SCRIPT ERROR|^ERROR' "$out_dir"/log_*.txt | head -n 40 || true

count=$(ls "$out_dir"/blocks/*.json 2> /dev/null | wc -l)
if ((count == 15)); then
	"$godot" --headless --no-header --path "$PROJECT_DIR" -s res://dev/run_board_card.gd -- \
		"--merge=$(native "$out_dir/blocks")" "--out=$(native "$REPO_ROOT/Game/config/board_card.json")" \
		"--physics_commit=$(git -C "$REPO_ROOT" log -1 --format=%H -- Game/sim)" \
		"--game_commit=$(git -C "$REPO_ROOT" rev-parse HEAD)" "--measured=$(date +%F)"
else
	echo "$count of 15 blocks: no card written"
fi
exit $status
