# Where a free, riggable human body can come from (web research, 18 December 2026)

An agent's report, kept as it was written. Read-only research; nothing here is a decision.

Research report (web only; extensions.blender.org page and blender.org demo-files page returned HTTP 403, so some numbers are unverified).

**A. MPFB2**
1. Blender support: MPFB 2.x needs Blender 4.2 or newer (https://github.com/makehumancommunity/mpfb2, https://static.makehumancommunity.org/mpfb/docs/getting_started.html). The latest listed release is 2.0.18, announced 2026-10-10 (https://static.makehumancommunity.org/mpfb/downloads.html). The 2.0.18 notes say the hair editor works on Blender 4.2 to 5.2 (https://static.makehumancommunity.org/mpfb/releases/release_2018.html). So 4.5 LTS is inside the supported range, though no page says "tested on 4.5". Install sources are extensions.blender.org/add-ons/mpfb/ (recommended) and release zips in the `releases` directory at files.makehumancommunity.org and files2.makehumancommunity.org. Exact zip URL and size: unverified. The extensions API (https://extensions.blender.org/api/v1/extensions/) lists archive_url and archive_size, but it is 800 KB of JSON and I only read the first part.
2. Headless install: not documented. Standard Blender 4.2+ mechanism (my knowledge, unverified for MPFB): `blender --command extension install-file -r user_default --enable mpfb.zip`.
3. Python API, from the `script_samples` folder and `HumanService` source (raw.githubusercontent.com/makehumancommunity/mpfb2/master/src/mpfb/services/humanservice.py):
   - Because extension package names are unpredictable, the samples import by scanning `sys.modules` with a `dynamic_import("mpfb.services.humanservice", "HumanService")` helper. Copy that helper.
   - `HumanService.create_human(mask_helpers=True, detailed_helpers=True, extra_vertex_groups=True, feet_on_ground=True, scale=0.1, macro_detail_dict=None)` returns the base mesh object.
   - Macros are set with `HumanObjectProperties.set_value("gender", 1.0, entity_reference=obj)` and then `TargetService.reapply_macro_details(obj)`. Keys seen in sample 01 are african, asian, caucasian and gender. Keys for age, muscle, weight, height and proportions are unverified. See `script_samples/02_working_with_modeling_targets.py`.
   - `HumanService.add_builtin_rig(basemesh, rig_name, import_weights=True)`. Rig names are default, default_no_toes, game_engine, game_engine_with_breast, cmu_mb, mixamo, mixamo_unity and openpose (github.com/makehumancommunity/mpfb2/tree/master/src/mpfb/data/rigs/standard). Each has weights JSON. Whether the finger and toe bones are in `default` (rather than `default_no_toes`) is unverified.
   - Other methods: `add_mhclo_asset`, `set_character_skin`, `refit`, and `serialize_to_json_file` / `deserialize_from_json_file`.
   - Other samples: `03_adding_a_default_rig.py`, `05_setting_skin.py`, `10_complete_character_export_fbx.py`.
4. Packs: asset packs are installed separately (zip). The docs recommend the `makehuman_system_assets` pack, which provides skins, eyes and teeth. Other packs include hands01, bodyparts01-06, skins01-03, shoes01-03, suits01-05, equipment01-03 and hair01-03. Pack sizes and URLs: unverified. Each pack has a page under https://static.makehumancommunity.org/assets/assetpacks/. Whether the bare base mesh plus rig works without any pack: unverified. It is likely, since `create_human` and `add_builtin_rig` read bundled data, but material and skin setup may expect the system assets.
5. Vertex/face counts and UVs: not found. From my own knowledge (unverified), the MakeHuman base mesh is about 13.4k vertices with helpers and about 6.5k without, and it has UVs. Verify by running the script.
6. Licence (https://static.makehumancommunity.org/about/license.html):
   - Code: "The source code of MPFB is shared under GPL". MakeHuman itself is AGPL.
   - Assets: "All core assets are shared under Creative Commons, CC0. The effective consequence of this is that you are free to do as you see fit with the asset or derivates of the assets. You do not need to pay anything, include any copyright notices nor give attribution."
   - FAQ (https://static.makehumancommunity.org/mpfb/faq/can_i_sell_models.html): "All core assets (the base mesh, targets, skins…) are shared under CC0." Third-party packs with other licences carry their own obligations. Selling and closed-source use are both answered "Yes".
   - So a committed .glb or .blend of the core base mesh is fine. Check each community pack's licence individually. Because the plugin is GPL, do not commit the plugin code unless the repo is GPL-compatible. The repo only needs the generator script, not the plugin.
7. Background-mode and glTF issues: nothing documented. Treat as unverified and test. The 2.0.18 notes mention no headless fixes. Bone roll, scale (the default `scale=0.1`) and helper bones for the Godot glTF export are unverified. Use the `game_engine` rig and delete the helper geometry.

**B. Blender Studio Human Base Meshes**
- Current version is v1.4.1 (Jan 2025), 49 MB, CC0, needs Blender 4.2 LTS or newer. The download is a .blend asset bundle on https://www.blender.org/download/demo-files/. An older direct link was https://www.blender.org/download/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.2.0.zip (sources: https://wiki.blender.org/features/asset_system/asset_bundles/human_base_meshes/, https://www.cgchannel.com/2023/06/download-blender-studios-free-human-base-meshes).
- Contents: Foot, Hand, Eye, Jaw, Stylized Female, Stylized Male, Stylized Head, Planar Head and Generic Head Topology. Polygon counts, UVs and rigging: unverified (I believe they are unrigged, sculpt-base meshes).
- Headless rigging with `parent_set(type='ARMATURE_AUTO')`: unverified. It generally works in background mode with a correct context override, but auto-weights on non-manifold hands are poor.

**C. Other bases**
- Quaternius Universal Base Characters: CC0, rigged, 6 models, about 13k triangles, stylized not realistic. Source zip includes rigged .blend (https://quaternius.com/packs/universalbasecharacters.html). Safe.
- Girush "Base Rigged Stylized Humanoid" on OpenGameArt: CC0 (per the search result), stylized (https://opengameart.org/content/base-rigged-stylized-humanoid-character-yw).
- Not verified: Kenney (CC0, but low-poly), MB-Lab (AGPL, I believe; unverified), Mixamo (Adobe terms; I believe redistributing the raw meshes is not allowed. Treat as NOT safe).

**D. Godot**
- From the 4.3 notes, `Skeleton3D.set_bone_global_pose_override` and the related get/clear methods are deprecated. `SkeletonModifier3D` replaces them: a modifier reads the pose, changes it and writes it back with `set_bone_global_pose`. `SkeletonIK3D` is marked deprecated in 4.3, and I found no explicit replacement (https://godotengine.org/article/design-of-the-skeleton-modifier-3d/, https://docs.godotengine.org/en/4.3/classes/class_skeletonik3d.html).
- `set_bone_pose_rotation` is still available. The 4.7 docs: unverified (I only saw 4.3).
- Cost of about 24 skinned characters of 15-20k vertices: no source found. It is moderate on GPU, and CPU skinning cost is minor with the GPU path. Unverified, so benchmark it.

**Recommendation**
- Best source: MPFB2 2.0.18. It is the only realistic, riggable, UV'd, CC0-core body with toes and fingers. Run it as `blender -b --python gen.py` after `extension install-file --enable`. Use `create_human`, set the macros, call `add_builtin_rig("game_engine")` (or `default` if you need toes), then apply the modifiers, delete the helpers and export the glTF. Pin the zip by hash in the repo's tooling and commit only the output.
- Fallback: Quaternius Universal Base Characters (CC0, rigged but stylized) with our own detailed feet and hands.
- Biggest risks:
  1. MPFB may not behave in `-b` mode (extension registration, operators that need a UI context, the sys.modules import hack). Spike this first.
  2. The `game_engine` rig may lack finger and toe bones, or the glTF export may have bone-roll and helper-bone problems. The default rig is the better choice for hands gripping a boom.
  3. The vertex count (about 13k with helpers) and the quality of the hand and foot topology under a tight wetsuit skin. Skin packs are separate downloads, and the licences of individual packs must be checked before committing anything.
