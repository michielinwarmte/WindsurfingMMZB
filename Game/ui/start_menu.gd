extends Node
## The start menu, the game's main scene (project.godot). Behind it the sailing scene runs as
## a moving backdrop (main.tscn with start_in_menu: the autopilot sails, the camera circles).
## The four ways to play:
##   Sail on open water: the backdrop becomes the game (main.gd, start_playing()).
##   Sail on Lake Silvaplana: the real lake in a Maloja wind (maps/silvaplana/sail_silvaplana.tscn).
##   Sail at Fuerteventura, Sotavento: the PWA World Tour's beach (maps/sotavento/sail_sotavento.tscn).
##   Silvaplana wind viewer, with the race course maker (the map track's wind viewer).
##   Lake Silvaplana: fly over the map (the map track's terrain view).
## And Gear (the board, sail and fin to sail: gear_page.gd), Settings, Controls, How to sail,
## Credits (credits_page.gd: the map data's sources and the licences) and Quit. The menu remembers the play option chosen last time and puts the focus on it. When a page
## closes with other gear in the settings, the sailing scene behind the menu is built again, so the
## next run on the open water sails it (the lake's scene is built anew each time anyway).
##
## Keys: arrows (or the gamepad's stick/d-pad) move, Enter (or A) chooses, Esc (or B) goes
## back, and on the main page asks whether to quit.
## For screenshots (after "--"): --page=settings/<tab>[/end: scrolled to its last rows]|controls|howto|race|gear/<tab>|lan[/host|/join]|credits|quit
## opens that page.
##
## Any window size (ROADMAP UI4; Max: "resize", the title cut off at the top of a 1280 x 720 window):
## while the menu is up, Godot's "canvas items" stretch draws its pages as big, compared to the
## window, as in a window MENU_SIZE_PX big (a wider or taller window gives them more room), and
## Godot draws the text, lines and panels at the window's full resolution, so they stay sharp. The
## pages are anchored to the window's edges or centred in it. The game's own screen settings do not
## change: the window gets its scaling back when the menu goes (the HUD keeps its own sizes), as the
## wind viewer does for its panels.

const SAIL_SILVAPLANA_SCENE: String = "res://maps/silvaplana/sail_silvaplana.tscn"
const SAIL_SOTAVENTO_SCENE: String = "res://maps/sotavento/sail_sotavento.tscn"
const FLY_OVER_SCENE: String = "res://maps/silvaplana/dev/terrain_view.tscn"
const WIND_VIEWER_SCENE: String = "res://maps/silvaplana/wind_viewer.tscn"
## The sailing scene behind the menu, to build it again with new gear.
const SAILING_SCENE: PackedScene = preload("res://main.tscn")
## The window the menu's pages are laid out for, pixels (see the top): every page fits in it (the
## tallest, the Race page, needs about 800; tests/unit/test_menus.gd checks them).
const MENU_SIZE_PX: Vector2i = Vector2i(1280, 800)

## The play options, as last_play_option in the settings saves them (new ones go at the end, so
## a saved choice keeps its meaning; the menu shows them in its own order).
enum PlayOption { OPEN_WATER, FLY_OVER, WIND_VIEWER, SAIL_SILVAPLANA, RACE_OPEN_WATER, RACE_LAKE, SAIL_SOTAVENTO }

@onready var _sailing: SailingScene = $Sailing
@onready var _menu: CanvasLayer = $Menu
@onready var _main_page: Control = %MainPage
@onready var _open_water_button: Button = %OpenWaterButton
@onready var _sail_silvaplana_button: Button = %SailSilvaplanaButton
@onready var _sail_sotavento_button: Button = %SailSotaventoButton
@onready var _race_open_water_button: Button = %RaceOpenWaterButton
@onready var _race_lake_button: Button = %RaceLakeButton
@onready var _lan_button: Button = %LanButton
@onready var _silvaplana_button: Button = %SilvaplanaButton
@onready var _wind_button: Button = %WindButton
@onready var _gear_button: Button = %GearButton
@onready var _settings_button: Button = %SettingsButton
@onready var _controls_button: Button = %ControlsButton
@onready var _howto_button: Button = %HowToButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _conditions: Label = %OpenWaterHint
@onready var _status: Label = %Status
@onready var _version: Label = %Version
@onready var _settings: SettingsMenu = %Settings
@onready var _controls: ControlsPage = %Controls
@onready var _howto: HowToPage = %HowTo
@onready var _race: RacePage = %Race
@onready var _gear: GearPage = %Gear
@onready var _lan: LanPage = %Lan
@onready var _credits: CreditsPage = %Credits
## The page the Settings or the Gear page was opened from, when not the main page (the LAN lobby's
## "Wind and waves" and "Change gear"): it opens again when they close.
var _return_to: MenuPage = null
@onready var _quit_confirm: ConfirmDialog = %QuitConfirm
## The window's own scaling before the menu fitted itself to the window (_fit_to_window()), given
## back when the menu goes; whether it is fitted now.
var _scale_mode_before: Window.ContentScaleMode = Window.CONTENT_SCALE_MODE_DISABLED
var _scale_aspect_before: Window.ContentScaleAspect = Window.CONTENT_SCALE_ASPECT_IGNORE
var _scale_size_before: Vector2i = Vector2i.ZERO
var _fitted: bool = false


