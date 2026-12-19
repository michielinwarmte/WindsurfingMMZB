class_name RigVisuals
extends Node3D
## What the board and the rig look like: the board, the fin, the mast, the sail and the boom.
## It only draws: the windsurfer node tells it where the simulation holds the mast and the
## boom (pose_sailing), what the sail's cloth is doing (shape_sail) or how far a fall has got
## (pose_fallen). Everything is in the board's own axes (x starboard, y up, z aft; the bow is
## -z). Nothing here feeds back into the physics (CLAUDE.md, rule 2).
##
## The parts are 3D models built in Blender by tools/blender/build_rig_models.py from the
## numbers in Game/config/ (run it again after changing a size there). One .glb per part in
## res://assets/models/, each with its origin where it is fixed:
## - board.glb: the board's centre at mid-thickness, which is the simulation's board origin.
##   Its hull is painted with board_deck.png and board_bottom.png (_set_up_board).
## - fin.glb: the fin root, placed at FinConfig.root_local.
## - mast.glb and sail.glb: the mast foot (SailConfig.mast_foot_local), the mast up +y, the
##   boom along +x, so the clew is at (boom_m, boom_height_m, 0).
## - boom.glb: the mast at boom height. It is a child of the sail, so it follows the sail
##   angle and the rake.
## The sail cloth bends in a vertex shader (sail_cloth.gdshader): belly to leeward, twist,
## and flutter when it has no pressure in it, from the instance uniforms that shape_sail()
## sets. How far the top twists open under load comes from the physics (RigFlex, rig_flex.gd:
## the strip sail's twist, or its steady answer in the same wind). The mast (mast.gdshader) and
## the sail bend together: the top back by the rigged luff curve and to leeward by the sail's load
## (RigFlex: the wind tunnel's law at the masthead, with a short spring, and the shape of a beam
## on the foot's joint and the boom, RigFlex.mast_bend_share()). The fin bends in fin_bend.gdshader by the simulation's beam (U2): its tip
## toward the side the fin's lift points, by FinModel.bend_tip_m, set every frame (_process).
##
## The gear page's gear (GearChoice, build()'s last argument): an item's own model and pictures
## take the place of the default ones where it has them, and the sail takes the item's cloth
## colour. The default models were built for the default board and the 8.0 (MODEL_BOARD,
## MODEL_SAIL); for gear of another size they are stretched to the size the simulation sails
## (board_stretch(), fit_sail()): a first approximation until there is a model per size.

const BOARD_MODEL: PackedScene = preload("res://assets/models/board.glb")
const FIN_MODEL: PackedScene = preload("res://assets/models/fin.glb")
const MAST_MODEL: PackedScene = preload("res://assets/models/mast.glb")
const SAIL_MODEL: PackedScene = preload("res://assets/models/sail.glb")
const BOOM_MODEL: PackedScene = preload("res://assets/models/boom.glb")
const SAIL_PANELS: Texture2D = preload("res://assets/models/sail_panels.png")
const BOARD_DECK: Texture2D = preload("res://assets/models/board_deck.png")
const BOARD_BOTTOM: Texture2D = preload("res://assets/models/board_bottom.png")
const SAIL_CLOTH_SHADER: Shader = preload("res://windsurfer/sail_cloth.gdshader")
const SAIL_WINDOW_SHADER: Shader = preload("res://windsurfer/sail_window.gdshader")
const MAST_SHADER: Shader = preload("res://windsurfer/mast.gdshader")
const FIN_BEND_SHADER: Shader = preload("res://windsurfer/fin_bend.gdshader")
## The board and the sail the default models were built for (build_rig_models.py reads the same
## files). The mast and the boom models are the 8.0's too.
const MODEL_BOARD: BoardConfig = preload("res://config/board_default.tres")
const MODEL_SAIL: SailConfig = preload("res://config/sail_default.tres")
## The fin fin.glb was built for (the default fin).
const MODEL_FIN: FinConfig = preload("res://config/fin_default.tres")

