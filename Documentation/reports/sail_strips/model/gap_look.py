"""Closing the gap: what the sea under the sail is worth as the rig is raked back (night of 11 to 12 December 2026).

    python -I Documentation/reports/sail_strips/model/gap_look.py

Slalom sailors rake the rig back until the sail's foot lies on the board ("closing the gap"). The
game's strip sail has the sea as a mirror (step D), but its table is made once, at rig-back 18
degrees, where the traced sail's foot lies along the deck. This look asks the full model, which
rebuilds the sail and its wake for every stance:

1. how far the foot's line stands off the deck at each rake (the tack sits 0.17 m up the mast from
   the board; the foot runs square to the mast, so raked back its aft end comes down);
2. lift and lift over drag at each rake, over the sea and in unbounded air: the difference is what
   the sea gives at that rake;
3. the same at the rake a rider of the strip sail holds in the game (25 degrees, the stop) as far as
   the model can follow (the wake kept above the deck; past about 20 degrees the lowest strip's
   own line would dip under the deck, which a real foot cannot: it lies on the deck and folds).

The numbers are in PLAN.md's log (night of 11 to 12 December 2026).
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
import sections as S  # noqa: E402
import twist as T  # noqa: E402

ANGLES = [9.0, 12.0, 15.0]
RAKES = [0.0, 6.0, 12.0, 18.0, 24.0]


def sweep(numbers: dict, spring: dict, rig_back: float, speed: float, sea: float | None) -> list[dict]:
    lines = T.tunnel_lines(ANGLES, rig_back, 0.0, n=T.STRIPS, open_air=True, sea_below_deck=sea)
    gamma, top, out = None, 0.0, []
    for line in lines:
        r = T.settle(line, numbers, rig_back, speed, spring, start=gamma, top_start=top)
        gamma, top = r["gamma"], r["top"]
        out.append(r)
    return out


def main() -> None:
    numbers = S.load_numbers(T.NUMBERS_FROM)
    spring = json.loads((HERE / "twist_model.json").read_text(encoding="utf-8"))["spring"]
    print("1. The foot's line above the deck (m): at the tack, and 1.0 and 1.8 m behind it along the foot")
    for rake in RAKES:
        tack = T.SAIL_BASE_TO_TACK * math.cos(math.radians(rake))
        drop = math.sin(math.radians(rake))
        print(f"   rig-back {rake:4.1f}: {tack:.2f}  {max(tack - 1.0 * drop, 0.0):.2f}  {max(tack - 1.8 * drop, 0.0):.2f}")
    for speed in (6.0, 10.0, 14.0):
        print(f"\n2. {speed:.0f} m/s of apparent wind ({0.5 * T.RHO * speed ** 2:.0f} Pa): lift, lift over drag at {ANGLES} degrees")
        for rake in RAKES:
            open_air = sweep(numbers, spring, rake, speed, None)
            sea = sweep(numbers, spring, rake, speed, T.DECK_ABOVE_WATER)
            gain_lift = [s["lift"] / o["lift"] - 1.0 for s, o in zip(sea, open_air)]
            gain_ld = [(s["lift"] / s["drag"]) / (o["lift"] / o["drag"]) - 1.0 for s, o in zip(sea, open_air)]
            print(f"   rig-back {rake:4.1f} | unbounded: " + "  ".join(f"{o['lift']:.3f} {o['lift'] / o['drag']:.2f}" for o in open_air)
                  + " | over the sea: " + "  ".join(f"{s['lift']:.3f} {s['lift'] / s['drag']:.2f}" for s in sea)
                  + " | the sea gives: lift " + " ".join(f"{100 * g:+.0f}%" for g in gain_lift)
                  + ", lift over drag " + " ".join(f"{100 * g:+.0f}%" for g in gain_ld))


if __name__ == "__main__":
    main()
