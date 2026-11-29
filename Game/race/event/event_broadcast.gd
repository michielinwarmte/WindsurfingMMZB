class_name EventBroadcast
extends Node
## An event week sailed live, heat after heat, on a watched race's boards (Max, 27 November 2026:
## "simulate the whole slalom week with eliminations with 64 people in brackets all live
## broadcasted"; Documentation/reports/broadcast/EVENT_WEEK_PLAN.md). The sailing scene makes one
## when a race is watched with --event=<schedule> (main.gd), for example
##   --course=pwa_slalom_x --skippers=<eight names> --spectate=1 --tv=1 --event=sotavento_2026
##
## What it does: the week's book-keeping (EventWeek) says which eight sailors are in the next
## heat; they are put on the race's eight AI boards (RaceRunner.change_skippers()) and the race is
## started again with a short countdown. Max: "all live", "as little time between races as
## possible, our sailors do not need a pause": as soon as a heat is decided (its fourth board is
## home: the four who go through are known) the result stays on the screen for HOLD_S, is handed
## to the book-keeping, saved, and the next heat's countdown begins. The TV director and the
## commentary follow by themselves: for them it is a new race with new names.
##
## On the screen (Max, 28 November 2026: "i want the ui to be less in the way. the big top center
## thing has to go. the top left and right leaderboard must merge into the top left leaderboard. i
## want to toggle the current bracket with results to see who has to go to who"): one board at the
## top left (EventLeaderboard: the event, the heat, its eight in their order with the cut under the
## fourth, after the heat who goes through); the race's own card at the top in the middle, its
## standings on the right and its results card are not shown (RaceHud.broadcast). B: the ladder as
## a bracket with the results (EventBracket). Shift+B: the last elimination's result and the
## standings (they come up by themselves at the start of an elimination and when the week is over).
##
## NOT BUILT YET (the plan's later steps): the next heat waiting on the water while this one races
## (sixteen boards: today every heat is the same eight boards with other sailors, put at the
## line); the player sailing his own heats (the book-keeping knows the player's sailor, this node
## only runs a watched week); each day's own wind (the race keeps the wind it was started with).
##
## --event_new=1 starts a new week even when a saved one exists; --event_heats=<n> stops after n
## heats (for tests and screenshots); --event_countdown=<s> another countdown than COUNTDOWN_S;
## --event_trace=<s> writes every board's place, speed and what its skipper is doing to the log
## every <s> seconds of the race (to see where a heat goes wrong). For tests only:
## --event_skip=<n> does not sail the first n heats (their results are made up from the seeding, so
## a test can begin at a final or at the next elimination); --event_lines=1 writes every line the
## commentator says to the log; --event_save=<name> keeps the week in a save of its own (a test
## must not touch the week Max is watching: the game and its tests share one folder of saves);
## --event_give_up=0 lets a hopelessly late board sail on (see GIVE_UP_BEHIND_S);
## --event_mark_margin=<m> another least distance from the marks than MARK_MARGIN_M (0: each
## sailor's own).

## The countdown before every heat, seconds: the game's own minute. The AI's slalom start is a timed
## run (away from the line, a gybe, back in at full speed) that needs it: with 60 s the eight came to
## the line within 5 s of the gun at 8 to 17 m/s; with 30 s half of them were still turning (measured
## at Sotavento, 30 kt, 27 November 2026).
const COUNTDOWN_S: float = 60.0
## How long a decided heat's result stays before the next heat is called, seconds of the race
## (a final's longer: its winner, the elimination's result and the standings are said).
const HOLD_S: float = 8.0
const FINAL_HOLD_S: float = 14.0
## A heat that is not decided this long after its gun is closed with the order on the water, seconds:
## a heat takes about 200 to 250 s, and the broadcast must never wait for one that cannot end (seen
## on 28 November 2026: a board's physics broke and the heat hung; RaceRunner mends such a board now,
## this is the second net).
const HEAT_LIMIT_S: float = 480.0
## The standings stay on the screen this long at the start of an elimination's first heat (the
## countdown's first seconds), seconds of the race.
const STANDINGS_SHOWN_S: float = 15.0
## A favourite knocked out is news: among the first SHOCK_SEEDS of the elimination's seeding a
## shout, among the first UPSET_SEEDS a lifted voice.
const SHOCK_SEEDS: int = 8
const UPSET_SEEDS: int = 16
## A sailor gives up his heat (he retires and sails off the course) when the heat's fourth board
## rounded the mark he is still sailing for more than this long ago, seconds: no place among the four
## who go through is left to sail for. THE LEAD'S RULE, not the tour's (28 November 2026): the AI now
## and then misses a mark at speed and circles it for minutes, which no sailor does; a real one who
## is out of it sails home. 45 s is more than twice the biggest gap between the first and the fourth
## board at a mark in the night's test heats (about 20 s). 0 (--event_give_up=0): nobody gives up.
const GIVE_UP_BEHIND_S: float = 45.0
## How often the boards are looked at for it, seconds of the race.
const GIVE_UP_LOOK_S: float = 1.0
const NUMBER_WORDS: PackedStringArray = ["one", "two", "three", "four", "five", "six", "seven", "eight",
	"nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen"]
