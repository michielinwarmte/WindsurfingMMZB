# Dossier: the hull's planing model and the board's pitch balance, history and state

Read-only research for the lead, 4 December 2026. Checkout: `/home/michieldz/Projects/Git/WindsurfingMMZB-tail`,
branch `physics/tail-lift-3dec-candidate` at c7be865. Every `file:line` below is in that checkout. Nothing was
edited or run (no Godot). Numbers I worked out myself are marked **(my arithmetic)**; my opinions are only in section 6.

Short names used below:

| Short | File |
|---|---|
| HB | `Documentation/reports/ph28/hull_balance.md` |
| HS | `Documentation/reports/ph28/hull_suction.md` |
| RH / RS | `Documentation/reports/ph28/review_hull.md` / `review_sim.md` |
| FTB | `Documentation/reports/ph28/flying_the_board.md` |
| RFB | `Documentation/reports/ph28/rider_feet_body.md` |
| SCP | `Documentation/reports/ph28/sailor_controls_plan.md` |
| P28 | `Documentation/reports/ph28/PROGRESS.md` |
| SPEC | `Documentation/PHYSICS_SPEC.md` |
| RA | `Documentation/reports/physics/realism_audit_7nov2026.md` |
| SAV | `Documentation/reports/physics/savitsky_check.py` |
| FB5 | `Documentation/reports/playtest/feedback_5_november_2026.md` |
| ISS | `Documentation/reports/autopilot/lake_speed/ISSUE_downwind_physics.md` |
| RFX | `Documentation/reports/reality_fixes/PROGRESS.md` (read only where cited) |
| E01 | `Documentation/backlog/epics/E01-physics.md` |
| RM | `ROADMAP.md` |
| hull / ws / buoy / mass / sail / fin / rb | `Game/sim/hull_model.gd`, `windsurfer_sim.gd`, `buoyancy_model.gd`, `mass_model.gd`, `sail_model.gd`, `fin_model.gd`, `sim_rigid_body.gd` |

The default gear the numbers refer to (unless said): JP SL 72 outline and scoop rocker (2.28 m, 0.72 m, 117 l,
7.8 kg, `nose_rocker_m` 0.128 over 1.6 m: the rocker starts about 0.68 m from the tail, RH finding 1), 8.0 m2 sail
(luff 5.22 m), 85 kg sailor, fin 38 cm with its force 0.18 m from the tail (`Game/config/*_default.tres`).

---

## 1. How the game computes the board's pitch balance today

### 1.0 The structure (read this first)

- **Three bodies, not one.** The rigid body that pitches is the **bare hull**: 7.8 kg, box inertia 3.4 kg m2 in pitch
  (mass.gd:67; FB5 section 6 point 1), plus the water it drags (heave added mass along its own up axis, pitch added
  inertia about its own centre at mid-length: hull.gd:973-996, ws.gd:1752-1759). The sailor is a **point mass**
  (`Game/sim/sailor_body.gd`) on vertical legs (a spring and damper, ws.gd:1962-1978), slaved across and along the deck
  to its posture (ws.gd:2136-2150, A-09). The rig is **weightless in motion**, in balance between the mast-foot joint
  and the hands (ws.gd:1878-1906; SPEC 7.5). Only in the air does the rider's pitch inertia join the hull's (the
  launch coupling, ws.gd:1768-1806; on the water the coupling is 0).
- **Order per substep** (ws.gd:572-634): sailor posture (`_update_sailor`), gravity, buoyancy grid, hull (friction,
  residuary, lateral, planing strips, planing buoyancy, bow drag, rails), added water, fin, air under the board, rig
  held, sail, rig forces, windage, legs and feet moment, across-deck attachment, sailor integrate, hull integrate,
  ride the hull, fall checks.
- **Steady state = whole-windsurfer statics.** In steady sailing the internal forces (harness, mast foot, legs)
  cancel and the trim is set by the water's push, the sail's force line, the fin's force and where the weights are
  (HB section 2; FTB section 3 "About mast foot pressure"). One exception in the code: the feet's pitch moment is
  capped by the straps and the excess is dropped (1.9 below), which breaks that equivalence when the cap binds.

### 1.1 Hull planing lift (`_apply_planing_lift`, hull.gd:393-638)

- **Formula in words.** The wet span along the centreline is cut from the 7-row buoyancy grid (rows 0.38 m apart,
  linear interpolation; hull.gd:846-868; `length_samples` 7). Twelve strips over it (hull.gd:433-457): each carries
  the added mass of its wet width `rho pi w^2 / 8` (hull.gd:451), its wet width from Wagner's climb across the vee
  and the heel (hull.gd:897-931; F19, F23). Force per strip: the convective term `-u m' dV/dx` (hull.gd:489-490) plus
  the added mass gained going aft (only where positive: hull.gd:500), times a transom relief over the last half beam
  (hull.gd:502; A-02). The spray-root push `u m' V_root` times the root's advance factor (hull.gd:516-524). Everything
  is scaled by one 3D factor = Savitsky's dynamic lift (`0.012 tau^1.1 sqrt(lambda)`, deadrise-corrected, at the
  geometric trim = pitch + wet chord angle - 2 sag/length, at least 1 degree) over the slender-body total of a flat
  plate on the widest wet strip (hull.gd:526-561; A-04, F19). The root push is spread aft as a triangle whose centroid
  is Savitsky's centre of pressure `0.75 - 1/(5.21 Cv^2/lambda^2 + 2.39)` (hull.gd:566-569; A-03). **No strip may pull**:
  each strip's force is clipped at 0 (hull.gd:610, pull_max = 0 by default at hull.gd:578-583; A-05). Each force acts
  normal to the local bottom at the strip's wet centre (hull.gd:625-635), so the pressure drag follows from the angles.
- **Where it acts.** The reported push centre is the force-weighted centre of the strips (hull.gd:636-637,
  `Telemetry.push_centre_m`). On today's reaches 0.72 to 1.13 m from the tail (RFB section "What the couple did":
  0.68 to 0.87 m with the couple; FTB section 3: 1.13 m before it; RFX table: 0.82 m on the 18 kt beam reach).
- **Key numbers.** The hull carries only 540 to 615 N of the 955 to 1003 N weight on the reaches (FTB section 3; HB
  section 1): the fin and the rig carry the rest (RA section F: sail and fin lift 37 % of the weight at 24 kt).
  Added mass about 200 kg at 1.2 m wet (SPEC 17.2).
- **Source quality.** Strip theory: Zarnick 1978 (theory). Anchor: Savitsky 1964 (measured, fitted for trim 2 to 15
  degrees; the board rides at 0.4 to 1.5 degrees, outside the fit: RA section C). Wagner climb: Wagner 1932 / TN 4187
  equation 2 (theory, measured). The clip A-05: an assumption with no source ("a planing bottom ventilates rather than
  sucking", SPEC:7180); on the SL 72 it gives 0.8, 2.2 and 3.3 times Savitsky at 1.0, 1.28, 1.5 m wet at 2 degrees of
  heel (HS section 3; RH finding 1). Transom relief: "the usual near-transom correction (Garme 2005 uses a similar
  one)" (SPEC:7177): estimate. The triangle at Savitsky's centre: measured centre, applied to the front root only
  (HS section 4).

### 1.2 Hull friction, residuary, pressure drag, bow drag, and where they act

- **Friction**: ITTC 1957 `Cf` on the larger of the grid's wetted area and (wet length - half chine-dry) x mean wet
  width (hull.gd:303-312; A-21). Applied at the grid's wet centroid on the bottom (hull.gd:313, buoy.gd:239).
  Checked: Cf 0.0026 at Re 2.2e7 is the ITTC line; the area matches the strips' wet widths within 2 % (HB section 1);
  RA section C: Cf 0.00283 against 0.00274. **Measured/theory.**
- **Residuary (the hump)**: 9 % of the weight on buoyancy at Froude 0.55 (on the wet length), Gaussian width 0.25,
  at the centre of buoyancy (hull.gd:318-322). "The one fitted curve in the hull model" (A-13, SPEC:7188;
  board_config.gd:70-76). **Fitted; no wave-resistance source.**
- **Pressure (planing) drag**: the strips' normal forces resolved against the flow (hull.gd:634). Theory (Savitsky's
  `D tan tau`).
- **No spray drag term** in hull.gd (SPEC F7 proposed `0.01 q lambda b^2`; not found in the code).
- **Bow drag**: Cd 0.8 on the immersed deck at the nose (hull.gd:720ff; `bow_drag_cd` 0.8, board_config.gd:132).
  Estimate.
