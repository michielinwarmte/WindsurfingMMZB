class_name PhysicsOverrides
extends RefCounted
## Physics numbers set from the command line, for a preview or a test (the tail fix's preview, 4 December 2026:
## Documentation/reports/tail_fix/FIX_PLAN.md, phase 0). Nothing here changes the game unless it is started with
## one of these options:
##   --sim.<field>=<n>     SimConfig (for example --sim.substeps=12: the physics worked out 12 times per frame)
##   --sail.<field>=<n>    this board's SailConfig
##   --fin.<field>=<n>     this board's FinConfig
##   --sailor.<field>=<n>  this board's SailorConfig
##   --stance.<field>=<n>  this board's own copy of the stance plan's switches (StanceCandidate, PHYSICS_SPEC.md
##                         17.20). The same option on the command line already reached every board and every
##                         controller when they were made (StanceCandidate.active() reads it): setting it here
##                         again changes nothing; it keeps the option on a board made again after a change of gear.
## The numbers are set on the simulation's own config objects; the models copy their configs at the start of every
## tick, so they act from the next tick (the fin is made again, because its bend is worked out when it is made). The board's own numbers are not offered: the hull's grid is built from
## them when the simulation is made, so a changed board needs a new simulation (the dev tools do that).
##
## Careful: a config that boards share (the default sailor, the SimConfig) changes for every board that shares
## it. That is wanted for the time step (rule 7: every AI board sails the same steps as the player).

const GROUPS: PackedStringArray = ["sim", "sail", "fin", "sailor", "stance"]


## The options that are physics overrides, out of all the command line's "--key=value" options (the key without
## its dashes): those whose key starts with one of GROUPS and a dot.
static func pick(options: Dictionary[String, String]) -> Dictionary[String, String]:
	var picked: Dictionary[String, String] = {}
	for key: String in options:
		var parts: PackedStringArray = key.split(".", true, 1)
		if parts.size() == 2 and GROUPS.has(parts[0]):
			picked[key] = options[key]
	return picked


## Sets every override on the simulation's configs. Returns the lines that say what was set ("sail.twist_peak_share
## 0.45 -> 1"), for the log; a field that does not exist is reported as an error and skipped.
static func apply(sim: WindsurferSim, overrides: Dictionary[String, String]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if sim == null:
		return lines
	var fin_changed: bool = false
	for key: String in overrides:
		var parts: PackedStringArray = key.split(".", true, 1)
		if parts.size() != 2:
			continue
		var target: Object = _target(sim, parts[0])
		if target == null:
			continue
		if not (parts[1] in target):
			push_error("No physics number '%s' to set." % key)
			continue
		var current: Variant = target.get(parts[1])
		var number: float = overrides[key].to_float()
		var value: Variant = number
		if current is bool:
			value = number != 0.0
		elif current is int:
			value = int(number)
		elif not (current is float):
			push_error("'%s' is not a number: it cannot be set from the command line." % key)
			continue
		target.set(parts[1], value)
		fin_changed = fin_changed or parts[0] == "fin"
		lines.append("%s %s -> %s" % [key, str(current), str(value)])
	# The fin's beam is worked out once, when the fin is made (FinModel._prepare_bend): a changed fin is made again,
	# as WindsurferSim.set_fin_stiffness does.
	if fin_changed:
		sim.fin = FinModel.new(sim.fin_config)
	return lines


static func _target(sim: WindsurferSim, group: String) -> Object:
	match group:
		"sim":
			return sim.sim_config
		"sail":
			return sim.sail_config
		"fin":
			return sim.fin_config
		"sailor":
			return sim.sailor_config
		"stance":
			# Sets this board's simulation copy only: apply() is handed the simulation, not the controller, so the
			# controller's own copy (PlayerController.stance_candidate) is not reached here. The command line's
			# --stance.<field>= reaches both (StanceCandidate.active() is read when each is made); this group exists to keep
			# the simulation's switch through a change of gear.
			return sim.stance_candidate
	return null
