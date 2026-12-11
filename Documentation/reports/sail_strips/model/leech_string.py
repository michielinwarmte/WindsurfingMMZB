"""A second twist law, tried beside twist.py's spring (12 December 2026): the leech as a line under
tension that every strip's force pushes sideways.

Why: twist.py balances ONE spring against the wind's moment on an ASSUMED shape (a straight line from
the clew), and its twist misses the tunnel's by 2.2 degrees (check A3). spring_look.py showed why: the
tunnel's top behaves like a plain spring against a moment that dies as the TOP lines up with the wind,
and no spring on the whole upper sail's moment does that. Here the shape is not assumed:

    each strip above the clew is held at the mast (its luff) and at the leech;
    the leech is a line from the clew to the head with a tension T (newtons);
    a strip's force sits at its centre of pull, a share x of the chord behind the luff, so the
    leech carries x of the strip's force square to the chord and the mast the rest;
    a line under tension answers a sideways load with a bend:  T d2(delta)/ds2 = - load per metre;
    the strip's twist is the leech's sideways move over its chord:  twist = delta / chord.

One number, the tension T, in place of the spring's two (stiffness, hardening) and the shape's three
(start, power, top). The clew holds the leech (delta = 0 there). At the head the line either ends free
(the head's cap turns on the mast tip: no sideways force there) or is pinned (delta = 0); both are
tried and the tunnel chooses.

As a strip opens it meets the wind at a smaller angle and its force drops, so at a high pressure the
top stops opening when it has lined up with the wind, whatever the tension: the tunnel's limit.

    python -I Documentation/reports/sail_strips/model/leech_string.py scan     (the tension scanned, both heads)
    python -I Documentation/reports/sail_strips/model/leech_string.py check <tension N> <free|pinned> [tension growth]
    python -I Documentation/reports/sail_strips/model/leech_string.py shape <tension N> <free|pinned>
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
import lifting_line as ll  # noqa: E402
import sections as S  # noqa: E402
import twist as T  # noqa: E402

# What a strip's leech load drops per radian it opens, over (pressure x strip height): a generous
# guess of (lift slope x the pull's place on the chord). Only the path to the balance depends on it
# (a larger number takes smaller steps); the balance itself does not.
STEP_STIFFNESS = 2.5


def leech_load(line: ll.LiftingLine, flow: ll.Flow) -> np.ndarray:
    """The force each strip puts on the leech, square to its chord (N at the solver's wind): its
    attached part at its centre of pull and its stalled part at the plate's centre, as shares of
    the chord behind the luff (the same two places twist.opening_moment uses)."""
    sail = line.sail
    plate_force = flow.extra["plate_force"]
    square_plate = np.einsum("ij,ij->i", plate_force, sail.normal)
    square_attached = np.einsum("ij,ij->i", flow.strip_force - plate_force, sail.normal)
    return flow.extra["centre_attached"] * square_attached + flow.extra["plate_centre"] * square_plate


def string_matrix(sail: ll.Sail, tension: float, head: str) -> tuple[np.ndarray, np.ndarray]:
    """The line's bending as a matrix on the leech's sideways move at the strips above the clew:
    (matrix @ delta) is the sideways force the line puts back on each strip (N). Also returns which
    strips those are."""
    along = sail.eta * sail.luff
    clew = T.ETA_BOOM * sail.luff
    above = np.where(sail.eta > T.ETA_BOOM)[0]
    m = len(above)
    matrix = np.zeros((m, m))
    for row, i in enumerate(above):
        # Below: the next strip down, or the clew itself (which does not move).
        below_gap = along[i] - (along[i - 1] if row > 0 else clew)
        matrix[row, row] += tension / below_gap
        if row > 0:
            matrix[row, row - 1] -= tension / below_gap
        # Above: the next strip up; at the last strip the head, free (no force) or pinned (no move).
        if row < m - 1:
            above_gap = along[above[row + 1]] - along[i]
            matrix[row, row] += tension / above_gap
            matrix[row, row + 1] -= tension / above_gap
        elif head == "pinned":
            matrix[row, row] += tension / (sail.luff - along[i])
    return matrix, above


def settle(line: ll.LiftingLine, numbers: dict, rig_back_deg: float, speed: float, tension: float, head: str,
           growth: float = 0.0, start=None, twist_start: np.ndarray | None = None) -> dict:
    """One point: the twist of every strip where the leech's bend balances the strips' loads.
    growth: the tension's rise with the leech's whole load (T = tension + growth x load), 0 for a
    plain line."""
    sail = line.sail
    pressure_scale = (speed / line.speed_ref) ** 2
    pressure = 0.5 * line.rho * speed ** 2
    strip_height = sail.luff / len(sail.eta)
    twist = np.zeros(len(sail.eta)) if twist_start is None else twist_start.copy()
    gamma = start
    flow = None
    for _ in range(200):
        model = T.TwistedSections(numbers, sail, rig_back_deg, twist).at(line)
        flow = line.solve(model.lift, model.drag, start=gamma, coupled=True, section_plate=model.plate_parts)
        gamma = flow.gamma
        load = leech_load(line, flow) * pressure_scale
        now = tension + growth * float(np.sum(np.clip(load, 0.0, None)))
        matrix, above = string_matrix(sail, now, head)
        delta = twist[above] * sail.chord[above]
        # A step toward the balance that knows the load drops as the strip opens (step_drop per
        # metre of the leech's move): (line + drop) x new = load now + drop x old.
        step_drop = STEP_STIFFNESS * pressure * strip_height / sail.chord[above]
        new_delta = np.linalg.solve(matrix + np.diag(step_drop), load[above] + step_drop * delta)
        new_twist = twist.copy()
        new_twist[above] = new_delta / sail.chord[above]
        change = float(np.max(np.abs(new_twist - twist)))
        twist = twist + 0.7 * (new_twist - twist)
        if change < 2e-6:
            break
    top = float(np.interp(T.ETA_TOP, sail.eta, twist))
    return {"top_deg": math.degrees(top), "twist_deg": math.degrees(top) + T.RIGGED_TWIST_DEG,
            "lift": flow.lift_coefficient, "drag": flow.drag_coefficient, "zr": flow.roll_moment_height(),
            "gamma": flow.gamma, "flow": flow, "top": top, "twist": twist}


_LINES: dict = {}


def run_points(points: list[dict], numbers: dict, tension: float, head: str, growth: float = 0.0,
               deck_seal: float = 0.0) -> list[dict]:
    """The model at every tunnel point; each speed's points in rising angle, each from the one before."""
    out = []
    for speed in sorted({p["speed"] for p in points}):
        row = sorted((p for p in points if p["speed"] == speed), key=lambda p: p["aoa"])
        key = (tuple(p["aoa"] for p in row), deck_seal)
        if key not in _LINES:
            _LINES[key] = T.tunnel_lines([p["aoa"] for p in row], T.ZHANG_RIG_BACK_DEG, deck_seal)
        gamma, twist = None, None
        for p, line in zip(row, _LINES[key]):
            result = settle(line, numbers, T.ZHANG_RIG_BACK_DEG, speed, tension, head, growth, start=gamma, twist_start=twist)
            gamma, twist = result["gamma"], result["twist"]
            out.append({**p, "model": result})
    return out


def marks(results: list[dict]) -> dict:
    """A1 to A4 as twist.check() counts them."""
    band = [r for r in results if 5.0 <= r["aoa"] <= 17.0]
    twists = [(r["speed"], r["model"]["twist_deg"] - r["twist"]) for r in results if r["twist"] is not None]
    return {
        "a1": T.rms(r["model"]["lift"] - r["lift"] for r in band if r["speed"] != 6.0),
        "a2": T.rms(r["model"]["lift"] - r["lift"] for r in band if r["speed"] == 6.0),
        "a3_fit": max(abs(d) for u, d in twists if u != 6.0),
        "a3_held": max((abs(d) for u, d in twists if u == 6.0), default=float("nan")),
        "a4": max(abs(r["model"]["zr"] - r["zr"]) for r in band),
    }


def scan() -> None:
    """The tension scanned for both heads, fitted on 4 and 8 m/s only; 6 m/s is held out and
    printed for the best of each."""
    numbers = S.load_numbers(T.NUMBERS_FROM)
    fitted = [p for p in T.zhang_points() if p["speed"] in (4.0, 8.0)]
    for head in ("free", "pinned"):
        print(f"\nthe head {head}: tension (N) -> mean squared miss over the pass marks at 4 and 8 m/s | A1 lift, A3 twist (fitted), A4 height")
        best = None
        for tension in (20.0, 30.0, 45.0, 65.0, 90.0, 130.0, 180.0, 250.0, 350.0):
            results = run_points(fitted, numbers, tension, head)
            r = T.misses(results)
            k = marks(results)
            value = float(r @ r) / len(r)
            print(f"   {tension:6.0f}: {value:7.3f} | {k['a1']:.3f}, {k['a3_fit']:.2f} deg, {k['a4']:.3f} m")
            if best is None or value < best[0]:
                best = (value, tension)
        print(f"   best of these: {best[1]:.0f} N")


def check(tension: float, head: str, growth: float = 0.0) -> None:
    numbers = S.load_numbers(T.NUMBERS_FROM)
    results = run_points(T.zhang_points(), numbers, tension, head, growth)
    print(f"The leech as a line: tension {tension:g} N, growth {growth:g}, the head {head}")
    T.print_points(results)
    k = marks(results)
    print(f"A1 lift at 4 and 8 m/s (0.04): {k['a1']:.3f}   A2 lift at 6 m/s, held out (0.05): {k['a2']:.3f}   "
          f"A3 twist (1 deg): {k['a3_fit']:.2f} fitted, {k['a3_held']:.2f} held out   A4 height (0.08 m): {k['a4']:.3f}")


def shape(tension: float, head: str, growth: float = 0.0) -> None:
    """The twist by height the line gives, at the tunnel's winds and the game's, 12 degrees."""
    numbers = S.load_numbers(T.NUMBERS_FROM)
    line = T.tunnel_lines([12.0], T.ZHANG_RIG_BACK_DEG, 0.0, open_air=True, sea_below_deck=T.DECK_ABOVE_WATER)[0]
    sail = line.sail
    print("height up the luff (share): " + " ".join(f"{e:5.2f}" for e in sail.eta))
    for speed in (4.0, 8.0, 12.0, 14.6, 16.0, 20.0):
        r = settle(line, numbers, T.ZHANG_RIG_BACK_DEG, speed, tension, head, growth)
        print(f" {speed:4.1f} m/s: twist (deg) " + " ".join(f"{math.degrees(t):5.1f}" for t in r["twist"])
              + f" | lift {r['lift']:.3f}, drag {r['drag']:.3f}, height {r['zr']:.2f} m")


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "scan"
    if what == "scan":
        scan()
    elif what == "check":
        check(float(sys.argv[2]), sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 0.0)
    elif what == "shape":
        shape(float(sys.argv[2]), sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 0.0)
