class_name SettingsValues
extends RefCounted
## Everything the player can change in the settings menu, with its default, its range, how
## it is saved to a file (ConfigFile) and how it becomes the physics' own config resources
## (a WindConfig and a WaveSetConfig). Plain data with no nodes, so the unit tests can check
## it (tests/unit/test_game_settings.gd). The autoload GameSettings (game_settings.gd) holds
## the one copy the game uses.
##
## The wind and the waves start from the default config files (res://config/wind_default.tres
## and waves_default.tres) and only change the numbers the menu offers; those files are
## never written to (the tests and the validation suite load them).

## The sea states the menu offers. Flat is water without waves; Swell is the default wave
## set; the two chops are the sets used in the physics sessions (PROGRESS_LOG.md, Session 37);
## From the wind makes the chop from the wind speed, the fetch and the depth (WindWaves).
## New presets go at the end: the settings file stores the number.
enum WavePreset { FLAT, SWELL, MEDIUM_CHOP, STRONG_CHOP, FROM_WIND }

const WIND_DEFAULT_PATH: String = "res://config/wind_default.tres"
const WAVES_DEFAULT_PATH: String = "res://config/waves_default.tres"

## The chop presets change the chop waves of the default set (the 7 m long chop, the 3.5 m
## chop and the 1.8 m ripple, in that order); the 14 m swell stays. Each steepness is the
## physical one for that wave (2 pi x amplitude / wavelength), as in the matrix runs of
## Session 37.
const MEDIUM_CHOP_AMPLITUDES_M: Array[float] = [0.04, 0.015, 0.006]
const MEDIUM_CHOP_STEEPNESS: Array[float] = [0.036, 0.027, 0.021]
const STRONG_CHOP_AMPLITUDES_M: Array[float] = [0.06, 0.03, 0.012]
const STRONG_CHOP_STEEPNESS: Array[float] = [0.054, 0.054, 0.042]

## The ranges the menu's sliders allow (a hand-edited file is clamped to them too).
## The in-game screen's size (ui_scale): from three quarters to one and a half of its own.
const UI_SCALE_MIN: float = 0.75
const UI_SCALE_MAX: float = 1.5
const WIND_SPEED_MIN_KT: float = 4.0
const WIND_SPEED_MAX_KT: float = 35.0
const GUST_INTENSITY_MIN: float = 0.05
const GUST_INTENSITY_MAX: float = 0.5
const GUST_PERIOD_MIN_S: float = 3.0
const GUST_PERIOD_MAX_S: float = 30.0
const SHIFT_MIN_DEG: float = 2.0
const SHIFT_MAX_DEG: float = 45.0
const SHIFT_PERIOD_MIN_S: float = 15.0
const SHIFT_PERIOD_MAX_S: float = 300.0
const WAVE_SCALE_MIN: float = 0.5
const WAVE_SCALE_MAX: float = 2.0
## The swell's own height scale: 0 is no swell (a lake), 3 a big one.
const SWELL_SCALE_MIN: float = 0.0
const SWELL_SCALE_MAX: float = 3.0
## The lake's own waves' height multiplier (lake_wave_scale): from half to twice the growth law's.
const LAKE_WAVE_SCALE_MIN: float = 0.5
const LAKE_WAVE_SCALE_MAX: float = 2.0
## The lake's wind multiplier (lake_wind_scale, MapWind's range): 0.4 to 2 times the map's measured day
## (at 14:30 about 7 to 36 kt at 10 m).
const LAKE_WIND_SCALE_MIN: float = MapWind.LAKE_WIND_SCALE_MIN
const LAKE_WIND_SCALE_MAX: float = MapWind.LAKE_WIND_SCALE_MAX
## How far the chop may be turned from straight downwind, degrees either way.
const CHOP_OFFSET_MAX_DEG: float = 90.0
## How far the waves of a group are spread around its direction: 0 is every wave straight
## along it (long, parallel crests), 1 the default file's spread (the chop up to 55 degrees
## off, the swell 12: a jumbled sea that looks as if the waves ignore the wind). The default
## is narrow: the sea visibly runs with the wind (Max, Session 67).
const WAVE_SPREAD_MIN: float = 0.0
const WAVE_SPREAD_MAX: float = 1.0
const WAVE_SPREAD_DEFAULT: float = 0.25
## The fetch of the From the wind sea: the open water upwind, km.
const FETCH_MIN_KM: float = 0.2
const FETCH_MAX_KM: float = 20.0
## The water depth of the From the wind sea, m. The top of the range means deep water:
## 20 m is deep for every wave this menu can make.
const DEPTH_MIN_M: float = 0.5
const DEPTH_DEEP_M: float = 20.0
## The sum of the steepness of all waves is kept below this, so the crests never fold over
## (section 9.8), however the menu's scales are set.
const MAX_TOTAL_STEEPNESS: float = 0.9
const RENDER_SCALE_MIN: float = 0.5
const RENDER_SCALE_MAX: float = 1.0
## The player's fin stiffness against the measured fin's (FinConfig.stiffness_factor): 1 is the
## F-Hot 37 cm carbon slalom fin of the flex test, 4 a fin a quarter as bendy.
const FIN_STIFFNESS_MIN: float = 0.5
const FIN_STIFFNESS_MAX: float = 4.0
## Frame-rate caps the menu offers; 0 means no cap.
const FPS_CAPS: Array[int] = [0, 30, 60, 120, 144]
## The body on the mouse (package B, MouseBody): the ranges of its sliders. The toes and heels: the
## share of a full press the mouse asks at the end of its travel (a full press turns the board 10
## degrees past the technique's bank); the back foot: the share of the weight it moves onto a strap (both up to all of it, Max's "more" of 6 November 2026,
## and down to a quarter for a gentler mouse); the travel the mouse moves from one end to the other
## (the design: about 300 px); the spring's time back to the middle (the design: 1 to 2 s).
const BODY_SHARE_MIN: float = 0.25
const BODY_SHARE_MAX: float = 1.0
const BODY_TRAVEL_MIN_PX: float = 100.0
const BODY_TRAVEL_MAX_PX: float = 800.0
const BODY_SPRING_MIN_S: float = 0.5
const BODY_SPRING_MAX_S: float = 4.0
## The push on the mouse (MouseBody.push_on_mouse): one notch of the wheel moves the push this much,
## from 5 % (fine) to 25 % (a quarter of the dial a notch).
const BODY_PUSH_STEP_MIN: float = 0.05
const BODY_PUSH_STEP_MAX: float = 0.25
## The gamepad sticks' dead zone (a share of the throw).
const PAD_DEAD_ZONE_MIN: float = 0.05
const PAD_DEAD_ZONE_MAX: float = 0.35

