class_name EliminationLadder
extends RefCounted
## One slalom elimination of 64 sailors: 16 heats of 8 (Max, 27 November 2026: "the whole slalom
## week with eliminations with 64 people in brackets"; Documentation/reports/broadcast/
## EVENT_WEEK_PLAN.md). Plain book-keeping: who is in which heat, who goes through, everyone's
## place at the end. No sailing here: a heat's finishing order is handed in (record()).
##
## The heats, in the order they are sailed, as the tour runs them (Max, 28 November 2026, after
## watching the first build: "the ladder system is a bit different in the pwa", "it uses seeded
## riders from the last elimination who've reached the semifinals"; his picture of the 2018
## elimination 1; backlog E11.S13 T13, question Q67, option a: the lead's reading for 64):
## - 1 to 4: round 1, seeds 33 to 64 (eight in each heat).
## - 5 to 8: round 2. Each holds the first four of ONE round-1 heat (5 from 1 ... 8 from 4) and four
##   of seeds 17 to 32, who sail for the first time.
## - 9 to 12: the quarter-finals. Each holds the first four of one round-2 heat (9 from 5 ... 12 from
##   8) and four of seeds 1 to 16, the best of the fleet, who come in fresh.
## - 13 and 14: the semi-finals (quarter-finals 9+10 and 11+12: the first four of each).
## - 15: the losers' final (places 9 to 16: the last four of each semi-final).
## - 16: the winners' final (places 1 to 8: the first four of each semi-final).
## The first THROUGH of a heat go through. Places 49 to 64 go to those knocked out in round 1, 33 to
## 48 in round 2, 17 to 32 in the quarter-finals: by their place in their heat, then by their seed.
##
## How the seeds of one round are spread over its four heats (SPREAD, THE LEAD'S CHOICE: the tour's
## own rule was not in the picture): seeds 1 and 2 of a group go to heats on opposite halves of the
## ladder (they can only meet in the winners' final), and every heat gets one of the group's best
## and one of its last. The seeds 17 to 32 run the other way round from the seeds 33 to 64, so the
## best of round 2 does not join the path of the best of round 1.
##
## Checked against the 2026 streams' commentary (27 November 2026, step W0 of the plan): heats of
## eight, the first four go through ("top four will qualify", "four riders will go through"), then
## the quarter-finals, the semi-finals, a winners' final and a losers' final ("runners-up final:
## this is to decide nine to 16th"). NOT SAID ON THE STREAMS, so still the lead's reading: how those
## knocked out in the same round are ranked against each other. And a sailor over the line early is
## out of his heat there ("all jumped the gun, so three guys were out"); the game's race lets him go
## back and start again (a question for Max, Q61).

const SAILORS: int = 64
const HEAT_SIZE: int = 8
const THROUGH: int = 4
const HEATS: int = 16
const LOSERS_FINAL: int = 15
const WINNERS_FINAL: int = 16

## Each later heat's feeding heats: one for round 2 and the quarter-finals (with fresh seeds beside
## its four), two for a semi-final.
const FEEDS: Dictionary[int, Array] = {
	5: [1], 6: [2], 7: [3], 8: [4], 9: [5], 10: [6], 11: [7], 12: [8], 13: [9, 10], 14: [11, 12]}
## The three rounds that seeds come into: round 1 (seeds 33 to 64), round 2 (17 to 32 come in),
## the quarter-finals (1 to 16 come in): their heats, and the seeds (0-based, from and to) that
## sail first in each.
const ROUND_HEATS: Array[Array] = [[1, 2, 3, 4], [5, 6, 7, 8], [9, 10, 11, 12]]
const ROUND_SEEDS: Array[Vector2i] = [Vector2i(32, 64), Vector2i(16, 32), Vector2i(0, 16)]
## How a group of seeds is dealt over a round's four heats, four at a time, the best first: the
## heat (0 to 3 within the round) for each seed of a row of four. Heats 0+1 and 2+3 lead to the same
## semi-final, so a group's seeds 1 and 2 go to 0 and 2; the next row runs back. SPREAD_BACK is the
## same turned round (round 2's seeds: their best into the path of round 1's fourth-best heat).
const SPREAD: Array[Array] = [[0, 2, 3, 1], [1, 3, 2, 0]]
const SPREAD_BACK: Array[Array] = [[1, 3, 2, 0], [0, 2, 3, 1]]

