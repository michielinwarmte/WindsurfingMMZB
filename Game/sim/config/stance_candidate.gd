class_name StanceCandidate
extends Resource
## The stance plan's switches (Documentation/reports/stance/PLAN.md, rule 1 of section 5; package P0, step 2;
## PHYSICS_SPEC.md 17.20). Every change that plan makes to how the game sails, in the physics or in the player's
## steering, is a field here, off or neutral by default: with every field at its default the game sails bit for
## bit as at commit 0906d09 (test_stance_candidate.gd). The numbers are in Game/config/stance_candidate.tres.
##
## How a switch reaches every board:
## - One shared instance, active(): made the first time it is asked for, from the .tres file's numbers and then
##   the command line's --stance.<field>=<n> (as --sail.<field>= sets a sail's number; a bool is on for any
##   number but 0). It reads the command line itself because the player's board is made before main.gd reads its
##   options.
## - Every WindsurferSim takes its own copy of it when it is made (WindsurferSim.stance_candidate): the player's
##   board, every AI board of a race, a board made again after a change of gear, every tool's and test's board.
##   Every PlayerController does the same (PlayerController.stance_candidate).
## - Tests and tools may put another in its place with use() before they make boards; forget_active() makes the
##   next active() read the file and the command line again.
##
## Threads: the shared instance is a static (read without the engine's lock), and each board's copy is its own,
## so boards stepped side by side on worker threads share no object. A package that reads a switch inside the
## substeps copies it into the simulation's own fields in WindsurferSim._copy_configs(), as every config is
## copied, and reads it there (reading a field of another object from a worker thread takes the engine's lock).
##
## A package that adds a switch: an @export field here, off or neutral, with its line in the .tres file, a note
## of the package that uses it, and its row in PHYSICS_SPEC.md.

## The game's numbers.
const FILE: String = "res://config/stance_candidate.tres"
## The command line's group: --stance.<field>=<n>.
const GROUP: String = "stance"

## Package P1 (the player's rig leans with his body): the PlayerController's course hold and turns
## (PlayerController._steer_at_rate) take the rake first and leave the rig's windward lean to the body, as the
## autopilot's Helm.hold_rake_first does, instead of tilting the rig to leeward by as much as it rakes it
## (Helm.steer). The slow trim goes into the rake up to its stop; the quick corrections and the rest of the trim tilt
## the rig. **It reaches the race fleet's boards too**: they steer through a PlayerController with AiHands
## (race_runner.gd), the same helm as the player's, and every board sails the same candidate (CLAUDE.md,
## architecture rule 7). The autopilot already rakes first and does not read it. Off: Helm.steer, bit for bit.
@export var player_rake_first: bool = false
## With player_rake_first on: how much of the steady helm the rake carries alone, 0 to 1 (1: all of it, as the
## autopilot; 0.5: half of it, the other half tilting the rig as Helm.steer does). No effect with the switch off.
@export_range(0.0, 1.0) var player_rake_first_share: float = 1.0

static var _active: StanceCandidate = null
## What the command line set when the shared instance was made, one line per field ("player_rake_first false ->
## true"), for the log.
static var _command_line_lines: PackedStringArray = PackedStringArray()


## The shared instance every board copies when it is made (see the top of this file).
static func active() -> StanceCandidate:
	if _active == null:
		var made: StanceCandidate = (load(FILE) as StanceCandidate).duplicate() as StanceCandidate
		_command_line_lines = made.set_from(command_line_options())
		_active = made
	return _active


## Puts this candidate in place of the shared one: boards and controllers made from now on copy it.
static func use(candidate: StanceCandidate) -> void:
	_active = candidate
	_command_line_lines = PackedStringArray()


## The next active() reads the .tres file and the command line again (a test puts the game's back with it).
static func forget_active() -> void:
	_active = null
	_command_line_lines = PackedStringArray()


## Sets the --stance.<field>= options among these on the shared instance (a tool that has its options from
## somewhere other than the command line); returns the lines that say what was set. Boards made before keep their
## own copies.
static func apply_options(options: Dictionary[String, String]) -> PackedStringArray:
	return active().set_from(options)


## What the command line set on the shared instance (empty when it set nothing, or when use() put another in its
## place): the lines main.gd and the dev tools print.
static func command_line_lines() -> PackedStringArray:
	active()
	return _command_line_lines


## The command line's --stance.<field>=<n> options, as "stance.<field>" -> "<n>".
static func command_line_options() -> Dictionary[String, String]:
	var options: Dictionary[String, String] = {}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--" + GROUP + ".") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			options[parts[0]] = parts[1]
	return options


## Sets this candidate's fields from the "stance.<field>" options among these (other keys are left alone); a
## field that does not exist, or is not a number or a bool, is reported as an error and skipped. Returns one line
## per field set.
func set_from(options: Dictionary[String, String]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for key: String in options:
		var parts: PackedStringArray = key.split(".", true, 1)
		if parts.size() != 2 or parts[0] != GROUP:
			continue
		var field: String = parts[1]
		if not (field in self):
			push_error("No stance switch '%s' to set." % key)
			continue
		var current: Variant = get(field)
		var number: float = options[key].to_float()
		var value: Variant = number
		if current is bool:
			value = number != 0.0
		elif current is int:
			value = int(number)
		elif not (current is float):
			push_error("'%s' is not a number: it cannot be set from the command line." % key)
			continue
		set(field, value)
		lines.append("%s %s -> %s" % [field, str(current), str(value)])
	return lines


## How much of the PlayerController's steady helm the rake carries alone: 0 with player_rake_first off (Helm.steer),
## otherwise player_rake_first_share. A method, so a controller on a worker thread reads it without the engine's lock.
func rake_first_share() -> float:
	return clampf(player_rake_first_share, 0.0, 1.0) if player_rake_first else 0.0


## This candidate's own copy, for one board (a simulation or a controller).
func board_copy() -> StanceCandidate:
	return duplicate() as StanceCandidate
