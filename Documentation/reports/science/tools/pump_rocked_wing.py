"""A wing rocked like a pumped sail: which kind of sail model can reproduce the measured force?

  python -I Documentation/reports/science/tools/pump_rocked_wing.py

Mok, Zhou and Zhang (2026, Ocean Engineering 344, 123572) rocked a rigid wing (NACA 0012 section,
aspect ratio 3.5, chord 0.41 m) about an axis along its chord, 0.08 m under its foot, in a wind
tunnel at 6 m/s, and measured the force averaged over the cycle: with the wing standing still
(their figure 8) and rocked through +-1 to +-8 degrees at reduced frequencies up to 1.07 (their
figures 9 and 10). The reduced frequency is pi x frequency x chord / wind speed.

This script cuts the wing into strips up the span. A strip at height r above the axis moves across
the wind at (rocking rate) x r, so it meets a wind that is faster or slower and comes from another
angle. Three models give each strip its force, and the cycle's mean is set beside the measurement:

  the force of the moment   the STANDING wing's measured lift and drag at the angle and speed the
                            strip meets. What the game's sail would do if its own motion were in
                            its wind: no memory of the flow.
  a late stall              the same, but the flow lets go and re-attaches late: the share of
                            attached flow follows its steady value with a lag (Oye 1991, as wind
                            turbine codes use it: the lag is A x chord / (2 x wind), A about 8; the
                            QBlade documentation's page on the Oye model has the equations used
                            here). Leishman and Beddoes' 3 half-chords is A = 3; the game's strip
                            sail has that lag (SailConfig.strip_stall_lag_chords 1.5).
  no stall at all           the lift's straight line carried on past the stall (slope x sine of the
                            angle), the force square to the chord, with a share of the leading
                            edge's suction. Not a model of anything that stands still: the upper
                            bound a rocked wing would reach if every stroke renewed the flow.

The numbers below were read off the paper's charts by eye (figure 8 at Reynolds number 1.6e5;
figures 9 and 10 for a rocking amplitude of 6 degrees, close to the 5.0 to 6.3 degrees the paper
measured on an elite sailor on the water). They carry about +-0.03 in the coefficients.
"""

import math
import sys

import numpy as np

CHORD_M = 0.41
ASPECT = 3.5
AXIS_BELOW_FOOT_M = 0.08
WIND_MS = 6.0

# The standing wing (figure 8, Re 1.6e5): angle of attack (deg), lift, drag coefficient.
STANDING = [(0, 0.02, 0.09), (2.5, 0.14, 0.09), (5, 0.36, 0.09), (7.5, 0.52, 0.10), (10, 0.67, 0.12), (12.5, 0.80, 0.13),
            (15, 0.77, 0.24), (17.5, 0.74, 0.32), (20, 0.74, 0.37), (22.5, 0.70, 0.41), (25, 0.73, 0.45), (27.5, 0.71, 0.50),
            (30, 0.74, 0.55), (40, 0.80, 0.78), (50, 0.85, 1.07),
            # Beyond the chart, toward a plate square to the wind (an estimate: lift falls to zero, drag rises to 1.3).
            (60, 0.75, 1.20), (75, 0.40, 1.28), (90, 0.0, 1.30)]

# The rocked wing, amplitude 6 degrees (figures 9 and 10): mean angle of attack -> {reduced frequency: (lift, drag)}.
MEASURED_6DEG = {
    10: {0.54: (0.70, 0.10), 0.86: (0.85, 0.09), 1.07: (0.90, 0.05)},
    15: {0.54: (1.00, 0.22), 0.86: (1.25, 0.22), 1.07: (1.37, 0.20)},
    20: {0.54: (1.25, 0.39), 0.86: (1.68, 0.44), 1.07: (1.75, 0.45)},
    30: {0.54: (1.45, 0.75), 0.86: (2.05, 0.95), 1.07: (1.97, 0.95)},
    50: {0.54: (1.25, 1.50), 0.86: (1.48, 1.68), 1.07: (1.48, 1.65)},
}


