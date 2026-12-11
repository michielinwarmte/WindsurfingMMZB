"""Scores the sail bench (Game/dev/sail_bench.gd) against the papers' digitized points (data/).

    tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd
    python -I Documentation/reports/sail_strips/bench_score.py [.sim_output/sail_bench/bench.csv] [--strips=<the strip sail's bench csv>]

Prints markdown tables: the game against the full-size tunnel (lift and the force's height, by wind),
the drag against all three sources, the force past the stall against the open-air CFD, the rig-back
trends against the rigid model, and what the game does at its own winds, where nothing was measured.
With --strips= the strip sail's bench (sail_bench.gd --strips=1 --out=...) is printed beside the
first one in every table: the scorecard both ways (PLAN.md, the targets and STOP F2).

Mind what the bench is: the game's sail in OPEN AIR. The full-size tunnel's walls add about a
fifth to the lift (the strip model with the walls as mirror images: x 1.22 at 12 degrees). The
sail without strips was fitted to the tunnel's numbers as if they were open air, so it matches
them here; the strip sail is fitted to them WITH the walls (model/twist.py, checks A1 to A4) and
so reads lower here, as the real sail would on open water.
"""
import csv
import math
import sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from evidence import load, interp  # noqa: E402

REPO = HERE.parents[2]


def bench(path):
    rows = defaultdict(list)
    with open(path, encoding="utf-8") as f:
        for r in csv.DictReader(f):
            key = (r["case"], float(r["wind_ms"]), float(r["rigback_deg"]))
            rows[key].append({k: float(v) for k, v in r.items() if k != "case"})
    return rows


def at(rows, alpha, field):
    pts = sorted((r["alpha_deg"], r[field]) for r in rows)
    return interp(pts, alpha)


def table(title, header, body):
    print(f"\n**{title}**\n")
    print("| " + " | ".join(header) + " |")
    print("|" + "---|" * len(header))
    for r in body:
        print("| " + " | ".join(r) + " |")


def rms(values):
    return math.sqrt(sum(e * e for e in values) / len(values)) if values else float("nan")


