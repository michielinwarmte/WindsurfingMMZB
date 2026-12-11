"""What spring do the tunnel's twist points ask for? A look, not a fit (S5, 11 December 2026).

    python -I Documentation/reports/sail_strips/model/spring_look.py [shape ...]

twist.py finds the top's opening by balancing a spring against the wind's opening moment. Here the
question is asked the other way round, so that the spring's law does not have to be guessed first:
the opening the tunnel MEASURED is put into the strip model at each point, and the model says what
opening moment the wind then has. If the model's wind side and the twist's shape are right, those
moments against those openings are the spring: one curve, whatever the wind and the angle.

Two things are printed.

1. The measurement alone (no model): at each wind the top's opening goes in proportion to the angle
   of attack, and the share falls on one line, share = 1 / (1 + P / pressure). That is what a PLAIN
   spring gives when the wind's opening moment falls to nothing as the top lines up with the wind
   (Zhang et al. 2025, section 3: "the less constrained top of the sail tends to align with the wind
   direction"; their Fig. 6 draws that line as the limit).

2. The model's opening moment with the measured opening put in, for each twist shape asked for, and
   how well ONE plain spring then gives the measured openings back. Shapes:
       power,<p>,<start>   ((height - start) / (top batten - start)) ^ p   (the game's: power,1,0.31)
       knee,<knee>,<start> a straight line from the start to the knee, level above it

What it shows (the plan's log, 11 December 2026): with the game's shape the same opening of 7 degrees
needs 8.9 N m at 4 m/s, 14 at 6 m/s and about 20 at 8 m/s: no spring that depends on the opening alone
can do that, whether it stiffens or not, and no shape tried here mends it (every one leaves 2.7 to
3.0 degrees). Part 3 says why: the strip model's opening moment falls too slowly as the top opens
(about half, 0.55, of what the same change of the whole sail's angle does; the measurement's line
asks for 1.0), and it does not vanish at a small angle as the measured twist does (the rigid model's bellied
sections still carry at 1 degree; the soft sail's top does not). This is the miss behind check A3.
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


def points() -> list[dict]:
    return sorted([p for p in T.zhang_points() if p["twist"] is not None], key=lambda p: (p["speed"], p["aoa"]))


def measurement_alone(pts: list[dict]) -> None:
    print("1. The measurement alone: the top's opening (the measured twist less the rigged sail's own, "
          f"{T.RIGGED_TWIST_DEG:+.0f} deg) against the angle of attack")
    shares = []
    for speed in (4.0, 6.0, 8.0):
        row = [(p["aoa"], p["twist"] - T.RIGGED_TWIST_DEG) for p in pts if p["speed"] == speed and p["aoa"] > 3.0]
        angles, openings = np.array(row).T
        slope, cut = np.polyfit(angles, openings, 1)
        pressure = 0.5 * T.RHO * speed ** 2
        shares.append((pressure, slope))
        print(f"   {speed:.0f} m/s ({pressure:4.1f} Pa): " + "  ".join(f"{o:.2f} at {a:.1f}" for a, o in row)
              + f"   -> {slope:.3f} deg per deg, nothing at {-cut / slope:+.1f} deg")
    # share = 1 / (1 + P / pressure): 1 / share is a straight line in 1 / pressure through 1.
    spring = float(np.mean([(1.0 / k - 1.0) * q for q, k in shares]))
    print(f"   one line: share = 1 / (1 + P / pressure) with P = {spring:.1f} Pa gives "
          + ", ".join(f"{1.0 / (1.0 + spring / q):.3f} (measured {k:.3f})" for q, k in shares)
          + f"; at the game's 88 and 245 Pa: {1.0 / (1.0 + spring / 88.0):.2f} and {1.0 / (1.0 + spring / 245.0):.2f}")


def shape_of(eta: np.ndarray, kind: str, a: float, start: float) -> np.ndarray:
    if kind == "power":
        return np.clip((eta - start) / (T.ETA_TOP - start), 0.0, None) ** a
    if kind == "knee":
        return np.clip((eta - start) / (a - start), 0.0, 1.0)
    raise ValueError(kind)


def with_the_measured_twist(pts: list[dict], kind: str, a: float, start: float, numbers: dict, lines: dict) -> None:
    rows = []
    for p in pts:
        line = lines[(p["speed"], p["aoa"])]
        sail = line.sail
        shape = shape_of(sail.eta, kind, a, start)
        top = math.radians(p["twist"] - T.RIGGED_TWIST_DEG)
        model = T.TwistedSections(numbers, sail, T.ZHANG_RIG_BACK_DEG, top * shape).at(line)
        flow = line.solve(model.lift, model.drag, coupled=True, section_plate=model.plate_parts)
        moment = T.opening_moment(line, model, flow, shape) * (p["speed"] / line.speed_ref) ** 2
        rows.append((p["speed"], p["aoa"], math.degrees(top), moment, flow.lift_coefficient - p["lift"], flow.roll_moment_height() - p["zr"]))
    r = np.array(rows)
    judged = r[:, 1] > 3.0
    per_degree = float(np.sum(r[judged, 3] * r[judged, 2]) / np.sum(r[judged, 2] ** 2))
    back = r[:, 3] / per_degree
    miss = back - r[:, 2]
    band = (r[:, 1] >= 5.0) & (r[:, 1] <= 17.0)
    print(f"   {kind} {a:g} from {start:g}: one plain spring ({math.degrees(per_degree):.0f} N m/rad) misses the measured opening by "
          f"{np.max(np.abs(miss[judged])):.2f} deg at worst (rms {np.sqrt(np.mean(miss[judged] ** 2)):.2f}); "
          f"with the measured twist in, lift rms {np.sqrt(np.mean(r[band, 4] ** 2)):.3f}, height worst {np.max(np.abs(r[band, 5])):.3f} m")
    print("      wind/angle: opening measured, the model's opening moment (N m): "
          + "  ".join(f"{u:.0f}/{angle:.1f}: {t:.2f}, {m:.1f}" for u, angle, t, m, _, _ in rows))


def how_the_moment_falls(numbers: dict) -> None:
    """The model's opening moment over the pressure on a small grid (angle 10 and 14 degrees, top
    open 5 and 9), with the game's shape: its rise per degree of the whole sail's angle, its fall
    per degree the top opens, and the angle at which it is nothing on the untwisted sail."""
    angles, tops = (10.0, 14.0), (5.0, 9.0)
    grid = np.zeros((2, 2))
    for i, (aoa, line) in enumerate(zip(angles, T.tunnel_lines(list(angles), T.ZHANG_RIG_BACK_DEG, 0.0))):
        sail = line.sail
        shape = T.twist_shape(sail.eta, T.TWIST_POWER, T.ETA_BOOM)
        for j, top in enumerate(tops):
            model = T.TwistedSections(numbers, sail, T.ZHANG_RIG_BACK_DEG, math.radians(top) * shape).at(line)
            flow = line.solve(model.lift, model.drag, coupled=True, section_plate=model.plate_parts)
            grid[i, j] = T.opening_moment(line, model, flow, shape) / (0.5 * line.rho * line.speed_ref ** 2)
    rise = float(np.mean(grid[1] - grid[0])) / (angles[1] - angles[0])
    fall = float(np.mean(grid[:, 0] - grid[:, 1])) / (tops[1] - tops[0])
    nothing_at = angles[0] - (grid[0, 0] + fall * tops[0]) / rise
    print(f"3. The model's opening moment over the pressure (m3): +{rise:.4f} per degree of the sail's angle, -{fall:.4f} per degree the top opens: "
          f"it falls {fall / rise:.2f} as fast as it rises (the measurement's line asks for 1.0), and on the untwisted sail it is nothing at {nothing_at:+.1f} deg "
          "(the measured twist: at about +0.3 to +1.3)")


def main() -> None:
    pts = points()
    measurement_alone(pts)
    numbers = S.load_numbers(T.NUMBERS_FROM)
    lines = {(p["speed"], p["aoa"]): T.tunnel_lines([p["aoa"]], T.ZHANG_RIG_BACK_DEG, 0.0)[0] for p in pts}
    print("2. The strip model's opening moment with the measured opening put in (camber moment "
          f"{S.CAMBER_MOMENT_SECTION_II:g}), by twist shape")
    for spec in sys.argv[1:] or ["power,1,0.31", "power,0.55,0.43", "knee,0.7,0.31"]:
        kind, a, start = spec.split(",")
        with_the_measured_twist(pts, kind, float(a), float(start), numbers, lines)
    how_the_moment_falls(numbers)


if __name__ == "__main__":
    main()
