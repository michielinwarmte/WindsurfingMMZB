"""Fits MakeHuman's body to the game's own bone lengths. Part of tools/blender/build_sailor.py.

The game lays bones of FIXED length on joints it solves itself every tick
(Game/windsurfer/figure_skeleton.gd): the thigh is 0.245 of the height, the upper arm 0.186, and so
on (Winter 2009, after Drillis and Contini). For the skinned body to follow those joints without
stretching, its own joint-to-joint lengths must be the same. MakeHuman's body has its own
proportions (its upper arm is about 7 cm shorter, its hips and shoulders wider apart), so this
module changes the body to fit, in two ways:

1. Moving a joint inside the flesh, where MakeHuman's joint sits in a place the anatomy allows to
   differ: the shoulder joints go 3 cm up and 1.6 cm in (the game's shoulder line is Winter's
   0.818 of the height, MakeHuman's is at 0.801), the hip joints 2.2 cm in each (the game's hip
   joints are 0.10 of the height apart, MakeHuman's 0.125).
2. Stretching or shrinking the flesh along a limb, as posing the bones with a scale along their
   length and making that the rest shape would do: every vertex moves by the bones it is weighted
   to, each bone's move worked out here (the trunk 2.4 % taller, the upper arm 13 % longer, the shin
   2.7 % shorter, ...). A limb keeps its girth; the hands, the head and the neck keep their size.

Everything here is in MakeHuman's own axes (Blender's: x to the body's left, -y the way it faces,
z up; metres). build_sailor.py turns the result round to face the game's bow afterwards.
"""

import re
from pathlib import Path

import numpy as np

# The game's lengths, as fractions of the height, are READ from figure_skeleton.gd (not copied here):
# the name in that file -> the name used below.
RATIO_NAMES = {
    "THIGH_RATIO": "thigh",
    "SHIN_RATIO": "shin",
    "ANKLE_RATIO": "ankle_height",
    "FOOT_RATIO": "foot",
    "UPPER_ARM_RATIO": "upper_arm",
    "FOREARM_RATIO": "forearm",
    "HAND_RATIO": "hand",
    "TORSO_RATIO": "torso",
    "SHOULDER_WIDTH_RATIO": "shoulder_width",
    "HIP_WIDTH_RATIO": "hip_width",
    "NECK_RATIO": "neck",
}

TRUNK_BONES = ("pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r")
NECK_BONES = ("neck_01", "head")
FINGER_NAMES = ("thumb", "index", "middle", "ring", "pinky")


def read_target_lengths(repo: Path) -> dict:
    """The game's bone lengths in metres for the sailor's height (SailorConfig.height_m in
    Game/config/sailor_default.tres) and the ratios in Game/windsurfer/figure_skeleton.gd."""
    skeleton_code = (repo / "Game" / "windsurfer" / "figure_skeleton.gd").read_text(encoding="utf-8")
    config = (repo / "Game" / "config" / "sailor_default.tres").read_text(encoding="utf-8")
    height_match = re.search(r"^height_m = ([0-9.]+)", config, re.MULTILINE)
    if height_match is None:
        raise ValueError("No height_m in Game/config/sailor_default.tres")
    height_m = float(height_match.group(1))
    lengths = {"height": height_m}
    for constant, name in RATIO_NAMES.items():
        match = re.search(rf"^const {constant}: float = ([0-9.]+)", skeleton_code, re.MULTILINE)
        if match is None:
            raise ValueError(f"No {constant} in figure_skeleton.gd")
        lengths[name] = float(match.group(1)) * height_m
    return lengths


def side_bones(side: str) -> dict:
    """The bone names of one side ("l" or "r") of MPFB's game rig, by the part they belong to."""
    fingers = [f"{finger}_{joint:02d}_{side}" for finger in FINGER_NAMES for joint in (1, 2, 3)]
    return {
        "upper_arm": f"upperarm_{side}",
        "forearm": f"lowerarm_{side}",
        "hand": [f"hand_{side}"] + fingers,
        "thigh": f"thigh_{side}",
        "shin": f"calf_{side}",
        "foot": [f"foot_{side}", f"ball_{side}"],
    }


def stretch(points: np.ndarray, root: np.ndarray, direction: np.ndarray, scale: float) -> np.ndarray:
    """How far each point moves when the flesh beyond `root` along the unit vector `direction`
    is stretched by `scale` (1 = unchanged), as a bone scaled along its length moves it. Points
    behind the root (the far side of the joint) do not move."""
    along = np.maximum((points - root) @ direction, 0.0)
    return (scale - 1.0) * along[:, None] * direction[None, :]


def unit(vector: np.ndarray) -> np.ndarray:
    return vector / np.linalg.norm(vector)


def head_centre(coords: np.ndarray, weights: np.ndarray, bones: list) -> np.ndarray:
    """The middle of the head: the centre of the box round the vertices the head bone carries most
    (the skull, the face and the jaw). FigureSkeleton puts this point NECK_RATIO above the middle
    of the shoulder line."""
    head = weights.argmax(axis=1) == bones.index("head")
    return 0.5 * (coords[head].min(axis=0) + coords[head].max(axis=0))