# --- Wind (section "wind" in the file) ---
## Wind speed at 10 m height, knots (what a forecast says).
var wind_speed_kt: float
## Compass bearing the wind comes FROM, degrees: 0 = North, 90 = East, 270 = West.
var wind_from_deg: float
var gusts_enabled: bool
## Gust strength as a fraction of the wind speed (0.2 = up to about 20 % stronger and weaker).
var gust_intensity: float
var gust_period_s: float
var shifts_enabled: bool
## The largest swing of the wind direction, degrees either way.
var max_shift_deg: float
var shift_period_s: float
## Lake Silvaplana's wind times this (MapWind.set_lake_wind_scale(); 1 = the map's measured day, the
## open water's wind above does not count there). The command line's --lake_wind_scale=<x> overrides it.
## In the [wind] section, so a LAN guest sails the host's.
var lake_wind_scale: float

# --- Waves (section "waves") ---
var waves_enabled: bool
var wave_preset: WavePreset
## Multiplies the height (and with it the steepness) of every wave of the preset.
var wave_height_scale: float
## true: the swell follows the wind (at the default file's offset); false: it comes from
## swell_from_deg.
var swell_follows_wind: bool
## Compass bearing the swell comes FROM when it does not follow the wind, degrees.
var swell_from_deg: float
## Multiplies the height (and the steepness) of the swell only, on top of wave_height_scale.
var swell_height_scale: float
## The chop's direction as an offset from straight downwind (or from its bearing's travel
## direction), degrees (positive = clockwise).
var chop_offset_deg: float
## true: the chop follows the wind; false: it comes from chop_from_deg, whatever the wind does.
var chop_follows_wind: bool
## Compass bearing the chop comes FROM when it does not follow the wind, degrees.
var chop_from_deg: float
## The waves' spread around their group's direction, WAVE_SPREAD_MIN to WAVE_SPREAD_MAX.
var wave_spread: float
## From the wind: the open water upwind (km) and the depth (m; DEPTH_DEEP_M = deep water).
var fetch_km: float
var water_depth_m: float
## Where the place has its own waves (Lake Silvaplana: grown by the map's wind over the fetch,
## PHYSICS_SPEC.md 9.17), sail on those instead of the waves above (WaveSetConfig.place_waves).
## Off: the waves above everywhere, as before.
var lake_waves: bool
## The lake's own waves' height times this (1 = the growth law's, PHYSICS_SPEC.md 9.18): for the
## autopilot's training on higher waves. The command line's --lake_wave_scale=<x> overrides it.
var lake_wave_scale: float

# --- Sailing (section "sailing") ---
var control_mode: PlayerController.Mode
var auto_sheet: bool
## Compass heading of the board at the start, degrees (180 = South: a beam reach in a West wind).
var start_heading_deg: float
var start_camera: CameraRig.Mode
## The HUD's detail panel (F1) is shown when a run starts.
var show_hud_panel: bool
## The strip without the speed and the wind at the sail (UI1, GD6): read the water instead.
var sailor_view: bool
## The follow camera low and close behind the board, the water ahead in view (GR4).
var camera_close: bool
## The small map's size (Max, 6 November 2026): its longer side as a share of the window's height,
## percent (MiniMap.SIZE_MIN_PERCENT to SIZE_MAX_PERCENT). Applies at once, also while sailing.
var minimap_size_percent: float
## How much stiffer the player's fin is than the measured one (PH43; FinConfig.stiffness_factor).
var fin_stiffness: float
## The interactive tacks and gybes (Max, 6 November 2026; PlayerController): the turn follows A and
## D (turn_follows_key), the mouse body carves the turn (body_in_manoeuvres) and a second Space puts
## the rig across (flip_on_cue). Each on by default, so Max can switch them off to compare.
var manoeuvre_turn_with_keys: bool
var manoeuvre_body_carves: bool
var manoeuvre_flip_on_cue: bool
## The recovery reflex of the autopilot work (PlayerController.reflex_on: near a fall the hands ease
## fast, the steering bears away, the heels flatten the board) on the player's board, as a switch so
## Max can compare. Since the night of 6 November 2026 the reflex fades away at low speed (nothing at
## walking pace) and no longer steps the sailor forward: with the body on the mouse it had eased the
## sail on a reach and kept the board off the plane. The AI fleet's boards have it whatever this says.
var recovery_reflex: bool
## The night training's steering numbers on the player's board (PlayerController.NIGHT_TUNING;
## 7 November 2026). Off: the numbers the AI fleet sails with.
var night_tuning: bool
## The balance stance on the player's board (the physics realism audit, 7 November 2026, finding B):
## the sailor steps back for a nose driven down by the rig while getting going. Off by default, to test.
var balance_stance: bool

