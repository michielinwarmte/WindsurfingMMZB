"""The tunnel's own twist law beside the spring of twist.py: a study, not a setting (12 December 2026).

    python -I Documentation/reports/sail_strips/model/twist_law_look.py

twist.py opens the top against a hardening spring; its twist misses the tunnel's by 2.2 degrees
(check A3). spring_look.py found the tunnel's twist on one line,

    opening of the top batten = (angle of attack - a0) / (1 + P / pressure),

what a plain spring gives when the wind's opening moment dies as the top lines up with the wind.
This script asks what the strip sail would be with that law in the spring's place:

1. the law's two numbers, fitted to the tunnel's twist at 4 and 8 m/s, read at 6 m/s (held out);
2. the strip model with that opening (the straight-line shape of twist.py), against the tunnel's
   lift (A1, A2) and force height (A4);
3. the same with a SOFT TOP: a strip high in the sail loses part of its belly while it carries
   little (the luff of a soft sail gives when the section is not loaded; the rigid model, whose
   section curves the strips use, cannot). The strip's zero-lift angle rises by
       soft_deg x shape x (1 - lift coefficient / full_lift), never below nothing,
   shape being the twist's own (nothing at the clew, where the boom and the cambers hold the
   cloth; all of it at the top batten). Two numbers, scanned on 4 and 8 m/s;
4. video 07 (check A5) with the law carried to the video's three conditions.

What it found is in PLAN.md's log (12 December 2026): the law follows the tunnel's twist to 0.44
degrees (0.17 held out) and passes the video at the middle of its conditions with less room (2.2
of 2.4 degrees); with the measured twist the force's height fails (0.11 m) unless the top is soft
(0.07 to 0.08). Not built into the game: a decision for Max.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
import sections as S  # noqa: E402
import twist as T  # noqa: E402


def law_opening_deg(aoa_deg: float, speed: float, pressure_scale: float, nothing_at_deg: float) -> float:
    """The top batten's opening by the tunnel's law (degrees)."""
    pressure = 0.5 * T.RHO * speed ** 2
    return max(aoa_deg - nothing_at_deg, 0.0) / (1.0 + pressure_scale / pressure)


def fit_law(points: list[dict]) -> tuple[float, float]:
    """The law's two numbers by least squares on the twist at 4 and 8 m/s (a plain grid)."""
    best = None
    for pressure_scale in np.arange(6.0, 25.01, 0.25):
        for nothing_at in np.arange(-1.0, 2.01, 0.1):
            miss = [law_opening_deg(p["aoa"], p["speed"], pressure_scale, nothing_at) + T.RIGGED_TWIST_DEG - p["twist"]
                    for p in points if p["speed"] != 6.0 and p["twist"] is not None]
            cost = float(np.sum(np.square(miss)))
            if best is None or cost < best[0]:
                best = (cost, float(pressure_scale), float(nothing_at))
    return best[1], best[2]


class SoftTop(T.TwistedSections):
    """Twisted sections whose zero-lift angle is raised by `soft` (radians per strip)."""

    def __init__(self, numbers: dict, sail, rig_back_deg: float, twist: np.ndarray, soft: np.ndarray):
        super().__init__(numbers, sail, rig_back_deg, twist)
        self.short = self.short + soft


def strip_lift_coefficients(line, flow) -> np.ndarray:
    """Each strip's force over (the solver's pressure x the strip's area): how loaded it is."""
    sail = line.sail
    pressure = 0.5 * line.rho * line.speed_ref ** 2
    area = sail.chord * sail.luff / len(sail.eta)
    square = np.einsum("ij,ij->i", flow.strip_force, sail.normal)
    return square / (pressure * area)


def solve_point(line, numbers: dict, top_deg: float, soft_deg: float, full_lift: float):
    """The strip model at one tunnel point with the top opened top_deg, and (soft_deg > 0) a top
    that loses belly while it carries less than full_lift."""
    sail = line.sail
    shape = T.twist_shape(sail.eta, T.TWIST_POWER, T.ETA_BOOM)
    twist = math.radians(top_deg) * shape
    if soft_deg <= 0.0:
        model = T.TwistedSections(numbers, sail, T.ZHANG_RIG_BACK_DEG, twist).at(line)
        return line.solve(model.lift, model.drag, coupled=True, section_plate=model.plate_parts)
    share = np.zeros(len(sail.eta))      # how much of its belly each strip has (0 to 1)
    flow = None
    for _ in range(40):
        soft = math.radians(soft_deg) * shape * (1.0 - share)
        model = SoftTop(numbers, sail, T.ZHANG_RIG_BACK_DEG, twist, soft).at(line)
        flow = line.solve(model.lift, model.drag, start=None if flow is None else flow.gamma, coupled=True, section_plate=model.plate_parts)
        new_share = np.clip(strip_lift_coefficients(line, flow) / full_lift, 0.0, 1.0)
        if float(np.max(np.abs(new_share - share))) < 1e-4:
            break
        share = 0.5 * share + 0.5 * new_share
    return flow


