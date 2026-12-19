#!/usr/bin/env bash
# The graphics overhaul's capture set: the same pictures before and after each change.
#   tools/graphics/capture.sh <label> [--only=rig,luff,figure,motion] [--quick]
# Writes .screenshots/overhaul/<label>/<group>/ ; see tools/graphics/README.md.
# Every run passes --settings=<file in tools/graphics/>, so the player's user://settings.cfg is
# neither read nor written. Needs GODOT set on Max's PC; one Godot at a time.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
cd "$REPO"
label="${1:-}"
if [[ -z "$label" || "$label" == --* ]]; then echo "usage: capture.sh <label> [--only=rig,luff,figure,motion] [--quick]" >&2; exit 2; fi
shift
only="rig,luff,figure,motion"
quick=0
for a in "$@"; do
	case "$a" in
		--only=*) only="${a#--only=}" ;;
		--quick) quick=1 ;;
		*) echo "unknown option $a" >&2; exit 2 ;;
	esac
done
OUT="$REPO/.screenshots/overhaul/$label"
mkdir -p "$OUT"
S_DEF="$HERE/settings_defaults.cfg"
S_G18="$HERE/settings_gust18.cfg"
S_G24="$HERE/settings_gust24.cfg"
USERCFG="${APPDATA:-}/Godot/app_userdata/Windsurfing Simulator/settings.cfg"
cfg_stamp() { if [[ -f "$USERCFG" ]]; then stat -c '%Y %s' "$USERCFG"; else echo missing; fi; }
stamp_before="$(cfg_stamp)"
fail=0
: > "$OUT/frame_numbers.txt"
want() { [[ ",$only," == *",$1,"* ]]; }
# The rig's groups sail a brand sail (the gear table, Game/gear/; the team: "it's not the brand
# ones", 19 December 2026), a size that suits each wind, and the game's own sail as one extra row.
declare -A BRAND_SAIL=([12]=nielstrots_slalom_8_2 [18]=savanna_slalom_7_5 [24]=s3kauai_slalom_6_7)
PORT_SAIL=gg_sails_slalom_7_7
now() { date +%s; }

# check_files <group> <expected count> <folder> <pattern>: one line per picture set, fails when short.
check_files() {
	local n
	n=$(find "$3" -maxdepth 1 -name "$4" 2>/dev/null | wc -l)
	if [[ "$n" -lt "$2" ]]; then echo "FAIL  $1: $n of $2 pictures ($4 in $3)" >&2; fail=1; else echo "ok    $1: $n pictures"; fi
}

rig_run() { # <name> <tack> <kt> <views> <extra...>
	local name="$1" tack="$2" kt="$3" views="$4"; shift 4
	local dir="$OUT/rig"; mkdir -p "$dir"
	tools/screenshot.sh res://dev/rig_view.tscn "$dir/_view.png" 3000 --resolution=1920x1080 --views="$views" --settle=6 \
		--tack="$tack" --wind_kt="$kt" --settings="$S_DEF" "$@" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|^ERROR|No screenshot" >&2 || true
	local nviews
	nviews=$(echo "$views" | tr ',' '\n' | wc -l)
	{ echo "== $name ($tack, $kt kt, $*)"; grep -E "rig_view: [0-9]+ fps|rig_view: (starboard|port) tack|rig_view: sheet" .logs/screenshot.log; } >> "$OUT/frame_numbers.txt"
	echo "$nviews"
}

if want rig; then
	t0=$(now)
	if [[ $quick == 1 ]]; then
		V="port_close,starboard_close,three_quarter,bow"
		n=$(rig_run quick starboard 18 "$V" --gear_sail="${BRAND_SAIL[18]}" | tail -1)
		check_files "rig starboard 18 kt (${BRAND_SAIL[18]})" "$n" "$OUT/rig" "rig_starboard_*_gear_18kt.png"
	else
		V="port,starboard_close,port_close,three_quarter,bow,stern,drone_front,boom,mast_foot,masthead,fin"
		for kt in 12 18 24; do
			n=$(rig_run "starboard $kt, ${BRAND_SAIL[$kt]}" starboard "$kt" "$V" --gear_sail="${BRAND_SAIL[$kt]}" | tail -1)
			check_files "rig starboard ${kt} kt (${BRAND_SAIL[$kt]})" "$n" "$OUT/rig" "rig_starboard_*_gear_${kt}kt.png"
		done
		n=$(rig_run "port 18, $PORT_SAIL" port 18 "$V" --gear_sail="$PORT_SAIL" | tail -1)
		check_files "rig port 18 kt ($PORT_SAIL)" "$n" "$OUT/rig" "rig_port_*_gear_18kt.png"
		# The game's own (plain) sail as one extra row.
		n=$(rig_run "starboard 18, plain sail" starboard 18 "$V" | tail -1)
		plain=$(find "$OUT/rig" -maxdepth 1 -name "rig_starboard_*_18kt.png" ! -name "*_gear_*" | wc -l)
		if [[ "$plain" -lt "$n" ]]; then echo "FAIL  rig starboard 18 kt (plain sail): $plain of $n pictures" >&2; fail=1; else echo "ok    rig starboard 18 kt (plain sail): $plain pictures"; fi
	fi
	rm -f "$OUT/rig/_view.png"
	echo "time  rig: $(( $(now) - t0 )) s" | tee -a "$OUT/timing.txt"
