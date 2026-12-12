"""How far out can a sailor's centre of mass hang, with the feet in the straps and the hands on the boom?

  python -I Documentation/reports/science/tools/sailor_segments.py            the tables of sailor.md
  python -I Documentation/reports/science/tools/sailor_segments.py --height 1.80 --feet-out 0.40

The body is a chain of segments in the plane across the board (y to windward, z up, from the mast
foot on the centreline at the height of the deck under the feet): shank, thigh, trunk with the
head, upper arm, forearm with the hand. The feet stand at --feet-out from the centreline, the
hands hold the boom, and the joints bend only the way a body's joints do. This is the loop that
Hou et al. 2024 (the foil performance model on the shelf, section 2.1.3, equation 4) close: the
body's segments from the footstrap to the hands and back along the rig. Like theirs, the script
looks for the pose that puts the centre of mass furthest from the centreline: that distance times
the weight is the most a body can hold against the sail. It does so by trying every pose on a
grid (no solver that might stop at a local best), then once more on a finer grid around the best.

The body's numbers:
- masses and where each segment's own centre sits: de Leva 1996 (Journal of Biomechanics 29,
  1223 to 1230), table 4, men, read from the open copy of the table in BMClab's notes
  (github.com/BMClab/BMC, data/BSP_ZdeLeva.txt): head 6.94 %, trunk 43.46 % (44.86 % of the way
  down from the top of the breastbone to the hips), upper arm 2.71 % (57.72 % from the shoulder),
  forearm 1.62 % (45.74 % from the elbow), hand 0.61 %, thigh 14.16 % (40.95 % from the hip),
  shank 4.33 % (43.95 % from the knee), foot 1.37 %. Two arms and two legs: 100 % together.
- lengths as shares of the body height: Winter 2009 (Biomechanics and Motor Control of Human
  Movement, figure 4.1, after Drillis and Contini 1966), the shares tools/video/sailor_forces.py
  already uses: ankle 0.039, knee 0.285, hip 0.530 and shoulder 0.818 of the height above the
  soles; upper arm 0.186, forearm 0.146, the middle of the grip 0.054 beyond the wrist (half the
  hand's 0.108). These are quoted from the textbook's figure as widely reproduced and were not
  read again here; --arm-share runs another arm length (Hou's figure 7a: 0.6 m on 1.80 m, 0.333).
- the head's centre 0.112 of the height above the shoulders, in line with the trunk (de Leva:
  59.76 % of the head's 0.117 below the top).
The joints' ranges are this script's own, from what a knee, a hip, a shoulder and an elbow do
(Hou et al. give theirs no numbers): the knee bends 0 to 140 degrees and never backwards, the hip
folds the trunk 10 degrees back to 120 degrees forward of the thigh, the elbow bends 0 to 145
degrees, the upper arm swings from 30 degrees behind the trunk to straight overhead.
"""

import argparse
import math
import sys

import numpy as np

MASS = dict(head=0.0694, trunk=0.4346, upper_arm=2 * 0.0271, forearm=2 * 0.0162, hand=2 * 0.0061,
            thigh=2 * 0.1416, shank=2 * 0.0433, foot=2 * 0.0137)
ANKLE, KNEE, HIP, SHOULDER = 0.039, 0.285, 0.530, 0.818
UPPER_ARM, FOREARM, GRIP = 0.186, 0.146, 0.054
HEAD_ABOVE_SHOULDER = 0.112
KNEE_MAX, HIP_MIN, HIP_MAX, ELBOW_MAX = 140.0, -10.0, 120.0, 145.0
SHOULDER_MIN, SHOULDER_MAX = -30.0, 180.0


