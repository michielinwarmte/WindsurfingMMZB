class_name ForceArrows
extends Node3D
## The debug view of the forces (F3, plan Phase 6): one arrow per force, from the point where
## the force acts, pointing the way it pushes, METRES_PER_NEWTON long per newton, in its own
## colour, drawn through everything so none hides behind the sail or under the water. A small
## legend names the colours. The arrows live in the world's axes (top_level) and are set
## every physics tick, so physics interpolation moves them smoothly with the board.
## The load view (graphics overhaul R2.4, for the people who build the physics): the sailor's
## forces beside the board's (the hands, the harness line, the legs, the mast foot), a small
## read-out under the legend (the hull's trim and the felt bounce, and what the rig draws now: the
## head's twist, the masthead's bend, the leech's slack), and with the strip sail on a tuft per strip
## at the leech that streams when the strip's flow is attached and flaps when it has let go.

## 1 m of arrow per 500 N.
const METRES_PER_NEWTON: float = 1.0 / 500.0
const SHAFT_RADIUS_M: float = 0.03
const HEAD_LENGTH_M: float = 0.2
const HEAD_RADIUS_M: float = 0.08

## The forces, in the order of the legend: name, colour, what it is.
const FORCES: Array[Array] = [
	["sail", Color(1.0, 0.55, 0.1), "sail force, at the centre of effort"],
	["fin", Color(0.1, 0.85, 0.95), "fin force, at the fin"],
	["fin up", Color(0.6, 1.0, 1.0), "the upward part of the fin force (the heel and the bend, U2)"],
	["buoyancy", Color(0.3, 0.45, 1.0), "buoyancy, at the centre of buoyancy"],
	["planing", Color(0.35, 0.9, 0.3), "planing lift, at its centre of pressure"],
	["drag", Color(0.95, 0.2, 0.2), "hull drag, at the wet bottom"],
	["weight", Color(0.9, 0.35, 0.9), "sailor's weight"],
	["hands", Color(1.0, 0.92, 0.25), "rig's pull on the sailor (hands + harness), at the hands"],
	["harness", Color(1.0, 1.0, 1.0), "of that, the harness line's tension, from the hook"],
	["legs", Color(1.0, 0.6, 0.75), "the legs' push on the sailor, at the feet"],
	["mast foot", Color(0.6, 0.38, 0.2), "the rig's push on the board, at the mast foot"],
]
## A tuft at the leech (strip sail on): this long, m; green while the strip's flow is attached,
## red when it has let go; a let-go tuft swings by up to TUFT_FLAP_RAD about the stream at
## TUFT_FLAP_HZ (look numbers: a wool tuft on a stalled leech flicks a few times a second).
const TUFT_LENGTH_M: float = 0.35
const TUFT_FLAP_RAD: float = 1.0
const TUFT_FLAP_HZ: float = 4.0
const TUFT_ATTACHED: Color = Color(0.2, 1.0, 0.3)
const TUFT_LET_GO: Color = Color(1.0, 0.2, 0.15)
## The legend's width on screen, px.
const LEGEND_WIDTH_PX: float = 430.0

var _arrows: Dictionary[String, Node3D] = {}
var _vectors: Dictionary[String, Vector3] = {}
var _legend: CanvasLayer
var _readout: Label
var _tufts: MeshInstance3D
var _tuft_mesh: ImmediateMesh
# The tufts' ends as last drawn (world): from, to, two points per tuft; and each tuft's attached share.
var _tuft_lines: PackedVector3Array = PackedVector3Array()
var _tuft_attached: PackedFloat64Array = PackedFloat64Array()


func _ready() -> void:
	name = "ForceArrows"
	top_level = true
	for entry: Array in FORCES:
		_arrows[entry[0]] = _make_arrow(entry[0], entry[1])
	_legend = _make_legend()
	add_child(_legend)
	_tufts = _make_tufts()
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


## Lays the arrow of one force: from where it acts, along the force, its length in proportion.
func set_force(force_name: String, at_world: Vector3, force_n: Vector3) -> void:
	var arrow: Node3D = _arrows[force_name]
	var vector: Vector3 = force_n * METRES_PER_NEWTON
	_vectors[force_name] = vector
	var length_m: float = vector.length()
	arrow.visible = length_m > 0.01
	if not arrow.visible:
		return
	arrow.global_transform = Transform3D(VisualMath.basis_with_up(vector), at_world)
	var head_m: float = minf(HEAD_LENGTH_M, length_m * 0.5)
	var shaft: Node3D = arrow.get_node("Shaft") as Node3D
	shaft.scale = Vector3(1.0, length_m - head_m, 1.0)
	shaft.position = Vector3(0.0, 0.5 * (length_m - head_m), 0.0)
	var head: Node3D = arrow.get_node("Head") as Node3D
	head.scale = Vector3.ONE * (head_m / HEAD_LENGTH_M)
	head.position = Vector3(0.0, length_m - 0.5 * head_m, 0.0)


## The read-out under the legend: one line per entry.
func set_readout(lines: PackedStringArray) -> void:
	_readout.text = "\n".join(lines)


## The read-out's text as shown, for tests.
func readout_text() -> String:
	return _readout.text


