class_name Autopilot
extends RefCounted
## A simple sailor for tests, scenarios and (later) the AI opponents: holds a wind angle
## with the rig, and trims the sheet to a chosen angle of attack. Everything it does is
## something a real sailor does with their arms; it never touches the physics directly.
##
## Steering: raking the mast back makes the board head up, raking it forward makes it
## bear away (PHYSICS_SPEC.md section 3). So when the board sails too far off the wind
## (the wind angle is larger than wanted) the rig goes back, and the other way round.

## Wanted true wind angle, in degrees, as a magnitude (the tack is whatever it is).
var target_twa_deg: float = 90.0
## Wanted angle of attack of the sail, in degrees, when the pilot does not know the sail.
var target_alpha_deg: float = 15.0
## The simulation's sail, when the pilot may use its lift and drag curves to sheet for the
## most drive at the current apparent wind angle, which is what a sailor does by feel:
## close to the wind that is a modest angle (drag costs), on a reach it is near the stall.
var sail: SailModel = null
## The air density the simulation sails in (kg/m3), for the sail force the pilot expects: set
## with the sail (WindsurferSim.air_density_kg_m3; thinner on a mountain lake).
var air_density_kg_m3: float = 1.225
## The sailor, when the pilot may use their weight, reach and lean rate to sheet in only
## as fast as the body can lean out against the pull.
var sailor: SailorConfig = null
## The sailor sheets in at this share of the pace they can hike out at, so the body stays
## ahead of the pull: the sail's heeling torque may rise by at most this share of the
## sailor's full righting moment per unit of lean per second.
var sheet_in_share: float = 0.5
## Rake per degree of wind-angle error, and rake per degree per second of yaw rate against
## it. Together they set the turn rate the pilot settles for: about 15 degrees per second
## for a large error. The rig has a lot of authority at planing speed (a full rake moves
## the centre of effort a metre), and a sailor who turned harder would be flung out of
## the turn. Holding a course needs a steady rake (weather helm), which a sailor finds by
## feel: the trim accumulates at rake_trim_per_deg_s per degree of error per second.
var rake_gain_per_deg: float = 0.03
var rake_yaw_damping: float = 0.05
var rake_trim_per_deg_s: float = 0.01
var _rake_trim: float = 0.0
## How much weight the pilot puts on the inside rail per unit of helm (see Helm). None by
## default: holding a course is done with the rig and a flat board; a planing board carves
## hard on a few degrees of bank, so a rail used for every small correction rocks it.
var lean_share: float = 0.0
## The rail steers only toward and across the wind: the full lean_share up to this true wind
## angle, fading to none over lean_share_fade_deg beyond it. Off the wind the weight on the
## inside rail fights the flat board the broad reach needs on this hull: with lean_share 0.2 on
## every course the 18 kt broad reach bounced (pitch SD 1.2 degrees) and the 24 kt one fell,
## while upwind and across the same share shortened the wet part to 0.9 to 1.0 m and held the
## course steadier (the autopilot plan, round 2). The border is the instruction's beam-to-broad
## reach, about 110 degrees.
var lean_share_twa_max_deg: float = 110.0
var lean_share_fade_deg: float = 25.0
## The legs in the course hold (PH35, the push slider): how much of the helm toward the wind
## the back foot carries by pushing the sideways hold to leeward against its strap (Helm), and a
## push held on top of the steering, the slider's "load the fin" (0 to 1). Both 0: as before.
var legs_share: float = 0.0
var back_foot_bias: float = 0.0
## The sail trimmed between luffing (0) and the most drive (1), for the push slider's lower half
## (0 %: the sail let fly, the board stops; 50 %: the full drive). 1 = as before, bit for bit.
var drive_share: float = 1.0
## The rail for the sea (the push slider plan, round 2): a sailor rails the board more when it
## gets wild ("as flat as you dare, more rail when it gets wild": GP0's map; round 1: the rail at
## 5° took the falls at twice the wave height from 2 to 0 and cost 5 % on flat water when held
## always). The bounce the rider feels is the pitch rate's root mean square over
## wave_rail_feel_s; the extra rail (the leeward rail down, degrees on top of the technique's and
## the slider's) is none up to wave_rail_bounce_from_dps, wave_rail_max_deg from
## wave_rail_bounce_full_dps on, straight between. The levels come from the push check at 75 %
## (the pitch rate's RMS on the planing reaches): 1 to 3°/s on flat water, 6 to 8 on the default
## sea, 12 to 14 at twice its height. wave_rail_max_deg is 0 unless the push slider sets it
## (PushCurveConfig.wave_rail_deg): without the slider nothing changes, bit for bit.
var wave_rail_max_deg: float = 0.0
var wave_rail_bounce_from_dps: float = 4.0
var wave_rail_bounce_full_dps: float = 12.0
var wave_rail_feel_s: float = 3.0
var _felt_bounce_square: float = 0.0
var _felt_bounce_time_s: float = -1.0
## How the steady part of the course hold is carried (U1.6). Off: the helm moves the rake
## and the rig's sideways tilt together (Helm.steer), so the heading-up helm a planing reach
## needs also tilts the rig to leeward: on the 18 kt beam reach it leans 10 degrees to
## windward where the hike asks 25. On (the default since U1.3): the rake carries the helm
## up to its stop and the tilt only the rest and the quick corrections
## (Helm.hold_rake_first); the rig then leans 25 degrees on the close and beam reaches, as
## hooked-in sailors lean it (10 to 25), with the rake at its 25 degree stop on the beam
## reaches. It was off until U1.3 because raked back that far the feet pressed the bow down
## harder; with the weight now going with the feet the sailor hangs back instead
## (PHYSICS_SPEC.md section 10, "U1.6").
var trim_with_rake_first: bool = true
## How fast the sailor moves the rig and the sheet (units per second).
var rake_rate_per_s: float = 3.0
var sheet_rate_per_s: float = 1.5
## Sheet and boom angle limits of the sail (from SailConfig).
var sheet_angle_in_deg: float = 12.0
var sheet_angle_out_deg: float = 85.0
var trim_sheet: bool = true
var hold_course: bool = true
## A real sailor does not try to point high from standstill: the fin only works with
## speed. Below this speed the pilot sails no closer than bear_away_twa_deg, then heads up.
var pointing_speed_ms: float = 5.0
var bear_away_twa_deg: float = 70.0
var _pointing: bool = false
## Depowering: the sheet is the throttle, and the sailor sheets in only to the pull they
## can hold. The sail is never trimmed beyond the angle of attack at which its heeling
## torque, at this apparent wind, is hike_share of what the sailor's lean holds right now
## (the weight at the body's present lever from the feet) plus ankle_share of what the
## feet can pass to the deck. A share a little over 1 is the hike-out ratchet of getting
## going: sheet in a little more than the lean holds, lean out to it, sheet in again
## (at 0.95 the sailor never got out of the upright stance: the pull allowed by a small
## lean asked for only a small lean). This is a sailor feeling the pull in the hands and
## the harness: more apparent wind, less sheet, at once and without any loop that could
## pump (an earlier version integrated the hike itself and pumped the sail against the
## sailor's own reflex at about 1 Hz).
var hike_share: float = 1.1
var ankle_share: float = 0.8
## Pulled this far up off the hike by the sail (metres, Telemetry.pulled_in_m; SailorConfig.pull_tips_the_body),
## the sailor holds the sail to what the weight alone balances, and further in to less (down to the feet's
## part the other way: the feet then push the body back out as hard as they held it): a hand's width, which
## a sailor feels as being lifted onto the toes.
var pulled_in_ease_m: float = 0.1
## On top of that, leeward heel beyond the deliberate bank and a small allowance is
## answered at once by depower_alpha_per_deg per degree (the board is going over), and
## the push of a hard turn, felt as leeward heel, slowly (depower_rate_per_s per second
## per unit of excess over depower_heel_span_deg, and depower_urgent_rate_per_s more
## beyond half of it): a sailor flung outward in a turn eases a little.
var depower_heel_allowance_deg: float = 5.0
var depower_heel_span_deg: float = 10.0
var depower_rate_per_s: float = 0.25
var depower_urgent_rate_per_s: float = 2.0
var depower_alpha_per_deg: float = 1.0
var _depower: float = 0.0
## Caught by the sheet: a body tipping back (the sail stopped pulling while the sailor
## was hiked out: the feet asked to pass more windward moment than they can) is caught
## by sheeting in at once, and one being pulled over the sail by letting it go at once,
## this many degrees of angle of attack per newton metre the feet could not hold, up to
## catch_alpha_max_deg (more than that pumped the sheet against the depowering). The
## oldest rule of windsurfing: when in doubt, sheet in.
var catch_alpha_per_nm: float = 0.02
var catch_alpha_max_deg: float = 4.0
var _catching: bool = false
## Nearly let fly when the hike is used up: a luffing sail carries next to nothing, and
## that is the sailor's last resort before being pulled over.
var min_alpha_deg: float = 1.0
## The sailor may also ease on purpose: the trim never asks for more than this angle of
## attack (the player controller lowers it while entering a gybe at speed).
var max_alpha_deg: float = 90.0
## Tacking. In the no-go zone (the apparent wind so close that the sail luffs even fully
## sheeted), heading up hard, the sailor holds the rig on its side and pushes the clew
## across the centreline (backing the sail, up to boom_across_max_deg): the wind on the
## backed sail pushes it to the old leeward side and aft, which swings the bow through the
## wind. The sail is held at backing_alpha_deg, well into the stall: head to wind there is
## no drive to be had, only the push. Once the apparent wind is flip_awa_deg across on the
## new side, the sailor flips the rig and sheets in for the new tack.
var boom_across_max_deg: float = 47.0
## The angle of attack below which the sail luffs and carries next to nothing: read from the
## sail the pilot knows (SailConfig.alpha_luff_deg, 2 degrees since PH28; this stood at 5 from
## the legacy sail, so the pilot's no-go band and the angle it sheets to after a flip were
## 3 degrees wider than the sail's own: review_sail.md 7b). Set luff_from_sail false to keep a
## value of your own. On the reach check the sail's value changes nothing (the autopilot plan,
## round 1).
var alpha_luff_deg: float = 5.0
var luff_from_sail: bool = true
var _luff_sail: SailModel = null
var backing_alpha_deg: float = 25.0
## A sailor standing at the mast can push a backed sail with the arms, bracing with the
## body, about this hard (half their weight); a faster board or stronger wind means a
## smaller backing angle, and the sailor who wants a snappier tack slows down first.
var backing_force_max_n: float = 250.0
## A sailor backing the sail lets it go the moment the board tips to leeward past this:
## the push on the backed sail is what makes a skidding board trip over its fin.
var backing_release_heel_deg: float = 25.0
## The rig is flipped once the bow is this far through the true wind.
var flip_twa_deg: float = 25.0
## A tack is given up (the sailor sails on where the bow points) when the bow is this far
## from head to wind on the old side.
var tack_abandon_twa_deg: float = 35.0
## The sail fills and drives once the apparent wind is this much wider than the luff band
## (about 20 degrees off the bow, 8 degrees of angle of attack fully sheeted). Between the
## band and this the sheeted sail carries too little to sail out of irons on; the sailor
## backs it instead.
var fill_margin_deg: float = 3.0
## A sail backed on its own side (out of irons, or just after the rig flipped in a tack)
## is kept backed until the bow is this far off the wind, unless the board already has
## way on (backing_exit_speed_ms): a filled sail on a board without speed, with the rig
## raked back, only rounds it straight back up, because the fin cannot hold the bow yet.
var backing_exit_twa_deg: float = 55.0
var backing_exit_speed_ms: float = 3.0
## Where the tack is: 0 = not tacking; 1 = the bow in the no-go zone, the rig held on the
## old side and the sail backed; 2 = the rig flipped and held on the new side until the
## bow is well round. Once begun, the sailor's hands decide which side the rig is on, not
## the wind: a rig that flipped itself in the middle of a tack backwinds and pushes the
## bow straight back.
var _tack_phase: int = 0
## Whether the pilot may back the sail through the wind when it cannot point as high as it
## is asked to (the validation's no-go check wants a pilot that keeps trying and fails).
var may_tack: bool = true
## Which way the bow is wanted to turn, +1 right, -1 left, 0 none: set by the player
## controller (the key or the manoeuvre) before update(), or by the course hold. In the
## no-go zone it decides how the sail is backed: pushed across the centreline the wind on
## it carries the bow away from the sail's side (a tack); eased on its own side and
## backwinded it carries the bow toward the sail's side (the way out of irons).
var turn_right_wanted: float = 0.0
var _hold_turn_right: float = 0.0
## Which tack the helm works on: the side the rig is on decides it (the boom is on the
## leeward side), so the helm flips when the rig flips, not while the bow wavers head to
## wind. The sail keeps its side until the wind is clearly across (SailConfig
## side_hysteresis_deg).
var tack: float = 1.0
var _last_sail_side: int = 0


