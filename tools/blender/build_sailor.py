"""Builds the sailor's detailed body for the game (graphics overhaul, track B, tasks B1.1 to B1.3):
a man with an athletic racer's build from MakeHuman's free base mesh (through the MPFB add-on),
fitted to the game's own bone lengths, with fingers, toes, twist bones and the limb coordinates the
suit's shader reads. Everything is rebuilt from nothing by one command, from the repository root:

    tools/blender.sh tools/blender/build_sailor.py

(about 30 seconds; MPFB must be installed in Blender once: if it is not, this prints how.)

It writes:

    Game/assets/models/sailor/sailor.glb          the body ("Body") on its skeleton, in the rest pose
    Game/assets/models/sailor/sailor_bones.json   every bone (parent, head, tail, axes, length), the
                                                  game's joints and the bone at each, the lengths
                                                  against FigureSkeleton's, the zones

The parts: sailor_mpfb.py (MakeHuman), sailor_fit.py (the game's lengths), sailor_rig.py (mesh,
bones, weights), sailor_zones.py (the shader's zones). The page that explains the model, its
licences and how the game uses it: Documentation/reports/graphics_overhaul/SKELETON.md and
sailor_model.md.

Axes: the glb is in Godot's axes: +Y up, the sailor faces -Z (the board's bow when the game turns
him), his right hand on +X, metres, the soles at y = 0. In Blender (z up) he faces +y; the glTF
exporter (export_yup) turns Blender's (x, y, z) into Godot's (x, z, -y).
"""

import json
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import sailor_fit  # noqa: E402
import sailor_hands  # noqa: E402
import sailor_kit  # noqa: E402
import sailor_mpfb  # noqa: E402
import sailor_rig  # noqa: E402
import sailor_zones  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
OUT_DIR = REPO / "Game" / "assets" / "models" / "sailor"
GLB_PATH = OUT_DIR / "sailor.glb"
BONES_PATH = OUT_DIR / "sailor_bones.json"
# How far any length may be from the game's (metres): the brief's limit.
LENGTH_TOLERANCE_M = 0.01
MATERIAL_NAME = "body_suit"
# The kit parts the game finds by name (SKELETON.md, section "Kit parts"): skinned to the body's bones
# or rigid on one bone, and the outfits each belongs to. "warm" is the short wetsuit with bare feet
# (Sotavento, about 21 degrees C), "cold" the full wetsuit with neoprene shoes (Silvaplana and open
# water, about 15 degrees C): plan decision D1. Body came in wave 1, the kit in wave 2 (sailor_kit.py).
KIT_PARTS = {
    "Body": {"skinned": True, "bone": "", "outfits": ["warm", "cold"]},
    "Kit_Helmet": {"skinned": False, "bone": "head", "outfits": ["warm", "cold"]},
    "Kit_Glasses": {"skinned": False, "bone": "head", "outfits": ["warm", "cold"]},
    "Kit_Vest": {"skinned": True, "bone": "", "outfits": ["warm", "cold"]},
    "Kit_Lycra": {"skinned": True, "bone": "", "outfits": ["warm", "cold"]},
    "Kit_Harness": {"skinned": True, "bone": "", "outfits": ["warm", "cold"]},
    "Kit_Hook": {"skinned": False, "bone": "pelvis", "outfits": ["warm", "cold"]},
    "Kit_Shoe_L": {"skinned": True, "bone": "", "outfits": ["cold"]},
    "Kit_Shoe_R": {"skinned": True, "bone": "", "outfits": ["cold"]},
}
# The suit shader's two numbers per outfit (sleeve_to, leg_to: how far along the arm and the leg the
# neoprene reaches, 0 at the shoulder or hip joint, 1 at the wrist or ankle joint). Short suit:
# sleeves to about 6 cm above the elbow, legs to about 8 cm above the knee; full suit: to just above
# the wrist and the ankle bones, about 1.5 and 2 cm above the joints (research/wetsuit_look.md: the
# cut from makers' pages, the centimetres an estimate).
OUTFITS = {
    "warm": {"sleeve_to": 0.457, "leg_to": 0.406, "bare_feet": True},
    "cold": {"sleeve_to": 0.974, "leg_to": 0.977, "bare_feet": False},
}
# Variety per sailor (B3.1), as numbers the game sets (SKELETON.md sections 10 and 11). Four skin tones
# (sRGB, as the shader's source_color takes them): light, tan, brown, dark; estimates by eye after the
# usual range of skin colours, kept a little warm and saturated as sun-tanned skin is. The colours
# per part are suggestions the game may pick from (any colour works).
VARIETY = {
    "skin_tones": {"light": [0.87, 0.70, 0.58], "tan": [0.72, 0.50, 0.37], "brown": [0.53, 0.35, 0.23],
                   "dark": [0.32, 0.20, 0.13]},
    # Repair round 3: bright and white helmets (real racers'; no all-black head by default).
    "helmet_colours": {"white": [0.92, 0.92, 0.90], "red": [0.80, 0.10, 0.08], "orange": [0.95, 0.45, 0.06],
                       "yellow": [0.96, 0.82, 0.10], "lime": [0.62, 0.86, 0.14], "blue": [0.12, 0.30, 0.80],
                       "cyan": [0.10, 0.70, 0.85], "pink": [0.90, 0.30, 0.60], "silver": [0.70, 0.72, 0.75]},
    "lens_colours": {"dark": [0.02, 0.03, 0.05], "blue": [0.05, 0.25, 0.75], "red": [0.75, 0.12, 0.06],
                     "gold": [0.85, 0.60, 0.15], "green": [0.10, 0.55, 0.25]},
    "shoe_colours": {"black": [0.022, 0.023, 0.026], "graphite": [0.08, 0.085, 0.09], "navy": [0.03, 0.04, 0.10]},
    # Stance V1 repair: the chest-and-shoulder panel light enough to stand out from the black sleeve, as the
    # grey panel of video 07 at 3.0 s does (sampled there: panel 0.30 to 0.63, black sleeve 0.10 to 0.12 in the same
    # light, sRGB); the four kept, each at least about three times the neoprene's lightness (was 0.08 to 0.32).
    "panel_colours": {"mesh grey": [0.46, 0.47, 0.49], "charcoal": [0.34, 0.35, 0.37], "navy": [0.20, 0.27, 0.46],
                      "steel blue": [0.38, 0.48, 0.60]},
    "harness_colours": {"black": [0.03, 0.035, 0.05], "graphite": [0.10, 0.10, 0.11], "navy": [0.04, 0.06, 0.16]},
    "girth_m_range": [0.0, 0.022],
}
# Builds by numbers (B3.1): the height is the even scale of the whole model (the game's
# skinned_sailor.gd sets height_m / 1.75 already: the joints scale with it, as FigureSkeleton's do);
# the girth pushes the flesh out along its normals without moving a joint (girth_m on Body,
# Kit_Lycra, Kit_Vest, Kit_Harness). Three builds (repair round 1, the review: the top 20 slalom
# racers average 185 cm and 94 kg, research/slalom_racer_look.md; the model itself is a slim 1.75 m):
# 1.72, 1.80 and 1.88 m, girth -6 to +12 mm.
# Repair round 2 (the re-check: "still mostly a uniform scale"; the lead: two racers side by side must
# be clearly two people): the big build's girth +2 cm on the trunk, the upper arms and the thighs
# (about +12 cm round the chest), the medium +8 mm.
BUILDS = {
    "lean": {"height_m": 1.72, "girth_m": 0.0},
    "medium": {"height_m": 1.80, "girth_m": 0.008},
    "big": {"height_m": 1.88, "girth_m": 0.020},
}


