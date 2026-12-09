"""The numbers the sail rebuild is checked against, worked out from the digitized charts in data/.
Run: python -I Documentation/reports/sail_strips/evidence.py   (prints the tables in DATA.md)

Nothing here is fitted to the game; it only reads the papers' points and does arithmetic on them.
"""
import csv
import math
from collections import defaultdict
from pathlib import Path

DATA = Path(__file__).resolve().parent / "data"


def load(name):
    series = defaultdict(list)
    with open(DATA / f"{name}.csv", encoding="utf-8") as f:
        rows = list(csv.reader(f))
    for s, x, y in rows[2:]:
        series[s].append((float(x), float(y)))
    for v in series.values():
        v.sort()
    return series


def interp(pts, x):
    """Straight between the points; within half a degree beyond the ends, the end's value (the
    charts' first and last points sit a few hundredths off the round angles)."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0) if x1 > x0 else y0
    if pts and pts[0][0] - 0.5 <= x < pts[0][0]:
        return pts[0][1]
    if pts and pts[-1][0] < x <= pts[-1][0] + 0.5:
        return pts[-1][1]
    return float("nan")


def slope(pts, lo, hi):
    """Least-squares lift slope (per degree) and zero-lift angle over lo..hi degrees."""
    sel = [(x, y) for x, y in pts if lo <= x <= hi]
    n = len(sel)
    mx = sum(x for x, _ in sel) / n
    my = sum(y for _, y in sel) / n
    b = sum((x - mx) * (y - my) for x, y in sel) / sum((x - mx) ** 2 for x, _ in sel)
    return b, mx - my / b, n


def peak(pts):
    return max(pts, key=lambda p: p[1])


def table(title, header, rows):
    print(f"\n**{title}**\n")
    print("| " + " | ".join(header) + " |")
    print("|" + "---|" * len(header))
    for r in rows:
        print("| " + " | ".join(r) + " |")


def main():
    z = load("zhang_fig8a_lift")
    m = load("mok2023_fig10a_lift_by_rigback")
    re_ = load("mok2023_fig9a_lift_by_reynolds")
    ht = load("hou_fig8a_lift_tunnel")
    ho = load("hou_fig9a_lift_open_air")
    rows = []
    for name, pts, lo, hi, what in [
        ("Zhang 4 m/s, outhaul on", z["outhaul_on_4ms"], 1, 13, "full size, flexible, on a board on the tunnel floor"),
        ("Zhang 6 m/s, outhaul on", z["outhaul_on_6ms"], 1, 13, ""),
        ("Zhang 8 m/s, outhaul on", z["outhaul_on_8ms"], 1, 13, ""),
        ("Zhang 4 m/s, eased", z["eased_4ms"], 1, 13, ""),
        ("Zhang 8 m/s, eased", z["eased_8ms"], 1, 13, ""),
        ("Mok rig-back 6.5", m["rigback_6_5"], 0, 13, "rigid 1:4, hung from the ceiling"),
        ("Mok rig-back 16.5", m["rigback_16_5"], 0, 13, ""),
        ("Mok rig-back 26.5", m["rigback_26_5"], 0, 13, ""),
        ("Mok Re 1.3e5 (16.5)", re_["re_1_3e5"], 0, 13, ""),
        ("Hou: Mok's points as Hou plotted them", ht["experiment_mok2023"], 2, 13, ""),
        ("Hou CFD in the tunnel", ht["cfd_in_tunnel"], 2, 13, "rigid 1:4, walls modelled"),
        ("Hou CFD in open air", ho["whole_sail_open_air"], 2, 13, "rigid 1:4, no walls, no deck"),
    ]:
        b, a0, n = slope(pts, lo, hi)
        px, py = peak(pts)
        rows.append((name, f"{b:.4f}", f"{a0:+.1f}", f"{py:.2f} at {px:.0f}", str(n), what))
    table("Lift slope (per degree, fitted over the points from the smallest angle to 13 degrees), the zero-lift angle, the peak", ["Source", "Slope", "Zero lift (deg)", "Peak CL", "Points", "Set-up"], rows)
    ar = 3.36
    print(f"\nFor comparison: 2 pi AR / (AR + 2) for AR {ar} (Zhang's caption) = {2 * math.pi * ar / (ar + 2) * math.pi / 180:.4f} per degree; "
          f"for twice that AR (a perfect mirror under the foot) = {2 * math.pi * 2 * ar / (2 * ar + 2) * math.pi / 180:.4f}.")

    # The tunnel's walls on the same shape: Hou's CFD in the tunnel over the CFD in open air.
    rows = []
    hd_t, hd_o = load("hou_fig8b_drag_tunnel")["cfd_in_tunnel"], load("hou_fig9b_drag_open_air")["whole_sail_open_air"]
    for a in (3, 6, 9, 12, 15, 18, 28, 53):
        lt, lo_ = interp(ht["cfd_in_tunnel"], a), interp(ho["whole_sail_open_air"], a)
        dt, do = interp(hd_t, a), interp(hd_o, a)
        me = interp(ht["experiment_mok2023"], a)
        rows.append((f"{a}", f"{lt:.3f}", f"{lo_:.3f}", f"{lt / lo_:.2f}", f"{dt:.3f}", f"{do:.3f}", f"{dt / do:.2f}", f"{me / lt:.2f}" if me == me else "-"))
    table("What the tunnel does to the same rigid shape (Hou's CFD with the walls against the CFD in open air) and how the measurement compares with the CFD in the tunnel",
          ["AoA", "CL tunnel CFD", "CL open air", "ratio", "CD tunnel CFD", "CD open air", "ratio", "measured / tunnel CFD (CL)"], rows)

    # Rig-back: lift slope and rolling moment.
    r = load("mok2023_fig10d_roll_by_rigback")
    cp = load("mok2023_fig10e_cp_height_by_rigback")
    d = load("mok2023_fig10b_drag_by_rigback")
    rows = []
    for key, lam in (("rigback_6_5", 6.5), ("rigback_16_5", 16.5), ("rigback_26_5", 26.5)):
        b, _, _ = slope(m[key], 0, 13)
        rows.append((f"{lam}", f"{b:.4f}", f"{math.cos(math.radians(lam)):.3f}", f"{interp(m[key], 10):.3f}", f"{peak(m[key])[1]:.3f} at {peak(m[key])[0]:.0f}",
                     f"{interp(d[key], 10):.3f}", f"{interp(d[key], 20):.3f}", f"{max(y for x, y in r[key] if x < 30):.2f}", f"{interp(cp[key], 10):.3f}", f"{interp(cp[key], 20):.3f}"))
    table("Rig-back (Mok et al. 2023, Fig. 10): the slope against cos(rig-back), lift, drag, the rolling moment's first peak and the centre of pressure (share of h_s)",
          ["Rig-back", "Slope", "cos", "CL at 10", "Peak CL", "CD at 10", "CD at 20", "CM roll max below 30", "z_cp/h_s at 10", "at 20"], rows)
    s65, s265 = slope(m["rigback_6_5"], 0, 13)[0], slope(m["rigback_26_5"], 0, 13)[0]
    print(f"\nSlope ratio 26.5 / 6.5 = {s265 / s65:.3f}; cos 26.5 / cos 6.5 = {math.cos(math.radians(26.5)) / math.cos(math.radians(6.5)):.3f}; "
          f"cos^2 ratio = {(math.cos(math.radians(26.5)) / math.cos(math.radians(6.5))) ** 2:.3f}.")

    # Where the drag comes from (wake loss by region).
    w = load("mok2024_fig14_wake_loss_by_region")
    rows = []
    for lam in ("6_5", "16_5", "26_5"):
        for i, a in enumerate((3, 11, 19, 23)):
            t, mi, fo = (w[f"{reg}_rigback_{lam}"][i][1] for reg in ("tip", "mid", "foot"))
            rows.append((lam.replace("_", "."), f"{a}", f"{t:.3f}", f"{mi:.3f}", f"{fo:.3f}", f"{fo / (t + mi + fo):.0%}"))
    table("The wake's total pressure loss by region (Mok et al. 2024, Fig. 14)", ["Rig-back", "AoA", "Tip", "Mid", "Foot", "Foot's share"], rows)

    # Zhang's twist against the angle of attack.
    tw = load("zhang_fig6_twist")
    rows = []
    for key, pts in tw.items():
        if len(pts) >= 3:
            b, a0, n = slope(pts, -1, 30)
            rows.append((key, f"{b:.2f}", f"{-a0 * b:+.1f}", str(n), ", ".join(f"{x:.1f}:{y:.1f}" for x, y in pts)))
    table("Zhang et al. 2025, Fig. 6: the twist (deg) against the angle of attack: slope, the twist at zero angle, the points",
          ["Series", "Twist per degree", "Twist at 0 deg", "Points", "AoA:twist"], rows)

    # Zhang's centre of effort.
    ce = load("zhang_fig8d_ce_height")
    rows = [(k, ", ".join(f"{x:.1f}:{y:.2f}" for x, y in v)) for k, v in ce.items()]
    table("Zhang et al. 2025, Fig. 8d: the force's height Zr (m above the board) by the angle of attack", ["Series", "AoA:Zr"], rows)

    # Hou's six parts, and their sum against the whole sail.
    pl = load("hou_fig11a_part_lift")
    pdg = load("hou_fig11b_part_drag")
    rows = []
    for a in (3, 6, 9, 12, 15, 18, 20, 23, 24, 26, 28, 38, 53):
        parts = [interp(pl[k], a) for k in ("part1_foot", "part2", "part3", "part4", "part5", "part6_head")]
        whole = interp(ho["whole_sail_open_air"], a)
        rows.append((f"{a}", *(f"{p:.3f}" for p in parts), f"{sum(parts):.3f}", f"{whole:.3f}"))
    table("Hou et al. 2024, Fig. 11a: each part's lift (over the whole sail's area), foot to head, and their sum against Fig. 9a's whole sail",
          ["AoA", "Part 1 (foot)", "2", "3", "4", "5", "6 (head)", "Sum", "Whole sail"], rows)
    rows = []
    for k in ("part1_foot", "part2", "part3", "part4", "part5", "part6_head"):
        px, py = peak(pl[k])
        b, a0, _ = slope(pl[k], 2, 13)
        rows.append((k, f"{py:.3f} at {px:.0f}", f"{b:.4f}", f"{a0:+.1f}"))
    table("Each part's stall (Fig. 11a): its peak and the angle of it, its slope (whole-sail area) and its zero-lift angle", ["Part", "Peak", "Slope 2-13 deg", "Zero lift"], rows)

    # Each part's own coefficient: over its own area. The shares are the default sail's (the traced HGO 8.0,
    # planform.py); the CFD's model is the HGO 9.0 at a quarter scale, the same one-design family: an assumption.
    import sys
    sys.path.insert(0, str(DATA.parent))
    import planform as pf
    area, _ = pf.integrate(pf.TACK_Y, pf.TOP_Y)
    h6 = pf.LUFF_H / 6
    shares = [pf.integrate(pf.TACK_Y + i * h6, pf.TACK_Y + (i + 1) * h6, 400)[0] / area for i in range(6)]
    rows = []
    for k, s in zip(("part1_foot", "part2", "part3", "part4", "part5", "part6_head"), shares):
        px, py = peak(pl[k])
        b, a0, _ = slope(pl[k], 2, 13)
        cd12 = interp(pdg[k], 12) / s if k in pdg else float("nan")
        rows.append((k, f"{s:.3f}", f"{b / s:.4f}", f"{py / s:.2f} at {px:.0f}", f"{interp(pl[k], 12) / s:.3f}", f"{cd12:.3f}", f"{a0:+.1f}"))
    table("Each part's own (sectional) coefficients: Fig. 11 over the part's share of the area. Still 3D: each part's downwash is in them",
          ["Part", "Area share", "Slope per deg", "Peak CL", "CL at 12", "CD at 12", "Zero lift"], rows)


if __name__ == "__main__":
    main()
