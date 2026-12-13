"""Video 07 scaled by a known length: the board's width (NEXT_PLAN.md step 5, S2).

  python -I Documentation/reports/science/tools/video07_board_scale.py

sailor_forces.py (tools/video) scales the rider's joints by the trunk (shoulder to hip = 0.50 m) and gets
the centre of mass 1.03 m out from the front ankle; video_body_scale.py showed the trunk is the segment
the picture shortens and rebuilt the body from real lengths (0.69 m). This script uses a length that
does not belong to the body: the board, 72 cm wide (Documentation/reports/video/INDEX.md, video 07: a
72 cm board and a 7.4 race sail).

The board's width was read by eye on 13 December 2026 on the four frames sailor_forces.py uses
(1, 3, 5 and 7 s of original_UE9JXU4x1b4.mp4, 1080 x 1920, re-fetched that day), on labelled grids
(tools/video/grid_overlay.py --step 10 --scale 2.0): the two ends of the board's dark outline, seen from
ahead, about +-8 pixels each. The camera looks along the board (the mast foot sits 150 pixels from the
front ankle, about the 0.28 m from the windward rail to the centreline at this scale), so the outline's
long axis is the board's widest section. The widest section of a slalom board is a little ahead of the
back foot, so the rider is a little further from the camera than the ruler: the body's true scale is the
same or a few per cent smaller, and the distances below the same or a few per cent longer.

The joints are sailor_forces.py's (sf.FRONT), the centre of mass its segment model (Winter 2009).
"""

import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "..", "..", "tools", "video"))
import sailor_forces as sf  # noqa: E402

BOARD_WIDTH_M = 0.72
# The board outline's two ends (x, y) in the original frame's pixels, read by eye (see above).
BOARD_ENDS = {
    1.0: ((703, 1415), (1016, 1365)),
    3.0: ((730, 1490), (1051, 1455)),
    5.0: ((462, 1415), (791, 1420)),
    7.0: ((574, 1385), (916, 1415)),
}
READ_PX = 8.0  # each end, by eye
# Real segment lengths of a 1.75 m body (Winter 2009, figure 4.1), for the check of the scale.
REAL = dict(shank=0.246 * 1.75, thigh=0.245 * 1.75, trunk=0.288 * 1.75)


def main():
    print("Video 07 (from ahead) scaled by the board's width, %.2f m; the joints of tools/video/sailor_forces.py" % BOARD_WIDTH_M)
    print("frame | board px  px/m (+-)  | CoM out m (+-)  CoM up m | trunk scale: CoM out | shank m  thigh m  trunk m | hook-boom m")
    outs = []
    for t, k in sf.FRONT.items():
        a, b = (np.array(p, float) for p in BOARD_ENDS[t])
        board_px = float(np.linalg.norm(b - a))
        px_per_m = board_px / BOARD_WIDTH_M
        err = math.sqrt(2.0) * READ_PX / board_px
        com, p = sf.centre_of_mass(k)
        body = com - p["ankle"]
        out_m = abs(body[0]) / px_per_m
        up_m = body[1] / px_per_m
        trunk_scale = np.linalg.norm(p["shoulder"] - p["hip"]) / 0.50
        shank = np.linalg.norm(p["knee"] - p["ankle"]) / px_per_m
        thigh = np.linalg.norm(p["hip"] - p["knee"]) / px_per_m
        trunk = np.linalg.norm(p["shoulder"] - p["hip"]) / px_per_m
        hook = np.linalg.norm(p["boom"] - p["hook"]) / px_per_m
        outs.append(out_m)
        print("%4.0f s | %6.0f   %5.0f (%2.0f) |  %.2f (%.2f)     %.2f    |     %.2f            |  %.2f     %.2f    %.2f   |   %.2f" % (
            t, board_px, px_per_m, px_per_m * err, out_m, out_m * err, up_m, abs(body[0]) / trunk_scale, shank, thigh, trunk, hook))
    print("median CoM out: %.2f m (frames %.2f to %.2f)" % (float(np.median(outs)), min(outs), max(outs)))
    print("A 1.75 m body: shank %.2f, thigh %.2f, trunk %.2f m. Longer than that in the picture = the scale is too small there;"
          " shorter = the segment points toward or away from the camera." % (REAL["shank"], REAL["thigh"], REAL["trunk"]))


if __name__ == "__main__":
    main()