## The sailors' ids by seed, the best first.
var seeds: PackedInt32Array = PackedInt32Array()
## heat number -> the ids in it, in start order (the better seed first); empty until it is known.
var _in_heat: Dictionary[int, PackedInt32Array] = {}
## heat number -> the ids in finishing order; missing until the heat is sailed.
var _result: Dictionary[int, PackedInt32Array] = {}
## heat number -> the seeds who sail for the first time in it (round 2 and the quarter-finals; the
## whole heat in round 1), known from the start.
var _fresh: Dictionary[int, PackedInt32Array] = {}


## A ladder for 64 ids in seed order (the favourite first).
static func for_seeds(ids_by_seed: PackedInt32Array) -> EliminationLadder:
	assert(ids_by_seed.size() == SAILORS, "an elimination takes %d sailors" % SAILORS)
	var ladder: EliminationLadder = EliminationLadder.new()
	ladder.seeds = ids_by_seed.duplicate()
	for round_index: int in ROUND_HEATS.size():
		var heats: Array = ROUND_HEATS[round_index]
		for heat: int in heats:
			ladder._fresh[heat] = PackedInt32Array()
		var group: Vector2i = ROUND_SEEDS[round_index]
		var spread: Array[Array] = SPREAD_BACK if round_index == 1 else SPREAD
		for seed_index: int in range(group.x, group.y):
			var row: int = (seed_index - group.x) / 4
			var column: int = (seed_index - group.x) % 4
			ladder._fresh[heats[spread[row % 2][column]]].append(ids_by_seed[seed_index])
	# Round 1 is known from the start: its heats are all fresh.
	for heat: int in ROUND_HEATS[0]:
		ladder._in_heat[heat] = ladder._fresh[heat].duplicate()
	return ladder


## The heat to sail now (1 to 16), or 0 when the elimination is over.
func next_heat() -> int:
	for heat: int in range(1, HEATS + 1):
		if not _result.has(heat):
			return heat
	return 0


func is_over() -> bool:
	return next_heat() == 0


## The ids in a heat, in start order (the better seed first); empty while the heats that feed it
## are not sailed.
func sailors_in(heat: int) -> PackedInt32Array:
	return _in_heat.get(heat, PackedInt32Array())


## A heat's finishing order, or empty when it is not sailed yet.
func result_of(heat: int) -> PackedInt32Array:
	return _result.get(heat, PackedInt32Array())


## The ids that went through from a sailed heat (the finals have none).
func through_from(heat: int) -> PackedInt32Array:
	if heat >= LOSERS_FINAL or not _result.has(heat):
		return PackedInt32Array()
	return _result[heat].slice(0, THROUGH)


## What a heat is called.
static func heat_name(heat: int) -> String:
	if heat <= 4:
		return "Round 1, heat %d" % heat
	if heat <= 8:
		return "Round 2, heat %d" % heat
	if heat <= 12:
		return "Quarter-final %d" % (heat - 8)
	if heat <= 14:
		return "Semi-final %d" % (heat - 12)
	return "Losers' final" if heat == LOSERS_FINAL else "Winners' final"


## The seeds who sail for the first time in a heat (round 2 and the quarter-finals: four; round 1:
## all eight; empty for the semi-finals and the finals).
func fresh_in(heat: int) -> PackedInt32Array:
	return _fresh.get(heat, PackedInt32Array())


## The heats whose sailors go into a heat (empty for round 1); the finals: the two semi-finals.
static func fed_from(heat: int) -> Array:
	if heat >= LOSERS_FINAL:
		return [13, 14]
	return FEEDS.get(heat, [])


## Where a heat's first four go (the semi-finals: the winners' final; the finals: 0, nobody goes on).
static func goes_to(heat: int) -> int:
	if heat >= LOSERS_FINAL:
		return 0
	if heat >= 13:
		return WINNERS_FINAL
	for later: int in FEEDS:
		if (FEEDS[later] as Array).has(heat):
			return later
	return 0


