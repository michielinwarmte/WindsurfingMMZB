#!/usr/bin/env bash
# The board over one regular wave at a time (science plan, Phase 4d): a sweep of wavelengths
# at 18 kt of wind on a close reach (60) and a beam reach (100), today's sail, the autopilot.
#
#   Documentation/reports/science/tools/wave_sweep.sh [ratio]
#
# ratio: the wave's length over its height (default 25). One line per case, the reach check's
# columns; each case's CSV lands in .sim_output/hull/waves/. Set GODOT first (see CLAUDE.md).
# About a minute per case, one Godot process at a time.
set -uo pipefail
repo="$(cd "$(dirname "$0")/../../../.." && pwd)"
cd "$repo"
out="$(cygpath -m "$repo" 2>/dev/null || echo "$repo")/.sim_output/hull/waves"
ratio="${1:-25}"
for twa in 60 100; do
  mkdir -p "$out/flat"
  tools/godot.sh --path Game --headless -s res://dev/run_reach.gd -- --winds=18 --twas=$twa --out_dir="$out/flat" 2>&1 | grep "^  18" | sed "s/^/flat      /"
  for length in 1.5 2.5 4 6 8 12 16 24; do
    height=$(python -I -c "print(round($length / $ratio, 3))")
    dir="$out/r${ratio}_L${length}"
    mkdir -p "$dir"
    tools/godot.sh --path Game --headless -s res://dev/run_reach.gd -- --winds=18 --twas=$twa --out_dir="$dir" --wave=$length,$height 2>&1 | grep "^  18" | sed "s/^/L $length H $height /"
  done
done
