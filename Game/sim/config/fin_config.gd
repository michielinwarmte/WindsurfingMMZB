class_name FinConfig
extends Resource
## The fin: an underwater wing under the tail (PHYSICS_SPEC.md section 4).
## Real 38 cm freeride fin. Change values in the .tres file.

@export_group("Geometry")
## Projected area of the fin.
@export var area_m2: float = 0.0365
## Depth of the fin from the hull bottom to the tip.
@export var span_m: float = 0.38
## Where the fin root sits on the hull bottom, in the body frame (x starboard, y up, z aft).
## Its z is where the fin's force acts fore and aft (there is no sweep in the model). The
## default (fin_default.tres) puts it 0.18 m from the tail of the 2.28 m board (z 0.96): Max's
## Patrik 115 has its fin box screws at 0.12 and 0.235 m from the tail, and a swept 39 cm
## slalom fin's quarter chord at 40 % of the span is about 0.15 to 0.22 m from the tail (an
## estimate: the chord and the sweep are not measured; PH16 step 17).
@export var root_local: Vector3 = Vector3(0.0, -0.06, 0.90)
## The fin's force acts this fraction of the span below the root.
@export var cop_span_fraction: float = 0.4
## The hull acts as an end plate for the fin, which raises the effective aspect ratio: 2 would be a
## perfect mirror (a keel under a big hull). Under a board's tail the one tank test of fins measured
## 21 to 44 % less lift per degree than the mirror gives (Sutherland 1993, figure 8.13), CFD with a
## perfect mirror 11 % less (Cardoso de Brito 2021, Appendix B): 1.0, the fin's own aspect ratio, is
## nearer both (0.073 per degree against the mirror's 0.0875). Taken together with cd_plate_post_stall
## on 13 December 2026 (Max, proposal F2: the two cancel in the board's speed);
## Documentation/reports/science/fin.md sections 4, 5 and 9. The fin files store it themselves.
@export var end_plate_factor: float = 1.0

@export_group("Planform: the chord along the span")
## The chord narrows from the root to the tip and the tip is rounded, as in the 3-D model
## (tools/blender/build_rig_models.py, fin_chord): c(s) = c_root + (c_tip - c_root) * s^1.1
## at a span fraction s (0 = root, 1 = tip), times sqrt(1 - a^2) beyond tip_round_start.
## The root chord follows from the size (root_chord_m()), so the planform's area is area_m2.
## The tip's chord as a share of the root's.
@export var tip_chord_ratio: float = 0.37
## The power of s in the chord law.
@export var chord_taper_exponent: float = 1.1
## The span fraction where the tip's rounding starts.
@export var tip_round_start: float = 0.82
## Thickness of the section (NACA 00xx) as a share of the chord. The bend does not need it:
## for a constant ratio it is part of the stiffness scale (section 4, "The fin bends"). It is
## here so the physics and the 3-D model describe the same fin.
@export var thickness_ratio: float = 0.10

@export_group("Bending (U2)")
## The fin bends under its load, most at the tip, and its force tilts up toward the deck
## (section 4, "The fin bends"). Off: the stiff plate of before U2, exactly.
@export var bends: bool = true
## The flex test that sets the fin's stiffness: this load, hung at flex_test_position, moves
## the load point by flex_test_deflection_m. The default is a measured test: a 37 cm carbon
## slalom fin, 100 N at 80 % of the span, 20 mm (Nascimento 2017, IST Lisbon; section 14, U2).
@export var flex_test_load_n: float = 100.0
## Where the test load hangs, as a span fraction (1.0 = the tip).
@export var flex_test_position: float = 0.8
## How far the load point moved in the test.
@export var flex_test_deflection_m: float = 0.020
## The size of the fin the test was done on, drawn with this planform: the measured fin itself, the 37 cm F-Hot
## slalom fin of 300 cm2 ("Span^2 / Surface Area = 37^2 / 300 = 4.56", Sutherland et al., Fluid-structure
## interaction analyses of a composite windsurf fin; root chord 10 cm, tip 2.3 cm, Saldanha 2019). A fin of another
## size (change span_m and area_m2, not these) is made of the same material: the same stiffness scale.
## Until 4 December 2026 this was the game's own 38 cm fin of 365 cm2 standing in for the test fin: the measured
## flex was then that of a fin a fifth wider, and a race fin of the test fin's own size (311 cm2 at 38 cm, every
## brand's fin) came out about half as stiff as the measurement: 146 mm of bend at the tip and 347 N up on Max's 20 kt
## gear, the board nose-down (Documentation/reports/tail_fix/PROGRESS.md, phase 2; PHYSICS_SPEC.md section 4).
@export var flex_test_span_m: float = 0.37
@export var flex_test_area_m2: float = 0.0300
## How much stiffer than the test fin this fin is: the stiffness scale from the flex test times
## this (2 = half the bend under the same load). 1 = the measured fin (the F-Hot 37 cm, which
## its FEA bends 61 mm at the tip at 20 kn and 4 degrees, Cardoso de Brito 2021). Max cannot
## measure his fin (5 November 2026); the Settings > Sailing slider "Fin stiffness" sets this so
## he can find the fin that feels like his.
@export var stiffness_factor: float = 1.0
## The linear beam holds to about this slope; beyond it a real fin has long spun out. The
## slope of every part of the fin is capped here.
@export var max_bend_deg: float = 35.0

