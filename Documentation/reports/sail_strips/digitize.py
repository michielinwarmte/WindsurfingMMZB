"""Reads the papers' vector charts exactly, from the drawn paths, not by eye.

Most charts in the sail papers are vector drawings: every marker and every line is a path in the
PDF with its own coordinates. This finds a chart's frame and its tick marks, maps the tick marks to
the values printed beside them (given here, read off the rendered page once), and converts every
marker's centre and every line's vertices to data. Accuracy: the drawing's own, a few hundredths
of a point on a chart a hundred points tall, so about 0.001 of the axis; the paper's own error
bars are far larger.

Run (PyMuPDF is in the user's Python, so -P, not -I):
    python -P Documentation/reports/sail_strips/digitize.py            # every chart in CHARTS
    python -P Documentation/reports/sail_strips/digitize.py --probe <pdf> <page> x0,y0,x1,y1
The probe lists the frame, the tick marks and the series it finds in a box (PDF points, from the
page's top left), to add a chart to CHARTS. Writes data/<name>.csv: series,x,y.

Marker centres: a circle's or a square's is its box's centre; a triangle's is its three corners'
mean (checked against the dashed lines that join the markers in Zhang et al.'s Fig. 8: they pass
through that point to 0.01 pt). Series are named by the fill colour and the marker's shape, or by
a line's colour and dash pattern; the CHARTS entries say which is which, from the figures' legends.
"""
import csv
import math
import sys
from collections import defaultdict
from pathlib import Path

import pymupdf

HERE = Path(__file__).resolve().parent
SCIENCE = HERE.parent.parent / "Science"
DATA = HERE / "data"


def _in_box(r, box, pad=1.5):
    return r.x0 >= box.x0 - pad and r.x1 <= box.x1 + pad and r.y0 >= box.y0 - pad and r.y1 <= box.y1 + pad


def _colour(c):
    return None if c is None else tuple(round(v, 2) for v in c)


def find_frame(paths, box):
    """The chart's axes: the lowest long horizontal line and the leftmost long vertical line in
    the box, and the short tick marks on them."""
    horiz, vert = [], []
    for d in paths:
        if d.get("color") is None or not _in_box(d["rect"], box):
            continue
        for it in d["items"]:
            if it[0] != "l":
                continue
            p, q = it[1], it[2]
            if abs(p.y - q.y) < 0.05:
                horiz.append((min(p.x, q.x), max(p.x, q.x), p.y))
            elif abs(p.x - q.x) < 0.05:
                vert.append((min(p.y, q.y), max(p.y, q.y), p.x))
    long_h = [h for h in horiz if h[1] - h[0] > 0.5 * box.width]
    long_v = [v for v in vert if v[1] - v[0] > 0.5 * box.height]
    if not long_h or not long_v:
        return None
    bottom = max(h[2] for h in long_h)
    left = min(v[2] for v in long_v)
    right = max(h[1] for h in long_h if abs(h[2] - bottom) < 0.5)
    top = min(v[0] for v in long_v if abs(v[2] - left) < 0.5)
    # A tick mark starts or ends exactly on its axis; an error bar's cap is centred on its point,
    # so a cap at the axis does not count.
    xticks = sorted({round(v[2], 2) for v in vert if v[1] - v[0] < 4.0 and (abs(v[1] - bottom) < 0.05 or abs(v[0] - bottom) < 0.05)})
    yticks = sorted({round(h[2], 2) for h in horiz if h[1] - h[0] < 4.0 and (abs(h[0] - left) < 0.05 or abs(h[1] - left) < 0.05)})
    return dict(left=left, right=right, top=top, bottom=bottom, xticks=_even(_dedupe(xticks)), yticks=_even(_dedupe(yticks)))


def _even(values, tol=0.2):
    """The largest evenly spaced subset: tick marks are evenly spaced, the short lines of error
    bars near an axis are not."""
    best = values[:]
    if len(values) < 3:
        return best
    best = []
    for i in range(len(values)):
        for j in range(i + 1, len(values)):
            step = values[j] - values[i]
            run = [values[i]]
            want = values[i] + step
            for v in values[j:]:
                if abs(v - want) < tol:
                    run.append(v)
                    want = v + step
            if len(run) > len(best) or len(run) == len(best) and run[-1] - run[0] > best[-1] - best[0]:
                best = run
    return best


def _dedupe(values, tol=0.3):
    out = []
    for v in values:
        if not out or v - out[-1] > tol:
            out.append(v)
    return out


def _fit(positions, values):
    """Least-squares straight line from tick positions to values."""
    n = len(positions)
    mx, my = sum(positions) / n, sum(values) / n
    sxx = sum((p - mx) ** 2 for p in positions)
    b = sum((p - mx) * (v - my) for p, v in zip(positions, values)) / sxx
    a = my - b * mx
    worst = max(abs(a + b * p - v) for p, v in zip(positions, values))
    return a, b, worst


