"""Stance package V1, steps 2 and 3: the arm as the picture shows it.

Step 1's girth (tools/stance/arm_girth.py) is the convex hull round the arm's skin: it cannot see an
arm flattened to an oval and seen edge on, or a dent. This script measures what a picture shows:

  - the arm's silhouette width at the middle of the upper arm (u50) and at the forearm's belly (f25)
    and middle (f50), as a share of the face's width, seen from four orthographic cameras: from ahead
    (the bow), at the videos' side camera (windward, 45 degrees off square toward the bow), square from
    windward, and along the game's follow camera (6 m behind the board, 2.2 m up, at the chest);
  - the true cross-section (square to the bone, the whole body's skin, not the hull) at 25 and 33 % of
    the upper arm: its narrowest and widest caliper (an arm flattened to an oval has a small narrowest);
  - pictures: the posed sailor from the four cameras, close (1.3 m across), rest and both poses, one
    JPG sheet per run (--sheet=<file.jpg>).

    tools/blender.sh tools/stance/arm_picture.py [--poses=<name>=<dump.json> ...] [--json=<file>] [--sheet=<file.jpg>]

The silhouette width: the arm's skin is cut by the plane that holds the camera's line of sight and is
square to the bone as the picture shows it; the cut's spread across the picture is the width there
(exact for an orthographic picture; the arm's own outline, what lies behind it is not counted). The
face's width is the true width across the cheeks (step 1's 14.1 cm), the same for every view, so the
share is what the done-when line of PLAN.md's V1 asks: the arm against the face at one scale.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import arm_girth as ag  # noqa: E402

UPPER = ["upperarm_{s}", "upperarm_twist_{s}"]
LOWER = ["lowerarm_{s}", "lowerarm_twist_{s}"]
NEAR_M = 0.12          # cut points further than this from the measuring point are not this part of the arm
WEIGHT_MIN = 0.25      # a face is the part's skin when each corner weighs at least this on the part's bones
FOLLOW_EYE = (0.0, 2.2, 6.0)  # Game/camera/camera_rig.gd follow_offset (board axes, behind and up)
SHEET_CELL = 480
CLOSE_M = 1.3


def g2b(x: float, y: float, z: float) -> Vector:
    return Vector((x, -z, y))  # Godot (x, y, z) -> Blender (x, -z, y)


def part_weights(body, names):
    idx = {body.vertex_groups[n].index for n in names if n in body.vertex_groups}
    return [sum(g.weight for g in v.groups if g.group in idx) for v in body.data.vertices]


def cut_points(bm_src, weights, point, normal):
    """Points of the skin (faces whose corners all weigh >= WEIGHT_MIN, or the whole skin if weights is None)
    cut by the plane (point, normal), within NEAR_M of the point, of the cut's piece nearest the point."""
    bm = bm_src.copy()
    if weights is not None:
        drop = [f for f in bm.faces if any(weights[v.index] < WEIGHT_MIN for v in f.verts)]
        bmesh.ops.delete(bm, geom=drop, context="FACES_ONLY")
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=point, plane_no=normal, clear_inner=False, clear_outer=False)
    cut = [g for g in res["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
    comps = ag.loops_of(cut)
    pts = []
    if comps:
        comp = min(comps, key=lambda c: min((v.co - point).length for e in c for v in e.verts))
        pts = [v.co.copy() for e in comp for v in e.verts if (v.co - point).length <= NEAR_M]
    bm.free()
    return pts


def silhouette_width(bm, weights, point, axis, look):
    """Width (m) of the part's outline across the picture at `point`, or None when the bone points at the camera."""
    a = axis - look * axis.dot(look)
    if a.length < 0.5:  # within 30 degrees of end on: the cut runs along the limb, not across it
        return None
    a.normalize()
    n = look.cross(a).normalized()
    pts = cut_points(bm, weights, point, a)
    if len(pts) < 3:
        return None
    s = [(p - point).dot(n) for p in pts]
    return max(s) - min(s)


def calipers(pts, point, axis):
    """(narrowest, widest) caliper (m) of the points seen along the bone."""
    u = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
    w = axis.cross(u)
    xy = np.array([((p - point).dot(u), (p - point).dot(w)) for p in pts])
    widths = []
    for k in range(90):
        t = math.pi * k / 90
        d = xy @ np.array([math.cos(t), math.sin(t)])
        widths.append(d.max() - d.min())
    return min(widths), max(widths)


def views_for(arm):
    """{name: look direction (Blender)} for the current pose, and the chest point the cameras aim at."""
    pose = arm.pose.bones
    world = arm.matrix_world
    chest = 0.5 * ((world @ pose["upperarm_l"].head) + (world @ pose["upperarm_r"].head))
    hands = 0.5 * ((world @ pose["hand_l"].head) + (world @ pose["hand_r"].head))
    pelvis = world @ pose["pelvis"].head
    # the sailor hangs to windward of his hands: that side's sign on the board's x (Blender x = Godot x)
    windward = 1.0 if (pelvis.x - hands.x) >= 0.0 else -1.0
    bow = g2b(0, 0, -1)
    up = g2b(0, 1, 0)
    side_cam = (Vector((windward, 0, 0)) * math.cos(math.radians(45)) + bow * math.sin(math.radians(45))).normalized()
    eye = g2b(*FOLLOW_EYE)
    views = {
        "ahead": (-bow).normalized(),
        "side45": -side_cam,
        "windward": Vector((-windward, 0, 0)),
        "follow": (chest - eye).normalized(),
    }
    return views, chest, up


def smoothstep(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def suit_push_m(body, girth_m=0.0, sleeve_to=0.974, leg_to=0.977):
    """Per vertex, how far Game/windsurfer/sailor_suit.gdshader's vertex() pushes the skin out along its normal
    (the build's girth, the wrist's extra, the arm's bulk, the neoprene's thickness), from the second UV map
    (UV2: x along the limb, y the zone). Defaults: girth 0 (the thinnest racer) and the full suit."""
    me = body.data
    if len(me.uv_layers) < 2:
        return None
    uv = me.uv_layers[1].data
    push = [0.0] * len(me.vertices)
    for loop in me.loops:
        x, v = uv[loop.index].uv
        zone = int(math.floor((1.0 - v) * 8.0))  # glTF's v is flipped on import; ZONE_SLOTS 8
        p = 0.0
        if zone == 0:
            p += girth_m
        elif zone == 2:  # ZONE_ARM
            p += girth_m * (1.0 - 0.5 * smoothstep(0.4, 0.75, x) - 0.4 * smoothstep(0.75, 1.0, x))
            p += 0.003 * smoothstep(0.7, 0.97, x)
            p += (1.0 - min(max(girth_m / 0.012, 0.0), 1.0)) * (ARM_BULK_M * (smoothstep(0.1, 0.3, x) - smoothstep(0.42, 0.52, x))
                                                                 + FOREARM_BULK_M * (smoothstep(0.52, 0.62, x) - smoothstep(0.75, 0.95, x)))
            if x < sleeve_to:
                p += 0.004 * smoothstep(0.03, 0.2, x)
        elif zone == 3 and x < leg_to:
            p += girth_m * (1.0 - 0.6 * smoothstep(0.35, 0.65, x) - 0.4 * smoothstep(0.75, 1.0, x)) + 0.002
        push[loop.vertex_index] = p
    return push


SUIT_PUSH = {"on": True, "cache": None}
# sailor_suit.gdshader's arm_bulk_m and forearm_bulk_m (--forearm_bulk_m= for the value before a change)
ARM_BULK_M = 0.002
FOREARM_BULK_M = 0.0062


def posed_skin(body):
    """The posed Body skin (bmesh, world), pushed out as the game's suit shader does when SUIT_PUSH is on."""
    bm = ag.evaluated_verts(body)
    if SUIT_PUSH["on"]:
        if SUIT_PUSH["cache"] is None:
            SUIT_PUSH["cache"] = suit_push_m(body)
        push = SUIT_PUSH["cache"]
        if push is not None:
            bm.normal_update()
            bm.verts.ensure_lookup_table()
            for v in bm.verts:
                v.co += v.normal * push[v.index]
    return bm


def measure_pose(arm, body):
    bm = posed_skin(body)
    views, chest, _ = views_for(arm)
    world = arm.matrix_world
    pose = arm.pose.bones
    out = {"silhouette_cm": {}, "section_cm": {}}
    for s in ("l", "r"):
        sh = world @ pose["upperarm_" + s].head
        el = world @ pose["lowerarm_" + s].head
        wr = world @ pose["hand_" + s].head
        wu = part_weights(body, [n.format(s=s) for n in UPPER])
        wl = part_weights(body, [n.format(s=s) for n in LOWER])
        ua, la = (el - sh).normalized(), (wr - el).normalized()
        for view, look in views.items():
            for label, w, a, b, f in (("u30", wu, sh, el, 0.30), ("u50", wu, sh, el, 0.50), ("f25", wl, el, wr, 0.25),
                                      ("f50", wl, el, wr, 0.50)):
                axis = ua if label[0] == "u" else la
                width = silhouette_width(bm, w, a + (b - a) * f, axis, look)
                out["silhouette_cm"][f"{view}_{s}_{label}"] = None if width is None else round(width * 100, 2)
        warm = ag.arm_weights(body, s)
        for label, a, b, f in (("u40", sh, el, 0.40), ("f20", el, wr, 0.20), ("f35", el, wr, 0.35), ("f50", el, wr, 0.50)):
            g = ag.girth_at(bm, warm, a + (b - a) * f, (b - a).normalized())
            out.setdefault("girth_cm", {})[f"{label}_{s}"] = None if g is None else round(g[0] * 100, 1)
        for f in (0.25, 0.33):
            point = sh + (el - sh) * f
            pts = cut_points(bm, None, point, ua)
            pts = [p for p in pts if ((p - point) - ua * (p - point).dot(ua)).length <= 0.08]
            if len(pts) >= 3:
                lo, hi = calipers(pts, point, ua)
                out["section_cm"][f"u{round(f * 100)}_{s}"] = [round(lo * 100, 2), round(hi * 100, 2)]
    bm.free()
    return out


def kit_skin(name):
    obj = bpy.data.objects.get(name)
    if obj is None:
        return None
    bm = ag.evaluated_verts(obj)
    bm.normal_update()
    return bm


def armhole_check(arm, body):
    """Step 3: the vest and the lycra against the posed skin round each armhole (within ARMHOLE_M of the
    shoulder joint): the depth (mm) the skin pokes through the part (the part's vertex lies under the skin
    along the skin's normal), and how far the part's armhole rim stands off the skin (the slot one sees
    into). Returns {part_side: [vertices through, worst mm through, rim's mean gap mm, rim's worst gap mm]}."""
    from mathutils.kdtree import KDTree
    skin = posed_skin(body)
    skin.normal_update()
    skin.verts.ensure_lookup_table()
    tree = KDTree(len(skin.verts))
    for v in skin.verts:
        tree.insert(v.co, v.index)
    tree.balance()
    out = {}
    for part in ("Kit_Vest", "Kit_Lycra"):
        bm = kit_skin(part)
        if bm is None:
            continue
        for s in ("l", "r"):
            joint = arm.matrix_world @ arm.pose.bones["upperarm_" + s].head
            through, worst, rim = 0, 0.0, []
            for v in bm.verts:
                if (v.co - joint).length > ARMHOLE_M:
                    continue
                co, index, _ = tree.find(v.co)
                depth = (v.co - co).dot(skin.verts[index].normal)
                if depth < -0.001:
                    through += 1
                    worst = max(worst, -depth)
                if v.is_boundary:
                    rim.append(max(depth, 0.0))
            out[f"{part}_{s}"] = [through, round(worst * 1000, 1), round(1000 * sum(rim) / max(len(rim), 1), 1),
                                  round(1000 * max(rim, default=0.0), 1)]
        bm.free()
    skin.free()
    return out


ARMHOLE_M = 0.14


def setup_render():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "SINGLE"
    scene.display.shading.single_color = (0.55, 0.5, 0.45)
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = SHEET_CELL
    scene.render.resolution_y = SHEET_CELL
    scene.render.film_transparent = False
    scene.world = bpy.data.worlds.new("w") if scene.world is None else scene.world
    scene.world.color = (0.85, 0.88, 0.92)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = CLOSE_M
    cam = bpy.data.objects.new("cam", cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    for obj in bpy.data.objects:  # the body with the vest, lycra and harness (the armhole as the game shows it)
        if obj.type == "MESH" and not obj.name.startswith("Body"):
            obj.hide_render = obj.name.startswith(("Kit_Helmet", "Kit_Glasses", "Kit_Hook", "Kit_Shoe"))
    return cam


def render_views(arm, cam, tmp: Path, tag: str, centre: str = ""):
    views, chest, up = views_for(arm)
    if centre:  # a close look at one bone's head (e.g. upperarm_r: the shoulder)
        chest = arm.matrix_world @ arm.pose.bones[centre].head
    files = []
    for view, look in views.items():
        cam.location = chest - look * 4.0
        cam.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
        bpy.context.view_layer.update()
        path = tmp / f"{tag}_{view}.png"
        bpy.context.scene.render.filepath = str(path)
        bpy.context.scene.render.image_settings.file_format = "PNG"
        bpy.ops.render.render(write_still=True)
        files.append(path)
    return files


def write_sheet(rows, out: Path):
    cell = SHEET_CELL
    sheet = np.ones((cell * len(rows), cell * len(rows[0]), 4), dtype=np.float32)
    for r, files in enumerate(rows):
        for c, f in enumerate(files):
            img = bpy.data.images.load(str(f))
            px = np.array(img.pixels[:], dtype=np.float32).reshape(img.size[1], img.size[0], 4)
            y0 = (len(rows) - 1 - r) * cell  # Blender images are stored bottom row first
            sheet[y0:y0 + cell, c * cell:(c + 1) * cell] = px[:cell, :cell]
            bpy.data.images.remove(img)
    out_img = bpy.data.images.new("sheet", sheet.shape[1], sheet.shape[0])
    out_img.pixels = sheet.ravel()
    out_img.filepath_raw = str(out)
    out_img.file_format = "JPEG"
    out_img.save()


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    poses, json_path, sheet_path, centre = [], None, None, ""
    for a in args:
        if a.startswith("--poses="):
            n, p = a[len("--poses="):].split("=", 1)
            poses.append((n, Path(p)))
        elif a.startswith("--json="):
            json_path = Path(a[len("--json="):])
        elif a.startswith("--sheet="):
            sheet_path = Path(a[len("--sheet="):])
        elif a.startswith("--close_m="):
            global CLOSE_M
            CLOSE_M = float(a[len("--close_m="):])
        elif a.startswith("--centre="):
            centre = a[len("--centre="):]
        elif a.startswith("--glb="):  # another build of the sailor (e.g. the one before a mend)
            ag.GLB = Path(a[len("--glb="):])
        elif a.startswith("--forearm_bulk_m="):
            global FOREARM_BULK_M
            FOREARM_BULK_M = float(a[len("--forearm_bulk_m="):])
        elif a == "--bare":  # the mesh as built, without the suit shader's push
            SUIT_PUSH["on"] = False
    if not poses:
        d = ag.REPO / ".sim_output" / "stance_v1"
        poses = [("autopilot", d / "pose_autopilot.json"), ("player", d / "pose_player.json")]
    arm, body = ag.load_sailor()
    face_cm = ag.face_width_cm(arm, body)[0]
    if SUIT_PUSH["on"]:
        push = suit_push_m(body)
        print("suit push: %s" % ("no UV2 on the body" if push is None else "%d vertices pushed >= 4 mm (the arms), at most %.1f mm" % (
            sum(1 for p in push if p >= 0.004), 1000 * max(push))))
    results = {"face_width_cm": round(face_cm, 2)}
    cam = setup_render() if sheet_path else None
    rows = []
    for name, path in [("rest", None)] + poses:
        ag.pose_armature(arm, None if path is None else json.loads(path.read_text()))
        results[name] = measure_pose(arm, body)
        results[name]["armhole"] = armhole_check(arm, body)
        if cam is not None:
            rows.append(render_views(arm, cam, sheet_path.parent, f"_{sheet_path.stem}_{name}", centre))
    if cam is not None:
        write_sheet(rows, sheet_path)
        print("sheet", sheet_path, "rows rest,", ",".join(n for n, _ in poses), "columns ahead, side45, windward, follow")
    print("face width %.1f cm" % face_cm)
    print("silhouette width / face width (upper arm u30 u50, forearm f25 f50); '-' = end on")
    for name in ["rest"] + [n for n, _ in poses]:
        sil = results[name]["silhouette_cm"]
        for view in ("ahead", "side45", "windward", "follow"):
            line = []
            for s in ("l", "r"):
                vals = [sil.get(f"{view}_{s}_{lab}") for lab in ("u30", "u50", "f25", "f50")]
                line.append(s + " " + " ".join("  -  " if v is None else "%.2f" % (v / face_cm) for v in vals))
            print("%-10s %-9s %s" % (name, view, "   ".join(line)))
        hole = results[name]["armhole"]
        print("%-10s armhole (skin through: vertices, worst mm | rim off the skin: mean, worst mm): %s" % (
            name, "  ".join(f"{k} {v[0]}, {v[1]} | {v[2]}, {v[3]}" for k, v in sorted(hole.items()))))
        print("%-10s girth with the suit's push, cm (hull): %s" % (name, "  ".join(f"{k} {v}" for k, v in sorted(results[name].get("girth_cm", {}).items()))))
        sec = results[name]["section_cm"]
        print("%-10s section narrowest/widest cm: %s" % (name, "  ".join(f"{k} {v[0]:.1f}/{v[1]:.1f}" for k, v in sorted(sec.items()))))
    if json_path:
        json_path.write_text(json.dumps(results, indent=1))


if __name__ == "__main__":
    main()
