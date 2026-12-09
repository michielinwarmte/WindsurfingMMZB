"""Reads the CFD paper's charts, which are pictures (Hou et al. 2024, Ocean Engineering 300), not
vector drawings: the six parts' lift and drag (Fig. 11), the whole sail in open air (Fig. 9) and in
the tunnel against the measurement (Fig. 8).

How: the picture is taken out of the PDF at its own resolution; the dashed grid lines are found
(columns and rows that are dark about half the time) and given the values printed beside them;
each series is a colour; its markers are rings, found by matching a ring of the markers' size
against that colour's pixels. Accuracy: about a pixel, 1/700 of a chart's width here, so about 0.1
degree and 0.0005 in a coefficient; markers that overlap another series' marker can be missed, so
every series' count is printed and checked against the figure.

    python -P Documentation/reports/sail_strips/digitize_raster.py            # every chart below
    python -P Documentation/reports/sail_strips/digitize_raster.py --probe <figure name>
Writes data/<name>.csv (series,x,y) like digitize.py.
"""
import csv
import sys
from pathlib import Path

import numpy as np
import pymupdf

HERE = Path(__file__).resolve().parent
SCIENCE = HERE.parent.parent / "Science"
DATA = HERE / "data"
HOU = "Hou2024_sail_CFD_sections_OE300.pdf"


def picture(pdf, page, xref):
    doc = pymupdf.open(SCIENCE / pdf)
    pix = pymupdf.Pixmap(doc, xref)
    if pix.n - pix.alpha > 3 or pix.alpha:
        pix = pymupdf.Pixmap(pymupdf.csRGB, pix)
    return np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)[:, :, :3].astype(float)


def grid_lines(img, box, axis):
    """Positions of the dashed grid lines and the solid frame lines inside box (x0, y0, x1, y1
    in pixels) along an axis ("x": vertical lines, "y": horizontal lines)."""
    x0, y0, x1, y1 = box
    dark = img[y0:y1, x0:x1].max(axis=2) < 90
    share = dark.mean(axis=0) if axis == "x" else dark.mean(axis=1)
    found = []
    for i, s in enumerate(share):
        kind = "solid" if s > 0.85 else "dashed" if 0.25 < s < 0.8 else None
        if kind:
            pos = i + (x0 if axis == "x" else y0)
            if found and pos - found[-1][0] <= 2 and found[-1][1] == kind:
                found[-1] = ((found[-1][0] + pos) / 2, kind)
            else:
                found.append((pos, kind))
    return found


