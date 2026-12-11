"""The twist from the forces (PLAN.md 3.6, step S2): the full-size 8.0 in Zhang et al.'s tunnel,
its upper part opening against a spring until the spring balances the wind's moment on it.

The sail: the traced 8.0 outline scaled to 8.0 m2, the section curves of sections.py (the rigid
quarter-scale model's, by height: an assumption the plan makes), in the S6 tunnel (6 m wide, 6 m
high; the sail 1 m off the middle, so the wall on its suction side is 2 m away), on its board.

The twist: every strip above the boom opens (its leech falls off to leeward) by

    twist_i = top x shape_i,     shape_i = ((eta_i - eta_boom) / (eta_top - eta_boom)) ^ power

where `top` is the opening at the top batten. The shape is a straight line from the clew
(power 1, eta_boom 0.31: where the traced outline's chord is longest). Neither number is fitted
to the tunnel, which only measured the top batten: video 07 shows the opening at six heights
between the boom and 57 % of the way to the head, and they lie on a straight line that starts at
the boom (top_end.py video); and the tunnel's second trim, which no fit used, is matched better
with this shape than with the one a free fit of the shape gave (start 0.43, power 0.55:
twist_model_free_shape.json, kept for the record; FREE_SHAPE=1 fits the shape again).
`top` sits where the spring balances the wind:

    stiffness x top x (top / 5 degrees) ^ (hardening - 1)  =  opening moment
    opening moment = sum over the strips of  shape_i x (force square to the strip) x (its arm from the mast)

The arm is the centre of the pull's distance behind the mast: for the attached part of a
strip's force a quarter of the chord plus its camber moment over its load (sections.py,
camber_moments(): a bellied section's force sits behind the quarter chord, the further the less
it carries); the stalled plate's centre (sections.plate_centre(), 0.31 to 0.5 of the chord) for
the stalled part. The spring
stiffens as it opens (the leech's tension rises as it is pulled open): that is what lets the
load quadruple and the twist only double (RESEARCH.md section 2). `stiffness` is the spring's
moment per radian when the top has opened 5 degrees; `hardening` 1 is a plain spring, 2 a
spring whose moment goes with the twist squared (a slack line pulled tight). The plan's first
form, stiffness x (1 + top / stiffening), cannot harden enough: the tunnel's twists at 4 and 8
m/s need the moment to grow about 3.5 times while the twist grows 1.8 times, more than that
form's limit of 1.8 squared.

A twisted strip meets the wind at (its angle - twist_i), and with the rig raked back it also
loses tan(rake) x d(twist)/d(height) x 3/4 chord (the rake-and-twist term of sections.py, here
with the real twist).

What the tunnel measured, and what is compared:
    angle of attack: the chord of the section 0.67 m above the board (below the boom: no twist)
    twist:  the top batten's chord against that section's = top + RIGGED_TWIST_DEG
            (the loose head hangs 2 degrees closed with no wind; the rigid model's shape was
            captured in still air too, so its section numbers already hold that)
    lift:   the level force square to the wind over q x 8.0 m2
    Zr:     the level moment about the board's top at the mast foot over the level force

Run: python -I Documentation/reports/sail_strips/model/twist.py look     (the rigid sail against the 4 m/s points)
     python -I Documentation/reports/sail_strips/model/twist.py fit      (fits and writes twist_model.json)
     python -I Documentation/reports/sail_strips/model/twist.py check    (A1 to A5 from twist_model.json)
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
import lifting_line as ll  # noqa: E402
import sections as S  # noqa: E402

RHO = 1.225
STRIPS = 12

# The full-size sail: the traced outline scaled to the class's 8.0 m2.
SAIL_AREA = 8.0
SAIL_SCALE = math.sqrt(SAIL_AREA / S.PLANFORM.area)
SAIL_LUFF = S.PLANFORM.length * SAIL_SCALE
SAIL_BASE_TO_TACK = S.PLANFORM.base_to_tack * SAIL_SCALE

# Zhang et al.'s tunnel (section 2 of the paper). The origin is on the board's top at the mast foot.
ZHANG_RIG_BACK_DEG = 18.0
TUNNEL_SIDE = 6.0
WALL_SUCTION_SIDE = 2.0          # "a 2 m distance between the suction side of the sail and the wall"
BOARD_TOP_ABOVE_FLOOR = 0.45     # not given; the board on its carriage, read off Fig. 1 (0.3 to 0.6)

# The twist's shape.
ETA_BOOM = 0.31                  # the clew (the traced outline's longest chord, at 0.315) holds the leech here; nothing twists below it
TWIST_POWER = 1.0                # a straight line up the luff (video 07's six heights; see the header)
ETA_TOP = 0.97                   # the top batten
RIGGED_TWIST_DEG = -2.0          # Zhang Fig. 6: the law's value with no load

SPRING_REFERENCE = math.radians(5.0)

# Which fit's section numbers the strips use: the 12-strip fit's own (Max, F1), or another
# count's (the 24-strip fit's, for the comparison promised at F1): NUMBERS_FROM=24.
NUMBERS_FROM = int(__import__("os").environ.get("NUMBERS_FROM", STRIPS))

# TWIST_FILE=<name>: read and write another file than twist_model.json (a variant tried beside it).
MODEL_FILE = HERE / (__import__("os").environ.get("TWIST_FILE")
                     or ("twist_model.json" if NUMBERS_FROM == STRIPS else f"twist_model_numbers{NUMBERS_FROM}.json"))


# The sea under a sailing board: its surface is a mirror for the sail's flow (no air goes through
# it), this far below the board's top at the mast foot. Measured on the game's own board, which
# rides on its tail when it planes: 0.14 to 0.19 m in the reach check from 12 to 24 kt (0.06 to
# 0.11 m off the plane). Not fitted. 0.10 m would give 6 % more lift over drag than 0.15, 0.25 m
# gives 5 % less (the plan's log, 11 December 2026).
DECK_ABOVE_WATER = 0.15


def tunnel_lines(angles, rig_back_deg: float, deck_seal: float, n: int = STRIPS, open_air: bool = False,
                 sea_below_deck: float | None = None) -> list[ll.LiftingLine]:
    """The full-size sail at each angle of attack, in Zhang's tunnel with the board under it as a
    mirror of strength deck_seal (or in open air over the board alone).
    sea_below_deck (with open_air): the sail on the water, the sea's surface that far under the
    board's top as a full mirror. The trailing legs then run no lower than the deck (leg_floor):
    the wake leaves the sail's foot and leech, which stand on the deck, not under it."""
    lines = []
    for aoa in angles:
        rake = math.radians(rig_back_deg)
        sail = ll.make_sail(
            SAIL_LUFF, SAIL_AREA, S.PLANFORM.chord_shape, n, rake, math.radians(aoa),
            tack_height=SAIL_BASE_TO_TACK * math.cos(rake), joint_below_tack=SAIL_BASE_TO_TACK,
            bend_aft=lambda eta: S.PLANFORM.luff_offset_shape(eta) * SAIL_LUFF,
            leg_floor=0.0 if (deck_seal > 0.0 or sea_below_deck is not None) else None)
        images = []
        if deck_seal > 0.0:
            images += ll.deck_image(0.0, deck_seal)
        if sea_below_deck is not None:
            images += ll.deck_image(-sea_below_deck, 1.0)
        if not open_air:
            images += ll.tunnel_images(-BOARD_TOP_ABOVE_FLOOR, TUNNEL_SIDE - BOARD_TOP_ABOVE_FLOOR,
                                       WALL_SUCTION_SIDE - TUNNEL_SIDE, WALL_SUCTION_SIDE)
        lines.append(ll.LiftingLine(sail, images=images))
    return lines