@export_group("Lift coefficient curve")
## End of the linear part of the lift curve.
@export var stall_linear_end_deg: float = 8.0
## Angle of maximum lift.
@export var stall_peak_deg: float = 12.0
## Extra lift gained between the linear end and the peak.
@export var stall_bump_cl: float = 0.15
## End of the stall drop; lift there is post_stall_fraction times the peak.
@export var stall_drop_end_deg: float = 16.0
@export var post_stall_fraction: float = 0.7
## From this angle the fin acts as a flat plate.
@export var deep_stall_deg: float = 25.0
@export var deep_stall_cl: float = 0.4
## The plate never gives less sideways force than this coefficient.
@export var min_cl: float = 0.1

@export_group("Drag coefficient")
## Profile drag of the section (NACA 0012 at Reynolds numbers of about one million).
@export var cd_profile: float = 0.008
## Span efficiency of the induced drag term.
@export var oswald_e: float = 0.9
## Small drag increase with lift from the thickening boundary layer.
@export var cd_viscous_factor: float = 0.5
## Drag coefficient of the fin as a flat plate square to the flow (applied as cd_plate * sin^2 of the slip).
@export var cd_plate: float = 1.2
## The plate drag only past the stall, faded in over cd_plate_blend_deg from stall_peak_deg: a stalled,
## separated fin pushes like a plate; an attached one does not (the physics realism audit, 7 November
## 2026; Viterna and Corrigan 1982, Hoerner). Upwind it takes a third off the fin's drag (+3 % speed),
## but the controller and the AI were tuned on the old drag: with it on alone, the lake suite's Shift-carve
## tacks at 18 and 24 kt fell five times and the skipper's 12 kt race and the fleet's starts got slower.
## On since 13 December 2026, together with end_plate_factor 1.0 (Max, proposal F2): the pair keeps the
## nine reaches within 0.2 kn of before and the fin's drag within 3 N (fin.md sections 5 and 9); never
## this switch alone, which makes the fin better than any measured one.
@export var cd_plate_post_stall: bool = true
@export var cd_plate_blend_deg: float = 6.0

@export_group("Strip loads: the fin answers the forces on it (E01.S22)")
## Max, 3 December 2026: "the fin needs to react to the forces actually on it, not only by speed".
## On: each of the fin's pieces (FinModel.BEND_STRIPS) meets the water with its own flow (the board's
## speed, roll, pitch and heave at that piece, less the water's own motion at its depth) and at its own
## angle (its bend's tilt, its twist, the board's rail), and pushes square to itself; the bend follows
## those loads. A straight stiff fin in steady flow carries exactly what the whole-fin model carries.
## Off: the whole-fin model (one slip at the centre of pressure, the load spread in a fixed elliptic
## shape, the bend never changing the flow), exactly as before.
@export var strip_loads: bool = false
## The blade's rake: how far its quarter-chord line leans back from straight down (deg). The pieces
## sit further aft with depth (the centre of pressure's fore-aft place kept at cop_span_fraction), and a
## raked blade that bends turns its sections to a smaller angle to the flow, most at the tip (wash-out:
## the swept-wing result, the streamwise twist is the bend's slope times sin(rake)). ESTIMATE: 0 = no
## rake, the straight beam of before; slalom fins are raked, the value is to be measured from outlines.
@export var strip_rake_deg: float = 0.0
## The share of that geometric wash-out the blade takes (1 = all of it). The material's own twist, on
## which the sources disagree (PHYSICS_SPEC.md section 14, "U2"), is left out.
@export var strip_bend_twist_share: float = 1.0

