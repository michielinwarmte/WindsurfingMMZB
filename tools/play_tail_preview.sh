#!/usr/bin/env bash
# The tail fix, to sail and compare (Documentation/reports/tail_fix/FIX_PLAN.md and PROGRESS.md).
#
# Since 4 December 2026 the fixes are in the game itself on this branch: the calculation that cannot overshoot, the
# fin's corrected stiffness and the rider's hold (the front foot at Max's 250 N, the fast board let onto its tail on
# smooth water). So this launcher simply starts the game, and with --old=1 it starts the game as it was on 3 December
# (the same build with those three taken back by settings), to sail the two side by side.
#
# What to look for on flat water or small chop at 16 to 25 kt, on gear that fits the wind (Max's chart):
#   the board rides shorter (the nose up, less of the bottom wet), pulling the sail in makes it faster, and the tail
#   stays down at full sheet. In the open sea's waves the board is trimmed down as on 3 December, unless --waves=1.
#
# Usage: tools/play_tail_preview.sh [lake] [--old=1] [--waves=1] [game options]
#   (nothing)     the open water (the wind, the waves and the gusts from the game's settings)
#   lake          Lake Silvaplana
#   --old=1       the game as it was on 3 December, to compare
#   --waves=1     the candidate for waves, which is off in the game: in rough water the rider lifts a low nose up to
#                 15 to 17 m/s instead of staying forward where the start left them. On gear that fits the wind the
#                 board then rides nose-up in chop too; overpowered with the triggers held it falls more (27 against
#                 17 falls in 72 runs of the gamepad bench at 24 kt on the 8.0). For Max to feel.
#   anything else goes to the game, for example --record=my_run.csv --record_label=new (the session recorder)
# On Windows the same options go after "--" in a play folder's launcher.
set -euo pipefail
cd "$(dirname "$0")/.."

scene="res://main.tscn"
old=0
game_options=()
for a in "$@"; do
	case "$a" in
		lake) scene="lake" ;;
		--old=1) old=1 ;;
		--waves=1) game_options+=(--sailor.rough_lift_fade_from_ms=15 --sailor.rough_lift_fade_to_ms=17) ;;
		*) game_options+=("$a") ;;
	esac
done

# The game of 3 December: the old calculation, the flex test on the default fin standing in for the measured one,
# the front foot at 150 N and the trim that fell to 1.5 degrees between 12.3 and 13.5 m/s.
as_on_3_december=(--sim.implicit_damping=0 --fin.flex_test_span_m=0.38 --fin.flex_test_area_m2=0.0365
	--sailor.front_foot_pull_held_n=150 --sailor.running_trim_fast_deg=1.5 --sailor.running_trim_fast_speed_ms=12.3
	--sailor.running_trim_fastest_speed_ms=13.5)

if [[ "$old" == "1" ]]; then
	exec tools/play.sh "$scene" -- "${as_on_3_december[@]}" ${game_options[@]+"${game_options[@]}"}
fi
exec tools/play.sh "$scene" -- ${game_options[@]+"${game_options[@]}"}
