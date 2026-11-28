class_name Commentary
extends Node
## The race commentator in a sailing scene (Documentation/reports/broadcast/PLAN.md, P6): the race
## story (RaceStory) looks at the race every look_every_s of race time and tells the commentary
## director (CommentaryDirector) what happened; the director picks the line and the moment to say it,
## about the board the camera shows; the line goes on the screen as a subtitle (CommentarySubtitles)
## and out through line_started, where the voice (CommentaryVoice) says it: a neutral computer voice
## beside the game (SpeechEngine), NOT the commentator's, until he says yes (P7). Without the speech
## program the commentary is subtitles only. --commentary_voice=0 keeps it silent; in a headless run
## (no sound) it only speaks with --commentary_voice=1.
##
## Watch mode makes one now (WatchMode, the key V); it is made to work in the player's own race too:
## without a TV camera the board on the screen is the board the camera follows, and the player's own
## board is named by player_name (empty: its name is not said; "You" would read badly).
## The director runs on real seconds (watching at 4x he does not talk four times as fast: he says less
## of the race); the story on the race's clock. Frozen (the tree paused), both stop and the subtitle
## stays. Nothing here touches the race or the physics.
## For screenshots of the subtitles' place: --subtitle_test=<words> keeps those words on the screen.

signal line_started(id: String, text: String, seconds: float, level: int)
## A line cut short (a bigger moment, the commentary off, a new race): its sound stops too.
signal line_stopped(id: String)
## A line chosen a moment before it is said (the second of a pair): its sound can be made ahead.
signal line_ahead(id: String, text: String, seconds: float, level: int)

const CONFIG_PATH: String = "res://config/commentary_default.tres"

var runner: RaceRunner = null
## The TV camera, when there is one (its shot and the board it is on); null: the board followed.
var tv: TvCamera = null
var config: CommentaryConfig = null
var bank: CommentaryBank = null
var director: CommentaryDirector = null
var story: RaceStory = null
var subtitles: CommentarySubtitles = null
## The voice that says the lines (null when there is none: headless, --commentary_voice=0).
var voice: CommentaryVoice = null
## The commentary talks (on) or is quiet (off); the subtitles are shown on this screen level (shown).
var on: bool = false
var shown: bool = true
## The name said for the player's own board ("" says no name for it).
var player_name: String = ""
## A sailor's country words by the name on his board: ["Italian", "Italian"] (the {national} and
## {nation_adj} slots). Empty: nobody has a country (an event week fills it: EventBroadcast).
var nations: Dictionary[String, PackedStringArray] = {}

var _look: RaceLook = null
var _look_left_s: float = 0.0
var _last_real_us: int = 0
var _race: RaceSim = null
## Per board of the race: the name to say, its sail's brand and colour (the same all race).
var _names: PackedStringArray = PackedStringArray()
var _brands: PackedStringArray = PackedStringArray()
var _colours: PackedColorArray = PackedColorArray()
## --subtitle_test=<words>: these words always on the screen (for screenshots).
var _test_words: String = ""
## When the line said now started, the director's clock.
var _line_started_s: float = 0.0


func _init() -> void:
	name = "Commentary"
	# Frozen (P), the story and the director stop with the race and the subtitle stays.
	process_mode = Node.PROCESS_MODE_PAUSABLE


## The race to talk about, the TV camera (or null) and the HUD the subtitles go on (or null: none).
func setup(race_runner: RaceRunner, tv_camera: TvCamera, hud: Hud) -> void:
	runner = race_runner
	tv = tv_camera
	config = load(CONFIG_PATH) as CommentaryConfig
	bank = CommentaryBank.load_file()
	bank.add_file(CommentaryBank.EVENT_PATH)
	bank.warn_problems()
	director = CommentaryDirector.new(bank, config)
	director.line_started.connect(_on_line_started)
	director.line_stopped.connect(_on_line_stopped)
	director.line_ahead.connect(_on_line_ahead)
	if hud != null:
		subtitles = CommentarySubtitles.new()
		subtitles.put_on(hud)
	runner.restarted.connect(new_race)
	var voice_wanted: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--subtitle_test="):
			_test_words = arg.trim_prefix("--subtitle_test=")
		elif arg.begins_with("--commentary_voice="):
			voice_wanted = arg.trim_prefix("--commentary_voice=")
	if voice_wanted == "1" or (voice_wanted == "" and DisplayServer.get_name() != "headless"):
		add_voice()
	_last_real_us = Time.get_ticks_usec()
	new_race()