## Updates the helm (rake, rig tilt, weight) and the sheet from the last telemetry.
func update(telemetry: Telemetry, controls: SimControls, dt: float) -> void:
	if luff_from_sail and sail != null and sail != _luff_sail:
		_luff_sail = sail
		alpha_luff_deg = sail.config.alpha_luff_deg
	# The sheet's range is the sail's own (SailConfig), so the boom angle asked for and the one
	# the sail model makes of the sheet agree (the default sail's stop fully in: 10 degrees; 8 rolled the board over in the overpowered catapult test, test_windsurfer_sim).
	if sail != null:
		sheet_angle_in_deg = sail.config.sheet_angle_in_deg
		sheet_angle_out_deg = sail.config.sheet_angle_out_deg
	feel_the_sea(telemetry, dt)
	# The pilot's own course hold adds the rail for the sea to the controls it steers (the
	# player's controller adds it itself, after the slider: PlayerController._move_the_slider).
	if hold_course and wave_rail_max_deg > 0.0:
		controls.rail_bank_extra_deg += wave_rail_deg()
	update_tack(telemetry)
	if telemetry.sail_side != _last_sail_side:
		if _last_sail_side != 0:
			carry_boom_across_the_flip(controls, sheet_angle_in_deg, sheet_angle_out_deg, boom_across_max_deg)
		_last_sail_side = telemetry.sail_side
	if hold_course:
		if telemetry.speed_ms > pointing_speed_ms:
			_pointing = true
		elif telemetry.speed_ms < pointing_speed_ms - 1.5:
			_pointing = false
		var wanted_twa: float = target_twa_deg if _pointing else maxf(target_twa_deg, bear_away_twa_deg)
		var error_deg: float = absf(telemetry.twa_deg) - wanted_twa
		# A positive yaw rate turns the bow to port. On starboard tack (positive TWA) that is
		# bearing away, on port tack it is heading up: turn it into "rate of heading up".
		var heading_up_rate: float = -telemetry.yaw_rate_dps * signf(telemetry.twa_deg) if telemetry.twa_deg != 0.0 else 0.0
		# The trim only accumulates while the helm is not already at its stop (no wind-up).
		# Rake first, the helm runs to 2: the rake's full range, then the tilt's.
		var helm_span: float = 2.0 if trim_with_rake_first else 1.0
		if absf(_rake_trim + rake_gain_per_deg * error_deg) < helm_span:
			_rake_trim = clampf(_rake_trim + rake_trim_per_deg_s * error_deg * dt, -0.8 * helm_span, 0.8 * helm_span)
		var correction: float = rake_gain_per_deg * error_deg - rake_yaw_damping * heading_up_rate
		var head_up: float = clampf(_rake_trim + correction, -helm_span, helm_span)
		_hold_turn_right = signf(head_up) * tack if absf(head_up) > 0.1 else 0.0
		# Heading up is a right turn on starboard tack and a left turn on port tack.
		var pivot: bool = Helm.pivoting(telemetry, controls, 30.0)
		var rail_share: float = lean_share * _rail_share_by_point_of_sail(telemetry)
		# The legs steer only in the straps, which the sim sees to; while pivoting through the
		# wind the feet are out of them and the push is left off.
		if trim_with_rake_first and not pivot:
			Helm.hold_rake_first(controls, head_up, correction, tack, rail_share, dt, rake_rate_per_s, legs_share, back_foot_bias)
		else:
			Helm.steer(controls, clampf(head_up, -1.0, 1.0) * tack, tack, 0.0 if pivot else rail_share, dt, rake_rate_per_s, 0.0 if pivot else 1.0, 0.0 if pivot else legs_share, 0.0 if pivot else back_foot_bias)
	if trim_sheet:
		_feel_the_pull(telemetry, dt)
		var alpha_deg: float = minf(best_alpha_deg(deg_to_rad(telemetry.awa_deg), _sail_pressure_pa(telemetry)), max_alpha_deg)
		# The slider's lower half: the sail eased on purpose between luffing and the most drive.
		if drive_share < 1.0:
			alpha_deg = lerpf(min_alpha_deg, alpha_deg, clampf(drive_share, 0.0, 1.0))
		# Leeward heel is heel away from the wind: negative on starboard tack (wind from
		# starboard). The bank the sailor holds on purpose (carving) is not overpowering:
		# only the heel beyond it counts. The felt version adds the push of a sustained
		# turn, which flings the sailor to leeward like extra heel would; it feeds only the
		# slow part of the trim below, because the push answers the sail's own pull within
		# a fraction of a second and a quick trim on it would pump the sail.
		var windward: float = signf(telemetry.twa_deg) if telemetry.twa_deg != 0.0 else 1.0
		var deliberate_leeward_deg: float = maxf(-telemetry.wanted_bank_deg * windward, 0.0)
		var leeward_heel_deg: float = -telemetry.heel_deg * windward - deliberate_leeward_deg
		var felt_leeward_heel_deg: float = -telemetry.felt_heel_deg * windward - deliberate_leeward_deg
		alpha_deg = minf(alpha_deg, _alpha_for_torque_deg(telemetry, _righting_moment_now_nm(telemetry)))
		var over_heel: float = clampf((felt_leeward_heel_deg - depower_heel_allowance_deg) / depower_heel_span_deg, -1.0, 1.0)
		# Carving up on purpose: weight on the windward rail (the controls' lean toward the wind)
		# asks for a head-up, and the sailor banks the board to windward for it, as far as a
		# coordinated turn at that rate needs (wanted_bank_deg). The bank takes time to come
		# (SailorConfig.bank_rate_dps, and the feet, which hold the body first), and until it is
		# there the turn's push is felt as heel to leeward. The sailor asked for the turn and
		# expects that push: it still eases the sail a little (the slow part above, "a sailor flung
		# outward in a turn eases a little"), but only the felt heel beyond the push expected
		# (_expected_turn_heel_deg) is urgent. Before, the urgent part read every head-up at
		# planing speed as being pulled over and eased the sail nearly to luffing within a second
		# (the steering check, 18 and 24 kt: the depowering at 0.9, the board from 14 to 7 m/s, the
		# turn nearly stopped between 15 and 28 degrees for 2 s;
		# Documentation/reports/push_slider/steering.md). Without a windward bank asked for
		# (straight sailing, bearing away, the course hold with lean_share 0) nothing changes.
		var expected_deg: float = _expected_turn_heel_deg(telemetry, windward, felt_leeward_heel_deg)
		var unexpected_heel: float = clampf((felt_leeward_heel_deg - expected_deg - depower_heel_allowance_deg) / depower_heel_span_deg, -1.0, 1.0)
		var urgency: float = maxf(unexpected_heel - 0.5, 0.0)
		_depower = clampf(_depower + (depower_rate_per_s * over_heel + depower_urgent_rate_per_s * urgency) * dt, 0.0, 1.0)
		alpha_deg = lerpf(alpha_deg, min_alpha_deg, _depower)
		if leeward_heel_deg > depower_heel_allowance_deg:
			alpha_deg = maxf(alpha_deg - depower_alpha_per_deg * (leeward_heel_deg - depower_heel_allowance_deg), min_alpha_deg)
		# The excess is positive when the body is being tipped to port; tipping back is
		# tipping to windward.
		var tipping_back_nm: float = -telemetry.feet_moment_excess_nm * windward
		_catching = tipping_back_nm > 0.0
		var catch_deg: float = clampf(catch_alpha_per_nm * tipping_back_nm, -catch_alpha_max_deg, catch_alpha_max_deg)
		alpha_deg = clampf(alpha_deg + catch_deg, min_alpha_deg, 24.0)
		var boom_angle_deg: float = clampf(absf(telemetry.awa_deg) - alpha_deg, sheet_angle_in_deg, sheet_angle_out_deg)
		var across: float = 0.0
		# The apparent and true wind measured on the sail's own windward side: negative once
		# the bow has gone through the wind while the rig is still held on the old side.
		# Inside luff_band_deg the sail luffs even fully sheeted (the no-go zone). Both are the
		# wind the sail meets where the board is: on a map the lake's mean wind can come from
		# 15 degrees elsewhere near a shore, and a tack judged on it stalls with the backed
		# sail feathered short of the flip (PHYSICS_SPEC.md 17.14, the lake's tacks).
		var awa_own_side_deg: float = telemetry.awa_deg * -float(telemetry.sail_side)
		var twa_own_side_deg: float = telemetry.twa_at_sail_deg * -float(telemetry.sail_side)
		var luff_band_deg: float = sheet_angle_in_deg + alpha_luff_deg
		controls.hold_side = 0
		controls.step_forward = 0.0
		# With the apparent wind inside the no-go zone and a turn wanted, the sail is backed:
		# across the centreline when the bow is to go away from the sail's side (a tack,
		# phase 1), on its own side when the bow is to go toward it (out of irons, phase 2).
		var wanted_turn: float = _hold_turn_right if hold_course else turn_right_wanted
		var away_from_sail: float = -float(telemetry.sail_side)
		# The no-go zone is the apparent wind within the luff band of the bow, on either side
		# (the own-side angle alone would also be small with the wind behind the sail on a
		# run by the lee, where the sail is simply eased). A little wider than that the sail
		# carries something but not enough to drive out of irons on.
		var in_no_go_zone: bool = absf(telemetry.awa_deg) < luff_band_deg
		var cannot_fill: bool = absf(telemetry.awa_deg) < luff_band_deg + fill_margin_deg
		var bow_well_off: bool = twa_own_side_deg >= backing_exit_twa_deg or telemetry.speed_ms >= backing_exit_speed_ms
		# A change of mind ends either phase; so does a bow that fell back out of the zone
		# (phase 1), or a sail that can fill on a bow well enough off the wind, or a wind
		# clearly back on the sail's side (phase 2).
		if _tack_phase == 1 and (wanted_turn * away_from_sail < 0.0 or twa_own_side_deg > tack_abandon_twa_deg):
			_tack_phase = 0
		if _tack_phase == 2 and (wanted_turn * away_from_sail > 0.0 or (not cannot_fill and bow_well_off) or twa_own_side_deg <= -tack_abandon_twa_deg):
			_tack_phase = 0
		if _tack_phase == 0 and wanted_turn != 0.0:
			if wanted_turn * away_from_sail > 0.0 and in_no_go_zone and may_tack:
				_tack_phase = 1
			elif wanted_turn * away_from_sail < 0.0 and cannot_fill:
				_tack_phase = 2
		if _tack_phase == 1:
			# The bow is clearly through the wind (the true wind at the sail, which does not
			# swing with the turning rig as the apparent wind does) and the apparent wind on the new side is
			# wide enough for the sail to fill the moment it is sheeted in there: flip the rig.
			# Flipped earlier, the sail would luff on the new side and the fin would weathervane
			# the bow straight back.
			var fills_on_new_side: bool = -awa_own_side_deg >= luff_band_deg
			var bow_through: bool = twa_own_side_deg <= -flip_twa_deg and fills_on_new_side
			if bow_through:
				# The bow is round: flip the rig and sheet in on the new side in one motion, to
				# the boom angle that fills the sail at this apparent wind (the sailor is
				# stepping across, not hiked out, so the trim is not depowered here).
				_tack_phase = 2
				controls.hold_side = -telemetry.sail_side
				controls.boom_across = 0.0
				var filled_alpha_deg: float = alpha_luff_deg + fill_margin_deg
				var filled_boom_deg: float = clampf(absf(telemetry.awa_deg) - filled_alpha_deg, sheet_angle_in_deg, sheet_angle_out_deg)
				controls.sheet = 1.0 - (filled_boom_deg - sheet_angle_in_deg) / (sheet_angle_out_deg - sheet_angle_in_deg)
				return
			else:
				# In the no-go zone: the sailor steps round the front of the mast (the tail and
				# the fin lift, the board pivots on its nose), holds the rig on this side and
				# pushes the clew across until the wind meets the sail at the backing angle.
				# The backed sail is eased as the board heels to leeward, like any other trim:
				# a sailor standing at the mast cannot hike against it.
				controls.hold_side = telemetry.sail_side
				controls.step_forward = 1.0
				var backed_alpha_deg: float = _backing_alpha_deg(telemetry)
				if leeward_heel_deg > depower_heel_allowance_deg:
					backed_alpha_deg = maxf(backed_alpha_deg - depower_alpha_per_deg * (leeward_heel_deg - depower_heel_allowance_deg), 0.0)
				var backed_boom_deg: float = awa_own_side_deg - backed_alpha_deg
				across = clampf((sheet_angle_in_deg - backed_boom_deg) / boom_across_max_deg, 0.0, 1.0)
				if leeward_heel_deg > backing_release_heel_deg:
					across = 0.0
				boom_angle_deg = sheet_angle_in_deg
		elif _tack_phase == 2:
			# The bow is to go toward the sail's side (just after the rig flipped in a tack,
			# or out of irons): the rig is held on this side and the sail eased so that the
			# wind backs it here. With the rig raked back (the player controller sees to that)
			# the push on the backed sail, aft of the centre of mass, carries the stern the
			# other way and the bow round, until the apparent wind is wide enough for the sail
			# to fill.
			controls.hold_side = telemetry.sail_side
			boom_angle_deg = clampf(awa_own_side_deg + _backing_alpha_deg(telemetry), sheet_angle_in_deg, sheet_angle_out_deg)
		if _tack_phase == 0 and across <= 0.0 and not _catching:
			# Sheeting in is paced by the body: the pull may grow only as fast as the sailor
			# can lean out against it (a sailor who sheets in faster than they hike is pulled
			# over the sail). The angle of attack may rise at most by the rate at which the
			# allowed torque rise is matched by the sail's lift slope at this wind. (Not while
			# catching a fall: then the sheet comes in as fast as the hands can.)
			var alpha_now_deg: float = maxf(telemetry.alpha_deg, 0.0)
			var wanted_alpha_deg: float = absf(telemetry.awa_deg) - boom_angle_deg
			if wanted_alpha_deg > alpha_now_deg:
				var limited_alpha_deg: float = alpha_now_deg + _alpha_rise_limit_dps(telemetry) * dt
				boom_angle_deg = clampf(absf(telemetry.awa_deg) - minf(wanted_alpha_deg, limited_alpha_deg), sheet_angle_in_deg, sheet_angle_out_deg)
		var wanted_sheet: float = 1.0 - (boom_angle_deg - sheet_angle_in_deg) / (sheet_angle_out_deg - sheet_angle_in_deg)
		controls.sheet = move_toward(controls.sheet, wanted_sheet, sheet_rate_per_s * dt)
		controls.boom_across = move_toward(controls.boom_across, across, sheet_rate_per_s * dt)


