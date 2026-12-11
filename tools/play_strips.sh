#!/usr/bin/env bash
# The strip sail, to sail and compare with the sail of today (story E01.S24,
# Documentation/reports/sail_strips/PLAN.md, step S6).
#
# The strip sail is in the game behind a switch that is off (SailConfig.strip_sail). This launcher starts the game
# with the switch on for the player's board; with --old=1 it starts the game as it is, to sail the two side by side.
# The AI boards keep the sail of today either way.
#
# What to look for (the measurements are in the plan's log): the strip sail pulls further forward on the boom, where
# the harness lines hang; the board wants more rake and rides with fewer falls on a straight course; it is slower in
# light wind (a 12 kt beam reach: about 19 kn against 24); and heading up through a tack in 18 kt and more the rider
# falls (the controller tilts the rig to leeward to head up, which this sail does not forgive: the proposal for that
# is Documentation/reports/sail_strips/proposals/head_up_by_rake.patch, not in the game).
#
# Usage: tools/play_strips.sh [lake|sotavento] [--old=1] [--foot=1|0.5|0] [game options]
#   (nothing)     the open water with the strip sail
#   lake          Lake Silvaplana; sotavento: Fuerteventura
#   --old=1       the sail of today, to compare
#   --foot=0      the strip sail without the foot's own drag (SailConfig.strip_foot_drag_kept; 1 is as fitted and
#                 the default, 0 is the recommended value that waits for Max: about 1.5 kn faster in 12 kt)
#   anything else goes to the game, for example --wind_kt=12 or --record=my_run.csv
# On Windows the same options go after "--" in a play folder's launcher:
#   --sail.strip_sail=1 --sail.strip_foot_drag_kept=0
set -euo pipefail
cd "$(dirname "$0")/.."

scene="res://main.tscn"
old=0
foot=""
game_options=()
for a in "$@"; do
	case "$a" in
		lake|sotavento) scene="$a" ;;
		--old=1) old=1 ;;
		--foot=*) foot="${a#*=}" ;;
		*) game_options+=("$a") ;;
	esac
done

if [[ "$old" == "1" ]]; then
	exec tools/play.sh "$scene" -- ${game_options[@]+"${game_options[@]}"}
fi
strip_options=(--sail.strip_sail=1)
if [[ -n "$foot" ]]; then
	strip_options+=("--sail.strip_foot_drag_kept=$foot")
fi
exec tools/play.sh "$scene" -- "${strip_options[@]}" ${game_options[@]+"${game_options[@]}"}
