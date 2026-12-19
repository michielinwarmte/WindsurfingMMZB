"""The real stance measured on the videos' own frames (stance plan P0 step 7, second pass).

  python -I tools/stance/video_stance.py frames            pull every frame of the table below from the videos
  python -I tools/stance/video_stance.py grid <name> x0,y0,x1,y1 <step> <out.jpg>
                                                           a gridded, enlarged crop to read joints on by eye
  python -I tools/stance/video_stance.py measure           the numbers (JSON + a Markdown table) and the overlays

Written 19 December 2026. The joints are read BY EYE on gridded crops (the grid mode) and drawn back on the frame
(the overlays) so every mark can be checked; a frame that cannot be read is left out, not guessed. The first pass's
marks (.sim_output/stance/measure.py of the home folder, 19 Dec) are copied in and the hips of video 08 re-marked.

Everything is a measurement in the picture (one camera). Side views give the rake, the body's angles and heights;
views from ahead or astern give the lean. Angles are taken from the DECK'S NORMAL (the line square to the deck line
under the feet) in side views, so the board's pitch and the camera's roll drop out; from ahead or astern from the
HORIZON'S normal (the board's heel, about 1 degree on video 07, is ignored).

The sailor's height in the picture: the ankle-knee-hip-shoulder-eye path / 0.897 (that chain is 0.897 of stature;
Drillis and Contini 1966 segment shares: eye 0.936, chin 0.870, shoulder 0.818, hip 0.530, knee 0.285, ankle 0.039).
Metres are given for a 1.75 m sailor (the game's).

Out files (all ignored by git: the frames are not ours to publish):
  .sim_output/stance/frames2/<name>.png                    the frames
  .sim_output/stance/video_overlays_pass2/<name>.jpg       one overlay per frame, and sheet_<n>.jpg
  .sim_output/stance/video_stance.json, video_stance.md    the numbers
"""

import json
import math
import os
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, ".sim_output", "stance")
FRAMES = os.path.join(OUT, "frames2")
OVERLAYS = os.path.join(OUT, "video_overlays_pass2")
SOURCE = "C:/Users/Max de Dikke/source"
VIDEOS = {
    "03": SOURCE + "/WindsurfingMMZB-graphics/.sim_output/videos/03/v03.f396.mp4",
    "04": SOURCE + "/WindsurfingMMZB-graphics/.sim_output/videos/04/v04.f396.mp4",
    "05": SOURCE + "/WindsurfingMMZB-graphics/.sim_output/videos/05/v05.f396.mp4",
    "07": SOURCE + "/WindsurfingMMZB-videos/07_unknown_front_drone/original_UE9JXU4x1b4.mp4",
    "08": SOURCE + "/WindsurfingMMZB-graphics/.sim_output/videos/08/v08.f396.mp4",
    "14": SOURCE + "/WindsurfingMMZB-graphics/.sim_output/videos/14/v.f398.mp4",
}
FFMPEG = os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "ffmpeg", "ffmpeg-9.1-essentials_build",
                      "bin", "ffmpeg.exe")

STATURE_M = 1.75
EYE_CHAIN_SHARE = 0.897      # ankle-knee-hip-shoulder-eye path / stature
CHIN_BELOW_EYE = 0.936 - 0.870  # share of stature (Drillis and Contini 1966)
NOSE_BELOW_EYE = 0.025       # share of stature: the nose's tip about 4 cm under the eyes at 1.75 m (estimate)

