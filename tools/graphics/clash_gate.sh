#!/bin/bash
# The clash probe over the round 3 gate cases (PLAN_ROUND3.md rule 2): the gybe at 12, 18, 24 kt on both
# tacks and the tack at 18 kt, measured every second tick. Usage: tools/graphics/clash_gate.sh <label>
# (needs $GODOT); the traces and summary.txt go to .sim_output/r3_gybe/<label>/.
cd "$(dirname "$0")/../.."
label="$1"
out=".sim_output/r3_gybe/$label"
mkdir -p "$out"
run() {
  "$GODOT" --headless --no-header --path Game -s "$(pwd)/tools/graphics/clash_probe.gd" -- "$@" > "$out/$name.txt" 2>&1
}
for w in 12 18 24; do
  for t in starboard port; do
    name="gybe_${w}_${t}"; run --wind=$w --tack=$t --manoeuvre=gybe --from=25 --to=37 --every=0.0333 &
  done
  wait
done
name="tack_18_starboard"; run --wind=18 --tack=starboard --manoeuvre=tack --from=25 --to=36 --every=0.0333 &
name="tack_18_port"; run --wind=18 --tack=port --manoeuvre=tack --from=25 --to=36 --every=0.0333 &
wait
for f in "$out"/*.txt; do echo "== $(basename $f)"; grep -E "^(deepest|gate)" "$f"; grep -c "ERROR" "$f"; done > "$out/summary.txt"
echo done
