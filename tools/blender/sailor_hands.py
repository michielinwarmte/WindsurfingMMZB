"""The hands' grip and open poses and the toes' poses (graphics overhaul, track B, task B2.2), worked
out from the rest bones and written into sailor_bones.json. Part of tools/blender/build_sailor.py.
Plain numpy: everything here is in Godot's model space (+Y up, the sailor faces -Z, his right on
+X), from the bone list's heads, tails and axes.

The grip (research/hands_grip.md and the brief): overhand, the fingers hooked round the boom's grip
in a relaxed hook rather than a fist (the harness carries the load), the thumb under the tube. The
tube is the boom's grip: BOOM_GRIP_RADIUS_M in tools/blender/build_rig_models.py (16.5 mm: the
29 mm tube with its grip tape). It lies across the base of the fingers, square to them, against the
palm side; each finger's three bones are laid as chords round a circle about the tube's axis, so its
joints lie that far from the tube (a gap of RELAXED_GAP_M), and the fingertips bend only
TIP_BEND_SHARE of what a full wrap would ask.

A pose is a list of LOCAL rotations, one per bone, as Godot's Skeleton3D.set_bone_pose_rotation takes
them ([x, y, z, w]: the bone's whole turn against its parent, its rest turn included). The game
blends a hand between "open" and "grip" (a slerp per bone) and turns the hand bone itself.
"""

import math

import numpy as np

FINGERS = ("index", "middle", "ring", "pinky")
# The boom's grip (tools/blender/build_rig_models.py BOOM_GRIP_RADIUS = 0.0165 m), read there by
# read_boom_grip_radius() so a change of the boom changes the grip.
DEFAULT_GRIP_RADIUS_M = 0.0165
# From a finger's bone line (the middle of the finger) to its palm-side skin: about 8 mm on a man's
# fingers, 11 mm at the knuckles over the palm (MakeHuman's mesh, measured round the index's bones:
# an estimate to the millimetre).
FINGER_HALF_THICKNESS_M = 0.008
PALM_SKIN_M = 0.011
# A relaxed hook leaves a little air between the fingers and the tube (an estimate: "fingers hook
# loosely round the grip; no fist", research/hands_grip.md).
RELAXED_GAP_M = 0.002
# The fingertips bend this share of a full wrap (research/hands_grip.md, point 5: the tips 30 to 50
# degrees against the middle joints' 70 to 90).
TIP_BEND_SHARE = 0.6
# The tube sits this far from the knuckles' row toward the wrist (in the distal palm crease, where an
# overhand grip holds a bar; an estimate).
TUBE_INTO_PALM_M = 0.006
# The open hand: a relaxed hand letting go, each finger joint a little bent (knuckle, middle, tip;
# an estimate: a hand at rest is never flat).
OPEN_BEND_DEG = (6.0, 10.0, 6.0)
# The thumb under the tube: the thumb's base turned toward the palm (opposition) and its two joints
# bent round the tube from below (estimates, checked on the view's pictures).
THUMB_OPPOSITION_DEG = 38.0
THUMB_BEND_DEG = (0.0, 28.0, 34.0)
# The toes (the ball bone about the foot's crosswise axis): flat on the deck, pressed down (curled
# into the deck, as a foot gripping the pad), lifted (pulled up against a strap). Estimates within
# what the joint shows without breaking the skin (B2.0's "toes" and "heels" sheets: 35 up shows only
# the crease on top).
TOE_ANGLES_DEG = {"flat": 0.0, "pressed": -18.0, "lifted": 30.0}
# What the ankle can do before the skin breaks, from B2.0's sheets (pictures/body/poses/): pointed 30
# degrees shows a crease at the back (35 pushes a small fin out), 20 up is clean. The roll was not
# looked at: an estimate.
ANKLE_LIMITS_DEG = {"up": 20.0, "down": 30.0, "roll": 15.0}


def read_boom_grip_radius(repo) -> float:
    """BOOM_GRIP_RADIUS from tools/blender/build_rig_models.py (the boom's grip, metres)."""
    path = repo / "tools" / "blender" / "build_rig_models.py"
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("BOOM_GRIP_RADIUS"):
            return float(line.split("=", 1)[1].split("#")[0])
    return DEFAULT_GRIP_RADIUS_M


