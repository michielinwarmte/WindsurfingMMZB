"""Where along its chord a section's force acts, from the pressure round a section (Hou et al. 2024,
Fig. 12), and what that does to where the strip sail's pull crosses the boom (S5, 11 December 2026).

    python -I Documentation/reports/sail_strips/model/load_centre.py [bench csv of the strip sail]
    python -P Documentation/reports/sail_strips/model/load_centre.py digitize <Hou2024 pdf>

The first prints, from data/hou2024_fig12_pressure_part2.csv: the load's middle on the chord at each
angle, the camber moment it stands for (the load's distance behind the quarter chord times the
normal-force coefficient: thin-aerofoil theory says that product is one number for a section at every
angle below the stall), and, past the stall, the free-streamline plate's centre beside it. Given the
strip sail's bench (sail_bench.gd --strips=1, with its ce_along_boom_m column) it adds the table of
where the pull crosses the boom as built (every attached strip's force at its quarter chord) and with
the camber moment added. The twist is left as the bench has it: a refit of the spring would bring it
back to the tunnel's twist.

The second reads the figure again: it is a picture in the paper (1600 x 1622 px, no vector lines), so
the two curves of each panel are followed column by column. It needs PyMuPDF and Pillow (python -P,
not -I: they are in the user's packages). The paper is one of the five kept out of git
(Documentation/Science/README.md).

Why this matters: the game's rider holds the boom at one point (SailorConfig.hand_grip_m, 0.70 m from
the mast on the default gear; Max: his lines sit 0.6 to 0.8 m from the mast, "a bit back of the centre
of pressure"). A pull at one point of the boom holds the sail only if that point lies on the line from
the mast foot through the sail force's own line; the further the two are apart, the bigger the twist
the hands must pass through the body to the deck.
"""
import csv
import math
import re
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
DATA = HERE.parent / "data"
CSV_NAME = "hou2024_fig12_pressure_part2.csv"
ATTACHED = (6, 12, 18)
STALLED = (28, 38, 53)

# Hou et al. 2024, Table 1: the sections' height (share of the sail's height) and largest camber
# (share of the chord). Fig. 12 is section ii (25 % up, camber 0.11).
SECTION_HEIGHT = [0.083, 0.25, 0.417, 0.583, 0.75, 0.917]
SECTION_CAMBER = [0.085, 0.11, 0.10, 0.065, 0.047, 0.047]

# The default 8.0 (SailConfig and sail_default.tres) and where its boom's front end is: on the mast,
# which at the boom's height stands ahead of the tack-to-head line by the tracing's luff offset.
AREA_M2, LUFF_M, AXIS_SHARE, FOOT_TO_TACK_SHARE, BOOM_HEIGHT_M = 8.0, 5.22, 0.95006, 0.03481, 1.5


def trapezoid(y, x):
    return sum(0.5 * (y[i] + y[i + 1]) * (x[i + 1] - x[i]) for i in range(len(x) - 1))


def read_curves():
    """{angle: (x, upper, lower)}: x the share of the chord, the two curves' pressure coefficients."""
    series = defaultdict(list)
    with open(DATA / CSV_NAME, encoding="utf-8") as f:
        rows = list(csv.reader(f))
    for name, x, y in rows[2:]:
        series[name].append((float(x), float(y)))
    curves = {}
    for angle in ATTACHED + STALLED:
        upper = sorted(series[f"aoa_{angle}_upper"])
        lower = sorted(series[f"aoa_{angle}_lower"])
        curves[angle] = ([p[0] for p in upper], [p[1] for p in upper], [p[1] for p in lower])
    return curves


def load_centre(angle, x, upper, lower):
    """The load (the lower curve's pressure minus the upper's: the push toward the lee side) along
    the chord: its total and its middle. At 6 degrees the curves cross near the nose (the luff
    pocket's front meets the wind from the other side): ahead of the crossing the load is negative."""
    load = [lo - up for up, lo in zip(upper, lower)]
    if angle == 6:
        near = [i for i, xi in enumerate(x) if 0.01 < xi < 0.12]
        cross = min(near, key=lambda i: load[i])
        load = [-v if i < cross else v for i, v in enumerate(load)]
    total = trapezoid(load, x)
    centre = trapezoid([v * xi for v, xi in zip(load, x)], x) / total
    return total, centre