def foot_box(coords: np.ndarray, weights: np.ndarray, bones: list, side: str) -> tuple:
    """The lowest point (the sole) and the heel-to-toe length of one foot: the vertices the foot
    and the toe bone carry most, along the way the body faces (-y here)."""
    names = side_bones(side)["foot"]
    dominant = weights.argmax(axis=1)
    mask = np.isin(dominant, [bones.index(name) for name in names])
    foot = coords[mask]
    return foot[:, 2].min(), foot[:, 1].max() - foot[:, 1].min()


def fit_body(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict, target: dict) -> tuple:
    """Changes the body (vertex coordinates, one row per vertex) and its joints so that every
    joint-to-joint length is the game's. `weights` has one column per name in `bones` (rows sum to
    1); `joints` maps each bone to its (head, tail) in the same axes. Returns the new coordinates,
    the new joints and a list of what was done (for the report)."""
    log = []
    new_joints = {name: (head.copy(), tail.copy()) for name, (head, tail) in joints.items()}
    hip_mid = 0.5 * (joints["thigh_l"][0] + joints["thigh_r"][0])
    z0 = hip_mid[2]
    shoulder_y = joints["upperarm_l"][0][1]

    # The shoulder line: TORSO above the middle of the hip joints (keeping MakeHuman's small step
    # back of the shoulders from the hips).
    step_back = shoulder_y - hip_mid[1]
    shoulder_z = z0 + np.sqrt(target["torso"] ** 2 - step_back ** 2)
    # The middle of the head must then be NECK above the middle of the shoulder line. The neck and
    # the head keep their shape and ride on the trunk, so the trunk is made taller until the head
    # gets there: everything above the hip joints is stretched upward by the share trunk_scale.
    centre = head_centre(coords, weights, bones)
    head_forward = centre[1] - shoulder_y
    centre_z_wanted = shoulder_z + np.sqrt(target["neck"] ** 2 - head_forward ** 2)
    neck_base_z = joints["neck_01"][0][2]
    trunk_scale = 1.0 + (centre_z_wanted - centre[2]) / (neck_base_z - z0)
    log.append(f"trunk above the hip joints stretched by {100.0 * (trunk_scale - 1.0):+.1f} %")

    # Pass 1: the trunk. Each bone's move, for every vertex; a vertex moves by the weighted sum.
    def trunk_move(points: np.ndarray) -> np.ndarray:
        move = np.zeros_like(points)
        move[:, 2] = (trunk_scale - 1.0) * np.maximum(points[:, 2] - z0, 0.0)
        return move

    arm_lift = np.array([0.0, 0.0, (trunk_scale - 1.0) * (joints["upperarm_l"][0][2] - z0)])
    neck_lift = np.array([0.0, 0.0, (trunk_scale - 1.0) * (neck_base_z - z0)])
    moves = np.zeros((len(bones),) + coords.shape)
    for index, name in enumerate(bones):
        if name in TRUNK_BONES:
            moves[index] = trunk_move(coords)
        elif name in NECK_BONES:
            moves[index] = neck_lift
        elif _is_arm_bone(name):
            moves[index] = arm_lift
    coords = coords + np.einsum("vb,bvk->vk", weights, moves)
    for name, (head, tail) in new_joints.items():
        if name in TRUNK_BONES:
            new_joints[name] = (head + trunk_move(head[None])[0], tail + trunk_move(tail[None])[0])
        elif name in NECK_BONES:
            new_joints[name] = (head + neck_lift, tail + neck_lift)
        elif _is_arm_bone(name):
            new_joints[name] = (head + arm_lift, tail + arm_lift)
    # The pelvis bone starts at the middle of the hip joints (the game's "pelvis" point).
    new_joints["pelvis"] = (hip_mid.copy(), new_joints["pelvis"][1])

    # Pass 2: the limbs, each stretched from its new root joint to the game's length.
    moves = np.zeros((len(bones),) + coords.shape)
    for side, sign in (("l", 1.0), ("r", -1.0)):
        names = side_bones(side)
        old = {name: new_joints[name] for name in new_joints}
        # The arm. The shoulder joint moves inside the flesh to the game's place.
        shoulder = np.array([sign * 0.5 * target["shoulder_width"], shoulder_y, shoulder_z])
        log.append(f"shoulder joint {side} moved inside the body by "
                   f"{100.0 * (shoulder - old[names['upper_arm']][0])} cm")
        elbow_old = old[names["forearm"]][0]
        wrist_old = old[names["hand"][0]][0]
        upper_dir = unit(elbow_old - shoulder)
        upper_scale = target["upper_arm"] / np.linalg.norm(elbow_old - shoulder)
        elbow = shoulder + upper_dir * target["upper_arm"]
        fore_dir = unit(wrist_old - elbow_old)
        fore_scale = target["forearm"] / np.linalg.norm(wrist_old - elbow_old)
        wrist = elbow + fore_dir * target["forearm"]
        log.append(f"arm {side}: upper arm x{upper_scale:.3f}, forearm x{fore_scale:.3f}")
        moves[bones.index(names["upper_arm"])] = stretch(coords, shoulder, upper_dir, upper_scale)
        moves[bones.index(names["forearm"])] = (elbow - elbow_old) + stretch(coords, elbow_old, fore_dir, fore_scale)
        for name in names["hand"]:
            moves[bones.index(name)] = wrist - wrist_old
        clavicle = f"clavicle_{side}"
        new_joints[clavicle] = (old[clavicle][0], shoulder)
        new_joints[names["upper_arm"]] = (shoulder, elbow)
        new_joints[names["forearm"]] = (elbow, wrist)
        for name in names["hand"]:
            head, tail = old[name]
            new_joints[name] = (head + wrist - wrist_old, tail + wrist - wrist_old)

        # The leg. The hip joint moves inside the flesh toward the middle.
        hip = np.array([sign * 0.5 * target["hip_width"], hip_mid[1], hip_mid[2]])
        log.append(f"hip joint {side} moved inside the body by {100.0 * (hip - old[names['thigh']][0])} cm")
        knee_old = old[names["shin"]][0]
        ankle_old = old[names["foot"][0]][0]
        thigh_dir = unit(knee_old - hip)
        thigh_scale = target["thigh"] / np.linalg.norm(knee_old - hip)
        knee = hip + thigh_dir * target["thigh"]
        shin_dir = unit(ankle_old - knee_old)
        shin_scale = target["shin"] / np.linalg.norm(ankle_old - knee_old)
        ankle = knee + shin_dir * target["shin"]
        moves[bones.index(names["thigh"])] = stretch(coords, hip, thigh_dir, thigh_scale)
        moves[bones.index(names["shin"])] = (knee - knee_old) + stretch(coords, knee_old, shin_dir, shin_scale)
        # The foot: scaled about the ankle, along the foot to the game's heel-to-toe length and
        # upward to the game's ankle height above the sole (both were within 5 mm already).
        sole_z, foot_length = foot_box(coords, weights, bones, side)
        foot_scale = np.array([1.0, target["foot"] / foot_length, target["ankle_height"] / (ankle_old[2] - sole_z)])
        log.append(f"leg {side}: thigh x{thigh_scale:.3f}, shin x{shin_scale:.3f}, foot x{foot_scale[1]:.3f} long, "
                   f"x{foot_scale[2]:.3f} high")
        for name in names["foot"]:
            moves[bones.index(name)] = ankle + (coords - ankle_old) * foot_scale - coords
        new_joints[names["thigh"]] = (hip, knee)
        new_joints[names["shin"]] = (knee, ankle)
        for name in names["foot"]:
            head, tail = old[name]
            new_joints[name] = (ankle + (head - ankle_old) * foot_scale, ankle + (tail - ankle_old) * foot_scale)
    coords = coords + np.einsum("vb,bvk->vk", weights, moves)
    return coords, new_joints, log