def main() -> None:
    human_service = sailor_mpfb.enable_mpfb()
    body, rig = sailor_mpfb.make_human(human_service)
    sailor_rig.bake_shape_keys(body)
    remembered = sailor_rig.remove_helpers(body)
    bones = [bone.name for bone in rig.data.bones]
    weights = sailor_rig.read_weights(body, bones)
    coords = sailor_rig.vertex_coords(body)
    joints = sailor_rig.read_joints(rig)
    target = sailor_fit.read_target_lengths(REPO)

    before = sailor_fit.measure(coords, weights, bones, joints)
    coords, joints, log = sailor_fit.fit_body(coords, weights, bones, joints, target)
    for line in log:
        print("fit:", line)
    sailor_rig.set_vertex_coords(body, coords)
    sailor_rig.set_joints(rig, joints)
    sailor_rig.add_twist_bones(rig)
    coords, joints = sailor_rig.turn_round_and_ground(body, rig, coords)
    after = sailor_fit.measure(coords * np.array([-1.0, -1.0, 1.0]), weights, bones,
                               {name: (h * np.array([-1.0, -1.0, 1.0]), t * np.array([-1.0, -1.0, 1.0]))
                                for name, (h, t) in joints.items()})
    head_middle = sailor_fit.head_centre(coords, weights, bones)

    weights = sailor_rig.smooth_joint_weights(coords, weights, bones, joints)
    weights = sailor_rig.smooth_shoulder_weights(body, coords, weights, bones, joints)
    weights = sailor_rig.firm_upper_arm_weights(coords, weights, bones, joints)
    all_bones, skin = sailor_rig.split_twist_weights(coords, weights, bones, joints)
    skin = sailor_rig.limit_weights(skin)
    sailor_rig.write_weights(body, all_bones, skin)
    zones, values = sailor_zones.zones_and_coordinates(coords, skin, all_bones, joints, head_middle, remembered)
    sailor_zones.write_limb_uv(body, zones, values)
    # The suit's detail coordinates (B3.0): the rest place, the limb's length, the way round it.
    sailor_zones.write_detail_uvs(body, sailor_zones.detail_coordinates(coords, zones, joints, head_middle))
    finish_objects(body, rig)
    # The race kit (B2.1): skinned parts from the body's faces, rigid parts on a bone.
    kit = sailor_kit.build_kit(REPO, body, rig, coords, zones, values, head_middle)

    failures = report_lengths(target, before, after)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    export_glb(body, rig)
    write_bone_list(rig, target, after, head_middle, zones, body, kit)
    print(f"Wrote {GLB_PATH.relative_to(REPO)} ({GLB_PATH.stat().st_size} bytes) and {BONES_PATH.relative_to(REPO)}")
    if failures:
        print("FAILED: these lengths are more than 1 cm from the game's:", ", ".join(failures))
        sys.exit(1)