## The voice that says the lines (CommentaryVoice), with this speech engine (null: the speech program
## is looked for and started; not found, the commentary stays subtitles only).
func add_voice(speech: SpeechEngine = null) -> CommentaryVoice:
	voice = CommentaryVoice.new()
	add_child(voice)
	voice.setup(self, speech)
	return voice


## Whether the lines are heard: a voice that can speak and is on (Shift+V in watch mode).
func voice_on() -> bool:
	return voice != null and voice.can_speak() and voice.on


## The line `id` lasts `seconds` from its start (the voice says it slower than he did): the director
## waits for it and the subtitle stays as long.
func line_lasts(id: String, seconds: float) -> void:
	if director == null or director.saying_id != id:
		return
	director.line_lasts(id, seconds)
	if subtitles != null:
		var left_s: float = seconds - (director.clock_s() - _line_started_s)
		subtitles.last_at_least(left_s + config.subtitle_linger_s)


## The commentary on (it talks) or off (quiet, the subtitle goes).
func set_on(talking: bool) -> void:
	if talking == on:
		return
	on = talking
	if not on:
		director.stop()
		director.new_race()
		if subtitles != null:
			subtitles.clear()
	_show()


## The subtitles shown on this screen (watch mode's clean screen has none); the commentary goes on.
func set_shown(on_screen: bool) -> void:
	shown = on_screen
	_show()


## A new race (R, Shift+R, a race after a race, an event's next heat): a new story; what was waiting
## is forgotten. The line being said is said to its end, with its subtitle (not cut off mid-word).
func new_race() -> void:
	story = RaceStory.new(config)
	_look = null
	_look_left_s = 0.0
	_race = null
	var saying: bool = director.is_saying()
	director.new_race(true)
	if subtitles != null and not saying:
		subtitles.clear()


func _show() -> void:
	if subtitles != null:
		subtitles.modulate.a = 1.0 if shown else 0.0


# ---------------------------------------------------------------- every tick and every frame

## The race is looked at every look_every_s of its clock (the story always follows it, so the
## commentary switched on mid-race knows the race).
func _physics_process(delta: float) -> void:
	if runner == null or runner.race == null:
		return
	if runner.race != _race:
		_race = runner.race
		_learn_the_boards()
		if voice != null:
			voice.warm_up_names(_names)
	_look_left_s -= delta
	if _look_left_s > 0.0:
		return
	_look_left_s = config.look_every_s
	_look = look_now()
	var moments: Array[RaceMoment] = story.look(_look)
	if on:
		director.hear(moments)


func _process(_delta: float) -> void:
	var now_us: int = Time.get_ticks_usec()
	var real_dt: float = clampf((now_us - _last_real_us) / 1e6, 0.0, 0.25)
	_last_real_us = now_us
	if _test_words != "" and subtitles != null:
		subtitles.show_line(_test_words, 1.0)
		return
	if not on or director == null:
		return
	_tell_the_camera()
	director.step(real_dt, _look, story)
	if subtitles != null:
		subtitles.step(real_dt)


## The board on the screen, the kind of picture and the boards in it, for the director.
func _tell_the_camera() -> void:
	_tell_what_is_in_the_picture()
	if tv != null and tv.is_on():
		director.focus = tv.focus if tv.focus >= 0 else runner.followed_index()
		director.camera_wide = is_wide(tv.shot)
		director.camera_close = is_close(tv.shot)
	else:
		director.focus = runner.followed_index()
		director.camera_wide = false
		director.camera_close = false


## The boards in the picture now (CommentaryConfig.on_screen_only): in the camera's view and near enough
## that the sail is at least in_picture_share of the picture's height. Nothing is told without a camera.
func _tell_what_is_in_the_picture() -> void:
	director.in_picture.clear()
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or runner == null or runner.race == null:
		return
	# The farthest a 5 m sail can be and still fill in_picture_share of the picture's height.
	var half_view: float = tan(deg_to_rad(clampf(camera.fov, 0.5, 170.0)) * 0.5)
	var farthest_m: float = 5.0 / maxf(2.0 * half_view * config.in_picture_share, 1e-4)
	for index: int in runner.race.board_count():
		var node: WindsurferNode = runner.board_node(index)
		if node == null:
			continue
		var at: Vector3 = node.global_position + Vector3.UP * 2.0
		if camera.is_position_in_frustum(at) and camera.global_position.distance_to(at) <= farthest_m:
			director.in_picture[index] = true
	if director.in_picture.is_empty():
		# Nobody in the picture (the scenery, a pull-out): the board followed counts, so the
		# commentary does not go silent on a wide view.
		director.in_picture[runner.followed_index()] = true


