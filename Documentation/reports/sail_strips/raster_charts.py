"""The picture charts digitize_raster.py reads (Hou et al. 2024, CFD). Grid positions in pixels of
the picture, read off --probe's list of lines; colours sampled from the legends."""
from digitize_raster import figure

PARTS = {"part1_foot": (40, 70, 160), "part2": (230, 20, 25), "part3": (115, 190, 65),
         "part4": (100, 200, 225), "part5": (180, 95, 170), "part6_head": (25, 25, 25)}
Y_PARTS = [(508.25, 0.0), (425.5, 0.05), (343.25, 0.10), (260.5, 0.15), (177.25, 0.20), (94.5, 0.25), (11.0, 0.30)]
AOAS = [3, 6, 9, 12, 15, 18, 20, 23, 24, 26, 28, 38, 53, 83]   # the CFD's angles (Fig. 9, Fig. 11)
CFD = "Hou et al. 2024, RANS of the rigid 1:4 iQFOiL 9 m2 model at Re 3.7e5 in open air (no walls, no deck)"
PART_NOTE = ("The six parts are equal slices of the height, part 1 at the foot. Each part's coefficient is its own force over "
             "q times the WHOLE sail's area (the six add up to the sail's: at 24 deg 0.22+0.29+0.27+0.21+0.12+0.06 = 1.17, "
             "Fig. 9's peak), not over the part's own area as the caption says; divide by the part's share of the area for a "
             "section coefficient. Angle of attack = the apparent wind against the boom's axis.")

figure("hou_fig11a_part_lift", 261, 7, (134, 11, 760, 508),
       [(256.25, 20), (400.5, 40), (545.25, 60), (689.5, 80)], Y_PARTS, PARTS, 7,
       CFD + ", Fig. 11a: each part's lift coefficient against the angle of attack (deg)", PART_NOTE,
       legend_box=(560, 15, 750, 300), min_score=0.3, columns=AOAS)
figure("hou_fig11b_part_drag", 261, 7, (970, 11, 1590, 508),
       [(1092.5, 20), (1237.25, 40), (1381.25, 60), (1526.25, 80)], Y_PARTS, PARTS, 7,
       CFD + ", Fig. 11b: each part's drag coefficient against the angle of attack (deg)", PART_NOTE,
       legend_box=(980, 15, 1165, 300), min_score=0.3, columns=AOAS)

BLACK_ONLY = {"whole_sail_open_air": (25, 25, 25)}
figure("hou_fig9a_lift_open_air", 219, 6, (114, 11, 761, 505),
       [(240.5, 20), (389.25, 40), (538.25, 60), (686.5, 80)],
       [(489.0, 0.0), (410.25, 0.2), (330.0, 0.4), (250.5, 0.6), (171.25, 0.8), (92.25, 1.0), (11.0, 1.2)],
       BLACK_ONLY, 7, CFD + ", Fig. 9a: the whole sail's lift coefficient against the angle of attack (deg)",
       "The same rigid model as Mok et al. 2023 at the same Reynolds number, but in open air: no ceiling over its foot, no walls. Turbulence 5 %.",
       min_score=0.3, columns=AOAS)
figure("hou_fig9b_drag_open_air", 219, 6, (950, 11, 1590, 505),
       [(1076.5, 20), (1225.25, 40), (1374.5, 60), (1523.25, 80)],
       [(343.25, 0.5), (177.25, 1.0), (11.0, 1.5)],
       BLACK_ONLY, 7, CFD + ", Fig. 9b: the whole sail's drag coefficient against the angle of attack (deg)",
       "As Fig. 9a.", min_score=0.3, columns=AOAS)
TUNNEL = {"experiment_mok2023": (230, 20, 25), "cfd_in_tunnel": (40, 70, 160)}
AOAS_TUNNEL = [3, 6, 9, 12, 15, 18, 28, 53, 83]
figure("hou_fig8a_lift_tunnel", 177, 5, (115, 12, 767, 512),
       [(242.5, 20), (392.25, 40), (542.5, 60), (692.25, 80)],
       [(428.5, 0.4), (345.5, 0.6), (262.5, 0.8), (178.5, 1.0), (95.5, 1.2), (12.25, 1.4)],
       TUNNEL, 7, "Hou et al. 2024, Fig. 8a: the rigid 1:4 model's lift coefficient in the 2.5 x 2 m tunnel, measured (Mok et al. 2023) and computed with the tunnel's walls",
       "Re 3.7e5. The difference between this CFD and Fig. 9a's open-air CFD is what the tunnel's walls and ceiling do to the same shape.",
       legend_box=(490, 25, 755, 125), min_score=0.3, columns=AOAS_TUNNEL)
figure("hou_fig8b_drag_tunnel", 177, 5, (945, 11, 1590, 512),
       [(1072.5, 20), (1222.5, 40), (1373.25, 60), (1522.5, 80)],
       [(387.5, 0.5), (262.5, 1.0), (136.5, 1.5), (11.5, 2.0)],
       TUNNEL, 7, "Hou et al. 2024, Fig. 8b: the rigid model's drag coefficient in the tunnel, measured and computed",
       "As Fig. 8a.", legend_box=(960, 25, 1225, 125), min_score=0.3, columns=AOAS_TUNNEL)
