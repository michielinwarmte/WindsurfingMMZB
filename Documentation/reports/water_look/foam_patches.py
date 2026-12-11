# The whitecaps in a game picture, measured: how many white patches there are, how big they
# are (in pixels), how much of the water they cover, how bright they are, and how hard their
# edges are (the brightness step per pixel at a patch's border).
#
# Used on the pictures of 4 December 2026 (.screenshots/sotavento_wind/, 1280 x 720, from the
# follow camera "low" and from a drone) for the water look's research (RESEARCH.md here).
# The window measured is the water below the horizon, left of the map inset and above the HUD:
# rows 372 to 540, columns 0 to 1000 (fits those pictures only).
#
# Run (Pillow, numpy and scipy are in the user's site-packages, hence -P and not -I):
#   python -P Documentation/reports/water_look/foam_patches.py .screenshots/sotavento_wind/drone_25.png ...
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

WHITE_LUMINANCE = 0.75  # brighter than this counts as foam (the water is 0.4 to 0.5)
ROWS = slice(372, 540)
COLUMNS = slice(0, 1000)


def measure(path: str) -> str:
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(float) / 255.0
    luminance = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    window = np.zeros_like(luminance, bool)
    window[ROWS, COLUMNS] = True
    white = (luminance > WHITE_LUMINANCE) & window
    labels, count = ndimage.label(white)
    sizes = np.asarray(ndimage.sum(white, labels, range(1, count + 1)))
    # The water itself: away from the foam by three pixels.
    water = luminance[window & ~ndimage.binary_dilation(white, iterations=3)]
    # The edge: the brightness gradient on the ring of pixels just outside each patch.
    rows_gradient, columns_gradient = np.gradient(luminance)
    ring = ndimage.binary_dilation(white) & ~white & window
    edge = np.hypot(rows_gradient, columns_gradient)[ring]
    small = 100.0 * np.mean(sizes <= 4) if count else 0.0
    return (f"{path.replace(chr(92), '/').split('/')[-1]}: patches {count}, "
            f"of 4 px or less {small:.0f} %, median {np.median(sizes) if count else 0:.0f} px, "
            f"foam cover {100.0 * white[window].mean():.1f} %, "
            f"water {water.mean():.2f} (spread {water.std():.3f}), foam {luminance[white].mean() if count else 0:.2f}, "
            f"edge step {edge.mean() if count else 0:.3f} a pixel")


if __name__ == "__main__":
    for picture in sys.argv[1:]:
        print(measure(picture))
