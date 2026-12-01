class_name GamepadSteer
extends RefCounted
## Sailing on a gamepad (backlog E07.S04, 1 December 2026). The pad's controls are the sailor's own
## hands and body, directly:
## - left stick sideways: steer, as A and D do, by degrees (the further, the harder; full lock the whole
##   turn rate); RB held with it: the short turn (as Shift). Max tried eight ways and kept this one ("1 is
##   the best"), then "we need the extra short turn with the stick + a button".
## - RT: the arms, pulling the sail in (PlayerController's direct sheet): pressed as far as the sail is
##   sheeted in, let go and the sail goes out. LT: the body, the weight to the back (the weight onto the back
##   foot and the body hanging back; PlayerController.weight_back()); let go, the sailor's own trim. Max,
##   1 December 2026, after a push on the triggers, a sailor who tires and the feet on the triggers: "not
##   anything of this. it needs to control more direct things. the feet pressure is wierd. direct weight
##   shift. arm power. sheet in or something"; then, after LT had hung the body out sideways: "hangout does
##   not work. it needs to be weight to the back". The autopilot does 20 % of both
##   (PlayerController.pad_autopilot_share).
## - right stick: the body's feet in the straps (MouseBody, as the mouse); let go, the middle.
## - A: tack or gybe (Space; the stick chooses as A and D do), and a second A at "flip now"; Y: the next
##   camera; View (Back): reset (R); Start: the menu.
## Nothing here touches the physics, and the AI boards never have a pad.

## The sticks' dead zone, a share of the throw: below it a stick is in the middle (a worn stick never
## rests at exactly 0). Above it the throw counts from 0 again, so there is no jump at the edge.
var dead_zone: float = 0.15
const TRIGGER_DEAD_ZONE: float = 0.05

## The turn grows as the stick's share to this power: a small push trims the course, a big one turns.
## Full lock asks for the whole turn rate of A or D.
const TURN_EXPO: float = 1.6

# --- Rumble ---
## The light motor grows with the nearer of the two fall limits from RUMBLE_FROM of the way; a fall is
## one strong pulse.
var rumble_on: bool = true
const RUMBLE_FROM: float = 0.65
const RUMBLE_MAX_WEAK: float = 0.5
const FALL_PULSE_S: float = 0.45
## A gust's tap: the wind at the sail this many knots above its average of the last GUST_AVERAGE_S (the
## game's gusts are 20 % of the wind by default: about 3.6 kt in 18 kt; estimates for the feel, to tune
## by play), a short light tap, at most one every GUST_COOLDOWN_S.
const GUST_RISE_KT: float = 2.0
const GUST_AVERAGE_S: float = 3.0
const GUST_COOLDOWN_S: float = 3.0
const GUST_PULSE_WEAK: float = 0.45
const GUST_PULSE_S: float = 0.12

# --- What the pad gives (read(), or set by a test with from_input off) ---
## false: read() leaves the sticks alone (the tests and --pad_fake set them).
var from_input: bool = true
var connected: bool = false
var device: int = -1
## The sticks after the dead zone, -1 to 1: x to the right, y toward you (down on the stick).
var left: Vector2 = Vector2.ZERO
var right: Vector2 = Vector2.ZERO
## The triggers, 0 to 1: RT the arms (the sheet), LT the body (the weight to the back).
var arms: float = 0.0
var body: float = 0.0

## The turn asked, -1 (full left) to +1 (full right): what A and D ask (a share of the turn rate).
var turn: float = 0.0

var _rumbling: bool = false
var _pulse_until_ms: int = 0
var _was_fallen: bool = false
## The wind at the sail's recent average (gust_after()), when it was last seen, and the gust taps' pause.
var _wind_average_kt: float = NAN
var _wind_seen_ms: int = 0
var _gust_quiet_s: float = 0.0


## The first connected pad's sticks and triggers (nothing connected: all in the middle, let go).
func read() -> void:
	if not from_input:
		return
	var pads: Array[int] = Input.get_connected_joypads()
	connected = not pads.is_empty()
	if not connected:
		device = -1
		left = Vector2.ZERO
		right = Vector2.ZERO
		arms = 0.0
		body = 0.0
		return
	device = pads[0]
	left = shape_stick(Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y)), dead_zone)
	right = shape_stick(Vector2(Input.get_joy_axis(device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)), dead_zone)
	arms = shape_trigger(Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT))
	body = shape_trigger(Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT))


