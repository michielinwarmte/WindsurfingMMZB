# Graphics overhaul capture set

The same pictures of the sailor, sail, mast and board before and after each change.
Pictures go to `.screenshots/overhaul/<label>/` (git ignores it). Needs `GODOT` set on Max's PC.
Run one at a time: only one Godot may run in this folder.

## The three commands

1. `tools/graphics/capture.sh <label> [--only=rig,luff,figure,motion] [--quick]`
   Takes the pictures. Prints one line per picture set, exits non-zero if any picture is missing.
   Also writes `frame_numbers.txt` (fps, GPU ms, draw calls of each rig run) and `timing.txt`.
   Every run uses a settings file from this folder (`settings_*.cfg`), never your own `settings.cfg`.
2. `python tools/graphics/sheets.py <label>`
   Labelled contact sheets per group (at most 1920 px wide) in `<label>/sheets/`. Black or
   flat pictures are listed in `<label>/bad_pictures.txt` and the command exits non-zero.
3. `python tools/graphics/compare.py <before> <after>`
   Before on the left, after on the right, name on each pair, in `compare_<before>_<after>/`.
   Pictures that exist in only one set are listed in `missing.txt`.

## Groups and time (full set about 7.5 minutes)

- `rig` (about 3 min): rig view stills, 11 views at 12, 18, 24 kt on starboard tack, and 18 kt on port tack.
- `luff` (about 1.5 min): the sail flapping (`--flutter=0.3` and `1`), four views each.
- `figure` (about 1.2 min): the sailor's six-camera sheets at 12/18/24 kt, tack, gybe and a fall.
- `motion` (about 2 min): 8 frames, 0.25 s apart, of the sailing scene at 18 and 24 kt with gusts,
  from the starboard side and from the lee side; and the figure through a gybe (close, and from above the quarter).
- `--quick`: only 18 kt and four views per group (about 2.5 min).