# --- The body on the mouse (section "body"; package B, ROADMAP GP2, an experiment) ---
## The mouse is the sailor's body while sailing (MouseBody). Off by default: it is an experiment.
var mouse_body: bool
## Max's open choices (GD7), the lead's recommendation the default: the mouse stays where you put it
## (MouseBody.Centre), and the board rolls the way the mouse moves (MouseBody.Sideways).
var body_centre: int
var body_spring_s: float
var body_sideways: int
## Whether the far side goes on past flat to the windward rail down.
var body_windward_rail: bool
## The ranges (the feet's press, GP2): the share of a full press of the toes or the heels at the end
## of the travel; the share of the weight the back or the front foot takes there; the
## mouse travel from end to end, pixels.
var body_toes_share: float
var body_weight_share: float
var body_travel_px: float
## 1: the feet still hold the rail for you; 2: they correct slowly and your hand holds it.
var body_level: int
## The push on the mouse as well (MouseBody.PushOnMouse: 0 off, 1 the wheel, 2 the wheel and the left
## button's burst; the lead's recommendation, 2, the default, so the push is on the mouse whenever the
## body is), and the wheel's step (a share of the dial a notch).
var body_push_on_mouse: int
var body_push_step: float

# --- The gamepad (section "gamepad"; backlog E07.S04, 1 December 2026) ---
## Whether the right stick is the body (even with the mouse body off); whether the pad shakes near a
## fall; the sticks' dead zone; how much of the sail and the body the autopilot does with the pad
## (PlayerController.pad_autopilot_share).
var pad_body: bool
var pad_autopilot_share: float
var pad_rumble: bool
var pad_dead_zone: float

# --- Graphics (section "graphics") ---
var fullscreen: bool
var vsync: bool
## Anti-aliasing: 0 off, 1 = 2x, 2 = 4x, 3 = 8x (the values of Viewport.MSAA).
var msaa: int
## The 3D picture is drawn at this fraction of the window's resolution (faster below 1).
var render_scale: float
## Sun shadows: 0 off, 1 low, 2 medium, 3 high.
var shadow_quality: int
## Frames per second at most, 0 = no cap.
var max_fps: int
## How far the game draws things in full (DrawDistance.Level: 0 near, 1 normal, 2 far, 3 very far).
var draw_distance: int
## The in-game screen's size on top of the window's own scaling (Hud.ui_scale: the race screen, the
## gauges, the mini-map and the keys), UI_SCALE_MIN to UI_SCALE_MAX; 1 = as laid out.
var ui_scale: float
## The sailor with a real body, hands, feet and the race kit (SkinnedSailor, graphics overhaul F2.2); off:
## the simple figure of capsules (WindsurferNode.detailed_sailor).
var detailed_sailor: bool

# --- Audio (section "audio") ---
## Master volume, 0 (silent) to 1 (full).
var master_volume: float
## The volume of each group of sounds, 0 to 1, on top of the master (audio/game_audio.gd):
## the wind in the ears, the water (lapping, hiss, splashes), the sail (flapping, the tack).
var wind_volume: float
var water_volume: float
var sail_volume: float
## The commentary's voice (watch mode's commentator, CommentaryVoice), 0 to 1, on top of the master.
var commentary_volume: float

# --- The gear (section "gear") ---
## The gear the player sails, as GearItem ids ("savanna_slalom_8_0"; Game/gear/). An unknown id
## sails the default item of its kind (GearChoice.from_settings()).
var gear_board: String
var gear_sail: String
var gear_fin: String

# --- The start menu (section "menu") ---
## The play option chosen last time (0 open water, 1 Silvaplana fly-over, 2 wind viewer,
## 3 sailing on Lake Silvaplana: StartMenu.PlayOption).
var last_play_option: int

# LAN multiplayer (the start menu's "Play with a friend" page)
## The name the other player sees; empty: the PC's user name.
var lan_name: String
## The host's address typed last on the Join page.
var lan_address: String


func _init() -> void:
	reset_to_defaults()


