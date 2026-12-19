"""The sailor's race kit (graphics overhaul, track B, tasks B2.1 and B3.0; plan decision D1): helmet,
sunglasses, impact vest, race lycra with a number, waist harness with spreader bar and hook, neoprene
shoes. Part of tools/blender/build_sailor.py. Names and kinds as SKELETON.md section 8 says.

Parts that bend with the body (the vest, the lycra, the harness, the shoes) are made from the body's
own faces, pushed outward by the layers under them and given their thickness (Blender's Solidify),
so they carry the body's weights and move with it. The shoes are then remeshed into one round toe
box and take their weights from the nearest skin. Rigid parts (the helmet, the glasses, the spreader
bar with its hook) are shapes of their own parented to one bone (glTF puts them under that joint;
Godot imports them under a BoneAttachment3D).

Everything here is in Blender's axes after build_sailor turned the body round: x to the sailor's
right, +y the way he faces, z up, metres, the soles at z = 0. The layers, from the skin out (research/
impact_vest_lycra.md: vest over the wetsuit, harness over the vest; where the lycra goes was not
found): wetsuit (the body's own shader), vest, lycra, harness. The harness is outermost so its hook
is free; the lycra's hem is tucked under it.

Wave 3 (B3.0), after the lead's look at wave 2's pictures: the helmet comes down over the ears and the
back of the head with ear pads, a short brim, an edge trim, a chin strap and buckle and a rear dial;
the shoes have one round toe box, a sole, a cuff and seams; the spreader bar is a bar with a pad and
a hook of flat steel about a centimetre thick (its mouth where wave 2 put it); the harness is open at
the front where the bar's pad bridges it; the vest is cut away where the lycra covers it.
"""

import math

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ZONE_TORSO, ZONE_HEAD, ZONE_ARM, ZONE_LEG, ZONE_HAND, ZONE_FOOT, ZONE_EYE, ZONE_NAIL = range(8)

# --- The layers' thicknesses (metres) -----------------------------------------------------------------
# The vest's foam: 10 to 15 mm on race vests (research/impact_vest_lycra.md); 12 mm, in blocks with
# grooves 4 mm deep, 12 mm wide, every 7 cm across and 9 cm up (the blocks' sizes an estimate: "vertical
# or segmented panels over ribs, spine and shoulders").
VEST_GAP_M = 0.0015
VEST_FOAM_M = 0.012
VEST_GROOVE_DEPTH_M = 0.0  # repair round 1: smooth outside (the review); the blocks are under the cover
VEST_GROOVE_WIDTH_M = 0.012
VEST_BLOCK_ACROSS_M = 0.07
VEST_BLOCK_UP_M = 0.09
# The vest is kept only where it shows or nearly shows: within this far of the lycra's edges (its
# neckline, its armholes). Deeper under the lycra it is cut away, so it cannot show through the lycra
# when the arms rise (the lead's look at wave 2: a grey patch at the left armhole). An estimate: the
# lycra's edge moves about this far over the vest in the test poses.
VEST_KEPT_UNDER_LYCRA_M = 0.025
# The lycra: a thin layer over the vest, 6 mm off the vest's blocks and 3 mm off the wetsuit below the
# vest (estimates), drawn as one sheet (its shader draws both sides). With 2 mm the vest poked through
# at the upper chest when the arms rose (the two parts are decimated differently: B2.1's boom pose).
LYCRA_OVER_VEST_M = VEST_GAP_M + VEST_FOAM_M + 0.006
LYCRA_OVER_SUIT_M = 0.003
# The harness: a padded belt 10 mm thick over the lycra (estimate), its back plate higher than its
# front (research/harness.md: a waist harness with a stiff back plate, about 20 to 25 cm high: an
# estimate). Heights above the soles (Godot's y), at the front and at the back.
HARNESS_GAP_M = LYCRA_OVER_SUIT_M + 0.003
# Repair round 1: the raised back plate lies over the vest and the lycra: it stands off the skin by
# their thickness and 3 mm (the front band, below the lycra's hem, keeps HARNESS_GAP_M).
HARNESS_OVER_LYCRA_M = VEST_GAP_M + VEST_FOAM_M + 0.006 + 0.005 + 0.003
HARNESS_THICK_M = 0.010
HARNESS_TOP_FRONT_M = 1.04
HARNESS_TOP_BACK_M = 1.25
HARNESS_BOTTOM_FRONT_M = 0.935
HARNESS_BOTTOM_BACK_M = 1.05
# Repair round 3 (the look at the joined game: "a wide grey tub, no hook or bar to be seen"; real: a
# slim dark band that hugs the body, a metal spreader bar across the front with the hook in its middle;
# research/harness.md, videos 07 and 08 at 3.0 s): slimmer (8 cm at the front, 14 cm at the back, still
# higher at the back), 6 mm thick, lying on the thin lycra close to the body (the vest now ends above
# it, as the foam of real vests stops above the harness line), dark with a light edge binding.
HARNESS_THICK_M = 0.006
HARNESS_TOP_FRONT_M = 1.02
HARNESS_TOP_BACK_M = 1.18
HARNESS_BOTTOM_FRONT_M = 0.94
HARNESS_BOTTOM_BACK_M = 1.04
HARNESS_ON_LYCRA_M = 0.008
# Repair round 1 (the review: a hard-shell waist harness sits above the hips, tilted, 8 to 10 cm higher
# at the back than at the hook, and does not follow the glutes; real: video 05 at 9.5 s and 36 s): the
# back edge 8 cm above the hook (0.97 m), the back plate 20 cm high; the shell made stiff (each way round
# it stands straight from its lower to its upper edge instead of following the lumbar curve and the
# buttocks), weighted to the pelvis and the lowest spine bone only, never the thighs.
HARNESS_SMOOTH_STEPS = 4
# The harness is open at the front between these two upright planes (a waist harness closes over the
# belly with the spreader bar's straps; the bar's pad lies on the belly there). The bar (25 cm) overlaps
# each end of the belt by 2.5 cm (estimate).
HARNESS_OPEN_HALF_M = 0.10
# The vest's hem sits just above the harness (research/impact_vest_lycra.md: "keep the vest's lower
# waist band free of foam so the harness sits on the body"); the lycra reaches down under the harness.
VEST_HEM_ABOVE_HARNESS_M = 0.012
# Repair round 1: the vest's hem at the waist (front 1.05 m, back 1.08 m), under the harness's raised
# back; the vest and the lycra smoothed over the chest, the abs and the navel (the review: "painted on").
VEST_HEM_FRONT_M = 1.055
VEST_HEM_BACK_M = 1.045
# Repair round 3: the vest's hem 1.5 cm above the harness's top edge (front and back); the lycra comes
# in to the suit over the 1.5 cm below it and is tucked under the harness.
VEST_HEM_FRONT_M = 1.035
VEST_HEM_BACK_M = 1.195
LYCRA_DROP_M = 0.015
SHELL_SMOOTH_STEPS = 12
LYCRA_LOOSE_M = 0.005
LYCRA_HEM_FLARE_M = 0.004
LYCRA_HEM_M = 0.97
# Repair round 1: the lycra lies over the vest down to its hem (no tight band over the suit, where the
# navel showed and the vest's edge poked through): the hem just above the harness at the front, under
# the harness's raised back plate at the back.
LYCRA_HEM_FRONT_M = 1.045
LYCRA_HEM_BACK_M = 1.03
LYCRA_HEM_FRONT_M = 0.995
LYCRA_HEM_BACK_M = 1.08
# The armholes: square to the upper arm this far inside the shoulder joint; the lycra's are larger, so
# the vest's padded shoulders show round them (estimates). The necklines: the vest's high neck 8 % up
# the line from the neck's base to the head's middle (research/impact_vest_lycra.md: "high neck"), the
# lycra's lower (estimates).
VEST_ARMHOLE_INSET_M = 0.008
LYCRA_ARMHOLE_INSET_M = 0.02
ARMHOLE_CUT_FROM_M = 1.2
# Below the shoulder joint each armhole is cut deeper, by a second plane tilted this much from upright
# (inward as it goes down; above the joint the upright plane cuts): stance V1 step 3, the arm's inside
# pressed through the vest's and the lycra's armpit by up to 9 and 15 mm with the arm at the boom
# (tools/stance/arm_picture.py's armhole check); 7 (was 5) for the front of the armpit at 24 kt (8 mm). Racing vests are cut deep under the arm; the angle is
# this step's choice by that check, an estimate.
ARMHOLE_TILT_DEG = 7.0
VEST_NECK_UP_THE_NECK = 0.08
LYCRA_NECK_UP_THE_NECK = -0.3
# The spreader bar (research/harness.md: bars of 20 to 32 cm by waist size; "a steel bar of about a
# centimetre" for the hook, the lead's brief): a bar 25 cm long, 4 cm high, 6 mm thick, curved round
# the belly (radius 0.25 m), on a neoprene pad 28 cm by 7 cm, 8 mm thick, that lies on the lycra where
# the harness is open. The hook: flat steel 22 mm wide and 10 mm thick, bent in a J from the bar's
# lower half: the line rests on its inside bottom (the mouth) and its tip stands 4 cm above that.
# Sizes estimates (research/harness.md: "hook shape, size, standoff, quick release, pad: not found").
BAR_LENGTH_M = 0.25
BAR_HEIGHT_M = 0.04
BAR_THICK_M = 0.006
BAR_RADIUS_M = 0.25
PAD_LENGTH_M = 0.28
PAD_HEIGHT_M = 0.07
PAD_THICK_M = 0.008
HOOK_WIDTH_M = 0.022
HOOK_THICK_M = 0.010
# Repair round 1 (the review: the bar a padded, curved plate 6 to 8 cm tall; the hook a flat plate about
# 5 cm wide; real: hard-shell harnesses with a hook plate, Surf Magazin's tests of the AK Synth and the
# Goya Obi Pro): a padded plate 28 x 7 cm, 12 mm thick, curved round the belly; on its front a steel
# plate 5 x 6.5 cm, 3 mm; from its foot the hook, flat steel 5 cm wide and 6 mm thick, bent in a J.
PADDED_BAR_THICK_M = 0.012
HOOK_PLATE_SIZE_M = (0.05, 0.065, 0.003)
# Repair round 3: the bar must be seen from the side and from ahead: a silver metal bar 26 x 3.5 cm,
# 6 mm, on a slim dark pad 26 x 6 cm, 8 mm, the hook's plate (5 x 5.5 cm) and its hook on the bar.
PADDED_BAR_THICK_M = 0.008
METAL_BAR_SIZE_M = (0.26, 0.035, 0.006)
HOOK_PLATE_SIZE_M = (0.05, 0.055, 0.003)
PAD_LENGTH_M = 0.26
PAD_HEIGHT_M = 0.06
HOOK_PLATE_WIDTH_M = 0.05
HOOK_PLATE_THICK_M = 0.006
HOOK_TIP_ABOVE_MOUTH_M = 0.04
# Where the hook's mouth is: kept where wave 2 built it (track F draws the harness lines to it): at
# FigureSkeleton's hook height, this far in front of the skin of the belly in the middle (wave 2: the
# harness's gap and thickness, an 8 mm bar and a 7 mm rod's room: 6 + 10 + 8 + 8.4 mm).
MOUTH_AHEAD_OF_SKIN_M = 0.0324
# Where the game puts the hook's mouth (Game/windsurfer/figure_skeleton.gd HOOK_FORWARD_M, HOOK_UP_M):
# in front of the middle of the hip joints and above it. Read from that file by read_hook_offsets().
HOOK_FORWARD_DEFAULT_M = 0.13
HOOK_UP_DEFAULT_M = 0.05
# The shoes (research/feet_straps.md: 5 mm boots for windsurfing; a round toe below 5 degrees C or a
# split toe; the lead chose one round toe box): the skin pushed out 2.5 mm (3 mm more under the sole),
# up to 6 cm above the ankle joint (estimate); remeshed in 6 mm cells so the toes become one box,
# smoothed; a flat sole 8 mm high that reads as a sole from the side, a cuff 15 mm at the top, a seam
# round the toe box 1 cm behind the ball of the foot and one up the heel, 3 mm wide (estimates).
SHOE_GAP_M = 0.0025
SHOE_SOLE_EXTRA_M = 0.003
SHOE_UP_THE_LEG_M = 0.06
SHOE_VOXEL_M = 0.006
SHOE_SMOOTH_STEPS = 6
SHOE_SOLE_M = 0.008
# Repair round 2 (the re-check: "faceted, a slab sole with a rim"; the lead: a thin sock-like boot, a
# rounded toe, a thin flat sole, a low cuff just above the ankle, the instep about 6.0 to 6.2 cm so the
# foot goes under the board's 5.2 cm strap): thinner upper and sole, a low cuff, more smoothing, a sole
# 5 mm high that wraps 1.2 cm up round the toe and the heel (cut by tilted planes, so its line is clean).
SHOE_GAP_M = 0.0012
SHOE_SOLE_EXTRA_M = 0.001
SHOE_UP_THE_LEG_M = 0.035
SHOE_SMOOTH_STEPS = 9
SHOE_SOLE_M = 0.005
SHOE_SOLE_WRAP_M = 0.012
SHOE_SOLE_WRAP_LENGTH_M = 0.035
SHOE_FLAT_UNDER_M = 0.018
SHOE_CUFF_M = 0.015
SHOE_SEAM_M = 0.003
SHOE_SEAM_BEHIND_BALL_M = 0.01
# After the remesh and the smoothing (which shrinks round the toes), no point of the shoe lies nearer
# the skin than this, measured along the skin's normal (the toes' tips poked through without it).
SHOE_MIN_CLEAR_M = 0.002
SHOE_MIN_CLEAR_M = 0.0013  # repair round 2: a thinner boot
SHOE_MIN_CLEAR_M = 0.002  # 1.3 mm let the toes' tips and specks of the instep show through
SHOE_INSTEP_CLEAR_M = 0.002
SHOE_TOE_CLEAR_M = 0.0045  # the toenails sit proud of the toes
# Where a footstrap lies (B3.0, for track F): 4.5 cm wide across the forefoot, its middle 2 cm behind
# the ball of the foot, so its front edge is just behind the toes' base (research/feet_straps.md: in
# slalom "only their toes peeking through"); the room under it 5 to 6 cm (the lead's figure). Estimates.
STRAP_WIDTH_ON_FOOT_M = 0.045
STRAP_BEHIND_BALL_M = 0.02
STRAP_INSIDE_HEIGHT_M = 0.055
# The helmet, built after the makers' pages of today's water-sports helmets (ION Hardcap Select:
# removable ear pads, magnetic chin buckle, ABS and EVA; GUN Sails Gust: matt ABS shell, several vents,
# removable ear pads, 360-degree fit system, padded strap with quick-release buckle; Simba Sentinel:
# low profile, cut out round the ears for side vision; Decathlon KS 500: "bowl" shape with 4-layer ear
# pads) and research/helmet_glasses.md (the shell encloses the head, low at the back; about 2.5 cm of
# shell and foam): a compact skate-style shell close to the skull, its outer surface 22 mm off the
# skin (smoothed over the brow), a 10 mm edge of shell and foam with no flare; low over the forehead,
# cut up round each ear, down to the nape (HELMET_EDGE); soft ear pads hanging from the cut-outs over
# the ears; seven small vents; no peak (none of the three makers' helmets above has one; the lead: "at
# most a short peak"; a 1.2 cm one was tried and read as a loose plate from the side: HELMET_PEAK_M
# brings it back); a chin strap 16 mm wide with a buckle; the fit dial at the back. Sizes estimates.
HELMET_OFF_SKIN_M = 0.022
HELMET_MIN_ROOM_M = 0.012
HELMET_SHELL_M = 0.010
HELMET_PEAK_M = 0.0
HELMET_PEAK_HALF_DEG = 35.0
HELMET_PEAK_THICK_M = 0.004
HELMET_AROUND = 40
HELMET_ROWS = 11
HELMET_SMOOTH_STEPS = 10
# Repair round 1, item 6: the ear covers in the shell's colour, reaching up under its edge so they read
# as part of its outline (the review; the Forward WIP's clip-in ear pieces with hearing holes), with a
# patch of nine hearing holes; their outer face 21 mm off the skin (the shell's is 22).
EAR_PAD_OFF_SKIN_M = 0.012
EAR_PAD_THICK_M = 0.009
EAR_HOLE_HALF_M = 0.0026
STRAP_WIDTH_M = 0.016
STRAP_THICK_M = 0.002
STRAP_OFF_SKIN_M = 0.004
BUCKLE_SIZE_M = (0.028, 0.018, 0.007)
DIAL_RADIUS_M = 0.016
DIAL_PROUD_M = 0.004
# The dial sits in a flat cradle (the review: "a flat dial in a rear cradle instead of the ball").
DIAL_CRADLE_RADIUS_M = 0.024
DIAL_CRADLE_PROUD_M = 0.002
# A second tone: a stripe over the crown from the brow to the nape, this many degrees each side of the
# middle, in a darker shade of the helmet's colour (the review: "two tones or a graphic").
HELMET_STRIPE_HALF_DEG = 12.0
# The vents: (way round from the front in degrees, height above level from the head's middle in
# degrees, half length along the meridian, half width; metres): three over the forehead, two on top,
# two at the back (GUN Gust: "multiple ventilation openings"; places estimates).
HELMET_VENTS = ((-24.0, 32.0, 0.014, 0.0045), (0.0, 36.0, 0.015, 0.0045), (24.0, 32.0, 0.014, 0.0045),
                (-30.0, 62.0, 0.013, 0.005), (30.0, 62.0, 0.013, 0.005),
                (155.0, 40.0, 0.011, 0.005), (205.0, 40.0, 0.011, 0.005))
