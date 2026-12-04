class_name SimConfig
extends Resource
## Settings of the simulation itself, not of the physics: how finely time is cut up,
## and gravity. Change values in the .tres file.

## (3 since 20 October 2026, Michiel's decision after the Session 51 measurements: the reach
## check the same as 4 within 0.1 %, a quarter of the cost; 2 makes the 24 kt broad reach fall.)
## The physics tick (1/60 s in this project) is split into this many substeps, so the
## integrator runs at 240 Hz by default. Buoyancy is stiff (a bobbing period of about 0.6 s)
## and semi-implicit Euler wants small steps.
@export var substeps: int = 3
## Gravity.
@export var gravity_ms2: float = 9.81
## The step that cannot overshoot (the tail fix, 4 December 2026; Documentation/reports/tail_fix/FIX_PLAN.md,
## phase 1). On since 4 December 2026 (Michiel's OK); false = the calculation exactly as before. Riding on its tail, only the last half metre wet, the hull
## has next to no inertia of its own (0.59 kg m2 in roll with the water it takes along), and a strong damper on
## it that is worked out from the speed the hull had a step ago pushes it past rest and back: at 3 substeps the board
## is thrown out of the water within four frames, at 12 it is steady. With this on, each such damper is worked out
## from the speed the hull will have at the end of the step instead (an "implicit" step, WindsurferSim.
## implicit_spring_damper_nm): it can slow the motion to nothing within the step and no further, and with a fine
## step it is the same force as before. The pieces it covers are listed in PHYSICS_SPEC.md 17.15 (so far one: the
## feet's roll reflex).
@export var implicit_damping: bool = true
