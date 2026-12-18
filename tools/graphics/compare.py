"""Before and after side by side: python tools/graphics/compare.py <before-label> <after-label>

Pairs the pictures with the same group and file name; before on the left, after on the right,
the name on each pair. Sheets (at most 1920 px wide) go to
.screenshots/overhaul/compare_<before>_<after>/. Pictures only in one set are listed in missing.txt.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

MAX_W = 1920
GROUPS = ("rig", "luff", "figure", "motion")
PAIRS_PER_SHEET = {"rig": 6, "luff": 6, "figure": 3, "motion": 6}


def font(size: int):
    for name in ("arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    before, after = sys.argv[1], sys.argv[2]
    base = Path(__file__).resolve().parents[2] / ".screenshots" / "overhaul"
    out = base / f"compare_{before}_{after}"
    out.mkdir(parents=True, exist_ok=True)
    missing: list[str] = []
    made = 0
    for group in GROUPS:
        b_dir, a_dir = base / before / group, base / after / group
        b = {p.name: p for p in b_dir.glob("*.png")} if b_dir.is_dir() else {}
        a = {p.name: p for p in a_dir.glob("*.png")} if a_dir.is_dir() else {}
        for name in sorted(set(b) ^ set(a)):
            missing.append(f"{group}/{name}: only in {before if name in b else after}")
        names = sorted(set(b) & set(a))
        per = PAIRS_PER_SHEET[group]
        for n in range(0, len(names), per):
            chunk = names[n:n + per]
            first = Image.open(b[chunk[0]])
            half = MAX_W // 2
            h = int(half * first.height / first.width)
            lab = 22
            sheet = Image.new("RGB", (half * 2, (h + lab) * len(chunk) + 26), (24, 24, 24))
            d = ImageDraw.Draw(sheet)
            d.text((6, 4), f"{group}: {before} (left)  |  {after} (right)", fill=(255, 255, 255), font=font(16))
            for i, name in enumerate(chunk):
                y = 26 + i * (h + lab)
                d.text((6, y + 3), name, fill=(255, 230, 120), font=font(14))
                for col, src in enumerate((b[name], a[name])):
                    img = Image.open(src).convert("RGB").resize((half - 4, h), Image.LANCZOS)
                    sheet.paste(img, (col * half + 2, y + lab))
            fname = f"{group}_{n // per + 1:02d}.png"
            sheet.save(out / fname)
            made += 1
            print(f"compare {out / fname}  ({len(chunk)} pairs)")
    (out / "missing.txt").write_text("\n".join(missing) + ("\n" if missing else ""), encoding="utf-8")
    if missing:
        print(f"{len(missing)} pictures only in one set (missing.txt)")
    if made == 0:
        print("nothing to compare", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
