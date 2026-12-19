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


def _limb_frame(points: np.ndarray, root: np.ndarray, middle: np.ndarray, end: np.ndarray, outward: np.ndarray) -> tuple:
    """For points on a two-bone limb: the limb's length (metres), the middle joint's share of it, and
    each point's way round the limb: (outward, forward) components of the unit direction from the
    nearer bone's axis to the point, in the plane square to that bone, and its distance from that axis. `outward` is the side away from
    the body's middle line (Blender axes; forward is +y)."""
    first, second = middle - root, end - middle
    length = float(np.linalg.norm(first) + np.linalg.norm(second))
    middle_share = float(np.linalg.norm(first)) / length
    around = np.zeros((len(points), 3))
    for start, bone in ((root, first), (middle, second)):
        axis = bone / np.linalg.norm(bone)
        side = outward - axis * (outward @ axis)
        side /= np.linalg.norm(side)
        ahead = np.cross(axis, side)
        if ahead[1] < 0.0:
            ahead = -ahead
        rel = points - start
        radial = rel - np.outer(rel @ axis, axis)
        if start is root:
            t_first = np.clip(rel @ first / (first @ first), 0.0, 1.0)
            near_first = np.linalg.norm(points - (root + np.outer(t_first, first)), axis=1)
            t_second = np.clip((points - middle) @ second / (second @ second), 0.0, None)
            near_second = np.linalg.norm(points - (middle + np.outer(t_second, second)), axis=1)
            on_first = near_first <= near_second
            mask = on_first
        else:
            mask = ~on_first
        size = np.maximum(np.linalg.norm(radial, axis=1), 1e-6)
        around[mask, 0] = (radial @ side)[mask] / size[mask]
        around[mask, 1] = (radial @ ahead)[mask] / size[mask]
        around[mask, 2] = size[mask]
    return length, middle_share, around


