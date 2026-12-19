"""Track I add-on sheets: each 0.05 s frame cropped round the rig at --weight=1, 2 and 3 side by side
(one triple per cell, 4 triples a row), and the masthead's pixel spread between strengths per frame.
Usage: python sheet_strength.py <seq dir> <kt> <view> <x0> <y0> <x1> <y1> <out.jpg>"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageChops

seq, kt, view = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
box = tuple(int(v) for v in sys.argv[4:8])
out = sys.argv[8]
w, h = box[2] - box[0], box[3] - box[1]
cells = []
for i in range(1, 41):
    files = [seq / f"{kt}_{view}_w{s}_{i}.png" for s in (1, 2, 3)]
    if all(f.exists() for f in files):
        crops = [Image.open(f).convert("RGB").crop(box) for f in files]
        diff = ImageChops.difference(crops[0], crops[2]).convert("L").point(lambda v: 255 if v > 40 else 0)
        cells.append((i, crops, sum(1 for v in diff.getdata() if v)))
cols, gap = 4, 6
rows = (len(cells) + cols - 1) // cols
sheet = Image.new("RGB", (cols * (3 * w + gap) + gap, rows * (h + 18) + 30), (30, 30, 30))
draw = ImageDraw.Draw(sheet)
draw.text((8, 8), f"{kt} kt strong chop + gusts, {view}: each cell --weight=1 | 2 | 3, 0.05 s steps from 10 s", fill=(255, 255, 255))
for k, (i, crops, n) in enumerate(cells):
    x = gap + (k % cols) * (3 * w + gap)
    y = 30 + (k // cols) * (h + 18)
    for j, c in enumerate(crops):
        sheet.paste(c, (x + j * w, y))
        if j:
            draw.line([(x + j * w, y), (x + j * w, y + h)], fill=(255, 255, 0))
    draw.text((x + 2, y + h + 2), f"{(i - 1) * 0.05:.2f} s  (1 vs 3: {n} px differ)", fill=(255, 255, 255))
sheet.save(out, quality=85)
print(out, len(cells), "max px differ 1 vs 3:", max((c[2] for c in cells), default=0))
