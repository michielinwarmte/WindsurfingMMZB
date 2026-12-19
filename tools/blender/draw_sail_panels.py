"""Draws only the default sail's panel picture (Game/assets/models/sail_panels.png) with
build_rig_models.py's draw_sail_panels, without rebuilding any model (the sail's mesh is another
track's, graphics overhaul wave 3):

    tools/blender.sh tools/blender/draw_sail_panels.py
"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_rig_models as rig  # noqa: E402


def main() -> None:
    path = rig.OUT_DIR / "sail_panels.png"
    rig.draw_sail_panels(path)
    print(f"Wrote {path.relative_to(rig.REPO)}")


if __name__ == "__main__":
    main()
    sys.stdout.flush()