@export_group("Ventilation: the spin-out (PH6, E01.S03)")
## Air drawn down the fin's low-pressure side from the surface: the fin lets go suddenly and comes
## back only when it is nearly unloaded (PHYSICS_SPEC.md section 4, "Ventilation"; the model and its
## sources: Documentation/reports/research/ph6_ventilation_ph15_wind_shadow.md). Off: the fin of
## before, exactly. Off by default for now (27 November 2026, Max: "add in the ventilation spin out
## for reference"): the fin chart's reference runs switch it on; Michiel to review before it is.
@export var ventilates: bool = false
## The slip where it starts, above the stall's peak (stall_peak_deg + this: 15 deg by default). The
## sources give 13 to 26 deg for surface-piercing struts, at or past the stall (Breslin and Skalak
## 1959; Kiceniuk 1954; Young et al. 2023; Ferreira et al. 2026).
@export var vent_inception_over_stall_deg: float = 3.0
## With the tail loose (the root out of the water) it starts this much earlier: a disturbance
## lowered inception from 22 to 19 deg (Breslin).
@export var vent_rough_drop_deg: float = 3.0
## The air path: the fin can draw air only with the tail loose or the root less than this deep below
## the surface. UNSOURCED (nothing was found on how deep a root must sit to be sealed): an estimate
## to play-test; 0.05 m means a planing board, its tail at the surface, always has a path.
@export var vent_path_depth_m: float = 0.05
## The lift a ventilated fin keeps, as a share of the wetted fin's at the same slip: 0.2 to 0.33
## from a ventilated flat plate's theory (Johnson), 0.6 from Young et al.'s 40 % drop; 0.4 between.
@export var vent_lift_ratio: float = 0.4
## How fast the air spreads down the fin, in chord lengths travelled (the time constant is this times
## the mean chord over the flow speed): 3.5 (from the leading edge) to 7 (from the trailing edge),
## Ferreira et al. 2026; 5 between.
@export var vent_inception_chords: float = 5.0
## How fast it washes out, the same way. UNSOURCED (no washout time was found): an estimate.
@export var vent_washout_chords: float = 7.0
## It washes out once the wetted fin's lift coefficient times the submergence Froude number squared
## falls below this (Breslin's line, Cs Fh^2 = 5; Fh = U / sqrt(g h), h the immersed span). At
## planing speed that is a fin nearly unloaded: about 2 deg of slip at 10 m/s, 8.5 deg at 5.
@export var vent_washout_cl_fn2: float = 5.0

@export_group("Limits")
## Below this flow speed the fin forces are zero (they would be below 0.01 N anyway).
@export var min_speed_ms: float = 0.05


## Geometric aspect ratio: span squared over area.
func aspect_ratio() -> float:
	return span_m * span_m / area_m2


## Aspect ratio used in the lift slope and the induced drag, including the hull end plate.
func effective_aspect_ratio() -> float:
	return aspect_ratio() * end_plate_factor


## Centre of pressure in the body frame.
func cop_local() -> Vector3:
	return root_local + Vector3(0.0, -cop_span_fraction * span_m, 0.0)


## The chord at span fraction s (0 = root, 1 = tip) as a share of the root chord.
func chord_shape(s: float) -> float:
	var shape: float = 1.0 + (tip_chord_ratio - 1.0) * pow(s, chord_taper_exponent)
	if s > tip_round_start and tip_round_start < 1.0:
		var a: float = (s - tip_round_start) / (1.0 - tip_round_start)
		shape *= sqrt(maxf(0.0, 1.0 - a * a))
	return shape


## The mean chord over the root chord: the chord law's average along the span (0.685 for the
## default law), by the midpoint rule over 200 strips.
func mean_to_root_chord() -> float:
	var strips: int = 200
	var total: float = 0.0
	for i: int in strips:
		total += chord_shape((i + 0.5) / strips)
	return total / strips


## The root chord of a fin of this span and area with this planform: area = mean chord * span.
func root_chord_for_m(fin_span_m: float, fin_area_m2: float) -> float:
	return fin_area_m2 / (mean_to_root_chord() * fin_span_m)


## The root chord of this fin (0.140 m for the default 38 cm fin).
func root_chord_m() -> float:
	return root_chord_for_m(span_m, area_m2)