fi

if want luff; then
	t0=$(now)
	V="port_close,three_quarter,drone_front,boom"
	[[ $quick == 1 ]] && V="port_close,three_quarter"
	for fl in 0.3 1; do
		n=$(rig_run "luff $fl, ${BRAND_SAIL[18]}" starboard 18 "$V" --flutter="$fl" --gear_sail="${BRAND_SAIL[18]}" | tail -1)
		mkdir -p "$OUT/luff"
		for f in "$OUT"/rig/rig_starboard_*_18kt_luff*.png; do [[ -f "$f" ]] && mv -f "$f" "$OUT/luff/"; done
		check_files "luff flutter=$fl" "$n" "$OUT/luff" "rig_starboard_*_luff$([[ $fl == 1 ]] || echo "$fl").png"
	done
	rm -f "$OUT/rig/_view.png"
	echo "time  luff: $(( $(now) - t0 )) s" | tee -a "$OUT/timing.txt"
fi

fig_run() { # <name> <expected sheets> <options...>
	local name="$1" count="$2"; shift 2
	mkdir -p "$OUT/figure"
	local log="$REPO/.logs/overhaul_figure.log"
	timeout 600 tools/godot.sh --path Game --resolution 1280x720 --audio-driver Dummy res://dev/figure_view.tscn -- \
		--settings="$S_DEF" "$@" > "$log" 2>&1
	local st=$?
	grep -E "SCRIPT ERROR|SHADER ERROR|^ERROR" "$log" || true
	[[ $st -ne 0 ]] && { echo "FAIL  figure $name: godot exit $st (log $log)" >&2; fail=1; }
	echo "$count"
}

if want figure; then
	t0=$(now)
	F="$OUT/figure"; mkdir -p "$F"
	if [[ $quick == 1 ]]; then
		fig_run "18 kt" 2 --wind=18 --times=8,14 --views=close,windward,leeward,bow --out="$F/fig_18kt" > /dev/null
		check_files "figure 18 kt" 2 "$F" "fig_18kt_t*.png"
	else
		for kt in 12 18 24; do
			fig_run "$kt kt" 3 --wind="$kt" --times=6,14,22 --out="$F/fig_${kt}kt" > /dev/null
			check_files "figure ${kt} kt" 3 "$F" "fig_${kt}kt_t*.png"
		done
		fig_run tack 6 --wind=18 --manoeuvre=tack --times=0,1,2,3,4,6 --out="$F/fig_tack" > /dev/null
		check_files "figure tack" 6 "$F" "fig_tack_t*.png"
		fig_run gybe 6 --wind=18 --manoeuvre=gybe --times=0,1,2,3,4,6 --out="$F/fig_gybe" > /dev/null
		check_files "figure gybe" 6 "$F" "fig_gybe_t*.png"
		fig_run fall 4 --wind=18 --fall=1 --times=0,0.5,1,2 --out="$F/fig_fall" > /dev/null
		check_files "figure fall" 4 "$F" "fig_fall_t*.png"
	fi
	echo "time  figure: $(( $(now) - t0 )) s" | tee -a "$OUT/timing.txt"
fi

motion_run() { # <name> <settings> <side_view> <expected 8>
	local name="$1" cfg="$2" view="$3"
	local dir="$OUT/motion"; mkdir -p "$dir"
	tools/screenshot.sh res://main.tscn "$dir/sail_${name}.png" 600 --resolution=1280x720 --autopilot=1 --camera=2 --hud=0 \
		--sequence=8 --every=15 --side_view="$view" --settings="$cfg" | grep -E "SCRIPT ERROR|SHADER ERROR|^ERROR|No screenshot" || true
	check_files "motion $name" 8 "$dir" "sail_${name}_?.png"
}

if want motion; then
	t0=$(now)
	mkdir -p "$OUT/motion"
	if [[ $quick == 1 ]]; then
		motion_run 18kt_side "$S_G18" "90,12,8"
	else
		motion_run 18kt_side "$S_G18" "90,12,8"
		motion_run 18kt_lee "$S_G18" "lee,12,8"
		motion_run 24kt_side "$S_G24" "90,12,8"
		motion_run 24kt_lee "$S_G24" "lee,12,8"
		# The figure through a gybe, close, at six moments on one sheet (and from above the quarter).
		fig_run "gybe close" 1 --wind=18 --manoeuvre=gybe --times=0,0.8,1.6,2.4,3.2,4.5 --sequence=close --out="$OUT/motion/gybe" > /dev/null
		fig_run "gybe high" 1 --wind=18 --manoeuvre=gybe --times=0,0.8,1.6,2.4,3.2,4.5 --sequence=high --out="$OUT/motion/gybe" > /dev/null
		check_files "motion gybe sequences" 2 "$OUT/motion" "gybe_*.png"
	fi
	echo "time  motion: $(( $(now) - t0 )) s" | tee -a "$OUT/timing.txt"
fi

stamp_after="$(cfg_stamp)"
if [[ "$stamp_before" == "$stamp_after" ]]; then echo "ok    player's settings.cfg untouched ($stamp_before)"; else echo "FAIL  player's settings.cfg changed: $stamp_before -> $stamp_after" >&2; fail=1; fi
[[ $fail == 0 ]] && echo "capture '$label' complete: $OUT" || echo "capture '$label' INCOMPLETE" >&2
exit $fail