func _ready() -> void:
	_fit_to_window()
	_open_water_button.pressed.connect(_on_open_water_pressed)
	_sail_silvaplana_button.pressed.connect(_open_map_scene.bind(PlayOption.SAIL_SILVAPLANA, SAIL_SILVAPLANA_SCENE, "Lake Silvaplana"))
	_sail_sotavento_button.pressed.connect(_open_map_scene.bind(PlayOption.SAIL_SOTAVENTO, SAIL_SOTAVENTO_SCENE, "Fuerteventura, Sotavento"))
	_race_open_water_button.pressed.connect(_on_race_open_water_pressed)
	_race_lake_button.pressed.connect(_on_race_lake_pressed)
	_lan_button.pressed.connect(_open_page.bind(_lan))
	_lan.settings_requested.connect(_open_from_lan.bind(_settings))
	_lan.gear_requested.connect(_open_from_lan.bind(_gear))
	_silvaplana_button.pressed.connect(_open_map_scene.bind(PlayOption.FLY_OVER, FLY_OVER_SCENE, "the map of Lake Silvaplana"))
	_wind_button.pressed.connect(_open_map_scene.bind(PlayOption.WIND_VIEWER, WIND_VIEWER_SCENE, "the wind viewer"))
	_gear_button.pressed.connect(_open_page.bind(_gear))
	_settings_button.pressed.connect(_open_page.bind(_settings))
	_controls_button.pressed.connect(_open_page.bind(_controls))
	_howto_button.pressed.connect(_open_page.bind(_howto))
	_credits_button.pressed.connect(_open_page.bind(_credits))
	_quit_button.pressed.connect(_open_page.bind(_quit_confirm))
	_quit_confirm.confirmed.connect(_on_quit_confirmed)
	_race.start_race.connect(_on_race_page_start)
	for page: MenuPage in [_settings, _controls, _howto, _race, _gear, _lan, _credits, _quit_confirm]:
		page.closed.connect(_on_page_closed.bind(page))
	MenuFocus.setup_buttons([_open_water_button, _sail_silvaplana_button, _sail_sotavento_button, _race_open_water_button, _race_lake_button, _lan_button, _wind_button,
		_silvaplana_button, _gear_button, _settings_button, _controls_button, _howto_button, _credits_button, _quit_button])
	_version.text = _version_text()
	_show_main_page(_play_buttons()[GameSettings.values.last_play_option])
	if Lan.last_error != "":
		# Back from a network game that ended (the host left): why.
		_status.text = Lan.last_error
		_status.show()
		Lan.last_error = ""
	_apply_command_line_options()
	if _run_bench_from_options():
		return
	if _open_spot_from_options():
		return
	_start_race_from_options()
	_start_sailing_from_options()


## --play=open|lake: the menu starts sailing at once, on open water or on Lake Silvaplana, as its buttons
## do (the play folders' launchers: exported builds take no scene on the command line).
func _start_sailing_from_options() -> void:
	match _race_option("play"):
		"open":
			_on_open_water_pressed()
		"lake":
			_open_map_scene(PlayOption.SAIL_SILVAPLANA, SAIL_SILVAPLANA_SCENE, "Lake Silvaplana")


func _unhandled_input(event: InputEvent) -> void:
	# Esc on the main page asks whether to quit (the pages handle their own Esc first).
	if _main_page.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_open_page(_quit_confirm)


## The play buttons in the order of PlayOption.
func _play_buttons() -> Array[Button]:
	return [_open_water_button, _silvaplana_button, _wind_button, _sail_silvaplana_button, _race_open_water_button, _race_lake_button,
		_sail_sotavento_button]


## Sail on open water: the menu goes away and the backdrop becomes the game.
func _on_open_water_pressed() -> void:
	_remember_choice(PlayOption.OPEN_WATER)
	_close_the_menu()
	_sailing.start_playing()


## The menu goes away for good and the backdrop becomes the game: the window gets its own scaling
## back, so the HUD keeps the sizes it always has.
func _close_the_menu() -> void:
	set_process_unhandled_input(false)
	_menu.queue_free()
	_give_the_window_back()