def _unit(vector: np.ndarray) -> np.ndarray:
    return vector / np.linalg.norm(vector)


def _axis_angle(axis: np.ndarray, angle_rad: float) -> np.ndarray:
    """The rotation matrix about the unit `axis` by `angle_rad` (right-handed)."""
    x, y, z = _unit(axis)
    c, s = math.cos(angle_rad), math.sin(angle_rad)
    t = 1.0 - c
    return np.array([
        [t * x * x + c, t * x * y - s * z, t * x * z + s * y],
        [t * x * y + s * z, t * y * y + c, t * y * z - s * x],
        [t * x * z - s * y, t * y * z + s * x, t * z * z + c],
    ])


def _quaternion(matrix: np.ndarray) -> list:
    """A rotation matrix as Godot's quaternion [x, y, z, w], rounded to 1e-6."""
    m = matrix
    trace = m[0, 0] + m[1, 1] + m[2, 2]
    if trace > 0.0:
        s = 0.5 / math.sqrt(trace + 1.0)
        w, x, y, z = 0.25 / s, (m[2, 1] - m[1, 2]) * s, (m[0, 2] - m[2, 0]) * s, (m[1, 0] - m[0, 1]) * s
    elif m[0, 0] > m[1, 1] and m[0, 0] > m[2, 2]:
        s = 2.0 * math.sqrt(1.0 + m[0, 0] - m[1, 1] - m[2, 2])
        w, x, y, z = (m[2, 1] - m[1, 2]) / s, 0.25 * s, (m[0, 1] + m[1, 0]) / s, (m[0, 2] + m[2, 0]) / s
    elif m[1, 1] > m[2, 2]:
        s = 2.0 * math.sqrt(1.0 + m[1, 1] - m[0, 0] - m[2, 2])
        w, x, y, z = (m[0, 2] - m[2, 0]) / s, (m[0, 1] + m[1, 0]) / s, 0.25 * s, (m[1, 2] + m[2, 1]) / s
    else:
        s = 2.0 * math.sqrt(1.0 + m[2, 2] - m[0, 0] - m[1, 1])
        w, x, y, z = (m[1, 0] - m[0, 1]) / s, (m[0, 2] + m[2, 0]) / s, (m[1, 2] + m[2, 1]) / s, 0.25 * s
    if w < 0.0:
        w, x, y, z = -w, -x, -y, -z
    return [round(float(v), 6) for v in (x, y, z, w)]


class Bones:
    """The rest bones of the list by name: head, tail, rest basis (columns x, y, z) in model space."""

    def __init__(self, bone_list: list):
        self.by_name = {bone["name"]: bone for bone in bone_list}

    def head(self, name: str) -> np.ndarray:
        return np.array(self.by_name[name]["head"], dtype=float)

    def tail(self, name: str) -> np.ndarray:
        return np.array(self.by_name[name]["tail"], dtype=float)

    def basis(self, name: str) -> np.ndarray:
        bone = self.by_name[name]
        return np.column_stack([bone["x_axis"], bone["y_axis"], bone["z_axis"]]).astype(float)

    def local_turned(self, name: str, model_turn: np.ndarray) -> list:
        """The bone's local pose rotation when it turns by `model_turn` (a rotation in model space,
        about its head) against its parent's rest frame: parent_rest^T * model_turn * own_rest."""
        parent = self.by_name[name]["parent"]
        parent_basis = self.basis(parent) if parent else np.eye(3)
        return _quaternion(parent_basis.T @ model_turn @ self.basis(name))


def _hand_frame(bones: Bones, side: str) -> tuple:
    """The rest hand's directions: along (wrist to the middle knuckle), across (the knuckles' row,
    little finger to index) and the palm's facing (out of the palm)."""
    wrist = bones.head(f"hand_{side}")
    along = _unit(bones.head(f"middle_01_{side}") - wrist)
    row = bones.head(f"index_01_{side}") - bones.head(f"pinky_01_{side}")
    across = _unit(row - along * (row @ along))
    palm = np.cross(along, across)
    return along, across, (palm if side == "l" else -palm)


