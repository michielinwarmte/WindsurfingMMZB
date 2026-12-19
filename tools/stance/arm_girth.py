"""Stance package V1 step 1: where does the sailor's arm lose its thickness when raised to the boom?

Loads the built sailor (Game/assets/models/sailor/sailor.glb), poses it with the bone turns that
tools/stance/dump_arm_pose.gd dumped from the game, and cuts the "Body" skin square to the bone at
five places between shoulder and elbow and three between elbow and wrist; the girth of each cut is
the length of the loop (centimetres). The same at rest. Both sides. No window, nothing saved except
an optional JSON of the numbers (--json=<file>).

    tools/blender.sh tools/stance/arm_girth.py [--poses=<name>=<dump.json> ...] [--json=<file>]

Default poses: autopilot=.sim_output/stance_v1/pose_autopilot.json and player=.../pose_player.json
(make them with the two dump commands in Documentation/reports/stance/notes_V1.md).
Also prints the face's width (the head's vertices across the cheeks, at rest) in the same units.

Axes: Godot (x, y, z) -> Blender (x, -z, y). The game's pose of a bone is turned into a change from the
rest pose in armature space (pose * rest^-1) and laid on Blender's own rest matrix, so the bone roll
of the importer does not matter.
"""
import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = Path(__file__).resolve().parents[2]
GLB = REPO / "Game" / "assets" / "models" / "sailor" / "sailor.glb"
# Fractions of the bone's length (shoulder to elbow; elbow to wrist) where the skin is cut.
UPPER_CUTS = [0.10, 0.25, 0.40, 0.60, 0.80]
LOWER_CUTS = [0.20, 0.50, 0.80]
C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Godot -> Blender
CINV = C.inverted()


def godot_matrix(f):
    # [m00 m10 m20 m01 m11 m21 m02 m12 m22 ox oy oz] as written by dump_arm_pose.gd (columns of the basis)
    return Matrix(((f[0], f[1], f[2], f[9]), (f[3], f[4], f[5], f[10]), (f[6], f[7], f[8], f[11]), (0, 0, 0, 1)))


def load_sailor():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(GLB))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = next(o for o in bpy.data.objects if o.type == "MESH" and o.name.startswith("Body"))
    return arm, body


def pose_armature(arm, dump):
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    if dump is None:
        return 0.0
    worst = 0.0
    done = set()

    def lay(pb):
        if pb.name in done:
            return
        if pb.parent is not None:
            lay(pb.parent)
        b = dump["bones"].get(pb.name)
        done.add(pb.name)
        if b is None:
            return
        delta = C @ (godot_matrix(b["pose"]) @ godot_matrix(b["rest"]).inverted()) @ CINV
        pb.matrix = arm.matrix_world.inverted() @ delta @ (arm.matrix_world @ pb.bone.matrix_local)
        bpy.context.view_layer.update()

    for pb in arm.pose.bones:
        lay(pb)
    return worst


def evaluated_verts(body):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg)
    me = ev.to_mesh()
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.transform(body.matrix_world)
    ev.to_mesh_clear()
    return bm


def loops_of(edges):
    """Connected components of cut edges, each as a list of edges."""
    adj = {}
    for e in edges:
        for v in e.verts:
            adj.setdefault(v, []).append(e)
    seen, comps = set(), []
    for e in edges:
        if e in seen:
            continue
        stack, comp = [e], []
        seen.add(e)
        while stack:
            cur = stack.pop()
            comp.append(cur)
            for v in cur.verts:
                for n in adj[v]:
                    if n not in seen:
                        seen.add(n)
                        stack.append(n)
        comps.append(comp)
    return comps


ARM_WEIGHT_MIN = 0.25  # a face belongs to the arm's skin when each corner's weight on this side's arm bones is at least this
KEEP_RADIUS_M = 0.10   # a safeguard: cut points further than this from the bone are not the arm's


def hull_perimeter(pts2):
    pts = sorted(set(pts2))
    if len(pts) < 3:
        return 0.0

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    hull = lower[:-1] + upper[:-1]
    return sum(math.dist(hull[i], hull[(i + 1) % len(hull)]) for i in range(len(hull)))