def twist_shape(eta: np.ndarray, power: float, start: float = ETA_BOOM) -> np.ndarray:
    return np.clip((eta - start) / (ETA_TOP - start), 0.0, None) ** power


class TwistedSections(S.SectionModel):
    """The section curves of a sail whose strips have opened by `twist` (radians per strip)."""

    def __init__(self, numbers: dict, sail: ll.Sail, rig_back_deg: float, twist: np.ndarray):
        super().__init__(numbers, sail, rig_back_deg)
        along = sail.eta * sail.luff
        self.twist = twist
        self.plate_short = twist        # the stalled part: a plate at the geometric angle less its twist
        # What the strip's own angle is short of the untwisted sail's: its twist, and the
        # rake-and-twist term with the twist's rise up the luff. The curves of SectionModel take
        # it off the angle themselves (see `short` there).
        self.short = twist + math.tan(math.radians(rig_back_deg)) * np.gradient(twist, along) * 0.75 * sail.chord


def opening_moment(line: ll.LiftingLine, model: TwistedSections, flow: ll.Flow, shape: np.ndarray) -> float:
    """The wind's moment that opens the sail in the twist's shape (N m)."""
    sail = line.sail
    # Each part of a strip's force square to its chord times its arm from the luff: attached
    # flow's behind the quarter chord by its camber moment, the stalled plate's at the plate's
    # centre (lifting_line._finish, which worked both places out).
    plate_force = flow.extra["plate_force"]
    square_plate = np.einsum("ij,ij->i", plate_force, sail.normal)
    square_attached = np.einsum("ij,ij->i", flow.strip_force - plate_force, sail.normal)
    return float(np.sum(shape * sail.chord * (flow.extra["centre_attached"] * square_attached + flow.extra["plate_centre"] * square_plate)))