class Body:
    def __init__(self, height, arm_share=None):
        self.height = height
        self.shank = (KNEE - ANKLE) * height
        self.thigh = (HIP - KNEE) * height
        self.trunk = (SHOULDER - HIP) * height
        self.ankle = ANKLE * height
        self.head = HEAD_ABOVE_SHOULDER * height
        scale = 1.0 if arm_share is None else arm_share / (UPPER_ARM + FOREARM + GRIP)
        self.upper_arm = UPPER_ARM * height * scale
        self.forearm = (FOREARM + GRIP) * height * scale       # elbow to the middle of the grip
        self.forearm_only = FOREARM * height * scale

    def standing_com_share(self):
        """The centre of mass above the soles, standing straight with the arms down, as a share of the height."""
        h = self.height
        z = MASS["foot"] * 0.5 * self.ankle
        z += MASS["shank"] * (KNEE * h - 0.4395 * self.shank)
        z += MASS["thigh"] * (HIP * h - 0.4095 * self.thigh)
        z += MASS["trunk"] * (SHOULDER * h - 0.4486 * self.trunk)
        z += MASS["head"] * (SHOULDER * h + self.head)
        z += MASS["upper_arm"] * (SHOULDER * h - 0.5772 * self.upper_arm)
        z += MASS["forearm"] * (SHOULDER * h - self.upper_arm - 0.4574 * self.forearm_only)
        z += MASS["hand"] * (SHOULDER * h - self.upper_arm - self.forearm)
        return z / h


def unit(angle):
    return np.stack([np.cos(angle), np.sin(angle)], axis=-1)


def poses(body, feet, hand, shank_deg, knee_deg, hip_deg, clear_m, hook=None):
    """Every pose on the grid: the centre of mass and what makes each pose possible or not.

    Angles are from the level line to windward, anticlockwise seen from ahead with windward to the
    right (90 = straight up). The sailor faces the sail: the front of the body is the side turned
    to the board. The knee bends so that the thigh lies further back than the shank, the hip so
    that the trunk comes forward of the thigh.
    """
    a1, k, h = np.meshgrid(np.radians(shank_deg), np.radians(knee_deg), np.radians(hip_deg), indexing="ij")
    a2 = a1 - k
    a3 = a2 + h
    ankle = np.array(feet) + np.array([0.0, body.ankle])
    knee = ankle + body.shank * unit(a1)
    hip = knee + body.thigh * unit(a2)
    shoulder = hip + body.trunk * unit(a3)
    head = shoulder + body.head * unit(a3)
    to_hand = np.array(hand) - shoulder
    dist = np.linalg.norm(to_hand, axis=-1)
    reach = body.upper_arm + body.forearm
    ok = (dist <= reach) & (dist >= abs(body.upper_arm - body.forearm) + 1e-6)
    d = np.clip(dist, 1e-6, reach)
    # The elbow: the two-link triangle from the shoulder to the hand. The elbow's bend (0 = straight).
    cos_elbow = np.clip((body.upper_arm ** 2 + body.forearm ** 2 - d ** 2) / (2 * body.upper_arm * body.forearm), -1, 1)
    elbow_bend = math.pi - np.arccos(cos_elbow)
    cos_at_shoulder = np.clip((body.upper_arm ** 2 + d ** 2 - body.forearm ** 2) / (2 * body.upper_arm * d), -1, 1)
    line = np.arctan2(to_hand[..., 1], to_hand[..., 0])
    # The forearm turns clockwise from the upper arm when the elbow bends the way an elbow does
    # (the hand comes up toward the head), so the upper arm lies anticlockwise of the line to the hand.
    a4 = line + np.arccos(cos_at_shoulder)
    a5 = a4 - elbow_bend
    elbow = shoulder + body.upper_arm * unit(a4)
    wrist_share = body.forearm_only / body.forearm
    shoulder_swing = np.degrees((a3 + math.pi - a4 + math.pi) % (2 * math.pi) - math.pi)
    ok &= (np.degrees(elbow_bend) <= ELBOW_MAX) & (shoulder_swing >= SHOULDER_MIN) & (shoulder_swing <= SHOULDER_MAX)
    # Nothing hangs lower than the hips may: the hips stay clear_m above the deck under the feet, the
    # knees, the shoulders and the head stay above that deck (or above the hips' line if that is lower).
    floor_m = min(clear_m, 0.0)
    ok &= (hip[..., 1] >= clear_m) & (shoulder[..., 1] >= floor_m) & (head[..., 1] >= floor_m) & (knee[..., 1] >= floor_m)
    com = MASS["foot"] * (np.array(feet) + np.array([0.0, 0.5 * body.ankle]))
    com = com + MASS["shank"] * (knee - 0.4395 * body.shank * unit(a1))
    com = com + MASS["thigh"] * (hip - 0.4095 * body.thigh * unit(a2))
    com = com + MASS["trunk"] * (shoulder - 0.4486 * body.trunk * unit(a3))
    com = com + MASS["head"] * head
    com = com + MASS["upper_arm"] * (shoulder + 0.5772 * body.upper_arm * unit(a4))
    com = com + MASS["forearm"] * (elbow + 0.4574 * body.forearm_only * unit(a5))
    com = com + MASS["hand"] * (elbow + body.forearm * unit(a5))
    if hook is not None:
        # Hooked in: the hook sits on the front of the trunk, hook["up"] above the hips along the
        # trunk and hook["front"] in front of it, and the line holds it hook["line"] from the boom.
        front = np.stack([-np.sin(a3), np.cos(a3)], axis=-1)
        at = hip + hook["up"] * unit(a3) + hook["front"] * front
        gap = np.linalg.norm(np.array(hand) - at, axis=-1)
        ok &= np.abs(gap - hook["line"]) <= hook["slack"]
    return dict(ok=ok, com=com, hip=hip, knee=knee, shoulder=shoulder, elbow_bend=np.degrees(elbow_bend),
                a1=np.degrees(a1), knee_bend=np.degrees(k), hip_fold=np.degrees(h), ankle=ankle, wrist_share=wrist_share)