def main():
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    path = Path(paths[0]) if paths else REPO / ".sim_output" / "sail_bench" / "bench.csv"
    b = bench(path)
    s = bench(Path(options["strips"])) if "strips" in options else None
    first = "Game" if s is None else "No strips"
    z_l, z_ce = load("zhang_fig8a_lift"), load("zhang_fig8d_ce_height")
    # 1. Against the full-size tunnel, outhaul on (the sail without strips is fitted to it).
    body, errs, strip_errs, height_errs, strip_height_errs = [], [], [], [], []
    for w in (4.0, 6.0, 8.0):
        g = b[("tunnel", w, 18.0)]
        for x, y in z_l[f"outhaul_on_{int(w)}ms"]:
            gl = at(g, x, "cl")
            errs.append(gl - y)
            zr_meas = interp(z_ce[f"outhaul_on_{int(w)}ms"], x)
            zr_game = at(g, x, "zr_m")
            row = [f"{w:.0f}", f"{x:.1f}", f"{y:.3f}", f"{gl:.3f}", f"{gl - y:+.3f}"]
            if s is not None:
                sl = at(s[("tunnel", w, 18.0)], x, "cl")
                strip_errs.append(sl - y)
                row += [f"{sl:.3f}", f"{sl - y:+.3f}"]
            row += [f"{zr_meas:.2f}", f"{zr_game:.2f}", f"{zr_game - zr_meas:+.2f}"]
            if 5.0 <= x <= 17.0:
                height_errs.append(zr_game - zr_meas)
            if s is not None:
                sz = at(s[("tunnel", w, 18.0)], x, "zr_m")
                row += [f"{sz:.2f}", f"{sz - zr_meas:+.2f}"]
                if 5.0 <= x <= 17.0:
                    strip_height_errs.append(sz - zr_meas)
            body.append(tuple(row))
    header = ["Wind m/s", "AoA", "CL tunnel", f"CL {first.lower()}", "Gap"]
    if s is not None:
        header += ["CL strips (open air)", "Gap"]
    header += ["Zr tunnel (m)", f"Force height {first.lower()} (m)", "Gap"]
    if s is not None:
        header += ["Force height strips (m)", "Gap"]
    table("The game's sail against the full-size tunnel (Zhang et al. 2025, outhaul on; Fig. 8a and 8d)", header, body)
    print(f"\nLift, {first.lower()}: RMS gap {rms(errs):.3f} over {len(errs)} points (the unit test's band is 0.08).")
    print(f"Force height, {first.lower()}, 5 to 17 degrees: worst gap {max(abs(e) for e in height_errs):.2f} m, mean {sum(height_errs) / len(height_errs):+.2f} m.")
    if s is not None:
        print(f"Lift, strips in open air: RMS gap {rms(strip_errs):.3f}, mean {sum(strip_errs) / len(strip_errs):+.3f}: the walls' share, see the header "
              "(with the walls: model/twist.py check, A1 and A2).")
        print(f"Force height, strips, 5 to 17 degrees: worst gap {max(abs(e) for e in strip_height_errs):.2f} m, mean {sum(strip_height_errs) / len(strip_height_errs):+.2f} m.")

    # 2. Drag in the working range.
    hd, md, zd = load("hou_fig9b_drag_open_air")["whole_sail_open_air"], load("mok2023_fig10b_drag_by_rigback")["rigback_16_5"], load("zhang_fig8b_drag")
    body = []
    for a in (6, 9, 12, 15, 18, 20):
        g = b[("tunnel", 4.0, 18.0)]
        row = [f"{a}", f"{at(g, a, 'cd'):.3f}"]
        if s is not None:
            row.append(f"{at(s[('tunnel', 4.0, 18.0)], a, 'cd'):.3f}")
        row += [f"{interp(zd['outhaul_on_4ms'], a):.3f}" if a <= 16.7 else "-", f"{interp(md, a):.3f}", f"{interp(hd, a):.3f}"]
        body.append(tuple(row))
    table("Drag coefficient in the working range (the game at 4 m/s, rig-back 18)",
          ["AoA", first] + (["Strips"] if s is not None else []) + ["Zhang 4 m/s (doubted by its authors)", "Mok rigid, tunnel (16.5)", "Hou CFD, open air"], body)
    if s is not None:
        body = []
        for a in (6, 9, 12, 15, 18):
            g, t = b[("tunnel", 4.0, 18.0)], s[("tunnel", 4.0, 18.0)]
            body.append((f"{a}", f"{at(g, a, 'cl') / at(g, a, 'cd'):.1f}", f"{at(t, a, 'cl') / at(t, a, 'cd'):.1f}"))
        table("Lift over drag at 4 m/s (target C1: the best between 6 and 8)", ["AoA", first, "Strips"], body)

    # 3. Past the stall: the total force against the open-air CFD and the rigid model.
    hl, ml = load("hou_fig9a_lift_open_air")["whole_sail_open_air"], load("mok2023_fig10a_lift_by_rigback")["rigback_16_5"]
    body = []
    for a in (20, 25, 28, 33, 38, 45, 53, 60, 73):
        g = b[("tunnel", 4.0, 18.0)]
        gl, gd = at(g, a, "cl"), at(g, a, "cd")
        h = math.hypot(interp(hl, a), interp(hd, a))
        m = math.hypot(interp(ml, a), interp(md, a))
        row = [f"{a}", f"{gl:.2f} / {gd:.2f}", f"{math.hypot(gl, gd):.2f}"]
        if s is not None:
            t = s[("tunnel", 4.0, 18.0)]
            sl, sd = at(t, a, "cl"), at(t, a, "cd")
            row += [f"{sl:.2f} / {sd:.2f}", f"{math.hypot(sl, sd):.2f}"]
        row += [f"{interp(hl, a):.2f} / {interp(hd, a):.2f}", f"{h:.2f}", f"{m:.2f}", f"{math.hypot(gl, gd) / h:.2f}"]
        if s is not None:
            row.append(f"{math.hypot(sl, sd) / h:.2f}")
        body.append(tuple(row))
    table("Past the stall: lift / drag and the total force coefficient (the game at 4 m/s)",
          ["AoA", f"{first} CL / CD", f"{first} total"] + (["Strips CL / CD", "Strips total"] if s is not None else [])
          + ["Hou open air CL / CD", "Hou total", "Mok tunnel total (16.5)", f"{first} / Hou"] + (["Strips / Hou"] if s is not None else []), body)

    # 4. Rig-back trends: the game's lift and force height at 6.5 and 26.5 against 16.5, beside the rigid model's.
    m10, mcp = load("mok2023_fig10a_lift_by_rigback"), load("mok2023_fig10e_cp_height_by_rigback")
    body = []
    for lam in (6.5, 26.5):
        g, g0 = b[("rigback", 4.0, lam)], b[("rigback", 4.0, 16.5)]
        for a in (6, 10, 15):
            key = f"rigback_{str(lam).replace('.', '_')}"
            row = [f"{lam}", f"{a}", f"{at(g, a, 'cl') / at(g0, a, 'cl'):.3f}"]
            if s is not None:
                row.append(f"{at(s[('rigback', 4.0, lam)], a, 'cl') / at(s[('rigback', 4.0, 16.5)], a, 'cl'):.3f}")
            row += [f"{interp(m10[key], a) / interp(m10['rigback_16_5'], a):.3f}", f"{at(g, a, 'zr_m') / at(g0, a, 'zr_m'):.3f}"]
            if s is not None:
                row.append(f"{at(s[('rigback', 4.0, lam)], a, 'zr_m') / at(s[('rigback', 4.0, 16.5)], a, 'zr_m'):.3f}")
            row.append(f"{interp(mcp[key], a) / interp(mcp['rigback_16_5'], a):.3f}")
            body.append(tuple(row))
    table("Rig-back: the game's lift and force height against rig-back 16.5, beside the rigid model's (Mok et al. 2023, Fig. 10a and 10e; the game's sail at 4 m/s, where it twists least)",
          ["Rig-back", "AoA", f"{first} CL ratio"] + (["Strips CL ratio"] if s is not None else []) + ["Model CL ratio", f"{first} height ratio"]
          + (["Strips height ratio"] if s is not None else []) + ["Model height ratio"], body)

    # 5. The game's own winds: what each sail gives where nothing was measured.
    body = []
    for w in (4.0, 8.0, 12.0, 16.0, 20.0):
        case = "tunnel" if w <= 8 else "game_winds"
        g = b[(case, w, 18.0)]
        q = 0.5 * 1.225 * w * w
        row = [f"{w:.0f}", f"{q:.0f}", f"{at(g, 10, 'twist_share'):.2f}", f"{at(g, 10, 'cl'):.3f}", f"{at(g, 15, 'cl'):.3f}", f"{at(g, 20, 'cl'):.3f}", f"{at(g, 12.2, 'zr_m'):.2f}"]
        if s is not None:
            t = s[(case, w, 18.0)]
            row += [f"{at(t, 12.2, 'top_twist_deg'):.1f}", f"{at(t, 10, 'cl'):.3f}", f"{at(t, 15, 'cl'):.3f}", f"{at(t, 20, 'cl'):.3f}", f"{at(t, 12.2, 'zr_m'):.2f}",
                    f"{at(t, 12.2, 'lift_n') / at(g, 12.2, 'lift_n'):.2f}", f"{at(t, 12.2, 'lift_n') * at(t, 12.2, 'zr_m') / (at(g, 12.2, 'lift_n') * at(g, 12.2, 'zr_m')):.2f}"]
        body.append(tuple(row))
    table("At the game's winds (apparent wind, rig-back 18): the twist, the lift at 10, 15 and 20 degrees, the force's height at 12.2",
          ["Wind m/s", "q Pa", f"{first}: twist share", "CL 10", "CL 15", "CL 20", "Height m"]
          + (["Strips: top twist deg at 12.2", "CL 10", "CL 15", "CL 20", "Height m", "Strips' lift over no strips' at 12.2", "Heeling moment (lift x height) over no strips'"] if s is not None else []), body)


if __name__ == "__main__":
    main()