def settle(line: ll.LiftingLine, numbers: dict, rig_back_deg: float, speed: float, spring: dict,
           start: np.ndarray | None = None, top_start: float = 0.0) -> dict:
    """One point of the tunnel: the twist where the spring balances the wind, and the forces there.
    spring: stiffness (N m per rad at 5 degrees), hardening, power. The solver's wind is 1 m/s; forces
    scale with the pressure, so the moment is scaled to the real wind here."""
    sail = line.sail
    shape = twist_shape(sail.eta, spring["power"], spring.get("start", ETA_BOOM))
    pressure_scale = (speed / line.speed_ref) ** 2

    # The balance, reached the way the real sail reaches it: from the last point's twist (or
    # none), a part of the way toward the spring's answer to the present moment each round.
    # (A first version halved an interval that started at 45 degrees of twist. Near the stall
    # the strip model has more than one answer, and coming down from a wide-open sail it stayed
    # on the "still attached" one: lift 1.5 at 30 degrees in the open. Coming from below it
    # follows the branch a sail sheeted in from luffing is on.)
    # rest_deg: how far the top stands open with no load at all (nothing for the outhaul-on
    # trim, whose 2 degrees of droop are in RIGGED_TWIST_DEG; the eased trim's test in
    # top_end.py gives it one: a slack leech hangs open). The spring works from there.
    rest = math.radians(spring.get("rest_deg", 0.0))

    def spring_answer(moment: float) -> float:
        if spring["stiffness"] <= 0.0 or moment <= 0.0:
            return rest
        return rest + SPRING_REFERENCE * (moment / (spring["stiffness"] * SPRING_REFERENCE)) ** (1.0 / spring["hardening"])

    def moment_at(top: float, gamma0):
        model = TwistedSections(numbers, sail, rig_back_deg, top * shape).at(line)
        flow = line.solve(model.lift, model.drag, start=gamma0, coupled=True, section_plate=model.plate_parts)
        return opening_moment(line, model, flow, shape) * pressure_scale, flow

    top = top_start
    moment, flow = moment_at(top, start)
    for _ in range(80):
        target = spring_answer(moment)
        if abs(target - top) < 1e-6:
            break
        top = top + 0.3 * (target - top)
        moment, flow = moment_at(top, flow.gamma)
    return {"top_deg": math.degrees(top), "twist_deg": math.degrees(top) + RIGGED_TWIST_DEG,
            "lift": flow.lift_coefficient, "drag": flow.drag_coefficient, "zr": flow.roll_moment_height(),
            "gamma": flow.gamma, "flow": flow, "top": top}


