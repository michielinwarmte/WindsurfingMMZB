"""Put the gybe-only measurements (Game/dev/run_board_card.gd --gybe_only=1, one file per sea, wind and entry angle) into
the board card: every block gets `gybe_by_entry` (the outcome numbers at each entry angle) and its `gybe` block becomes the
measurement at the middle entry (135 deg: the rate, radius and cost numbers the observation reads). The block's old gybe,
entered at 115 deg, is kept as `gybe_115`.

    python -I tools/sail_env/merge_gybe_entries.py <folder of the files> [--card=Game/config/board_card.json]

Written 18 December 2026 (session 7's parity test: the card's gybes at 115 deg fall at 22 kt and more, a slalom start's
gybes at 125 to 150 deg do not; tactics_sim_parity_s7.md)."""

import json
import sys
from pathlib import Path

ENTRIES = (105, 120, 135, 150, 165)
MIDDLE = 135
NAMES = ("fall_share", "off_plane_share", "kept_share", "kept_share_planing", "kept_share_off_plane", "slowest_ms")


def main(folder, card_path):
    card = json.loads(Path(card_path).read_text(encoding="utf-8"))
    for b in card["blocks"]:
        wind, sea = int(b["wind_kt"]), b["sea"]
        found = {}
        for entry in ENTRIES:
            f = Path(folder) / ("%s_%d_%d.json" % (sea, wind, entry))
            if not f.exists():
                raise SystemExit("missing " + str(f))
            found[entry] = json.loads(f.read_text(encoding="utf-8"))["gybe"]
        b.setdefault("gybe_115", b["gybe"])
        b["gybe"] = dict(found[MIDDLE])
        b["gybe_by_entry"] = {"entries_deg": [float(e) for e in ENTRIES],
                              **{n: [found[e][n] for e in ENTRIES] for n in NAMES}}
        b["gybe_by_entry"]["count"] = [found[e]["count"] for e in ENTRIES]
    Path(card_path).write_text(json.dumps(card, indent="\t", sort_keys=True) + "\n", encoding="utf-8")
    print("card written:", card_path)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    opts = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    main(args[0], opts.get("card", "Game/config/board_card.json"))