## Feels the bounce: the pitch rate's mean square over wave_rail_feel_s (a first-order average).
## Once per telemetry time: the controller and the pilot's own update may both call it.
func feel_the_sea(telemetry: Telemetry, dt: float) -> void:
	if telemetry.time_s == _felt_bounce_time_s:
		return
	_felt_bounce_time_s = telemetry.time_s
	var blend: float = clampf(dt / maxf(wave_rail_feel_s, dt), 0.0, 1.0)
	_felt_bounce_square = lerpf(_felt_bounce_square, telemetry.pitch_rate_dps * telemetry.pitch_rate_dps, blend)


## The bounce felt, degrees a second (the pitch rate's RMS).
func felt_bounce_dps() -> float:
	return sqrt(maxf(_felt_bounce_square, 0.0))


## The extra rail for the sea, degrees: none in flat water, wave_rail_max_deg when it is wild.
func wave_rail_deg() -> float:
	if wave_rail_max_deg <= 0.0:
		return 0.0
	var span: float = maxf(wave_rail_bounce_full_dps - wave_rail_bounce_from_dps, 0.1)
	return wave_rail_max_deg * clampf((felt_bounce_dps() - wave_rail_bounce_from_dps) / span, 0.0, 1.0)


## How much of the felt heel to leeward the sailor expects from a head-up they asked for, degrees.
## 1. The push of the turn the board is making toward the wind: the heel a turn at this speed and
##    yaw rate would need to feel level, atan(v w / g) (none while not heading up).
## 2. Of it, only what the windward bank still to come does not carry yet (the bank the sailor
##    works toward, less the board's heel).
## 3. Only while the felt heel stays clear of the catapult: it fades out over the last
##    depower_heel_span_deg before SailorConfig.catapult_heel_deg, so that near the catapult the
##    urgent ease acts as it always did, whatever the cause.
## So a gust's pull on a broad reach is not hidden by a small head-up asked at the same moment: the
## board hardly turns, so it expects hardly any push (the 24 kt race on T1 catapulted on its broad
## reach when the whole bank to come was expected). Without a sailor to know the catapult by,
## no fade.
func _expected_turn_heel_deg(telemetry: Telemetry, windward: float, felt_leeward_heel_deg: float) -> float:
	var to_come_deg: float = windward_bank_to_come_deg(telemetry, windward)
	if to_come_deg <= 0.0:
		return 0.0
	# A positive yaw rate turns the bow to port, which is heading up on port tack (windward -1).
	var heading_up_rad_s: float = maxf(deg_to_rad(-telemetry.yaw_rate_dps * windward), 0.0)
	# The bank that would make the turn's push feel level: atan(v w / g), g = 9.81 m/s2.
	var push_deg: float = rad_to_deg(atan2(maxf(telemetry.speed_ms, 0.0) * heading_up_rad_s, 9.81))
	var expected_deg: float = minf(to_come_deg, push_deg)
	if sailor == null:
		return expected_deg
	var clear: float = clampf((sailor.catapult_heel_deg - felt_leeward_heel_deg) / maxf(depower_heel_span_deg, 1.0), 0.0, 1.0)
	return expected_deg * clear