# The ear: from just above the eyebrows' height to the nose's base (the usual proportions of a face),
# centred 100 degrees round from the front. The helmet's edge: (way round in degrees, which height,
# metres above it), the heights named: "brow" 1.5 cm above the eyes' tops, "ear_top", "eye_middle".
EAR_TOP_ABOVE_EYE_TOP_M = 0.008
EAR_BOTTOM_BELOW_EYE_MIDDLE_M = 0.055
EAR_AROUND_DEG = 100.0
EAR_HALF_WIDTH_DEG = 21.0
HELMET_EDGE_ROUND1 = ((0.0, "eye_top", 0.015), (40.0, "eye_top", 0.015), (62.0, "eye_top", 0.004),
               (76.0, "ear_top", 0.006), (92.0, "ear_top", 0.012), (112.0, "ear_top", 0.012),
               (128.0, "eye_middle", -0.03), (152.0, "eye_middle", -0.058), (180.0, "eye_middle", -0.072))
# Repair round 2 (the re-check: the ear covers hung under the rim as flaps; make them part of the
# shell's outline, curving down over the ear; the Forward WIP's shell "encloses the head completely"
# with clip-in ear pieces): the shell comes down over the ear to just below the lobe; a clip-in ear
# piece with its hearing holes sits on it.
HELMET_EDGE = ((0.0, "eye_top", 0.015), (40.0, "eye_top", 0.015), (60.0, "eye_top", 0.0),
               (74.0, "eye_middle", -0.022), (88.0, "eye_middle", -0.058), (112.0, "eye_middle", -0.060),
               (132.0, "eye_middle", -0.050), (155.0, "eye_middle", -0.062), (180.0, "eye_middle", -0.072))
# The second tone (repair round 2: the stripe's edges were saw-toothed): the shell's two lowest rows of
# its grid, a band along the whole edge whose upper line is a row of the grid, a smooth curve.
HELMET_BAND_ROWS = 2
EAR_PIECE_LIFT_M = 0.0015
EAR_PIECE_THICK_M = 0.003
VENT_RING_SCALE = 1.4
# The glasses: a wraparound band 4.4 cm high, 14 mm in front of the eyes, round to the temples, the
# arms back to the ears; 2.5 mm thick (research/helmet_glasses.md: wraparound, dark polarised lenses).
GLASSES_HEIGHT_M = 0.044
GLASSES_OFF_FACE_M = 0.014
GLASSES_THICK_M = 0.0025
# Repair round 1 (the review: a real wraparound sports frame; real: video 08 at 2.8 s): two lens lobes
# wrapped round a cylinder of 9 cm radius 12 mm in front of the eyes, each 5.6 cm wide and 4 cm high
# (a superellipse), the inner lower corner cut 1.4 cm for the nose; a frame 3.5 mm along the lenses'
# tops with the bridge over the nose; temples 4 mm thick from the hinges back along the head, 4 mm off
# the skin, to just before the ears (under the helmet's strap). Sizes of sports glasses; estimates.
# Repair round 2 (the re-check: "flat aviators with a brow bar, not a wraparound sports frame as in
# v08"): a tighter wrap (7.2 cm radius) so the lenses follow the face round to the temples; squarer,
# wider lenses that taper up toward the temples (a sports wrap's shape); a half-rim frame along the
# top, the bridge low over the nose; broad temples; a floating leash from the temples' ends down
# behind the ears to the back of the neck (research/helmet_glasses.md: glasses with a strap hook).
GLASSES_WRAP_RADIUS_M = 0.072
GLASSES_OFF_EYES_M = 0.011
LENS_HALF_WIDTH_M = 0.031
LENS_HALF_HEIGHT_TOP_M = 0.0175
LENS_HALF_HEIGHT_BOTTOM_M = 0.0185
LENS_NOSE_CUT_M = 0.013
LENS_OUTER_TAPER_M = 0.005
LENS_SQUARENESS = 3.0
LENS_THICK_M = 0.0016
FRAME_HEIGHT_M = 0.005
FRAME_DEPTH_M = 0.004
TEMPLE_THICK_M = 0.0045
TEMPLE_HEIGHT_M = 0.011
TEMPLE_OFF_SKIN_M = 0.004
LEASH_THICK_M = 0.003
# Triangle budget of the kit at full detail (wave 3: body and kit together at most 40 000, the body
# has 27 036).
KIT_TRIANGLE_BUDGET = 12900
# Each skinned part's single surface is decimated to about this many triangles before it gets its
# thickness (which about doubles it).
TARGET_TRIANGLES = {"Kit_Vest": 800, "Kit_Lycra": 2000, "Kit_Harness": 450, "Kit_Shoe_L": 860, "Kit_Shoe_R": 860}

# The kit's materials: (base colour, roughness, metallic). The game's per-sailor colours (the helmet,
# the lens, the shoes, the vest, the harness) come from the kit's shader (sailor_kit_part.gdshader)
# whose materials the import puts in place of these by their names; these are what Blender and other
# viewers see. Estimates (research/impact_vest_lycra.md "use neutral placeholders").
MATERIALS = {
    "kit_vest": ((0.10, 0.11, 0.12), 0.7, 0.0),
    "kit_harness": ((0.30, 0.32, 0.35), 0.85, 0.0),
    "kit_harness_edge": ((0.03, 0.03, 0.035), 0.7, 0.0),
    "kit_hook": ((0.62, 0.64, 0.66), 0.3, 1.0),
    "kit_bar": ((0.05, 0.05, 0.06), 0.4, 0.0),
    "kit_bar_pad": ((0.02, 0.02, 0.022), 0.8, 0.0),
    "kit_helmet": ((0.92, 0.92, 0.9), 0.3, 0.0),
    "kit_helmet_liner": ((0.03, 0.03, 0.035), 0.85, 0.0),
    "kit_helmet_trim": ((0.02, 0.02, 0.02), 0.6, 0.0),
    "kit_helmet_pad": ((0.03, 0.03, 0.03), 0.8, 0.0),
    "kit_helmet_stripe": ((0.07, 0.075, 0.08), 0.55, 0.0),
    "kit_strap": ((0.02, 0.02, 0.025), 0.75, 0.0),
    "kit_buckle": ((0.08, 0.08, 0.09), 0.4, 0.0),
    "kit_glasses_frame": ((0.02, 0.02, 0.02), 0.4, 0.0),
    "kit_glasses_lens": ((0.02, 0.03, 0.05), 0.06, 0.7),
    "kit_shoe": ((0.022, 0.023, 0.026), 0.45, 0.0),
    "kit_shoe_sole": ((0.05, 0.05, 0.05), 0.85, 0.0),
    "kit_shoe_cuff": ((0.06, 0.065, 0.07), 0.5, 0.0),
    "kit_shoe_seam": ((0.12, 0.12, 0.13), 0.6, 0.0),
    "kit_lycra": ((0.95, 0.75, 0.05), 0.75, 0.0),
}