# Marks in the frame's pixels (x right, y down), read by eye on gridded crops.
#   view: side (the board seen from the side) | ahead | astern
#   power: light | full (lightly or fully powered: the sailor's hang and the riders' words; see videos_stance.md)
#   q: the marks' quality, g good, f fair (p frames are not in this table: dropped)
#   mf, mt: mast foot, mast top (or the highest point of the mast that is seen: 'top_cut': True)
#   deck: two points on the deck line under the feet (side views); hor: two points on the horizon
#   eye, sh (shoulders' middle), hip (hip joint), kn (front knee), an (front ankle), el (front elbow), ha (hands'
#   middle), hook (harness hook); bf, bb: the boom's front (at the mast) and back (clew) ends; l1, l2: where the
#   harness lines' front and back ends sit on the boom; strap: the front footstrap's middle (side views)
F = {
    # --- first pass (19 Dec), copied; 08's hips re-marked on the hip joint (was on the shorts' lower seam)
    "v08_t2.8": dict(video="08", t=2.8, view="side", power="light", q="g",
                     mf=(128, 390), mt=(338, 65), deck=((100, 396), (190, 394)), hor=((0, 263), (360, 263)),
                     eye=(292, 304), sh=(294, 325), hip=(286, 362), kn=(232, 371), an=(182, 388), el=(268, 312),
                     ha=(245, 298)),
    "v08_t3.0": dict(video="08", t=3.0, view="side", power="light", q="f", top_cut=True,
                     mf=(45, 408), mt=(333, 8), deck=((40, 414), (120, 410)), hor=((0, 246), (360, 244)),
                     eye=(260, 304), sh=(262, 328), hip=(258, 377), kn=(182, 378), an=(118, 405), el=(232, 318),
                     ha=(190, 292)),
    "v08_t3.2": dict(video="08", t=3.2, view="side", power="light", q="f", top_cut=True,
                     mf=(14, 438), mt=(300, 0), deck=((5, 440), (100, 432)), hor=((0, 240), (360, 238)),
                     eye=(222, 297), sh=(235, 330), hip=(243, 387), kn=(165, 392), an=(85, 423), el=(200, 312),
                     ha=(165, 283)),
    "v05_t9.5": dict(video="05", t=9.5, view="side", power="full", q="f", top_cut=True,
                     mf=(95, 425), mt=(262, 5), deck=((30, 438), (150, 437)),
                     eye=(283, 308), sh=(275, 330), hip=(275, 392), kn=(205, 410), an=(152, 428), el=(245, 330),
                     ha=(212, 315), hook=(258, 360)),
    "v05_t10.5": dict(video="05", t=10.5, view="side", power="full", q="f", top_cut=True,
                      mf=(105, 435), mt=(315, 0), deck=((100, 437), (200, 442)),
                      eye=(313, 328), sh=(305, 350), hip=(300, 410), kn=(230, 425), an=(160, 440), el=(255, 340),
                      ha=(205, 315)),
    "v05_t36.0": dict(video="05", t=36.0, view="side", power="full", q="f", top_cut=True,
                      mf=(70, 465), mt=(330, 0), deck=((100, 475), (200, 478)),
                      eye=(298, 338), sh=(295, 365), hip=(305, 445), kn=(230, 452), an=(175, 470), el=(255, 350),
                      ha=(220, 318)),
    # 07 at 3.0: the first pass's body marks sat about 90 px left of the body (on its back edge; seen on a
    # gridded crop in the second pass): replaced by sailor_forces.FRONT's, and its mast line by the second pass's
    "v07_t3.0": dict(video="07", t=3.0, view="ahead", power="light", q="f", top_cut=True,
                     mf=(776, 1319), ml=(579, 800), mt=(419, 0), hor=((0, 800), (1080, 798)),
                     eye=(240, 975), sh=(235, 1060), hip=(262, 1245), kn=(470, 1330), an=(712, 1415),
                     ha=(519, 1043)),
}

# Quantities of a first-pass frame its own table called poor (p): left out of the numbers.
F["v05_t36.0"]["poor"] = ["boom", "hands", "trunk", "hip_angle"]
F["v05_t10.5"]["poor"] = ["knee"]