## The windward bank the sailor is working toward and the board has not reached yet, degrees (0
## when the bank wanted is to leeward or none). windward is +1 with the wind from starboard.
static func windward_bank_to_come_deg(telemetry: Telemetry, windward: float) -> float:
	if telemetry.wanted_bank_deg * windward <= 0.0:
		return 0.0
	return maxf((telemetry.wanted_bank_deg - telemetry.heel_deg) * windward, 0.0)


## How much of lean_share applies on this course: all of it up to lean_share_twa_max_deg of true
## wind angle, none from lean_share_fade_deg beyond that, straight between.
func _rail_share_by_point_of_sail(telemetry: Telemetry) -> float:
	var beyond: float = absf(telemetry.twa_deg) - lean_share_twa_max_deg
	return 1.0 - clampf(beyond / maxf(lean_share_fade_deg, 1.0), 0.0, 1.0)


## The apparent wind's dynamic pressure on the sail (Pa): the sail twists open with it, so its
## curves depend on it (SailModel.twist_factor(), PH28).
func _sail_pressure_pa(telemetry: Telemetry) -> float:
	var aws_ms: float = telemetry.aws_kt * SimMath.KNOT_MS
	return 0.5 * air_density_kg_m3 * aws_ms * aws_ms


## The angle of attack that gives the most drive at this apparent wind angle, from the
## sail's own lift and drag curves (drive = lift along the course minus drag against it),
## twisted as the sail is at the pressure q_pa (0: the rigid sail).
func best_alpha_deg(awa_rad: float, q_pa: float = 0.0) -> float:
	if sail == null:
		return target_alpha_deg
	var awa: float = absf(awa_rad)
	var best_alpha: float = target_alpha_deg
	var best_drive: float = -INF
	var alpha_deg: float = 4.0
	while alpha_deg <= 24.0:
		var alpha: float = deg_to_rad(alpha_deg)
		var cl: float = sail.lift_coefficient(alpha, q_pa)
		var cd: float = sail.drag_coefficient(cl, alpha, q_pa)
		var drive: float = cl * sin(awa) - cd * cos(awa)
		if drive > best_drive:
			best_drive = drive
			best_alpha = alpha_deg
		alpha_deg += 1.0
	return best_alpha


