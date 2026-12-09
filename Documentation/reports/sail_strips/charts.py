"""The charts digitize.py reads: one add_chart() per chart. Boxes in PDF points from the page's top
left; tick values from left to right and from the bottom up, read off the rendered page."""
from digitize import add_chart, ZHANG, ZHANG_SERIES, RED, GREEN, BLACK, BLUE

W_T = "Zhang et al. 2025, full-scale iQFOiL 8 m2 (Severne HGO) in the S6 tunnel, rig-back 18 deg"
AOA = [0, 5, 10, 15, 20, 25]
RIGID = {("l", BLACK, "[] 0"): "mok2023_rigid_quarter_scale"}

add_chart("zhang_fig6_twist", ZHANG, 10, (220, 120, 410, 280), AOA, [-5, 0, 5, 10, 15], ZHANG_SERIES,
          W_T + ", Fig. 6: the sail's global twist angle (deg) against the angle of attack (deg)",
          "Twist = the top section's angle against the bottom's (the paper's definition, section 3). Outhaul on = the paper's 'low camber' (red), eased = 'high camber' (green).")
add_chart("zhang_fig8a_lift", ZHANG, 12, (120, 120, 245, 245), AOA, [0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2], {**ZHANG_SERIES, **RIGID},
          W_T + ", Fig. 8a: lift coefficient against the angle of attack (deg)",
          "The black line is Mok et al. 2023's rigid quarter-scale model as Zhang plotted it.")
add_chart("zhang_fig8b_drag", ZHANG, 12, (250, 120, 375, 245), AOA, [0, 0.1, 0.2, 0.3, 0.4, 0.5], {**ZHANG_SERIES, **RIGID},
          W_T + ", Fig. 8b: drag coefficient against the angle of attack (deg)",
          "The authors doubt these drags: some lie below an elliptic wing's induced drag (spec 2.17).")
add_chart("zhang_fig8c_roll", ZHANG, 12, (380, 120, 505, 245), AOA, [0, 0.5, 1.0, 1.5], {**ZHANG_SERIES, **RIGID},
          W_T + ", Fig. 8c: rolling moment coefficient CMr = Mr / (q S C) against the angle of attack (deg)",
          "C is the paper's reference chord.")
add_chart("zhang_fig8d_ce_height", ZHANG, 12, (120, 250, 245, 375), AOA, [0, 0.5, 1.0, 1.5, 2.0, 2.5], ZHANG_SERIES,
          W_T + ", Fig. 8d: height of the force's centre Zr = Mr / Fa (m above the board) against the angle of attack (deg)")
add_chart("zhang_fig8e_lift_vs_twist", ZHANG, 12, (250, 250, 375, 375), [-5, 0, 5, 10, 15], [0, 0.2, 0.4, 0.6, 0.8, 1.0, 1.2], ZHANG_SERIES,
          W_T + ", Fig. 8e: lift coefficient (y) against the twist angle (x, deg), at the angles of attack 1.3, 5.3, 8.7, 12.2 and 16.5 deg")

# Mok et al. 2023: the rigid 1:4 model, hung upside down from the 2.5 x 2 m tunnel's ceiling on its extension; Re 3.7e5;
# the angle of attack against the boom; blockage corrected by the area-ratio method (5.5 % at 20 deg, 11 % at 73 deg).
MOK23 = "Mok2023_sail_rigback_forces_OE289.pdf"
M23 = "Mok et al. 2023, rigid 1:4 model of the iQFOiL 9 m2 sail, Re 3.7e5"
DOTTED_RED, DASHED_BLACK = "[ 1.2171 1.2171 ] 0", "[ 4.8683 4.8683 ] 0"
RIGBACK = {("l", BLUE, "[] 0"): "rigback_6_5", ("l", RED, DOTTED_RED): "rigback_16_5", ("l", BLACK, DASHED_BLACK): "rigback_26_5"}
REYNOLDS = {("l", BLUE, "[] 0"): "re_1_3e5", ("l", RED, DOTTED_RED): "re_2_6e5", ("l", BLACK, DASHED_BLACK): "re_3_7e5"}
A80 = [0, 20, 40, 60, 80]
M23_NOTE = "Lines through the measured points (18 angles from 0 to 73 deg); the error bars are not read."
add_chart("mok2023_fig10a_lift_by_rigback", MOK23, 8, (115, 60, 285, 170), A80, [0, 0.5, 1.0, 1.5], RIGBACK, M23 + ", Fig. 10a: lift coefficient by rig-back angle", M23_NOTE)
add_chart("mok2023_fig10b_drag_by_rigback", MOK23, 8, (325, 60, 495, 170), A80, [0, 0.5, 1.0, 1.5, 2.0], RIGBACK, M23 + ", Fig. 10b: drag coefficient by rig-back angle", M23_NOTE)
add_chart("mok2023_fig10c_lift_over_drag_by_rigback", MOK23, 8, (115, 220, 285, 330), A80, [0, 2, 4, 6], RIGBACK, M23 + ", Fig. 10c: lift over drag by rig-back angle", M23_NOTE)
add_chart("mok2023_fig10d_roll_by_rigback", MOK23, 8, (325, 220, 495, 330), A80, [0, 0.5, 1.0, 1.5, 2.0, 2.5], RIGBACK,
          M23 + ", Fig. 10d: rolling moment coefficient sqrt(Mx^2 + My^2) / (q S c_m), c_m = 0.41 m, by rig-back angle", M23_NOTE)