def read_hook_offsets(repo) -> tuple:
    """HOOK_FORWARD_M and HOOK_UP_M from Game/windsurfer/figure_skeleton.gd (metres)."""
    text = (repo / "Game" / "windsurfer" / "figure_skeleton.gd").read_text(encoding="utf-8")
    values = {"HOOK_FORWARD_M": HOOK_FORWARD_DEFAULT_M, "HOOK_UP_M": HOOK_UP_DEFAULT_M}
    for line in text.splitlines():
        for name in values:
            if line.startswith(f"const {name}: float = "):
                values[name] = float(line.split("=", 1)[1].split("#")[0])
    return values["HOOK_FORWARD_M"], values["HOOK_UP_M"]


def build_kit(repo, body, rig, coords: np.ndarray, zones: np.ndarray, values: np.ndarray, head_middle: np.ndarray) -> dict:
    """Makes every kit part next to the body; returns {"parts": {name: triangles}, "hook": {...}}."""
    bones = rig.data.bones
    hip_mid = 0.5 * (np.array(bones["thigh_l"].head_local) + np.array(bones["thigh_r"].head_local))
    forward_m, up_m = read_hook_offsets(repo)
    hook_mouth = hip_mid + np.array([0.0, forward_m, up_m])
    triangles = {}
    torso = zones == ZONE_TORSO
    height = coords[:, 2]
    upper_arm = (zones == ZONE_ARM) & (values < 0.3)
    low_neck = (zones == ZONE_HEAD) & (values < 0.35)
    front_y, back_y = hip_mid[1] + 0.12, hip_mid[1] - 0.12
    body_normals = np.array([vertex.normal[:] for vertex in body.data.vertices])
    bone_names = [bone.name for bone in bones]
    body_weights = _read_weights(body, bone_names)

    vest_hem_front = VEST_HEM_FRONT_M
    vest_hem_back = VEST_HEM_BACK_M
    vest_planes = [_sloped_plane(front_y, vest_hem_front, back_y, vest_hem_back, keep_above=True),
                   _neck_plane(bones, head_middle, VEST_NECK_UP_THE_NECK)] + _armhole_planes(bones, VEST_ARMHOLE_INSET_M)
    lycra_planes = [_sloped_plane(front_y, LYCRA_HEM_FRONT_M, back_y, LYCRA_HEM_BACK_M, keep_above=True),
                    _neck_plane(bones, head_middle, LYCRA_NECK_UP_THE_NECK)] + _armhole_planes(bones, LYCRA_ARMHOLE_INSET_M)

    def vest_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        return VEST_GAP_M - VEST_GROOVE_DEPTH_M * _grooves(points)

    # The vest over the whole trunk again (repair round 1: it adds its bulk), smoothed: its outside does
    # not show the chest, the abs or the navel (the cut-away of B3.0 is no longer needed: the lycra lies
    # LYCRA_LOOSE_M over the smoothed vest).
    trunk_skin = torso | upper_arm | low_neck
    skin_points, skin_normals = coords[trunk_skin], body_normals[trunk_skin]
    part = _cut_part(body, "Kit_Vest", trunk_skin, vest_planes, vest_offset, "kit_vest",
                     smooth=(skin_points, skin_normals, lambda points: np.full(len(points), VEST_GAP_M)))
    triangles["Kit_Vest"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Vest"], VEST_FOAM_M)
    _reweight_from_skin(part, skin_points, body_weights[trunk_skin], bone_names)

    def lycra_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        # Over the vest where the vest is (above its hem, inside its armholes), over the suit below.
        hem = _sloped_height(points[:, 1], front_y, vest_hem_front, back_y, vest_hem_back)
        over_vest = np.clip((points[:, 2] - hem + LYCRA_DROP_M) / LYCRA_DROP_M, 0.0, 1.0)
        over_vest = over_vest * over_vest * (3.0 - 2.0 * over_vest)
        return LYCRA_OVER_SUIT_M + 0.001 + (LYCRA_OVER_VEST_M + LYCRA_LOOSE_M - LYCRA_OVER_SUIT_M - 0.001) * over_vest

    part = _cut_part(body, "Kit_Lycra", trunk_skin, lycra_planes, lycra_offset, "kit_lycra",
                     smooth=(skin_points, skin_normals, lambda points: 0.9 * lycra_offset(points, None)),
                     hem_flare=(LYCRA_HEM_FRONT_M + 0.02, LYCRA_HEM_FLARE_M))
    triangles["Kit_Lycra"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Lycra"], 0.0)
    _reweight_from_skin(part, skin_points, body_weights[trunk_skin], bone_names)
    _lycra_number_uvs(part)

    # The harness, open at the front between two upright planes (each cuts only the front, on its own
    # side of the middle, so the back stays whole).
    front_only = hip_mid[1] + 0.03

    def front_left(co) -> bool:
        return co.y > front_only and co.x < 0.02

    def front_right(co) -> bool:
        return co.y > front_only and co.x > -0.02

    harness_planes = [_sloped_plane(front_y, HARNESS_TOP_FRONT_M, back_y, HARNESS_TOP_BACK_M, keep_above=False),
                      _sloped_plane(front_y, HARNESS_BOTTOM_FRONT_M, back_y, HARNESS_BOTTOM_BACK_M, keep_above=True),
                      (np.array([-HARNESS_OPEN_HALF_M, 0.0, 0.0]), np.array([-1.0, 0.0, 0.0]), front_left),
                      (np.array([HARNESS_OPEN_HALF_M, 0.0, 0.0]), np.array([1.0, 0.0, 0.0]), front_right)]
    upper_leg = (zones == ZONE_LEG) & (values < 0.2)
    part = _cut_part(body, "Kit_Harness", torso | upper_leg, harness_planes,
                     lambda points, normals: np.full(len(points), HARNESS_ON_LYCRA_M), "kit_harness")
    part.data.materials.append(_material("kit_harness_edge"))
    triangles["Kit_Harness"] = _decimate_and_thicken(part, TARGET_TRIANGLES["Kit_Harness"], HARNESS_THICK_M, rim_material=1)
    _weight_to_pelvis_and_spine(part, HARNESS_BOTTOM_FRONT_M, HARNESS_TOP_BACK_M)

    def shoe_offset(points: np.ndarray, normals: np.ndarray) -> np.ndarray:
        return SHOE_GAP_M + SHOE_SOLE_EXTRA_M * np.clip(-normals[:, 2] * 2.0 - 1.0, 0.0, 1.0)

    straps = {}
    for side, name in (("l", "Kit_Shoe_L"), ("r", "Kit_Shoe_R")):
        sign = -1.0 if side == "l" else 1.0
        on_side = coords[:, 0] * sign > 0.0
        low_leg = (zones == ZONE_LEG) & (values > 0.8)
        toenails = (zones == ZONE_NAIL) & (height < 0.06)
        region = on_side & ((zones == ZONE_FOOT) | low_leg | toenails)
        knee = np.array(bones[f"calf_{side}"].head_local)
        ankle = np.array(bones[f"foot_{side}"].head_local)
        ball = np.array(bones[f"ball_{side}"].head_local)
        down_the_shin = (ankle - knee) / np.linalg.norm(ankle - knee)
        top = (ankle - down_the_shin * SHOE_UP_THE_LEG_M, down_the_shin)
        part = _cut_part(body, name, region, [top], shoe_offset, "kit_shoe")
        triangles[name] = _make_shoe(part, top, ankle, ball, coords[region], body_normals[region], body_weights[region], bone_names)
        bare = coords[on_side & ((zones == ZONE_FOOT) | toenails)]
        straps["left" if side == "l" else "right"] = _strap_room(bare, _vertex_array(part), ankle, ball, f"foot_{side}")

    skull = (zones == ZONE_HEAD) & (values > 0.5)
    eyes = zones == ZONE_EYE
    triangles["Kit_Helmet"] = _helmet(rig, body, coords, zones, values, coords[eyes], head_middle)
    triangles["Kit_Glasses"] = _glasses(rig, coords, zones, coords[eyes], head_middle)
    skin_front_y = _harness_front_at(hook_mouth, coords, torso & (height > hook_mouth[2] - 0.02) & (height < hook_mouth[2] + 0.02))
    triangles["Kit_Hook"], hook = _hook(rig, hook_mouth, skin_front_y)
    total = sum(triangles.values())
    print(f"kit: {total} triangles ({', '.join(f'{name} {count}' for name, count in triangles.items())})")
    if total > KIT_TRIANGLE_BUDGET:
        print(f"WARNING: the kit has {total} triangles, more than the budget of {KIT_TRIANGLE_BUDGET}")
    return {"parts": triangles, "hook": hook, "strap": straps}


def _vertex_array(part) -> np.ndarray:
    count = len(part.data.vertices)
    points = np.zeros(count * 3)
    part.data.vertices.foreach_get("co", points)
    return points.reshape(count, 3)


def _strap_room(bare: np.ndarray, shoe: np.ndarray, ankle: np.ndarray, ball: np.ndarray, bone: str) -> dict:
    """Where a footstrap lies on this foot and how high the foot is under it (standing, rest pose): a
    strap STRAP_WIDTH_ON_FOOT_M wide across the forefoot, its middle STRAP_BEHIND_BALL_M behind the ball
    of the foot (research/feet_straps.md: in slalom only the toes show past the strap), and the highest
    point of the bare foot and of the shoe under it, above what each stands on."""
    along = np.array([ball[0] - ankle[0], ball[1] - ankle[1], 0.0])
    along /= np.linalg.norm(along)
    middle = ball - along * STRAP_BEHIND_BALL_M

    def _top_at(points: np.ndarray, place: np.ndarray) -> float:
        near = np.abs((points - place) @ along) < 0.005
        return float(points[near, 2].max() - points[:, 2].min()) if near.any() else 0.0

    def top_under(points: np.ndarray) -> float:
        under = np.abs((points - middle) @ along) < 0.5 * STRAP_WIDTH_ON_FOOT_M
        return float(points[under, 2].max() - points[:, 2].min())

    def godot(vector: np.ndarray) -> list:
        return [round(float(vector[0]), 5), round(float(vector[2]), 5), round(float(-vector[1]), 5)]

    return {
        "bone": bone,
        "middle_from_ankle_m": round(float((middle - ankle) @ along), 4),
        "middle": godot(middle),
        "width_m": STRAP_WIDTH_ON_FOOT_M,
        "bare_foot_top_m": round(top_under(bare), 4),
        "shoe_top_m": round(top_under(shoe), 4),
        "strap_inside_height_m": STRAP_INSIDE_HEIGHT_M,
        "foot_top_behind_ball_m": {f"{behind:.2f}": [round(_top_at(bare, ball - along * behind), 4),
                                                       round(_top_at(shoe, ball - along * behind), 4)]
                                   for behind in (0.0, 0.01, 0.02, 0.03, 0.04, 0.05, 0.06, 0.08)},
    }


# --- Parts made from the body's faces ----------------------------------------------------------------


def _sloped_height(y: np.ndarray, front_y: float, front_z: float, back_y: float, back_z: float) -> np.ndarray:
    """The height of a cut that runs from front_z at the front (front_y) to back_z at the back."""
    t = np.clip((y - back_y) / (front_y - back_y), 0.0, 1.0)
    return back_z + (front_z - back_z) * t


def _sloped_plane(front_y: float, front_z: float, back_y: float, back_z: float, keep_above: bool) -> tuple:
    """A plane across the body from front_z at the front to back_z at the back: (point, normal), the
    normal toward the side kept."""
    run = np.array([0.0, front_y - back_y, front_z - back_z])
    normal = np.cross(np.array([1.0, 0.0, 0.0]), run)
    normal = normal / np.linalg.norm(normal)
    if (normal[2] > 0.0) != keep_above:
        normal = -normal
    return np.array([0.0, back_y, back_z]), normal


def _armhole_planes(bones, inset_m: float) -> list:
    """The two armholes: upright planes `inset_m` inside each shoulder joint, keeping the body's
    side, cutting only above ARMHOLE_CUT_FROM_M (an infinite plane would also cut the hips)."""
    planes = []
    for side, inward in (("l", 1.0), ("r", -1.0)):
        shoulder = np.array(bones[f"upperarm_{side}"].head_local)
        planes.append((shoulder + np.array([inward * inset_m, 0.0, 0.0]), np.array([inward, 0.0, 0.0]), ARMHOLE_CUT_FROM_M))
        tilt = math.radians(ARMHOLE_TILT_DEG)
        planes.append((shoulder + np.array([inward * inset_m, 0.0, 0.0]),
                       np.array([inward * math.cos(tilt), 0.0, math.sin(tilt)]), ARMHOLE_CUT_FROM_M))
    return planes


def _neck_plane(bones, head_middle: np.ndarray, share_up_the_neck: float) -> tuple:
    """The neckline: square to the line from the neck's base to the middle of the head (the suit's
    collar line, sailor_zones.py), `share_up_the_neck` of the way up it, keeping the body below."""
    base = np.array(bones["neck_01"].head_local)
    line = head_middle - base
    return base + line * share_up_the_neck, -line / np.linalg.norm(line)


def _depth_inside(points: np.ndarray, planes: list) -> np.ndarray:
    """How far each point lies inside the part these cuts leave (metres to the nearest cut; a plane with
    a lowest height does not cut below it)."""
    depth = np.full(len(points), np.inf)
    for plane in planes:
        distance = (points - plane[0]) @ plane[1]
        if len(plane) > 2:
            distance = np.where(points[:, 2] > plane[2], distance, np.inf)
        depth = np.minimum(depth, distance)
    return depth


def _grooves(coords: np.ndarray) -> np.ndarray:
    """1 in the vest's grooves, 0 on its blocks, a smooth profile across each groove: vertical grooves
    every VEST_BLOCK_ACROSS_M across the body (from its middle) and horizontal ones every
    VEST_BLOCK_UP_M up it, in the rest pose."""
    def channel(position: np.ndarray, spacing: float) -> np.ndarray:
        distance = np.abs(((position / spacing) + 0.5) % 1.0 - 0.5) * spacing
        return np.clip(1.0 - distance / (0.5 * VEST_GROOVE_WIDTH_M), 0.0, 1.0) ** 2
    return np.maximum(channel(coords[:, 0], VEST_BLOCK_ACROSS_M), channel(coords[:, 2] - 1.0, VEST_BLOCK_UP_M))


def _cut_part(body, name: str, region: np.ndarray, planes: list, offset_of, material: str, keep_pieces: int = 1,
              smooth: tuple = None, hem_flare: tuple = None):
    """A copy of the body (its weights, its armature) with only the faces whose corners are all in
    `region`, cut cleanly by `planes` (each (point, normal[, limit]), the normal toward the side kept;
    the limit is the lowest height the plane cuts, or a test of a vertex's place that says which
    geometry the plane may cut; the new vertices on a cut get their weights blended from the edge's
    ends), its largest `keep_pieces` pieces kept, each vertex then pushed out along its normal by
    offset_of(points, normals), with its own material."""
    part = body.copy()
    part.data = body.data.copy()
    part.name = name
    part.data.name = name
    bpy.context.collection.objects.link(part)
    work = bmesh.new()
    work.from_mesh(part.data)
    work.verts.ensure_lookup_table()
    doomed = [face for face in work.faces if not all(region[vertex.index] for vertex in face.verts)]
    bmesh.ops.delete(work, geom=doomed, context="FACES")
    for plane in planes:
        point, normal = plane[0], plane[1]
        limit = plane[2] if len(plane) > 2 else -1.0
        cuts = limit if callable(limit) else (lambda co, lowest=limit: co.z > lowest)
        geometry = [vertex for vertex in work.verts if cuts(vertex.co)]
        geometry += [edge for edge in work.edges if all(cuts(vertex.co) for vertex in edge.verts)]
        geometry += [face for face in work.faces if all(cuts(vertex.co) for vertex in face.verts)]
        bmesh.ops.bisect_plane(work, geom=geometry, dist=1e-6, plane_co=Vector(point), plane_no=Vector(normal),
                               clear_inner=True)
    _keep_largest_pieces(work, keep_pieces)
    work.normal_update()
    points = np.array([vertex.co[:] for vertex in work.verts])
    normals = np.array([vertex.normal[:] for vertex in work.verts])
    moved = points + normals * offset_of(points, normals)[:, None]
    for vertex, place in zip(work.verts, moved):
        vertex.co = Vector(place)
    if smooth is not None:
        _smooth_off_skin(work, *smooth)
    if hem_flare is not None:
        work.normal_update()
        below, flare = hem_flare
        for vertex in work.verts:
            if vertex.is_boundary and vertex.co.z < below:
                vertex.co += vertex.normal * flare
    work.to_mesh(part.data)
    work.free()
    part.data.materials.clear()
    part.data.materials.append(_material(material))
    while part.data.uv_layers:
        part.data.uv_layers.remove(part.data.uv_layers[0])
    return part


def _smooth_off_skin(work, skin: np.ndarray, skin_normals: np.ndarray, clearance_of) -> None:
    """Smooths a layer SHELL_SMOOTH_STEPS times (each point halfway to the middle of its neighbours), so
    it no longer shows the body's detail under it (the chest's, the abs', the navel), then pushes every
    point back out to at least clearance_of(points) from its nearest skin vertex, along that skin's
    normal (smoothing shrinks a convex body)."""
    for _step in range(SHELL_SMOOTH_STEPS):
        bmesh.ops.smooth_vert(work, verts=work.verts[:], factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    places = np.array([vertex.co[:] for vertex in work.verts])
    wanted = clearance_of(places)
    for start in range(0, len(places), 256):
        chunk = places[start:start + 256]
        nearest = np.argmin(np.linalg.norm(chunk[:, None, :] - skin[None, :, :], axis=2), axis=1)
        out = np.einsum("pk,pk->p", chunk - skin[nearest], skin_normals[nearest])
        short = np.maximum(wanted[start:start + 256] - out, 0.0)
        places[start:start + 256] = chunk + skin_normals[nearest] * short[:, None]
    for vertex, place in zip(work.verts, places):
        vertex.co = Vector(place)


def _stiffen_band(part, hip_mid: np.ndarray) -> None:
    """Makes the harness a stiff shell: round the trunk's upright axis, each way round (in 64 sectors)
    the band stands as far out as its furthest point, so it bridges the small of the back and the top
    of the buttocks instead of following them; then a little smoothing."""
    work = bmesh.new()
    work.from_mesh(part.data)
    places = np.array([vertex.co[:] for vertex in work.verts])
    flat = places[:, :2] - hip_mid[:2]
    radius = np.linalg.norm(flat, axis=1)
    sector = ((np.arctan2(flat[:, 0], flat[:, 1]) + math.pi) / (2.0 * math.pi) * 64).astype(int) % 64
    furthest = np.zeros(64)
    np.maximum.at(furthest, sector, radius)
    # Neighbouring sectors blend, so the shell has no steps.
    furthest = np.maximum(furthest, 0.5 * (np.roll(furthest, 1) + np.roll(furthest, -1)))
    target = np.maximum(radius, furthest[sector] - 0.004)
    places[:, :2] = hip_mid[:2] + flat * (target / np.maximum(radius, 1e-6))[:, None]
    for vertex, place in zip(work.verts, places):
        vertex.co = Vector(place)
    for _step in range(HARNESS_SMOOTH_STEPS):
        bmesh.ops.smooth_vert(work, verts=[v for v in work.verts if not v.is_boundary], factor=0.5,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    work.to_mesh(part.data)
    work.free()


def _reweight_from_skin(part, skin: np.ndarray, skin_weights: np.ndarray, bones: list) -> None:
    """A layer whose points were smoothed away from the skin takes its weights again from the skin
    nearest each point (repair round 3: the vest poked through the lycra at the arms when they reached
    forward and up, because both kept the weights of the skin they had left)."""
    weights = _weights_from_nearest(_vertex_array(part), skin, skin_weights)
    for group in list(part.vertex_groups):
        part.vertex_groups.remove(group)
    groups = [part.vertex_groups.new(name=name) for name in bones]
    for vertex_index, row in enumerate(weights):
        for bone_index in np.flatnonzero(row > 0.0):
            groups[bone_index].add([vertex_index], float(row[bone_index]), "REPLACE")


def _weight_to_pelvis_and_spine(part, bottom_z: float, top_z: float) -> None:
    """The harness rides on the pelvis and the lowest spine bone, never the thighs: every vertex all
    pelvis at the band's lowest edge, half pelvis and half spine_01 at its highest."""
    for group in list(part.vertex_groups):
        part.vertex_groups.remove(group)
    pelvis = part.vertex_groups.new(name="pelvis")
    spine = part.vertex_groups.new(name="spine_01")
    for vertex in part.data.vertices:
        share = 0.5 * min(max((vertex.co.z - bottom_z) / (top_z - bottom_z), 0.0), 1.0)
        pelvis.add([vertex.index], 1.0 - share, "REPLACE")
        if share > 0.0:
            spine.add([vertex.index], share, "REPLACE")


def _keep_largest_pieces(work, count: int = 1) -> None:
    """Deletes every piece of the mesh but the `count` with the most faces (cuts can leave crumbs)."""
    work.faces.ensure_lookup_table()
    seen = set()
    pieces = []
    for start in work.faces:
        if start.index in seen:
            continue
        piece = []
        stack = [start]
        seen.add(start.index)
        while stack:
            face = stack.pop()
            piece.append(face)
            for edge in face.edges:
                for neighbour in edge.link_faces:
                    if neighbour.index not in seen:
                        seen.add(neighbour.index)
                        stack.append(neighbour)
        pieces.append(piece)
    pieces.sort(key=len, reverse=True)
    crumbs = [face for piece in pieces[count:] for face in piece]
    bmesh.ops.delete(work, geom=crumbs, context="FACES")
    bmesh.ops.delete(work, geom=[vertex for vertex in work.verts if not vertex.link_faces], context="VERTS")


def _apply(part, modifier) -> None:
    """Applies one modifier (it must be first in the stack) with `part` as the active object."""
    with bpy.context.temp_override(object=part, active_object=part, selected_objects=[part], selected_editable_objects=[part]):
        bpy.ops.object.modifier_apply(modifier=modifier.name)


def _decimate(part, target_triangles: int) -> None:
    count = _triangles(part)
    if count > target_triangles:
        decimate = part.modifiers.new("Decimate", "DECIMATE")
        decimate.decimate_type = "COLLAPSE"
        decimate.ratio = target_triangles / count
        decimate.use_collapse_triangulate = True
        _apply(part, decimate)


def _decimate_and_thicken(part, target_triangles: int, thickness_m: float, rim_material: int = 0) -> int:
    """Decimates the single surface to about `target_triangles` and, with a thickness, makes it a
    solid shell outward (with a rim at its edges). The armature modifier is put back last."""
    armatures = [(modifier.name, modifier.object) for modifier in part.modifiers if modifier.type == "ARMATURE"]
    for modifier in list(part.modifiers):
        part.modifiers.remove(modifier)
    _decimate(part, target_triangles)
    if thickness_m > 0.0:
        solidify = part.modifiers.new("Solidify", "SOLIDIFY")
        solidify.thickness = thickness_m
        solidify.offset = 1.0
        solidify.use_rim = True
        # Not "even thickness": it scales the offset up at sharp folds and pushed a spike 10 cm out of
        # the harness's back where the cut meets the buttocks.
        solidify.use_even_offset = False
        solidify.material_offset_rim = rim_material
        _apply(part, solidify)
    for name, target in armatures:
        armature = part.modifiers.new(name, "ARMATURE")
        armature.object = target
    part.data.shade_smooth()
    return _triangles(part)


def _read_weights(mesh_object, bones: list) -> np.ndarray:
    """Each vertex's weight per bone (rows summing to 1)."""
    column = {group.index: bones.index(group.name) for group in mesh_object.vertex_groups if group.name in bones}
    weights = np.zeros((len(mesh_object.data.vertices), len(bones)))
    for vertex in mesh_object.data.vertices:
        for element in vertex.groups:
            if element.group in column:
                weights[vertex.index, column[element.group]] = element.weight
    totals = np.maximum(weights.sum(axis=1), 1e-9)
    return weights / totals[:, None]


def _weights_from_nearest(points: np.ndarray, skin: np.ndarray, skin_weights: np.ndarray, nearest: int = 4) -> np.ndarray:
    """Each point's weights: the inverse-distance mix of the `nearest` skin vertices' weights, at most
    four bones a vertex."""
    weights = np.zeros((len(points), skin_weights.shape[1]))
    for start in range(0, len(points), 256):
        chunk = points[start:start + 256]
        distance = np.linalg.norm(chunk[:, None, :] - skin[None, :, :], axis=2)
        order = np.argsort(distance, axis=1)[:, :nearest]
        near = np.take_along_axis(distance, order, axis=1)
        share = 1.0 / np.maximum(near, 1e-4)
        share /= share.sum(axis=1)[:, None]
        weights[start:start + 256] = np.einsum("pk,pkb->pb", share, skin_weights[order])
    keep = np.argsort(weights, axis=1)[:, :-4]
    np.put_along_axis(weights, keep, 0.0, axis=1)
    return weights / weights.sum(axis=1)[:, None]


def _make_shoe(part, top: tuple, ankle: np.ndarray, ball: np.ndarray, skin: np.ndarray, skin_normals: np.ndarray,
               skin_weights: np.ndarray, bones: list) -> int:
    """Turns the foot's pushed-out skin into a neoprene shoe: closed, remeshed in SHOE_VOXEL_M cells (the
    toes become one round toe box), smoothed, the sole flattened, opened again at the top, decimated,
    the sole, the cuff and the seams cut in as bands of their own materials, and weighted from the
    nearest skin (so the toe bone still bends the toe box)."""
    for modifier in list(part.modifiers):
        part.modifiers.remove(modifier)
    for group in list(part.vertex_groups):
        part.vertex_groups.remove(group)
    work = bmesh.new()
    work.from_mesh(part.data)
    bmesh.ops.holes_fill(work, edges=[edge for edge in work.edges if edge.is_boundary], sides=0)
    work.to_mesh(part.data)
    work.free()
    remesh = part.modifiers.new("Remesh", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = SHOE_VOXEL_M
    remesh.use_smooth_shade = True
    _apply(part, remesh)
    smooth = part.modifiers.new("Smooth", "SMOOTH")
    smooth.factor = 0.5
    smooth.iterations = SHOE_SMOOTH_STEPS
    _apply(part, smooth)
    work = bmesh.new()
    work.from_mesh(part.data)
    # The sole: the skin's underside pressed flat (the arch filled, as a boot's sole is).
    lowest = min(vertex.co.z for vertex in work.verts)
    work.normal_update()
    for vertex in work.verts:
        if vertex.co.z < lowest + SHOE_FLAT_UNDER_M and vertex.normal.z < -0.5:
            vertex.co.z = lowest
    # Never nearer the skin than SHOE_MIN_CLEAR_M: each point checked against its nearest skin vertex.
    work.verts.ensure_lookup_table()
    places = np.array([vertex.co[:] for vertex in work.verts])
    for start in range(0, len(places), 256):
        chunk = places[start:start + 256]
        nearest = np.argmin(np.linalg.norm(chunk[:, None, :] - skin[None, :, :], axis=2), axis=1)
        out = np.einsum("pk,pk->p", chunk - skin[nearest], skin_normals[nearest])
        short = np.maximum(SHOE_MIN_CLEAR_M - out, 0.0)
        places[start:start + 256] = chunk + skin_normals[nearest] * short[:, None]
    for vertex, place in zip(work.verts, places):
        vertex.co = Vector(place)
    # A last light smoothing (the clearance can leave the toes' shapes), then the clearance once more.
    for _step in range(3):
        bmesh.ops.smooth_vert(work, verts=work.verts[:], factor=0.4, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    places = np.array([vertex.co[:] for vertex in work.verts])
    ball_along = (ball - ankle) @ np.array([ball[0] - ankle[0], ball[1] - ankle[1], 0.0]) / np.linalg.norm(ball[:2] - ankle[:2])
    level_along = np.array([ball[0] - ankle[0], ball[1] - ankle[1], 0.0]) / np.linalg.norm(ball[:2] - ankle[:2])
    for start in range(0, len(places), 256):
        chunk = places[start:start + 256]
        nearest = np.argmin(np.linalg.norm(chunk[:, None, :] - skin[None, :, :], axis=2), axis=1)
        out = np.einsum("pk,pk->p", chunk - skin[nearest], skin_normals[nearest])
        # The toes' top and front only (more under them would lower the sole and lift the instep's top).
        toes = ((skin[nearest] - ankle) @ level_along > ball_along - 0.005) & (skin_normals[nearest, 2] > -0.3)
        target = np.maximum(out, np.where(toes, SHOE_TOE_CLEAR_M, SHOE_MIN_CLEAR_M))
        # Over the instep (the top of the foot behind the toes), close to the skin, so the foot goes
        # under the strap (repair round 2: 6.7 cm, wanted 6.0 to 6.2).
        instep = (skin_normals[nearest, 2] > 0.4) & ((skin[nearest] - ankle) @ level_along < ball_along - 0.005)
        target = np.where(instep, np.minimum(target, SHOE_INSTEP_CLEAR_M), target)
        places[start:start + 256] = chunk + skin_normals[nearest] * (target - out)[:, None]
    for vertex, place in zip(work.verts, places):
        vertex.co = Vector(place)
    # Open again at the top: everything above the cuff's plane goes.
    point, down = top
    bmesh.ops.bisect_plane(work, geom=work.verts[:] + work.edges[:] + work.faces[:], dist=1e-6,
                           plane_co=Vector(point), plane_no=Vector(down), clear_inner=True)
    _keep_largest_pieces(work, 1)
    work.to_mesh(part.data)
    work.free()
    _decimate(part, TARGET_TRIANGLES[part.name])
    # The decimation can cut into the toes' tips: push every point back out to its clearance once more.
    count = len(part.data.vertices)
    places = np.zeros(count * 3)
    part.data.vertices.foreach_get("co", places)
    places = places.reshape(count, 3)
    for start in range(0, count, 256):
        chunk = places[start:start + 256]
        nearest = np.argmin(np.linalg.norm(chunk[:, None, :] - skin[None, :, :], axis=2), axis=1)
        out = np.einsum("pk,pk->p", chunk - skin[nearest], skin_normals[nearest])
        toes = ((skin[nearest] - ankle) @ level_along > ball_along - 0.005) & (skin_normals[nearest, 2] > -0.3)
        wanted = np.where(toes, SHOE_TOE_CLEAR_M, SHOE_MIN_CLEAR_M)
        places[start:start + 256] = chunk + skin_normals[nearest] * np.maximum(wanted - out, 0.0)[:, None]
    part.data.vertices.foreach_set("co", places.ravel())
    part.data.update()
    for name in ("kit_shoe_sole", "kit_shoe_cuff", "kit_shoe_seam"):
        part.data.materials.append(_material(name))
    work = bmesh.new()
    work.from_mesh(part.data)
    along = np.array([ball[0] - ankle[0], ball[1] - ankle[1], 0.0])
    along /= np.linalg.norm(along)
    across = np.array([along[1], -along[0], 0.0])
    seam_at = ball - along * SHOE_SEAM_BEHIND_BALL_M
    sole_top = lowest + SHOE_SOLE_M
    cuff_bottom = np.array(point) + np.array(down) * SHOE_CUFF_M
    everything = lambda: work.verts[:] + work.edges[:] + work.faces[:]  # noqa: E731
    cuts = [(np.array([0.0, 0.0, sole_top]), np.array([0.0, 0.0, 1.0])), (cuff_bottom, np.array(down))]
    for offset in (-0.5 * SHOE_SEAM_M, 0.5 * SHOE_SEAM_M):
        cuts.append((seam_at + along * offset, along))
        cuts.append((ankle + across * offset, across))
    for plane_point, plane_normal in cuts:
        bmesh.ops.bisect_plane(work, geom=everything(), dist=1e-6, plane_co=Vector(plane_point), plane_no=Vector(plane_normal))
    # The sole wraps up round the toe and the heel: two tilted planes rising SHOE_SOLE_WRAP_M over the
    # last SHOE_SOLE_WRAP_LENGTH_M of the shoe at each end.
    alongs = np.array([(np.array(vertex.co[:]) - ankle) @ along for vertex in work.verts])
    toe_end, heel_end = float(alongs.max()), float(alongs.min())
    wraps = []
    for end, outward in ((toe_end, 1.0), (heel_end, -1.0)):
        start_point = ankle + along * (end - outward * SHOE_SOLE_WRAP_LENGTH_M)
        start_point = np.array([start_point[0], start_point[1], sole_top])
        rise = np.array([0.0, 0.0, 1.0]) - along * outward * (SHOE_SOLE_WRAP_M / SHOE_SOLE_WRAP_LENGTH_M)
        rise /= np.linalg.norm(rise)
        wraps.append((start_point, rise, end, outward))
        beyond = [g for g in everything() if not isinstance(g, bmesh.types.BMFace)
                  and all(((np.array(v.co[:]) - ankle) @ along - (end - outward * SHOE_SOLE_WRAP_LENGTH_M)) * outward > -0.002
                          for v in (g.verts if isinstance(g, bmesh.types.BMEdge) else [g]))]
        beyond += [f for f in work.faces if all(((np.array(v.co[:]) - ankle) @ along - (end - outward * SHOE_SOLE_WRAP_LENGTH_M)) * outward > -0.002 for v in f.verts)]
        bmesh.ops.bisect_plane(work, geom=beyond, dist=1e-6, plane_co=Vector(start_point), plane_no=Vector(rise))

    def under_wrap(point: np.ndarray) -> bool:
        for start_point, rise, end, outward in wraps:
            if ((point - ankle) @ along - (end - outward * SHOE_SOLE_WRAP_LENGTH_M)) * outward > 0.0 and (point - start_point) @ rise < 0.0:
                return True
        return False

    for face in work.faces:
        centre = np.array(face.calc_center_median())
        if centre[2] < sole_top or under_wrap(centre):
            face.material_index = 1
        elif (centre - cuff_bottom) @ np.array(down) < 0.0:
            face.material_index = 2
        elif abs((centre - seam_at) @ along) < 0.5 * SHOE_SEAM_M and centre[2] > sole_top + 0.01:
            face.material_index = 3
        elif abs((centre - ankle) @ across) < 0.5 * SHOE_SEAM_M and (centre - ankle) @ along < -0.02:
            face.material_index = 3
        else:
            face.material_index = 0
    work.to_mesh(part.data)
    work.free()
    count = len(part.data.vertices)
    points = np.zeros(count * 3)
    part.data.vertices.foreach_get("co", points)
    weights = _weights_from_nearest(points.reshape(count, 3), skin, skin_weights)
    groups = [part.vertex_groups.new(name=name) for name in bones]
    for vertex_index, row in enumerate(weights):
        for bone_index in np.flatnonzero(row > 0.0):
            groups[bone_index].add([vertex_index], float(row[bone_index]), "REPLACE")
    armature = part.modifiers.new("Armature", "ARMATURE")
    armature.object = part.parent if part.parent is not None else bpy.data.objects.get("Sailor")
    part.data.shade_smooth()
    return _triangles(part)


def _lycra_number_uvs(lycra) -> None:
    """The lycra's UV for its shader: u across the body (0.5 in the middle, 1 m of the body = 1 unit),
    v half the height above the soles (metres; halved so every value stays between 0 and 1, which
    Godot's mesh compression keeps exact); its second UV's x: 0 on the front, 1 on the back (the
    number is drawn on the chest and on the back, Game/windsurfer/sailor_lycra.gdshader)."""
    mesh = lycra.data
    flat = mesh.uv_layers.new(name="UVMap")
    side = mesh.uv_layers.new(name="side")
    count = len(mesh.loops)
    corner_vertex = np.zeros(count, dtype=np.int64)
    mesh.loops.foreach_get("vertex_index", corner_vertex)
    points = np.zeros(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", points)
    points = points.reshape(-1, 3)[corner_vertex]
    centre_y = 0.5 * (points[:, 1].min() + points[:, 1].max())
    back = (points[:, 1] < centre_y).astype(float)
    # Blender's v runs up and glTF's down: the exporter writes 1 - v (as for the body's zones).
    flat.data.foreach_set("uv", np.column_stack([0.5 + points[:, 0], 1.0 - 0.5 * points[:, 2]]).astype(np.float64).ravel())
    side.data.foreach_set("uv", np.column_stack([back, np.full(count, 1.0)]).astype(np.float64).ravel())
    mesh.uv_layers.active_index = 0


def _harness_front_at(point: np.ndarray, coords: np.ndarray, band: np.ndarray) -> float:
    """The body's front (largest y) near the middle line at the hook's height."""
    near = band & (np.abs(coords[:, 0]) < 0.03)
    return float(coords[near, 1].max()) if near.any() else point[1] - 0.04


def _triangles(part) -> int:
    return sum(len(polygon.vertices) - 2 for polygon in part.data.polygons)


# --- Rigid parts ------------------------------------------------------------------------------------------


def _rigid_object(rig, name: str, work, bone: str, materials: list):
    """A mesh object from a bmesh, in world (armature) coordinates, parented to `bone`."""
    mesh = bpy.data.meshes.new(name)
    work.to_mesh(mesh)
    work.free()
    for material in materials:
        mesh.materials.append(_material(material))
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    part.parent = rig
    part.parent_type = "BONE"
    part.parent_bone = bone
    bpy.context.view_layer.update()
    part.matrix_world = Matrix.Identity(4)
    mesh.shade_smooth()
    return part


def _thicken_rigid(part, thickness_m: float, offset: float, inner_material: int = 0, rim_material: int = 0) -> int:
    solidify = part.modifiers.new("Solidify", "SOLIDIFY")
    solidify.thickness = thickness_m
    solidify.offset = offset
    solidify.use_rim = True
    solidify.use_even_offset = True
    solidify.material_offset = inner_material
    solidify.material_offset_rim = rim_material
    _apply(part, solidify)
    return _triangles(part)


def _periodic_edge(angle_deg: float, anchors: dict) -> float:
    """The helmet edge's height (Blender z) at this way round, from HELMET_EDGE and the face's heights
    in `anchors`, as a smooth curve through its points (mirrored on the left side)."""
    angle = abs(((angle_deg + 180.0) % 360.0) - 180.0)
    points = [(a, anchors[name] + above) for a, name, above in HELMET_EDGE]
    for index in range(len(points) - 1):
        a0, h0 = points[index]
        a1, h1 = points[index + 1]
        if a0 <= angle <= a1:
            t = (angle - a0) / (a1 - a0)
            t = t * t * (3.0 - 2.0 * t)
            return h0 + (h1 - h0) * t
    return points[-1][1]


def _box(work, centre: np.ndarray, axes: tuple, size: tuple, material: int) -> None:
    """A box at `centre` along three unit axes, of these sizes (metres)."""
    corners = []
    for dz in (-0.5, 0.5):
        for dy in (-0.5, 0.5):
            for dx in (-0.5, 0.5):
                place = centre + axes[0] * dx * size[0] + axes[1] * dy * size[1] + axes[2] * dz * size[2]
                corners.append(work.verts.new(tuple(place)))
    for indices in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        face = work.faces.new([corners[i] for i in indices])
        face.material_index = material


def _disc(work, centre: np.ndarray, normal: np.ndarray, radius: float, proud: float, material: int, sides: int = 16) -> None:
    """A flat round pad on a surface: a cylinder from `centre` out along `normal`, `proud` thick."""
    normal = normal / np.linalg.norm(normal)
    first = np.cross(normal, np.array([0.0, 0.0, 1.0]))
    if np.linalg.norm(first) < 1e-3:
        first = np.cross(normal, np.array([1.0, 0.0, 0.0]))
    first /= np.linalg.norm(first)
    second = np.cross(normal, first)
    rings = []
    for lift, shrink in ((-0.003, 1.0), (proud, 0.9)):
        ring = []
        for index in range(sides):
            angle = 2.0 * math.pi * index / sides
            place = centre + normal * lift + radius * shrink * (first * math.cos(angle) + second * math.sin(angle))
            ring.append(work.verts.new(tuple(place)))
        rings.append(ring)
    for index in range(sides):
        face = work.faces.new((rings[0][index], rings[0][(index + 1) % sides], rings[1][(index + 1) % sides], rings[1][index]))
        face.material_index = material
    cap = work.faces.new(rings[1])
    cap.material_index = material


def _helmet(rig, body, coords: np.ndarray, zones: np.ndarray, values: np.ndarray, eyes: np.ndarray, head_middle: np.ndarray) -> int:
    """A water-sports helmet: a shell HELMET_OFF_SKIN_M off the head's skin (cast from the head's
    middle and smoothed), from the brow over the ears to the nape (HELMET_EDGE), HELMET_SHELL_M thick
    with a liner inside and a trim on its edge; a short brim; ear pads; a chin strap with a buckle; a
    dial at the back. Materials: shell (the sailor's helmet colour), liner, trim, pads, strap, buckle."""
    head_faces = [polygon.vertices[:] for polygon in body.data.polygons
                  if all(zones[index] == ZONE_HEAD for index in polygon.vertices)]
    tree = BVHTree.FromPolygons([Vector(point) for point in coords], head_faces)
    skull = coords[(zones == ZONE_HEAD) & (values > 0.6)]
    centre = np.array([0.0, 0.5 * (skull[:, 1].min() + skull[:, 1].max()), head_middle[2] + 0.01])
    eye_top = eyes[:, 2].max()
    eye_middle = 0.5 * (eyes[:, 2].min() + eye_top)
    anchors = {"eye_top": eye_top, "eye_middle": eye_middle, "ear_top": eye_top + EAR_TOP_ABOVE_EYE_TOP_M}

    def skin_distance(direction: np.ndarray) -> float:
        start = centre + direction * 0.4
        hit = tree.ray_cast(Vector(start), Vector(-direction), 0.4)
        return 0.4 - hit[3] if hit[0] is not None else 0.09

    def direction_of(around_deg: float, up_rad: float) -> np.ndarray:
        around = math.radians(around_deg)
        return np.array([math.sin(around) * math.cos(up_rad), math.cos(around) * math.cos(up_rad), math.sin(up_rad)])

    # The grid: HELMET_AROUND columns, HELMET_ROWS rows from the edge up to near the crown.
    edge_up = []
    for column in range(HELMET_AROUND):
        around_deg = 360.0 * column / HELMET_AROUND
        height = _periodic_edge(around_deg, anchors) - centre[2]
        up = math.asin(max(-0.95, min(0.95, height / 0.1)))
        for _step in range(4):
            reach = skin_distance(direction_of(around_deg, up)) + HELMET_OFF_SKIN_M
            up = math.asin(max(-0.95, min(0.95, height / reach)))
        edge_up.append(up)
    crown_up = math.radians(82.0)
    skin = np.zeros((HELMET_ROWS + 1, HELMET_AROUND))
    directions = np.zeros((HELMET_ROWS + 1, HELMET_AROUND, 3))
    for row in range(HELMET_ROWS + 1):
        share = row / HELMET_ROWS
        for column in range(HELMET_AROUND):
            up = edge_up[column] + (crown_up - edge_up[column]) * math.sin(0.5 * math.pi * share)
            directions[row, column] = direction_of(360.0 * column / HELMET_AROUND, up)
            skin[row, column] = skin_distance(directions[row, column])
    reach = skin + HELMET_OFF_SKIN_M
    # Smoothed over the ears, the brow and the nape, never nearer the skin than the room for the liner.
    for _step in range(HELMET_SMOOTH_STEPS):
        padded = np.pad(reach, ((1, 1), (0, 0)), mode="edge")
        reach = (padded[:-2] + padded[2:] + np.roll(reach, 1, axis=1) + np.roll(reach, -1, axis=1) + 2.0 * reach) / 6.0
        reach = np.maximum(reach, skin + HELMET_MIN_ROOM_M + HELMET_SHELL_M)
    work = bmesh.new()
    grid = [[work.verts.new(tuple(centre + directions[row, column] * reach[row, column]))
             for column in range(HELMET_AROUND)] for row in range(HELMET_ROWS + 1)]
    crown = work.verts.new(tuple(centre + np.array([0.0, 0.0, 1.0]) * reach[-1].mean()))
    for row in range(HELMET_ROWS):
        for column in range(HELMET_AROUND):
            following = (column + 1) % HELMET_AROUND
            work.faces.new((grid[row][column], grid[row][following], grid[row + 1][following], grid[row + 1][column]))
    for column in range(HELMET_AROUND):
        work.faces.new((grid[-1][column], grid[-1][(column + 1) % HELMET_AROUND], crown))
    # The shell's faces outward (Solidify then thickens it inward).
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    work.normal_update()
    probe = work.faces[len(work.faces) // 2]
    if (np.array(probe.calc_center_median()) - centre) @ np.array(probe.normal) < 0.0:
        bmesh.ops.reverse_faces(work, faces=work.faces[:])
    part = _rigid_object(rig, "Kit_Helmet", work, "head",
                         ["kit_helmet", "kit_helmet_liner", "kit_helmet_trim", "kit_helmet_pad", "kit_strap", "kit_buckle",
                          "kit_helmet_stripe"])
    # The shell inward from its outer surface: its inner faces the liner (material 1), its edge the trim (2).
    _thicken_rigid(part, HELMET_SHELL_M, -1.0, inner_material=1, rim_material=2)
    work = bmesh.new()
    work.from_mesh(part.data)
    # The second tone: the shell's outer faces in its HELMET_BAND_ROWS lowest rows (material 6). A face's
    # row comes from its middle's direction: its height against the edge's at that way round.
    work.normal_update()
    edge_deg = np.degrees(np.array(edge_up))
    for face in work.faces:
        if face.material_index != 0:
            continue
        middle = np.array(face.calc_center_median()) - centre
        if np.array(face.normal) @ middle <= 0.0:
            continue
        direction = middle / np.linalg.norm(middle)
        around = (math.degrees(math.atan2(direction[0], direction[1])) % 360.0) / 360.0 * HELMET_AROUND
        low = int(math.floor(around)) % HELMET_AROUND
        blend = around - math.floor(around)
        edge_here = math.radians((1.0 - blend) * edge_deg[low] + blend * edge_deg[(low + 1) % HELMET_AROUND])
        straight = (math.asin(max(-1.0, min(1.0, direction[2]))) - edge_here) / (crown_up - edge_here)
        share = 2.0 / math.pi * math.asin(max(0.0, min(1.0, straight)))
        if share * HELMET_ROWS < HELMET_BAND_ROWS:
            face.material_index = 6
    edge_points = [centre + directions[0, column] * reach[0, column] for column in range(HELMET_AROUND)]
    if HELMET_PEAK_M > 0.0:
        _helmet_brim(work, edge_points, centre)
    ear_bottom = eye_middle - EAR_BOTTOM_BELOW_EYE_MIDDLE_M
    def shell_distance(direction: np.ndarray) -> float:
        """How far the shell's outer surface is from the head's middle this way, less HELMET_OFF_SKIN_M
        (so the ear piece lies on the shell, not on the skin under it): read from the grid."""
        around = (math.degrees(math.atan2(direction[0], direction[1])) % 360.0) / 360.0 * HELMET_AROUND
        low = int(math.floor(around)) % HELMET_AROUND
        blend = around - math.floor(around)
        edge_here = (1.0 - blend) * edge_up[low] + blend * edge_up[(low + 1) % HELMET_AROUND]
        straight = (math.asin(max(-1.0, min(1.0, direction[2]))) - edge_here) / (crown_up - edge_here)
        row = max(0.0, min(float(HELMET_ROWS), 2.0 / math.pi * math.asin(max(0.0, min(1.0, straight))) * HELMET_ROWS))
        r0 = int(math.floor(row))
        r1 = min(r0 + 1, HELMET_ROWS)
        rb = row - r0
        here = [(1.0 - blend) * reach[r, low] + blend * reach[r, (low + 1) % HELMET_AROUND] for r in (r0, r1)]
        return (1.0 - rb) * here[0] + rb * here[1] - HELMET_OFF_SKIN_M

    for sign in (-1.0, 1.0):
        _ear_pad(work, shell_distance, direction_of, centre, sign, anchors["ear_top"] + 0.004, ear_bottom + 0.004)
    for around_deg, up_deg, half_length, half_width in HELMET_VENTS:
        row = min(range(HELMET_ROWS + 1), key=lambda r: abs(math.asin(directions[r, 0, 2]) - math.radians(up_deg)))
        column = int(round(around_deg / 360.0 * HELMET_AROUND)) % HELMET_AROUND
        normal = direction_of(around_deg, math.radians(up_deg))
        place = centre + normal * reach[row, column]
        # A vent: a ring of the darker tone round a dark opening, so it reads as a hole with a lip.
        _vent(work, place, normal, half_length * VENT_RING_SCALE, half_width * VENT_RING_SCALE, material=6, lift=0.0012)
        _vent(work, place, normal, half_length, half_width, material=1, lift=0.0019)
    back = direction_of(180.0, math.asin(-0.03 / 0.1))
    back_reach = reach[3, HELMET_AROUND // 2]
    flat_faces = len(work.faces)
    _disc(work, centre + back * back_reach, back, DIAL_CRADLE_RADIUS_M, DIAL_CRADLE_PROUD_M, 6, sides=20)
    _disc(work, centre + back * (back_reach + DIAL_CRADLE_PROUD_M), back, DIAL_RADIUS_M, DIAL_PROUD_M, 5, sides=20)
    work.faces.ensure_lookup_table()
    dial_faces = set(work.faces[index] for index in range(flat_faces, len(work.faces)))
    _chin_strap(work, tree, coords, zones, centre, edge_points)
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    # Smooth shading everywhere but the dial and its cradle (flat, with sharp edges: the re-check saw a ball).
    for face in work.faces:
        face.smooth = face not in dial_faces
    work.normal_update()
    work.to_mesh(part.data)
    work.free()
    return _triangles(part)


def _ear_pad(work, skin_distance, direction_of, centre: np.ndarray, sign: float, top_z: float, bottom_z: float) -> None:
    """A soft ear pad over one ear (material 3): a rounded shield from just under the helmet's ear
    cut-out down past the ear lobe, EAR_PAD_OFF_SKIN_M off the skin (over the ear itself), smoothed,
    EAR_PAD_THICK_M thick with a rim."""
    columns, rows = 9, 7
    outer = []
    for row in range(rows):
        z = top_z + (bottom_z - top_z) * row / (rows - 1)
        line = []
        for column in range(columns):
            across = (column / (columns - 1)) * 2.0 - 1.0
            # Rounded at the bottom: the lower rows narrow like the bottom of a shield.
            lower = max(0.0, (row / (rows - 1) - 0.45) / 0.55)
            narrow = math.sqrt(max(0.0, 1.0 - lower * lower)) * 0.75 + 0.25
            around = sign * (EAR_AROUND_DEG + across * EAR_HALF_WIDTH_DEG * narrow)
            up = math.asin(max(-0.95, min(0.95, (z - centre[2]) / 0.095)))
            direction = direction_of(around, up)
            line.append((direction, skin_distance(direction)))
        outer.append(line)
    distances = np.array([[distance for _direction, distance in line] for line in outer])
    for _step in range(4):
        padded = np.pad(distances, 1, mode="edge")
        distances = np.maximum((padded[:-2, 1:-1] + padded[2:, 1:-1] + padded[1:-1, :-2] + padded[1:-1, 2:]) / 4.0, distances)
    layers = []
    for lift in (HELMET_OFF_SKIN_M + EAR_PIECE_LIFT_M + EAR_PIECE_THICK_M, HELMET_OFF_SKIN_M + EAR_PIECE_LIFT_M):
        layers.append([[work.verts.new(tuple(centre + outer[r][c][0] * (distances[r, c] + lift))) for c in range(columns)]
                       for r in range(rows)])
    for layer_index, layer in enumerate(layers):
        for r in range(rows - 1):
            for c in range(columns - 1):
                quad = (layer[r][c], layer[r][c + 1], layer[r + 1][c + 1], layer[r + 1][c])
                face = work.faces.new(quad if layer_index == 0 else quad[::-1])
                face.material_index = 3
    ring = [(0, c) for c in range(columns)] + [(r, columns - 1) for r in range(1, rows)] + \
        [(rows - 1, c) for c in range(columns - 2, -1, -1)] + [(r, 0) for r in range(rows - 2, 0, -1)]
    for index in range(len(ring)):
        (r0, c0), (r1, c1) = ring[index], ring[(index + 1) % len(ring)]
        face = work.faces.new((layers[0][r0][c0], layers[1][r0][c0], layers[1][r1][c1], layers[0][r1][c1]))
        face.material_index = 2
    # The hearing holes: a patch of nine over the ear canal.
    for r in (2, 3, 4):
        for c in (3, 4, 5):
            direction = outer[r][c][0]
            _vent(work, centre + direction * (distances[r, c] + HELMET_OFF_SKIN_M + EAR_PIECE_LIFT_M + EAR_PIECE_THICK_M), direction,
                  EAR_HOLE_HALF_M, EAR_HOLE_HALF_M, material=1, lift=0.0006)


def _vent(work, centre: np.ndarray, normal: np.ndarray, half_length: float, half_width: float, material: int = 1,
         lift: float = 0.0016) -> None:
    """A vent: a dark oval (the liner seen through the shell, material 1) lying on the shell, its long
    way along the meridian."""
    normal = normal / np.linalg.norm(normal)
    east = np.cross(np.array([0.0, 0.0, 1.0]), normal)
    east /= max(np.linalg.norm(east), 1e-6)
    north = np.cross(normal, east)
    sides = 12
    ring = []
    for index in range(sides):
        angle = 2.0 * math.pi * index / sides
        place = centre + normal * lift + north * half_length * math.cos(angle) + east * half_width * math.sin(angle)
        ring.append(work.verts.new(tuple(place)))
    face = work.faces.new(ring)
    face.material_index = material
    face.normal_update()
    if np.array(face.normal) @ normal < 0.0:
        face.normal_flip()


def _helmet_brim(work, edge_points: list, centre: np.ndarray) -> None:
    """A short peak along the front of the edge (within HELMET_PEAK_HALF_DEG of straight ahead), reaching
    HELMET_PEAK_M forward and a little down, narrowing to nothing at its ends, HELMET_PEAK_THICK_M thick."""
    columns = [column for column in range(HELMET_AROUND)
               if abs(((360.0 * column / HELMET_AROUND + 180.0) % 360.0) - 180.0) <= HELMET_PEAK_HALF_DEG]
    columns.sort(key=lambda column: ((360.0 * column / HELMET_AROUND + 180.0) % 360.0) - 180.0)
    rows = []
    for column in columns:
        angle = ((360.0 * column / HELMET_AROUND + 180.0) % 360.0) - 180.0
        reach = HELMET_PEAK_M * math.cos(math.radians(angle) * 90.0 / HELMET_PEAK_HALF_DEG) ** 0.7
        base = edge_points[column]
        outward = np.array([base[0] - centre[0], base[1] - centre[1], 0.0])
        outward /= np.linalg.norm(outward)
        tip = base + outward * reach + np.array([0.0, 0.0, -0.45 * reach])
        lift = np.array([0.0, 0.0, HELMET_PEAK_THICK_M])
        rows.append([work.verts.new(tuple(base + lift)), work.verts.new(tuple(tip + lift)),
                     work.verts.new(tuple(tip)), work.verts.new(tuple(base - 0.5 * lift))])
    for index in range(len(rows) - 1):
        a, b = rows[index], rows[index + 1]
        for corner in range(4):
            following = (corner + 1) % 4
            face = work.faces.new((a[corner], b[corner], b[following], a[following]))
            face.material_index = 0 if corner in (0, 2) else 2


def _chin_strap(work, tree, coords: np.ndarray, zones: np.ndarray, centre: np.ndarray, edge_points: list) -> None:
    """A strap from under one ear cover, down along the jaw, under the chin and up to the other, a
    little off the skin, with a buckle on the right side under the jaw."""
    right = edge_points[HELMET_AROUND // 4]
    left = edge_points[3 * HELMET_AROUND // 4]
    face_front = (zones == ZONE_HEAD) & (np.abs(coords[:, 0]) < 0.012) & (coords[:, 1] > centre[1] + 0.05)
    chin = coords[face_front][np.argmin(coords[face_front][:, 2])]
    middle = 0.5 * (left + right)
    under = np.array([0.0, chin[1] - 0.03, chin[2] - 0.006])
    across = (right - left) / np.linalg.norm(right - left)
    down = under - middle
    down -= across * (down @ across)
    depth = np.linalg.norm(down)
    down /= depth
    half_span = 0.5 * np.linalg.norm(right - left)
    plane_normal = np.cross(across, down)
    path = []
    steps = 24
    for index in range(steps + 1):
        angle = math.pi * index / steps
        guess = middle + across * half_span * math.cos(angle) + down * depth * math.sin(angle)
        inward = (middle - guess) / max(np.linalg.norm(middle - guess), 1e-6)
        start = guess - inward * 0.05
        hit = tree.ray_cast(Vector(start), Vector(inward), 0.2)
        point = np.array(hit[0]) - inward * STRAP_OFF_SKIN_M if hit[0] is not None else guess
        if index in (0, steps):
            point = right if index == 0 else left
        path.append(point)
    sections = []
    for index, point in enumerate(path):
        ahead = path[min(index + 1, steps)] - path[max(index - 1, 0)]
        ahead /= np.linalg.norm(ahead)
        side = plane_normal - ahead * (plane_normal @ ahead)
        side /= np.linalg.norm(side)
        out = np.cross(ahead, side)
        if out @ (point - middle) < 0.0:
            out = -out
        half = 0.5 * STRAP_WIDTH_M
        sections.append([work.verts.new(tuple(point + side * half)), work.verts.new(tuple(point - side * half)),
                         work.verts.new(tuple(point - side * half + out * STRAP_THICK_M)),
                         work.verts.new(tuple(point + side * half + out * STRAP_THICK_M))])
    for index in range(steps):
        a, b = sections[index], sections[index + 1]
        for corner in range(4):
            following = (corner + 1) % 4
            face = work.faces.new((a[corner], a[following], b[following], b[corner]))
            face.material_index = 4
    buckle_at = path[steps // 4]
    ahead = path[steps // 4 + 1] - path[steps // 4 - 1]
    ahead /= np.linalg.norm(ahead)
    out = buckle_at - middle
    out -= ahead * (out @ ahead)
    out /= np.linalg.norm(out)
    side = np.cross(out, ahead)
    _box(work, buckle_at + out * 0.5 * BUCKLE_SIZE_M[2], (ahead, side, out), BUCKLE_SIZE_M, 5)


def _glasses(rig, coords: np.ndarray, zones: np.ndarray, eyes: np.ndarray, head_middle: np.ndarray) -> int:
    """Wraparound sports glasses (repair round 1): two lenses (material 0, with a UV whose v runs from
    the lens's top 0 to its bottom 1 for the shader's gradient), a frame along their tops with the bridge
    over the nose, and two temples back along the head (material 1). Shown only when the sailor wears
    them (the kit's shader, glasses_worn)."""
    right_eye = eyes[eyes[:, 0] > 0.0].mean(axis=0)
    left_eye = eyes[eyes[:, 0] < 0.0].mean(axis=0)
    eye_z = 0.5 * (right_eye[2] + left_eye[2])
    half_apart = 0.5 * (right_eye[0] - left_eye[0])
    front_y = eyes[:, 1].max() + GLASSES_OFF_EYES_M
    axis_y = front_y - GLASSES_WRAP_RADIUS_M

    def wrapped(u: float, v: float, lift: float = 0.0) -> np.ndarray:
        angle = u / GLASSES_WRAP_RADIUS_M
        reach = GLASSES_WRAP_RADIUS_M + lift
        return np.array([reach * math.sin(angle), axis_y + reach * math.cos(angle), eye_z + v])

    def outline(sign: float) -> list:
        """The right (sign +1) or left lens's edge as (u, v), from its outer side round over the top."""
        points = []
        steps = 28
        centre_u = sign * (half_apart + 0.002)
        for index in range(steps):
            angle = 2.0 * math.pi * index / steps
            c, s_ = math.cos(angle), math.sin(angle)
            u = LENS_HALF_WIDTH_M * math.copysign(abs(c) ** (2.0 / LENS_SQUARENESS), c)
            half_height = LENS_HALF_HEIGHT_TOP_M if s_ > 0.0 else LENS_HALF_HEIGHT_BOTTOM_M
            v = half_height * math.copysign(abs(s_) ** (2.0 / LENS_SQUARENESS), s_)
            # The nose's cut: the inner lower corner raised; the outer lower corner tapers up to the temple.
            inward = max(0.0, (-u / LENS_HALF_WIDTH_M - 0.15) / 0.85)
            outward = max(0.0, (u / LENS_HALF_WIDTH_M - 0.2) / 0.8)
            v = max(v, -LENS_HALF_HEIGHT_BOTTOM_M + LENS_NOSE_CUT_M * inward + LENS_OUTER_TAPER_M * outward * outward)
            points.append((centre_u + sign * u + sign * 0.004, v))
        return points

    # Repair round 3 (the lead: "a sports wrap has one continuous curved lens, thick arms, no thin wire
    # bridge"): one shield across both eyes, wrapped round the face, a notch for the nose, its lower
    # edge tapering up toward the temples; a frame along its whole top; thick temples.
    outer_u = half_apart + 0.006 + LENS_HALF_WIDTH_M
    columns, rows = 20, 3
    us = np.linspace(-outer_u, outer_u, columns + 1)

    def top_v(u: float) -> float:
        return LENS_HALF_HEIGHT_TOP_M * (1.0 - 0.18 * (u / outer_u) ** 2)

    def bottom_v(u: float) -> float:
        notch = LENS_NOSE_CUT_M * 1.15 * math.exp(-(u / 0.011) ** 2)
        taper = 0.010 * (abs(u) / outer_u) ** 4
        return -LENS_HALF_HEIGHT_BOTTOM_M + notch + taper

    top = max(top_v(u) for u in us)
    bottom = min(bottom_v(u) for u in us)
    work = bmesh.new()
    uv_layer = work.loops.layers.uv.new("UVMap")
    # One sheet, drawn from both sides (its own copy of the vertices per side).
    for lift in (0.0,):
        for wound in (False, True):
            grid = [[work.verts.new(tuple(wrapped(u, bottom_v(u) + (top_v(u) - bottom_v(u)) * r / rows, lift)))
                     for u in us] for r in range(rows + 1)]
            for r in range(rows):
                for c in range(columns):
                    corners = [grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]]
                    face = work.faces.new(corners[::-1] if wound else corners)
                    face.material_index = 0
                    for loop in face.loops:
                        loop[uv_layer].uv = (0.5, (top - (loop.vert.co.z - eye_z)) / (top - bottom))
    # The frame along the shield's whole top, from one temple to the other.
    _swept_bar(work, [wrapped(u, top_v(u) + 0.5 * FRAME_HEIGHT_M, 0.0) for u in us], FRAME_HEIGHT_M, FRAME_DEPTH_M, 1)
    # The temples: from each lens's outer top corner out to the head's side and back to the ear.
    level = (zones == ZONE_HEAD) & (np.abs(coords[:, 2] - (eye_z + 0.008)) < 0.012) & \
        (coords[:, 1] > head_middle[1] - 0.01) & (coords[:, 1] < front_y - 0.02)
    side_x = np.abs(coords[level, 0]).max() + TEMPLE_OFF_SKIN_M + 0.5 * TEMPLE_THICK_M
    temple_ends = []
    for sign in (1.0, -1.0):
        hinge = wrapped(sign * outer_u, top_v(outer_u) - 0.004, 0.0)
        path = [hinge, np.array([sign * side_x, hinge[1] - 0.012, hinge[2]]),
                np.array([sign * side_x, head_middle[1] - 0.012, hinge[2] - 0.004]),
                np.array([sign * (side_x - 0.004), head_middle[1] - 0.03, hinge[2] - 0.014])]
        _swept_bar(work, path, TEMPLE_HEIGHT_M, TEMPLE_THICK_M, 1)
        temple_ends.append(path[-1])
    # The leash: from each temple's end down behind the ear to the back of the neck, below the helmet.
    neck_level = eye_z - 0.095
    neck = (zones == ZONE_HEAD) & (np.abs(coords[:, 2] - neck_level) < 0.01) & (np.abs(coords[:, 0]) < 0.02)
    neck_back_y = float(coords[neck, 1].min()) - 0.006 if neck.any() else head_middle[1] - 0.06
    for end in temple_ends:
        sign = 1.0 if end[0] > 0.0 else -1.0
        behind_ear = np.array([sign * (abs(end[0]) - 0.004), head_middle[1] - 0.075, eye_z - 0.055])
        lower = np.array([sign * 0.045, neck_back_y + 0.012, neck_level + 0.008])
        middle = np.array([0.0, neck_back_y, neck_level])
        _swept_bar(work, [end, behind_ear, lower, middle], LEASH_THICK_M, LEASH_THICK_M, 1)
    bmesh.ops.recalc_face_normals(work, faces=[face for face in work.faces if face.material_index == 1])
    part = _rigid_object(rig, "Kit_Glasses", work, "head", ["kit_glasses_lens", "kit_glasses_frame"])
    return _triangles(part)


def _swept_bar(work, path: list, height: float, depth: float, material: int) -> None:
    """A bar of rectangular section (`height` up, `depth` across the path, level) along a path of points,
    with closed ends."""
    rings = []
    for index, point in enumerate(path):
        ahead = path[min(index + 1, len(path) - 1)] - path[max(index - 1, 0)]
        ahead = ahead / max(np.linalg.norm(ahead), 1e-9)
        side = np.cross(ahead, np.array([0.0, 0.0, 1.0]))
        side = side / max(np.linalg.norm(side), 1e-9)
        up = np.cross(side, ahead)
        corners = [(-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)]
        rings.append([work.verts.new(tuple(point + side * a * depth + up * b * height)) for a, b in corners])
    for index in range(len(rings) - 1):
        for corner in range(4):
            following = (corner + 1) % 4
            face = work.faces.new((rings[index][corner], rings[index][following], rings[index + 1][following], rings[index + 1][corner]))
            face.material_index = material
    for cap in (rings[0][::-1], rings[-1]):
        face = work.faces.new(cap)
        face.material_index = material


def _curved_slab(work, front_y: float, thick: float, length: float, height: float, middle_z: float, material: int) -> None:
    """A plate curved round the belly (an arc of BAR_RADIUS_M round a point behind it), its back face
    at `front_y - thick` in the middle, `thick` thick, `length` long, `height` high round `middle_z`."""
    columns = 12
    grid = []
    for row_z in (middle_z - 0.5 * height, middle_z + 0.5 * height):
        for depth in (front_y - thick, front_y):
            line = []
            for index in range(columns + 1):
                angle = (index / columns - 0.5) * length / BAR_RADIUS_M
                line.append(work.verts.new((BAR_RADIUS_M * math.sin(angle), depth - BAR_RADIUS_M * (1.0 - math.cos(angle)), row_z)))
            grid.append(line)
    bottom_back, bottom_front, top_back, top_front = grid
    faces = []
    for index in range(columns):
        faces.append(work.faces.new((top_front[index], top_front[index + 1], top_back[index + 1], top_back[index])))
        faces.append(work.faces.new((bottom_back[index], bottom_back[index + 1], bottom_front[index + 1], bottom_front[index])))
        faces.append(work.faces.new((bottom_front[index], bottom_front[index + 1], top_front[index + 1], top_front[index])))
        faces.append(work.faces.new((top_back[index], top_back[index + 1], bottom_back[index + 1], bottom_back[index])))
    for end in (0, columns):
        faces.append(work.faces.new((bottom_back[end], bottom_front[end], top_front[end], top_back[end])))
    for face in faces:
        face.material_index = material


def _hook(rig, mouth: np.ndarray, skin_front_y: float) -> tuple:
    """The spreader bar on its pad (both curved round the belly where the harness is open) and the
    hook: flat steel HOOK_PLATE_WIDTH_M wide, HOOK_PLATE_THICK_M thick, bent in a J from the plate's foot
    forward, under the mouth and up to its tip. The mouth (the inside bottom, where a harness line
    rests) is MOUTH_AHEAD_OF_SKIN_M in front of the skin at the game's hook height, as in wave 2.
    Returns (triangles, the hook's numbers for the bone list)."""
    real_mouth = np.array([mouth[0], skin_front_y + MOUTH_AHEAD_OF_SKIN_M, mouth[2]])
    pad_front_y = skin_front_y + LYCRA_OVER_SUIT_M + 0.001 + PADDED_BAR_THICK_M
    metal_front_y = pad_front_y + METAL_BAR_SIZE_M[2]
    bar_front_y = metal_front_y + HOOK_PLATE_SIZE_M[2]
    work = bmesh.new()
    # The padded bar (material 2), and on its front the hook's steel plate (material 0).
    _curved_slab(work, pad_front_y, PADDED_BAR_THICK_M, PAD_LENGTH_M, PAD_HEIGHT_M, mouth[2] + 0.012, 2)
    _curved_slab(work, metal_front_y, METAL_BAR_SIZE_M[2], METAL_BAR_SIZE_M[0], METAL_BAR_SIZE_M[1], mouth[2] + 0.014, 0)
    _curved_slab(work, bar_front_y, HOOK_PLATE_SIZE_M[2], HOOK_PLATE_SIZE_M[0], HOOK_PLATE_SIZE_M[1], mouth[2] + 0.014, 1)
    # The J: its inside is a half circle under the mouth from the bar's face to the front leg, whose
    # inside is as far in front of the mouth as the bar's face is behind it.
    inner_radius = real_mouth[1] - bar_front_y
    centre_line_radius = inner_radius + 0.5 * HOOK_PLATE_THICK_M
    u_centre = np.array([0.0, real_mouth[1], real_mouth[2] + inner_radius])
    path = [u_centre + np.array([0.0, -centre_line_radius - 0.004, -0.004])]
    for step in range(0, 17):
        angle = math.pi * step / 16.0  # from behind the mouth, under it, to in front of it
        path.append(u_centre + np.array([0.0, -centre_line_radius * math.cos(angle), -centre_line_radius * math.sin(angle)]))
    tip_z = real_mouth[2] + HOOK_TIP_ABOVE_MOUTH_M
    for share in (0.5, 1.0):
        path.append(np.array([0.0, u_centre[1] + centre_line_radius, u_centre[2] + (tip_z - u_centre[2]) * share]))
    # The section: a rounded rectangle HOOK_PLATE_WIDTH_M across (x) by HOOK_PLATE_THICK_M (radial), with points in
    # the middle of each long side so the inside face has a vertex on the middle line.
    half_w, half_t = 0.5 * HOOK_PLATE_WIDTH_M, 0.5 * HOOK_PLATE_THICK_M
    corner = 0.3 * half_t
    section = [(0.0, -half_t), (half_w - corner, -half_t), (half_w, -half_t + corner), (half_w, half_t - corner),
               (half_w - corner, half_t), (0.0, half_t), (-half_w + corner, half_t), (-half_w, half_t - corner),
               (-half_w, -half_t + corner), (-half_w + corner, -half_t)]
    rings = []
    for index, point in enumerate(path):
        ahead = path[min(index + 1, len(path) - 1)] - path[max(index - 1, 0)]
        ahead = ahead / np.linalg.norm(ahead)
        across = np.array([1.0, 0.0, 0.0])
        radial = np.cross(across, ahead)
        if (u_centre - point) @ radial < 0.0:
            radial = -radial
        # radial points toward the inside of the bend: -half_t is the inside face.
        rings.append([work.verts.new(tuple(point + across * x - radial * r)) for x, r in section])
    sides = len(section)
    for ring_index in range(len(rings) - 1):
        for side in range(sides):
            face = work.faces.new((rings[ring_index][side], rings[ring_index][(side + 1) % sides],
                                   rings[ring_index + 1][(side + 1) % sides], rings[ring_index + 1][side]))
            face.material_index = 1
    for cap in (rings[0], rings[-1][::-1]):
        face = work.faces.new(cap)
        face.material_index = 1
    work.normal_update()
    bmesh.ops.recalc_face_normals(work, faces=work.faces[:])
    part = _rigid_object(rig, "Kit_Hook", work, "pelvis", ["kit_bar", "kit_hook", "kit_bar_pad"])

    def godot(point: np.ndarray) -> list:
        return [round(float(point[0]), 5), round(float(point[2]), 5), round(float(-point[1]), 5)]

    hook = {
        "bone": "pelvis",
        "mouth": godot(real_mouth),
        "figure_skeleton_hook": godot(mouth),
        "mouth_ahead_of_figure_skeleton_m": round(float(real_mouth[1] - mouth[1]), 4),
        "about": "mouth: the inside bottom of the hook, where a harness line rests, in model space (Godot axes). "
                 "figure_skeleton_hook: FigureSkeleton's hook point (HOOK_FORWARD_M in front of the middle of the "
                 "hip joints, HOOK_UP_M above it), which lies inside the belly of this body, so the hook's mouth is "
                 "built as near it as the harness and the spreader bar allow: at its height, "
                 "mouth_ahead_of_figure_skeleton_m further forward. The hook opens upward; its tip is "
                 "tip_above_mouth_m higher.",
        "tip_above_mouth_m": HOOK_TIP_ABOVE_MOUTH_M,
        "mouth_width_m": round(float(2.0 * inner_radius), 4),
    }
    return _triangles(part), hook


def _material(name: str):
    material = bpy.data.materials.get(name)
    if material is not None:
        return material
    colour, roughness, metallic = MATERIALS[name]
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*colour, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    material.diffuse_color = (*colour, 1.0)
    return material