## True while the sail is being backed (a tack in the no-go zone, or getting out of
## irons): the rig belongs aft then, and the helm has nothing to steer with.
func is_backing() -> bool:
	return _tack_phase != 0


## Keeps `tack` (+1 wind from starboard, -1 from port): the opposite of the sail's side.
func update_tack(telemetry: Telemetry) -> void:
	if telemetry.sail_side != 0:
		tack = -float(telemetry.sail_side)
	else:
		tack = 1.0 if telemetry.twa_deg >= 0.0 else -1.0


## When the rig flips during a tack (the sail changes side while the boom is pushed
## across), the sailor sheets in on the new side in the same motion: the boom goes to the
## fully sheeted position, where the sail luffs until the bow is far enough round and then
## fills on the new tack. Left where it was, the sail would back-fill on the new side and
## push the bow straight back into the wind.
static func carry_boom_across_the_flip(controls: SimControls, _in_deg: float, _out_deg: float, _across_max_deg: float) -> void:
	if controls.boom_across <= 0.0:
		return
	controls.sheet = 1.0
	controls.boom_across = 0.0


## The largest pull (as a moment about the feet) the sailor can hold: their weight at full
## lean, measured from the feet on the rail, plus what the feet and ankles can pass to the
## deck (section 7.5). Infinite without a sailor.
func _max_righting_moment_nm() -> float:
	if sailor == null:
		return INF
	return sailor.mass_kg * 9.81 * (sailor.lean_max_m - sailor.feet_rail_m) + sailor.feet_moment_max_nm


