"""The sailor's race kit (graphics overhaul, track B, task B2.1; plan decision D1): helmet, sunglasses,
impact vest, race lycra with a number, waist harness with spreader bar and hook, neoprene shoes.
Part of tools/blender/build_sailor.py. Names and kinds as SKELETON.md section 8 says.

Parts that bend with the body (the vest, the lycra, the harness, the shoes) are made from the body's
own faces, pushed outward by the layers under them and given their thickness (Blender's Solidify),
so they carry the body's weights and move with it. Rigid parts (the helmet, the glasses, the spreader
bar with its hook) are shapes of their own parented to one bone (glTF puts them under that joint;
Godot imports them under a BoneAttachment3D).

Everything here is in Blender's axes after build_sailor turned the body round: x to the sailor's
right, +y the way he faces, z up, metres, the soles at z = 0. The layers, from the skin out (research/
impact_vest_lycra.md: vest over the wetsuit, harness over the vest; where the lycra goes was not
found): wetsuit (the body's own shader), vest, lycra, harness. The harness is outermost so its hook
is free; the lycra's hem is tucked under it.
"""

import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ZONE_TORSO, ZONE_HEAD, ZONE_ARM, ZONE_LEG, ZONE_HAND, ZONE_FOOT, ZONE_EYE, ZONE_NAIL = range(8)

# --- The layers' thicknesses (metres) -----------------------------------------------------------------
# The vest's foam: 10 to 15 mm on race vests (research/impact_vest_lycra.md); 12 mm, in blocks with
# grooves 4 mm deep, 12 mm wide, every 7 cm across and 9 cm up (the blocks' sizes an estimate: "vertical
# or segmented panels over ribs, spine and shoulders").
VEST_GAP_M = 0.0015
VEST_FOAM_M = 0.012
VEST_GROOVE_DEPTH_M = 0.004
VEST_GROOVE_WIDTH_M = 0.012
VEST_BLOCK_ACROSS_M = 0.07
VEST_BLOCK_UP_M = 0.09
# The lycra: a thin layer over the vest, 6 mm off the vest's blocks and 3 mm off the wetsuit below the
# vest (estimates), drawn as one sheet (its shader draws both sides). With 2 mm the vest poked through
# at the upper chest when the arms rose (the two parts are decimated differently: B2.1's boom pose).
LYCRA_OVER_VEST_M = VEST_GAP_M + VEST_FOAM_M + 0.006
LYCRA_OVER_SUIT_M = 0.003
# The harness: a padded belt 10 mm thick over the lycra (estimate), its back plate higher than its
# front (research/harness.md: a waist harness with a stiff back plate, about 20 to 25 cm high: an
# estimate). Heights above the soles (Godot's y), at the front and at the back.
HARNESS_GAP_M = LYCRA_OVER_SUIT_M + 0.003
HARNESS_THICK_M = 0.010
HARNESS_TOP_FRONT_M = 1.04
HARNESS_TOP_BACK_M = 1.15
HARNESS_BOTTOM_FRONT_M = 0.935
HARNESS_BOTTOM_BACK_M = 0.925
# The vest's hem sits just above the harness (research/impact_vest_lycra.md: "keep the vest's lower
# waist band free of foam so the harness sits on the body"); the lycra reaches down under the harness.
VEST_HEM_ABOVE_HARNESS_M = 0.012
LYCRA_HEM_M = 0.97
# The armholes: square to the upper arm this far inside the shoulder joint; the lycra's are larger, so
# the vest's padded shoulders show round them (estimates). The necklines: the vest's high neck 8 % up
# the line from the neck's base to the head's middle (research/impact_vest_lycra.md: "high neck"), the
# lycra's lower (estimates).
VEST_ARMHOLE_INSET_M = 0.008
LYCRA_ARMHOLE_INSET_M = 0.02
ARMHOLE_CUT_FROM_M = 1.2
VEST_NECK_UP_THE_NECK = 0.08
LYCRA_NECK_UP_THE_NECK = -0.3
# The spreader bar: 25 cm long (research/harness.md: bars of 20 to 32 cm by waist size), 5 cm high,
# 8 mm thick (estimates); the hook a round bar 7 mm in radius, its tip 4 cm above the mouth (estimates).
BAR_LENGTH_M = 0.25
BAR_HEIGHT_M = 0.05
BAR_THICK_M = 0.008
HOOK_TUBE_RADIUS_M = 0.007
HOOK_TIP_ABOVE_MOUTH_M = 0.04
# Where the game puts the hook's mouth (Game/windsurfer/figure_skeleton.gd HOOK_FORWARD_M, HOOK_UP_M):
# in front of the middle of the hip joints and above it. Read from that file by read_hook_offsets().
HOOK_FORWARD_DEFAULT_M = 0.13
HOOK_UP_DEFAULT_M = 0.05
# The shoes: 5 mm neoprene (research/feet_straps.md: 5 mm split-toe boots for windsurfing), drawn 4 mm
# off the skin with 3 mm more under the sole; up to 6 cm above the ankle joint (estimate).
SHOE_GAP_M = 0.004
SHOE_SOLE_EXTRA_M = 0.003
SHOE_UP_THE_LEG_M = 0.06
LEG_LENGTH_M = 0.859
# The helmet: a closed shell over the head, lower at the back (research/helmet_glasses.md: "the helmet
# encloses the head completely", about 2.5 cm of shell and foam): 12 mm of liner room round the skull
# and a 12 mm shell. Its front edge 2 cm above the eyes, its back edge 6 cm below the middle of the
# head; a short peak of 2.5 cm (the plan's "brim"; the research's example has none: an estimate).
HELMET_ROOM_M = 0.012
HELMET_SHELL_M = 0.012
HELMET_FRONT_ABOVE_EYES_M = 0.02
HELMET_BACK_BELOW_MIDDLE_M = 0.06
HELMET_PEAK_M = 0.025
# The glasses: a wraparound band 4.4 cm high, 14 mm in front of the eyes, round to the temples, the
# arms back to the ears; 2.5 mm thick (research/helmet_glasses.md: wraparound, dark polarised lenses).
GLASSES_HEIGHT_M = 0.044
GLASSES_OFF_FACE_M = 0.014
GLASSES_THICK_M = 0.0025
# Triangle budget of the kit at full detail: at most 10 000 (the brief).
KIT_TRIANGLE_BUDGET = 10000
# Each skinned part's single surface is decimated to about this many triangles before it gets its
# thickness (which about doubles it).
TARGET_TRIANGLES = {"Kit_Vest": 1150, "Kit_Lycra": 2000, "Kit_Harness": 450, "Kit_Shoe_L": 750, "Kit_Shoe_R": 750}