def zhang_points(trim: str = "outhaul_on") -> list[dict]:
    """Every point of the tunnel for one trim: speed, angle, and what was measured there."""
    lift = evidence.load("zhang_fig8a_lift")
    twist = evidence.load("zhang_fig6_twist")
    height = evidence.load("zhang_fig8d_ce_height")
    points = []
    for speed in (4, 6, 8):
        key = f"{trim}_{speed}ms"
        for aoa, cl in lift[key]:
            near = lambda series: next((y for x, y in series.get(key, []) if abs(x - aoa) < 0.6), None)
            points.append({"speed": float(speed), "aoa": aoa, "lift": cl, "twist": near(twist), "zr": near(height)})
    return points


_LINES: dict = {}


def run_points(points: list[dict], numbers: dict, rig_back_deg: float, deck_seal: float, spring: dict) -> list[dict]:
    """The model at every point; each speed's points in rising angle, each started from the one before."""
    out = []
    for speed in sorted({p["speed"] for p in points}):
        row = sorted((p for p in points if p["speed"] == speed), key=lambda p: p["aoa"])
        key = (tuple(p["aoa"] for p in row), rig_back_deg, deck_seal)
        if key not in _LINES:
            _LINES[key] = tunnel_lines([p["aoa"] for p in row], rig_back_deg, deck_seal)
        lines = _LINES[key]
        gamma, top = None, math.radians(spring.get("rest_deg", 0.0))
        for p, line in zip(row, lines):
            result = settle(line, numbers, rig_back_deg, speed, spring, start=gamma, top_start=top)
            gamma, top = result["gamma"], result["top"]
            out.append({**p, "model": result})
    return out


def print_points(results: list[dict]) -> None:
    print("  U   aoa |  lift model / tunnel |  twist model / tunnel |  Zr model / tunnel")
    for r in results:
        m = r["model"]
        twist = f"{m['twist_deg']:+6.2f} / {r['twist']:+6.2f}" if r["twist"] is not None else f"{m['twist_deg']:+6.2f} /    -  "
        print(f"  {r['speed']:.0f}  {r['aoa']:5.1f} |  {m['lift']:.3f} / {r['lift']:.3f}  ({m['lift'] - r['lift']:+.3f}) |  {twist} |  {m['zr']:.3f} / {r['zr']:.3f} ({m['zr'] - r['zr']:+.3f})")


def look() -> None:
    numbers = S.load_numbers(NUMBERS_FROM)
    rigid = {"stiffness": 0.0, "hardening": 1.0, "power": 1.0}
    points = [p for p in zhang_points() if p["speed"] == 4.0]
    print(f"The full-size sail: luff {SAIL_LUFF:.2f} m, mast foot {SAIL_BASE_TO_TACK:.2f} m below the tack, {STRIPS} strips. RIGID, against the 4 m/s points (where the sail twists least).")
    for rig_back in (18.0, 27.1):
        for seal in (0.0, 0.5, 1.0):
            print(f"\nrig-back {rig_back} deg (the line from the mast foot to the head), deck seal {seal}")
            print_points(run_points(points, numbers, rig_back, seal, rigid))


# What a miss is worth in the fit: the plan's pass marks (A1 lift 0.04, A3 twist 1 degree, A4 Zr 0.08 m).
LIFT_MARK, TWIST_MARK, HEIGHT_MARK = 0.04, 1.0, 0.08


def misses(results: list[dict]) -> np.ndarray:
    """Every compared number's miss over its pass mark. Lift and Zr from 5 to 17 degrees (A1,
    A4); the twist at every point (A3)."""
    out = []
    for r in results:
        m = r["model"]
        if 5.0 <= r["aoa"] <= 17.0:
            out.append((m["lift"] - r["lift"]) / LIFT_MARK)
            out.append((m["zr"] - r["zr"]) / HEIGHT_MARK)
        if r["twist"] is not None:
            out.append((m["twist_deg"] - r["twist"]) / TWIST_MARK)
    return np.array(out)


