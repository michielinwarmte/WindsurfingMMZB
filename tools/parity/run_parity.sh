#!/usr/bin/env bash
# Session 7: the three parity tests of SPEC.md 12.3, one after the other (one process at a time), then the tables.
#
#   tools/parity/run_parity.sh [--only=inputs|network|behaviour]
#
# 1. inputs     Godot sails four slalom starts with three learned boards (rules and shadows on) and freezes a situation
#               every 3 s of each board; obs.py makes the 89 numbers from each record; within 1e-4.
# 2. network    one random brain (2 x 64) through neural_net.gd and through NumPy and flax; the 8 outputs within 1e-5.
# 3. behaviour  three scripted strings of intents x three winds, sailed in the real board and in the fork's board;
#               positions after 30 s within 10 m.
# The files go to $PARITY_OUT (default tools/parity/out). Needs the venv of the fork (PY, default C:/Source/venv-sail) and
# Godot as tools/godot.sh finds it. About 10 minutes on this PC.
set -euo pipefail
source "$(dirname "$0")/../common.sh"

PY="${PY:-C:/Source/venv-sail/Scripts/python.exe}"
OUT="${PARITY_OUT:-$REPO_ROOT/tools/parity/out}"
HERE="$REPO_ROOT/tools/parity"
ONLY=""
for arg in "$@"; do
	case "$arg" in --only=*) ONLY="${arg#--only=}" ;; esac
done
mkdir -p "$OUT"
godot_run() { "$REPO_ROOT/tools/godot.sh" --headless --no-header --path "$PROJECT_DIR" "$@" 2>&1 | grep -E "^PARITY_|^ERROR" || true; }

if [[ -z "$ONLY" || "$ONLY" == "inputs" ]]; then
	"$PY" -I "$HERE/parity_brain.py" "$OUT/brain_a.json" 3
	for s in "open14 open 14" "open22 open 22" "open26 open 26" "lake lake 14"; do
		set -- $s
		godot_run -s res://dev/parity_inputs.gd -- --brain="$OUT/brain_a.json" --out="$OUT/in_$1.json" --name=$1 --map=$2 \
			--wind_kt=$3 --seconds=30 --prestart=30 --every_s=3 --seed=2
	done
	"$PY" -I "$HERE/parity_inputs.py" "$OUT" || true
fi

if [[ -z "$ONLY" || "$ONLY" == "network" ]]; then
	"$PY" -I "$HERE/parity_network.py" make "$OUT"
	godot_run -s res://dev/parity_network.gd -- --brain="$OUT/brain_net.json" --inputs="$OUT/net_inputs.json" --out="$OUT/net_game.json"
	"$PY" -I "$HERE/parity_network.py" compare "$OUT" || true
fi

if [[ -z "$ONLY" || "$ONLY" == "behaviour" ]]; then
	"$PY" -I "$HERE/parity_behaviour.py" make "$OUT"
	for k in 1 2 3; do
		for w in 14 18 24; do
			godot_run -s res://dev/parity_behaviour.gd -- --script="$OUT/script_$k.json" --wind_kt=$w --out="$OUT/game_s${k}_w${w}.csv"
		done
	done
	"$PY" -I "$HERE/parity_behaviour.py" compare "$OUT" || true
fi
