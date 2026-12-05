class_name EventBracket
extends Control
## The ladder of the elimination being sailed, drawn as a bracket (B; Max, 28 November 2026: "i want
## to toggle the current bracket with results to see who has to go to who"). Five columns, the
## rounds of EliminationLadder: round 1 (heats 1 to 4), round 2 (5 to 8), the quarter-finals (9 to
## 12), the semi-finals (13, 14), the finals (16 the winners', 15 the losers'). A box per heat:
## - sailed: its order, the first four (through) bright with a green mark, the others dim;
## - on the water now: an orange edge and the order as it is on the water;
## - known but not sailed yet: its eight;
## - not known yet: the seeds who wait in it (a star and their seed) and where the others come from
##   ("top 4 of round 1, heat 1").
## The lines between the boxes show where each heat's first four go: straight on from round 1 to
## round 2 to the quarter-finals, two quarter-finals into a semi-final, and from each semi-final its
## first four to the winners' final (green) and its last four to the losers' final.
## Drawn by itself (_draw), sharp at any window size; EventBroadcast shows it and calls show_ladder().

const COLUMN_WIDTH: float = 196.0
const COLUMN_GAP: float = 30.0
const BOX_GAP: float = 9.0
const PAD: float = 14.0
const BOX_PAD: float = 5.0
const NAME_SIZE: int = 11
const ROW_HEIGHT: float = 13.0
const HEAD_HEIGHT: float = 16.0
const TITLE_HEIGHT: float = 30.0
const COLUMN_TITLE_HEIGHT: float = 18.0
const THROUGH_COLOR: Color = Color(0.45, 0.95, 0.55)
const OUT_COLOR: Color = Color(0.56, 0.62, 0.70)
const WAIT_COLOR: Color = Color(0.82, 0.88, 0.95)
const LINE_COLOR: Color = Color(0.62, 0.74, 0.86, 0.55)
const LIVE_COLOR: Color = HudStyle.HIGHLIGHT_COLOR
const BOX_COLOR: Color = Color(0.11, 0.21, 0.33, 0.95)
const COLUMN_TITLES: PackedStringArray = ["ROUND 1  ·  seeds 33-64", "ROUND 2  ·  + seeds 17-32",
	"QUARTER-FINALS  ·  + seeds 1-16", "SEMI-FINALS", "FINALS"]

var week: EventWeek = null
## The heat on the water and its order now (the ids), shown in its box while it is sailed.
var live_heat: int = 0
var live_order: PackedInt32Array = PackedInt32Array()
## The board at the top left (EventLeaderboard): the bracket keeps to its right when the window is
## wide enough (Max's 3137 x 1263), else it lies over it.
var keep_clear_of: Control = null


func _init() -> void:
	name = "EventBracket"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The ladder of `the_week` with the heat on the water and its order now.
func show_ladder(the_week: EventWeek, heat_now: int, order_now: PackedInt32Array) -> void:
	week = the_week
	live_heat = heat_now
	live_order = order_now
	queue_redraw()


## The bracket's whole size (the panel).
static func panel_size() -> Vector2:
	return Vector2(2.0 * PAD + 5.0 * COLUMN_WIDTH + 4.0 * COLUMN_GAP,
		2.0 * PAD + TITLE_HEIGHT + COLUMN_TITLE_HEIGHT + 4.0 * box_height() + 3.0 * BOX_GAP)


static func box_height() -> float:
	return HEAD_HEIGHT + 8.0 * ROW_HEIGHT + 2.0 * BOX_PAD


## Each heat's box, inside the panel (its top left at 0, 0).
static func box_rects() -> Dictionary[int, Rect2]:
	var rects: Dictionary[int, Rect2] = {}
	var top: float = PAD + TITLE_HEIGHT + COLUMN_TITLE_HEIGHT
	var h: float = box_height()
	var step: float = h + BOX_GAP
	for column: int in 3:
		var x: float = PAD + column * (COLUMN_WIDTH + COLUMN_GAP)
		for row: int in 4:
			rects[1 + column * 4 + row] = Rect2(x, top + row * step, COLUMN_WIDTH, h)
	var semi_x: float = PAD + 3.0 * (COLUMN_WIDTH + COLUMN_GAP)
	# A semi-final level with the middle of its two quarter-finals.
	rects[13] = Rect2(semi_x, top + 0.5 * step, COLUMN_WIDTH, h)
	rects[14] = Rect2(semi_x, top + 2.5 * step, COLUMN_WIDTH, h)
	var final_x: float = PAD + 4.0 * (COLUMN_WIDTH + COLUMN_GAP)
	var middle: float = top + 1.5 * step + 0.5 * h
	rects[EliminationLadder.WINNERS_FINAL] = Rect2(final_x, middle - h - BOX_GAP, COLUMN_WIDTH, h)
	rects[EliminationLadder.LOSERS_FINAL] = Rect2(final_x, middle + BOX_GAP, COLUMN_WIDTH, h)
	return rects