def fit() -> None:
    """The spring (stiffness, hardening) and the deck's seal, fitted to the outhaul-on points at
    4 and 8 m/s. 6 m/s is held out. The twist's shape is held at the straight line from the clew
    (see the header) unless FREE_SHAPE=1 (the fit of 11 December's first rounds)."""
    numbers = S.load_numbers(NUMBERS_FROM)
    points = [p for p in zhang_points() if p["speed"] in (4.0, 8.0)]
    best = None
    for seal in [float(v) for v in __import__("os").environ.get("SEALS", "0,0.25,0.5,0.75,1").split(",")]:
        def cost(x: np.ndarray) -> float:
            spring = {"stiffness": math.exp(x[0]), "hardening": x[1], "power": x[2], "start": x[3]}
            if not (1.0 <= x[1] <= 4.0 and 0.3 <= x[2] <= 4.0 and 0.25 <= x[3] <= 0.7):
                return 1e9
            r = misses(run_points(points, numbers, ZHANG_RIG_BACK_DEG, seal, spring))
            return float(r @ r)

        # Each number in turn a step up and a step down, kept when the miss drops; the steps
        # halve when a round finds nothing (the same slope-free search as sections.py).
        x = np.array([math.log(150.0), 1.5, 1.0, 0.4])
        step = np.array([0.4, 0.3, 0.3, 0.1])
        # The twist's shape is held (TWIST_POWER from ETA_BOOM), or at FIX_POWER=<p>,
        # FIX_START=<eta> when given (other shapes tried beside it); FREE_SHAPE=1 fits it too.
        environment = __import__("os").environ
        if environment.get("FREE_SHAPE") != "1":
            x[2], step[2] = float(environment.get("FIX_POWER", TWIST_POWER)), 0.0
            x[3], step[3] = float(environment.get("FIX_START", ETA_BOOM)), 0.0
        value = cost(x)
        while step[0] > 0.02:
            found = False
            for k in range(4):
                if step[k] == 0.0:
                    continue
                for sign in (1.0, -1.0):
                    trial = x.copy(); trial[k] += sign * step[k]
                    trial_value = cost(trial)
                    if trial_value < value - 1e-9:
                        x, value, found = trial, trial_value, True
                        break
            if not found:
                step = step * 0.5
        spring = {"stiffness": math.exp(x[0]), "hardening": float(x[1]), "power": float(x[2]), "start": float(x[3])}
        print(f"deck seal {seal:.2f}: stiffness {spring['stiffness']:.1f} N m/rad at 5 deg, hardening {spring['hardening']:.2f}, "
              f"power {spring['power']:.2f}, start {spring['start']:.2f}; mean squared miss over the pass marks {value / len(misses(run_points(points, numbers, ZHANG_RIG_BACK_DEG, seal, spring))):.3f}")
        if best is None or value < best[0]:
            best = (value, seal, spring)
    _, seal, spring = best
    MODEL_FILE.write_text(json.dumps({"strips": STRIPS, "numbers_from": NUMBERS_FROM, "rig_back_deg": ZHANG_RIG_BACK_DEG, "deck_seal": seal, "spring": spring,
                                      "fitted_to": "Zhang et al. 2025, outhaul on, 4 and 8 m/s: lift and Zr from 5 to 17 deg, the twist at every point",
                                      "shape": "fitted with the rest (FREE_SHAPE=1)" if __import__("os").environ.get("FREE_SHAPE") == "1"
                                      else "held: a straight line from the clew (video 07's six heights), not fitted"}, indent=1), encoding="utf-8")
    check()


def rms(values) -> float:
    values = np.array(list(values), dtype=float)
    return float(np.sqrt(np.mean(values ** 2))) if len(values) else float("nan")


