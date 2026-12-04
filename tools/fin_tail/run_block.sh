#!/usr/bin/env bash
# Runs one night block of the tail-lift research on a frozen copy of the game (3-4 December 2026).
#   tools/fin_tail/run_block.sh <block> <run name> <project Game folder> [<label filter regex>]
# The jobs go through tools/heads/pool.py, 12 at a time (about 80 % of Max's 16 threads); the results land
# in .sim_output/fin_tail/<run name>/, the pool's own log in pool.log there (POOL_DONE at the end).
set -u
cd "$(dirname "$0")/../.."
block="$1"
run="$2"
project="$3"
filter="${4:-.}"
export GODOT="${GODOT:-C:/Users/Max de Dikke/AppData/Local/Programs/Godot/4.7.2-stable/Godot_v4.7.2-stable_win64_console.exe}"
out=".sim_output/fin_tail/$run"
mkdir -p "$out"
python -I tools/fin_tail/make_jobs.py "$block" "$out/jobs_all.txt" > /dev/null
grep -E "$filter" "$out/jobs_all.txt" > "$out/jobs.txt"
echo "$(wc -l < "$out/jobs.txt") jobs on $project" > "$out/pool.log"
python -I tools/heads/pool.py --jobs="$out/jobs.txt" --out="$out" --cores=12 --timeout=600 \
	--script=res://dev/tail_budget.gd --project="$project" >> "$out/pool.log" 2>&1