## The sail's head sits this far below the mast top (TOP_Y in build_rig_models.py), m.
const SAIL_HEAD_BELOW_MAST_TOP_M: float = 0.02
## How far out the boom's arms are at the hand grip (0.6 m back), m from the boom's centre
## line (the arm shape in build_rig_models.py; a test checks it against boom.glb).
const BOOM_ARM_HALF_WIDTH_AT_GRIP_M: float = 0.285
## How fast the belly goes over to the other side when the sail flips: per second, where 1 is
## from full to flat. 2.5 takes 0.8 s from one side to the other. The hands' side of the boom
## (windward_arm_offset()) and the mast's bend follow this; the cloth flips batten by batten
## (BATTEN_SNAP_S).
const BELLY_SWITCH_RATE: float = 2.5
## The flip (graphics overhaul R2.2): in a tack or a gybe the battens go over from the bottom up,
## each with a snap, not the whole belly through flat at once. A batten crosses from one side to the
## other in BATTEN_SNAP_S, and the next one up starts when the one below is BATTEN_CHAIN_SHARE of the
## way over; the head follows the top batten. With the seven battens and the head that is
## 7 x 0.06 + 0.12 = 0.54 s from the first to the last, inside the 0.6 to 0.75 s the videos' rig
## flip takes on the plane (videos 01, 02 and 08; research/docs_and_tools.md, section 3). No source
## gives the order or the timing of the battens themselves (research/sail_flex_look.md: "not
## found"): the snap's length and the chain share are ESTIMATES fitted inside that time.
const BATTEN_SNAP_S: float = 0.12
const BATTEN_CHAIN_SHARE: float = 0.5
## The flip in a real gybe (graphics overhaul wave 3, point 5; video 01 at 12.6 to 15.0 s, research/
## sail_from_videos.md d): the sail is let go and goes soft and nearly flat while the rig swings round
## the mast (DrawnRig swings the boom round the nose), and fills on the new side with its battens
## going over only as the boom comes round. So while the drawn boom is still clearly on the old side
## (more than FLIP_HOLD_BOOM_X of the way across, the sine of 8 degrees) the battens wait, at most
## FLIP_HOLD_MAX_S, and the cloth goes soft: SOFT_FLATTEN of its depth gone, the luff soft and the cloth
## flapping gently (SOFT_FLUTTER), let go in 1 / SOFT_RATE s; it fills again in 1 / SOFT_FILL_RATE s as the
## battens go over. A tack's boom has crossed before the sail flips (the physics' backwind holds it), so
## it pops over at once. ESTIMATES inside the frames' 1.2 to 1.6 s from release to powered (video 01)
## and the 0.6 to 0.75 s rig flip on the plane (research/docs_and_tools.md).
const FLIP_HOLD_BOOM_X: float = 0.14
const FLIP_HOLD_MAX_S: float = 1.0
const SOFT_RATE: float = 5.0
const SOFT_FILL_RATE: float = 2.0
## Round 3, G2 (video 01 at 0.1 s steps: the sail is slack while it turns and fills with a snap on the new
## side). When the windsurfer passes the drawn gybe's flip (drawn_flip_progress), the belly and the battens
## wait until GYBE_FILL_AT of the flip's time (the catch), then go over quickly: a batten in
## GYBE_FILL_SNAP_S (7 x 0.025 + 0.05 = 0.23 s from the lowest to the head) and the belly at
## GYBE_FILL_BELLY_RATE (from side to side in 0.22 s, with the battens). The cloth fills through a lightly
## damped spring (GYBE_FILL_OMEGA, GYBE_FILL_DAMPING): one small overshoot, about 12 % of the soft phase,
## so the belly comes about 9 % deeper than its set for a tenth of a second and settles. ESTIMATES fitted
## to the frames.
const GYBE_FILL_AT: float = 0.8
const GYBE_FILL_SNAP_S: float = 0.05
const GYBE_FILL_BELLY_RATE: float = 9.0
const GYBE_FILL_OMEGA: float = 12.0
const GYBE_FILL_DAMPING: float = 0.55
const SOFT_FLATTEN: float = 0.75
const SOFT_FLUTTER: float = 0.55
## How fast the flutter comes and goes, per second.
const FLUTTER_RATE: float = 3.0
## The sail's load as a force coefficient (the aerodynamic force over the dynamic pressure
## of the apparent wind times the sail area): at or below FLUTTER_FULL_LOAD the cloth has no
## pressure in it and flaps all over; from FLUTTER_NONE_LOAD up it is a taut membrane and
## does not move. A powered sail (angle of attack 10 to 18 degrees) has 0.8 to 1.1; the
## luff starts to collapse below about 0.45 (angle of attack 4 to 5 degrees, on the sail's
## curve measured in the wind tunnel, PH28).
const FLUTTER_FULL_LOAD: float = 0.1
const FLUTTER_NONE_LOAD: float = 0.45
## How fast the cloth flaps per m/s of apparent wind, Hz. A flapping flag keeps a nearly
## constant Strouhal number (frequency x length / wind speed, about 0.2 to 0.3), so its
## frequency grows in step with the wind (Virot et al. 2013; arXiv 2602.06237): with the
## shader's 0.9 m ripple length that is about 0.3 Hz per m/s, 3 Hz at 10 m/s.
const FLAP_HZ_PER_MS: float = 0.3
## The head's twist drawn before the simulation has shaped the sail (when the rig is built, and
## in the gear view, Game/dev/gear_view.gd), degrees: about the physics' twist in light air.
## Sailing, the twist comes from RigFlex.
const TWIST_LIGHT_DEG: float = 8.0
## Where the drawn luff starts, the tack, in the sail model's own axes, m (TACK_Y in
## build_rig_models.py, the same for every brand's sail): the twist runs up the luff from there.
const SAIL_TACK_IN_MODEL_M: float = 0.19
## The air's density when the rig has no simulation to ask (tests, dev views), kg/m3.
const STANDARD_AIR_KG_M3: float = 1.225
## The full battens' lines on the cloth, as v (the share of the luff from the tack), the top batten
## (#1) first: the loose leech trembles between them (sail_cloth.gdshaderinc). The default sail's
## seven (build_rig_models.py FULL_BATTENS; the grid's rows run along them); the brands' seven-batten
## sails have these within 0.005 (build_gear_models.py SEVEN_BATTENS, SEVEN_RAKED); the one six-batten
## sail (a free race sail) has its battens up to 0.05 off these lines.
const BATTEN_V: Array[float] = [0.919, 0.814, 0.686, 0.551, 0.401, 0.241, 0.114]
## How far the masthead is bent back (the luff curve the downhaul pulls in), m, from the boom
## up. A race sail's mast bends a lot: the Severne HGO 8.0 rigged in the wind tunnel (Zhang et
## al. 2025, figure 1) has its masthead about 0.9 m behind the line of the mast under the boom.
## build_rig_models.py reads this number and draws the flat sail that much forward, so the rigged
## sail has the real outline: rebuild the models after changing it. It does not breathe with the
## load: no source gives how much the luff curve changes under load (the tunnel measured the
## masthead's sideways place only). To leeward the mast bends by the load (RigFlex).
const MAST_BEND_AFT_M: float = 0.85
## A time step long enough for the cloth to reach its shape in one go, s.
const SNAP_STEP_S: float = 10.0
## The belly's profile along a batten line (graphics overhaul R2.1): the flying shape measured on the
## 8.0 in the wind tunnel (Zhang et al. 2025, Fig. 5c: the 3rd batten at 16.5 degrees of attack, 4
## to 8 m/s, outhaul on), read off the figure at nine points: deepest at 0.26 of the chord from the
## front of the mast, rising from the luff as 1 - (1 - u / 0.26)^1.45 and falling to the leech as
## 1 - ((u - 0.26) / 0.74)^1.15, nearly straight (within 0.06 of the figure everywhere; a test). The
## deepest point moves by millimetres with the wind (Fig. 5a) and the depth by a few per cent with
## the angle (Fig. 5d, RigFlex.belly_depth_share), so the shape stays. One batten was measured: the
## other heights take the same shape (an estimate). Was 0.38 with two parabolas (a look number).
const DRAFT_POSITION: float = 0.26
const ENTRY_POWER: float = 1.45
const EXIT_POWER: float = 1.15
## How round the belly's top is at the draft (graphics overhaul repair round 2: the powers alone bend
## infinitely sharply there, a corner in every batten seen at a slant; sail_cloth.gdshaderinc, the same).
const DRAFT_ROUND: float = 0.12
## The belly's depth up the sail (graphics overhaul wave 3, point 2: "deep and round in the front
## third, flat in the back half, deepest low down, flatter toward the head"). The picture draws the
## real flying shape's depth, not the physics' camber number (SailConfig.camber, 0.07, one number for
## the whole sail's lift): the deepest, round the boom where the battens have cams, is
## DRAWN_DEPTH_OVER_CAMBER times the camber (9.8 % on the 8.0), the same up to DEEP_TO_V of the luff,
## then flatter on a smooth curve to HEAD_DEPTH_SHARE of it at the head (4.9 %). Where the numbers
## come from: the wind tunnel's 3rd batten from the foot, just above the boom (Zhang et al. 2025, Fig.
## 5d): 6.3 to 6.6 % with the outhaul on, 7.1 to 7.6 % eased, on an iQFOiL sail (drawn there: 9.5 %);
## the frames of fin slalom race sails, which are cut deeper for power (video 14 at 53 s, video 01 at
## 12.6 s, research/sail_from_videos.md): "deep and rounded" low down, read by eye as 12 to 15 %,
## "nearly flat" in the top third. Between the two: an ESTIMATE, as is the head's half. At 8 % the
## battens still read straight from behind and from above (the pictures of 19 December 2026).
const DRAWN_DEPTH_OVER_CAMBER: float = 1.4
const DEEP_TO_V: float = 0.3
const HEAD_DEPTH_SHARE: float = 0.5

var _board: Node3D
var _fin: Node3D
var _mast: Node3D
var _sail: Node3D
var _boom: Node3D
var _cloth: MeshInstance3D
var _mast_tube: MeshInstance3D
var _fin_mesh: MeshInstance3D
var _fin_material: ShaderMaterial
## The sail's materials (the cloth, the clear film, the sleeve), for a race's sail colours
## (tint_sail).
var _sail_materials: Array[ShaderMaterial] = []
# The tip's sideways movement last given to the fin's shader, m (+ toward starboard).
var _fin_tip_deflection_m: float = 0.0

