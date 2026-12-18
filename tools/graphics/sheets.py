"""Contact sheets of one capture set: python tools/graphics/sheets.py <label>

Reads .screenshots/overhaul/<label>/<group>/*.png and writes labelled sheets (at most 1920 px
wide) to .../<label>/sheets/. Pictures that are black or nearly uniform are listed in
bad_pictures.txt and the exit code is 1.
"""
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageStat

MAX_W = 1920
# group -> (columns, rows per sheet)
LAYOUT = {"rig": (4, 3), "luff": (4, 3), "figure": (2, 4), "motion": (4, 2)}
BAD_MEAN = 12.0   # mean brightness (0 to 255) below this = black
BAD_STD = 6.0     # spread below this = nearly uniform


def root_of(label: str) -> Path:
    return Path(__file__).resolve().parents[2] / ".screenshots" / "overhaul" / label


def font(size: int):
    for name in ("arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def is_bad(img: Image.Image) -> tuple[bool, float, float]:
    stat = ImageStat.Stat(img.convert("L"))
    mean, std = stat.mean[0], stat.stddev[0]
    return (mean < BAD_MEAN or std < BAD_STD), mean, std


def sheet_of(files: list[Path], cols: int, title: str) -> Image.Image:
    rows = (len(files) + cols - 1) // cols
    tile_w = MAX_W // cols
    first = Image.open(files[0])
    tile_h = int(tile_w * first.height / first.width)
    label_h = 22
    sheet = Image.new("RGB", (tile_w * cols, (tile_h + label_h) * rows + 26), (24, 24, 24))
    draw = ImageDraw.Draw(sheet)
    draw.text((6, 4), title, fill=(255, 255, 255), font=font(16))
    for i, f in enumerate(files):
        x, y = (i % cols) * tile_w, 26 + (i // cols) * (tile_h + label_h)
        img = Image.open(f).convert("RGB").resize((tile_w - 4, tile_h), Image.LANCZOS)
        sheet.paste(img, (x + 2, y + label_h))
        draw.text((x + 4, y + 3), f.stem, fill=(255, 230, 120), font=font(14))
    return sheet


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    label = sys.argv[1]
    root = root_of(label)
    out = root / "sheets"
    out.mkdir(parents=True, exist_ok=True)
    bad: list[str] = []
    made = 0
    for group, (cols, rows) in LAYOUT.items():
        files = sorted((root / group).glob("*.png")) if (root / group).is_dir() else []
        if not files:
            continue
        for f in files:
            flag, mean, std = is_bad(Image.open(f))
            if flag:
                bad.append(f"{group}/{f.name}  mean {mean:.1f}  spread {std:.1f}")
        # A sequence (name_1.png ... name_8.png) stays together on one sheet.
        sets: dict[str, list[Path]] = {}
        for f in files:
            m = re.match(r"(.+)_(\d+)$", f.stem)
            key = m.group(1) if (group == "motion" and m) else ""
            sets.setdefault(key, []).append(f)
        for key, members in sets.items():
            if key:
                members.sort(key=lambda p: int(p.stem.rsplit("_", 1)[1]))
                chunks = [members]
                name = f"{group}_{key}"
            else:
                if group == "motion":  # the figure's own six-view sheets: one per row, full width
                    cols, per = 1, 2
                else:
                    per = cols * rows
                chunks = [members[i:i + per] for i in range(0, len(members), per)]
                name = group
            for n, chunk in enumerate(chunks, 1):
                tag = name if len(chunks) == 1 else f"{name}_{n:02d}"
                sheet_of(chunk, 1 if (group == "motion" and not key) else cols, f"{label} / {tag}").save(out / f"{tag}.png")
                made += 1
                print(f"sheet {out / (tag + '.png')}  ({len(chunk)} pictures)")
    (root / "bad_pictures.txt").write_text("\n".join(bad) + ("\n" if bad else ""), encoding="utf-8")
    if made == 0:
        print(f"no pictures under {root}", file=sys.stderr)
        return 1
    if bad:
        print(f"BAD: {len(bad)} black or uniform pictures, see {root / 'bad_pictures.txt'}", file=sys.stderr)
        return 1
    print(f"{made} sheets, no bad pictures")
    return 0


if __name__ == "__main__":
    sys.exit(main())
