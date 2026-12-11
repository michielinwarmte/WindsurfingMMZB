"""The rigid checks B1 to B5 of PLAN.md section 5: the strip model with its fitted section curves
(sections.py) against the rigid tunnel model's numbers, before any twist is added.

  B1  open air, whole-sail lift against Hou Fig. 9a        (largely the fit itself: the parts add up to the whole)
  B2  each height's stall, head first, Hou Fig. 11a        (the fit itself, read another way)
  B3  the tunnel's walls as mirror images, lift x 1.10     (PREDICTED: no wall data was fitted)
  B4  rig-back 26.5 against 16.5, Mok 2023 Fig. 10a, 10d   (PREDICTED: only 16.5 was fitted)
  B5  total force from 25 to 45 degrees, Hou Fig. 9        (the fit's far end; reported)

Run: python -I Documentation/reports/sail_strips/model/check_rigid.py [strips ...]   (default 12)
A count without a section_model_<n>.json is fitted first (a few minutes).
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
import evidence  # noqa: E402
import sections as S  # noqa: E402


def curve(n: int, numbers: dict, angles, rig_back_deg: float = S.MODEL_RIG_BACK_DEG, in_tunnel: bool = False):
    """The model at rising angles, each started from the one before. Returns the lines, the
    section model and the flows."""
    lines = [S.model_sail(n, a, rig_back_deg=rig_back_deg, in_tunnel=in_tunnel) for a in angles]
    model = S.SectionModel(numbers, lines[0].sail, rig_back_deg)
    return lines, model, S.sweep(lines, model, with_drag=True)


def verdict(ok: bool) -> str:
    return "PASS" if ok else "FAIL"


def check(n: int) -> dict:
    if not S.model_file(n).exists():
        print(f"(fitting the section curves for {n} strips first)")
        S.model_file(n).write_text(json.dumps(S.fit(n), indent=1), encoding="utf-8")
    record = json.loads(S.model_file(n).read_text(encoding="utf-8"))
    numbers = record["numbers"]
    fixed_drag = record["notes"]["fixed_drag_not_the_sails"]
    hou_lift = evidence.load("hou_fig9a_lift_open_air")["whole_sail_open_air"]
    hou_drag = evidence.load("hou_fig9b_drag_open_air")["whole_sail_open_air"]
    result = {"strips": n, "part_lift_rms": record["fit"]["lift_rms_miss"]}
    print(f"\n===== {n} strips (the fit's rms miss of a part's lift: {record['fit']['lift_rms_miss']:.4f}) =====")

    # One sweep in open air, degree by degree, for B1, B2 and B5.
    grid = np.arange(3.0, 46.0, 1.0)
    lines, model, flows = curve(n, numbers, grid)
    whole_lift = np.array([f.lift_coefficient for f in flows])
    whole_drag = np.array([f.drag_coefficient for f in flows])

    # B1
    worst = 0.0
    for a in (3.0, 6.0, 9.0, 12.0, 15.0):
        worst = max(worst, abs(whole_lift[int(a - 3)] - evidence.interp(hou_lift, a)))
    top = int(np.argmax(whole_lift))
    b1 = worst <= 0.05 and abs(whole_lift[top] - 1.17) <= 0.06 and abs(grid[top] - 23.0) <= 3.0
    print(f"B1 open-air lift: worst miss 3 to 15 deg {worst:.3f} (allowed 0.05); peak {whole_lift[top]:.3f} at {grid[top]:.0f} deg "
          f"(1.17 +- 0.06 at 23 +- 3): {verdict(b1)}")
    result["B1"] = {"pass": bool(b1), "worst_miss": worst, "peak": float(whole_lift[top]), "peak_deg": float(grid[top])}

    # B2: where each part's own lift peaks. The paper's charts have points every 2 to 3 degrees
    # near the peaks, so its own peak angles are known to about that.
    part_lift = np.array([S.parts_of(model, line, flow, 1) for line, flow in zip(lines, flows)])
    paper_parts = evidence.load("hou_fig11a_part_lift")
    plan_peaks = {1: 26.0, 2: 24.0, 3: 20.0, 4: 18.0, 5: 15.0}     # parts 2 to 6 (index 1 to 5), PLAN.md B2
    peaks, b2 = [], True
    for k in range(6):
        below = grid <= 34.0      # the first peak, not the stalled plate's slow rise far beyond
        peak_deg = float(grid[below][int(np.argmax(part_lift[below, k]))])
        paper_deg = evidence.peak([p for p in paper_parts[S.PARTS[k]] if p[0] <= 34.0])[0]
        peaks.append((peak_deg, paper_deg))
        if k in plan_peaks and abs(peak_deg - plan_peaks[k]) > 3.0:
            b2 = False
    order = all(peaks[k][0] >= peaks[k + 1][0] for k in range(1, 5))
    b2 = b2 and order
    print("B2 stall by height: model's peak angle / the paper's, foot to head: "
          + "  ".join(f"{m:.0f}/{p:.0f}" for m, p in peaks)
          + f"; head first: {'yes' if order else 'NO'}; parts 2 to 6 within 3 deg of 26, 24, 20, 18, 15: {verdict(b2)}")
    result["B2"] = {"pass": bool(b2), "peaks_model_paper": peaks}

    # B5
    worst5 = 0.0
    rows = []
    for a in (25.0, 30.0, 35.0, 40.0, 45.0):
        i = int(a - 3)
        model_total = math.hypot(whole_lift[i], whole_drag[i])
        paper_total = math.hypot(evidence.interp(hou_lift, a), evidence.interp(hou_drag, a) - fixed_drag)
        rows.append(f"{a:.0f}: {100.0 * (model_total / paper_total - 1.0):+.1f} %")
        worst5 = max(worst5, abs(model_total / paper_total - 1.0))
    b5 = worst5 <= 0.10
    print(f"B5 total force past the stall, model against the paper: {', '.join(rows)} (allowed 10 %): {verdict(b5)}")
    result["B5"] = {"pass": bool(b5), "worst": worst5}

    # B3: the same sail between the tunnel's walls.
    wall_angles = (6.0, 9.0, 12.0, 15.0)
    _, _, open_flows = curve(n, numbers, wall_angles)
    _, _, tunnel_flows = curve(n, numbers, wall_angles, in_tunnel=True)
    paper_tunnel = evidence.load("hou_fig8a_lift_tunnel")["cfd_in_tunnel"]
    ratios = [t.lift_coefficient / o.lift_coefficient for t, o in zip(tunnel_flows, open_flows)]
    paper_ratios = [evidence.interp(paper_tunnel, a) / evidence.interp(hou_lift, a) for a in wall_angles]
    b3 = all(abs(r - 1.10) <= 0.03 for r in ratios)
    print("B3 walls, lift in the tunnel over open air at 6, 9, 12, 15 deg: model "
          + " ".join(f"{r:.3f}" for r in ratios) + "; the paper's CFD " + " ".join(f"{r:.3f}" for r in paper_ratios)
          + f" (1.10 +- 0.03): {verdict(b3)}")
    result["B3"] = {"pass": bool(b3), "ratios": ratios, "paper": paper_ratios}

    # B4: the rigid model raked further back, in the tunnel as measured.
    mok_lift = evidence.load("mok2023_fig10a_lift_by_rigback")
    mok_roll = evidence.load("mok2023_fig10d_roll_by_rigback")
    sweep_angles = np.arange(0.0, 41.0, 1.0)
    by_rake = {}
    for rake in (6.5, 16.5, 26.5):
        _, _, rake_flows = curve(n, numbers, sweep_angles, rig_back_deg=rake, in_tunnel=True)
        by_rake[rake] = (np.array([f.lift_coefficient for f in rake_flows]),
                         np.array([math.hypot(f.moment[0], f.moment[1]) for f in rake_flows]))
    lift_ok = True
    parts = []
    for a, target in ((6.0, 0.83), (10.0, 0.86), (15.0, 0.91)):
        ratio = by_rake[26.5][0][int(a)] / by_rake[16.5][0][int(a)]
        measured = evidence.interp(mok_lift["rigback_26_5"], a) / evidence.interp(mok_lift["rigback_16_5"], a)
        parts.append(f"{a:.0f} deg {ratio:.3f} (measured {measured:.3f})")
        lift_ok = lift_ok and abs(ratio - target) <= 0.03
    # The rolling moment's FIRST peak (at the stall, below 30 degrees; far past the stall it climbs again).
    first = sweep_angles <= 30.0
    roll_change = by_rake[26.5][1][first].max() / by_rake[6.5][1][first].max() - 1.0
    measured_roll = (evidence.peak([p for p in mok_roll["rigback_26_5"] if p[0] <= 30.0])[1]
                     / evidence.peak([p for p in mok_roll["rigback_6_5"] if p[0] <= 30.0])[1] - 1.0)
    roll_ok = abs(100.0 * roll_change + 23.0) <= 5.0
    b4 = lift_ok and roll_ok
    print("B4 rig-back, lift at 26.5 over 16.5: " + ", ".join(parts) + f" (+- 0.03): {verdict(lift_ok)}")
    print(f"   rolling moment's peak from 6.5 to 26.5: model {100.0 * roll_change:+.1f} %, measured {100.0 * measured_roll:+.1f} % "
          f"(-23 +- 5): {verdict(roll_ok)}")
    # Not a target, shown for the picture: the more upright rig.
    upright = [by_rake[6.5][0][int(a)] / by_rake[16.5][0][int(a)] for a in (6.0, 10.0, 15.0)]
    measured_upright = [evidence.interp(mok_lift["rigback_6_5"], a) / evidence.interp(mok_lift["rigback_16_5"], a) for a in (6.0, 10.0, 15.0)]
    print("   (not a target) lift at 6.5 over 16.5 at 6, 10, 15 deg: model " + " ".join(f"{r:.3f}" for r in upright)
          + "; measured " + " ".join(f"{r:.3f}" for r in measured_upright))
    result["B4"] = {"pass": bool(b4), "roll_change": roll_change}
    return result


def main() -> None:
    counts = [int(a) for a in sys.argv[1:]] or [S.DEFAULT_STRIPS]
    results = [check(n) for n in counts]
    print("\nStrips: B1 B2 B3 B4 B5")
    for r in results:
        print(f"  {r['strips']:3d}: " + " ".join(verdict(r[b]["pass"]) for b in ("B1", "B2", "B3", "B4", "B5")))
    sys.exit(0 if all(r[b]["pass"] for r in results for b in ("B1", "B2", "B3", "B4")) else 1)


if __name__ == "__main__":
    main()