## The pull the sailor can hold right now: hike_share of the weight at the body's present
## lever from the feet (toward windward), plus ankle_share of the feet's moment. As the
## body goes out the sheet comes in; it never runs ahead of the body.
##
## With a pull that tips the body (SailorConfig.pull_tips_the_body, 5 December 2026) the weight holds its own
## moment and no more: a share over 1 would pull the body up off its hike until the smaller lever made the
## two equal again, a sailor standing upright with the sail eased. So the weight counts once at most, and
## the hike-out ratchet is the feet's part alone: the sail pulls ankle_share of what the feet pass more than
## the lean holds, the body leans out to it, and so on out to the full hike.
func _righting_moment_now_nm(telemetry: Telemetry) -> float:
	if sailor == null:
		return INF
	var windward: float = 1.0 if telemetry.twa_deg >= 0.0 else -1.0
	var lever_m: float = maxf((telemetry.sailor_position_body.x - telemetry.feet_body.x) * windward, 0.0)
	if not sailor.pull_tips_the_body:
		return hike_share * sailor.mass_kg * 9.81 * lever_m + ankle_share * sailor.feet_moment_max_nm
	# Pulled up off the hike (Telemetry.pulled_in_m), the sailor lets the sail out to drop back: none of the
	# feet's part at pulled_in_ease_m, and less than the weight holds beyond it, until the body is back out.
	var feet_share: float = maxf(ankle_share - telemetry.pulled_in_m / pulled_in_ease_m, -ankle_share)
	return maxf(minf(hike_share, 1.0) * sailor.mass_kg * 9.81 * lever_m + feet_share * sailor.feet_moment_max_nm, 0.0)