# --- second pass (19 Dec). 07's body marks are sailor_forces.FRONT's (26 Nov, checked against the body tracker);
# the mast's top is the highest point of the luff in the frame (the head is above the frame). 14 is an FPV drone
# behind the board (a wide lens; the sailors are near the picture's middle, where it bends lines least).
# 07's mast foot is hidden behind the board's nose: 'mf' is the lowest visible point of the luff sleeve, 'ml' the
# luff where it crosses the shore line (about the boom's height), 'mt' the luff at the frame's top edge.
NEW = {
    "v08_t2.6": dict(video="08", t=2.6, view="side", power="light", q="g",
                     mf=(150, 384), mt=(300, 99), deck=((120, 384), (200, 388)), hor=((0, 268), (360, 266)),
                     eye=(287, 307), sh=(293, 326), hip=(283, 364), kn=(233, 366), an=(197, 382), el=(268, 317),
                     ha=(243, 305)),
    "v07_t1.0": dict(video="07", t=1.0, view="ahead", power="light", q="f", top_cut=True,
                     mf=(769, 1232), ml=(522, 800), mt=(350, 0), hor=((0, 800), (1080, 798)),
                     eye=(233, 972), sh=(228, 1060), hip=(252, 1215), kn=(480, 1300), an=(683, 1368),
                     ha=(516, 988)),
    "v07_t5.0": dict(video="07", t=5.0, view="ahead", power="light", q="f", top_cut=True,
                     mf=(561, 1250), ml=(305, 800), mt=(250, 0), hor=((0, 800), (1080, 800)),
                     eye=(70, 938), sh=(60, 1038), hip=(93, 1205), kn=(310, 1280), an=(468, 1367),
                     ha=(360, 971)),
    "v14_t52": dict(video="14", t=52, view="astern", power="full", q="f",
                    mf=(694, 353), mt=(825, 75), hor=((640, 241), (900, 238)),
                    eye=(782, 283), sh=(778, 294), hip=(773, 327), an=(710, 343), ha=(740, 283)),
    # 04: from a boat on the leeward side; the sailor is behind the sail's film (no joints): the rake, and the
    # front foot (ff, the front leg's dark shape at the deck) against the mast foot as a share of the board's
    # length (nose to tail): a ratio along one line, which the view's foreshortening does not change.
    # 'aft' is a point toward the tail on the deck line (the board heads right).
    "v04_t10.0": dict(video="04", t=10.0, view="side", power="full", q="f",
                      mf=(247, 356), mt=(82, 20), deck=((142, 362), (331, 356)), aft=(100, 363),
                      nose=(331, 356), tail=(129, 364), ff=(191, 356)),
    "v04_t20.0": dict(video="04", t=20.0, view="side", power="full", q="f",
                      mf=(249, 553), mt=(22, 209), deck=((129, 567), (342, 547)), aft=(80, 571),
                      nose=(344, 547), tail=(124, 567), ff=(191, 556)),
    # 05 at 34.5 ("sit down in your harness"): the caption hides the feet and the shins: the upper body only,
    # scaled by the trunk (hip to shoulder joint = 0.288 of stature, Drillis and Contini); re-read on a 5 px grid
    "v05_t34.5": dict(video="05", t=34.5, view="side_upper", power="full", q="f", top_cut=True,
                      eye=(292, 341), sh=(305, 366), hip=(308, 429), el=(255, 362), ha=(213, 325),
                      hook=(280, 396), one_hand=True),
}
# 08's hips, re-marked on gridded crops at the thigh's axis under the waist (the first pass sat on the shorts'
# lower seam at 3.0 and 3.2); the repair round (R-pic's reading beside mine) moved 2.8 and 3.2 again
F["v08_t2.8"]["hip"] = (289, 366)
F["v08_t3.0"]["hip"] = (260, 378)
F["v08_t3.2"]["hip"] = (240, 395)
# Repair round (R-pic, 19 Dec): the deck lines. The board's top edge and its bottom edge differ in slope by 3 to 8
# degrees on 08 and 05 (the board thickens from its nose to its middle); the deck is the middle of the rail's band,
# through the deck under the front foot: 08 at 2.8 about 2 degrees nose-up (top edge 0 to 1, bottom 3 to 4), 05 at
# 9.5 about 4 (top edge 8, bottom 0). Uncertain by +-2 (08) and +-4 (05) degrees.
F["v08_t2.8"]["deck"] = ((55, 389.5), (188, 394))
F["v05_t9.5"]["deck"] = ((96, 433.2), (150, 437))
# 08 at 3.2: the eye sat about 27 px in front of the face (R-pic); the mast foot is out of the frame on the left
F["v08_t3.2"]["eye"] = (248, 306)
F["v08_t3.2"]["mf_outside"] = True
# 05 at 9.5: the front elbow re-read on a 5 px grid where the forearm's skin meets the sleeve (it sat at the hands'
# height: 156; R-pic's reading gives 146 to 148), and the eye was on the back of the head (R-pic)
F["v05_t9.5"]["el"] = (246, 334)
F["v05_t9.5"]["eye"] = (270, 313)
F.update(NEW)