def series_in(paths, frame, min_line_points=4):
    box = pymupdf.Rect(frame["left"] - 3, frame["top"] - 3, frame["right"] + 3, frame["bottom"] + 3)
    markers, lines = defaultdict(list), defaultdict(list)
    for d in paths:
        r = d["rect"]
        if not _in_box(r, box, pad=0.0):
            continue
        items = d["items"]
        kinds = "".join(it[0] for it in items)
        fill = _colour(d.get("fill"))
        if fill is not None and r.width < 8 and r.height < 8:
            if kinds == "re" or kinds == "llll" and abs(r.width - r.height) < 0.3:
                shape, cx, cy = "square", (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
            elif kinds == "lll" or kinds == "llll" and items[-1][2] == items[0][1]:
                pts = [it[1] for it in items[:3]]
                shape = "triangle"
                cx, cy = sum(p.x for p in pts) / 3, sum(p.y for p in pts) / 3
            elif set(kinds) == {"c"}:
                shape, cx, cy = "circle", (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2
            else:
                continue
            markers[(shape, fill)].append((cx, cy))
            continue
        colour = _colour(d.get("color"))
        if colour is None or fill is not None:
            continue
        pts = []
        for it in items:
            if it[0] == "l":
                if not pts:
                    pts.append(it[1])
                pts.append(it[2])
            elif it[0] == "c":
                if not pts:
                    pts.append(it[1])
                pts.append(it[4])
        if len(pts) >= min_line_points and (r.width > 6 or r.height > 6):
            lines[(colour, d.get("dashes"), round(d.get("width") or 0, 2))].append([(p.x, p.y) for p in pts])
    return markers, lines


def probe(pdf, pno, box):
    page = pymupdf.open(pdf)[pno]
    paths = page.get_drawings()
    frame = find_frame(paths, box)
    print("frame", frame)
    if frame is None:
        return
    markers, lines = series_in(paths, frame)
    for k, v in markers.items():
        print("markers", k, len(v), [(round(x, 1), round(y, 1)) for x, y in sorted(v)][:12])
    for k, v in lines.items():
        print("lines", k, len(v), [len(p) for p in v][:12], [(round(x, 1), round(y, 1)) for x, y in v[0][:6]])


# Each chart: the PDF, the page (from 0), a box around the chart (PDF points), the values printed
# at the x and y tick marks (from left to right, bottom to top; the tick marks the frame finder
# finds must match them one for one), and the names of the series.
# Series keys: ("m", shape, fill colour) for markers; ("l", stroke colour, dashes) for lines.
RED, GREEN, BLACK, BLUE = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 0.0), (0.0, 0.0, 1.0)
ZHANG = "2501.13254v1.pdf"
ZHANG_SERIES = {
    ("m", "circle", RED): "outhaul_on_4ms", ("m", "triangle", RED): "outhaul_on_6ms", ("m", "square", RED): "outhaul_on_8ms",
    ("m", "circle", GREEN): "eased_4ms", ("m", "triangle", GREEN): "eased_6ms", ("m", "square", GREEN): "eased_8ms",
}
CHARTS = []


def add_chart(name, pdf, page, box, xvals, yvals, series, source, note=""):
    CHARTS.append(dict(name=name, pdf=pdf, page=page, box=box, xvals=xvals, yvals=yvals, series=series, source=source, note=note))


def run_all():
    DATA.mkdir(exist_ok=True)
    index = []
    for ch in CHARTS:
        page = pymupdf.open(SCIENCE / ch["pdf"])[ch["page"]]
        paths = page.get_drawings()
        frame = find_frame(paths, pymupdf.Rect(*ch["box"]))
        if frame is None:
            print(ch["name"], "NO FRAME")
            continue
        if len(frame["xticks"]) != len(ch["xvals"]) or len(frame["yticks"]) != len(ch["yvals"]):
            print(ch["name"], "TICKS DO NOT MATCH", frame["xticks"], frame["yticks"])
            continue
        ax, bx, ex = _fit(frame["xticks"], ch["xvals"])
        # The tick marks come sorted down the page (PDF y grows downward); the values are given
        # from the bottom up.
        ay, by, ey = _fit(frame["yticks"], list(reversed(ch["yvals"])))
        markers, lines = series_in(paths, frame)
        rows = []
        for key, name in ch["series"].items():
            if key[0] == "m":
                for x, y in sorted(markers.get((key[1], key[2]), [])):
                    rows.append((name, ax + bx * x, ay + by * y))
            else:
                for (colour, dashes, width), polylines in lines.items():
                    if colour == key[1] and (key[2] is None or dashes == key[2]) and (len(key) < 4 or width == key[3]):
                        for poly in polylines:
                            for x, y in poly:
                                rows.append((name, ax + bx * x, ay + by * y))
        with open(DATA / f"{ch['name']}.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            w.writerow([f"# {ch['source']}; page {ch['page'] + 1} of {ch['pdf']}; tick fit within {max(ex, ey):.4f} of the axis values. {ch['note']}"])
            w.writerow(["series", "x", "y"])
            for name, x, y in rows:
                w.writerow([name, f"{x:.4f}", f"{y:.4f}"])
        counts = defaultdict(int)
        for name, _, _ in rows:
            counts[name] += 1
        print(f"{ch['name']}: {len(rows)} points {dict(counts)}; tick fit {ex:.4f} / {ey:.4f}")
        index.append((ch["name"], ch["source"], len(rows)))
    return index


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--probe":
        probe(sys.argv[2], int(sys.argv[3]), pymupdf.Rect(*[float(v) for v in sys.argv[4].split(",")]))
    else:
        # The chart list is kept in charts.py; it fills the CHARTS of the module "digitize" (not
        # of this script, which runs as "__main__"), so run that module's run_all().
        sys.path.insert(0, str(HERE))
        import charts  # noqa: F401
        import digitize
        digitize.run_all()