def furthest(body, feet, hand, clear_m, hook=None, straight_legs=False):
    """The pose with the centre of mass furthest to windward: a coarse grid, then a fine one around the best."""
    shank = np.arange(0.0, 130.01, 2.0)
    knee = np.array([0.0]) if straight_legs else np.arange(0.0, KNEE_MAX + 0.01, 2.0)
    hip = np.arange(HIP_MIN, HIP_MAX + 0.01, 2.0)
    best = None
    for step in (2.0, 0.25):
        p = poses(body, feet, hand, shank, knee, hip, clear_m, hook)
        y = np.where(p["ok"], p["com"][..., 0], -np.inf)
        i = np.unravel_index(np.argmax(y), y.shape)
        if not np.isfinite(y[i]):
            return best
        best = dict(out=float(p["com"][i][0]), up=float(p["com"][i][1]), shank=float(p["a1"][i]),
                    knee=float(p["knee_bend"][i]), hip=float(p["hip_fold"][i]), hip_up=float(p["hip"][i][1]),
                    hip_out=float(p["hip"][i][0]), elbow=float(p["elbow_bend"][i]),
                    shoulder=(float(p["shoulder"][i][0]), float(p["shoulder"][i][1])))
        if step == 0.25:
            break
        span = 2.0
        shank = np.clip(np.arange(best["shank"] - span, best["shank"] + span + 0.01, 0.25), 0.0, 130.0)
        if not straight_legs:
            knee = np.clip(np.arange(best["knee"] - span, best["knee"] + span + 0.01, 0.25), 0.0, KNEE_MAX)
        hip = np.clip(np.arange(best["hip"] - span, best["hip"] + span + 0.01, 0.25), HIP_MIN, HIP_MAX)
    return best


def hand_point(boom_up_m, rig_lean_deg, rake_deg=0.0, to_leeward_m=0.0, foot_up_m=0.0):
    """Where the hands hold the boom, across the board: the boom boom_up_m up the mast, the mast
    raked aft and leaned to windward, the hands to_leeward_m off the mast's own plane (a boom that
    points to leeward of the centreline carries the hands with it)."""
    lean = math.radians(rig_lean_deg)
    up = boom_up_m * math.cos(math.radians(rake_deg))
    return (up * math.sin(lean) - to_leeward_m * math.cos(lean), foot_up_m + up * math.cos(lean) + to_leeward_m * math.sin(lean))


