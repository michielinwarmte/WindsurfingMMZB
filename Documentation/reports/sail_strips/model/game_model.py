"""The strip sail as the GAME computes it (PLAN.md 3 and 6, step S3): the same physics as
lifting_line.py + sections.py + twist.py, with the shortcuts a 180-calls-a-second GDScript
needs. This file is the reference the GDScript is pinned to (tests/unit/test_sail_strips.gd)
and the place where each shortcut's cost against the full model is measured.

The shortcuts:
 1. ONE downwash table, made once per sail: the strips' influence on each other for a reference
    stance (the wake leaving in the sail's own plane, swept REFERENCE_SWEEP_DEG). The trailing
    legs run along the sail to behind the leech before they turn downwind, so the table hardly
    depends on the stance. No mirror images (the fit in Zhang's tunnel found no seal at the deck).
 2. The stall state of each strip (the share of attached flow, f) and the twist at the top are
    STATES that follow their balance with a short lag, instead of being solved inside the call.
    With f held during the call each strip's lift is a smooth, rising function of its angle,
    and the strips' circulation follows from ONE Newton step from the last call's circulation
    (a fixed count: every PC gives the same numbers).
 3. The lift's tilt back (the induced drag) from a second table of the same kind, also made
    once for the reference stance.

steady() repeats the call until nothing moves: what the game reaches in a steady wind.

Run: python -I Documentation/reports/sail_strips/model/game_model.py [strips] [numbers_from]
     (prints the game model beside the full model in the open; writes game_cases_<strips>.json)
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
import lifting_line as ll  # noqa: E402
import sections as S  # noqa: E402
import twist as T  # noqa: E402

REFERENCE_SWEEP_DEG = 18.0
FIT_RIG_BACK_DEG = S.MODEL_RIG_BACK_DEG
RHO = 1.225


# The one shape every sail's strips are cut from (the traced 8.0), as the game stores it: the
# chord over the mean chord and the luff's bow aft over the strips' length, at SHAPE_SAMPLES even
# steps from the tack to the head, straight between the samples.
SHAPE_SAMPLES = 49
SHAPE_ETA = np.linspace(0.0, 1.0, SHAPE_SAMPLES)
CHORD_TABLE = np.array([float(S.PLANFORM.chord_shape(e)) for e in SHAPE_ETA])
OFFSET_TABLE = np.array([float(S.PLANFORM.luff_offset_shape(e)) for e in SHAPE_ETA])


def chord_shape(eta: float) -> float:
    return float(np.interp(eta, SHAPE_ETA, CHORD_TABLE))


def offset_shape(eta: float) -> float:
    return float(np.interp(eta, SHAPE_ETA, OFFSET_TABLE))


def plate_shape(angle: np.ndarray) -> np.ndarray:
    sine = np.sin(np.clip(angle, -math.pi / 2.0, math.pi / 2.0))
    return sine / (0.56 + 0.44 * np.abs(sine))


class GameSail:
    def __init__(self, numbers: dict, spring: dict, n: int, axis_length: float = T.SAIL_LUFF,
                 area: float = T.SAIL_AREA, foot_to_tack: float = T.SAIL_BASE_TO_TACK):
        self.n, self.numbers, self.spring = n, numbers, spring
        self.axis_length, self.area, self.foot_to_tack = axis_length, area, foot_to_tack
        # The reference stance for the downwash table: the sail edge-on to a wind that meets the
        # mast REFERENCE_SWEEP_DEG off square (rake = sweep, angle of attack 0).
        reference = self._sail(REFERENCE_SWEEP_DEG, 0.0)
        line = ll.LiftingLine(reference)
        self.downwash = line.w + np.diag(line.own_2d)          # (n, n): d(normal wash at 3/4 chord) / d(circulation)
        # The same for the flow's turn at each strip's bound piece (half the far wake's): it tilts
        # the lift back, which is the induced drag.
        self.tilt = np.einsum("ijk,ik->ij", line.at_bound, reference.normal)
        self.chord, self.width, self.eta = reference.chord.copy(), reference.width.copy(), reference.eta.copy()
        weights = S.node_weights(self.eta)
        along = self.eta * axis_length
        self.slope = float(numbers["slope_per_rad"])
        self.zero = weights @ np.radians(numbers["zero_deg"])
        self.zero_rise = np.gradient(self.zero, along)
        self.stall = weights @ np.radians(numbers["stall_deg"])
        self.stall_width = weights @ np.radians(numbers["width_deg"])
        self.cd0 = weights @ np.array(numbers["cd0"])
        self.drag_rise = float(numbers["drag_rise"])
        self.plateau = float(numbers["plateau"])
        self.plate_drag = float(numbers["plate_drag"])
        self.spread = S.stall_spread(reference, float(numbers.get("stall_reach_chords", S.STALL_REACH_CHORDS)))
        self.shape = T.twist_shape(self.eta, spring["power"], spring.get("start", T.ETA_BOOM))
        self.shape_rise = np.gradient(self.shape, along)
        self.reset()

    def _sail(self, rig_back_deg: float, aoa_deg: float) -> ll.Sail:
        rake = math.radians(rig_back_deg)
        return ll.make_sail(self.axis_length, self.area, chord_shape, self.n, rake, math.radians(aoa_deg),
                            tack_height=self.foot_to_tack * math.cos(rake), joint_below_tack=self.foot_to_tack,
                            bend_aft=lambda eta: offset_shape(eta) * self.axis_length)

    def reset(self) -> None:
        self.gamma = np.zeros(self.n)
        self.attached = np.ones(self.n)
        self.top = 0.0

    # --- the section curves with the stall state held -------------------------------------------
    def _lift_and_slope(self, angle: np.ndarray, cos_sweep: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        """Each strip's lift coefficient at its angle, and its slope, with `attached` held."""
        def value(a: np.ndarray) -> np.ndarray:
            plate = np.arctan(np.tan(np.clip(a, -1.55, 1.55)) * cos_sweep)
            stalled = self.plateau * plate_shape(plate) * np.cos(plate) / cos_sweep ** 2
            return self.attached * self.slope * (a - self.zero) + (1.0 - self.attached) * stalled
        step = 1e-4
        return value(angle), (value(angle + step) - value(angle - step)) / (2.0 * step)

    def _drag(self, angle: np.ndarray, cos_sweep: np.ndarray) -> np.ndarray:
        plate = np.arctan(np.tan(np.clip(angle, -1.55, 1.55)) * cos_sweep)
        stalled = self.plate_drag * plate_shape(plate) * np.sin(plate) / cos_sweep ** 2
        return self.attached * (self.cd0 + self.drag_rise * (self.slope * (angle - self.zero)) ** 2) + (1.0 - self.attached) * stalled

    # --- one call ---------------------------------------------------------------------------------
    def call(self, v_perp: np.ndarray, angle_geo: np.ndarray, tan_sweep: np.ndarray, rho: float,
             stall_blend: float, twist_blend: float) -> dict:
        """One call of the game's sail. v_perp: each strip's wind square to the mast (m/s);
        angle_geo: its angle to the untwisted chord in that plane; tan_sweep: the wind along the
        mast over v_perp. stall_blend, twist_blend: how far the two states move to their balance
        in this call (1 - exp(-dt / tau))."""
        cos_sweep = 1.0 / np.sqrt(1.0 + tan_sweep ** 2)
        twist = self.top * self.shape
        # What each strip's own angle is short of the untwisted, fitted sail's: its twist, and
        # the rake-and-twist term (the fitted zero-lift angles hold it at the fit's rig-back).
        short = (twist + (tan_sweep - math.tan(math.radians(FIT_RIG_BACK_DEG))) * self.zero_rise * 0.75 * self.chord
                 + tan_sweep * self.top * self.shape_rise * 0.75 * self.chord)
        own = angle_geo - short
        half_vc = 0.5 * v_perp * self.chord
        # One Newton step from the last call's circulation.
        angle = own + (self.downwash @ self.gamma) / v_perp
        lift, slope = self._lift_and_slope(angle, cos_sweep)
        miss = self.gamma - half_vc * lift
        jacobian = np.eye(self.n) - (0.5 * self.chord * slope)[:, None] * self.downwash
        self.gamma = self.gamma + np.linalg.solve(jacobian, -miss)
        angle = own + (self.downwash @ self.gamma) / v_perp
        induced = (self.tilt @ self.gamma) / v_perp              # the angle the vortices turn the flow by at the strip (negative: downwash)
        lift, _ = self._lift_and_slope(angle, cos_sweep)
        drag = self._drag(angle, cos_sweep)
        # The forces per strip, in the plane square to the mast: lift square to the local flow
        # (the wind turned by the induced angle), drag along it. As components along the
        # strip's wind (x) and square to it toward the lee side (y):
        pressure = 0.5 * rho * v_perp ** 2 * self.chord * self.width
        lift_n, drag_n = pressure * lift, pressure * drag
        along_wind = drag_n * np.cos(induced) - lift_n * np.sin(induced)
        across_wind = lift_n * np.cos(induced) + drag_n * np.sin(induced)
        # The stall state follows the angle averaged over the neighbours.
        felt = np.arctan(np.tan(np.clip(self.spread @ angle, -1.55, 1.55)) * cos_sweep)
        balance = 1.0 / (1.0 + np.exp(np.clip((felt - self.stall) / self.stall_width, -60.0, 60.0)))
        # The twist follows the spring's balance with the wind's opening moment.
        square = across_wind * np.cos(own) + along_wind * np.sin(own)      # the force square to the strip's chord
        arm = (self.attached / 3.0 + (1.0 - self.attached) / 2.0) * self.chord
        moment = float(np.sum(self.shape * square * arm))
        reference = T.SPRING_REFERENCE
        top_balance = reference * (max(moment, 0.0) / (self.spring["stiffness"] * reference)) ** (1.0 / self.spring["hardening"])
        self.attached = self.attached + (balance - self.attached) * stall_blend
        self.top = self.top + (top_balance - self.top) * twist_blend
        return {"along_wind": along_wind, "across_wind": across_wind, "angle": angle, "lift": lift, "moment": moment}

    def steady(self, aoa_deg: float, rig_back_deg: float, speed: float, rounds: int = 400) -> dict:
        """A steady, even wind: the tunnel's stance (rake in the sail's plane, the whole turned
        about the vertical), the call repeated until the states sit still."""
        alpha, rake = math.radians(aoa_deg), math.radians(rig_back_deg)
        sail = self._sail(rig_back_deg, aoa_deg)
        along_mast = math.sin(rake) * math.cos(alpha)
        v_perp = np.full(self.n, speed * math.sqrt(1.0 - along_mast ** 2))
        angle_geo = np.full(self.n, math.atan2(math.sin(alpha), math.cos(rake) * math.cos(alpha)))
        tan_sweep = np.full(self.n, along_mast / math.sqrt(1.0 - along_mast ** 2))
        for _ in range(rounds):
            out = self.call(v_perp, angle_geo, tan_sweep, RHO, 0.15, 0.15)
        # To the tunnel's axes: x downwind, y to the lee side, z up. Each strip's wind square to
        # the mast, and the direction square to it in the plane square to the mast.
        wind = np.array([1.0, 0.0, 0.0])
        perp = wind - (wind @ sail.mast) * sail.mast
        perp = perp / np.linalg.norm(perp)
        across = np.cross(sail.mast, perp)
        if across @ sail.normal[0] < 0.0:
            across = -across
        force = out["along_wind"][:, None] * perp[None, :] + out["across_wind"][:, None] * across[None, :]
        total = force.sum(axis=0)
        moment = np.cross(sail.mid - sail.joint[None, :], force).sum(axis=0)
        # The game places each strip's force at its load centre on the chord (a third of the chord
        # attached, half stalled: the twist moment's arm), not at the quarter chord the fits to
        # the tunnels used; on a raked sail further aft is also lower. Both heights are given.
        centre = self.attached / 3.0 + (1.0 - self.attached) / 2.0
        at_centre = sail.mid + sail.chord_dir * ((centre - 0.25) * self.chord)[:, None]
        moment_centre = np.cross(at_centre - sail.joint[None, :], force).sum(axis=0)
        q_area = 0.5 * RHO * speed ** 2 * self.area
        level = math.hypot(total[0], total[1])
        return {"lift": float(total[1] / q_area), "drag": float(total[0] / q_area),
                "zr": float(math.hypot(moment[0], moment[1]) / level),
                "zr_load_centre": float(math.hypot(moment_centre[0], moment_centre[1]) / level),
                "top_deg": math.degrees(self.top), "attached": self.attached.copy()}