def grip_pose(bones: Bones, side: str, tube_radius_m: float) -> dict:
    """The grip of one hand: {bone: local rotation} for the fingers and the thumb, and the tube's
    place in the hand bone's own frame ("tube_centre", "tube_axis"), and each finger joint's distance
    from the tube's axis (for the test)."""
    along, across, palm = _hand_frame(bones, side)
    knuckles = np.array([bones.head(f"{finger}_01_{side}") for finger in FINGERS])
    # The tube's axis: across the hand, on the palm side of the knuckles' row, its own radius plus the
    # skin over the knuckles away from the bones' line, a little into the palm.
    centre = knuckles.mean(axis=0) + palm * (tube_radius_m + PALM_SKIN_M) - along * TUBE_INTO_PALM_M
    rotations = {}
    distances = {}
    for finger in FINGERS:
        names = [f"{finger}_{joint:02d}_{side}" for joint in (1, 2, 3)]
        knuckle = bones.head(names[0])
        lengths = [np.linalg.norm(bones.head(names[1]) - knuckle), np.linalg.norm(bones.head(names[2]) - bones.head(names[1])),
                   np.linalg.norm(bones.tail(names[2]) - bones.head(names[2]))]
        # This finger's own circle: the point of the tube's axis level with its knuckle, the knuckle on
        # the circle, the circle's radius widened to the finger pad's line beyond the knuckle.
        foot = centre + across * ((knuckle - centre) @ across)
        out = _unit(knuckle - foot)
        radius_m = tube_radius_m + FINGER_HALF_THICKNESS_M + RELAXED_GAP_M
        forward = _unit(along - out * (along @ out) - across * (along @ across))
        # The finger bends about the tube's axis; the sign that curls toward the palm.
        axis = _unit(np.cross(out, forward))
        # The joints round the circle: the first from the knuckle to the circle's radius, then chords.
        point = knuckle
        angle_rad = 0.0
        knuckle_m = np.linalg.norm(knuckle - foot)
        directions = []
        for index, length in enumerate(lengths):
            if index == 0:
                # From the knuckle (knuckle_m from the axis) to a point radius_m from it, length away.
                cos_angle = (knuckle_m ** 2 + radius_m ** 2 - length ** 2) / (2.0 * knuckle_m * radius_m)
                angle_rad += math.acos(max(-1.0, min(1.0, cos_angle)))
            else:
                angle_rad += 2.0 * math.asin(min(1.0, length / (2.0 * radius_m)))
            nxt = foot + radius_m * (out * math.cos(angle_rad) + forward * math.sin(angle_rad))
            directions.append(_unit(nxt - point))
            point = nxt
        # Each bone's bend: from its rest direction to its chord, about the axis; the tip bends less.
        bends = []
        for index, name in enumerate(names):
            rest_dir = _unit(bones.tail(name) - bones.head(name))
            rest_in_plane = rest_dir - axis * (rest_dir @ axis)
            bends.append(_signed_angle(rest_in_plane, directions[index], axis))
        bends[2] = bends[1] + TIP_BEND_SHARE * (bends[2] - bends[1])
        rotations.update(_chain_locals(bones, names, [_axis_angle(axis, bend) for bend in bends]))
        distances[finger] = round(float(radius_m), 4)
    rotations.update(_thumb_under(bones, side, along, across, palm))
    hand_basis = bones.basis(f"hand_{side}")
    wrist = bones.head(f"hand_{side}")
    return {
        "rotations": rotations,
        "tube_centre": [round(float(v), 5) for v in hand_basis.T @ (centre - wrist)],
        "tube_axis": [round(float(v), 5) for v in hand_basis.T @ across],
        "finger_line_from_tube_axis_m": distances,
    }


def _signed_angle(from_dir: np.ndarray, to_dir: np.ndarray, axis: np.ndarray) -> float:
    a = from_dir - axis * (from_dir @ axis)
    b = to_dir - axis * (to_dir @ axis)
    return math.atan2(np.cross(a, b) @ axis, a @ b)


