"""Paired comparison of tail-lift arms against a reference arm, case by case (3-4 December 2026).

    python -I tools/fin_tail/paired.py --ref=<folder>:<tag> <folder>[:<tag>] ... [--water=flat|sea|all]

A case is matched by its gear, water, wave start, wind and angle (the label after "<tag>_<mode>-<body>_").
Per arm, the means of the differences against the reference at the autopilot's own sheet (speed m/s, pitch
deg, wet length m, the push's place m, the fin's up-push N), and both arms' share of cases that fell
somewhere in the sweep and the highest sheet reached without a fall.
"""
import csv
import glob
import os
import sys
from collections import defaultdict


def load(folder, tag=None):
    cases = {}
    for path in glob.glob(os.path.join(folder, "*.csv")):
        name = os.path.basename(path)[:-4]
        arm, _, rest = name.partition("_")
        mode_body, _, key = rest.partition("_")
        if mode_body != "autopilot-auto" or (tag and arm != tag):
            continue
        with open(path, encoding="utf-8") as handle:
            rows = list(csv.DictReader(handle))
        if not rows or rows[0]["level"] != "own":
            continue
        own = rows[0]
        fell_any = any(r["fell"] == "1" for r in rows)
        reached = 0.0
        for r in rows:
            if r["fell"] == "1":
                break
            reached = max(reached, float(r["sheet"]))
        cases[(arm, key)] = {
            "own_fell": own["fell"] == "1",
            "fell": fell_any,
            "reached": reached,
            **{k: float(own[k]) for k in ("speed", "pitch", "pitch_sd", "wet_len", "x_push", "fin_up", "sheet", "m_fin", "m_sail")},
        }
    return cases


def mean(values):
    return sum(values) / len(values) if values else float("nan")


def main():
    args = sys.argv[1:]
    water = "all"
    ref_spec = None
    arm_specs = []
    for a in args:
        if a.startswith("--ref="):
            ref_spec = a[6:]
        elif a.startswith("--water="):
            water = a[8:]
        else:
            arm_specs.append(a)
    ref_folder, _, ref_tag = ref_spec.rpartition(":")
    ref = {key: c for (arm, key), c in load(ref_folder, ref_tag).items()}
    arms = defaultdict(dict)
    for spec in arm_specs:
        folder, _, tag = spec.rpartition(":") if ":" in spec[2:] else (spec, "", "")
        for (arm, key), c in load(folder, tag or None).items():
            arms[arm][key] = c
    print("%-12s %4s | %7s %7s %6s %7s %7s %8s %7s | %6s %6s | %6s %6s | %5s %5s" % ("arm", "n", "dspeed", "dpitch", "pitSD", "dwet", "dpush", "dfin_up", "dM_fin", "fell", "ref", "reach", "ref", "wet", "push"))
    for arm in sorted(arms):
        pairs = []
        for key, c in arms[arm].items():
            if key not in ref:
                continue
            if water != "all" and not key.split("_")[1].startswith(water):
                continue
            pairs.append((c, ref[key]))
        both_sailing = [(c, r) for c, r in pairs if not c["own_fell"] and not r["own_fell"]]
        d = lambda k: mean([c[k] - r[k] for c, r in both_sailing])
        own_mean = lambda k: mean([c[k] for c, r in both_sailing])
        print("%-12s %4d | %7.2f %7.2f %6.2f %7.2f %7.2f %8.1f %7.1f | %5.0f%% %5.0f%% | %6.2f %6.2f | %5.2f %5.2f" % (
            arm[-12:], len(pairs), d("speed"), d("pitch"), own_mean("pitch_sd"), d("wet_len"), d("x_push"), d("fin_up"), d("m_fin"),
            100.0 * mean([1.0 if c["fell"] else 0.0 for c, r in pairs]), 100.0 * mean([1.0 if r["fell"] else 0.0 for c, r in pairs]),
            mean([c["reached"] for c, r in pairs]), mean([r["reached"] for c, r in pairs]), own_mean("wet_len"), own_mean("x_push")))
    print("Differences at the autopilot's own sheet, arm minus reference, over the cases where both sailed; fell = cases that fell somewhere in the sweep; reach = the highest sheet reached without a fall; pitSD = the arm's own pitch swing (deg, a porpoise shows); wet, push = the arm's own means.")


if __name__ == "__main__":
    main()
