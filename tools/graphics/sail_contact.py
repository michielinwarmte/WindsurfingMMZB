"""The sheet of all the brand sails from the gear view's pictures (as tools/gear/contact_sheets.sh's
all_sails and <brand>_sails, as JPG, for a PC without ImageMagick): each sail from the port side,
and from the starboard side on the brand sheets.

    tools/screenshot.sh res://dev/gear_view.tscn .screenshots/gear/views/last.png 20000 --items=<ids>
    python -I tools/graphics/sail_contact.py [<views folder, .screenshots/gear/views>] [<out folder, .screenshots/gear>] [--port-only]
(--port-only: the gear view was run with --views=port; only the sheets of the port side.)
"""

import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parents[2]
TABLE = REPO / "Game" / "assets" / "models" / "gear" / "gear_set.json"
BACKGROUND = (230, 237, 243)


def tile(paths_labels: list, columns: int, width: int) -> Image.Image:
    """The pictures in a grid, each `width` pixels wide, its label under it."""
    pictures = [(Image.open(p).convert("RGB"), label) for p, label in paths_labels if Path(p).exists()]
    if not pictures:
        return Image.new("RGB", (width, width), BACKGROUND)
    height = round(width * pictures[0][0].height / pictures[0][0].width)
    rows = (len(pictures) + columns - 1) // columns
    cell_h = height + 22
    sheet = Image.new("RGB", (columns * (width + 8), rows * (cell_h + 8)), BACKGROUND)
    draw = ImageDraw.Draw(sheet)
    for i, (picture, label) in enumerate(pictures):
        x, y = (i % columns) * (width + 8) + 4, (i // columns) * (cell_h + 8) + 4
        sheet.paste(picture.resize((width, height), Image.LANCZOS), (x, y))
        draw.text((x + 4, y + height + 4), label, fill=(20, 20, 20))
    return sheet


def main() -> int:
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    views = Path(paths[0]) if len(paths) > 0 else REPO / ".screenshots" / "gear" / "views"
    out = Path(paths[1]) if len(paths) > 1 else REPO / ".screenshots" / "gear"
    table = json.loads(TABLE.read_text(encoding="utf-8"))
    sails = [item for item in table if item["kind"] == "sail"]
    every = [(views / f"{item['id']}_port.png", item["id"]) for item in sails]
    tile(every, 9, 210).save(out / "all_sails.jpg", quality=88)
    print(f"wrote {out / 'all_sails.jpg'}")
    # Large enough to see each batten: nine sails a sheet.
    for start in range(0, len(every), 9):
        name = f"sails_large_{start // 9 + 1}.jpg"
        tile(every[start:start + 9], 3, 620).save(out / name, quality=88)
        print(f"wrote {out / name}")
    if "--port-only" in sys.argv:
        return 0 if all(p.exists() for p, _ in every) else 1
    for brand in dict.fromkeys(item["brand"] for item in sails):
        both = []
        for item in sails:
            if item["brand"] == brand:
                both += [(views / f"{item['id']}_{side}.png", f"{item['id']} {side}") for side in ("port", "starboard")]
        tile(both, 10, 190).save(out / f"{brand}_sails.jpg", quality=88)
        print(f"wrote {out / f'{brand}_sails.jpg'}")
    missing = [str(p) for p, _ in every if not p.exists()]
    if missing:
        print("missing:", ", ".join(missing))
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