var _sail_config: SailConfig
# How the sail's model is fitted to the sail sailed (fit_sail()): stretched along the boom (x, also
# across the sail) and up the mast (y), and lifted up the mast, m. (1, 1) and 0 for the sail the
# model was built for.
var _sail_stretch: Vector2 = Vector2.ONE
var _sail_lift_m: float = 0.0
# The mast's model stretched to the mast's length, and the boom's to the boom's.
var _mast_stretch: float = 1.0
var _boom_stretch: float = 1.0
# The pose at the last sailing tick, from which a fall starts, and the way the mast lay on the
# water at the last fallen tick, from which it rises at a waterstart.
var _last_mast_dir: Vector3 = Vector3.UP
var _last_boom_dir: Vector3 = Vector3.BACK
var _lying_dir: Vector3 = Vector3.RIGHT
var _lying_boom_dir: Vector3 = Vector3.BACK
# The cloth's state, eased from tick to tick (see shape_sail).
var _belly_side: float = -1.0
var _flutter: float = 0.0
var _flutter_phase_rad: float = 0.0
var _last_cloth_time_s: float = NAN
# The values last given to the cloth's shader, by name (for tests and dev views).
var _cloth_values: Dictionary[String, float] = {}
# How the rig gives under load (the twist), from the physics: eased from tick to tick.
var _flex: RigFlex = RigFlex.new()
# Which side each batten's belly is on (-1 to +1), the lowest batten first, the head last
# (BATTEN_V's lines from the bottom up, then the head), for the flip (R2.2).
var _batten_sides: PackedFloat32Array = PackedFloat32Array()
# The flat cloth's leech, in the sail model's axes: for each row (v rising), its v, and its x and y
# (m), for the load view's tufts (leech_point()).
var _leech_v: PackedFloat32Array = PackedFloat32Array()
var _leech_xy: PackedVector2Array = PackedVector2Array()
var _battens_were_flipping: bool = false
# The flip's soft phase (0 to 1; a little under 0 in the fill's overshoot), its speed (per second), and how
# long the battens have waited for the boom, s.
var _soft: float = 0.0
var _soft_speed: float = 0.0
var _hold_s: float = 0.0
# Whether the cloth is filling after the drawn gybe's flip held it (the quick snap of GYBE_FILL_*).
var _gybe_filling: bool = false
## The drawn gybe's flip, as the windsurfer passes it before shape_sail(): the share of its time gone (0 to
## 1), or -1 when no gybe flip is drawn (DrawnRig.flip_progress(); round 3, G2).
var drawn_flip_progress: float = -1.0
# The mast's sideways bend at the masthead last given to the tube, m (toward the mast's +z).
var _mast_bend_across_m: float = 0.0


## Loads the models and puts the board and fin in place. `gear` (the gear page's choice, or null
## for the default gear) brings its items' own models, pictures and cloth colour; the configs are
## the numbers the simulation sails, which the models are stretched to.
func build(board_config: BoardConfig, sail_config: SailConfig, fin_config: FinConfig, gear: GearChoice = null) -> void:
	var board_item: GearItem = gear.board if gear != null else null
	var sail_item: GearItem = gear.sail if gear != null else null
	var fin_item: GearItem = gear.fin if gear != null else null
	_sail_config = sail_config
	_board = _add_model(_model_of(board_item, BOARD_MODEL), "Board", self)
	_board.scale = board_stretch(board_config, _board_built_for(board_item))
	_set_up_board(_deck_of(board_item), _bottom_of(board_item))
	_fin = _add_model(_model_of(fin_item, FIN_MODEL), "Fin", self)
	_fin.position = fin_config.root_local
	_set_up_fin(fin_config, _fin_built_for(fin_item))
	_paint_fin(fin_item)
	_fit_rig(sail_config, _sail_built_for(sail_item))
	_mast = _add_model(MAST_MODEL, "Mast", self)
	_sail = _add_model(_model_of(sail_item, SAIL_MODEL), "Sail", self)
	_boom = _add_model(BOOM_MODEL, "Boom", _sail)
	# The boom on the mast at the simulation's boom height, in the fitted sail's own axes, as long
	# as the sail's boom and as thick as the model's (the sail's stretch is undone).
	_boom.position = Vector3(0.0, _sail_height(sail_config.boom_height_m), 0.0)
	_boom.scale = Vector3(_boom_stretch / _sail_stretch.x, 1.0 / _sail_stretch.y, 1.0 / _sail_stretch.x)
	_cloth = _sail.find_child("SailCloth", true, false) as MeshInstance3D
	_mast_tube = _mast.find_child("Mast", true, false) as MeshInstance3D
	_set_up_cloth(sail_config, _panels_of(sail_item))
	_set_up_mast(sail_config)
	_read_leech()
	_set_cloth(_belly_side, drawn_camber(sail_config), deg_to_rad(TWIST_LIGHT_DEG), 0.0, RigFlex.MAST_SET_M)
	if sail_item != null:
		tint_sail(sail_item.cloth_colour())


## How the default board model is stretched to a board of another size: across by the width, up
## by the thickness, along by the length (1, 1, 1 for the board it was built for). The model's
## origin is the board's centre, as the simulation's is, so it stays in place.
static func board_stretch(board: BoardConfig, built_for: BoardConfig) -> Vector3:
	return Vector3(board.width_m / built_for.width_m, board.thickness_m / built_for.thickness_m,
		board.length_m / built_for.length_m)


## How a sail's model (built for the sail `built_for`) is fitted to the sail sailed, so that its
## clew sits at the end of the simulation's boom and its head just under the mast top: stretched
## along the boom by the boom's length (x, also across the sail, so the belly keeps its depth for
## the chord), stretched up the mast so the span from the boom to the head fits (y), and lifted up
## the mast by what is left (z, m; the foot moves up or down a little). (1, 1, 0) for the sail the
## model was built for. A first approximation: a smaller sail is not just a smaller copy of a big
## one, and the shaper builds a model per size later.
static func fit_sail(sail: SailConfig, built_for: SailConfig) -> Vector3:
	var along: float = sail.boom_m / built_for.boom_m
	var head_m: float = sail.mast_m - SAIL_HEAD_BELOW_MAST_TOP_M
	var model_head_m: float = built_for.mast_m - SAIL_HEAD_BELOW_MAST_TOP_M
	var up: float = (head_m - sail.boom_height_m) / (model_head_m - built_for.boom_height_m)
	var lift_m: float = sail.boom_height_m - up * built_for.boom_height_m
	return Vector3(along, up, lift_m)


## The default models' stretch for this sail: the sail's own (fit_sail()), the mast's to the
## mast's length and the boom's to the boom's (those two models are always the 8.0's).
func _fit_rig(sail_config: SailConfig, sail_built_for: SailConfig) -> void:
	var fit: Vector3 = fit_sail(sail_config, sail_built_for)
	_sail_stretch = Vector2(fit.x, fit.y)
	_sail_lift_m = fit.z
	_mast_stretch = sail_config.mast_m / MODEL_SAIL.mast_m
	_boom_stretch = sail_config.boom_m / MODEL_SAIL.boom_m


## A height up the mast (m from the mast foot, on the water) in the fitted sail model's own axes,
## where the cloth's shader works.
func _sail_height(height_m: float) -> float:
	return (height_m - _sail_lift_m) / _sail_stretch.y


## An item's own model, or the default part's.
static func _model_of(item: GearItem, default_model: PackedScene) -> PackedScene:
	return item.model if item != null and item.model != null else default_model


## The board a board's model was built for: the item's own numbers when it brings its own model.
static func _board_built_for(item: GearItem) -> BoardConfig:
	return item.config as BoardConfig if item != null and item.model != null else MODEL_BOARD


static func _sail_built_for(item: GearItem) -> SailConfig:
	return item.config as SailConfig if item != null and item.model != null else MODEL_SAIL


## The fin a fin's model was built for: a made fin's template (GearItem.model_built_for), the
## item's own numbers when it brings its own model, else the default fin (fin.glb's).
static func _fin_built_for(item: GearItem) -> FinConfig:
	if item != null and item.model_built_for != null:
		return item.model_built_for
	return item.config as FinConfig if item != null and item.model != null else MODEL_FIN


