"""The MakeHuman add-on for Blender (MPFB), the source of the sailor's body: switching it on in a
script and making the bare human with its rig. Part of tools/blender/build_sailor.py.

MPFB's code is GPL and is NOT in this repository: it is installed into Blender once per PC (see
HOW_TO_INSTALL below). Its base mesh and targets are CC0 (Documentation/reports/graphics_overhaul/
sailor_model.md has the licences, quoted from the makers' pages).
"""

import sys
from pathlib import Path

import addon_utils
import bpy

MPFB_VERSION = "2.0.18"
MPFB_URL = ("https://extensions.blender.org/download/sha256:"
            "c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad/add-on-mpfb-v2.0.18.zip")
MPFB_SHA256 = "c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad"
MPFB_SIZE_BYTES = 45956992
# The add-on's module once installed from a zip into Blender's "user_default" repository.
MPFB_MODULE = "bl_ext.user_default.mpfb"

HOW_TO_INSTALL = f"""
MPFB (MakeHuman for Blender) {MPFB_VERSION} is not installed in this Blender.
Install it once (about 46 MB), from the repository root in Git Bash:

    mkdir -p .sim_output/downloads/mpfb
    curl -L -o .sim_output/downloads/mpfb/add-on-mpfb-v{MPFB_VERSION}.zip "{MPFB_URL}"
    sha256sum .sim_output/downloads/mpfb/add-on-mpfb-v{MPFB_VERSION}.zip
        (must print {MPFB_SHA256})
    "$BLENDER" --command extension install-file -r user_default --enable .sim_output/downloads/mpfb/add-on-mpfb-v{MPFB_VERSION}.zip

then run tools/blender.sh tools/blender/build_sailor.py again.
"""

# The body: a man with an athletic racer's build. MPFB's macro sliders run from 0 to 1 (0.5 is the
# average). Gender 1 = male; age 0.5 = 25 years (MakeHuman's scale: 0.1875 is 11, 0.5 is 25,
# 1 is 90); muscle 0.75 and weight 0.4 = well muscled and lean, as a racer who pumps and hangs
# in the harness for hours; proportions 0.8 = toward MakeHuman's "ideal" proportions; height
# 0.5 (the limbs are fitted to the game's own lengths afterwards, sailor_fit.py). These are a
# look, chosen by eye (an estimate), not a measurement.
BODY_MACROS = {
    "gender": 1.0,
    "age": 0.5,
    "muscle": 0.75,
    "weight": 0.4,
    "proportions": 0.8,
    "height": 0.5,
    "cupsize": 0.5,
    "firmness": 0.5,
    "race": {"asian": 0.0, "caucasian": 1.0, "african": 0.0},
}
# MPFB's rig made for game engines: 53 bones, three bones per finger, a toe bone ("ball") per foot.
RIG_NAME = "game_engine"


def enable_mpfb():
    """Switches MPFB on (also under Blender's --factory-startup, which tools/blender.sh uses: the
    add-on reads its preferences while it registers, so it must be in the preferences first,
    which default_set=True does; nothing is saved to the user's preferences). Returns
    HumanService. Exits with the install instructions when the add-on is missing."""
    module = None
    try:
        module = addon_utils.enable(MPFB_MODULE, default_set=True, persistent=False)
    except Exception as error:  # an add-on's register() can raise anything
        print("Switching MPFB on failed:", error)
    services = MPFB_MODULE + ".services.humanservice"
    if module is None or services not in sys.modules:
        print(HOW_TO_INSTALL)
        sys.exit(1)
    installed = installed_version(Path(module.__file__).parent)
    if installed != MPFB_VERSION:
        print(f"Warning: MPFB {installed} is installed; this builder was made with {MPFB_VERSION}.")
    return sys.modules[services].HumanService


def installed_version(addon_dir: Path) -> str:
    """The version in the installed add-on's manifest."""
    manifest = addon_dir / "blender_manifest.toml"
    if not manifest.exists():
        return "unknown"
    for line in manifest.read_text(encoding="utf-8").splitlines():
        if line.strip().startswith("version"):
            return line.split("=", 1)[1].strip().strip('"')
    return "unknown"


def make_human(human_service):
    """The bare human (the base mesh with the macros above, its helper geometry still there) and
    MPFB's game rig fitted to it, with MPFB's skin weights. Returns (mesh object, armature object)."""
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    base = human_service.create_human(macro_detail_dict=BODY_MACROS)
    rig = human_service.add_builtin_rig(base, RIG_NAME)
    return base, rig