def detail_coordinates(coords: np.ndarray, zones: np.ndarray, joints: dict, head_middle: np.ndarray) -> np.ndarray:
    """The suit's detail coordinates of every vertex (wave 3, B3.0): an array of 8 numbers a vertex,
    in Godot's axes where a direction is meant:

        0, 1, 2  the vertex's place in the rest pose (x to the right hand, y up, z to the back; metres)
        3        the length of the limb it lies on (shoulder to wrist, hip to ankle, the neck's base to
                 the middle of the head; the torso takes the neck's, for the collar), so the shader turns
                 a band in metres into a share of the limb without lengths of its own (any build)
        4        the middle joint's share of that limb (the elbow, the knee; 0 elsewhere)
        5, 6     the way round the limb or trunk: the unit direction from its axis to the vertex, as
                 (outward, forward): outward is away from the body's middle line on a limb and toward
                 the sailor's right on the trunk, the neck and the head; forward is the way he faces
        7        the distance from that axis (metres), so a mark drawn round a limb keeps its size
    On the eyeballs 4 to 7 mean something else: the unit direction from the eyeball's middle (forward,
    outward, up) and its radius.
    """
    count = coords.shape[0]
    detail = np.zeros((count, 8))
    detail[:, 0] = coords[:, 0]
    detail[:, 1] = coords[:, 2]
    detail[:, 2] = -coords[:, 1]
    neck_base = joints["neck_01"][0]
    neck_length = float(np.linalg.norm(head_middle - neck_base))
    detail[:, 3] = neck_length
    hips = 0.5 * (joints["thigh_l"][0] + joints["thigh_r"][0])
    # The trunk, the neck and the head: round the upright line through the middle of the hip joints.
    flat = coords[:, :2] - hips[:2]
    size = np.maximum(np.linalg.norm(flat, axis=1), 1e-6)
    detail[:, 5] = flat[:, 0] / size
    detail[:, 6] = flat[:, 1] / size
    detail[:, 7] = size
    for side, sign in (("l", -1.0), ("r", 1.0)):
        outward = np.array([sign, 0.0, 0.0])
        for zone_numbers, names in (((ZONES["arm"], ZONES["hand"]), ("upperarm", "lowerarm", "hand")),
                                    ((ZONES["leg"], ZONES["foot"]), ("thigh", "calf", "foot"))):
            on_side = np.isin(zones, zone_numbers) & (coords[:, 0] * sign > 0.0)
            root, middle, end = (joints[f"{name}_{side}"][0] for name in names)
            length, middle_share, around = _limb_frame(coords[on_side], root, middle, end, outward)
            detail[on_side, 3] = length
            detail[on_side, 4] = middle_share
            detail[on_side, 5:8] = around
    # The brows (repair round 3: the face read as a mannequin): on the head's skin, CUSTOM1.x is how
    # much of a brow a vertex carries (0 to 1): an arch 4.8 cm wide and 1.1 cm high, about 1.2 cm above
    # each eye's top, on the face's front (estimates after common facial proportions).
    head_skin = (zones == ZONES["head"])
    eyes_all = zones == ZONES["eye"]
    if eyes_all.any():
        eye_top = coords[eyes_all, 2].max()
        front_y = coords[eyes_all, 1].max()
        for sign in (-1.0, 1.0):
            eye = eyes_all & (coords[:, 0] * sign > 0.0)
            middle_x = coords[eye, 0].mean()
            across = (coords[:, 0] - middle_x * 1.05) / 0.024
            arch_z = eye_top + 0.009 + 0.003 * (1.0 - np.clip(across, -1.0, 1.0) ** 2)
            up = (coords[:, 2] - arch_z) / (0.0055 - 0.0015 * np.clip(sign * across, 0.0, 1.0))
            brow = np.clip(1.0 - (across ** 2 + up ** 2), 0.0, 1.0)
            in_front = head_skin & (coords[:, 1] > front_y - 0.022)
            detail[in_front, 4] = np.maximum(detail[in_front, 4], np.sqrt(brow[in_front]))
    # The eyeballs (repair round 1): CUSTOM1 = (the unit direction from the eyeball's middle to the
    # vertex, as forward (the gaze, straight ahead), outward (away from the nose), up; the eyeball's
    # radius), so the shader draws the white, the iris and the pupil.
    for sign in (-1.0, 1.0):
        eye = (zones == ZONES["eye"]) & (coords[:, 0] * sign > 0.0)
        if not eye.any():
            continue
        middle = coords[eye].mean(axis=0)
        rel = coords[eye] - middle
        size = np.maximum(np.linalg.norm(rel, axis=1), 1e-6)
        detail[eye, 4] = rel[:, 1] / size
        detail[eye, 5] = sign * rel[:, 0] / size
        detail[eye, 6] = rel[:, 2] / size
        detail[eye, 7] = size
    return detail


def write_detail_uvs(mesh_object, detail: np.ndarray) -> None:
    """Stores detail_coordinates() in four more UV maps ("detail_a" to "detail_d", TEXCOORD_2 to 5 in
    the glTF file). Godot's glTF import packs TEXCOORD_2 and 3 into the mesh's CUSTOM0 and TEXCOORD_4
    and 5 into CUSTOM1 (four floats each, not compressed), which the suit's shader reads."""
    mesh = mesh_object.data
    corner_vertex = np.zeros(len(mesh.loops), dtype=np.int64)
    mesh.loops.foreach_get("vertex_index", corner_vertex)
    for index, name in enumerate(("detail_a", "detail_b", "detail_c", "detail_d")):
        layer = mesh.uv_layers.get(name) or mesh.uv_layers.new(name=name)
        u = detail[corner_vertex, 2 * index]
        # The exporter writes 1 - v (Blender's v runs up, glTF's down).
        v = 1.0 - detail[corner_vertex, 2 * index + 1]
        layer.data.foreach_set("uv", np.column_stack([u, v]).astype(np.float64).ravel())
    mesh.uv_layers.active_index = 0
    for index, uv_layer in enumerate(mesh.uv_layers):
        uv_layer.active_render = index == 0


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