const ORDER_WORDS: PackedStringArray = ["first", "second", "third", "fourth"]
## A heat that isn't decided by its time limit is closed with the order on the water.
const SAVE_PATH: String = "user://event_week_%s.json"
## The week's results as plain text, written beside the save after every heat (to read in a text
## editor: the standings of all 64, every elimination's first sixteen, the ladder being sailed).
const RESULTS_PATH: String = "user://event_week_%s_results.txt"

var week: EventWeek = null
var runner: RaceRunner = null
var hud: Hud = null
## Watch mode, whose corner of cards the event's card joins (null: the card stands by itself).
var watch: WatchMode = null

## The sailors on the boards now, by AI board.
var _on_boards: Array[EventRoster.Sailor] = []
## Seconds since the heat on the water was decided; negative while it isn't.
var _decided_s: float = -1.0
var _heats_left: int = -1
## The countdown of every heat (COUNTDOWN_S, or --event_countdown=<s>).
var countdown_s: float = COUNTDOWN_S
var _stopped: bool = false
## The name of the week's save (SAVE_PATH, RESULTS_PATH): the schedule's, or --event_save=<name>.
var save_name: String = ""
## --event_trace=<s>: seconds between two trace lines (0: none), and the race clock of the next.
var _trace_every_s: float = 0.0
var _trace_next_s: float = -INF
## Each board's falls in the heat on the water (after the gun), and whether it was down last frame.
var _falls: PackedInt32Array = PackedInt32Array()
var _was_down: PackedByteArray = PackedByteArray()

## The board at the top left, the bracket (B) and the standings (Shift+B).
var _leaderboard: EventLeaderboard = null
var _bracket: EventBracket = null
var _bracket_shown: bool = false
## The real clock (ms) of the next refresh of the board and the bracket.
var _refresh_at_ms: int = 0
var _board: PanelContainer = null
var _board_text: Label = null
## The standings asked for with Shift+B. By themselves the last elimination's result and the
## standings come up: at the start of the next elimination's first heat (until the race clock
## reaches _standings_until_s) and when the week is over.
var _board_by_hand: bool = false
var _standings_until_s: float = -INF
## The winner of the winners' final on the water has been named.
var _win_said: bool = false
## The sailors of the heat on the water already named as out (their ids).
var _out_said: PackedInt32Array = PackedInt32Array()
## Every event sailor passes a mark at least this far out, metres (--event_mark_margin=<m>; 0: his
## own margin, from his daring and his gybing skill: 5 to 11 m). Measured at Sotavento in 30 kt
## on 28 November 2026: with their own margins 12 of 94 legs to mark 3 lost more than half a minute
## (the mark missed at 17 to 19 m/s) and the winners needed 194 to 216 s; with 14 m none of 26 did
## (with 20 m none of 25) and the winners needed 193 to 200 s. Mark 1, where the whole fleet arrives
## together, is no better with it (5 of 32 boards did not round it, against 3 of 32): that is the
## AI keeping clear in a crowd, for the Sotavento training.
const MARK_MARGIN_M: float = 14.0
var mark_margin_m: float = MARK_MARGIN_M
## --event_round_early=0: a trial, the event sailors without the early turn at a mark and the gybe
## round it (SkipperConfig.round_early, gybe_at_mark: trained on Lake Silvaplana at lower speeds).
var round_early: bool = true
## --skipper.<field>=<n>: a field of every event sailor's character sheet (SkipperConfig) set after his persona's
## numbers are drawn, heat after heat, as run_race's option of the same name (the Sotavento training, 28 November
## 2026: tools/heads/sota_suite.py's on/off tests).
var _skipper_overrides: Dictionary[String, String] = {}
## Giving up (GIVE_UP_BEHIND_S; 0: off) and the race clock of the next look.
var give_up_behind_s: float = GIVE_UP_BEHIND_S
var _give_up_look_s: float = -INF


## Sets every --skipper.<field>=<n> on a sailor's sheet ("true"/"false" too for a bool, as run_race does).
func _apply_skipper_overrides(config: SkipperConfig) -> void:
	for field: String in _skipper_overrides:
		if not field in config:
			push_error("No field 'skipper.%s' to override." % field)
			continue
		var text: String = _skipper_overrides[field].strip_edges().to_lower()
		var value: float = 1.0 if text == "true" or text == "yes" else (0.0 if text == "false" or text == "no" else text.to_float())
		var current: Variant = config.get(field)
		config.set(field, (value != 0.0) if current is bool else (int(value) if current is int else value))