## The largest angle of attack, no more than asked_deg, at which the sail pulls what the body holds right now
## (the weight at its lever from the feet and the feet's own moment, _righting_moment_now_nm), at this apparent
## wind: the most a sailor's hands can keep the sail sheeted to, whoever sheets. asked_deg itself while the sail
## pulls less than that there (nothing to hold back), or without a sailor or a sail. Past the stall a sail
## pulled in across the wind pulls harder again (its drag), so the angles above 24 degrees are looked at too,
## a degree at a time, down from the one asked for.
func alpha_the_body_holds_deg(telemetry: Telemetry, asked_deg: float) -> float:
	if sail == null:
		return asked_deg
	var limit_nm: float = _righting_moment_now_nm(telemetry)
	if limit_nm == INF:
		return asked_deg
	var q_area: float = _sail_pressure_pa(telemetry) * sail.config.area_m2
	var awa: float = deg_to_rad(absf(telemetry.awa_deg))
	var arm_m: float = _heeling_arm_m(telemetry)
	var alpha_deg: float = asked_deg
	while alpha_deg > 24.0:
		if _side_force_at_n(deg_to_rad(alpha_deg), q_area, awa) * arm_m <= limit_nm:
			return alpha_deg
		alpha_deg -= 1.0
	return minf(asked_deg, _alpha_for_torque_deg(telemetry, limit_nm))