## How a fin's model (built for the fin `built_for`) is stretched to the fin sailed: down to its
## depth (y, from the model's own depth, model_span_m) and along the board by its mean chord (z:
## the area over the depth, as the planform is the same), so a 28 cm and a 52 cm fin made from one
## 38 cm model have their own chords. Not across (x): the shader bends the fin across by the
## simulation's tip deflection, which a stretch there would change. (1, 1, 1) for its own fin.
static func fin_stretch(fin: FinConfig, built_for: FinConfig, model_span_m: float) -> Vector3:
	var chord: float = (fin.area_m2 / fin.span_m) / (built_for.area_m2 / built_for.span_m)
	return Vector3(1.0, fin.span_m / model_span_m, chord)


static func _deck_of(item: GearItem) -> Texture2D:
	return item.deck if item != null and item.deck != null else BOARD_DECK


static func _bottom_of(item: GearItem) -> Texture2D:
	return item.bottom if item != null and item.bottom != null else BOARD_BOTTOM


static func _panels_of(item: GearItem) -> Texture2D:
	return item.panels if item != null and item.panels != null else SAIL_PANELS


## Every frame, the fin's bend from the simulation, when this rig belongs to a sailing
## windsurfer (WindsurferNode, which holds the simulation as `sim`). It only reads.
func _process(_delta: float) -> void:
	var parent: Node = get_parent()
	var sim: WindsurferSim = parent.get("sim") as WindsurferSim if parent != null else null
	if sim != null and sim.fin != null:
		bend_fin(sim.fin, sim.body.basis)


## The fin's bend on screen: the tip moves sideways by the beam's deflection under the fin's
## lift (FinModel.bend_tip_m), toward the side the lift points. That is the windward side on
## either tack, the side the sail's pull is held against. `board_basis` is the board's
## orientation in the world (the simulation's body basis), to bring the force into the board's
## axes. The fin's drag lies along the flow, nearly fore and aft, so the force's sideways part
## has the lift's sign.
func bend_fin(fin: FinModel, board_basis: Basis) -> void:
	var side: float = signf(SimMath.to_body(board_basis, fin.force_world).x)
	_fin_tip_deflection_m = side * fin.bend_tip_m
	_fin_material.set_shader_parameter("tip_deflection_m", _fin_tip_deflection_m)


## The tip's sideways movement last given to the fin's shader (m, + toward starboard), for
## tests and dev views.
func fin_tip_deflection_m() -> float:
	return _fin_tip_deflection_m


## The fin's mesh, for tests and dev views.
func fin_mesh() -> MeshInstance3D:
	return _fin_mesh


## The bending fin's shape along the span, from the simulation's own beam (FinModel): at each
## of its 21 strip edges, root to tip, the sideways movement as a share of the tip's, and the
## slope of that share per span length. A beam's deflection is its load over its stiffness, so
## the shape is the same whatever the load and the stiffness scale S: it is worked out with
## S = 1, and the simulation's tip movement scales it.
static func fin_bend_shape(fin_config: FinConfig) -> Array[PackedFloat32Array]:
	var beam: FinModel = FinModel.new(fin_config)
	var span: float = fin_config.span_m
	var step: float = span / FinModel.BEND_STRIPS
	var stiffness: PackedFloat64Array = beam.edge_stiffness(span, fin_config.root_chord_m(), 1.0)
	var slopes: PackedFloat64Array = FinModel.beam_slopes(FinModel.elliptic_moments_per_n(span), stiffness, step)
	var deflections: PackedFloat64Array = FinModel.beam_deflections(slopes, step)
	var tip: float = deflections[FinModel.BEND_STRIPS]
	var shape: PackedFloat32Array = PackedFloat32Array()
	var slope: PackedFloat32Array = PackedFloat32Array()
	for j: int in FinModel.BEND_STRIPS + 1:
		shape.append(deflections[j] / tip)
		slope.append(slopes[j] * span / tip)
	return [shape, slope]


## The rig while sailing: the mast from the mast foot along `mast_dir`, the sail and the
## boom in the plane of the mast and `boom_dir`. Both directions are unit vectors in the
## board's axes.
func pose_sailing(mast_dir: Vector3, boom_dir: Vector3) -> void:
	_pose_rig(mast_dir, boom_dir)
	_last_mast_dir = mast_dir
	_last_boom_dir = boom_dir


## The sail's cloth from the simulation: the belly on the leeward side (the side the boom is
## on, or the other side when the wind is on the sail's back), the twist from the load (RigFlex),
## and flutter when there is little pressure in the sail. `time_s` is the simulation clock.
## `air_density_kg_m3` is the simulation's air; left out, it is asked of the windsurfer that holds
## this rig (its `sim`), or the standard air.
func shape_sail(sail: SailModel, time_s: float, air_density_kg_m3: float = NAN) -> void:
	var dt: float = _cloth_time_step(time_s)
	var target_side: float = belly_side_for(sail.sail_side, sail.is_backwinded)
	var holding: bool = _flip_held(target_side, sail.sail_side, dt)
	_update_flip_cloth(target_side, holding, dt)
	_flutter = move_toward(_flutter, flutter_for(sail), FLUTTER_RATE * dt)
	# A sail flaps faster in more wind.
	var flap_hz: float = FLAP_HZ_PER_MS * sail.aws_ms
	_flutter_phase_rad = fposmod(_flutter_phase_rad + TAU * flap_hz * dt, TAU)
	var rho: float = air_density_kg_m3 if not is_nan(air_density_kg_m3) else _air_density()
	_flex.update(sail, rho, dt, _flutter)
	# The belly a few per cent deeper with the load (RigFlex, the tunnel's Fig. 5d); a sail flapping
	# all over loses most of it.
	# The flip's soft phase: nearly flat, the luff soft, flapping gently.
	var flutter_drawn: float = maxf(_flutter, SOFT_FLUTTER * _soft)
	_flex.luff_ripple = maxf(_flex.luff_ripple, _soft)
	var camber: float = drawn_camber(sail.config) * _flex.belly_depth_share * (1.0 - 0.6 * flutter_drawn) * (1.0 - SOFT_FLATTEN * _soft)
	_set_cloth(_belly_side, camber, _flex.head_twist_rad, flutter_drawn, _flex.mast_lee_m)


## The flip, batten by batten (R2.2): each batten's belly moves toward `target_side` at its snap's
## rate, the lowest first; a batten moves only once the one below it is BATTEN_CHAIN_SHARE of the
## way to the target, so they go over from the bottom up whichever way the sail flips, and a flip
## that turns back half way runs back down the same way without a jump. A long step (the first
## tick, a reset, a board not posed for a while) puts every batten on the target at once.
func _flip_battens(target_side: float, dt: float) -> void:
	var count: int = BATTEN_V.size() + 1
	if _batten_sides.size() != count or dt >= RigFlex.SNAP_FROM_S:
		_batten_sides.resize(count)
		_batten_sides.fill(target_side)
		return
	var step: float = 2.0 / (GYBE_FILL_SNAP_S if _gybe_filling else BATTEN_SNAP_S) * dt
	for k: int in count:
		if k > 0 and absf(_batten_sides[k - 1] - target_side) > 2.0 * (1.0 - BATTEN_CHAIN_SHARE) + 1e-6:
			break
		_batten_sides[k] = move_toward(_batten_sides[k], target_side, step)


