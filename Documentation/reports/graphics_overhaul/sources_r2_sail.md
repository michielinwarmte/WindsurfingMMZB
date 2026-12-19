# Round 2, track S: sources

| What is drawn | Physics field | Formula | Where the numbers come from |
|---|---|---|---|
| How long a gybe's rig flip takes (DrawnRig.gybe_flip_time_s) | `sim.telemetry.speed_ms` at the flip's start; the flip itself from `SailModel.sail_side` (the boom on the other side) | 1.6 s at or below 3 m/s, 0.6 s at or above 8 m/s, straight between | 0.6 s: videos 01 and 02 (INDEX.md "Gybes: the flip"; frames `sail_ref/v01_gybe_12.6-15.0_every0.1.png`, rig over from 13.8 to 14.4 s); 1.6 s: video 03, off the plane; 3 and 8 m/s: ESTIMATE (a stopped board in a gybe; a slalom board planing at about 15 kt) |
| The swing's pace through the flip (DrawnRig.flip_ease) | none (the picture's own timing) | trapezoid of pace: speeding up over 25 %, even, slowing over 25 % | ESTIMATE from video 01's frames (let go, swing, caught) |
| Where the southsails name starts on the sail (gear_liveries.py southsails_sail) | none (the livery) | the luff panel's edge at the name's height + SOUTHSAILS_NAME_CLEAR_M (0.40 m), at least 0.25 m from the mast; width also kept under 0.85 of what is left to the leech | ESTIMATE, fitted on the rig view pictures: at 0.24 m the 6.0's first letter still hid behind the sleeve from leeward |