# Frames looked at and dropped (the reasons are in videos_stance.md): v03_t11.0, v03_t17.0 (seen from the bow
# quarter, the sailor 60 px high), v05_t9.0 (the caption hides the feet), v05_t11.0 (the legs behind the sail),
# v08_t3.4 (the camera passes close: the front foot and the mast foot leave the frame), v14_t153 (the mast foot
# cannot be found on the board behind the sail's foot and the legs), v14_t177 (astern: the mast's picture leans
# to leeward, the camera's yaw), v07_t10.0 (not marked).


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def mid(a, b):
    return ((a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)


def joint_deg(a, b, c):
    """The angle at b between b->a and b->c, in degrees (180 = straight)."""
    u, v = sub(a, b), sub(c, b)
    cos = (u[0] * v[0] + u[1] * v[1]) / (math.hypot(*u) * math.hypot(*v))
    return math.degrees(math.acos(max(-1.0, min(1.0, cos))))


class DeckFrame:
    """Axes of a side view: 'along' the deck toward the sailor's side of the picture, 'up' square to the deck."""

    def __init__(self, deck, toward):
        d0, d1 = deck
        dx, dy = sub(d1, d0)
        n = math.hypot(dx, dy)
        self.o = d0
        self.t = (dx / n, dy / n)
        if self.t[0] * (toward[0] - d0[0]) + self.t[1] * (toward[1] - d0[1]) < 0:
            self.t = (-self.t[0], -self.t[1])
        self.n = (self.t[1], -self.t[0])
        if self.n[1] > 0:
            self.n = (-self.n[0], -self.n[1])

    def up(self, p):
        return (p[0] - self.o[0]) * self.n[0] + (p[1] - self.o[1]) * self.n[1]

    def along(self, p):
        return (p[0] - self.o[0]) * self.t[0] + (p[1] - self.o[1]) * self.t[1]

    def from_normal(self, a, b):
        """The angle of a->b from the deck's normal, + toward 'along' (toward the sailor's side)."""
        v = sub(b, a)
        return math.degrees(math.atan2(v[0] * self.t[0] + v[1] * self.t[1], v[0] * self.n[0] + v[1] * self.n[1]))


def from_horizon_normal(m, a, b):
    """Ahead/astern: the angle of a->b from the horizon's normal (or the picture's vertical), + to the picture's
    left or right as the sailor hangs (the sign is made positive toward the sailor's side)."""
    v = sub(b, a)
    roll = 0.0
    if m.get("hor"):
        h0, h1 = m["hor"]
        roll = math.atan2(h1[1] - h0[1], h1[0] - h0[0])
    # rotate the vector by -roll so the horizon is level, then the angle from straight up
    x = v[0] * math.cos(-roll) - v[1] * math.sin(-roll)
    y = v[0] * math.sin(-roll) + v[1] * math.cos(-roll)
    return math.degrees(math.atan2(x, -y))


def lerp(a, b, f):
    return (a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f)


def centre_of_mass(m):
    """The body's centre of mass from the marks (Winter 2009, table 4.1, as tools/video/sailor_forces.py):
    head and neck 8.1 % (at the eye), trunk 49.7 % (half way, hips to shoulders), both arms 10.0 % (47 % from the
    shoulder to the hands), both thighs 20.0 % (43.3 % from the hip), both shanks 9.3 % (43.3 % from the knee), both
    feet 2.9 % (at the ankle). Both legs are taken as the front leg (the back leg is hidden): an estimate."""
    parts = [(0.081, m["eye"]), (0.497, mid(m["hip"], m["sh"])), (0.100, lerp(m["sh"], m["ha"], 0.47)),
             (0.200, lerp(m["hip"], m["kn"], 0.433)), (0.093, lerp(m["kn"], m["an"], 0.433)), (0.029, m["an"])]
    total = sum(w for w, _ in parts)
    return (sum(w * p[0] for w, p in parts) / total, sum(w * p[1] for w, p in parts) / total)


def stature_px(m):
    path = dist(m["an"], m["kn"]) + dist(m["kn"], m["hip"]) + dist(m["hip"], m["sh"]) + dist(m["sh"], m["eye"])
    return path / EYE_CHAIN_SHARE


def along_body(m, p):
    """Where p sits along the trunk's own axis (hips to shoulders), from the shoulders, in pixels (+ toward the
    head). Rule 10's measure 'as the sailor sees them'."""
    ax = sub(m["sh"], m["hip"])
    n = math.hypot(*ax)
    u = (ax[0] / n, ax[1] / n)
    v = sub(p, m["sh"])
    return v[0] * u[0] + v[1] * u[1]


STRAP_SPACING_M = 0.825 - 0.235  # front and back strap of the game's 72 cm board (board_default.tres)
# The side frames' camera, degrees off square toward the bow (on the windward side), estimated from the board's
# nose-to-mast-foot length in the picture (on the height scale) against the game's 72 cm board's 0.955 m: 08 at 2.8
# reads 0.73 m (cos 0.77, 40 degrees), 05 at 9.5 0.55 m (cos 0.58, 55 degrees). Lower bounds: the height scale is
# itself short when the body hangs toward the camera. tools/graphics/stance_probe.gd's old "cam50" picture stands
# 40 degrees off square toward the bow on the windward side: the videos' side frames compare with it.
YAW_DEG = {"08": 40.0, "05": 55.0}
TRUNK_SHARE = 0.818 - 0.530  # hip joint to shoulder joint, share of stature (Drillis and Contini 1966)


def measure_upper(m):
    """A side view with the legs hidden: only what the upper body gives, scaled by the trunk's length."""
    cm = 100.0 * STATURE_M * TRUNK_SHARE / dist(m["sh"], m["hip"])
    return {
        "hands_over_eyes_body_cm": (along_body(m, m["ha"]) - along_body(m, m["eye"])) * cm,
        "hands_along_trunk_torso": along_body(m, m["ha"]) / dist(m["sh"], m["hip"]),
        "arm_to_trunk": joint_deg(m["hip"], m["sh"], m["ha"]),
    }


def measure_side(m):
    r = {}
    if not m.get("an"):  # the rig only
        deck = DeckFrame(m["deck"], m["aft"])
        r = {"rake": deck.from_normal(m["mf"], m["mt"])}
        if m.get("nose") and m.get("ff"):
            board = abs(deck.along(m["nose"]) - deck.along(m["tail"]))
            r["mastfoot_to_front_foot_board"] = abs(deck.along(m["ff"]) - deck.along(m["mf"])) / board
        return r
    deck = DeckFrame(m["deck"], m["sh"])
    leg = dist(m["an"], m["kn"]) + dist(m["kn"], m["hip"])
    H = stature_px(m)
    cm = 100.0 * STATURE_M / H  # centimetres per pixel at 1.75 m
    # the sailor stands aft of the mast in every side view, so 'along' points aft: rake back is positive
    r["rake"] = deck.from_normal(m["mf"], m["mt"])
    if m.get("ha"):
        r["boom_share"] = deck.up(m["ha"]) / H
        r["boom_m"] = r["boom_share"] * STATURE_M
    r["hang"] = deck.from_normal(m["an"], mid(m["hip"], m["sh"]))
    # the game's hang is to the body's centre of mass: the same here, with the front leg's marks for both legs
    r["hang_com"] = deck.from_normal(m["an"], centre_of_mass(m))
    r["hips_up_leg"] = (deck.up(m["hip"]) - deck.up(m["an"])) / leg
    r["hips_out_leg"] = (deck.along(m["hip"]) - deck.along(m["an"])) / leg
    r["trunk"] = deck.from_normal(m["hip"], m["sh"])
    if m.get("ha"):
        r["hands_over_eyes_cm"] = (deck.up(m["ha"]) - deck.up(m["eye"])) * cm
        # rule 10 along the body: the hands against the eyes on the trunk's own axis, and the arm's angle to it
        r["hands_over_eyes_body_cm"] = (along_body(m, m["ha"]) - along_body(m, m["eye"])) * cm
        # the probe's own column: the hands over the shoulders square to the deck, in trunk lengths
        r["hands_over_shoulders_torso"] = (deck.up(m["ha"]) - deck.up(m["sh"])) / dist(m["sh"], m["hip"])
        r["hands_along_trunk_torso"] = along_body(m, m["ha"]) / dist(m["sh"], m["hip"])
        r["arm_to_trunk"] = joint_deg(m["hip"], m["sh"], m["ha"])
    if m.get("hook") and m.get("ha"):  # the hands to the hook, square to the deck
        r["loop_cm"] = (deck.up(m["ha"]) - deck.up(m["hook"])) * cm
    # the mast foot against the front strap: the front ankle stands over the strap (the strap holds the foot's
    # middle, about 5 cm ahead of the ankle: an estimate), along the deck; foreshortened when the view is not square
    if not m.get("mf_outside"):  # a mast foot outside the frame is an extrapolation: no measurement
        r["mastfoot_to_front_ankle_cm"] = (deck.along(m["an"]) - deck.along(m["mf"])) * cm
    # the probe's own hips (tools/graphics/stance_probe.gd): the hips' middle against BOTH ankles' middle, in the
    # mean leg's length. Only the front leg is seen: the back ankle is taken 0.59 m aft of the front one (the game's
    # 72 cm board's straps, front 0.825 and back 0.235 m from the tail: an estimate for the riders' boards),
    # foreshortened by the view's yaw like the deck (YAW below); its height is the deck's, so "up" is unchanged.
    yaw = YAW_DEG.get(m["video"])
    if yaw is not None:
        half_px = 0.5 * STRAP_SPACING_M * math.cos(math.radians(yaw)) * 100.0 / cm
        r["hips_out_leg_probe"] = (deck.along(m["hip"]) - (deck.along(m["an"]) + half_px)) / leg
    if m.get("bf") and m.get("bb") and m.get("l1"):
        boom = dist(m["bf"], m["bb"])
        r["line_front_share"] = dist(m["bf"], m["l1"]) / boom
        if m.get("l2"):
            r["line_back_share"] = dist(m["bf"], m["l2"]) / boom
    return r


def measure_ahead(m):
    r = {}
    # positive toward the sailor's (windward) side: the picture's left when he stands left of the mast foot
    sign = -1.0 if m["sh"][0] < m["mf"][0] else 1.0
    r["lean"] = sign * from_horizon_normal(m, m["mf"], m["mt"])
    if m.get("ml"):  # the lower mast alone (round 1's front_view.py fitted the luff sleeve: this part)
        r["lean_lower"] = sign * from_horizon_normal(m, m["mf"], m["ml"])
    if m.get("an") and m.get("hip"):
        r["hang_img"] = sign * from_horizon_normal(m, m["an"], mid(m["hip"], m["sh"]))
    if m.get("hip"):
        r["trunk_img"] = sign * from_horizon_normal(m, m["hip"], m["sh"])
    if m.get("bf") and m.get("bb") and m.get("l1"):
        boom = dist(m["bf"], m["bb"])
        r["line_front_share"] = dist(m["bf"], m["l1"]) / boom
        if m.get("l2"):
            r["line_back_share"] = dist(m["bf"], m["l2"]) / boom
    return r


POOR_KEYS = {
    "boom": ("boom_share", "boom_m"),
    "hands": ("hands_over_eyes_cm", "hands_over_eyes_body_cm", "hands_over_shoulders_torso",
              "hands_along_trunk_torso", "arm_to_trunk"),
    "trunk": ("trunk",),
    "hip_angle": ("hip_angle",),
    "knee": ("knee_front",),
}


def measure(m):
    if m["view"] == "side":
        r = measure_side(m)
    elif m["view"] == "side_upper":
        r = measure_upper(m)
    else:
        r = measure_ahead(m)
    if m.get("kn") and m.get("an") and m.get("hip"):
        r["knee_front"] = joint_deg(m["hip"], m["kn"], m["an"])
    if m.get("hip") and m.get("kn"):
        r["hip_angle"] = joint_deg(m["sh"], m["hip"], m["kn"])
    if m.get("el") and m.get("ha"):
        r["elbow_front"] = joint_deg(m["sh"], m["el"], m["ha"])
    for part in m.get("poor", []):
        for key in POOR_KEYS[part]:
            r.pop(key, None)
    if m["view"] in ("ahead", "astern"):  # joints seen from ahead are foreshortened: kept apart, not in the targets
        for key in ("knee_front", "hip_angle", "elbow_front"):
            if key in r:
                r[key + "_img"] = r.pop(key)
    return {k: round(v, 3) for k, v in r.items()}


# The Markdown table: one row per frame, the scoreboard's names where it has them
COLUMNS = [
    ("rake", "rake", "%.0f"), ("lean", "lean (as seen)", "%.0f"), ("lean_lower", "lean, lower mast (as seen)", "%.0f"),
    ("boom_m", "boom m", "%.2f"),
    ("boom_share", "boom / height", "%.2f"), ("hang", "hang deg (ankle to mid-trunk)", "%.0f"),
    ("hang_com", "hang deg (ankle to centre of mass)", "%.0f"), ("hang_img", "hang (as seen)", "%.0f"),
    ("hands_over_eyes_cm", "hands over eyes cm (deck)", "%+.0f"),
    ("hands_over_eyes_body_cm", "hands over eyes cm (body)", "%+.0f"),
    ("hands_over_shoulders_torso", "hands over shoulders (torso)", "%+.2f"),
    ("hands_along_trunk_torso", "hands along trunk (torso)", "%+.2f"), ("arm_to_trunk", "arm to trunk", "%.0f"),
    ("elbow_front", "elbow f", "%.0f"), ("hips_up_leg", "hips up (leg)", "%.2f"),
    ("hips_out_leg", "hips out (leg)", "%.2f"), ("hips_out_leg_probe", "hips out (leg), the probe's definition", "%.2f"), ("trunk", "trunk deg", "%.0f"), ("trunk_img", "trunk (as seen)", "%.0f"),
    ("hip_angle", "hip angle", "%.0f"), ("knee_front", "knee f", "%.0f"), ("loop_cm", "loop cm", "%.0f"),
    ("mastfoot_to_front_ankle_cm", "mast foot to front ankle cm", "%.0f"),
    ("mastfoot_to_front_foot_board", "mast foot to front foot (board lengths)", "%.2f"),
]


def ranges_by_power(res):
    """Per quantity and power: the range, the median and the frames it comes from (a Markdown table)."""
    lines = ["| quantity | lightly powered: range (median, n) | frames | fully powered: range (median, n) | frames |",
             "|---|---|---|---|---|"]
    for key, label, fmt in COLUMNS:
        cells = [label]
        for power in ("light", "full"):
            vals = sorted((r[key], n) for n, r in res.items() if key in r and r["power"] == power)
            if not vals:
                cells += ["-", "-"]
                continue
            nums = [v for v, _ in vals]
            med = nums[len(nums) // 2] if len(nums) % 2 else 0.5 * (nums[len(nums) // 2 - 1] + nums[len(nums) // 2])
            cells.append("%s to %s (%s, %d)" % (fmt % nums[0], fmt % nums[-1], fmt % med, len(nums)))
            cells.append(", ".join(n for _, n in vals))
        lines.append("| " + " | ".join(cells) + " |")
    return "\n".join(lines) + "\n"


RIDERS = {"08": "rider of 08 (Bonaire)", "05": "rider of 05 (the coach)", "07": "rider of 07",
          "04": "rider of 04", "14": "riders of 14 (PWA)"}


def _span(vals, fmt):
    nums = sorted(vals)
    n = len(nums)
    med = nums[n // 2] if n % 2 else 0.5 * (nums[n // 2 - 1] + nums[n // 2])
    return "%s to %s (%s, %d)" % (fmt % nums[0], fmt % nums[-1], fmt % med, n)


def ranges(res):
    """Per quantity, pooled over every frame (the light/full split was really two riders), with one line per
    rider: the range (median, n) and the frames."""
    lines = ["| quantity | all frames: range (median, n) | per rider | frames |", "|---|---|---|---|"]
    for key, label, fmt in COLUMNS:
        rows = [(r[key], n) for n, r in res.items() if key in r]
        if not rows:
            continue
        per = []
        for video, rider in RIDERS.items():
            vals = [v for v, n in rows if n.startswith("v" + video + "_")]
            if vals:
                per.append("%s: %s" % (rider, _span(vals, fmt)))
        lines.append("| %s | %s | %s | %s |" % (label, _span([v for v, _ in rows], fmt), "; ".join(per),
                                                ", ".join(n for _, n in sorted(rows, key=lambda x: x[1]))))
    return "\n".join(lines) + "\n"


def table(res):
    lines = ["| frame | view | power | q | " + " | ".join(c[1] for c in COLUMNS) + " |",
             "|---" * (4 + len(COLUMNS)) + "|"]
    for name, r in res.items():
        cells = [name, r["view"], r["power"], r["q"] + (" top cut" if r["top_cut"] else "")]
        cells += [(fmt % r[key]) if key in r else "" for key, _, fmt in COLUMNS]
        lines.append("| " + " | ".join(cells) + " |")
    return "\n".join(lines) + "\n"


# ---- frames, grid, overlays

def frame_path(name):
    return os.path.join(FRAMES, name + ".png")


def pull_frames():
    os.makedirs(FRAMES, exist_ok=True)
    for name, m in F.items():
        out = frame_path(name)
        if os.path.exists(out):
            continue
        cmd = [FFMPEG, "-v", "error", "-y", "-ss", str(m["t"]), "-i", VIDEOS[m["video"]], "-frames:v", "1", out]
        subprocess.run(cmd, check=True)
        print("pulled", name)


def grid(name, box, step, out):
    x0, y0, x1, y1 = box
    im = Image.open(frame_path(name)).convert("RGB").crop((x0, y0, x1, y1))
    s = 900.0 / max(x1 - x0, y1 - y0)
    im = im.resize((int((x1 - x0) * s), int((y1 - y0) * s)), Image.LANCZOS)
    dr = ImageDraw.Draw(im)
    for x in range((x0 // step + 1) * step, x1, step):
        X = (x - x0) * s
        dr.line([(X, 0), (X, im.size[1])], fill=(255, 255, 0) if x % (step * 5) == 0 else (150, 150, 0), width=1)
        dr.text((X + 2, 2), str(x), fill=(255, 255, 0))
    for y in range((y0 // step + 1) * step, y1, step):
        Y = (y - y0) * s
        dr.line([(0, Y), (im.size[0], Y)], fill=(255, 255, 0) if y % (step * 5) == 0 else (150, 150, 0), width=1)
        dr.text((2, Y + 2), str(y), fill=(255, 255, 0))
    im.save(out, quality=90)


def overlay(name, m, r):
    im = Image.open(frame_path(name)).convert("RGB")
    dr = ImageDraw.Draw(im)
    s = max(1, round(im.size[1] / 640))
    if m.get("mf") and m.get("mt"):
        dr.line([m["mf"], m["mt"]], fill=(255, 0, 0), width=2 * s)
    if m.get("deck"):
        dr.line(list(m["deck"]), fill=(0, 255, 255), width=2 * s)
    if m.get("hor"):
        dr.line(list(m["hor"]), fill=(0, 0, 255), width=s)
    chain = [m[k] for k in ("an", "kn", "hip", "sh", "eye") if m.get(k)]
    if len(chain) > 1:
        dr.line(chain, fill=(0, 255, 0), width=2 * s)
    if m.get("el") and m.get("ha"):
        dr.line([m["sh"], m["el"], m["ha"]], fill=(255, 0, 255), width=2 * s)
    if m.get("bf") and m.get("bb"):
        dr.line([m["bf"], m["bb"]], fill=(255, 128, 0), width=s)
    for k in ("eye", "sh", "hip", "kn", "an", "el", "ha", "hook", "mf", "ml", "mt", "ff", "nose", "tail", "bf", "bb", "l1", "l2"):
        if m.get(k):
            x, y = m[k]
            dr.ellipse([x - 3 * s, y - 3 * s, x + 3 * s, y + 3 * s], outline=(255, 255, 0), width=s)
            dr.text((x + 4 * s, y - 4 * s), k, fill=(255, 255, 0))
    dr.text((5, 5), "%s %s %s q=%s" % (name, m["view"], m["power"], m["q"]), fill=(255, 0, 0))
    os.makedirs(OVERLAYS, exist_ok=True)
    big = im
    if big.size[0] > 1920:
        big = big.resize((1920, int(big.size[1] * 1920 / big.size[0])))
    big.save(os.path.join(OVERLAYS, name + ".jpg"), quality=88)
    return im


def sheets(tiles):
    """Sheets of four overlays, each 640 px high, at most 1920 px wide."""
    scaled = [t.resize((int(t.size[0] * 640 / t.size[1]), 640)) for t in tiles]
    rows, row, width = [], [], 0
    for t in scaled:
        if row and width + t.size[0] > 1920:
            rows.append(row)
            row, width = [], 0
        row.append(t)
        width += t.size[0]
    if row:
        rows.append(row)
    for i, row in enumerate(rows):
        sheet = Image.new("RGB", (sum(t.size[0] for t in row), 640))
        x = 0
        for t in row:
            sheet.paste(t, (x, 0))
            x += t.size[0]
        sheet.save(os.path.join(OVERLAYS, "sheet_%d.jpg" % (i + 1)), quality=88)


def main():
    args = sys.argv[1:]
    if not args or args[0] == "frames":
        pull_frames()
        return
    if args[0] == "grid":
        grid(args[1], [int(v) for v in args[2].split(",")], int(args[3]), args[4])
        return
    pull_frames()
    res, tiles = {}, []
    for name, m in F.items():
        r = measure(m)
        r.update(view=m["view"], power=m["power"], q=m["q"], top_cut=bool(m.get("top_cut")))
        res[name] = r
        tiles.append(overlay(name, m, r))
        print(name, r)
    sheets(tiles)
    with open(os.path.join(OUT, "video_stance.json"), "w") as f:
        json.dump(res, f, indent=1)
    with open(os.path.join(OUT, "video_stance.md"), "w") as f:
        f.write(table(res) + "\n" + ranges(res))
    print(table(res))
    print(ranges(res))


if __name__ == "__main__":
    main()