## The round a heat belongs to: 1, 2, 3 (the quarter-finals), 4 (the semi-finals), 5 (the finals).
static func round_of(heat: int) -> int:
	if heat <= 4:
		return 1
	if heat <= 8:
		return 2
	if heat <= 12:
		return 3
	return 4 if heat <= 14 else 5


## A sailed heat's finishing order handed in: every id of the heat once, the first home first
## (a board that retired, fell out or never started comes last, in the order the race had them).
## Fills the heats it feeds. False (and nothing changes) when the order doesn't fit the heat.
func record(heat: int, order: PackedInt32Array) -> bool:
	if heat != next_heat():
		return false
	var expected: PackedInt32Array = sailors_in(heat)
	if order.size() != expected.size():
		return false
	for id: int in expected:
		if order.count(id) != 1:
			return false
	_result[heat] = order.duplicate()
	for later: int in FEEDS:
		if _in_heat.has(later):
			continue
		var feeding: Array = FEEDS[later]
		var all_sailed: bool = true
		for earlier: int in feeding:
			all_sailed = all_sailed and _result.has(earlier)
		if not all_sailed:
			continue
		var sailors: PackedInt32Array = fresh_in(later).duplicate()
		for earlier: int in feeding:
			sailors += _result[earlier].slice(0, THROUGH)
		_in_heat[later] = _by_seed(sailors)
	if _result.has(13) and _result.has(14) and not _in_heat.has(LOSERS_FINAL):
		_in_heat[LOSERS_FINAL] = _by_seed(_result[13].slice(THROUGH) + _result[14].slice(THROUGH))
		_in_heat[WINNERS_FINAL] = _by_seed(_result[13].slice(0, THROUGH) + _result[14].slice(0, THROUGH))
	return true


## Everyone's place when the elimination is over: the ids from 1st to 64th. Empty before that.
func places() -> PackedInt32Array:
	if not is_over():
		return PackedInt32Array()
	var out: PackedInt32Array = _result[WINNERS_FINAL] + _result[LOSERS_FINAL]
	out += _knocked_out([9, 10, 11, 12])
	out += _knocked_out([5, 6, 7, 8])
	out += _knocked_out([1, 2, 3, 4])
	return out


## The place of an id so far: its final place when its fate is known (knocked out, or the finals
## sailed), else 0.
func place_of(id: int) -> int:
	var done: PackedInt32Array = places()
	if not done.is_empty():
		return done.find(id) + 1
	return 0


## Those knocked out of these heats: by their place in their heat, then by their seed.
func _knocked_out(heats: Array) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for place: int in range(THROUGH, HEAT_SIZE):
		var same: PackedInt32Array = PackedInt32Array()
		for heat: int in heats:
			same.append(_result[heat][place])
		out += _by_seed(same)
	return out


func _by_seed(ids: PackedInt32Array) -> PackedInt32Array:
	var sorted: Array = Array(ids)
	sorted.sort_custom(func(a: int, b: int) -> bool: return seeds.find(a) < seeds.find(b))
	return PackedInt32Array(sorted)


func to_data() -> Dictionary:
	var heats: Dictionary = {}
	for heat: int in _in_heat:
		heats[str(heat)] = Array(_in_heat[heat])
	var results: Dictionary = {}
	for heat: int in _result:
		results[str(heat)] = Array(_result[heat])
	var fresh: Dictionary = {}
	for heat: int in _fresh:
		fresh[str(heat)] = Array(_fresh[heat])
	return {"seeds": Array(seeds), "heats": heats, "results": results, "fresh": fresh}


static func from_data(data: Dictionary) -> EliminationLadder:
	var ladder: EliminationLadder = EliminationLadder.new()
	ladder.seeds = PackedInt32Array(data.get("seeds", []))
	if ladder.seeds.size() != SAILORS:
		return null
	for key: String in data.get("heats", {}):
		ladder._in_heat[key.to_int()] = PackedInt32Array(data["heats"][key])
	for key: String in data.get("results", {}):
		ladder._result[key.to_int()] = PackedInt32Array(data["results"][key])
	for key: String in data.get("fresh", {}):
		ladder._fresh[key.to_int()] = PackedInt32Array(data["fresh"][key])
	if ladder._fresh.size() != 12:
		# A ladder of the old shape (everyone in a first round of eight heats, before 28 November
		# 2026): it can't go on in the new one.
		return null
	return ladder
