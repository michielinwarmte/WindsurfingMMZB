"""Scores the sail bench (Game/dev/sail_bench.gd) against the papers' digitized points (data/).

    tools/godot.sh --headless --path Game -s res://dev/sail_bench.gd
    python -I Documentation/reports/sail_strips/bench_score.py [.sim_output/sail_bench/bench.csv]

Prints markdown tables: the game against the full-size tunnel (lift and the force's height, by wind),
the drag against all three sources, the force past the stall against the open-air CFD, the rig-back
trends against the rigid model, and what the game does at its own winds, where nothing was measured.
The same scorecard is the bar for the strip sail (PLAN.md, the targets): run it on both and compare.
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


def main():
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO / ".sim_output" / "sail_bench" / "bench.csv"
    b = bench(path)
    z_l, z_ce = load("zhang_fig8a_lift"), load("zhang_fig8d_ce_height")
    # 1. Against the full-size tunnel, outhaul on (the game's sail is fitted to it).
    body, errs = [], []
    for w in (4.0, 6.0, 8.0):
        g = b[("tunnel", w, 18.0)]
        for x, y in z_l[f"outhaul_on_{int(w)}ms"]:
            gl = at(g, x, "cl")
            errs.append(gl - y)
            zr_meas = interp(z_ce[f"outhaul_on_{int(w)}ms"], x)
            zr_game = at(g, x, "zr_m")
            body.append((f"{w:.0f}", f"{x:.1f}", f"{y:.3f}", f"{gl:.3f}", f"{gl - y:+.3f}", f"{zr_meas:.2f}", f"{zr_game:.2f}", f"{zr_game - zr_meas:+.2f}"))
    rms = math.sqrt(sum(e * e for e in errs) / len(errs))
    table("The game's sail against the full-size tunnel (Zhang et al. 2025, outhaul on; Fig. 8a and 8d)",
          ["Wind m/s", "AoA", "CL tunnel", "CL game", "Gap", "Zr tunnel (m)", "Force height game (m)", "Gap"], body)
    print(f"\nLift: RMS gap {rms:.3f} over {len(errs)} points (the unit test's band is 0.08).")

    # 2. Drag in the working range.
    hd, md, zd = load("hou_fig9b_drag_open_air")["whole_sail_open_air"], load("mok2023_fig10b_drag_by_rigback")["rigback_16_5"], load("zhang_fig8b_drag")
    body = []
    for a in (6, 9, 12, 15, 18, 20):
        g = b[("tunnel", 4.0, 18.0)]
        body.append((f"{a}", f"{at(g, a, 'cd'):.3f}", f"{interp(zd['outhaul_on_4ms'], a):.3f}" if a <= 16.7 else "-", f"{interp(md, a):.3f}", f"{interp(hd, a):.3f}"))
    table("Drag coefficient in the working range (the game at 4 m/s, rig-back 18)", ["AoA", "Game", "Zhang 4 m/s (doubted by its authors)", "Mok rigid, tunnel (16.5)", "Hou CFD, open air"], body)

    # 3. Past the stall: the total force against the open-air CFD and the rigid model.
    hl, ml = load("hou_fig9a_lift_open_air")["whole_sail_open_air"], load("mok2023_fig10a_lift_by_rigback")["rigback_16_5"]
    body = []
    for a in (20, 25, 28, 33, 38, 45, 53, 60, 73):
        g = b[("tunnel", 4.0, 18.0)]
        gl, gd = at(g, a, "cl"), at(g, a, "cd")
        h = math.hypot(interp(hl, a), interp(hd, a))
        m = math.hypot(interp(ml, a), interp(md, a))
        body.append((f"{a}", f"{gl:.2f} / {gd:.2f}", f"{math.hypot(gl, gd):.2f}", f"{interp(hl, a):.2f} / {interp(hd, a):.2f}", f"{h:.2f}", f"{m:.2f}", f"{math.hypot(gl, gd) / h:.2f}"))
    table("Past the stall: lift / drag and the total force coefficient (the game at 4 m/s)", ["AoA", "Game CL / CD", "Game total", "Hou open air CL / CD", "Hou total", "Mok tunnel total (16.5)", "Game / Hou"], body)

    # 4. Rig-back trends: the game's lift and force height at 6.5 and 26.5 against 16.5, beside the rigid model's.
    m10, mcp = load("mok2023_fig10a_lift_by_rigback"), load("mok2023_fig10e_cp_height_by_rigback")
    body = []
    for lam in (6.5, 26.5):
        g, g0 = b[("rigback", 4.0, lam)], b[("rigback", 4.0, 16.5)]
        for a in (6, 10, 15):
            key = f"rigback_{str(lam).replace('.', '_')}"
            body.append((f"{lam}", f"{a}", f"{at(g, a, 'cl') / at(g0, a, 'cl'):.3f}", f"{interp(m10[key], a) / interp(m10['rigback_16_5'], a):.3f}",
                         f"{at(g, a, 'ce_height_m') / at(g0, a, 'ce_height_m'):.3f}", f"{interp(mcp[key], a) / interp(mcp['rigback_16_5'], a):.3f}"))
    table("Rig-back: the game's lift and force height against rig-back 16.5, beside the rigid model's (Mok et al. 2023, Fig. 10a and 10e)",
          ["Rig-back", "AoA", "Game CL ratio", "Model CL ratio", "Game height ratio", "Model height ratio"], body)

    # 5. The game's own winds: what the fitted formula gives where nothing was measured.
    body = []
    for w in (4.0, 8.0, 12.0, 16.0, 20.0):
        case = "tunnel" if w <= 8 else "game_winds"
        g = b[(case, w, 18.0)]
        q = 0.5 * 1.225 * w * w
        body.append((f"{w:.0f}", f"{q:.0f}", f"{at(g, 10, 'twist_share'):.2f}", f"{at(g, 10, 'cl'):.3f}", f"{at(g, 15, 'cl'):.3f}", f"{at(g, 20, 'cl'):.3f}", f"{at(g, 12.2, 'zr_m'):.2f}"))
    table("At the game's winds (apparent wind, rig-back 18): the twist's share, the lift at 10, 15 and 20 degrees, the force's height at 12.2",
          ["Wind m/s", "q Pa", "Twist share", "CL 10", "CL 15", "CL 20", "Height m"], body)


if __name__ == "__main__":
    main()
