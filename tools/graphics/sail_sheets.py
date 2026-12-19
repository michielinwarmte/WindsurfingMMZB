"""The sail's real-against-game sheets: the real frame on the left, the game's picture from the
same angle on the right, the names under each (tools/graphics/sail_sheets.sh makes the pictures).

    python -I tools/graphics/sail_sheets.py <folder with the game's pictures> --sails=a,b [--ref=<folder>]

The real frames are research/sail_from_videos.md's (outside git): by default the lead's folder's
.sim_output/sail_ref/, or --ref / the SAIL_REF environment variable.
"""

import os
import sys
from pathlib import Path

from PIL import Image, ImageDraw

DEFAULT_REF = Path("C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics/.sim_output/sail_ref")

# Each shot of Game/dev/sail_look_view.gd and the real frame taken from that angle.
REAL_FRAME = {
    "behind_lee": ("v14_t53.0_sail_behind_crop.png", "video 14, 53 s: from behind and to leeward"),
    "windward_backlit": ("v07_t7.0_full.png", "video 07, 7 s: windward side, sun behind the sail"),
    "luff_close": ("v07_t16.5_sail_crop.png", "video 07, 16.5 s: close on the luff"),
}
HEIGHT = 900      # each half of a sheet is scaled to this height, pixels
CAPTION = 34      # the strip under the pictures for the names


def side_by_side(real: Image.Image, game: Image.Image, left_text: str, right_text: str) -> Image.Image:
    """The two pictures at the same height next to each other, with a caption under each."""
    halves = [picture.convert("RGB").resize((round(picture.width * HEIGHT / picture.height), HEIGHT), Image.LANCZOS)
              for picture in (real, game)]
    width = halves[0].width + halves[1].width + 10
    sheet = Image.new("RGB", (width, HEIGHT + CAPTION), (24, 24, 28))
    sheet.paste(halves[0], (0, 0))
    sheet.paste(halves[1], (halves[0].width + 10, 0))
    draw = ImageDraw.Draw(sheet)
    draw.text((8, HEIGHT + 9), left_text, fill=(235, 235, 235))
    draw.text((halves[0].width + 18, HEIGHT + 9), right_text, fill=(235, 235, 235))
    return sheet


def save_jpg(sheet: Image.Image, path: Path, max_width: int = 1920) -> None:
    """A sheet as a JPG (quality 88), at most `max_width` pixels wide: the PC's disk is nearly full."""
    if sheet.width > max_width:
        sheet = sheet.resize((max_width, round(sheet.height * max_width / sheet.width)), Image.LANCZOS)
    sheet.save(path, quality=88)


def main() -> int:
    folder = Path(sys.argv[1])
    options = dict(a[2:].split("=", 1) for a in sys.argv[2:] if a.startswith("--") and "=" in a)
    ref = Path(options.get("ref", os.environ.get("SAIL_REF", str(DEFAULT_REF))))
    sails = options.get("sails", "default").split(",")
    out = folder / "real_vs_game"
    out.mkdir(parents=True, exist_ok=True)
    missing = 0
    for sail in sails:
        for shot, (frame, text) in REAL_FRAME.items():
            game_path = folder / f"{sail}_{shot}.png"
            real_path = ref / frame
            if not game_path.exists() or not real_path.exists():
                print(f"missing: {game_path if not game_path.exists() else real_path}")
                missing += 1
                continue
            sheet = side_by_side(Image.open(real_path), Image.open(game_path), f"real: {text}", f"game: {sail}, {shot}")
            save_jpg(sheet, out / f"{sail}_{shot}.jpg")
            print(f"wrote {out / f'{sail}_{shot}.jpg'}")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