## Puts every setting back to its default. The wind's defaults are the ones in the default
## wind file, so the menu and the physics start from the same numbers.
func reset_to_defaults() -> void:
	var wind: WindConfig = load(WIND_DEFAULT_PATH)
	wind_speed_kt = wind.speed_kt
	wind_from_deg = wind.from_bearing_deg
	gusts_enabled = wind.gusts_enabled
	gust_intensity = wind.gust_intensity
	gust_period_s = wind.gust_period_s
	lake_wind_scale = 1.0
	shifts_enabled = wind.shifts_enabled
	max_shift_deg = wind.max_shift_deg
	shift_period_s = wind.shift_period_s

	var waves: WaveSetConfig = load(WAVES_DEFAULT_PATH)
	waves_enabled = true
	wave_preset = WavePreset.SWELL
	wave_height_scale = 1.0
	swell_follows_wind = waves.swell_relative_to_wind
	swell_from_deg = waves.swell_from_deg
	swell_height_scale = 1.0
	chop_offset_deg = waves.chop_offset_deg
	chop_follows_wind = waves.chop_relative_to_wind
	chop_from_deg = waves.chop_from_deg
	wave_spread = WAVE_SPREAD_DEFAULT
	fetch_km = 3.0
	water_depth_m = DEPTH_DEEP_M
	lake_waves = true
	lake_wave_scale = 1.0

	control_mode = PlayerController.Mode.BEGINNER
	auto_sheet = true
	start_heading_deg = 180.0
	start_camera = CameraRig.Mode.FOLLOW
	show_hud_panel = true
	sailor_view = true
	camera_close = true
	minimap_size_percent = MiniMap.SIZE_DEFAULT_PERCENT
	fin_stiffness = 1.0
	manoeuvre_turn_with_keys = true
	manoeuvre_body_carves = true
	manoeuvre_flip_on_cue = true
	recovery_reflex = true
	night_tuning = true
	balance_stance = false

	mouse_body = false
	body_centre = MouseBody.Centre.STAYS
	body_spring_s = 1.5
	body_sideways = MouseBody.Sideways.AS_SEEN
	body_windward_rail = false
	body_toes_share = 1.0
	body_weight_share = 1.0
	body_travel_px = 300.0
	body_level = 1
	body_push_on_mouse = MouseBody.PushOnMouse.WHEEL_AND_BUTTON
	body_push_step = 0.1

	pad_body = true
	pad_autopilot_share = 0.2
	pad_rumble = true
	pad_dead_zone = 0.15

	fullscreen = false
	vsync = true
	msaa = 0
	render_scale = 1.0
	shadow_quality = 2
	max_fps = 0
	draw_distance = DrawDistance.Level.NORMAL
	ui_scale = 1.0
	detailed_sailor = true

	master_volume = 1.0
	wind_volume = 1.0
	water_volume = 1.0
	sail_volume = 1.0
	commentary_volume = 1.0
	gear_board = GearCatalogue.DEFAULT_BOARD_ID
	gear_sail = GearCatalogue.DEFAULT_SAIL_ID
	gear_fin = GearCatalogue.DEFAULT_FIN_ID
	last_play_option = 0
	lan_name = ""
	lan_address = ""


# --- The physics' config resources ---------------------------------------------------

## A new WindConfig for the simulation: the default wind file with the menu's numbers.
func build_wind_config() -> WindConfig:
	var base: WindConfig = load(WIND_DEFAULT_PATH)
	# A copy, so the default file (cached and shared by everything that loads it) is not changed.
	var config: WindConfig = base.duplicate(true)
	apply_wind_to(config)
	return config


## Writes the menu's wind numbers into an existing WindConfig (also used to change the wind
## of a running simulation from the pause menu).
func apply_wind_to(config: WindConfig) -> void:
	config.speed_kt = wind_speed_kt
	config.from_bearing_deg = wind_from_deg
	config.gusts_enabled = gusts_enabled
	config.gust_intensity = gust_intensity
	config.gust_period_s = gust_period_s
	config.shifts_enabled = shifts_enabled
	config.max_shift_deg = max_shift_deg
	config.shift_period_s = shift_period_s


## A new WaveSetConfig for the simulation and the ocean: the default wave set, changed to
## the chosen preset, directions and heights.
func build_wave_set_config() -> WaveSetConfig:
	var base: WaveSetConfig = load(WAVES_DEFAULT_PATH)
	# duplicate(true) also copies the waves inside the set, so the numbers below change the
	# copy only, never the default file's waves.
	var config: WaveSetConfig = base.duplicate(true)
	config.enable_waves = waves_enabled and wave_preset != WavePreset.FLAT
	config.place_waves = lake_waves
	config.place_height_scale = lake_wave_scale
	match wave_preset:
		WavePreset.MEDIUM_CHOP:
			_set_chop(config, MEDIUM_CHOP_AMPLITUDES_M, MEDIUM_CHOP_STEEPNESS)
		WavePreset.STRONG_CHOP:
			_set_chop(config, STRONG_CHOP_AMPLITUDES_M, STRONG_CHOP_STEEPNESS)
		WavePreset.FROM_WIND:
			_set_chop_from_wind(config)
	# The directions: the swell and the chop each from the wind (at the file's offset) or from
	# a bearing, the chop turned from its base; and the spread of the waves around their
	# group's direction, from the file's full spread down to none.
	config.swell_relative_to_wind = swell_follows_wind
	config.swell_from_deg = swell_from_deg
	config.chop_relative_to_wind = chop_follows_wind
	config.chop_from_deg = chop_from_deg
	config.chop_offset_deg = chop_offset_deg
	config.swell_offset_deg *= wave_spread
	for wave: GerstnerWaveConfig in config.waves:
		wave.direction_offset_deg *= wave_spread
	# A higher wave of the same length is steeper in proportion (steepness = 2 pi A / L), so
	# both scale together.
	for wave: GerstnerWaveConfig in config.waves_in_group(GerstnerWaveConfig.Group.SWELL):
		_scale_wave(wave, swell_height_scale)
	for wave: GerstnerWaveConfig in config.waves:
		_scale_wave(wave, wave_height_scale)
	_keep_crests_from_folding(config)
	return config