def check() -> None:
    """A1 to A4 from twist_model.json; 6 m/s was not fitted."""
    record = json.loads(MODEL_FILE.read_text(encoding="utf-8"))
    numbers = S.load_numbers(record.get("numbers_from", record["strips"]))
    results = run_points(zhang_points(), numbers, record["rig_back_deg"], record["deck_seal"], record["spring"])
    print(f"\nDeck seal {record['deck_seal']}, spring {record['spring']}")
    print_points(results)
    band = [r for r in results if 5.0 <= r["aoa"] <= 17.0]
    fitted = [r for r in band if r["speed"] != 6.0]
    held = [r for r in band if r["speed"] == 6.0]
    a1 = rms(r["model"]["lift"] - r["lift"] for r in fitted)
    a2 = rms(r["model"]["lift"] - r["lift"] for r in held)
    twists = [(r["speed"], r["model"]["twist_deg"] - r["twist"]) for r in results if r["twist"] is not None]
    a3_fit = max(abs(d) for u, d in twists if u != 6.0)
    a3_held = max(abs(d) for u, d in twists if u == 6.0)
    a4 = max(abs(r["model"]["zr"] - r["zr"]) for r in band)
    a4_by = {u: max(abs(r["model"]["zr"] - r["zr"]) for r in band if r["speed"] == u) for u in (4.0, 6.0, 8.0)}
    print(f"A1 lift at 4 and 8 m/s, 5 to 17 deg (fitted): RMS {a1:.3f} (0.04): {'PASS' if a1 <= 0.04 else 'FAIL'}")
    print(f"A2 lift at 6 m/s (held out): RMS {a2:.3f} (0.05): {'PASS' if a2 <= 0.05 else 'FAIL'}")
    print(f"A3 twist: worst miss {a3_fit:.2f} deg at 4 and 8 m/s (fitted), {a3_held:.2f} deg at 6 m/s (held out) (1 deg): {'PASS' if max(a3_fit, a3_held) <= 1.0 else 'FAIL'}")
    print(f"A4 the force's height, 5 to 17 deg: worst miss {a4:.3f} m (4 m/s {a4_by[4.0]:.3f}, 6 m/s {a4_by[6.0]:.3f}, 8 m/s {a4_by[8.0]:.3f}) (0.08): {'PASS' if a4 <= 0.08 else 'FAIL'}")


def winds() -> None:
    """D1 and A5: the sail in the open (no tunnel), at the tunnel's winds and the game's (12, 16,
    20 m/s of apparent wind), beside today's sail from the bench (.sim_output/sail_bench/before.csv).
    And video 07: the head's twist at about 130 Pa (14.6 m/s), held out of the fit."""
    import csv
    record = json.loads(MODEL_FILE.read_text(encoding="utf-8"))
    numbers = S.load_numbers(record.get("numbers_from", record["strips"]))
    spring, rig_back = record["spring"], record["rig_back_deg"]
    today = {}
    bench = HERE.parents[3] / ".sim_output" / "sail_bench" / "before.csv"
    if bench.exists():
        for row in csv.DictReader(open(bench, encoding="utf-8")):
            if abs(float(row["rigback_deg"]) - 18.0) < 0.01:
                today[(float(row["wind_ms"]), round(float(row["alpha_target_deg"]), 1))] = (float(row["cl"]), float(row["zr_m"]))
    angles = [3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0]
    for seal in (record["deck_seal"],) if record["deck_seal"] > 0.0 else (0.0, 0.5):
        lines = tunnel_lines(angles, rig_back, seal, open_air=True)
        print(f"\nIn the open, deck seal {seal}: lift coefficient / top twist (deg, against the rigid shape) / force height (m) | today's lift / height")
        for speed in (4.0, 8.0, 12.0, 14.6, 16.0, 20.0):
            print(f" {speed:4.1f} m/s ({0.5 * RHO * speed ** 2:5.0f} Pa)")
            gamma, top = None, 0.0
            for aoa, line in zip(angles, lines):
                r = settle(line, numbers, rig_back, speed, spring, start=gamma, top_start=top)
                gamma, top = r["gamma"], r["top"]
                head = r["top_deg"] * float(twist_shape(np.array([1.0]), spring["power"], spring.get("start", ETA_BOOM))[0]) + RIGGED_TWIST_DEG
                was = today.get((speed, aoa))
                was_text = f"{was[0]:.3f} / {was[1]:.2f}" if was else "-"
                print(f"    {aoa:4.0f} deg: {r['lift']:.3f} / {r['top_deg']:5.1f} / {r['zr']:.2f} | {was_text}" + (f"   <- video 07: the head against the boom {head:.1f} deg (seen: 16 to 26)" if speed == 14.6 and aoa == 15.0 else ""))


if __name__ == "__main__":
    {"look": look, "fit": fit, "check": check, "winds": winds}[sys.argv[1] if len(sys.argv) > 1 else "look"]()