## A wide shot (the boards small: the helicopter, the drone overhead, the start's wide drone, the
## committee boat and the finish line down their lines).
static func is_wide(shot: TvCamera.Shot) -> bool:
	return shot in [TvCamera.Shot.ORBIT, TvCamera.Shot.OVERHEAD, TvCamera.Shot.START_WIDE, TvCamera.Shot.COMMITTEE, TvCamera.Shot.FINISH_LINE]


## A close shot (the board big: the chase drone, the drone beside it, the group of a fight).
static func is_close(shot: TvCamera.Shot) -> bool:
	return shot in [TvCamera.Shot.CHASE, TvCamera.Shot.TRACK, TvCamera.Shot.GROUP]


func _on_line_started(id: String, text: String, seconds: float, level: int) -> void:
	_line_started_s = director.clock_s()
	if subtitles != null:
		subtitles.show_line(text, maxf(seconds + config.subtitle_linger_s, config.subtitle_min_s))
	line_started.emit(id, text, seconds, level)


# ---------------------------------------------------------------- the race as the commentator sees it

## The race now (RaceLook): the race's facts and every board on the water.
func look_now() -> RaceLook:
	var race: RaceSim = runner.race
	var telemetry: Array[Telemetry] = []
	var dirty: PackedFloat32Array = PackedFloat32Array()
	for i: int in race.board_count():
		var node: WindsurferNode = runner.board_node(i)
		var on_water: bool = node != null and node.visible and node.sim != null
		telemetry.append(node.telemetry() if on_water else null)
		dirty.append(runner.shadow_deficit(node) if on_water else 0.0)
	var look: RaceLook = RaceLook.of_race(race, telemetry, _names, _brands, _colours, dirty)
	if not nations.is_empty():
		for board: RaceLook.Board in look.boards:
			var words: PackedStringArray = nations.get(board.name, PackedStringArray())
			if words.size() == 2:
				board.national = words[0]
				board.nation_adj = words[1]
	return look


## Something outside the race to talk about (an event week's heat called, who goes through, the
## standings: EventBroadcast). Heard like the race story's own moments; nothing while it is off.
func hear(moments: Array[RaceMoment]) -> void:
	if on and director != null:
		director.hear(moments)


## Each board's name to say, its sail's brand and its sail's colour, as the game shows them.
func _learn_the_boards() -> void:
	_names.clear()
	_brands.clear()
	_colours.clear()
	for i: int in _race.board_count():
		var node: WindsurferNode = runner.board_node(i)
		_names.append(player_name if i == runner.player_index() else _race.board_name(i))
		_brands.append(sail_brand_of(node))
		_colours.append(sail_colour_of(node))


## The brand on a board's sail as the game names it ("" for a board on the default rig, which shows no
## brand).
static func sail_brand_of(node: WindsurferNode) -> String:
	if node == null or node.gear == null or node.gear.sail == null or node.gear.sail.brand == null:
		return ""
	return node.gear.sail.brand.name


## The colour a board's sail shows: an AI skipper's own colour (the race tints the sail's cloth with
## it), else the sail's own cloth; TRANSPARENT when it is not known.
static func sail_colour_of(node: WindsurferNode) -> Color:
	if node == null:
		return Color.TRANSPARENT
	if node.skipper != null:
		var colour: Color = node.skipper.sail_colour()
		if colour.r + colour.g + colour.b < 2.999:
			return colour
	if node.gear != null and node.gear.sail != null:
		return node.gear.sail.cloth_colour()
	return Color.TRANSPARENT


func _on_line_stopped(id: String) -> void:
	line_stopped.emit(id)


func _on_line_ahead(id: String, text: String, seconds: float, level: int) -> void:
	line_ahead.emit(id, text, seconds, level)