## Puts the chop numbers on the chop waves of the set, in order.
func _set_chop(config: WaveSetConfig, amplitudes_m: Array[float], steepness: Array[float]) -> void:
	var chop: Array[GerstnerWaveConfig] = config.waves_in_group(GerstnerWaveConfig.Group.CHOP)
	for i: int in mini(amplitudes_m.size(), chop.size()):
		chop[i].amplitude_m = amplitudes_m[i]
		chop[i].steepness = steepness[i]


## From the wind: the default set's swell, and in place of its chop the waves this wind
## makes over this fetch and depth (WindWaves, PHYSICS_SPEC.md 9.16).
func _set_chop_from_wind(config: WaveSetConfig) -> void:
	var waves: Array[GerstnerWaveConfig] = config.waves_in_group(GerstnerWaveConfig.Group.SWELL)
	waves.append_array(WindWaves.chop_waves(wind_speed_kt * SimMath.KNOT_MS, fetch_km * 1000.0, wind_wave_depth_m()))
	config.waves = waves


## The largest offset a wave of the default file has from its group's direction, degrees
## (the chop's 55): the spread slider's text says how far the waves go at a setting.
static func largest_wave_offset_deg() -> float:
	var waves: WaveSetConfig = load(WAVES_DEFAULT_PATH)
	var largest: float = 0.0
	for wave: GerstnerWaveConfig in waves.waves:
		if wave != null:
			largest = maxf(largest, absf(wave.direction_offset_deg))
	return largest


## The depth WindWaves gets: the slider's value, or deep water at the top of its range.
func wind_wave_depth_m() -> float:
	return WindWaves.DEEP_WATER if water_depth_m >= DEPTH_DEEP_M else water_depth_m


func _scale_wave(wave: GerstnerWaveConfig, scale: float) -> void:
	wave.amplitude_m *= scale
	wave.steepness = minf(wave.steepness * scale, 1.0)


## Scales every steepness down when their sum is above MAX_TOTAL_STEEPNESS: the crests get
## a bit rounder, the heights stay. Only the extremes need it (a strong wind over a short
## fetch at twice the height); the presets at 2x sum to about 0.4.
func _keep_crests_from_folding(config: WaveSetConfig) -> void:
	var total: float = config.total_steepness()
	if total <= MAX_TOTAL_STEEPNESS:
		return
	for wave: GerstnerWaveConfig in config.waves:
		wave.steepness *= MAX_TOTAL_STEEPNESS / total


## A short text that changes whenever the sea would come out different: the waves, their
## directions, and the wind they are lined up with (and made by, for From the wind). The
## sailing scene compares it to decide whether the water must be built again.
func sea_signature() -> String:
	var signature: String = "%s/%d/%.2f/%.0f" % [waves_enabled, wave_preset, wave_height_scale, wind_from_deg]
	signature += "/swell %s %.0f %.2f/chop %s %.0f %.0f/spread %.2f" % [swell_follows_wind, swell_from_deg, swell_height_scale, chop_follows_wind, chop_from_deg, chop_offset_deg, wave_spread]
	if wave_preset == WavePreset.FROM_WIND:
		signature += "/made by %.0f kt over %.1f km, %.1f m deep" % [wind_speed_kt, fetch_km, water_depth_m]
	# The lake's waves grow from its wind (EnvironmentConfig.lake_waves_for()), so its multiplier too.
	signature += "/lake %s x%.2f wind x%.2f" % [lake_waves, lake_wave_scale, lake_wind_scale]
	return signature


# --- Saving and loading -------------------------------------------------------------