def row(label, best, feet_out, mass):
    if best is None:
        return "%-34s  the hands do not reach the boom" % label
    line_deg = math.degrees(math.atan2(best["out"] - feet_out, best["up"]))
    return "%-34s %5.2f  %5.2f   %5.2f   %5.0f   %5.2f   %4.0f  %4.0f  %4.0f   %5.0f" % (
        label, best["out"], best["out"] - feet_out, best["up"], line_deg, best["hip_up"], best["knee"], best["hip"],
        best["elbow"], mass * 9.81 * best["out"])


HEAD = ("%-34s %5s  %5s   %5s   %5s   %5s   %4s  %4s  %4s   %5s\n" % (
    "", "out", "from", "up", "body", "hips", "knee", "hip", "elbow", "weight's") +
        "%-34s %5s  %5s   %5s   %5s   %5s   %4s  %4s  %4s   %5s" % (
    "", "m", "feet", "m", "line", "up m", "bend", "fold", "bend", "N m"))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--height", type=float, default=1.75)
    ap.add_argument("--mass", type=float, default=85.0)
    ap.add_argument("--feet-out", type=float, default=0.22)
    ap.add_argument("--boom", type=float, default=1.50)
    ap.add_argument("--arm-share", type=float, default=None)
    ap.add_argument("--paper", action="store_true", help="the check against Hou et al. 2024, figure 7b")
    args = ap.parse_args()
    if args.paper:
        return paper_check()
    out = sys.stdout
    body = Body(args.height, args.arm_share)
    feet = (args.feet_out, 0.0)
    out.write("Body %.2f m, %.0f kg; feet %.2f m out; boom %.2f m up the mast.\n" % (args.height, args.mass, args.feet_out, args.boom))
    out.write("Segments (m): shank %.3f, thigh %.3f, trunk %.3f, upper arm %.3f, forearm to the grip %.3f; reach of the arm %.3f\n" % (
        body.shank, body.thigh, body.trunk, body.upper_arm, body.forearm, body.upper_arm + body.forearm))
    out.write("Standing straight, arms down: the centre of mass at %.3f of the height (the game: 0.57)\n\n" % body.standing_com_share())
    out.write("Columns: the centre of mass out from the centreline, out from the feet, up from the deck under the feet;\n"
              "the line from the feet to the centre of mass (degrees from upright); the hips' height; the knee's,\n"
              "the hip's and the elbow's bend (degrees); the weight's moment about the centreline.\n\n")

    out.write("1. The rig's lean to windward (boom along the centreline, mast not raked, hips at least 0.30 m up)\n" + HEAD + "\n")
    for lean in (0, 5, 10, 15, 20, 25, 30, 35, 40, 45):
        best = furthest(body, feet, hand_point(args.boom, lean), 0.30)
        out.write(row("rig lean %2d deg" % lean, best, args.feet_out, args.mass) + "\n")

    out.write("\n2. How low the hips may hang (rig lean 25 deg)\n" + HEAD + "\n")
    for clear in (0.0, 0.1, 0.2, 0.3, 0.4, 0.5):
        best = furthest(body, feet, hand_point(args.boom, 25), clear)
        out.write(row("hips at least %.1f m up" % clear, best, args.feet_out, args.mass) + "\n")

    out.write("\n3. Legs kept straight, as on the video (hips at least 0.30 m up)\n" + HEAD + "\n")
    for lean in (15, 25, 35, 45):
        best = furthest(body, feet, hand_point(args.boom, lean), 0.30, straight_legs=True)
        out.write(row("rig lean %2d deg, straight legs" % lean, best, args.feet_out, args.mass) + "\n")

    out.write("\n4. The mast raked aft and the hands off the mast's plane (rig lean 25 deg, hips at least 0.30 m up)\n" + HEAD + "\n")
    for rake, lee in ((0, 0.0), (17, 0.0), (31, 0.0), (0, 0.15), (0, 0.30), (17, 0.15), (31, 0.15)):
        best = furthest(body, feet, hand_point(args.boom, 25, rake, lee), 0.30)
        out.write(row("rake %2d deg, hands %.2f m to lee" % (rake, lee), best, args.feet_out, args.mass) + "\n")

    out.write("\n5. The boom's height (rig lean 25 deg, hips at least 0.30 m up)\n" + HEAD + "\n")
    for boom in (1.30, 1.40, 1.50, 1.60):
        best = furthest(body, feet, hand_point(boom, 25), 0.30)
        out.write(row("boom %.2f m" % boom, best, args.feet_out, args.mass) + "\n")

    out.write("\n6. Hooked in: the hook on the front of the trunk, held a line's length from the boom (the line within 0.02 m).\n"
              "   Max's lines put the hook 0.30 to 0.40 m from the boom. Rig lean 25 deg, hips at least 0.20 m up.\n" + HEAD + "\n")
    for rake in (0, 31):
        for line in (0.35, 0.40, 0.45, 0.55):
            hook = dict(up=0.10, front=0.12, line=line, slack=0.02)
            best = furthest(body, feet, hand_point(args.boom, 25, rake), 0.20, hook=hook)
            out.write(row("rake %2d deg, hook %.2f m from boom" % (rake, line), best, args.feet_out, args.mass) + "\n")
    out.write("   (the hook 0.10 m above the hips and 0.12 m in front of them; 0.05 m above and 0.20 m in front, a hook that\n"
              "   stands off the body, gives 0.03 to 0.06 m more at the short lines)\n")

    out.write("\n7. The hands where video 07 has them, from the front ankle (video_body_scale.py): 0.23 m to windward and 0.92 m up\n"
              "   on the body rebuilt from real lengths; 0.54 m and 1.22 m by the trunk's scale\n" + HEAD + "\n")
    for label, across, up in (("rebuilt: 0.23 m out, 0.92 m up", 0.23, 0.92), ("trunk's scale: 0.54 m out, 1.22 m up", 0.54, 1.22)):
        best = furthest(body, feet, (args.feet_out + across, up + body.ankle), 0.20)
        out.write(row(label, best, args.feet_out, args.mass) + "\n")


