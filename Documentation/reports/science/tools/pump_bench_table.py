"""The pump bench's CSV as a table (Game/dev/pump_bench.gd; the science plan's Phase 3, pumping.md).

  python -I Documentation/reports/science/tools/pump_bench_table.py <pump.csv> [<second.csv> ...]

Per motion, amplitude and mean angle of attack: the cycle's mean lift and drag coefficient and the
power coefficient by pumping rate, for the sail of today (which does not feel its own motion), the
same sail with its own motion in its wind ("moved") and the strip sail with its own motion.
"""

import csv
import sys


def table(path, out):
    rows = list(csv.DictReader(open(path, newline="")))
    rates = sorted({float(r["rate_hz"]) for r in rows if float(r["rate_hz"]) > 0.0})
    amplitudes = sorted({float(r["amplitude_deg"]) for r in rows if float(r["amplitude_deg"]) > 0.0})
    angles = sorted({float(r["alpha_deg"]) for r in rows})
    by = {(r["motion"], r["sail"], float(r["alpha_deg"]), float(r["amplitude_deg"]), float(r["rate_hz"])): r for r in rows}
    reduced = [by[("rock", "today", angles[0], amplitudes[0], rate)]["reduced_frequency"] for rate in rates]
    out.write("%s: apparent wind %s m/s\n" % (path.replace("\\", "/").split("/")[-1], rows[0]["wind_ms"]))
    out.write("pumping rates (Hz): %s; as reduced frequencies: %s\n" % (" ".join("%.2f" % r for r in rates), " ".join(reduced)))
    for motion in ("rock", "sheet"):
        for amplitude in amplitudes:
            out.write("\n%s, amplitude %g degrees (columns: the rates above)\n" % (
                "The mast rocked to windward and back" if motion == "rock" else "The boom pulled in and let out", amplitude))
            for alpha in angles:
                still = by[("still", "today", alpha, 0.0, 0.0)]
                still_strips = by[("still", "strips", alpha, 0.0, 0.0)]
                out.write("  mean angle %2.0f deg. Held still: today lift %.2f drag %.2f; strips lift %.2f drag %.2f\n" % (
                    alpha, float(still["cl"]), float(still["cd"]), float(still_strips["cl"]), float(still_strips["cd"])))
                for sail in ("today", "moved", "strips"):
                    cells = [by[(motion, sail, alpha, amplitude, rate)] for rate in rates]
                    out.write("    %-6s lift %s | drag %s | power %s | largest moment N m %s\n" % (
                        sail, " ".join("%.2f" % float(c["cl"]) for c in cells), " ".join("%5.2f" % float(c["cd"]) for c in cells),
                        " ".join("%.2f" % float(c["cp_in_positive"]) for c in cells), " ".join("%4.0f" % float(c["peak_moment_nm"]) for c in cells)))
    out.write("\n")


if __name__ == "__main__":
    for csv_path in sys.argv[1:]:
        table(csv_path, sys.stdout)