def standing(alpha_deg):
    """Lift and drag coefficient of the standing wing at any angle (the wing is symmetric)."""
    a = np.abs(alpha_deg)
    a = np.where(a > 90.0, 180.0 - a, a)
    table = np.array(STANDING)
    lift = np.interp(a, table[:, 0], table[:, 1]) * np.sign(alpha_deg)
    drag = np.interp(a, table[:, 0], table[:, 2])
    back = np.abs(alpha_deg) > 90.0
    return np.where(back, -lift, lift), drag


def rocked(alpha_deg, amplitude_deg, reduced_frequency, strips=40, steps=360):
    """The cycle's mean lift and drag coefficient with each strip taking the standing wing's force of the moment."""
    span = ASPECT * CHORD_M
    freq = reduced_frequency * WIND_MS / (math.pi * CHORD_M)
    r = AXIS_BELOW_FOOT_M + (np.arange(strips) + 0.5) * span / strips
    t = (np.arange(steps) + 0.5) / steps / freq
    rate = math.radians(amplitude_deg) * 2.0 * math.pi * freq * np.cos(2.0 * math.pi * freq * t)   # rad/s
    w = rate[:, None] * r[None, :]                      # the strip's speed across the chord (toward the suction side)
    alpha = math.radians(alpha_deg)
    along = WIND_MS * math.cos(alpha)                   # the wind along the chord
    across = WIND_MS * math.sin(alpha) - w              # the wind across the chord, as the strip meets it
    speed2 = along * along + across * across
    met = np.arctan2(across, along)                     # the angle of attack the strip meets
    cl, cd = standing(np.degrees(met))
    q = speed2 / (WIND_MS * WIND_MS)
    # Lift is square to the wind the strip meets, drag along it; turned back by (met - alpha) into the tunnel's axes.
    turn = met - alpha
    lift = q * (cl * np.cos(turn) - cd * np.sin(turn))
    drag = q * (cd * np.cos(turn) + cl * np.sin(turn))
    # The power the motion takes: the force across the chord times the strip's speed against it.
    normal = q * (cl * np.cos(met) + cd * np.sin(met))  # force coefficient across the chord, toward the suction side
    power = -normal * w / WIND_MS                       # positive when the strip is pushed against the force
    return float(lift.mean()), float(drag.mean()), float(np.maximum(power.mean(axis=1), 0.0).mean()), freq


LIFT_SLOPE_PER_RAD = 0.067 * 180.0 / math.pi   # the standing wing's lift per degree between 5 and 10 degrees (figure 8)
DRAG_AT_ZERO = 0.09


def _strip_motion(alpha_deg, amplitude_deg, reduced_frequency, strips, steps, cycles=1):
    span = ASPECT * CHORD_M
    freq = reduced_frequency * WIND_MS / (math.pi * CHORD_M)
    r = AXIS_BELOW_FOOT_M + (np.arange(strips) + 0.5) * span / strips
    t = (np.arange(steps * cycles) + 0.5) / steps / freq
    rate = math.radians(amplitude_deg) * 2.0 * math.pi * freq * np.cos(2.0 * math.pi * freq * t)
    w = rate[:, None] * r[None, :]
    alpha = math.radians(alpha_deg)
    along = WIND_MS * math.cos(alpha)
    across = WIND_MS * math.sin(alpha) - w
    return w, np.sqrt(along * along + across * across), np.arctan2(across, along), alpha, 1.0 / freq / steps


