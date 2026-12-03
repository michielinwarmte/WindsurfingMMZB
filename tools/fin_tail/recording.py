"""Reads Max's session recordings (Game/main.gd --record=, 3 December 2026 format: every tick, pad inputs, the
pitch budget) for the tail-lift research.

    python -I tools/fin_tail/recording.py <recording.csv> [...]

Per file: the condition, how long it planed, the LB marks (bit 9 of pad_buttons: Max's "the tail lifts now"),
the falls; the bounce while planing (the pitch's swing about its 2 s average, its frequency); which force feeds
the bounce (the power each pitch moment puts into the pitch oscillation: the mean of M' q', W, + feeds it,
- damps it; the system terms about the water's push, pb_m_*, and the hull's own, pitch_from_*); and around
each LB mark, the board 3 s before against the mark (pitch, wet front, the fin's push, the sail, the sheet).
"""
import csv
import math
import sys

TERMS_SYSTEM = ["pb_m_sail", "pb_m_fin", "pb_m_sailor_w", "pb_m_rig_w", "pb_m_hull_w", "pb_m_air", "pb_m_windage"]
TERMS_HULL = ["pitch_from_mast_foot_nm", "pitch_from_feet_force_nm", "pitch_from_feet_moment_nm"]
WINDOW_S = 2.0
PLANING_MS = 7.0


def read(path):
    lines = open(path, encoding="utf-8").read().splitlines()
    comments = [l for l in lines if l.startswith("#")]
    body = [l for l in lines if not l.startswith("#")]
    reader = csv.reader(body)
    header = next(reader)
    rows = []
    for parts in reader:
        if len(parts) != len(header):
            continue  # the last line, cut when the game closed
        rows.append(parts)
    return comments, header, rows


def column(header, rows, name, kind=float):
    i = header.index(name)
    out = []
    for r in rows:
        try:
            out.append(kind(r[i]))
        except ValueError:
            out.append(kind(0) if kind is not str else "")
    return out


def moving_average(values, n):
    out = []
    total = 0.0
    queue = []
    for v in values:
        queue.append(v)
        total += v
        if len(queue) > n:
            total -= queue.pop(0)
        out.append(total / len(queue))
    # centre it: shift by half the window
    half = n // 2
    return out[half:] + [out[-1]] * half


def main():
    for path in sys.argv[1:]:
        comments, header, rows = read(path)
        print("=" * 100)
        print(path.split("/")[-1].split("\\")[-1])
        for c in comments:
            print("  " + c[:180])
        t = column(header, rows, "time_s")
        if len(t) < 120:
            print("  too short")
            continue
        dt = (t[-1] - t[0]) / max(len(t) - 1, 1)
        n_window = max(int(WINDOW_S / dt), 3)
        speed = column(header, rows, "speed_ms")
        pitch = column(header, rows, "pitch_deg")
        fall = column(header, rows, "fall_kind", str)
        buttons = column(header, rows, "pad_buttons", lambda x: int(float(x)))
        planing = [s > PLANING_MS and f == "" for s, f in zip(speed, fall)]
        print("  %d rows, %.1f s (dt %.4f s); planing %.1f s; top speed %.1f m/s" % (len(t), t[-1] - t[0], dt, sum(planing) * dt, max(speed)))
        falls = [(t[i], fall[i]) for i in range(1, len(fall)) if fall[i] and not fall[i - 1]]
        print("  falls: %s" % (", ".join("%.1f s %s" % f for f in falls) or "none"))
        marks = [t[i] for i in range(1, len(buttons)) if (buttons[i] >> 9) & 1 and not (buttons[i - 1] >> 9) & 1]
        print("  LB marks at: %s" % (", ".join("%.1f" % m for m in marks) or "none"))
        # The bounce: the pitch about its 2 s average, while planing.
        smooth = moving_average(pitch, n_window)
        wobble = [p - s for p, s in zip(pitch, smooth)]
        q = [0.0] + [math.radians(pitch[i + 1] - pitch[i - 1]) / (2 * dt) for i in range(1, len(pitch) - 1)] + [0.0]
        idx = [i for i in range(n_window, len(t) - n_window) if planing[i]]
        if not idx:
            print("  no planing")
            continue
        rms = math.sqrt(sum(wobble[i] ** 2 for i in idx) / len(idx))
        crossings = sum(1 for a, b in zip(idx, idx[1:]) if b == a + 1 and wobble[a] < 0 <= wobble[b])
        print("  the bounce while planing: pitch swing RMS %.2f deg, about %.2f Hz; mean pitch %.2f deg" % (rms, crossings / (len(idx) * dt), sum(pitch[i] for i in idx) / len(idx)))
        print("  what feeds the bounce (W; + feeds, - damps), over the planing samples:")
        for name in TERMS_SYSTEM + TERMS_HULL:
            if name not in header:
                continue
            m = column(header, rows, name)
            ms = moving_average(m, n_window)
            mean_q = sum(q[i] for i in idx) / len(idx)
            power = sum((m[i] - ms[i]) * (q[i] - mean_q) for i in idx) / len(idx)
            swing = math.sqrt(sum((m[i] - ms[i]) ** 2 for i in idx) / len(idx))
            print("    %-28s %8.2f W   (its swing %6.1f N m)" % (name, power, swing))
        fin_up = column(header, rows, "fin_up_n")
        fu_s = moving_average(fin_up, n_window)
        # Does the fin push up most while the nose is going down (the tail rising)?
        corr_num = sum((fin_up[i] - fu_s[i]) * (-q[i]) for i in idx)
        corr_den = math.sqrt(sum((fin_up[i] - fu_s[i]) ** 2 for i in idx) * sum(q[i] ** 2 for i in idx)) or 1.0
        print("  the fin's push against the nose-down rate: correlation %+.2f (+ = it pushes up most while the tail rises)" % (corr_num / corr_den))
        # Around each mark.
        cols = ["speed_ms", "pitch_deg", "heel_deg", "pb_wet_front", "pb_x_push", "fin_up_n", "fin_lift_n", "side_force_n", "pb_m_sail", "pb_m_fin", "ctl_sheet", "pad_arms", "pad_body"]
        cols = [c for c in cols if c in header]
        data = {c: column(header, rows, c) for c in cols}
        if marks:
            print("  each mark: 3 s before -> at the mark")
            print("    " + " ".join("%11s" % c[:11] for c in ["t"] + cols))
        for m in marks:
            i_mark = min(range(len(t)), key=lambda i: abs(t[i] - m))
            i_before = min(range(len(t)), key=lambda i: abs(t[i] - (m - 3.0)))
            print("    " + "%11.1f " % m + " ".join("%5.2f>%5.2f" % (data[c][i_before], data[c][i_mark]) if abs(data[c][i_mark]) < 100 else "%5.0f>%5.0f" % (data[c][i_before], data[c][i_mark]) for c in cols))


if __name__ == "__main__":
    main()