## The belly's side, the battens and the soft phase this tick: while `holding` the cloth is let go (soft,
## the belly and the battens on the old side); then the battens go over from the bottom up and the cloth
## fills. After the drawn gybe's flip held it the belly and the battens go over quickly and the fill
## overshoots once (GYBE_FILL_*); otherwise as round 2 drew it.
func _update_flip_cloth(target_side: float, holding: bool, dt: float) -> void:
	if not holding:
		var belly_rate: float = GYBE_FILL_BELLY_RATE if _gybe_filling else BELLY_SWITCH_RATE
		_belly_side = move_toward(_belly_side, target_side, belly_rate * dt)
		_flip_battens(target_side, dt)
	if dt >= RigFlex.SNAP_FROM_S:
		_soft = 1.0 if holding else 0.0
		_soft_speed = 0.0
		_gybe_filling = false
		return
	if holding:
		_soft = move_toward(_soft, 1.0, SOFT_RATE * dt)
		_soft_speed = 0.0
		return
	if _gybe_filling:
		# A lightly damped spring toward full: one small overshoot past it (_soft a little under 0).
		var accel: float = -GYBE_FILL_OMEGA * GYBE_FILL_OMEGA * _soft - 2.0 * GYBE_FILL_DAMPING * GYBE_FILL_OMEGA * _soft_speed
		_soft_speed += accel * dt
		_soft += _soft_speed * dt
		var settled: bool = absf(_soft) < 0.005 and absf(_soft_speed) < 0.05 and not battens_flipping() and is_equal_approx(_belly_side, target_side)
		if settled:
			_soft = 0.0
			_soft_speed = 0.0
			_gybe_filling = false
		return
	_soft = move_toward(_soft, 0.0, SOFT_FILL_RATE * dt)


## Whether the battens wait for the boom (the flip's soft phase): a flip is due (the lowest batten
## still wholly on the other side of `target_side`) while the drawn boom (pose_sailing) is still clearly
## on the old side of the physics' sail (`sail_side`), for at most FLIP_HOLD_MAX_S.
func _flip_held(target_side: float, sail_side: int, dt: float) -> bool:
	if _batten_sides.is_empty() or dt >= RigFlex.SNAP_FROM_S:
		_hold_s = 0.0
		return false
	var not_started: bool = absf(_batten_sides[0] + target_side) < 1e-4
	if not not_started:
		_hold_s = 0.0
		return false
	# The drawn gybe's flip under way: slack until the catch (round 3, G2), however long the flip takes.
	if drawn_flip_progress >= 0.0:
		_gybe_filling = true
		return drawn_flip_progress < GYBE_FILL_AT
	var boom_on_old_side: bool = _last_boom_dir.x * float(sail_side) < -FLIP_HOLD_BOOM_X
	if boom_on_old_side and _hold_s < FLIP_HOLD_MAX_S:
		_hold_s += dt
		return true
	return false


## How soft the cloth is in the flip (0 to 1), for tests and dev views.
func flip_soft() -> float:
	return maxf(_soft, 0.0)


## Which side each batten's belly is on now (-1 to +1), the lowest batten first, the head last, for
## tests and dev views.
func batten_sides() -> PackedFloat32Array:
	return _batten_sides


## Whether the battens are on their way over (not all on one side).
func battens_flipping() -> bool:
	for side: float in _batten_sides:
		if absf(side - _batten_sides[0]) > 1e-4 or absf(side) < 0.9999:
			return true
	return false


## The flat cloth's leech, row by row: the vertex furthest along each batten line (u near 1).
func _read_leech() -> void:
	var by_v: Dictionary[float, Vector2] = {}
	var mesh: Mesh = _cloth.mesh
	for surface: int in mesh.get_surface_count():
		# The cloth and the film only: the battens' tips stand past the leech.
		var material: Material = mesh.surface_get_material(surface)
		if material == null or not material.resource_name in ["sail_cloth", "sail_window"]:
			continue
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for i: int in uvs.size():
			if uvs[i].x < 0.995:
				continue
			var v: float = snappedf(1.0 - uvs[i].y, 0.0005)
			if not by_v.has(v) or vertices[i].x > by_v[v].x:
				by_v[v] = Vector2(vertices[i].x, vertices[i].y)
	var rows: Array[float] = by_v.keys()
	rows.sort()
	_leech_v.clear()
	_leech_xy.clear()
	for v: float in rows:
		_leech_v.append(v)
		_leech_xy.append(by_v[v])


## Where the drawn leech is at the share `v` of the luff (the rig's axes, as the cloth's shader puts
## it): the flat leech turned about the mast by the twist there and moved with the mast's bend; the
## belly is nothing at the leech. The loose leech's tremble is left out. For the load view's tufts.
func leech_point(v: float) -> Vector3:
	var flat: Vector2 = _leech_at(v)
	var angle: float = _belly_side * _drawn_twist_rad(v)
	var turned: Vector3 = Vector3(flat.x * cos(angle), flat.y, flat.x * sin(angle))
	return _sail.transform * (turned + _mast_bend_in_model(flat.y))


## The way the flow leaves the drawn leech at the share `v` (the rig's axes, a unit vector): along the
## batten line's last piece, turned by the twist (the same slope as the cloth's shader at u = 1).
func leech_stream(v: float) -> Vector3:
	var angle: float = _belly_side * _drawn_twist_rad(v)
	var depth_ratio: float = cloth_value("camber") * depth_share_at(v) if not is_nan(cloth_value("camber")) else 0.0
	var slope: float = _belly_side * depth_ratio * -EXIT_POWER / (1.0 - DRAFT_POSITION)
	var along: Vector3 = Vector3(cos(angle) - slope * sin(angle), 0.0, sin(angle) + slope * cos(angle))
	return (_sail.transform.basis * along).normalized()


## The twist drawn at the share `v` of the luff (rad, its size), as the cloth's shader: none below
## SailConfig.strip_twist_start, then up to the head on RigFlex.twist_shape(), and the opened leech's
## extra turn of the top panels.
func _drawn_twist_rad(v: float) -> float:
	var start: float = _sail_config.strip_twist_start
	var twist: float = _flex.head_twist_rad * RigFlex.twist_shape(maxf(v - start, 0.0) / maxf(1.0 - start, 0.05))
	var open_s: float = clampf((v - RigFlex.LEECH_OPEN_FROM_V) / (1.0 - RigFlex.LEECH_OPEN_FROM_V), 0.0, 1.0)
	return twist + _flex.leech_open * deg_to_rad(RigFlex.LEECH_OPEN_TWIST_DEG) * smoothstep(0.0, 1.0, open_s)


## The flat leech's x and y at the share `v`, straight between its rows.
func _leech_at(v: float) -> Vector2:
	if _leech_v.is_empty():
		return Vector2.ZERO
	var k: int = _leech_v.bsearch(v)
	if k <= 0:
		return _leech_xy[0]
	if k >= _leech_v.size():
		return _leech_xy[_leech_v.size() - 1]
	var share: float = (v - _leech_v[k - 1]) / maxf(_leech_v[k] - _leech_v[k - 1], 1e-6)
	return _leech_xy[k - 1].lerp(_leech_xy[k], share)


## The mast's bend at a height in the sail model's axes (mast_bend.gdshaderinc's mast_bend()).
func _mast_bend_in_model(y: float) -> Vector3:
	var foot: float = _sail_height(0.0)
	var boom: float = _sail_height(_sail_config.boom_height_m)
	var top: float = _sail_height(_sail_config.mast_m)
	var s: float = clampf((y - boom) / maxf(top - boom, 0.01), 0.0, 1.0)
	var across: float = cloth_value("mast_bend_across_m") if not is_nan(cloth_value("mast_bend_across_m")) else 0.0
	var aft: float = cloth_value("mast_bend_aft_m") if not is_nan(cloth_value("mast_bend_aft_m")) else 0.0
	return Vector3(aft * s * s, 0.0, across * RigFlex.mast_bend_share(y - foot, boom - foot, top - foot))


