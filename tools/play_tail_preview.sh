#!/usr/bin/env bash
# The tail fix's preview (4 December 2026; Documentation/reports/tail_fix/FIX_PLAN.md, phase 0, step 4): sail one
# board with the three layers switched on by settings, to see on the screen whether the direction is right.
#
#   1. the physics worked out 12 times per frame instead of 3 (the fine step that holds the short wet length)
#   2. the night's sail: no give-back near full sheet (candidate B's sail; the fin as it is)
#   3. the rider's front foot pulling 250 N, the top of what Max holds, and a trim aim of 3 degrees
#
# This is NOT the fix. It has candidate B's cost in light wind (at 12 kt the board no longer planes on the gamepad), it is too
# slow for a fleet (sail alone: no AI boards), and in waves the simple stronger rider falls more than today's.
# What to look for at 16 to 23 kt on flat water or small chop: the board rides shorter (the nose up, less of the
# bottom wet), pulling the sail in (RT on the gamepad) makes it faster, and the tail stays down at full sheet.
#
# Usage: tools/play_tail_preview.sh [lake] [--old=1] [--part=step|sail|rider] [game options]
#   (nothing)     the open water (the wind, the waves and the gusts from the game's settings)
#   lake          Lake Silvaplana
#   --old=1       today's game with nothing switched on, to compare
#   --part=step   only the fine step; --part=sail the fine step and the sail; --part=rider the fine step and the rider
#   anything else goes to the game, for example --record=my_run.csv --record_label=preview (the session recorder)
set -euo pipefail
cd "$(dirname "$0")/.."

scene="res://main.tscn"
old=0
part="all"
game_options=()
for a in "$@"; do
	case "$a" in
		lake) scene="lake" ;;
		--old=1) old=1 ;;
		--part=*) part="${a#--part=}" ;;
		*) game_options+=("$a") ;;
	esac
done

step=(--sim.substeps=12)
sail=(--sail.twist_peak_share=1.0)
rider=(--sailor.front_foot_pull_held_n=250 --sailor.running_trim_deg=3 --sailor.running_trim_fast_deg=3)
preview=()
if [[ "$old" != "1" ]]; then
	case "$part" in
		step) preview=("${step[@]}") ;;
		sail) preview=("${step[@]}" "${sail[@]}") ;;
		rider) preview=("${step[@]}" "${rider[@]}") ;;
		*) preview=("${step[@]}" "${sail[@]}" "${rider[@]}") ;;
	esac
fi

exec tools/play.sh "$scene" -- ${preview[@]+"${preview[@]}"} ${game_options[@]+"${game_options[@]}"}
