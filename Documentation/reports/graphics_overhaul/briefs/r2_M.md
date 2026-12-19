# Round 2, track M: the play folder, the clips, the cost

**Folder** `C:/Users/Max de Dikke/source/WindsurfingMMZB-graphics-body`, **branch**
`graphics/r2-measure`. You run once, at the end, when no other agent is at work. The lead's launch
message names the final commit; bring your branch to it as the message says.

Read first: `CLAUDE.md` (the command table: `tools/release.sh`, `tools/fleet_measure.sh`,
`tools/screenshot.sh`); [COMMON.md](COMMON.md) sections 2 to 5 and 7 to 9 (use the folder and
branch above); [PLAN_ROUND2.md](../PLAN_ROUND2.md) sections 3, 4 (track M), 7 and 8;
`Documentation/reports/graphics_overhaul/baseline.md` (round 1's "before" numbers and how they
were taken); `tools/graphics/README.md`.

You build nothing in the game. You may add small tools under `tools/graphics/` and write
`Documentation/reports/graphics_overhaul/measure_r2.md`. Never change `Game/sim/`, `Game/race/`,
`Game/net/`, `Game/maps/`, `Game/config/`. No downloads except a video encoder (below).

Check `df -h /c` before the build and before the clips. Under 4 GB free: stop and report.
Take the tasks in this order; the play folder matters most.

## M1 The play folder

1. `tools/release.sh build` (the export templates for 4.7.2 are installed). Note the size.
2. Make `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics-r2` after the
   pattern of `C:/Users/Max de Dikke/source/WindsurfingMMZB-play-18dec2026-realism` (read only):
   the three built files; numbered launchers for open water at 18 kt, 24 kt with waves, the lake,
   Sotavento, a race with AI boards and the menu; a `README.txt` in plain English that says what
   is new to look at (the stance, the flip in the gybe, the film's colour) and what is not
   verified.
3. Every launcher: a brand sail, and the push gauge, the body on the mouse and the gamepad on.
   Copy those settings lines from the round 1 launcher folder's `.cfg` files
   (`C:/Users/Max de Dikke/source/WindsurfingMMZB-play-19dec2026-graphics`, read only). In the
   sailing scene the sail comes from the settings file (`[gear]` section, `sail="<id>"`; the ids
   are the file names in `Game/gear/sails/`), not from `--gear_sail`.
4. Start each launcher once (hidden window, `Start-Process`; do not pipe its output, that hangs),
   wait for the game to come up, check its log has no line starting with `SCRIPT ERROR` or
   `ERROR`, and close only the game you started, by its process id.

## M2 Clips

With Godot's movie writer (`--write-movie <file>.avi --fixed-fps 60`; the sailing scene also needs
`--quit-after <frames>` to end; look the options up, do not guess), 8 to 12 seconds at 1280 x 720,
each with your own settings file and a brand sail:

1. the player's camera, open water, 18 kt, a reach with a gust (`res://main.tscn`, the player's
   own controller, no `--autopilot`);
2. the player's camera, 24 kt with waves;
3. Lake Silvaplana, the player's camera.

A gybe and a tack (from the side, and from the player's camera) only if you find a way that films
without jumps: the sailing scene has no manoeuvre option, and the dev views step the physics in
bursts. Say what you tried.

Turn each into an MP4 of a few megabytes (ffmpeg; if none is on this PC,
`python -m pip install imageio-ffmpeg` gives one; if pip hangs here, use
`python tools/python_no_wmi.py pip ...`), delete your own AVI files, and put the MP4s in the play
folder's `clips/`. Cut three frames out of each clip and open them: a black or empty clip is
reported as failed, not delivered.

## M3 The cost

In a race with 21 boards on the release build (`tools/fleet_measure.sh`, and the way `baseline.md`
measured): the boards' picture time and the graphics card's time, with the detailed sailor on and
off (the setting that `test_the_detailed_sailor_switch` holds), three runs each, taken in turns
(on, off, on, off), the middle value. The rig view's graphics-card number is not valid
(`notes_figure.md` about line 234): do not use it. If the graphics card's time reads 0.00 ms the
display is asleep and the number means nothing: say so plainly.

Write `measure_r2.md`: one table (before round 1 from `baseline.md`, detailed sailor off, detailed
sailor on), the frames per second with 21 boards, and one line: is the detailed sailor's extra
cost with 21 boards above 1 ms or not.

## Report (at most 300 words)

The play folder's path and size and each launcher's start result; the clips' names and sizes; the
cost table; what failed; the free disk space; the last commit (pushed).