add_chart("mok2023_fig10e_cp_height_by_rigback", MOK23, 8, (115, 380, 285, 490), A80, [-0.4, -0.3, -0.2, -0.1, 0.0], RIGBACK,
          M23 + ", Fig. 10e: centre of pressure z_cp / h_s (negative: below the balance, the sail hangs upside down; h_s = 1.38 m at rig-back 16.5 deg) by rig-back angle", M23_NOTE)
add_chart("mok2023_fig10f_yaw_by_rigback", MOK23, 8, (325, 380, 495, 490), A80, [0, 0.5, 1.0], RIGBACK, M23 + ", Fig. 10f: yawing moment coefficient by rig-back angle", M23_NOTE)
add_chart("mok2023_fig9a_lift_by_reynolds", MOK23, 7, (115, 60, 285, 170), A80, [0, 0.5, 1.0, 1.5], REYNOLDS, M23.replace(", Re 3.7e5", "") + ", Fig. 9a: lift coefficient by Reynolds number, rig-back 16.5 deg", M23_NOTE)
add_chart("mok2023_fig9b_drag_by_reynolds", MOK23, 7, (320, 60, 495, 170), A80, [0, 0.5, 1.0, 1.5, 2.0], REYNOLDS, M23.replace(", Re 3.7e5", "") + ", Fig. 9b: drag coefficient by Reynolds number, rig-back 16.5 deg", M23_NOTE)
add_chart("mok2023_fig9c_roll_by_reynolds", MOK23, 7, (215, 220, 390, 330), A80, [0, 0.5, 1.0, 1.5, 2.0], REYNOLDS, M23.replace(", Re 3.7e5", "") + ", Fig. 9c: rolling moment coefficient by Reynolds number, rig-back 16.5 deg", M23_NOTE)

# Mok et al. 2024: the wake's total pressure loss by region (tip, mid-span, foot) and rig-back: where the drag comes from.
MOK24 = "Mok2024_sail_flow_features_OE310.pdf"
DOT, DASH = "[ .67686 .67686 ] 0", "[ 2.7075 2.7075 ] 0"
LOSS = {}
for colour, lam in ((RED, "6_5"), (BLACK, "16_5"), (BLUE, "26_5")):
    LOSS[("l", colour, DOT)] = f"tip_rigback_{lam}"
    LOSS[("l", colour, DASH)] = f"mid_rigback_{lam}"
    LOSS[("l", colour, "[] 0")] = f"foot_rigback_{lam}"
add_chart("mok2024_fig14_wake_loss_by_region", MOK24, 13, (60, 50, 215, 170), [0, 5, 10, 15, 20, 25], [0, 0.02, 0.04, 0.06, 0.08, 0.1], LOSS,
          "Mok et al. 2024, the same rigid model, Re 3.7e5, Fig. 14: the wake's total pressure loss coefficient from the region near the tip, mid-span and the foot, by rig-back angle, at 3, 11, 19 and 23 deg of attack",
          "The model hung upside down from the ceiling; its foot's vortex runs free (no board under it), which the paper says should be borne in mind.")

add_chart("zhang_fig7_masthead_deflection", ZHANG, 11, (200, 100, 420, 300), AOA, [100, 120, 140, 160, 180, 200, 220, 240], ZHANG_SERIES,
          W_T + ", Fig. 7: the masthead's sideways position Dm (mm) against the plane of the sail's lower part, by the angle of attack (deg)",
          "About 110 mm with almost no load (the rigged mast's own set); it grows in proportion to the load (q x CL).")
