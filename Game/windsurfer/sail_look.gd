class_name SailLook
extends RefCounted
## The sail's look in numbers (graphics overhaul, track S), the same as the shader's
## (sail_look.gdshaderinc), for tests and dev views: what each step of the panel picture's alpha
## is made of, and how much of what is behind the sail shows through it.
##
## The panel pictures (tools/blender/gear_liveries.py, build_rig_models.py's draw_sail_panels)
## write the steps; test_sail_look.gd checks that the shader has the same numbers and that the
## pictures use the steps as a race sail is built: mostly film, cloth where it is needed.

## The picture's alpha steps, 0 to 255, from the clearest to the most opaque.
const CLEAR_FILM: int = 0
const TINTED_FILM: int = 40
const FILM_PRINT: int = 80
const BACK_PRINT: int = 120
const FRONT_PRINT: int = 160
const PRINT: int = 200
## A print on the front of opaque cloth (from behind only the cloth shows).
const CLOTH_PRINT: int = 228
const CLOTH: int = 255
const STEPS: Array[int] = [CLEAR_FILM, TINTED_FILM, FILM_PRINT, BACK_PRINT, FRONT_PRINT, PRINT, CLOTH_PRINT, CLOTH]

## How much light each kind stops square on (sail_look.gdshaderinc; estimates, see there).
const CLEAR_FILM_OPACITY: float = 0.16
const TINTED_FILM_OPACITY: float = 0.4
const FILM_PRINT_OPACITY: float = 0.62
## A black or navy smoke film's opacity; a tinted film's runs from this to TINTED_FILM_OPACITY (a
## light tint, brightness LIGHT_TINT_FROM or more in linear light) as its colour lightens.
const DARK_FILM_OPACITY: float = 0.68
const LIGHT_TINT_FROM: float = 0.2
## A print seen from the side it is not printed on (through the film): the share of its contrast left.
const PRINT_THROUGH_CONTRAST: float = 0.3
## The film's reflection straight on (Schlick's R0 for polyester).
const FILM_REFLECTANCE: float = 0.06


## How much light a step of the picture stops square on, 0 to 1 (straight between the steps).
static func opacity_of(alpha_step: float) -> float:
	if alpha_step < TINTED_FILM:
		return lerpf(CLEAR_FILM_OPACITY, TINTED_FILM_OPACITY, alpha_step / TINTED_FILM)
	if alpha_step < FILM_PRINT:
		return lerpf(TINTED_FILM_OPACITY, FILM_PRINT_OPACITY, (alpha_step - TINTED_FILM) / (FILM_PRINT - TINTED_FILM))
	return lerpf(FILM_PRINT_OPACITY, 1.0, clampf((alpha_step - FILM_PRINT) / (BACK_PRINT - FILM_PRINT), 0.0, 1.0))


## How much of what is behind shows through, for a material that stops `opacity` square on, seen
## at `cos_view` (the cosine of the angle between the eye and the surface's normal): less at a
## glancing view (the longer path through a tinted film, the faces' reflection).
static func transmission(opacity: float, cos_view: float) -> float:
	var c: float = clampf(cos_view, 0.0, 1.0)
	var reflected: float = FILM_REFLECTANCE + (1.0 - FILM_REFLECTANCE) * pow(1.0 - c, 5.0)
	return pow(maxf(1.0 - opacity, 0.0), 1.0 / maxf(c, 0.2)) * (1.0 - reflected)


## Whether a step is film (clear, tinted or printed on): glossy, with the x-ply's threads.
static func is_film(alpha_step: float) -> bool:
	return alpha_step < (FILM_PRINT + BACK_PRINT) * 0.5


## How much light a film tinted in a colour of this brightness (linear light, 0 to 1) stops
## square on: a darker dye stops more.
static func tinted_film_opacity(brightness: float) -> float:
	return lerpf(DARK_FILM_OPACITY, TINTED_FILM_OPACITY, smoothstep(0.0, LIGHT_TINT_FROM, brightness))