## The sail's side force at an angle of attack: q A (Cl cos AWA + Cd sin AWA), newtons.
func _side_force_at_n(alpha: float, q_area: float, awa: float) -> float:
	var q: float = q_area / sail.config.area_m2
	var cl: float = sail.lift_coefficient(alpha, q)
	var cd: float = sail.drag_coefficient(cl, alpha, q)
	return q_area * absf(cl * cos(awa) + cd * sin(awa))


## Feels the pull for a pilot that is not trimming (the keys or the pad sheet): what alpha_the_body_holds_deg()
## reads, kept up to date.
func feel_the_pull(telemetry: Telemetry, dt: float) -> void:
	_feel_the_pull(telemetry, dt)


## The heeling torque per newton of the sail's side force, as it is now: the hands' pull
## as a moment about the feet (the sail's lever about the mast foot, carried to the
## sailor by the boom), or heeling_arm_default_m when the sail carries nothing yet.
var heeling_arm_default_m: float = 2.1
## The heeling lever (the torque per newton of side force, sail and fin together) is felt
## averaged over this long: on chop the fin's load jumps every wave, and a sailor holds
## the sheet through that rather than re-trimming at every jolt. The apparent wind itself
## is taken as it is (a gust is answered at once; a lag there made the sheet hunt upwind,
## and so did 0.5 s on the lever: 0.15 s keeps the 45 degree course steady).
var trim_feel_time_s: float = 0.15
var _felt_side_force_n: float = 0.0
var _felt_heeling_torque_nm: float = 0.0


## Averages what the trim feels: the side force and the heeling torque.
func _feel_the_pull(telemetry: Telemetry, dt: float) -> void:
	var blend: float = clampf(dt / maxf(trim_feel_time_s, dt), 0.0, 1.0)
	_felt_side_force_n = lerpf(_felt_side_force_n, telemetry.side_force_n, blend)
	_felt_heeling_torque_nm = lerpf(_felt_heeling_torque_nm, telemetry.heeling_torque_nm, blend)


func _heeling_arm_m(_telemetry: Telemetry) -> float:
	# A sail eased far out on a broad reach pulls almost straight forward through hands
	# held well to leeward: its side force heels the sailor hardly at all, so the arm may
	# be nearly nothing (a fixed arm eased the sail right off at 135 degrees).
	if absf(_felt_side_force_n) > 15.0:
		return clampf(absf(_felt_heeling_torque_nm) / absf(_felt_side_force_n), 0.2, 4.0)
	return heeling_arm_default_m


## The largest angle of attack (up to 24 degrees) at which the sail's heeling torque at
## this apparent wind stays within limit_nm: side force q A (Cl cos AWA + Cd sin AWA)
## times the lever arm. Down to a quarter of a degree, where the sail flaps and carries
## next to nothing. Unlimited without a sail or a limit.
func _alpha_for_torque_deg(telemetry: Telemetry, limit_nm: float) -> float:
	if sail == null or limit_nm == INF:
		return INF
	var q: float = _sail_pressure_pa(telemetry)
	var q_area: float = q * sail.config.area_m2
	var awa: float = deg_to_rad(absf(telemetry.awa_deg))
	var arm_m: float = _heeling_arm_m(telemetry)
	var alpha_deg: float = 24.0
	while alpha_deg > 0.25:
		var alpha: float = deg_to_rad(alpha_deg)
		var cl: float = sail.lift_coefficient(alpha, q)
		var cd: float = sail.drag_coefficient(cl, alpha, q)
		var side_n: float = q_area * absf(cl * cos(awa) + cd * sin(awa))
		if side_n * arm_m <= limit_nm:
			return alpha_deg
		alpha_deg -= 0.25
	return 0.25


## How fast the angle of attack may rise (degrees per second) so that the sail's heeling
## torque rises no faster than sheet_in_share of what the sailor's lean can add per
## second: torque rate / (q A x lever arm x lift slope). The lever arm is the one the
## sail has now (its torque over its side force), or the centre of effort's height when
## the sail carries nothing yet. Unlimited without a sailor or a sail to ask.
func _alpha_rise_limit_dps(telemetry: Telemetry) -> float:
	if sail == null or sailor == null:
		return INF
	var q: float = _sail_pressure_pa(telemetry)
	var q_area: float = q * sail.config.area_m2
	if q_area < 1.0:
		return INF
	var slope_per_deg: float = sail.lift_slope_per_rad() * sail.twist_factor(q) * PI / 180.0
	var torque_rate_nm_s: float = sheet_in_share * sailor.lean_rate_per_s * _max_righting_moment_nm()
	return torque_rate_nm_s / (q_area * _heeling_arm_m(telemetry) * slope_per_deg)


## The angle a backed sail is held at: the backing angle, or less when the wind is strong
## enough that the sail would push harder than the sailor can hold, down to a sail that
## is nearly in line with the wind and flaps (the luff fade of the sail model).
func _backing_alpha_deg(telemetry: Telemetry) -> float:
	if sail == null:
		return backing_alpha_deg
	var q: float = _sail_pressure_pa(telemetry)
	var cl_allowed: float = backing_force_max_n / maxf(q * sail.config.area_m2, 1e-6)
	var alpha_deg: float = backing_alpha_deg
	while alpha_deg > 0.5 and sail.lift_coefficient(deg_to_rad(alpha_deg), q) > cl_allowed:
		alpha_deg -= 0.5
	return alpha_deg