## A stick with a round dead zone: inside it nothing, outside it the throw from 0 to 1 again.
static func shape_stick(raw: Vector2, zone: float) -> Vector2:
	var length: float = raw.length()
	if length <= zone:
		return Vector2.ZERO
	var share: float = clampf((length - zone) / maxf(1.0 - zone, 0.01), 0.0, 1.0)
	return raw / length * share


static func shape_trigger(raw: float) -> float:
	return clampf((raw - TRIGGER_DEAD_ZONE) / (1.0 - TRIGGER_DEAD_ZONE), 0.0, 1.0)


## The turn this update from the left stick sideways: the further, the harder (TURN_EXPO), full lock the
## whole turn rate. A tack or gybe under way: the stick toward the turn speeds it up and the other way gives
## it up, as A and D do (the controller reads turn the same way then).
func steer() -> void:
	var x: float = left.x
	turn = signf(x) * pow(absf(x), TURN_EXPO)


## The pad shakes near a fall and at one: a light buzz from RUMBLE_FROM of the way to the nearer fall
## limit (Telemetry.lee_fall_share, windward_fall_share), one strong pulse when the sailor falls; and one
## light tap when a gust reaches the sail (gust_arrived()), so the hands feel it coming.
func rumble(fall_share: float, fallen: bool, wind_at_sail_kt: float = NAN) -> void:
	var gust: bool = gust_arrived(wind_at_sail_kt)
	if not connected or device < 0 or not rumble_on:
		_stop_rumble()
		_was_fallen = fallen
		return
	var now_ms: int = Time.get_ticks_msec()
	if fallen and not _was_fallen:
		_pulse(0.4, 1.0, FALL_PULSE_S, now_ms)
	elif gust and not fallen:
		_pulse(GUST_PULSE_WEAK, 0.0, GUST_PULSE_S, now_ms)
	_was_fallen = fallen
	if now_ms < _pulse_until_ms:
		return
	var weak: float = smoothstep(RUMBLE_FROM, 1.0, fall_share) * RUMBLE_MAX_WEAK if not fallen else 0.0
	if weak > 0.02:
		Input.start_joy_vibration(device, weak, 0.0, 0.2)
		_rumbling = true
	else:
		_stop_rumble()


func _pulse(weak: float, strong: float, seconds: float, now_ms: int) -> void:
	Input.start_joy_vibration(device, weak, strong, seconds)
	_pulse_until_ms = now_ms + int(seconds * 1000.0)
	_rumbling = true


## Whether a gust has just reached the sail (rumble(), with the time since the last frame).
func gust_arrived(wind_at_sail_kt: float) -> bool:
	var now_ms: int = Time.get_ticks_msec()
	var dt: float = clampf((now_ms - _wind_seen_ms) / 1000.0, 0.0, 0.5) if _wind_seen_ms > 0 else 0.0
	_wind_seen_ms = now_ms
	return gust_after(wind_at_sail_kt, dt)


## gust_arrived() with the time step given (the tests): the wind at the sail GUST_RISE_KT above its own
## average of the last GUST_AVERAGE_S, at most once every GUST_COOLDOWN_S. NAN (no wind given): never.
func gust_after(wind_at_sail_kt: float, dt: float) -> bool:
	if is_nan(wind_at_sail_kt):
		return false
	_gust_quiet_s = maxf(_gust_quiet_s - dt, 0.0)
	if is_nan(_wind_average_kt):
		_wind_average_kt = wind_at_sail_kt
		return false
	_wind_average_kt = lerpf(_wind_average_kt, wind_at_sail_kt, 1.0 - exp(-dt / GUST_AVERAGE_S))
	if wind_at_sail_kt - _wind_average_kt < GUST_RISE_KT or _gust_quiet_s > 0.0:
		return false
	_gust_quiet_s = GUST_COOLDOWN_S
	return true


func _stop_rumble() -> void:
	if _rumbling and device >= 0:
		Input.stop_joy_vibration(device)
	_rumbling = false


## One line for the F1 panel.
func describe() -> String:
	if not connected:
		return "gamepad: none connected"
	return "gamepad: left %+.2f %+.2f  right %+.2f %+.2f  arms (RT) %.2f  weight back (LT) %.2f  turn %+.2f" % [
		left.x, left.y, right.x, right.y, arms, body, turn]
