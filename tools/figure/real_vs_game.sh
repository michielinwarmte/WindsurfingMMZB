#!/usr/bin/env bash
# The real frames beside the game's pictures from the same angles (graphics overhaul, wave 3 of track F):
# the sailor at 18 and 24 kt on both tacks from windward ahead of the beam (as video 08 at 3.0 s), from
# ahead (video 07 at 3.0 s) and the feet close, then one sheet per picture with the real frame on the left.
#   tools/figure/real_vs_game.sh [label] [--winds=18,24] [--tacks=starboard,port] [--views=...] [--body=capsules]
# Pictures: .screenshots/figure/real_vs_game/<label>/game/, sheets in .screenshots/figure/real_vs_game/<label>/.
# Needs GODOT set (CLAUDE.md); a window opens for a few seconds per run. Uses its own settings file
# (tools/graphics/settings_defaults.cfg), never the player's.
set -euo pipefail
cd "$(dirname "$0")/../.."
label="${1:-latest}"
shift || true
winds="18,24"
tacks="starboard,port"
views="side,ahead,feet_side,feet_ahead,feet_top,feet_below"
extra=()
for arg in "$@"; do
  case "$arg" in
    --winds=*) winds="${arg#--winds=}" ;;
    --tacks=*) tacks="${arg#--tacks=}" ;;
    --views=*) views="${arg#--views=}" ;;
    *) extra+=("$arg") ;;
  esac
done
root="$(pwd)"
out="$root/.screenshots/figure/real_vs_game/$label"
mkdir -p "$out/game"
real="${REAL_FRAMES:-$root/../WindsurfingMMZB-graphics/.sim_output/stance_ref}"
IFS=',' read -ra wind_list <<< "$winds"
IFS=',' read -ra tack_list <<< "$tacks"
for wind in "${wind_list[@]}"; do
  for tack in "${tack_list[@]}"; do
    tools/godot.sh --path Game --resolution 540x960 --audio-driver Dummy res://dev/figure_view.tscn -- \
      "--settings=$root/tools/graphics/settings_defaults.cfg" --wind="$wind" --tack="$tack" --times=20 --single=1 \
      --views="$views" "--out=$out/game/${wind}kt_${tack}" "${extra[@]}" > "$out/game/${wind}kt_${tack}.log" 2>&1 || true
    grep -c "^Saved" "$out/game/${wind}kt_${tack}.log" | sed "s/^/$wind kt $tack: pictures saved: /"
  done
done
python -I tools/figure/real_vs_game.py "$out/game" "$out" "$real"