def rocked_late_stall(alpha_deg, amplitude_deg, reduced_frequency, lag_half_chords=8.0, strips=40, steps=360, cycles=5):
    """The cycle's mean lift, drag and positive power with the stall following late (Oye's model)."""
    w, speed, met, alpha, dt = _strip_motion(alpha_deg, amplitude_deg, reduced_frequency, strips, steps, cycles)
    cl_st, cd_st = standing(np.degrees(met))
    attached_line = LIFT_SLOPE_PER_RAD * np.sin(met)
    safe = np.where(np.abs(attached_line) > 1e-3, attached_line, 1.0)
    ratio = np.clip(np.where(np.abs(attached_line) > 1e-3, cl_st / safe, 1.0), 0.0, 1.0)
    f_st = np.clip((2.0 * np.sqrt(ratio) - 1.0) ** 2, 0.0, 1.0)
    f_st = np.where(ratio <= 0.25, 0.0, f_st)
    cl_sep = np.where(f_st < 0.999, (cl_st - f_st * attached_line) / np.clip(1.0 - f_st, 1e-3, None), 0.5 * cl_st)
    f = f_st[0].copy()
    lift = np.zeros(w.shape[1])
    drag = np.zeros(w.shape[1])
    power = []
    first = (cycles - 1) * steps
    for n in range(w.shape[0]):
        tau = lag_half_chords * CHORD_M / (2.0 * speed[n])
        f = f_st[n] + (f - f_st[n]) * np.exp(-dt / tau)
        cl = f * attached_line[n] + (1.0 - f) * cl_sep[n]
        # The drag with the stall late (Bergami and Gaunaa's form, from the free-streamline flow's
        # ((1 - sqrt f) / 2)^2): a little less while more of the flow is attached than at rest.
        cd = cd_st[n] + (cd_st[n] - DRAG_AT_ZERO) * (0.5 * (np.sqrt(f_st[n]) - np.sqrt(f)) + 0.25 * (f - f_st[n]))
        if n < first:
            continue
        q = speed[n] * speed[n] / (WIND_MS * WIND_MS)
        turn = met[n] - alpha
        lift += q * (cl * np.cos(turn) - cd * np.sin(turn))
        drag += q * (cd * np.cos(turn) + cl * np.sin(turn))
        normal = q * (cl * np.cos(met[n]) + cd * np.sin(met[n]))
        power.append(max(float((-normal * w[n] / WIND_MS).mean()), 0.0))
    return float(lift.mean()) / steps, float(drag.mean()) / steps, float(np.mean(power))


def rocked_no_stall(alpha_deg, amplitude_deg, reduced_frequency, suction_share=0.5, strips=40, steps=360):
    """The cycle's mean lift, drag and positive power of a wing whose lift line never breaks."""
    w, speed, met, alpha, _ = _strip_motion(alpha_deg, amplitude_deg, reduced_frequency, strips, steps)
    q = speed * speed / (WIND_MS * WIND_MS)
    normal = LIFT_SLOPE_PER_RAD * np.sin(met)                                   # square to the chord
    forward = suction_share * LIFT_SLOPE_PER_RAD * np.sin(met) ** 2 - DRAG_AT_ZERO * np.cos(met)   # along the chord, into the wind
    lift = q * (normal * math.cos(alpha) + forward * math.sin(alpha))
    drag = q * (normal * math.sin(alpha) - forward * math.cos(alpha))
    power = np.maximum((-(q * normal) * w / WIND_MS).mean(axis=1), 0.0).mean()
    return float(lift.mean()), float(drag.mean()), float(power)