def arm_weights(body, side):
    names = ["upperarm_" + side, "upperarm_twist_" + side, "lowerarm_" + side, "lowerarm_twist_" + side, "hand_" + side]
    idx = {body.vertex_groups[n].index for n in names if n in body.vertex_groups}
    return [sum(g.weight for g in v.groups if g.group in idx) for v in body.data.vertices]


def girth_at(bm_src, weights, point, axis):
    """(girth m, loop m or None, offset of the cut's centre from the axis point, mean radius, points) of the arm's skin cut
    by the plane through `point` square to `axis`. The skin is the faces whose corners all weigh at least ARM_WEIGHT_MIN
    on this side's arm bones (so the torso, which the cut reaches at the armpit when the arm is raised, is left out);
    the girth is the perimeter of the convex hull of the cut's points within KEEP_RADIUS_M of the bone (an arm's cut is
    near convex; a dent would count as nothing, so a pinch is if anything under-reported); the loop is the plain loop's
    length where the cut is one clean closed loop."""
    bm = bm_src.copy()
    bm.verts.ensure_lookup_table()
    drop = [f for f in bm.faces if any(weights[v.index] < ARM_WEIGHT_MIN for v in f.verts)]
    bmesh.ops.delete(bm, geom=drop, context="FACES_ONLY")
    geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
    res = bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-6, plane_co=point, plane_no=axis, clear_inner=False, clear_outer=False)
    cut = [g for g in res["geom_cut"] if isinstance(g, bmesh.types.BMEdge)]
    u = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))).normalized()
    w = axis.cross(u)
    def rad(v):
        d = v.co - point
        return (d - axis * d.dot(axis)).length

    # the cut's piece that passes nearest the bone (a bent elbow brings the other half of the arm into the plane too)
    comps = loops_of(cut)
    if not comps:
        bm.free()
        return None
    comp = min(comps, key=lambda c: min(rad(v) for e in c for v in e.verts))
    pts, d3 = [], []
    for e in comp:
        for v in e.verts:
            if rad(v) <= KEEP_RADIUS_M:
                d = v.co - point
                pts.append((round(d.dot(u), 7), round(d.dot(w), 7)))
                d3.append(v.co)
    loop_len = None
    nbr = {}
    for e in comp:
        for v in e.verts:
            nbr[v] = nbr.get(v, 0) + 1
    if all(n == 2 for n in nbr.values()):
        loop_len = sum(e.calc_length() for e in comp)
    bm.free()
    if len(pts) < 3:
        return None
    centre = sum(d3, Vector()) / len(d3)
    off = ((centre - point) - axis * (centre - point).dot(axis)).length
    radius = sum(math.hypot(*p) for p in pts) / len(pts)
    return (hull_perimeter(pts), loop_len, off, radius, len(set(pts)))


def measure(arm, body):
    """{side: {'upper': [girth cm...], 'lower': [...]}} for the current pose, plus the quality note."""
    bpy.context.view_layer.update()
    bm = evaluated_verts(body)
    out = {}
    for side in ("l", "r"):
        weights = arm_weights(body, side)
        pose = arm.pose.bones
        sh = arm.matrix_world @ pose["upperarm_" + side].head
        el = arm.matrix_world @ pose["lowerarm_" + side].head
        wr = arm.matrix_world @ pose["hand_" + side].head
        res = {"upper": [], "lower": []}
        for name, a, b, fracs in (("upper", sh, el, UPPER_CUTS), ("lower", el, wr, LOWER_CUTS)):
            axis = (b - a).normalized()
            for f in fracs:
                g = girth_at(bm, weights, a + (b - a) * f, axis)
                res[name].append(None if g is None else {"cm": g[0] * 100, "loop_cm": None if g[1] is None else g[1] * 100, "off_axis_cm": g[2] * 100, "radius_cm": g[3] * 100, "points": g[4]})
        out[side] = res
    bm.free()
    return out