def paper_check():
    """Hou et al. 2024, figure 7b: the largest moment arm about the mast joint against the sail's roll
    toward the sailor, for a 1.80 m body. Read off the chart: 1.25 m at 0 degrees, 1.40 at 10, 1.52 at
    20, 1.63 at 30, 1.74 at 40, 1.83 at 50, 1.90 at 60. The paper gives no distance from the footstrap
    to the mast joint, no boom height and no joint ranges, so only the curve's rise can be compared:
    how much further out the centre of mass comes as the rig leans over. A foil board flies well clear
    of the water, so the hips may hang below the deck here."""
    out = sys.stdout
    chart = {0: 1.25, 10: 1.40, 20: 1.52, 30: 1.63, 40: 1.74, 50: 1.83, 60: 1.90}
    out.write("The paper's body (1.80 m), the rise of the largest moment arm with the rig's lean, from the lean of 0\n")
    out.write("%-44s" % "" + "".join("%7d" % a for a in chart) + "   deg\n")
    out.write("%-44s" % "the paper's chart (figure 7b)" + "".join("%7.2f" % (chart[a] - chart[0]) for a in chart) + "\n")
    for label, arm, boom, clear in (("this script, arm 0.675 m, boom 1.50 m", None, 1.50, -1.0),
                                    ("this script, the paper's arm 0.60 m, boom 1.50", 0.333, 1.50, -1.0),
                                    ("this script, the paper's arm, boom 1.60 m", 0.333, 1.60, -1.0),
                                    ("this script, the paper's arm, hips above deck", 0.333, 1.50, 0.0)):
        body = Body(1.80, arm)
        first = None
        cells = ""
        for a in chart:
            best = furthest(body, (0.0, 0.0), hand_point(boom, a), clear)
            if first is None:
                first = best["out"]
            cells += "%7.2f" % (best["out"] - first)
        out.write("%-44s" % label + cells + "   (from the feet at 0 deg: %.2f m)\n" % first)


if __name__ == "__main__":
    main()
