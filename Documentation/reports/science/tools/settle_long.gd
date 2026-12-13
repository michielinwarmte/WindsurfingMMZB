extends SceneTree
## NEXT_PLAN 3c and the waves red: the same runs as test_polar_sweep (45 deg) and test_waves (120 deg, flat and
## on the default sea), 15 kt, from rest, for 50, 100 and 150 s: the settled speed and its spread over the last 10 s.
func _line(label: String, run: ValidationRun) -> String:
	var spread: float = run.settled_spread(run.speed_ms) / maxf(run.settled_speed_ms(), 0.1)
	return "%s: settled %.2f m/s, spread %.1f %%, planing %.2f" % [label, run.settled_speed_ms(), spread * 100.0, run.settled(run.planing_ratio)]
func _initialize() -> void:
	for s: float in [50.0, 100.0, 150.0]:
		print(_line("TWA 45 flat %.0f s" % s, ValidationRun.sail(45.0, s, 15.0, true)))
		var flat: ValidationRun = ValidationRun.sail(120.0, s, 15.0, true, false)
		var waves: ValidationRun = ValidationRun.sail(120.0, s, 15.0, true, true)
		print(_line("TWA 120 flat %.0f s" % s, flat))
		print(_line("TWA 120 waves %.0f s" % s, waves) + ", waves against flat %.1f %%" % (100.0 * (waves.settled_speed_ms() / flat.settled_speed_ms() - 1.0)))
	quit()
