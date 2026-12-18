# Graphics overhaul: baseline (preflight of 18 December 2026)

Branch `graphics/overhaul-18dec`, folder `WindsurfingMMZB-graphics`. Everything below was run on Max's PC.

## 1. Disk, git, LFS
- `df -h /c`: 465 GB, 454 GB used, **11 GB free** (98 %).
- `git status -sb`: clean, branch `graphics/overhaul-18dec`, tracking `origin/graphics/overhaul-18dec`.
- `git lfs ls-files`: works. `Game/maps/silvaplana/dev/roundtrip_hill.glb` is 93,444 bytes: a real file, not a pointer.

## 2. tools/check.sh
- PASS: "Checked 606 files: 0 failed." Took 48 s (the project was probably already imported). `Game/.godot` is 450 MB afterwards.

## 3. tools/test_parallel.sh unit --jobs=8
- 1407 tests, 1406 passing, **1 failing**, 2.4 minutes.
- The failing test: `test_left_in_the_middle_the_board_sails_exactly_as_before` in `Game/tests/unit/test_feet_press.gd` (lines 45 to 49, numbers differ in the beam and broad reach cases at 18 and 24 kt).
- It is one of the nine known reds (ROADMAP.md, section PH). The other eight of the nine are validation tests (planing onset, top speed, speeds range, speeds settle, broad reach on waves, allrounder T1, fleet gathers on the lake, sailor strains before a catapult) and are not part of the `unit` run. So the unit reds are exactly a subset of the known ones; nothing new.

## 4. "Before" pictures (`.screenshots/overhaul/before/`)
- Rig view at 18 kt (`rig_starboard_<view>_18kt.png`) and 24 kt (`..._24kt.png`), 1920x1080, 11 views each (port, starboard_close, port_close, three_quarter, bow, stern, drone_front, boom, mast_foot, masthead, fin). The wind is in the file name, so the two sets do not overwrite each other.
- Rig view numbers (printed once per run, for the last view): 18 kt: 100 fps, GPU 4.89 ms, CPU 0.11 ms, 3 draw calls, 400,144 primitives (the sailor is 19.4 kt boat speed, AWA 37.8 deg, boom -22 deg, rig lean 12.7 deg). 24 kt: 100 fps, GPU 5.01 ms, CPU 0.12 ms, 3 draw calls, 400,190 primitives (24.9 kt, AWA 41.3 deg, boom -28 deg, rig lean 11.7 deg). The fps is probably capped at 100 and the draw-call count looks like only the last pass; treat these as rough.
- Sailor contact sheets (six cameras each, at 18 kt): `fig_18kt_t004.0/t008.0/t014.0/t020.0.png`; gybe (`--manoeuvre=gybe`, seconds after the start) `fig_gybe_t000.0` to `t006.0` (6 files); fall (`--fall=1`) `fig_fall_t000.0/000.5/001.0/002.0.png`.
- Two pictures were looked at (port_close 18 kt, the 8 s sheet): board, sail and sailor are all there, not black. The sailor is a stick-limbed figure with a yellow cap, no fingers or toes: that is the "before".
- Note: `tools/screenshot.sh` does not print the `rig_view:` lines; they are in `.logs/screenshot.log` (overwritten by the next run; copies in `.sim_output/preflight/rig18.log` and `rig24.log`).

## 5. Blender without a window
- `tools/blender.sh .sim_output/preflight/hello_blender.py`: Blender **4.5.4 LTS**. Before the install no MPFB add-on was present.

## 6. MPFB (MakeHuman for Blender)
- Source: Blender extensions API, id `mpfb`, version **2.0.18**, licence GPL-3.0-or-later (code; its assets are CC0, to be written into `sailor_model.md` before use).
- URL: https://extensions.blender.org/download/sha256:c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad/add-on-mpfb-v2.0.18.zip
- Size 45,956,992 bytes; SHA-256 `c075b3e9b94b8e5556a5f03f4653602d02ea306de08126e8f55ed6dee28a2dad` (matches the API's hash). Saved in `.sim_output/downloads/mpfb/`.
- Install: `"$BLENDER" --command extension install-file -r user_default --enable <zip>` worked first time (into `%APPDATA%\Blender Foundation\Blender\4.5\extensions\.user\user_default\mpfb`).
- Spike (`.sim_output/preflight/mpfb_spike.py`, run with `"$BLENDER" -b --python`): the module is found as `bl_ext.user_default.mpfb.services.humanservice` in `sys.modules` after `addon_utils.enable("bl_ext.user_default.mpfb")`. `HumanService.create_human()` gives a mesh with **19,158 vertices, 18,486 polygons, 1 UV layer**. `add_builtin_rig(base, "game_engine")`: **53 bones** (Root, pelvis, spine_01..03, clavicle/upperarm/lowerarm/hand, three joints per finger and thumb, ...). `"default"`: **163 bones** (root, pelvis.L, upperleg01.L, ..., toes with 2 to 3 joints each). glTF export to `.sim_output/preflight/mpfb_test.glb` worked: **4,655,868 bytes** (4.4 MB, skinned; warning "more than 4 joint vertex influences", the 4 strongest are kept). The preferences-class warning ("Could not register preferences class") is harmless in background mode.
- Not done: no clothes, no pose, no import into Godot, no check of the glb's weights beyond the export warning. Nothing was put in `Game/`.

## 7. Release build's needs and the launchers' pattern
- Export templates: `%APPDATA%\Godot\export_templates\4.7.2.stable\` holds `windows_release_x86_64.exe`, `windows_release_x86_64_console.exe` and `version.txt`: present. Not built.
- `tools/release.sh build` exports the pack to `.release/wsim.pck` and puts the engine next to it; needs those templates; also copies the commentary's speech program from `MMZB_TTS_DIR` or `../pwa_broadcast/tts`, and fetches it from the web (about 85 MB, not in git) if missing; without it the game shows subtitles only.
- Play folder pattern (`WindsurfingMMZB-play-18dec2026-realism`): files `wsim.exe`, `wsim_console.exe`, `wsim.pck`, `*.cfg`, `README.txt` and eight `.bat` launchers. Each launcher: `cd /d "%~dp0"`, sets `cfg` to the folder's `.cfg` with backslashes turned into `/`, then `start "" "wsim.exe" -- --play=open|lake "--settings=%cfg%"`. Names: `1 Open water - 12 kt flat, light wind.bat` (c0_12kt_flat.cfg), `2 ... 18 kt flat` (c1), `3 ... 24 kt waves` (c2), `4 ... 30 kt gusts and waves` (c4), `5 Lake Silvaplana.bat` (c3_lake.cfg, `--play=lake`), `6 Race the lake - iQFOiL trapezoid O2 (11 AI boards).bat` (`--race=iq_o2 --skippers=persona:...` and race.cfg), `7 Start the game (menu).bat` (menu.cfg, no `--play`), `8 EXTRA candidate ...bat` (extra `--sailor.` overrides).

## 8. Push
- `git push --dry-run origin HEAD`: "Everything up-to-date" (push works).
