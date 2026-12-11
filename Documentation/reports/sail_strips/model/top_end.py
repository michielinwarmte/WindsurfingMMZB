"""The top end of the twist, looked at again after STOP F2 (PLAN.md section 11, 11 December 2026).

Two questions the tunnel cannot answer alone, because it stops at 8 m/s:

1. video: what does video 07 say, read where it was measured? The video (a 7.4 on a close reach
   in 15 to 20 knots, filmed from straight ahead) gives the sail's angle off the board's
   centreline at SIX heights between the boom and 57 % of the way to the head
   (tools/video/sail_flex.py). The "16 to 26 degrees at the head" of check A5 is those six points
   carried on in a straight line over the upper 43 % of the sail, where the video has no point.
   Here the model is put in the video's conditions (the game's algorithm, game_model.py, with the
   wind's own change over height, which the tunnel does not have) and compared at the six
   heights themselves.

2. eased: the tunnel's second trim (the outhaul eased), as a test (Max, Q3): the same strips with
   their own spring, a camber shift and an opening with no load, against the tunnel's eased
   points. Not a setting in the game.

Run: python -I Documentation/reports/sail_strips/model/top_end.py video [twist file ...]
     python -I Documentation/reports/sail_strips/model/top_end.py eased [twist file]
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[3]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))
sys.path.insert(0, str(REPO / "tools" / "video"))
import game_model as G  # noqa: E402
import sections as S  # noqa: E402
import twist as T  # noqa: E402

RHO = 1.225
KNOT = 0.5144

# The video's sail and what its reader assumed (tools/video/sail_flex.py, reality_cases.json:
# "video 07 (front view, 15-20 kn, 72 + 7.4, a close reach)").
VIDEO_AREA = 7.4
VIDEO_SHEET_DEG = 15.0           # the sail's angle off the centreline just above the boom (measured)
VIDEO_BAND = 0.25                # the reader's own doubt: 16 to 26 about 20 at the head, so a quarter either way

# The wind over the water, as the game has it (WindConfig: speed x (height / 10 m) ^ 0.11).
SHEAR_EXPONENT = 0.11
MID_SAIL_HEIGHT = 2.5            # where "15 to 20 knots" is taken to be measured (m above the water)
DECK_ABOVE_WATER = 0.15          # a planing board's deck at the mast foot (m)
RIG_BACK_DEG = 18.0              # the rake in the sail's plane while planing (the tunnel's and the game's)
# The video's heights are shares of the luff ABOVE the boom: the boom holds the leech at the
# clew, T.ETA_BOOM of the strips' length from the tack.
CLEW_ETA = T.ETA_BOOM


def video_points() -> list[tuple[float, float]]:
    """(share of the luff above the boom, the sail's angle off the centreline in degrees), six
    batten ends, lowest first. Read from the frame by sail_flex.py; not copied by hand."""
    import sail_flex
    rows, _, _ = sail_flex.real_twist()
    return sorted((r[1], r[4]) for r in rows)


def video_sail(numbers: dict, spring: dict, n: int = 12) -> G.GameSail:
    """The game's strip sail at the video's size: the same shape scaled to 7.4 m2, the spring
    scaled with the area (SailStrips.build() does the same; a guess, PLAN.md section 4)."""
    scale = math.sqrt(VIDEO_AREA / T.SAIL_AREA)
    scaled = dict(spring, stiffness=spring["stiffness"] * VIDEO_AREA / T.SAIL_AREA)
    return G.GameSail(numbers, scaled, n, axis_length=T.SAIL_LUFF * scale, area=VIDEO_AREA,
                      foot_to_tack=T.SAIL_BASE_TO_TACK * scale)


def settle_in_wind(game: G.GameSail, speed: np.ndarray, awa_deg: np.ndarray, sheet_deg: float,
                   rig_back_deg: float = RIG_BACK_DEG, rounds: int = 400) -> dict:
    """The game's sail in a steady wind that differs per strip (speed in m/s, the apparent wind's
    angle off the centreline in degrees), the boom sheet_deg off the centreline: game_model's
    steady() with each strip's own wind."""
    alpha = np.radians(awa_deg - sheet_deg)
    rake = math.radians(rig_back_deg)
    along_mast = math.sin(rake) * np.cos(alpha)
    v_perp = speed * np.sqrt(1.0 - along_mast ** 2)
    angle_geo = np.arctan2(np.sin(alpha), math.cos(rake) * np.cos(alpha))
    tan_sweep = along_mast / np.sqrt(1.0 - along_mast ** 2)
    game.reset()
    for _ in range(rounds):
        out = game.call(v_perp, angle_geo, tan_sweep, RHO, 0.15, 0.15)
    return {"top": game.top, "attached": game.attached.copy(), "angle": out["angle"], "moment": out["moment"]}


