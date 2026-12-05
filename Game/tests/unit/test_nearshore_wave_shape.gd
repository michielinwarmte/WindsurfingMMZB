extends GutTest
## A wave's shape in shallow water (NearshoreWaveShape, PHYSICS_SPEC.md 9.27): Ruessink et al.'s (2012)
## skewness and asymmetry from the Ursell number, and Abreu et al.'s (2010) wave form for them, checked
## against the numbers worked by hand and in Python (the session's abreu_fit.py: B = 0.5 -> r = 0.4359).

const STEPS: int = 3600


func test_ruessink_at_ursell_one() -> void:
	# Ur = 1: B = 0.857 / (1 + exp(-0.471 / 0.297)) = 0.711, psi = -90 + 90 tanh(0.815) = -29.5 degrees.
	var at_one: Vector2 = NearshoreWaveShape.ruessink(1.0)
	assert_almost_eq(at_one.x, 0.711, 0.001)
	assert_almost_eq(rad_to_deg(at_one.y), -29.5, 0.1)
	var deep: Vector2 = NearshoreWaveShape.ruessink(0.001)
	assert_lt(deep.x, 0.001, "deep water: no non-linearity")
	assert_almost_eq(rad_to_deg(deep.y), 0.0, 0.01, "and what there is, skewness")
	var surf: Vector2 = NearshoreWaveShape.ruessink(30.0)
	assert_gt(surf.x, 0.85)
	assert_lt(rad_to_deg(surf.y), -80.0, "a bore: asymmetry, the sawtooth")


func test_the_ursell_number() -> void:
	# (3/8) Hs k / (kh)³: Hs 0.5 m, k 0.25 rad/m, kh 0.5 -> 0.375 0.5 0.25 / 0.125 = 0.375.
	assert_almost_eq(NearshoreWaveShape.ursell(0.5, 0.25, tanh(0.5)), 0.375, 1e-9)


func test_abreu_r_from_b() -> void:
	var r_phi: Vector2 = NearshoreWaveShape.abreu_r_phi(0.5, 0.0)
	assert_almost_eq(r_phi.x, 0.4359, 0.0001, "B 0.5 -> r 0.4359 (measured in Python)")
	assert_almost_eq(r_phi.y, -PI / 2.0, 1e-6, "psi 0 -> phi -pi/2: skewness only (a Vector2: single precision)")


## Over one period: the mean, the largest and the smallest, the skewness, where the crest and the troughs
## are, and the largest misfit of the slope against differences.
func _measure(r: float, phi: float) -> Dictionary:
	var values: PackedFloat64Array = PackedFloat64Array()
	var worst_slope: float = 0.0
	var step: float = TAU / STEPS
	for n: int in STEPS:
		var theta: float = n * step
		var here: Vector2 = NearshoreWaveShape.at(theta, r, phi)
		values.append(here.x)
		var numeric: float = (NearshoreWaveShape.at(theta + 1e-3, r, phi).x - NearshoreWaveShape.at(theta - 1e-3, r, phi).x) / 2e-3
		worst_slope = maxf(worst_slope, absf(numeric - here.y))
	var mean: float = 0.0
	for v: float in values:
		mean += v / STEPS
	var second: float = 0.0
	var third: float = 0.0
	var top: int = 0
	var bottom: int = 0
	for n: int in STEPS:
		var d: float = values[n] - mean
		second += d * d / STEPS
		third += d * d * d / STEPS
		if values[n] > values[top]:
			top = n
		if values[n] < values[bottom]:
			bottom = n
	var crest: float = top * step
	var trough: float = bottom * step
	return {"mean": mean, "max": values[top], "min": values[bottom], "skewness": third / pow(second, 1.5),
		"ahead": fposmod(trough - crest, TAU), "slope_misfit": worst_slope}


func test_the_shape_keeps_the_height_and_has_the_skewness_asked() -> void:
	var sine: Dictionary = _measure(0.0, -PI / 2.0)
	assert_almost_eq(sine["max"], 1.0, 1e-6, "r = 0: the sine")
	for b_total: float in [0.3, 0.6, 0.857]:
		var r_phi: Vector2 = NearshoreWaveShape.abreu_r_phi(b_total, 0.0)
		var shape: Dictionary = _measure(r_phi.x, r_phi.y)
		assert_almost_eq(shape["mean"], 0.0, 1e-6, "B %.2f: the still water stays" % b_total)
		assert_almost_eq(shape["max"] - shape["min"], 2.0, 0.002, "and crest to trough is the wave's height")
		assert_almost_eq(shape["skewness"], b_total, 0.01, "and its skewness is B (psi 0)")
		assert_gt(shape["max"], 1.0, "the crest raised")
		assert_lt(shape["slope_misfit"], 1e-3, "the slope is the shape's own (against differences 0.002 rad apart, single precision)")


func test_a_bore_leans_forward() -> void:
	# psi -90 degrees, the most asymmetric: the crest to the next trough ahead (towards the beach, growing
	# phase) is much shorter than to the one behind: the front face is steep.
	var r_phi: Vector2 = NearshoreWaveShape.abreu_r_phi(0.857, deg_to_rad(-90.0))
	var shape: Dictionary = _measure(r_phi.x, r_phi.y)
	assert_lt(shape["ahead"], 0.6 * PI, "the front face, crest to trough ahead, short")
	gut.p("a bore: from the crest to the trough ahead %.2f rad, behind %.2f rad (a sine: pi each)" % [shape["ahead"], TAU - shape["ahead"]])