## Writes every setting into a ConfigFile (the caller saves it to disk).
func write_to(config: ConfigFile) -> void:
	config.set_value("wind", "speed_kt", wind_speed_kt)
	config.set_value("wind", "from_deg", wind_from_deg)
	config.set_value("wind", "gusts_enabled", gusts_enabled)
	config.set_value("wind", "gust_intensity", gust_intensity)
	config.set_value("wind", "gust_period_s", gust_period_s)
	config.set_value("wind", "lake_wind_scale", lake_wind_scale)
	config.set_value("wind", "shifts_enabled", shifts_enabled)
	config.set_value("wind", "max_shift_deg", max_shift_deg)
	config.set_value("wind", "shift_period_s", shift_period_s)

	config.set_value("waves", "enabled", waves_enabled)
	config.set_value("waves", "preset", int(wave_preset))
	config.set_value("waves", "height_scale", wave_height_scale)
	config.set_value("waves", "swell_follows_wind", swell_follows_wind)
	config.set_value("waves", "swell_from_deg", swell_from_deg)
	config.set_value("waves", "swell_height_scale", swell_height_scale)
	config.set_value("waves", "chop_offset_deg", chop_offset_deg)
	config.set_value("waves", "chop_follows_wind", chop_follows_wind)
	config.set_value("waves", "chop_from_deg", chop_from_deg)
	config.set_value("waves", "spread", wave_spread)
	config.set_value("waves", "fetch_km", fetch_km)
	config.set_value("waves", "depth_m", water_depth_m)
	config.set_value("waves", "lake_waves", lake_waves)
	config.set_value("waves", "lake_wave_scale", lake_wave_scale)

	config.set_value("sailing", "control_mode", int(control_mode))
	config.set_value("sailing", "auto_sheet", auto_sheet)
	config.set_value("sailing", "start_heading_deg", start_heading_deg)
	config.set_value("sailing", "start_camera", int(start_camera))
	config.set_value("sailing", "show_hud_panel", show_hud_panel)
	config.set_value("sailing", "sailor_view", sailor_view)
	config.set_value("sailing", "camera_close", camera_close)
	config.set_value("sailing", "minimap_size_percent", minimap_size_percent)
	config.set_value("sailing", "fin_stiffness", fin_stiffness)
	config.set_value("sailing", "manoeuvre_turn_with_keys", manoeuvre_turn_with_keys)
	config.set_value("sailing", "manoeuvre_body_carves", manoeuvre_body_carves)
	config.set_value("sailing", "manoeuvre_flip_on_cue", manoeuvre_flip_on_cue)
	config.set_value("sailing", "recovery_reflex", recovery_reflex)
	config.set_value("sailing", "night_tuning", night_tuning)
	config.set_value("sailing", "balance_stance", balance_stance)

	config.set_value("body", "mouse_body", mouse_body)
	config.set_value("body", "centre", body_centre)
	config.set_value("body", "spring_s", body_spring_s)
	config.set_value("body", "sideways", body_sideways)
	config.set_value("body", "windward_rail", body_windward_rail)
	config.set_value("body", "toes_share", body_toes_share)
	config.set_value("body", "weight_share", body_weight_share)
	config.set_value("body", "travel_px", body_travel_px)
	config.set_value("body", "level", body_level)
	config.set_value("body", "push_on_mouse", body_push_on_mouse)
	config.set_value("body", "push_step", body_push_step)

	config.set_value("gamepad", "body", pad_body)
	config.set_value("gamepad", "autopilot_share", pad_autopilot_share)
	config.set_value("gamepad", "rumble", pad_rumble)
	config.set_value("gamepad", "dead_zone", pad_dead_zone)

	config.set_value("graphics", "fullscreen", fullscreen)
	config.set_value("graphics", "vsync", vsync)
	config.set_value("graphics", "msaa", msaa)
	config.set_value("graphics", "render_scale", render_scale)
	config.set_value("graphics", "shadow_quality", shadow_quality)
	config.set_value("graphics", "max_fps", max_fps)
	config.set_value("graphics", "draw_distance", draw_distance)
	config.set_value("graphics", "ui_scale", ui_scale)
	config.set_value("graphics", "detailed_sailor", detailed_sailor)

	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "wind_volume", wind_volume)
	config.set_value("audio", "water_volume", water_volume)
	config.set_value("audio", "sail_volume", sail_volume)
	config.set_value("audio", "commentary_volume", commentary_volume)
	config.set_value("gear", "board", gear_board)
	config.set_value("gear", "sail", gear_sail)
	config.set_value("gear", "fin", gear_fin)
	config.set_value("menu", "last_play_option", last_play_option)
	config.set_value("lan", "name", lan_name)
	config.set_value("lan", "address", lan_address)