## The menu's pages drawn as big, compared to the window, as in a MENU_SIZE_PX window (see the top).
func _fit_to_window() -> void:
	var window: Window = get_window()
	_scale_mode_before = window.content_scale_mode
	_scale_aspect_before = window.content_scale_aspect
	_scale_size_before = window.content_scale_size
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_size = MENU_SIZE_PX
	_fitted = true


## The window's scaling as it was before the menu.
func _give_the_window_back() -> void:
	if not _fitted:
		return
	_fitted = false
	var window: Window = get_window()
	window.content_scale_mode = _scale_mode_before
	window.content_scale_aspect = _scale_aspect_before
	window.content_scale_size = _scale_size_before


## Another scene takes over (the lake, the wind viewer, a LAN game): the window's scaling goes back.
func _exit_tree() -> void:
	_give_the_window_back()


## Race on open water: the Race page, on the open water (the course, the fleet, who, the countdown);
## its Start makes the backdrop a race.
func _on_race_open_water_pressed() -> void:
	_main_page.hide()
	_race.open_on(false)


## Race on Lake Silvaplana: the Race page, on the lake; its Start opens the lake scene with the race
## pending (the lake scene takes it from RaceSetup.pending when it starts).
func _on_race_lake_pressed() -> void:
	_main_page.hide()
	_race.open_on(true)


## The Race page's Start: the race it set up, on the water it chose.
func _on_race_page_start(setup: RaceSetup, on_lake: bool) -> void:
	if on_lake:
		RaceSetup.pending = setup
		_open_map_scene(PlayOption.RACE_LAKE, SAIL_SILVAPLANA_SCENE, "Lake Silvaplana")
		return
	_remember_choice(PlayOption.RACE_OPEN_WATER)
	_close_the_menu()
	_sailing.start_race(setup)


## One of the map track's scenes. Loading the terrain takes a moment, so a line says so
## first; when it fails (the big map files come with Git LFS) the line says why.
func _open_map_scene(choice: PlayOption, path: String, title: String) -> void:
	_remember_choice(choice)
	_status.text = "Loading %s..." % title
	_status.show()
	# Two frames, so the line is on the screen before the loading holds everything up.
	await get_tree().process_frame
	await get_tree().process_frame
	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		_status.text = "Could not open %s (error %d). Its files come with Git LFS: see CLAUDE.md." % [title, error]


func _remember_choice(choice: PlayOption) -> void:
	GameSettings.values.last_play_option = choice
	GameSettings.save()


func _on_quit_confirmed() -> void:
	get_tree().quit()


func _open_page(page: MenuPage) -> void:
	_main_page.hide()
	page.open()


## The LAN lobby's "Wind and waves" (Settings on its wind tab) and "Change gear" (the Gear page):
## the lobby opens again when they close.
func _open_from_lan(page: MenuPage) -> void:
	_return_to = _lan
	_lan.hide()
	page.open()
	if page == _settings:
		_settings.show_tab("wind")


func _on_page_closed(page: MenuPage) -> void:
	if _return_to != null and page != _return_to:
		var back: LanPage = _return_to as LanPage
		_return_to = null
		if page == _settings:
			_sailing.apply_settings_live()
		back.reopen_after(page == _settings)
		return
	if page == _settings:
		# The new wind and waves show behind the menu at once.
		_sailing.apply_settings_live()
	# Other gear (chosen on the gear page, or put back by a reset of the settings): the board
	# behind the menu is built again for it.
	if _gear_changed():
		_build_sailing_again()
	var buttons: Dictionary[MenuPage, Button] = {
		_settings: _settings_button, _controls: _controls_button, _howto: _howto_button, _quit_confirm: _quit_button,
		_race: _race_lake_button if RacePage.chosen_lake else _race_open_water_button, _gear: _gear_button, _lan: _lan_button,
		_credits: _credits_button}
	_show_main_page(buttons[page])


## Whether the settings' gear is not the gear the sailing scene behind the menu sails.
func _gear_changed() -> bool:
	var windsurfer: WindsurferNode = _sailing.get_node("Windsurfer") as WindsurferNode
	var sailed: GearChoice = windsurfer.gear if windsurfer.gear != null else GearChoice.defaults()
	return sailed.ids_text() != GearChoice.from_settings(GameSettings.values).ids_text()


## Builds the sailing scene behind the menu again from the settings, so its board sails the new
## gear: the simulation, the rig, the HUD's gear line and everything that follows the board are
## made for it, as when the game starts.
func _build_sailing_again() -> void:
	var fresh: SailingScene = SAILING_SCENE.instantiate() as SailingScene
	fresh.start_in_menu = true
	var place: int = _sailing.get_index()
	remove_child(_sailing)
	_sailing.queue_free()
	fresh.name = "Sailing"
	add_child(fresh)
	move_child(fresh, place)
	_sailing = fresh


func _show_main_page(focus: Button) -> void:
	_conditions.text = "%s  ·  change it in Settings" % GameSettings.values.conditions_text()
	_main_page.show()
	focus.grab_focus()