def run(points: list[dict], numbers: dict, lines: dict, opening, soft_deg: float = 0.0, full_lift: float = 1.0) -> list[dict]:
    out = []
    for p in points:
        top = opening(p)
        flow = solve_point(lines[(p["speed"], p["aoa"])], numbers, top, soft_deg, full_lift)
        out.append({**p, "model": {"lift": flow.lift_coefficient, "zr": flow.roll_moment_height(), "twist_deg": top + T.RIGGED_TWIST_DEG}})
    return out


def marks(results: list[dict]) -> str:
    band = [r for r in results if 5.0 <= r["aoa"] <= 17.0]
    twists = [(r["speed"], r["model"]["twist_deg"] - r["twist"]) for r in results if r["twist"] is not None]
    a1 = T.rms(r["model"]["lift"] - r["lift"] for r in band if r["speed"] != 6.0)
    a2 = T.rms(r["model"]["lift"] - r["lift"] for r in band if r["speed"] == 6.0)
    a3 = max(abs(d) for u, d in twists if u != 6.0)
    a3_held = max(abs(d) for u, d in twists if u == 6.0)
    a4 = max(abs(r["model"]["zr"] - r["zr"]) for r in band)
    small = [r for r in results if r["aoa"] < 3.0]
    low_lift = max(abs(r["model"]["lift"] - r["lift"]) for r in small)
    low_height = max(abs(r["model"]["zr"] - r["zr"]) for r in small)
    return (f"A1 {a1:.3f} (0.04)  A2 held out {a2:.3f} (0.05)  A3 {a3:.2f} / {a3_held:.2f} held out (1 deg)  A4 {a4:.3f} m (0.08)"
            f"  | at 1 to 1.5 deg, outside every band: lift off by {low_lift:.3f}, height by {low_height:.2f} m")


def main() -> None:
    numbers = S.load_numbers(T.NUMBERS_FROM)
    points = sorted(T.zhang_points(), key=lambda p: (p["speed"], p["aoa"]))
    lines = {(p["speed"], p["aoa"]): T.tunnel_lines([p["aoa"]], T.ZHANG_RIG_BACK_DEG, 0.0)[0] for p in points}

    pressure_scale, nothing_at = fit_law(points)
    print(f"1. The tunnel's law fitted to the twist at 4 and 8 m/s: P = {pressure_scale:.2f} Pa, nothing at {nothing_at:+.1f} deg")
    law = lambda p: law_opening_deg(p["aoa"], p["speed"], pressure_scale, nothing_at)  # noqa: E731

    print("2. The strip model with the law's opening, the straight-line shape:")
    plain = run(points, numbers, lines, law)
    T.print_points(plain)
    print("   " + marks(plain))

    print("3. The same with a soft top (soft_deg, full_lift), scanned on 4 and 8 m/s; 6 m/s is in A2 and the held-out part of A3 only:")
    best = None
    for soft_deg in (1.0, 2.0, 3.0, 4.0):
        for full_lift in (0.3, 0.5, 0.8):
            results = run(points, numbers, lines, law, soft_deg, full_lift)
            fitted = [r for r in results if r["speed"] != 6.0]
            cost = float(np.mean(np.square(T.misses(fitted))))
            print(f"   {soft_deg:.0f} deg, {full_lift:.1f}: mean squared miss over the pass marks {cost:.3f} | " + marks(results))
            if best is None or cost < best[0]:
                best = (cost, soft_deg, full_lift, results)
    print(f"   the best of these: {best[1]:.0f} deg, {best[2]:.1f}")
    T.print_points(best[3])

    print("4. Video 07 (A5), the law carried to the video's conditions (top_end.py's three cases: pressure at mid sail, angle of attack at the boom):")
    top_share = (T.ETA_TOP - T.ETA_BOOM) / (1.0 - T.ETA_BOOM)
    for label, pressure, aoa in (("15 kt", 124.0, 12.9), ("17.5 kt", 162.0, 15.0), ("20 kt", 211.0, 16.3)):
        top = max(aoa - nothing_at, 0.0) / (1.0 + pressure_scale / pressure)
        seen = top * (0.57 - 0.07) / top_share
        print(f"   {label}: the top batten opens {top:.1f} deg (the angle of attack is {aoa}); from the video's lowest point to its highest {seen:.1f} deg "
              f"(the video: 9.4, doubt 2.4): {'within' if abs(seen - 9.4) <= 2.4 else 'outside'}")


if __name__ == "__main__":
    main()
