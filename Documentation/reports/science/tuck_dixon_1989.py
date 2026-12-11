"""Tuck and Dixon (1989), Surf-skimmer planing hydrodynamics, J. Fluid Mech. 205, 581-592.

Rebuilds the paper's Figures 4 and 5 from its own closed-form equations and writes them as a CSV:
    data/tuck_dixon_1989_fig4_fig5.csv
With the PDF on the shelf (local only, it is a subscription copy) it also checks the curves against
the scanned figures (page 589): it finds the plot frames, measures how far the scan's ink lies from
each computed curve, and with --overlay draws the computed curves in red over the page, as a PNG in
the folder you give (keep that PNG out of git: it is the publisher's figure).

The equations (page numbers of the journal):
    lambda = h_T / h_L, the contraction ratio, 0 (heaviest load) to 1 (lightest)      (2.2), p. 583
    h_L/h_0 = 4 / (1 + lambda)^2                                                       (3.8), p. 586
    h_T/h_0 = 4 lambda / (1 + lambda)^2                                                (3.9), p. 586
    mu = lambda (1 + lambda)/(1 - lambda) + 2 (lambda/(1 - lambda))^2 log(lambda)      (4.9), p. 588
    l_P = (l_W / 2)(1 + mu/(1 - lambda))  ->  l_W/l_P = 2 / (1 + mu/(1 - lambda))       (4.10), p. 588
    C_F = 2 (1 - lambda)^2 / (1 - lambda + mu),  F = (1/2) rho u_0^2 l_P C_F           (4.11), (4.12), p. 588
    alpha = (h_L - h_T) / l_W  ->  alpha l_P / h_0 = (h_L - h_T)/h_0 / (l_W/l_P)       p. 588
Theory (rung 4 of the plan's ladder of trust): two-dimensional, no gravity, no viscosity, no sideways
flow, water depth h_0 much smaller than the wet length (the paper's skimmer: 1 to 2 cm of water
under a board about a metre across).

Run (from the repository's root):  python -P Documentation/reports/science/tuck_dixon_1989.py [--overlay DIR]
(-P, not -I: PyMuPDF and numpy live in the user's site-packages; only needed for the check.)
"""
import csv
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PDF = os.path.join(HERE, "..", "..", "Science", "TuckDixon1989_surf_skimmer_planing_JFM205.pdf")
CSV_OUT = os.path.join(HERE, "data", "tuck_dixon_1989_fig4_fig5.csv")


def state(lam):
    """Everything the paper plots, for a contraction ratio 0 < lam < 1."""
    mu = lam * (1 + lam) / (1 - lam) + 2 * (lam / (1 - lam)) ** 2 * math.log(lam)
    lw_over_lp = 2 / (1 + mu / (1 - lam))
    cf = 2 * (1 - lam) ** 2 / (1 - lam + mu)
    hl = 4 / (1 + lam) ** 2
    ht = 4 * lam / (1 + lam) ** 2
    alpha_lp_h0 = (hl - ht) / lw_over_lp
    return {"lambda": lam, "C_F": cf, "hL_h0": hl, "hT_h0": ht, "lW_lP": lw_over_lp, "alpha_lP_h0": alpha_lp_h0}


def curves(n=400):
    # lambda from nearly 1 (C_F near 0) to nearly 0 (C_F near 2); the ends are limits, not points
    rows = [state(1 - (i + 0.5) / n) for i in range(n)]
    return sorted(rows, key=lambda r: r["C_F"])


def at_cf(rows, cf):
    """Linear interpolation of every column at a given C_F."""
    for a, b in zip(rows, rows[1:]):
        if a["C_F"] <= cf <= b["C_F"]:
            t = (cf - a["C_F"]) / (b["C_F"] - a["C_F"])
            return {k: a[k] + t * (b[k] - a[k]) for k in a}
    return None


def write_csv(rows):
    os.makedirs(os.path.dirname(CSV_OUT), exist_ok=True)
    with open(CSV_OUT, "w", newline="", encoding="utf-8") as f:
        f.write("# Tuck and Dixon (1989) J. Fluid Mech. 205, Figures 4 and 5 (p. 589), computed from equations "
                "(3.8), (3.9), (4.9), (4.10), (4.12) and alpha = (h_L - h_T)/l_W (p. 588); theory, shallow water, "
                "no gravity. Written by tuck_dixon_1989.py\n")
        w = csv.writer(f)
        w.writerow(["C_F", "lambda", "hL_h0", "hT_h0", "lW_lP", "alpha_lP_h0"])
        for i in range(21):
            cf = 0.1 * i
            if i == 0:
                r = {"C_F": 0.0, "lambda": 1.0, "hL_h0": 1.0, "hT_h0": 1.0, "lW_lP": 1.5, "alpha_lP_h0": 0.0}
            elif i == 20:
                r = {"C_F": 2.0, "lambda": 0.0, "hL_h0": 4.0, "hT_h0": 0.0, "lW_lP": 2.0, "alpha_lP_h0": 2.0}
            else:
                r = at_cf(rows, cf)
            w.writerow([f"{r['C_F']:.2f}", f"{r['lambda']:.4f}", f"{r['hL_h0']:.4f}", f"{r['hT_h0']:.4f}",
                        f"{r['lW_lP']:.4f}", f"{r['alpha_lP_h0']:.4f}"])


