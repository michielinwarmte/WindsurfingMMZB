"""The sailor's mesh and bones inside Blender: cleaning MakeHuman's mesh, reading and writing the
vertices, the joints and the skin weights, the twist bones, and turning the body round to face the
game's bow. Part of tools/blender/build_sailor.py.
"""

import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

# MakeHuman's helper eyeballs: simple spheres behind the eyelids. They are helper geometry, but
# without them the eye openings would show the background through the head, so they stay until
# the sunglasses come (wave 2).
KEPT_HELPER_GROUPS = ("helper-l-eye", "helper-r-eye")
# Groups whose vertices are remembered before the groups are removed (the shader's zones).
REMEMBERED_GROUPS = ("helper-l-eye", "helper-r-eye", "fingernails", "toenails")
MAX_WEIGHTS_PER_VERTEX = 4
# The twist bones: one in the upper arm, the forearm and the thigh of each side. Each lies along its
# limb bone, from the middle of it to its end, and carries the flesh toward the limb's far end:
# none of it at the root joint, all of it at the far joint (the share rises in a straight line).
# Turned about its own length by half the roll between its limb bone and the next bone (the
# forearm, the hand, the shin), it spreads the turn of a wrist or a knee along the limb instead of
# wringing the flesh at one joint. (The same idea as the twist bones of game rigs such as Unreal's
# mannequin; the half share is the usual choice there, an estimate for us.)
TWIST_BONES = {
    "upperarm_twist_l": "upperarm_l", "lowerarm_twist_l": "lowerarm_l", "thigh_twist_l": "thigh_l",
    "upperarm_twist_r": "upperarm_r", "lowerarm_twist_r": "lowerarm_r", "thigh_twist_r": "thigh_r",
}


def vertex_coords(mesh_object) -> np.ndarray:
    count = len(mesh_object.data.vertices)
    coords = np.zeros(count * 3)
    mesh_object.data.vertices.foreach_get("co", coords)
    return coords.reshape(count, 3)


def set_vertex_coords(mesh_object, coords: np.ndarray) -> None:
    mesh_object.data.vertices.foreach_set("co", coords.astype(np.float64).ravel())
    mesh_object.data.update()


def bake_shape_keys(mesh_object) -> None:
    """Makes the macro shape (the mix of MakeHuman's shape keys) the mesh itself, and removes the keys."""
    keys = mesh_object.data.shape_keys
    if keys is None:
        return
    blocks = keys.key_blocks
    count = len(mesh_object.data.vertices)
    basis = np.zeros(count * 3)
    blocks[0].data.foreach_get("co", basis)
    mixed = basis.copy()
    for block in blocks[1:]:
        shape = np.zeros(count * 3)
        block.data.foreach_get("co", shape)
        mixed += block.value * (shape - basis)
    mesh_object.shape_key_clear()
    set_vertex_coords(mesh_object, mixed.reshape(count, 3))


def group_mask(mesh_object, group_name: str, threshold: float = 0.5) -> np.ndarray:
    """Which vertices are in a vertex group with at least `threshold` weight."""
    mask = np.zeros(len(mesh_object.data.vertices), dtype=bool)
    group = mesh_object.vertex_groups.get(group_name)
    if group is None:
        return mask
    for vertex in mesh_object.data.vertices:
        for element in vertex.groups:
            if element.group == group.index and element.weight >= threshold:
                mask[vertex.index] = True
    return mask