## Starts or picks up the week of a schedule on a watched race. False (with a warning) when the
## race can't carry it (it needs eight AI boards and nobody playing).
func setup(race_runner: RaceRunner, hud_layer: Hud, schedule: String, watch_mode: WatchMode = null) -> bool:
	runner = race_runner
	hud = hud_layer
	watch = watch_mode
	var fresh: bool = false
	var skip: int = 0
	var log_lines: bool = false
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--event_new=1":
			fresh = true
		if arg.begins_with("--event_skip="):
			skip = maxi(arg.get_slice("=", 1).to_int(), 0)
		if arg == "--event_lines=1":
			log_lines = true
		if arg == "--event_round_early=0":
			round_early = false
		if arg.begins_with("--skipper.") and arg.contains("="):
			_skipper_overrides[arg.trim_prefix("--skipper.").get_slice("=", 0)] = arg.get_slice("=", 1)
		if arg.begins_with("--event_mark_margin="):
			mark_margin_m = maxf(arg.get_slice("=", 1).to_float(), 0.0)
		if arg == "--event_give_up=0":
			give_up_behind_s = 0.0
		if arg.begins_with("--event_save="):
			save_name = arg.get_slice("=", 1).validate_filename()
		if arg.begins_with("--event_heats="):
			_heats_left = arg.get_slice("=", 1).to_int()
		if arg.begins_with("--event_trace="):
			_trace_every_s = maxf(arg.get_slice("=", 1).to_float(), 0.0)
		if arg.begins_with("--event_countdown="):
			countdown_s = maxf(arg.get_slice("=", 1).to_float(), 5.0)
		if arg == "--event_bracket=1":
			_bracket_shown = true
		if arg == "--event_standings=1":
			_board_by_hand = true
	if runner == null or not runner.spectating or runner.opponents.size() != EliminationLadder.HEAT_SIZE:
		push_warning("An event week needs a watched race of %d AI boards (--spectate=1 and eight --skippers); this race has %d." % [EliminationLadder.HEAT_SIZE, runner.opponents.size() if runner != null else 0])
		_stopped = true
		return false
	if save_name == "":
		save_name = schedule
	var path: String = SAVE_PATH % save_name
	week = null if fresh else EventWeek.load_from(path)
	if week == null:
		week = EventWeek.start(schedule)
	if week == null:
		_stopped = true
		return false
	for i: int in skip:
		if week.is_over():
			break
		week.record_heat(_made_up_order(i))
	if fresh:
		# A new week replaces the saved one at once, also when no heat of it is finished.
		week.save_to(path)
		_write_the_results()
	if log_lines and _commentary() != null:
		_commentary().line_started.connect(func(_id: String, text: String, _seconds: float, level: int) -> void:
			print("SAID %7.1f  (%d)  %s" % [runner.race.clock_s() if runner.race != null else 0.0, level, text]))
	_build_cards()
	if runner.hud != null:
		# The race's own card in the middle, its standings and its results card make way for the
		# event's board at the top left.
		runner.hud.broadcast = true
	_tell_the_commentary_the_countries()
	if week.is_over():
		# A saved week that is finished: its champion and its final standings (the launcher "a new
		# week" starts another); the race on the water goes on as an ordinary watched race.
		_update_leaderboard()
		_show_the_board()
		return true
	_start_heat()
	return true


## A heat's result made up for --event_skip: its sailors by their seed, turned by a number that
## changes from heat to heat (the same every time).
func _made_up_order(number: int) -> PackedInt32Array:
	var sailors: Array = Array(week.ladder.sailors_in(week.next_heat()))
	sailors.sort_custom(func(a: int, b: int) -> bool: return week.ladder.seeds.find(a) < week.ladder.seeds.find(b))
	var order: PackedInt32Array = PackedInt32Array()
	for i: int in sailors.size():
		order.append(sailors[(i + number % 3) % sailors.size()])
	return order


## B: the bracket on or off. Shift+B: the standings on or off.
func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_B or _board == null:
		return
	if key.shift_pressed:
		_board_by_hand = not _board_by_hand
		if _board_by_hand:
			_bracket_shown = false
	else:
		_bracket_shown = not _bracket_shown
		if _bracket_shown:
			_board_by_hand = false
	_show_the_board()
	_update_leaderboard()
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if week == null or runner == null or runner.race == null:
		return
	if Time.get_ticks_msec() >= _refresh_at_ms:
		_refresh_at_ms = Time.get_ticks_msec() + 250
		_update_leaderboard()
		if _bracket != null and _bracket.visible:
			_update_bracket()
	if _stopped or week.is_over():
		return
	var race: RaceSim = runner.race
	_count_falls(race)
	if give_up_behind_s > 0.0 and race.phase() == RaceSim.Phase.RACING and race.clock_s() >= _give_up_look_s:
		_give_up_look_s = race.clock_s() + GIVE_UP_LOOK_S
		_let_the_hopeless_give_up(race)
	if _standings_until_s > -INF and race.clock_s() >= _standings_until_s:
		_standings_until_s = -INF
		_show_the_board()
	if _trace_every_s > 0.0 and race.clock_s() >= _trace_next_s:
		_trace_next_s = race.clock_s() + _trace_every_s
		_trace(race)
	var final: bool = week.next_heat() >= EliminationLadder.LOSERS_FINAL
	if week.next_heat() == EliminationLadder.WINNERS_FINAL and not _win_said and _finished_count(race) >= 1:
		# The winners' final has its winner: the elimination is won (the places behind him are still
		# being sailed for).
		_win_said = true
		_say_the_final_win()
	if _decided_s < 0.0:
		# A heat is decided when its four who go through are home; a final when everyone is (every
		# place counts), or when the race closes its finish.
		var needed: int = race.board_count() if final else EliminationLadder.THROUGH
		var done: int = _finished_count(race) + (_retired_count(race) if final else 0)
		var too_long: bool = race.clock_s() >= HEAT_LIMIT_S
		if too_long:
			push_warning("The event's heat was not decided %.0f s after its gun: closed with the order on the water." % HEAT_LIMIT_S)
		if done >= needed or race.phase() == RaceSim.Phase.FINISHED or too_long:
			_decided_s = 0.0
			_update_leaderboard()
			_say_the_result()
		return
	_decided_s += delta
	if _decided_s >= (FINAL_HOLD_S if final else HOLD_S):
		_close_heat()


