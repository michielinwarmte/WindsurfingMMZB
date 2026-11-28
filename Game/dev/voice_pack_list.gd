extends Node
## The lines of a voice pack for one heat of the live week (COMMENTARY_V2_PLAN.md, the showcase of
## 28 November 2026; Max: "quality above quantity"): the commentary's best lines with their slots
## filled for that heat's eight sailors exactly as the game fills them, each with the file name the
## game looks for (CommentaryVoice.pack_key). tools/broadcast/voice_pack/make_pack.py then makes every
## line in the real commentator's cloned voice; the game plays them with --commentary_voice_pack.
##
## Few lines, well made: per moment the lines he says most (`--plain`, default 5), the most said line
## with a sailor's name for each of the eight (`--named`, default 1; three for "identify", his most said
## kind) and the two most said lines with a place for each place. Left out: the "{rider} ... {place}"
## rundown lines (64 for each, and dull; `--rundown=1` adds the most said one), the moments a first-round
## heat never has (`--skip`, default final_win,event_win), and lines with a second sailor, a brand, a
## colour, a mark or a leg (too many to make for one heat).
##
## A scene (not a -s script: the game's autoloads, which the voice and the event need, load only so):
##   tools/godot.sh --headless --path Game res://dev/voice_pack_list.tscn -- --out=<file.json> [--plain=5] [--named=1] [--rundown=0] [--skip=final_win,event_win] [--schedule=sotavento_2026]

const EVENT_WORDS: PackedStringArray = ["heat", "round", "elimination", "event"]


func _ready() -> void:
	var out: String = ""
	var plain_most: int = 5
	var named_most: int = 1
	var schedule: String = "sotavento_2026"
	# The moments a first-round heat never has (a final's and the week's win).
	var skip: PackedStringArray = ["final_win", "event_win"]
	var rundown_most: int = 0
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--plain="):
			plain_most = int(arg.trim_prefix("--plain="))
		elif arg.begins_with("--named="):
			named_most = int(arg.trim_prefix("--named="))
		elif arg.begins_with("--rundown="):
			rundown_most = int(arg.trim_prefix("--rundown="))
		elif arg.begins_with("--skip="):
			skip = PackedStringArray(arg.trim_prefix("--skip=").split(",", false))
		elif arg.begins_with("--schedule="):
			schedule = arg.trim_prefix("--schedule=")
	var week: EventWeek = EventWeek.start(schedule)
	if out == "" or week == null:
		push_error("voice_pack_list: give --out=<file.json> (and a schedule that starts)")
		get_tree().quit(1)
		return
	var config: CommentaryConfig = load("res://config/commentary_default.tres") as CommentaryConfig
	var bank: CommentaryBank = CommentaryBank.load_file()
	bank.add_file(CommentaryBank.EVENT_PATH)
	var director: CommentaryDirector = CommentaryDirector.new(bank, config)
	var look: RaceLook = RaceLook.new()
	var heat: int = week.next_heat()
	var sailors: Array[EventRoster.Sailor] = week.sailors_now()
	var fixed: Dictionary[String, String] = {"heat": EventBroadcast.heat_words(heat), "round": EventBroadcast.round_words(heat),
		"elimination": EventBroadcast.elimination_words(week.elimination), "event": week.spoken}
	var entries: Array[Dictionary] = []
	var seen: Dictionary[String, bool] = {}
	var moments: PackedStringArray = PackedStringArray()
	for line: CommentaryBank.Line in bank.lines:
		if not moments.has(line.moment):
			moments.append(line.moment)
	for moment_name: String in moments:
		var lines: Array[CommentaryBank.Line] = bank.lines_for(moment_name).duplicate()
		lines.sort_custom(func(a: CommentaryBank.Line, b: CommentaryBank.Line) -> bool: return a.count > b.count)
		var taken: Dictionary[String, int] = {"plain": 0, "named": 0, "place": 0, "rundown": 0}
		if skip.has(moment_name):
			continue
		var most: Dictionary[String, int] = {"plain": plain_most, "named": 3 if moment_name == "identify" else named_most,
			"place": 2, "rundown": rundown_most if moment_name == "rundown" else 0}
		for line: CommentaryBank.Line in lines:
			var kind: String = _kind(line)
			if kind == "" or taken[kind] >= most[kind]:
				continue
			taken[kind] += 1
			for words: Dictionary[String, String] in _fillings(kind, sailors, fixed):
				var moment: RaceMoment = RaceMoment.make(moment_name)
				moment.words = words
				var text: String = director.fill(line, moment, look)
				if text == "":
					continue
				var key: String = CommentaryVoice.pack_key(text, line.level)
				if seen.has(key):
					continue
				seen[key] = true
				entries.append({"key": key, "text": text, "level": line.level, "moment": moment_name, "id": line.id})
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"heat": heat, "heat_name": EliminationLadder.heat_name(heat), "schedule": schedule,
		"sailors": sailors.map(func(s: EventRoster.Sailor) -> String: return s.name), "lines": entries}, " "))
	file.close()
	print("voice_pack_list: %d lines for %s (%s) into %s" % [entries.size(), EliminationLadder.heat_name(heat), ", ".join(sailors.map(func(s: EventRoster.Sailor) -> String: return s.name)), out])
	get_tree().quit(0)


## Which kind of line for the pack: "plain" (no slot but the heat's own words), "named" (a sailor's name),
## "place" (a place), "rundown" (a name and a place), or "" (left out).
static func _kind(line: CommentaryBank.Line) -> String:
	var own: PackedStringArray = PackedStringArray()
	for slot: String in line.slots:
		if not EVENT_WORDS.has(slot):
			own.append(slot)
	own.sort()
	match ",".join(own):
		"":
			return "plain"
		"rider":
			return "named"
		"place":
			return "place"
		"place,rider":
			return "rundown"
	return ""


## Every filling of a kind of line: the heat's own words, with each sailor, each place or both.
static func _fillings(kind: String, sailors: Array[EventRoster.Sailor], fixed: Dictionary[String, String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match kind:
		"plain":
			out.append(fixed.duplicate())
		"named":
			for sailor: EventRoster.Sailor in sailors:
				var words: Dictionary[String, String] = fixed.duplicate()
				words["rider"] = sailor.name
				out.append(words)
		"place":
			for place: int in range(1, sailors.size() + 1):
				var words: Dictionary[String, String] = fixed.duplicate()
				words["place"] = CommentaryWords.place_word(place)
				out.append(words)
		"rundown":
			for sailor: EventRoster.Sailor in sailors:
				for place: int in range(1, sailors.size() + 1):
					var words: Dictionary[String, String] = fixed.duplicate()
					words["rider"] = sailor.name
					words["place"] = CommentaryWords.place_word(place)
					out.append(words)
	return out