def face_width_cm(arm, body):
    """Width (cm) across the head's skin at rest: the head bone's vertices (weight > 0.5) between 40 % and
    70 % of the head's height (the cheeks), their x extent on the face's front half."""
    bm = evaluated_verts(body)
    idx = body.vertex_groups["head"].index
    me = body.data
    pts = []
    for v in me.vertices:
        w = sum(g.weight for g in v.groups if g.group == idx)
        if w > 0.5:
            pts.append(body.matrix_world @ v.co)
    bm.free()
    zs = [p.z for p in pts]
    z0, z1 = min(zs), max(zs)
    ys = [p.y for p in pts]
    ymid = 0.5 * (min(ys) + max(ys))
    band = [p for p in pts if z0 + 0.40 * (z1 - z0) <= p.z <= z0 + 0.70 * (z1 - z0) and p.y > ymid]
    xs = [p.x for p in band]
    return (max(xs) - min(xs)) * 100, (z1 - z0) * 100, (max(p.x for p in pts) - min(p.x for p in pts)) * 100


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    poses, json_path = [], None
    for a in args:
        if a.startswith("--poses="):
            n, p = a[len("--poses="):].split("=", 1)
            poses.append((n, Path(p)))
        elif a.startswith("--json="):
            json_path = Path(a[len("--json="):])
        elif a.startswith("--glb="):  # another build of the sailor (e.g. the one before a mend)
            global GLB
            GLB = Path(a[len("--glb="):])
    if not poses:
        d = REPO / ".sim_output" / "stance_v1"
        poses = [("autopilot", d / "pose_autopilot.json"), ("player", d / "pose_player.json")]
    arm, body = load_sailor()
    # check the axes: Blender's rest heads against the game's rest origins
    d0 = json.loads(poses[0][1].read_text())
    err = 0.0
    for pb in arm.pose.bones:
        if pb.name in d0["bones"]:
            g = godot_matrix(d0["bones"][pb.name]["rest"]).translation
            b = (arm.matrix_world @ pb.bone.matrix_local).translation
            err = max(err, (C @ g - b).length)
    print("axis check: worst rest-head difference Godot vs Blender %.4f m" % err)
    results = {}
    pose_armature(arm, None)
    results["rest"] = measure(arm, body)
    fw = face_width_cm(arm, body)
    print("face width at the cheeks %.1f cm (head height %.1f cm, widest head vertex span %.1f cm)" % fw)
    results["face_width_cm"] = fw[0]
    for name, path in poses:
        dump = json.loads(path.read_text())
        pose_armature(arm, dump)
        worst = max((C @ godot_matrix(dump["bones"][n]["pose"]).translation - (arm.matrix_world @ arm.pose.bones[n].head)).length
                    for n in dump["bones"] if n in arm.pose.bones)
        print("pose check %s: worst bone head, Blender against the game's pose, %.4f m" % (name, worst))
        results[name] = measure(arm, body)
    pose_armature(arm, None)
    labels = {"upper": ["u%02d" % round(f * 100) for f in UPPER_CUTS], "lower": ["f%02d" % round(f * 100) for f in LOWER_CUTS]}
    print("\ncut   side  pose        rest cm   posed cm   loss %   (axis offset cm, radius cm)")
    for name, _ in poses:
        for side in ("l", "r"):
            for part in ("upper", "lower"):
                for i, lab in enumerate(labels[part]):
                    r = results["rest"][side][part][i]
                    p = results[name][side][part][i]
                    if r is None or p is None:
                        print("%s  %s  %-10s  missing" % (lab, side, name))
                        continue
                    loss = 100 * (1 - p["cm"] / r["cm"])
                    print("%s    %s    %-10s  %7.1f   %8.1f   %6.1f    (%.1f, %.1f -> %.1f)%s" % (lab, side, name, r["cm"], p["cm"], loss, p["off_axis_cm"], r["radius_cm"], p["radius_cm"], "" if r["loop_cm"] is None else "  loop %.1f -> %s" % (r["loop_cm"], "-" if p["loop_cm"] is None else "%.1f" % p["loop_cm"])))
    if json_path:
        json_path.write_text(json.dumps(results, indent=1))


if __name__ == "__main__":  # arm_picture.py imports the helpers above
    main()