def remove_helpers(mesh_object) -> dict:
    """Deletes MakeHuman's helper geometry for good (the tights, the skirt, the hair cap, the teeth,
    the tongue, the eyelashes, the joint cubes), keeps the body and the eyeballs, removes the
    masking modifier. Returns the remembered groups' vertex masks, for the vertices that stay."""
    keep = group_mask(mesh_object, "body")
    for name in KEPT_HELPER_GROUPS:
        keep |= group_mask(mesh_object, name)
    remembered = {name: group_mask(mesh_object, name) for name in REMEMBERED_GROUPS}
    for modifier in list(mesh_object.modifiers):
        if modifier.type == "MASK":
            mesh_object.modifiers.remove(modifier)
    work = bmesh.new()
    work.from_mesh(mesh_object.data)
    work.verts.ensure_lookup_table()
    doomed = [work.verts[index] for index in np.flatnonzero(~keep)]
    bmesh.ops.delete(work, geom=doomed, context="VERTS")
    work.to_mesh(mesh_object.data)
    work.free()
    mesh_object.data.update()
    return {name: mask[keep] for name, mask in remembered.items()}


def read_weights(mesh_object, bones: list) -> np.ndarray:
    """The skin weights as a table: one row per vertex, one column per bone, rows summing to 1."""
    column = {group.index: bones.index(group.name) for group in mesh_object.vertex_groups if group.name in bones}
    weights = np.zeros((len(mesh_object.data.vertices), len(bones)))
    for vertex in mesh_object.data.vertices:
        for element in vertex.groups:
            if element.group in column:
                weights[vertex.index, column[element.group]] = element.weight
    totals = weights.sum(axis=1)
    if np.any(totals <= 0.0):
        raise ValueError(f"{int(np.sum(totals <= 0.0))} vertices have no bone weight")
    return weights / totals[:, None]


def write_weights(mesh_object, bones: list, weights: np.ndarray) -> None:
    """Replaces every vertex group by one group per bone with these weights."""
    for group in list(mesh_object.vertex_groups):
        mesh_object.vertex_groups.remove(group)
    groups = [mesh_object.vertex_groups.new(name=name) for name in bones]
    for vertex_index, row in enumerate(weights):
        for bone_index in np.flatnonzero(row > 0.0):
            groups[bone_index].add([vertex_index], float(row[bone_index]), "REPLACE")


def limit_weights(weights: np.ndarray, count: int = MAX_WEIGHTS_PER_VERTEX) -> np.ndarray:
    """At most `count` bones per vertex (the strongest), the rest shared out over them; what game
    engines and the glTF format's one set of joints take."""
    limited = weights.copy()
    if weights.shape[1] > count:
        weakest = np.argsort(limited, axis=1)[:, :-count]
        np.put_along_axis(limited, weakest, 0.0, axis=1)
    return limited / limited.sum(axis=1)[:, None]


def read_joints(rig) -> dict:
    """Each bone's (head, tail) in the armature's space (the armature sits at the origin, unturned)."""
    return {bone.name: (np.array(bone.head_local), np.array(bone.tail_local)) for bone in rig.data.bones}


def set_joints(rig, joints: dict) -> None:
    """Moves every bone's head and tail (rolls kept), and unlinks connected bones so each moves on
    its own."""
    _edit(rig)
    edit_bones = rig.data.edit_bones
    for bone in edit_bones:
        bone.use_connect = False
    for name, (head, tail) in joints.items():
        bone = edit_bones[name]
        bone.head = Vector(head)
        bone.tail = Vector(tail)
    bpy.ops.object.mode_set(mode="OBJECT")


def add_twist_bones(rig) -> None:
    """Adds the twist bones (TWIST_BONES): each a child of its limb bone, from the middle of it to
    its end, turned the same way (the same roll), so at rest it changes nothing."""
    _edit(rig)
    edit_bones = rig.data.edit_bones
    for name, limb_name in TWIST_BONES.items():
        limb = edit_bones[limb_name]
        twist = edit_bones.new(name)
        twist.head = (limb.head + limb.tail) * 0.5
        twist.tail = limb.tail.copy()
        twist.roll = limb.roll
        twist.parent = limb
        twist.use_connect = False
        twist.use_deform = True
    bpy.ops.object.mode_set(mode="OBJECT")


