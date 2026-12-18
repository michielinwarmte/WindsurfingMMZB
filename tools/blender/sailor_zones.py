"""The body's zones and limb coordinates, stored in the mesh for the suit's shader
(Game/windsurfer/sailor_suit.gdshader). Part of tools/blender/build_sailor.py.

One mesh serves the short and the full wetsuit: the shader decides skin or neoprene per pixel from
a number stored at every vertex, in a second UV map (UV2 in Godot, TEXCOORD_1 in the glTF file):

    UV2.x  the limb coordinate: along an arm 0 at the shoulder joint to 1 at the wrist joint, along
           a leg 0 at the hip joint to 1 at the ankle joint, up the neck 0 at its base to 1 at the
           middle of the head; 0 elsewhere.
    UV2.y  the zone, stored as (zone + 0.5) / ZONE_SLOTS so it stays between 0 and 1 (Godot may
           store UVs as 16-bit numbers between 0 and 1): the shader reads floor(UV2.y * 8).

A suit with sleeve_to = 0.45 covers each arm from the shoulder to 0.45 of the way to the wrist;
the planes where the coordinate is constant are square to the bone, so a cuff is a clean ring.
"""

import numpy as np

ZONE_SLOTS = 8
ZONES = {
    "torso": 0,  # always under the suit
    "head": 1,  # the neck and the head: the suit's collar up to collar_to, skin above
    "arm": 2,  # shoulder to wrist: neoprene up to sleeve_to
    "leg": 3,  # hip to ankle: neoprene up to leg_to
    "hand": 4,  # beyond the wrist joint: skin (gloves are not part of the kit)
    "foot": 5,  # beyond the ankle joint: skin, or under the cold outfit's shoe
    "eye": 6,  # the eyeballs
    "nail": 7,  # finger and toe nails
}

TORSO_PREFIXES = ("Root", "pelvis", "spine_", "clavicle_")
HEAD_PREFIXES = ("neck_", "head")
ARM_PREFIXES = ("upperarm_", "lowerarm_")
HAND_PREFIXES = ("hand_", "thumb_", "index_", "middle_", "ring_", "pinky_")
LEG_PREFIXES = ("thigh_", "calf_")
FOOT_PREFIXES = ("foot_", "ball_")


def chain_coordinate(points: np.ndarray, root: np.ndarray, middle: np.ndarray, end: np.ndarray) -> np.ndarray:
    """How far along a two-bone limb (root -> middle -> end) each point lies, as a share of the
    limb's length: 0 at the root, 1 at the end, more beyond it. A point belongs to the bone it is
    nearer to, and is measured square to that bone."""
    first = middle - root
    second = end - middle
    total = np.linalg.norm(first) + np.linalg.norm(second)
    t_first = np.clip((points - root) @ first / (first @ first), 0.0, None)
    t_second = (points - middle) @ second / (second @ second)
    near_first = np.linalg.norm(points - (root + np.outer(np.minimum(t_first, 1.0), first)), axis=1)
    near_second = np.linalg.norm(points - (middle + np.outer(np.clip(t_second, 0.0, None), second)), axis=1)
    on_first = (near_first <= near_second) & (t_first <= 1.0)
    along_first = t_first * np.linalg.norm(first)
    along_second = np.linalg.norm(first) + t_second * np.linalg.norm(second)
    return np.where(on_first, along_first, along_second) / total


def _part_weight(weights: np.ndarray, bones: list, prefixes: tuple, side: str = "") -> np.ndarray:
    columns = [index for index, name in enumerate(bones)
               if name.startswith(prefixes) and (side == "" or name.endswith("_" + side))]
    return weights[:, columns].sum(axis=1)


def zones_and_coordinates(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict,
                          head_middle: np.ndarray, remembered: dict) -> tuple:
    """The zone number and the limb coordinate of every vertex (see the module's text). A vertex
    belongs to the part of the body whose bones carry most of it; on a limb, the plane through the
    wrist or the ankle joint, square to the forearm or the shin, separates the limb from the hand or
    the foot. Returns (zones, coordinates)."""
    count = coords.shape[0]
    parts = {
        "torso": _part_weight(weights, bones, TORSO_PREFIXES),
        "head": _part_weight(weights, bones, HEAD_PREFIXES),
    }
    for side in ("l", "r"):
        parts["arm_" + side] = _part_weight(weights, bones, ARM_PREFIXES + HAND_PREFIXES, side)
        parts["leg_" + side] = _part_weight(weights, bones, LEG_PREFIXES + FOOT_PREFIXES, side)
    names = list(parts)
    strongest = np.array([names[index] for index in np.column_stack([parts[name] for name in names]).argmax(axis=1)])
    zones = np.full(count, ZONES["torso"])
    values = np.zeros(count)

    for side in ("l", "r"):
        arm = strongest == "arm_" + side
        along = chain_coordinate(coords[arm], joints[f"upperarm_{side}"][0], joints[f"lowerarm_{side}"][0],
                                 joints[f"hand_{side}"][0])
        zones[arm] = np.where(along >= 1.0, ZONES["hand"], ZONES["arm"])
        values[arm] = np.clip(along, 0.0, 1.0)
        leg = strongest == "leg_" + side
        along = chain_coordinate(coords[leg], joints[f"thigh_{side}"][0], joints[f"calf_{side}"][0],
                                 joints[f"foot_{side}"][0])
        zones[leg] = np.where(along >= 1.0, ZONES["foot"], ZONES["leg"])
        values[leg] = np.clip(along, 0.0, 1.0)

    # The neck: from the neck bone's root (the base of the neck, at the back) toward the middle of
    # the head. The plane square to that line through the base slopes down to the front, as a
    # wetsuit's collar does.
    trunk = (strongest == "torso") | (strongest == "head")
    neck_base = joints["neck_01"][0]
    neck_line = head_middle - neck_base
    up_the_neck = (coords - neck_base) @ neck_line / (neck_line @ neck_line)
    in_head = trunk & (up_the_neck > 0.0)
    zones[in_head] = ZONES["head"]
    values[in_head] = np.clip(up_the_neck[in_head], 0.0, 1.0)

    zones[remembered["fingernails"] | remembered["toenails"]] = ZONES["nail"]
    eyes = remembered["helper-l-eye"] | remembered["helper-r-eye"]
    zones[eyes] = ZONES["eye"]
    values[eyes] = 0.0
    return zones, values


def write_limb_uv(mesh_object, zones: np.ndarray, values: np.ndarray) -> None:
    """Stores the coordinates in a second UV map named "limb" (each vertex's value on all its corners)."""
    mesh = mesh_object.data
    layer = mesh.uv_layers.get("limb") or mesh.uv_layers.new(name="limb")
    corner_vertex = np.zeros(len(mesh.loops), dtype=np.int64)
    mesh.loops.foreach_get("vertex_index", corner_vertex)
    # Blender's v runs up the picture, glTF's and Godot's down it: the exporter writes 1 - v, so the
    # zone is stored here as 1 - (zone + 0.5) / 8 to arrive in Godot as (zone + 0.5) / 8.
    uv = np.column_stack([values[corner_vertex], 1.0 - (zones[corner_vertex] + 0.5) / ZONE_SLOTS])
    layer.data.foreach_set("uv", uv.astype(np.float64).ravel())
    # The body's own UV map stays the first one (TEXCOORD_0) and the one used for drawing.
    mesh.uv_layers.active_index = 0
    for index, uv_layer in enumerate(mesh.uv_layers):
        uv_layer.active_render = index == 0