## One line of a heat's box.
class Line:
	var place: String = ""
	var words: String = ""
	var colour: Color = Color.WHITE
	var through: bool = false   ## the green mark in front


## What a heat's box says: its lines (8 or fewer) and its head ("Round 1, heat 1", "LIVE").
func box_lines(heat: int) -> Array[Line]:
	var lines: Array[Line] = []
	if week == null or week.ladder == null:
		return lines
	var ladder: EliminationLadder = week.ladder
	var result: PackedInt32Array = ladder.result_of(heat)
	var finals: bool = heat >= EliminationLadder.LOSERS_FINAL
	if not result.is_empty() or (heat == live_heat and not live_order.is_empty()):
		var order: PackedInt32Array = result if not result.is_empty() else live_order
		for i: int in order.size():
			var line: Line = Line.new()
			line.place = str(i + 1)
			line.words = _short(order[i]) + _seed_mark(heat, order[i])
			var through: bool = finals or i < EliminationLadder.THROUGH
			line.through = through and not finals
			line.colour = HudStyle.TEXT_COLOR if through else OUT_COLOR
			lines.append(line)
		return lines
	var sailors: PackedInt32Array = ladder.sailors_in(heat)
	if not sailors.is_empty():
		for id: int in sailors:
			var line: Line = Line.new()
			line.words = _short(id) + _seed_mark(heat, id)
			line.colour = WAIT_COLOR
			lines.append(line)
		return lines
	# Not known yet: the seeds who wait here, and where the others come from.
	for id: int in ladder.fresh_in(heat):
		var line: Line = Line.new()
		line.place = "★"
		line.words = _short(id) + _seed_mark(heat, id)
		line.colour = WAIT_COLOR
		lines.append(line)
	for earlier: int in EliminationLadder.fed_from(heat):
		var line: Line = Line.new()
		var which: String = "5th-8th" if heat == EliminationLadder.LOSERS_FINAL else "top 4"
		line.words = "%s of %s" % [which, short_heat_name(earlier)]
		line.colour = OUT_COLOR
		lines.append(line)
	return lines


## The ladder as text, one heat a line (for the tests and the log).
func text() -> String:
	var out: PackedStringArray = PackedStringArray()
	for heat: int in range(1, EliminationLadder.HEATS + 1):
		var words: PackedStringArray = PackedStringArray()
		for line: Line in box_lines(heat):
			words.append(("%s %s" % [line.place, line.words]).strip_edges())
		out.append("%s: %s" % [EliminationLadder.heat_name(heat), ", ".join(words)])
	return "\n".join(out)


## "R1 heat 2", "QF 3", "SF 1".
static func short_heat_name(heat: int) -> String:
	if heat <= 8:
		return "R%d heat %d" % [EliminationLadder.round_of(heat), heat]
	if heat <= 12:
		return "QF %d" % (heat - 8)
	if heat <= 14:
		return "SF %d" % (heat - 12)
	return "losers' final" if heat == EliminationLadder.LOSERS_FINAL else "winners' final"


## A sailor's surname (the first name left out: the boxes are narrow).
func _short(id: int) -> String:
	var full: String = week.roster.sailor(id).name
	var space: int = full.find(" ")
	return full.substr(space + 1) if space >= 0 else full


## A seed who comes into this heat fresh: his seed after his name ("  s5").
func _seed_mark(heat: int, id: int) -> String:
	if EliminationLadder.round_of(heat) == 1 or not week.ladder.fresh_in(heat).has(id):
		return ""
	return "  s%d" % (week.ladder.seeds.find(id) + 1)