# The ankle and the wrist pass their flesh from the limb bone to the foot or the hand as a smooth
# function of the distance past the joint along the limb, the same all round the limb. MakeHuman's own
# weights there change unevenly round the ring (at one height the foot's share ran from 0.35 to 0.67),
# and a heel raised 35 degrees then pushed a fin of skin out at the back of the ankle (task B2.0, the
# "toes" pose). (bone above, bone below, the distance (m) where the lower bone's share starts to rise
# from 0, where it reaches 1, the radius (m) round the joint that is changed.) The distances follow
# MakeHuman's average shares (0.26 at 4 cm above the ankle, 0.87 at the joint, 1 at 2 cm below; the
# wrist 0.2 at 2 cm before the joint, 0.7 at it, 1 at 3 cm beyond); measured by
# .sim_output/b20_ankle_weights.py, an estimate of a smooth curve through them.
SMOOTHED_JOINTS = (
    ("calf_l", "foot_l", -0.075, 0.02, 0.10),
    ("calf_r", "foot_r", -0.075, 0.02, 0.10),
    ("lowerarm_l", "hand_l", -0.04, 0.025, 0.07),
    ("lowerarm_r", "hand_r", -0.04, 0.025, 0.07),
)


def smooth_joint_weights(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict) -> np.ndarray:
    """The ankles' and wrists' weights made smooth along the limb (SMOOTHED_JOINTS): for every vertex
    near the joint that the two bones carry most of, the pair's weight is shared out again, the lower
    bone's part rising smoothly with the distance past the joint along the upper bone. Other bones'
    weights (a thumb's, a toe's) stay as they are. Returns the new weights."""
    smoothed = weights.copy()
    for upper, lower, start_m, end_m, radius_m in SMOOTHED_JOINTS:
        head, joint = joints[upper]
        axis = (joint - head) / np.linalg.norm(joint - head)
        past = (coords - joint) @ axis
        radial = np.linalg.norm((coords - joint) - np.outer(past, axis), axis=1)
        upper_column = bones.index(upper)
        lower_column = bones.index(lower)
        pair = weights[:, upper_column] + weights[:, lower_column]
        changed = (radial < radius_m) & (past > start_m - 0.01) & (past < end_m + 0.01) & (pair > 0.5)
        t = np.clip((past - start_m) / (end_m - start_m), 0.0, 1.0)
        lower_share = t * t * (3.0 - 2.0 * t)
        smoothed[changed, lower_column] = pair[changed] * lower_share[changed]
        smoothed[changed, upper_column] = pair[changed] * (1.0 - lower_share[changed])
    return smoothed


# The shoulder's flesh (stance V1 step 2b): MakeHuman's weights pass the armpit and the deltoid from the
# trunk to the upper arm in a narrow band, so an arm swung in toward the trunk (the front arm at 18 kt
# hangs within about 15 to 25 degrees of the chest's down, the rest pose has 39) pulls the inside of the
# upper arm in by about 7 mm at a third of its length (.sim_output/stance_v1, sector.py). Smoothing the
# shares of the shoulder's bones over the mesh spreads that hand-over over more skin: the deltoid then is
# shared between the collarbone, the chest and the upper arm. (bones that are smoothed among themselves;
# the radius (m) round the shoulder joint inside which the smoothing is full, the radius where it has faded
# to nothing; the passes.) The radii and passes are this step's choice, measured by tools/stance/arm_girth.py
# and arm_picture.py before and after (notes_V1.md).
SHOULDER_SMOOTH = {
    "l": ("clavicle_l", "upperarm_l", "spine_03", "spine_02"),
    "r": ("clavicle_r", "upperarm_r", "spine_03", "spine_02"),
}
SHOULDER_SMOOTH_FULL_M = 0.07
SHOULDER_SMOOTH_NONE_M = 0.12
SHOULDER_SMOOTH_PASSES = 8