## What is on the screen besides the board at the top left: the bracket (B), or the standings (when
## asked for with Shift+B; by themselves the last elimination's result and the standings, at the
## start of an elimination's first heat and when the week is over).
func _show_the_board() -> void:
	if _board == null or week == null:
		return
	_bracket.visible = _bracket_shown and week.ladder != null
	_board.visible = (_board_by_hand or _shown_by_itself()) and not _bracket.visible
	_update_board()
	_update_bracket()


func _shown_by_itself() -> bool:
	return week != null and (week.is_over() or _standings_until_s > -INF)


## Counts each board's falls once the gun has gone (the heat's report and the result card).
func _count_falls(race: RaceSim) -> void:
	for i: int in mini(runner.opponents.size(), _falls.size()):
		var down: bool = runner.opponents[i].sim.sailor_state == WindsurferSim.SailorState.FALLEN
		if down and _was_down[i] == 0 and race.phase() == RaceSim.Phase.RACING:
			_falls[i] += 1
		_was_down[i] = 1 if down else 0


## One line per board on the log: where it is, how fast, on the board or in the water, where it is
## going and what its skipper says it is doing.
func _trace(race: RaceSim) -> void:
	for i: int in mini(runner.opponents.size(), _on_boards.size()):
		var node: WindsurferNode = runner.opponents[i]
		var at: Vector2 = race.board_position(i)
		var note: String = str(node.skipper.get("note")) if node.skipper != null and "note" in node.skipper else ""
		print("TRACE %6.1f %d %-18s (%6.0f, %6.0f) hdg %3.0f %4.1f m/s %s to %s %4.0f m%s%s | %s" % [
			race.clock_s(), i, _on_boards[i].name.left(18), at.x, at.y, node.sim.telemetry.heading_deg, node.sim.telemetry.speed_ms,
			"DOWN" if node.sim.sailor_state == WindsurferSim.SailorState.FALLEN else "up  ",
			race.next_step_name(i), race.distance_to_next_m(i),
			" FINISHED" if race.is_finished(i) else "", " AGROUND" if runner.is_aground(node) else "", note.left(90)])


## A board whose next step the heat's fourth board completed more than give_up_behind_s ago retires
## (GIVE_UP_BEHIND_S says why). The start counts as a step: a board not over the line that long after
## the fourth board is out of it too.
func _let_the_hopeless_give_up(race: RaceSim) -> void:
	var now_s: float = race.clock_s()
	for i: int in mini(race.board_count(), _on_boards.size()):
		if race.is_finished(i) or race.is_retired(i):
			continue
		var step: int = race.splits_s(i).size()
		var fourth_s: float = _fourth_at_step_s(race, step)
		if fourth_s >= 0.0 and now_s - fourth_s > give_up_behind_s:
			race.retire(i)
			print("EVENT %s gives up at %.0f s: still sailing for %s, which the heat's fourth board completed at %.0f s" % [
				_on_boards[i].name, now_s, race.next_step_name(i), fourth_s])
			_say_he_is_out(_on_boards[i])


## When the heat's fourth board completed a step (the race clock), or -1 when fewer than four have.
func _fourth_at_step_s(race: RaceSim, step: int) -> float:
	var times: Array[float] = []
	for i: int in race.board_count():
		var splits: PackedFloat32Array = race.splits_s(i)
		if splits.size() > step:
			times.append(splits[step])
	if times.size() < EliminationLadder.THROUGH:
		return -1.0
	times.sort()
	return times[EliminationLadder.THROUGH - 1]


func _retired_count(race: RaceSim) -> int:
	var count: int = 0
	for i: int in race.board_count():
		if race.is_retired(i):
			count += 1
	return count


## How many of the heat's boards have finished.
func _finished_count(race: RaceSim) -> int:
	var count: int = 0
	for i: int in race.board_count():
		if race.is_finished(i):
			count += 1
	return count


## The heat's order now: the finishers by their time, then the others as they lie on the water.
func _order_now() -> Array[EventRoster.Sailor]:
	var race: RaceSim = runner.race
	var finished: Array[int] = []
	var others: Array[int] = []
	for i: int in race.race_order():
		if race.is_finished(i):
			finished.append(i)
		else:
			others.append(i)
	finished.sort_custom(func(a: int, b: int) -> bool: return race.finish_time_s(a) < race.finish_time_s(b))
	var order: Array[EventRoster.Sailor] = []
	for i: int in finished + others:
		if i < _on_boards.size():
			order.append(_on_boards[i])
	return order


