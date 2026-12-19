"""Draws the race number's digits for the lycra (graphics overhaul, track B, B3.0): a bold, plain
lettering of our own, made of thick strokes with round ends (lines and ellipse arcs; no font file, so
no maker's lettering and no licence to follow), into one atlas the lycra's shader samples:

    python tools/blender/sailor_digits.py

(plain Python 3 with Pillow.) It writes Game/assets/models/sailor/race_digits.png: ten cells side by
side, 0 to 9, each CELL_WIDTH x CELL_HEIGHT pixels, white strokes on black (one grey channel). The
cell is 0.625 as wide as it is high (Game/windsurfer/sailor_lycra.gdshader DIGIT_CELL_ASPECT). Drawn
four times larger and scaled down, so the edges are smooth; 320 pixels high stays sharp on a 16 cm
back number seen from arm's length (about 2 pixels of the atlas per pixel of a 1080p screen at 0.7 m).
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

REPO = Path(__file__).resolve().parents[2]
OUT_PATH = REPO / "Game" / "assets" / "models" / "sailor" / "race_digits.png"
CELL_HEIGHT = 320
CELL_ASPECT = 0.625
CELL_WIDTH = int(round(CELL_HEIGHT * CELL_ASPECT))
SUPERSAMPLE = 4
# The stroke's thickness as a share of the cell's height (a bold lettering: about a sixth), and the
# margin round the strokes' middle lines.
STROKE = 0.155
MARGIN = 0.5 * STROKE + 0.025


class Pen:
    """Draws thick strokes with round ends in unit coordinates (x 0 to CELL_ASPECT, y 0 at the top to 1)."""

    def __init__(self, draw: ImageDraw.ImageDraw, scale: float) -> None:
        self.draw = draw
        self.scale = scale
        self.width = STROKE * scale

    def _dot(self, x: float, y: float) -> None:
        r = 0.5 * self.width
        self.draw.ellipse((x * self.scale - r, y * self.scale - r, x * self.scale + r, y * self.scale + r), fill=255)

    def line(self, x0: float, y0: float, x1: float, y1: float) -> None:
        self.draw.line((x0 * self.scale, y0 * self.scale, x1 * self.scale, y1 * self.scale), fill=255, width=int(self.width))
        self._dot(x0, y0)
        self._dot(x1, y1)

    def arc(self, cx: float, cy: float, rx: float, ry: float, start_deg: float, end_deg: float) -> tuple:
        """An arc of the ellipse round (cx, cy), clockwise on the picture from start to end (degrees from
        3 o'clock); returns its end point."""
        half = 0.5 * STROKE
        box = ((cx - rx - half) * self.scale, (cy - ry - half) * self.scale, (cx + rx + half) * self.scale, (cy + ry + half) * self.scale)
        self.draw.arc(box, start_deg, end_deg, fill=255, width=int(self.width))
        ends = []
        for angle in (start_deg, end_deg):
            x = cx + rx * math.cos(math.radians(angle))
            y = cy + ry * math.sin(math.radians(angle))
            self._dot(x, y)
            ends.append((x, y))
        return ends[1]


def draw_digit(digit: int, pen: Pen) -> None:
    x0, x1 = MARGIN, CELL_ASPECT - MARGIN
    y0, y1 = MARGIN, 1.0 - MARGIN
    cx = 0.5 * CELL_ASPECT
    rx = 0.5 * (x1 - x0)
    if digit == 0:
        pen.arc(cx, 0.5, rx, 0.5 * (y1 - y0), 0.0, 360.0)
    elif digit == 1:
        x = cx + 0.04
        pen.line(x, y0, x, y1)
        pen.line(x, y0, x - 0.2, y0 + 0.16)
    elif digit == 2:
        ry = 0.22
        end = pen.arc(cx, y0 + ry, rx, ry, 180.0, 395.0)
        pen.line(end[0], end[1], x0, y1)
        pen.line(x0, y1, x1, y1)
    elif digit == 3:
        top_ry = 0.205
        bottom_ry = 0.245
        pen.arc(cx, y0 + top_ry, rx * 0.92, top_ry, 205.0, 450.0)
        pen.arc(cx, y1 - bottom_ry, rx, bottom_ry, 270.0, 515.0)
    elif digit == 4:
        stem_x = x1 - 0.06
        bar_y = y0 + 0.58
        pen.line(stem_x, y0, x0, bar_y)
        pen.line(x0, bar_y, x1, bar_y)
        pen.line(stem_x, y0, stem_x, y1)
    elif digit == 5:
        ry = 0.26
        cy = y1 - ry
        pen.line(x1, y0, x0 + 0.02, y0)
        pen.line(x0 + 0.02, y0, x0, y0 + 0.37)
        start = (cx + rx * math.cos(math.radians(212.0)), cy + ry * math.sin(math.radians(212.0)))
        pen.line(x0, y0 + 0.37, start[0], start[1])
        pen.arc(cx, cy, rx, ry, 212.0, 515.0)
    elif digit == 6:
        ry = 0.26
        cy = y1 - ry
        pen.arc(cx, cy, rx, ry, 0.0, 360.0)
        pen.arc(x1 + 0.02, cy, x1 + 0.02 - x0, cy - y0, 180.0, 262.0)
    elif digit == 7:
        pen.line(x0, y0, x1, y0)
        pen.line(x1, y0, x0 + 0.13, y1)
    elif digit == 8:
        top_ry = 0.2
        bottom_ry = 0.245
        pen.arc(cx, y0 + top_ry, rx * 0.86, top_ry, 0.0, 360.0)
        pen.arc(cx, y1 - bottom_ry, rx, bottom_ry, 0.0, 360.0)


def main() -> None:
    big_height = CELL_HEIGHT * SUPERSAMPLE
    big_width = CELL_WIDTH * SUPERSAMPLE
    atlas = Image.new("L", (CELL_WIDTH * 10, CELL_HEIGHT), 0)
    for digit in range(10):
        cell = Image.new("L", (big_width, big_height), 0)
        pen = Pen(ImageDraw.Draw(cell), big_height)
        draw_digit(6 if digit == 9 else digit, pen)
        if digit == 9:
            cell = cell.rotate(180)
        atlas.paste(cell.resize((CELL_WIDTH, CELL_HEIGHT), Image.LANCZOS), (digit * CELL_WIDTH, 0))
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(OUT_PATH, optimize=True)
    print(f"wrote {OUT_PATH.relative_to(REPO)} ({atlas.width} x {atlas.height})")


if __name__ == "__main__":
    main()