def _thumb_under(bones: Bones, side: str, along: np.ndarray, across: np.ndarray, palm: np.ndarray) -> dict:
    """The thumb under the tube: its base turned toward the palm about the hand's length, its joints
    bent round the tube from below (THUMB_OPPOSITION_DEG, THUMB_BEND_DEG)."""
    names = [f"thumb_{joint:02d}_{side}" for joint in (1, 2, 3)]
    sign = 1.0 if side == "l" else -1.0
    base_turn = _axis_angle(along, sign * math.radians(THUMB_OPPOSITION_DEG))
    turns = []
    for index, name in enumerate(names):
        direction = base_turn @ _unit(bones.tail(name) - bones.head(name))
        bend_axis = _unit(np.cross(base_turn @ palm, direction))
        turns.append(_axis_angle(bend_axis, math.radians(sum(THUMB_BEND_DEG[:index + 1]))) @ base_turn)
    return _chain_locals(bones, names, turns)


def _chain_locals(bones: Bones, names: list, turns: list) -> dict:
    """The local rotations of a chain of bones (each the parent of the next; the first one's parent
    not turned) whose turns in model space are `turns` (each about the bone's own head): a bone's
    local rotation is against its parent as the parent is turned."""
    rotations = {}
    parent_turn = np.eye(3)
    for name, turn in zip(names, turns):
        rotations[name] = bones.local_turned(name, parent_turn.T @ turn)
        parent_turn = turn
    return rotations


def open_pose(bones: Bones, side: str) -> dict:
    """The open hand: {bone: local rotation}, each finger joint bent OPEN_BEND_DEG toward the palm
    about the knuckles' row, the thumb at rest."""
    along, across, palm = _hand_frame(bones, side)
    rotations = {}
    for finger in FINGERS:
        names = [f"{finger}_{joint:02d}_{side}" for joint in (1, 2, 3)]
        direction = _unit(bones.tail(names[0]) - bones.head(names[0]))
        axis = _unit(np.cross(-palm, direction))
        turns = [_axis_angle(axis, math.radians(sum(OPEN_BEND_DEG[:index + 1]))) for index in range(3)]
        rotations.update(_chain_locals(bones, names, turns))
    for joint in (1, 2, 3):
        name = f"thumb_{joint:02d}_{side}"
        rotations[name] = bones.local_turned(name, np.eye(3))
    return rotations


def toe_poses(bones: Bones, side: str) -> dict:
    """{pose: {ball bone: local rotation}}: the toes turned about the model's crosswise axis (+X), so
    they bend straight up or down whatever the toe bone's own roll (its x axis is 30 degrees off the
    crosswise line). Plus is up."""
    name = f"ball_{side}"
    return {pose: {name: bones.local_turned(name, _axis_angle(np.array([1.0, 0.0, 0.0]), math.radians(angle)))}
            for pose, angle in TOE_ANGLES_DEG.items()}


def hand_and_foot_poses(bone_list: list, tube_radius_m: float) -> tuple:
    """The two sections of sailor_bones.json: ("hand_poses", "foot_poses")."""
    bones = Bones(bone_list)
    hands = {"about": "Local bone rotations [x, y, z, w] for Skeleton3D.set_bone_pose_rotation (the whole turn "
                      "against the parent, rest included); blend open -> grip per bone. tube_centre and tube_axis: "
                      "the boom's grip in the hand bone's own frame (metres from the wrist joint) when gripping.",
             "tube_radius_m": tube_radius_m}
    feet = {"about": "Local rotations [x, y, z, w] of the toe bone: flat, pressed (curled down into the deck), "
                     "lifted (pulled up against the strap). ankle_limits_deg: how far the foot may turn against "
                     "the shin before the skin creases badly (B2.0 sheets).",
            "toe_angles_deg": TOE_ANGLES_DEG, "ankle_limits_deg": ANKLE_LIMITS_DEG}
    for side, name in (("l", "left"), ("r", "right")):
        grip = grip_pose(bones, side, tube_radius_m)
        hands[name] = {"grip": grip["rotations"], "open": open_pose(bones, side),
                       "tube_centre": grip["tube_centre"], "tube_axis": grip["tube_axis"],
                       "finger_line_from_tube_axis_m": grip["finger_line_from_tube_axis_m"]}
        feet[name] = toe_poses(bones, side)
    return hands, feet