## The next heat's eight sailors onto the boards, and the countdown.
func _start_heat() -> void:
	# The heat's best of the seeding on the row's last spot, beside the committee boat, the last of
	# it on the far spot: the race puts its boards along the start row in their order, the first
	# farthest from the line (137 m against 61 m at Sotavento), and with the seeding's order on
	# the boards the favourites crossed the line 12 s after the gun and the tail-enders 2 s after
	# it (the middle of 80 boards each, 28 November 2026): the first quarter of the seeding went
	# through from 35 % of its heats, the last quarter from 72 %. Sailors choose their own spot on
	# a real line; the best start by the boat.
	_on_boards = week.sailors_now()
	_on_boards.reverse()
	_decided_s = -1.0
	_win_said = false
	_out_said.clear()
	_give_up_look_s = -INF
	_falls.resize(_on_boards.size())
	_falls.fill(0)
	_was_down.resize(_on_boards.size())
	_was_down.fill(0)
	_trace_next_s = -INF
	if _on_boards.size() != runner.opponents.size():
		push_warning("The event's heat has %d sailors for %d boards: the week stops." % [_on_boards.size(), runner.opponents.size()])
		_stopped = true
		return
	var skippers: Array[RaceSkipper] = []
	for sailor: EventRoster.Sailor in _on_boards:
		skippers.append(sailor.make_skipper())
	# Behind the line with a short countdown: no sail out to the start, no wait (Max).
	runner.setup.prestart_s = countdown_s
	runner.setup.free_sail_s = 0.0
	runner.setup.spawn = RaceSetup.Spawn.LINE
	# An elimination's first heat after the first: the standings on the screen while it is called.
	_standings_until_s = (-countdown_s + STANDINGS_SHOWN_S) if week.next_heat() == 1 and not week.results.is_empty() else -INF
	runner.change_skippers(skippers)
	runner.restart()
	# After the restart: it draws each skipper's numbers from his persona for this race.
	for node: WindsurferNode in runner.opponents:
		var skipper: Skipper = node.skipper as Skipper
		if skipper == null or skipper.config == null:
			continue
		if mark_margin_m > 0.0:
			skipper.config.mark_margin_m = maxf(skipper.config.mark_margin_m, mark_margin_m)
		if not round_early:
			skipper.config.round_early = false
			skipper.config.gybe_at_mark = false
		_apply_skipper_overrides(skipper.config)
	_tell_the_cut()
	if runner.hud != null:
		# The race's own results card names the heat.
		runner.hud.results_heading = "%s  ·  Elimination %d" % [EliminationLadder.heat_name(week.next_heat()), week.elimination]
	_update_leaderboard()
	_show_the_board()
	_update_board()
	_say_the_heat()


## The TV director and the commentator learn whether this heat has a cut (four go through: the fight
## for fourth comes first, Max's T18) or is a final (no cut: the leader as before).
func _tell_the_cut() -> void:
	var cut: int = 0 if week.next_heat() >= EliminationLadder.LOSERS_FINAL else EliminationLadder.THROUGH
	if watch != null and watch.tv != null and watch.tv.director != null:
		watch.tv.director.cut_place = cut
	if _commentary() != null and _commentary().director != null:
		_commentary().director.cut_place = cut


## The heat on the water is over for the book-keeping: its order handed in, the week saved, the
## next heat called (or the week closed).
func _close_heat() -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	for sailor: EventRoster.Sailor in _order_now():
		ids.append(sailor.id)
	_log_heat()
	if not week.record_heat(ids):
		push_warning("The event's heat result didn't fit its heat: the week stops.")
		_stopped = true
		return
	week.save_to(SAVE_PATH % save_name)
	_write_the_results()
	if week.is_over() or week.next_heat() == 1:
		# An elimination is over: its first eight and the standings' first eight on the log.
		var last: PackedInt32Array = week.results[week.results.size() - 1]
		var first: PackedStringArray = PackedStringArray()
		var top: PackedStringArray = PackedStringArray()
		for place: int in 8:
			first.append("%d %s" % [place + 1, week.roster.sailor(last[place]).name])
			top.append("%d %s (%s)" % [place + 1, week.roster.sailor(week.standings()[place]).name, String.num(week.total_of(week.standings()[place]), 1)])
		print("EVENT elimination %d is over: %s" % [week.results.size(), ", ".join(first)])
		print("EVENT standings after %d of %d: %s" % [week.results.size(), week.total_eliminations(), ", ".join(top)])
	if _heats_left > 0:
		_heats_left -= 1
		if _heats_left == 0:
			_stopped = true
			_update_leaderboard()
			if DisplayServer.get_name() == "headless":
				# A test without a window has seen what it asked for.
				get_tree().quit()
			return
	if week.is_over():
		_update_leaderboard()
		_show_the_board()
		_update_board()
		_say_the_champion()
		return
	_start_heat()


## The heat's result on the log: the order, each finisher's time, the others' place on the water.
func _log_heat() -> void:
	var race: RaceSim = runner.race
	var words: PackedStringArray = PackedStringArray()
	var order: Array[EventRoster.Sailor] = _order_now()
	for place: int in order.size():
		var board: int = _on_boards.find(order[place])
		var time: String = "%.1f s" % race.finish_time_s(board) if race.is_finished(board) else (
			("gave up before %s" if race.is_retired(board) else "racing to %s") % race.next_step_name(board))
		var splits: PackedStringArray = PackedStringArray()
		for split: float in race.splits_s(board):
			splits.append("%.0f" % split)
		words.append("%d %s (seed %d, %s, falls %d, splits %s)" % [place + 1, order[place].name, week.ladder.seeds.find(order[place].id) + 1, time, _falls[board] if board < _falls.size() else 0, " ".join(splits)])
	print("EVENT elimination %d, %s: %s" % [week.elimination, EliminationLadder.heat_name(week.next_heat()), "; ".join(words)])


