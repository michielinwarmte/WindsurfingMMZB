"""How often the board meets a wave in the reach tool's one-wave runs, and how hard it pitches.

  python -P Documentation/reports/science/tools/wave_encounter.py <reach csv> [<reach csv> ...]

For each CSV of `tools/reach_check.sh --wave=<length>,<height> --csv=1` (science plan, Phase 4d):
the mean speed over the last 15 s, the frequency at which the board meets the wave (the main
frequency of the water's height under the board, column water_height_m), the swing of the pitch
(its standard deviation), the main frequency of the pitch, and the hull's mean friction, pressure
drag and wet area. The meeting ("encounter") frequency is what De Luca, Pensa and Pigazzini (2023)
say sets where the extra drag in waves peaks: their peak moved from waves of 2.5 to 3.0 hull lengths
when the speed rose from 3.5 to 4.5 m/s, which is one and the same encounter frequency (1.63 and
1.64 Hz for their 1.44 m model; worked out in hull.md section 5).

Needs numpy (in the user's packages on Max's PCs, so `python -P`, not `python -I`).
"""

import csv
import sys

import numpy as np

TAIL_S = 15.0  # the reach check's own averaging window


def main_frequency_hz(values, dt):
    """The frequency of the largest peak in the spectrum, the mean removed."""
    centred = values - np.mean(values)
    if np.allclose(centred, 0.0):
        return 0.0
    spectrum = np.abs(np.fft.rfft(centred * np.hanning(len(centred))))
    frequencies = np.fft.rfftfreq(len(centred), dt)
    return float(frequencies[int(np.argmax(spectrum[1:])) + 1])


def read(path):
    with open(path, newline="", encoding="utf-8") as handle:
        rows = list(csv.DictReader(handle))
    columns = {}
    for name in ("time_s", "speed_ms", "pitch_deg", "heel_deg", "water_height_m", "hull_friction_n",
                 "hull_resistance_n", "friction_area_m2", "wetted_length_m", "y"):
        columns[name] = np.array([float(row[name]) for row in rows])
    return columns


def main():
    paths = sys.argv[1:]
    if not paths:
        sys.exit(__doc__)
    print("%-44s %7s %8s %9s %9s %8s %9s %8s %8s" % (
        "run", "kn", "meet Hz", "pitch sd", "pitch Hz", "heel sd", "friction", "drag N", "area m2"))
    for path in paths:
        data = read(path)
        time = data["time_s"]
        tail = time >= time[-1] - TAIL_S
        dt = float(np.median(np.diff(time)))
        speed_kn = float(np.mean(data["speed_ms"][tail])) * 3600.0 / 1852.0
        label = "/".join(path.replace("\\", "/").split("/")[-2:])
        print("%-44s %7.1f %8.2f %9.2f %9.2f %8.2f %9.1f %8.1f %8.3f" % (
            label, speed_kn,
            main_frequency_hz(data["water_height_m"][tail], dt),
            float(np.std(data["pitch_deg"][tail])),
            main_frequency_hz(data["pitch_deg"][tail], dt),
            float(np.std(data["heel_deg"][tail])),
            float(np.mean(data["hull_friction_n"][tail])),
            float(np.mean(data["hull_resistance_n"][tail])),
            float(np.mean(data["friction_area_m2"][tail]))))


if __name__ == "__main__":
    main()