# The kit's colours (estimates: research/impact_vest_lycra.md "use neutral placeholders"; the helmet
# solid and light; the hook steel). (base colour, roughness, metallic)
MATERIALS = {
    "kit_vest": ((0.10, 0.11, 0.12), 0.7, 0.0),
    "kit_harness": ((0.03, 0.035, 0.05), 0.55, 0.0),
    "kit_hook": ((0.62, 0.64, 0.66), 0.3, 1.0),
    "kit_bar": ((0.05, 0.05, 0.06), 0.4, 0.0),
    "kit_helmet": ((0.85, 0.85, 0.82), 0.35, 0.0),
    "kit_glasses_frame": ((0.02, 0.02, 0.02), 0.4, 0.0),
    "kit_glasses_lens": ((0.02, 0.03, 0.05), 0.06, 0.7),
    "kit_shoe": ((0.022, 0.023, 0.026), 0.45, 0.0),
    "kit_lycra": ((0.95, 0.75, 0.05), 0.75, 0.0),
}


def read_hook_offsets(repo) -> tuple:
    """HOOK_FORWARD_M and HOOK_UP_M from Game/windsurfer/figure_skeleton.gd (metres)."""
    text = (repo / "Game" / "windsurfer" / "figure_skeleton.gd").read_text(encoding="utf-8")
    values = {"HOOK_FORWARD_M": HOOK_FORWARD_DEFAULT_M, "HOOK_UP_M": HOOK_UP_DEFAULT_M}
    for line in text.splitlines():
        for name in values:
            if line.startswith(f"const {name}: float = "):
                values[name] = float(line.split("=", 1)[1].split("#")[0])
    return values["HOOK_FORWARD_M"], values["HOOK_UP_M"]


