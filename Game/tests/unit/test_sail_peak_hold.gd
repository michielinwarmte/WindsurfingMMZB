extends GutTest
## SailConfig.twist_peak_hold_from_pa (the tail-lift research, 3 December 2026): beyond the wind tunnel's top pressure
## the twisted sail's recovery near the peak is held at the size it had there, instead of growing as a share. Off by
## default; below the hold pressure nothing changes. PHYSICS_SPEC.md section 2, "The peak's recovery held".

const HOLD_PA: float = 39.0


func _sail(hold_pa: float) -> SailModel:
	var config: SailConfig = (load("res://config/sail_default.tres") as SailConfig).duplicate()
	config.twist_peak_hold_from_pa = hold_pa
	return SailModel.new(config)


## The angle of attack of this sail's (shifted) peak at pressure q, scanned in 0.25 degree steps.
func _peak_alpha(sail: SailModel, q_pa: float) -> float:
	var best_deg: float = 0.0
	var best_cl: float = 0.0
	for quarter: int in range(16, 160):
		var cl: float = sail.lift_coefficient(deg_to_rad(quarter / 4.0), q_pa)
		if cl > best_cl:
			best_cl = cl
			best_deg = quarter / 4.0
	return deg_to_rad(best_deg)


func test_off_by_default() -> void:
	assert_eq(SailConfig.new().twist_peak_hold_from_pa, 0.0, "the class: off")
	assert_eq((load("res://config/sail_default.tres") as SailConfig).twist_peak_hold_from_pa, 0.0, "the default sail: off")


func test_up_to_the_hold_pressure_nothing_changes() -> void:
	var off: SailModel = _sail(0.0)
	var held: SailModel = _sail(HOLD_PA)
	for q_pa: float in [0.0, 20.0, HOLD_PA]:
		for tenth: int in range(0, 300, 7):
			var alpha: float = deg_to_rad(tenth / 10.0)
			assert_almost_eq(held.lift_coefficient(alpha, q_pa), off.lift_coefficient(alpha, q_pa), 1e-9, "q %.0f Pa, %.1f deg" % [q_pa, tenth / 10.0])


func test_the_linear_part_is_the_same_beyond_it() -> void:
	var off: SailModel = _sail(0.0)
	var held: SailModel = _sail(HOLD_PA)
	assert_almost_eq(held.lift_coefficient(deg_to_rad(8.0), 180.0), off.lift_coefficient(deg_to_rad(8.0), 180.0), 1e-9, "the twist's loss on the linear part unchanged")


func test_beyond_it_the_peak_gives_back_only_what_was_measured() -> void:
	var off: SailModel = _sail(0.0)
	var held: SailModel = _sail(HOLD_PA)
	var q_pa: float = 180.0
	var peak: float = _peak_alpha(off, q_pa)
	assert_lt(held.lift_coefficient(peak, q_pa), off.lift_coefficient(peak, q_pa), "less lift at the peak in strong wind")
	# The recovery's size at the peak: the held sail's peak share minus the linear share is the one at 39 Pa.
	var share_linear: float = held.twist_factor(q_pa)
	var share_39: float = held.twist_factor(HOLD_PA)
	var recovery_39: float = (1.0 - (1.0 - share_39) * held.config.twist_peak_share) - share_39
	var ratio: float = held.lift_coefficient(peak, q_pa) / off.lift_coefficient(peak, q_pa)
	var expected: float = (share_linear + recovery_39) / (1.0 - (1.0 - share_linear) * held.config.twist_peak_share)
	assert_almost_eq(ratio, expected, 0.02, "the peak's share is the linear share plus the 39 Pa recovery (%.3f against %.3f)" % [ratio, expected])


func test_the_curve_stays_continuous() -> void:
	var held: SailModel = _sail(HOLD_PA)
	var previous: float = held.lift_coefficient(deg_to_rad(0.5), 180.0)
	for tenth: int in range(6, 400):
		var current: float = held.lift_coefficient(deg_to_rad(tenth / 10.0), 180.0)
		assert_lt(absf(current - previous), 0.06, "no jump at %.1f deg" % (tenth / 10.0))
		previous = current


# --- The fade (SailConfig.twist_peak_fade_to_pa, candidate C) -------------------------------------------------------


func _faded(fade_to_pa: float) -> SailModel:
	var config: SailConfig = (load("res://config/sail_default.tres") as SailConfig).duplicate()
	config.twist_peak_hold_from_pa = HOLD_PA
	config.twist_peak_fade_to_pa = fade_to_pa
	return SailModel.new(config)


func test_the_fade_is_off_by_default() -> void:
	assert_eq(SailConfig.new().twist_peak_fade_to_pa, 0.0, "the class: off")


func test_the_fade_leaves_the_tunnel_range_as_measured() -> void:
	var off: SailModel = _sail(0.0)
	var faded: SailModel = _faded(100.0)
	for q_pa: float in [0.0, 20.0, HOLD_PA]:
		for tenth: int in range(0, 300, 7):
			var alpha: float = deg_to_rad(tenth / 10.0)
			assert_almost_eq(faded.lift_coefficient(alpha, q_pa), off.lift_coefficient(alpha, q_pa), 1e-9, "q %.0f Pa, %.1f deg" % [q_pa, tenth / 10.0])


func test_past_the_fade_there_is_no_give_back() -> void:
	var config: SailConfig = (load("res://config/sail_default.tres") as SailConfig).duplicate()
	config.twist_peak_share = 1.0
	var none: SailModel = SailModel.new(config)
	var faded: SailModel = _faded(100.0)
	for tenth: int in range(0, 300, 7):
		var alpha: float = deg_to_rad(tenth / 10.0)
		assert_almost_eq(faded.lift_coefficient(alpha, 180.0), none.lift_coefficient(alpha, 180.0), 1e-9, "180 Pa, %.1f deg" % (tenth / 10.0))


func test_between_it_lies_between() -> void:
	var off: SailModel = _sail(0.0)
	var faded: SailModel = _faded(100.0)
	var config: SailConfig = (load("res://config/sail_default.tres") as SailConfig).duplicate()
	config.twist_peak_share = 1.0
	var none: SailModel = SailModel.new(config)
	var peak: float = _peak_alpha(off, 70.0)
	var cl: float = faded.lift_coefficient(peak, 70.0)
	assert_lt(cl, off.lift_coefficient(peak, 70.0), "less than the full give-back at 70 Pa")
	assert_gt(cl, none.lift_coefficient(peak, 70.0), "more than none at 70 Pa")