def find_frames(gray, width, height):
    """The two plot frames on page 589: long dark horizontal and vertical lines (pixel rows/columns)."""
    dark = [[gray[y * width + x] < 110 for x in range(width)] for y in range(height)]
    cols = [x for x in range(width) if sum(dark[y][x] for y in range(height)) > 0.25 * height]
    # a frame's horizontal side is dark nearly all the way between the two vertical sides (a line of
    # caption text is not)
    left, right = min(cols) + 6, max(cols) - 6
    # (three pixel rows together, as the scan is a little skewed)
    rows = [y for y in range(1, height - 1)
            if sum(dark[y - 1][x] or dark[y][x] or dark[y + 1][x] for x in range(left, right)) > 0.85 * (right - left)]

    def groups(values):
        out, cur = [], [values[0]]
        for v in values[1:]:
            if v - cur[-1] <= 3:
                cur.append(v)
            else:
                out.append(sum(cur) / len(cur))
                cur = [v]
        out.append(sum(cur) / len(cur))
        return out

    return groups(rows), groups(cols), dark


def check(rows, overlay_dir=None):
    import pymupdf
    if not os.path.exists(PDF):
        print("PDF not on this PC (it is local only):", PDF, "- skipped the check against the scan")
        return
    zoom = 3.0
    doc = pymupdf.open(PDF)
    page = doc[8]  # journal page 589
    pix = page.get_pixmap(matrix=pymupdf.Matrix(zoom, zoom), colorspace=pymupdf.csGRAY)
    w, h, gray = pix.width, pix.height, pix.samples
    hlines, vlines, dark = find_frames(gray, w, h)
    # expected: 4 horizontal lines (top and bottom of each frame) and 2 vertical (left, right)
    print("frame lines (px at %.0fx): horizontal %s, vertical %s" % (zoom, [round(v) for v in hlines], [round(v) for v in vlines]))
    if len(hlines) != 4 or len(vlines) != 2:
        print("could not find the two frames cleanly; no check")
        return
    x0, x1 = vlines
    figs = [("Figure 4", hlines[0], hlines[1], 4.0, ["hL_h0", "hT_h0"]),
            ("Figure 5", hlines[2], hlines[3], 2.0, ["lW_lP", "alpha_lP_h0"])]
    for name, ytop, ybot, ymax, keys in figs:
        for key in keys:
            offsets = []
            for i in range(1, 40):
                cf = 2.0 * i / 40
                r = at_cf(rows, cf)
                px = x0 + (x1 - x0) * cf / 2.0
                py = ybot - (ybot - ytop) * r[key] / ymax
                xi = int(round(px))
                best = None
                for dy in range(-25, 26):  # nearest ink within about 0.2 (Fig. 4) or 0.1 (Fig. 5) of the curve
                    yi = int(round(py)) + dy
                    if abs(yi - ytop) < 4 or abs(yi - ybot) < 4:
                        continue  # the frame itself
                    if 0 <= yi < h and dark[yi][xi] and (best is None or abs(dy + round(py) - py) < abs(best)):
                        best = yi - py
                if best is not None:
                    offsets.append(abs(best) * ymax / (ybot - ytop))
            offsets.sort()
            if offsets:
                print("%s %-11s ink found at %2d of 39 points; distance to the computed curve: median %.3f, worst %.3f (axis units)"
                      % (name, key, len(offsets), offsets[len(offsets) // 2], offsets[-1]))
    if overlay_dir:
        for name, ytop, ybot, ymax, keys in figs:
            for key in keys:
                pts = []
                for i in range(0, 201):
                    cf = 2.0 * i / 200
                    r = at_cf(rows, min(max(cf, rows[0]["C_F"]), rows[-1]["C_F"]))
                    px = x0 + (x1 - x0) * cf / 2.0
                    py = ybot - (ybot - ytop) * r[key] / ymax
                    pts.append(pymupdf.Point(px / zoom, py / zoom))
                page.draw_polyline(pts, color=(1, 0, 0), width=0.6)
        os.makedirs(overlay_dir, exist_ok=True)
        out = os.path.join(overlay_dir, "tuck_dixon_1989_p589_overlay.png")
        page.get_pixmap(matrix=pymupdf.Matrix(2.5, 2.5)).save(out)
        print("overlay (not for git):", out)


def main():
    rows = curves()
    write_csv(rows)
    print("wrote", os.path.relpath(CSV_OUT))
    for cf in (0.5, 1.0, 1.5, 1.9):
        r = at_cf(rows, cf)
        print("C_F %.1f: lambda %.3f, h_L/h_0 %.2f, h_T/h_0 %.2f, l_W/l_P %.3f, alpha l_P/h_0 %.3f"
              % (cf, r["lambda"], r["hL_h0"], r["hT_h0"], r["lW_lP"], r["alpha_lP_h0"]))
    overlay = None
    if "--overlay" in sys.argv:
        overlay = sys.argv[sys.argv.index("--overlay") + 1]
    check(rows, overlay)


if __name__ == "__main__":
    main()
