# The skipper's polar measured on the nose-down candidate (0.25, nose down 1; frozen copy rigpitch_dev2), run_push.gd as polar_on_13dec (--gusts=0 --winds=12,18,24, 23 angles), then tools/polar_from_push.py polar_nd <out> --keep_runs=Game/config/skipper_polar.tres --keep_angles=30 --from=Game/config/skipper_polar.tres (these options rebuild skipper_polar_realism_on.tres byte for byte from polar_on_13dec). The spare core, 07:47 to 08:25. Best angles against the welded rig's candidate polar: 12 kt 60/110 (the same), 18 kt 52/120 (the same), 24 kt 50/130 (welded 45/135). 24 kt VMG by angle, welded / nose down, m/s: up 45 4.22/4.18, 48 4.22/4.21, 50 4.21/4.25; down 130 9.81/9.70, 135 9.92/9.48.
12 kt: best upwind  60 (VMG 1.85, speed 4.54), best downwind 110 (VMG 2.01, speed 5.14); falls 0
18 kt: best upwind  52 (VMG 3.66, speed 7.14), best downwind 120 (VMG 7.21, speed 13.32); falls 0
24 kt: best upwind  50 (VMG 4.25, speed 7.56), best downwind 130 (VMG 9.70, speed 14.87); falls 0
wrote Game/config/skipper_polar_nd.tres

T1 with this polar on the candidate (one race each, as t1_races_rig_arms.txt):
pnd_nd_24 1. All-rounder     6:53.0    +0:00.0  6/6 steps  splits 0:02.2 2:30.6 3:32.6 5:31.8 6:43.6 6:53.0  falls 0  tacks 3  gybes 3 08:26:18
pnd_nd_18 1. All-rounder     7:45.6    +0:00.0  6/6 steps  splits 0:01.4 2:43.1 4:02.6 6:07.7 7:34.2 7:45.6  falls 0  tacks 3  gybes 3 08:28:12
pnd_nd_12 1. All-rounder    20:07.0    +0:00.0  6/6 steps  splits 1:16.9 6:52.4 10:44.5 15:44.0 19:46.9 20:07.0  falls 0  tacks 7  gybes 3 08:33:35