def finish_objects(body, rig) -> None:
    """Names, smooth shading and the one material the game replaces with the suit's shader."""
    body.name = "Body"
    body.data.name = "Body"
    rig.name = "Sailor"
    rig.data.name = "SailorSkeleton"
    body.data.shade_smooth()
    material = bpy.data.materials.new(MATERIAL_NAME)
    material.diffuse_color = (0.05, 0.05, 0.055, 1.0)
    body.data.materials.clear()
    body.data.materials.append(material)
    for polygon in body.data.polygons:
        polygon.material_index = 0


def report_lengths(target: dict, before: dict, after: dict) -> list:
    """Prints MakeHuman's lengths, the fitted ones and the game's; returns the ones out of tolerance."""
    failures = []
    print(f"{'length':<18}{'game':>9}{'MakeHuman':>11}{'fitted':>9}{'error mm':>10}")
    for name in sorted(after):
        game_name = name[:-2] if name.endswith(("_l", "_r")) else name
        error_mm = 1000.0 * (after[name] - target[game_name])
        print(f"{name:<18}{target[game_name]:>9.4f}{before[name]:>11.4f}{after[name]:>9.4f}{error_mm:>10.1f}")
        if abs(error_mm) > 1000.0 * LENGTH_TOLERANCE_M:
            failures.append(name)
    return failures


def export_glb(body, rig) -> None:
    """The skinned body and its skeleton as one .glb: at most four bones per vertex, both UV maps,
    no animation, no shape keys, the armature in its rest pose."""
    for obj in bpy.context.view_layer.objects:
        obj.select_set(obj in (body, rig) or obj.name in KIT_PARTS)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=str(GLB_PATH),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_materials="EXPORT",
        export_vertex_color="NONE",
        export_skins=True,
        export_all_influences=False,
        export_influence_nb=4,
        export_animations=False,
        export_morph=False,
        export_cameras=False,
        export_lights=False,
        export_extras=False,
    )


def to_godot(point) -> list:
    """Blender's (x, y, z) as Godot's (x, z, -y), rounded to 0.1 mm."""
    return [round(float(point[0]), 5), round(float(point[2]), 5), round(float(-point[1]), 5)]