## Where the drawn masthead is, in this node's axes (the board's): the mast's top bent back by the
## luff curve and to leeward by the load, as mast.gdshader draws it. The streamer of the F3 view hangs
## there (WindsurferEffects), so it stays on the mast's tip (wave 3, point 4).
func masthead_point() -> Vector3:
	return _mast.transform * Vector3(MAST_BEND_AFT_M, _sail_config.mast_m / _mast_stretch, _mast_bend_across_m)


## How the rig gives under load (the twist), for tests and dev views.
func flex() -> RigFlex:
	return _flex


## How far the mast is drawn to leeward at `height_m` above the mast foot (m, along the mast; to
## leeward positive, a little negative below the boom), for tests, dev views and rule 12's run.
func mast_lee_at_m(height_m: float) -> float:
	return _flex.mast_lee_m * RigFlex.mast_bend_share(height_m, _sail_config.boom_height_m, _sail_config.mast_m)


## The air's density of the windsurfer that holds this rig (WindsurferNode's `sim`), or the
## standard air when there is none.
func _air_density() -> float:
	var parent: Node = get_parent()
	var sim: WindsurferSim = parent.get("sim") as WindsurferSim if parent != null else null
	return sim.air_density_kg_m3 if sim != null else STANDARD_AIR_KG_M3


## The fall on screen: the rig pivots about the mast foot until it lies on the water on the
## side of the fall. `eased` runs from 0 (the fall starts) to 1 (the rig is down), `side`
## is -1 for port and +1 for starboard. The cloth goes slack. Then, as the sailor swims to the
## windward side to waterstart (`swim` 0 to 1, `windward` the side: +1 starboard), a rig that fell
## to leeward is pulled round the front of the board onto the water on the windward side, where
## it rises from at the waterstart (pose_rising).
func pose_fallen(eased: float, side: float, swim: float = 0.0, windward: float = 0.0) -> void:
	var flat: Vector3 = Vector3(side, 0.03, 0.0).normalized()
	if swim > 0.0 and windward != 0.0 and signf(windward) != signf(side):
		flat = flat.rotated(Vector3.UP, signf(side) * PI * smoothstep(0.0, 1.0, swim))
	_lying_dir = flat
	_lying_boom_dir = _last_boom_dir
	var mast_dir: Vector3 = _last_mast_dir.slerp(flat, eased).normalized()
	_pose_rig(mast_dir, _last_boom_dir)
	var camber: float = drawn_camber(_sail_config) * lerpf(1.0, 0.3, eased)
	# The load is gone: the mast relaxes to its rigged set, and the leech, the luff and the flow
	# lie still in the water.
	var mast_lee_m: float = lerpf(_flex.mast_lee_m, RigFlex.MAST_SET_M, eased)
	_flex.leech_slack = 0.0
	_flex.leech_open = 0.0
	_flex.luff_ripple = 0.0
	_flex.luff_hollow = 0.0
	_flex.stall_bands = Vector3.ZERO
	_set_cloth(_belly_side, camber, _flex.head_twist_rad * (1.0 - eased), 0.0, mast_lee_m)
	_flutter = 0.0
	_soft = 0.0
	_last_cloth_time_s = NAN


## A waterstart on screen: the rig rises from where it lay on the water up to the sailing pose
## (`mast_dir` and `boom_dir`, as pose_sailing takes them), `raised` from 0 (lying) to 1 (up).
func pose_rising(mast_dir: Vector3, boom_dir: Vector3, raised: float) -> void:
	var eased: float = smoothstep(0.0, 1.0, raised)
	var drawn_mast: Vector3 = _lying_dir.slerp(mast_dir, eased).normalized()
	var drawn_boom: Vector3 = _lying_boom_dir.slerp(boom_dir, eased).normalized() if _lying_boom_dir.dot(boom_dir) > -0.99 else boom_dir
	_pose_rig(drawn_mast, drawn_boom)
	_last_mast_dir = drawn_mast
	_last_boom_dir = drawn_boom


## Which way the belly bulges in the sail's frame (z = boom direction x mast direction).
## That z points to port whichever side the boom is on, so a sail on the starboard side
## (sail_side +1, the wind from port) bulges toward -z, away from the wind. A backwinded sail
## has the wind on its leeward face and is pushed inside out.
static func belly_side_for(sail_side: int, backwinded: bool) -> float:
	var leeward: float = -float(sail_side)
	return -leeward if backwinded else leeward


## The drawn belly's depth over the chord where it is deepest (round the boom), before the load and
## the flutter change it: the physics' camber times DRAWN_DEPTH_OVER_CAMBER.
static func drawn_camber(config: SailConfig) -> float:
	return config.camber * DRAWN_DEPTH_OVER_CAMBER


## The belly's depth at the share `v` of the luff as a share of the deepest (the same formula as
## bend_sail() in sail_cloth.gdshaderinc): 1 up to DEEP_TO_V, HEAD_DEPTH_SHARE at the head.
static func depth_share_at(v: float) -> float:
	return 1.0 - (1.0 - HEAD_DEPTH_SHARE) * smoothstep(DEEP_TO_V, 1.0, v)


## The belly's profile at a share `u` of the chord from the luff: 0 at the luff and the leech, 1 at
## the draft (the same formula as belly_profile() in sail_cloth.gdshaderinc).
static func belly_profile(u: float) -> float:
	if u < DRAFT_POSITION:
		return 1.0 - round_power(clampf(1.0 - u / DRAFT_POSITION, 0.0, 1.0), ENTRY_POWER)
	return 1.0 - round_power(clampf((u - DRAFT_POSITION) / (1.0 - DRAFT_POSITION), 0.0, 1.0), EXIT_POWER)


## t^p with a round start (DRAFT_ROUND; the cloth's shader has the same): the belly's top is round at
## the draft, so a batten seen at a slant shows no corner there.
static func round_power(t: float, p: float) -> float:
	var r2: float = DRAFT_ROUND * DRAFT_ROUND
	var start: float = pow(DRAFT_ROUND, p)
	return (pow(t * t + r2, 0.5 * p) - start) / (pow(1.0 + r2, 0.5 * p) - start)


## How much the sail's cloth flutters (0 to 1) from the simulation's sail. Sail cloth is a
## membrane: the pressure difference across it is what pulls it tight (like the skin of a
## balloon), so a sail with lift in it holds its shape and does not move. It flaps when that
## pressure is gone: when the sail is eased until the wind runs along both faces, the luff
## collapses first (the "bubble" behind the mast that sailors trim by), and with no pressure
## left the whole cloth flogs like a flag (https://en.wikipedia.org/wiki/Luffing).
## The shader shows a small flutter value as ripples near the luff only and a large one as
## the whole cloth flapping. In very light air the cloth just hangs.
static func flutter_for(sail: SailModel) -> float:
	var air: float = clampf(sail.aws_ms / 3.0, 0.0, 1.0)
	return flutter_for_load(sail_load(sail.cl, sail.cd)) * air


## The sail's load as a force coefficient: the lift and drag together over the dynamic
## pressure of the apparent wind times the area (the simulation's cl and cd are exactly
## that: lift_n = 0.5 rho aws^2 area cl). It compares the pull with what the apparent wind
## could give, so it means the same in light air and in a gale.
static func sail_load(cl: float, cd: float) -> float:
	return Vector2(cl, cd).length()


