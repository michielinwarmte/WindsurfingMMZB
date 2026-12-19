"""Sheets of a real windsurf frame beside the game's picture from the same angle (graphics overhaul,
wave 3 of track F, 19 December 2026). The real frame on the left (mirrored when the game sails the
other tack, so both face the same way), the game on the right, both the same height, and under them
what each shows: the real frame's measures from research/stance_from_videos.md (the body tracker, image
plane) and the game's same measures from its skeleton (figure_view.gd --single=1 writes them).

    python -I tools/figure/real_vs_game.py <game picture folder> <out folder> <real frames folder>

The game's pictures are named <wind>kt_<tack>_<view>_t020.0.png (tools/figure/real_vs_game.sh makes them).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

HEIGHT = 900
CAPTION = 150
# The real frame for each game view, the tack it was filmed on, and its measures (the research's
# tracker on that frame: Documentation/reports/graphics_overhaul/research/stance_from_videos.md and
# its pose_results.json; feet sheets by eye).
REAL = {
    "side": ("full_v08_t3.0.png", "port", "video 08 at 3.0 s, from windward ahead of the beam, at the water: "
             "trunk 27 from vertical, hip 120, front knee 171, back knee 130, elbows 161/149, "
             "hip 0.26 leg over the ankles, hands 0.34 trunk above the shoulders"),
    "ahead": ("full_v07_t3.0.png", "starboard", "video 07 at 3.0 s, drone ahead: trunk 22, hips 132, "
              "knees 176/160, elbows 161/147, hip 0.43 leg over the ankles, hands 0.22 trunk above the shoulders"),
    "feet_ahead": ("feet_v07_sheet.png", "starboard", "video 07, the feet from ahead: bare feet under the strap, "
                   "toes through, the heel over the rail, the sole tilted"),
    "feet_side": ("feet_side_sheet.png", "port", "videos 08 and 05, the feet from the side: the strap across the "
                  "instep, the toes through, heel on the deck at the rail"),
}


def font(size: int) -> ImageFont.ImageFont:
    for name in ("arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def scaled(image: Image.Image, height: int) -> Image.Image:
    return image.resize((max(1, int(image.width * height / image.height)), height), Image.LANCZOS)


def wrapped(draw: ImageDraw.ImageDraw, text: str, width: int, used_font: ImageFont.ImageFont) -> list:
    lines, line = [], ""
    for word in text.split():
        trial = (line + " " + word).strip()
        if draw.textlength(trial, font=used_font) > width and line:
            lines.append(line)
            line = word
        else:
            line = trial
    if line:
        lines.append(line)
    return lines


def sheet(real_path: Path, mirror: bool, game_path: Path, real_text: str, game_text: str, title: str) -> Image.Image:
    real = Image.open(real_path).convert("RGB")
    if mirror:
        real = ImageOps.mirror(real)
    real = scaled(real, HEIGHT)
    game = scaled(Image.open(game_path).convert("RGB"), HEIGHT)
    width = real.width + game.width + 10
    out = Image.new("RGB", (width, HEIGHT + CAPTION + 40), (20, 20, 24))
    out.paste(real, (0, 40))
    out.paste(game, (real.width + 10, 40))
    draw = ImageDraw.Draw(out)
    draw.text((8, 8), title, fill=(255, 255, 255), font=font(22))
    small = font(15)
    for x, text, box in ((6, real_text + (" (mirrored)" if mirror else ""), real.width - 12),
                         (real.width + 16, game_text, game.width - 12)):
        y = HEIGHT + 46
        for line in wrapped(draw, text, box, small)[:8]:
            draw.text((x, y), line, fill=(230, 230, 230), font=small)
            y += 18
    return out


def main() -> int:
    game_dir, out_dir, real_dir = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    out_dir.mkdir(parents=True, exist_ok=True)
    made = 0
    for picture in sorted(game_dir.glob("*kt_*_t*.png")):
        parts = picture.stem.split("_")
        wind, tack = parts[0], parts[1]
        view = "_".join(parts[2:-1])
        if view not in REAL:
            continue
        real_name, real_tack, real_text = REAL[view]
        angles = picture.with_name(picture.stem + "_angles.txt")
        game_text = "the game, %s, %s tack, the same view. " % (wind, tack)
        if angles.exists():
            game_text += "; ".join(angles.read_text(encoding="utf-8").splitlines()[1:])
        title = "%s: real (left) and the game (right), %s, %s tack" % (view, wind, tack)
        out = sheet(real_dir / real_name, real_tack != tack, picture, real_text, game_text, title)
        out.save(out_dir / ("%s_%s_%s.png" % (view, wind, tack)))
        made += 1
    print("made %d sheets in %s" % (made, out_dir))
    return 0 if made > 0 else 1


if __name__ == "__main__":
    sys.exit(main())
