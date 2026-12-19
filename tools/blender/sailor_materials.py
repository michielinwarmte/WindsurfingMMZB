"""Writes the kit's Godot materials (graphics overhaul, track B, B3.0 and B3.1) and points the sailor
model's import at them, so every surface of the glb gets its shader by its material's name:

    python tools/blender/sailor_materials.py

(plain Python 3; run it after a material is added to tools/blender/sailor_kit.py, then tools/check.sh
to reimport). It writes Game/assets/models/sailor/kit_<name>.tres (ShaderMaterials of
Game/windsurfer/sailor_kit_part.gdshader) and the "_subresources" block of sailor.glb.import, which
also keeps the body's (body_suit.tres) and the lycra's (kit_lycra.tres) materials.

The colours are estimates (research/impact_vest_lycra.md: "use neutral placeholders"); the parts that
vary per sailor take their colour from the shader's instance uniforms (colour_from), so the base
colour here is only what a part shows when nothing is set.
"""

import re
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
SAILOR_DIR = REPO / "Game" / "assets" / "models" / "sailor"
IMPORT_PATH = SAILOR_DIR / "sailor.glb.import"
SHADER = "res://windsurfer/sailor_kit_part.gdshader"
# Which per-sailor colour: 0 none, 1 helmet, 2 lens, 3 shoes, 4 vest, 5 harness (the shader's colour_from).
KIT_MATERIALS = {
    "kit_vest": {"colour_from": 4, "base_colour": (0.10, 0.11, 0.12), "roughness": 0.75, "specular": 0.35, "girth_share": 1.0},
    "kit_harness": {"colour_from": 5, "base_colour": (0.035, 0.037, 0.045), "roughness": 0.8, "specular": 0.3, "girth_share": 1.0},
    "kit_harness_edge": {"base_colour": (0.42, 0.44, 0.47), "roughness": 0.7, "specular": 0.3, "girth_share": 1.0},
    "kit_hook": {"base_colour": (0.7, 0.72, 0.74), "roughness": 0.25, "metallic": 1.0, "girth_share": 1.0, "girth_direction": (0.0, 0.0, -1.0)},
    "kit_bar": {"base_colour": (0.78, 0.8, 0.82), "roughness": 0.28, "metallic": 1.0, "girth_share": 1.0, "girth_direction": (0.0, 0.0, -1.0)},
    "kit_bar_pad": {"base_colour": (0.05, 0.05, 0.055), "roughness": 0.85, "specular": 0.3, "girth_share": 1.0, "girth_direction": (0.0, 0.0, -1.0)},
    "kit_helmet": {"colour_from": 1, "base_colour": (0.92, 0.92, 0.9), "roughness": 0.28, "specular": 0.5, "clearcoat": 0.45},
    "kit_helmet_stripe": {"colour_from": 6, "base_colour": (0.05, 0.05, 0.06), "roughness": 0.3, "specular": 0.5, "clearcoat": 0.45},
    "kit_helmet_liner": {"base_colour": (0.03, 0.03, 0.035), "roughness": 0.85},
    "kit_helmet_trim": {"base_colour": (0.02, 0.02, 0.02), "roughness": 0.6},
    "kit_helmet_pad": {"base_colour": (0.03, 0.03, 0.03), "roughness": 0.8},
    "kit_strap": {"base_colour": (0.02, 0.02, 0.025), "roughness": 0.75},
    "kit_buckle": {"base_colour": (0.08, 0.08, 0.09), "roughness": 0.4},
    "kit_glasses_frame": {"base_colour": (0.03, 0.03, 0.035), "roughness": 0.45, "hide_unless_worn": True},
    "kit_glasses_lens": {"colour_from": 2, "base_colour": (0.02, 0.03, 0.05), "roughness": 0.08, "mirror_lens": True, "hide_unless_worn": True},
    "kit_shoe": {"colour_from": 3, "base_colour": (0.022, 0.023, 0.026), "roughness": 0.78, "specular": 0.28},
    "kit_shoe_sole": {"base_colour": (0.2, 0.2, 0.21), "roughness": 0.9},
    "kit_shoe_cuff": {"base_colour": (0.1, 0.105, 0.11), "roughness": 0.6},
    "kit_shoe_seam": {"base_colour": (0.12, 0.12, 0.13), "roughness": 0.6},
}
# The two materials with shaders of their own (waves 1 and 2).
OWN_SHADER_MATERIALS = {"body_suit": "body_suit.tres", "kit_lycra": "kit_lycra.tres"}
# Meshes whose automatic levels of detail are switched off (B3.1): the helmet's thin shell collapsed in
# its lower levels and the head read as bare from 40 m (sailor_model_view --lod=1). Godot's per-mesh
# import option "generate/lods": 2 = off; the import names a mesh "sailor_" + its node's name.
MESHES_WITHOUT_LODS = ("sailor_Kit_Helmet",)


def material_text(name: str, values: dict) -> str:
    lines = ['[gd_resource type="ShaderMaterial" load_steps=2 format=3]', "",
             f'[ext_resource type="Shader" path="{SHADER}" id="1_kit"]', "", "[resource]",
             f'resource_name = "{name}"', "render_priority = 0", 'shader = ExtResource("1_kit")']
    for key, value in values.items():
        if isinstance(value, bool):
            text = "true" if value else "false"
        elif isinstance(value, tuple) and key.endswith("direction"):
            text = "Vector3(%g, %g, %g)" % value
        elif isinstance(value, tuple):
            text = "Color(%g, %g, %g, 1)" % value
        else:
            text = repr(value)
        lines.append(f"shader_parameter/{key} = {text}")
    return "\n".join(lines) + "\n"


def subresources_block(files: dict) -> str:
    entries = []
    for name, file_name in files.items():
        path = f"res://assets/models/sailor/{file_name}"
        entries.append(f'"{name}": {{\n"use_external/enabled": true,\n"use_external/fallback_path": "{path}",\n'
                       f'"use_external/path": "{path}"\n}}')
    meshes = [f'"{name}": {{\n"generate/lods": 2\n}}' for name in MESHES_WITHOUT_LODS]
    return ('_subresources={\n"materials": {\n' + ",\n".join(entries) + "\n},\n"
            '"meshes": {\n' + ",\n".join(meshes) + "\n}\n}")


def main() -> None:
    files = dict(OWN_SHADER_MATERIALS)
    for name, values in KIT_MATERIALS.items():
        (SAILOR_DIR / f"{name}.tres").write_text(material_text(name, values), encoding="utf-8", newline="\n")
        files[name] = f"{name}.tres"
    text = IMPORT_PATH.read_text(encoding="utf-8")
    text = re.sub(r"_subresources=\{.*?\n\}\n\}\n\}", subresources_block(files).replace("\\", "\\\\"), text, flags=re.S)
    IMPORT_PATH.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote {len(KIT_MATERIALS)} kit materials and the import's material list ({len(files)} materials)")


if __name__ == "__main__":
    main()