## The flutter (0 to 1) at a load coefficient: all over at FLUTTER_FULL_LOAD and below, none
## from FLUTTER_NONE_LOAD.
static func flutter_for_load(load_coefficient: float) -> float:
	return 1.0 - smoothstep(FLUTTER_FULL_LOAD, FLUTTER_NONE_LOAD, load_coefficient)


## From the boom's centre line to the windward arm at the hand grip, in the board's axes:
## where the hands hold the wishbone (the simulation's grip is on the centre line). When the sail
## changes sides the windward arm changes over with the belly (it shrinks through the centre line
## as the belly goes over), so a hand holding on near the mast moves across smoothly; taken by the
## belly's sign alone it jumped half a metre in one tick in the middle of the flip.
func windward_arm_offset() -> Vector3:
	var leeward_dir: Vector3 = _sail.transform.basis.z.normalized() * clampf(_belly_side, -1.0, 1.0)
	return -leeward_dir * BOOM_ARM_HALF_WIDTH_AT_GRIP_M


## The sail's cloth, for tests and dev views.
func sail_cloth() -> MeshInstance3D:
	return _cloth


## A value last given to the cloth's shader ("belly_side", "camber", "twist_head_rad",
## "flutter", "flutter_phase_rad", "mast_bend_aft_m", "mast_bend_across_m", "leech_slack", "leech_open",
## "leech_phase_rad", "luff_ripple", "luff_hollow", "stall_low", "stall_mid", "stall_high"), for
## tests and dev views.
func cloth_value(parameter: String) -> float:
	return _cloth_values.get(parameter, NAN)


## Mast and sail from the mast foot, both directions in the board's axes.
func _pose_rig(mast_dir: Vector3, boom_dir: Vector3) -> void:
	var foot: Vector3 = _sail_config.mast_foot_local
	var sail_normal: Vector3 = boom_dir.cross(mast_dir)
	if sail_normal.length() < 0.05:
		sail_normal = Vector3.UP
	sail_normal = sail_normal.normalized()
	# The sail keeps the boom where the simulation has it (the frame is skewed when the
	# mast rakes); the mast is a round tube, so it gets a square frame with the same up.
	# Both models are stretched to the sail sailed (fit_sail(), 1 for the 8.0).
	var sail_basis: Basis = Basis(boom_dir * _sail_stretch.x, mast_dir * _sail_stretch.y, sail_normal * _sail_stretch.x)
	_sail.transform = Transform3D(sail_basis, foot + mast_dir * _sail_lift_m)
	var mast_up: Vector3 = mast_dir.normalized()
	_mast.transform = Transform3D(Basis(mast_up.cross(sail_normal).normalized(), mast_up * _mast_stretch, sail_normal), foot)


func _add_model(model: PackedScene, node_name: String, parent: Node3D) -> Node3D:
	var instance: Node3D = model.instantiate() as Node3D
	instance.name = node_name
	parent.add_child(instance)
	return instance


## Gives the cloth's surfaces (cloth, clear film, sleeve, battens) their shader materials, with the
## panel picture and the colours the model was built with (the cloth's red is the reference for
## a race's tint, the sleeve has its own red). `panels` is the panel picture (an item's own or
## sail_panels.png).
func _set_up_cloth(sail_config: SailConfig, panels: Texture2D) -> void:
	var cloth_material: ShaderMaterial = _cloth_material(SAIL_CLOTH_SHADER, sail_config, panels)
	var sleeve_material: ShaderMaterial = _cloth_material(SAIL_CLOTH_SHADER, sail_config, panels)
	sleeve_material.set_shader_parameter("is_sleeve", true)
	var window_material: ShaderMaterial = _cloth_material(SAIL_WINDOW_SHADER, sail_config, panels)
	# The battens (rods with their tips past the leech, wave 3): one colour and their own round
	# normal, as the sleeve.
	var batten_material: ShaderMaterial = _cloth_material(SAIL_CLOTH_SHADER, sail_config, panels)
	batten_material.set_shader_parameter("is_sleeve", true)
	var by_name: Dictionary[String, ShaderMaterial] = {
		"sail_cloth": cloth_material, "sail_window": window_material, "sail_sleeve": sleeve_material,
		"sail_batten": batten_material,
	}
	_sail_materials = [cloth_material, window_material, sleeve_material, batten_material]
	var mesh: Mesh = _cloth.mesh
	for surface: int in mesh.get_surface_count():
		var imported: BaseMaterial3D = mesh.surface_get_material(surface) as BaseMaterial3D
		var surface_name: String = imported.resource_name if imported != null else ""
		if by_name.has(surface_name):
			_cloth.set_surface_override_material(surface, by_name[surface_name])
		else:
			push_warning("sail.glb has an unexpected surface '%s'." % surface_name)
		if surface_name == "sail_cloth":
			for material: ShaderMaterial in _sail_materials:
				material.set_shader_parameter("main_colour", imported.albedo_color)
		elif surface_name == "sail_sleeve":
			sleeve_material.set_shader_parameter("sleeve_color", imported.albedo_color)
		elif surface_name == "sail_batten":
			batten_material.set_shader_parameter("sleeve_color", imported.albedo_color)
	# The shader moves the cloth up to about 0.3 m off its flat shape, and the mast's bend
	# moves the head back by MAST_BEND_AFT_M: widen the box the engine uses to decide whether
	# the sail is on screen.
	_cloth.extra_cull_margin = 0.3 + MAST_BEND_AFT_M


## Gives the fin the shader that bends it (fin_bend.gdshader), with the model's own colour and
## shine. The model was built for the fin `built_for`; another fin (a 44 cm fin from the command
## line, a fin of the gear page's slider) stretches it to its depth and chord (fin_stretch()), so
## the bend is drawn on a fin of the right length.
func _set_up_fin(fin_config: FinConfig, built_for: FinConfig) -> void:
	_fin_mesh = _fin.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var model_span_m: float = -_fin_mesh.get_aabb().position.y
	_fin.scale = fin_stretch(fin_config, built_for, model_span_m)
	_fin_material = ShaderMaterial.new()
	_fin_material.shader = FIN_BEND_SHADER
	_fin_material.set_shader_parameter("span_m", model_span_m)
	var shape: Array[PackedFloat32Array] = fin_bend_shape(fin_config)
	_fin_material.set_shader_parameter("bend_shape", shape[0])
	_fin_material.set_shader_parameter("bend_slope", shape[1])
	_fin_material.set_shader_parameter("tip_deflection_m", 0.0)
	var imported: BaseMaterial3D = _fin_mesh.mesh.surface_get_material(0) as BaseMaterial3D
	if imported != null:
		_fin_material.set_shader_parameter("albedo", imported.albedo_color)
		_fin_material.set_shader_parameter("roughness_value", imported.roughness)
		_fin_material.set_shader_parameter("metallic_value", imported.metallic)
		_fin_material.set_shader_parameter("specular_value", imported.metallic_specular)
	_fin_material.set_shader_parameter("tip_colour", Color(0.0, 0.0, 0.0, 0.0))
	_fin_material.set_shader_parameter("tip_from", 1.0)
	_fin_mesh.material_override = _fin_material
	# The shader moves the tip up to about 0.15 m sideways (a 44 cm fin under a hard push):
	# widen the box the engine uses to decide whether the fin is on screen.
	_fin_mesh.extra_cull_margin = 0.2


## A fin item's own colours on its fin (GearItem.fin_colour, fin_tip_colour): the brand's look.
## The model's own colour stays where the item has none.
func _paint_fin(item: GearItem) -> void:
	if item == null:
		return
	if item.fin_colour.a > 0.0:
		_fin_material.set_shader_parameter("albedo", item.fin_colour)
	_fin_material.set_shader_parameter("tip_colour", item.fin_tip_colour)
	_fin_material.set_shader_parameter("tip_from", 1.0 - item.fin_tip_share)