- **Line of action and pitch.** All drag acts at the bottom or the fin, so with the sail's drive at the centre of
  effort it forms the drive couple (1.6 below). Its own small moment about the hull's centre (0.065 m below) is in the
  hull's budget. RA P1 / SAV: the hull's drag is Savitsky's for the attitude it rides at (0.97 to 1.01 on the reaches,
  0.93 to 1.08 broad, 1.0 to 1.18 upwind).

### 1.3 Hull damping and added mass

- **Strip damping in pitch**: the convective term opposes the pitch rate (SPEC 17.2, hull.gd:489-490); test
  `test_bow_up_pitch_rate_is_damped_by_the_water_under_the_hull`. It is scaled by the same 3D factor as the static
  lift (hull.gd:609): on a heeled short wet part with the rolled-plate anchor the factor reached 36 (HS section 6; PH31).
- **Spray-root advance factor**: `1 + (sinking speed / tan(bottom angle)) / u`, clamped 0 to 2, bottom angle at least
  1 degree (hull.gd:1027-1029, `MIN_SPRAY_ROOT_ANGLE_RAD` hull.gd:35, `spray_root_factor_max` 2.0; A-01). Theory
  (Wagner/Zarnick) with an engineering clamp.
- **Added mass**: heave `sum rho pi b^2/8 dx` over the wet span with the full outline width; pitch added inertia
  `sum m' (x - x_com)^2` about the hull's own centre (mid-length) (hull.gd:973-996). Applied as a diagonal mass matrix:
  added mass along the hull's up axis only, no heave-pitch coupling, no roll (rb.gd:237-238; A-08). When it grows the
  hull keeps its momentum; when it shrinks nothing is given back (rb.gd:109-123; A-22, "an added mass that jumped
  injected energy into the porpoising", SPEC tuning log 15 Oct, line 7025). Theory with a stated simplification.
- **Grid heave damping**: per point, `-(800 v + 800 v|v|)` times the point's share of the wet bottom area, capped at
  the force that stops the point in one step (buoy.gd:209-223; `water_default.tres` 800 / 800; A-14, A-16). "Stands in
  for wave radiation ... from tests" (SPEC 6.5): estimate. It acts at planing speed too.
- **What was found about the bounce's energy**: HB section 14 (`pitch_budget.gd` power by source, Max's setup, 18 kt):
  the hull's water +4.51 W into pitch, -3.30 W from heave; legs -2.71 W; mast foot -0.72 W; buoyancy -0.52 W; fin +0.13 W.
  Caveat: measured with `pitch_budget.gd` calling `_hold_the_rig()` without a time step while the rig lag was on, so
  not the game's rig (RS 3.6), and the bounce itself belonged to a sailor rule later removed (HS section 2).

### 1.4 Buoyancy (`buoy.gd:164-245`)

- **Formula.** 7 x 3 grid; each point's volume is the board's 117 l shared by row width x local thickness
  (buoy.gd:115-145); each column fills linearly over the full 0.13 m thickness (buoy.gd:195-197); the force is along
  the water's normal at the point. Full Archimedes at every speed: `planing_buoyancy_factor` 1.0
  (board_config.gd:121-128; hull.gd:702-710).
- **Key numbers.** 79 to 145 N carried by buoyancy on the old reaches (U2 heel table); 81 % submerged at rest with
  97.3 kg (RH finding 8).
