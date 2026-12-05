class_name NearshoreWaveShape
extends RefCounted
## The shape of a wave that runs into shallow water (PHYSICS_SPEC.md 9.27): first its crests peak and its
## troughs flatten (skewness), then it leans forward, its front face steep and its back gentle (asymmetry),
## until it breaks and rolls in as a bore, a sawtooth. Both grow with the Ursell number
## Ur = (3/8) Hs k / (kh)³ (Hs the local significant height, k the local wave number, h the depth), as
## Ruessink, Ramaekers and van Rijn (2012) fitted to more than 30,000 measurements on beaches (the
## parameterisation the XBeach model uses):
##   the total non-linearity B = 0.857 / (1 + exp((-0.471 - log10 Ur) / 0.297))
##   its phase psi = -90 deg + 90 deg tanh(0.815 / Ur^0.672)
##   skewness B cos(psi), asymmetry B sin(psi) (negative: the front face steep).
## The wave form with that skewness and asymmetry: Abreu, Silva, Sancho and Temperville's (2010)
##   A(x) = sqrt(1 - r²) (sin x + r sin(phi) / (1 + sqrt(1 - r²))) / (1 - r cos(x + phi)),
## with phi = -psi - pi/2 and r from B: its own non-linearity is exactly B = 3 b / sqrt(2 (1 - b²)),
## b = r / (1 + sqrt(1 - r²)) (measured numerically to four decimals for r 0 to 0.9), so
## b = sqrt(2) B / sqrt(2 B² + 9), r = 2 b / (1 + b²). Its mean is 0 and crest to trough is exactly 2, so
## the wave keeps its height; at r = 0 it is the sine. A is a function of time at a fixed point (x = omega t);
## the game's phase runs the other way (theta = S - omega t, the wave towards growing theta), so the
## surface is f(theta) = A(pi - theta): the sine itself at r = 0, the steep face in front.

const P2: float = 0.857
const P3: float = -0.471
const P4: float = 0.297
const P5: float = 0.815
const P6: float = 0.672


## The Ursell number of a wave of significant height hs_m and wave number k in water where
## tanh(kh) = tanh_kh: (3/8) Hs k / (kh)³.
static func ursell(hs_m: float, k: float, tanh_kh: float) -> float:
	var kh: float = atanh(clampf(tanh_kh, 1e-6, 0.9999))
	return 0.375 * hs_m * k / (kh * kh * kh)


## Ruessink et al.'s (2012) total non-linearity B and its phase psi (radians) at an Ursell number.
static func ruessink(ur: float) -> Vector2:
	if ur <= 0.0:
		return Vector2.ZERO
	var b_total: float = P2 / (1.0 + exp((P3 - log(ur) / log(10.0)) / P4))
	var psi: float = deg_to_rad(-90.0 + 90.0 * tanh(P5 / pow(ur, P6)))
	return Vector2(b_total, psi)


## Abreu et al.'s (2010) r and phi for a total non-linearity b_total and phase psi (radians).
static func abreu_r_phi(b_total: float, psi: float) -> Vector2:
	var b: float = sqrt(2.0) * b_total / sqrt(2.0 * b_total * b_total + 9.0)
	return Vector2(2.0 * b / (1.0 + b * b), -psi - PI / 2.0)


## The wave form at phase theta (the sine's own: theta, the crest at pi/2 for r = 0): (f, df / dtheta).
static func at(theta: float, r: float, phi: float) -> Vector2:
	var x: float = PI - theta
	var root: float = sqrt(1.0 - r * r)
	var lift: float = r * sin(phi) / (1.0 + root)
	var below: float = 1.0 - r * cos(x + phi)
	var top: float = sin(x) + lift
	var shape: float = root * top / below
	var slope_in_x: float = root * (cos(x) * below - top * r * sin(x + phi)) / (below * below)
	return Vector2(shape, -slope_in_x)


## r and phi for a wave of significant height hs_m and wave number k where tanh(kh) = tanh_kh.
static func r_phi_for(hs_m: float, k: float, tanh_kh: float) -> Vector2:
	var nonlinearity: Vector2 = ruessink(ursell(hs_m, k, tanh_kh))
	return abreu_r_phi(nonlinearity.x, nonlinearity.y)