def smooth_shoulder_weights(mesh_object, coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict) -> np.ndarray:
    """The shoulder's bones' shares made smooth over the mesh round each shoulder joint
    (SHOULDER_SMOOTH): each pass gives every vertex the mean of its own and its neighbours' shares of
    those bones, scaled back to the vertex's own sum of them (so the other bones' weights, a neck's,
    stay as they are), faded from full near the joint to nothing at SHOULDER_SMOOTH_NONE_M. Returns the new weights."""
    edges = np.array([edge.vertices[:] for edge in mesh_object.data.edges], dtype=np.int64)
    count = np.bincount(edges.ravel(), minlength=weights.shape[0]).astype(float) + 1.0
    smoothed = weights.copy()
    for side, names in SHOULDER_SMOOTH.items():
        joint = joints[f"upperarm_{side}"][0]
        distance = np.linalg.norm(coords - joint, axis=1)
        t = np.clip((SHOULDER_SMOOTH_NONE_M - distance) / (SHOULDER_SMOOTH_NONE_M - SHOULDER_SMOOTH_FULL_M), 0.0, 1.0)
        fade = t * t * (3.0 - 2.0 * t)
        columns = [bones.index(name) for name in names]
        own = smoothed[:, columns].copy()
        total = own.sum(axis=1)
        shares = own.copy()
        for _ in range(SHOULDER_SMOOTH_PASSES):
            summed = shares.copy()
            np.add.at(summed, edges[:, 0], shares[edges[:, 1]])
            np.add.at(summed, edges[:, 1], shares[edges[:, 0]])
            mean = summed / count[:, None]
            row = mean.sum(axis=1)
            scale = np.where(row > 1e-9, total / np.maximum(row, 1e-9), 0.0)
            shares = mean * scale[:, None]
        changed = (fade > 0.0) & (total > 1e-6)
        smoothed[np.ix_(changed, columns)] = (own[changed] * (1.0 - fade[changed, None])
                                              + shares[changed] * fade[changed, None])
    return smoothed


# The upper arm's own skin past the armhole belongs to the arm (stance V1 step 2b): MakeHuman leaves the
# trunk's bones (spine_02, spine_03, the clavicle, the neck) a share of the upper arm's skin a third of the
# way down it, so an arm swung toward the trunk drags that skin behind and the inside of the arm flattens.
# On the arm's own skin (vertices the upper arm carries at least ARM_OWN_MIN of), the trunk's share passes
# to the upper arm between these shares of its length from the shoulder joint (smoothly; none before the
# first, all after the second). Only the skin outside the vest's armhole (sailor_kit.py's upright plane
# VEST_ARMHOLE_INSET_M inside the shoulder joint) changes, fading in from ARM_FIRM_OUTSIDE_FROM_M to
# ARM_FIRM_OUTSIDE_TO_M outside the shoulder joint: the skin under the vest keeps the trunk's weights, so
# the vest and the lycra (weighted from the skin under them) do not fold at the armpit (step 3).
ARM_FIRM_FROM = 0.12
ARM_FIRM_TO = 0.32
ARM_FIRM_OUTSIDE_FROM_M = 0.0
ARM_FIRM_OUTSIDE_TO_M = 0.012
ARM_OWN_MIN = 0.5
TRUNK_BONES = ("clavicle_{s}", "spine_01", "spine_02", "spine_03", "neck_01")