## The tufts at the leech, one per strip: where each sits (world), the way the flow streams there
## (world, along the chord at the leech), its attached share (1 attached to 0 let go) and a phase
## for its flapping (rad). Empty lists hide them (the strip sail off).
func set_tufts(points: PackedVector3Array, stream: PackedVector3Array, attached: PackedFloat64Array, phase_rad: float) -> void:
	_tuft_lines.clear()
	_tuft_attached = attached.duplicate()
	_tuft_mesh.clear_surfaces()
	_tufts.visible = not points.is_empty()
	if points.is_empty():
		return
	_tuft_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i: int in points.size():
		var direction: Vector3 = tuft_direction(stream[i], attached[i], phase_rad + 1.7 * i)
		var colour: Color = TUFT_LET_GO.lerp(TUFT_ATTACHED, clampf(attached[i], 0.0, 1.0))
		_tuft_mesh.surface_set_color(colour)
		_tuft_mesh.surface_add_vertex(points[i])
		_tuft_mesh.surface_set_color(colour)
		_tuft_mesh.surface_add_vertex(points[i] + direction * TUFT_LENGTH_M)
		_tuft_lines.append(points[i])
		_tuft_lines.append(points[i] + direction * TUFT_LENGTH_M)
	_tuft_mesh.surface_end()


## A tuft's direction: along the stream while attached; swinging about it, up and down, by up to
## TUFT_FLAP_RAD as much as the flow has let go.
static func tuft_direction(stream: Vector3, attached: float, phase_rad: float) -> Vector3:
	var along: Vector3 = stream.normalized() if stream.length() > 1e-6 else Vector3.BACK
	var swing: float = TUFT_FLAP_RAD * (1.0 - clampf(attached, 0.0, 1.0)) * sin(phase_rad)
	var axis: Vector3 = along.cross(Vector3.UP)
	if axis.length() < 1e-4:
		return along
	return along.rotated(axis.normalized(), swing)


## The tufts as last drawn: two points per tuft (its root and its tip, world).
func tuft_lines() -> PackedVector3Array:
	return _tuft_lines


## The arrow of one force as drawn, from its foot to its tip, in metres (world).
func arrow_vector(force_name: String) -> Vector3:
	return _vectors.get(force_name, Vector3.ZERO)


## Where the arrow's tip is drawn (world), from the arrow's own nodes.
func arrow_tip(force_name: String) -> Vector3:
	var arrow: Node3D = _arrows[force_name]
	var head: Node3D = arrow.get_node("Head") as Node3D
	return arrow.global_transform * (head.position + Vector3.UP * (0.5 * HEAD_LENGTH_M * head.scale.y))


func _make_arrow(force_name: String, color: Color) -> Node3D:
	var arrow: Node3D = Node3D.new()
	arrow.name = force_name.capitalize()
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	# Drawn through the sail and the water, after everything else.
	material.no_depth_test = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 10
	var shaft_mesh: CylinderMesh = CylinderMesh.new()
	shaft_mesh.top_radius = SHAFT_RADIUS_M
	shaft_mesh.bottom_radius = SHAFT_RADIUS_M
	shaft_mesh.height = 1.0
	shaft_mesh.radial_segments = 8
	var head_mesh: CylinderMesh = CylinderMesh.new()
	head_mesh.top_radius = 0.0
	head_mesh.bottom_radius = HEAD_RADIUS_M
	head_mesh.height = HEAD_LENGTH_M
	head_mesh.radial_segments = 10
	for part: Array in [["Shaft", shaft_mesh], ["Head", head_mesh]]:
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.name = part[0]
		instance.mesh = part[1]
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.add_child(instance)
	add_child(arrow)
	return arrow


## The legend at the right of the screen: each colour and what it shows, and the scale.
func _make_legend() -> CanvasLayer:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Legend"
	layer.layer = 5
	var panel: PanelContainer = PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	# Wide enough for the load view's lines (R2.4); the text wraps inside it.
	panel.offset_left = -LEGEND_WIDTH_PX - 16.0
	panel.offset_right = -16.0
	# Below the compass and the HUD's detail panel.
	panel.offset_top = 230.0
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.add_theme_font_size_override("normal_font_size", 13)
	label.custom_minimum_size = Vector2(LEGEND_WIDTH_PX - 16.0, 0.0)
	var lines: PackedStringArray = PackedStringArray(["[b]Forces[/b] (F3), 1 m = %d N" % roundi(1.0 / METRES_PER_NEWTON)])
	for entry: Array in FORCES:
		lines.append("[color=#%s]■[/color] %s" % [(entry[1] as Color).to_html(false), entry[2]])
	lines.append("[color=#%s]|[/color] tufts at the leech (strip sail on): stream attached, flap let go" % TUFT_ATTACHED.to_html(false))
	label.text = "\n".join(lines)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_child(label)
	_readout = Label.new()
	_readout.name = "Readout"
	_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_readout.custom_minimum_size = Vector2(LEGEND_WIDTH_PX - 16.0, 0.0)
	_readout.add_theme_font_size_override("font_size", 13)
	column.add_child(_readout)
	panel.add_child(column)
	layer.add_child(panel)
	return layer


## The tufts' lines, drawn through everything in their own colours.
func _make_tufts() -> MeshInstance3D:
	_tuft_mesh = ImmediateMesh.new()
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Tufts"
	instance.mesh = _tuft_mesh
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = true
	material.render_priority = 10
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visible = false
	add_child(instance)
	return instance


func _on_visibility_changed() -> void:
	if _legend != null:
		_legend.visible = is_visible_in_tree()