## Reads every setting from a ConfigFile. A missing or broken entry keeps its current value,
## and numbers are clamped to the menu's ranges, so a hand-edited file cannot break the game.
func read_from(config: ConfigFile) -> void:
	wind_speed_kt = clampf(_float(config, "wind", "speed_kt", wind_speed_kt), WIND_SPEED_MIN_KT, WIND_SPEED_MAX_KT)
	wind_from_deg = fposmod(_float(config, "wind", "from_deg", wind_from_deg), 360.0)
	gusts_enabled = _bool(config, "wind", "gusts_enabled", gusts_enabled)
	gust_intensity = clampf(_float(config, "wind", "gust_intensity", gust_intensity), GUST_INTENSITY_MIN, GUST_INTENSITY_MAX)
	gust_period_s = clampf(_float(config, "wind", "gust_period_s", gust_period_s), GUST_PERIOD_MIN_S, GUST_PERIOD_MAX_S)
	lake_wind_scale = clampf(_float(config, "wind", "lake_wind_scale", lake_wind_scale), LAKE_WIND_SCALE_MIN, LAKE_WIND_SCALE_MAX)
	shifts_enabled = _bool(config, "wind", "shifts_enabled", shifts_enabled)
	max_shift_deg = clampf(_float(config, "wind", "max_shift_deg", max_shift_deg), SHIFT_MIN_DEG, SHIFT_MAX_DEG)
	shift_period_s = clampf(_float(config, "wind", "shift_period_s", shift_period_s), SHIFT_PERIOD_MIN_S, SHIFT_PERIOD_MAX_S)

	waves_enabled = _bool(config, "waves", "enabled", waves_enabled)
	wave_preset = clampi(_int(config, "waves", "preset", wave_preset), 0, WavePreset.size() - 1) as WavePreset
	wave_height_scale = clampf(_float(config, "waves", "height_scale", wave_height_scale), WAVE_SCALE_MIN, WAVE_SCALE_MAX)
	swell_follows_wind = _bool(config, "waves", "swell_follows_wind", swell_follows_wind)
	swell_from_deg = fposmod(_float(config, "waves", "swell_from_deg", swell_from_deg), 360.0)
	swell_height_scale = clampf(_float(config, "waves", "swell_height_scale", swell_height_scale), SWELL_SCALE_MIN, SWELL_SCALE_MAX)
	chop_offset_deg = clampf(_float(config, "waves", "chop_offset_deg", chop_offset_deg), -CHOP_OFFSET_MAX_DEG, CHOP_OFFSET_MAX_DEG)
	chop_follows_wind = _bool(config, "waves", "chop_follows_wind", chop_follows_wind)
	chop_from_deg = fposmod(_float(config, "waves", "chop_from_deg", chop_from_deg), 360.0)
	wave_spread = clampf(_float(config, "waves", "spread", wave_spread), WAVE_SPREAD_MIN, WAVE_SPREAD_MAX)
	fetch_km = clampf(_float(config, "waves", "fetch_km", fetch_km), FETCH_MIN_KM, FETCH_MAX_KM)
	water_depth_m = clampf(_float(config, "waves", "depth_m", water_depth_m), DEPTH_MIN_M, DEPTH_DEEP_M)
	lake_waves = _bool(config, "waves", "lake_waves", lake_waves)
	lake_wave_scale = clampf(_float(config, "waves", "lake_wave_scale", lake_wave_scale), LAKE_WAVE_SCALE_MIN, LAKE_WAVE_SCALE_MAX)

	control_mode = clampi(_int(config, "sailing", "control_mode", control_mode), 0, PlayerController.Mode.size() - 1) as PlayerController.Mode
	auto_sheet = _bool(config, "sailing", "auto_sheet", auto_sheet)
	start_heading_deg = fposmod(_float(config, "sailing", "start_heading_deg", start_heading_deg), 360.0)
	start_camera = clampi(_int(config, "sailing", "start_camera", start_camera), 0, CameraRig.Mode.FREE) as CameraRig.Mode
	show_hud_panel = _bool(config, "sailing", "show_hud_panel", show_hud_panel)
	sailor_view = _bool(config, "sailing", "sailor_view", sailor_view)
	camera_close = _bool(config, "sailing", "camera_close", camera_close)
	minimap_size_percent = clampf(_float(config, "sailing", "minimap_size_percent", minimap_size_percent), MiniMap.SIZE_MIN_PERCENT, MiniMap.SIZE_MAX_PERCENT)
	fin_stiffness = clampf(_float(config, "sailing", "fin_stiffness", fin_stiffness), FIN_STIFFNESS_MIN, FIN_STIFFNESS_MAX)
	manoeuvre_turn_with_keys = _bool(config, "sailing", "manoeuvre_turn_with_keys", manoeuvre_turn_with_keys)
	manoeuvre_body_carves = _bool(config, "sailing", "manoeuvre_body_carves", manoeuvre_body_carves)
	manoeuvre_flip_on_cue = _bool(config, "sailing", "manoeuvre_flip_on_cue", manoeuvre_flip_on_cue)
	recovery_reflex = _bool(config, "sailing", "recovery_reflex", recovery_reflex)
	night_tuning = _bool(config, "sailing", "night_tuning", night_tuning)
	balance_stance = _bool(config, "sailing", "balance_stance", balance_stance)

	mouse_body = _bool(config, "body", "mouse_body", mouse_body)
	body_centre = clampi(_int(config, "body", "centre", body_centre), 0, MouseBody.Centre.size() - 1)
	body_spring_s = clampf(_float(config, "body", "spring_s", body_spring_s), BODY_SPRING_MIN_S, BODY_SPRING_MAX_S)
	body_sideways = clampi(_int(config, "body", "sideways", body_sideways), 0, MouseBody.Sideways.size() - 1)
	body_windward_rail = _bool(config, "body", "windward_rail", body_windward_rail)
	# The feet's press (GP2) has its own keys: the degrees of the first build (rail_deg, trim_deg) meant
	# something else and are left unread.
	body_toes_share = clampf(_float(config, "body", "toes_share", body_toes_share), BODY_SHARE_MIN, BODY_SHARE_MAX)
	body_weight_share = clampf(_float(config, "body", "weight_share", body_weight_share), BODY_SHARE_MIN, BODY_SHARE_MAX)
	body_travel_px = clampf(_float(config, "body", "travel_px", body_travel_px), BODY_TRAVEL_MIN_PX, BODY_TRAVEL_MAX_PX)
	body_level = clampi(_int(config, "body", "level", body_level), 1, 2)
	body_push_on_mouse = clampi(_int(config, "body", "push_on_mouse", body_push_on_mouse), 0, MouseBody.PushOnMouse.size() - 1)
	body_push_step = clampf(_float(config, "body", "push_step", body_push_step), BODY_PUSH_STEP_MIN, BODY_PUSH_STEP_MAX)

	pad_body = _bool(config, "gamepad", "body", pad_body)
	pad_autopilot_share = clampf(_float(config, "gamepad", "autopilot_share", pad_autopilot_share), 0.0, 1.0)
	pad_rumble = _bool(config, "gamepad", "rumble", pad_rumble)
	pad_dead_zone = clampf(_float(config, "gamepad", "dead_zone", pad_dead_zone), PAD_DEAD_ZONE_MIN, PAD_DEAD_ZONE_MAX)

	fullscreen = _bool(config, "graphics", "fullscreen", fullscreen)
	vsync = _bool(config, "graphics", "vsync", vsync)
	msaa = clampi(_int(config, "graphics", "msaa", msaa), 0, 3)
	render_scale = clampf(_float(config, "graphics", "render_scale", render_scale), RENDER_SCALE_MIN, RENDER_SCALE_MAX)
	shadow_quality = clampi(_int(config, "graphics", "shadow_quality", shadow_quality), 0, 3)
	max_fps = maxi(_int(config, "graphics", "max_fps", max_fps), 0)
	draw_distance = DrawDistance.clamp_level(_int(config, "graphics", "draw_distance", draw_distance))
	ui_scale = clampf(_float(config, "graphics", "ui_scale", ui_scale), UI_SCALE_MIN, UI_SCALE_MAX)
	detailed_sailor = _bool(config, "graphics", "detailed_sailor", detailed_sailor)

	master_volume = clampf(_float(config, "audio", "master_volume", master_volume), 0.0, 1.0)
	wind_volume = clampf(_float(config, "audio", "wind_volume", wind_volume), 0.0, 1.0)
	water_volume = clampf(_float(config, "audio", "water_volume", water_volume), 0.0, 1.0)
	sail_volume = clampf(_float(config, "audio", "sail_volume", sail_volume), 0.0, 1.0)
	commentary_volume = clampf(_float(config, "audio", "commentary_volume", commentary_volume), 0.0, 1.0)
	gear_board = _string(config, "gear", "board", gear_board)
	gear_sail = _string(config, "gear", "sail", gear_sail)
	gear_fin = _string(config, "gear", "fin", gear_fin)
	# The start menu's PlayOption: OPEN_WATER (0) to SAIL_SOTAVENTO (6).
	last_play_option = clampi(_int(config, "menu", "last_play_option", last_play_option), 0, 6)
	lan_name = _string(config, "lan", "name", lan_name)
	lan_address = _string(config, "lan", "address", lan_address)


