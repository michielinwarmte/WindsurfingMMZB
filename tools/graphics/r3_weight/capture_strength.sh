#!/usr/bin/env bash
# Track I add-on: the same seconds over the roughest chop (preset STRONG_CHOP, gusts) at 24 and 30 kt,
# from the player's camera and from the side, at --weight=1, 2 and 3 (0.05 s steps from 10 s).
set -u
out=".sim_output/r3_weight/strength"
mkdir -p "$out"
for kt in 24 30; do
	for view in player side; do
		for w in 1 2 3; do
			view_args=()
			[[ $view == side ]] && view_args=(--camera=2 --side_view=90,4,8)
			tools/screenshot.sh res://main.tscn "$out/${kt}_${view}_w${w}.png" 600 --resolution=960x540 \
				--autopilot=1 --hud=0 --sequence=40 --every=3 "${view_args[@]}" \
				--settings="$PWD/tools/graphics/r3_weight/settings_rough$kt.cfg" --weight=$w 2>&1 \
				| grep -E "SCRIPT ERROR|SHADER ERROR|^ERROR|No screenshot" || true
			echo "done $kt $view w$w $(date +%H:%M:%S)"
		done
	done
done
