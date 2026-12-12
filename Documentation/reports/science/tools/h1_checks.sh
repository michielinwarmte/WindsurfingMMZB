#!/usr/bin/env bash
# The checks of H1 (BoardConfig.friction_on_wet_width, hull.md section 6), each run twice side by
# side: "off" in the working folder as committed, "on" in a frozen copy of Game/ and tools/ whose
# only difference is that switch's default (how the copy is made: PROGRESS_OTHER_PC.md, step 1).
#
#   export GODOT=<the Godot 4.7.2 console exe>
#   Documentation/reports/science/tools/h1_checks.sh <frozen copy folder> <output folder>
#
# Runs: the reach check for 120 s per case (means over the last 30 s), the manoeuvre matrix, the
# reality check and the realism suite. About 12 Godot processes at the busiest moment.
set -uo pipefail
work="$(cd "$(dirname "$0")/../../../.." && pwd)"
copy="$1"
out="$2"
mkdir -p "$out"

(cd "$work" && tools/reach_check.sh --seconds=120 --from=90 >"$out/reach120_off.txt" 2>&1) &
(cd "$copy" && tools/reach_check.sh --seconds=120 --from=90 >"$out/reach120_on.txt" 2>&1) &
(cd "$work" && tools/matrix.sh >"$out/matrix_off.txt" 2>&1) &
(cd "$copy" && tools/matrix.sh >"$out/matrix_on.txt" 2>&1) &
(cd "$work" && python tools/video/reality_check.py >"$out/reality_off.txt" 2>&1; echo "exit $?" >>"$out/reality_off.txt") &
(cd "$copy" && python tools/video/reality_check.py >"$out/reality_on.txt" 2>&1; echo "exit $?" >>"$out/reality_on.txt") &
(cd "$work" && tools/realism.sh --run=h1_off --jobs=6 >"$out/realism_off.txt" 2>&1; echo "exit $?" >>"$out/realism_off.txt")
wait
(cd "$copy" && tools/realism.sh --run=h1_on --jobs=8 >"$out/realism_on.txt" 2>&1; echo "exit $?" >>"$out/realism_on.txt")
echo "h1 checks done"