def strip_heights(game: G.GameSail, rig_back_deg: float = RIG_BACK_DEG) -> np.ndarray:
    """Each strip's height above the water (m)."""
    return DECK_ABOVE_WATER + (game.foot_to_tack + game.eta * game.axis_length) * math.cos(math.radians(rig_back_deg))


def apparent_wind(heights: np.ndarray, wind_kt: float, twa_deg: float, board_ms: float, gradient: bool) -> tuple[np.ndarray, np.ndarray]:
    """The apparent wind's speed (m/s) and angle off the bow (degrees) at each height."""
    true = np.full(len(heights), wind_kt * KNOT)
    if gradient:
        true = true * (heights / MID_SAIL_HEIGHT) ** SHEAR_EXPONENT
    twa = math.radians(twa_deg)
    ahead = true * math.cos(twa) + board_ms
    across = true * math.sin(twa)
    return np.hypot(ahead, across), np.degrees(np.arctan2(across, ahead))


def twist_at(game: G.GameSail, top: float, share_above_boom: float) -> float:
    """The model's opening (degrees) at a share of the luff above the boom."""
    eta = CLEW_ETA + share_above_boom * (1.0 - CLEW_ETA)
    return math.degrees(top) * float(T.twist_shape(np.array([eta]), game.spring["power"], game.spring.get("start", T.ETA_BOOM))[0])


def video(files: list[str]) -> None:
    points = video_points()
    lowest = points[0]
    seen = [(f, beta - lowest[1]) for f, beta in points]
    slope = float(np.polyfit([f for f, _ in points], [b for _, b in points], 1)[0])
    print("Video 07, the sail's angle off the centreline by height (tools/video/sail_flex.py):")
    print("  share of the luff above the boom: " + "  ".join(f"{f:5.2f}" for f, _ in points))
    print("  angle (deg):                      " + "  ".join(f"{b:5.1f}" for _, b in points))
    print(f"  A straight line through the six: {slope:.1f} deg per whole luff above the boom; opening from the lowest point to the highest: {seen[-1][1]:.1f} deg.")
    print(f"  The reader's doubt is about a quarter either way (the outline and the scale varied).")
    # The video's conditions: 15 to 20 knots, a close reach, planing. The board's speed is not
    # known (filmed from ahead); three plausible sets, light to strong.
    cases = [("15 kt, 60 deg off the wind, 17 kt of board speed", 15.0, 60.0, 17.0 * KNOT),
             ("17.5 kt, 65 deg, 20 kt", 17.5, 65.0, 20.0 * KNOT),
             ("20 kt, 70 deg, 24 kt", 20.0, 70.0, 24.0 * KNOT)]
    for name in files:
        record = json.loads((HERE / name).read_text(encoding="utf-8"))
        numbers = S.load_numbers(record.get("numbers_from", record["strips"]))
        game = video_sail(numbers, record["spring"])
        heights = strip_heights(game)
        spring = record["spring"]
        print(f"\n{name}: stiffness {spring['stiffness']:.1f}, hardening {spring['hardening']:.2f}, power {spring['power']:.2f}, start {spring.get('start', T.ETA_BOOM):.2f}")
        print("  conditions | pressure at mid sail (Pa) | angle of attack at the boom (deg) | opening above the lowest point at the five higher points, model (video) | worst miss | head against the boom (deg)")
        for label, wind_kt, twa, board in cases:
            for gradient in (True, False):
                speed, awa = apparent_wind(heights, wind_kt, twa, board, gradient)
                r = settle_in_wind(game, speed, awa, VIDEO_SHEET_DEG)
                mid = int(np.argmin(np.abs(heights - MID_SAIL_HEIGHT)))
                base = twist_at(game, r["top"], lowest[0])
                model = [twist_at(game, r["top"], f) - base for f, _ in seen[1:]]
                miss = max(abs(m - s) for m, (_, s) in zip(model, seen[1:]))
                head = twist_at(game, r["top"], 1.0)
                text = "  ".join(f"{m:4.1f} ({s:4.1f})" for m, (_, s) in zip(model, seen[1:]))
                print(f"  {label:48s} {'wind rising with height' if gradient else 'even wind':24s} | {0.5 * RHO * speed[mid] ** 2:5.0f} | {awa[mid] - VIDEO_SHEET_DEG:5.1f} | {text} | {miss:4.1f} | {head:5.1f}  (top batten {math.degrees(r['top']):.1f}; attached share at the head {r['attached'][-1]:.2f})")


# ---------------------------------------------------------------------------------------------
# The eased trim, as a test (Max, Q3).