## Gives the mast's carbon tube the shader that bends it (the extension below stays straight).
## The heights are in the mast model's own axes (stretched to the mast's length).
func _set_up_mast(sail_config: SailConfig) -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = MAST_SHADER
	material.set_shader_parameter("mast_length_m", sail_config.mast_m / _mast_stretch)
	material.set_shader_parameter("mast_bend_start_m", sail_config.boom_height_m / _mast_stretch)
	var mesh: Mesh = _mast_tube.mesh
	for surface: int in mesh.get_surface_count():
		var imported: Material = mesh.surface_get_material(surface)
		if imported != null and imported.resource_name == "carbon":
			_mast_tube.set_surface_override_material(surface, material)
	_mast_tube.extra_cull_margin = 0.1 + MAST_BEND_AFT_M


## The cloth's material. Its heights are in the fitted sail model's own axes (_sail_height()), so
## the cloth bends with the mast at the same heights on the water.
func _cloth_material(shader: Shader, sail_config: SailConfig, panels: Texture2D) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("panel_texture", panels)
	material.set_shader_parameter("mast_length_m", _sail_height(sail_config.mast_m))
	material.set_shader_parameter("mast_bend_start_m", _sail_height(sail_config.boom_height_m))
	material.set_shader_parameter("mast_foot_height_m", _sail_height(0.0))
	material.set_shader_parameter("boom_height_m", _sail_height(sail_config.boom_height_m))
	material.set_shader_parameter("head_height_m", _sail_height(sail_config.mast_m - SAIL_HEAD_BELOW_MAST_TOP_M))
	material.set_shader_parameter("tack_height_m", SAIL_TACK_IN_MODEL_M)
	material.set_shader_parameter("twist_start_v", sail_config.strip_twist_start)
	material.set_shader_parameter("twist_top_weight", RigFlex.TWIST_TOP_WEIGHT)
	material.set_shader_parameter("open_twist_rad", deg_to_rad(RigFlex.LEECH_OPEN_TWIST_DEG))
	material.set_shader_parameter("open_twist_from_v", RigFlex.LEECH_OPEN_FROM_V)
	material.set_shader_parameter("batten_v", PackedFloat32Array(BATTEN_V))
	material.set_shader_parameter("draft_position", DRAFT_POSITION)
	material.set_shader_parameter("entry_power", ENTRY_POWER)
	material.set_shader_parameter("exit_power", EXIT_POWER)
	material.set_shader_parameter("deep_to_v", DEEP_TO_V)
	material.set_shader_parameter("head_depth_share", HEAD_DEPTH_SHARE)
	return material


## Sets the cloth's shape, and the mast's bend: back by the luff curve, and to leeward (the
## belly's side) by `mast_lee_m` at the masthead (m, RigFlex.mast_lee_m).
func _set_cloth(belly_side: float, camber: float, twist_head_rad: float, flutter: float, mast_lee_m: float) -> void:
	# Weight (round 3, track I): the mast's whip and the head's shake, the picture's own (RigFlex.weigh()).
	_flex.weigh(get_parent(), _mast, belly_side, _sail_config.mast_m, battens_flipping() or _soft > 0.0)
	var whip_m: Vector2 = _flex.whip_drawn_m()
	var bend_aft_m: float = MAST_BEND_AFT_M + whip_m.x
	var bend_across_m: float = belly_side * mast_lee_m + whip_m.y
	# The sail's model may be stretched along the boom and across (fit_sail()): its bend is given
	# in its own axes, so that on the water it bends as far as the mast.
	_cloth_values = {
		"belly_side": belly_side, "camber": camber, "twist_head_rad": twist_head_rad + _flex.head_shake_drawn_rad(),
		"flutter": flutter, "flutter_phase_rad": _flutter_phase_rad,
		"mast_bend_aft_m": bend_aft_m / _sail_stretch.x, "mast_bend_across_m": bend_across_m / _sail_stretch.x,
		"leech_slack": maxf(_flex.leech_slack, _flex.leech_shake), "leech_phase_rad": _flex.leech_phase_rad, "leech_open": _flex.leech_open,
		"luff_ripple": _flex.luff_ripple, "luff_hollow": _flex.luff_hollow,
		"stall_low": _flex.stall_bands.x, "stall_mid": _flex.stall_bands.y, "stall_high": _flex.stall_bands.z,
	}
	for parameter: String in _cloth_values:
		_cloth.set_instance_shader_parameter(parameter, _cloth_values[parameter])
	_send_batten_sides()
	_mast_tube.set_instance_shader_parameter("mast_bend_aft_m", bend_aft_m)
	_mast_tube.set_instance_shader_parameter("mast_bend_across_m", bend_across_m)
	_mast_bend_across_m = bend_across_m


## The battens' sides to the cloth's materials while they go over (the board's own materials: a
## per-board array, R2.2); when they are all on one side the shader uses belly_side, and the
## materials are left alone.
func _send_batten_sides() -> void:
	var flipping: bool = battens_flipping()
	if not flipping and not _battens_were_flipping:
		return
	for material: ShaderMaterial in _sail_materials:
		material.set_shader_parameter("battens_flipping", flipping)
		if flipping:
			material.set_shader_parameter("batten_side", _batten_sides)
	_battens_were_flipping = flipping


## The time since the last shape_sail call by the simulation clock, so the cloth eases at the
## same speed whatever the frame rate. On the first call, after a fall, after a reset (the clock
## went back) and after a gap of RigFlex.SNAP_FROM_S or more (a board not posed for a while) it
## returns a long step, so the cloth takes its shape at once; otherwise at most 0.1 s.
func _cloth_time_step(time_s: float) -> float:
	var snap: bool = is_nan(_last_cloth_time_s) or time_s < _last_cloth_time_s \
		or time_s - _last_cloth_time_s >= RigFlex.SNAP_FROM_S
	var dt: float = SNAP_STEP_S if snap else minf(time_s - _last_cloth_time_s, 0.1)
	_last_cloth_time_s = time_s
	return dt


## Gives the sail a race colour, so the boards of a race tell apart: the colour takes the place
## of the sail's own red; the prints (the flag, the number, the stripe) and the clear film stay
## (white keeps the sail as it is; sail_colour in sail_cloth.gdshaderinc).
func tint_sail(colour: Color) -> void:
	for material: ShaderMaterial in _sail_materials:
		material.set_shader_parameter("sail_tint", colour)


## Paints the hull with the deck's and the bottom's pictures (board_deck.png and
## board_bottom.png, drawn by build_rig_models.py in the hull's UV: the board seen from above, or
## a gear item's own).
func _set_up_board(deck: Texture2D, bottom: Texture2D) -> void:
	var hull: MeshInstance3D = _board.find_child("Hull", true, false) as MeshInstance3D
	if hull == null:
		push_warning("The board's model has no mesh called Hull: its pictures are not painted on.")
		return
	var pictures: Dictionary[String, Texture2D] = {"board_deck": deck, "board_bottom": bottom}
	for surface: int in hull.mesh.get_surface_count():
		var imported: BaseMaterial3D = hull.mesh.surface_get_material(surface) as BaseMaterial3D
		if imported == null or not pictures.has(imported.resource_name):
			continue
		var material: BaseMaterial3D = imported.duplicate() as BaseMaterial3D
		material.albedo_color = Color.WHITE
		material.albedo_texture = pictures[imported.resource_name]
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		hull.set_surface_override_material(surface, material)