- **Source quality.** Archimedes (physics). The planing reduction is sourced at 0.5 (Shuford 1958 via Zarnick 1978;
  Savitsky's buoyant term 0.43 to 0.61; SPEC F21) but **off**. Two simplifications RH section 5 flagged as "second
  order when planing": the 4.5 cm thin tail fills over 0.13 m, so its buoyancy per metre of depth is about a third of
  its waterplane's **(my arithmetic: thickness ratio 0.045/0.13 times the 117/144 l normalisation, about 0.28)**, and
  the feet stand 5 cm above the real deck at the straps.

### 1.5 The fin: side force, bend, up-force, drag

- **Formula.** Lift from the slip at the centre of pressure (40 % span, root 0.18 m from the tail: `root_local` z
  0.96, fin_default.tres; fin.gd:153, `cop_local` fin_config.gd:168-169), drag along the flow. The bent fin turns
  its lift up: `up = F sum e_i sin(theta_i)` over 20 strips of a cantilever beam `EI = S c^4` calibrated on
  Nascimento 2017's flex test (fin.gd:196-199, `_bend` fin.gd:463ff; SPEC section 4 "The fin bends"). The board's
  leeward heel adds `lift sin(heel)` up. All at the centre of pressure (fin.gd:199). Option, off:
  `strip_loads` (each strip's own flow and bend, SPEC section 4 "Strip loads", 3 Dec 2026).
- **Key numbers.** Up-force: 105 to 123 N bending against 20 to 22 N stiff (HB section 10), 113 against 41 N (old,
  SPEC section 4 table), 126 to 132 N (E01.S08 T7), 129 N on the 18 kt beam reach, 330 to 350 N on race gear at 24 to
  30 kt, spikes 950 to 1 380 N in the game's sea (RFX lines 43-49). Moment: -61 N m about the push (HB section 2),
  -75 N m at 24 kt, moving the push about 0.12 m forward and the wet length about 0.17 m longer (RA section A). The
  fin's lift 500 to 790 N against Fagg's 300 to 600 N (HB section 10; FB5 section 3). Drag 20 to 54 N, at 0.2 to 0.27 m
  below the bottom.
- **Source quality.** Stiffness and where it bends: **measured** (Nascimento 2017, Cardoso de Brito 2021, Santos 2018:
  the beam within 6 % of both point-load tests, FB5 section 8.1). The vertical force itself: **no source** ("Fagg
  (1997) ... nothing on the fin's vertical force or on the board's pitch", HB section 10). Its place (0.18 m): Max's
  fin box measured, the sweep an **estimate** (HB section 13; RH finding 2). Max (H6, ISS): "in real life the fin will
  never lift up the back of the board while the nose is still in the water".

### 1.6 The sail: force, centre of effort, vertical component, drive couple

- **Formula.** Lift and drag from the apparent wind at the centre of effort (sail.gd:182-187); the lift direction is
  horizontal from the **level chord**, then rotated about the heading by the rig's sideways lean only (sail.gd:198-212).
  **The rake does not tilt the force**; only the positions move (HB section 12 "Built, on: the boom square to the mast":
  "the angle of attack and the force's direction still come from the level chord"). The centre of effort: up the mast
  `ce_height_fraction` 0.41 x luff 5.22 = 2.14 m at full power (sail.gd:137), lowered by the tunnel's table by angle of
  attack (0.53, 0.855, 0.94, 1.0 of it at 1.3, 5.3, 8.7, 12.2 degrees) and by the twist (`twist_ce_drop` 0.32)
  (sail.gd:193-196; sail_default.tres), plus 0.35 x boom 2.2 = 0.77 m along a boom square to the raked mast
  (sail.gd:151, 253-257). The mast foot is 1.265 m from the tail (`mast_foot_local` z -0.125).
- **The vertical component** is lift x sin(rig lean); the lean is `max_rig_lean_deg` 25 times the hike, plus the
  controls' tilt, within 45 (ws.gd:1266-1283; A-12).
- **Key numbers.** Drive 300 N at 1.5 m up on the 18 kt beam reach: -456 N m about the push (HB section 2); 620 of
  -905 N m on the 24 kt broad reach (HB section 14). Upward 211 N acting 1.05 m behind the push, -222 N m (HB section 2);
  258 N at the centre of effort 2 cm behind the tail at full rake, about -280 N m (HB section 14). The model's sail lift
  is 27 % of the sailor's weight at 23 degrees of lean against 9 to 24 % at 10 degrees (Sutherland 1993) and 7 % at 15
  (Drake 2005) (SPEC:6663). Sheeting in moves the centre of effort up by the table (from 0.855 to 1.0 between 5 and 12
  degrees of attack): a longer drive lever as the sail comes in.
- **Source quality.** Lift and drag curves, the centre of effort's height and its fall when eased: **measured**
  (Zhang et al. 2025 tunnel, iQFOiL 8 m2; SPEC section 2.17). The twist law above 8 m/s: **extrapolated** (RA section D).
  `max_rig_lean_deg` 25 at full hike: "the model's value since Session 30, an estimate" (SPEC:6662); real 10 to 25
  (sources) or 15 to 35 (photos, SCP section 2). `max_rake_deg` 25: **no source** ("the sim's 25 degree stop has no
  source", FTB section 3; the tunnel's rig-back 18; the photos 15 to 25; video about 31, E01.S08 T9). The rake is the
  autopilot's steering lever (`trim_with_rake_first` true, `Game/sim/autopilot.gd:86`; `lean_share` 0), so on the
  reaches it sits at 0.77 to 1.0 of the stop (HB sections 2 and 14).

### 1.7 The rig's weight

- 9.5 kg at 1.8 m up the (leaned) mast (`rig_mass_kg`, `rig_com_height_m`; mass.gd:112), entered at the mast foot with
  its moment held by the hands (ws.gd:1887-1889). About 93 N at about 0.5 m from the tail in FTB's balance. Estimate
  (HB section 9: "estimates"; closed by Max as OK, RM line 30).

### 1.8 The sailor's weight and fore-and-aft position (the main nose-up term)

- **Formula** (mass.gd:105-111; ws.gd:1337-1473; 1237-1260). Body z = stance position (rest 0.05, planing 0.54 body z:
  1.09 and 0.60 m from the tail; `stance_rest_z_m`, `stance_planing_z_m`) + the trim press (the feet's pressure, which
  the body follows: U1.3) + the hang-back. Height: `com_height_m` 1.0 minus the hike's drop (`lean_height_drop_m`
  0.435) minus the one-body drop.
  - **Stance**: smoothstep on speed 3.5 to 7 m/s, and above hump speed (Froude 0.55 on the length) all the way back
    while the bow is below `hump_trim_deg` 3, then held (ws.gd:1340, 1379-1388). The "balance stance" options
    (`stance_balance_share`, `stance_dive_full_deg`, `stance_bow_high_deg`) default 0 = off (sailor_config.gd:66-86;
    RA section "B, the decision").
  - **Trim press by feel** (ws.gd:1591-1633): felt pitch and pitch-rate RMS over 1.5 s; the weight creeps aft at
    0.03 m/s below the aim, comes forward at 0.3 m/s above it; the chatter rule `push = aim(1-chatter) - chatter
    clamp(1-aim,0,1)` (ws.gd:1614) with the 27 Nov `trim_aft_when_spearing` fade (ws.gd:1623-1625); reach
    `trim_press_max_m` 1.0 x `hull.planing_ratio` (ws.gd:1605); then clamped between the straps (ws.gd:1421,
    1575-1579). Aim: `running_trim_deg` 2.0 up to 12.3 m/s, falling to 1.5 at 13.5 m/s (ws.gd:1082-1101).
  - **Hang-back** (ws.gd:1453-1466): `(felt hand pitch moment + front-foot couple) / weight`, the felt moment averaged
    over `lean_feel_time_s` 0.4 s (ws.gd:1957-1959), minus the pitch reflex 0.5 m per rad/s (clamp -0.3 to 0.8 m),
    moving at `lean_rate` x 0.8 = 0.8 m/s, at most `hang_back_max_m` 0.8.
  - **One body** (ws.gd:1492-1513): the centre of mass within 0.57 x 1.75 = 0.9975 m of the feet; level reach at most
    0.86 m at the full hike's height; hike and hang-back scaled down together.
- **Key numbers.** Sailor 735 N at 0.17 m from the tail, +712 N m (HB section 2); 785 N at 0.17 m (FTB section 3);
  +958 N m with the centre of mass 0.17 m behind the tail (HB section 14); +787 N m, the body 0.13 m behind the tail
  (`Documentation/reports/fin_tail/PROGRESS.md:105`); the game 0.04 to 0.13 m behind the tail where 0.6 m of wet
  length needs about 0.25 m behind it (E01.S08 T7, from video).
- **What limits it today, in order of binding** (sources): the straps' pitch cap of the feet (1.9; "the trim aim alone
  does nothing: the front strap's held pull (150 N x 0.59 m = 88.5 N m) is the stop", RFX:250); the press at the back
  strap (fin_tail PROGRESS.md:112-113: "the feet's press at its reach, all the weight on the back strap, the feet's
  pitch moment beyond the straps' hold by 34 N m"); one body shared with the hike; the hang-back answering only the
  felt hand moment plus the couple.
- **Source quality.** 85 kg: Max. Body reach 0.57 H: Gourlay & Martellotta 2011, Winter 2009 (theory/anthropometry).
  Hips 0.5 m up: photos by eye (estimate). Strap places: measured on Max's Patrik 115. Trim-by-feel's five numbers:
  **fitted** (RS 3.1; SPEC tuning log 29 Oct "the rate and the band are what held steady"). `running_trim_deg` 2.0 /
  1.5: **fitted to this hull's own bounce** (sailor_config.gd:107-134: "the 18 kt beam reach bounces from a 2.2 degree
  target ... 2.0 keeps 0.2 degrees below that"). Pitch reflex 0.5 m per rad/s: Session 30, "not needed for stability
  since the strip model; kept because sailors do it" (SPEC:7070): estimate. `hang_back_max_m` 0.8: estimate.

### 1.9 The feet's moments and the straps' limits

- **Formula.** A point mass passes no moment, so the moment that balances the body about its centre of mass goes to
  the deck: `M_feet = (feet-com) x F_legs + height lever x attachment + (hands-com) x H + twist` (ws.gd:1985-1989;
  SPEC 7.5). Roll: at most `feet_moment_max_nm` 120 plus a reflex (1500 N m/rad, 600 N m s/rad) toward the wanted bank
  (ws.gd:1990-2000). Pitch, in the straps (`stance` 1): nose-up at most `weight_on_feet x (back strap - pressure point)
  + front_foot_pull_held_n x spread`, nose-down at most `weight_on_feet x (pressure point - front strap) + the same`,
  the brief pull (400 N) for `front_foot_pull_brief_s` 0.3 s (ws.gd:1554-1568, called at 2002-2005). With the
  pressure point at the back strap the nose-up cap is the pull alone: 150 N x 0.59 m = **88.5 N m**.
- **The excess is dropped.** `feet_pitch_excess_nm = pitch_residual - pitch_passed` (ws.gd:2005) is applied neither to
  the hull (ws.gd:2023, 2031) nor to the sailor (a point mass whose position is set by the posture, ws.gd:2136-2150);
  it only feeds the fall timer when the tipping force (excess / leg length) passes `hip_force_max_n` 400 plus 400 x lean
  for `tip_time_s` 0.5 s (ws.gd:2013-2020, 827-836). So up to roughly 800 N m can vanish without a fall **(my
  arithmetic: 800 N x about 1 m of leg)**. `feet_pitch_excess_nm` is not in the telemetry (`Game/sim/telemetry.gd`, grep)
  and no report tables it; fin_tail PROGRESS.md:112-113 saw 34 N m beyond the hold.
- **The front-foot couple** (ws.gd:1527-1544): asked in the straps while planing and below the trim aim (0 to 1 over a
  band), or on a nose drop faster than `front_foot_react_dps` 20 deg/s; times 150 N x 0.59 m. Built as "the body hangs
  that moment over its weight further back, the feet pass it" (SPEC 7.5; RFB step C), since a couple between the feet
  alone is internal.
- **The back foot's yaw couple** (`back_foot_push_n` 150 N x 0.59 m = 88.5 N m, ws.gd:2058-2066): yaw only, no pitch.
- **Source quality.** 150 to 250 N held, 400 N briefly: an **estimate** from hip-flexor and dinghy hiking-strap
  forces (SPEC:6605; "no measured windsurf footstrap force was found"); Max said "correct" (RFB sources). The default
  was moved 200 -> 150 N for fewer falls (SPEC:6940, commit 6b46fe7): **chosen by outcome** within the estimate. The
  back foot's nose-down pull "taken as the same strength: an estimate" (SPEC 7.5). The roll cap 120 N m: estimate
  (E01.S22 T5).

### 1.10 The legs, the attachment, the rider's inertia

- **Legs**: vertical spring and damper between the posture and the body, `leg_natural_frequency_hz` 0.8,
  `leg_damping_ratio` 1.0, travel 0.25 m with a stop 10 times stiffer (ws.gd:1971-1978; sailor_default.tres). The steady
  loads are carried outright (`hold`, ws.gd:1960). **Fitted to video 07's body tracker** (knees 2.3 to 3.3 cm, body
  0.90 to 1.13 of the board; SPEC 7.5 legs paragraph; tuning log 26 Nov rows, SPEC:6930-6931). History: 2.0/0.4
  (Matsumoto and Griffin 1998, standing) -> 1.2/0.9 (Session 37, gybes) -> 0.4/0.4 -> 0.8/1.0.
- **Across and along the deck**: the body's horizontal acceleration is matched to the feet's through a force at the deck
  point under the body (ws.gd:2112-2130), then its horizontal position and speed are set to the posture's
  (ws.gd:2136-2150). The body's own pitch inertia (about 74 kg m2 for the whole kit at a full hike, FB5 section 6) is
  **not** in the hull's pitch on the water: only via the launch coupling when the hull's load falls below
  `launch_carry_share` 0.5 of its 2 s average (ws.gd:1768-1806; SPEC 7.6; estimates).

### 1.11 The harness and the mast foot (the internal path)

- **Formula** (ws.gd:1878-1906; SPEC 7.5): the sail's and the rig weight's moment about the mast foot is held at the
  grip (`boom_height_m` 1.5 up the mast, `hand_grip_m` 0.70 along the boom); the harness tension is the least-squares
  fit of the line (from the sailor's centre of mass to the grip) to the needed grip force; the hull gets
  `F_sail + W_rig - H` at the mast foot, the sailor gets `H`.
- **Key numbers.** Harness 700 to 857 N on the planing reaches (RFB open item 7; RS section 2), the line about 1 m long;
  measured 368 to 415 N for 75 kg (Walls & Gale 2001, one sailor, abstract only). Mast foot about 360 N (fin_tail
  PROGRESS.md:105-106). The feet carry 325 of 834 N (same).
- **Status.** Statically internal (HB section 2; FTB section 3). Dynamically it decides where the weight enters the
  light hull (feet versus mast foot), and through `weight_on_feet` it sets the strap caps (ws.gd:1558-1562).
  Options off: `harness_line_m` (the rig leaning out to keep a short line: spin-outs, HB section 12, RFB step F), the
  rope `harness_line_stiffness_n_m` 0 (A-20).

### 1.12 The air under the board (`_apply_air_under_the_board`, ws.gd:1820-1857)

- Normal-force coefficient `Kp sin a cos a + Kv sin^2 a` on the dry bottom (Polhamus 1966, Jones 1946), capped 1.2,
  acting 0.4 of the dry length behind the nose (`air_lift` on; `air_vortex_lift` 3.14, `air_centre_from_nose` 0.4:
  estimates; board_config.gd:179-193). About 10 N up and 7 N m nose-up planing on the water; 60 N on a flying board
  at 15 degrees (SPEC 7.6). RFX budget: "air +21" N m.

### 1.13 Windage

- `0.5 m2` (Cd x A) at the sailor's centre of mass, along the apparent wind (ws.gd:1911-1919): an aft force high up,
  so nose-up about the water's push: "+47" N m (fin_tail PROGRESS.md:105-106). Source: "a standing person in a wetsuit
  (0.6 to 0.8 m2 frontal area, cd ...)" (SPEC tuning log 2 Oct, line 7072): estimate.

### 1.14 The balance in one line (my arithmetic on FTB section 3's own inputs)

With the hull's push P at x_p, the weight W at x_G, the drive D at height h, the sail's upward force S at x_s and the
fin's F at x_f (x from the tail): `x_p = (W x_G + D h - S x_s - F x_f) / (W - S - F)`. FTB's numbers (W 955 N, x_G
0.28 m, D h 450 N m, S 211 N at 0, F 146 N at 0.18): **x_p = 1.16 m** (FTB says "about 1.1 m"; measured 0.9 to 1.13).
With S = F = 0: **x_p = 0.75 m**. Without the fin's up-force only: 0.96 m; without the sail's only: 0.85 m. For
Savitsky's ratio of about 0.7, 0.6 m of wet length needs x_p about 0.4 m: that asks for the sailor's centre of mass
(FTB's 785 N) about 0.41 m behind the tail with the model's S and F, about 0.26 m behind it with S = F = 0 (with FTB's
board 77 N at 1.14 m and rig 93 N at 0.5 m). E01.S08 T7's video estimate is about 0.25 m behind the tail. The drive
couple D h is the largest single term in every case.

---

## 2. Every clip, cap, fade, switch and tuned constant in the chain

"Quality": M measured, P paper/theory, F fitted (to what), E estimate, C clip with no source, S switch.

| Name | Value | What it does | Why added (symptom) | Quality | Where |
|---|---|---|---|---|---|
| A-05 no strip may pull | pull_max 0 | drops every negative strip force | "a planing bottom ventilates" (Session 30); now what gets the SL 72 over the hump (PH30) | C | hull.gd:578-583, 610; SPEC:7180 |
| Root push >= 0 | max(...,0) | the spray root never pulls | as A-05 | C | hull.gd:524 |
| Gains only positive | gain > 0 | no pull where the hull narrows aft | "the water lets go" | C (part of A-05) | hull.gd:500 |
| `strip_suction_heads` | 0 (off) | pull bounded by the water's head | RH finding 1; on: board does not plane | S (1 = geometry estimate) | hull.gd:578-583; board_config.gd:149 |
| `push_at_savitsky_centre` | false | whole push at Savitsky's centre | A-03 only pinned the front root | S | hull.gd:590-591, 649ff |
| `heel_as_rolled_plate` | 0 | TN 4187 anchor for the heeled lift | heeled short-wet lift 0.3-0.6 of TN 4187 | S | hull.gd:539-542, 1052-1057 |
| Transom relief (A-02) | 0.5 beam | convective force -> 0 near the aft end | 2D+t has no transom relief | E (Garme-like) | hull.gd:37, 502 |
| Root advance factor (A-01) | 0..2; angle >= 1 deg | sinking root engages more water | slam; Session 30 porpoising work | P + clamp E | hull.gd:35, 1027-1029; `spray_root_factor_max` 2.0 |
| 3D factor floor (A-04) | tau_ref >= 1 deg | anchor at the geometric trim | avoid 0/0 | P + guard | hull.gd:530, 561 |
| Savitsky tau cap | 15 deg | fit range | validity | P | hull.gd:543 |
| lambda clamp | 0.2 .. L/b | keeps the fit finite | validity | guard | hull.gd:408 |
| Heel gates | no lift if cos heel <= 0.3; beam x max(cos,0.3) | board on its rail | after falls | guard | hull.gd:403-405 |
| Camber sign (A-06) | -2 sag/length | rocker lowers the reference trim | U2: sign was wrong | P (thin-airfoil) | hull.gd:417-419 |
| Grid rows (A-07) | 7 rows, 0.38 m | wet span by interpolation | resolution | E; 13 rows: no change (HS section 2), -34 cm once (U1 measure finding 2) | board_default.tres; hull.gd:846-868 |
| Residuary hump (A-13) | 9 %, Fr 0.55, width 0.25 | hump drag on buoyancy share | the onset shape | F ("the one fitted curve") | hull.gd:318-322 |
| Friction area (A-21) | max(grid, dynamic) | friction on the planing area | friction vanished planing | P | hull.gd:303-305 |
| `planing_buoyancy_factor` | 1.0 (0.5 sourced, off) | Archimedes at speed | onset 13.3 kn | S (0.5 M via Shuford) | board_config.gd:128; hull.gd:702-710 |
| `planing_lift_lag_s` | 0 | lag on the strip total | tried for porpoising: worse | S | hull.gd:618-624 |
| Heave damping (A-14, A-16) | 800 + 800, wet-share, stop cap | grid damping | bobbing; light hull thrown out | E | buoy.gd:209-223 |
| Added mass momentum (A-22) | kept growing, nothing back | slam without energy | porpoising energy injection | P-ish | rb.gd:109-123 |
| Diagonal added mass (A-08) | no heave-pitch term | simpler integrator | - | simplification | rb.gd:237-238 |
| Porpoising limit | reported only; x clamp 0.07-0.3 | Savitsky/OpenPlaning chart | - | P, extrapolated | hull.gd:1084-1094 |
| `max_bend_deg` | 35 | cap on the beam's slope | linear beam invalid beyond | E | fin_default.tres; SPEC section 4 step 5 |
| `bends` | true | the up-tilted fin lift | Max's U2 ask | M (stiffness) / no source (vertical) | fin_model.gd:196-199 |
| `strip_loads` | off (B: on) | strip-by-strip fin | 3 Dec tail lift | S | SPEC section 4 "Strip loads" |
| Rail bank by point of sail | 5 deg up to TWA 60, 2 deg at 90, full to 140, flat at 160 | where the feet hold the board | Max's 10 deg bounced this hull | F (to steadiness) | sailor_default.tres; ws.gd:1022-1069; SPEC:6941 |
| `max_rake_deg` | 25 | rake stop | steering | C (no source) | sail_default.tres |
| `max_rig_lean_deg` x hike | 25 | rig's windward lean, its lift | Session 30 | E (A-12) | ws.gd:1266-1283 |
| `rig_tilt_range_deg` / total | 30 / 45 | arms' tilt | run steering | E | sailor_default.tres |
| CE height table | 0.53..1.0 by AoA | CE lower when eased | tunnel Fig. 8d | M | sail_default.tres; sail.gd:193-196 |
| `twist_ce_drop` | 0.32 | CE lower with twist | tunnel | M, extrapolated | sail.gd:193 |
| `boom_square_to_mast` | on | CE drops with rake | CE 0.25 m too high | geometry | sail.gd:253-257 |
| `trim_press_max_m` x planing ratio | 1.0 | reach of the press | press stopped short | setting (straps bind) | ws.gd:1605 |
| Strap clamp of the press | 0.235 / 0.825 m | press between the straps | press reached behind the back foot | M (Max's board) | ws.gd:1421, 1575-1579 |
| Trim by feel: feel 1.5 s, band 0.25, rate 0.03, release 0.3, tolerance 1.7 | - | integral trim controller | quick press pumped the bounce | F | ws.gd:1591-1633; RS 3.1 |
| Chatter rule (bounce lock) | aim(1-c) - c clamp(1-aim) | forward only above aim | Max's setup's nose-low 1.8 Hz bounce | F (rule) | ws.gd:1614 |
| `trim_aft_when_spearing` + fade 12.3-13.5 m/s | on | aft through the bounce when nose low, slow only | lake chop froze the rider | F (fade to open-sea falls) | ws.gd:1623-1625, 1089-1094 |
| `running_trim_deg` / fast | 2.0 / 1.5 at 12.3-13.5 m/s | trim aim | 0.2 deg below this hull's bounce | F | sailor_config.gd:107-134 |
| `hump_trim_deg` + hold | 3 deg | weight aft through the hump | late onset | E (technique) | ws.gd:1379-1388 |
| Balance stance options | 0 (off) | anticipation / felt dive / bow-high | strong starts dived | S | sailor_config.gd:66-86 |
| `hang_back_max_m` | 0.8 | hang-back cap | 0.4 nose-dived the start | E | ws.gd:1456 |
| Pitch reflex | 0.5 m per rad/s, -0.3..0.8 | weight forward on nose-up rate | porpoising before the strips | E | ws.gd:1462-1464 |
| One body | 0.57 H; floor at full-hike height | hike + hang-back reach | CoM 0.24 m behind the tail | P (anthropometry) | ws.gd:1492-1513 |
| Front-foot pull held / brief | 150 N / 400 N for 0.3 s | nose-up couple cap | 200 N fell at 24 kt broad | E, chosen by falls | ws.gd:1527-1568; SPEC:6940 |
| `front_foot_react_dps` | 20 deg/s | pull on a nose drop | dive after a crest | E | ws.gd:1541-1544 |
| Feet pitch excess dropped | - | moment beyond the straps vanishes | (side effect of the cap) | C | ws.gd:2004-2023 |
| Feet roll cap / reflex | 120 N m; 1500 / 600 | roll moment the feet pass | 1 Hz wobble (S37) | E | ws.gd:1994-2000 |
| Legs | 0.8 Hz, 1.0, 0.25 m, 10x stop | vertical suspension | chop resonance | F (video 07) | ws.gd:1971-1978 |
| `launch_carry_share` / memory | 0.5 / 2 s | rider's inertia joins in the air | dive after a crest | E | ws.gd:1768-1806 |
| `stance_rest_z_m` | 0.05 (from 0.09) | rest stance 4 cm forward | tack nose-up 25-70 deg | stand-in (PH32) | SPEC:6942 |
| `rig_pitch_follow_s` | 0 (off) | rig pitch lag | bounce; only delayed it | S | ws.gd:1186-1217 |
| `harness_line_m`, rope stiffness | 0, 0 | short line / rope | spin-outs; slams | S | ws.gd:1266-1283 |
| Air lift Kv, centre | 3.14, 0.4 | air under the board | dive after a crest | P form + E numbers | board_config.gd:179-193 |
| `trim_with_rake_first` | true | autopilot steers by rake to its stop | U1.6 retest (a): bow-down without it | autopilot setting | autopilot.gd:86 |

---

## 3. What was tried before (chronological)

"Kept" = in the game today. Numbers: speed m/s (wet m, pitch SD deg) unless said.

| Date / session | Change or experiment | Before -> after | Outcome | Why kept or dropped | Where |
|---|---|---|---|---|---|
| 2 Oct, S30 | Savitsky point lift -> 2D+t strip model (12 strips, root triangle at Savitsky CoP, no pull); heave/pitch added mass; root advance factor 0..2 | frozen-sailor pitch grew 2 -> 24 deg and capsized -> steady | **kept** | the point model has no pitch damping | SPEC 17.2, tuning log 2 Oct |
| 2 Oct, S30 | Pitch reflex 0.5 m per rad/s; hang-back `drive x 1 m / mg` <= 0.5; legs 2 Hz/0.4; rocker: flat with 1 cm tail kick, 8 cm nose | bow-down trim at speed with a quadratic rocker | kept (later changed) | - | SPEC:7069-7081 |
| 13 Oct, S36 | Waves; pitch kick on flat water | hull at 2 deg trim sits on Savitsky's boundary; permanent 0.6 deg cycle at 0.8 s; 0.15 m weight forward damps it | open item (4) | slam cap 1-2, reflex 0-1, lean rate, hang-back, leg damping: not the cause | SPEC 17.12 |
| 15 Oct, S37 | Two-body sailor; harness in the rig balance; legs 1.2/0.9; running trim 2 deg by the feet (0.3 m, 0.1 m/s, x planing ratio); A-21; A-22; lift lag tried | weight at the feet only porpoised; 3 deg trim porpoised; jumping added mass pumped | kept; lift lag 0 | "no help" | SPEC 17.13, tuning log 15 Oct |
| 16 Oct, S39 | Real outline; F19 reference = widest wet strip; stance held through the hump | false lift up to 6x in the nose; onset 5.56 -> 5.05 m/s (9.8 kn) | kept | onset band 8-10 kn set | SPEC 17.14 |
| 16 Oct, S39 | (finding) | flat-water porpoising at 15 kt+ (planing ratio 0.2-1 at 2 Hz), skips at 12-13 m/s; close-reach yaw wag is the porpoise | **open** | - | SPEC 17.14 "Open", 7420 |
| 19 Oct, U1 measure | flat tail (kick removed) | wet front unchanged; 18 kt broad bow-down -1.05 deg; two buoyancy tests red | reverted, then restored by agent 4 | - | `reports/u1/measure.md`; SPEC F20 |
| 19 Oct, U1 agent 3 | Porpoising diagnosis | steady -> bouncing within 0.2 deg of Savitsky's limit (1.2 deg, 18 kt) | stop rule: target 4 (1.5-4 deg) above the limit | not the cause: legs, press, steering, 13 rows, 16 substeps, root cap, tail kick; reflex off doubles; lift lag worse | `reports/u1/porpoising.md` |
| 19 Oct, U1 agent 4 | 1 deg vee + spray root across a sinking bottom | 4/9 -> 9/9 steady | **kept** | "a brake on every bounce" | `reports/u1/physics.md`; SPEC 17.2 last para |
| 19 Oct, U1 agent 4 | `planing_buoyancy_factor` 0.5 | onset 13.3 -> 9.9 kn; 12 kt broad ploughs (9.3 deg, 3.75 m/s), 24 kt broad bounces 0.64 | **off**; retested after U1.2/1.3: 24 kt broad 0.83 | four validation reds | `reports/u1/physics_onset.md`; SPEC F21 |
| 19 Oct, U1.2/1.3 | 45 deg stance; body goes with the press; running trim 2 -> 1.5 | harness 954 -> 683 N; feet -117 -> +32 N m | kept (stance later replaced) | 2 deg: 18 kt broad bounced | `reports/u1/physics_harness.md` |
| 19 Oct, U2 | Bending fin | up 41 -> 113 N; wet +5 cm; trim -0.15 deg | **kept** | Max's ask; "lengthens the wet part" | SPEC section 4 table |
| 19 Oct, U2 | Press x `planing_share` instead of ratio | 0-2 cm; 24 kt 130 deg 0.01 -> 0.20 | reverted | no gain | SPEC:6986 |
| 19 Oct, U2 | Trim aim = min(3.5, Savitsky limit - 0.3) | wet +8-24 cm, slower, 18 kt broad bounces 0.37 | reverted | limit follows the bouncing load | SPEC:6985; `reports/u2/fin_ride_physics.md` |
| 19 Oct, U2 | Wagner climb across the heel; camber sign | 4.5 deg heel lift 561 -> 861 N; wet 1.76 -> 1.70 | **kept** | TN 4187 eq. 2 | SPEC F23 |
| 19 Oct, U2 | running trim 2.0 | 24 kt broad 0.39 | not kept then; S49 made 2.0 up to 12.3 m/s, 1.5 above | fitted below the bounce | SPEC:6979, 6981 |
| 19 Oct, U2 fin_ride | weight aft (aim 3.5, press 0.45) | 18 kt beam 1.76 -> 1.45 m, +2 %; aft + bank 12 bounces 0.77; 24 kt broad aft bounces 0.82 | not kept as default | bounces | `reports/u2/fin_ride.md` |
| 29 Oct, S58 | Pitch budget; stiffer slow press | +4 to +16 % where steady; bounces elsewhere | not built | needs a stop rule | HB section 3 |
| 29 Oct, S58 | `rig_pitch_follow_s` 0.3 | 24 kt broad steady 40 s, then same bounce after 60 s | option; on in .tres 29-30 Oct, then **off** | only delays | HB section 4; SPEC:6952, 6973 |
| 29 Oct, S58 | SL 72 outline; then rocker + thickness | outline: no change; rocker: +4-6 %, wet -0.2..0.5 m | rocker **kept as default** | gain is the clip's (528 of 908 N) | HB sections 6-9; RH finding 1 |
| 29 Oct, S58 | Full hike 30 deg (`lean_max` 1.11) | 12.54 -> 12.99 etc.; harness 770-850 N | kept (later 1.08) | "sailor too weak" | HB section 10 |
| 29 Oct, S58 | Stiff vs bending fin (measure) | stiff: trim +0.6 deg, wet -0.15 m, +2 % | bend kept | - | HB section 10 table |
| 30 Oct, S59 | Boom square to mast | +0 to 3 % | **kept** | CE 0.25 m too high | HB section 12 |
| 30 Oct, S59 | `harness_line_m` (rig leans with body) | spin-out at 12 s | **off** | rake out of steering | HB section 12 |
| 30 Oct, S60 | Straps clamp the press | 18 kt broad -2 %, steadier | **kept** | press behind the back foot | HB section 13 |
| 30 Oct, S60 | Fin at 0.18 m alone; with mast foot 1.245 | catapult; then 24 kt beam bounces 0.83 | built later at 1.265 (RH finding 2: decision bypassed) | 2 cm of mast foot = bounce edge | HB sections 13-14 |
| 30 Oct, S60 | Bounce lock: chatter only stops the creep below the aim | Max's setup 1.8 Hz nose-low bounce -> steady 9/9 | **kept** (rule) | rider walked forward on a spearing board | HB section 14; SPEC:6960 |
| 30 Oct, S60 | Not the cure for that bounce: knee damping 2.0, legs 2.5 Hz, reflex 1.0, rig lag off, root cap 1, tolerance 1.0, lift lag 0.05 | worse or falls | dropped | - | HB section 14 |
| 30 Oct, S60 | To shorten the wet part: rig lean 15/5; no fin bank; CE 0.36; higher aim; press to back strap | same / longer / bounce-fall / none / -5..10 cm | only the press kept | balance is the lock | HB section 14 table |
| 30-31 Oct, rider A-F | A 85 kg, lag off; B one body (first version 0.4 m cap nose-dived); C front-foot couple 200 N; D Max's rail; E nose check; F line 0.4 | C: wet 1.23-1.26 -> 0.87-0.95 at 1.1-1.5 deg, +1.6-6.4 %, 12 kt beam 0.35; D: close reaches -6..-10 % and bounce, 24 kt broad catapult; E: nose spears 10-19 deg down; F: spin-out | A, B, C kept; D reduced; F off | - | RFB |
| 31 Oct, S61 hull-suction | pull bounded / unbounded; push at Savitsky's centre; rolled plate; bounce check | no planing (fully wet 4-5 m/s, ploughing 13.3); 1.5-2.1 m, -2..-8 %; one catapult (factor 36); nothing bounces | **all off** | see section 7 of HS | HS; SPEC F24 |
| 31 Oct, merge | `stance_rest_z_m` 0.09 -> 0.05 | tack nose-up 25-70 deg fixed | stand-in | PH32 | SPEC:6942 |
| 31 Oct, autopilot | front-foot pull 200 -> 150 N; rail 10 -> 5 deg, flat 135 -> 160 | push 0.73-0.77 -> 0.82 m; steadier; no falls | kept | chosen by falls | SPEC:6940-6941 |
| 5 Nov, PH43 | launch coupling, front foot on a nose drop, air lift | crest dive -27 deg/s slowed; reach check within 1 % | **on** | - | SPEC 7.6; FB5 section 8 |
| 6 Nov, GP2 | feet press (player) | full back foot: SD 5.6 deg, 4 falls at 24 kt; toes + back foot +25 % on 18 kt broad (0.92 m vs 1.48) | control only | - | SPEC 7.5 "The feet's press" |
| 7 Nov, audit | balance stance; fin plate drag; legs 0.7 Hz/0.6 | starts dive less; softer legs stop 135 deg flat porpoising (2.46 -> 0.5 deg/s) | off / off / left | falls in turns | RA sections B, E |
| 25-26 Nov | legs 1.2/0.9 -> 0.4/0.4 -> 0.8/1.0 | lake pitch; gybes | 0.8/1.0 kept | video 07 | SPEC 7.5 legs |
| 26 Nov | Measured stance (rake stop 35, stiff fin, pull 450 N, aim 4.5) | 0.39-0.44 m wet, friction 176 -> 62-69 N, porpoises 0.24-1.24 deg SD, no faster, falls | not kept | "the hull's stability at the real 3 to 4 deg of trim is the lock" | E01.S08 T8; RFX:236-256 |
| 27 Nov | `trim_aft_when_spearing` with speed fade | lake chop pitch +0.7..1.4 deg, wet 1.5 -> 1.18-1.35 m; without fade open sea 2-8 falls | kept (branch) | - | SPEC:6961 |
| 3-4 Dec | tail-lift night: strip fin, candidate B/C | (the lead has these) | not merged | - | `Documentation/reports/fin_tail/` |
| archive | `origin/archive/hull-bounce-draft-30oct` (b7eb54c on ea672f4) | an uncommitted early draft of ph28/hull-suction | never merged | superseded | see below |

**The archived draft in two lines.** `b7eb54c` (committed by Max on 5 Nov from the folder `WindsurfingMMZB-hull-bounce-ea672f4`,
on top of `ea672f4`, PH16 step 17) touched `hull_model.gd`, `board_config.gd` and `pitch_budget.gd`: the strips' pull bounded by
the water's head with the push re-spread to Savitsky's centre (tied to the pull), the rolled-plate anchor, the board-layout fields
and the clip's print; it still relieved the oblique root at the transom, which HS section 4 later found inconsistent and fixed.
Everything in it reached `ph28/hull-suction` in a corrected form, all off.

### Do-not-retry (each with its reason)

1. **Letting the strips pull** (`strip_suction_heads` 1 or unbounded): the board never gets over the hump (HS section 6; PH30). Only after
   the model has a bow-up moment of the hump of its own.
2. **Moving the push to Savitsky's centre with the clip kept**: the wet part gets **longer** (1.5-2.1 m), not shorter, 2-8 % slower
   (HS section 6). The balance fixes the push's place; a push further aft per wet length needs more wet length.
3. **The rolled-plate anchor as is**: right statics, one catapult (convective damping scaled x36 on a wet sliver). Re-anchor the
   convective terms first (PH31; HS section 6).
4. **Savitsky's porpoising limit as the trim target**, or the press scaled by `planing_share`: reverted, longer and bouncier
   (SPEC:6985-6986).
5. **A planing-lift lag** (0.05, 0.15 s) and **the rig's pitch lag** (0.2-0.6 s): worse, or only delays the bounce (U1 porpoising;
   HB sections 4 and 14).
6. **Stiffer or softer legs, more knee damping, a stronger reflex, a lower spray-root cap, 13 rows, a halved substep** as the fix for
   a bounce: not the cause each time (U1 porpoising; HB section 14; HS section 2). (Softer legs did stop the 135 deg flat-water
   porpoise in RA section E; not applied.)
7. **A quick or stiff trim press, a higher fixed trim aim**: pumps the bounce; the aim does nothing while the strap cap binds
   (HB section 3; RFX:250).
8. **`hang_back_max_m` 0.4 with the standing height**: start nose-dive, broad reach ploughs (RFB step B).
9. **`harness_line_m` 0.4 before the feet steer**: spin-outs (HB section 12; RFB step F).
10. **Less rig lean, a lower CE fraction, no fin bank, as single levers**: slower, bounce or longer (HB section 14).
11. **Forcing the short wet part by the sailor alone** (pull 450 N, aim 4.5, rake 35): reaches 0.39 m but porpoises and is no faster
    (E01.S08 T8; RFX:236-256): the hull's stability is the lock.
12. **`planing_buoyancy_factor` 0.5 alone**: onset fixed but broad reaches plough or bounce (F21). Not retested on today's gear: a
    retest is allowed, but not as a stand-alone fix.

---

## 4. Known discrepancies against Savitsky and other sources (recorded)

| Quantity | Game | Reference | Where recorded |
|---|---|---|---|
| Push centre vs Savitsky's, SL 72 2 deg heel | +0.14 / +0.19 / +0.27 m ahead at 1.0 / 1.28 / 1.5 m wet | Savitsky 1964 CoP | HS section 4 |
| same, SL 72 level | +0.04 / +0.15 / -0.15 / -0.04 m at 0.6 / 1.0 / 1.28 / 1.5 m | | HS section 4 |
| same, old freeride level | +0.12 / +0.18 / +0.25 m | | HS section 4 |
| same, at the ridden state | push 1.13 m vs Savitsky's centroid 0.93 m | | FTB section 4 |
| Lift, SL 72, 1 deg trim, 2 deg heel | 0.28 / 0.40 / 0.79 / 2.19 / 3.27 x Savitsky at 0.6 / 0.8 / 1.0 / 1.28 / 1.5 m | Savitsky (low rail) | HS section 3; RH finding 1 (0.74 / 2.1 / 3.2) |
| Lift, SL 72 level | 0.81 / 0.89 / 1.57 / 1.23 / 1.45 | | HS section 3 |
| Lift, heeled, short wet, vs TN 4187 | 2 deg: 90/190, 172/303, 417/467 N at 0.6/0.8/1.0 m; 4.5 deg: 2/110, 12/177, 97/290 N | TN 4187 rolled plate | HS section 5 |
| Lift, old board level at 1.76 m | 1.44-1.47 x Savitsky (clip 397 N) | | SPEC F23 |
| Heeled wet length at 1.5-2.2 deg | 7-20 % longer than TN 4187 | | HB section 1 |
| Rocker lift gain | model +70 % (1.22 m level), +110 % (1.28 heeled) | thin-wing estimate +10-20 % (no measurement) | HB section 7; RH finding 1 |
| Hull drag | 0.97-1.01 (reach), 0.93-1.08 (broad), 1.0-1.18 (upwind) x Savitsky | Savitsky 1964 + ITTC | RA P1; SAV |
| Drag over weight | 0.09-0.14 < 27 km/h; 0.18-0.34 above | Drake 0.15 (6 to 20 kn) | RA P1 |
| Friction coefficient | 0.0026 / 0.00283 | ITTC 0.0026 / 0.00274 | HB section 1; RA section C |
| Wet length | 1.2-1.3 m (before the couple); 0.87-0.95 (with it, flat); 0.96 (RFX pitch budget); 1.08 m race gear 24-30 kt; 1.0-1.6 (3 Dec) | video 0.5-0.7 m; Gourlay 0.8 m (theory); Sutherland about 1.0; shapers 0.8; photos 0.6-1.0 | E01.S08 T6; FTB section 2; RFB; RFX:243 |
| Push centre from the tail | 0.68-1.13 m | Gourlay 0.6 m; target 0.45-0.75 | FTB sections 2, 8; RFB |
| Trim | 0.4-1.5 deg (1.7-3.1 deg only with the pull raised to 300-450 N, RFX:242-249) | Gourlay 1.1 deg at 20 kn, 0.75 at 24 kn (estimate from curve); Savitsky 0.95-2.5 deg for 0.6-1.0 m; "the real 3 to 4 deg" (video) | FTB sections 2, 8; E01.S08 T8 |
| Porpoising limit | steady at 1.2-1.5 deg, 2.6x the hull-load limit; bounce onset 1.32-1.41 (24 kt broad), 2.2 (18 kt beam); 0.39 m state SD 0.87 | Savitsky/Day & Haag chart 0.51-0.72 deg (hull load) or about 1.2 deg (whole weight); extrapolated, not usable as a gate | SPEC F22; U1 porpoising; E01.S08 T8 |
| Onset (15 kt, from rest) | 9.8 kn (S39, 16 Oct) -> 11.3 -> 12.0 (vee) -> 13.3 (flat tail) -> 11.6 (U1.2/1.3) -> 12.0 (fin bend) -> 12.7 (heel climb) -> 13.4 -> 15.6 (S57 sail) -> 15.0 (S60, 80 kg) -> 13.0 (rider) -> 14.4 kn (7 Nov); 9.9 kn with `planing_buoyancy_factor` 0.5 | 8-10 kn (GPS reports; band decided S39) | SPEC 17.14, F20, F21, F23, SPEC:6998; U1/U2 reports; P28 Session 57 table; RFB validation; E01.S02 T4 |
| Top speed | 14.03-14.93 m/s (validation) ; 14.67 (E01.S02) | 11.3 +- 15 % (the old freeride gear's band); Max: Sotavento 50-55 out, 65+ km/h in | RS section 2; RFB; E01.S02 T3 |
| Harness | 700-957 N | 368-415 N (Walls & Gale 2001, 75 kg, one sailor) | RS; RFB; U1 |
| Sail's vertical lift share | 27 % of the sailor's weight at 23 deg lean | 9-24 % at 10 deg (Sutherland), 7 % at 15 deg (Drake) | SPEC:6663 |
| Fin side force | 500-790 N; validation band 650 (no source) | Fagg 300-600 N | HB section 10; FB5 section 3 |
| Rake | 17.5 deg to hold a course (8.8 with weight back); 19-25 deg (stop) on autopilot reaches | video about 31 deg; photos 15-25; tunnel 18 | E01.S08 T9; HB sections 2, 14; SCP section 2 |
| Body | CoM 0.04-0.13 m behind the tail; harness line about 1 m | 0.25 m needed (video balance); line 0.3-0.5 m; hips 0.2-0.4 m behind the back foot (photos) | E01.S08 T7; SCP section 2 |
| Broad reach | cliff 120 -> 135 deg (56 -> 31 km/h) | Max: 55-60 km/h at 120-135 | ISS |

---

## 5. Contradictions and gaps

1. **The strap cap throws the moment away.** SPEC 7.5 says the pitch excess "tips the body, as the roll's excess does". In the code
   it is applied to nothing (ws.gd:2005, 2023, 2031; the sailor is a point mass placed by the posture, ws.gd:2136-2150) and only
   counts toward a fall at about 800 N m (ws.gd:2013-2020). So when the cap binds (fin_tail PROGRESS.md:112-113: 34 N m over), the
   board sees less nose-up moment than the sailor's posture implies: not an equilibrium. Never tabled; not in the telemetry.
2. **"The harness and mast foot do not set the trim"** (HB section 2; FTB section 3; fin_tail PROGRESS.md:105 "internal") versus
   "the mast foot pressure ... holds the nose down at speed and took the porpoising out" (SPEC 7.5 harness paragraph; tuning log
   15 Oct, SPEC:7019), "the mast foot's down-push: the bow goes down" (`reports/ph28/sail_wind_tunnel.md:115-118`) and RA section F
   ("the mast foot ... explain[s] the long wet part"). Both are partly right: internal in statics, not in the dynamics of a 7.8 kg
   hull, and not when the strap cap (1) binds via `weight_on_feet` (ws.gd:1558-1562). No document says which.
3. **The front-foot pull**: SPEC 7.5 body text and its Values paragraph say 200 N held, 118 N m; `sailor_default.tres` has 150 N
   (88.5 N m) since commit 6b46fe7 (tuning log SPEC:6940); the code default is still 200 (sailor_config.gd:343).
4. **SPEC 7.5 Values paragraph** says legs 1.2 Hz / 0.9 while the legs paragraph of the same section and the .tres say 0.8 / 1.0;
   it says the rail 10 deg upwind, flat by 135, while the .tres has 5 deg, flat from 160 (fade 20) (SPEC:6941); it says the trim
   press "within `trim_press_max_m` 0.3 at 0.1" (SPEC 7.5, line 3689-3690) while the .tres has 1.0 / 0.03; `hand_grip_m` "0.6 m ...
   0.70 measured and not kept" (SPEC:3556-3557) while the .tres has 0.70 (RS 3.7 flagged it; still unchanged).
5. **Code defaults versus the .tres**: `trim_press_max_m` 0.3 (sailor_config.gd:106, whose own comment says "the default 1.0"),
   `trim_feel_time_s` 0 (off), `trim_press_band_deg` 1.0, `trim_press_rate_ms` 0.1, `hand_grip_m` 0.6, `fin_load_bank_upwind_deg`
   0: a fresh `SailorConfig` is a different sailor (tests that build one see the old technique). `board_config.gd:4` still says
   "a 120 L freeride board" (RH section 10), and SPEC's "default configuration at a glance" still lists the freeride board and the
   6.5 (SPEC:33-46).
6. **Trim at speed: theory versus video.** FTB section 1: "Three to four degrees at these speeds would mean riding on 0.1 to 0.3 m,
   outside what any planing theory covers". E01.S08 T8: "the hull's stability at the real 3 to 4 deg of trim is the lock", with
   video wet lengths of 0.5 to 0.7 m (T6). By Savitsky, 3.5 deg on 0.6 m at 15 m/s on a 0.55 m beam lifts about 1.7 kN, twice the
   hull's load **(my arithmetic)**. Either the video's angle includes the rocker (FTB: "the nose looks high because of the rocker,
   not the trim") or the video's wet length is not Savitsky's mean wetted length. Not reconciled anywhere.
7. **The rider's place: photos versus the video balance.** SCP section 2 reads the hips 0.2-0.4 m behind the back foot (CoM about
   0.0 to -0.17 m from the tail); E01.S08 T7 needs about 0.25 m behind the tail for 0.6 m wet. With the model's sail and fin
   vertical forces my arithmetic needs about 0.41 m (section 1.14). The one-body reach (0.86 m level) cannot give both a full hike and
   0.5 m behind the back foot.
8. **Rake: the model needs less than the real rider uses** (17.5 vs 31 deg, E01.S08 T9, "Why does a straight course need so little
   rake?" Q55), yet the autopilot parks the rake at its 25 deg stop on the reaches (HB sections 2, 14). The stop itself has no
   source, and E01.S08 T6 proposes about 35.
9. **The sail force ignores the rake's tilt** (sail.gd:198-212; HB section 12). A pressure force normal to a raked sail has an
   upward part of about `drive x tan(rake)` **(my geometry: 100-140 N for 300 N of drive at 20-25 deg)**, acting at the aft
   centre of effort. By the game's own balance that is more nose-down, not less: if added, the balance gets further from the
   video's 0.6 m. Not discussed in any document I read.
10. **The bounce diagnosis tool.** HB section 14's "the hull's water pumps the pitch (+4.5 W)" was measured with
    `pitch_budget.gd` calling `_hold_the_rig()` without a time step while the rig lag was on (RS 3.6), and HS section 2 could not
    reproduce any bounce afterwards. fin_tail (per the lead's brief) finds "negative heave damping when riding on the tail", the
    opposite sign split (HB: heave damped -3.30 W). Different states; no common measurement.
11. **Bounce "solved" versus "open".** HS section 2 (31 Oct): "on today's code nothing on flat water bounces". SPEC 17.14 (Session 39)
    keeps "the porpoising of the planing board on flat water at 15 kt and more" open; E01.S08 T3 "the low-trim bounce understood"
    is unticked; T8 shows the short-wet state porpoising. The default is steady because it rides long.
12. **Wet length on flat water.** RFB step C and SPEC 7.5 give 0.87-0.95 m on the 18/24 kt beam and 24 kt broad reaches;
    RFX:243 0.96 m; the 3 Dec work sees 1.0-1.6 m (lead's brief). What changed between (150 N pull, rail 5 deg, legs, sail twist
    stall shift, race gear, waves) is not recorded in one place.
13. **The added water.** A-08: diagonal mass, the added mass and pitch inertia about the hull's mid-length (rb.gd:237-238;
    hull.gd:982-991) although the wet part is at the tail. And, my reading: the growth of the added mass is counted twice on a
    sinking hull, once as the root's advance factor (hull.gd:523-524, 1027-1029) and once as momentum sharing (rb.gd:109-113);
    both are `V dm'/dt`. Not discussed in SPEC 17.2 or A-22.
14. **The tail's buoyancy.** Thin-tail columns fill over 0.13 m (buoy.gd:195), so the tail's hydrostatic stiffness is about a third
    of its waterplane's **(my arithmetic)**; meanwhile full Archimedes is kept at speed where the sources give about half (F21).
    RH section 5 calls it second order "when planing"; at a 0.4-0.6 m wet part it is the whole hydrostatic support.
15. **SAV and RA P1.** SAV solves Savitsky's lambda from the game's own push centre (SAV lines 24-31), so the "agreement within a few
    tenths" cannot detect a misplaced push; it uses a 98 kg weight (SAV:63) against 102.3 kg; RA P1 says "the default 120 L board"
    while the default was the 117 l SL 72 (unverified mislabel).
16. **The fin's up-force.** SPEC section 4 (19 Oct): "lifts the tail and pitches the bow down"; HB section 10 first said it would lift
    the nose with the weight behind it, corrected in section 12 (only on a board riding its last 0.4 m); Max (ISS H6, E01.S08 T10):
    real fins lift the nose. The vertical force has no source (HB section 10).
17. **The fin's place was built against "for Michiel"** (RH finding 2), and the stiff-fin validation pin was moved 5 times (RH
    finding 3): no independent check of the fin's lever in pitch.
18. **No test pins the shipped board's lift against Savitsky** at its ridden state (RH finding 7); `test_hull_suction.gd`'s bands
    are "a record, not targets" (HS section 9).
19. **The rider's pitch inertia** joins the hull only in the air (ws.gd:1768-1806); on the water a sudden pull at the hands (1.5 m up)
    reaches the light hull at once through the feet (ws.gd:1989), while the hang-back answers it through a 0.4 s average
    (ws.gd:1957-1959) at 0.8 m/s. Not discussed as a cause of the sheet-in nose drop.
20. **Rail and the hull**: Max's rail (10 deg upwind) is the real technique; the hull rewards flat (GP0, U2, RFB step D, PH27). The
    model's heeled short-wet lift is the known reason (HS section 5) and was not fixed (PH31 blocks it).

---

## 6. My own physics reading (opinion, max 40 lines)

Four choices look most likely to sit under "long wet part + nose down on sheet-in + porpoise on the tail":

1. **The rider cannot put his weight where a real rider does, and the shortfall is partly dropped rather than limited.** The push's
   place follows the statics (section 1.14); today the binding limit is the straps' 88.5 N m, set from the low end of an
   estimate by fall counts, and its excess vanishes (ws.gd:2005-2031). *Confirm or kill*: log `feet_pitch_excess_nm`,
   the CoM x and the one-body share on the 18 kt beam reach and through a sheet-in; then a statics probe that holds the
   hull and imposes CoM x = -0.25 m (E01.S08 T7) and reports the wet length the load needs. If the excess is tens of N m
   and the imposed CoM gives 0.6-0.7 m, this is the main steady cause.
2. **The hull carries too little of the weight, aft of the push.** The rig's lift (25 deg x hike, 27 % of the rider's
   weight against 7-24 % in the sources) and the bent fin's up-force (no source) both unload the hull and add nose-down
   moment; together they move the needed push from about 0.75 to 1.16 m (my arithmetic). Sheeting in raises both, and
   the CE height table lengthens the drive's lever too. *Test*: pitch budget with the sail's vertical part zeroed, with
   `--fin.bends=0` and bank 0, each alone, at the same speed; and a sourced rig lean versus power from video.
3. **The heeled hull's short-wet lift is 0.3-0.6 of TN 4187 (near 0 at 4.5 deg).** Sheeting in rolls the board to leeward
   (fin_tail's chain); in this model any heel then forces a longer wet part. *Test*: the probe at the heel and load
   recorded just after a sheet-in, default versus `heel_as_rolled_plate`; if the rolled plate shortens the wet part by
   more than 0.2 m there, PH31 (re-anchor the convective terms to a flat plate's slender reference) is on the critical path.
4. **The pitch dynamics belong to a 7.8 kg hull with a point-mass rider and a diagonal added mass.** The rider's body
   inertia and the water's heave-pitch coupling (A-08) are missing on the water, the hands' pull reaches the hull at once
   through the feet, and V dm'/dt may be counted twice. This shapes the transient nose drop and probably the porpoise at
   short wet length (the T8 state). *Test*: a sheet step in steady wind with the feet's pitch moment logged per substep (a
   nose-down spike in the first 0.1-0.5 s?); repeat with the launch coupling forced to 1 on the water (body inertia joined);
   and linearised heave-pitch eigenvalues from the probe with and without the off-diagonal added mass at 0.4-0.6 m wet.
5. (Lower) **The clip is not the cause of the long wet part**: with the old rocker the same case rode 1.67 m (HS section 2),
   and pinning the push to Savitsky lengthens it. It matters for the hump and, as a stiffness wall at the rocker's start
   (0.68 m), possibly for the bounce frequency (FTB section 4 estimate: 3 Hz on the clip's stiffness, 1.1 Hz on Savitsky's).

The order I would measure: 1 (cheap, a log), then 2 (overrides only), then 3 (probe), then 4 (needs code). The trim-by-feel
controller and `running_trim_deg` are fitted just below this hull's bounce, so they will move once 3 or 4 changes; treat
them as followers, not causes.