func _draw() -> void:
	if week == null or week.ladder == null:
		return
	var panel: Vector2 = panel_size()
	var origin: Vector2 = ((size - panel) * 0.5).floor()
	origin.y = maxf(origin.y - 20.0, Hud.MARGIN)
	if keep_clear_of != null and keep_clear_of.is_visible_in_tree():
		var clear_x: float = (get_global_transform().affine_inverse() * keep_clear_of.get_global_rect().end).x + 12.0
		if clear_x + panel.x <= size.x - Hud.MARGIN:
			origin.x = maxf(origin.x, clear_x)
	var style: StyleBoxFlat = HudStyle.card(PAD)
	style.bg_color = Color(style.bg_color, 0.95)
	draw_style_box(style, Rect2(origin, panel))
	var bold: Font = HudStyle.sans(700)
	var sans: Font = HudStyle.sans(500)
	var semi: Font = HudStyle.sans(600)
	draw_string(bold, origin + Vector2(PAD, PAD + 17.0), "%s  ·  ELIMINATION %d OF %d  ·  THE LADDER" % [week.title.to_upper(), week.elimination, week.total_eliminations()],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 15, HudStyle.TEXT_COLOR)
	var legend: String = "green: through   ·   ★ / s5: a seed coming in   ·   orange: on the water   ·   B: close"
	var legend_width: float = sans.get_string_size(legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(sans, origin + Vector2(panel.x - PAD - legend_width, PAD + 16.0), legend, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HudStyle.DIM_COLOR)
	for column: int in 5:
		var at: Vector2 = origin + Vector2(PAD + column * (COLUMN_WIDTH + COLUMN_GAP), PAD + TITLE_HEIGHT + 11.0)
		draw_string(semi, at, COLUMN_TITLES[column], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HudStyle.ACCENT_COLOR)
	var rects: Dictionary[int, Rect2] = box_rects()
	_draw_links(rects, origin)
	for heat: int in rects:
		_draw_box(heat, Rect2(rects[heat].position + origin, rects[heat].size), bold, semi)


## The lines from each heat to the heat its sailors go to.
func _draw_links(rects: Dictionary[int, Rect2], origin: Vector2) -> void:
	for heat: int in range(1, 15):
		var from: Rect2 = rects[heat]
		var start: Vector2 = origin + Vector2(from.end.x, from.get_center().y)
		var lit: bool = heat == live_heat
		if heat <= 12:
			var target: Rect2 = rects[EliminationLadder.goes_to(heat)]
			var end: Vector2 = origin + Vector2(target.position.x, target.get_center().y)
			var colour: Color = LIVE_COLOR if lit else LINE_COLOR
			if is_equal_approx(start.y, end.y):
				_arrow([start, end], colour)
			else:
				var mid_x: float = start.x + COLUMN_GAP * 0.5
				_arrow([start, Vector2(mid_x, start.y), Vector2(mid_x, end.y), end], colour)
			continue
		# A semi-final: its first four to the winners' final, its last four to the losers' final.
		var mid: float = start.x + COLUMN_GAP * 0.5
		var winners: Rect2 = rects[EliminationLadder.WINNERS_FINAL]
		var losers: Rect2 = rects[EliminationLadder.LOSERS_FINAL]
		var up: Vector2 = origin + Vector2(winners.position.x, winners.get_center().y + (-12.0 if heat == 13 else 12.0))
		var down: Vector2 = origin + Vector2(losers.position.x, losers.get_center().y + (-12.0 if heat == 13 else 12.0))
		_arrow([start + Vector2(0, -4), Vector2(mid - 3.0, start.y - 4.0), Vector2(mid - 3.0, up.y), up], Color(THROUGH_COLOR, 0.7) if not lit else LIVE_COLOR)
		_arrow([start + Vector2(0, 4), Vector2(mid + 3.0, start.y + 4.0), Vector2(mid + 3.0, down.y), down], LINE_COLOR if not lit else LIVE_COLOR)


func _arrow(points: Array[Vector2], colour: Color) -> void:
	draw_polyline(PackedVector2Array(points), colour, 1.5, true)
	var tip: Vector2 = points[points.size() - 1]
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-6.0, -3.5), tip + Vector2(-6.0, 3.5)]), colour)


func _draw_box(heat: int, rect: Rect2, bold: Font, semi: Font) -> void:
	var live: bool = heat == live_heat
	var sailed: bool = not week.ladder.result_of(heat).is_empty()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = BOX_COLOR
	box.set_corner_radius_all(5)
	box.set_border_width_all(2 if live else 1)
	box.border_color = LIVE_COLOR if live else (Color(THROUGH_COLOR, 0.45) if sailed else Color(1, 1, 1, 0.12))
	draw_style_box(box, rect)
	var head: String = EliminationLadder.heat_name(heat)
	if heat <= 8:
		head = "Heat %d" % heat
	if live:
		head += "   ·   LIVE"
	draw_string(bold, rect.position + Vector2(BOX_PAD + 2.0, BOX_PAD + 11.0), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
		LIVE_COLOR if live else HudStyle.ACCENT_COLOR)
	var y: float = rect.position.y + BOX_PAD + HEAD_HEIGHT
	for line: Line in box_lines(heat):
		var base: float = y + ROW_HEIGHT - 3.0
		if line.through:
			draw_rect(Rect2(rect.position.x + 3.0, y + 2.0, 2.5, ROW_HEIGHT - 3.0), THROUGH_COLOR)
		if line.place != "":
			draw_string(semi, Vector2(rect.position.x + BOX_PAD + 4.0, base), line.place, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, line.colour)
		draw_string(semi, Vector2(rect.position.x + BOX_PAD + 20.0, base), line.words, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, line.colour)
		y += ROW_HEIGHT
