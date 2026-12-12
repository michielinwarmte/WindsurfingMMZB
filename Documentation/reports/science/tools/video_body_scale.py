"""Check the scale of the body read off video 07 (from ahead), and rebuild the body from real lengths.

  python -I Documentation/reports/science/tools/video_body_scale.py

tools/video/sailor_forces.py reads the rider's joints by eye on four frames and turns pixels into
metres with one scale: the trunk in the picture (shoulder to hip) is taken as 0.50 m. This script
uses the same joints (the pixel positions in that file, nothing else) and asks two things.

1. Does one scale fit the whole body? It measures the shank, the thigh and the trunk in the picture
   and sets each beside its real length (Winter 2009, figure 4.1, shares of a 1.75 m body: shank
   0.246, thigh 0.245, trunk 0.288). A far camera can only shorten a segment (one that points toward
   or away from it), never lengthen it, so the segment that gives the MOST pixels per metre is the
   one closest to true, and every distance scaled by a smaller number comes out too long.

2. What does the body's own size allow? It lays the real lengths along the directions the picture
   shows (shank, thigh, trunk, head; the arm no longer than an arm) and takes the centre of mass
   from the segments (de Leva 1996's masses, as sailor_segments.py). No segment can span more
   across the picture than its own length, so this is the most the centre of mass can be out from
   the ankle in the pose the picture shows.

The harness line's force is worked out as sailor_forces.py does (moments about the feet), with the
hook placed from the hips by the trunk's scale and by the legs' scale, to see how much the force
depends on the scale.
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "tools", "video"))
import sailor_forces as sf  # noqa: E402

HEIGHT_M = 1.75
MASS_KG = 85.0
LENGTH = dict(shank=(0.285 - 0.039) * HEIGHT_M, thigh=(0.530 - 0.285) * HEIGHT_M, trunk=(0.818 - 0.530) * HEIGHT_M,
              head=0.112 * HEIGHT_M, arm=0.386 * HEIGHT_M)
MASS = dict(head=0.0694, trunk=0.4346, arms=2 * (0.0271 + 0.0162 + 0.0061), thigh=2 * 0.1416, shank=2 * 0.0433, foot=2 * 0.0137)


def toward(a, b):
    v = b - a
    return v / np.linalg.norm(v)


def cross(a, b):
    return a[0] * b[1] - a[1] * b[0]


def from_upright(a, b):
    v = b - a
    return math.degrees(math.atan2(abs(v[0]), v[1]))


def main():
    out = sys.stdout
    weight = MASS_KG * 9.81
    out.write("Video 07, the four frames of tools/video/sailor_forces.py. Body %.2f m, %.0f kg.\n" % (HEIGHT_M, MASS_KG))
    out.write("Real lengths (m): shank %.3f, thigh %.3f, trunk %.3f\n\n" % (LENGTH["shank"], LENGTH["thigh"], LENGTH["trunk"]))
    out.write("1. The picture's scale by each segment (pixels per metre) and what one scale makes of the body\n")
    out.write("frame   shank px  thigh px  trunk px | px/m by trunk  by shank  by thigh  by both legs | legs' length by the trunk's scale (real %.2f m)\n" % (LENGTH["shank"] + LENGTH["thigh"]))
    rebuilt = []
    for t, joints in sf.FRONT.items():
        p = {n: sf.up(v) for n, v in joints.items()}
        hands_px = 0.5 * (p["hand_f"] + p["hand_b"])
        shank = np.linalg.norm(p["ankle"] - p["knee"])
        thigh = np.linalg.norm(p["knee"] - p["hip"])
        trunk = np.linalg.norm(p["hip"] - p["shoulder"])
        by_trunk = trunk / LENGTH["trunk"]
        by_legs = (shank + thigh) / (LENGTH["shank"] + LENGTH["thigh"])
        out.write("t=%.0f    %6.0f    %6.0f    %6.0f  |    %6.0f      %6.0f    %6.0f      %6.0f     |   %.2f m\n" % (
            t, shank, thigh, trunk, by_trunk, shank / LENGTH["shank"], thigh / LENGTH["thigh"], by_legs, (shank + thigh) / by_trunk))
        com_px, _ = sf.centre_of_mass(joints)
        # The body rebuilt from real lengths along the picture's directions, from the front ankle.
        ankle = np.zeros(2)
        knee = ankle + LENGTH["shank"] * toward(p["ankle"], p["knee"])
        hip = knee + LENGTH["thigh"] * toward(p["knee"], p["hip"])
        shoulder = hip + LENGTH["trunk"] * toward(p["hip"], p["shoulder"])
        head = shoulder + LENGTH["head"] * toward(p["shoulder"], p["head"])
        arm_by_trunk = np.linalg.norm(hands_px - p["shoulder"]) / by_trunk
        hands = shoulder + min(arm_by_trunk, LENGTH["arm"]) * toward(p["shoulder"], hands_px)
        com = (MASS["foot"] * ankle + MASS["shank"] * (knee + 0.4395 * (ankle - knee)) + MASS["thigh"] * (hip + 0.4095 * (knee - hip))
               + MASS["trunk"] * (shoulder + 0.4486 * (hip - shoulder)) + MASS["head"] * head + MASS["arms"] * (shoulder + 0.47 * (hands - shoulder)))
        line = toward(p["hook"], p["boom"])
        pulls = {}
        for name, scale in (("trunk", by_trunk), ("legs", by_legs)):
            hook = hip + (p["hook"] - p["hip"]) / scale
            pulls[name] = (-cross(com - ankle, np.array([0.0, -weight])) / cross(hook - ankle, line),
                           np.linalg.norm(p["boom"] - p["hook"]) / scale)
        rebuilt.append(dict(t=t, out_trunk=abs(com_px[0] - p["ankle"][0]) / by_trunk, out_legs=abs(com_px[0] - p["ankle"][0]) / by_legs,
                            out=-com[0], up=com[1], line_deg=math.degrees(math.atan2(-com[0], com[1])),
                            shank_deg=from_upright(p["ankle"], p["knee"]), thigh_deg=from_upright(p["knee"], p["hip"]),
                            trunk_deg=from_upright(p["hip"], p["shoulder"]), hip_out=-hip[0], hip_up=hip[1],
                            arm_by_trunk=arm_by_trunk, pulls=pulls, line_up=math.degrees(math.atan2(line[1], abs(line[0])))))

    out.write("\n2. The centre of mass out from the front ankle (m): one scale for the whole picture, and the body rebuilt from real lengths\n")
    out.write("frame   by the trunk's scale   by the legs' scale   rebuilt: out    up   body line (deg from upright) | shank  thigh  trunk (deg from upright) | hips out   up | arm by the trunk's scale (an arm: %.2f m)\n" % LENGTH["arm"])
    for r in rebuilt:
        out.write("t=%.0f          %.2f                  %.2f                  %.2f   %.2f      %2.0f                      |  %2.0f     %2.0f     %2.0f                    |   %.2f   %.2f |   %.2f\n" % (
            r["t"], r["out_trunk"], r["out_legs"], r["out"], r["up"], r["line_deg"], r["shank_deg"], r["thigh_deg"], r["trunk_deg"],
            r["hip_out"], r["hip_up"], r["arm_by_trunk"]))
    med = lambda key: float(np.median([r[key] for r in rebuilt]))
    out.write("median       %.2f                  %.2f                  %.2f   %.2f      %2.0f\n" % (med("out_trunk"), med("out_legs"), med("out"), med("up"), med("line_deg")))
    reach = (0.57 * HEIGHT_M - 0.039 * HEIGHT_M)
    out.write("A %.2f m body standing straight has its centre of mass %.2f m from its ankles (0.57 of the height above the soles);\n" % (HEIGHT_M, reach))
    out.write("%.2f m out on a line %.0f degrees from upright would put it %.2f m from the ankle.\n" % (
        med("out_trunk"), 60.0, med("out_trunk") / math.sin(math.radians(60.0))))

    out.write("\n3. The harness line (moments about the front ankle, the rebuilt body): the pull, per kilogram, the share of the weight it carries, the hook's distance from the boom\n")
    out.write("frame   line up deg | hook by the trunk's scale: pull N  N/kg  carries %   hook to boom m | hook by the legs' scale: pull N  N/kg  carries %   hook to boom m\n")
    for r in rebuilt:
        cells = ""
        for name in ("trunk", "legs"):
            pull, gap = r["pulls"][name]
            cells += "              %4.0f   %4.1f    %3.0f        %.2f       |" % (pull, pull / MASS_KG, 100.0 * pull * math.sin(math.radians(r["line_up"])) / weight, gap)
        out.write("t=%.0f       %2.0f      |%s\n" % (r["t"], r["line_up"], cells))
    for name in ("trunk", "legs"):
        pull = float(np.median([r["pulls"][name][0] for r in rebuilt]))
        gap = float(np.median([r["pulls"][name][1] for r in rebuilt]))
        out.write("median, hook by the %s scale: %.0f N, %.1f N/kg, hook to boom %.2f m\n" % ("trunk's" if name == "trunk" else "legs'", pull, pull / MASS_KG, gap))


if __name__ == "__main__":
    main()
