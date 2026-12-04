class_name DirectionalSpread
extends RefCounted
## How wind waves spread over directions around the wind (PHYSICS_SPEC.md 9.23): Donelan, Hamilton and
## Hui's (1985) measured spreading, sech²(beta theta), narrowest at the sea's peak frequency and wider for
## longer and for shorter waves, with Banner's (1990) extension above 1.6 times the peak (Horvath 2015,
## eq. 38). The picture's short-crested shading (LakeLook) and a sea spot's short-crested trains
## (LakeWaves' crest parts) both take it from here. Only static functions.


## The spreading parameter beta at `ratio` times the peak frequency (Horvath 2015, eq. 38).
static func beta(ratio: float) -> float:
	var r: float = maxf(ratio, 0.2)
	if r < 0.95:
		return 2.61 * pow(r, 1.3)
	if r < 1.6:
		return 2.28 * pow(r, -1.3)
	return pow(10.0, -0.4 + 0.8393 * exp(-0.567 * log(r * r)))


## The direction (radians off the mean) of the spreading's quantile u (-1 to 1): the share (u + 1) / 2 of
## the waves travels at a smaller angle.
static func angle(u: float, spread_beta: float) -> float:
	return atanh(u * tanh(spread_beta * PI)) / spread_beta


## The share of the waves within `within_rad` radians either side of the mean direction.
static func share_within(within_rad: float, spread_beta: float) -> float:
	return tanh(spread_beta * within_rad) / tanh(spread_beta * PI)