def _is_arm_bone(name: str) -> bool:
    return name.startswith(("upperarm_", "lowerarm_", "hand_")) or name.startswith(FINGER_NAMES)


def measure(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict) -> dict:
    """The body's own lengths, measured the way FigureSkeleton defines them (metres), on one side
    and the other: joint to joint from the bones, the head's middle, the feet from the mesh."""
    def head(name: str) -> np.ndarray:
        return joints[name][0]

    hip_mid = 0.5 * (head("thigh_l") + head("thigh_r"))
    shoulder_mid = 0.5 * (head("upperarm_l") + head("upperarm_r"))
    lengths = {
        "torso": np.linalg.norm(shoulder_mid - hip_mid),
        "shoulder_width": np.linalg.norm(head("upperarm_l") - head("upperarm_r")),
        "hip_width": np.linalg.norm(head("thigh_l") - head("thigh_r")),
        "neck": np.linalg.norm(head_centre(coords, weights, bones) - shoulder_mid),
    }
    for side in ("l", "r"):
        names = side_bones(side)
        sole_z, foot_length = foot_box(coords, weights, bones, side)
        lengths[f"thigh_{side}"] = np.linalg.norm(head(names["shin"]) - head(names["thigh"]))
        lengths[f"shin_{side}"] = np.linalg.norm(head(names["foot"][0]) - head(names["shin"]))
        lengths[f"upper_arm_{side}"] = np.linalg.norm(head(names["forearm"]) - head(names["upper_arm"]))
        lengths[f"forearm_{side}"] = np.linalg.norm(head(names["hand"][0]) - head(names["forearm"]))
        lengths[f"foot_{side}"] = foot_length
        lengths[f"ankle_height_{side}"] = head(names["foot"][0])[2] - sole_z
    return {name: float(value) for name, value in lengths.items()}