## Saves to a file (for example user://settings.cfg). Returns OK or the error.
func save_file(path: String) -> Error:
	var config: ConfigFile = ConfigFile.new()
	write_to(config)
	return config.save(path)


## Loads from a file. A missing file is not an error: the values stay as they are.
func load_file(path: String) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(path)
	if error == OK:
		read_from(config)
	return error


# A number read from the file, or the fallback when it is missing or not a number.
func _float(config: ConfigFile, section: String, key: String, fallback: float) -> float:
	var value: Variant = config.get_value(section, key, fallback)
	if value is float or value is int:
		return float(value)
	return fallback


func _int(config: ConfigFile, section: String, key: String, fallback: int) -> int:
	var value: Variant = config.get_value(section, key, fallback)
	if value is float or value is int:
		return int(value)
	return fallback


func _bool(config: ConfigFile, section: String, key: String, fallback: bool) -> bool:
	var value: Variant = config.get_value(section, key, fallback)
	if value is bool:
		return value
	return fallback


func _string(config: ConfigFile, section: String, key: String, fallback: String) -> String:
	var value: Variant = config.get_value(section, key, fallback)
	if value is String:
		return value
	return fallback


# --- Text for the menus ---------------------------------------------------------------

## The 16-point compass name of a bearing: 0 N, 22.5 NNE, ... 270 W.
static func compass_name(bearing_deg: float) -> String:
	var names: Array[String] = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
		"S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
	var index: int = int(round(fposmod(bearing_deg, 360.0) / 22.5)) % 16
	return names[index]


## What a heading means in this wind, in sailors' words (for the start heading setting).
static func point_of_sail(heading_deg: float, wind_from_deg: float) -> String:
	# The angle between where the board points and where the wind comes from, 0 to 180.
	var off_wind_deg: float = absf(wrapf(heading_deg - wind_from_deg, -180.0, 180.0))
	if off_wind_deg < 40.0:
		return "into the wind (you will stop)"
	if off_wind_deg < 70.0:
		return "close-hauled (upwind)"
	if off_wind_deg < 110.0:
		return "beam reach (across the wind)"
	if off_wind_deg < 150.0:
		return "broad reach"
	return "run (downwind)"


## The name of a wave preset as the menu shows it.
static func wave_preset_name(preset: WavePreset) -> String:
	match preset:
		WavePreset.FLAT:
			return "Flat water"
		WavePreset.MEDIUM_CHOP:
			return "Medium chop"
		WavePreset.STRONG_CHOP:
			return "Strong chop"
		WavePreset.FROM_WIND:
			return "From the wind"
	return "Swell"


## A one-line summary of the wind and the sea, for the menus ("18 kt from W (270), swell").
func conditions_text() -> String:
	var sea: String = "flat water"
	if waves_enabled and wave_preset != WavePreset.FLAT:
		sea = wave_preset_name(wave_preset).to_lower()
		if wave_preset == WavePreset.FROM_WIND:
			sea = "wind chop over %.1f km" % fetch_km
		if not is_equal_approx(wave_height_scale, 1.0):
			sea += " x%.1f" % wave_height_scale
		if not swell_follows_wind and swell_height_scale > 0.0:
			sea += ", swell from %s" % compass_name(swell_from_deg)
		if not chop_follows_wind:
			sea += ", chop from %s" % compass_name(chop_from_deg)
	var extras: String = ""
	if gusts_enabled:
		extras += ", gusty"
	if shifts_enabled:
		extras += ", shifty"
	return "%.0f kt from %s (%03.0f)%s, %s" % [wind_speed_kt, compass_name(wind_from_deg), wind_from_deg, extras, sea]