## The results file beside the save (RESULTS_PATH), rewritten whole.
func _write_the_results() -> void:
	var file: FileAccess = FileAccess.open(RESULTS_PATH % save_name, FileAccess.WRITE)
	if file != null:
		file.store_string(week.results_text())


# ---------------------------------------------------------------- the commentary

## The commentary of the watched race, or null when there is none.
func _commentary() -> Commentary:
	return watch.commentary if watch != null else null


## Every sailor's country words, for the commentator's "the Italian" and "the Polish rider".
func _tell_the_commentary_the_countries() -> void:
	var commentary: Commentary = _commentary()
	if commentary == null:
		return
	for sailor: EventRoster.Sailor in week.roster.sailors:
		if sailor.national != "" and sailor.nation_adj != "":
			commentary.nations[sailor.name] = PackedStringArray([sailor.national, sailor.nation_adj])


## A heat as the commentator says it: "heat three of the first round", "the second semi-final".
static func heat_words(heat: int) -> String:
	if heat <= 4:
		return "heat %s of the first round" % NUMBER_WORDS[heat - 1]
	if heat <= 8:
		return "heat %s of the second round" % NUMBER_WORDS[heat - 1]
	if heat <= 12:
		return "the %s quarter-final" % ORDER_WORDS[heat - 9]
	if heat <= 14:
		return "the %s semi-final" % ORDER_WORDS[heat - 13]
	return "the losers' final" if heat == EliminationLadder.LOSERS_FINAL else "the winners' final"


## Where a heat's first four go: "the quarter-finals", "the semi-finals", "the winners' final".
static func round_words(heat: int) -> String:
	if heat <= 4:
		return "the second round"
	if heat <= 8:
		return "the quarter-finals"
	if heat <= 12:
		return "the semi-finals"
	return "the winners' final"


static func elimination_words(number: int) -> String:
	return "elimination %s" % (NUMBER_WORDS[number - 1] if number >= 1 and number <= NUMBER_WORDS.size() else str(number))


## A moment of the event for the commentary: its words for the heat, the elimination and the event,
## and whether the heat is a final.
func _moment(what: String, level: int, heat: int, elimination: int) -> RaceMoment:
	var moment: RaceMoment = RaceMoment.make(what, -1, level, runner.race.clock_s() if runner.race != null else 0.0)
	moment.words["heat"] = heat_words(heat)
	moment.words["round"] = round_words(heat)
	moment.words["elimination"] = elimination_words(elimination)
	moment.words["event"] = week.spoken
	moment.tags.append("final" if heat >= EliminationLadder.LOSERS_FINAL else "not_final")
	return moment


## The sailor a moment is about: his board when he is on the water, and his name and country as words
## (so a sailor who is not in this heat, the event's leader, can be named too).
func _about(moment: RaceMoment, sailor: EventRoster.Sailor, second: EventRoster.Sailor = null) -> void:
	moment.board = _on_boards.find(sailor)
	moment.words["rider"] = sailor.name
	if sailor.national != "":
		moment.words["national"] = sailor.national
	if sailor.nation_adj != "":
		moment.words["nation_adj"] = sailor.nation_adj
	if second != null:
		moment.board2 = _on_boards.find(second)
		moment.words["rider2"] = second.name


## The heat called (and, at an elimination's first heat after the first, the standings), and its
## favourite: the best of the elimination's seeding in it.
func _say_the_heat() -> void:
	var commentary: Commentary = _commentary()
	if commentary == null or week.is_over() or _stopped:
		return
	var heat: int = week.next_heat()
	var final: bool = heat >= EliminationLadder.LOSERS_FINAL
	var moments: Array[RaceMoment] = []
	if heat == 1 and not week.results.is_empty():
		var order: PackedInt32Array = week.standings()
		var standings: RaceMoment = _moment("standings", 2, heat, week.results.size())
		_about(standings, week.roster.sailor(order[0]), week.roster.sailor(order[1]))
		moments.append(standings)
	var called: RaceMoment = _moment("heat_called", 3 if final else 2, heat, week.elimination)
	if heat == 1:
		called.tags.append("opening")
	moments.append(called)
	var best: EventRoster.Sailor = null
	for sailor: EventRoster.Sailor in _on_boards:
		if best == null or week.ladder.seeds.find(sailor.id) < week.ladder.seeds.find(best.id):
			best = sailor
	if best != null:
		var favourite: RaceMoment = _moment("heat_favourite", 2, heat, week.elimination)
		_about(favourite, best)
		# His place in the event so far (before the first result: in the ranking he came with).
		favourite.place = week.standings().find(best.id) + 1
		if favourite.place == 1 and not week.results.is_empty():
			favourite.tags.append("event_leader")
		moments.append(favourite)
	commentary.hear(moments)