## "v0.5  ·  Godot 4.7.2  ·  feature/ui @ 3d9a8d6" in the bottom right corner.
func _version_text() -> String:
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var godot: Dictionary = Engine.get_version_info()
	var text: String = "v%s  ·  Godot %d.%d.%d" % [version, godot["major"], godot["minor"], godot["patch"]]
	var git: String = _git_description()
	if git != "":
		text += "  ·  " + git
	return text


## The git branch and commit when the game runs from the team's repository with the editor's
## Godot (tools/play.sh); empty in an exported game, which has no repository.
func _git_description() -> String:
	if not OS.has_feature("editor"):
		return ""
	var folder: String = ProjectSettings.globalize_path("res://")
	var output: Array = []
	if OS.execute("git", ["-C", folder, "rev-parse", "--abbrev-ref", "HEAD"], output) != 0 or output.is_empty():
		return ""
	var branch: String = str(output[0]).strip_edges()
	output.clear()
	if OS.execute("git", ["-C", folder, "rev-parse", "--short", "HEAD"], output) != 0 or output.is_empty():
		return branch
	return "%s @ %s" % [branch, str(output[0]).strip_edges()]


func _apply_command_line_options() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--page="):
			continue
		var parts: PackedStringArray = arg.trim_prefix("--page=").split("/")
		match parts[0]:
			"settings":
				_open_page(_settings)
				if parts.size() > 1:
					_settings.show_tab(parts[1])
				if parts.size() > 2 and parts[2] == "end":
					_settings.scroll_to_end()
			"controls":
				_open_page(_controls)
			"howto":
				_open_page(_howto)
			"race":
				_main_page.hide()
				_race.open_on(false)
			"gear":
				_open_page(_gear)
				if parts.size() > 1:
					_gear.show_tab(parts[1])
			"credits":
				_open_page(_credits)
			"quit":
				_open_page(_quit_confirm)
			"lan":
				_open_page(_lan)
				if parts.size() > 1:
					_lan.show_for_screenshot(parts[1])


## --race=t1_loop|t2_slalom [--skippers=a,b,c] [--prestart=<s>] [--spawn=random|line]
## [--spawn_seed=<n>] [--free_sail=<s>] (RaceSetup.read_spawn_options()): the menu starts that race at once,
## for measuring and screenshots, and for exported builds, which take no scene on the command line.
func _start_race_from_options() -> void:
	var course: String = _race_option("race")
	if course.is_empty():
		return
	var who: PackedStringArray = RaceSetup.DEFAULT_SKIPPERS
	if not _race_option("skippers").is_empty():
		who = _race_option("skippers").split(",")
	var prestart: float = RaceSetup.DEFAULT_PRESTART_S
	if not _race_option("prestart").is_empty():
		prestart = _race_option("prestart").to_float()
	var setup: RaceSetup = RaceSetup.race(course, who, 1, prestart)
	setup.threads = RaceSetup.threads_from_option(_race_option("threads"))
	setup.read_options()
	if course == RaceCourses.T1_NAME:
		_close_the_menu()
		_sailing.start_race(setup)
	else:
		RaceSetup.pending = setup
		_open_map_scene(PlayOption.RACE_LAKE, SAIL_SILVAPLANA_SCENE, "Lake Silvaplana")


## --spot=sotavento: the menu opens that spot's sailing scene at once (an exported build takes no
## scene on the command line). The scene reads the rest of the command line itself, as when it is
## started from the editor: --course=pwa_slalom_x --skippers=<eight> --spectate=1 --tv=1
## --event=sotavento_2026 is the live broadcast of the slalom week (EventBroadcast). Returns true
## when a spot was opened.
func _open_spot_from_options() -> bool:
	match _race_option("spot"):
		"sotavento":
			_open_map_scene(PlayOption.SAIL_SOTAVENTO, SAIL_SOTAVENTO_SCENE, "Fuerteventura, Sotavento")
			return true
		"":
			return false
	push_warning("--spot=%s: no such spot (sotavento)." % _race_option("spot"))
	return false


## --bench=thread [--threads=1,4,8,16] [--iterations=<n>] [--only=a,b] [--strips=1]: runs the thread bench
## (Game/dev/thread_bench.gd) and quits; the way to run it on the release engine, which runs no
## script of its own. Returns true when it ran.
func _run_bench_from_options() -> bool:
	if _race_option("bench") != "thread":
		return false
	var options: Dictionary[String, String] = {}
	for name: String in ["threads", "iterations", "only", "strips"]:
		if not _race_option(name).is_empty():
			options[name] = _race_option(name)
	ThreadBench.new().run(options)
	get_tree().quit()
	return true


static func _race_option(option: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % option):
			return arg.get_slice("=", 1)
	return ""
