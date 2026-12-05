class_name EventLeaderboard
extends Control
## The event week's one board at the top left (Max, 28 November 2026: "i want the ui to be less in
## the way. the big top center thing has to go. the top left and right leaderboard must merge into
## the top left leaderboard"): the event, the day and the elimination, the heat with its clock, and
## the heat's eight in their order on the water with where each is going and his gap to the leader.
## In a heat four go through from, a line under the fourth: the cut (Max: "the battle for 4th ...
## that's where the race is"). After the heat: who goes through and who is out. Before the gun: the
## eight with where each comes from (his seed, or his place in the heat before).
## The board followed by the camera is in orange. Drawn by itself (_draw), sharp at any window size
## (the HUD's stretch); EventBroadcast fills it (set_rows()) a few times a second.

const WIDTH: float = 336.0
const PAD: float = 10.0
const TITLE_SIZE: int = 14
const SMALL_SIZE: int = 12
const HEAT_SIZE: int = 15
const ROW_SIZE: int = 14
const ROW_HEIGHT: float = 19.0
## The cut's line and the "through" word.
const THROUGH_COLOR: Color = Color(0.45, 0.95, 0.55)
const OUT_COLOR: Color = Color(0.62, 0.68, 0.76)
## The columns' left edges (the going and the gap columns end at their right edges).
const PLACE_X: float = PAD
const CODE_X: float = PAD + 20.0
const NAME_X: float = PAD + 54.0
const GOING_RIGHT: float = WIDTH - PAD - 66.0
const GAP_RIGHT: float = WIDTH - PAD

## One line of the board.
class Row:
	var place: String = ""
	var code: String = ""       ## the country's letters ("NED")
	var name: String = ""
	var going: String = ""      ## "mark 2", "finished", "seed 12", "1st heat 3"
	var gap: String = ""        ## "+2.8", "through", "out"
	var followed: bool = false  ## the camera's board
	var through: bool = false   ## in the first four (shown after the heat: green)
	var out: bool = false       ## knocked out or retired (dim)

var title: String = ""
var subtitle: String = ""
var heat: String = ""
var clock: String = ""
var rows: Array[Row] = []
## The cut's line after this many rows (0: none, the finals).
var cut_after: int = 0
var footer: String = ""


func _init() -> void:
	name = "EventLeaderboard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## Everything on the board at once; drawn again only when something changed.
func set_rows(new_title: String, new_subtitle: String, new_heat: String, new_clock: String,
		new_rows: Array[Row], new_cut_after: int, new_footer: String) -> void:
	title = new_title
	subtitle = new_subtitle
	heat = new_heat
	clock = new_clock
	rows = new_rows
	cut_after = new_cut_after
	footer = new_footer
	var height: float = PAD + 18.0 + 16.0 + 22.0 + 4.0 + rows.size() * ROW_HEIGHT + (4.0 if cut_after > 0 else 0.0) + PAD
	if footer != "":
		height += 18.0
	custom_minimum_size = Vector2(WIDTH, height)
	queue_redraw()


## The words of every row, one line each (for the tests and the log).
func text() -> String:
	var lines: PackedStringArray = PackedStringArray([title, subtitle, "%s  %s" % [heat, clock]])
	for i: int in rows.size():
		var row: Row = rows[i]
		lines.append("%s %s %s %s %s" % [row.place, row.code, row.name, row.going, row.gap])
		if i + 1 == cut_after:
			lines.append("---- the cut ----")
	return "\n".join(lines)


func _draw() -> void:
	draw_style_box(HudStyle.card(PAD), Rect2(Vector2.ZERO, size))
	var sans_bold: Font = HudStyle.sans(700)
	var sans: Font = HudStyle.sans(500)
	var sans_semi: Font = HudStyle.sans(600)
	var mono: Font = HudStyle.mono(700)
	var y: float = PAD
	y += 15.0
	_text(sans_bold, title, Vector2(PAD, y), TITLE_SIZE, HudStyle.TEXT_COLOR, WIDTH - 2.0 * PAD)
	y += 16.0
	_text(sans, subtitle, Vector2(PAD, y), SMALL_SIZE, HudStyle.DIM_COLOR, WIDTH - 2.0 * PAD)
	y += 21.0
	_text(sans_bold, heat, Vector2(PAD, y), HEAT_SIZE, HudStyle.ACCENT_COLOR, WIDTH - 2.0 * PAD - 90.0)
	_text_right(mono, clock, Vector2(GAP_RIGHT, y), HEAT_SIZE, HudStyle.TEXT_COLOR)
	y += 6.0
	for i: int in rows.size():
		var row: Row = rows[i]
		var base: float = y + ROW_HEIGHT - 4.0
		var colour: Color = OUT_COLOR if row.out else HudStyle.TEXT_COLOR
		if row.followed:
			colour = HudStyle.HIGHLIGHT_COLOR
		_text(mono, row.place, Vector2(PLACE_X, base), ROW_SIZE - 1, colour)
		_text(sans_semi, row.code, Vector2(CODE_X, base), SMALL_SIZE - 1, HudStyle.DIM_COLOR)
		_text(sans_semi, row.name, Vector2(NAME_X, base), ROW_SIZE, colour, GOING_RIGHT - NAME_X - 74.0)
		_text_right(sans, row.going, Vector2(GOING_RIGHT, base), SMALL_SIZE, HudStyle.DIM_COLOR)
		var gap_colour: Color = THROUGH_COLOR if row.through else (OUT_COLOR if row.out else colour)
		_text_right(mono, row.gap, Vector2(GAP_RIGHT, base), ROW_SIZE - 1, gap_colour)
		y += ROW_HEIGHT
		if i + 1 == cut_after:
			# The cut: the four above it go through.
			draw_line(Vector2(PAD, y + 1.5), Vector2(WIDTH - PAD, y + 1.5), Color(THROUGH_COLOR, 0.75), 1.5)
			y += 4.0
	if footer != "":
		y += 16.0
		_text(sans, footer, Vector2(PAD, y), SMALL_SIZE - 1, HudStyle.DIM_COLOR, WIDTH - 2.0 * PAD)


func _text(font: Font, words: String, at: Vector2, font_size: int, colour: Color, width: float = -1.0) -> void:
	if words == "":
		return
	# Too long for its room: shortened with a dot (a long name must not run into the next column).
	var shown: String = words
	while width > 0.0 and shown.length() > 3 and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
		shown = shown.left(shown.length() - 2) + "."
	draw_string(font, at, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _text_right(font: Font, words: String, right: Vector2, font_size: int, colour: Color) -> void:
	if words == "":
		return
	var width: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(right.x - width, right.y), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