## The winners' final has its first board home: who won the elimination, and from whom (the board
## behind him on the water now).
func _say_the_final_win() -> void:
	var commentary: Commentary = _commentary()
	var order: Array[EventRoster.Sailor] = _order_now()
	if commentary == null or order.size() < 2:
		return
	var won: RaceMoment = _moment("final_win", 4, week.next_heat(), week.elimination)
	_about(won, order[0], order[1])
	commentary.hear([won])


## A decided heat: who goes through and the favourite who doesn't (a final has no one going
## through: its winner is named as he finishes, _say_the_final_win()).
func _say_the_result() -> void:
	var commentary: Commentary = _commentary()
	if commentary == null:
		return
	var heat: int = week.next_heat()
	var order: Array[EventRoster.Sailor] = _order_now()
	if order.size() < EliminationLadder.HEAT_SIZE:
		return
	var moments: Array[RaceMoment] = []
	if heat < EliminationLadder.LOSERS_FINAL:
		var through: RaceMoment = _moment("heat_through", 2, heat, week.elimination)
		_about(through, order[0], order[1])
		moments.append(through)
		var best_out: EventRoster.Sailor = null
		for place: int in range(EliminationLadder.THROUGH, order.size()):
			if best_out == null or week.ladder.seeds.find(order[place].id) < week.ladder.seeds.find(best_out.id):
				best_out = order[place]
		commentary.hear(moments)
		if best_out != null:
			_say_he_is_out(best_out)
		return
	commentary.hear(moments)


## A sailor is out of a heat four go through from (he gave up, or the four are home without him):
## said once per sailor and heat, louder for a favourite of the elimination's seeding. Nothing in a
## final (no one goes through from it).
func _say_he_is_out(sailor: EventRoster.Sailor) -> void:
	var commentary: Commentary = _commentary()
	var heat: int = week.next_heat()
	if commentary == null or heat >= EliminationLadder.LOSERS_FINAL or _out_said.has(sailor.id):
		return
	_out_said.append(sailor.id)
	var seed: int = week.ladder.seeds.find(sailor.id)
	var out: RaceMoment = _moment("heat_out", 4 if seed < SHOCK_SEEDS else (3 if seed < UPSET_SEEDS else 2), heat, week.elimination)
	_about(out, sailor)
	commentary.hear([out])


## The week is over: the champion.
func _say_the_champion() -> void:
	var commentary: Commentary = _commentary()
	if commentary == null or week.standings().is_empty():
		return
	var won: RaceMoment = _moment("event_win", 4, EliminationLadder.WINNERS_FINAL, week.total_eliminations())
	_about(won, week.roster.sailor(week.standings()[0]), week.roster.sailor(week.standings()[1]))
	commentary.hear([won])


# ---------------------------------------------------------------- the cards

