class_name SailGauge
extends Control
## The gamepad's arms and body on the screen (backlog E07.S04; Max, 1 December 2026: "direct weight shift.
## arm power. sheet in"). Shown while the pad sheets (PlayerController.sail_trim()):
## - the sail's trim against the trim that drives the most now: a bar with the right trim in the middle,
##   too loose to the left (the sail luffs: pull in, RT), too tight to the right (it stalls: let out); the
##   marker green near the middle, orange and red further off;
## - ARMS: how far RT pulls the sail in, and how far the sail is in after the hands let it slip;
## - WEIGHT BACK: how far LT puts the weight to the back, and the share of the weight on the back foot now
##   (the feet work only planing in the straps: otherwise the card says so).
## The HUD (hud.gd) shows it beside the push gauge.

const GAUGE_SIZE: Vector2 = Vector2(270.0, 134.0)
## The trim bar: a sheet this far off the best (in sheet units) is the bar's end.
const TRIM_FULL_SCALE: float = 0.3
## Within this much of the best the trim counts as right (green).
const TRIM_RIGHT: float = 0.06
const TRIM_NEAR: float = 0.15
const RIGHT_COLOR: Color = Color(0.35, 0.9, 0.45)
const NEAR_COLOR: Color = Color(1.0, 0.7, 0.25)
const OFF_COLOR: Color = Color(1.0, 0.35, 0.3)
const ARMS_COLOR: Color = Color(0.3, 0.84, 0.95)
const BODY_COLOR: Color = Color(1.0, 0.76, 0.22)
const BAR_HEIGHT: float = 5.0

## The trim against the best (negative too loose), NAN hides the gauge; and how far the hands let the sail
## slip because the body cannot hold it (PlayerController.ease): then the word is "overpowered".
var trim: float = NAN
var slip: float = 0.0
## The autopilot's share of the sail and the body (PlayerController.pad_autopilot_share), beside the title.
var autopilot: float = 0.0
## The slip from which the gauge says "overpowered".
const SLIP_SHOWN: float = 0.04
## RT and the sheet the sail is at; LT's reach and the share of it in use (0 to 1 each).
var arms: float = 0.0
var sheet: float = 0.0
var weight_back: float = 0.0
var back_foot: float = 0.5
var feet_work: bool = true
var _drawn: Array = []
var _card: StyleBoxFlat = HudStyle.card()


func _init() -> void:
	custom_minimum_size = GAUGE_SIZE
	size = GAUGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## This frame's numbers (NAN trim hides the gauge): the trim against the best, RT, the sheet, LT's reach
## and the share of the reach in use.
func set_sail(trim_now: float, arms_now: float, sheet_now: float, weight_back_now: float, back_foot_now: float, feet_work_now: bool, slip_now: float = 0.0, autopilot_now: float = 0.0) -> void:
	trim = trim_now
	slip = slip_now
	autopilot = autopilot_now
	visible = not is_nan(trim_now)
	if not visible:
		return
	arms = arms_now
	sheet = sheet_now
	weight_back = weight_back_now
	back_foot = back_foot_now
	feet_work = feet_work_now
	var now: Array = [roundi(autopilot * 100.0), slip > SLIP_SHOWN, snappedf(trim, 0.01), roundi(arms * 100.0), roundi(sheet * 100.0), roundi(weight_back * 100.0), roundi(back_foot * 100.0), feet_work]
	if now != _drawn:
		_drawn = now
		queue_redraw()


## The trim in words: "pull in" (too loose), "right", "let out" (too tight).
static func trim_word(value: float) -> String:
	if absf(value) <= TRIM_RIGHT:
		return "right"
	return "pull in" if value < 0.0 else "let out"


static func trim_colour(value: float) -> Color:
	var off: float = absf(value)
	if off <= TRIM_RIGHT:
		return RIGHT_COLOR
	return NEAR_COLOR if off <= TRIM_NEAR else OFF_COLOR


func _draw() -> void:
	draw_style_box(_card, Rect2(Vector2.ZERO, size))
	var font: Font = HudStyle.sans(700)
	draw_string(font, Vector2(14.0, 24.0), "SAIL", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HudStyle.DIM_COLOR)
	if autopilot > 0.0:
		draw_string(HudStyle.sans(500), Vector2(56.0, 24.0), "autopilot %d %%" % roundi(autopilot * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HudStyle.DIM_COLOR)
	var colour: Color = trim_colour(trim)
	var word: String = trim_word(trim)
	if slip > SLIP_SHOWN:
		# The sail slips out of the hands: the body cannot hold it (hang out more, or let it out a little).
		word = "overpowered"
		colour = OFF_COLOR
	draw_string(font, Vector2(size.x - 124.0, 24.0), word, HORIZONTAL_ALIGNMENT_RIGHT, 110.0, 14, colour)
	# The trim bar: luffing on the left, stalled on the right, the right trim in the middle.
	var bar: Rect2 = Rect2(14.0, 34.0, size.x - 28.0, 12.0)
	draw_rect(bar, Color(1.0, 1.0, 1.0, 0.12))
	var middle: float = bar.position.x + bar.size.x * 0.5
	var right_band: float = bar.size.x * 0.5 * TRIM_RIGHT / TRIM_FULL_SCALE
	draw_rect(Rect2(middle - right_band, bar.position.y, right_band * 2.0, bar.size.y), Color(RIGHT_COLOR, 0.35))
	var x: float = middle + clampf(trim / TRIM_FULL_SCALE, -1.0, 1.0) * bar.size.x * 0.5
	draw_rect(Rect2(x - 3.0, bar.position.y - 3.0, 6.0, bar.size.y + 6.0), colour)
	var small: Font = HudStyle.sans(500)
	draw_string(small, Vector2(bar.position.x, bar.end.y + 13.0), "luffs", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, HudStyle.DIM_COLOR)
	draw_string(small, Vector2(bar.end.x - 60.0, bar.end.y + 13.0), "stalls", HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 11, HudStyle.DIM_COLOR)
	# ARMS (RT) and HANG OUT (LT).
	_row(font, small, 76.0, "ARMS  RT", arms, sheet, "sail in %d %%" % roundi(sheet * 100.0), ARMS_COLOR)
	var note: String = "back foot %d %%" % roundi(back_foot * 100.0) if feet_work else "plane in the straps"
	_row(font, small, 110.0, "WEIGHT BACK  LT", weight_back, back_foot, note, BODY_COLOR)


## A row: its title, a bar for the trigger with a thin mark at what the board does with it, and a note.
func _row(font: Font, small: Font, top: float, title: String, value: float, mark: float, note: String, colour: Color) -> void:
	draw_string(font, Vector2(14.0, top), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, colour)
	draw_string(small, Vector2(size.x - 144.0, top), note, HORIZONTAL_ALIGNMENT_RIGHT, 130.0, 11, HudStyle.DIM_COLOR)
	var bar: Rect2 = Rect2(14.0, top + 6.0, size.x - 28.0, BAR_HEIGHT)
	draw_rect(bar, Color(1.0, 1.0, 1.0, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(value, 0.0, 1.0), BAR_HEIGHT)), colour)
	var at: float = bar.position.x + bar.size.x * clampf(mark, 0.0, 1.0)
	draw_line(Vector2(at, bar.position.y - 3.0), Vector2(at, bar.end.y + 3.0), Color.WHITE, 2.0)
