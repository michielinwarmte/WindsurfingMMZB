"""A real frame on the left and the game's pictures on the right, the same height, each labelled:
the check of the graphics overhaul's wave 3 (track R, the sail's shape; brief wave3_R_shape.md:
"a task is done when the game's picture, taken from the same angle as a real frame, looks like
that frame").

    python -I tools/graphics/rig_real_vs_game.py <out.png> <real.png> <game.png>[:<label>] ...
        [--crop=x0,y0,x1,y1] [--height=900]

Each game picture is cut to the real frame's shape round its middle (or to --crop, in the game
picture's pixels, then to the real frame's shape) and scaled to --height. The sheet is at most
1920 pixels wide: with more pictures each is made smaller. The label is the file name, or what
follows the last ':' after the file name.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

MAX_WIDTH_PX = 1920
LABEL_PX = 28
GAP_PX = 6


def parse(argv: list) -> tuple:
    options = {}
    files = []
    for arg in argv:
        if arg.startswith("--") and "=" in arg:
            key, value = arg[2:].split("=", 1)
            options[key] = value
        else:
            files.append(arg)
    return options, files


def split_label(spec: str) -> tuple:
    """'path.png:label' -> (path, label); a Windows drive's colon is not a label."""
    head, sep, tail = spec.rpartition(":")
    if sep and head.lower().endswith(".png"):
        return head, tail
    return spec, Path(spec).stem


def cut_to_shape(image: Image.Image, aspect: float, crop: list) -> Image.Image:
    """The image cut to width / height = aspect, round the middle of `crop` (or of the image)."""
    if crop:
        image = image.crop(tuple(crop))
    width, height = image.size
    if width / height > aspect:
        new_width = int(round(height * aspect))
        left = (width - new_width) // 2
        return image.crop((left, 0, left + new_width, height))
    new_height = int(round(width / aspect))
    top = (height - new_height) // 2
    return image.crop((0, top, width, top + new_height))


def main() -> None:
    options, files = parse(sys.argv[1:])
    if len(files) < 3:
        print(__doc__)
        sys.exit(1)
    out_path, real_spec, game_specs = files[0], files[1], files[2:]
    real_path, real_label = split_label(real_spec)
    real = Image.open(real_path).convert("RGB")
    aspect = real.width / real.height
    crop = [int(c) for c in options["crop"].split(",")] if "crop" in options else []
    height = int(options.get("height", "900"))
    count = 1 + len(game_specs)
    # Shrink until the row fits the sheet's width.
    while count * int(height * aspect) + (count - 1) * GAP_PX > MAX_WIDTH_PX:
        height -= 10
    tile_width = int(round(height * aspect))
    pictures = [(real.resize((tile_width, height), Image.LANCZOS), "REAL " + real_label)]
    for spec in game_specs:
        path, label = split_label(spec)
        game = cut_to_shape(Image.open(path).convert("RGB"), aspect, crop)
        pictures.append((game.resize((tile_width, height), Image.LANCZOS), "GAME " + label))
    sheet = Image.new("RGB", (count * tile_width + (count - 1) * GAP_PX, height + LABEL_PX), (255, 255, 255))
    draw = ImageDraw.Draw(sheet)
    for i, (picture, label) in enumerate(pictures):
        x = i * (tile_width + GAP_PX)
        sheet.paste(picture, (x, LABEL_PX))
        draw.text((x + 6, 6), label, fill=(0, 0, 0))
    Path(out_path).parent.mkdir(parents=True, exist_ok=True)
    # JPG (quality 88) when the name says so: the sheets of a full disk.
    if out_path.lower().endswith(".jpg"):
        sheet.save(out_path, quality=88)
    else:
        sheet.save(out_path)
    print(f"Wrote {out_path} ({sheet.width}x{sheet.height})")


if __name__ == "__main__":
    main()
