#!/usr/bin/env bash
# The standard manoeuvre checks for the tail-lift night's candidate B (4 December 2026): tools/matrix.sh flat and in
# waves and tools/lake_matrix.sh, on the research branch (A: the switches off) and on the candidate branch (B: no sail
# give-back, the strip fin), each in this worktree; back on the research branch at the end.
set -u
cd "$(dirname "$0")/../.."
export GODOT="${GODOT:-C:/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe}"
out=".sim_output/fin_tail/matrix_ab"
mkdir -p "$out"
for side in A B; do
	if [ "$side" = B ]; then git checkout -q physics/tail-lift-3dec-candidate || exit 1; fi
	echo "== $side on $(git branch --show-current) $(git rev-parse --short HEAD)" > "$out/$side.txt"
	tools/matrix.sh >> "$out/$side.txt" 2>&1
	tools/matrix.sh --waves=1 >> "$out/$side.txt" 2>&1
	tools/lake_matrix.sh >> "$out/$side.txt" 2>&1
done
git checkout -q physics/tail-lift-3dec
echo "back on $(git branch --show-current)" >> "$out/B.txt"