func _build_cards() -> void:
	_leaderboard = EventLeaderboard.new()
	if watch != null:
		# Under watch mode's own cards (the speed, the AI's head), in their corner.
		watch.add_card(_leaderboard)
	else:
		hud.add_part(_leaderboard)
		_leaderboard.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, int(Hud.MARGIN))
	_bracket = EventBracket.new()
	_bracket.keep_clear_of = _leaderboard
	hud.add_part(_bracket)
	_bracket.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bracket.visible = false
	_board = PanelContainer.new()
	_board.name = "EventBoard"
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Not see-through: it may lie over the board at the top left.
	var board_style: StyleBoxFlat = HudStyle.card(14.0)
	board_style.bg_color = Color(board_style.bg_color, 0.97)
	_board.add_theme_stylebox_override("panel", board_style)
	hud.add_part(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_board.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_board.grow_vertical = Control.GROW_DIRECTION_BOTH
	# A little under the middle, clear of the subtitle at the bottom (checked at 1280 x 720 and at
	# Max's 3137 x 1263).
	_board.offset_top += 30.0
	_board.offset_bottom += 30.0
	_board_text = HudStyle.label(HudStyle.mono(500), 15)
	_board.add_child(_board_text)
	_board.visible = false


## The board at the top left (EventLeaderboard), filled from the week and the heat on the water.
func _update_leaderboard() -> void:
	if _leaderboard == null or week == null:
		return
	var rows: Array[EventLeaderboard.Row] = []
	var footer: String = ""
	if watch == null or watch.screen == WatchMode.Screen.FULL:
		footer = "B: the ladder   ·   Shift+B: the standings"
	if week.is_over():
		var order: PackedInt32Array = week.standings()
		for place: int in mini(8, order.size()):
			var sailor: EventRoster.Sailor = week.roster.sailor(order[place])
			rows.append(_row(str(place + 1), sailor, "", String.num(week.total_of(sailor.id), 1)))
		var champion: EventRoster.Sailor = week.roster.sailor(order[0])
		_leaderboard.set_rows(week.title, "The week is over: the final standings", "Champion: %s" % champion.name, "", rows, 0, footer)
		return
	var heat: int = week.next_heat()
	var subtitle: String = "%s  ·  Elimination %d of %d" % [String(week.day_of(week.elimination).get("day", "")), week.elimination, week.total_eliminations()]
	var race: RaceSim = runner.race
	var finals: bool = heat >= EliminationLadder.LOSERS_FINAL
	var before_gun: bool = race == null or race.phase() == RaceSim.Phase.PRE_START or _on_boards.size() != race.board_count()
	if before_gun:
		# The eight with where each comes from: his seed, or his place in the heat before.
		for sailor: EventRoster.Sailor in week.sailors_now():
			rows.append(_row("", sailor, comes_from(heat, sailor.id), ""))
		var countdown: String = "START %s" % RaceHud.clock(race.countdown_s()) if race != null else ""
		_leaderboard.set_rows(week.title, subtitle, EliminationLadder.heat_name(heat), countdown, rows, 0, footer)
		return
	var order_now: Array[EventRoster.Sailor] = _order_now()
	var leader: int = _on_boards.find(order_now[0]) if not order_now.is_empty() else -1
	var followed: int = runner.followed_index()
	var decided: bool = _decided_s >= 0.0
	for place: int in order_now.size():
		var board: int = _on_boards.find(order_now[place])
		# No gap for the leader, nor for a board that gave up (it no longer races to the finish).
		var gap: String = "" if place == 0 or race.is_retired(board) else RaceHud.gap_between(race, board, leader).trim_suffix(" s")
		var row: EventLeaderboard.Row = _row(str(place + 1), order_now[place], _going(race, board), gap)
		row.followed = board == followed
		row.out = race.is_retired(board)
		if decided and not finals:
			row.through = place < EliminationLadder.THROUGH
			row.out = not row.through
			row.gap = "through" if row.through else "out"
		rows.append(row)
	var clock: String = ("RESULT" if finals else "DECIDED") if decided else RaceHud.clock(race.race_time_s())
	_leaderboard.set_rows(week.title, subtitle, EliminationLadder.heat_name(heat), clock, rows, 0 if finals else EliminationLadder.THROUGH, footer)


func _row(place: String, sailor: EventRoster.Sailor, going: String, gap: String) -> EventLeaderboard.Row:
	var row: EventLeaderboard.Row = EventLeaderboard.Row.new()
	row.place = place
	row.code = sailor.sail_number.get_slice("-", 0)
	row.name = sailor.name
	row.going = going
	row.gap = gap
	return row


## Where a board is going, in a word: "mark 2", "finish", "finished", "gave up".
func _going(race: RaceSim, board: int) -> String:
	if race.is_finished(board):
		return "finished"
	if race.is_retired(board):
		return "gave up"
	return race.next_step_name(board).trim_prefix("the ")


## Where a sailor of a heat comes from: "seed 12" (he sails for the first time in this elimination)
## or "1st R1 heat 3" (his place in the heat before); "" when the ladder doesn't know.
func comes_from(heat: int, id: int) -> String:
	if week == null or week.ladder == null:
		return ""
	if week.ladder.fresh_in(heat).has(id):
		return "seed %d" % (week.ladder.seeds.find(id) + 1)
	for earlier: int in EliminationLadder.fed_from(heat):
		var at: int = week.ladder.result_of(earlier).find(id)
		if at >= 0:
			return "%s %s" % [RaceHud.ordinal(at + 1), EventBracket.short_heat_name(earlier)]
	return ""


## The board's words (for the tests and the log).
func card_text() -> String:
	_update_leaderboard()
	return _leaderboard.text() if _leaderboard != null else ""


## The bracket's words (for the tests and the log).
func bracket_text() -> String:
	_update_bracket()
	return _bracket.text() if _bracket != null else ""


## The bracket of the elimination being sailed, with the heat on the water's order now.
func _update_bracket() -> void:
	if _bracket == null or week == null or week.ladder == null:
		return
	var live: PackedInt32Array = PackedInt32Array()
	var race: RaceSim = runner.race if runner != null else null
	if race != null and race.phase() != RaceSim.Phase.PRE_START and _on_boards.size() == race.board_count():
		for sailor: EventRoster.Sailor in _order_now():
			live.append(sailor.id)
	_bracket.show_ladder(week, week.next_heat(), live)


## The standings' words: the last finished elimination's first eight and the standings' first ten.
func board_text() -> String:
	if week == null:
		return ""
	var lines: PackedStringArray = PackedStringArray()
	if not week.results.is_empty():
		var last: PackedInt32Array = week.results[week.results.size() - 1]
		lines.append("%s" % week.title.to_upper())
		lines.append("")
		lines.append("ELIMINATION %d  ·  THE RESULT" % week.results.size())
		for place: int in mini(8, last.size()):
			var sailor: EventRoster.Sailor = week.roster.sailor(last[place])
			lines.append("%2d  %-22s %-8s" % [place + 1, sailor.name, sailor.sail_number])
		lines.append("")
	var finished: int = week.results.size()
	var dropped: int = EventWeek.dropped_after(finished)
	lines.append("%s after %d of %d eliminations%s" % ["FINAL STANDINGS" if week.is_over() else "STANDINGS", finished, week.total_eliminations(),
		"" if dropped == 0 else (" (%d dropped)" % dropped)])
	var order: PackedInt32Array = week.standings()
	for place: int in mini(10, order.size()):
		var sailor: EventRoster.Sailor = week.roster.sailor(order[place])
		lines.append("%2d  %-22s %-8s %6s" % [place + 1, sailor.name, sailor.sail_number,
			String.num(week.total_of(sailor.id), 1) if finished > 0 else ""])
	return "\n".join(lines)


func _update_board() -> void:
	if _board_text != null and _board.visible:
		_board_text.text = board_text()