def plate_centre(angle_deg):
    """A stalled flat plate's centre of pressure, from the leading edge (free-streamline theory,
    Kirchhoff and Rayleigh; Lamb, Hydrodynamics, art. 77): what the strips use past the stall."""
    a = math.radians(angle_deg)
    return 0.5 - 0.75 * math.cos(a) / (4.0 + math.pi * math.sin(a))


def table_of(config_text, name):
    return [float(v) for v in re.search(name + r": Array\[float\] = \[([^\]]+)\]", config_text).group(1).split(",")]


def from_table(table, eta):
    x = min(max(eta, 0.0), 1.0) * (len(table) - 1)
    k = min(int(x), len(table) - 2)
    return table[k] + (table[k + 1] - table[k]) * (x - k)


def camber_at(eta):
    if eta <= SECTION_HEIGHT[0]:
        return SECTION_CAMBER[0]
    for h0, h1, c0, c1 in zip(SECTION_HEIGHT, SECTION_HEIGHT[1:], SECTION_CAMBER, SECTION_CAMBER[1:]):
        if eta <= h1:
            return c0 + (c1 - c0) * (eta - h0) / (h1 - h0)
    return SECTION_CAMBER[-1]


def report(bench_path):
    curves = read_curves()
    print("Hou et al. 2024, Fig. 12: the pressure round the middle of Part 2 (section ii, camber 0.11 of the chord)")
    print("angle  normal force  load's middle (share of the chord)  x (middle - 0.25) = camber moment   stalled plate's centre")
    moments = []
    for angle in ATTACHED + STALLED:
        total, centre = load_centre(angle, *curves[angle])
        line = f"{angle:4d}   {total:8.3f}      {centre:8.3f}"
        if angle in ATTACHED:
            moments.append((centre - 0.25) * total)
            line += f"                              {moments[-1]:8.3f}"
        else:
            line += f"                                                         {plate_centre(angle):8.3f}"
        print(line)
    moment = sum(moments) / len(moments)
    print(f"The camber moment below the stall: {moment:.3f} (the three angles give " + ", ".join(f"{m:.3f}" for m in moments)
          + "): the load sits at 0.25 + this / the normal-force coefficient.")
    if bench_path is None:
        return
    config = (HERE.parents[3] / "Game" / "sim" / "config" / "sail_config.gd").read_text(encoding="utf-8")
    chords = table_of(config, "strip_chord_shape")
    offsets = table_of(config, "strip_luff_offset_shape")
    axis = LUFF_M * AXIS_SHARE
    mean_chord = AREA_M2 / axis
    eta_boom = (BOOM_HEIGHT_M - LUFF_M * FOOT_TO_TACK_SHARE) / axis
    mast_ahead = -from_table(offsets, eta_boom) * axis
    steps = 400
    # The camber moment of the whole sail over the wind's pressure: each height's own (in proportion to
    # Table 1's camber) times its chord squared times its width.
    whole = sum(moment * camber_at((i + 0.5) / steps) / SECTION_CAMBER[1] * (from_table(chords, (i + 0.5) / steps) * mean_chord) ** 2
                * axis / steps for i in range(steps))
    print(f"\nThe default 8.0: the mast at the boom's height stands {mast_ahead:.3f} m ahead of the tack-to-head line; "
          f"the sail's camber moment is {whole:.3f} m3 times the wind's pressure.")
    print("Where the pull crosses the boom, from the mast (m): the strip sail as built -> with the camber moment added")
    print("wind m/s  angle   the pull's line through the sail: up the mast, behind the tack-to-head line   on the boom")
    with open(bench_path, encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for r in rows:
        wind, angle = float(r["wind_ms"]), float(r["alpha_target_deg"])
        if r["case"] == "rigback" or angle not in (8.7, 12.2, 15.0, 18.0) or wind not in (8.0, 12.0, 16.0, 20.0):
            continue
        a = math.radians(float(r["alpha_deg"]))
        normal = float(r["lift_n"]) * math.cos(a) + float(r["drag_n"]) * math.sin(a)
        up, aft = float(r["ce_along_mast_m"]), float(r["ce_along_boom_m"])
        shift = float(r["q_pa"]) * whole / normal
        print(f"{wind:6.0f}   {angle:5.1f}   {up:.2f}, {aft:.2f} -> {aft + shift:.2f}"
              f"                                    {aft * BOOM_HEIGHT_M / up + mast_ahead:.2f} -> {(aft + shift) * BOOM_HEIGHT_M / up + mast_ahead:.2f}")


# The figure's six pressure panels in the picture (px): left, right, top, bottom of each frame, and
# the row of the pressure axis's zero. From the frames' edges and the ticks at 0 and -2 (109 px apart).
PANELS = [(6, 93, 517, 377, 668), (12, 633, 1058, 377, 668), (18, 1172, 1597, 377, 668),
          (28, 93, 517, 1217, 1506), (38, 633, 1058, 1217, 1506), (53, 1172, 1597, 1217, 1506)]
ZERO_BELOW_TOP_PX = 192.0
PX_PER_CP = 54.5
MARGIN_PX = 9


def digitize(pdf_path):
    import fitz
    import numpy as np
    from PIL import Image
    doc = fitz.open(pdf_path)
    page = doc[7]
    xref = max(page.get_images(full=True), key=lambda im: im[2] * im[3])[0]
    pix = fitz.Pixmap(doc, xref)
    if pix.n > 3:
        pix = fitz.Pixmap(fitz.csRGB, pix)
    image = np.array(Image.frombytes("RGB", (pix.width, pix.height), pix.samples).convert("L")).astype(float)
    if image.shape != (1622, 1600):
        sys.exit(f"the figure's picture is {image.shape}, not the 1600 x 1622 the panels' places were read from")
    dark = image < 120
    lines = ["# Hou et al. 2024, Fig. 12 (page 8 of Hou2024_sail_CFD_sections_OE300.pdf): the pressure coefficient round the middle of Part 2 "
             "of the rigid sail model (CFD, Re 3.7e5) at 6, 12, 18, 28, 38 and 53 deg; read from the figure's picture column by column "
             "(model/load_centre.py digitize): x = the share of the chord from the luff pocket's nose, y = the pressure coefficient of the "
             "upper curve in the figure (the lee side's suction, except ahead of where the curves cross at the nose at 6 deg) and of the lower "
             "one; read to about 0.05",
             "series,x,y"]
    for angle, x0, x1, y0, y1 in PANELS:
        sub = dark[y0 + MARGIN_PX:y1 - MARGIN_PX, x0 + MARGIN_PX:x1 - MARGIN_PX]
        cols = np.where(sub.any(axis=0))[0]
        # The curves' own columns: the longest unbroken stretch (stray marks are dropped).
        cols = max(np.split(cols, np.where(np.diff(cols) > 3)[0] + 1), key=len)
        zero_row = ZERO_BELOW_TOP_PX - MARGIN_PX
        for c in cols[::3]:
            rows = np.where(sub[:, c])[0]
            x = (c - cols[0]) / float(cols[-1] - cols[0])
            # The line is about 2 px thick: its middle is half a pixel inside each edge.
            lines.append(f"aoa_{angle}_upper,{x:.4f},{(rows.min() + 1.0 - zero_row) / PX_PER_CP:.3f}")
            lines.append(f"aoa_{angle}_lower,{x:.4f},{(rows.max() - 1.0 - zero_row) / PX_PER_CP:.3f}")
    (DATA / CSV_NAME).write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {DATA / CSV_NAME}: {len(lines) - 2} points")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "digitize":
        digitize(sys.argv[2])
    else:
        report(sys.argv[1] if len(sys.argv) > 1 else None)