def build_kit(repo, body, rig, coords: np.ndarray, zones: np.ndarray, values: np.ndarray, head_middle: np.ndarray) -> dict:
    """Makes every kit part next to the body; returns {"parts": {name: triangles}, "hook": {...}}."""
    bones = rig.data.bones
    hip_mid = 0.5 * (np.array(bones["thigh_l"].head_local) + np.array(bones["thigh_r"].head_local))
    forward_m, up_m = read_hook_offsets(repo)
    hook_mouth = hip_mid + np.array([0.0, forward_m, up_m])
    triangles = {}
    torso = zones == ZONE_TORSO
    height = coords[:, 2]
    upper_arm = (zones == ZONE_ARM) & (values < 0.3)
    low_neck = (zones == ZONE_HEAD) & (values < 0.35)
    front_y, back_y = hip_mid[1] + 0.12, hip_mid[1] - 0.12

    vest_hem_front = HARNESS_TOP_FRONT_M + VEST_HEM_ABOVE_HARNESS_M
    vest_hem_back = HARNESS_TOP_BACK_M + VEST_HEM_ABOVE_HARNESS_M
    vest_planes = [_sloped_plane(front_y, vest_hem_front, back_y, vest_hem_back, keep_above=True),
                   _neck_plane(bones, head_middle, VEST_NECK_UP_THE_NECK)] + _armhole_planes(bones, VEST_ARMHOLE_INSET_M)

    def vest_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        return VEST_GAP_M - VEST_GROOVE_DEPTH_M * _grooves(points)

    part = _cut_part(body, "Kit_Vest", torso | upper_arm | low_neck, vest_planes, vest_offset, "kit_vest")
    triangles["Kit_Vest"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Vest"], VEST_FOAM_M)

    lycra_planes = [_sloped_plane(front_y, LYCRA_HEM_M, back_y, LYCRA_HEM_M, keep_above=True),
                    _neck_plane(bones, head_middle, LYCRA_NECK_UP_THE_NECK)] + _armhole_planes(bones, LYCRA_ARMHOLE_INSET_M)

    def lycra_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        # Over the vest where the vest is (above its hem, inside its armholes), over the suit below.
        hem = _sloped_height(points[:, 1], front_y, vest_hem_front, back_y, vest_hem_back)
        over_vest = np.clip((points[:, 2] - hem + 0.03) / 0.03, 0.0, 1.0)
        over_vest = over_vest * over_vest * (3.0 - 2.0 * over_vest)
        return LYCRA_OVER_SUIT_M + (LYCRA_OVER_VEST_M - LYCRA_OVER_SUIT_M) * over_vest

    part = _cut_part(body, "Kit_Lycra", torso | upper_arm | low_neck, lycra_planes, lycra_offset, "kit_lycra")
    triangles["Kit_Lycra"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Lycra"], 0.0)
    _lycra_number_uvs(part)

    harness_planes = [_sloped_plane(front_y, HARNESS_TOP_FRONT_M, back_y, HARNESS_TOP_BACK_M, keep_above=False),
                      _sloped_plane(front_y, HARNESS_BOTTOM_FRONT_M, back_y, HARNESS_BOTTOM_BACK_M, keep_above=True)]
    upper_leg = (zones == ZONE_LEG) & (values < 0.2)
    part = _cut_part(body, "Kit_Harness", torso | upper_leg, harness_planes,
                     lambda points, normals: np.full(len(points), HARNESS_GAP_M), "kit_harness")
    triangles["Kit_Harness"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Harness"], HARNESS_THICK_M)

    def shoe_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        return SHOE_GAP_M + SHOE_SOLE_EXTRA_M * np.clip(-normals[:, 2] * 2.0 - 1.0, 0.0, 1.0)

    for side, name in (("l", "Kit_Shoe_L"), ("r", "Kit_Shoe_R")):
        sign = -1.0 if side == "l" else 1.0
        on_side = coords[:, 0] * sign > 0.0
        low_leg = (zones == ZONE_LEG) & (values > 0.8)
        toenails = (zones == ZONE_NAIL) & (height < 0.06)
        knee = np.array(bones[f"calf_{side}"].head_local)
        ankle = np.array(bones[f"foot_{side}"].head_local)
        down_the_shin = (ankle - knee) / np.linalg.norm(ankle - knee)
        top = (ankle - down_the_shin * SHOE_UP_THE_LEG_M, down_the_shin)
        part = _cut_part(body, name, on_side & ((zones == ZONE_FOOT) | low_leg | toenails), [top], shoe_offset, "kit_shoe")
        triangles[name] = _decimate_and_thicken(part, TARGET_TRIANGLES[name], 0.0)

    skull = (zones == ZONE_HEAD) & (values > 0.5)
    eyes = zones == ZONE_EYE
    triangles["Kit_Helmet"] = _helmet(rig, coords[skull], coords[eyes], head_middle)
    triangles["Kit_Glasses"] = _glasses(rig, coords[skull], coords[eyes], head_middle)
    harness_front_y = _harness_front_at(hook_mouth, coords, torso & (height > hook_mouth[2] - 0.02) & (height < hook_mouth[2] + 0.02))
    triangles["Kit_Hook"], hook = _hook(rig, hook_mouth, harness_front_y + HARNESS_GAP_M + HARNESS_THICK_M, coords, torso)
    total = sum(triangles.values())
    print(f"kit: {total} triangles ({', '.join(f'{name} {count}' for name, count in triangles.items())})")
    if total > KIT_TRIANGLE_BUDGET:
        print(f"WARNING: the kit has {total} triangles, more than the budget of {KIT_TRIANGLE_BUDGET}")
    return {"parts": triangles, "hook": hook}


# --- Parts made from the body's faces ----------------------------------------------------------------


def _sloped_height(y: np.ndarray, front_y: float, front_z: float, back_y: float, back_z: float) -> np.ndarray:
    """The height of a cut that runs from front_z at the front (front_y) to back_z at the back."""
    t = np.clip((y - back_y) / (front_y - back_y), 0.0, 1.0)
    return back_z + (front_z - back_z) * t


def _sloped_plane(front_y: float, front_z: float, back_y: float, back_z: float, keep_above: bool) -> tuple:
    """A plane across the body from front_z at the front to back_z at the back: (point, normal), the
    normal toward the side kept."""
    run = np.array([0.0, front_y - back_y, front_z - back_z])
    normal = np.cross(np.array([1.0, 0.0, 0.0]), run)
    normal = normal / np.linalg.norm(normal)
    if (normal[2] > 0.0) != keep_above:
        normal = -normal
    return np.array([0.0, back_y, back_z]), normal


def _armhole_planes(bones, inset_m: float) -> list:
    """The two armholes: upright planes `inset_m` inside each shoulder joint, keeping the body's
    side, cutting only above ARMHOLE_CUT_FROM_M (an infinite plane would also cut the hips)."""
    planes = []
    for side, inward in (("l", 1.0), ("r", -1.0)):
        shoulder = np.array(bones[f"upperarm_{side}"].head_local)
        planes.append((shoulder + np.array([inward * inset_m, 0.0, 0.0]), np.array([inward, 0.0, 0.0]), ARMHOLE_CUT_FROM_M))
    return planes


def _neck_plane(bones, head_middle: np.ndarray, share_up_the_neck: float) -> tuple:
    """The neckline: square to the line from the neck's base to the middle of the head (the suit's
    collar line, sailor_zones.py), `share_up_the_neck` of the way up it, keeping the body below."""
    base = np.array(bones["neck_01"].head_local)
    line = head_middle - base
    return base + line * share_up_the_neck, -line / np.linalg.norm(line)


def _grooves(coords: np.ndarray) -> np.ndarray:
    """1 in the vest's grooves, 0 on its blocks, a smooth profile across each groove: vertical grooves
    every VEST_BLOCK_ACROSS_M across the body (from its middle) and horizontal ones every
    VEST_BLOCK_UP_M up it, in the rest pose."""
    def channel(position: np.ndarray, spacing: float) -> np.ndarray:
        distance = np.abs(((position / spacing) + 0.5) % 1.0 - 0.5) * spacing
        return np.clip(1.0 - distance / (0.5 * VEST_GROOVE_WIDTH_M), 0.0, 1.0) ** 2
    return np.maximum(channel(coords[:, 0], VEST_BLOCK_ACROSS_M), channel(coords[:, 2] - 1.0, VEST_BLOCK_UP_M))


def _cut_part(body, name: str, region: np.ndarray, planes: list, offset_of, material: str):
    """A copy of the body (its weights, its armature) with only the faces whose corners are all in
    `region`, cut cleanly by `planes` (each (point, normal[, lowest height cut]), the normal toward the side kept; the new
    vertices on a cut get their weights blended from the edge's ends), its largest piece kept, each
    vertex then pushed out along its normal by offset_of(points, normals), with its own material."""
    part = body.copy()
    part.data = body.data.copy()
    part.name = name
    part.data.name = name
    bpy.context.collection.objects.link(part)
    work = bmesh.new()
    work.from_mesh(part.data)
    work.verts.ensure_lookup_table()
    doomed = [face for face in work.faces if not all(region[vertex.index] for vertex in face.verts)]
    bmesh.ops.delete(work, geom=doomed, context="FACES")
    for plane in planes:
        point, normal = plane[0], plane[1]
        lowest = plane[2] if len(plane) > 2 else -1.0
        geometry = [vertex for vertex in work.verts if vertex.co.z > lowest]
        geometry += [edge for edge in work.edges if all(vertex.co.z > lowest for vertex in edge.verts)]
        geometry += [face for face in work.faces if all(vertex.co.z > lowest for vertex in face.verts)]
        bmesh.ops.bisect_plane(work, geom=geometry, dist=1e-6, plane_co=Vector(point), plane_no=Vector(normal),
                               clear_inner=True)
    _keep_largest_piece(work)
    work.normal_update()
    points = np.array([vertex.co[:] for vertex in work.verts])
    normals = np.array([vertex.normal[:] for vertex in work.verts])
    moved = points + normals * offset_of(points, normals)[:, None]
    for vertex, place in zip(work.verts, moved):
        vertex.co = Vector(place)
    work.to_mesh(part.data)
    work.free()
    part.data.materials.clear()
    part.data.materials.append(_material(material))
    while part.data.uv_layers:
        part.data.uv_layers.remove(part.data.uv_layers[0])
    return part


def _keep_largest_piece(work) -> None:
    """Deletes every piece of the mesh but the one with the most faces (cuts can leave crumbs)."""
    work.faces.ensure_lookup_table()
    seen = set()
    pieces = []
    for start in work.faces:
        if start.index in seen:
            continue
        piece = []
        stack = [start]
        seen.add(start.index)
        while stack:
            face = stack.pop()
            piece.append(face)
            for edge in face.edges:
                for neighbour in edge.link_faces:
                    if neighbour.index not in seen:
                        seen.add(neighbour.index)
                        stack.append(neighbour)
        pieces.append(piece)
    pieces.sort(key=len, reverse=True)
    crumbs = [face for piece in pieces[1:] for face in piece]
    bmesh.ops.delete(work, geom=crumbs, context="FACES")
    bmesh.ops.delete(work, geom=[vertex for vertex in work.verts if not vertex.link_faces], context="VERTS")


def _apply(part, modifier) -> None:
    """Applies one modifier (it must be first in the stack) with `part` as the active object."""
    with bpy.context.temp_override(object=part, active_object=part, selected_objects=[part], selected_editable_objects=[part]):
        bpy.ops.object.modifier_apply(modifier=modifier.name)


def _decimate_and_thicken(part, target_triangles: int, thickness_m: float) -> int:
    """Decimates the single surface to about `target_triangles` and, with a thickness, makes it a
    solid shell outward (with a rim at its edges). The armature modifier is put back last."""
    armatures = [(modifier.name, modifier.object) for modifier in part.modifiers if modifier.type == "ARMATURE"]
    for modifier in list(part.modifiers):
        part.modifiers.remove(modifier)
    count = _triangles(part)
    if count > target_triangles:
        decimate = part.modifiers.new("Decimate", "DECIMATE")
        decimate.decimate_type = "COLLAPSE"
        decimate.ratio = target_triangles / count
        decimate.use_collapse_triangulate = True
        _apply(part, decimate)
    if thickness_m > 0.0:
        solidify = part.modifiers.new("Solidify", "SOLIDIFY")
        solidify.thickness = thickness_m
        solidify.offset = 1.0
        solidify.use_rim = True
        # Not "even thickness": it scales the offset up at sharp folds and pushed a spike 10 cm out of
        # the harness's back where the cut meets the buttocks.
        solidify.use_even_offset = False
        _apply(part, solidify)
    for name, target in armatures:
        armature = part.modifiers.new(name, "ARMATURE")
        armature.object = target
    part.data.shade_smooth()
    return _triangles(part)


def _lycra_number_uvs(lycra) -> None:
    """The lycra's UV for its shader: u across the body (0.5 in the middle, 1 m of the body = 1 unit),
    v half the height above the soles (metres; halved so every value stays between 0 and 1, which
    Godot's mesh compression keeps exact); its second UV's x: 0 on the front, 1 on the back (the
    number is drawn on the chest and on the back, Game/windsurfer/sailor_lycra.gdshader)."""
    mesh = lycra.data
    flat = mesh.uv_layers.new(name="UVMap")
    side = mesh.uv_layers.new(name="side")
    count = len(mesh.loops)
    corner_vertex = np.zeros(count, dtype=np.int64)
    mesh.loops.foreach_get("vertex_index", corner_vertex)
    points = np.zeros(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)[corner_vertex]
    centre_y = 0.5 * (points[:, 1].min() + points[:, 1].max())
    back = (points[:, 1] < centre_y).astype(float)
    # Blender's v runs up and glTF's down: the exporter writes 1 - v (as for the body's zones).
    flat.data.foreach_set("uv", np.column_stack([0.5 + points[:, 0], 1.0 - 0.5 * points[:, 2]]).astype(np.float64).ravel())
    side.data.foreach_set("uv", np.column_stack([back, np.full(count, 1.0)]).astype(np.float64).ravel())
    mesh.uv_layers.active_index = 0


def _harness_front_at(point: np.ndarray, coords: np.ndarray, band: np.ndarray) -> float:
    """The body's front (largest y) near the middle line at the hook's height."""
    near = band & (np.abs(coords[:, 0]) < 0.03)
    return float(coords[near, 1].max()) if near.any() else point[1] - 0.04


def _triangles(part) -> int:
    return sum(len(polygon.vertices) - 2 for polygon in part.data.polygons)


# --- Rigid parts ------------------------------------------------------------------------------------------


def _rigid_object(rig, name: str, work, bone: str, materials: list):
    """A mesh object from a bmesh, in world (armature) coordinates, parented to `bone`."""
    mesh = bpy.data.meshes.new(name)
    work.to_mesh(mesh)
    work.free()
    for material in materials:
        mesh.materials.append(_material(material))
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    part.parent = rig
    part.parent_type = "BONE"
    part.parent_bone = bone
    bpy.context.view_layer.update()
    part.matrix_world = Matrix.Identity(4)
    mesh.shade_smooth()
    return part


def _thicken_rigid(part, thickness_m: float, offset: float) -> int:
    solidify = part.modifiers.new("Solidify", "SOLIDIFY")
    solidify.thickness = thickness_m
    solidify.offset = offset
    solidify.use_rim = True
    solidify.use_even_offset = True
    _apply(part, solidify)
    return _triangles(part)


def _helmet(rig, skull: np.ndarray, eyes: np.ndarray, head_middle: np.ndarray) -> int:
    """An ellipsoid shell round the skull (its room HELMET_ROOM_M), cut by a plane from 2 cm above the
    eyes at the front to 6 cm below the head's middle at the back, a short peak at the front, 12 mm
    thick outward."""
    eye_top = eyes[:, 2].max()
    centre = np.array([0.0, 0.5 * (skull[:, 1].min() + skull[:, 1].max()), head_middle[2]])
    above = skull[skull[:, 2] > centre[2]]
    radii = np.array([np.abs(above[:, 0]).max(), 0.5 * (skull[:, 1].max() - skull[:, 1].min()), above[:, 2].max() - centre[2]])
    radii += HELMET_ROOM_M
    front_z = eye_top + HELMET_FRONT_ABOVE_EYES_M
    back_z = head_middle[2] - HELMET_BACK_BELOW_MIDDLE_M
    work = bmesh.new()
    bmesh.ops.create_uvsphere(work, u_segments=32, v_segments=20, radius=1.0)
    for vertex in work.verts:
        vertex.co = Vector(centre + np.array(vertex.co) * radii)

    point, normal = _sloped_plane(centre[1] + radii[1], front_z, centre[1] - radii[1], back_z, keep_above=True)
    bmesh.ops.bisect_plane(work, geom=work.verts[:] + work.edges[:] + work.faces[:], dist=1e-6, plane_co=Vector(point),
                           plane_no=Vector(normal), clear_inner=True)
    # The peak: the front part of the edge pulled out forward and a little down.
    edge = [e for e in work.edges if e.is_boundary]
    front_edges = [e for e in edge if all(v.co.y - centre[1] > 0.55 * radii[1] for v in e.verts)]
    made = bmesh.ops.extrude_edge_only(work, edges=front_edges)
    for vertex in [g for g in made["geom"] if isinstance(g, bmesh.types.BMVert)]:
        outward = Vector((vertex.co.x - centre[0], vertex.co.y - centre[1], 0.0)).normalized()
        vertex.co += outward * HELMET_PEAK_M + Vector((0.0, 0.0, -0.3 * HELMET_PEAK_M))
    part = _rigid_object(rig, "Kit_Helmet", work, "head", ["kit_helmet"])
    return _thicken_rigid(part, HELMET_SHELL_M, 1.0)


def _glasses(rig, skull: np.ndarray, eyes: np.ndarray, head_middle: np.ndarray) -> int:
    """A wraparound band in front of the eyes round to the temples (the lens), and two arms back to
    the ears (the frame)."""
    eye_mid_z = 0.5 * (eyes[:, 2].min() + eyes[:, 2].max())
    level = skull[np.abs(skull[:, 2] - eye_mid_z) < 0.015]
    centre_y = head_middle[1] - 0.01
    half_width = np.abs(level[:, 0]).max() + GLASSES_OFF_FACE_M * 0.6
    front = eyes[:, 1].max() - centre_y + GLASSES_OFF_FACE_M
    work = bmesh.new()
    rows = []
    steps = 18
    for bottom in (True, False):
        row = []
        for index in range(steps + 1):
            angle_deg = -80.0 + 160.0 * index / steps
            angle = math.radians(angle_deg)
            if bottom:
                # The lower edge: raised over the nose and toward the temples (two lenses' shape).
                row_z = eye_mid_z - 0.45 * GLASSES_HEIGHT_M + 0.014 * math.exp(-(angle_deg / 12.0) ** 2) \
                    + 0.012 * (abs(angle_deg) / 80.0) ** 2
            else:
                row_z = eye_mid_z + 0.55 * GLASSES_HEIGHT_M - 0.006 * (abs(angle_deg) / 80.0) ** 2
            row.append(work.verts.new((half_width * math.sin(angle), centre_y + front * math.cos(angle), row_z)))
        rows.append(row)
    for index in range(steps):
        face = work.faces.new((rows[0][index], rows[0][index + 1], rows[1][index + 1], rows[1][index]))
        face.material_index = 0
    # The arms: from each end of the band back along the head to the ears.
    for sign in (-1.0, 1.0):
        start = rows[0][0] if sign < 0 else rows[0][-1]
        x0, y0 = start.co.x, start.co.y
        z0 = eye_mid_z + 0.012
        corners = [work.verts.new((x0, y0, z0)), work.verts.new((x0, y0, z0 + 0.008)),
                   work.verts.new((x0, centre_y + 0.005, z0 + 0.008)),
                   work.verts.new((x0, centre_y + 0.005, z0))]
        face = work.faces.new(corners if sign > 0 else corners[::-1])
        face.material_index = 1
    work.normal_update()
    for face in work.faces:
        if face.normal.y < 0.0 and face.material_index == 0:
            face.normal_flip()
    part = _rigid_object(rig, "Kit_Glasses", work, "head", ["kit_glasses_lens", "kit_glasses_frame"])
    return _thicken_rigid(part, GLASSES_THICK_M, 1.0)


def _hook(rig, mouth: np.ndarray, bar_back_y: float, coords: np.ndarray, torso: np.ndarray) -> tuple:
    """The spreader bar (a plate curved round the front of the harness) and the hook: a round bar
    bent in a U that opens upward, whose inside bottom (where the harness line rests: the mouth) is
    at `mouth`, the game's hook point. Returns (triangles, the hook's numbers for the bone list)."""
    work = bmesh.new()
    # The bar: across the belly, bending back with the body at its ends (a circle's arc of radius
    # 0.25 m round a point behind the hook), BAR_THICK_M thick, centred at the mouth's height.
    bar_front_y = bar_back_y + BAR_THICK_M
    radius = 0.25
    columns = 12
    grid = []
    for row_z in (mouth[2] - 0.5 * BAR_HEIGHT_M, mouth[2] + 0.5 * BAR_HEIGHT_M):
        for depth in (bar_back_y, bar_front_y):
            line = []
            for index in range(columns + 1):
                angle = (index / columns - 0.5) * BAR_LENGTH_M / radius
                line.append(work.verts.new((radius * math.sin(angle), depth - radius * (1.0 - math.cos(angle)), row_z)))
            grid.append(line)
    bottom_back, bottom_front, top_back, top_front = grid
    for index in range(columns):
        work.faces.new((top_front[index], top_front[index + 1], top_back[index + 1], top_back[index]))
        work.faces.new((bottom_back[index], bottom_back[index + 1], bottom_front[index + 1], bottom_front[index]))
        work.faces.new((bottom_front[index], bottom_front[index + 1], top_front[index + 1], top_front[index]))
        work.faces.new((top_back[index], top_back[index + 1], bottom_back[index + 1], bottom_back[index]))
    for end in (0, columns):
        work.faces.new((bottom_back[end], bottom_front[end], top_front[end], top_back[end]))
    bar_faces = list(work.faces)
    # The hook: a U in the middle plane, from the bar's front face down round the mouth and up to the
    # tip. The rope rests at the mouth, so the bar's centre line runs a tube's radius below it.
    gap = max(mouth[1] - bar_front_y, HOOK_TUBE_RADIUS_M * 1.2)
    u_radius = gap + HOOK_TUBE_RADIUS_M  # from the U's centre to the tube's centre line
    u_centre = np.array([0.0, bar_front_y + gap, mouth[2] + gap])
    path = [np.array([0.0, bar_front_y, u_centre[2]])]
    for step in range(1, 12):
        angle = math.pi * step / 12.0  # from behind the mouth, under it, to in front of it
        path.append(u_centre + np.array([0.0, -u_radius * math.cos(angle), -u_radius * math.sin(angle)]))
    path.append(u_centre + np.array([0.0, u_radius, 0.0]))
    path.append(np.array([0.0, u_centre[1] + u_radius, mouth[2] + HOOK_TIP_ABOVE_MOUTH_M]))
    rings = []
    sides = 8
    for index, point in enumerate(path):
        ahead = path[min(index + 1, len(path) - 1)] - path[max(index - 1, 0)]
        ahead = ahead / np.linalg.norm(ahead)
        across = np.array([1.0, 0.0, 0.0])
        up = np.cross(ahead, across)
        ring = []
        for side in range(sides):
            angle = 2.0 * math.pi * side / sides
            ring.append(work.verts.new(tuple(point + HOOK_TUBE_RADIUS_M * (across * math.cos(angle) + up * math.sin(angle)))))
        rings.append(ring)
    for ring_index in range(len(rings) - 1):
        for side in range(sides):
            face = work.faces.new((rings[ring_index][side], rings[ring_index][(side + 1) % sides],
                                   rings[ring_index + 1][(side + 1) % sides], rings[ring_index + 1][side]))
            face.material_index = 1
    tip = work.faces.new(rings[-1][::-1])
    tip.material_index = 1
    for face in bar_faces:
        face.material_index = 0
    work.normal_update()
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    part = _rigid_object(rig, "Kit_Hook", work, "pelvis", ["kit_bar", "kit_hook"])
    # The hook's real mouth: at the game's hook height, as far forward as the bar lets it be.
    real_mouth = np.array([mouth[0], bar_front_y + gap, mouth[2]])

    def godot(point: np.ndarray) -> list:
        return [round(float(point[0]), 5), round(float(point[2]), 5), round(float(-point[1]), 5)]

    hook = {
        "bone": "pelvis",
        "mouth": godot(real_mouth),
        "figure_skeleton_hook": godot(mouth),
        "mouth_ahead_of_figure_skeleton_m": round(float(real_mouth[1] - mouth[1]), 4),
        "about": "mouth: the inside bottom of the hook, where a harness line rests, in model space (Godot axes). "
                 "figure_skeleton_hook: FigureSkeleton's hook point (HOOK_FORWARD_M in front of the middle of the "
                 "hip joints, HOOK_UP_M above it), which lies inside the belly of this body, so the hook's mouth is "
                 "built as near it as the harness and the spreader bar allow: at its height, "
                 "mouth_ahead_of_figure_skeleton_m further forward. The hook opens upward; its tip is "
                 "tip_above_mouth_m higher.",
        "tip_above_mouth_m": HOOK_TIP_ABOVE_MOUTH_M,
    }
    return _triangles(part), hook


def _material(name: str):
    material = bpy.data.materials.get(name)
    if material is not None:
        return material
    colour, roughness, metallic = MATERIALS[name]
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*colour, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    material.diffuse_color = (*colour, 1.0)
    return material