def main() -> None:
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 12
    numbers_from = int(sys.argv[2]) if len(sys.argv) > 2 else 24
    numbers = S.load_numbers(numbers_from)
    twist_file = HERE / ("twist_model.json" if numbers_from == T.STRIPS else f"twist_model_numbers{numbers_from}.json")
    spring = json.loads(twist_file.read_text(encoding="utf-8"))["spring"]
    game = GameSail(numbers, spring, n)
    angles = [3.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 24.0, 30.0, 40.0]
    print(f"{n} strips, section numbers from the {numbers_from}-strip fit. In the open, rig-back 18: the game's model / the full model")
    print("  U    aoa |  lift game / full  |  drag game / full  |  Zr game / full  |  top twist game / full")
    worst = {"lift": 0.0, "drag": 0.0, "zr": 0.0, "top": 0.0}
    for speed in (4.0, 8.0, 12.0, 16.0, 20.0):
        lines = T.tunnel_lines(angles, 18.0, 0.0, n=n, open_air=True)
        gamma, top = None, 0.0
        game.reset()
        for aoa, line in zip(angles, lines):
            full = T.settle(line, numbers, 18.0, speed, spring, start=gamma, top_start=top)
            gamma, top = full["gamma"], full["top"]
            mine = game.steady(aoa, 18.0, speed)
            print(f"  {speed:4.0f} {aoa:5.0f} |  {mine['lift']:.3f} / {full['lift']:.3f}  |  {mine['drag']:.3f} / {full['drag']:.3f}  |"
                  f"  {mine['zr']:.2f} / {full['zr']:.2f}  |  {mine['top_deg']:5.1f} / {full['top_deg']:5.1f}")
            worst["lift"] = max(worst["lift"], abs(mine["lift"] - full["lift"]))
            worst["drag"] = max(worst["drag"], abs(mine["drag"] - full["drag"]))
            worst["zr"] = max(worst["zr"], abs(mine["zr"] - full["zr"]))
            worst["top"] = max(worst["top"], abs(mine["top_deg"] - full["top_deg"]))
    # The reference the GDScript is pinned to: a handful of steady cases, each from rest.
    cases = []
    for speed, aoa, rig_back in ((4.0, 6.0, 18.0), (4.0, 12.0, 18.0), (8.0, 12.0, 18.0), (12.0, 15.0, 18.0), (20.0, 9.0, 18.0),
                                 (16.0, 18.0, 5.0), (8.0, 24.0, 25.0), (12.0, 40.0, 18.0)):
        game.reset()
        r = game.steady(aoa, rig_back, speed)
        cases.append({"speed": speed, "aoa_deg": aoa, "rig_back_deg": rig_back, "lift": r["lift"], "drag": r["drag"], "zr": r["zr"], "zr_load_centre": r["zr_load_centre"], "top_deg": r["top_deg"]})
    reference = {"strips": n, "numbers_from": numbers_from, "numbers": numbers, "spring": spring,
                 "axis_length": game.axis_length, "area": game.area, "foot_to_tack": game.foot_to_tack,
                 "chord_table": CHORD_TABLE.tolist(), "offset_table": OFFSET_TABLE.tolist(),
                 "chord": game.chord.tolist(), "downwash_row0": game.downwash[0].tolist(), "tilt_row0": game.tilt[0].tolist(),
                 "spread_row0": game.spread[0].tolist(), "cases": cases}
    (HERE / f"game_reference_{n}.json").write_text(json.dumps(reference, indent=1), encoding="utf-8")
    for c in cases:
        print("  case", {k: (round(v, 4) if isinstance(v, float) else v) for k, v in c.items()})
    print(f"Worst difference: lift {worst['lift']:.3f}, drag {worst['drag']:.3f}, Zr {worst['zr']:.3f} m, top twist {worst['top']:.2f} deg")


if __name__ == "__main__":
    main()