EASED_TOP_ANGLE = 21.0           # lift and height are compared from 5 degrees to here (the eased sail peaks at 20)


def eased_misses(results: list[dict]) -> np.ndarray:
    out = []
    for r in results:
        m = r["model"]
        if 5.0 <= r["aoa"] <= EASED_TOP_ANGLE:
            out.append((m["lift"] - r["lift"]) / T.LIFT_MARK)
            out.append((m["zr"] - r["zr"]) / T.HEIGHT_MARK)
        if r["twist"] is not None:
            out.append((m["twist_deg"] - r["twist"]) / T.TWIST_MARK)
    return np.array(out)


def eased_report(label: str, results: list[dict]) -> None:
    print(f"\n{label}")
    T.print_points(results)
    band = [r for r in results if 5.0 <= r["aoa"] <= EASED_TOP_ANGLE]
    for name, rows in (("4 and 8 m/s (fitted)", [r for r in band if r["speed"] != 6.0]), ("6 m/s (held out)", [r for r in band if r["speed"] == 6.0])):
        twists = [abs(r["model"]["twist_deg"] - r["twist"]) for r in results if r["twist"] is not None and (r["speed"] == 6.0) == ("held" in name)]
        print(f"  {name}: lift RMS {T.rms(r['model']['lift'] - r['lift'] for r in rows):.3f}, force height worst {max(abs(r['model']['zr'] - r['zr']) for r in rows):.3f} m, "
              f"twist worst {max(twists):.2f} deg over {len(twists)} points")


def eased(name: str) -> None:
    """The tunnel's eased-outhaul points with (a) the outhaul-on spring unchanged, (b) only an
    opening with no load added, (c) the spring's stiffness and hardening free as well. Fitted to
    4 and 8 m/s; 6 m/s is held out (its three twist points too: at 8 m/s the paper has none)."""
    record = json.loads((HERE / name).read_text(encoding="utf-8"))
    numbers = S.load_numbers(record.get("numbers_from", record["strips"]))
    on = record["spring"]
    seal, rig_back = record["deck_seal"], record["rig_back_deg"]
    points = T.zhang_points("eased")
    fitted = [p for p in points if p["speed"] != 6.0]

    def run(spring: dict, rows: list[dict]) -> list[dict]:
        return T.run_points(rows, numbers, rig_back, seal, spring)

    def search(start: np.ndarray, step: np.ndarray, make) -> tuple[dict, float]:
        def cost(x: np.ndarray) -> float:
            spring = make(x)
            if spring is None:
                return 1e9
            r = eased_misses(run(spring, fitted))
            return float(r @ r) / len(r)
        x, value = start.copy(), cost(start)
        while np.max(step / np.maximum(np.abs(start), 1.0)) > 0.01:
            found = False
            for k in range(len(x)):
                for sign in (1.0, -1.0):
                    trial = x.copy(); trial[k] += sign * step[k]
                    trial_value = cost(trial)
                    if trial_value < value - 1e-9:
                        x, value, found = trial, trial_value, True
                        break
            if not found:
                step = step * 0.5
        return make(x), value

    print(f"The eased trim against {name} (outhaul on: stiffness {on['stiffness']:.1f}, hardening {on['hardening']:.2f}; the twist's shape power {on['power']:.2f} from {on.get('start', T.ETA_BOOM):.2f}).")
    eased_report("(a) The outhaul-on spring, nothing changed:", run(on, points))

    rest_only, value = search(np.array([4.0]), np.array([2.0]),
                              lambda x: dict(on, rest_deg=float(x[0])) if 0.0 <= x[0] <= 20.0 else None)
    eased_report(f"(b) Only an opening with no load: {rest_only['rest_deg']:.1f} deg at the top batten (mean squared miss over the pass marks {value:.2f}):", run(rest_only, points))

    free, value = search(np.array([math.log(on["stiffness"]), on["hardening"], rest_only["rest_deg"]]), np.array([0.3, 0.2, 1.5]),
                         lambda x: dict(on, stiffness=math.exp(x[0]), hardening=float(x[1]), rest_deg=float(x[2])) if (1.0 <= x[1] <= 4.0 and 0.0 <= x[2] <= 20.0) else None)
    eased_report(f"(c) Its own spring: stiffness {free['stiffness']:.1f}, hardening {free['hardening']:.2f}, opening with no load {free['rest_deg']:.1f} deg (mean squared miss {value:.2f}):", run(free, points))


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else "video"
    if command == "video":
        video(sys.argv[2:] or ["twist_model.json"])
    elif command == "eased":
        eased(sys.argv[2] if len(sys.argv) > 2 else "twist_model.json")
    else:
        raise SystemExit("video or eased")