def write_bone_list(rig, target: dict, after: dict, head_middle, zones, body, kit: dict) -> None:
    """sailor_bones.json: what the game (track F) needs to lay these bones on FigureSkeleton's joints."""
    axes = sailor_rig.bone_axes(rig)
    bones = []
    for bone in rig.data.bones:
        head, tail = np.array(bone.head_local), np.array(bone.tail_local)
        bones.append({
            "name": bone.name,
            "parent": bone.parent.name if bone.parent else "",
            "head": to_godot(head),
            "tail": to_godot(tail),
            "length_m": round(float(np.linalg.norm(tail - head)), 5),
            "x_axis": to_godot(axes[bone.name][0]),
            "y_axis": to_godot(axes[bone.name][1]),
            "z_axis": to_godot(axes[bone.name][2]),
        })
    by_name = {bone["name"]: bone for bone in bones}
    shoulder_mid = [0.5 * (a + b) for a, b in zip(by_name["upperarm_l"]["head"], by_name["upperarm_r"]["head"])]
    hip_mid = [0.5 * (a + b) for a, b in zip(by_name["thigh_l"]["head"], by_name["thigh_r"]["head"])]
    joints = {
        "pelvis": {"bone": "pelvis", "at": "head", "position": hip_mid},
        "spine": {"bone": "spine_02", "at": "head", "position": by_name["spine_02"]["head"],
                  "note": "FigureSkeleton.spine (the middle of the back): see spine_bones for each spine bone's share t"},
        "neck": {"bone": "", "at": "", "position": [round(v, 5) for v in shoulder_mid],
                 "note": "the middle of the shoulder line (between the shoulder joints), not a bone's head"},
        "head": {"bone": "head", "at": "", "position": to_godot(head_middle),
                 "note": "the middle of the head (FigureSkeleton.head); the head bone turns about its own head"},
    }
    for side, game_side in (("l", "left"), ("r", "right")):
        for game_joint, bone_name in (("shoulder", f"upperarm_{side}"), ("elbow", f"lowerarm_{side}"),
                                      ("wrist", f"hand_{side}"), ("hip", f"thigh_{side}"),
                                      ("knee", f"calf_{side}"), ("ankle", f"foot_{side}"),
                                      ("toes", f"ball_{side}")):
            joints[f"{game_joint}_{game_side}"] = {"bone": bone_name, "at": "head",
                                                   "position": by_name[bone_name]["head"]}
        # FigureSkeleton's "hand": the middle of the fist round the boom, HAND_RATIO of the height
        # from the wrist. In this open rest hand: that far from the wrist toward the middle knuckle.
        wrist = np.array(by_name[f"hand_{side}"]["head"])
        knuckle = np.array(by_name[f"middle_01_{side}"]["head"])
        grip = wrist + (knuckle - wrist) / np.linalg.norm(knuckle - wrist) * target["hand"]
        joints[f"hand_{game_side}"] = {"bone": f"hand_{side}", "at": "",
                                       "position": [round(float(v), 5) for v in grip],
                                       "note": "the middle of the fist (FigureSkeleton.hands), in the open rest hand"}
    neck_y = shoulder_mid[1]
    spine_bones = {}
    for name in ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01"):
        height = by_name[name]["head"][1]
        spine_bones[name] = round((height - hip_mid[1]) / (neck_y - hip_mid[1]), 4)
    fingers = {}
    for side in ("l", "r"):
        for finger in sailor_fit.FINGER_NAMES:
            fingers[f"{finger}_{side}"] = [f"{finger}_{joint:02d}_{side}" for joint in (1, 2, 3)]
    triangles = sum(len(polygon.vertices) - 2 for polygon in body.data.polygons)
    zone_counts = {name: int(np.sum(zones == number)) for name, number in sailor_zones.ZONES.items()}
    lengths = {}
    for name, value in after.items():
        game_name = name[:-2] if name.endswith(("_l", "_r")) else name
        lengths[name] = {"game_m": round(target[game_name], 5), "model_m": round(value, 5)}
    # The hands' grip round the boom's grip tube and the open hand, the toes' poses (B2.2).
    hand_poses, foot_poses = sailor_hands.hand_and_foot_poses(bones, sailor_hands.read_boom_grip_radius(REPO))
    document = {
        "about": "The sailor's body (tools/blender/build_sailor.py): its bones and the game's joints. "
                 "Documentation/reports/graphics_overhaul/SKELETON.md explains every field.",
        "axes": "Godot model space: +Y up, the sailor faces -Z, his right hand on +X; metres; soles at y = 0",
        "rest_pose": "MakeHuman's: standing, legs a little apart, arms hanging out to the sides about 50 degrees "
                     "below level, elbows bent with the forearms forward, fingers loosely open",
        "height_m": target["height"],
        "mesh": {"name": "Body", "material": MATERIAL_NAME, "triangles": triangles,
                 "vertices": len(body.data.vertices), "zones": zone_counts},
        "lengths": lengths,
        "joints": joints,
        "spine_bones_t": spine_bones,
        "twist_bones": {name: limb for name, limb in sailor_rig.TWIST_BONES.items()},
        "fingers": fingers,
        "hand_poses": hand_poses,
        "foot_poses": foot_poses,
        "kit_parts": KIT_PARTS,
        "kit": {"triangles": kit["parts"], "triangles_in_all": sum(kit["parts"].values()), "hook": kit["hook"],
                "strap": kit["strap"],
                "lycra": "Kit_Lycra's material kit_lycra is Game/assets/models/sailor/kit_lycra.tres "
                         "(Game/windsurfer/sailor_lycra.gdshader): instance uniforms lycra_colour, number_colour, "
                         "race_number (0 to 99; below 0 no number)"},
        "outfits": OUTFITS,
        "variety": VARIETY,
        "builds": BUILDS,
        "bones": bones,
    }
    BONES_PATH.write_text(json.dumps(document, indent=1) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