def main():
    out = sys.stdout
    out.write("A wing rocked about its chord (Mok et al. 2026), amplitude 6 degrees: the cycle's mean lift and drag coefficient.\n")
    out.write("still = the wing held still (figure 8); measured = rocked in the tunnel (figures 9 and 10, read by eye);\n")
    out.write("moment = strips with the standing wing's force of the moment; late 3 / late 8 = the stall following with a lag of\n")
    out.write("3 or 8 half-chords of travel (Leishman and Beddoes; Oye); no stall = the lift line never breaks, half the leading\n")
    out.write("edge's suction kept (an upper bound, not a model of a standing wing).\n\n")
    out.write("angle reduced tunnel |            lift                                      |            drag\n")
    out.write("  deg   freq.    Hz  | still measured | moment late 3 late 8 no stall     | still measured | moment late 3 late 8 no stall\n")
    errors = {"moment": [], "late 3": [], "late 8": [], "no stall": []}
    for alpha, by_k in MEASURED_6DEG.items():
        cl0, cd0 = standing(np.array([float(alpha)]))
        for k, (cl_m, cd_m) in by_k.items():
            cl_q, cd_q, _, freq = rocked(alpha, 6.0, k)
            cl_3, cd_3, _ = rocked_late_stall(alpha, 6.0, k, 3.0)
            cl_8, cd_8, _ = rocked_late_stall(alpha, 6.0, k, 8.0)
            cl_n, cd_n, _ = rocked_no_stall(alpha, 6.0, k)
            for name, value in (("moment", cl_q), ("late 3", cl_3), ("late 8", cl_8), ("no stall", cl_n)):
                errors[name].append(value - cl_m)
            out.write("  %3d   %.2f   %4.1f  | %.2f   %.2f    |  %.2f   %.2f   %.2f    %.2f        | %.2f   %.2f    |  %.2f   %.2f   %.2f    %.2f\n" % (
                alpha, k, freq, float(cl0[0]), cl_m, cl_q, cl_3, cl_8, cl_n, float(cd0[0]), cd_m, cd_q, cd_3, cd_8, cd_n))
        out.write("\n")
    out.write("The lift's error against the measurement over these 15 cases (mean, and the root of the mean square):\n")
    for name, e in errors.items():
        out.write("  %-9s %+.2f   %.2f\n" % (name, float(np.mean(e)), float(np.sqrt(np.mean(np.square(e))))))
    out.write("\nThe measured mean lift over the standing wing's lift line carried on straight (0.067 per degree):\n")
    for alpha, by_k in MEASURED_6DEG.items():
        out.write("  %3d deg: " % alpha + "  ".join("k %.2f: %.2f" % (k, cl_m / (0.067 * alpha)) for k, (cl_m, _) in by_k.items()) + "\n")
    out.write("\nThe power the motion takes against the air, as a coefficient of 0.5 x density x wind speed cubed x area\n")
    out.write("(only the parts of the cycle where the sail must be pushed count, as in the paper's figure 11), amplitude 6 degrees:\n")
    out.write("angle  reduced frequency:   0.32    0.64    0.97    1.07\n")
    for alpha, row in POWER_6DEG.items():
        out.write("  %3d  measured (by eye)     %.2f    %.2f    %.2f    %.2f\n" % ((alpha,) + row))
        out.write("       force of the moment   %.2f    %.2f    %.2f    %.2f\n" % tuple(rocked(alpha, 6.0, k)[2] for k in POWER_K))
        out.write("       late stall (8)        %.2f    %.2f    %.2f    %.2f\n" % tuple(rocked_late_stall(alpha, 6.0, k)[2] for k in POWER_K))
        out.write("       no stall              %.2f    %.2f    %.2f    %.2f\n" % tuple(rocked_no_stall(alpha, 6.0, k)[2] for k in POWER_K))
    full_scale(out)


POWER_K = (0.32, 0.64, 0.97, 1.07)
# The positive power coefficient, amplitude 6 degrees (figure 11, read by eye): mean angle -> at POWER_K.
POWER_6DEG = {0: (0.05, 0.12, 0.27, 0.33), 10: (0.05, 0.15, 0.25, 0.30), 30: (0.07, 0.23, 0.42, 0.48)}


def full_scale(out, area_m2=8.0, luff_m=5.22, rho=1.225):
    """The tunnel's numbers carried to the game's default sail: the pumping rate and the power against the air."""
    chord = area_m2 / luff_m
    out.write("\nCarried to the game's default sail (%.1f m2, luff %.2f m, mean chord %.2f m), by the reduced frequency:\n" % (area_m2, luff_m, chord))
    out.write("the pumping rate (cycles per second) and the power against the air (W) at an amplitude of 6 degrees, for a mean\n")
    out.write("angle of 10 and of 30 degrees (the paper's power coefficient x 0.5 x density x wind^3 x area).\n")
    out.write("apparent wind   0.5 rho U^3 A |  reduced frequency 0.64        |  reduced frequency 0.97\n")
    out.write("  m/s    kt          W        |  rate Hz   10 deg W   30 deg W |  rate Hz   10 deg W   30 deg W\n")
    for wind in (4.0, 5.0, 6.0, 7.0, 8.0, 10.0):
        base = 0.5 * rho * wind ** 3 * area_m2
        cells = []
        for column in (1, 2):
            k = POWER_K[column]
            cells.append("   %.2f      %4.0f       %4.0f   " % (k * wind / (math.pi * chord), base * POWER_6DEG[10][column], base * POWER_6DEG[30][column]))
        out.write("  %4.1f  %4.1f       %5.0f       |%s|%s\n" % (wind, wind / 0.514444, base, cells[0], cells[1]))


if __name__ == "__main__":
    main()