def firm_upper_arm_weights(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict) -> np.ndarray:
    """The trunk's bones' share of the upper arm's own skin moved to the upper arm, rising smoothly
    from ARM_FIRM_FROM to ARM_FIRM_TO of the upper arm's length (see above). Returns the new weights."""
    firm = weights.copy()
    for side in ("l", "r"):
        head, tail = joints[f"upperarm_{side}"]
        along_vector = tail - head
        along = (coords - head) @ along_vector / (along_vector @ along_vector)
        t = np.clip((along - ARM_FIRM_FROM) / (ARM_FIRM_TO - ARM_FIRM_FROM), 0.0, 1.0)
        outside = (coords[:, 0] - head[0]) * np.sign(head[0])  # metres outward of the shoulder joint
        u = np.clip((outside - ARM_FIRM_OUTSIDE_FROM_M) / (ARM_FIRM_OUTSIDE_TO_M - ARM_FIRM_OUTSIDE_FROM_M), 0.0, 1.0)
        share = t * t * (3.0 - 2.0 * t) * u * u * (3.0 - 2.0 * u)
        arm_column = bones.index(f"upperarm_{side}")
        trunk_columns = [bones.index(name.format(s=side)) for name in TRUNK_BONES if name.format(s=side) in bones]
        total = firm.sum(axis=1)
        own = np.where(total > 1e-9, firm[:, arm_column] / np.maximum(total, 1e-9), 0.0)
        changed = (own >= ARM_OWN_MIN) & (share > 0.0) & (along < 1.0)
        moved = firm[np.ix_(changed, trunk_columns)] * share[changed, None]
        firm[np.ix_(changed, trunk_columns)] -= moved
        firm[changed, arm_column] += moved.sum(axis=1)
    return firm


def split_twist_weights(coords: np.ndarray, weights: np.ndarray, bones: list, joints: dict) -> tuple:
    """Gives each twist bone its share of its limb bone's flesh: a vertex weighted w to the limb bone,
    a share t of the way from the limb's root joint to its far joint, keeps w (1 - t) on the limb
    bone and gives w t to the twist bone. Returns (the bone list with the twist bones, the weights)."""
    all_bones = bones + list(TWIST_BONES)
    split = np.zeros((weights.shape[0], len(all_bones)))
    split[:, :len(bones)] = weights
    for twist_name, limb_name in TWIST_BONES.items():
        head, tail = joints[limb_name]
        along = tail - head
        share = np.clip((coords - head) @ along / (along @ along), 0.0, 1.0)
        limb_column = bones.index(limb_name)
        twist_column = all_bones.index(twist_name)
        split[:, twist_column] = weights[:, limb_column] * share
        split[:, limb_column] = weights[:, limb_column] * (1.0 - share)
    return all_bones, split


def turn_round_and_ground(mesh_object, rig, coords: np.ndarray) -> tuple:
    """Turns the body half round about the vertical (MakeHuman faces Blender's -y; the game's bow is
    Godot's -z, which the glTF exporter makes from Blender's +y) and stands it with its soles at
    zero height. Returns (the new coordinates, the new joints)."""
    turned = coords * np.array([-1.0, -1.0, 1.0])
    lift = -turned[:, 2].min()
    turned[:, 2] += lift
    set_vertex_coords(mesh_object, turned)
    turn = Matrix.Translation((0.0, 0.0, lift)) @ Matrix.Rotation(math.pi, 4, "Z")
    _edit(rig)
    edit_bones = rig.data.edit_bones
    before = {bone.name: bone.matrix.copy() for bone in edit_bones}
    for bone in edit_bones:
        bone.matrix = turn @ before[bone.name]
    # The root bone stays at the origin, on the ground between the feet.
    root = edit_bones["Root"]
    root.head.z = 0.0
    root.tail.z = 0.0
    bpy.ops.object.mode_set(mode="OBJECT")
    return turned, read_joints(rig)


def bone_axes(rig) -> dict:
    """Each bone's rest axes (x, y along the bone, z) in the armature's space."""
    axes = {}
    for bone in rig.data.bones:
        matrix = bone.matrix_local.to_3x3()
        axes[bone.name] = [np.array(matrix.col[index]) for index in range(3)]
    return axes


def _edit(rig) -> None:
    """Puts the armature in edit mode, as the only selected and active object."""
    if bpy.context.object is not None and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    for obj in bpy.context.view_layer.objects:
        obj.select_set(False)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