def ring_peaks(mask, radius, min_score, min_gap):
    h, w = mask.shape
    yy, xx = np.mgrid[-radius - 2:radius + 3, -radius - 2:radius + 3]
    rr = np.hypot(xx, yy)
    kernel = (np.abs(rr - radius) < 1.2).astype(float)
    kernel /= kernel.sum()
    k = kernel.shape[0]
    pad = np.zeros((h + k, w + k))
    pad[:h, :w] = mask
    kp = np.zeros_like(pad)
    kp[:k, :k] = kernel
    score = np.real(np.fft.ifft2(np.fft.fft2(pad) * np.fft.fft2(kp)))
    score = np.roll(score, (-(k // 2), -(k // 2)), axis=(0, 1))[:h, :w]
    peaks = []
    order = np.argsort(score, axis=None)[::-1]
    for idx in order:
        s = score.flat[idx]
        if s < min_score:
            break
        y, x = divmod(int(idx), w)
        if all((x - px) ** 2 + (y - py) ** 2 > min_gap ** 2 for px, py, _ in peaks):
            peaks.append((x, y, s))
    # Refine each centre to the ring-weighted mean of the score around it.
    out = []
    for x, y, s in peaks:
        y0, y1, x0, x1 = max(y - 2, 0), min(y + 3, h), max(x - 2, 0), min(x + 3, w)
        win = score[y0:y1, x0:x1]
        gy, gx = np.mgrid[y0:y1, x0:x1]
        wsum = win.sum()
        out.append((float((gx * win).sum() / wsum), float((gy * win).sum() / wsum)))
    return out


FIGURES = {}


def figure(name, xref, page, box, xgrid, ygrid, series, radius, source, note="", legend_box=None, min_score=0.5, columns=None):
    """box: the chart's frame in pixels; xgrid / ygrid: (pixel position, value) pairs read off the
    probe's list of lines; series: name -> RGB colour of its markers. columns: the x values the
    data were computed at (the CFD's angles of attack); then each series is searched at each of
    them for its best ring, which finds markers half hidden under another series' marker."""
    FIGURES[name] = dict(xref=xref, page=page, box=box, xgrid=xgrid, ygrid=ygrid, series=series, radius=radius,
                         source=source, note=note, legend_box=legend_box, min_score=min_score, columns=columns)


def ring_score(mask, radius):
    h, w = mask.shape
    yy, xx = np.mgrid[-radius - 2:radius + 3, -radius - 2:radius + 3]
    kernel = (np.abs(np.hypot(xx, yy) - radius) < 1.2).astype(float)
    kernel /= kernel.sum()
    k = kernel.shape[0]
    pad = np.zeros((h + k, w + k))
    pad[:h, :w] = mask
    kp = np.zeros_like(pad)
    kp[:k, :k] = kernel
    score = np.real(np.fft.ifft2(np.fft.fft2(pad) * np.fft.fft2(kp)))
    return np.roll(score, (-(k // 2), -(k // 2)), axis=(0, 1))[:h, :w]


def column_peaks(score, xs_px, y0, y1, min_score, gap):
    """For each column, the rows where the ring score peaks (more than one if the series has two
    markers in that column, which it never has here: the best one)."""
    out = []
    for xp in xs_px:
        xi = int(round(xp))
        band = score[y0:y1, xi - 3:xi + 4]
        if band.size == 0:
            continue
        idx = np.unravel_index(np.argmax(band), band.shape)
        s = band[idx]
        if s < min_score:
            out.append((xp, None, s))
            continue
        y = idx[0] + y0
        x = idx[1] + xi - 3
        win = score[y - 2:y + 3, x - 2:x + 3]
        gy, gx = np.mgrid[y - 2:y + 3, x - 2:x + 3]
        out.append((float((gx * win).sum() / win.sum()), float((gy * win).sum() / win.sum()), s))
    return out


def fit(pairs):
    p = np.array([a for a, _ in pairs], float)
    v = np.array([b for _, b in pairs], float)
    b, a = np.polyfit(p, v, 1)
    return a, b, float(np.max(np.abs(a + b * p - v)))


def run(name, probe=False):
    f = FIGURES[name]
    img = picture(HOU, f["page"], f["xref"])
    if probe:
        print(name, img.shape)
        print(" vertical lines", grid_lines(img, f["box"], "x"))
        print(" horizontal lines", grid_lines(img, f["box"], "y"))
    ax, bx, ex = fit(f["xgrid"])
    ay, by, ey = fit(f["ygrid"])
    x0, y0, x1, y1 = f["box"]
    rows = []
    counts = {}
    for sname, rgb in f["series"].items():
        dist = np.sqrt(((img - np.array(rgb, float)) ** 2).sum(axis=2))
        mask = (dist < 70).astype(float)
        mask[:y0 - 6, :] = 0
        mask[y1 + 6:, :] = 0
        mask[:, :x0 - 6] = 0
        mask[:, x1 + 6:] = 0
        if f["legend_box"]:
            lx0, ly0, lx1, ly1 = f["legend_box"]
            mask[ly0:ly1, lx0:lx1] = 0
        if f["columns"]:
            score = ring_score(mask, f["radius"])
            xs_px = [(c - ax) / bx for c in f["columns"]]
            found = column_peaks(score, xs_px, y0 - 4, y1 + 4, f["min_score"], 2 * f["radius"])
            pts = [(px, py) for px, py, _ in found if py is not None]
            missing = [c for c, (_, py, s) in zip(f["columns"], found) if py is None]
            if missing:
                counts[sname + " missing"] = missing
        else:
            pts = ring_peaks(mask, f["radius"], f["min_score"], 2 * f["radius"] - 2)
        pts.sort()
        counts[sname] = len(pts)
        for px, py in pts:
            rows.append((sname, ax + bx * px, ay + by * py))
    DATA.mkdir(exist_ok=True)
    with open(DATA / f"{name}.csv", "w", newline="", encoding="utf-8") as fh:
        w = csv.writer(fh)
        w.writerow([f"# {f['source']}; picture xref {f['xref']} on page {f['page'] + 1} of {HOU}; grid fit within {max(ex, ey):.4f}. {f['note']}"])
        w.writerow(["series", "x", "y"])
        for s, x, y in rows:
            w.writerow([s, f"{x:.3f}", f"{y:.4f}"])
    print(f"{name}: {counts}; grid fit {ex:.4f} / {ey:.4f}")
    if probe:
        for s, x, y in rows:
            print(f"  {s} {x:6.2f} {y:7.4f}")


if __name__ == "__main__":
    sys.path.insert(0, str(HERE))
    import raster_charts  # noqa: F401
    import digitize_raster
    if len(sys.argv) > 2 and sys.argv[1] == "--probe":
        digitize_raster.run(sys.argv[2], probe=True)
    else:
        for n in digitize_raster.FIGURES:
            digitize_raster.run(n)
