#!/usr/bin/env bash
# The sail's real-against-game sheets (graphics overhaul, track S): each sail pictured from the
# angles of the real frames (Game/dev/sail_look_view.gd), then a sheet per sail and angle with the
# real frame on the left and the game's picture on the right (tools/graphics/sail_sheets.py).
#   tools/graphics/sail_sheets.sh <label> [--sails=default,nielstrots_slalom_7_4,...] [--tack=port]
# Writes .screenshots/sail/<label>/ (the game's pictures) and .screenshots/sail/<label>/real_vs_game/.
# The real frames are read from the lead's folder (research/sail_from_videos.md); set SAIL_REF to
# another folder that holds them. Passes its own settings file (the player's is not read). Needs
# GODOT set on Max's PC; one Godot at a time.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
cd "$REPO"
label="${1:-}"
if [[ -z "$label" || "$label" == --* ]]; then echo "usage: sail_sheets.sh <label> [--sails=a,b] [--tack=port]" >&2; exit 2; fi
shift
sails="default,nielstrots_slalom_7_4,savanna_slalom_7_5,s3kauai_slalom_7_6"
tack="starboard"
for a in "$@"; do
	case "$a" in
		--sails=*) sails="${a#--sails=}" ;;
		--tack=*) tack="${a#--tack=}" ;;
		*) echo "unknown option $a" >&2; exit 2 ;;
	esac
done
OUT="$REPO/.screenshots/sail/$label"
mkdir -p "$OUT"
SETTINGS="$HERE/settings_defaults.cfg"
fail=0
: > "$OUT/frame_numbers.txt"
shoot() { # <sail> <resolution> <shots>
	local sail="$1" resolution="$2" shots="$3"
	local gear=()
	[[ "$sail" != "default" ]] && gear=(--gear_sail="$sail")
	tools/screenshot.sh res://dev/sail_look_view.tscn "$OUT/_last.png" 3000 --resolution="$resolution" --shots="$shots" \
		--tack="$tack" --prefix="$sail" --settings="$SETTINGS" "${gear[@]}" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|No screenshot" >&2 || true
	grep -E "sail_look_view: " .logs/screenshot.log | grep -v saved >> "$OUT/frame_numbers.txt"
	for shot in ${shots//,/ }; do
		[[ -f "$OUT/${sail}_${shot}.png" ]] || { echo "FAIL  $sail $shot: no picture" >&2; fail=1; }
	done
}
for sail in ${sails//,/ }; do
	shoot "$sail" 1280x1100 behind_lee,lee_square
	shoot "$sail" 720x1280 windward_backlit,luff_close
done
rm -f "$OUT/_last.png"
python -I "$HERE/sail_sheets.py" "$OUT" --sails="$sails" || fail=1
[[ $fail == 0 ]] && echo "sail sheets '$label' complete: $OUT/real_vs_game" || echo "sail sheets '$label' INCOMPLETE" >&2
exit $fail
